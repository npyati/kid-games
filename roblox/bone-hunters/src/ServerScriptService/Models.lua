-- Models: builds every monster and boss out of simple shapes.
-- Each model has an invisible HumanoidRootPart, a Humanoid, and body parts
-- joined to the root with Motor6Ds named Body, Head, ArmL, ArmR, LegL, LegR
-- (bipeds) or LegFL, LegFR, LegBL, LegBR, Tail, WingL, WingR (four-legged).
-- The client script animates those joints so walking and attacking look smooth.

local Models = {}

local MAT = Enum.Material
local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local function mk(model, name, size, color, mat, shape)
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
	p.Parent = model
	return p
end

local function ball(model, name, d, color, mat)
	return mk(model, name, Vector3.new(d, d, d), color, mat, Enum.PartType.Ball)
end

local function motor(root, part, name, c0, c1)
	c1 = c1 or CFrame.new()
	part.CFrame = root.CFrame * c0 * c1:Inverse()
	local m = Instance.new("Motor6D")
	m.Name = name
	m.Part0 = root
	m.Part1 = part
	m.C0 = c0
	m.C1 = c1
	m.Parent = root
	return m
end

local function weld(base, part, offset)
	part.CFrame = base.CFrame * offset
	local w = Instance.new("WeldConstraint")
	w.Part0 = base
	w.Part1 = part
	w.Parent = part
	return part
end

local function glow(part, color, range)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range or 10
	l.Brightness = 1.5
	l.Parent = part
end

local function newModel(name, rootSize, hipHeight)
	local model = Instance.new("Model")
	model.Name = name
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- players get the whole monster at once
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = rootSize
	root.Transparency = 1
	root.CanCollide = true
	root.CanTouch = false
	root.Anchored = false
	root.CFrame = CFrame.new(0, hipHeight + rootSize.Y / 2, 0)
	root.Parent = model
	model.PrimaryPart = root
	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R15
	hum.AutomaticScalingEnabled = false
	hum.HipHeight = hipHeight
	hum.RequiresNeck = false
	hum.BreakJointsOnDeath = false
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.Parent = model
	model:SetAttribute("RootHeight", hipHeight + rootSize.Y / 2)
	return model, root, hum
end

---------------------------------------------------------------------------
-- Two-legged body with real joints: the chest bends at the waist and
-- carries the head and arms; arms have shoulders, elbows and hands; legs
-- have hips, knees and feet. s = scale, o = colors and shape tweaks.
-- Joint names the client animates: Body, Head, ArmL/ArmR, ForeL/ForeR,
-- LegL/LegR, ShinL/ShinR.
---------------------------------------------------------------------------
local function biped(name, s, o)
	local wide = o.wide or 1
	local model, root = newModel(name, Vector3.new(2 * wide, 2, 1.2) * s, 2 * s)
	model:SetAttribute("Kind", "biped")
	local limbs = o.limbs or o.skin
	local legsC = o.legs or o.body
	-- hips ride on the (invisible) root
	local hips = mk(model, "Hips", Vector3.new(1.8 * wide, 0.7, 1.0) * s, legsC, o.bodyMat)
	weld(root, hips, CFrame.new(0, -0.7 * s, 0))
	-- chest, bending at the waist
	local body = mk(model, "Body", Vector3.new(2 * wide, 1.6, 1) * s, o.body, o.bodyMat)
	motor(root, body, "Body", CFrame.new(0, -0.6 * s, 0), CFrame.new(0, -0.8 * s, 0))
	-- head on a neck
	local hs = (o.head or 1.2) * s
	local head = mk(model, "Head", Vector3.new(hs, hs, hs), o.skin, o.skinMat, o.round and Enum.PartType.Ball or nil)
	motor(body, head, "Head", CFrame.new(0, 0.8 * s, 0), CFrame.new(0, -(hs / 2 + 0.05 * s), 0))
	local neck = mk(model, "Neck", Vector3.new(0.5, 0.3, 0.5) * s, o.skin, o.skinMat)
	weld(body, neck, CFrame.new(0, 0.85 * s, 0))
	-- arms: shoulder, upper arm, elbow, forearm, hand
	local thick = o.armThick or 1
	local armLen = (o.arm or 1.9) * s
	local ua, fa = armLen * 0.52, armLen * 0.48
	local aw = 0.6 * s * thick
	local ax = (wide + 0.3 * thick) * s
	local p = { root = root, body = body, head = head, hips = hips, s = s, hs = hs }
	for side = -1, 1, 2 do
		local tag = side < 0 and "L" or "R"
		local upper = mk(model, "Arm" .. tag, Vector3.new(aw, ua, aw), limbs, o.skinMat)
		motor(body, upper, "Arm" .. tag, CFrame.new(side * ax, 0.55 * s, 0), CFrame.new(0, ua / 2 - 0.1 * s, 0))
		local fore = mk(model, "Fore" .. tag, Vector3.new(aw * 0.9, fa, aw * 0.9), limbs, o.skinMat)
		motor(upper, fore, "Fore" .. tag, CFrame.new(0, -ua / 2 + 0.05 * s, 0), CFrame.new(0, fa / 2, 0))
		local hand = ball(model, "Hand", aw * 1.25, o.hands or limbs, o.skinMat)
		weld(fore, hand, CFrame.new(0, -fa / 2 - aw * 0.25, 0))
		local shoulder = ball(model, "Shoulder", aw * 1.35, o.shoulders or limbs, o.skinMat)
		weld(body, shoulder, CFrame.new(side * ax, 0.5 * s, 0))
		p["arm" .. tag] = upper
		p["fore" .. tag] = fore
		p["hand" .. tag] = hand
	end
	-- legs: hip, thigh, knee, shin, foot
	local lw = 0.75 * s * (o.legThick or 1)
	local th, sh = 1.0 * s, 0.92 * s
	for side = -1, 1, 2 do
		local tag = side < 0 and "L" or "R"
		local thigh = mk(model, "Leg" .. tag, Vector3.new(lw, th, lw), legsC, o.bodyMat)
		motor(root, thigh, "Leg" .. tag, CFrame.new(side * 0.48 * s * wide, -0.95 * s, 0), CFrame.new(0, th / 2, 0))
		local shin = mk(model, "Shin" .. tag, Vector3.new(lw * 0.9, sh, lw * 0.9), o.shins or legsC, o.bodyMat)
		motor(thigh, shin, "Shin" .. tag, CFrame.new(0, -th / 2, 0), CFrame.new(0, sh / 2, 0))
		local foot = mk(model, "Foot", Vector3.new(lw * 1.05, 0.28 * s, lw * 1.5), o.feet or rgb(60, 45, 35), MAT.SmoothPlastic)
		weld(shin, foot, CFrame.new(0, -sh / 2, -0.18 * s))
		p["leg" .. tag] = thigh
		p["shin" .. tag] = shin
	end
	-- eyes with dark pupils
	local eyeColor = o.eye or rgb(255, 230, 60)
	for side = -1, 1, 2 do
		local e = ball(model, "Eye", 0.28 * hs, eyeColor, o.eyeMat or MAT.Neon)
		weld(head, e, CFrame.new(side * 0.22 * hs, 0.08 * hs, -0.45 * hs))
		local pupil = ball(model, "Pupil", 0.12 * hs, rgb(20, 15, 15), MAT.SmoothPlastic)
		weld(head, pupil, CFrame.new(side * 0.22 * hs, 0.08 * hs, -0.57 * hs))
	end
	return model, p
end

-- something held in the right hand (club, sword), pointing forward and up
local function holdInRight(model, p, size, color, mat, name)
	local weapon = mk(model, name or "Weapon", size, color, mat)
	weld(p.handR, weapon, CFrame.Angles(math.rad(30), 0, 0) * CFrame.new(0, 0, -size.Z / 2 + 0.25 * p.s))
	return weapon
end

local function ears(model, p, color, tall)
	for side = -1, 1, 2 do
		local ear = mk(model, "Ear", Vector3.new(0.15, tall or 0.6, 0.5) * p.hs, color, MAT.SmoothPlastic)
		weld(p.head, ear, CFrame.new(side * 0.55 * p.hs, 0.35 * p.hs, 0) * CFrame.Angles(0, 0, -side * 0.6))
	end
end

---------------------------------------------------------------------------
-- Four-legged body (lizards, scorpion, bear, dragon). Legs have knees and
-- paws; the head and tail hang off the body so they move with it.
-- Joints: Body, Head, Tail, LegFL.. (hips), KneeFL.. (knees), WingL/R, ArmL/R
---------------------------------------------------------------------------
local function quad(name, s, o)
	local bw, bh, bl = (o.bw or 2.2) * s, (o.bh or 1.4) * s, (o.bl or 4) * s
	local legLen = (o.leg or 1.4) * s
	local model, root = newModel(name, Vector3.new(bw, bh, bl), legLen)
	model:SetAttribute("Kind", "quad")
	local body = mk(model, "Body", Vector3.new(bw, bh, bl), o.body, o.bodyMat)
	motor(root, body, "Body", CFrame.new())
	local belly = mk(model, "Belly", Vector3.new(bw * 0.8, bh * 0.4, bl * 0.85), o.belly or o.limbs or o.body, o.bodyMat)
	weld(body, belly, CFrame.new(0, -bh * 0.35, 0))
	local lw = (o.legThick or 0.6) * s
	local jointY = -bh / 2 + 0.1 * s
	local fullLeg = legLen + 0.1 * s
	local ul, ll = fullLeg * 0.5, fullLeg * 0.5
	local legs = {}
	local spots = {
		{ "FL", -1, -1 }, { "FR", 1, -1 }, { "BL", -1, 1 }, { "BR", 1, 1 },
	}
	if o.sixLegs then
		table.insert(spots, { "ML", -1, 0 })
		table.insert(spots, { "MR", 1, 0 })
	end
	for _, sp in ipairs(spots) do
		local upper = mk(model, "Leg" .. sp[1], Vector3.new(lw * 1.15, ul, lw * 1.15), o.limbs or o.body, o.bodyMat)
		motor(root, upper, "Leg" .. sp[1], CFrame.new(sp[2] * (bw / 2 - lw / 2), jointY, sp[3] * (bl / 2 - lw)), CFrame.new(0, ul / 2, 0))
		local lower = mk(model, "Knee" .. sp[1], Vector3.new(lw * 0.85, ll, lw * 0.85), o.limbs or o.body, o.bodyMat)
		motor(upper, lower, "Knee" .. sp[1], CFrame.new(0, -ul / 2, 0), CFrame.new(0, ll / 2, 0))
		local paw = mk(model, "Paw", Vector3.new(lw * 1.2, 0.25 * s, lw * 1.5), o.paws or o.limbs or o.body, o.bodyMat)
		weld(lower, paw, CFrame.new(0, -ll / 2 + 0.05 * s, -0.12 * s))
		legs["Leg" .. sp[1]] = upper
	end
	-- head on a neck joint at the front of the body
	local hsz = o.headSize or Vector3.new(1.4, 1.1, 1.7)
	local head = mk(model, "Head", hsz * s, o.skin or o.body, o.bodyMat)
	motor(body, head, "Head", CFrame.new(0, (o.headUp or 0.25) * s, -bl / 2), CFrame.new(0, 0, hsz.Z * s / 2 - 0.2 * s))
	local jaw = mk(model, "Jaw", Vector3.new(hsz.X * 0.8, hsz.Y * 0.3, hsz.Z * 0.85) * s, o.jaw or o.belly or o.limbs or o.body, o.bodyMat)
	weld(head, jaw, CFrame.new(0, -hsz.Y * s * 0.45, -hsz.Z * s * 0.05))
	-- tail
	local tl = (o.tail or 3) * s
	local tail
	if tl > 0 then
		tail = mk(model, "Tail", Vector3.new(0.6 * s, 0.5 * s, tl), o.limbs or o.body, o.bodyMat)
		motor(body, tail, "Tail", CFrame.new(0, 0.1 * s, bl / 2), CFrame.new(0, 0, -tl / 2 + 0.2 * s))
		local tip = mk(model, "TailTip", Vector3.new(0.4 * s, 0.35 * s, tl * 0.4), o.limbs or o.body, o.bodyMat)
		weld(tail, tip, CFrame.new(0, -0.05 * s, tl * 0.6))
	end
	local eyeColor = o.eye or rgb(255, 40, 40)
	for side = -1, 1, 2 do
		local e = ball(model, "Eye", 0.3 * s, eyeColor, MAT.Neon)
		weld(head, e, CFrame.new(side * hsz.X * s * 0.32, hsz.Y * s * 0.3, -hsz.Z * s * 0.25))
		local pupil = ball(model, "Pupil", 0.13 * s, rgb(20, 15, 15), MAT.SmoothPlastic)
		weld(head, pupil, CFrame.new(side * hsz.X * s * 0.36, hsz.Y * s * 0.3, -hsz.Z * s * 0.32))
	end
	return model, { root = root, body = body, head = head, tail = tail, legs = legs, s = s, bw = bw, bh = bh, bl = bl, hsz = hsz * s }
end

local function teeth(model, p, count, color)
	local hz = p.hsz
	for k = 1, count do
		local t = (k - 0.5) / count
		for side = -1, 1, 2 do
			local tooth = mk(model, "Tooth", Vector3.new(0.12, 0.35, 0.12) * p.s, color or rgb(250, 250, 240), MAT.SmoothPlastic)
			weld(p.head, tooth, CFrame.new(side * hz.X * 0.24, -hz.Y * 0.4, -hz.Z * 0.42 + t * hz.Z * 0.45) * CFrame.Angles(math.pi, 0, 0))
		end
	end
end

local function backSpikes(model, p, count, color, mat, size)
	for k = 1, count do
		local z = -p.bl / 2 + (k - 0.5) / count * p.bl
		local sp = mk(model, "Spike", Vector3.new(0.2, size or 0.8, 0.8) * p.s, color, mat or MAT.SmoothPlastic)
		weld(p.body, sp, CFrame.new(0, p.bh / 2 + (size or 0.8) * p.s * 0.35, z) * CFrame.Angles(0.5, 0, 0))
	end
end

---------------------------------------------------------------------------
-- LOOKS
---------------------------------------------------------------------------
local LOOKS = {}

function LOOKS.goblin(s)
	s = s or 0.8
	local model, p = biped("Goblin", s, { round = true, skin = rgb(110, 170, 70), body = rgb(120, 85, 50), legs = rgb(90, 65, 40), head = 1.3 })
	ears(model, p, rgb(100, 160, 60), 0.5)
	local nose = mk(model, "Nose", Vector3.new(0.25, 0.25, 0.4) * p.hs, rgb(95, 150, 60))
	weld(p.head, nose, CFrame.new(0, -0.1 * p.hs, -0.6 * p.hs))
	holdInRight(model, p, Vector3.new(0.4, 0.4, 2.2) * s, rgb(110, 80, 50), MAT.Wood, "Club")
	return model, p
end

function LOOKS.goblinking(s)
	local model, p = LOOKS.goblin(s)
	model.Name = "Goblin King"
	local crown = mk(model, "Crown", Vector3.new(1.0, 0.45, 1.0) * p.hs, rgb(255, 200, 40), MAT.Metal)
	weld(p.head, crown, CFrame.new(0, 0.7 * p.hs, 0))
	for k = 1, 4 do
		local a = k * math.pi / 2
		local pt = mk(model, "CrownPoint", Vector3.new(0.18, 0.35, 0.18) * p.hs, rgb(255, 200, 40), MAT.Metal)
		weld(p.head, pt, CFrame.new(math.cos(a) * 0.4 * p.hs, 1.0 * p.hs, math.sin(a) * 0.4 * p.hs))
	end
	local cape = mk(model, "Cape", Vector3.new(2.2, 2.6, 0.15) * p.s, rgb(170, 30, 40), MAT.Fabric)
	weld(p.body, cape, CFrame.new(0, -0.3 * p.s, 0.6 * p.s))
	return model, p
end

function LOOKS.troll(s)
	s = s or 1.6
	local model, p = biped("Troll", s, { skin = rgb(120, 140, 110), body = rgb(100, 80, 60), legs = rgb(110, 125, 100), wide = 1.4, head = 1.1, armThick = 1.4, legThick = 1.3, arm = 2.2 })
	local nose = mk(model, "Nose", Vector3.new(0.35, 0.45, 0.6) * p.hs, rgb(110, 130, 100))
	weld(p.head, nose, CFrame.new(0, -0.05 * p.hs, -0.65 * p.hs))
	for side = -1, 1, 2 do
		local tusk = mk(model, "Tusk", Vector3.new(0.12, 0.35, 0.12) * p.hs, rgb(240, 235, 210))
		weld(p.head, tusk, CFrame.new(side * 0.25 * p.hs, -0.35 * p.hs, -0.5 * p.hs))
	end
	holdInRight(model, p, Vector3.new(0.8, 0.8, 3.2) * s, rgb(90, 70, 50), MAT.Wood, "Club")
	return model, p
end

function LOOKS.trollboss(s)
	local model, p = LOOKS.troll(s)
	model.Name = "Mossback Troll"
	for _, part in ipairs({ p.body, p.armL, p.armR, p.head }) do
		local moss = mk(model, "Moss", Vector3.new(part.Size.X * 0.9, 0.3 * p.s, part.Size.Z * 0.9), rgb(70, 130, 50), MAT.Grass)
		weld(part, moss, CFrame.new(0, part.Size.Y / 2, 0))
	end
	return model, p
end

function LOOKS.werewolf(s, fur, eye)
	s = s or 1.15
	fur = fur or rgb(110, 100, 95)
	local model, p = biped("Werewolf", s, { round = true, skin = fur, body = fur, legs = fur, limbs = fur, skinMat = MAT.Fabric, bodyMat = MAT.Fabric, eye = eye or rgb(255, 220, 40), arm = 2.2 })
	local snout = mk(model, "Snout", Vector3.new(0.5, 0.45, 0.7) * p.hs, fur)
	weld(p.head, snout, CFrame.new(0, -0.18 * p.hs, -0.75 * p.hs))
	local nose = mk(model, "Nose", Vector3.new(0.2, 0.15, 0.1) * p.hs, rgb(30, 30, 30))
	weld(p.head, nose, CFrame.new(0, -0.02 * p.hs, -1.1 * p.hs))
	ears(model, p, fur, 0.7)
	local tail = mk(model, "Tail", Vector3.new(0.35, 0.35, 1.6) * s, fur)
	weld(p.body, tail, CFrame.new(0, -0.7 * s, 1.1 * s) * CFrame.Angles(0.6, 0, 0))
	for _, hand in ipairs({ p.handL, p.handR }) do
		for k = -1, 1 do
			local claw = mk(model, "Claw", Vector3.new(0.08, 0.45, 0.08) * s, rgb(240, 240, 230))
			weld(hand, claw, CFrame.new(k * 0.15 * s, -hand.Size.Y * 0.5, -0.12 * s))
		end
	end
	return model, p
end

function LOOKS.moonfang(s)
	local model, p = LOOKS.werewolf(s, rgb(205, 210, 225), rgb(80, 180, 255))
	model.Name = "Moonfang"
	local moon = mk(model, "MoonMark", Vector3.new(0.9, 0.9, 0.1) * p.s, rgb(170, 220, 255), MAT.Neon)
	weld(p.body, moon, CFrame.new(0, 0.3 * p.s, -0.52 * p.s))
	glow(moon, rgb(150, 200, 255), 20)
	return model, p
end

local function golem(name, s, stone, accent, accentMat, stoneMat)
	stoneMat = stoneMat or MAT.Slate
	local model, p = biped(name, s, { skin = stone, body = stone, legs = stone, limbs = stone, bodyMat = stoneMat, skinMat = stoneMat, wide = 1.3, armThick = 1.5, legThick = 1.3, arm = 2.1, eye = accent })
	for _, part in ipairs({ p.body, p.armL, p.armR }) do
		local rune = mk(model, "Rune", Vector3.new(0.15, part.Size.Y * 0.6, 0.15), accent, accentMat or MAT.Neon)
		weld(part, rune, CFrame.new(0, 0, -part.Size.Z / 2 - 0.02))
	end
	return model, p
end

function LOOKS.warden(s)
	local model, p = golem("Stone Warden", s, rgb(140, 140, 150), rgb(60, 220, 255))
	glow(p.body, rgb(60, 220, 255), 24)
	return model, p
end

function LOOKS.bog(s)
	local model, p = golem("Bog Horror", s, rgb(85, 95, 60), rgb(150, 255, 80))
	for k = 1, 6 do
		local drip = mk(model, "Drip", Vector3.new(0.3, 1.2, 0.3) * p.s * 0.6, rgb(60, 80, 40), MAT.Mud)
		weld(p.body, drip, CFrame.new((k - 3.5) * 0.4 * p.s, -1.1 * p.s, -0.5 * p.s))
	end
	return model, p
end

function LOOKS.stormgiant(s)
	local model, p = golem("Storm Giant", s, rgb(100, 115, 140), rgb(130, 210, 255))
	local beard = mk(model, "Beard", Vector3.new(0.8, 0.7, 0.3) * p.hs, rgb(235, 240, 250))
	weld(p.head, beard, CFrame.new(0, -0.5 * p.hs, -0.45 * p.hs))
	glow(p.head, rgb(130, 210, 255), 30)
	return model, p
end

function LOOKS.shadowknight(s)
	local dark = rgb(35, 30, 45)
	local model, p = biped("Shadow Knight", s, { skin = dark, body = dark, legs = dark, limbs = rgb(50, 45, 65), bodyMat = MAT.Metal, skinMat = MAT.Metal, eye = rgb(190, 90, 255) })
	local visor = mk(model, "Visor", Vector3.new(0.8, 0.12, 0.05) * p.hs, rgb(190, 90, 255), MAT.Neon)
	weld(p.head, visor, CFrame.new(0, 0.05 * p.hs, -0.51 * p.hs))
	local plume = mk(model, "Plume", Vector3.new(0.15, 0.5, 0.9) * p.hs, rgb(120, 40, 200), MAT.Fabric)
	weld(p.head, plume, CFrame.new(0, 0.7 * p.hs, 0.1 * p.hs))
	local cape = mk(model, "Cape", Vector3.new(2, 2.8, 0.12) * p.s, rgb(60, 20, 90), MAT.Fabric)
	weld(p.body, cape, CFrame.new(0, -0.4 * p.s, 0.56 * p.s))
	local blade = holdInRight(model, p, Vector3.new(0.15, 0.5, 4) * p.s, rgb(170, 100, 255), MAT.Neon, "Sword")
	glow(blade, rgb(170, 100, 255), 16)
	for side = -1, 1, 2 do
		local pad = mk(model, "Pauldron", Vector3.new(0.9, 0.5, 0.9) * p.s, rgb(60, 55, 80), MAT.Metal)
		weld(side < 0 and p.armL or p.armR, pad, CFrame.new(0, p.armL.Size.Y / 2, 0))
	end
	return model, p
end

function LOOKS.jumper(s)
	s = s or 0.7
	local model, p = quad("Tree Jumper", s, { bodyMat = MAT.Pebble, belly = rgb(170, 190, 120), body = rgb(80, 130, 60), limbs = rgb(70, 115, 50), skin = rgb(85, 140, 65), bh = 1.0, bw = 1.6, bl = 3.4, leg = 1.0, tail = 3.5, headSize = Vector3.new(1.2, 0.9, 1.8), headUp = 0.2 })
	teeth(model, p, 4)
	backSpikes(model, p, 5, rgb(200, 60, 40))
	return model, p
end

function LOOKS.jumperqueen(s)
	local model, p = LOOKS.jumper(s)
	model.Name = "Jawsnapper Queen"
	for side = -1, 1, 2 do
		local frill = mk(model, "Frill", Vector3.new(0.1, 1.4, 1.2) * p.s, rgb(230, 70, 50), MAT.SmoothPlastic)
		weld(p.head, frill, CFrame.new(side * p.hsz.X * 0.6, p.hsz.Y * 0.3, p.hsz.Z * 0.3) * CFrame.Angles(0, 0, side * 0.6))
	end
	return model, p
end

function LOOKS.scorpion(s)
	local model, p = quad("Ember Scorpion", s, { body = rgb(200, 80, 30), limbs = rgb(170, 60, 25), skin = rgb(210, 90, 35), bh = 1.0, bw = 2.4, bl = 3.6, leg = 1.0, tail = 0, sixLegs = true, headSize = Vector3.new(1.6, 0.8, 1.0), eye = rgb(255, 230, 60), legThick = 0.4 })
	-- pincers on arm joints
	for side = -1, 1, 2 do
		local claw = mk(model, side < 0 and "ArmL" or "ArmR", Vector3.new(0.6, 0.6, 2.2) * p.s, rgb(220, 90, 35))
		motor(p.root, claw, side < 0 and "ArmL" or "ArmR", CFrame.new(side * p.bw * 0.45, 0, -p.bl / 2), CFrame.new(0, 0, 1.0 * p.s))
		local pinch = mk(model, "Pinch", Vector3.new(1.0, 0.5, 1.0) * p.s, rgb(240, 110, 40))
		weld(claw, pinch, CFrame.new(0, 0, -1.3 * p.s))
	end
	-- curled tail with a glowing stinger
	local t1 = mk(model, "Tail", Vector3.new(0.6, 0.6, 2.4) * p.s, rgb(200, 80, 30))
	motor(p.root, t1, "Tail", CFrame.new(0, 0.3 * p.s, p.bl / 2) * CFrame.Angles(-0.9, 0, 0), CFrame.new(0, 0, -1.1 * p.s))
	local t2 = mk(model, "TailTip", Vector3.new(0.55, 0.55, 2.2) * p.s, rgb(200, 80, 30))
	weld(t1, t2, CFrame.new(0, 0.5 * p.s, 1.9 * p.s) * CFrame.Angles(-1.0, 0, 0))
	local sting = mk(model, "Stinger", Vector3.new(0.4, 0.4, 1.0) * p.s, rgb(255, 200, 60), MAT.Neon)
	weld(t2, sting, CFrame.new(0, 0.3 * p.s, 1.4 * p.s) * CFrame.Angles(-1.2, 0, 0))
	glow(sting, rgb(255, 160, 40), 18)
	return model, p
end

function LOOKS.frostclaw(s)
	local model, p = quad("Frostclaw", s, { bodyMat = MAT.Fabric, body = rgb(230, 240, 250), limbs = rgb(215, 228, 240), skin = rgb(235, 242, 250), bh = 1.8, bw = 2.6, bl = 3.8, leg = 1.5, tail = 0.6, legThick = 0.9, headSize = Vector3.new(1.5, 1.3, 1.5), eye = rgb(60, 160, 255), headUp = 0.5 })
	backSpikes(model, p, 5, rgb(150, 220, 255), MAT.Ice, 1.4)
	for side = -1, 1, 2 do
		local ear = ball(model, "Ear", 0.5 * p.s, rgb(220, 232, 245))
		weld(p.head, ear, CFrame.new(side * 0.55 * p.s, 0.65 * p.s, 0.2 * p.s))
	end
	return model, p
end

function LOOKS.dragon(s)
	local red = rgb(150, 20, 20)
	local model, p = quad("Eternal Dragon", s, { bodyMat = MAT.Pebble, belly = rgb(200, 120, 60), body = red, limbs = rgb(125, 15, 15), skin = rgb(165, 25, 20), bh = 1.6, bw = 2.2, bl = 4.6, leg = 1.6, tail = 5, legThick = 0.7, headSize = Vector3.new(1.2, 0.9, 1.9), eye = rgb(255, 210, 40), headUp = 1.4 })
	model:SetAttribute("Kind", "dragon")
	-- neck between body and head (welded to the head so it moves with it)
	local neck = mk(model, "Neck", Vector3.new(0.8, 0.8, 1.6) * s, red)
	weld(p.head, neck, CFrame.new(0, -0.35 * s, 1.1 * s) * CFrame.Angles(-0.6, 0, 0))
	teeth(model, p, 4)
	for side = -1, 1, 2 do
		local horn = mk(model, "Horn", Vector3.new(0.2, 0.2, 1.4) * s, rgb(40, 30, 25))
		weld(p.head, horn, CFrame.new(side * 0.4 * s, 0.5 * s, 0.8 * s) * CFrame.Angles(0.5, side * 0.3, 0))
	end
	backSpikes(model, p, 6, rgb(255, 180, 40), MAT.SmoothPlastic, 1.0)
	-- belly glow
	local belly = mk(model, "Belly", Vector3.new(1.6, 0.1, 3.6) * s, rgb(255, 120, 40), MAT.Neon)
	weld(p.body, belly, CFrame.new(0, -p.bh * 0.55 - 0.06 * s, 0))
	glow(belly, rgb(255, 120, 40), 40)
	-- wings
	for side = -1, 1, 2 do
		local nm = side < 0 and "WingL" or "WingR"
		local wing = mk(model, nm, Vector3.new(6, 0.15, 3.4) * s, rgb(110, 15, 20))
		motor(p.root, wing, nm, CFrame.new(side * p.bw / 2, p.bh / 2, -0.6 * s), CFrame.new(-side * 3 * s, 0, 0))
		local bone = mk(model, "WingBone", Vector3.new(6, 0.3, 0.3) * s, rgb(60, 10, 10))
		weld(wing, bone, CFrame.new(0, 0.1 * s, -1.6 * s))
	end
	return model, p
end

---------------------------------------------------------------------------
-- Creatures that are also morphs
---------------------------------------------------------------------------
local function stripes(model, part, count, color, along)
	for k = 1, count do
		local y = -part.Size.Y / 2 + (k - 0.5) / count * part.Size.Y
		local st = mk(model, "Stripe", Vector3.new(part.Size.X + 0.06, 0.12 * (along or 1), part.Size.Z + 0.06), color)
		weld(part, st, CFrame.new(0, y, 0) * CFrame.Angles(0, 0, (k % 2 == 0) and 0.12 or -0.12))
	end
end

function LOOKS.skeleton(s)
	s = s or 1
	local bone = rgb(235, 232, 215)
	local model, p = biped("Skeleton", s, { round = true, skin = bone, body = bone, legs = bone, limbs = rgb(225, 222, 205), armThick = 0.6, legThick = 0.6, eye = rgb(255, 60, 60) })
	for k = 1, 3 do
		local rib = mk(model, "Rib", Vector3.new(1.7, 0.14, 0.1) * s, rgb(60, 55, 50))
		weld(p.body, rib, CFrame.new(0, (0.6 - k * 0.4) * s, -0.52 * s))
	end
	local jaw = mk(model, "Jaw", Vector3.new(0.6, 0.1, 0.05) * p.hs, rgb(40, 40, 40))
	weld(p.head, jaw, CFrame.new(0, -0.25 * p.hs, -0.51 * p.hs))
	holdInRight(model, p, Vector3.new(0.2, 0.3, 2.4) * s, rgb(150, 150, 160), MAT.Metal, "Sword")
	return model, p
end

function LOOKS.knight(s)
	s = s or 1.1
	-- a skeleton in battered armor
	local bone = rgb(235, 232, 215)
	local steel = rgb(150, 155, 165)
	local model, p = biped("Skeleton Knight", s, { round = true, skin = bone, body = steel, bodyMat = MAT.Metal, legs = bone, limbs = bone, armThick = 0.7, legThick = 0.7, eye = rgb(255, 60, 50) })
	local helmet = mk(model, "Helmet", Vector3.new(1.08, 0.45, 1.08) * p.hs, steel, MAT.Metal)
	weld(p.head, helmet, CFrame.new(0, 0.38 * p.hs, 0))
	local jaw = mk(model, "Jaw", Vector3.new(0.55, 0.08, 0.05) * p.hs, rgb(40, 40, 40))
	weld(p.head, jaw, CFrame.new(0, -0.27 * p.hs, -0.5 * p.hs))
	local plume = mk(model, "Plume", Vector3.new(0.15, 0.45, 0.9) * p.hs, rgb(40, 40, 40), MAT.Fabric)
	weld(p.head, plume, CFrame.new(0, 0.68 * p.hs, 0.05 * p.hs))
	holdInRight(model, p, Vector3.new(0.2, 0.4, 3.2) * s, rgb(200, 205, 215), MAT.Metal, "Sword")
	local shield = mk(model, "Shield", Vector3.new(0.2, 1.6, 1.3) * s, rgb(120, 30, 30), MAT.Metal)
	weld(p.foreL, shield, CFrame.new(-0.35 * s, 0, 0))
	return model, p
end

function LOOKS.ghost(s)
	s = s or 1
	local pale = rgb(225, 238, 252)
	local model, p = biped("Ghost", s, { round = true, skin = pale, body = pale, legs = pale, limbs = pale, head = 1.4, eye = rgb(40, 40, 80) })
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
			local legPart = d == p.legL or d == p.legR or d == p.shinL or d == p.shinR or d.Name == "Foot"
			d.Transparency = legPart and 1 or 0.35
			if d.Name == "Eye" then
				d.Transparency = 0
			end
		end
	end
	local tail = mk(model, "GhostTail", Vector3.new(1.8, 1.4, 0.9) * s, pale)
	tail.Transparency = 0.45
	weld(p.body, tail, CFrame.new(0, -1.5 * s, 0))
	local mouth = mk(model, "Mouth", Vector3.new(0.25, 0.3, 0.05) * p.hs, rgb(40, 40, 80))
	weld(p.head, mouth, CFrame.new(0, -0.22 * p.hs, -0.51 * p.hs))
	glow(p.head, rgb(200, 230, 255), 14)
	return model, p
end

function LOOKS.frostgolem(s)
	s = s or 1.5
	local model, p = golem("Frost Golem", s, rgb(180, 225, 250), rgb(60, 150, 255), MAT.Neon, MAT.Ice)
	for _, arm in ipairs({ p.armL, p.armR }) do
		local spike = mk(model, "IceSpike", Vector3.new(0.5, 1.4, 0.5) * s, rgb(150, 220, 255), MAT.Ice)
		weld(arm, spike, CFrame.new(0, arm.Size.Y / 2 + 0.5 * s, 0))
	end
	return model, p
end

function LOOKS.ninja(s)
	s = s or 1
	local dark = rgb(30, 25, 40)
	local model, p = biped("Dark Ninja", s, { skin = dark, body = dark, legs = dark, limbs = dark, eye = rgb(190, 90, 255) })
	local band = mk(model, "Band", Vector3.new(1.06, 0.15, 1.06) * p.hs, rgb(160, 60, 240), MAT.Neon)
	weld(p.head, band, CFrame.new(0, 0.32 * p.hs, 0))
	local scarf = mk(model, "Scarf", Vector3.new(0.35, 0.15, 1.4) * s, rgb(160, 60, 240), MAT.Fabric)
	weld(p.body, scarf, CFrame.new(0.3 * s, 0.8 * s, 0.9 * s) * CFrame.Angles(0.3, 0, 0))
	holdInRight(model, p, Vector3.new(0.12, 0.3, 3) * s, rgb(210, 215, 230), MAT.Metal, "Katana")
	return model, p
end

function LOOKS.mummy(s)
	s = s or 1
	local wrap = rgb(220, 205, 165)
	local model, p = biped("Mummy", s, { skin = wrap, body = wrap, legs = wrap, limbs = wrap, skinMat = MAT.Fabric, bodyMat = MAT.Fabric, eye = rgb(120, 255, 120) })
	local darker = rgb(170, 155, 120)
	for _, part in ipairs({ p.body, p.armL, p.armR, p.foreL, p.foreR, p.legL, p.legR, p.shinL, p.shinR, p.head }) do
		stripes(model, part, part == p.body and 4 or 2, darker)
	end
	return model, p
end

function LOOKS.yeti(s)
	s = s or 1.5
	local fur = rgb(240, 245, 250)
	local model, p = biped("Yeti", s, { round = true, skin = fur, body = fur, legs = fur, limbs = fur, skinMat = MAT.Fabric, bodyMat = MAT.Fabric, wide = 1.3, armThick = 1.4, legThick = 1.2, arm = 2.3, eye = rgb(40, 60, 120) })
	local face = ball(model, "Face", 0.7 * p.hs, rgb(120, 170, 220))
	weld(p.head, face, CFrame.new(0, -0.05 * p.hs, -0.2 * p.hs))
	for side = -1, 1, 2 do
		local horn = mk(model, "Horn", Vector3.new(0.15, 0.45, 0.15) * p.hs, rgb(90, 80, 70))
		weld(p.head, horn, CFrame.new(side * 0.4 * p.hs, 0.62 * p.hs, 0) * CFrame.Angles(0, 0, -side * 0.4))
	end
	return model, p
end

function LOOKS.lavaimp(s)
	s = s or 0.8
	local red = rgb(190, 45, 30)
	local model, p = biped("Lava Imp", s, { round = true, skin = rgb(200, 50, 30), body = red, legs = red, limbs = red, head = 1.3, eye = rgb(255, 230, 60) })
	for side = -1, 1, 2 do
		local horn = mk(model, "Horn", Vector3.new(0.15, 0.5, 0.15) * p.hs, rgb(30, 20, 20))
		weld(p.head, horn, CFrame.new(side * 0.35 * p.hs, 0.65 * p.hs, 0) * CFrame.Angles(0, 0, -side * 0.35))
	end
	local crack = mk(model, "Crack", Vector3.new(0.15, 1.4, 0.05) * s, rgb(255, 160, 40), MAT.Neon)
	weld(p.body, crack, CFrame.new(0.2 * s, 0, -0.52 * s) * CFrame.Angles(0, 0, 0.4))
	local tail = mk(model, "Tail", Vector3.new(0.25, 0.25, 1.6) * s, red)
	weld(p.body, tail, CFrame.new(0, -0.7 * s, 1.0 * s) * CFrame.Angles(0.5, 0, 0))
	glow(p.body, rgb(255, 140, 40), 14)
	return model, p
end

function LOOKS.pumpkin(s)
	s = s or 1
	local model, p = biped("Pumpkin Head", s, { round = true, skin = rgb(240, 130, 30), body = rgb(60, 45, 70), legs = rgb(60, 45, 70), limbs = rgb(70, 110, 50), head = 1.5, eye = rgb(255, 230, 80) })
	local stem = mk(model, "Stem", Vector3.new(0.15, 0.35, 0.15) * p.hs, rgb(70, 110, 40))
	weld(p.head, stem, CFrame.new(0, 0.6 * p.hs, 0))
	local mouth = mk(model, "Mouth", Vector3.new(0.55, 0.12, 0.05) * p.hs, rgb(255, 230, 80), MAT.Neon)
	weld(p.head, mouth, CFrame.new(0, -0.22 * p.hs, -0.51 * p.hs))
	glow(p.head, rgb(255, 180, 60), 14)
	return model, p
end

function LOOKS.slime(s)
	s = s or 1.3
	local green = rgb(100, 190, 70)
	local model, root = newModel("Bog Slime", Vector3.new(3, 2.4, 3) * s, 0.2 * s)
	model:SetAttribute("Kind", "blob")
	local body = ball(model, "Body", 3.2 * s, green)
	body.Transparency = 0.2
	motor(root, body, "Body", CFrame.new())
	local core = ball(model, "Core", 1.6 * s, rgb(60, 120, 40))
	weld(body, core, CFrame.new(0, -0.3 * s, 0.2 * s))
	for side = -1, 1, 2 do
		local e = ball(model, "Eye", 0.5 * s, rgb(20, 40, 20), MAT.SmoothPlastic)
		weld(body, e, CFrame.new(side * 0.5 * s, 0.5 * s, -1.35 * s))
	end
	local mouth = mk(model, "Mouth", Vector3.new(0.8, 0.15, 0.1) * s, rgb(30, 60, 20))
	weld(body, mouth, CFrame.new(0, -0.1 * s, -1.5 * s))
	return model, { root = root, body = body, head = body, s = s }
end

---------------------------------------------------------------------------
-- parts that should stay hard-edged (weapons, armor, crowns, wings...)
local HARD = {
	Weapon = true, Club = true, Sword = true, Katana = true, Shield = true, Crown = true, CrownPoint = true, Cape = true,
	Visor = true, Plume = true, WingL = true, WingR = true, WingBone = true, Stripe = true, Rib = true, Rune = true,
	Spike = true, Tooth = true, Claw = true, Band = true, Scarf = true, Helmet = true, Pauldron = true, Horn = true,
	MoonMark = true, Crack = true, Mouth = true, Pinch = true, Stinger = true, Frill = true, IceSpike = true,
	Hat = true, HatBrim = true, Glasses = true, Belt = true, Apron = true, HeldCoin = true,
}

-- smooth, rounded bodies: every soft body part becomes an oval (a
-- sphere mesh stretched to the part's size) instead of a box
local function smoothModel(model)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Part") and d.Shape == Enum.PartType.Block and d.Name ~= "HumanoidRootPart" and not HARD[d.Name] then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			local thin = math.min(d.Size.X, d.Size.Y, d.Size.Z) < 0.2
			mesh.Scale = thin and Vector3.new(1, 1, 1) or Vector3.new(1.14, 1.08, 1.14)
			mesh.Parent = d
		end
	end
end

-- what each creature's skin looks like up close
local SKIN = {
	werewolf = "fur", moonfang = "fur", yeti = "fur", frostclaw = "fur",
	jumper = "scales", jumperqueen = "scales", dragon = "scales", scorpion = "scales",
}

-- how each creature attacks (the client plays the matching animation)
local STYLE = {
	goblin = "smash", goblinking = "smash", troll = "smash", trollboss = "smash", pumpkin = "smash",
	skeleton = "slash", knight = "slash", ninja = "slash", shadowknight = "slash",
	werewolf = "claw", moonfang = "claw", ghost = "claw", mummy = "claw", lavaimp = "claw",
	frostgolem = "slam", yeti = "slam", warden = "slam", bog = "slam", stormgiant = "slam",
	jumper = "bite", jumperqueen = "bite", frostclaw = "bite", dragon = "bite",
	scorpion = "sting", slime = "bounce",
}

-- normal size of each creature (variants are a bit bigger or smaller)
Models.DefaultScale = {
	goblin = 0.8, troll = 1.6, werewolf = 1.15, jumper = 0.7, skeleton = 1, knight = 1.1, ghost = 1, frostgolem = 1.5,
	ninja = 1, mummy = 1, yeti = 1.5, lavaimp = 0.8, slime = 1.3, pumpkin = 1,
}

function Models.build(look, scale, variant)
	local f = LOOKS[look]
	if not f then
		f = LOOKS.goblin
	end
	if not scale and variant then
		scale = (Models.DefaultScale[look] or 1) * variant
	end
	local model, p = f(scale)
	model:SetAttribute("AttackStyle", STYLE[look] or "smash")
	model:SetAttribute("Skin", SKIN[look] or "smooth") -- the client draws fur, scales or smooth skin
	smoothModel(model)
	-- parts inside the model must not be anchored; root keeps collisions
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = false
		end
	end
	return model, p
end

-- A shopkeeper. o: skin, shirt, pants, hair, plus extras:
-- beard, apron, hat ("wizard" or "cap"), bun, glasses, holding ("coin" or "potion")
function Models.person(name, o)
	local s = o.scale or 1
	local model, p = biped(name, s, {
		round = true, head = 1.15, skin = o.skin, body = o.shirt, limbs = o.shirt, hands = o.skin, legs = o.pants,
		feet = o.boots or rgb(60, 40, 30), eye = rgb(250, 250, 250), eyeMat = MAT.SmoothPlastic, wide = o.wide or 1,
	})
	model:SetAttribute("Kind", "biped")
	local hs = p.hs
	-- hair on top and at the back
	local hair = mk(model, "Hair", Vector3.new(1.06, 0.55, 1.06) * hs, o.hair)
	weld(p.head, hair, CFrame.new(0, 0.3 * hs, 0.06 * hs))
	if o.bun then
		local bun = ball(model, "Bun", 0.45 * hs, o.hair)
		weld(p.head, bun, CFrame.new(0, 0.45 * hs, 0.38 * hs))
	end
	local nose = mk(model, "Nose", Vector3.new(0.18, 0.22, 0.2) * hs, o.skin)
	weld(p.head, nose, CFrame.new(0, -0.05 * hs, -0.52 * hs))
	local smile = mk(model, "Mouth", Vector3.new(0.3, 0.06, 0.05) * hs, rgb(120, 50, 50))
	weld(p.head, smile, CFrame.new(0, -0.24 * hs, -0.49 * hs))
	if o.beard then
		local beard = mk(model, "Beard", Vector3.new(0.8, 0.6, 0.4) * hs, o.hair)
		weld(p.head, beard, CFrame.new(0, -0.38 * hs, -0.28 * hs))
	end
	if o.glasses then
		for side = -1, 1, 2 do
			local lens = mk(model, "Glasses", Vector3.new(0.26, 0.26, 0.05) * hs, rgb(40, 40, 50))
			weld(p.head, lens, CFrame.new(side * 0.22 * hs, 0.08 * hs, -0.56 * hs))
		end
	end
	if o.apron then
		local apron = mk(model, "Apron", Vector3.new(1.5, 2.0, 0.1) * s, o.apron, MAT.Leather)
		weld(p.body, apron, CFrame.new(0, -0.35 * s, -0.55 * s))
	end
	local belt = mk(model, "Belt", Vector3.new(2.05 * (o.wide or 1), 0.25, 1.05) * s, rgb(60, 40, 25), MAT.Leather)
	weld(p.body, belt, CFrame.new(0, -0.7 * s, 0))
	if o.hat == "wizard" then
		local brim = mk(model, "HatBrim", Vector3.new(1.7, 0.12, 1.7) * hs, o.hatColor, MAT.Fabric)
		weld(p.head, brim, CFrame.new(0, 0.45 * hs, 0))
		for k = 1, 3 do
			local w = (1.0 - k * 0.25) * hs
			local tier = mk(model, "Hat", Vector3.new(w, 0.45 * hs, w), o.hatColor, MAT.Fabric)
			weld(p.head, tier, CFrame.new(0, (0.55 + k * 0.38) * hs, 0.05 * k * hs) * CFrame.Angles(-0.12 * k, 0, 0))
		end
	elseif o.hat == "cap" then
		local cap = mk(model, "Hat", Vector3.new(1.08, 0.35, 1.08) * hs, o.hatColor, MAT.Fabric)
		weld(p.head, cap, CFrame.new(0, 0.48 * hs, 0))
	end
	if o.holding == "coin" then
		local coin = mk(model, "HeldCoin", Vector3.new(0.12, 0.5, 0.5) * s, rgb(255, 205, 60), MAT.Metal, Enum.PartType.Cylinder)
		weld(p.handR, coin, CFrame.new(0, -0.15 * s, -0.1 * s))
	elseif o.holding == "potion" then
		local bottle = ball(model, "HeldPotion", 0.6 * s, rgb(190, 90, 255), MAT.Neon)
		weld(p.handR, bottle, CFrame.new(0, -0.25 * s, -0.15 * s))
	end
	smoothModel(model)
	-- shopkeepers stand still (their arms and heads still move)
	p.root.Anchored = true
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d ~= p.root then
			d.Anchored = false
		end
	end
	return model, p
end

Models.weld = weld
Models.mk = mk
Models.ball = ball
Models.glow = glow

return Models
