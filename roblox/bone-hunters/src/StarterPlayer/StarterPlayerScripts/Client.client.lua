-- Bone Hunters: everything on the player's screen.
-- Loading screen, HUD, shop windows, attack combos with smooth swings,
-- sprinting (ninja run), monster animations and alerts, damage numbers,
-- boss health bar, discovery and night banners.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local data = nil -- latest snapshot from the server
local cheerUntil = 0 -- when your victory fist pump ends

---------------------------------------------------------------------------
-- Look
---------------------------------------------------------------------------
local C = {
	panel = Color3.fromRGB(32, 26, 66),
	panel2 = Color3.fromRGB(48, 40, 95),
	gold = Color3.fromRGB(255, 210, 80),
	text = Color3.fromRGB(245, 240, 255),
	dim = Color3.fromRGB(170, 160, 210),
	good = Color3.fromRGB(80, 200, 120),
	bad = Color3.fromRGB(220, 80, 80),
	robux = Color3.fromRGB(0, 176, 111),
}
local DISPLAY = Enum.Font.FredokaOne
local BODY = Enum.Font.GothamMedium

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	if parent then
		o.Parent = parent
	end
	return o
end

local function round(o, r)
	new("UICorner", { CornerRadius = UDim.new(0, r or 10) }, o)
end

local function stroke(o, color, th)
	new("UIStroke", { Color = color or Color3.fromRGB(90, 75, 160), Thickness = th or 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end

local function commas(n)
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then
		out = out:sub(2)
	end
	return out
end

local function ease(t)
	return t * t * (3 - 2 * t)
end

---------------------------------------------------------------------------
-- Sounds (see Config.Sounds; empty ones are skipped)
---------------------------------------------------------------------------
local SoundService = game:GetService("SoundService")
local function playSound(name, where, volume, pitch)
	local id = Config.Sounds[name]
	if not id or id == "" then
		return
	end
	local snd = Instance.new("Sound")
	snd.SoundId = id
	snd.Volume = volume or 0.6
	snd.PlaybackSpeed = pitch or (0.92 + math.random() * 0.16)
	if typeof(where) == "Instance" then
		snd.RollOffMaxDistance = 120
		snd.Parent = where
	else
		snd.Parent = SoundService
	end
	snd:Play()
	Debris:AddItem(snd, 6)
end

local loops = {}
local function loopSound(name, volume)
	local id = Config.Sounds[name]
	if not id or id == "" then
		return
	end
	local snd = loops[name]
	if not snd then
		snd = Instance.new("Sound")
		snd.SoundId = id
		snd.Looped = true
		snd.Volume = 0
		snd.Parent = SoundService
		snd:Play()
		loops[name] = snd
	end
	snd.Volume = snd.Volume + (volume - snd.Volume) * 0.05
end

local gui = new("ScreenGui", { Name = "BoneHuntersHUD", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))

task.spawn(function()
	for _ = 1, 10 do
		local ok = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
		end)
		if ok then
			break
		end
		task.wait(1)
	end
end)

---------------------------------------------------------------------------
-- LOADING SCREEN: night sky, moon, mountains, floating embers, glowing title
---------------------------------------------------------------------------
local loading = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 50, ClipsDescendants = true }, gui)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(14, 10, 40)),
	ColorSequenceKeypoint.new(0.6, Color3.fromRGB(60, 25, 90)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 50, 60)),
}) }, loading)

-- stars
local starRng = Random.new(5)
for _ = 1, 70 do
	local sz = starRng:NextInteger(2, 4)
	local star = new("Frame", { Position = UDim2.fromScale(starRng:NextNumber(), starRng:NextNumber() * 0.6), Size = UDim2.fromOffset(sz, sz), BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = starRng:NextNumber(0.1, 0.6), BorderSizePixel = 0, ZIndex = 51 }, loading)
	round(star, 4)
	TweenService:Create(star, TweenInfo.new(starRng:NextNumber(0.8, 2.2), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundTransparency = 0.9 }):Play()
end

-- moon with a glow
local moonGlow = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.8, 0.22), Size = UDim2.fromOffset(260, 260), BackgroundColor3 = Color3.fromRGB(255, 230, 200),
	BackgroundTransparency = 0.85, ZIndex = 51 }, loading)
round(moonGlow, 130)
local moon = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(130, 130), BackgroundColor3 = Color3.fromRGB(255, 245, 220), ZIndex = 52 }, moonGlow)
round(moon, 65)
TweenService:Create(moonGlow, TweenInfo.new(2.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Size = UDim2.fromOffset(300, 300), BackgroundTransparency = 0.9 }):Play()

-- mountain silhouettes (rotated squares poking up from the bottom)
local mRng = Random.new(9)
for layer = 1, 2 do
	for k = 0, 9 do
		local size = mRng:NextInteger(180, 380) * (layer == 1 and 1 or 0.7)
		new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(k / 9 + mRng:NextNumber(-0.04, 0.04), 0, 1, layer == 1 and -10 or 30), Size = UDim2.fromOffset(size, size),
			Rotation = 45, BorderSizePixel = 0, BackgroundColor3 = layer == 1 and Color3.fromRGB(30, 15, 45) or Color3.fromRGB(14, 8, 22), ZIndex = 52 + layer }, loading)
	end
end

-- embers drifting up
local embers = {}
for i = 1, 45 do
	local sz = mRng:NextInteger(3, 7)
	local e = new("Frame", { Size = UDim2.fromOffset(sz, sz), BorderSizePixel = 0, BackgroundColor3 = Color3.fromRGB(255, mRng:NextInteger(120, 200), 60), ZIndex = 55 }, loading)
	round(e, 4)
	embers[i] = { f = e, x = mRng:NextNumber(), y = mRng:NextNumber(), speed = mRng:NextNumber(0.04, 0.12), wob = mRng:NextNumber(0, 6) }
end

local title = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromScale(0.8, 0.16), BackgroundTransparency = 1, Text = string.upper(Config.GameName),
	Font = DISPLAY, TextColor3 = Color3.new(1, 1, 1), TextScaled = true, ZIndex = 60 }, loading)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 235, 150), Color3.fromRGB(255, 120, 40)) }, title)
new("UIStroke", { Color = Color3.fromRGB(60, 10, 10), Thickness = 4 }, title)
new("UISizeConstraint", { MaxSize = Vector2.new(900, 130) }, title)
local subtitle = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.36, 80), Size = UDim2.fromOffset(600, 34), BackgroundTransparency = 1,
	Text = "Hunt.  Explore.  Survive the night.", Font = DISPLAY, TextColor3 = Color3.fromRGB(230, 210, 255), TextSize = 28, ZIndex = 60 }, loading)

local barBack = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.62), Size = UDim2.fromOffset(440, 22), BackgroundColor3 = Color3.fromRGB(20, 10, 30), ZIndex = 60 }, loading)
round(barBack, 11)
stroke(barBack, Color3.fromRGB(255, 180, 90), 2)
local barFill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 61 }, barBack)
round(barFill, 11)
new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(255, 220, 90), Color3.fromRGB(255, 90, 40)) }, barFill)
local loadText = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.62, 34), Size = UDim2.fromOffset(600, 26), BackgroundTransparency = 1, Text = "Getting ready...",
	Font = BODY, TextColor3 = Color3.fromRGB(220, 210, 240), TextSize = 20, ZIndex = 60 }, loading)
local tipText = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -40), Size = UDim2.new(0.8, 0, 0, 30), BackgroundTransparency = 1, Text = "",
	Font = DISPLAY, TextColor3 = Color3.fromRGB(255, 230, 180), TextSize = 22, TextWrapped = true, ZIndex = 60 }, loading)

local TIPS = {
	"Tip: hold Shift (or press the left stick) to SPRINT.",
	"Tip: leaves shaking? A Tree Jumper is about to leap out!",
	"Tip: werewolves, ghosts and pumpkin heads only come out at night.",
	"Tip: treasure chests are hidden all over the island. Golden ones glow.",
	"Tip: keep clicking to chain a combo. The last hit is the biggest.",
	"Tip: every boss drops a bone. Collect all 10 to open the Dragon Gate.",
	"Tip: the farther from camp you go, the stronger the monsters get.",
	"Tip: monsters can't come into camp. Run back if you need to!",
}

local loadingDone = false
task.spawn(function()
	local tip = 1
	local lastTip = 0
	local shown = 0
	while not loadingDone do
		local status = ReplicatedStorage:GetAttribute("LoadStatus") or "Getting ready..."
		loadText.Text = status
		local pct = tonumber(string.match(status, "(%d+)%%"))
		local target = 0.05
		if pct then
			target = 0.05 + pct / 100 * 0.7
		elseif string.find(status, "camp") then
			target = 0.8
		elseif string.find(status, "lairs") then
			target = 0.85
		elseif string.find(status, "trees") then
			target = 0.9
		elseif string.find(status, "treasure") then
			target = 0.95
		elseif string.find(status, "Ready") then
			target = 1
		end
		shown = shown + (target - shown) * 0.2
		barFill.Size = UDim2.fromScale(math.clamp(shown, 0, 1), 1)
		if os.clock() - lastTip > 3.5 then
			lastTip = os.clock()
			tipText.Text = TIPS[tip]
			tip = tip % #TIPS + 1
		end
		if ReplicatedStorage:GetAttribute("Ready") and player.Character and data then
			barFill.Size = UDim2.fromScale(1, 1)
			task.wait(0.4)
			loadingDone = true
			TweenService:Create(title, TweenInfo.new(0.8, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Size = UDim2.fromScale(1.2, 0.22), TextTransparency = 1 }):Play()
			for _, d in ipairs(loading:GetDescendants()) do
				if d:IsA("TextLabel") and d ~= title then
					TweenService:Create(d, TweenInfo.new(0.6), { TextTransparency = 1 }):Play()
				elseif d:IsA("Frame") then
					TweenService:Create(d, TweenInfo.new(0.9), { BackgroundTransparency = 1 }):Play()
				elseif d:IsA("UIStroke") then
					TweenService:Create(d, TweenInfo.new(0.6), { Transparency = 1 }):Play()
				end
			end
			TweenService:Create(loading, TweenInfo.new(0.9), { BackgroundTransparency = 1 }):Play()
			task.wait(1)
			loading.Visible = false
			break
		end
		task.wait(0.05)
	end
end)

-- animate the embers and title while loading
RunService.RenderStepped:Connect(function(dt)
	if not loading.Visible then
		return
	end
	local t = os.clock()
	for _, e in ipairs(embers) do
		e.y = e.y - e.speed * dt
		if e.y < -0.05 then
			e.y = 1.05
			e.x = math.random()
		end
		e.f.Position = UDim2.fromScale(e.x + math.sin(t * 1.3 + e.wob) * 0.01, e.y)
		e.f.BackgroundTransparency = 0.2 + (1 - e.y) * 0.7
	end
	title.Rotation = math.sin(t * 1.2) * 1.5
	subtitle.TextTransparency = 0.15 + math.sin(t * 2) * 0.15
end)

---------------------------------------------------------------------------
-- HUD
---------------------------------------------------------------------------
local stats = new("Frame", { Size = UDim2.fromOffset(220, 142), Position = UDim2.fromOffset(12, 60), BackgroundColor3 = C.panel, BackgroundTransparency = 0.15 }, gui)
round(stats, 12)
stroke(stats)
new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingTop = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, stats)
new("UIListLayout", { Padding = UDim.new(0, 2) }, stats)
local function statLine(color)
	return new("TextLabel", { Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Font = DISPLAY, TextSize = 21, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Left, Text = "" }, stats)
end
local goldLabel = statLine(C.gold)
local boneLabel = statLine(Color3.fromRGB(240, 230, 210))
local chestLabel = statLine(Color3.fromRGB(255, 190, 120))
local zoneLabel = statLine(Color3.fromRGB(255, 150, 130))
local timeLabel = statLine(Color3.fromRGB(180, 200, 255))

-- health bar
local hpBack = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -70), Size = UDim2.fromOffset(320, 26), BackgroundColor3 = Color3.fromRGB(40, 20, 30) }, gui)
round(hpBack, 13)
stroke(hpBack, Color3.fromRGB(20, 10, 20), 2)
local hpFill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(80, 210, 100) }, hpBack)
round(hpFill, 13)
local hpText = new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = DISPLAY, TextSize = 18, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.4, Text = "" }, hpBack)

-- stamina bar (for sprinting)
local stBack = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -58), Size = UDim2.fromOffset(240, 8), BackgroundColor3 = Color3.fromRGB(30, 30, 40), BackgroundTransparency = 0.2 }, gui)
round(stBack, 4)
local stFill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(90, 200, 255) }, stBack)
round(stFill, 4)

local hint = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -30), Size = UDim2.fromOffset(700, 24), BackgroundTransparency = 1, Font = BODY, TextSize = 16,
	TextColor3 = C.text, TextStrokeTransparency = 0.5, Text = "" }, gui)

local peaceBtn = new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 60), Size = UDim2.fromOffset(170, 40), BackgroundColor3 = C.panel2, Font = DISPLAY, TextSize = 18,
	TextColor3 = C.text, Text = "Peaceful: OFF" }, gui)
round(peaceBtn, 10)
stroke(peaceBtn)

-- sprint button for touch screens
local runBtn = new("TextButton", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -130, 1, -150), Size = UDim2.fromOffset(84, 84), BackgroundColor3 = Color3.fromRGB(40, 110, 170),
	BackgroundTransparency = 0.2, Font = DISPLAY, TextSize = 22, TextColor3 = Color3.new(1, 1, 1), Text = "RUN", Visible = false }, gui)
round(runBtn, 42)
stroke(runBtn, Color3.new(1, 1, 1), 2)

-- red flash when hurt
local hurtFlash = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 0, 0), BackgroundTransparency = 1, ZIndex = 0 }, gui)

-- boss bar
local bossBar = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 56), Size = UDim2.fromOffset(460, 52), BackgroundTransparency = 1, Visible = false }, gui)
local bossName = new("TextLabel", { Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Font = DISPLAY, TextSize = 24, TextColor3 = C.gold, TextStrokeTransparency = 0.3, Text = "" }, bossBar)
local bossBack = new("Frame", { Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 0, 20), BackgroundColor3 = Color3.fromRGB(40, 20, 30) }, bossBar)
round(bossBack, 10)
stroke(bossBack, Color3.fromRGB(20, 10, 20), 2)
local bossFill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(220, 50, 60) }, bossBack)
round(bossFill, 10)
local bossHp = new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = DISPLAY, TextSize = 15, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.4, Text = "" }, bossBack)

-- messages
local msgArea = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 118), Size = UDim2.fromOffset(640, 200), BackgroundTransparency = 1 }, gui)
new("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center }, msgArea)

local function toast(text, color)
	local box = new("TextLabel", { Size = UDim2.new(0, 0, 0, 36), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = C.panel, BackgroundTransparency = 0.1, Font = DISPLAY, TextSize = 20,
		TextColor3 = color or C.text, Text = text }, msgArea)
	round(box, 10)
	new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, box)
	task.delay(4.5, function()
		TweenService:Create(box, TweenInfo.new(0.5), { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
		task.wait(0.5)
		box:Destroy()
	end)
	local kids = {}
	for _, k in ipairs(msgArea:GetChildren()) do
		if k:IsA("TextLabel") then
			table.insert(kids, k)
		end
	end
	if #kids > 4 then
		kids[1]:Destroy()
	end
end

-- big banner in the middle of the screen (night falls, new place found)
local function banner(big, small, color)
	local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromOffset(700, 110), BackgroundTransparency = 1, ZIndex = 20 }, gui)
	local t1 = new("TextLabel", { Size = UDim2.new(1, 0, 0, 64), BackgroundTransparency = 1, Font = DISPLAY, TextSize = 56, TextColor3 = color, Text = big, TextTransparency = 1, ZIndex = 21 }, f)
	local s1 = new("UIStroke", { Color = Color3.fromRGB(20, 10, 30), Thickness = 3, Transparency = 1 }, t1)
	local t2 = new("TextLabel", { Position = UDim2.fromOffset(0, 66), Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Font = DISPLAY, TextSize = 24, TextColor3 = C.text, Text = small,
		TextTransparency = 1, TextStrokeTransparency = 1, ZIndex = 21 }, f)
	local inInfo = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(t1, inInfo, { TextTransparency = 0, TextSize = 64 }):Play()
	TweenService:Create(s1, inInfo, { Transparency = 0 }):Play()
	TweenService:Create(t2, inInfo, { TextTransparency = 0, TextStrokeTransparency = 0.4 }):Play()
	task.delay(3.2, function()
		local out = TweenInfo.new(0.8)
		TweenService:Create(t1, out, { TextTransparency = 1 }):Play()
		TweenService:Create(s1, out, { Transparency = 1 }):Play()
		TweenService:Create(t2, out, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		task.wait(0.9)
		f:Destroy()
	end)
end

ReplicatedStorage:GetAttributeChangedSignal("Night"):Connect(function()
	if not loadingDone then
		return
	end
	if ReplicatedStorage:GetAttribute("Night") then
		banner("NIGHT FALLS", "Werewolves, ghosts and pumpkin heads are out. Stay sharp!", Color3.fromRGB(170, 160, 255))
	else
		banner("SUNRISE", "The night monsters run away.", Color3.fromRGB(255, 220, 120))
	end
end)

---------------------------------------------------------------------------
-- Input type hints
---------------------------------------------------------------------------
local function usingGamepad()
	local last = UserInputService:GetLastInputType()
	return last == Enum.UserInputType.Gamepad1 or last == Enum.UserInputType.Gamepad2
end

local function updateHint()
	if usingGamepad() then
		hint.Text = "RT: attack   D-pad: spells   L-stick click: sprint   X: shop / chest   Y: Peaceful"
	elseif UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		hint.Text = "Tap to attack   RUN to sprint   Tap the buttons on shops and chests"
		runBtn.Visible = true
	else
		hint.Text = "Click: attack   Q R F: spells   Shift: sprint   E: shop / chest   P: Peaceful"
	end
end
UserInputService.LastInputTypeChanged:Connect(updateHint)
updateHint()

---------------------------------------------------------------------------
-- HUD updates
---------------------------------------------------------------------------
local function ownedSet(list)
	local s = {}
	if list then
		for _, v in ipairs(list) do
			s[v] = true
		end
	end
	return s
end

local function updateAltar()
	if not data then
		return
	end
	local map = workspace:FindFirstChild("Map")
	local camp = map and map:FindFirstChild("Camp")
	local altar = camp and camp:FindFirstChild("BoneAltar")
	if not altar then
		return
	end
	local have = ownedSet(data.bones)
	for i = 1, #Config.Bosses do
		local b = altar:FindFirstChild("Bone" .. i)
		if b then
			b.Transparency = have[i] and 0 or 0.85
			b.Material = have[i] and Enum.Material.Neon or Enum.Material.SmoothPlastic
		end
	end
end

local function updateHUD()
	if not data then
		return
	end
	goldLabel.Text = "Gold: " .. commas(data.gold)
	boneLabel.Text = "Bones: " .. (data.boneCount or 0) .. " / " .. #Config.Bosses
	chestLabel.Text = "Chests found: " .. commas(data.chests or 0)
	peaceBtn.Text = data.peaceful and "Peaceful: ON" or "Peaceful: OFF"
	peaceBtn.BackgroundColor3 = data.peaceful and Color3.fromRGB(40, 120, 90) or C.panel2
end

peaceBtn.Activated:Connect(function()
	if data then
		Remotes.Peaceful:FireServer(not data.peaceful)
	end
end)

---------------------------------------------------------------------------
-- SHOP WINDOW
---------------------------------------------------------------------------
local shop = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.62, 0.74), BackgroundColor3 = C.panel, Visible = false, ZIndex = 10 }, gui)
round(shop, 16)
stroke(shop, Color3.fromRGB(120, 100, 220), 3)
new("UISizeConstraint", { MaxSize = Vector2.new(680, 560), MinSize = Vector2.new(320, 300) }, shop)
local shopTitle = new("TextLabel", { Position = UDim2.fromOffset(18, 10), Size = UDim2.new(1, -150, 0, 40), BackgroundTransparency = 1, Font = DISPLAY, TextSize = 32, TextColor3 = C.gold,
	TextXAlignment = Enum.TextXAlignment.Left, Text = "SHOP", ZIndex = 11 }, shop)
local shopGold = new("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -66, 0, 14), Size = UDim2.fromOffset(160, 32), BackgroundTransparency = 1, Font = DISPLAY, TextSize = 20,
	TextColor3 = C.gold, TextXAlignment = Enum.TextXAlignment.Right, Text = "", ZIndex = 11 }, shop)
local closeBtn = new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(44, 40), BackgroundColor3 = C.bad, Font = DISPLAY, TextSize = 24,
	TextColor3 = Color3.new(1, 1, 1), Text = "X", ZIndex = 11 }, shop)
round(closeBtn, 10)
local shopMsg = new("TextLabel", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 18, 1, -8), Size = UDim2.new(1, -36, 0, 30), BackgroundTransparency = 1, Font = BODY, TextSize = 17,
	TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, Text = "", TextWrapped = true, ZIndex = 11 }, shop)
local list = new("ScrollingFrame", { Position = UDim2.fromOffset(12, 58), Size = UDim2.new(1, -24, 1, -104), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8,
	AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 11, ScrollingDirection = Enum.ScrollingDirection.Y }, shop)
new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, list)
new("UIPadding", { PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 2) }, list)

local shopKind = nil
local magicTab = "spells" -- the MAGIC shop has two pages: SPELLS (gold) and MORPHS (Robux)
local tabBar = new("Frame", { Position = UDim2.fromOffset(14, 56), Size = UDim2.new(1, -28, 0, 38), BackgroundTransparency = 1, Visible = false, ZIndex = 11 }, shop)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8) }, tabBar)
local function tabButton(text)
	local b = new("TextButton", { Size = UDim2.fromOffset(150, 36), BackgroundColor3 = C.panel2, Font = DISPLAY, TextSize = 20, TextColor3 = C.text, Text = text, ZIndex = 12 }, tabBar)
	round(b, 10)
	return b
end
local spellTabBtn = tabButton("SPELL BOOK")
local morphTabBtn = tabButton("MORPHS")
local busy = false

local function row(order, title, info, swatch, btnText, btnColor, enabled, onClick)
	local r = new("Frame", { Size = UDim2.new(1, 0, 0, 58), BackgroundColor3 = C.panel2, LayoutOrder = order, ZIndex = 12 }, list)
	round(r, 10)
	if swatch then
		local sw = new("Frame", { Position = UDim2.fromOffset(10, 14), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = swatch, ZIndex = 13 }, r)
		round(sw, 8)
	end
	new("TextLabel", { Position = UDim2.fromOffset(50, 6), Size = UDim2.new(1, -230, 0, 26), BackgroundTransparency = 1, Font = DISPLAY, TextSize = 21, TextColor3 = C.text,
		TextXAlignment = Enum.TextXAlignment.Left, Text = title, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 13 }, r)
	new("TextLabel", { Position = UDim2.fromOffset(50, 31), Size = UDim2.new(1, -230, 0, 20), BackgroundTransparency = 1, Font = BODY, TextSize = 15, TextColor3 = C.dim,
		TextXAlignment = Enum.TextXAlignment.Left, Text = info, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 13 }, r)
	local b = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(168, 42), BackgroundColor3 = btnColor, Font = DISPLAY, TextSize = 18,
		TextColor3 = Color3.new(1, 1, 1), Text = btnText, AutoButtonColor = enabled, ZIndex = 13 }, r)
	round(b, 10)
	if not enabled then
		b.BackgroundTransparency = 0.35
	end
	b.Activated:Connect(function()
		if enabled and onClick and not busy then
			onClick()
		end
	end)
	return b
end

local renderShop

local function act(kind, id)
	busy = true
	shopMsg.Text = "..."
	local ok, res = pcall(function()
		return Remotes.Shop:InvokeServer(kind, id)
	end)
	busy = false
	if ok and type(res) == "table" then
		shopMsg.Text = res.msg or ""
		shopMsg.TextColor3 = res.ok and C.good or Color3.fromRGB(255, 150, 150)
		if res.data then
			data = res.data
			updateHUD()
		end
	else
		shopMsg.Text = "Something went wrong. Try again."
	end
	renderShop(true)
end

renderShop = function(keepSelection)
	if not (shopKind and data) then
		return
	end
	for _, c in ipairs(list:GetChildren()) do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	shopGold.Text = commas(data.gold) .. " gold"
	local first, equippedBtn
	if shopKind == "weapons" then
		shopTitle.Text = "WEAPONS"
		local owned = ownedSet(data.weapons)
		for i, w in ipairs(Config.Weapons) do
			local kind = Config.Kinds[w.kind]
			local info = kind.label .. "  -  Damage " .. w.damage .. (kind.ranged and "  (shoots magic)" or "")
			local text, color, enabled
			if data.weapon == i then
				text, color, enabled = "Equipped", C.good, false
			elseif owned[i] then
				text, color, enabled = "Equip", Color3.fromRGB(70, 110, 200), true
			else
				local can = data.gold >= w.price
				text, color, enabled = commas(w.price) .. " gold", can and Color3.fromRGB(200, 150, 30) or Color3.fromRGB(110, 90, 60), can
			end
			local b = row(i, i .. ". " .. w.name, info, w.color, text, color, enabled, function()
				act("weapon", i)
			end)
			first = first or b
			if data.weapon == i then
				equippedBtn = b
			end
		end
	elseif shopKind == "armor" then
		shopTitle.Text = "ARMOR"
		local owned = ownedSet(data.armors)
		local b0 = row(0, "No armor", "100 health", Color3.fromRGB(120, 110, 140), data.armor == 0 and "Wearing" or "Take off", data.armor == 0 and C.good or Color3.fromRGB(70, 110, 200), data.armor ~= 0, function()
			act("armor", 0)
		end)
		first = b0
		for i, a in ipairs(Config.Armors) do
			local text, color, enabled
			if data.armor == i then
				text, color, enabled = "Wearing", C.good, false
			elseif owned[i] then
				text, color, enabled = "Wear", Color3.fromRGB(70, 110, 200), true
			else
				local can = data.gold >= a.price
				text, color, enabled = commas(a.price) .. " gold", can and Color3.fromRGB(200, 150, 30) or Color3.fromRGB(110, 90, 60), can
			end
			local b = row(i, a.name, commas(a.health) .. " health", a.color, text, color, enabled, function()
				act("armor", i)
			end)
			if data.armor == i then
				equippedBtn = b
			end
		end
	elseif magicTab == "spells" then
		shopTitle.Text = "MAGIC"
		local owned = ownedSet(data.spells)
		local onBar = {}
		for i = 1, Config.SpellSlots do
			local id = data.slots and data.slots[i]
			if id and id > 0 then
				onBar[id] = i
			end
		end
		for i, sp in ipairs(Config.Spells) do
			local text, color, enabled
			if onBar[i] then
				text, color, enabled = "Key " .. Config.SpellKeys[onBar[i]] .. " (take off)", C.good, true
			elseif owned[i] then
				text, color, enabled = "Put on bar", Color3.fromRGB(70, 110, 200), true
			else
				local can = data.gold >= sp.price
				text, color, enabled = commas(sp.price) .. " gold", can and Color3.fromRGB(200, 150, 30) or Color3.fromRGB(110, 90, 60), can
			end
			local b = row(i, sp.name, sp.desc .. "  -  every " .. sp.cooldown .. "s", sp.color, text, color, enabled, function()
				act("spell", i)
			end)
			first = first or b
		end
	else
		shopTitle.Text = "MAGIC"
		local owned = ownedSet(data.morphOwned)
		local b0 = row(0, "Be yourself", "Your own avatar", Color3.fromRGB(255, 200, 160), data.morph == 0 and "Using" or "Change back", data.morph == 0 and C.good or Color3.fromRGB(70, 110, 200), data.morph ~= 0, function()
			act("morph", 0)
		end)
		first = b0
		for i, m in ipairs(Config.Morphs) do
			local text, color, enabled
			if data.morph == i then
				text, color, enabled = "Using", C.good, false
			elseif owned[i] then
				text, color, enabled = "Become", Color3.fromRGB(70, 110, 200), true
			elseif m.reward then
				text, color, enabled = "Beat the Dragon", Color3.fromRGB(110, 60, 60), false
			elseif m.passId == 0 then
				text, color, enabled = "Coming soon", Color3.fromRGB(90, 90, 110), false
			else
				local price = data.robux and data.robux[tostring(i)]
				text, color, enabled = price and ("R$ " .. commas(price)) or "Buy with Robux", C.robux, true
			end
			local b = row(m.reward and 100 or i, m.name, m.perk, m.skin, text, color, enabled, function()
				act("morph", i)
			end)
			if data.morph == i then
				equippedBtn = b
			end
		end
	end
	if usingGamepad() and not keepSelection then
		GuiService.SelectedObject = first or closeBtn
	elseif usingGamepad() and keepSelection and not (GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(shop)) then
		GuiService.SelectedObject = equippedBtn or first or closeBtn
	end
end

local function closeShop()
	shop.Visible = false
	shopKind = nil
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(shop) then
		GuiService.SelectedObject = nil
	end
end

local function setMagicTab(tab)
	magicTab = tab
	spellTabBtn.BackgroundColor3 = tab == "spells" and Color3.fromRGB(140, 70, 200) or C.panel2
	morphTabBtn.BackgroundColor3 = tab == "morphs" and Color3.fromRGB(140, 70, 200) or C.panel2
	if shopKind == "morphs" then
		shopMsg.Text = tab == "morphs" and "Morphs are bought with Robux and are yours forever." or "Learn spells with gold. Up to 3 go on your spell bar (keys Q, R, F)."
		shopMsg.TextColor3 = C.text
		list.CanvasPosition = Vector2.new()
		renderShop(false)
	end
end
spellTabBtn.Activated:Connect(function()
	setMagicTab("spells")
end)
morphTabBtn.Activated:Connect(function()
	setMagicTab("morphs")
end)

local function openShop(kind)
	shopKind = kind
	local magic = kind == "morphs"
	tabBar.Visible = magic
	list.Position = UDim2.fromOffset(12, magic and 100 or 58)
	list.Size = UDim2.new(1, -24, 1, magic and -146 or -104)
	if magic then
		setMagicTab(magicTab)
	end
	shopMsg.Text = magic and shopMsg.Text or "Beat monsters and find treasure to earn gold."
	shopMsg.TextColor3 = C.text
	shop.Visible = true
	list.CanvasPosition = Vector2.new()
	renderShop(false)
end

closeBtn.Activated:Connect(closeShop)
Remotes.OpenShop.OnClientEvent:Connect(openShop)

---------------------------------------------------------------------------
-- Server messages
---------------------------------------------------------------------------
Remotes.Data.OnClientEvent:Connect(function(snap)
	if type(snap) ~= "table" then
		return
	end
	data = snap
	updateHUD()
	updateAltar()
	if shop.Visible then
		renderShop(true)
	end
end)

Remotes.Notify.OnClientEvent:Connect(function(text, color)
	toast(tostring(text), typeof(color) == "Color3" and color or nil)
	local s = tostring(text)
	if string.find(s, "BONE") or string.find(s, "You beat the") or string.find(s, "defeated the ETERNAL DRAGON") then
		cheerUntil = os.clock() + 2.2
	end
end)

-- floating numbers ("23", "+15 gold")
local popFolder = new("Folder", { Name = "Popups" }, workspace)
local function popup(pos, text, color, size)
	local anchor = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.new(pos) }, popFolder)
	local bb = new("BillboardGui", { Size = size or UDim2.fromOffset(160, 40), AlwaysOnTop = true, LightInfluence = 0, Adornee = anchor, StudsOffset = Vector3.new(math.random(-10, 10) / 10, 0, 0) }, anchor)
	local label = new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = DISPLAY, TextScaled = true, TextColor3 = color or Color3.new(1, 1, 1),
		TextStrokeTransparency = 0.2, Text = tostring(text) }, bb)
	TweenService:Create(bb, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffset = bb.StudsOffset + Vector3.new(0, 3, 0) }):Play()
	TweenService:Create(label, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(anchor, 1)
end

-- little sparks flying out where a hit lands
local fxFolder = new("Folder", { Name = "LocalEffects" }, workspace)
local function sparks(pos, color, count)
	for _ = 1, count or 8 do
		local p = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon,
			Size = Vector3.new(0.25, 0.25, 0.9), Color = color or Color3.fromRGB(255, 230, 150), CFrame = CFrame.new(pos) }, fxFolder)
		local dir = Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5).Unit
		local goal = CFrame.lookAt(pos + dir * (3 + math.random() * 3), pos + dir * 10)
		p.CFrame = CFrame.lookAt(pos, pos + dir)
		TweenService:Create(p, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = goal, Size = Vector3.new(0.1, 0.1, 0.3), Transparency = 1 }):Play()
		Debris:AddItem(p, 0.4)
	end
end

Remotes.Popup.OnClientEvent:Connect(function(pos, text, color)
	if typeof(pos) ~= "Vector3" then
		return
	end
	popup(pos, text, color)
	local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if myRoot and (myRoot.Position - pos).Magnitude > 90 then
		return
	end
	if tonumber(text) then
		-- a hit on a monster
		sparks(pos - Vector3.new(0, 1.5, 0), Color3.fromRGB(255, 220, 140), 8)
		playSound("hit", nil, 0.5)
	elseif string.find(tostring(text), "gold") then
		playSound("coin", nil, 0.4)
	end
end)

---------------------------------------------------------------------------
-- BODY POSES: full-body attack animations and the sprint "ninja run",
-- layered on top of Roblox's own walk animation by turning the body's
-- joints (works for R15 and R6 avatars).
-- Every melee weapon: 1) overhead chop  2) side slice  3) diagonal slice.
-- Values per joint: { pitch, yaw, roll, down/up, forward/back } in
-- radians and studs. Arm numbers are on top of "holding the weapon out".
---------------------------------------------------------------------------
local ANIMS = {
	chop = { -- raise it high, lean back... then step in, crouch and bring it down
		{ 0, {} },
		{ 0.32, { Root = { 0.1, 0.15, 0, 0, 0.15 }, Waist = { 0.18, 0.3, 0 }, Neck = { 0.15, 0, 0 }, RShoulder = { 1.7, 0, 0 }, RElbow = { 0.9, 0, 0 },
			LShoulder = { 0.9, 0, -0.35 }, LElbow = { 0.5, 0, 0 }, RHip = { -0.25, 0, 0 }, LHip = { 0.25, 0, 0 }, LKnee = { -0.2, 0, 0 } } },
		{ 0.5, { Root = { -0.15, -0.1, 0, -0.275, -0.6 }, Waist = { -0.45, -0.2, 0 }, Neck = { -0.25, 0, 0 }, RShoulder = { -1.05, 0, 0 }, RElbow = { 0.05, 0, 0 },
			LShoulder = { -0.6, 0, -0.2 }, LElbow = { 0.5, 0, 0 }, LHip = { 0.85, 0, 0 }, LKnee = { -0.9, 0, 0 }, RHip = { -0.45, 0, 0 }, RKnee = { -0.5, 0, 0 } } },
		{ 0.72, { Root = { -0.1, -0.1, 0, -0.225, -0.5 }, Waist = { -0.35, -0.15, 0 }, Neck = { -0.15, 0, 0 }, RShoulder = { -0.8, 0, 0 },
			LShoulder = { -0.4, 0, -0.2 }, LHip = { 0.7, 0, 0 }, LKnee = { -0.75, 0, 0 }, RHip = { -0.35, 0, 0 }, RKnee = { -0.4, 0, 0 } } },
		{ 1, {} },
	},
	slashSide = { -- twist back to the right... then sweep all the way across
		{ 0, {} },
		{ 0.3, { Root = { 0, -0.35, 0, -0.075, 0.1 }, Waist = { 0.05, -0.75, 0 }, Neck = { 0, 0.3, 0 }, RShoulder = { 0.25, -1.35, 0.2 }, RElbow = { 0.5, 0, 0 },
			LShoulder = { 0.4, 0, -0.5 }, LElbow = { 0.6, 0, 0 }, RHip = { -0.15, 0, 0 }, LHip = { 0.25, 0, 0 }, RKnee = { -0.35, 0, 0 }, LKnee = { -0.2, 0, 0 } } },
		{ 0.5, { Root = { -0.1, 0.4, 0, -0.2, -0.45 }, Waist = { -0.15, 1.05, 0 }, Neck = { 0, -0.3, 0 }, RShoulder = { -0.25, 0.85, 0 }, RElbow = { 0.05, 0, 0 },
			LShoulder = { -0.4, 0, -0.3 }, LHip = { 0.7, 0, 0 }, LKnee = { -0.7, 0, 0 }, RHip = { -0.4, 0, 0 }, RKnee = { -0.45, 0, 0 } } },
		{ 0.7, { Root = { -0.08, 0.35, 0, -0.175, -0.4 }, Waist = { -0.1, 0.7, 0 }, RShoulder = { -0.2, 0.7, 0 },
			LHip = { 0.6, 0, 0 }, LKnee = { -0.6, 0, 0 }, RHip = { -0.35, 0, 0 }, RKnee = { -0.4, 0, 0 } } },
		{ 1, {} },
	},
	slashDiag = { -- high on the right... down hard to low on the left
		{ 0, {} },
		{ 0.3, { Root = { 0.08, -0.3, 0, 0, 0.12 }, Waist = { 0.2, -0.65, 0 }, Neck = { 0.1, 0.25, 0 }, RShoulder = { 1.3, -0.9, 0 }, RElbow = { 0.8, 0, 0 },
			LShoulder = { 0.5, 0, -0.45 }, LHip = { 0.3, 0, 0 }, RHip = { -0.2, 0, 0 }, RKnee = { -0.2, 0, 0 } } },
		{ 0.52, { Root = { -0.18, 0.35, 0, -0.3, -0.6 }, Waist = { -0.4, 0.8, 0 }, Neck = { -0.25, -0.25, 0 }, RShoulder = { -0.9, 1.1, 0 }, RElbow = { 0.05, 0, 0 },
			LShoulder = { -0.5, 0, -0.25 }, LElbow = { 0.4, 0, 0 }, LHip = { 0.9, 0, 0 }, LKnee = { -1.0, 0, 0 }, RHip = { -0.5, 0, 0 }, RKnee = { -0.6, 0, 0 } } },
		{ 0.74, { Root = { -0.12, 0.3, 0, -0.25, -0.5 }, Waist = { -0.3, 0.65, 0 }, RShoulder = { -0.7, 0.9, 0 },
			LHip = { 0.75, 0, 0 }, LKnee = { -0.85, 0, 0 }, RHip = { -0.4, 0, 0 }, RKnee = { -0.5, 0, 0 } } },
		{ 1, {} },
	},
	cast = { -- raise the staff, then thrust it forward
		{ 0, {} },
		{ 0.3, { Root = { 0.05, 0, 0, 0, 0.1 }, Waist = { 0.15, -0.2, 0 }, RShoulder = { 0.9, 0, 0 }, LShoulder = { 0.4, 0, -0.3 } } },
		{ 0.5, { Root = { -0.1, 0, 0, -0.1, -0.3 }, Waist = { -0.25, 0.15, 0 }, RShoulder = { -0.2, 0, 0 }, LShoulder = { 0.6, 0, -0.2 }, LHip = { 0.4, 0, 0 }, LKnee = { -0.35, 0, 0 } } },
		{ 1, {} },
	},
	cast3 = {
		{ 0, {} },
		{ 0.2, { Waist = { 0.15, -0.35, 0 }, RShoulder = { 0.9, -0.4, 0 } } },
		{ 0.4, { Root = { -0.08, 0, 0, -0.1, -0.25 }, Waist = { -0.2, 0, 0 }, RShoulder = { -0.2, 0, 0 }, LHip = { 0.35, 0, 0 } } },
		{ 0.6, { Waist = { 0.15, 0.35, 0 }, RShoulder = { 0.9, 0.4, 0 } } },
		{ 0.8, { Root = { -0.08, 0, 0, -0.1, -0.25 }, Waist = { -0.2, 0, 0 }, RShoulder = { -0.2, 0, 0 }, LHip = { 0.35, 0, 0 } } },
		{ 1, {} },
	},
}

local function blendKeys(keys, a, P)
	for i = 1, #keys - 1 do
		local k0, k1 = keys[i], keys[i + 1]
		if a <= k1[1] then
			local f = ease((a - k0[1]) / math.max(1e-3, k1[1] - k0[1]))
			local names = {}
			for n in pairs(k0[2]) do
				names[n] = true
			end
			for n in pairs(k1[2]) do
				names[n] = true
			end
			for n in pairs(names) do
				local va, vb = k0[2][n] or {}, k1[2][n] or {}
				local v = P[n] or { 0, 0, 0, 0, 0 }
				for j = 1, 5 do
					local x0, x1 = va[j] or 0, vb[j] or 0
					v[j] = v[j] + x0 + (x1 - x0) * f
				end
				P[n] = v
			end
			return
		end
	end
end

-- find a character's joints (R15 or R6)
local function jointsOf(char)
	local J = {}
	local function grab(name, partName, jointName)
		local part = char:FindFirstChild(partName)
		local j = part and part:FindFirstChild(jointName)
		if j and j:IsA("Motor6D") then
			J[name] = j
		end
	end
	if char:FindFirstChild("UpperTorso") then
		grab("Root", "LowerTorso", "Root")
		grab("Waist", "UpperTorso", "Waist")
		grab("Neck", "Head", "Neck")
		grab("RShoulder", "RightUpperArm", "RightShoulder")
		grab("RElbow", "RightLowerArm", "RightElbow")
		grab("LShoulder", "LeftUpperArm", "LeftShoulder")
		grab("LElbow", "LeftLowerArm", "LeftElbow")
		grab("RHip", "RightUpperLeg", "RightHip")
		grab("RKnee", "RightLowerLeg", "RightKnee")
		grab("LHip", "LeftUpperLeg", "LeftHip")
		grab("LKnee", "LeftLowerLeg", "LeftKnee")
	else
		grab("Root", "HumanoidRootPart", "RootJoint")
		grab("Neck", "Torso", "Neck")
		grab("RShoulder", "Torso", "Right Shoulder")
		grab("LShoulder", "Torso", "Left Shoulder")
		grab("RHip", "Torso", "Right Hip")
		grab("LHip", "Torso", "Left Hip")
	end
	return J
end

local posed = {} -- [character] = { joints = {name = motor}, orig = {name = C0}, layer weights... }
local swings = {} -- [character] = { anim, start, dur }
local localSprinting = false

-- a glowing trail behind the weapon while it swings
local function trailFor(char)
	local tool = char:FindFirstChildOfClass("Tool")
	if not tool then
		return nil
	end
	local tr = tool:FindFirstChild("SwingTrail")
	if tr then
		return tr
	end
	-- the longest part of the weapon (not the handle) carries the trail
	local best, bestLen
	for _, name in ipairs({ "Blade", "AxeHead", "HammerHead", "SpearTip", "ScytheBlade", "Orb" }) do
		local part = tool:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			best, bestLen = part, math.max(part.Size.X, part.Size.Y, part.Size.Z)
			break
		end
	end
	if not best then
		return nil
	end
	local size = best.Size
	local axis = (size.X >= size.Y and size.X >= size.Z and Vector3.new(1, 0, 0)) or (size.Y >= size.Z and Vector3.new(0, 1, 0)) or Vector3.new(0, 0, 1)
	local a0 = new("Attachment", { Name = "TrailA", Position = -axis * bestLen * 0.45 }, best)
	local a1 = new("Attachment", { Name = "TrailB", Position = axis * bestLen * 0.5 }, best)
	tr = new("Trail", {
		Name = "SwingTrail", Attachment0 = a0, Attachment1 = a1, Lifetime = 0.18, Enabled = false, FaceCamera = false, LightEmission = 0.6,
		Color = ColorSequence.new(best.Color:Lerp(Color3.new(1, 1, 1), 0.5)),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) }),
	}, tool)
	return tr
end

local function playSwing(char, anim, dur)
	if char and ANIMS[anim] then
		swings[char] = { anim = anim, start = os.clock(), dur = dur }
		local tr = trailFor(char)
		if tr then
			tr.Enabled = true
			task.delay(dur * 0.8, function()
				if tr.Parent then
					tr.Enabled = false
				end
			end)
		end
	end
end

local function stepPoses(dt)
	local t = os.clock()
	for _, pl in ipairs(Players:GetPlayers()) do
		local char = pl.Character
		if char then
			local sprintOn
			if pl == player then
				sprintOn = localSprinting
			else
				sprintOn = char:GetAttribute("Sprinting") == true
			end
			local hum = char:FindFirstChildOfClass("Humanoid")
			local root = char:FindFirstChild("HumanoidRootPart")
			local moving = root and Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude > 4
			local onGround = hum and hum:GetState() ~= Enum.HumanoidStateType.Freefall and hum:GetState() ~= Enum.HumanoidStateType.Jumping
			local wantSprint = sprintOn and moving
			local sw = swings[char]
			local p = posed[char]
			local alive = hum and hum.Health > 0 and root
			if alive and not p then
				local J = jointsOf(char)
				local orig = {}
				for name, j in pairs(J) do
					orig[name] = j.C0
				end
				p = { joints = J, orig = orig, last = {}, sprint = 0, ready = 0, air = 0, wasAir = false, landT = -10, hitT = -10 }
				posed[char] = p
				local last = hum.Health
				hum.HealthChanged:Connect(function(h)
					if h < last - 0.5 then
						p.hitT = os.clock()
					end
					last = h
				end)
			end
			if p and not alive then
				-- knocked out: let the body fall naturally
				for name, j in pairs(p.joints) do
					if j.Parent then
						j.C0 = p.orig[name]
					end
				end
				posed[char] = nil
				p = nil
			end
			if p then
				p.sprint = math.clamp(p.sprint + (wantSprint and dt * 5 or -dt * 5), 0, 1)
				local k = ease(p.sprint)
				local P = {}
				local swingW = 0
				local function addJ(n, rx, ry, rz, dy, dz)
					local v = P[n] or { 0, 0, 0, 0, 0 }
					v[1], v[2], v[3] = v[1] + (rx or 0), v[2] + (ry or 0), v[3] + (rz or 0)
					v[4], v[5] = v[4] + (dy or 0), v[5] + (dz or 0)
					P[n] = v
				end
				local vy = root.AssemblyLinearVelocity.Y
				local airborne = (pl == player and not onGround) or math.abs(vy) > 9
				if p.wasAir and not airborne then
					p.landT = t
				end
				p.wasAir = airborne
				-- ready stance: weapon held in guard, knees soft, breathing
				local hasTool = char:FindFirstChildOfClass("Tool") ~= nil
				local wantReady = hasTool and not wantSprint and not airborne
				p.ready = math.clamp(p.ready + (wantReady and dt * 3 or -dt * 4), 0, 1)
				p.air = math.clamp(p.air + (airborne and dt * 6 or -dt * 8), 0, 1)
				local still = moving and 0.35 or 1 -- lighter stance while walking
				local r = ease(p.ready) * (sw and 0.3 or 1)
				if r > 0 then
					local breathe = math.sin(t * 2.2) * 0.03
					addJ("Waist", (-0.1 + breathe) * r, 0.18 * r * still)
					addJ("Neck", 0.08 * r, -0.12 * r * still)
					addJ("RShoulder", -0.3 * r, 0.25 * r, 0)
					addJ("RElbow", 0.35 * r)
					addJ("LShoulder", 0.45 * r * still, 0, -0.25 * r)
					addJ("LElbow", 0.7 * r * still)
					if still == 1 then
						addJ("Root", 0, 0, 0, -0.18 * r + breathe * 0.5 * r)
						addJ("LHip", 0.25 * r)
						addJ("LKnee", -0.3 * r)
						addJ("RHip", -0.12 * r)
						addJ("RKnee", -0.22 * r)
					end
				end
				-- jumping: legs tucked, arms out for balance
				local a = ease(p.air)
				if a > 0 then
					addJ("LHip", 0.75 * a)
					addJ("LKnee", -1.1 * a)
					addJ("RHip", 0.35 * a)
					addJ("RKnee", -0.8 * a)
					addJ("LShoulder", 0.3 * a, 0, -0.7 * a)
					if not sw and not hasTool then
						addJ("RShoulder", 0.3 * a, 0, 0.7 * a)
					end
				end
				-- landing: knees bend and spring back
				local land = math.max(0, 1 - (t - p.landT) / 0.28)
				if land > 0 then
					local l = math.sin(land * math.pi * 0.5)
					addJ("Root", 0, 0, 0, -0.45 * l)
					addJ("LHip", 0.5 * l)
					addJ("LKnee", -0.9 * l)
					addJ("RHip", 0.5 * l)
					addJ("RKnee", -0.9 * l)
					addJ("Waist", -0.15 * l)
				end
				-- getting hit: flinch backward
				local hw = math.max(0, 1 - (t - p.hitT) / 0.35)
				if hw > 0 then
					addJ("Waist", 0.3 * hw)
					addJ("Neck", 0.3 * hw)
					addJ("Root", 0, 0, 0, 0, 0.3 * hw)
					addJ("LShoulder", 0.4 * hw, 0, -0.3 * hw)
				end
				-- victory: fist pump and a bounce (your own character)
				if pl == player and t < cheerUntil then
					local c = math.min(1, (cheerUntil - t) / 0.3, (t - (cheerUntil - 2.2)) / 0.3)
					local pump = math.abs(math.sin(t * 9))
					addJ("LShoulder", (2.6 + pump * 0.3) * c, 0, -0.2 * c)
					addJ("LElbow", (0.6 - pump * 0.4) * c)
					addJ("Neck", 0.25 * c)
					addJ("Root", 0, 0, 0, pump * 0.35 * c)
				end
				if sw then
					local a = (t - sw.start) / sw.dur
					if a >= 1 then
						swings[char] = nil
						sw = nil
					else
						blendKeys(ANIMS[sw.anim], a, P)
						swingW = 1
					end
				end
				-- ninja run: arms swept back, leaning in, a little bob
				if k > 0 then
					local bob = onGround and math.sin(t * 16) * 0.05 * k or 0
					local function add(n, rx, ry, rz)
						local v = P[n] or { 0, 0, 0, 0, 0 }
						v[1], v[2], v[3] = v[1] + rx, v[2] + ry, v[3] + rz
						P[n] = v
					end
					add("Waist", -0.3 * k + bob, 0, 0)
					add("Neck", 0.2 * k, 0, 0)
					if swingW == 0 then
						add("RShoulder", -1.3 * k, 0, 0.2 * k)
						add("RElbow", 0.2 * k, 0, 0)
					end
					add("LShoulder", -1.3 * k * (1 - swingW * 0.7), 0, -0.2 * k)
					add("LElbow", 0.2 * k, 0, 0)
					if not p.joints.Waist then
						add("Root", -0.25 * k, 0, 0) -- R6 has no waist: lean the whole body
					end
				end
				-- R6 has no waist: put the body twist into the root joint
				if not p.joints.Waist and P.Waist then
					local w = P.Waist
					local v = P.Root or { 0, 0, 0, 0, 0 }
					v[1], v[2] = v[1] + w[1], v[2] + w[2]
					P.Root = v
				end
				for name, j in pairs(p.joints) do
					if j.Parent then
						-- if something else changed this joint (the character was resized),
						-- that is its new resting position
						if p.last[name] and j.C0 ~= p.last[name] then
							p.orig[name] = j.C0
						end
						local c0 = p.orig[name]
						local v = P[name]
						if v then
							j.C0 = CFrame.new(c0.Position + Vector3.new(0, v[4], v[5])) * CFrame.fromEulerAnglesYXZ(v[1], v[2], v[3]) * c0.Rotation
						else
							j.C0 = c0
						end
						p.last[name] = j.C0
					end
				end

			end
		end
	end
	for char in pairs(posed) do
		if not char.Parent then
			posed[char] = nil
			swings[char] = nil
		end
	end
end

-- other players' swings
Remotes.Swing.OnClientEvent:Connect(function(who, anim, dur)
	if who ~= player and typeof(who) == "Instance" and who.Character and type(dur) == "number" then
		playSwing(who.Character, anim, math.clamp(dur, 0.1, 2))
		playSound("swing", who.Character:FindFirstChild("HumanoidRootPart"), 0.4)
	end
end)

---------------------------------------------------------------------------
-- SPRINTING: hold Shift, click the left stick, or press RUN
---------------------------------------------------------------------------
local SPRINT_MULT = 1.55
local stamina = 100
local sprintHeld = false -- Shift held
local sprintToggle = false -- controller / touch toggle
local tired = false
local lastSprintSent = false
local camera = workspace.CurrentCamera
local baseFov = 70
local dust

local function makeDust(root)
	if dust and dust.Parent == root then
		return dust
	end
	dust = new("ParticleEmitter", {
		Name = "SprintDust",
		Color = ColorSequence.new(Color3.fromRGB(200, 185, 160)),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 2.2) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(0.4, 0.7),
		Speed = NumberRange.new(2, 5),
		SpreadAngle = Vector2.new(40, 40),
		Acceleration = Vector3.new(0, 3, 0),
		EmissionDirection = Enum.NormalId.Back,
		Rate = 0,
		LightInfluence = 1,
	}, root)
	return dust
end

local speedBoostUntil = 0
local dashUntil = 0

local function stepSprint(dt)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (hum and root and hum.Health > 0) then
		localSprinting = false
		return
	end
	local moving = hum.MoveDirection.Magnitude > 0.1
	local want = (sprintHeld or sprintToggle) and moving and not tired
	if want then
		stamina = math.max(0, stamina - 16 * dt)
		if stamina <= 0 then
			tired = true
			sprintToggle = false
		end
	else
		stamina = math.min(100, stamina + 22 * dt)
		if tired and stamina > 30 then
			tired = false
		end
	end
	localSprinting = want
	local base = char:GetAttribute("BaseSpeed") or 16
	local boost = (os.clock() < speedBoostUntil) and 1.5 or 1
	hum.WalkSpeed = (want and base * SPRINT_MULT or base) * boost
	-- Wind Dash: zoom forward for a moment
	if os.clock() < dashUntil then
		local look = root.CFrame.LookVector
		root.AssemblyLinearVelocity = Vector3.new(look.X * 110, math.max(root.AssemblyLinearVelocity.Y, 4), look.Z * 110)
	end
	if want ~= lastSprintSent then
		lastSprintSent = want
		Remotes.Sprint:FireServer(want)
	end
	-- camera widens when sprinting
	camera.FieldOfView = camera.FieldOfView + ((want and baseFov + 12 or baseFov) - camera.FieldOfView) * math.min(1, dt * 6)
	-- dust kicks up behind you
	local d = makeDust(root)
	d.Rate = (want and hum.FloorMaterial ~= Enum.Material.Air) and 40 or 0
	-- stamina bar
	stFill.Size = UDim2.fromScale(stamina / 100, 1)
	stFill.BackgroundColor3 = tired and Color3.fromRGB(230, 110, 80) or Color3.fromRGB(90, 200, 255)
	stBack.Visible = stamina < 99.5
	runBtn.BackgroundColor3 = sprintToggle and Color3.fromRGB(240, 150, 40) or Color3.fromRGB(40, 110, 170)
end

runBtn.Activated:Connect(function()
	sprintToggle = not sprintToggle
end)

---------------------------------------------------------------------------
-- ATTACKING
---------------------------------------------------------------------------
local combo, comboUntil, busyUntil = 0, 0, 0
local shake = 0 -- camera shake strength
local holding = false

local function monstersFolder()
	return workspace:FindFirstChild("Monsters")
end

local function nearestMonster(pos, range)
	local f = monstersFolder()
	if not f then
		return nil
	end
	local best, bestD
	for _, m in ipairs(f:GetChildren()) do
		local r = m:FindFirstChild("HumanoidRootPart")
		local h = m:FindFirstChildOfClass("Humanoid")
		if r and h and h.Health > 0 then
			local d = (r.Position - pos).Magnitude - math.max(r.Size.X, r.Size.Z) * 0.5
			if d < range and (not bestD or d < bestD) then
				best, bestD = r, d
			end
		end
	end
	return best
end

local function attack()
	if not data then
		return
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (root and hum and hum.Health > 0 and char:FindFirstChildOfClass("Tool")) then
		return
	end
	local w = Config.Weapons[data.weapon] or Config.Weapons[1]
	local kind = Config.Kinds[w.kind]
	local t = os.clock()
	if t < busyUntil then
		return
	end
	if t > comboUntil then
		combo = 0
	end
	combo = combo % #kind.moves + 1
	local move = kind.moves[combo]
	local dur = Config.MoveTime[move.anim] / kind.speed
	busyUntil = t + dur
	comboUntil = t + dur + 0.6

	-- turn to face the closest monster (makes hitting easy)
	local aim
	local target = nearestMonster(root.Position, kind.ranged and 70 or kind.range + 6)
	if target then
		local p = root.Position
		root.CFrame = CFrame.lookAt(p, Vector3.new(target.Position.X, p.Y, target.Position.Z))
	end
	if kind.ranged then
		local from = root.Position + Vector3.new(0, 1.5, 0)
		if target then
			aim = (target.Position - from).Unit
		elseif usingGamepad() or UserInputService.TouchEnabled then
			aim = camera.CFrame.LookVector
		else
			aim = (player:GetMouse().Hit.Position - from).Unit
		end
	elseif hum.FloorMaterial ~= Enum.Material.Air then
		-- a small step forward with each swing
		local look = root.CFrame.LookVector
		root.AssemblyLinearVelocity = root.AssemblyLinearVelocity + Vector3.new(look.X, 0, look.Z) * (move.anim == "slashDiag" and 24 or 18)
	end
	Remotes.Attack:FireServer(combo, aim)
	playSwing(char, move.anim, dur)
	playSound(combo == #kind.moves and "swingBig" or "swing", root, 0.5)
end

local function hookTool(tool)
	if not tool:IsA("Tool") or tool:GetAttribute("Hooked") then
		return
	end
	tool:SetAttribute("Hooked", true)
	tool.Activated:Connect(function()
		holding = true
		attack()
	end)
	tool.Deactivated:Connect(function()
		holding = false
	end)
	tool.Unequipped:Connect(function()
		holding = false
	end)
end

local function onCharacter(char)
	holding = false
	combo = 0
	stamina = 100
	tired = false
	sprintToggle = false
	char.ChildAdded:Connect(hookTool)
	for _, c in ipairs(char:GetChildren()) do
		hookTool(c)
	end
	local hum = char:WaitForChild("Humanoid", 10)
	if hum then
		local last = hum.Health
		hum.HealthChanged:Connect(function(h)
			if h < last - 0.5 then
				hurtFlash.BackgroundTransparency = 0.6
				TweenService:Create(hurtFlash, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
				-- the screen shakes, harder for bigger hits
				shake = math.max(shake, math.clamp((last - h) / math.max(1, hum.MaxHealth) * 4, 0.25, 1.2))
			end
			last = h
		end)
		hum.Died:Connect(function()
			playSound("knockout", nil, 0.7, 1)
		end)
		char.ChildAdded:Connect(function(c)
			if c:IsA("Tool") then
				playSound("equip", nil, 0.4)
			end
		end)
	end
end
player.CharacterAdded:Connect(onCharacter)
if player.Character then
	onCharacter(player.Character)
end

---------------------------------------------------------------------------
-- SPELL BAR: up to 3 spells, cast with Q, R, F (D-pad left/up/right on a
-- controller, or tap the buttons). The dark overlay shows the cooldown.
---------------------------------------------------------------------------
local spellBar = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -104), Size = UDim2.fromOffset(3 * 74 - 8, 66), BackgroundTransparency = 1 }, gui)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8) }, spellBar)
local spellSlots = {}
local spellReady = {} -- [spellId] = os.clock() when ready
for i = 1, Config.SpellSlots do
	local b = new("TextButton", { Size = UDim2.fromOffset(66, 66), BackgroundColor3 = C.panel, BackgroundTransparency = 0.15, Text = "", AutoButtonColor = true }, spellBar)
	round(b, 12)
	stroke(b)
	local orb = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1 }, b)
	round(orb, 15)
	local name = new("TextLabel", { Position = UDim2.new(0, 2, 1, -24), Size = UDim2.new(1, -4, 0, 20), BackgroundTransparency = 1, Font = BODY, TextScaled = true, TextColor3 = C.text, Text = "" }, b)
	local key = new("TextLabel", { Position = UDim2.fromOffset(4, 2), Size = UDim2.fromOffset(18, 18), BackgroundTransparency = 1, Font = DISPLAY, TextSize = 16, TextColor3 = C.gold, Text = Config.SpellKeys[i] }, b)
	local cool = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, ZIndex = 3 }, b)
	round(cool, 12)
	local _ = key
	spellSlots[i] = { button = b, orb = orb, name = name, cool = cool }
end

local function nearestTargetPoint(root, range)
	local m = nearestMonster(root.Position, range)
	if m then
		return m.Position
	end
	if usingGamepad() or (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) then
		return root.Position + camera.CFrame.LookVector * 40
	end
	return player:GetMouse().Hit.Position
end

local function castSlot(i)
	if not data then
		return
	end
	local id = data.slots and data.slots[i] or 0
	if id == 0 then
		toast("No spell on " .. Config.SpellKeys[i] .. ". Buy spells in the MAGIC shop!", Color3.fromRGB(200, 170, 255))
		return
	end
	local spell = Config.Spells[id]
	local t = os.clock()
	if t < (spellReady[id] or 0) then
		return
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (root and hum and hum.Health > 0) then
		return
	end
	-- face the closest monster, like attacks do
	local target = nearestMonster(root.Position, 60)
	if target then
		local p = root.Position
		root.CFrame = CFrame.lookAt(p, Vector3.new(target.Position.X, p.Y, target.Position.Z))
	end
	local aim = nearestTargetPoint(root, 90)
	spellReady[id] = t + spell.cooldown
	playSwing(char, "cast", 0.5)
	playSound("swingBig", root, 0.5)
	task.spawn(function()
		local ok, res = pcall(function()
			return Remotes.Cast:InvokeServer(i, aim)
		end)
		if not (ok and type(res) == "table" and res.ok) then
			spellReady[id] = 0
			if ok and type(res) == "table" and res.msg then
				toast(res.msg)
			end
			return
		end
		if res.move == "Wind Dash" then
			dashUntil = os.clock() + 0.22
		elseif res.move == "Super Jump" then
			local v = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(v.X, 115, v.Z)
		elseif res.move == "Speed Boost" then
			speedBoostUntil = os.clock() + 8
		end
	end)
end

for i, sl in ipairs(spellSlots) do
	sl.button.Activated:Connect(function()
		castSlot(i)
	end)
end

local function updateSpellBar()
	local t = os.clock()
	for i, sl in ipairs(spellSlots) do
		local id = data and data.slots and data.slots[i] or 0
		local spell = Config.Spells[id]
		if spell then
			sl.orb.BackgroundTransparency = 0
			sl.orb.BackgroundColor3 = spell.color
			sl.name.Text = spell.name
			local left = (spellReady[id] or 0) - t
			sl.cool.Size = UDim2.fromScale(1, math.clamp(left / spell.cooldown, 0, 1))
		else
			sl.orb.BackgroundTransparency = 1
			sl.name.Text = "empty"
			sl.cool.Size = UDim2.fromScale(1, 0)
		end
	end
end

local SPELL_KEYS = {
	[Enum.KeyCode.Q] = 1, [Enum.KeyCode.R] = 2, [Enum.KeyCode.F] = 3,
	[Enum.KeyCode.DPadLeft] = 1, [Enum.KeyCode.DPadUp] = 2, [Enum.KeyCode.DPadRight] = 3,
}

---------------------------------------------------------------------------
-- Keys and buttons
---------------------------------------------------------------------------
UserInputService.InputBegan:Connect(function(input, processed)
	if input.KeyCode == Enum.KeyCode.ButtonB or input.KeyCode == Enum.KeyCode.Escape then
		if shop.Visible then
			closeShop()
		end
		return
	end
	if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
		sprintHeld = true
		return
	end
	if processed then
		return
	end
	if SPELL_KEYS[input.KeyCode] and not shop.Visible then
		castSlot(SPELL_KEYS[input.KeyCode])
	elseif input.KeyCode == Enum.KeyCode.ButtonL3 then
		sprintToggle = not sprintToggle
	elseif (input.KeyCode == Enum.KeyCode.P or input.KeyCode == Enum.KeyCode.ButtonY) and data then
		Remotes.Peaceful:FireServer(not data.peaceful)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
		sprintHeld = false
	end
end)

---------------------------------------------------------------------------
-- MONSTER ANIMATION
-- Every monster joint is turned each frame from layers that add up:
-- walking/running (knees bend, arms pump), idle breathing and looking
-- around, an attack animation for its style, a flinch when hit, and a
-- fall-down when beaten. Values per joint: { pitch, yaw, roll, up, forward }
-- (angles in radians, moves in "body sizes").
---------------------------------------------------------------------------
local ATTACK_ANIMS = {
	smash = { -- club raised high, then brought down hard
		{ 0, {} },
		{ 0.3, { Body = { 0.18, 0.35, 0 }, ArmR = { 2.8, 0, -0.25 }, ForeR = { 1.3, 0, 0 }, ArmL = { 0.5, 0, 0.35 }, ForeL = { 0.6, 0, 0 }, LegR = { -0.25, 0, 0 }, Head = { 0.15, 0, 0 } } },
		{ 0.44, { Body = { -0.5, -0.3, 0, -0.05, -0.15 }, ArmR = { 0.45, 0, 0 }, ForeR = { 0.1, 0, 0 }, ArmL = { -0.45, 0, 0.25 }, ForeL = { 0.4, 0, 0 }, LegL = { 0.65, 0, 0 }, ShinL = { -0.35, 0, 0 }, LegR = { -0.35, 0, 0 }, Head = { -0.2, 0, 0 } } },
		{ 0.85, {} },
	},
	slash = { -- weapon swung back, then sliced across
		{ 0, {} },
		{ 0.28, { Body = { 0.05, 0.55, 0 }, ArmR = { 1.5, -1.3, 0 }, ForeR = { 0.6, 0, 0 }, ArmL = { 0.3, 0, 0.45 }, ForeL = { 0.5, 0, 0 }, Head = { 0, 0.25, 0 } } },
		{ 0.42, { Body = { -0.2, -0.65, 0, 0, -0.12 }, ArmR = { 1.4, 1.05, 0 }, ForeR = { 0.1, 0, 0 }, ArmL = { -0.3, 0, 0.3 }, LegL = { 0.5, 0, 0 }, ShinL = { -0.25, 0, 0 }, LegR = { -0.3, 0, 0 }, Head = { 0, -0.2, 0 } } },
		{ 0.75, {} },
	},
	claw = { -- rears back with both claws up, then swipes down
		{ 0, {} },
		{ 0.3, { Body = { 0.25, 0, 0 }, ArmL = { 2.6, 0, 0.45 }, ArmR = { 2.6, 0, -0.45 }, ForeL = { 1.0, 0, 0 }, ForeR = { 1.0, 0, 0 }, Head = { 0.3, 0, 0 } } },
		{ 0.44, { Body = { -0.55, 0, 0, -0.05, -0.3 }, ArmL = { 0.8, 0.3, 0.1 }, ArmR = { 0.8, -0.3, -0.1 }, ForeL = { 0.2, 0, 0 }, ForeR = { 0.2, 0, 0 }, LegL = { 0.55, 0, 0 }, ShinL = { -0.35, 0, 0 }, LegR = { -0.45, 0, 0 }, Head = { -0.3, 0, 0 } } },
		{ 0.75, {} },
	},
	slam = { -- both fists overhead, then crashing into the ground
		{ 0, {} },
		{ 0.32, { Body = { 0.3, 0, 0, 0.05, 0 }, ArmL = { 3.0, 0, 0.25 }, ArmR = { 3.0, 0, -0.25 }, ForeL = { 0.7, 0, 0 }, ForeR = { 0.7, 0, 0 }, Head = { 0.25, 0, 0 } } },
		{ 0.46, { Body = { -0.65, 0, 0, -0.15, -0.25 }, ArmL = { 0.35, 0, 0.2 }, ArmR = { 0.35, 0, -0.2 }, ForeL = { 0.1, 0, 0 }, ForeR = { 0.1, 0, 0 }, LegL = { 0.5, 0, 0 }, LegR = { 0.5, 0, 0 }, ShinL = { -0.9, 0, 0 }, ShinR = { -0.9, 0, 0 }, Head = { -0.35, 0, 0 } } },
		{ 0.9, {} },
	},
	bite = { -- head up and body back, then a lunge with jaws forward
		{ 0, {} },
		{ 0.3, { Head = { 0.55, 0, 0 }, Body = { 0.15, 0, 0, 0.1, 0.2 }, LegFL = { -0.35, 0, 0 }, LegFR = { -0.35, 0, 0 }, KneeFL = { 0.6, 0, 0 }, KneeFR = { 0.6, 0, 0 } } },
		{ 0.42, { Head = { -0.45, 0, 0, 0, -0.35 }, Body = { -0.12, 0, 0, -0.05, -0.5 }, LegFL = { 0.55, 0, 0 }, LegFR = { 0.55, 0, 0 }, LegBL = { -0.45, 0, 0 }, LegBR = { -0.45, 0, 0 }, Tail = { 0.4, 0, 0 } } },
		{ 0.75, {} },
	},
	sting = { -- pincers open and the tail strikes over the top
		{ 0, {} },
		{ 0.3, { Tail = { 0.55, 0, 0 }, ArmL = { 0, 0.6, 0 }, ArmR = { 0, -0.6, 0 }, Body = { 0.1, 0, 0, 0.05, 0.1 } } },
		{ 0.42, { Tail = { -1.1, 0, 0 }, ArmL = { 0, -0.45, 0 }, ArmR = { 0, 0.45, 0 }, Body = { -0.1, 0, 0, 0, -0.25 } } },
		{ 0.8, {} },
	},
}

local monsterRigs = {} -- [model] = { motors = { name = { motor, c0 } }, phase, s, ... }

local function rigOf(model)
	local rig = monsterRigs[model]
	if rig then
		return rig
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then
		return nil
	end
	rig = {
		motors = {}, phase = math.random() * 6, root = root, kind = model:GetAttribute("Kind") or "biped",
		style = model:GetAttribute("AttackStyle") or "smash", s = root.Size.Y / 2, spotted = model:GetAttribute("SpottedT"),
		hitT = -10, seed = math.random() * 10,
	}
	for _, m in ipairs(model:GetDescendants()) do
		if m:IsA("Motor6D") then
			rig.motors[m.Name] = { m, m.C0 }
		end
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		local last = hum.Health
		hum.HealthChanged:Connect(function(h)
			if h < last then
				rig.hitT = os.clock()
			end
			last = h
		end)
	end
	monsterRigs[model] = rig
	return rig
end

local function add(P, joint, rx, ry, rz, dy, dz)
	local v = P[joint]
	if not v then
		v = { 0, 0, 0, 0, 0 }
		P[joint] = v
	end
	v[1] = v[1] + (rx or 0)
	v[2] = v[2] + (ry or 0)
	v[3] = v[3] + (rz or 0)
	v[4] = v[4] + (dy or 0)
	v[5] = v[5] + (dz or 0)
end

-- blend the attack keyframes at time e (seconds since the attack began)
local function attackLayer(P, style, e)
	local keys = ATTACK_ANIMS[style]
	if not keys or e < 0 or e > keys[#keys][1] then
		return 0
	end
	for i = 1, #keys - 1 do
		local k0, k1 = keys[i], keys[i + 1]
		if e <= k1[1] then
			local f = ease((e - k0[1]) / math.max(1e-3, k1[1] - k0[1]))
			local names = {}
			for n in pairs(k0[2]) do
				names[n] = true
			end
			for n in pairs(k1[2]) do
				names[n] = true
			end
			for n in pairs(names) do
				local a, b = k0[2][n] or {}, k1[2][n] or {}
				local vals = {}
				for j = 1, 5 do
					local va, vb = a[j] or 0, b[j] or 0
					vals[j] = va + (vb - va) * f
				end
				add(P, n, vals[1], vals[2], vals[3], vals[4], vals[5])
			end
			break
		end
	end
	return 1
end

local function apply(rig, P)
	for name, j in pairs(rig.motors) do
		local motor, c0 = j[1], j[2]
		if motor.Parent then
			local v = P[name]
			if v then
				-- arm "roll" numbers mean "outward" (+) / "inward" (-) for both arms
				local roll = v[3]
				if name == "ArmL" or name == "ArmR" then
					roll = -roll
				end
				motor.C0 = c0 * CFrame.new(0, v[4] * rig.s, v[5] * rig.s) * CFrame.fromEulerAnglesYXZ(v[1], v[2], roll)
			else
				motor.C0 = c0
			end
		end
	end
end

local function alert(root)
	local g = new("BillboardGui", { Size = UDim2.fromOffset(50, 60), StudsOffsetWorldSpace = Vector3.new(0, root.Size.Y * 0.5 + 4, 0), AlwaysOnTop = true, LightInfluence = 0, Adornee = root }, root)
	local l = new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = DISPLAY, TextScaled = true, Text = "!", TextColor3 = Color3.fromRGB(255, 60, 50), TextStrokeTransparency = 0 }, g)
	TweenService:Create(g, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(70, 84) }):Play()
	task.delay(0.9, function()
		TweenService:Create(l, TweenInfo.new(0.3), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end)
	Debris:AddItem(g, 1.3)
end

local function animateMonsters(dt)
	local f = monstersFolder()
	if not f then
		return
	end
	local serverNow = workspace:GetServerTimeNow()
	local t = os.clock()
	local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	for _, model in ipairs(f:GetChildren()) do
		local rig = rigOf(model)
		if rig and not (myRoot and (myRoot.Position - rig.root.Position).Magnitude > 350) then
			local spottedT = model:GetAttribute("SpottedT")
			if spottedT and spottedT ~= rig.spotted then
				rig.spotted = spottedT
				if myRoot and (myRoot.Position - rig.root.Position).Magnitude < 120 and serverNow - spottedT < 1 then
					alert(rig.root)
					playSound(model:GetAttribute("Boss") and "roar" or "growl", rig.root, 0.7, 0.8 + math.random() * 0.4)
				end
			end
			local P = {}
			local v = rig.root.AssemblyLinearVelocity
			local speed = Vector3.new(v.X, 0, v.Z).Magnitude
			local moving = math.clamp(speed / 5, 0, 1)
			local run = math.clamp((speed - 7) / 9, 0, 1) -- 0 = walking, 1 = full run
			local idle = 1 - moving
			rig.phase = rig.phase + dt * (2.2 + speed * 0.55) / math.max(0.6, rig.s * 0.7)
			local ph = rig.phase
			local stride = (0.5 + 0.55 * run) * moving
			local atkT = model:GetAttribute("AttackT")
			local deadT = model:GetAttribute("DeadT")
			local hitW = math.max(0, 1 - (t - rig.hitT) / 0.3)

			if rig.kind == "blob" then
				local e = atkT and (serverNow - atkT) or 99
				local raise, lunge = 0, 0
				if e >= 0 and e < 0.4 then
					raise = ease(e / 0.4)
				elseif e >= 0.4 and e < 0.75 then
					raise = 1 - ease((e - 0.4) / 0.35)
					lunge = math.sin((e - 0.4) / 0.35 * math.pi)
				end
				local hop = math.abs(math.sin(ph * 0.8)) * (0.15 + 0.5 * moving)
				add(P, "Body", -lunge * 0.3 - run * 0.2 + hitW * 0.3, 0, math.sin(t * 2 + ph) * 0.08, hop + raise * 0.6, -lunge * 1.2)
			elseif rig.kind == "biped" then
				-- walking and running: legs swing, knees bend on the way back, arms pump
				local swing = math.sin(ph) * stride
				add(P, "LegL", swing)
				add(P, "LegR", -swing)
				add(P, "ShinL", -math.max(0, math.sin(ph + 1.7)) * (0.5 + 0.9 * run) * moving)
				add(P, "ShinR", -math.max(0, math.sin(ph + 1.7 + math.pi)) * (0.5 + 0.9 * run) * moving)
				add(P, "ArmL", -swing * (0.8 + 0.4 * run) + 0.25 * run, 0, 0.08 * moving)
				add(P, "ArmR", swing * (0.8 + 0.4 * run) + 0.25 * run, 0, -0.08 * moving)
				add(P, "ForeL", (0.2 + 0.9 * run) * moving)
				add(P, "ForeR", (0.2 + 0.9 * run) * moving)
				local bob = math.abs(math.sin(ph)) * (0.05 + 0.12 * run) * moving
				add(P, "Body", -0.32 * run, math.sin(ph) * 0.14 * stride, 0, bob, 0)
				add(P, "Head", 0.2 * run)
				-- idle: breathing, arms hanging loose, looking around
				local look = math.sin(t * 0.5 + rig.seed) * 0.5
				add(P, "Body", math.sin(t * 2 + rig.seed) * 0.03 * idle, 0, 0, math.sin(t * 2 + rig.seed) * 0.02 * idle)
				add(P, "Head", math.sin(t * 0.9 + rig.seed) * 0.08 * idle, look * idle)
				add(P, "ArmL", math.sin(t * 2 + rig.seed) * 0.05 * idle, 0, 0.12 * idle)
				add(P, "ArmR", -math.sin(t * 2 + rig.seed) * 0.05 * idle, 0, -0.12 * idle)
				add(P, "ForeL", 0.15 * idle)
				add(P, "ForeR", 0.15 * idle)
				-- flinch when hit
				add(P, "Body", 0.35 * hitW)
				add(P, "Head", 0.3 * hitW)
				add(P, "ArmL", -0.35 * hitW)
				add(P, "ArmR", -0.35 * hitW)
				-- roar when it spots you: rear back, head up, arms out wide
				local sinceSpot = spottedT and (serverNow - spottedT) or 99
				if sinceSpot >= 0 and sinceSpot < 0.9 then
					local w = math.sin(math.clamp(sinceSpot / 0.9, 0, 1) * math.pi)
					add(P, "Body", 0.35 * w)
					add(P, "Head", 0.55 * w)
					add(P, "ArmL", 0.9 * w, 0, 1.0 * w)
					add(P, "ArmR", 0.9 * w, 0, 1.0 * w)
					add(P, "ForeL", 0.6 * w)
					add(P, "ForeR", 0.6 * w)
				end
				if deadT then
					-- fall to the knees and slump forward
					local w = ease(math.clamp((serverNow - deadT) / 0.6, 0, 1))
					P = {}
					add(P, "LegL", 1.3 * w)
					add(P, "LegR", 1.2 * w)
					add(P, "ShinL", -2.0 * w)
					add(P, "ShinR", -1.9 * w)
					add(P, "Body", -0.9 * w, 0.2 * w, 0, -0.2 * w)
					add(P, "Head", -0.6 * w)
					add(P, "ArmL", 0.5 * w, 0, 0.3 * w)
					add(P, "ArmR", 0.5 * w, 0, -0.3 * w)
				elseif atkT then
					attackLayer(P, rig.style, serverNow - atkT)
				end
			else
				-- four legs: walk, or gallop when running; knees fold on the way back
				local flying = model:GetAttribute("Flying")
				local gallop = run > 0.5
				local function legPhase(name)
					if gallop then
						return ({ FL = 0, FR = 0.4, BL = math.pi + 0.2, BR = math.pi + 0.6, ML = 1.6, MR = 1.6 + math.pi })[name]
					end
					return ({ FL = 0, BR = 0, FR = math.pi, BL = math.pi, ML = math.pi, MR = 0 })[name]
				end
				for _, n in ipairs({ "FL", "FR", "BL", "BR", "ML", "MR" }) do
					local lp = ph + legPhase(n)
					local front = n == "FL" or n == "FR" or n == "ML" or n == "MR"
					add(P, "Leg" .. n, math.sin(lp) * stride)
					local fold = math.max(0, math.sin(lp + 1.7)) * (0.4 + 0.7 * run) * moving
					add(P, "Knee" .. n, front and -fold or fold)
				end
				add(P, "Body", math.sin(ph) * 0.08 * run + math.sin(t * 1.8 + rig.seed) * 0.02 * idle, 0, 0, math.abs(math.sin(ph)) * (0.05 + 0.15 * run) * moving)
				add(P, "Head", -0.1 * run + math.sin(t * 1.5 + rig.seed) * 0.05, math.sin(t * 0.6 + rig.seed) * 0.35 * idle)
				add(P, "Tail", 0.15 * run, math.sin(t * 2.5 + ph) * (0.25 + 0.2 * run))
				local flap = flying and math.sin(t * 6) * 0.75 or math.sin(t * 1.5) * 0.12
				add(P, "WingL", 0, 0, -flap)
				add(P, "WingR", 0, 0, flap)
				add(P, "Body", 0.2 * hitW)
				add(P, "Head", 0.35 * hitW)
				-- roar when it spots you: rear up, head high, jaws wide
				local sinceSpot = spottedT and (serverNow - spottedT) or 99
				if sinceSpot >= 0 and sinceSpot < 0.9 then
					local w = math.sin(sinceSpot / 0.9 * math.pi)
					add(P, "Body", 0.25 * w, 0, 0, 0.15 * w)
					add(P, "Head", 0.6 * w)
					add(P, "LegFL", -0.4 * w)
					add(P, "LegFR", -0.4 * w)
				end
				if deadT then
					local w = ease(math.clamp((serverNow - deadT) / 0.6, 0, 1))
					P = {}
					for _, n in ipairs({ "FL", "FR", "BL", "BR", "ML", "MR" }) do
						local side = (n == "FL" or n == "BL" or n == "ML") and 1 or -1
						add(P, "Leg" .. n, 0, 0, side * -1.1 * w)
					end
					add(P, "Body", 0, 0, 0.25 * w, -0.3 * w)
					add(P, "Head", -0.5 * w, 0.3 * w)
					add(P, "Tail", 0.3 * w)
					add(P, "WingL", 0, 0, 0.5 * w)
					add(P, "WingR", 0, 0, -0.5 * w)
				elseif atkT then
					local e = serverNow - atkT
					if attackLayer(P, rig.style, e) > 0 then
						local raise = e < 0.3 and ease(e / 0.3) or math.max(0, 1 - (e - 0.3) / 0.4)
						add(P, "WingL", 0, 0, -0.5 * raise)
						add(P, "WingR", 0, 0, 0.5 * raise)
					end
				end
			end
			apply(rig, P)
		end
	end
	-- forget models that are gone
	for model in pairs(monsterRigs) do
		if not model.Parent then
			monsterRigs[model] = nil
		end
	end
end

---------------------------------------------------------------------------
-- SHOPKEEPERS: counting coins, writing in a ledger, checking potions.
-- When you walk up they look at you, wave and say hello.
---------------------------------------------------------------------------
local keeperState = {} -- [model] = { near = false, waveUntil = 0 }

local function animateKeepers(dt)
	local map = workspace:FindFirstChild("Map")
	local camp = map and map:FindFirstChild("Camp")
	local keepers = camp and camp:FindFirstChild("Keepers")
	if not keepers then
		return
	end
	local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local t = os.clock()
	for _, model in ipairs(keepers:GetChildren()) do
		local rig = rigOf(model)
		if rig then
			local st = keeperState[model] or { near = false, waveUntil = 0, seed = math.random() * 10 }
			keeperState[model] = st
			local P = {}
			local style = model:GetAttribute("KeeperStyle") or "coins"
			local dist = myRoot and (myRoot.Position - rig.root.Position).Magnitude or 999
			local near = dist < 16
			if near and not st.near then
				st.waveUntil = t + 2.2
			end
			st.near = near
			local greet = model:FindFirstChild("Head") and model.Head:FindFirstChild("Greeting")
			if greet then
				greet.Enabled = near
			end
			-- breathing and a little sway
			add(P, "Body", math.sin(t * 1.8 + st.seed) * 0.03, math.sin(t * 0.6 + st.seed) * 0.05, 0, math.sin(t * 1.8 + st.seed) * 0.02)
			-- the left hand rests on the counter
			add(P, "ArmL", 0.75, 0.2, 0.05)
			add(P, "ForeL", 0.55)
			local busyArm = true
			if t < st.waveUntil then
				-- wave hello
				busyArm = false
				add(P, "ArmR", 2.7, 0, 0.35)
				add(P, "ForeR", 0.4 + math.sin(t * 9) * 0.45, 0, 0)
				add(P, "Head", 0.1)
			end
			if busyArm then
				if style == "coins" then
					-- pick a coin off the stack, move it to the pile, again and again
					local cyc = (t * 0.7 + st.seed) % 1
					local side = cyc < 0.5 and 0.35 or -0.35
					local lift = math.sin(cyc * math.pi * 2) * 0.15
					add(P, "ArmR", 0.95 + lift, side, 0)
					add(P, "ForeR", 0.55)
					add(P, "Head", -0.4, side * 0.4)
				elseif style == "tally" then
					-- writing in the ledger, flipping a page now and then
					add(P, "ArmR", 0.85 + math.sin(t * 11) * 0.04, -0.1 + math.sin(t * 7) * 0.08, 0)
					add(P, "ForeR", 0.7)
					add(P, "Head", -0.45, math.sin(t * 0.8) * 0.15)
					local flip = (t * 0.25 + st.seed) % 1
					if flip < 0.12 then
						add(P, "ArmL", 0.2, -0.6 * math.sin(flip / 0.12 * math.pi), 0)
					end
				else
					-- holding a potion up to the light, then putting it down
					local cyc = (t * 0.3 + st.seed) % 1
					local up = cyc < 0.45 and math.sin(cyc / 0.45 * math.pi) or 0
					add(P, "ArmR", 0.9 + up * 1.3, 0, 0)
					add(P, "ForeR", 0.6 + up * 0.6)
					add(P, "Head", -0.3 + up * 0.55, up * 0.1)
				end
			end
			-- look at you when you're close
			if near and myRoot then
				local rel = rig.root.CFrame:PointToObjectSpace(myRoot.Position)
				local yaw = math.clamp(math.atan2(-rel.X, -rel.Z), -0.9, 0.9)
				add(P, "Head", 0.25, yaw * 0.8)
				add(P, "Body", 0, yaw * 0.25)
			end
			apply(rig, P)
		end
	end
end

---------------------------------------------------------------------------
-- DISCOVERY: find the boss lairs yourself (no arrows!)
---------------------------------------------------------------------------
local discovered = {}

local function lairName(i)
	if i == 11 then
		return "THE ETERNAL VOLCANO", "Home of the Eternal Dragon"
	end
	local b = Config.Bosses[i]
	return string.upper(b.name) .. "'S LAIR", "Boss " .. i .. " of 10. Beat it for its bone!"
end

local function checkDiscovery(root)
	for i = 1, #Config.Bosses + 1 do
		if not discovered[i] then
			local pos = ReplicatedStorage:GetAttribute("Lair" .. i)
			if typeof(pos) == "Vector3" and (Vector3.new(pos.X, 0, pos.Z) - Vector3.new(root.Position.X, 0, root.Position.Z)).Magnitude < 70 then
				discovered[i] = true
				local big, small = lairName(i)
				banner("DISCOVERED", big .. "  -  " .. small, Color3.fromRGB(255, 200, 100))
			end
		end
	end
end

local function updateBossBar(root)
	local f = monstersFolder()
	local best, bestD
	if f and root then
		for _, m in ipairs(f:GetChildren()) do
			if m:GetAttribute("Boss") then
				local r = m:FindFirstChild("HumanoidRootPart")
				if r then
					local d = (r.Position - root.Position).Magnitude
					if d < 110 and (not bestD or d < bestD) then
						best, bestD = m, d
					end
				end
			end
		end
	end
	if best then
		local h = best:FindFirstChildOfClass("Humanoid")
		if h then
			bossBar.Visible = true
			bossName.Text = best:GetAttribute("DisplayName") or best.Name
			bossFill.Size = UDim2.fromScale(math.clamp(h.Health / math.max(1, h.MaxHealth), 0, 1), 1)
			bossHp.Text = commas(math.max(0, h.Health)) .. " / " .. commas(h.MaxHealth)
			return
		end
	end
	bossBar.Visible = false
end

---------------------------------------------------------------------------
-- WEATHER AND WILDLIFE (all drawn on this screen only)
-- Rain and thunderstorms, snow up in the mountains, fog in the swamp,
-- fireflies at night, butterflies and birds in the day.
---------------------------------------------------------------------------
local ambFolder = new("Folder", { Name = "Ambience" }, camera)
local weatherCC = new("ColorCorrectionEffect", { Name = "WeatherColor" }, camera)

local function nearestTheme(pos)
	local best, bestD = "plains", 450
	for i = 1, #Config.Bosses + 1 do
		local lp = ReplicatedStorage:GetAttribute("Lair" .. i)
		if typeof(lp) == "Vector3" then
			local d = (Vector3.new(lp.X, 0, lp.Z) - Vector3.new(pos.X, 0, pos.Z)).Magnitude
			if d < bestD then
				bestD = d
				best = (i == 11) and Config.Dragon.theme or Config.Bosses[i].theme
			end
		end
	end
	return best
end

-- rain and snow come from a big invisible sheet above your head
local sky = new("Part", { Name = "WeatherSheet", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(140, 1, 140) }, ambFolder)
local rain = new("ParticleEmitter", {
	Rate = 0, Lifetime = NumberRange.new(0.9, 1.1), Speed = NumberRange.new(85, 100), EmissionDirection = Enum.NormalId.Bottom,
	Size = NumberSequence.new(0.12), Transparency = NumberSequence.new(0.35), Color = ColorSequence.new(Color3.fromRGB(190, 210, 235)),
	Orientation = Enum.ParticleOrientation.VelocityParallel, LightInfluence = 0.6, SpreadAngle = Vector2.new(3, 3),
}, sky)
local snow = new("ParticleEmitter", {
	Rate = 0, Lifetime = NumberRange.new(5, 7), Speed = NumberRange.new(6, 10), EmissionDirection = Enum.NormalId.Bottom,
	Size = NumberSequence.new(0.35), Transparency = NumberSequence.new(0.1), Color = ColorSequence.new(Color3.new(1, 1, 1)),
	LightInfluence = 0.8, SpreadAngle = Vector2.new(25, 25), RotSpeed = NumberRange.new(-60, 60),
}, sky)

-- fireflies
local fireflies = {}
for i = 1, 24 do
	local f = new("Part", { Name = "Firefly", Shape = Enum.PartType.Ball, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		Material = Enum.Material.Neon, Color = Color3.fromRGB(220, 255, 120), Size = Vector3.new(0.3, 0.3, 0.3), Transparency = 1 }, ambFolder)
	if i % 4 == 0 then
		new("PointLight", { Color = Color3.fromRGB(200, 255, 120), Range = 6, Brightness = 0.8 }, f)
	end
	fireflies[i] = { part = f, home = nil, seed = math.random() * 100 }
end

-- butterflies: a body and two flapping wings
local BUTTERFLY_COLORS = { Color3.fromRGB(255, 170, 40), Color3.fromRGB(120, 180, 255), Color3.fromRGB(255, 120, 200), Color3.fromRGB(255, 255, 140) }
local butterflies = {}
for i = 1, 10 do
	local c = BUTTERFLY_COLORS[(i % #BUTTERFLY_COLORS) + 1]
	local wingL = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Size = Vector3.new(0.5, 0.05, 0.45), Color = c, Transparency = 1 }, ambFolder)
	local wingR = wingL:Clone()
	wingR.Parent = ambFolder
	butterflies[i] = { l = wingL, r = wingR, home = nil, seed = math.random() * 100 }
end

-- birds circling high up
local birds = {}
for i = 1, 6 do
	local body = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Size = Vector3.new(0.6, 0.5, 1.6), Color = Color3.fromRGB(40, 40, 45), Transparency = 1 }, ambFolder)
	local wl = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Size = Vector3.new(2.2, 0.1, 0.9), Color = Color3.fromRGB(40, 40, 45), Transparency = 1 }, ambFolder)
	local wr = wl:Clone()
	wr.Parent = ambFolder
	birds[i] = { body = body, l = wl, r = wr, radius = 25 + i * 9, speed = 0.15 + math.random() * 0.15, phase = math.random() * 6, height = 45 + i * 4 }
end

local groundRay = RaycastParams.new()
groundRay.FilterType = Enum.RaycastFilterType.Include
groundRay.FilterDescendantsInstances = { workspace.Terrain }

local flash = 0
local nextFlash = 0
local weatherBlend = 0 -- 0 clear .. 1 storm
local fogExtra = 0

local function stepAmbience(dt)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local camPos = camera.CFrame.Position
	local center = root and root.Position or camPos
	local t = os.clock()
	local night = ReplicatedStorage:GetAttribute("Night") == true
	local weather = ReplicatedStorage:GetAttribute("Weather") or "clear"
	local theme = nearestTheme(center)
	local high = center.Y > 95
	local snowy = theme == "snow" or high
	local dry = theme == "desert" or theme == "volcano"

	-- weather: rain (or snow where it's cold), darker sky, lightning in storms
	local target = (weather == "storm" and 1) or (weather == "rain" and 0.55) or 0
	weatherBlend = weatherBlend + (target - weatherBlend) * math.min(1, dt * 0.5)
	sky.CFrame = CFrame.new(camPos + Vector3.new(0, 45, 0))
	local wet = weatherBlend > 0.05 and not dry
	rain.Rate = (wet and not snowy) and (700 * weatherBlend + 150) or 0
	snow.Rate = (snowy and not dry) and (60 + 300 * weatherBlend) or 0
	if weather == "storm" and t > nextFlash then
		nextFlash = t + 4 + math.random() * 8
		flash = 1
		task.delay(0.8 + math.random() * 1.5, function()
			playSound("thunder", nil, 0.9, 0.8 + math.random() * 0.3)
		end)
	end
	flash = math.max(0, flash - dt * 4)
	weatherCC.Brightness = -0.08 * weatherBlend + 0.5 * flash
	weatherCC.Saturation = -0.25 * weatherBlend
	weatherCC.Contrast = 0.05 * weatherBlend
	weatherCC.TintColor = Color3.fromRGB(255, 255, 255):Lerp(Color3.fromRGB(200, 210, 225), weatherBlend)

	-- fog: thick in the swamp, thicker in bad weather
	local atmo = game:GetService("Lighting"):FindFirstChild("BoneHuntersAtmosphere")
	if atmo then
		local wantFog = (theme == "swamp" and 0.22 or 0) + 0.12 * weatherBlend
		fogExtra = fogExtra + (wantFog - fogExtra) * math.min(1, dt * 0.6)
		atmo.Density = (night and 0.33 or 0.28) + fogExtra
	end

	-- fireflies at night in green places
	local fireflyOn = night and not snowy and not dry and weatherBlend < 0.5
	for _, f in ipairs(fireflies) do
		if fireflyOn then
			if not f.home or (f.home - center).Magnitude > 60 then
				f.home = center + Vector3.new(math.random(-40, 40), 0, math.random(-40, 40))
				local hit = workspace:Raycast(f.home + Vector3.new(0, 80, 0), Vector3.new(0, -200, 0), groundRay)
				f.home = hit and hit.Position or f.home
			end
			local k = t * 0.6 + f.seed
			f.part.Position = f.home + Vector3.new(math.sin(k) * 3, 2 + math.sin(k * 1.7) * 1.5, math.cos(k * 0.8) * 3)
			f.part.Transparency = 0.1 + (math.sin(t * 3 + f.seed) + 1) * 0.4
		else
			f.part.Transparency = 1
			f.home = nil
		end
	end

	-- butterflies in the day on grassy land
	local bfOn = not night and weatherBlend < 0.3 and (theme == "plains" or theme == "forest") and not high
	for _, b in ipairs(butterflies) do
		if bfOn then
			if not b.home or (b.home - center).Magnitude > 50 then
				b.home = center + Vector3.new(math.random(-30, 30), 0, math.random(-30, 30))
				local hit = workspace:Raycast(b.home + Vector3.new(0, 80, 0), Vector3.new(0, -200, 0), groundRay)
				b.home = hit and hit.Position or b.home
			end
			local k = t * 0.5 + b.seed
			local pos = b.home + Vector3.new(math.sin(k) * 4, 2.5 + math.sin(k * 2.3) * 1, math.cos(k * 1.3) * 4)
			local look = CFrame.lookAt(pos, pos + Vector3.new(math.cos(k), 0, -math.sin(k * 1.3)))
			local flap = math.sin(t * 18 + b.seed) * 0.9
			b.l.CFrame = look * CFrame.Angles(0, 0, flap) * CFrame.new(-0.25, 0, 0)
			b.r.CFrame = look * CFrame.Angles(0, 0, -flap) * CFrame.new(0.25, 0, 0)
			b.l.Transparency = 0
			b.r.Transparency = 0
		else
			b.l.Transparency = 1
			b.r.Transparency = 1
			b.home = nil
		end
	end

	-- birds circling overhead in the day
	local birdsOn = not night and weatherBlend < 0.6
	for _, b in ipairs(birds) do
		if birdsOn then
			local a = t * b.speed + b.phase
			local pos = center + Vector3.new(math.cos(a) * b.radius, b.height, math.sin(a) * b.radius)
			local ahead = center + Vector3.new(math.cos(a + 0.1) * b.radius, b.height, math.sin(a + 0.1) * b.radius)
			local cf = CFrame.lookAt(pos, ahead)
			local flap = math.sin(t * 7 + b.phase) * 0.5
			b.body.CFrame = cf
			b.l.CFrame = cf * CFrame.new(-0.3, 0, 0) * CFrame.Angles(0, 0, flap) * CFrame.new(-1.1, 0, 0)
			b.r.CFrame = cf * CFrame.new(0.3, 0, 0) * CFrame.Angles(0, 0, -flap) * CFrame.new(1.1, 0, 0)
			b.body.Transparency, b.l.Transparency, b.r.Transparency = 0, 0, 0
		else
			b.body.Transparency, b.l.Transparency, b.r.Transparency = 1, 1, 1
		end
	end

	-- background sounds
	loopSound("rain", wet and not snowy and 0.5 * weatherBlend + 0.1 or 0)
	loopSound("wind", (high or snowy) and 0.4 or 0.05)
	loopSound("crickets", (night and not snowy and not dry) and 0.3 or 0)
	loopSound("birds", (not night and weatherBlend < 0.4 and not snowy) and 0.25 or 0)
	loopSound("music", 0.18)

	-- camera shake when you get hit
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		if shake > 0.01 then
			hum.CameraOffset = Vector3.new((math.random() - 0.5) * shake, (math.random() - 0.5) * shake, 0)
			shake = shake * math.max(0, 1 - dt * 9)
		elseif hum.CameraOffset.Magnitude > 0 then
			hum.CameraOffset = Vector3.new()
			shake = 0
		end
	end
end

---------------------------------------------------------------------------
-- HIGH-DETAIL MESHES
-- Roblox's basic shapes have a fixed number of polygons, so this screen
-- builds its own detailed 3D shapes out of triangles (EditableMesh):
-- lumpy leaf clumps, craggy rocks and bumpy bark. They replace the plain
-- shapes near you and switch back farther away to keep the game smooth.
-- If Roblox doesn't allow it (Game Settings > Security > "Allow Mesh /
-- Image APIs" off), everything just keeps the plain shapes.
---------------------------------------------------------------------------
local AssetService = game:GetService("AssetService")
local hiPoly = { ok = false, templates = {} }

-- a ball made of triangles (an icosphere), split `sub` times for more detail
local function icosphere(sub)
	local t = (1 + math.sqrt(5)) / 2
	local verts = {}
	for _, v in ipairs({ { -1, t, 0 }, { 1, t, 0 }, { -1, -t, 0 }, { 1, -t, 0 }, { 0, -1, t }, { 0, 1, t }, { 0, -1, -t }, { 0, 1, -t }, { t, 0, -1 }, { t, 0, 1 }, { -t, 0, -1 }, { -t, 0, 1 } }) do
		table.insert(verts, Vector3.new(v[1], v[2], v[3]).Unit)
	end
	local faces = {
		{ 1, 12, 6 }, { 1, 6, 2 }, { 1, 2, 8 }, { 1, 8, 11 }, { 1, 11, 12 }, { 2, 6, 10 }, { 6, 12, 5 }, { 12, 11, 3 }, { 11, 8, 7 }, { 8, 2, 9 },
		{ 4, 10, 5 }, { 4, 5, 3 }, { 4, 3, 7 }, { 4, 7, 9 }, { 4, 9, 10 }, { 5, 10, 6 }, { 3, 5, 12 }, { 7, 3, 11 }, { 9, 7, 8 }, { 10, 9, 2 },
	}
	for _ = 1, sub do
		local cache = {}
		local function mid(a, b)
			local key = a < b and (a .. "_" .. b) or (b .. "_" .. a)
			if not cache[key] then
				table.insert(verts, ((verts[a] + verts[b]) / 2).Unit)
				cache[key] = #verts
			end
			return cache[key]
		end
		local nf = {}
		for _, f in ipairs(faces) do
			local a, b, c = f[1], f[2], f[3]
			local ab, bc, ca = mid(a, b), mid(b, c), mid(c, a)
			table.insert(nf, { a, ab, ca })
			table.insert(nf, { b, bc, ab })
			table.insert(nf, { c, ca, bc })
			table.insert(nf, { ab, bc, ca })
		end
		faces = nf
	end
	return verts, faces
end

-- a log/branch made of rings of points along the X axis (like Roblox cylinders)
local function tube(rings, around)
	local verts, faces = {}, {}
	for r = 0, rings do
		local x = -0.5 + r / rings
		for a = 0, around - 1 do
			local ang = a / around * math.pi * 2
			table.insert(verts, Vector3.new(x, math.cos(ang) * 0.5, math.sin(ang) * 0.5))
		end
	end
	local function idx(r, a)
		return r * around + (a % around) + 1
	end
	for r = 0, rings - 1 do
		for a = 0, around - 1 do
			table.insert(faces, { idx(r, a), idx(r + 1, a), idx(r + 1, a + 1) })
			table.insert(faces, { idx(r, a), idx(r + 1, a + 1), idx(r, a + 1) })
		end
	end
	-- end caps
	for _, r in ipairs({ 0, rings }) do
		table.insert(verts, Vector3.new(-0.5 + r / rings, 0, 0))
		local c = #verts
		for a = 0, around - 1 do
			table.insert(faces, { c, idx(r, a + 1), idx(r, a) })
		end
	end
	return verts, faces
end

-- turn points and triangles into a MeshPart (both windings, so it shows
-- from outside whichever way Roblox expects; normals are smoothed)
local function buildMesh(verts, faces)
	local normals = {}
	for i = 1, #verts do
		normals[i] = Vector3.new()
	end
	for _, f in ipairs(faces) do
		local a, b, c = verts[f[1]], verts[f[2]], verts[f[3]]
		local n = (b - a):Cross(c - a)
		for _, i in ipairs(f) do
			normals[i] = normals[i] + n
		end
	end
	local center = Vector3.new()
	for _, v in ipairs(verts) do
		center = center + v
	end
	center = center / #verts
	local em = AssetService:CreateEditableMesh()
	local vid, nid = {}, {}
	for i, v in ipairs(verts) do
		local n = normals[i]
		if n.Magnitude < 1e-6 then
			n = (v - center).Magnitude > 1e-6 and (v - center).Unit or Vector3.new(0, 1, 0)
		else
			n = n.Unit
		end
		-- point the normal outward
		if n:Dot(v - center) < 0 then
			n = -n
		end
		vid[i] = em:AddVertex(v)
		nid[i] = em:AddNormal(n)
	end
	for _, f in ipairs(faces) do
		local f1 = em:AddTriangle(vid[f[1]], vid[f[2]], vid[f[3]])
		em:SetFaceNormals(f1, { nid[f[1]], nid[f[2]], nid[f[3]] })
		local f2 = em:AddTriangle(vid[f[1]], vid[f[3]], vid[f[2]])
		em:SetFaceNormals(f2, { nid[f[1]], nid[f[3]], nid[f[2]] })
	end
	local mp = AssetService:CreateMeshPartAsync(Content.fromObject(em))
	mp.Anchored = true
	mp.CanCollide = false
	mp.CanQuery = false
	mp.CanTouch = false
	return mp
end

local function makeTemplates()
	-- leaf clumps: soft lumpy blobs (3 different ones)
	for k = 1, 3 do
		local verts, faces = icosphere(2)
		for i, v in ipairs(verts) do
			local r = 1 + math.noise(v.X * 2.2 + k * 9, v.Y * 2.2, v.Z * 2.2) * 0.45 + math.noise(v.X * 5 + k, v.Y * 5, v.Z * 5 + k) * 0.18
			verts[i] = v * r * 0.5
		end
		hiPoly.templates["leaves" .. k] = buildMesh(verts, faces)
	end
	-- rocks: craggy, with sharp ridges (2 different ones)
	for k = 1, 2 do
		local verts, faces = icosphere(3)
		for i, v in ipairs(verts) do
			local r = 1 + math.noise(v.X * 1.6 + k * 4, v.Y * 1.6, v.Z * 1.6) * 0.5 - math.abs(math.noise(v.X * 4.5, v.Y * 4.5 + k, v.Z * 4.5)) * 0.35
			verts[i] = v * r * 0.5
		end
		hiPoly.templates["rock" .. k] = buildMesh(verts, faces)
	end
	-- creature bodies: smooth and muscled, shaggy fur, or bumpy scales
	do
		local verts, faces = icosphere(3)
		local smoothV, furV, scaleV = {}, {}, {}
		for i, v in ipairs(verts) do
			smoothV[i] = v * (1 + math.noise(v.X * 2.5, v.Y * 2.5, v.Z * 2.5 + 3) * 0.06) * 0.5
			local tuft = math.max(0, math.noise(v.X * 9, v.Y * 9, v.Z * 9)) * 0.32 + math.noise(v.X * 3, v.Y * 3, v.Z * 3) * 0.05
			furV[i] = v * (1 + tuft) * 0.5
			local bump = math.abs(math.sin(v.X * 17) * math.sin(v.Y * 17) * math.sin(v.Z * 17)) ^ 0.5 * 0.06
			scaleV[i] = v * (1 + bump + math.noise(v.X * 4, v.Y * 4, v.Z * 4) * 0.03) * 0.5
		end
		hiPoly.templates.creature_smooth = buildMesh(smoothV, faces)
		hiPoly.templates.creature_fur = buildMesh(furV, faces)
		hiPoly.templates.creature_scales = buildMesh(scaleV, faces)
	end
	-- bark: a bumpy, slightly twisting log
	do
		local verts, faces = tube(8, 16)
		for i, v in ipairs(verts) do
			if math.abs(v.Y) + math.abs(v.Z) > 0.01 then
				local ang = math.atan2(v.Z, v.Y)
				local bump = 1 + math.noise(v.X * 6, math.cos(ang) * 1.5, math.sin(ang) * 1.5) * 0.25 + math.sin(ang * 7 + v.X * 4) * 0.04
				verts[i] = Vector3.new(v.X, v.Y * bump, v.Z * bump)
			end
		end
		hiPoly.templates.bark = buildMesh(verts, faces)
	end
end

task.spawn(function()
	local ok, err = pcall(makeTemplates)
	if ok then
		hiPoly.ok = true
	else
		warn("[Bone Hunters] High-detail meshes are off, using plain shapes: " .. tostring(err))
		task.wait(8)
		toast("Detailed meshes are off: " .. string.sub(tostring(err), 1, 140), Color3.fromRGB(255, 190, 150))
		toast("Tip for the game owner: turn on Game Settings > Security > Allow Mesh / Image APIs for more detailed trees and rocks.", Color3.fromRGB(200, 200, 220))
	end
end)

-- which template replaces a part (nil = leave it alone)
local function templateFor(part)
	local n = part.Name
	if n == "Leaves" and part.Shape == Enum.PartType.Block then
		return "leaves" .. (math.floor(part.Position.X * 7 + part.Position.Z * 3) % 3 + 1)
	elseif n == "Rock" then
		return "rock" .. (math.floor(part.Position.X + part.Position.Z) % 2 + 1)
	elseif (n == "Trunk" or n == "Branch" or n == "Roots" or n == "Twig" or n == "FallenLog") and part.Shape == Enum.PartType.Cylinder then
		return "bark"
	end
	return nil
end

local hiFolder = new("Folder", { Name = "HighDetail" }, workspace)
local hiTargets = {} -- [part] = template name
local hiActive = {} -- [part] = mesh copy
local hiWasTransparent = {} -- [part] = its transparency before we hid it
local function watchNature(nat)
	for _, d in ipairs(nat:GetDescendants()) do
		if d:IsA("BasePart") then
			hiTargets[d] = templateFor(d)
		end
	end
	nat.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") then
			hiTargets[d] = templateFor(d)
		end
	end)
end
task.spawn(function()
	local map = workspace:WaitForChild("Map", 120)
	local nat = map and map:WaitForChild("Nature", 120)
	if nat then
		watchNature(nat)
	end
end)

local HI_NEAR, HI_FAR = 150, 190

-- monsters: their rounded body parts get high-detail versions welded on
local CREATURE_NEAR, CREATURE_FAR = 200, 250
local creatureDone = {} -- [model] = { {part, copy, wasTransparency}, ... }
local function dressCreature(model)
	local skin = model:GetAttribute("Skin") or "smooth"
	local tpl = hiPoly.templates["creature_" .. skin] or hiPoly.templates.creature_smooth
	if not tpl then
		return
	end
	local list = {}
	for _, part in ipairs(model:GetDescendants()) do
		local mesh = part:IsA("BasePart") and part:FindFirstChildOfClass("SpecialMesh")
		if mesh and mesh.MeshType == Enum.MeshType.Sphere then
			local copy = tpl:Clone()
			copy.Anchored = false
			copy.Massless = true
			copy.Size = part.Size * mesh.Scale
			copy.CFrame = part.CFrame
			copy.Color = part.Color
			copy.Material = part.Material
			copy.Transparency = part.Transparency
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = part
			weld.Part1 = copy
			weld.Parent = copy
			copy.Parent = part
			table.insert(list, { part, copy, part.Transparency })
			part.Transparency = 1 -- only on this screen
		end
	end
	creatureDone[model] = list
end
local function undressCreature(model)
	local list = creatureDone[model]
	if list then
		for _, e in ipairs(list) do
			if e[2].Parent then
				e[2]:Destroy()
			end
			if e[1].Parent and not model:GetAttribute("DeadT") then
				e[1].Transparency = e[3]
			end
		end
	end
	creatureDone[model] = nil
end
task.spawn(function()
	while true do
		task.wait(0.4)
		if hiPoly.ok then
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			local center = root and root.Position or camera.CFrame.Position
			-- creatures
			local mf = workspace:FindFirstChild("Monsters")
			if mf then
				for _, model in ipairs(mf:GetChildren()) do
					local r = model:FindFirstChild("HumanoidRootPart")
					if r then
						local d = (r.Position - center).Magnitude
						if model:GetAttribute("DeadT") then
							-- let the server's fade-away show
							if creatureDone[model] then
								undressCreature(model)
								creatureDone[model] = false
							end
						elseif creatureDone[model] == nil and d < CREATURE_NEAR then
							dressCreature(model)
						elseif creatureDone[model] and d > CREATURE_FAR then
							undressCreature(model)
						end
					end
				end
			end
			for model in pairs(creatureDone) do
				if not model.Parent then
					creatureDone[model] = nil
				end
			end
			local made = 0
			for part, tname in pairs(hiTargets) do
				if not part.Parent then
					hiTargets[part] = nil
					local m = hiActive[part]
					if m then
						m:Destroy()
						hiActive[part] = nil
					end
				elseif tname then
					local d = (part.Position - center).Magnitude
					local m = hiActive[part]
					if not m and d < HI_NEAR and made < 120 then
						local tpl = hiPoly.templates[tname]
						if tpl then
							m = tpl:Clone()
							m.Size = part.Size
							m.CFrame = part.CFrame
							m.Color = part.Color
							m.Material = part.Material
							m.CastShadow = part.CastShadow
							m.Parent = hiFolder
							hiWasTransparent[part] = part.Transparency
							m.Transparency = part.Transparency
							part.Transparency = 1 -- only on this screen
							hiActive[part] = m
							made = made + 1
						end
					elseif m and d > HI_FAR then
						m:Destroy()
						hiActive[part] = nil
						part.Transparency = hiWasTransparent[part] or 0
						hiWasTransparent[part] = nil
					elseif m then
						-- follow the part if it moved (shaking leaves)
						if m.CFrame ~= part.CFrame then
							m.CFrame = part.CFrame
						end
					end
				end
			end
		end
	end
end)

---------------------------------------------------------------------------
-- Every frame
---------------------------------------------------------------------------
local slow = 0
RunService.RenderStepped:Connect(function(dt)
	stepSprint(dt)
	stepPoses(dt)
	animateMonsters(dt)
	animateKeepers(dt)
	stepAmbience(dt)
	if holding and os.clock() >= busyUntil then
		attack()
	end
	slow = slow + dt
	if slow < 0.2 then
		return
	end
	slow = 0
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		local frac = math.clamp(hum.Health / math.max(1, hum.MaxHealth), 0, 1)
		hpFill.Size = UDim2.fromScale(frac, 1)
		hpFill.BackgroundColor3 = frac > 0.5 and Color3.fromRGB(80, 210, 100) or (frac > 0.25 and Color3.fromRGB(240, 190, 60) or Color3.fromRGB(230, 70, 60))
		hpText.Text = commas(math.max(0, hum.Health)) .. " / " .. commas(hum.MaxHealth)
	end
	if root then
		local d = Vector3.new(root.Position.X, 0, root.Position.Z).Magnitude
		if d < Config.CampRadius then
			zoneLabel.Text = "Safe in camp"
			zoneLabel.TextColor3 = Color3.fromRGB(140, 230, 150)
		elseif d < Config.SafeRadius then
			zoneLabel.Text = "Safe lands"
			zoneLabel.TextColor3 = Color3.fromRGB(170, 230, 160)
		else
			zoneLabel.Text = "Danger level " .. Config.levelAt(root.Position)
			zoneLabel.TextColor3 = Color3.fromRGB(255, 150, 130)
		end
		if loadingDone then
			checkDiscovery(root)
		end
	end
	local clock = ReplicatedStorage:GetAttribute("Clock") or 12
	local h = math.floor(clock)
	local ampm = h >= 12 and "PM" or "AM"
	local h12 = h % 12
	if h12 == 0 then
		h12 = 12
	end
	updateSpellBar()
	timeLabel.Text = (ReplicatedStorage:GetAttribute("Night") and "Night  " or "Day  ") .. h12 .. ":" .. string.format("%02d", math.floor((clock - h) * 60)) .. " " .. ampm
	updateBossBar(root)
	if shop.Visible and root then
		-- close the shop if you walk away from camp
		if Vector3.new(root.Position.X, 0, root.Position.Z).Magnitude > Config.CampRadius then
			closeShop()
		end
	end
	updateAltar()
end)
