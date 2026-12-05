-- World: builds the island when the server starts.
-- Terrain (hills, beaches, snow, desert, swamp, volcano), the base camp
-- with its three shops and the bone altar, the boss lairs and the trees.
-- The island is the same every time (fixed noise seeds).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"))

local World = {}

local CAMP_R = Config.CampRadius
local SEA = 0
local VOX = 4
local YMIN = -28
local YMAX = 152
local EXTENT = 840 -- terrain goes from -EXTENT to +EXTENT
World.Edge = 800 -- invisible wall radius

World.Lairs = {} -- [1..10] bosses, [11] dragon
World.Trees = {} -- trees that tree jumpers can hide in
World.CampCenter = Vector3.new(0, 8, 0)

local function smooth(a, b, x)
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

---------------------------------------------------------------------------
-- Lair positions (worked out before the terrain so it can flatten arenas)
---------------------------------------------------------------------------
local function lairXZ(r, angDeg)
	local a = math.rad(angDeg)
	return r * math.cos(a), r * math.sin(a)
end

for i, b in ipairs(Config.Bosses) do
	local x, z = lairXZ(b.r, b.ang)
	World.Lairs[i] = { x = x, z = z, theme = b.theme, radius = 38, boss = b }
end
do
	local d = Config.Dragon
	local x, z = lairXZ(d.r, d.ang)
	World.Lairs[11] = { x = x, z = z, theme = "volcano", radius = 52, boss = d }
end

---------------------------------------------------------------------------
-- Height
---------------------------------------------------------------------------
local THEME_H = {
	plains = function(x, z) return 0 end,
	forest = function(x, z) return 3 + math.noise(x / 40, z / 40, 11.3) * 6 end,
	rock = function(x, z) return 14 + math.abs(math.noise(x / 70, z / 70, 21.7)) * 34 end,
	swamp = function(x, z) return -5.5 + math.noise(x / 30, z / 30, 5.1) * 3 end,
	desert = function(x, z) return 3 + math.sin(x / 23 + math.noise(x / 90, z / 90, 2.2) * 4) * 3 end,
	snow = function(x, z) return 26 + math.abs(math.noise(x / 80, z / 80, 31.9)) * 40 end,
	dark = function(x, z) return 5 + math.noise(x / 50, z / 50, 41.4) * 9 end,
	storm = function(x, z) return 22 + math.abs(math.noise(x / 60, z / 60, 51.2)) * 40 end,
	volcano = function(x, z) return 10 end,
}

local SIGMA2 = 165 * 165

-- Height of the land before arenas and camp are flattened.
-- Also returns which theme is strongest here.
local function baseHeight(x, z)
	local d = math.sqrt(x * x + z * z)
	local ang = math.atan2(z, x)
	local coast = 700 + math.noise(math.cos(ang) * 2.3, math.sin(ang) * 2.3, 1.7) * 80
	local land = smooth(coast, coast - 120, d)

	local h = 7 + math.noise(x / 170, z / 170, 3.1) * 14 + math.noise(x / 55, z / 55, 8.3) * 4

	local wsum, hm = 1.0, 0
	local best, bestW = "plains", 0.55 + math.noise(x / 40, z / 40, 7.7) * 0.3
	for _, L in ipairs(World.Lairs) do
		local dx, dz = x - L.x, z - L.z
		local dd2 = dx * dx + dz * dz
		if dd2 < 200 * 200 then
			-- every lair stands on land, even near the coast
			land = math.max(land, smooth(190, 110, math.sqrt(dd2)))
		end
		local w = math.exp(-dd2 / SIGMA2) * 3
		if w > 0.02 then
			hm = hm + w * THEME_H[L.theme](x, z)
			wsum = wsum + w
			local jitter = w + math.noise(x / 35, z / 35, 9.9) * 0.4
			if jitter > bestW then
				bestW = jitter
				best = L.theme
			end
		end
	end
	h = h + hm / wsum

	-- Volcano: a ring-shaped mountain around the dragon lair, with a gap
	-- (the Dragon Gate) facing camp.
	local V = World.Lairs[11]
	local vx, vz = x - V.x, z - V.z
	local vd = math.sqrt(vx * vx + vz * vz)
	if vd < 200 then
		local ridge = 75 * math.exp(-((vd - 78) / 30) ^ 2)
		local toCamp = math.atan2(-V.z, -V.x)
		local here = math.atan2(vz, vx)
		local diff = math.abs(math.atan2(math.sin(here - toCamp), math.cos(here - toCamp)))
		local gap = smooth(0.18, 0.32, diff) -- 0 inside the gap
		h = h + ridge * gap
		if vd < 120 then
			best = "volcano"
		end
	end

	h = h * land + (-22) * (1 - land)
	if land < 0.5 then
		best = "sea"
	end
	return h, best
end

for _, L in ipairs(World.Lairs) do
	local h = baseHeight(L.x, L.z)
	L.floor = math.max(6, math.floor(h + 0.5))
end
World.Lairs[11].floor = 34

function World.height(x, z)
	local h, theme = baseHeight(x, z)
	local d = math.sqrt(x * x + z * z)
	-- flat camp
	local cf = smooth(CAMP_R + 45, CAMP_R + 5, d)
	h = h * (1 - cf) + 8 * cf
	if d < CAMP_R + 8 then
		theme = "camp"
	end
	-- flat arenas
	for _, L in ipairs(World.Lairs) do
		local dx, dz = x - L.x, z - L.z
		local ad = math.sqrt(dx * dx + dz * dz)
		if ad < L.radius + 40 then
			local f = smooth(L.radius + 36, L.radius + 2, ad)
			h = h * (1 - f) + L.floor * f
		end
	end
	return h, theme
end

local MAT = Enum.Material
local function surfaceMaterial(theme, h, x, z)
	local n = math.noise(x / 18, z / 18, 61.3)
	if theme == "sea" then
		return MAT.Sand
	end
	if h < 2.5 and theme ~= "swamp" then
		return MAT.Sand
	end
	if theme == "camp" then
		return MAT.Grass
	elseif theme == "forest" then
		return n > 0.15 and MAT.Ground or MAT.LeafyGrass
	elseif theme == "rock" or theme == "storm" then
		if h > 30 or n > 0.1 then
			return theme == "storm" and MAT.Slate or MAT.Rock
		end
		return MAT.Grass
	elseif theme == "swamp" then
		return n > 0 and MAT.Mud or MAT.Ground
	elseif theme == "desert" then
		return n > 0.25 and MAT.Sandstone or MAT.Sand
	elseif theme == "snow" then
		if h > 22 or n > -0.1 then
			return n > 0.35 and MAT.Glacier or MAT.Snow
		end
		return MAT.Grass
	elseif theme == "dark" then
		return n > 0 and MAT.Slate or MAT.Ground
	elseif theme == "volcano" then
		return n > 0.2 and MAT.CrackedLava or MAT.Basalt
	end
	if h > 40 then
		return MAT.Rock
	end
	return MAT.Grass
end

---------------------------------------------------------------------------
-- Terrain
---------------------------------------------------------------------------
function World.buildTerrain(onProgress)
	local terrain = workspace.Terrain
	terrain:Clear()
	local CH = 60 -- columns per chunk side
	local nY = (YMAX - YMIN) / VOX
	local total = math.ceil(2 * EXTENT / (CH * VOX)) ^ 2
	local done = 0
	local x0 = -EXTENT
	while x0 < EXTENT do
		local z0 = -EXTENT
		while z0 < EXTENT do
			local mats, occ = {}, {}
			for ix = 1, CH do
				local mx, ox = {}, {}
				mats[ix] = mx
				occ[ix] = ox
				local wx = x0 + (ix - 0.5) * VOX
				for iy = 1, nY do
					mx[iy] = {}
					ox[iy] = {}
				end
				for iz = 1, CH do
					local wz = z0 + (iz - 0.5) * VOX
					local h, theme = World.height(wx, wz)
					local top = surfaceMaterial(theme, h, wx, wz)
					local under = (top == MAT.Sand or top == MAT.Snow or top == MAT.Sandstone) and top or MAT.Rock
					if top == MAT.Basalt or top == MAT.CrackedLava then
						under = MAT.Basalt
					elseif top == MAT.Grass or top == MAT.LeafyGrass or top == MAT.Mud or top == MAT.Ground then
						under = MAT.Ground
					end
					for iy = 1, nY do
						local yb = YMIN + (iy - 1) * VOX -- bottom of voxel
						local o = math.clamp((h - yb) / VOX, 0, 1)
						if o > 0.02 and (o >= 0.5 or yb >= SEA) then
							mx[iy][iz] = (h - yb < VOX * 2) and top or under
							ox[iy][iz] = o
						elseif yb < SEA then
							mx[iy][iz] = MAT.Water
							ox[iy][iz] = 1
						else
							mx[iy][iz] = MAT.Air
							ox[iy][iz] = 0
						end
					end
				end
			end
			local region = Region3.new(Vector3.new(x0, YMIN, z0), Vector3.new(x0 + CH * VOX, YMAX, z0 + CH * VOX))
			terrain:WriteVoxels(region, VOX, mats, occ)
			done = done + 1
			if onProgress then
				onProgress(done / total)
			end
			task.wait()
			z0 = z0 + CH * VOX
		end
		x0 = x0 + CH * VOX
	end
end

---------------------------------------------------------------------------
-- Part helpers
---------------------------------------------------------------------------
local function P(parent, props)
	local p = Instance.new(props.class or "Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		if k ~= "class" then
			p[k] = v
		end
	end
	p.Parent = parent
	return p
end
World.P = P

local function folder(name, parent)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
rayParams.FilterDescendantsInstances = { workspace.Terrain }

-- Ground height using a raycast (falls back to the formula)
function World.groundY(x, z)
	local hit = workspace:Raycast(Vector3.new(x, YMAX + 50, z), Vector3.new(0, -(YMAX - YMIN + 80), 0), rayParams)
	if hit then
		return hit.Position.Y, hit.Material
	end
	return (World.height(x, z)), nil
end

local function textSign(part, face, text, color, bg)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = 0
	g.Parent = part
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundColor3 = bg or Color3.fromRGB(40, 25, 15)
	t.BackgroundTransparency = bg and 0 or 1
	t.TextColor3 = color or Color3.new(1, 1, 1)
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.Text = text
	t.Parent = g
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.08, 0)
	pad.PaddingBottom = UDim.new(0.08, 0)
	pad.PaddingLeft = UDim.new(0.04, 0)
	pad.PaddingRight = UDim.new(0.04, 0)
	pad.Parent = t
	return t
end
World.textSign = textSign

local function billboard(adornee, text, color, size, offset, maxDist)
	local g = Instance.new("BillboardGui")
	g.Size = size or UDim2.fromOffset(260, 60)
	g.StudsOffset = offset or Vector3.new(0, 4, 0)
	g.MaxDistance = maxDist or 150
	g.LightInfluence = 0
	g.Adornee = adornee
	g.Parent = adornee
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.TextColor3 = color or Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.2
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.Text = text
	t.Parent = g
	return g, t
end
World.billboard = billboard

local WOOD = Color3.fromRGB(120, 82, 50)
local DARKWOOD = Color3.fromRGB(85, 58, 38)

---------------------------------------------------------------------------
-- Base camp
---------------------------------------------------------------------------
local function buildShack(parent, cf, title, accent, icon)
	local m = Instance.new("Model")
	m.Name = title .. " Shack"
	m.Parent = parent
	local function at(x, y, z)
		return cf * CFrame.new(x, y, z)
	end
	P(m, { Name = "Floor", Size = Vector3.new(16, 1, 13), CFrame = at(0, 0.5, 0), Color = DARKWOOD, Material = MAT.WoodPlanks })
	P(m, { Name = "Back", Size = Vector3.new(16, 10, 1), CFrame = at(0, 6, 6), Color = WOOD, Material = MAT.WoodPlanks })
	P(m, { Name = "Left", Size = Vector3.new(1, 10, 13), CFrame = at(-7.5, 6, 0), Color = WOOD, Material = MAT.WoodPlanks })
	P(m, { Name = "Right", Size = Vector3.new(1, 10, 13), CFrame = at(7.5, 6, 0), Color = WOOD, Material = MAT.WoodPlanks })
	-- roof: two wedges meeting in the middle
	P(m, { class = "WedgePart", Size = Vector3.new(18, 3, 7.5), CFrame = at(0, 12.5, -3.25), Color = accent, Material = MAT.Fabric })
	P(m, { class = "WedgePart", Size = Vector3.new(18, 3, 7.5), CFrame = at(0, 12.5, 3.25) * CFrame.Angles(0, math.pi, 0), Color = accent, Material = MAT.Fabric })
	local counter = P(m, { Name = "Counter", Size = Vector3.new(14, 3.5, 2), CFrame = at(0, 2.75, -5.5), Color = DARKWOOD, Material = MAT.Wood })
	P(m, { Name = "CounterTop", Size = Vector3.new(14.4, 0.4, 2.4), CFrame = at(0, 4.7, -5.5), Color = accent, Material = MAT.SmoothPlastic })
	-- posts at the front corners
	P(m, { Name = "Post", Size = Vector3.new(1, 11, 1), CFrame = at(-7.5, 6, -6), Color = DARKWOOD, Material = MAT.Wood })
	P(m, { Name = "Post", Size = Vector3.new(1, 11, 1), CFrame = at(7.5, 6, -6), Color = DARKWOOD, Material = MAT.Wood })
	-- big sign over the front
	local sign = P(m, { Name = "Sign", Size = Vector3.new(14, 3.2, 0.5), CFrame = at(0, 9.8, -6.4), Color = Color3.fromRGB(40, 25, 15), Material = MAT.Wood })
	textSign(sign, Enum.NormalId.Front, title, Color3.fromRGB(255, 230, 120))
	textSign(sign, Enum.NormalId.Back, title, Color3.fromRGB(255, 230, 120))
	-- lantern
	local lamp = P(m, { Name = "Lamp", Size = Vector3.new(0.8, 1, 0.8), CFrame = at(0, 7.5, -5), Color = Color3.fromRGB(255, 200, 100), Material = MAT.Neon, CanCollide = false })
	local light = Instance.new("PointLight")
	light.Range = 18
	light.Brightness = 1.5
	light.Color = Color3.fromRGB(255, 200, 130)
	light.Parent = lamp
	-- shop prompt on the counter
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Open Shop"
	prompt.ObjectText = title
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = counter
	-- decorations on the counter
	if icon then
		icon(m, cf)
	end
	return m, prompt
end

function World.buildCamp(parent)
	local camp = folder("Camp", parent)
	local c = World.CampCenter
	World.ShopPrompts = {}

	-- stone plaza and spawn
	P(camp, { class = "Part", Name = "Plaza", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 44, 44),
		CFrame = CFrame.new(c.X, 7.6, c.Z) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(150, 145, 135), Material = MAT.Cobblestone })
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "CampSpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.CFrame = CFrame.new(c.X, 8.2, c.Z + 12)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Neutral = true
	spawn.Duration = 3 -- a few seconds of shield after waking up
	spawn.Parent = camp
	local decal = spawn:FindFirstChildOfClass("Decal")
	if decal then
		decal:Destroy()
	end

	-- campfire
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		P(camp, { Name = "FireStone", Size = Vector3.new(1.6, 1.2, 1.6), CFrame = CFrame.new(c.X + math.cos(a) * 3, 8.6, c.Z + math.sin(a) * 3) * CFrame.Angles(0, a, 0),
			Color = Color3.fromRGB(110, 110, 115), Material = MAT.Slate })
	end
	for i = 1, 3 do
		P(camp, { Name = "Log", Size = Vector3.new(4.5, 0.8, 0.8), CFrame = CFrame.new(c.X, 8.5, c.Z) * CFrame.Angles(0, i * math.pi / 3, 0.2), Color = DARKWOOD, Material = MAT.Wood })
	end
	local ember = P(camp, { Name = "Embers", Size = Vector3.new(1.5, 0.5, 1.5), CFrame = CFrame.new(c.X, 8.6, c.Z), Color = Color3.fromRGB(255, 120, 30), Material = MAT.Neon, CanCollide = false })
	local fire = Instance.new("Fire")
	fire.Size = 7
	fire.Heat = 12
	fire.Parent = ember
	local fl = Instance.new("PointLight")
	fl.Range = 40
	fl.Brightness = 2.5
	fl.Color = Color3.fromRGB(255, 170, 90)
	fl.Parent = ember

	-- three shops in a half circle facing the fire
	local shops = {
		{ "WEAPONS", Color3.fromRGB(200, 60, 50), -60, "weapons" },
		{ "ARMOR", Color3.fromRGB(60, 110, 200), 0, "armor" },
		{ "MORPHS", Color3.fromRGB(140, 70, 200), 60, "morphs" },
	}
	for _, s in ipairs(shops) do
		local a = math.rad(s[3] - 90) -- -90 = north side of camp
		local pos = Vector3.new(c.X + math.cos(a) * 34, 8, c.Z + math.sin(a) * 34)
		local cf = CFrame.lookAt(pos, Vector3.new(c.X, 8, c.Z))
		local _, prompt = buildShack(camp, cf, s[1], s[2], function(m, base)
			-- little display on the counter
			if s[4] == "weapons" then
				for k = -1, 1 do
					P(m, { Name = "Blade", Size = Vector3.new(0.3, 3, 0.15), CFrame = base * CFrame.new(k * 3, 6.4, -5.5) * CFrame.Angles(0, 0, math.rad(k * 15)), Color = Color3.fromRGB(200, 205, 215), Material = MAT.Metal, CanCollide = false })
				end
			elseif s[4] == "armor" then
				P(m, { Name = "Chestplate", Size = Vector3.new(2.4, 2.4, 1.2), CFrame = base * CFrame.new(0, 6.1, -5.5), Color = Color3.fromRGB(190, 195, 205), Material = MAT.Metal, CanCollide = false })
				P(m, { Name = "Helmet", Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 1.6, 1.6), CFrame = base * CFrame.new(3.5, 5.7, -5.5), Color = Color3.fromRGB(190, 195, 205), Material = MAT.Metal, CanCollide = false })
			else
				P(m, { Name = "Potion", Shape = Enum.PartType.Ball, Size = Vector3.new(1.5, 1.5, 1.5), CFrame = base * CFrame.new(-3, 5.6, -5.5), Color = Color3.fromRGB(190, 90, 255), Material = MAT.Neon, CanCollide = false, Transparency = 0.2 })
				P(m, { Name = "Potion", Shape = Enum.PartType.Ball, Size = Vector3.new(1.2, 1.2, 1.2), CFrame = base * CFrame.new(3, 5.5, -5.5), Color = Color3.fromRGB(90, 255, 160), Material = MAT.Neon, CanCollide = false, Transparency = 0.2 })
			end
		end)
		World.ShopPrompts[s[4]] = prompt
	end

	-- bone altar on the south side: 10 pedestals, bones light up per player
	local altarFolder = folder("BoneAltar", camp)
	local ac = Vector3.new(c.X, 8, c.Z + 30)
	P(altarFolder, { Name = "AltarBase", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.4, 16, 16),
		CFrame = CFrame.new(ac.X, 8.2, ac.Z) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(90, 85, 95), Material = MAT.Slate })
	local dragonStone = P(altarFolder, { Name = "DragonStone", Size = Vector3.new(2.5, 4, 2.5), CFrame = CFrame.new(ac.X, 11, ac.Z), Color = Color3.fromRGB(60, 30, 30), Material = MAT.Basalt })
	billboard(dragonStone, "BONE ALTAR\nBring all 10 boss bones to open the Dragon Gate", Color3.fromRGB(255, 220, 160), UDim2.fromOffset(300, 70), Vector3.new(0, 5, 0), 60)
	for i = 1, 10 do
		local a = (i - 1) / 10 * math.pi * 2
		local pp = Vector3.new(ac.X + math.cos(a) * 6.2, 9.9, ac.Z + math.sin(a) * 6.2)
		P(altarFolder, { Name = "Pedestal" .. i, Size = Vector3.new(1.4, 2, 1.4), CFrame = CFrame.new(pp), Color = Color3.fromRGB(120, 115, 125), Material = MAT.Slate })
		local bone = P(altarFolder, { Name = "Bone" .. i, Size = Vector3.new(0.6, 0.6, 2.2), CFrame = CFrame.new(pp + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, a, math.rad(20)),
			Color = Config.Bosses[i].bone, Material = MAT.SmoothPlastic, Transparency = 0.85, CanCollide = false })
		bone:SetAttribute("BossId", i)
	end
	World.AltarCenter = ac

	-- welcome sign by the spawn
	local signPost = P(camp, { Name = "SignPost", Size = Vector3.new(0.8, 6, 0.8), CFrame = CFrame.new(c.X + 14, 11, c.Z + 16), Color = DARKWOOD, Material = MAT.Wood })
	local board = P(camp, { Name = "WelcomeSign", Size = Vector3.new(9, 5, 0.4), CFrame = CFrame.lookAt(Vector3.new(c.X + 14, 14, c.Z + 16), Vector3.new(c.X, 14, c.Z + 30)), Color = Color3.fromRGB(60, 40, 25), Material = MAT.Wood })
	local _ = signPost
	textSign(board, Enum.NormalId.Front, Config.GameName .. "\nHunt monsters for gold. Buy weapons, armor and morphs here. Beat the 10 bosses for their bones, then face the Eternal Dragon!", Color3.fromRGB(255, 240, 200))

	-- wooden fence (posts and rails) all the way around, with one big
	-- entrance gate on the south side
	local wallR = CAMP_R
	local gateAng = math.rad(90) -- +Z side, in front of the spawn
	local gateHalf = 10 / wallR -- 20-stud-wide opening
	local postCount = 60
	local function angDiff(a1, a2)
		return math.abs(math.atan2(math.sin(a1 - a2), math.cos(a1 - a2)))
	end
	local posts = {}
	for i = 0, postCount - 1 do
		local ang = i / postCount * math.pi * 2
		if angDiff(ang, gateAng) > gateHalf then
			local x, z = c.X + math.cos(ang) * wallR, c.Z + math.sin(ang) * wallR
			local y = World.groundY(x, z)
			local post = P(camp, { Name = "FencePost", Shape = Enum.PartType.Cylinder, Size = Vector3.new(7, 1.4, 1.4),
				CFrame = CFrame.new(x, y + 3.3, z) * CFrame.Angles(0, 0, math.rad(90)), Color = DARKWOOD, Material = MAT.Wood })
			P(camp, { Name = "PostCap", Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 1.6, 1.6), CFrame = CFrame.new(x, y + 6.9, z), Color = WOOD, Material = MAT.Wood })
			posts[#posts + 1] = { pos = Vector3.new(x, y, z), ang = ang, part = post }
			-- a lantern on every sixth post for the night
			if i % 6 == 0 then
				local lamp = P(camp, { Name = "FenceLantern", Size = Vector3.new(0.8, 1, 0.8), CFrame = CFrame.new(x, y + 8.1, z), Color = Color3.fromRGB(255, 200, 110), Material = MAT.Neon, CanCollide = false })
				local ll = Instance.new("PointLight")
				ll.Range = 16
				ll.Brightness = 1.2
				ll.Color = Color3.fromRGB(255, 190, 110)
				ll.Parent = lamp
			end
		end
	end
	-- rails between neighbouring posts (not across the gate)
	for k = 1, #posts do
		local p1 = posts[k]
		local p2 = posts[k % #posts + 1]
		local step = math.pi * 2 / postCount
		if angDiff(p1.ang, p2.ang) < step * 1.5 then
			local len = (p2.pos - p1.pos).Magnitude
			for _, h in ipairs({ 2.4, 4.9 }) do
				local a1 = p1.pos + Vector3.new(0, h, 0)
				local a2 = p2.pos + Vector3.new(0, h, 0)
				P(camp, { Name = "FenceRail", Size = Vector3.new(0.45, 0.9, len + 0.6), CFrame = CFrame.lookAt((a1 + a2) / 2, a2), Color = WOOD, Material = MAT.WoodPlanks })
			end
		end
	end
	-- the entrance: two tall posts, a beam with a BASE CAMP sign, and torches
	local gx, gz = c.X + math.cos(gateAng) * wallR, c.Z + math.sin(gateAng) * wallR
	local gy = World.groundY(gx, gz)
	local gateCF = CFrame.lookAt(Vector3.new(gx, gy, gz), Vector3.new(gx, gy, gz) + Vector3.new(math.cos(gateAng), 0, math.sin(gateAng)))
	for side = -1, 1, 2 do
		local pc = gateCF * CFrame.new(side * 11, 0, 0)
		P(camp, { Name = "GatePost", Size = Vector3.new(2.4, 15, 2.4), CFrame = pc * CFrame.new(0, 7.5, 0), Color = DARKWOOD, Material = MAT.Wood })
		P(camp, { Name = "GatePostCap", Size = Vector3.new(3, 1, 3), CFrame = pc * CFrame.new(0, 15.3, 0), Color = WOOD, Material = MAT.WoodPlanks })
		local flame = P(camp, { Name = "TorchFlame", Shape = Enum.PartType.Ball, Size = Vector3.new(1.2, 1.2, 1.2), CFrame = pc * CFrame.new(0, 10, -1.8), Color = Color3.fromRGB(255, 150, 50), Material = MAT.Neon, CanCollide = false })
		P(camp, { Name = "TorchHolder", Size = Vector3.new(0.5, 0.5, 1.6), CFrame = pc * CFrame.new(0, 9.4, -1.2), Color = Color3.fromRGB(60, 60, 65), Material = MAT.Metal })
		local tf = Instance.new("Fire")
		tf.Size = 3
		tf.Heat = 6
		tf.Parent = flame
		local tl = Instance.new("PointLight")
		tl.Range = 24
		tl.Brightness = 1.8
		tl.Color = Color3.fromRGB(255, 170, 90)
		tl.Parent = flame
	end
	-- close the gaps between the gate posts and the fence
	for _, post in ipairs(posts) do
		local d = angDiff(post.ang, gateAng)
		if d < gateHalf + math.pi * 2 / postCount * 1.2 then
			-- join it to whichever gate post is closer
			local gp = (gateCF * CFrame.new(11, 0, 0)).Position
			local other = (gateCF * CFrame.new(-11, 0, 0)).Position
			if (other - post.pos).Magnitude < (gp - post.pos).Magnitude then
				gp = other
			end
			for _, h in ipairs({ 2.4, 4.9 }) do
				local a1 = post.pos + Vector3.new(0, h, 0)
				local a2 = Vector3.new(gp.X, post.pos.Y + h, gp.Z)
				P(camp, { Name = "FenceRail", Size = Vector3.new(0.45, 0.9, (a2 - a1).Magnitude + 0.6), CFrame = CFrame.lookAt((a1 + a2) / 2, a2), Color = WOOD, Material = MAT.WoodPlanks })
			end
		end
	end
	P(camp, { Name = "GateBeam", Size = Vector3.new(26, 1.6, 1.8), CFrame = gateCF * CFrame.new(0, 13.6, 0), Color = WOOD, Material = MAT.Wood })
	local gateSign = P(camp, { Name = "GateSign", Size = Vector3.new(14, 3, 0.5), CFrame = gateCF * CFrame.new(0, 11.3, 0), Color = Color3.fromRGB(45, 28, 18), Material = MAT.Wood })
	-- the sign faces outward (Front) and inward (Back)
	textSign(gateSign, Enum.NormalId.Front, "BASE CAMP", Color3.fromRGB(255, 225, 120))
	textSign(gateSign, Enum.NormalId.Back, "TO THE WILDS", Color3.fromRGB(255, 225, 120))
	World.GatePos = Vector3.new(gx, gy, gz)
	-- tents for looks
	for k = 1, 3 do
		local a = math.rad(150 + k * 22)
		local x, z = c.X + math.cos(a) * 52, c.Z + math.sin(a) * 52
		local cf = CFrame.lookAt(Vector3.new(x, 8, z), Vector3.new(c.X, 8, c.Z))
		local col = ({ Color3.fromRGB(190, 170, 120), Color3.fromRGB(150, 90, 60), Color3.fromRGB(100, 130, 90) })[k]
		P(camp, { class = "WedgePart", Name = "Tent", Size = Vector3.new(8, 6, 4), CFrame = cf * CFrame.new(0, 3, -2), Color = col, Material = MAT.Fabric })
		P(camp, { class = "WedgePart", Name = "Tent", Size = Vector3.new(8, 6, 4), CFrame = cf * CFrame.new(0, 3, 2) * CFrame.Angles(0, math.pi, 0), Color = col, Material = MAT.Fabric })
	end
	return camp
end

---------------------------------------------------------------------------
-- Boss lairs
---------------------------------------------------------------------------
local THEME_LOOK = {
	forest = { Color3.fromRGB(95, 80, 60), MAT.Wood },
	rock = { Color3.fromRGB(120, 120, 125), MAT.Rock },
	dark = { Color3.fromRGB(60, 50, 75), MAT.Slate },
	swamp = { Color3.fromRGB(80, 90, 60), MAT.Ground },
	desert = { Color3.fromRGB(210, 170, 110), MAT.Sandstone },
	snow = { Color3.fromRGB(190, 230, 255), MAT.Ice },
	storm = { Color3.fromRGB(90, 100, 120), MAT.Slate },
	volcano = { Color3.fromRGB(45, 35, 35), MAT.Basalt },
}

function World.buildLairs(parent)
	local lairs = folder("Lairs", parent)
	for i, L in ipairs(World.Lairs) do
		local lf = folder("Lair" .. i, lairs)
		local look = THEME_LOOK[L.theme] or THEME_LOOK.rock
		local center = Vector3.new(L.x, L.floor, L.z)
		L.pos = center
		L.folder = lf
		local count = (i == 11) and 0 or 10
		-- ring of standing stones / logs / ice spikes
		for k = 1, count do
			local a = k / count * math.pi * 2 + i
			local x, z = L.x + math.cos(a) * (L.radius + 3), L.z + math.sin(a) * (L.radius + 3)
			local y = World.groundY(x, z)
			local hgt = 9 + (k % 3) * 3
			if L.theme == "snow" then
				P(lf, { class = "WedgePart", Name = "IceSpike", Size = Vector3.new(3, hgt + 4, 3), CFrame = CFrame.new(x, y + (hgt + 4) / 2 - 1, z) * CFrame.Angles(0, a, 0), Color = look[1], Material = look[2], Transparency = 0.15 })
			elseif L.theme == "forest" then
				P(lf, { Name = "Stake", Size = Vector3.new(1.6, hgt, 1.6), CFrame = CFrame.new(x, y + hgt / 2 - 1, z) * CFrame.Angles(0.1, a, 0), Color = look[1], Material = look[2] })
			else
				P(lf, { Name = "Pillar", Size = Vector3.new(3.5, hgt, 3.5), CFrame = CFrame.new(x, y + hgt / 2 - 1, z) * CFrame.Angles(0, a, 0.05), Color = look[1], Material = look[2] })
			end
		end
		-- themed extras
		if L.boss.look == "goblinking" then
			-- goblin huts and a throne
			for k = 1, 4 do
				local a = k * 1.6
				local hx, hz = L.x + math.cos(a) * 22, L.z + math.sin(a) * 22
				local cf = CFrame.lookAt(Vector3.new(hx, L.floor, hz), center)
				P(lf, { class = "WedgePart", Name = "Hut", Size = Vector3.new(7, 6, 4), CFrame = cf * CFrame.new(0, 3, -2), Color = Color3.fromRGB(130, 100, 60), Material = MAT.Fabric })
				P(lf, { class = "WedgePart", Name = "Hut", Size = Vector3.new(7, 6, 4), CFrame = cf * CFrame.new(0, 3, 2) * CFrame.Angles(0, math.pi, 0), Color = Color3.fromRGB(130, 100, 60), Material = MAT.Fabric })
			end
			P(lf, { Name = "Throne", Size = Vector3.new(6, 8, 2), CFrame = CFrame.new(L.x, L.floor + 4, L.z + 14), Color = Color3.fromRGB(200, 160, 40), Material = MAT.Wood })
		elseif L.theme == "swamp" then
			for k = 1, 6 do
				local a = k * 1.05
				local dx, dz = L.x + math.cos(a) * 26, L.z + math.sin(a) * 26
				P(lf, { Name = "DeadTree", Size = Vector3.new(1.5, 14, 1.5), CFrame = CFrame.new(dx, L.floor + 6, dz) * CFrame.Angles(0.2, a, 0.15), Color = Color3.fromRGB(70, 60, 45), Material = MAT.Wood })
			end
			P(lf, { Name = "BogPool", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 18, 18), CFrame = CFrame.new(L.x + 10, L.floor + 0.1, L.z - 8) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(70, 90, 40), Material = MAT.Mud, CanCollide = false })
		elseif L.theme == "desert" then
			for k = 1, 3 do
				local a = k * 2.1
				local ax, az = L.x + math.cos(a) * 25, L.z + math.sin(a) * 25
				local cf = CFrame.lookAt(Vector3.new(ax, L.floor, az), center)
				P(lf, { Name = "ArchL", Size = Vector3.new(3, 14, 3), CFrame = cf * CFrame.new(-5, 7, 0), Color = Color3.fromRGB(210, 160, 100), Material = MAT.Sandstone })
				P(lf, { Name = "ArchR", Size = Vector3.new(3, 14, 3), CFrame = cf * CFrame.new(5, 7, 0), Color = Color3.fromRGB(210, 160, 100), Material = MAT.Sandstone })
				P(lf, { Name = "ArchTop", Size = Vector3.new(14, 3, 3.4), CFrame = cf * CFrame.new(0, 15, 0), Color = Color3.fromRGB(200, 150, 90), Material = MAT.Sandstone })
			end
		elseif L.theme == "storm" then
			for k = 1, 4 do
				local a = k * 1.57 + 0.4
				local sx, sz = L.x + math.cos(a) * 30, L.z + math.sin(a) * 30
				P(lf, { Name = "Spire", Size = Vector3.new(4, 30, 4), CFrame = CFrame.new(sx, L.floor + 14, sz) * CFrame.Angles(0, a, 0.08), Color = Color3.fromRGB(80, 90, 110), Material = MAT.Slate })
				local orb = P(lf, { Name = "StormOrb", Shape = Enum.PartType.Ball, Size = Vector3.new(3, 3, 3), CFrame = CFrame.new(sx, L.floor + 31, sz), Color = Color3.fromRGB(120, 200, 255), Material = MAT.Neon, CanCollide = false })
				local ol = Instance.new("PointLight")
				ol.Range = 30
				ol.Color = Color3.fromRGB(120, 200, 255)
				ol.Parent = orb
			end
		elseif L.boss.look == "shadowknight" then
			-- ruined castle walls
			for k = 1, 5 do
				local a = k * 1.25
				local wx, wz = L.x + math.cos(a) * 30, L.z + math.sin(a) * 30
				local cf = CFrame.lookAt(Vector3.new(wx, L.floor, wz), center)
				P(lf, { Name = "RuinWall", Size = Vector3.new(14, 6 + (k % 3) * 5, 3), CFrame = cf * CFrame.new(0, 3 + (k % 3) * 2.5, 0), Color = Color3.fromRGB(70, 65, 80), Material = MAT.Cobblestone })
			end
			local crystal = P(lf, { Name = "VoidCrystal", Size = Vector3.new(2.5, 7, 2.5), CFrame = CFrame.new(L.x, L.floor + 4, L.z - 18) * CFrame.Angles(0.3, 0.5, 0.2), Color = Color3.fromRGB(150, 60, 255), Material = MAT.Neon, CanCollide = false })
			local cl = Instance.new("PointLight")
			cl.Range = 30
			cl.Color = Color3.fromRGB(150, 60, 255)
			cl.Parent = crystal
		elseif L.boss.look == "moonfang" then
			for k = 1, 8 do
				local a = k * 0.8
				P(lf, { Name = "OldBone", Size = Vector3.new(0.6, 0.6, 3), CFrame = CFrame.new(L.x + math.cos(a) * 15, L.floor + 0.3, L.z + math.sin(a) * 15) * CFrame.Angles(0, a * 3, 0), Color = Color3.fromRGB(230, 225, 210), Material = MAT.SmoothPlastic, CanCollide = false })
			end
		elseif L.theme == "volcano" then
			-- lava pools and glowing rocks in the crater
			for k = 1, 5 do
				local a = k * 1.25 + 0.3
				local px, pz = L.x + math.cos(a) * 34, L.z + math.sin(a) * 34
				local pool = P(lf, { Name = "LavaPool", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 12, 12), CFrame = CFrame.new(px, L.floor + 0.15, pz) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 90, 20), Material = MAT.Neon, CanCollide = false })
				local pl = Instance.new("PointLight")
				pl.Range = 26
				pl.Color = Color3.fromRGB(255, 120, 40)
				pl.Parent = pool
			end
		end
		-- name banner on a post at the arena edge (the side facing camp)
		local toCamp = Vector3.new(-L.x, 0, -L.z).Unit
		local bx, bz = L.x + toCamp.X * (L.radius + 6), L.z + toCamp.Z * (L.radius + 6)
		local by = World.groundY(bx, bz)
		local post = P(lf, { Name = "BannerPost", Size = Vector3.new(1, 12, 1), CFrame = CFrame.new(bx, by + 6, bz), Color = DARKWOOD, Material = MAT.Wood })
		local label
		if i == 11 then
			label = "ETERNAL DRAGON\nNeeds all 10 bones"
		else
			label = string.upper(L.boss.name)
		end
		billboard(post, label, Color3.fromRGB(255, 200, 120), UDim2.fromOffset(320, 70), Vector3.new(0, 9, 0), 70)
		L.entrance = Vector3.new(bx, by, bz)
	end

	-- Dragon Gate: a glowing curtain across the gap in the volcano wall
	local D = World.Lairs[11]
	local toCamp = Vector3.new(-D.x, 0, -D.z).Unit
	local gatePos = Vector3.new(D.x, 0, D.z) + toCamp * 78
	local gy = World.groundY(gatePos.X, gatePos.Z)
	local gateCF = CFrame.lookAt(Vector3.new(gatePos.X, gy + 15, gatePos.Z), Vector3.new(D.x, gy + 15, D.z))
	local gate = P(D.folder, { Name = "DragonGate", Size = Vector3.new(60, 30, 1), CFrame = gateCF, Color = Color3.fromRGB(255, 80, 30), Material = MAT.ForceField, CanCollide = false, Transparency = 0.3 })
	billboard(gate, "DRAGON GATE\nOnly hunters with all 10 bones may pass", Color3.fromRGB(255, 140, 80), UDim2.fromOffset(340, 70), Vector3.new(0, 18, 0), 250)
	World.DragonGate = gate
	World.DragonGateRadius = 70
end

---------------------------------------------------------------------------
-- Trees and rocks
---------------------------------------------------------------------------
local LEAF = {
	Color3.fromRGB(70, 140, 60), Color3.fromRGB(60, 125, 55), Color3.fromRGB(90, 155, 65),
}

local function oak(parent, pos, s, rng)
	local m = Instance.new("Model")
	m.Name = "Tree"
	local trunkH = 10 * s
	P(m, { Name = "Trunk", Shape = Enum.PartType.Cylinder, Size = Vector3.new(trunkH, 1.8 * s, 1.8 * s),
		CFrame = CFrame.new(pos + Vector3.new(0, trunkH / 2 - 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = WOOD, Material = MAT.Wood })
	local leaves = {}
	for k = 1, 5 do
		local r = (k == 1 and 7.5 or rng:NextNumber(4, 6)) * s
		local spread = k == 1 and 0 or 2.6
		local off = Vector3.new(rng:NextNumber(-spread, spread) * s, trunkH + (k == 1 and 0.5 or rng:NextNumber(-1, 3)) * s, rng:NextNumber(-spread, spread) * s)
		leaves[k] = P(m, { Name = "Leaves", Shape = Enum.PartType.Ball, Size = Vector3.new(r, r, r), CFrame = CFrame.new(pos + off),
			Color = LEAF[rng:NextInteger(1, 3)], Material = MAT.Grass, CanCollide = false })
	end
	m.Parent = parent
	return m, pos + Vector3.new(0, trunkH + 1, 0), leaves[1]
end

local function pine(parent, pos, s, rng, snowy)
	local m = Instance.new("Model")
	m.Name = "Pine"
	local trunkH = 6 * s
	P(m, { Name = "Trunk", Size = Vector3.new(1.4 * s, trunkH, 1.4 * s), CFrame = CFrame.new(pos + Vector3.new(0, trunkH / 2 - 0.5, 0)), Color = DARKWOOD, Material = MAT.Wood })
	local col = snowy and Color3.fromRGB(230, 240, 245) or Color3.fromRGB(40, 95, 55)
	local first
	for k = 1, 3 do
		local w = (8 - k * 2) * s
		local p = P(m, { Name = "Leaves", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3.5 * s, w, w), CFrame = CFrame.new(pos + Vector3.new(0, trunkH + (k - 1) * 3 * s, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = col, Material = snowy and MAT.Snow or MAT.Grass, CanCollide = false })
		first = first or p
	end
	m.Parent = parent
	return m, pos + Vector3.new(0, trunkH + 2, 0), first
end

local function deadTree(parent, pos, s, rng)
	local m = Instance.new("Model")
	m.Name = "DeadTree"
	local h = 11 * s
	local trunk = P(m, { Name = "Trunk", Size = Vector3.new(1.3 * s, h, 1.3 * s), CFrame = CFrame.new(pos + Vector3.new(0, h / 2 - 0.5, 0)) * CFrame.Angles(rng:NextNumber(-0.1, 0.1), 0, rng:NextNumber(-0.1, 0.1)),
		Color = Color3.fromRGB(80, 70, 60), Material = MAT.Wood })
	for k = 1, 2 do
		P(m, { Name = "Branch", Size = Vector3.new(0.7 * s, 5 * s, 0.7 * s), CFrame = trunk.CFrame * CFrame.new(0, h * (0.1 + k * 0.15), 0) * CFrame.Angles(0, k * 2.5, 0.8) * CFrame.new(0, 2.5 * s, 0),
			Color = Color3.fromRGB(80, 70, 60), Material = MAT.Wood, CanCollide = false })
	end
	m.Parent = parent
	return m, pos + Vector3.new(0, h, 0), trunk
end

local function cactus(parent, pos, s)
	local m = Instance.new("Model")
	m.Name = "Cactus"
	local green = Color3.fromRGB(70, 140, 70)
	P(m, { Name = "Stem", Size = Vector3.new(1.6 * s, 8 * s, 1.6 * s), CFrame = CFrame.new(pos + Vector3.new(0, 4 * s - 0.5, 0)), Color = green, Material = MAT.Grass })
	P(m, { Name = "Arm", Size = Vector3.new(1.1 * s, 3 * s, 1.1 * s), CFrame = CFrame.new(pos + Vector3.new(1.6 * s, 5 * s, 0)), Color = green, Material = MAT.Grass })
	P(m, { Name = "ArmLink", Size = Vector3.new(1.4 * s, 1 * s, 1 * s), CFrame = CFrame.new(pos + Vector3.new(1 * s, 3.8 * s, 0)), Color = green, Material = MAT.Grass })
	m.Parent = parent
end

local function rock(parent, pos, s, rng, color)
	-- a few overlapping round stones look smoother than one block
	for k = 1, 3 do
		local d = (k == 1 and 4.5 or rng:NextNumber(2.2, 3.4)) * s
		local off = k == 1 and Vector3.new() or Vector3.new(rng:NextNumber(-1.8, 1.8), 0, rng:NextNumber(-1.8, 1.8)) * s
		P(parent, { Name = "Rock", Shape = Enum.PartType.Ball, Size = Vector3.new(d, d, d), CFrame = CFrame.new(pos + off + Vector3.new(0, d * 0.2, 0)),
			Color = color or Color3.fromRGB(125, 125, 130), Material = MAT.Rock })
	end
end

local DENSITY = { forest = 0.5, plains = 0.07, swamp = 0.22, snow = 0.25, dark = 0.2, rock = 0.06, desert = 0.05, storm = 0.03, volcano = 0, camp = 0, sea = 0 }

local function nearLair(x, z, pad)
	for _, L in ipairs(World.Lairs) do
		local dx, dz = x - L.x, z - L.z
		if dx * dx + dz * dz < (L.radius + pad) ^ 2 then
			return true
		end
	end
	return false
end
World.nearLair = nearLair

function World.buildNature(parent)
	local nat = folder("Nature", parent)
	local rng = Random.new(12345)
	local STEP = 15
	local count = 0
	for gx = -EXTENT + STEP, EXTENT - STEP, STEP do
		for gz = -EXTENT + STEP, EXTENT - STEP, STEP do
			local x = gx + rng:NextNumber(-6, 6)
			local z = gz + rng:NextNumber(-6, 6)
			local roll = rng:NextNumber()
			local d = math.sqrt(x * x + z * z)
			if d > CAMP_R + 14 and d < 760 and not nearLair(x, z, 10) then
				local h, theme = World.height(x, z)
				local dens = DENSITY[theme] or 0
				if h > 2.5 and roll < dens then
					local y, mat = World.groundY(x, z)
					if mat ~= Enum.Material.Water then
						local pos = Vector3.new(x, y, z)
						local s = rng:NextNumber(0.8, 1.3)
						if theme == "desert" then
							cactus(nat, pos, s)
						elseif theme == "snow" then
							pine(nat, pos, s, rng, true)
						elseif theme == "swamp" or theme == "dark" then
							local _, canopy, leaf = deadTree(nat, pos, s, rng)
							table.insert(World.Trees, { pos = pos, canopy = canopy, leaf = leaf, theme = theme })
						elseif theme == "forest" and rng:NextNumber() < 0.35 then
							local _, canopy, leaf = pine(nat, pos, s, rng, false)
							table.insert(World.Trees, { pos = pos, canopy = canopy, leaf = leaf, theme = theme })
						else
							local _, canopy, leaf = oak(nat, pos, s, rng)
							table.insert(World.Trees, { pos = pos, canopy = canopy, leaf = leaf, theme = theme })
						end
						count = count + 1
					end
				elseif h > 2.5 and roll > 0.985 then
					local y = World.groundY(x, z)
					local col = (theme == "desert") and Color3.fromRGB(200, 160, 110) or (theme == "volcano" and Color3.fromRGB(40, 35, 35)) or nil
					rock(nat, Vector3.new(x, y, z), rng:NextNumber(0.8, 1.8), rng, col)
				end
			end
		end
		if gx % 120 == 0 then
			task.wait()
		end
	end
	return count
end

---------------------------------------------------------------------------
-- Invisible walls at the edge of the sea
---------------------------------------------------------------------------
function World.buildEdge(parent)
	local f = folder("Edge", parent)
	local n = 48
	for i = 1, n do
		local a = i / n * math.pi * 2
		local len = 2 * math.pi * World.Edge / n + 4
		P(f, { Name = "EdgeWall", Size = Vector3.new(len, 400, 4), CFrame = CFrame.new(math.cos(a) * World.Edge, 150, math.sin(a) * World.Edge) * CFrame.Angles(0, -a + math.pi / 2, 0),
			Transparency = 1, CanCollide = true, CanQuery = false })
	end
end

-- Monster level for a spot: 1 near camp, up to 10 far away
World.levelAt = Config.levelAt

function World.inCamp(pos, pad)
	local d = math.sqrt(pos.X * pos.X + pos.Z * pos.Z)
	return d < CAMP_R + (pad or 0)
end

---------------------------------------------------------------------------
-- Treasure chests hidden around the island (more gold farther out)
---------------------------------------------------------------------------
World.Chests = {}

local function buildChest(parent, pos, golden, yaw)
	local m = Instance.new("Model")
	m.Name = golden and "GoldenChest" or "Chest"
	local cf = CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
	local wood = golden and Color3.fromRGB(120, 70, 40) or Color3.fromRGB(110, 75, 45)
	local band = golden and Color3.fromRGB(255, 205, 60) or Color3.fromRGB(90, 90, 95)
	local base = P(m, { Name = "Base", Size = Vector3.new(3.6, 2, 2.4), CFrame = cf * CFrame.new(0, 1, 0), Color = wood, Material = MAT.WoodPlanks })
	local lid = P(m, { Name = "Lid", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3.6, 2.4, 2.4), CFrame = cf * CFrame.new(0, 2, 0), Color = wood, Material = MAT.WoodPlanks })
	local lidParts = { lid }
	for _, x in ipairs({ -1.2, 1.2 }) do
		P(m, { Name = "Band", Size = Vector3.new(0.3, 2.1, 2.5), CFrame = cf * CFrame.new(x, 1, 0), Color = band, Material = MAT.Metal })
		table.insert(lidParts, P(m, { Name = "LidBand", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.32, 2.5, 2.5), CFrame = cf * CFrame.new(x, 2, 0), Color = band, Material = MAT.Metal }))
	end
	P(m, { Name = "Lock", Size = Vector3.new(0.6, 0.7, 0.2), CFrame = cf * CFrame.new(0, 1.9, -1.25), Color = band, Material = MAT.Metal })
	if golden then
		local glowPart = P(m, { Name = "Glow", Shape = Enum.PartType.Ball, Size = Vector3.new(1, 1, 1), CFrame = cf * CFrame.new(0, 3.4, 0), Transparency = 1, CanCollide = false })
		local l = Instance.new("PointLight")
		l.Color = Color3.fromRGB(255, 210, 90)
		l.Range = 16
		l.Brightness = 2
		l.Parent = glowPart
		local sp = Instance.new("Sparkles")
		sp.SparkleColor = Color3.fromRGB(255, 220, 100)
		sp.Parent = glowPart
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Open"
	prompt.ObjectText = golden and "Golden Chest" or "Treasure Chest"
	prompt.HoldDuration = 0.6
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = base
	m.Parent = parent
	-- where each lid part goes when the chest is open (hinged at the back)
	local hinge = cf * CFrame.new(0, 2, 1.2)
	local opened = hinge * CFrame.Angles(1.7, 0, 0)
	local parts = {}
	for _, lp in ipairs(lidParts) do
		local rel = hinge:ToObjectSpace(lp.CFrame)
		table.insert(parts, { part = lp, closed = lp.CFrame, open = opened * rel })
	end
	return { model = m, lidParts = parts, prompt = prompt, golden = golden, pos = pos }
end

function World.buildChests(parent)
	local f = folder("Chests", parent)
	local rng = Random.new(777)
	local placed = 0
	local tries = 0
	while placed < 55 and tries < 4000 do
		tries = tries + 1
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(CAMP_R + 40, 700)
		local x, z = math.cos(a) * d, math.sin(a) * d
		local h, theme = World.height(x, z)
		local ok = h > 3 and theme ~= "sea" and not nearLair(x, z, 12)
		if ok then
			for _, c in ipairs(World.Chests) do
				if (Vector3.new(c.pos.X, 0, c.pos.Z) - Vector3.new(x, 0, z)).Magnitude < 60 then
					ok = false
					break
				end
			end
		end
		if ok then
			local y, mat = World.groundY(x, z)
			if mat ~= Enum.Material.Water then
				local golden = rng:NextNumber() < 0.15
				table.insert(World.Chests, buildChest(f, Vector3.new(x, y - 0.2, z), golden, rng:NextNumber(0, math.pi * 2)))
				placed = placed + 1
			end
		end
	end
	-- a golden chest inside every boss lair (open it after the fight)
	for i, L in ipairs(World.Lairs) do
		local away = Vector3.new(L.x, 0, L.z).Unit -- back of the lair, away from camp
		local p = L.pos + away * (L.radius - 8)
		local chest = buildChest(f, Vector3.new(p.X, L.floor - 0.2, p.Z), true, i)
		chest.lair = i
		table.insert(World.Chests, chest)
	end
	return placed
end

function World.build(onStatus)
	local map = folder("Map", workspace)
	if onStatus then onStatus("Shaping the island...") end
	World.buildTerrain(function(f)
		if onStatus then onStatus(string.format("Shaping the island... %d%%", math.floor(f * 100))) end
	end)
	if onStatus then onStatus("Building base camp...") end
	World.buildCamp(map)
	if onStatus then onStatus("Building the boss lairs...") end
	World.buildLairs(map)
	if onStatus then onStatus("Growing trees...") end
	World.buildNature(map)
	if onStatus then onStatus("Hiding treasure...") end
	World.buildChests(map)
	World.buildEdge(map)
	return map
end

return World
