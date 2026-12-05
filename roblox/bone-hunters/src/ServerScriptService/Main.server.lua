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
local Spells = require(script.Parent:WaitForChild("Spells"))

Players.CharacterAutoLoads = false
-- Shift is the sprint key, so turn off Roblox's Shift Lock
pcall(function()
	game:GetService("StarterPlayer").EnableMouseLockOption = false
end)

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
	Sprint = remote("RemoteEvent", "Sprint"), -- client -> server: I started/stopped sprinting
	Shop = remote("RemoteFunction", "Shop"), -- client -> server: buy / equip
	Cast = remote("RemoteFunction", "Cast"), -- client -> server: cast the spell in a slot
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
		local info = TweenInfo.new(8)
		local cc = Lighting:FindFirstChild("BoneHuntersColor")
		local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
		if night then
			TweenService:Create(Lighting, info, { OutdoorAmbient = Color3.fromRGB(70, 75, 120), Ambient = Color3.fromRGB(35, 35, 60), Brightness = 1.2 }):Play()
			if cc then
				TweenService:Create(cc, info, { TintColor = Color3.fromRGB(190, 200, 255), Saturation = -0.1, Contrast = 0.12 }):Play()
			end
			if atmo then
				TweenService:Create(atmo, info, { Color = Color3.fromRGB(60, 70, 120), Decay = Color3.fromRGB(30, 30, 70) }):Play() -- each screen sets the fog thickness itself
			end
		else
			TweenService:Create(Lighting, info, { OutdoorAmbient = Color3.fromRGB(135, 135, 140), Ambient = Color3.fromRGB(80, 80, 90), Brightness = 2.6 }):Play()
			if cc then
				TweenService:Create(cc, info, { TintColor = Color3.fromRGB(255, 250, 240), Saturation = 0.12, Contrast = 0.08 }):Play()
			end
			if atmo then
				TweenService:Create(atmo, info, { Color = Color3.fromRGB(200, 215, 235), Decay = Color3.fromRGB(110, 120, 150) }):Play()
			end
		end
		Monsters.setNight(night)
	end
	ReplicatedStorage:SetAttribute("Clock", clock)
end

-- Make it look as good as Roblox allows: soft shadows, glow, sun rays,
-- clouds, stars, a gentle color grade and swaying grass.
local function effect(class, name, props)
	local e = Lighting:FindFirstChild(name) or Instance.new(class)
	e.Name = name
	for k, v in pairs(props) do
		e[k] = v
	end
	e.Parent = Lighting
	return e
end

local function setupLighting()
	Lighting.Brightness = 2.6
	Lighting.OutdoorAmbient = Color3.fromRGB(135, 135, 140)
	Lighting.Ambient = Color3.fromRGB(80, 80, 90)
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.25
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	Lighting.GeographicLatitude = 35
	pcall(function()
		Lighting.Technology = Enum.Technology.Future -- only works if Studio allows it; see README
	end)
	for _, a in ipairs(Lighting:GetChildren()) do
		if a:IsA("Atmosphere") then
			a:Destroy()
		end
	end
	effect("Atmosphere", "BoneHuntersAtmosphere", { Density = 0.28, Offset = 0.1, Color = Color3.fromRGB(200, 215, 235), Decay = Color3.fromRGB(110, 120, 150), Glare = 0.4, Haze = 1.2 })
	effect("Sky", "BoneHuntersSky", { StarCount = 4000, CelestialBodiesShown = true, SunAngularSize = 14, MoonAngularSize = 9 })
	effect("BloomEffect", "BoneHuntersBloom", { Intensity = 0.6, Size = 28, Threshold = 1.6 })
	effect("SunRaysEffect", "BoneHuntersSunRays", { Intensity = 0.06, Spread = 0.7 })
	effect("ColorCorrectionEffect", "BoneHuntersColor", { TintColor = Color3.fromRGB(255, 250, 240), Saturation = 0.12, Contrast = 0.08, Brightness = 0.02 })
	effect("DepthOfFieldEffect", "BoneHuntersDepth", { FarIntensity = 0.12, FocusDistance = 150, InFocusRadius = 50, NearIntensity = 0 })
	local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	clouds.Cover = 0.55
	clouds.Density = 0.6
	clouds.Color = Color3.fromRGB(255, 255, 255)
	clouds.Parent = workspace.Terrain
	pcall(function()
		workspace.Terrain.Decoration = true -- grass blades that sway in the wind
	end)
	workspace.Terrain.WaterColor = Color3.fromRGB(40, 130, 160)
	workspace.Terrain.WaterTransparency = 0.6
	workspace.Terrain.WaterReflectance = 0.6
	workspace.Terrain.WaterWaveSize = 0.2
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
	player.DevEnableMouseLock = false -- Shift is for sprinting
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
	Spells.forget(player)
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
	elseif action == "spell" then
		local res = Spells.shop(player, d, id)
		push(player)
		res.data = snapshotFor(player)
		return res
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

-- everyone's screen shows the sprint pose, so put it on the character
R.Sprint.OnServerEvent:Connect(function(player, on)
	local char = player.Character
	if char and type(on) == "boolean" then
		char:SetAttribute("Sprinting", on)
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

	task.delay(dur * 0.5, function() -- the moment the blade comes through
		if not root.Parent then
			return
		end
		local look = flat(root.CFrame.LookVector).Unit
		-- the side slice sweeps wide; the chop hits straight ahead
		local around = false
		local range = kind.range
		local arc = kind.arc
		if move.anim == "slashSide" then
			arc = math.min(arc, -0.2)
		elseif move.anim == "chop" then
			arc = math.max(arc, 0.35)
		end
		for _, st in ipairs(Monsters.near(root.Position, range + 2)) do
			local rel = flat(st.root.Position - root.Position)
			local radius = math.max(st.root.Size.X, st.root.Size.Z) * 0.5
			if rel.Magnitude - radius <= range then
				local facing = rel.Magnitude < 0.5 or rel.Unit:Dot(look) >= arc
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
			notify(player, "You unlocked the Eternal Dragon morph! Visit the MAGIC shop.", Color3.fromRGB(255, 200, 90))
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

-- treasure chests: gold (more far away, lots in golden ones). Each player
-- can empty each chest once every 4 minutes, so brothers and sisters each get
-- their own. A lair's golden chest opens once you've beaten that boss.
local REFILL = 240
for _, c in ipairs(World.Chests) do
	c.openedBy = {}
	c.prompt.Triggered:Connect(function(player)
		local d = Data.get(player)
		if not d then
			return
		end
		if c.lair then
			local beaten = (c.lair == 11) and d.dragon > 0 or d.bones[c.lair]
			if not beaten then
				local who = (c.lair == 11) and Config.Dragon.name or Config.Bosses[c.lair].name
				notify(player, "This chest is sealed. Beat the " .. who .. " first!", Color3.fromRGB(255, 160, 120))
				return
			end
		end
		local t = os.clock()
		local ready = c.openedBy[player]
		if ready and t < ready then
			notify(player, "You already emptied this chest. It refills in " .. math.ceil((ready - t) / 60) .. " min.", Color3.fromRGB(200, 200, 220))
			return
		end
		c.openedBy[player] = t + REFILL
		local level = Config.levelAt(c.pos)
		local gold = Config.nice(60 * Config.LevelGold ^ (level - 1) * (0.8 + math.random() * 0.5) * (c.golden and 5 or 1))
		d.gold = d.gold + gold
		d.chests = d.chests + 1
		-- the lid pops open, then shuts again for the next person
		for _, lp in ipairs(c.lidParts) do
			TweenService:Create(lp.part, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = lp.open }):Play()
		end
		task.delay(2.5, function()
			for _, lp in ipairs(c.lidParts) do
				TweenService:Create(lp.part, TweenInfo.new(0.5), { CFrame = lp.closed }):Play()
			end
		end)
		R.Popup:FireClient(player, c.pos + Vector3.new(0, 4, 0), "+" .. gold .. " gold", Color3.fromRGB(255, 215, 70))
		if c.golden then
			notify(player, "GOLDEN CHEST! +" .. gold .. " gold", Color3.fromRGB(255, 215, 70))
		else
			notify(player, "You found a treasure chest! +" .. gold .. " gold", Color3.fromRGB(255, 230, 150))
		end
		push(player)
	end)
end

Players.PlayerRemoving:Connect(function(player)
	for _, c in ipairs(World.Chests) do
		c.openedBy[player] = nil
	end
end)

Monsters.init({
	Data = Data,
	notify = notify,
	notifyNear = notifyNear,
	giveGold = giveGold,
	onBossDefeated = onBossDefeated,
	isNight = isNight,
})

Spells.init({
	Data = Data,
	R = R,
	notify = notify,
	popup = function(player, pos, text, color)
		R.Popup:FireClient(player, pos, text, color)
	end,
})
R.Cast.OnServerInvoke = function(player, slot, aim)
	return Spells.cast(player, slot, aim)
end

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

-- Weather: clear most of the time, sometimes rain, now and then a storm.
-- Every screen draws the rain, lightning and darker skies itself.
ReplicatedStorage:SetAttribute("Weather", "clear")
task.spawn(function()
	while true do
		task.wait(math.random(150, 260))
		local r = math.random()
		local w = (r < 0.55 and "clear") or (r < 0.85 and "rain") or "storm"
		if w ~= ReplicatedStorage:GetAttribute("Weather") then
			ReplicatedStorage:SetAttribute("Weather", w)
			if w == "rain" then
				notifyAll("It's starting to rain.", Color3.fromRGB(170, 200, 230))
			elseif w == "storm" then
				notifyAll("A thunderstorm is rolling in!", Color3.fromRGB(200, 200, 255))
			else
				notifyAll("The sky is clearing up.", Color3.fromRGB(255, 240, 180))
			end
		end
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
