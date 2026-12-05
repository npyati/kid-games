-- World: builds the island when the server starts.
-- Terrain (hills, beaches, snow, desert, swamp, volcano), the base camp
-- with its three shops and the bone altar, the boss lairs and the trees.
-- The island is the same every time (fixed noise seeds).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Models = require(script.Parent:WaitForChild("Models"))

local World = {}

local CAMP_R = Config.CampRadius
local SEA = 0
local VOX = 4
local YMIN = -28
local YMAX = 284
local EXTENT = 1320 -- terrain goes from -EXTENT to +EXTENT (a big island: it takes a while to walk between biomes)
World.Edge = 1280 -- invisible wall radius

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
-- Height: rolling hills, big mountain ranges with snowy peaks, valleys
-- that lead from camp to every lair (so mountains never block the way),
-- lakes, beaches and the volcano.
---------------------------------------------------------------------------
local THEME_H = { -- a little extra shaping for each kind of land
	plains = function(x, z) return 0 end,
	forest = function(x, z) return 2 + math.noise(x / 40, z / 40, 11.3) * 5 end,
	rock = function(x, z) return 6 + math.abs(math.noise(x / 70, z / 70, 21.7)) * 14 end,
	swamp = function(x, z) return -6 + math.noise(x / 30, z / 30, 5.1) * 3 end,
	desert = function(x, z) return 3 + math.sin(x / 23 + math.noise(x / 90, z / 90, 2.2) * 4) * 3 end,
	snow = function(x, z) return 10 + math.abs(math.noise(x / 80, z / 80, 31.9)) * 16 end,
	dark = function(x, z) return 4 + math.noise(x / 50, z / 50, 41.4) * 7 end,
	storm = function(x, z) return 8 + math.abs(math.noise(x / 60, z / 60, 51.2)) * 16 end,
	volcano = function(x, z) return 10 end,
}
-- how mountainous each kind of land is
local THEME_MTN = { plains = 0, forest = 0.05, rock = 0.45, swamp = -0.45, desert = -0.25, snow = 0.6, dark = 0.15, storm = 0.5, volcano = -0.3 }

local SIGMA2 = 330 * 330 -- how far each biome spreads around its lair (big biomes)

-- smooth noise with detail (several layers added together)
local function fbm(x, z, seed)
	local v, amp, f = 0, 1, 1
	for i = 1, 4 do
		v = v + amp * math.noise(x * f, z * f, seed + i * 7.31)
		amp = amp * 0.5
		f = f * 2.03
	end
	return v
end

-- sharp ridges for mountain ranges (0 = valley, 1 = ridge top)
local function ridged(x, z, seed)
	local v, amp, f, sum = 0, 1, 1, 0
	for i = 1, 4 do
		local n = math.max(0, 1 - math.abs(math.noise(x * f, z * f, seed + i * 3.17) * 1.7))
		v = v + amp * n * n
		sum = sum + amp
		amp = amp * 0.5
		f = f * 2.1
	end
	return v / sum
end

-- distance from a point to the line from (ax, az) to (bx, bz)
local function segDist(px, pz, ax, az, bx, bz)
	local dx, dz = bx - ax, bz - az
	local len2 = dx * dx + dz * dz
	local t = len2 > 0 and math.clamp(((px - ax) * dx + (pz - az) * dz) / len2, 0, 1) or 0
	local cx, cz = ax + dx * t - px, az + dz * t - pz
	return math.sqrt(cx * cx + cz * cz)
end

-- Valleys: mountains are kept out of these winding valleys so every lair
-- can be reached. Each lair's valley bends partway along, and extra valleys
-- lead off to nowhere special, so the valleys don't give the lairs away.
World.Paths = {} -- each path: { x0, z0, bendX, bendZ, x1, z1 }
do
	local prng = Random.new(77)
	local function bent(ex, ez, side)
		local d = math.sqrt(ex * ex + ez * ez)
		local bend = prng:NextNumber(0.4, 0.6)
		local off = d * prng:NextNumber(0.18, 0.3) * side
		local px, pz = -ez / d, ex / d
		return { 0, 0, ex * bend + px * off, ez * bend + pz * off, ex, ez }
	end
	for i, L in ipairs(World.Lairs) do
		if i == 11 then
			-- the volcano's gate faces camp, so its valley runs straight in
			table.insert(World.Paths, { 0, 0, L.x * 0.5, L.z * 0.5, L.x, L.z })
		else
			table.insert(World.Paths, bent(L.x, L.z, (i % 2 == 0) and 1 or -1))
		end
	end
	for k = 1, 10 do
		local a = k / 10 * math.pi * 2 + prng:NextNumber(-0.25, 0.25)
		local r = prng:NextNumber(480, 1000)
		table.insert(World.Paths, bent(math.cos(a) * r, math.sin(a) * r, (k % 2 == 0) and 1 or -1))
	end
end

-- distance from a point to the nearest valley
local function pathDist(x, z)
	local best = 1e9
	for _, P in ipairs(World.Paths) do
		local d1 = segDist(x, z, P[1], P[2], P[3], P[4])
		local d2 = segDist(x, z, P[3], P[4], P[5], P[6])
		if d1 < best then
			best = d1
		end
		if d2 < best then
			best = d2
		end
	end
	return best
end
World.pathDist = pathDist

-- Height of the land before lakes, arenas and camp are shaped.
-- Also returns which kind of land is strongest here.
local function baseHeight(x, z)
	local d = math.sqrt(x * x + z * z)
	local ang = math.atan2(z, x)
	local coast = 1120 + math.noise(math.cos(ang) * 2.3, math.sin(ang) * 2.3, 1.7) * 120
	local land = smooth(coast, coast - 190, d)

	local h = 11 + fbm(x / 330, z / 330, 3.1) * 13

	local wsum, hm, mtnBias = 1.0, 0, 0
	local best, bestW = "plains", 0.55 + math.noise(x / 40, z / 40, 7.7) * 0.3
	for _, L in ipairs(World.Lairs) do
		local dx, dz = x - L.x, z - L.z
		local dd2 = dx * dx + dz * dz
		if dd2 < 320 * 320 then
			-- every lair stands on land, even near the coast
			land = math.max(land, smooth(300, 180, math.sqrt(dd2)))
		end
		-- biomes fade out near camp, so the safe lands stay green grassland
		local w = math.exp(-dd2 / SIGMA2) * 3 * smooth(Config.SafeRadius * 0.8, Config.SafeRadius + 140, d)
		if w > 0.02 then
			hm = hm + w * THEME_H[L.theme](x, z)
			mtnBias = mtnBias + w * (THEME_MTN[L.theme] or 0)
			wsum = wsum + w
			local jitter = w + math.noise(x / 35, z / 35, 9.9) * 0.4
			if jitter > bestW then
				bestW = jitter
				best = L.theme
			end
		end
	end
	h = h + hm / wsum

	-- mountain ranges, kept out of the safe lands and out of the valleys
	-- that run from camp to each lair
	local mask = smooth(-0.15, 0.2, math.noise(x / 800, z / 800, 77.7) + mtnBias / wsum)
	local open = smooth(Config.SafeRadius + 15, Config.SafeRadius + 110, d)
	if mask > 0 and open > 0 then
		open = math.min(open, smooth(22, 58, pathDist(x, z)))
		h = h + ridged(x / 330, z / 330, 41.3) ^ 1.3 * 210 * mask * open
	end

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
	-- the valleys to the lairs always stay dry, even near the coast
	local spoke = pathDist(x, z)
	if spoke < 26 then
		h = math.max(h, 3.5 * smooth(26, 12, spoke))
		land = math.max(land, smooth(26, 12, spoke))
	end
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

---------------------------------------------------------------------------
-- Lakes: round basins whose water sits at the height of their lowest shore
---------------------------------------------------------------------------
World.Lakes = {}
do
	local rng = Random.new(2024)
	local tries = 0
	while #World.Lakes < 16 and tries < 4000 do
		tries = tries + 1
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(220, 1000)
		local x, z = math.cos(a) * r, math.sin(a) * r
		local rad = rng:NextNumber(38, 80)
		local ok = r - rad > CAMP_R + 35 and pathDist(x, z) > rad + 10
		for _, L in ipairs(World.Lairs) do
			if ok then
				local dx, dz = x - L.x, z - L.z
				ok = math.sqrt(dx * dx + dz * dz) > L.radius + rad + 40
			end
		end
		for _, K in ipairs(World.Lakes) do
			if ok then
				local dx, dz = x - K.x, z - K.z
				ok = math.sqrt(dx * dx + dz * dz) > rad + K.r + 70
			end
		end
		if ok then
			-- the water level is the lowest point around the shore
			local lo, hi = 1e9, -1e9
			for k = 1, 36 do
				local aa = k / 36 * math.pi * 2
				local h, th = baseHeight(x + math.cos(aa) * rad, z + math.sin(aa) * rad)
				if th == "sea" or th == "volcano" then
					lo = -1e9
				end
				lo = math.min(lo, h)
				hi = math.max(hi, h)
			end
			if lo > 3 and hi - lo < 45 then
				table.insert(World.Lakes, { x = x, z = z, r = rad, level = lo - 2, depth = rng:NextNumber(10, 18) })
			end
		end
	end
end

-- the height of the water surface here (the sea, or a lake)
function World.waterTop(x, z)
	for _, K in ipairs(World.Lakes) do
		local dx, dz = x - K.x, z - K.z
		if dx * dx + dz * dz < K.r * K.r then
			return K.level
		end
	end
	return SEA
end

function World.height(x, z)
	local h, theme = baseHeight(x, z)
	local d = math.sqrt(x * x + z * z)
	-- lakes: a bowl below the water level, shallow at the edges
	for _, K in ipairs(World.Lakes) do
		local dx, dz = x - K.x, z - K.z
		local kd2 = dx * dx + dz * dz
		if kd2 < K.r * K.r then
			local f = kd2 / (K.r * K.r)
			h = math.min(h, K.level - 0.8 - (1 - f) * K.depth)
			theme = "lake"
		end
	end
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
	return math.min(h, YMAX - 10), theme
end

local MAT = Enum.Material
-- slope = how many studs the ground rises per stud across
local function surfaceMaterial(theme, h, x, z, slope)
	local n = math.noise(x / 18, z / 18, 61.3)
	local n2 = math.noise(x / 7, z / 7, 12.9)
	if theme == "sea" then
		return MAT.Sand
	end
	if theme == "lake" then
		return n > 0.1 and MAT.Mud or MAT.Sand
	end
	if h < 2.5 and theme ~= "swamp" then
		return MAT.Sand
	end
	-- snow on the high peaks, bare rock on cliffs
	if h > 118 + n * 14 then
		return (slope > 1.4) and MAT.Rock or MAT.Snow
	end
	if slope > 1.05 then
		if theme == "volcano" then
			return MAT.Basalt
		elseif theme == "storm" or theme == "dark" then
			return MAT.Slate
		end
		return n2 > 0.2 and MAT.Slate or MAT.Rock
	end
	if slope > 0.75 and h > 30 then
		return n2 > 0 and MAT.Rock or MAT.Ground
	end
	if theme == "camp" then
		return MAT.Grass
	elseif theme == "forest" then
		return (n > 0.2 and MAT.Ground) or (n2 > 0.25 and MAT.Grass) or MAT.LeafyGrass
	elseif theme == "rock" or theme == "storm" then
		if h > 60 or n > 0.15 then
			return theme == "storm" and MAT.Slate or MAT.Rock
		end
		return n2 > 0.2 and MAT.Ground or MAT.Grass
	elseif theme == "swamp" then
		return n > 0 and MAT.Mud or (n2 > 0 and MAT.Ground or MAT.LeafyGrass)
	elseif theme == "desert" then
		return n > 0.25 and MAT.Sandstone or MAT.Sand
	elseif theme == "snow" then
		if h > 30 or n > -0.1 then
			return n > 0.4 and MAT.Glacier or MAT.Snow
		end
		return MAT.Grass
	elseif theme == "dark" then
		return n > 0 and MAT.Slate or MAT.Ground
	elseif theme == "volcano" then
		return n > 0.2 and MAT.CrackedLava or MAT.Basalt
	end
	if h > 80 then
		return n2 > 0 and MAT.Rock or MAT.Grass
	end
	return (n2 > 0.35 and MAT.LeafyGrass) or MAT.Grass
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
			-- heights for this chunk plus a border (for slopes)
			local hg, tg = {}, {}
			for ix = 0, CH + 1 do
				local hr, tr = {}, {}
				hg[ix] = hr
				tg[ix] = tr
				local wx = x0 + (ix - 0.5) * VOX
				for iz = 0, CH + 1 do
					hr[iz], tr[iz] = World.height(wx, z0 + (iz - 0.5) * VOX)
				end
			end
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
					local h, theme = hg[ix][iz], tg[ix][iz]
					local slope = math.max(math.abs(hg[ix + 1][iz] - hg[ix - 1][iz]), math.abs(hg[ix][iz + 1] - hg[ix][iz - 1])) / (2 * VOX)
					local top = surfaceMaterial(theme, h, wx, wz, slope)
					local under = MAT.Rock
					if top == MAT.Sand or top == MAT.Snow or top == MAT.Sandstone or top == MAT.Mud then
						under = top
					elseif top == MAT.Basalt or top == MAT.CrackedLava then
						under = MAT.Basalt
					elseif top == MAT.Grass or top == MAT.LeafyGrass or top == MAT.Ground then
						under = MAT.Ground
					end
					local wt = World.waterTop(wx, wz)
					for iy = 1, nY do
						local yb = YMIN + (iy - 1) * VOX -- bottom of voxel
						local o = math.clamp((h - yb) / VOX, 0, 1)
						if o > 0.02 and (o >= 0.5 or yb >= wt) then
							mx[iy][iz] = (h - yb < VOX * 2) and top or under
							ox[iy][iz] = o
						elseif yb < wt then
							mx[iy][iz] = MAT.Water
							ox[iy][iz] = math.clamp((wt - yb) / VOX, 0.05, 1)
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

-- how steep the ground is here (studs up per stud across)
function World.slopeAt(x, z)
	local a = World.height(x + 3, z)
	local b = World.height(x - 3, z)
	local c = World.height(x, z + 3)
	local d = World.height(x, z - 3)
	return math.max(math.abs(a - b), math.abs(c - d)) / 6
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

---------------------------------------------------------------------------
-- Shopkeepers: people behind each counter, busy counting their stock
---------------------------------------------------------------------------
local KEEPERS = {
	weapons = { name = "Grizzle the Smith", style = "coins", greeting = "Welcome, hunter! Finest blades on the island.",
		look = { scale = 1.15, skin = Color3.fromRGB(225, 180, 140), shirt = Color3.fromRGB(120, 60, 40), pants = Color3.fromRGB(60, 50, 45), hair = Color3.fromRGB(70, 45, 30),
			beard = true, apron = Color3.fromRGB(90, 60, 40), wide = 1.2, holding = "coin" } },
	armor = { name = "Lila the Armorer", style = "tally", greeting = "Need protection? Try something on!",
		look = { scale = 1.15, skin = Color3.fromRGB(160, 110, 80), shirt = Color3.fromRGB(60, 90, 150), pants = Color3.fromRGB(50, 45, 60), hair = Color3.fromRGB(30, 25, 25),
			bun = true, glasses = true } },
	morphs = { name = "Mystic Moe", style = "potions", greeting = "Ooh! Want to become a monster?",
		look = { scale = 1.15, skin = Color3.fromRGB(240, 205, 170), shirt = Color3.fromRGB(110, 50, 160), pants = Color3.fromRGB(80, 35, 120), hair = Color3.fromRGB(220, 220, 225),
			beard = true, hat = "wizard", hatColor = Color3.fromRGB(90, 40, 150), holding = "potion" } },
}

function World.placeKeeper(camp, shackCF, kind)
	local k = KEEPERS[kind]
	if not k then
		return
	end
	local folderK = camp:FindFirstChild("Keepers") or folder("Keepers", camp)
	local model, p = Models.person(k.name, k.look)
	local rh = model:GetAttribute("RootHeight") or 3
	model:PivotTo(shackCF * CFrame.new(0, 1 + rh, -3.9))
	model:SetAttribute("KeeperStyle", k.style)
	model.Parent = folderK
	-- name over their head, and a greeting the client shows when you come close
	billboard(p.head, k.name, Color3.fromRGB(255, 230, 160), UDim2.fromOffset(200, 34), Vector3.new(0, 2.4, 0), 40)
	local g, label = billboard(p.head, k.greeting, Color3.fromRGB(40, 30, 20), UDim2.fromOffset(260, 56), Vector3.new(0, 4.2, 0), 30)
	g.Name = "Greeting"
	g.Enabled = false
	label.BackgroundTransparency = 0.1
	label.BackgroundColor3 = Color3.fromRGB(255, 250, 235)
	label.TextStrokeTransparency = 1
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = label
	-- their things on the counter
	local function at(x, y, z)
		return shackCF * CFrame.new(x, y, z)
	end
	if k.style == "coins" then
		local xs = { -2.1, -1.3, 1.3, 2.1 }
		for i, h in ipairs({ 0.9, 1.5, 0.6, 1.2 }) do
			P(camp, { Name = "CoinStack", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, 0.7, 0.7), CFrame = at(xs[i], 4.9 + h / 2, -5.2) * CFrame.Angles(0, 0, math.rad(90)),
				Color = Color3.fromRGB(255, 200, 60), Material = Enum.Material.Metal, CanCollide = false })
		end
		P(camp, { Name = "CoinPouch", Shape = Enum.PartType.Ball, Size = Vector3.new(1.2, 1.2, 1.2), CFrame = at(4.6, 5.4, -5.2), Color = Color3.fromRGB(120, 80, 45), Material = Enum.Material.Fabric, CanCollide = false })
	elseif k.style == "tally" then
		P(camp, { Name = "Ledger", Size = Vector3.new(2.2, 0.3, 1.6), CFrame = at(-3.6, 5.05, -5.3) * CFrame.Angles(0, 0.15, 0), Color = Color3.fromRGB(110, 50, 35), Material = Enum.Material.Leather, CanCollide = false })
		P(camp, { Name = "Pages", Size = Vector3.new(2.0, 0.1, 1.4), CFrame = at(-3.6, 5.25, -5.3) * CFrame.Angles(0, 0.15, 0), Color = Color3.fromRGB(245, 238, 215), CanCollide = false })
		P(camp, { Name = "Quill", Size = Vector3.new(0.1, 0.1, 1.2), CFrame = at(-2.3, 5.3, -5.2) * CFrame.Angles(0, 0.6, 0.3), Color = Color3.fromRGB(240, 240, 240), CanCollide = false })
	end
	return model
end

-- barrels, crates, hay, racks, banners, a stone path and benches
function World.buildCampDetails(camp)
	local c = World.CampCenter
	local rng = Random.new(31)
	local function ground(x, z)
		return World.groundY(c.X + x, c.Z + z)
	end
	local function barrel(x, z)
		local y = ground(x, z)
		P(camp, { Name = "Barrel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3.2, 2.6, 2.6), CFrame = CFrame.new(c.X + x, y + 1.6, c.Z + z) * CFrame.Angles(0, 0, math.rad(90)),
			Color = Color3.fromRGB(125, 85, 50), Material = MAT.WoodPlanks })
		for _, h in ipairs({ 0.5, 2.7 }) do
			P(camp, { Name = "Hoop", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, 2.75, 2.75), CFrame = CFrame.new(c.X + x, y + h, c.Z + z) * CFrame.Angles(0, 0, math.rad(90)),
				Color = Color3.fromRGB(70, 70, 75), Material = MAT.Metal, CanCollide = false })
		end
	end
	local function crate(x, z, size)
		local y = ground(x, z)
		local cf = CFrame.new(c.X + x, y + size / 2, c.Z + z) * CFrame.Angles(0, rng:NextNumber(0, 1.5), 0)
		P(camp, { Name = "Crate", Size = Vector3.new(size, size, size), CFrame = cf, Color = Color3.fromRGB(165, 120, 75), Material = MAT.WoodPlanks })
		for _, axis in ipairs({ CFrame.Angles(0, 0, 0.785), CFrame.Angles(0, 0, -0.785) }) do
			P(camp, { Name = "CrateBrace", Size = Vector3.new(size * 1.3, 0.3, size + 0.1), CFrame = cf * axis, Color = Color3.fromRGB(120, 85, 50), Material = MAT.Wood, CanCollide = false })
		end
	end
	-- a supply corner on the east side
	for _, b in ipairs({ { 44, -10 }, { 47, -6 }, { 44, -3 }, { 50, 2 } }) do
		barrel(b[1], b[2])
	end
	crate(40, 6, 3)
	crate(43, 9, 2.4)
	crate(39.5, 11, 2)
	for k = 1, 2 do
		local y = ground(48, 12 + k * 3.6)
		P(camp, { Name = "HayBale", Size = Vector3.new(4, 2.4, 2.6), CFrame = CFrame.new(c.X + 48, y + 1.2, c.Z + 12 + k * 3.6) * CFrame.Angles(0, 0.2 * k, 0), Color = Color3.fromRGB(225, 195, 110), Material = MAT.Grass })
	end
	-- log benches around the campfire
	for k = 0, 2 do
		local a = k / 3 * math.pi * 2 + 0.5
		local x, z = math.cos(a) * 8.5, math.sin(a) * 8.5
		local y = ground(x, z)
		P(camp, { Name = "LogBench", Shape = Enum.PartType.Cylinder, Size = Vector3.new(6, 1.6, 1.6), CFrame = CFrame.new(c.X + x, y + 0.8, c.Z + z) * CFrame.Angles(0, -a + math.pi / 2, 0),
			Color = Color3.fromRGB(95, 66, 42), Material = MAT.Wood })
	end
	-- stone path from the gate toward the fire
	for k = 0, 9 do
		local z = 68 - k * 3.2
		local x = math.sin(k * 0.9) * 0.8
		if z > 40 then
			local y = ground(x, z)
			P(camp, { Name = "PathStone", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, rng:NextNumber(2.6, 3.4), rng:NextNumber(2.6, 3.4)),
				CFrame = CFrame.new(c.X + x + rng:NextNumber(-0.6, 0.6), y + 0.05, c.Z + z) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(140, 138, 132), Material = MAT.Slate, CanCollide = false })
		end
	end
	-- banners on poles inside the gate
	for _, side in ipairs({ -1, 1 }) do
		local x, z = side * 15, 60
		local y = ground(x, z)
		P(camp, { Name = "BannerPole", Shape = Enum.PartType.Cylinder, Size = Vector3.new(14, 0.6, 0.6), CFrame = CFrame.new(c.X + x, y + 7, c.Z + z) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(80, 60, 40), Material = MAT.Wood })
		P(camp, { Name = "Banner", Size = Vector3.new(3, 5, 0.15), CFrame = CFrame.new(c.X + x + side * 1.6, y + 11, c.Z + z), Color = side < 0 and Color3.fromRGB(180, 40, 40) or Color3.fromRGB(40, 80, 170), Material = MAT.Fabric, CanCollide = false })
		P(camp, { Name = "BannerTrim", Size = Vector3.new(3.1, 0.4, 0.2), CFrame = CFrame.new(c.X + x + side * 1.6, y + 8.6, c.Z + z), Color = Color3.fromRGB(230, 190, 60), Material = MAT.Fabric, CanCollide = false })
	end
	-- a weapon rack, an armor stand and a potion shelf beside the shops
	local function nearShop(angDeg, off)
		local a = math.rad(angDeg - 90 + off)
		return math.cos(a) * 36, math.sin(a) * 36
	end
	do
		local x, z = nearShop(-60, -17)
		local y = ground(x, z)
		local cf = CFrame.lookAt(Vector3.new(c.X + x, y, c.Z + z), Vector3.new(c.X, y, c.Z))
		P(camp, { Name = "Rack", Size = Vector3.new(5, 0.4, 0.6), CFrame = cf * CFrame.new(0, 3.2, 0), Color = Color3.fromRGB(95, 66, 42), Material = MAT.Wood })
		for _, sx in ipairs({ -2.2, 2.2 }) do
			P(camp, { Name = "RackLeg", Size = Vector3.new(0.4, 3.4, 0.4), CFrame = cf * CFrame.new(sx, 1.7, 0), Color = Color3.fromRGB(95, 66, 42), Material = MAT.Wood })
		end
		for k = -1, 1 do
			P(camp, { Name = "RackBlade", Size = Vector3.new(0.3, 3.6, 0.1), CFrame = cf * CFrame.new(k * 1.4, 2.4, -0.4) * CFrame.Angles(0.2, 0, 0), Color = Color3.fromRGB(200, 205, 215), Material = MAT.Metal, CanCollide = false })
		end
	end
	do
		local x, z = nearShop(0, -17)
		local y = ground(x, z)
		P(camp, { Name = "StandPost", Size = Vector3.new(0.5, 4.5, 0.5), CFrame = CFrame.new(c.X + x, y + 2.25, c.Z + z), Color = Color3.fromRGB(95, 66, 42), Material = MAT.Wood })
		P(camp, { Name = "StandChest", Size = Vector3.new(2.4, 2.2, 1.2), CFrame = CFrame.lookAt(Vector3.new(c.X + x, y + 3.8, c.Z + z), Vector3.new(c.X, y + 3.8, c.Z)), Color = Color3.fromRGB(190, 195, 205), Material = MAT.Metal })
		P(camp, { Name = "StandHelmet", Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.4, 1.4), CFrame = CFrame.new(c.X + x, y + 5.4, c.Z + z), Color = Color3.fromRGB(190, 195, 205), Material = MAT.Metal })
	end
	do
		local x, z = nearShop(60, 17)
		local y = ground(x, z)
		local cf = CFrame.lookAt(Vector3.new(c.X + x, y, c.Z + z), Vector3.new(c.X, y, c.Z))
		for _, h in ipairs({ 1.2, 3.0 }) do
			P(camp, { Name = "Shelf", Size = Vector3.new(5, 0.3, 1.4), CFrame = cf * CFrame.new(0, h, 0), Color = Color3.fromRGB(95, 66, 42), Material = MAT.Wood })
			for k = -2, 2 do
				local col = ({ Color3.fromRGB(190, 90, 255), Color3.fromRGB(90, 255, 160), Color3.fromRGB(255, 100, 100), Color3.fromRGB(110, 180, 255), Color3.fromRGB(255, 220, 90) })[k + 3]
				P(camp, { Name = "PotionBottle", Shape = Enum.PartType.Ball, Size = Vector3.new(0.8, 0.8, 0.8), CFrame = cf * CFrame.new(k * 0.95, h + 0.55, 0), Color = col, Material = MAT.Neon, Transparency = 0.15, CanCollide = false })
			end
		end
		for _, sx in ipairs({ -2.4, 2.4 }) do
			P(camp, { Name = "ShelfLeg", Size = Vector3.new(0.3, 3.4, 1.4), CFrame = cf * CFrame.new(sx, 1.7, 0), Color = Color3.fromRGB(95, 66, 42), Material = MAT.Wood })
		end
	end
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
		{ "MAGIC", Color3.fromRGB(140, 70, 200), 60, "morphs" },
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
		World.placeKeeper(camp, cf, s[4])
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
	World.buildCampDetails(camp)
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
		billboard(post, label, Color3.fromRGB(255, 200, 120), UDim2.fromOffset(320, 70), Vector3.new(0, 9, 0), 40)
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
-- Trees, bushes, flowers, mushrooms, logs and boulders
---------------------------------------------------------------------------
local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local LEAF = { rgb(64, 122, 52), rgb(78, 140, 58), rgb(55, 110, 48), rgb(92, 150, 62), rgb(70, 132, 45) }
local BARK = { rgb(92, 66, 44), rgb(105, 76, 50), rgb(82, 60, 42) }

local function pick(list, rng)
	return list[rng:NextInteger(1, #list)]
end

-- a round log/branch from point a to point b
local function cyl(parent, name, a, b, diam, color, mat, collide)
	local len = (b - a).Magnitude
	return P(parent, { Name = name, Shape = Enum.PartType.Cylinder, Size = Vector3.new(len, diam, diam),
		CFrame = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0), Color = color, Material = mat or MAT.Wood, CanCollide = collide ~= false })
end

-- a soft, slightly flattened clump of leaves (smooth oval, not a perfect ball)
local function leafBall(parent, pos, d, color, mat)
	local spin = (pos.X * 0.37 + pos.Z * 0.73) % (math.pi * 2)
	local p = P(parent, { Name = "Leaves", Size = Vector3.new(d * 1.25, d * 0.85, d * 1.12), CFrame = CFrame.new(pos) * CFrame.Angles(0, spin, 0),
		Color = color, Material = mat or MAT.LeafyGrass, CanCollide = false, CastShadow = d > 6 })
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

-- big leafy tree: flared roots, a tapering trunk that leans a little,
-- branches, and a full crown of leaf clusters
local function oak(parent, pos, s, rng)
	local m = Instance.new("Model")
	m.Name = "Oak"
	local bark = pick(BARK, rng)
	local H = 20 * s
	cyl(m, "Roots", pos - Vector3.new(0, 1.5, 0), pos + Vector3.new(0, 2.5 * s, 0), 3.8 * s, bark)
	local lean = Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)) * 0.07
	local p1 = pos + Vector3.new(0, H * 0.45, 0) + lean * H * 0.45
	local p2 = p1 + Vector3.new(0, H * 0.32, 0) + lean * H * 0.5
	local p3 = p2 + Vector3.new(0, H * 0.25, 0) - lean * H * 0.3
	cyl(m, "Trunk", pos, p1, 2.7 * s, bark)
	cyl(m, "Trunk", p1, p2, 2.1 * s, bark)
	cyl(m, "Trunk", p2, p3, 1.5 * s, bark, MAT.Wood, false)
	local base = pick(LEAF, rng)
	local first
	for k = 1, 4 do
		local ang = k * math.pi / 2 + rng:NextNumber(-0.5, 0.5)
		local from = p1:Lerp(p3, rng:NextNumber(0.25, 0.95))
		local dir = Vector3.new(math.cos(ang), rng:NextNumber(0.45, 0.9), math.sin(ang)).Unit
		local tip = from + dir * rng:NextNumber(7, 10) * s
		cyl(m, "Branch", from, tip, 0.9 * s, bark, MAT.Wood, false)
		local c = base:Lerp(pick(LEAF, rng), 0.5)
		local leaf = leafBall(m, tip + Vector3.new(0, rng:NextNumber(0, 2), 0) * s, rng:NextNumber(9, 12) * s, c)
		first = first or leaf
	end
	for _ = 1, 3 do
		leafBall(m, p3 + Vector3.new(rng:NextNumber(-3, 3), rng:NextNumber(0, 3), rng:NextNumber(-3, 3)) * s, rng:NextNumber(10, 13) * s, base:Lerp(pick(LEAF, rng), 0.4))
	end
	m.Parent = parent
	return m, p2, first
end

-- tall white-barked birch with light leaves
local function birch(parent, pos, s, rng)
	local m = Instance.new("Model")
	m.Name = "Birch"
	local H = 22 * s
	local top = pos + Vector3.new(rng:NextNumber(-1, 1), H, rng:NextNumber(-1, 1))
	cyl(m, "Trunk", pos - Vector3.new(0, 1, 0), pos:Lerp(top, 0.55), 1.5 * s, rgb(230, 228, 220))
	cyl(m, "Trunk", pos:Lerp(top, 0.55), top, 1.0 * s, rgb(225, 222, 212), MAT.Wood, false)
	for k = 1, 4 do
		local y = pos:Lerp(top, 0.15 + k * 0.16)
		P(m, { Name = "Mark", Size = Vector3.new(0.4, 0.3, 0.2) * s, CFrame = CFrame.new(y) * CFrame.Angles(0, k * 1.7, 0) * CFrame.new(0, 0, -0.7 * s), Color = rgb(40, 40, 40), CanCollide = false })
	end
	local first
	for k = 1, 6 do
		local leaf = leafBall(m, top:Lerp(pos, rng:NextNumber(0, 0.35)) + Vector3.new(rng:NextNumber(-3.5, 3.5), rng:NextNumber(-1, 2), rng:NextNumber(-3.5, 3.5)) * s, rng:NextNumber(6, 8.5) * s, rgb(120, 175, 70):Lerp(rgb(160, 200, 80), rng:NextNumber()))
		first = first or leaf
		local _ = k
	end
	m.Parent = parent
	return m, top - Vector3.new(0, 4 * s, 0), first
end

-- tall pine made of stacked round layers (snowy in the mountains)
local function pine(parent, pos, s, rng, snowy)
	local m = Instance.new("Model")
	m.Name = "Pine"
	local H = 30 * s
	cyl(m, "Trunk", pos - Vector3.new(0, 1, 0), pos + Vector3.new(0, H * 0.55, 0), 2.0 * s, rgb(80, 55, 38))
	cyl(m, "Trunk", pos + Vector3.new(0, H * 0.55, 0), pos + Vector3.new(0, H, 0), 1.2 * s, rgb(80, 55, 38), MAT.Wood, false)
	local green = rgb(38, 88, 52):Lerp(rgb(50, 105, 60), rng:NextNumber())
	local first
	local tiers = 8
	for k = 1, tiers do
		local f = (k - 1) / tiers
		local y = H * 0.22 + f * H * 0.72
		local w = 15 * s * (1 - f * 0.88)
		local layer = P(m, { Name = "Leaves", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.6 * s, w, w),
			CFrame = CFrame.new(pos + Vector3.new(0, y, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = green:Lerp(rgb(30, 70, 40), f * 0.3), Material = MAT.LeafyGrass, CanCollide = false })
		first = first or layer
		if snowy then
			P(m, { Name = "Snow", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6 * s, w * 0.85, w * 0.85),
				CFrame = CFrame.new(pos + Vector3.new(0, y + 1.5 * s, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(240, 245, 250), Material = MAT.Snow, CanCollide = false })
		end
	end
	leafBall(m, pos + Vector3.new(0, H * 0.97, 0), 2.4 * s, snowy and rgb(240, 245, 250) or green, snowy and MAT.Snow or MAT.LeafyGrass)
	m.Parent = parent
	return m, pos + Vector3.new(0, H * 0.5, 0), first
end

local function deadTree(parent, pos, s, rng)
	local m = Instance.new("Model")
	m.Name = "DeadTree"
	local bark = rgb(78, 70, 62)
	local H = 17 * s
	local mid = pos + Vector3.new(rng:NextNumber(-1.5, 1.5), H * 0.55, rng:NextNumber(-1.5, 1.5))
	local top = mid + Vector3.new(rng:NextNumber(-2, 2), H * 0.45, rng:NextNumber(-2, 2))
	local trunk = cyl(m, "Trunk", pos - Vector3.new(0, 1, 0), mid, 2.0 * s, bark)
	cyl(m, "Trunk", mid, top, 1.2 * s, bark, MAT.Wood, false)
	for k = 1, 5 do
		local ang = k * 1.3 + rng:NextNumber(0, 0.6)
		local from = mid:Lerp(top, rng:NextNumber(0, 0.9))
		local dir = Vector3.new(math.cos(ang), rng:NextNumber(0.3, 1), math.sin(ang)).Unit
		local tip = from + dir * rng:NextNumber(4, 8) * s
		cyl(m, "Branch", from, tip, 0.55 * s, bark, MAT.Wood, false)
		cyl(m, "Twig", tip, tip + (dir + Vector3.new(rng:NextNumber(-0.6, 0.6), 0.4, rng:NextNumber(-0.6, 0.6))).Unit * 3 * s, 0.3 * s, bark, MAT.Wood, false)
	end
	m.Parent = parent
	return m, mid, trunk
end

local function cactus(parent, pos, s, rng)
	local m = Instance.new("Model")
	m.Name = "Cactus"
	local green = rgb(70, 135, 70)
	local H = 11 * s
	cyl(m, "Stem", pos - Vector3.new(0, 1, 0), pos + Vector3.new(0, H, 0), 2.2 * s, green, MAT.Grass)
	leafBall(m, pos + Vector3.new(0, H, 0), 2.2 * s, green, MAT.Grass)
	for side = -1, 1, 2 do
		local y = H * rng:NextNumber(0.35, 0.6)
		local elbow = pos + Vector3.new(side * 2.4 * s, y, 0)
		cyl(m, "Arm", pos + Vector3.new(0, y, 0), elbow, 1.4 * s, green, MAT.Grass, false)
		cyl(m, "Arm", elbow, elbow + Vector3.new(0, 3.5 * s, 0), 1.4 * s, green, MAT.Grass, false)
		leafBall(m, elbow + Vector3.new(0, 3.5 * s, 0), 1.4 * s, green, MAT.Grass)
	end
	m.Parent = parent
end

local function rock(parent, pos, s, rng, color)
	-- a few overlapping round stones look smoother than one block
	local col = color or rgb(118, 116, 112):Lerp(rgb(140, 136, 128), rng:NextNumber())
	-- smooth, uneven boulders (stretched ovals at odd angles)
	for k = 1, 4 do
		local d = (k == 1 and 5 or rng:NextNumber(2.4, 3.8)) * s
		local off = k == 1 and Vector3.new() or Vector3.new(rng:NextNumber(-2, 2), 0, rng:NextNumber(-2, 2)) * s
		local size = Vector3.new(d * rng:NextNumber(1.0, 1.5), d * rng:NextNumber(0.6, 0.9), d * rng:NextNumber(0.9, 1.3))
		local stone = P(parent, { Name = "Rock", Size = size, CFrame = CFrame.new(pos + off + Vector3.new(0, size.Y * 0.25, 0)) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6.28), rng:NextNumber(-0.3, 0.3)),
			Color = col, Material = k == 1 and MAT.Rock or MAT.Slate })
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = stone
	end
end

local function bush(parent, pos, s, rng, flowers)
	local base = pick(LEAF, rng)
	for k = 1, 3 do
		local d = rng:NextNumber(2.6, 4.2) * s
		leafBall(parent, pos + Vector3.new(rng:NextNumber(-1.5, 1.5) * s, d * 0.3, rng:NextNumber(-1.5, 1.5) * s), d, base:Lerp(pick(LEAF, rng), 0.5))
		local _ = k
	end
	if flowers then
		local fc = pick({ rgb(255, 90, 110), rgb(255, 230, 90), rgb(240, 240, 255), rgb(200, 120, 255) }, rng)
		for _ = 1, 5 do
			P(parent, { Name = "Blossom", Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.6, 0.6), CFrame = CFrame.new(pos + Vector3.new(rng:NextNumber(-2, 2), rng:NextNumber(1.5, 3.2), rng:NextNumber(-2, 2)) * s),
				Color = fc, Material = MAT.SmoothPlastic, CanCollide = false, CastShadow = false })
		end
	end
end

local FLOWER_COLORS = { rgb(255, 90, 110), rgb(255, 230, 90), rgb(240, 240, 255), rgb(200, 120, 255), rgb(255, 150, 60), rgb(110, 160, 255) }
local function flowers(parent, pos, rng)
	local c = pick(FLOWER_COLORS, rng)
	for _ = 1, 4 do
		local p = pos + Vector3.new(rng:NextNumber(-2.5, 2.5), 0, rng:NextNumber(-2.5, 2.5))
		P(parent, { Name = "Flower", Shape = Enum.PartType.Ball, Size = Vector3.new(0.8, 0.8, 0.8), CFrame = CFrame.new(p + Vector3.new(0, 0.6, 0)), Color = c, CanCollide = false, CastShadow = false })
	end
end

local function mushroom(parent, pos, rng, glowing)
	local lit = glowing and rng:NextNumber() < 0.3 -- only some clusters light up the ground
	for _ = 1, rng:NextInteger(1, 3) do
		local p = pos + Vector3.new(rng:NextNumber(-1.5, 1.5), 0, rng:NextNumber(-1.5, 1.5))
		local h = rng:NextNumber(0.8, 1.8)
		P(parent, { Name = "MushroomStem", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, 0.4, 0.4), CFrame = CFrame.new(p + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(235, 228, 210), CanCollide = false })
		local cap = P(parent, { Name = "MushroomCap", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 1.5, 1.5), CFrame = CFrame.new(p + Vector3.new(0, h, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = glowing and rgb(120, 220, 255) or rgb(200, 50, 40), Material = glowing and MAT.Neon or MAT.SmoothPlastic, CanCollide = false })
		if lit then
			lit = false
			local l = Instance.new("PointLight")
			l.Color = rgb(120, 220, 255)
			l.Range = 8
			l.Brightness = 0.8
			l.Parent = cap
		end
	end
end

local function fallenLog(parent, pos, s, rng)
	local ang = rng:NextNumber(0, math.pi)
	local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
	local len = rng:NextNumber(10, 16) * s
	local d = rng:NextNumber(2, 2.8) * s
	cyl(parent, "FallenLog", pos - dir * len / 2 + Vector3.new(0, d * 0.4, 0), pos + dir * len / 2 + Vector3.new(0, d * 0.4, 0), d, pick(BARK, rng))
	leafBall(parent, pos + Vector3.new(0, d * 0.8, 0) + dir * rng:NextNumber(-3, 3), d * 0.8, rgb(80, 120, 50), MAT.Grass)
end

local DENSITY = { forest = 0.2, plains = 0.035, swamp = 0.1, snow = 0.09, dark = 0.1, rock = 0.04, desert = 0.025, storm = 0.02, volcano = 0, camp = 0, sea = 0, lake = 0 }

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

local function nearLake(x, z, pad)
	for _, K in ipairs(World.Lakes) do
		local dx, dz = x - K.x, z - K.z
		if dx * dx + dz * dz < (K.r + pad) ^ 2 then
			return true
		end
	end
	return false
end

function World.buildNature(parent)
	local nat = folder("Nature", parent)
	local trees = folder("Trees", nat)
	local ground = folder("Ground", nat)
	local rng = Random.new(12345)
	-- trees (and big boulders on mountainsides)
	local STEP = 15
	local count = 0
	for gx = -EXTENT + STEP, EXTENT - STEP, STEP do
		for gz = -EXTENT + STEP, EXTENT - STEP, STEP do
			local x = gx + rng:NextNumber(-6, 6)
			local z = gz + rng:NextNumber(-6, 6)
			local roll = rng:NextNumber()
			local d = math.sqrt(x * x + z * z)
			if d > CAMP_R + 18 and d < 1220 and not nearLair(x, z, 12) and not nearLake(x, z, 6) then
				local h, theme = World.height(x, z)
				local dens = DENSITY[theme] or 0
				if h > 2.5 and roll < dens and h < (theme == "snow" and 125 or 100) and World.slopeAt(x, z) < 0.8 then
					local y, mat = World.groundY(x, z)
					if mat ~= Enum.Material.Water then
						local pos = Vector3.new(x, y, z)
						local s = rng:NextNumber(0.9, 1.35)
						local kindRoll = rng:NextNumber()
						if theme == "desert" then
							cactus(trees, pos, s * 0.9, rng)
						elseif theme == "snow" or h > 75 then
							local _, canopy, leaf = pine(trees, pos, s, rng, theme == "snow" or h > 90)
							table.insert(World.Trees, { pos = pos, canopy = canopy, leaf = leaf, theme = theme })
						elseif theme == "swamp" or theme == "dark" then
							local _, canopy, leaf = deadTree(trees, pos, s, rng)
							table.insert(World.Trees, { pos = pos, canopy = canopy, leaf = leaf, theme = theme })
						elseif (theme == "forest" and kindRoll < 0.3) or (theme == "rock" and kindRoll < 0.6) then
							local _, canopy, leaf = pine(trees, pos, s, rng, false)
							table.insert(World.Trees, { pos = pos, canopy = canopy, leaf = leaf, theme = theme })
						elseif theme == "plains" and kindRoll < 0.4 then
							local _, canopy, leaf = birch(trees, pos, s, rng)
							table.insert(World.Trees, { pos = pos, canopy = canopy, leaf = leaf, theme = theme })
						else
							local _, canopy, leaf = oak(trees, pos, s, rng)
							table.insert(World.Trees, { pos = pos, canopy = canopy, leaf = leaf, theme = theme })
						end
						count = count + 1
					end
				elseif h > 2.5 and roll > 0.975 then
					local y = World.groundY(x, z)
					local col = (theme == "desert") and rgb(200, 160, 110) or (theme == "volcano" and rgb(40, 35, 35)) or nil
					local big = h > 50 and 1.8 or 1
					rock(ground, Vector3.new(x, y, z), rng:NextNumber(0.8, 1.6) * big, rng, col)
				end
			end
		end
		if gx % 120 == 0 then
			task.wait()
		end
	end
	-- bushes, flowers, mushrooms and fallen logs
	local GSTEP = 10
	for gx = -EXTENT + GSTEP, EXTENT - GSTEP, GSTEP do
		for gz = -EXTENT + GSTEP, EXTENT - GSTEP, GSTEP do
			local roll = rng:NextNumber()
			if roll < 0.1 then
				local x = gx + rng:NextNumber(-4, 4)
				local z = gz + rng:NextNumber(-4, 4)
				local d = math.sqrt(x * x + z * z)
				if d > CAMP_R + 6 and d < 1220 and not nearLair(x, z, 4) and not nearLake(x, z, 2) then
					local h, theme = World.height(x, z)
					if h > 2.5 and h < 95 and (theme == "plains" or theme == "forest" or theme == "swamp" or theme == "dark" or theme == "rock") then
						local y, mat = World.groundY(x, z)
						if mat ~= Enum.Material.Water and World.slopeAt(x, z) < 0.6 then
							local pos = Vector3.new(x, y, z)
							local r2 = rng:NextNumber()
							if theme == "swamp" or theme == "dark" then
								if r2 < 0.5 then
									mushroom(ground, pos, rng, theme == "dark" or r2 < 0.15)
								elseif r2 < 0.7 then
									fallenLog(ground, pos, rng:NextNumber(0.8, 1.2), rng)
								end
							elseif r2 < 0.45 then
								bush(ground, pos, rng:NextNumber(0.8, 1.2), rng, r2 < 0.12)
							elseif r2 < 0.8 and theme ~= "rock" then
								flowers(ground, pos, rng)
							elseif r2 < 0.9 and theme == "forest" then
								mushroom(ground, pos, rng, false)
							elseif theme == "forest" then
								fallenLog(ground, pos, rng:NextNumber(0.8, 1.2), rng)
							end
						end
					end
				end
			end
		end
		if gx % 100 == 0 then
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
	while placed < 90 and tries < 8000 do
		tries = tries + 1
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(CAMP_R + 40, 1120)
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
