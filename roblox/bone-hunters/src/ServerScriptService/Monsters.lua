-- Monsters: spawning, chasing, attacking, tree-jumper ambushes and bosses.
-- Every attack has a short wind-up (and bosses show red warning areas)
-- so players can see it coming and dodge.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Models = require(script.Parent:WaitForChild("Models"))
local World = require(script.Parent:WaitForChild("World"))

local Monsters = {}

local ctx -- set in init: { Data, notify, giveGold, onBossDefeated, isNight }
local folder
local fxFolder
local list = {} -- [model] = state
local bosses = {} -- [lairIndex] = state

local MAX_MOBS = 24

local function now()
	return os.clock()
end

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

-- unanchor and give the physics back to the server (anchoring resets it)
local function release(root)
	root.Anchored = false
	pcall(function()
		root:SetNetworkOwner(nil)
	end)
end

---------------------------------------------------------------------------
-- Effects
---------------------------------------------------------------------------
local function fx(props, life)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		p[k] = v
	end
	p.Parent = fxFolder
	if life then
		Debris:AddItem(p, life)
	end
	return p
end

-- red circle on the ground that warns where something will hit
local function warnCircle(pos, radius, life)
	local y = World.groundY(pos.X, pos.Z)
	local p = fx({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, radius * 2, radius * 2), CFrame = CFrame.new(pos.X, y + 0.25, pos.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(255, 40, 40), Transparency = 0.55 }, life)
	return p
end

local function warnBox(cf, size, life)
	return fx({ Size = size, CFrame = cf, Color = Color3.fromRGB(255, 40, 40), Transparency = 0.55 }, life)
end

local function burst(pos, radius, color)
	local p = fx({ Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), CFrame = CFrame.new(pos), Color = color, Transparency = 0.3 }, 0.5)
	TweenService:Create(p, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(radius * 2, radius * 2, radius * 2), Transparency = 1 }):Play()
end
Monsters.burst = burst

---------------------------------------------------------------------------
-- Players as targets
---------------------------------------------------------------------------
local function playerRoot(player)
	local char = player.Character
	if not char then
		return nil
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then
		return root, hum
	end
	return nil
end

local function isPeaceful(player)
	local d = ctx.Data.get(player)
	return d and d.peaceful
end

-- nearest player in range. bossMode = bosses ignore Peaceful
local function nearestTarget(pos, range, bossMode)
	local best, bestD, bestRoot
	for _, pl in ipairs(Players:GetPlayers()) do
		local root = playerRoot(pl)
		if root and (bossMode or not isPeaceful(pl)) and not World.inCamp(root.Position, 2) then
			local d = (root.Position - pos).Magnitude
			if d < range and (not bestD or d < bestD) then
				best, bestD, bestRoot = pl, d, root
			end
		end
	end
	return best, bestD, bestRoot
end

local function hurt(player, amount, bossMode)
	local root, hum = playerRoot(player)
	if not root then
		return
	end
	if not bossMode and isPeaceful(player) then
		return
	end
	if World.inCamp(root.Position, 0) then
		return
	end
	-- Stone Shield spell: much less damage while it lasts
	local shield = root.Parent:GetAttribute("ShieldUntil")
	if shield and workspace:GetServerTimeNow() < shield then
		amount = amount * 0.3
	end
	hum:TakeDamage(math.floor(amount + 0.5))
end

local function hurtArea(center, radius, amount, bossMode, height)
	for _, pl in ipairs(Players:GetPlayers()) do
		local root = playerRoot(pl)
		if root then
			local dv = root.Position - center
			if flat(dv).Magnitude <= radius and math.abs(dv.Y) < (height or 14) then
				hurt(pl, amount, bossMode)
			end
		end
	end
end

---------------------------------------------------------------------------
-- Health bar over a monster
---------------------------------------------------------------------------
local function healthBar(model, root, label, isBoss)
	local g = Instance.new("BillboardGui")
	g.Name = "HealthBar"
	g.Size = isBoss and UDim2.fromOffset(220, 44) or UDim2.fromOffset(130, 34)
	g.StudsOffsetWorldSpace = Vector3.new(0, root.Size.Y * 0.5 + (isBoss and root.Size.Y * 0.6 or 2) + 1.5, 0)
	g.MaxDistance = isBoss and 160 or 90
	g.LightInfluence = 0
	g.Adornee = root
	g.Parent = root
	local name = Instance.new("TextLabel")
	name.Size = UDim2.fromScale(1, 0.55)
	name.BackgroundTransparency = 1
	name.TextScaled = true
	name.Font = Enum.Font.FredokaOne
	name.TextColor3 = isBoss and Color3.fromRGB(255, 200, 90) or Color3.new(1, 1, 1)
	name.TextStrokeTransparency = 0.3
	name.Text = label
	name.Parent = g
	local back = Instance.new("Frame")
	back.Position = UDim2.fromScale(0.05, 0.62)
	back.Size = UDim2.fromScale(0.9, 0.3)
	back.BackgroundColor3 = Color3.fromRGB(30, 20, 30)
	back.BorderSizePixel = 0
	back.Parent = g
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = back
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(230, 60, 60)
	fill.BorderSizePixel = 0
	fill.Parent = back
	local c2 = corner:Clone()
	c2.Parent = fill
	local hum = model:FindFirstChildOfClass("Humanoid")
	hum.HealthChanged:Connect(function(h)
		fill.Size = UDim2.fromScale(math.clamp(h / math.max(1, hum.MaxHealth), 0, 1), 1)
	end)
end

---------------------------------------------------------------------------
-- Spawning
---------------------------------------------------------------------------
local function setupHumanoid(hum)
	hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
end

local function place(model, root, pos)
	local rh = model:GetAttribute("RootHeight") or 3
	model:PivotTo(CFrame.new(pos + Vector3.new(0, rh + 0.3, 0)) * CFrame.Angles(0, math.random() * math.pi * 2, 0))
	model.Parent = folder
	root.RootPriority = 10
	pcall(function()
		root:SetNetworkOwner(nil)
	end)
end

function Monsters.spawnMob(typeName, pos, level, minionOf)
	local def = Config.Monsters[typeName]
	if not def then
		return nil
	end
	-- every monster is a little different in size; big ones are tougher
	local variant = minionOf and 1 or (0.85 + math.random() * 0.4)
	local model, p = Models.build(def.look, nil, variant)
	local hum = model:FindFirstChildOfClass("Humanoid")
	setupHumanoid(hum)
	local hp = math.floor(def.hp * Config.LevelHP ^ (level - 1) * variant * variant)
	hum.MaxHealth = hp
	hum.Health = hp
	hum.WalkSpeed = def.speed
	local title = (variant > 1.12 and "Big " or (variant < 0.92 and "Small " or "")) .. def.name
	model:SetAttribute("DisplayName", title)
	model:SetAttribute("Level", level)
	place(model, p.root, pos)
	healthBar(model, p.root, title .. "  Lv " .. level, false)
	local st = {
		model = model, root = p.root, hum = hum, def = def, type = typeName, level = level,
		dmg = def.dmg * Config.LevelDmg ^ (level - 1) * variant,
		gold = math.floor(def.gold * Config.LevelGold ^ (level - 1) * variant * variant),
		nextAttack = now() + 1, home = pos, nextWander = 0, damagers = {}, minionOf = minionOf,
		reach = def.range + p.root.Size.Z * 0.3,
	}
	list[model] = st
	return st
end

local function mobCount()
	local n = 0
	for _, st in pairs(list) do
		if not st.boss then
			n = n + 1
		end
	end
	return n
end

local function remove(st)
	list[st.model] = nil
	st.dead = true
	if st.model.Parent then
		st.model:Destroy()
	end
end

-- beaten: the client plays a fall-down animation, the body sinks a little,
-- then it fades away. (Werewolves at sunrise use the same thing.)
local function poof(st, color)
	st.dead = true
	list[st.model] = nil
	local root = st.root
	root.Anchored = true
	st.model:SetAttribute("DeadT", workspace:GetServerTimeNow())
	for _, d in ipairs(st.model:GetDescendants()) do
		if d:IsA("BillboardGui") then
			d.Enabled = false
		end
	end
	local hip = st.hum.HipHeight
	TweenService:Create(root, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = root.CFrame - Vector3.new(0, hip * 0.55, 0) }):Play()
	task.delay(0.8, function()
		if not st.model.Parent then
			return
		end
		burst(root.Position, 4 + root.Size.Y, color or Color3.fromRGB(255, 255, 200))
		for _, d in ipairs(st.model:GetDescendants()) do
			if d:IsA("BasePart") and d ~= root then
				TweenService:Create(d, TweenInfo.new(0.5), { Transparency = 1 }):Play()
			end
		end
	end)
	Debris:AddItem(st.model, 1.5)
end

---------------------------------------------------------------------------
-- Leaping (tree jumpers and bosses): an arc that ends where the player was
---------------------------------------------------------------------------
local function leapTo(st, target, duration, height, onLand)
	st.busy = true
	local root = st.root
	local from = root.Position
	local rh = st.model:GetAttribute("RootHeight") or 3
	local gy = World.groundY(target.X, target.Z)
	local to = Vector3.new(target.X, gy + rh, target.Z)
	local dir = flat(to - from)
	if dir.Magnitude < 0.1 then
		dir = Vector3.new(0, 0, -1)
	end
	root.Anchored = true
	local t0 = now()
	while true do
		local a = math.clamp((now() - t0) / duration, 0, 1)
		local pos = from:Lerp(to, a) + Vector3.new(0, 4 * height * a * (1 - a), 0)
		root.CFrame = CFrame.lookAt(pos, pos + dir.Unit)
		if a >= 1 or st.dead then
			break
		end
		RunService.Heartbeat:Wait()
	end
	if st.dead then
		return
	end
	release(root)
	if onLand then
		onLand(to)
	end
	st.busy = false
end

---------------------------------------------------------------------------
-- Regular monsters
---------------------------------------------------------------------------
local function attackAnim(st)
	st.model:SetAttribute("AttackT", workspace:GetServerTimeNow())
end

local function mobStep(st, t)
	if st.busy then
		return
	end
	if st.frozenUntil and t < st.frozenUntil then
		st.hum:MoveTo(st.root.Position)
		return
	end
	local pos = st.root.Position
	if pos.Y < -60 then
		remove(st)
		return
	end
	-- stay out of camp
	if World.inCamp(pos, 4) then
		local out = flat(pos).Magnitude > 0.1 and flat(pos).Unit or Vector3.new(1, 0, 0)
		st.hum:MoveTo(out * (Config.CampRadius + 25))
		return
	end
	local range = st.def.aggro
	if st.minionOf then
		range = 90
	end
	local target, dist, troot = nearestTarget(pos, range, st.minionOf ~= nil)
	if target then
		if not st.spotted then
			-- the client shows a "!" over its head
			st.spotted = true
			st.model:SetAttribute("SpottedT", workspace:GetServerTimeNow())
			st.nextPounce = t + 1
		end
		if dist > st.reach then
			-- run to where the player is heading, not where they were
			local v = troot.AssemblyLinearVelocity
			local lead = math.clamp(dist / 40, 0, 0.6)
			local goal = troot.Position + Vector3.new(v.X, 0, v.Z) * lead
			-- now and then a quick pounce dash when close
			if dist < 24 and dist > st.reach + 3 and t >= (st.nextPounce or 0) then
				st.nextPounce = t + 4 + math.random() * 3
				st.pounceUntil = t + 0.9
			end
			local pouncing = st.pounceUntil and t < st.pounceUntil
			st.hum.WalkSpeed = pouncing and st.def.speed * 1.6 or st.def.speed
			st.hum:MoveTo(goal)
		elseif t >= st.nextAttack then
			st.hum.WalkSpeed = st.def.speed
			st.nextAttack = t + st.def.cooldown
			st.hum:MoveTo(pos)
			st.root.CFrame = CFrame.lookAt(pos, Vector3.new(troot.Position.X, pos.Y, troot.Position.Z))
			attackAnim(st)
			task.delay(0.4, function()
				if st.dead then
					return
				end
				local r2 = playerRoot(target)
				if r2 and (r2.Position - st.root.Position).Magnitude <= st.reach + 2.5 then
					hurt(target, st.dmg, st.minionOf ~= nil)
				end
			end)
		end
	else
		if st.spotted then
			st.spotted = false
			st.pounceUntil = nil
			st.hum.WalkSpeed = st.def.speed * 0.5 -- stroll when nobody's around
		end
		if t < st.nextWander then
			return
		end
		st.hum.WalkSpeed = st.def.speed * 0.5
		st.nextWander = t + math.random(3, 7)
		local a = math.random() * math.pi * 2
		local goal = st.home + Vector3.new(math.cos(a) * 20, 0, math.sin(a) * 20)
		if not World.inCamp(goal, 10) then
			st.hum:MoveTo(goal)
		end
	end
end

---------------------------------------------------------------------------
-- Bosses
---------------------------------------------------------------------------
local function bossReach(st)
	return 5 + st.root.Size.X * 0.6
end

local THEME_SHOT = {
	rock = Color3.fromRGB(120, 115, 110), forest = Color3.fromRGB(110, 85, 50), dark = Color3.fromRGB(150, 70, 255),
	swamp = Color3.fromRGB(90, 140, 40), desert = Color3.fromRGB(255, 120, 30), snow = Color3.fromRGB(160, 230, 255),
	storm = Color3.fromRGB(140, 210, 255), volcano = Color3.fromRGB(255, 90, 20),
}

local ATTACKS = {}

function ATTACKS.slam(st)
	local r = 9 + st.root.Size.X * 0.9
	local pos = st.root.Position
	st.hum:MoveTo(pos)
	warnCircle(pos, r, 1.2)
	task.wait(0.65) -- the slam animation lands as the red circle goes off
	if st.dead then return end
	attackAnim(st)
	task.wait(0.45)
	if st.dead then return end
	burst(Vector3.new(pos.X, pos.Y - 2, pos.Z), r, Color3.fromRGB(255, 200, 120))
	hurtArea(pos, r, st.dmg * 1.2, true, 16 + st.root.Size.Y)
end

function ATTACKS.charge(st, target, troot)
	local pos = st.root.Position
	local dir = flat(troot.Position - pos)
	if dir.Magnitude < 1 then return end
	dir = dir.Unit
	local len = 50
	local w = st.root.Size.X + 4
	st.hum:MoveTo(pos)
	local mid = pos + dir * (len / 2)
	local gy = World.groundY(mid.X, mid.Z)
	warnBox(CFrame.lookAt(Vector3.new(mid.X, gy + 0.3, mid.Z), Vector3.new(mid.X, gy + 0.3, mid.Z) + dir), Vector3.new(w, 0.3, len), 1.0)
	st.root.CFrame = CFrame.lookAt(pos, pos + dir)
	task.wait(0.9)
	if st.dead then return end
	attackAnim(st)
	local hit = {}
	st.root.Anchored = true
	local t0 = now()
	local dur = 0.6
	local rh = st.model:GetAttribute("RootHeight") or 3
	while true do
		local a = math.clamp((now() - t0) / dur, 0, 1)
		local p = pos + dir * (len * a)
		local y = World.groundY(p.X, p.Z) + rh
		st.root.CFrame = CFrame.lookAt(Vector3.new(p.X, y, p.Z), Vector3.new(p.X, y, p.Z) + dir)
		for _, pl in ipairs(Players:GetPlayers()) do
			local r = playerRoot(pl)
			if r and not hit[pl] and flat(r.Position - st.root.Position).Magnitude < w / 2 + 3 then
				hit[pl] = true
				hurt(pl, st.dmg * 1.3, true)
			end
		end
		if a >= 1 or st.dead then
			break
		end
		RunService.Heartbeat:Wait()
	end
	if not st.dead then
		release(st.root)
	end
end

local function dropShot(st, spot, color, radius)
	warnCircle(spot, radius, 1.5)
	local gy = World.groundY(spot.X, spot.Z)
	task.delay(0.4, function()
		local isBolt = st.cfg.theme == "storm"
		local p
		if isBolt then
			task.wait(0.9)
			p = fx({ Size = Vector3.new(1.5, 80, 1.5), CFrame = CFrame.new(spot.X, gy + 40, spot.Z), Color = color, Transparency = 0.1 }, 0.25)
		else
			p = fx({ Shape = Enum.PartType.Ball, Size = Vector3.new(4, 4, 4), CFrame = CFrame.new(spot.X, gy + 70, spot.Z), Color = color }, 1.2)
			local fire
			if st.cfg.theme == "volcano" or st.cfg.theme == "desert" then
				fire = Instance.new("Fire")
				fire.Size = 6
				fire.Parent = p
			end
			TweenService:Create(p, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(spot.X, gy + 1, spot.Z) }):Play()
			task.wait(0.9)
		end
		if st.dead and not isBolt then
			return
		end
		burst(Vector3.new(spot.X, gy + 1, spot.Z), radius, color)
		hurtArea(Vector3.new(spot.X, gy + 2, spot.Z), radius, st.dmg * 0.9, true)
	end)
end

function ATTACKS.volley(st)
	local color = THEME_SHOT[st.cfg.theme] or Color3.fromRGB(255, 120, 40)
	attackAnim(st)
	st.hum:MoveTo(st.root.Position)
	local count = 3 + math.floor(st.cfg.level / 3)
	local spots = {}
	for _, pl in ipairs(Players:GetPlayers()) do
		local r = playerRoot(pl)
		if r and (r.Position - st.home).Magnitude < 90 then
			table.insert(spots, r.Position)
		end
	end
	for i = 1, count do
		local base = spots[((i - 1) % math.max(1, #spots)) + 1] or st.root.Position
		local off = i <= #spots and Vector3.new() or Vector3.new(math.random(-14, 14), 0, math.random(-14, 14))
		dropShot(st, base + off, color, 6)
		task.wait(0.25)
	end
	task.wait(0.8)
end

function ATTACKS.summon(st)
	local alive = 0
	for _, m in pairs(list) do
		if m.minionOf == st then
			alive = alive + 1
		end
	end
	if alive >= 4 or not st.cfg.minion then
		return ATTACKS.slam(st)
	end
	attackAnim(st)
	st.hum:MoveTo(st.root.Position)
	ctx.notifyNear(st.home, 120, st.cfg.name .. " calls for help!")
	for i = 1, 3 do
		local a = math.random() * math.pi * 2
		local p = st.root.Position + Vector3.new(math.cos(a) * 12, 0, math.sin(a) * 12)
		local gy = World.groundY(p.X, p.Z)
		burst(Vector3.new(p.X, gy + 2, p.Z), 4, Color3.fromRGB(255, 255, 255))
		Monsters.spawnMob(st.cfg.minion, Vector3.new(p.X, gy, p.Z), math.max(1, st.cfg.level), st)
	end
	task.wait(0.8)
end

function ATTACKS.leap(st, target, troot)
	local spot = troot.Position
	local r = 8 + st.root.Size.X * 0.6
	warnCircle(spot, r, 1.4)
	attackAnim(st)
	leapTo(st, spot, 1.1, 18 + st.root.Size.Y, function(landed)
		burst(landed, r, Color3.fromRGB(255, 220, 150))
		hurtArea(landed, r, st.dmg * 1.2, true)
	end)
	st.busy = true -- leapTo clears it; the attack runner clears it at the end
end

function ATTACKS.breath(st, target, troot)
	local pos = st.root.Position
	local dir = flat(troot.Position - pos)
	if dir.Magnitude < 1 then return end
	dir = dir.Unit
	st.hum:MoveTo(pos)
	st.root.CFrame = CFrame.lookAt(pos, pos + dir)
	local len, w = 55, 30
	local mid = pos + dir * (len / 2 + st.root.Size.Z * 0.3)
	local gy = World.groundY(mid.X, mid.Z)
	warnBox(CFrame.lookAt(Vector3.new(mid.X, gy + 0.3, mid.Z), Vector3.new(mid.X, gy + 0.3, mid.Z) + dir), Vector3.new(w, 0.3, len), 1.2)
	task.wait(0.65)
	if st.dead then return end
	attackAnim(st)
	task.wait(0.45)
	if st.dead then return end
	-- fire balls streaming forward
	for k = 1, 10 do
		local start = pos + dir * (st.root.Size.Z * 0.5) + Vector3.new(0, 4, 0)
		local side = Vector3.new(-dir.Z, 0, dir.X) * math.random(-10, 10)
		local p = fx({ Shape = Enum.PartType.Ball, Size = Vector3.new(4, 4, 4), CFrame = CFrame.new(start), Color = Color3.fromRGB(255, 120 + k * 10, 30) }, 0.7)
		TweenService:Create(p, TweenInfo.new(0.6), { CFrame = CFrame.new(start + dir * len + side + Vector3.new(0, -4, 0)), Size = Vector3.new(9, 9, 9), Transparency = 0.6 }):Play()
		task.wait(0.04)
	end
	for _, pl in ipairs(Players:GetPlayers()) do
		local r = playerRoot(pl)
		if r then
			local rel = flat(r.Position - pos)
			local along = rel:Dot(dir)
			local across = math.abs(rel:Dot(Vector3.new(-dir.Z, 0, dir.X)))
			if along > 0 and along < len + st.root.Size.Z * 0.5 and across < w / 2 + 2 then
				hurt(pl, st.dmg * 1.3, true)
			end
		end
	end
	task.wait(0.4)
end

-- the dragon flies up and rains fire, once, at half health
local function dragonFlight(st)
	st.busy = true
	ctx.notifyNear(st.home, 200, "The Eternal Dragon takes to the sky!")
	local root = st.root
	root.Anchored = true
	local base = root.Position
	local up = base + Vector3.new(0, 35, 0)
	local t0 = now()
	while now() - t0 < 1.2 and not st.dead do
		local a = (now() - t0) / 1.2
		root.CFrame = CFrame.new(base:Lerp(up, a)) * (root.CFrame - root.CFrame.Position)
		RunService.Heartbeat:Wait()
	end
	st.model:SetAttribute("Flying", true)
	local t1 = now()
	local nextShot = 0
	while now() - t1 < 9 and not st.dead do
		local a = (now() - t1) / 9 * math.pi * 2
		local p = st.home + Vector3.new(math.cos(a) * 28, 35, math.sin(a) * 28)
		local look = st.home + Vector3.new(math.cos(a + 0.3) * 28, 35, math.sin(a + 0.3) * 28)
		root.CFrame = CFrame.lookAt(Vector3.new(p.X, st.home.Y + 35, p.Z), Vector3.new(look.X, st.home.Y + 35, look.Z))
		if now() >= nextShot then
			nextShot = now() + 1.2
			for _, pl in ipairs(Players:GetPlayers()) do
				local r = playerRoot(pl)
				if r and (r.Position - st.home).Magnitude < 100 then
					dropShot(st, r.Position, Color3.fromRGB(255, 90, 20), 7)
				end
			end
		end
		RunService.Heartbeat:Wait()
	end
	-- land in the middle
	local from = root.Position
	local rh = st.model:GetAttribute("RootHeight") or 3
	local to = Vector3.new(st.home.X, st.home.Y + rh, st.home.Z)
	t0 = now()
	while now() - t0 < 1.2 and not st.dead do
		local a = (now() - t0) / 1.2
		root.CFrame = CFrame.new(from:Lerp(to, a)) * (root.CFrame - root.CFrame.Position)
		RunService.Heartbeat:Wait()
	end
	st.model:SetAttribute("Flying", false)
	if not st.dead then
		release(root)
		burst(to, 20, Color3.fromRGB(255, 150, 60))
		hurtArea(to, 20, st.dmg, true)
	end
	st.busy = false
end

local function bossStep(st, t)
	if st.busy then
		return
	end
	if st.frozenUntil and t < st.frozenUntil then
		st.hum:MoveTo(st.root.Position)
		return
	end
	local pos = st.root.Position
	local target, dist, troot = nearestTarget(st.home, st.arena, true)
	local fromHome = flat(pos - st.home).Magnitude
	if not target then
		if fromHome > 6 then
			st.hum:MoveTo(st.home)
		end
		if t - (st.lastSeen or 0) > 6 and st.hum.Health < st.hum.MaxHealth then
			st.hum.Health = st.hum.MaxHealth
			st.damagers = {}
			st.flew = false
		end
		return
	end
	st.lastSeen = t
	dist = (troot.Position - pos).Magnitude
	if fromHome > st.arena then
		st.hum:MoveTo(st.home)
		return
	end
	-- dragon flight at half health
	if st.cfg.id == 11 and not st.flew and st.hum.Health < st.hum.MaxHealth * 0.5 then
		st.flew = true
		task.spawn(dragonFlight, st)
		return
	end
	if t >= st.nextSpecial then
		local enraged = st.hum.Health < st.hum.MaxHealth * 0.5
		st.nextSpecial = t + (enraged and 2.3 or 3.5) + math.random() * 1.2
		local name = st.cfg.attacks[math.random(1, #st.cfg.attacks)]
		st.busy = true
		task.spawn(function()
			local ok, err = pcall(ATTACKS[name], st, target, troot)
			if not ok then
				warn("[Bone Hunters] boss attack " .. name .. " failed: " .. tostring(err))
			end
			if not st.dead then
				if st.root.Anchored and not st.model:GetAttribute("Flying") then
					release(st.root)
				end
				st.busy = false
			end
		end)
		return
	end
	local reach = bossReach(st)
	if dist > reach then
		st.hum:MoveTo(troot.Position)
	elseif t >= st.nextAttack then
		st.nextAttack = t + 1.6
		st.hum:MoveTo(pos)
		st.root.CFrame = CFrame.lookAt(pos, Vector3.new(troot.Position.X, pos.Y, troot.Position.Z))
		attackAnim(st)
		task.delay(0.55, function()
			if st.dead then
				return
			end
			local r2 = playerRoot(target)
			if r2 and (r2.Position - st.root.Position).Magnitude <= reach + 3 then
				hurt(target, st.dmg, true)
			end
		end)
	end
end

function Monsters.spawnBoss(i)
	local L = World.Lairs[i]
	local cfg = L.boss
	local model, p = Models.build(cfg.look, cfg.scale)
	model.Name = cfg.name
	local hum = model:FindFirstChildOfClass("Humanoid")
	setupHumanoid(hum)
	hum.MaxHealth = cfg.hp
	hum.Health = cfg.hp
	hum.WalkSpeed = cfg.speed
	model:SetAttribute("DisplayName", cfg.name)
	model:SetAttribute("Boss", true)
	model:SetAttribute("BossId", cfg.id)
	place(model, p.root, L.pos)
	healthBar(model, p.root, cfg.name, true)
	local st = {
		model = model, root = p.root, hum = hum, cfg = cfg, boss = true, home = L.pos, arena = L.radius + 22,
		dmg = cfg.dmg, nextAttack = 0, nextSpecial = now() + 3, damagers = {}, lair = i,
	}
	list[model] = st
	bosses[i] = st
	return st
end

local function bossDied(st)
	local cfg = st.cfg
	for player in pairs(st.damagers) do
		if player.Parent then
			ctx.onBossDefeated(player, cfg)
		end
	end
	-- minions vanish too
	for _, m in pairs(list) do
		if m.minionOf == st then
			poof(m)
		end
	end
	poof(st, cfg.bone)
	local respawn = cfg.id == 11 and 300 or 180 -- bosses take a few minutes to come back
	task.delay(respawn, function()
		Monsters.spawnBoss(st.lair)
	end)
end

---------------------------------------------------------------------------
-- Damage from players
---------------------------------------------------------------------------
function Monsters.damage(st, amount, player)
	if st.dead then
		return false
	end
	st.damagers[player] = true
	local hum = st.hum
	hum.Health = math.max(0, hum.Health - amount)
	if hum.Health <= 0 then
		if st.boss then
			st.dead = true
			list[st.model] = nil
			bossDied(st)
		else
			poof(st)
			ctx.giveGold(player, st.gold, st.root.Position)
		end
		return true
	end
	-- getting hit knocks a monster back a little and makes it pause
	if not st.boss then
		st.nextAttack = math.max(st.nextAttack, now() + 0.25)
		local proot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if proot and not st.root.Anchored then
			local away = flat(st.root.Position - proot.Position)
			if away.Magnitude > 0.1 then
				-- let physics take over for a moment so the push really shows
				st.hum:ChangeState(Enum.HumanoidStateType.Physics)
				st.root.AssemblyLinearVelocity = away.Unit * 34 + Vector3.new(0, 12, 0)
				task.delay(0.3, function()
					if not st.dead and st.hum.Parent then
						st.hum:ChangeState(Enum.HumanoidStateType.GettingUp)
					end
				end)
			end
		end
	end
	return false
end

-- Ice Blast spell: frozen solid for a few seconds (bosses shake it off sooner)
function Monsters.freeze(st, seconds)
	if st.dead then
		return
	end
	local dur = st.boss and seconds * 0.4 or seconds
	st.frozenUntil = now() + dur
	st.hum:MoveTo(st.root.Position)
	local size = st.root.Size + Vector3.new(2, st.model:GetAttribute("RootHeight") or 3, 2)
	local ice = fx({ Size = size, CFrame = st.root.CFrame - Vector3.new(0, (st.model:GetAttribute("RootHeight") or 3) * 0.35, 0), Color = Color3.fromRGB(170, 225, 255),
		Material = Enum.Material.Ice, Transparency = 0.45 }, dur)
	local _ = ice
end

-- monsters whose body is within range of a point
function Monsters.near(pos, range)
	local out = {}
	for _, st in pairs(list) do
		if not st.dead then
			local d = (st.root.Position - pos).Magnitude - st.root.Size.Magnitude * 0.3
			if d <= range then
				table.insert(out, st)
			end
		end
	end
	return out
end

function Monsters.all()
	return list
end

---------------------------------------------------------------------------
-- Spawner: keeps a few monsters around each player outside camp
---------------------------------------------------------------------------
-- pick a monster that lives in this kind of land (see Config.Spawns)
local function pickType(level, theme)
	local zone = Config.Spawns[theme] or Config.Spawns.plains
	local options = ctx.isNight() and zone.night or zone.day
	local total = 0
	for _, o in ipairs(options) do
		local def = Config.Monsters[o[1]]
		if level >= (def.minLevel or 1) then
			total = total + o[2]
		end
	end
	if total <= 0 then
		return "goblin"
	end
	local r = math.random() * total
	for _, o in ipairs(options) do
		local def = Config.Monsters[o[1]]
		if level >= (def.minLevel or 1) then
			r = r - o[2]
			if r <= 0 then
				return o[1]
			end
		end
	end
	return options[1][1]
end

local function spawnAround(player, root)
	local pos = root.Position
	if World.inCamp(pos, 25) then
		return
	end
	local near = 0
	for _, st in pairs(list) do
		if not st.boss and not st.minionOf and (st.root.Position - pos).Magnitude < 150 then
			near = near + 1
		end
	end
	local cap = ctx.isNight() and 2 or 1 -- only a monster or two near you at a time
	if near >= cap or mobCount() >= MAX_MOBS then
		return
	end
	for _ = 1, 6 do
		local a = math.random() * math.pi * 2
		local d = math.random(70, 120)
		local x, z = pos.X + math.cos(a) * d, pos.Z + math.sin(a) * d
		local spot = Vector3.new(x, 0, z)
		local fromCamp = flat(spot).Magnitude
		if fromCamp < World.Edge - 60 and fromCamp > Config.SafeRadius and not World.nearLair(x, z, 15) then
			local y, mat = World.groundY(x, z)
			if y > 1 and mat ~= Enum.Material.Water then
				local level = World.levelAt(spot)
				local _, theme = World.height(x, z)
				Monsters.spawnMob(pickType(level, theme), Vector3.new(x, y, z), level)
				return
			end
		end
	end
end

-- Tree jumpers: sometimes a lizard leaps out of a tree you walk past
local lastAmbush = {}
local function treeAmbush(player, root)
	local t = now()
	if (lastAmbush[player] or 0) > t or isPeaceful(player) or flat(root.Position).Magnitude < Config.SafeRadius then
		return
	end
	if math.random() > 0.035 then
		return
	end
	local pos = root.Position
	local best
	for _, tree in ipairs(World.Trees) do
		if (tree.next or 0) < t then
			local d = flat(tree.pos - pos).Magnitude
			if d > 8 and d < 24 then
				best = tree
				break
			end
		end
	end
	if not best then
		return
	end
	lastAmbush[player] = t + 40
	best.next = t + 90
	-- warning: the leaves shake and a "!" pops up
	local leaf = best.leaf
	if leaf and leaf.Parent then
		local orig = leaf.CFrame
		local g, label = World.billboard(leaf, "!", Color3.fromRGB(255, 60, 60), UDim2.fromOffset(60, 60), Vector3.new(0, 3, 0), 120)
		label.TextStrokeTransparency = 0
		Debris:AddItem(g, 1.2)
		task.spawn(function()
			for k = 1, 8 do
				if not leaf.Parent then
					break
				end
				leaf.CFrame = orig * CFrame.new(math.sin(k * 2.1) * 0.5, 0, math.cos(k * 1.7) * 0.5)
				task.wait(0.08)
			end
			if leaf.Parent then
				leaf.CFrame = orig
			end
		end)
	end
	task.delay(0.8, function()
		local r = playerRoot(player)
		if not r then
			return
		end
		local level = World.levelAt(best.pos)
		local st = Monsters.spawnMob("jumper", best.canopy, level)
		if not st then
			return
		end
		attackAnim(st)
		local target = r.Position
		leapTo(st, target, 0.75, 6, function(landed)
			local r2 = playerRoot(player)
			if r2 and flat(r2.Position - landed).Magnitude < 6 then
				hurt(player, st.dmg, false)
			end
			st.nextAttack = now() + 1.0
		end)
	end)
end

---------------------------------------------------------------------------
function Monsters.setNight(isNight)
	if not isNight then
		for _, st in pairs(list) do
			if st.def and st.def.nightOnly and not st.minionOf then
				poof(st, Color3.fromRGB(200, 200, 255))
			end
		end
	end
end

function Monsters.init(c)
	ctx = c
	folder = Instance.new("Folder")
	folder.Name = "Monsters"
	folder.Parent = workspace
	fxFolder = Instance.new("Folder")
	fxFolder.Name = "Effects"
	fxFolder.Parent = workspace

	for i = 1, #World.Lairs do
		Monsters.spawnBoss(i)
	end

	-- brains
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc = acc + dt
		if acc < 0.15 then
			return
		end
		acc = 0
		local t = now()
		local snapshot = {}
		for _, st in pairs(list) do
			table.insert(snapshot, st)
		end
		for _, st in ipairs(snapshot) do
			if not st.dead and st.model.Parent then
				local ok, err = pcall(st.boss and bossStep or mobStep, st, t)
				if not ok then
					warn("[Bone Hunters] monster error: " .. tostring(err))
				end
			end
		end
	end)

	-- spawner, despawner, ambushes
	task.spawn(function()
		while true do
			task.wait(0.5)
			local roots = {}
			for _, pl in ipairs(Players:GetPlayers()) do
				local r = playerRoot(pl)
				if r then
					roots[pl] = r
					treeAmbush(pl, r)
				end
			end
			local spawnTick = math.random() < 0.3
			if spawnTick then
				for pl, r in pairs(roots) do
					if math.random() < 0.25 then -- monsters show up now and then, not all the time
						spawnAround(pl, r)
					end
				end
				-- remove monsters nobody is near
				for _, st in pairs(list) do
					if not st.boss and not st.busy then
						local close = false
						for _, r in pairs(roots) do
							if (r.Position - st.root.Position).Magnitude < 260 then
								close = true
								break
							end
						end
						if not close then
							remove(st)
						end
					end
				end
			end
		end
	end)
end

function Monsters.forget(player)
	lastAmbush[player] = nil
end

return Monsters
