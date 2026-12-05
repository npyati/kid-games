-- Gear: weapon tools, armor you can see, morphs, and the stats they give.

local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"))

local Gear = {}

local MAT = Enum.Material

local function piece(parent, name, size, color, mat, shape)
	local p = Instance.new("Part")
	p.Name = name
	if shape then
		p.Shape = shape
	end
	p.Size = size
	p.Color = color
	p.Material = mat or MAT.SmoothPlastic
	p.Anchored = false
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function attach(base, part, offset)
	part.CFrame = base.CFrame * offset
	local w = Instance.new("WeldConstraint")
	w.Part0 = base
	w.Part1 = part
	w.Parent = part
	return part
end

local function light(part, color, range)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range or 8
	l.Brightness = 1.2
	l.Parent = part
end

---------------------------------------------------------------------------
-- WEAPONS. The weapon points along the Handle's +Z (forward out of the fist).
---------------------------------------------------------------------------
function Gear.buildTool(w)
	local tool = Instance.new("Tool")
	tool.Name = w.name
	tool.ToolTip = w.name
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.Grip = CFrame.new(0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 1, 0)
	tool:SetAttribute("WeaponId", w.id)

	local k = w.big and 1.4 or 1
	local bladeMat = w.glow and MAT.Neon or MAT.Metal
	if w.id == 1 then
		bladeMat = MAT.Wood
	elseif w.id == 3 then
		bladeMat = MAT.Slate
	end
	local gripMat = MAT.Wood

	local handle = piece(tool, "Handle", Vector3.new(0.35, 0.35, 1.4) * k, w.grip, gripMat)
	handle.CFrame = CFrame.new()
	local function add(name, size, color, mat, offset, shape)
		return attach(handle, piece(tool, name, size * k, color, mat, shape), CFrame.new(offset.Position * k) * (offset - offset.Position))
	end

	local kind = w.kind
	if kind == "sword" or kind == "dagger" or kind == "katana" then
		local len = (kind == "dagger" and 1.6) or (kind == "katana" and 3.6) or 3.2
		local wid = (kind == "katana" and 0.28) or (kind == "dagger" and 0.4) or 0.5
		add("Pommel", Vector3.new(0.5, 0.5, 0.5), w.color, MAT.Metal, CFrame.new(0, 0, -0.85), Enum.PartType.Ball)
		if kind == "katana" then
			add("Guard", Vector3.new(0.15, 1, 1), w.grip, MAT.Metal, CFrame.new(0, 0, 0.78) * CFrame.Angles(0, math.pi / 2, 0), Enum.PartType.Cylinder)
		else
			add("Guard", Vector3.new(1.5, 0.3, 0.3), w.grip, MAT.Metal, CFrame.new(0, 0, 0.8))
		end
		local blade = add("Blade", Vector3.new(wid, 0.12, len), w.color, bladeMat, CFrame.new(0, 0, 0.9 + len / 2))
		add("Tip", Vector3.new(wid * 0.6, 0.1, 0.5), w.color, bladeMat, CFrame.new(0, 0, 0.9 + len + 0.2))
		if w.glow then
			light(blade, w.color, 10)
		end
	elseif kind == "axe" or kind == "hammer" then
		add("Shaft", Vector3.new(0.28, 0.28, 2.8), w.grip, gripMat, CFrame.new(0, 0, 2.0))
		local head
		if kind == "axe" then
			head = add("AxeHead", Vector3.new(1.5, 0.25, 1.3), w.color, bladeMat, CFrame.new(0.7, 0, 3.0))
			add("Back", Vector3.new(0.5, 0.35, 0.6), w.color, bladeMat, CFrame.new(-0.35, 0, 3.0))
		else
			head = add("HammerHead", Vector3.new(1.9, 1.0, 1.0), w.color, bladeMat, CFrame.new(0, 0, 3.4))
		end
		if w.glow then
			light(head, w.color, 10)
		end
	elseif kind == "spear" then
		add("Shaft", Vector3.new(0.25, 0.25, 5), w.grip, gripMat, CFrame.new(0, 0, 3.1))
		local tip = add("SpearTip", Vector3.new(0.45, 0.12, 1.3), w.color, bladeMat, CFrame.new(0, 0, 6.2))
		add("Collar", Vector3.new(0.4, 0.4, 0.3), w.color, MAT.Metal, CFrame.new(0, 0, 5.5))
		if w.glow then
			light(tip, w.color, 10)
		end
	elseif kind == "scythe" then
		add("Shaft", Vector3.new(0.25, 0.25, 4.4), w.grip, gripMat, CFrame.new(0, 0, 2.8))
		local blade = add("ScytheBlade", Vector3.new(2.6, 0.12, 0.5), w.color, bladeMat, CFrame.new(1.25, 0, 4.85))
		add("ScytheTip", Vector3.new(0.9, 0.1, 0.4), w.color, bladeMat, CFrame.new(2.6, 0, 4.55) * CFrame.Angles(0, -0.5, 0))
		if w.glow then
			light(blade, w.color, 10)
		end
	elseif kind == "staff" then
		add("Shaft", Vector3.new(0.3, 0.3, 4), w.grip, gripMat, CFrame.new(0, 0, 2.6))
		add("Claw", Vector3.new(0.7, 0.7, 0.3), w.grip, MAT.Wood, CFrame.new(0, 0, 4.6))
		local orb = add("Orb", Vector3.new(0.9, 0.9, 0.9), w.color, MAT.Neon, CFrame.new(0, 0, 5.1), Enum.PartType.Ball)
		light(orb, w.color, 12)
	end
	return tool
end

---------------------------------------------------------------------------
-- Character helpers (work for R15 and R6 avatars)
---------------------------------------------------------------------------
local function torsoOf(char)
	return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
end

local function armsOf(char)
	local r = char:FindFirstChild("RightUpperArm") or char:FindFirstChild("Right Arm")
	local l = char:FindFirstChild("LeftUpperArm") or char:FindFirstChild("Left Arm")
	return l, r
end

local function clearFolder(char, name)
	local f = char:FindFirstChild(name)
	if f then
		f:Destroy()
	end
	f = Instance.new("Folder")
	f.Name = name
	f.Parent = char
	return f
end

---------------------------------------------------------------------------
-- ARMOR you can see
---------------------------------------------------------------------------
function Gear.applyArmor(char, armorId)
	local f = clearFolder(char, "ArmorParts")
	local a = Config.Armors[armorId]
	if not a then
		return
	end
	local torso = torsoOf(char)
	if not torso then
		return
	end
	local mat = MAT.Metal
	if armorId == 1 then
		mat = MAT.Leather
	elseif armorId == 2 then
		mat = MAT.DiamondPlate
	elseif a.name == "Frost Plate" then
		mat = MAT.Ice
	end
	local trimMat = a.glow and MAT.Neon or MAT.SmoothPlastic
	local ts = torso.Size
	attach(torso, piece(f, "Chest", Vector3.new(ts.X * 1.1, ts.Y * 0.88, ts.Z * 1.3), a.color, mat), CFrame.new(0, ts.Y * 0.04, 0))
	attach(torso, piece(f, "Trim", Vector3.new(ts.X * 0.3, ts.Y * 0.7, 0.1), a.trim, trimMat), CFrame.new(0, 0, -ts.Z * 0.66))
	local lower = char:FindFirstChild("LowerTorso")
	if lower then
		attach(lower, piece(f, "Belt", Vector3.new(lower.Size.X * 1.12, lower.Size.Y * 0.5, lower.Size.Z * 1.3), a.trim, trimMat), CFrame.new(0, lower.Size.Y * 0.1, 0))
	else
		attach(torso, piece(f, "Belt", Vector3.new(ts.X * 1.12, 0.35, ts.Z * 1.32), a.trim, trimMat), CFrame.new(0, -ts.Y * 0.42, 0))
	end
	local l, r = armsOf(char)
	for _, arm in ipairs({ l, r }) do
		if arm then
			attach(arm, piece(f, "Shoulder", Vector3.new(arm.Size.X * 1.4, 0.5, arm.Size.Z * 1.4), a.color, mat), CFrame.new(0, arm.Size.Y / 2 - 0.1, 0))
		end
	end
	local head = char:FindFirstChild("Head")
	if head and armorId >= 3 then
		local hy = math.min(head.Size.Y, 1.3)
		attach(head, piece(f, "Helmet", Vector3.new(hy * 1.15, hy * 0.5, hy * 1.15), a.color, mat), CFrame.new(0, hy * 0.38, 0))
		if armorId >= 6 then
			attach(head, piece(f, "Crest", Vector3.new(0.15, hy * 0.45, hy * 0.9), a.trim, trimMat), CFrame.new(0, hy * 0.75, 0))
		end
	end
	if a.glow then
		light(f:FindFirstChild("Trim") or torso, a.trim, 8)
	end
end

---------------------------------------------------------------------------
-- MORPHS: cover the avatar with a new body that moves with its limbs
---------------------------------------------------------------------------
local function hidePart(d)
	if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
		d.Transparency = 1
	elseif d:IsA("Decal") then
		d.Transparency = 1
	end
end

local function partGroup(name)
	if name == "Head" then
		return "head"
	elseif name == "UpperTorso" or name == "LowerTorso" or name == "Torso" then
		return "body"
	elseif string.find(name, "Arm") or string.find(name, "Hand") then
		return "arm"
	elseif string.find(name, "Leg") or string.find(name, "Foot") then
		return "leg"
	end
	return nil
end

function Gear.applyMorph(char, morphId)
	local m = Config.Morphs[morphId]
	local old = char:FindFirstChild("MorphParts")
	if old then
		old:Destroy()
	end
	if not m then
		return
	end
	-- hide the avatar's own body, face and accessories (now and later)
	local skinFolder = Instance.new("Folder")
	skinFolder.Name = "MorphParts"
	for _, d in ipairs(char:GetDescendants()) do
		hidePart(d)
	end
	char.DescendantAdded:Connect(function(d)
		if not d:IsDescendantOf(skinFolder) and not (char:FindFirstChild("ArmorParts") and d:IsDescendantOf(char.ArmorParts)) then
			local tool = d:FindFirstAncestorOfClass("Tool")
			if not tool then
				hidePart(d)
			end
		end
	end)
	skinFolder.Parent = char

	local mat = MAT.SmoothPlastic
	if m.name == "Frost Golem" then
		mat = MAT.Ice
	elseif m.name == "Troll" or m.name == "Werewolf" or m.name == "Mummy" or m.name == "Yeti" then
		mat = MAT.Fabric
	end
	local trans = (m.ghost and 0.35) or (m.slime and 0.15) or 0

	local head
	for _, part in ipairs(char:GetChildren()) do
		if part:IsA("BasePart") then
			local g = partGroup(part.Name)
			if g then
				local col = (g == "head" and m.skin) or (g == "body" and m.body) or m.limbs
				local size
				if g == "head" then
					local hs = math.min(part.Size.Y, 1.3) * 1.2
					size = Vector3.new(hs, hs, hs)
				else
					size = part.Size * 1.06 + Vector3.new(0.04, 0.04, 0.04)
				end
				local p = attach(part, piece(skinFolder, "Skin", size, col, mat), CFrame.new())
				p.Transparency = (m.ghost and g == "leg") and 0.75 or trans
				if g == "head" then
					head = p
				end
			end
		end
	end
	if not head then
		return
	end
	local hs = head.Size.Y
	local torso = torsoOf(char)
	local function onHead(name, size, color, cf, pmat, shape)
		return attach(head, piece(skinFolder, name, size * hs, color, pmat or mat, shape), cf)
	end
	local function onBody(name, size, color, cf, pmat)
		if torso then
			return attach(torso, piece(skinFolder, name, size, color, pmat or mat), cf)
		end
	end
	-- eyes
	for side = -1, 1, 2 do
		onHead("Eye", Vector3.new(0.18, 0.18, 0.18), m.eye, CFrame.new(side * 0.22 * hs, 0.1 * hs, -0.5 * hs), m.ghost and MAT.SmoothPlastic or MAT.Neon, Enum.PartType.Ball)
	end
	local n = m.name
	if n == "Goblin" then
		for side = -1, 1, 2 do
			onHead("Ear", Vector3.new(0.12, 0.45, 0.4), m.skin, CFrame.new(side * 0.58 * hs, 0.3 * hs, 0) * CFrame.Angles(0, 0, -side * 0.7))
		end
		onHead("Nose", Vector3.new(0.2, 0.2, 0.35), m.skin, CFrame.new(0, -0.08 * hs, -0.6 * hs))
	elseif n == "Skeleton" then
		for k = 1, 3 do
			onBody("Rib", Vector3.new(1.6, 0.12, 0.1), Color3.fromRGB(60, 55, 50), CFrame.new(0, 0.55 - k * 0.35, -(torso and torso.Size.Z or 1) * 0.56))
		end
		onHead("Mouth", Vector3.new(0.5, 0.08, 0.05), Color3.fromRGB(40, 40, 40), CFrame.new(0, -0.25 * hs, -0.51 * hs))
	elseif n == "Skeleton Knight" then
		local ts = torso and torso.Size or Vector3.new(2, 2, 1)
		onBody("Chestplate", Vector3.new(ts.X * 1.12, ts.Y * 0.8, ts.Z * 1.3), m.body, CFrame.new(0, ts.Y * 0.05, 0), MAT.Metal)
		onHead("Helmet", Vector3.new(1.08, 0.45, 1.08), m.body, CFrame.new(0, 0.38 * hs, 0), MAT.Metal)
		onHead("Jaw", Vector3.new(0.55, 0.08, 0.05), Color3.fromRGB(40, 40, 40), CFrame.new(0, -0.27 * hs, -0.52 * hs))
		onHead("Plume", Vector3.new(0.12, 0.45, 0.8), Color3.fromRGB(200, 40, 40), CFrame.new(0, 0.8 * hs, 0.05 * hs), MAT.Fabric)
	elseif n == "Werewolf" then
		onHead("Snout", Vector3.new(0.45, 0.38, 0.55), m.skin, CFrame.new(0, -0.15 * hs, -0.7 * hs))
		onHead("Nose", Vector3.new(0.16, 0.12, 0.08), Color3.fromRGB(25, 25, 25), CFrame.new(0, -0.02 * hs, -0.98 * hs))
		for side = -1, 1, 2 do
			onHead("Ear", Vector3.new(0.12, 0.5, 0.3), m.skin, CFrame.new(side * 0.35 * hs, 0.65 * hs, 0) * CFrame.Angles(0, 0, -side * 0.25))
		end
		onBody("Tail", Vector3.new(0.35, 0.35, 1.6), m.body, CFrame.new(0, -0.8, 0.9) * CFrame.Angles(0.6, 0, 0))
	elseif n == "Ghost" then
		onHead("Mouth", Vector3.new(0.25, 0.3, 0.05), Color3.fromRGB(60, 60, 90), CFrame.new(0, -0.22 * hs, -0.51 * hs))
		local tail = onBody("GhostTail", Vector3.new(1.6, 1.2, 0.9), m.body, CFrame.new(0, -1.4, 0.15))
		if tail then
			tail.Transparency = 0.45
		end
		light(head, Color3.fromRGB(200, 230, 255), 10)
	elseif n == "Tree Jumper" then
		onHead("Snout", Vector3.new(0.6, 0.35, 0.7), m.skin, CFrame.new(0, -0.2 * hs, -0.75 * hs))
		for k = -1, 1, 2 do
			onHead("Tooth", Vector3.new(0.08, 0.18, 0.08), Color3.fromRGB(250, 250, 240), CFrame.new(k * 0.18 * hs, -0.42 * hs, -0.95 * hs))
		end
		for k = 1, 3 do
			onBody("Spike", Vector3.new(0.15, 0.6, 0.5), Color3.fromRGB(200, 60, 40), CFrame.new(0, 0.9 - k * 0.5, 0.6) * CFrame.Angles(-0.4, 0, 0))
		end
		onBody("Tail", Vector3.new(0.45, 0.4, 2.2), m.body, CFrame.new(0, -0.9, 1.3) * CFrame.Angles(0.5, 0, 0))
	elseif n == "Troll" then
		onHead("Nose", Vector3.new(0.3, 0.4, 0.5), m.skin, CFrame.new(0, -0.05 * hs, -0.65 * hs))
		for side = -1, 1, 2 do
			onHead("Tusk", Vector3.new(0.1, 0.3, 0.1), Color3.fromRGB(240, 235, 210), CFrame.new(side * 0.25 * hs, -0.38 * hs, -0.52 * hs))
		end
	elseif n == "Frost Golem" then
		local l, r = armsOf(char)
		for _, arm in ipairs({ l, r }) do
			if arm then
				attach(arm, piece(skinFolder, "IceSpike", Vector3.new(0.4, 1.2, 0.4), Color3.fromRGB(150, 220, 255), MAT.Ice), CFrame.new(0, arm.Size.Y / 2 + 0.4, 0))
			end
		end
	elseif n == "Dark Ninja" then
		onHead("Mask", Vector3.new(1.04, 0.35, 1.04), Color3.fromRGB(15, 10, 20), CFrame.new(0, -0.25 * hs, 0))
		onHead("Band", Vector3.new(1.06, 0.15, 1.06), Color3.fromRGB(160, 60, 240), CFrame.new(0, 0.32 * hs, 0), MAT.Neon)
		local scarf = onBody("Scarf", Vector3.new(0.4, 0.15, 1.4), Color3.fromRGB(160, 60, 240), CFrame.new(0.3, 0.9, 0.9) * CFrame.Angles(0.3, 0, 0), MAT.Fabric)
		local _ = scarf
	elseif n == "Mummy" then
		local ts = torso and torso.Size or Vector3.new(2, 2, 1)
		for k = 1, 4 do
			onBody("Bandage", Vector3.new(ts.X * 1.1, 0.14, ts.Z * 1.15), Color3.fromRGB(170, 155, 120), CFrame.new(0, ts.Y * (0.4 - k * 0.2), 0) * CFrame.Angles(0, 0, (k % 2 == 0) and 0.12 or -0.12))
		end
		onHead("Bandage", Vector3.new(1.04, 0.12, 1.04), Color3.fromRGB(170, 155, 120), CFrame.new(0, 0.25 * hs, 0) * CFrame.Angles(0, 0, 0.15))
	elseif n == "Yeti" then
		onHead("Face", Vector3.new(0.75, 0.6, 0.05), m.skin, CFrame.new(0, -0.05 * hs, -0.52 * hs))
		for side = -1, 1, 2 do
			onHead("Horn", Vector3.new(0.14, 0.45, 0.14), Color3.fromRGB(90, 80, 70), CFrame.new(side * 0.4 * hs, 0.62 * hs, 0) * CFrame.Angles(0, 0, -side * 0.4))
		end
	elseif n == "Lava Imp" then
		for side = -1, 1, 2 do
			onHead("Horn", Vector3.new(0.14, 0.5, 0.14), Color3.fromRGB(30, 20, 20), CFrame.new(side * 0.35 * hs, 0.65 * hs, 0) * CFrame.Angles(0, 0, -side * 0.35))
		end
		local crack = onBody("Crack", Vector3.new(0.15, 1.3, 0.05), Color3.fromRGB(255, 160, 40), CFrame.new(0.2, 0, -0.56) * CFrame.Angles(0, 0, 0.4), MAT.Neon)
		if crack then
			light(crack, Color3.fromRGB(255, 140, 40), 10)
		end
		onBody("Tail", Vector3.new(0.25, 0.25, 1.8), m.body, CFrame.new(0, -0.8, 0.9) * CFrame.Angles(0.5, 0, 0))
	elseif n == "Bog Slime" then
		local blob = onBody("Blob", Vector3.new(2.8, 2.6, 2), m.body, CFrame.new(0, -0.3, 0))
		if blob then
			blob.Transparency = 0.45
		end
		for k = -1, 1 do
			onBody("Drip", Vector3.new(0.3, 0.8, 0.3), m.body, CFrame.new(k * 0.6, -1.5, -0.6))
		end
	elseif n == "Pumpkin Head" then
		onHead("Stem", Vector3.new(0.15, 0.35, 0.15), Color3.fromRGB(70, 110, 40), CFrame.new(0, 0.62 * hs, 0))
		onHead("Mouth", Vector3.new(0.55, 0.12, 0.05), Color3.fromRGB(255, 230, 80), CFrame.new(0, -0.22 * hs, -0.52 * hs), MAT.Neon)
		light(head, Color3.fromRGB(255, 180, 60), 10)
	elseif n == "Eternal Dragon" then
		onHead("Snout", Vector3.new(0.6, 0.4, 0.7), m.skin, CFrame.new(0, -0.15 * hs, -0.75 * hs))
		for side = -1, 1, 2 do
			onHead("Horn", Vector3.new(0.12, 0.12, 0.9), Color3.fromRGB(40, 30, 25), CFrame.new(side * 0.3 * hs, 0.55 * hs, 0.35 * hs) * CFrame.Angles(0.6, side * 0.3, 0))
			onBody("Wing", Vector3.new(3.2, 0.1, 1.8), Color3.fromRGB(110, 15, 20), CFrame.new(side * 2.2, 0.5, 0.7) * CFrame.Angles(0, 0, side * 0.35))
		end
		onBody("Tail", Vector3.new(0.5, 0.45, 2.8), m.body, CFrame.new(0, -0.9, 1.5) * CFrame.Angles(0.45, 0, 0))
		local belly = onBody("Belly", Vector3.new(1.2, 1.2, 0.1), Color3.fromRGB(255, 140, 40), CFrame.new(0, 0, -0.62), MAT.Neon)
		if belly then
			light(belly, Color3.fromRGB(255, 140, 40), 12)
		end
	end
end

-- morph bodies are smooth ovals too (not boxes)
local SOFT = { Skin = true, Snout = true, Ear = true, Nose = true, Tail = true, GhostTail = true, Blob = true, Drip = true, Face = true, Tusk = true }
local buildMorph = Gear.applyMorph
function Gear.applyMorph(char, morphId)
	buildMorph(char, morphId)
	local f = char:FindFirstChild("MorphParts")
	if not f then
		return
	end
	for _, d in ipairs(f:GetDescendants()) do
		if d:IsA("Part") and d.Shape == Enum.PartType.Block and SOFT[d.Name] then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Scale = Vector3.new(1.12, 1.06, 1.12)
			mesh.Parent = d
		end
	end
end

---------------------------------------------------------------------------
-- Robux morphs (Game Passes)
---------------------------------------------------------------------------
local passOwned = {} -- [player] = { [morphId] = true/false }
Gear.prices = {} -- [morphId] = Robux price read from Roblox

function Gear.isFree(player)
	if RunService:IsStudio() then
		return true -- test everything in Studio
	end
	if game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId then
		return true
	end
	for _, id in ipairs(Config.FreeMorphUsers) do
		if id == player.UserId then
			return true
		end
	end
	return false
end

function Gear.ownsMorph(player, d, id)
	local m = Config.Morphs[id]
	if not m then
		return false
	end
	if m.reward then
		return d.dragon > 0 or Gear.isFree(player)
	end
	if Gear.isFree(player) then
		return true
	end
	passOwned[player] = passOwned[player] or {}
	local cached = passOwned[player][id]
	if cached ~= nil then
		return cached
	end
	if m.passId == 0 then
		return false
	end
	local ok, owns = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, m.passId)
	end)
	if ok then
		passOwned[player][id] = owns == true
		return owns == true
	end
	return false
end

function Gear.markOwned(player, id)
	passOwned[player] = passOwned[player] or {}
	passOwned[player][id] = true
end

function Gear.morphIdForPass(passId)
	for _, m in ipairs(Config.Morphs) do
		if m.passId ~= 0 and m.passId == passId then
			return m.id
		end
	end
	return nil
end

function Gear.forget(player)
	passOwned[player] = nil
end

-- read the Robux prices once at startup
task.spawn(function()
	for _, m in ipairs(Config.Morphs) do
		if m.passId ~= 0 then
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfo(m.passId, Enum.InfoType.GamePass)
			end)
			if ok and type(info) == "table" and type(info.PriceInRobux) == "number" then
				Gear.prices[m.id] = info.PriceInRobux
			end
		end
	end
end)

---------------------------------------------------------------------------
-- Stats from armor + morph
---------------------------------------------------------------------------
function Gear.stats(d)
	local hp = 100
	local a = Config.Armors[d.armor]
	if a then
		hp = a.health
	end
	local speed, jump = 16, 0
	local m = Config.Morphs[d.morph]
	if m then
		hp = hp + m.health
		speed = speed + m.speed
		jump = m.jump
	end
	return hp, speed, jump
end

function Gear.applyStats(char, d, refill)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	local hp, speed, jump = Gear.stats(d)
	local frac = hum.MaxHealth > 0 and hum.Health / hum.MaxHealth or 1
	hum.MaxHealth = hp
	hum.Health = refill and hp or math.max(1, hp * frac)
	hum.WalkSpeed = speed
	char:SetAttribute("BaseSpeed", speed) -- the client sprints at 1.55x this
	if hum.UseJumpPower then
		hum.JumpPower = 50 + jump * 5
	else
		hum.JumpHeight = 7.2 + jump
	end
end

-- Put the equipped weapon in the backpack and hold it
function Gear.giveWeapon(player, d)
	local char = player.Character
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not (char and backpack) then
		return
	end
	for _, t in ipairs(backpack:GetChildren()) do
		if t:IsA("Tool") then
			t:Destroy()
		end
	end
	for _, t in ipairs(char:GetChildren()) do
		if t:IsA("Tool") then
			t:Destroy()
		end
	end
	local w = Config.Weapons[d.weapon] or Config.Weapons[1]
	local tool = Gear.buildTool(w)
	tool.Parent = backpack
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum:EquipTool(tool)
	end
end

return Gear
