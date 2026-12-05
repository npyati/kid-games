-- Spells: what each spell in the MAGIC shop's spell book does when cast.
-- The client asks to cast (slot number + where it's aiming); the server
-- checks the spell is on your bar and off cooldown, then does the magic.
-- Moving spells (Wind Dash, Super Jump, Speed Boost) are done by the
-- player's own screen once the server says yes.

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Monsters = require(script.Parent:WaitForChild("Monsters"))
local World = require(script.Parent:WaitForChild("World"))

local Spells = {}

local ctx -- { Data, R (remotes), notify, popup }
local cooldowns = {} -- [player] = { [spellId] = time it's ready again }

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function fxPart(props, life)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	for k, v in pairs(props) do
		p[k] = v
	end
	p.Parent = workspace:FindFirstChild("Effects") or workspace
	if life then
		Debris:AddItem(p, life)
	end
	return p
end

local function hit(player, st, amount)
	if st.dead then
		return
	end
	local killed = Monsters.damage(st, amount, player)
	ctx.popup(player, st.root.Position + Vector3.new(0, st.root.Size.Y * 0.5 + 2, 0), tostring(amount), killed and Color3.fromRGB(255, 120, 60) or Color3.fromRGB(200, 220, 255))
end

local function hitArea(player, center, radius, amount)
	for _, st in ipairs(Monsters.near(center, radius)) do
		hit(player, st, amount)
	end
end

-- spell damage grows with your weapon
local function power(d, spell)
	local w = Config.Weapons[d.weapon] or Config.Weapons[1]
	return math.max(10, w.damage) * spell.power
end

local function vary(x)
	return math.floor(x * (0.9 + math.random() * 0.2) + 0.5)
end

---------------------------------------------------------------------------
local CAST = {}

CAST["Fireball"] = function(player, d, spell, root, aim)
	local dir = (aim - root.Position)
	dir = dir.Magnitude > 0.1 and dir.Unit or root.CFrame.LookVector
	local pos = root.Position + Vector3.new(0, 1.5, 0) + dir * 3
	local ball = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.new(2.6, 2.6, 2.6), CFrame = CFrame.new(pos), Color = spell.color })
	local fire = Instance.new("Fire")
	fire.Size = 5
	fire.Heat = 6
	fire.Parent = ball
	local light = Instance.new("PointLight")
	light.Color = spell.color
	light.Range = 16
	light.Parent = ball
	local dmg = power(d, spell)
	task.spawn(function()
		local travelled = 0
		while travelled < 110 do
			local dt = RunService.Heartbeat:Wait()
			local step = dir * 95 * dt
			pos = pos + step
			travelled = travelled + step.Magnitude
			ball.CFrame = CFrame.new(pos)
			local ground = World.groundY(pos.X, pos.Z)
			if #Monsters.near(pos, 2.5) > 0 or pos.Y < ground + 0.5 then
				break
			end
		end
		Monsters.burst(pos, 9, spell.color)
		hitArea(player, pos, 9, vary(dmg))
		ball:Destroy()
	end)
end

CAST["Healing Light"] = function(player, d, spell, root)
	local hum = root.Parent:FindFirstChildOfClass("Humanoid")
	if hum then
		local amount = math.floor(hum.MaxHealth * 0.4)
		hum.Health = math.min(hum.MaxHealth, hum.Health + amount)
		ctx.popup(player, root.Position + Vector3.new(0, 4, 0), "+" .. amount, spell.color)
	end
	Monsters.burst(root.Position, 7, spell.color)
	local col = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(14, 6, 6), CFrame = CFrame.new(root.Position + Vector3.new(0, 4, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = spell.color, Transparency = 0.5 }, 0.8)
	TweenService:Create(col, TweenInfo.new(0.8), { Transparency = 1, Size = Vector3.new(18, 1, 1) }):Play()
end

CAST["Ice Blast"] = function(player, d, spell, root)
	local r = 18
	local ring = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 4, 4), CFrame = CFrame.new(root.Position - Vector3.new(0, 2.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = spell.color, Transparency = 0.2 }, 0.6)
	TweenService:Create(ring, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.6, r * 2, r * 2), Transparency = 1 }):Play()
	local dmg = power(d, spell)
	for _, st in ipairs(Monsters.near(root.Position, r)) do
		hit(player, st, vary(dmg))
		Monsters.freeze(st, 3.5)
	end
end

CAST["Lightning Strike"] = function(player, d, spell, root)
	local targets = Monsters.near(root.Position, 45)
	table.sort(targets, function(a, b)
		return (a.root.Position - root.Position).Magnitude < (b.root.Position - root.Position).Magnitude
	end)
	local dmg = power(d, spell)
	for i = 1, math.min(4, #targets) do
		local st = targets[i]
		local top = st.root.Position + Vector3.new(0, 60, 0)
		local bolt = fxPart({ Size = Vector3.new(1.2, 60, 1.2), CFrame = CFrame.new((top + st.root.Position) / 2), Color = spell.color }, 0.25)
		local _ = bolt
		Monsters.burst(st.root.Position, 5, spell.color)
		hit(player, st, vary(dmg))
	end
	if #targets == 0 then
		local spot = root.Position + root.CFrame.LookVector * 15
		fxPart({ Size = Vector3.new(1.2, 60, 1.2), CFrame = CFrame.new(spot + Vector3.new(0, 30, 0)), Color = spell.color }, 0.25)
	end
end

CAST["Stone Shield"] = function(player, d, spell, root)
	local char = root.Parent
	char:SetAttribute("ShieldUntil", workspace:GetServerTimeNow() + 6)
	local bubble = Instance.new("Part")
	bubble.Shape = Enum.PartType.Ball
	bubble.Size = Vector3.new(9, 9, 9)
	bubble.Material = Enum.Material.ForceField
	bubble.Color = spell.color
	bubble.CanCollide = false
	bubble.CanQuery = false
	bubble.CanTouch = false
	bubble.Massless = true
	bubble.CastShadow = false
	bubble.CFrame = root.CFrame
	local w = Instance.new("WeldConstraint")
	w.Part0 = root
	w.Part1 = bubble
	w.Parent = bubble
	bubble.Parent = char
	Debris:AddItem(bubble, 6)
end

CAST["Poison Cloud"] = function(player, d, spell, root)
	local center = root.Position
	local r = 14
	local cloud = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.new(r * 2, r * 2, r * 2), CFrame = CFrame.new(center), Color = spell.color, Material = Enum.Material.SmoothPlastic, Transparency = 0.7 }, 6.2)
	local _ = cloud
	local dmg = power(d, spell)
	task.spawn(function()
		for _ = 1, 12 do
			task.wait(0.5)
			hitArea(player, center, r, vary(dmg))
		end
	end)
end

CAST["Meteor"] = function(player, d, spell, root, aim)
	local spot = aim
	if flat(spot - root.Position).Magnitude > 80 then
		spot = root.Position + flat(spot - root.Position).Unit * 80
	end
	local gy = World.groundY(spot.X, spot.Z)
	spot = Vector3.new(spot.X, gy, spot.Z)
	local r = 14
	fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, r * 2, r * 2), CFrame = CFrame.new(spot + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 160, 60), Transparency = 0.55 }, 1.2)
	local rock = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.new(8, 8, 8), CFrame = CFrame.new(spot + Vector3.new(30, 90, 0)), Color = Color3.fromRGB(90, 40, 20), Material = Enum.Material.CrackedLava }, 1.3)
	local fire = Instance.new("Fire")
	fire.Size = 14
	fire.Parent = rock
	TweenService:Create(rock, TweenInfo.new(1.0, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(spot + Vector3.new(0, 2, 0)) }):Play()
	local dmg = power(d, spell)
	task.delay(1.0, function()
		Monsters.burst(spot + Vector3.new(0, 2, 0), r, Color3.fromRGB(255, 140, 50))
		hitArea(player, spot + Vector3.new(0, 2, 0), r, vary(dmg))
	end)
end

CAST["Dragon's Breath"] = function(player, d, spell, root)
	local dmg = power(d, spell)
	task.spawn(function()
		for _ = 1, 8 do
			if not root.Parent then
				break
			end
			local look = flat(root.CFrame.LookVector).Unit
			local from = root.Position + Vector3.new(0, 1.5, 0) + look * 2
			for k = 1, 3 do
				local side = Vector3.new(-look.Z, 0, look.X) * (math.random() - 0.5) * 8
				local p = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), CFrame = CFrame.new(from), Color = Color3.fromRGB(255, 120 + k * 30, 30) }, 0.6)
				TweenService:Create(p, TweenInfo.new(0.5), { CFrame = CFrame.new(from + look * 24 + side), Size = Vector3.new(6, 6, 6), Transparency = 0.7 }):Play()
			end
			for _, st in ipairs(Monsters.near(root.Position, 26)) do
				local rel = flat(st.root.Position - root.Position)
				if rel.Magnitude < 3 or rel.Unit:Dot(look) > 0.55 then
					hit(player, st, vary(dmg))
				end
			end
			task.wait(0.3)
		end
	end)
end

-- these move the player, which their own screen does
local MOVE_SPELLS = { ["Wind Dash"] = true, ["Super Jump"] = true, ["Speed Boost"] = true }

---------------------------------------------------------------------------
function Spells.cast(player, slot, aim)
	local d = ctx.Data.get(player)
	if not d or type(slot) ~= "number" then
		return { ok = false }
	end
	slot = math.floor(slot)
	local id = d.slots[slot]
	local spell = id and Config.Spells[id]
	if not spell or not d.spells[id] then
		return { ok = false, msg = "No spell in that slot. Buy spells in the MAGIC shop." }
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (root and hum and hum.Health > 0) then
		return { ok = false }
	end
	cooldowns[player] = cooldowns[player] or {}
	local t = os.clock()
	local ready = cooldowns[player][id] or 0
	if t < ready - 0.2 then
		return { ok = false, wait = ready - t }
	end
	cooldowns[player][id] = t + spell.cooldown
	if typeof(aim) ~= "Vector3" or (aim - root.Position).Magnitude > 200 then
		aim = root.Position + root.CFrame.LookVector * 30
	end
	ctx.R.Swing:FireAllClients(player, "cast", 0.5)
	if not MOVE_SPELLS[spell.name] then
		local f = CAST[spell.name]
		if f then
			local ok, err = pcall(f, player, d, spell, root, aim)
			if not ok then
				warn("[Bone Hunters] spell " .. spell.name .. " failed: " .. tostring(err))
			end
		end
	end
	return { ok = true, id = id, cooldown = spell.cooldown, move = MOVE_SPELLS[spell.name] and spell.name or nil }
end

-- the spell book: buy a spell, or put it on / take it off your spell bar
function Spells.shop(player, d, id)
	local spell = Config.Spells[id]
	if not spell then
		return { ok = false, msg = "?" }
	end
	local msg
	if not d.spells[id] then
		if d.gold < spell.price then
			return { ok = false, msg = "You need " .. (spell.price - d.gold) .. " more gold." }
		end
		d.gold = d.gold - spell.price
		d.spells[id] = true
		msg = "You learned " .. spell.name .. "!"
		-- put it on the bar if there's room
		for i = 1, Config.SpellSlots do
			if d.slots[i] == 0 then
				d.slots[i] = id
				msg = msg .. " It's on key " .. Config.SpellKeys[i] .. "."
				break
			end
		end
		return { ok = true, msg = msg }
	end
	for i = 1, Config.SpellSlots do
		if d.slots[i] == id then
			d.slots[i] = 0
			return { ok = true, msg = spell.name .. " taken off your spell bar." }
		end
	end
	for i = 1, Config.SpellSlots do
		if d.slots[i] == 0 then
			d.slots[i] = id
			return { ok = true, msg = spell.name .. " is on key " .. Config.SpellKeys[i] .. "." }
		end
	end
	return { ok = false, msg = "Your spell bar is full. Take a spell off first." }
end

function Spells.forget(player)
	cooldowns[player] = nil
end

function Spells.init(c)
	ctx = c
end

return Spells
