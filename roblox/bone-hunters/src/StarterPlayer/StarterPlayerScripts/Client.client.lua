-- Bone Hunters: everything on the player's screen.
-- Loading screen, HUD, shop windows, attack combos with smooth swings,
-- monster animations, damage numbers, boss health bar and the guide marker.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local data = nil -- latest snapshot from the server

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
-- Loading screen
---------------------------------------------------------------------------
local loading = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(20, 16, 44), ZIndex = 50 }, gui)
new("TextLabel", { Size = UDim2.new(1, 0, 0, 90), Position = UDim2.new(0, 0, 0.36, 0), BackgroundTransparency = 1, Text = Config.GameName, Font = DISPLAY,
	TextColor3 = C.gold, TextScaled = true, ZIndex = 51 }, loading)
local loadText = new("TextLabel", { Size = UDim2.new(1, 0, 0, 34), Position = UDim2.new(0, 0, 0.36, 100), BackgroundTransparency = 1, Text = "Getting ready...", Font = BODY,
	TextColor3 = C.dim, TextScaled = true, ZIndex = 51 }, loading)

task.spawn(function()
	while true do
		loadText.Text = ReplicatedStorage:GetAttribute("LoadStatus") or "Getting ready..."
		if ReplicatedStorage:GetAttribute("Ready") and player.Character and data then
			TweenService:Create(loading, TweenInfo.new(0.8), { BackgroundTransparency = 1 }):Play()
			for _, d in ipairs(loading:GetChildren()) do
				if d:IsA("TextLabel") then
					TweenService:Create(d, TweenInfo.new(0.8), { TextTransparency = 1 }):Play()
				end
			end
			task.wait(0.9)
			loading.Visible = false
			break
		end
		task.wait(0.2)
	end
end)

---------------------------------------------------------------------------
-- HUD
---------------------------------------------------------------------------
local stats = new("Frame", { Size = UDim2.fromOffset(210, 116), Position = UDim2.fromOffset(12, 60), BackgroundColor3 = C.panel, BackgroundTransparency = 0.15 }, gui)
round(stats, 12)
stroke(stats)
new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingTop = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, stats)
new("UIListLayout", { Padding = UDim.new(0, 2) }, stats)
local function statLine(color)
	return new("TextLabel", { Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Font = DISPLAY, TextSize = 21, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Left, Text = "" }, stats)
end
local goldLabel = statLine(C.gold)
local boneLabel = statLine(Color3.fromRGB(240, 230, 210))
local zoneLabel = statLine(Color3.fromRGB(255, 150, 130))
local timeLabel = statLine(Color3.fromRGB(180, 200, 255))

-- health bar
local hpBack = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -62), Size = UDim2.fromOffset(320, 26), BackgroundColor3 = Color3.fromRGB(40, 20, 30) }, gui)
round(hpBack, 13)
stroke(hpBack, Color3.fromRGB(20, 10, 20), 2)
local hpFill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(80, 210, 100) }, hpBack)
round(hpFill, 13)
local hpText = new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = DISPLAY, TextSize = 18, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.4, Text = "" }, hpBack)

local hint = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -30), Size = UDim2.fromOffset(600, 24), BackgroundTransparency = 1, Font = BODY, TextSize = 16,
	TextColor3 = C.text, TextStrokeTransparency = 0.5, Text = "" }, gui)

local peaceBtn = new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 60), Size = UDim2.fromOffset(170, 40), BackgroundColor3 = C.panel2, Font = DISPLAY, TextSize = 18,
	TextColor3 = C.text, Text = "Peaceful: OFF" }, gui)
round(peaceBtn, 10)
stroke(peaceBtn)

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

---------------------------------------------------------------------------
-- Input type hints
---------------------------------------------------------------------------
local function usingGamepad()
	local last = UserInputService:GetLastInputType()
	return last == Enum.UserInputType.Gamepad1 or last == Enum.UserInputType.Gamepad2
end

local function updateHint()
	if usingGamepad() then
		hint.Text = "RT: attack (hold for combos)   X: open shop   Y: Peaceful"
	elseif UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		hint.Text = "Tap to attack   Walk up to a shop and tap the button"
	else
		hint.Text = "Click to attack (hold for combos)   E: open shop   P: Peaceful"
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
	local altar = map and map:FindFirstChild("Camp") and map.Camp:FindFirstChild("BoneAltar")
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
	else
		shopTitle.Text = "MORPHS"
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

local function openShop(kind)
	shopKind = kind
	shopMsg.Text = kind == "morphs" and "Morphs are bought with Robux and are yours forever." or "Beat monsters to earn gold."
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
end)

-- floating numbers ("23", "+15 gold")
local popFolder = new("Folder", { Name = "Popups" }, workspace)
Remotes.Popup.OnClientEvent:Connect(function(pos, text, color)
	if typeof(pos) ~= "Vector3" then
		return
	end
	local anchor = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.new(pos) }, popFolder)
	local bb = new("BillboardGui", { Size = UDim2.fromOffset(160, 40), AlwaysOnTop = true, LightInfluence = 0, Adornee = anchor, StudsOffset = Vector3.new(math.random(-10, 10) / 10, 0, 0) }, anchor)
	local label = new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = DISPLAY, TextScaled = true, TextColor3 = color or Color3.new(1, 1, 1),
		TextStrokeTransparency = 0.2, Text = tostring(text) }, bb)
	TweenService:Create(bb, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffset = bb.StudsOffset + Vector3.new(0, 3, 0) }):Play()
	TweenService:Create(label, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(1, function()
		anchor:Destroy()
	end)
end)

---------------------------------------------------------------------------
-- SWING ANIMATIONS (smooth arm and body movement on top of Roblox's own)
-- Keyframes: { time 0-1, arm pitch, arm yaw, arm roll, body twist } in degrees
---------------------------------------------------------------------------
local ANIMS = {
	slashL = { { 0, 0, 0, 0, 0 }, { 0.28, 20, -75, 0, -28 }, { 0.62, -5, 85, 0, 32 }, { 1, 0, 0, 0, 0 } },
	slashR = { { 0, 0, 0, 0, 0 }, { 0.28, 25, 75, 0, 28 }, { 0.62, -8, -85, 0, -32 }, { 1, 0, 0, 0, 0 } },
	chop = { { 0, 0, 0, 0, 0 }, { 0.35, 90, 10, 0, -12 }, { 0.62, -55, 0, 0, 12 }, { 1, 0, 0, 0, 0 } },
	stab = { { 0, 0, 0, 0, 0 }, { 0.3, 18, -30, 0, -22 }, { 0.55, -12, 6, 0, 28 }, { 1, 0, 0, 0, 0 } },
	spin = { { 0, 0, 0, 0, 0 }, { 0.18, 0, -85, 0, 0 }, { 0.82, 0, -85, 0, 360 }, { 1, 0, 0, 0, 360 } },
	slam = { { 0, 0, 0, 0, 0 }, { 0.38, 125, 0, 0, -8 }, { 0.6, -60, 0, 0, 8 }, { 1, 0, 0, 0, 0 } },
	cast = { { 0, 0, 0, 0, 0 }, { 0.3, 45, 0, 0, 0 }, { 0.55, -12, 0, 0, 0 }, { 1, 0, 0, 0, 0 } },
	cast3 = { { 0, 0, 0, 0, 0 }, { 0.2, 45, -30, 0, -15 }, { 0.4, -10, 0, 0, 0 }, { 0.6, 45, 30, 0, 15 }, { 0.8, -10, 0, 0, 0 }, { 1, 0, 0, 0, 0 } },
}

local function ease(t)
	return t * t * (3 - 2 * t)
end

local function sample(keys, a)
	for i = 1, #keys - 1 do
		local k0, k1 = keys[i], keys[i + 1]
		if a <= k1[1] then
			local f = ease((a - k0[1]) / math.max(1e-3, k1[1] - k0[1]))
			return k0[2] + (k1[2] - k0[2]) * f, k0[3] + (k1[3] - k0[3]) * f, k0[4] + (k1[4] - k0[4]) * f, k0[5] + (k1[5] - k0[5]) * f
		end
	end
	local k = keys[#keys]
	return k[2], k[3], k[4], k[5]
end

local function jointsOf(char)
	local shoulder, waist
	local rua = char:FindFirstChild("RightUpperArm")
	if rua then
		shoulder = rua:FindFirstChild("RightShoulder")
		local ut = char:FindFirstChild("UpperTorso")
		waist = ut and ut:FindFirstChild("Waist")
	else
		local torso = char:FindFirstChild("Torso")
		shoulder = torso and torso:FindFirstChild("Right Shoulder")
		local hrp = char:FindFirstChild("HumanoidRootPart")
		waist = hrp and hrp:FindFirstChild("RootJoint")
	end
	return shoulder, waist
end

local swings = {} -- [character] = { anim, start, dur, shoulder, waist, s0, w0 }

local function playSwing(char, anim, dur)
	if not (char and ANIMS[anim]) then
		return
	end
	local old = swings[char]
	local shoulder, waist
	local s0, w0
	if old then
		-- keep the resting positions from the swing already playing
		shoulder, waist, s0, w0 = old.shoulder, old.waist, old.s0, old.w0
	else
		shoulder, waist = jointsOf(char)
		s0 = shoulder and shoulder.C0
		w0 = waist and waist.C0
	end
	swings[char] = { anim = anim, start = os.clock(), dur = dur, shoulder = shoulder, waist = waist, s0 = s0, w0 = w0 }
end

local function rotateAt(c0, rot)
	return CFrame.new(c0.Position) * rot * c0.Rotation
end

local function stepSwings()
	local t = os.clock()
	for char, s in pairs(swings) do
		local a = (t - s.start) / s.dur
		if a >= 1 or not char.Parent then
			if s.shoulder and s.shoulder.Parent then
				s.shoulder.C0 = s.s0
			end
			if s.waist and s.waist.Parent then
				s.waist.C0 = s.w0
			end
			swings[char] = nil
		else
			local pitch, yaw, roll, twist = sample(ANIMS[s.anim], a)
			if s.shoulder and s.shoulder.Parent then
				s.shoulder.C0 = rotateAt(s.s0, CFrame.Angles(0, math.rad(yaw), 0) * CFrame.Angles(math.rad(pitch), 0, math.rad(roll)))
			end
			if s.waist and s.waist.Parent then
				s.waist.C0 = rotateAt(s.w0, CFrame.Angles(0, math.rad(twist), 0))
			end
		end
	end
end

-- other players' swings
Remotes.Swing.OnClientEvent:Connect(function(who, anim, dur)
	if who ~= player and typeof(who) == "Instance" and who.Character and type(dur) == "number" then
		playSwing(who.Character, anim, math.clamp(dur, 0.1, 2))
	end
end)

---------------------------------------------------------------------------
-- ATTACKING
---------------------------------------------------------------------------
local combo, comboUntil, busyUntil = 0, 0, 0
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
			aim = workspace.CurrentCamera.CFrame.LookVector
		else
			aim = (player:GetMouse().Hit.Position - from).Unit
		end
	elseif hum.FloorMaterial ~= Enum.Material.Air then
		-- a small step forward with each swing
		local look = root.CFrame.LookVector
		root.AssemblyLinearVelocity = root.AssemblyLinearVelocity + Vector3.new(look.X, 0, look.Z) * (move.anim == "stab" and 26 or 16)
	end
	Remotes.Attack:FireServer(combo, aim)
	playSwing(char, move.anim, dur)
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
			end
			last = h
		end)
	end
end
player.CharacterAdded:Connect(onCharacter)
if player.Character then
	onCharacter(player.Character)
end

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
	if processed then
		return
	end
	if (input.KeyCode == Enum.KeyCode.P or input.KeyCode == Enum.KeyCode.ButtonY) and data then
		Remotes.Peaceful:FireServer(not data.peaceful)
	end
end)

---------------------------------------------------------------------------
-- MONSTER ANIMATION (legs walk, tails sway, wings flap, attacks lunge)
---------------------------------------------------------------------------
local monsterRigs = {} -- [model] = { motors = {name = {motor, c0}}, phase, s }

local function rigOf(model)
	local rig = monsterRigs[model]
	if rig then
		return rig
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then
		return nil
	end
	rig = { motors = {}, phase = math.random() * 6, root = root, kind = model:GetAttribute("Kind") or "biped", s = root.Size.Y / 2 }
	for _, m in ipairs(root:GetChildren()) do
		if m:IsA("Motor6D") then
			rig.motors[m.Name] = { m, m.C0 }
		end
	end
	monsterRigs[model] = rig
	return rig
end

local function pose(rig, name, cf)
	local j = rig.motors[name]
	if j and j[1].Parent then
		j[1].C0 = j[2] * cf
	end
end

local function animateMonsters(dt)
	local f = monstersFolder()
	if not f then
		return
	end
	local serverNow = workspace:GetServerTimeNow()
	local t = os.clock()
	for _, model in ipairs(f:GetChildren()) do
		local rig = rigOf(model)
		if rig then
			local v = rig.root.AssemblyLinearVelocity
			local speed = Vector3.new(v.X, 0, v.Z).Magnitude
			local moving = math.clamp(speed / 8, 0, 1)
			rig.phase = rig.phase + dt * (3 + speed * 0.35) / math.max(0.6, rig.s * 0.8)
			local swing = math.sin(rig.phase) * 0.7 * moving
			local atkT = model:GetAttribute("AttackT")
			local e = atkT and (serverNow - atkT) or 99
			local raise, lunge = 0, 0
			if e >= 0 and e < 0.4 then
				raise = ease(e / 0.4)
			elseif e >= 0.4 and e < 0.75 then
				raise = 1 - ease((e - 0.4) / 0.35)
				lunge = math.sin((e - 0.4) / 0.35 * math.pi)
			end
			if rig.kind == "blob" then
				-- slimes bounce along and lunge forward to attack
				local hop = math.abs(math.sin(rig.phase * 0.8)) * (0.15 + 0.5 * moving) * rig.s
				pose(rig, "Body", CFrame.new(0, hop + raise * 0.6 * rig.s, -lunge * 1.2 * rig.s) * CFrame.Angles(-lunge * 0.3, 0, math.sin(t * 2 + rig.phase) * 0.08))
			elseif rig.kind == "biped" then
				pose(rig, "LegL", CFrame.Angles(swing, 0, 0))
				pose(rig, "LegR", CFrame.Angles(-swing, 0, 0))
				local armA = -swing * 0.8
				pose(rig, "ArmL", CFrame.Angles(-armA + raise * 2.2 - lunge * 1.2, 0, 0))
				pose(rig, "ArmR", CFrame.Angles(armA + raise * 2.6 - lunge * 1.6, 0, 0))
				pose(rig, "Body", CFrame.new(0, math.abs(math.sin(rig.phase)) * 0.12 * rig.s * moving, 0) * CFrame.Angles(-lunge * 0.25, 0, 0))
				pose(rig, "Head", CFrame.Angles(math.sin(t * 1.3) * 0.06 - lunge * 0.2, math.sin(t * 0.7) * 0.15, 0))
			else
				local flying = model:GetAttribute("Flying")
				pose(rig, "LegFL", CFrame.Angles(swing, 0, 0))
				pose(rig, "LegBR", CFrame.Angles(swing, 0, 0))
				pose(rig, "LegFR", CFrame.Angles(-swing, 0, 0))
				pose(rig, "LegBL", CFrame.Angles(-swing, 0, 0))
				pose(rig, "LegML", CFrame.Angles(-swing, 0, 0))
				pose(rig, "LegMR", CFrame.Angles(swing, 0, 0))
				pose(rig, "Head", CFrame.new(0, 0, -lunge * rig.s * 0.5) * CFrame.Angles(raise * 0.35 - lunge * 0.4 + math.sin(t * 1.5) * 0.05, math.sin(t * 0.8) * 0.12, 0))
				pose(rig, "Tail", CFrame.Angles(-lunge * 0.8, math.sin(t * 2.5 + rig.phase) * 0.3, 0))
				pose(rig, "ArmL", CFrame.Angles(0, raise * 0.5 - lunge * 0.6, 0))
				pose(rig, "ArmR", CFrame.Angles(0, -raise * 0.5 + lunge * 0.6, 0))
				local flap = flying and math.sin(t * 6) * 0.7 or math.sin(t * 1.5) * 0.12 + raise * 0.4
				pose(rig, "WingL", CFrame.Angles(0, 0, -flap))
				pose(rig, "WingR", CFrame.Angles(0, 0, flap))
			end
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
-- Guide marker to the next boss, and the boss health bar
---------------------------------------------------------------------------
local guidePart = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(1, 1, 1) }, workspace)
local guide = new("BillboardGui", { Size = UDim2.fromOffset(240, 56), AlwaysOnTop = true, LightInfluence = 0, Adornee = guidePart, Enabled = false }, guidePart)
local guideText = new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = DISPLAY, TextScaled = true, TextColor3 = Color3.fromRGB(255, 220, 120),
	TextStrokeTransparency = 0.2, Text = "" }, guide)

local function nextBoss()
	if not data then
		return nil
	end
	local have = ownedSet(data.bones)
	for i, b in ipairs(Config.Bosses) do
		if not have[i] then
			return i, b
		end
	end
	return 11, Config.Dragon
end

local function updateGuide(root)
	local i, b = nextBoss()
	local pos = i and ReplicatedStorage:GetAttribute("Lair" .. i)
	if not (pos and root) then
		guide.Enabled = false
		return
	end
	guidePart.CFrame = CFrame.new(pos + Vector3.new(0, 25, 0))
	local dist = (root.Position - pos).Magnitude
	guide.Enabled = dist > 70
	guideText.Text = (i == 11 and "THE ETERNAL DRAGON" or ("NEXT BOSS: " .. b.name)) .. "\n" .. math.floor(dist) .. " studs"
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
-- Every frame
---------------------------------------------------------------------------
local slow = 0
RunService.RenderStepped:Connect(function(dt)
	stepSwings()
	animateMonsters(dt)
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
		else
			zoneLabel.Text = "Danger level " .. Config.levelAt(root.Position)
			zoneLabel.TextColor3 = Color3.fromRGB(255, 150, 130)
		end
	end
	local clock = ReplicatedStorage:GetAttribute("Clock") or 12
	local h = math.floor(clock)
	local ampm = h >= 12 and "PM" or "AM"
	local h12 = h % 12
	if h12 == 0 then
		h12 = 12
	end
	timeLabel.Text = (ReplicatedStorage:GetAttribute("Night") and "Night  " or "Day  ") .. h12 .. ":" .. string.format("%02d", math.floor((clock - h) * 60)) .. " " .. ampm
	updateGuide(root)
	updateBossBar(root)
	if shop.Visible and root then
		-- close the shop if you walk away from camp
		if Vector3.new(root.Position.X, 0, root.Position.Z).Magnitude > Config.CampRadius then
			closeShop()
		end
	end
	updateAltar()
end)
