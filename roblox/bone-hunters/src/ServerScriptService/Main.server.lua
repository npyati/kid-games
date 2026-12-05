-- Bone Hunters: main server script.
-- Builds the island, loads players, runs the shops, combat, day/night,
-- the Dragon Gate and boss rewards.

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local World = require(script.Parent:WaitForChild("World"))
local Data = require(script.Parent:WaitForChild("Data"))
local Gear = require(script.Parent:WaitForChild("Gear"))
local Monsters = require(script.Parent:WaitForChild("Monsters"))

Players.CharacterAutoLoads = false

---------------------------------------------------------------------------
-- Remotes
---------------------------------------------------------------------------
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local function remote(class, name)
	local r = Instance.new(class)
	r.Name = name
	r.Parent = remotes
	return r
end
local R = {
	Data = remote("RemoteEvent", "Data"), -- server -> client: save snapshot
	Notify = remote("RemoteEvent", "Notify"), -- server -> client: message
	Popup = remote("RemoteEvent", "Popup"), -- server -> client: floating number/text
	OpenShop = remote("RemoteEvent", "OpenShop"), -- server -> client: open a shop window
	Swing = remote("RemoteEvent", "Swing"), -- server -> all: someone swung a weapon
	Attack = remote("RemoteEvent", "Attack"), -- client -> server: I swung
	Peaceful = remote("RemoteEvent", "Peaceful"), -- client -> server: toggle Peaceful
	Shop = remote("RemoteFunction", "Shop"), -- client -> server: buy / equip
}
remotes.Parent = ReplicatedStorage

ReplicatedStorage:SetAttribute("Ready", false)
ReplicatedStorage:SetAttribute("LoadStatus", "Getting ready...")

---------------------------------------------------------------------------
-- Messages
---------------------------------------------------------------------------
local function notify(player, text, color)
	R.Notify:FireClient(player, text, color)
end

local function notifyAll(text, color)
	R.Notify:FireAllClients(text, color)
end

local function notifyNear(pos, range, text, color)
	for _, pl in ipairs(Players:GetPlayers()) do
		local char = pl.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and (root.Position - pos).Magnitude < range then
			notify(pl, text, color)
		end
	end
end

---------------------------------------------------------------------------
-- Player data -> client
---------------------------------------------------------------------------
local function snapshotFor(player)
	local d = Data.get(player)
	if not d then
		return nil
	end
	local s = Data.snapshot(d)
	s.morphOwned = {}
	for _, m in ipairs(Config.Morphs) do
		if Gear.ownsMorph(player, d, m.id) then
			table.insert(s.morphOwned, m.id)
		end
	end
	s.robux = {}
	for id, price in pairs(Gear.prices) do
		s.robux[tostring(id)] = price
	end
	return s
end

local function push(player)
	local d = Data.get(player)
	if not d then
		return
	end
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		ls.Gold.Value = d.gold
		ls.Bones.Value = Data.boneCount(d)
	end
	R.Data:FireClient(player, snapshotFor(player))
end

local function giveGold(player, amount, pos)
	local d = Data.get(player)
	if not d then
		return
	end
	d.gold = d.gold + amount
	d.kills = d.kills + 1
	R.Popup:FireClient(player, pos, "+" .. amount .. " gold", Color3.fromRGB(255, 215, 70))
	push(player)
end

---------------------------------------------------------------------------
-- Day and night
---------------------------------------------------------------------------
local cycle = 20 -- seconds into the day
local night = false
local function isNight()
	return night
end

local function updateSky()
	local day, nightLen = Config.DayLength, Config.NightLength
	local clock
	if cycle < day then
		clock = 6 + 12 * cycle / day
	else
		clock = (18 + 12 * (cycle - day) / nightLen) % 24
	end
	Lighting.ClockTime = clock
	local nowNight = cycle >= day
	if nowNight ~= night then
		night = nowNight
		ReplicatedStorage:SetAttribute("Night", night)
		local info = TweenInfo.new(6)
		if night then
			notifyAll("Night falls... the WEREWOLVES are coming out!", Color3.fromRGB(180, 160, 255))
			TweenService:Create(Lighting, info, { OutdoorAmbient = Color3.fromRGB(85, 85, 125), Ambient = Color3.fromRGB(45, 45, 70), Brightness = 1 }):Play()
		else
			notifyAll("The sun is up. The werewolves run away!", Color3.fromRGB(255, 230, 140))
			TweenService:Create(Lighting, info, { OutdoorAmbient = Color3.fromRGB(135, 135, 135), Ambient = Color3.fromRGB(80, 80, 90), Brightness = 2.2 }):Play()
		end
		Monsters.setNight(night)
	end
	ReplicatedStorage:SetAttribute("Clock", clock)
end

local function setupLighting()
	Lighting.Brightness = 2.2
	Lighting.OutdoorAmbient = Color3.fromRGB(135, 135, 135)
	Lighting.Ambient = Color3.fromRGB(80, 80, 90)
	Lighting.GlobalShadows = true
	if not Lighting:FindFirstChildOfClass("Atmosphere") then
		local atmo = Instance.new("Atmosphere")
		atmo.Density = 0.25
		atmo.Haze = 1
		atmo.Parent = Lighting
	end
	ReplicatedStorage:SetAttribute("Night", false)
	updateSky()
end

---------------------------------------------------------------------------
-- Characters
---------------------------------------------------------------------------
local worldReady = false

local function waitForAppearance(player)
	if player:HasAppearanceLoaded() then
		return
	end
	local done = false
	local conn = player.CharacterAppearanceLoaded:Connect(function()
		done = true
	end)
	local t0 = os.clock()
	while not done and os.clock() - t0 < 4 do
		task.wait(0.1)
	end
	conn:Disconnect()
end

local function dressCharacter(player, char)
	local d = Data.get(player)
	if not d then
		return
	end
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then
		return
	end
	waitForAppearance(player)
	if char.Parent == nil then
		return
	end
	if d.morph > 0 and not Gear.ownsMorph(player, d, d.morph) then
		d.morph = 0
	end
	local m = Config.Morphs[d.morph]
	if m then
		if m.scale ~= 1 then
			pcall(function()
				char:ScaleTo(m.scale)
			end)
		end
		Gear.applyMorph(char, d.morph)
	end
	Gear.applyArmor(char, d.armor)
	Gear.applyStats(char, d, true)
	Gear.giveWeapon(player, d)
end

local function onCharacter(player, char)
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then
		return
	end
	hum.BreakJointsOnDeath = false
	hum.Died:Connect(function()
		notify(player, "You got knocked out! Waking up at camp...", Color3.fromRGB(255, 150, 150))
		task.delay(3, function()
			if player.Parent then
				player:LoadCharacter()
			end
		end)
	end)
	task.spawn(dressCharacter, player, char)
end

-- reload the character but keep it where it was (for morph changes)
local function reloadInPlace(player)
	local old = player.Character
	local cf = old and old:GetPivot()
	player:LoadCharacter()
	local char = player.Character
	if cf and char then
		char:PivotTo(cf)
	end
end

local started = {}
local function onPlayerAdded(player)
	if started[player] then
		return
	end
	started[player] = true
	local d = Data.load(player)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local gold = Instance.new("IntValue")
	gold.Name = "Gold"
	gold.Value = d.gold
	gold.Parent = ls
	local bones = Instance.new("IntValue")
	bones.Name = "Bones"
	bones.Value = Data.boneCount(d)
	bones.Parent = ls
	ls.Parent = player

	player.CharacterAdded:Connect(function(char)
		onCharacter(player, char)
	end)
	push(player)
	while not worldReady do
		task.wait(0.25)
	end
	if player.Parent then
		player:LoadCharacter()
		push(player)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(function(player)
	Data.release(player)
	started[player] = nil
	Gear.forget(player)
	Monsters.forget(player)
end)

game:BindToClose(function()
	for _, pl in ipairs(Players:GetPlayers()) do
		Data.save(pl)
	end
end)

---------------------------------------------------------------------------
-- Shops (gold for weapons and armor, Robux for morphs)
---------------------------------------------------------------------------
R.Shop.OnServerInvoke = function(player, action, id)
	local d = Data.get(player)
	if not d then
		return { ok = false, msg = "Still loading..." }
	end
	if type(action) ~= "string" or type(id) ~= "number" or id ~= id then
		return { ok = false, msg = "?" }
	end
	id = math.floor(id)
	local msg
	if action == "weapon" then
		local w = Config.Weapons[id]
		if not w then
			return { ok = false, msg = "?" }
		end
		if not d.weapons[id] then
			if d.gold < w.price then
				return { ok = false, msg = "You need " .. (w.price - d.gold) .. " more gold." }
			end
			d.gold = d.gold - w.price
			d.weapons[id] = true
			msg = "You bought the " .. w.name .. "!"
		else
			msg = "Equipped the " .. w.name .. "."
		end
		d.weapon = id
		Gear.giveWeapon(player, d)
	elseif action == "armor" then
		if id == 0 then
			d.armor = 0
			msg = "Took off your armor."
		else
			local a = Config.Armors[id]
			if not a then
				return { ok = false, msg = "?" }
			end
			if not d.armors[id] then
				if d.gold < a.price then
					return { ok = false, msg = "You need " .. (a.price - d.gold) .. " more gold." }
				end
				d.gold = d.gold - a.price
				d.armors[id] = true
				msg = "You bought " .. a.name .. "!"
			else
				msg = "Now wearing " .. a.name .. "."
			end
			d.armor = id
		end
		local char = player.Character
		if char then
			Gear.applyArmor(char, d.armor)
			Gear.applyStats(char, d, false)
		end
	elseif action == "morph" then
		if id == 0 then
			if d.morph ~= 0 then
				d.morph = 0
				task.spawn(reloadInPlace, player)
			end
			msg = "You're back to yourself."
		else
			local m = Config.Morphs[id]
			if not m then
				return { ok = false, msg = "?" }
			end
			if Gear.ownsMorph(player, d, id) then
				if d.morph ~= id then
					d.morph = id
					task.spawn(reloadInPlace, player)
				end
				msg = "You are now a " .. m.name .. "!"
			elseif m.reward then
				return { ok = false, msg = "Beat the Eternal Dragon to unlock this morph." }
			elseif m.passId == 0 then
				return { ok = false, msg = "This morph isn't for sale yet. (The game owner needs to make its Game Pass.)" }
			else
				MarketplaceService:PromptGamePassPurchase(player, m.passId)
				return { ok = true, msg = "Look for the Robux window to buy " .. m.name .. ".", data = snapshotFor(player) }
			end
		end
	else
		return { ok = false, msg = "?" }
	end
	push(player)
	return { ok = true, msg = msg, data = snapshotFor(player) }
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if not purchased then
		return
	end
	local id = Gear.morphIdForPass(passId)
	local d = Data.get(player)
	if id and d then
		Gear.markOwned(player, id)
		d.morph = id
		notify(player, "Thanks! You unlocked the " .. Config.Morphs[id].name .. " morph!", Color3.fromRGB(190, 140, 255))
		task.spawn(reloadInPlace, player)
		push(player)
	end
end)

R.Peaceful.OnServerEvent:Connect(function(player, on)
	local d = Data.get(player)
	if d and type(on) == "boolean" then
		d.peaceful = on
		notify(player, on and "Peaceful mode ON: roaming monsters leave you alone. Bosses still fight!" or "Peaceful mode OFF: monsters will hunt you!", Color3.fromRGB(170, 230, 255))
		push(player)
	end
end)

---------------------------------------------------------------------------
-- Combat
---------------------------------------------------------------------------
local lastAttack = {}

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function hitMonster(player, st, amount)
	local killed = Monsters.damage(st, amount, player)
	R.Popup:FireClient(player, st.root.Position + Vector3.new(0, st.root.Size.Y * 0.5 + 2, 0), tostring(amount), killed and Color3.fromRGB(255, 120, 60) or Color3.new(1, 1, 1))
end

local function shootBolt(player, from, dir, damage, color)
	local bolt = Instance.new("Part")
	bolt.Shape = Enum.PartType.Ball
	bolt.Size = Vector3.new(1.4, 1.4, 1.4)
	bolt.Material = Enum.Material.Neon
	bolt.Color = color
	bolt.Anchored = true
	bolt.CanCollide = false
	bolt.CanQuery = false
	bolt.CanTouch = false
	bolt.CFrame = CFrame.new(from)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 10
	light.Parent = bolt
	bolt.Parent = workspace:FindFirstChild("Effects") or workspace
	task.spawn(function()
		local pos = from
		local travelled = 0
		while travelled < 95 do
			local dt = RunService.Heartbeat:Wait()
			local step = dir * 110 * dt
			pos = pos + step
			travelled = travelled + step.Magnitude
			bolt.CFrame = CFrame.new(pos)
			local hits = Monsters.near(pos, 2)
			if #hits > 0 then
				hitMonster(player, hits[1], damage)
				Monsters.burst(pos, 4, color)
				break
			end
		end
		bolt:Destroy()
	end)
end

R.Attack.OnServerEvent:Connect(function(player, moveIndex, aim)
	if type(moveIndex) ~= "number" or moveIndex ~= moveIndex then
		return
	end
	local d = Data.get(player)
	local char = player.Character
	if not (d and char) then
		return
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	local tool = char:FindFirstChildOfClass("Tool")
	if not (hum and root and tool and hum.Health > 0) then
		return
	end
	local w = Config.Weapons[d.weapon]
	local kind = Config.Kinds[w.kind]
	moveIndex = math.clamp(math.floor(moveIndex), 1, #kind.moves)
	local move = kind.moves[moveIndex]
	local dur = Config.MoveTime[move.anim] / kind.speed
	local t = os.clock()
	if t - (lastAttack[player] or 0) < dur * 0.7 then
		return
	end
	lastAttack[player] = t
	R.Swing:FireAllClients(player, move.anim, dur)
	local damage = w.damage * move.mult

	if kind.ranged then
		local dir = root.CFrame.LookVector
		if typeof(aim) == "Vector3" and aim.Magnitude > 0.01 and aim.Magnitude < 1e4 then
			dir = aim.Unit
		end
		local from = root.Position + Vector3.new(0, 1.5, 0) + dir * 3
		local spread = (move.anim == "cast3") and { -0.18, 0, 0.18 } or { 0 }
		task.delay(dur * 0.4, function()
			for _, a in ipairs(spread) do
				local rot = CFrame.Angles(0, a, 0):VectorToWorldSpace(dir)
				shootBolt(player, from, rot, math.floor(damage * (0.9 + math.random() * 0.2) + 0.5), w.color)
			end
		end)
		return
	end

	task.delay(dur * 0.4, function()
		if not root.Parent then
			return
		end
		local look = flat(root.CFrame.LookVector).Unit
		local around = (move.anim == "spin" or move.anim == "slam")
		local range = kind.range + ((move.anim == "slam") and 2 or 0)
		for _, st in ipairs(Monsters.near(root.Position, range + 2)) do
			local rel = flat(st.root.Position - root.Position)
			local radius = math.max(st.root.Size.X, st.root.Size.Z) * 0.5
			if rel.Magnitude - radius <= range then
				local facing = rel.Magnitude < 0.5 or rel.Unit:Dot(look) >= kind.arc
				if around or facing or rel.Magnitude - radius < 2 then
					hitMonster(player, st, math.floor(damage * (0.9 + math.random() * 0.2) + 0.5))
				end
			end
		end
	end)
end)

---------------------------------------------------------------------------
-- Bosses beaten
---------------------------------------------------------------------------
local function onBossDefeated(player, cfg)
	local d = Data.get(player)
	if not d then
		return
	end
	d.gold = d.gold + cfg.gold
	if cfg.id == 11 then
		d.dragon = d.dragon + 1
		notifyAll(player.DisplayName .. " defeated the ETERNAL DRAGON!", Color3.fromRGB(255, 120, 60))
		if d.dragon == 1 then
			notify(player, "You unlocked the Eternal Dragon morph! Visit the MORPHS shop.", Color3.fromRGB(255, 200, 90))
		end
		notify(player, "+" .. cfg.gold .. " gold!", Color3.fromRGB(255, 215, 70))
	elseif not d.bones[cfg.id] then
		d.bones[cfg.id] = true
		local n = Data.boneCount(d)
		notify(player, "You got the " .. cfg.name .. "'s BONE! (" .. n .. "/10)  +" .. cfg.gold .. " gold", Color3.fromRGB(255, 230, 160))
		if n >= #Config.Bosses then
			notify(player, "ALL 10 BONES! The Dragon Gate is open to you. Face the Eternal Dragon!", Color3.fromRGB(255, 120, 60))
		end
	else
		notify(player, "You beat the " .. cfg.name .. " again! +" .. cfg.gold .. " gold", Color3.fromRGB(255, 230, 160))
	end
	push(player)
end

---------------------------------------------------------------------------
-- Start up
---------------------------------------------------------------------------
setupLighting()
World.build(function(text)
	ReplicatedStorage:SetAttribute("LoadStatus", text)
end)

-- lair positions for the client's guide marker
for i, L in ipairs(World.Lairs) do
	ReplicatedStorage:SetAttribute("Lair" .. i, L.pos)
end

for kind, prompt in pairs(World.ShopPrompts) do
	prompt.Triggered:Connect(function(player)
		R.OpenShop:FireClient(player, kind)
	end)
end

Monsters.init({
	Data = Data,
	notify = notify,
	notifyNear = notifyNear,
	giveGold = giveGold,
	onBossDefeated = onBossDefeated,
	isNight = isNight,
})

worldReady = true
ReplicatedStorage:SetAttribute("LoadStatus", "Ready!")
ReplicatedStorage:SetAttribute("Ready", true)

-- day/night clock
RunService.Heartbeat:Connect(function(dt)
	cycle = (cycle + dt) % (Config.DayLength + Config.NightLength)
end)
task.spawn(function()
	while true do
		updateSky()
		task.wait(0.5)
	end
end)

-- Dragon Gate: only players with all 10 bones may enter the volcano
task.spawn(function()
	local D = World.Lairs[11]
	local center = Vector3.new(D.x, 0, D.z)
	local out = flat(-center).Unit
	while true do
		task.wait(0.4)
		for _, pl in ipairs(Players:GetPlayers()) do
			local d = Data.get(pl)
			local char = pl.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if d and root and Data.boneCount(d) < #Config.Bosses then
				if flat(root.Position - center).Magnitude < World.DragonGateRadius then
					local spot = center + out * (World.DragonGateRadius + 25)
					local y = World.groundY(spot.X, spot.Z)
					char:PivotTo(CFrame.lookAt(Vector3.new(spot.X, y + 4, spot.Z), Vector3.new(0, y + 4, 0)))
					notify(pl, "The Dragon Gate pushes you back! You need all 10 bones (" .. Data.boneCount(d) .. "/10).", Color3.fromRGB(255, 140, 80))
				end
			end
		end
	end
end)

-- players who joined while the island was building
for _, pl in ipairs(Players:GetPlayers()) do
	if not started[pl] then
		task.spawn(onPlayerAdded, pl)
	end
end
