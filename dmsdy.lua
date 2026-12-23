local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
	return
end

local VirtualInputManager = nil
pcall(function()
	VirtualInputManager = game:GetService("VirtualInputManager")
end)

local CopyToClipboard = setclipboard or toclipboard or set_clipboard or nil

local YGGDRASIL_ASSET_ID = ""
local SPLASH_DURATION = 8.0

local ROOT_GLOW = Color3.fromRGB(76, 255, 136)
local ROOT_ACTIVE = Color3.fromRGB(34, 184, 106)
local ROOT_AURA = Color3.fromRGB(22, 132, 78)
local SILVER_LIGHT = Color3.fromRGB(214, 224, 230)
local SILVER_MID = Color3.fromRGB(144, 158, 166)
local SILVER_DARK = Color3.fromRGB(74, 86, 92)

local BG_MAIN = Color3.fromRGB(7, 18, 13)
local BG_HEADER = Color3.fromRGB(13, 31, 23)
local BG_TABBAR = Color3.fromRGB(10, 24, 18)
local BG_ROW = Color3.fromRGB(15, 36, 27)
local BG_BTN_OFF = Color3.fromRGB(20, 44, 34)
local BG_INPUT = Color3.fromRGB(8, 20, 15)
local BG_FOOTER = Color3.fromRGB(9, 22, 16)
local TEXT_WHITE = Color3.fromRGB(234, 255, 242)
local TEXT_SOFT = Color3.fromRGB(160, 216, 180)

local FONT_TITLE = Enum.Font.GothamBlack
local FONT_BODY = Enum.Font.GothamBold

local WIKI_CALC_URL = "https://superpowertrainingsimulator.wiki"
local BASE_WIDTH = 656
local BASE_HEIGHT = 548

local STAT_LIST = {
	"FS/BT/PP",
	"Movement Speed",
	"Jump Force",
}

local STAT_TICK_SECONDS = {
	["FS/BT/PP"] = 0.72,
	["Movement Speed"] = 1.03,
	["Jump Force"] = 1.55,
}

local SUFFIX_MULTIPLIERS = {
	k = 1e3,
	m = 1e6,
	b = 1e9,
	t = 1e12,
	qa = 1e15,
	qi = 1e18,
	sx = 1e21,
	sp = 1e24,
	oc = 1e27,
	no = 1e30,
	dc = 1e33,
}

local LITE_AUTO_KEYS = {
	AutoMove = true,
	AutoJump = true,
	AutoSideward = true,
	AuraToggle = true,
}

local function getGuiParent()
	local ok, playerGui = pcall(function()
		return LocalPlayer:WaitForChild("PlayerGui", 10)
	end)
	if ok and playerGui then
		return playerGui
	end
	if gethui then
		local okGui, hui = pcall(gethui)
		if okGui and hui then
			return hui
		end
	end
	local okCore, coreGui = pcall(function()
		return game:GetService("CoreGui")
	end)
	return okCore and coreGui or nil
end

local guiParent = getGuiParent()
if not guiParent then
	return
end

do
	local existing = guiParent:FindFirstChild("EnhancedMacroSptsGui")
	if existing then
		existing:Destroy()
	end
end

local function detectInitialDeviceMode()
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		return "Lite"
	end
	return "Full"
end

local initialMode = detectInitialDeviceMode()
local splashActive = true
local splashToken = 0
local walkRunHeld = false
local Connections = {}
local activeSkipBtn = nil
local screenGui = nil

local State = {
	DeviceMode = initialMode,
	ActiveTab = "AUTO",
	Visible = true,
	Minimized = false,
	UiToggleKey = Enum.KeyCode.Delete,
	NoClipKey = Enum.KeyCode.N,
	ListeningForUiKey = false,
	ScriptTerminated = false,

	AutoMove = false,
	AutoJump = false,
	AutoForward = false,
	AutoSideward = false,

	AutoPunch = false,
	AutoOrb = false,
	AutoBulletPunch = false,
	AutoSoulAttack = false,

	WalkRun = false,
	AuraToggle = false,

	AutoClickerEnabled = false,
	AutoClickInterval = 0.12,
	AutoClickPosX = nil,
	AutoClickPosY = nil,

	CalcStatIndex = 1,
	CalcGainRaw = "1M",
	CalcCurrentRaw = "0",
	CalcTargetRaw = "1M",

	MoveHold = 0.10,
	DefaultJumpInterval = 0.15,
	JumpInterval = 0.15,
	CustomJumpInterval = false,
	NoClip = false,
	FullBright = false,
	NightMode = false,
	Transparency = 0.05,
}

local AutoFeatureMeta = {
	AutoMove = { label = "Move", keyLabel = "F1", toggleKey = Enum.KeyCode.F1, actionKeys = { Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D } },
	AutoJump = { label = "Jump", keyLabel = "F2", toggleKey = Enum.KeyCode.F2, actionKey = Enum.KeyCode.Space },
	AutoForward = { label = "Forward", keyLabel = "F3", toggleKey = Enum.KeyCode.F3, actionKey = Enum.KeyCode.W },
	AutoSideward = { label = "Sideward", keyLabel = "F4", toggleKey = Enum.KeyCode.F4, actionKeys = { Enum.KeyCode.A, Enum.KeyCode.D } },
	AutoPunch = { label = "Punch", keyLabel = "No Key", toggleKey = nil, actionKey = Enum.KeyCode.C },
	AutoOrb = { label = "Energy Sphere", keyLabel = "F5", toggleKey = Enum.KeyCode.F5, actionKey = Enum.KeyCode.R },
	AutoBulletPunch = { label = "Bullet Punch", keyLabel = "F6", toggleKey = Enum.KeyCode.F6, actionKey = Enum.KeyCode.F },
	AutoSoulAttack = { label = "Soul Attack", keyLabel = "F7", toggleKey = Enum.KeyCode.F7, actionKey = Enum.KeyCode.B },
	WalkRun = { label = "Walk/Run", keyLabel = "No Key", toggleKey = nil, actionKey = Enum.KeyCode.LeftControl },
	AuraToggle = { label = "Aura On/Off", keyLabel = "No Key", toggleKey = nil, actionKey = Enum.KeyCode.X },
}

local OriginalLighting = {
	Ambient = Lighting.Ambient,
	OutdoorAmbient = Lighting.OutdoorAmbient,
	Brightness = Lighting.Brightness,
	ClockTime = Lighting.ClockTime,
	FogEnd = Lighting.FogEnd,
	GlobalShadows = Lighting.GlobalShadows,
}

local SavedCollisions = {}

local UIRefs = {
	ToggleButtons = {},
	ToggleRings = {},
	AutoRows = {},
	LiteSettingsRows = {},
	FullOnlySettingsRows = {},
	TabHolders = {},
	TabPages = {},
	TabButtons = {},
	TabGlows = {},
	KeybindButtons = {},
	SkinnableFrames = {},
	FullAuraFrames = {},
	NumberSyncFns = {},
	ScrollSyncFns = {},
	MainFrame = nil,
	UiScale = nil,
	FloatingBadgeBtn = nil,
	FloatingRingStroke = nil,
	DeviceModeBtn = nil,
	StatusLabel = nil,
	ModeFooterLabel = nil,
	CalcUpdateFn = nil,
	ClickCursorFrame = nil,
	ClickCursorLabel = nil,
}

local function trackConn(conn)
	if conn then
		table.insert(Connections, conn)
	end
	return conn
end

local function addCorner(instance, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius or 6)
	corner.Parent = instance
	return corner
end

local function applyMetallicSilverStroke(instance, thickness, transparency)
	local stroke = instance:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	stroke.Thickness = thickness or 1.5
	stroke.Transparency = transparency or 0.1
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = instance

	local grad = stroke:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient")
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, SILVER_DARK),
		ColorSequenceKeypoint.new(0.25, SILVER_LIGHT),
		ColorSequenceKeypoint.new(0.5, SILVER_MID),
		ColorSequenceKeypoint.new(0.75, SILVER_LIGHT),
		ColorSequenceKeypoint.new(1, SILVER_DARK),
	})
	grad.Rotation = 28
	grad.Parent = stroke
	return stroke
end

local function createYggdrasilSigil(parent, size, pos, anchor, zIndex)
	local holder = Instance.new("Frame")
	holder.Name = "YggdrasilSigil"
	holder.Size = UDim2.fromOffset(size, size)
	holder.Position = pos or UDim2.fromScale(0.5, 0.5)
	holder.AnchorPoint = anchor or Vector2.new(0.5, 0.5)
	holder.BackgroundColor3 = BG_MAIN
	holder.BackgroundTransparency = 0
	holder.BorderSizePixel = 0
	holder.ZIndex = zIndex or 6
	holder.Parent = parent
	addCorner(holder, math.max(6, math.floor(size * 0.24)))

	local outerStroke = applyMetallicSilverStroke(holder, 1.4, 0.12)

	if YGGDRASIL_ASSET_ID ~= "" then
		local img = Instance.new("ImageLabel")
		img.Size = UDim2.new(1, -4, 1, -4)
		img.Position = UDim2.fromScale(0.5, 0.5)
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.BackgroundTransparency = 1
		img.Image = YGGDRASIL_ASSET_ID
		img.ScaleType = Enum.ScaleType.Crop
		img.ZIndex = zIndex + 2
		img.Parent = holder
		addCorner(img, math.max(4, math.floor(size * 0.20)))
		return holder, outerStroke
	end

	local hexOuter = Instance.new("Frame")
	hexOuter.Size = UDim2.fromScale(0.72, 0.72)
	hexOuter.Position = UDim2.fromScale(0.5, 0.5)
	hexOuter.AnchorPoint = Vector2.new(0.5, 0.5)
	hexOuter.Rotation = 30
	hexOuter.BackgroundColor3 = Color3.fromRGB(14, 48, 30)
	hexOuter.BackgroundTransparency = 0.25
	hexOuter.BorderSizePixel = 0
	hexOuter.ZIndex = zIndex + 1
	hexOuter.Parent = holder
	addCorner(hexOuter, math.max(4, math.floor(size * 0.12)))
	local hexStroke = Instance.new("UIStroke")
	hexStroke.Color = ROOT_GLOW
	hexStroke.Thickness = 1.1
	hexStroke.Transparency = 0.35
	hexStroke.Parent = hexOuter

	local ring = Instance.new("Frame")
	ring.Size = UDim2.fromScale(0.74, 0.74)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.BackgroundTransparency = 1
	ring.ZIndex = zIndex + 2
	ring.Parent = holder
	addCorner(ring, 999)
	local ringStroke = Instance.new("UIStroke")
	ringStroke.Color = ROOT_ACTIVE
	ringStroke.Thickness = 1
	ringStroke.Transparency = 0.45
	ringStroke.Parent = ring

	local trunk = Instance.new("Frame")
	trunk.Size = UDim2.fromOffset(math.max(3, math.round(size * 0.11)), math.round(size * 0.44))
	trunk.Position = UDim2.new(0.5, 0, 0.56, 0)
	trunk.AnchorPoint = Vector2.new(0.5, 0.5)
	trunk.BackgroundColor3 = Color3.fromRGB(5, 10, 7)
	trunk.BorderSizePixel = 0
	trunk.ZIndex = zIndex + 3
	trunk.Parent = holder
	addCorner(trunk, 3)

	local trunkRim = Instance.new("UIStroke")
	trunkRim.Color = SILVER_LIGHT
	trunkRim.Thickness = 0.9
	trunkRim.Transparency = 0.4
	trunkRim.Parent = trunk

	local rootSpecs = {
		{ 0.33, 0.78, 38 },
		{ 0.67, 0.78, -38 },
		{ 0.40, 0.84, 20 },
		{ 0.60, 0.84, -20 },
		{ 0.50, 0.86, 0 },
	}
	for _, r in ipairs(rootSpecs) do
		local root = Instance.new("Frame")
		root.Size = UDim2.fromOffset(math.max(2, math.round(size * 0.06)), math.round(size * 0.22))
		root.Position = UDim2.fromScale(r[1], r[2])
		root.AnchorPoint = Vector2.new(0.5, 0.5)
		root.Rotation = r[3]
		root.BackgroundColor3 = Color3.fromRGB(6, 12, 8)
		root.BorderSizePixel = 0
		root.ZIndex = zIndex + 3
		root.Parent = holder
		addCorner(root, 2)
	end

	local canopySpecs = {
		{ 0.50, 0.28, 0.58, 0.20, 0 },
		{ 0.34, 0.38, 0.42, 0.12, -32 },
		{ 0.66, 0.38, 0.42, 0.12, 32 },
		{ 0.28, 0.50, 0.32, 0.10, -54 },
		{ 0.72, 0.50, 0.32, 0.10, 54 },
	}
	for _, c in ipairs(canopySpecs) do
		local b = Instance.new("Frame")
		b.Size = UDim2.fromScale(c[3], c[4])
		b.Position = UDim2.fromScale(c[1], c[2])
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Rotation = c[5]
		b.BackgroundColor3 = Color3.fromRGB(6, 12, 8)
		b.BorderSizePixel = 0
		b.ZIndex = zIndex + 3
		b.Parent = holder
		addCorner(b, 99)
	end

	return holder, outerStroke
end

local function addFullModeAura(frame)
	local auraSpecs = {
		{ UDim2.new(1, 14, 1, 14), 18, 0.88, ROOT_AURA },
		{ UDim2.new(1, 26, 1, 26), 22, 0.94, ROOT_GLOW },
	}
	for i, spec in ipairs(auraSpecs) do
		local aura = Instance.new("Frame")
		aura.Name = "FullAura_" .. i
		aura.Size = spec[1]
		aura.Position = UDim2.fromScale(0.5, 0.5)
		aura.AnchorPoint = Vector2.new(0.5, 0.5)
		aura.BackgroundColor3 = spec[4]
		aura.BackgroundTransparency = spec[3]
		aura.BorderSizePixel = 0
		aura.ZIndex = 1
		aura.Parent = frame
		addCorner(aura, spec[2])
		table.insert(UIRefs.FullAuraFrames, { frame = aura, baseTrans = spec[3] })
	end

	local cornerSpecs = {
		{ UDim2.fromOffset(8, 8), Vector2.new(0, 0) },
		{ UDim2.new(1, -8, 0, 8), Vector2.new(1, 0) },
		{ UDim2.new(0, 8, 1, -8), Vector2.new(0, 1) },
		{ UDim2.new(1, -8, 1, -8), Vector2.new(1, 1) },
	}
	for i, ca in ipairs(cornerSpecs) do
		local box = Instance.new("Frame")
		box.Name = "CornerBracket_" .. i
		box.Size = UDim2.fromOffset(22, 22)
		box.Position = ca[1]
		box.AnchorPoint = ca[2]
		box.BackgroundTransparency = 1
		box.ZIndex = 3
		box.Parent = frame
		addCorner(box, 6)
		local s = Instance.new("UIStroke")
		s.Color = ROOT_GLOW
		s.Thickness = 1.2
		s.Transparency = 0.55
		s.Parent = box
		table.insert(UIRefs.FullAuraFrames, { frame = box, stroke = s, baseTrans = 0.55 })
	end
end

local function styleToggleButton(stateKey, enabled)
	local btn = UIRefs.ToggleButtons[stateKey]
	local rings = UIRefs.ToggleRings[stateKey]
	if btn then
		btn.Text = enabled and "ON" or "OFF"
		btn.BackgroundColor3 = enabled and ROOT_ACTIVE or BG_BTN_OFF
		btn.TextColor3 = TEXT_WHITE
	end
	if rings then
		local isFull = (State.DeviceMode == "Full")
		if rings.outer then
			rings.outer.Visible = enabled and isFull
		end
		if rings.inner then
			rings.inner.Visible = enabled
		end
		if rings.glow then
			rings.glow.BackgroundTransparency = (enabled and isFull) and 0.78 or 1
		end
	end
end

local function attachDrag(handle, target, onDragStateChanged, onPositionChanged)
	local dragging = false
	local activeInput = nil
	local dragStart = nil
	local startPos = nil
	local moved = false

	trackConn(handle.InputBegan:Connect(function(input)
		if State.ScriptTerminated then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			moved = false
			activeInput = input
			dragStart = input.Position
			startPos = target.Position
		end
	end))

	trackConn(UserInputService.InputChanged:Connect(function(input)
		if State.ScriptTerminated or not dragging or input ~= activeInput then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			local delta = input.Position - dragStart
			if delta.Magnitude > 8 then
				moved = true
			end
			target.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
			if onPositionChanged then
				onPositionChanged(target)
			end
		end
	end))

	trackConn(UserInputService.InputEnded:Connect(function(input)
		if dragging and input == activeInput then
			dragging = false
			activeInput = nil
			if onDragStateChanged then
				onDragStateChanged(moved)
			end
		end
	end))
end

local function sendKeyDown(keyCode)
	if State.ScriptTerminated then
		return
	end
	if VirtualInputManager then
		pcall(function()
			VirtualInputManager:SendKeyEvent(true, keyCode, false, game)
		end)
	end
end

local function sendKeyUp(keyCode)
	if VirtualInputManager then
		pcall(function()
			VirtualInputManager:SendKeyEvent(false, keyCode, false, game)
		end)
	end
end

local function tapKey(keyCode, holdTime)
	if State.ScriptTerminated then
		return
	end
	sendKeyDown(keyCode)
	task.wait(holdTime or 0.03)
	sendKeyUp(keyCode)
end

local function holdKey(keyCode, duration)
	if State.ScriptTerminated then
		return
	end
	sendKeyDown(keyCode)
	task.wait(duration)
	sendKeyUp(keyCode)
end

local function getAutoClickCoords()
	local cursor = UIRefs.ClickCursorFrame
	if cursor and cursor.AbsoluteSize.X > 0 then
		local center = cursor.AbsolutePosition + (cursor.AbsoluteSize * 0.5)
		return center.X, center.Y
	end
	if State.AutoClickPosX and State.AutoClickPosY then
		return State.AutoClickPosX, State.AutoClickPosY
	end
	local cam = Workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	return vp.X * 0.5, vp.Y * 0.5
end

local function syncClickCursorPosition()
	local cursor = UIRefs.ClickCursorFrame
	if not cursor then
		return
	end
	if State.AutoClickPosX and State.AutoClickPosY then
		cursor.AnchorPoint = Vector2.new(0.5, 0.5)
		cursor.Position = UDim2.fromOffset(State.AutoClickPosX, State.AutoClickPosY)
	else
		cursor.AnchorPoint = Vector2.new(0.5, 0.5)
		cursor.Position = UDim2.fromScale(0.5, 0.5)
	end
end

local function updateClickCursorVisibility()
	local cursor = UIRefs.ClickCursorFrame
	if not cursor then
		return
	end
	cursor.Visible = (not State.ScriptTerminated) and State.AutoClickerEnabled and (not splashActive)
	if cursor.Visible and (State.AutoClickPosX == nil or State.AutoClickPosY == nil) then
		task.defer(function()
			if State.ScriptTerminated then
				return
			end
			if cursor.AbsoluteSize.X > 0 then
				local center = cursor.AbsolutePosition + (cursor.AbsoluteSize * 0.5)
				State.AutoClickPosX = center.X
				State.AutoClickPosY = center.Y
			end
		end)
	end
end

local function triggerAutoClickAtCurrentTarget()
	if State.ScriptTerminated then
		return
	end
	local x, y = getAutoClickCoords()
	State.AutoClickPosX = x
	State.AutoClickPosY = y

	if VirtualInputManager then
		local tapped = false
		if State.DeviceMode == "Lite" and UserInputService.TouchEnabled then
			pcall(function()
				if VirtualInputManager.SendTouchEvent then
					VirtualInputManager:SendTouchEvent(1, Enum.UserInputState.Begin.Value, x, y)
					task.wait(0.02)
					VirtualInputManager:SendTouchEvent(1, Enum.UserInputState.End.Value, x, y)
					tapped = true
				end
			end)
		end
		if not tapped then
			pcall(function()
				VirtualInputManager:SendMouseButtonEvent(x, y, 0, true, game, 0)
				task.wait(0.02)
				VirtualInputManager:SendMouseButtonEvent(x, y, 0, false, game, 0)
			end)
		end
	end

	if UIRefs.ClickCursorLabel and not State.ScriptTerminated then
		UIRefs.ClickCursorLabel.Text = "TAP"
		task.delay(0.06, function()
			if not State.ScriptTerminated and UIRefs.ClickCursorLabel and State.AutoClickerEnabled then
				UIRefs.ClickCursorLabel.Text = "DRAG"
			end
		end)
	end
end

local function setCharacterCollisions(enabled)
	local char = LocalPlayer.Character
	if not char then
		return
	end
	for _, part in ipairs(char:GetDescendants()) do
		if part:IsA("BasePart") then
			if not enabled then
				if SavedCollisions[part] == nil then
					SavedCollisions[part] = part.CanCollide
				end
				part.CanCollide = false
			else
				if SavedCollisions[part] ~= nil then
					part.CanCollide = SavedCollisions[part]
				elseif part.Name ~= "HumanoidRootPart" then
					part.CanCollide = true
				end
			end
		end
	end
end

local function parseStatNumber(raw)
	if type(raw) ~= "string" then
		return nil
	end
	local cleaned = raw:gsub(",", ""):gsub("^%s+", ""):gsub("%s+$", ""):lower()
	if cleaned == "" then
		return nil
	end

	local numPart, suffixPart = cleaned:match("^([+-]?%d*%.?%d+)([a-z]*)$")
	if not numPart then
		return nil
	end

	local baseVal = tonumber(numPart)
	if not baseVal then
		return nil
	end

	if suffixPart == "" then
		return baseVal
	end

	local mult = SUFFIX_MULTIPLIERS[suffixPart]
	if not mult then
		return nil
	end

	return baseVal * mult
end

local function formatCompactStat(val)
	if type(val) ~= "number" or val ~= val then
		return "0"
	end
	if val == math.huge then
		return "INF"
	end

	local absVal = math.abs(val)
	local ordered = {
		{ 1e33, "Dc" },
		{ 1e30, "No" },
		{ 1e27, "Oc" },
		{ 1e24, "Sp" },
		{ 1e21, "Sx" },
		{ 1e18, "Qi" },
		{ 1e15, "Qa" },
		{ 1e12, "T" },
		{ 1e9, "B" },
		{ 1e6, "M" },
		{ 1e3, "K" },
	}

	for _, item in ipairs(ordered) do
		if absVal >= item[1] then
			return string.format("%.2f%s", val / item[1], item[2])
		end
	end

	if absVal >= 100 then
		return string.format("%.0f", val)
	else
		return string.format("%.2f", val)
	end
end

local function formatDurationShort(totalSeconds)
	if totalSeconds <= 0 or totalSeconds < 1 then
		return "< 1s"
	end

	local secs = math.floor(totalSeconds)
	local days = math.floor(secs / 86400)
	secs = secs % 86400
	local hours = math.floor(secs / 3600)
	secs = secs % 3600
	local mins = math.floor(secs / 60)
	secs = secs % 60

	local parts = {}
	if days > 0 then
		table.insert(parts, days .. "d")
	end
	if hours > 0 then
		table.insert(parts, hours .. "h")
	end
	if mins > 0 then
		table.insert(parts, mins .. "m")
	end
	if secs > 0 or #parts == 0 then
		table.insert(parts, secs .. "s")
	end

	return table.concat(parts, " ")
end

local function anyAutomationActive()
	return State.AutoMove
		or State.AutoJump
		or State.AutoForward
		or State.AutoSideward
		or State.AutoPunch
		or State.AutoOrb
		or State.AutoBulletPunch
		or State.AutoSoulAttack
		or State.WalkRun
		or State.AuraToggle
		or State.AutoClickerEnabled
		or State.NoClip
end

local function syncAllScrollFrames()
	if State.ScriptTerminated then
		return
	end
	task.defer(function()
		if State.ScriptTerminated then
			return
		end
		for _, syncFn in ipairs(UIRefs.ScrollSyncFns) do
			pcall(syncFn)
		end
	end)
end

local function applyLightingState()
	if State.FullBright then
		Lighting.GlobalShadows = false
		Lighting.Brightness = 3
		Lighting.ClockTime = 14
		Lighting.Ambient = Color3.fromRGB(220, 220, 220)
		Lighting.OutdoorAmbient = Color3.fromRGB(220, 220, 220)
		Lighting.FogEnd = 1e6
	elseif State.NightMode then
		Lighting.GlobalShadows = true
		Lighting.Brightness = 0.35
		Lighting.ClockTime = 0
		Lighting.Ambient = Color3.fromRGB(20, 34, 26)
		Lighting.OutdoorAmbient = Color3.fromRGB(14, 26, 20)
		Lighting.FogEnd = 250
	else
		Lighting.GlobalShadows = OriginalLighting.GlobalShadows
		Lighting.Brightness = OriginalLighting.Brightness
		Lighting.ClockTime = OriginalLighting.ClockTime
		Lighting.Ambient = OriginalLighting.Ambient
		Lighting.OutdoorAmbient = OriginalLighting.OutdoorAmbient
		Lighting.FogEnd = OriginalLighting.FogEnd
	end
end

local function selectTab(tabId)
	if State.ScriptTerminated then
		return
	end
	if State.DeviceMode == "Lite" and tabId == "Calculator" then
		tabId = "AUTO"
	end
	State.ActiveTab = tabId

	for tName, tPage in pairs(UIRefs.TabPages) do
		local selected = (tName == tabId)
		tPage.Visible = selected
		if UIRefs.TabButtons[tName] then
			UIRefs.TabButtons[tName].BackgroundColor3 = selected and ROOT_ACTIVE or BG_BTN_OFF
			UIRefs.TabButtons[tName].TextColor3 = selected and TEXT_WHITE or TEXT_SOFT
		end
		local tg = UIRefs.TabGlows[tName]
		if tg then
			tg.glow.BackgroundTransparency = selected and 0.80 or 1
			tg.bar.Visible = selected
		end
	end
	syncAllScrollFrames()
end

local function applyDualModeLayout()
	if State.ScriptTerminated then
		return
	end
	local isLite = (State.DeviceMode == "Lite")

	if isLite then
		State.AutoForward = false
		State.AutoPunch = false
		State.AutoOrb = false
		State.AutoBulletPunch = false
		State.AutoSoulAttack = false
		State.WalkRun = false
		sendKeyUp(AutoFeatureMeta.WalkRun.actionKey)
		walkRunHeld = false
	end

	local visibleTabs = isLite and { "AUTO", "Settings" } or { "AUTO", "Calculator", "Settings" }
	local tabCount = #visibleTabs
	for i, tabName in ipairs(visibleTabs) do
		local holder = UIRefs.TabHolders[tabName]
		if holder then
			holder.Visible = true
			holder.Size = UDim2.new(1 / tabCount, -8, 1, -6)
			holder.Position = UDim2.new((i - 1) / tabCount, 4, 0, 3)
		end
	end
	if UIRefs.TabHolders["Calculator"] then
		UIRefs.TabHolders["Calculator"].Visible = not isLite
	end

	if isLite and State.ActiveTab == "Calculator" then
		selectTab("AUTO")
	else
		selectTab(State.ActiveTab)
	end

	for key, row in pairs(UIRefs.AutoRows) do
		if row then
			row.Visible = (not isLite) or (LITE_AUTO_KEYS[key] == true)
		end
	end

	for _, row in ipairs(UIRefs.FullOnlySettingsRows) do
		if row then
			row.Visible = not isLite
		end
	end
	for _, row in ipairs(UIRefs.LiteSettingsRows) do
		if row then
			row.Visible = true
		end
	end

	for _, entry in ipairs(UIRefs.FullAuraFrames) do
		if entry.frame then
			entry.frame.Visible = not isLite
		end
		if entry.stroke then
			entry.stroke.Transparency = isLite and 1 or entry.baseTrans
		end
	end

	if UIRefs.DeviceModeBtn then
		UIRefs.DeviceModeBtn.Text = isLite and "Lite" or "Full"
		UIRefs.DeviceModeBtn.BackgroundColor3 = isLite and ROOT_ACTIVE or BG_BTN_OFF
	end

	if UIRefs.UiScale then
		if isLite then
			local cam = Workspace.CurrentCamera
			local vp = cam and cam.ViewportSize or Vector2.new(854, 480)
			local scaleX = (vp.X * 0.88) / BASE_WIDTH
			local scaleY = (vp.Y * 0.84) / BASE_HEIGHT
			UIRefs.UiScale.Scale = math.clamp(math.min(scaleX, scaleY), 0.56, 0.92)
		else
			UIRefs.UiScale.Scale = 1.0
		end
	end

	if UIRefs.ModeFooterLabel then
		UIRefs.ModeFooterLabel.Text = "MODE: " .. (isLite and "LITE" or "FULL")
	end

	if UIRefs.MainFrame and not splashActive then
		UIRefs.MainFrame.Visible = State.Visible and (not State.Minimized)
	end

	if UIRefs.FloatingBadgeBtn then
		local showFloating = (not splashActive) and (State.Minimized or (not State.Visible))
		UIRefs.FloatingBadgeBtn.Visible = showFloating
	end

	updateClickCursorVisibility()
	syncAllScrollFrames()
end

local function refreshAllVisuals()
	if State.ScriptTerminated then
		return
	end
	for stateKey in pairs(UIRefs.ToggleButtons) do
		styleToggleButton(stateKey, State[stateKey] == true)
	end

	for keyId, btn in pairs(UIRefs.KeybindButtons) do
		if keyId == "UiToggle" then
			btn.Text = State.ListeningForUiKey and "[Key...]" or ("Key: " .. State.UiToggleKey.Name)
		end
	end

	for _, frame in ipairs(UIRefs.SkinnableFrames) do
		if frame and frame:IsA("GuiObject") then
			frame.BackgroundTransparency = math.clamp(State.Transparency, 0, 0.80)
		end
	end

	for _, syncFn in ipairs(UIRefs.NumberSyncFns) do
		pcall(syncFn)
	end

	if UIRefs.CalcUpdateFn then
		pcall(UIRefs.CalcUpdateFn)
	end

	if UIRefs.StatusLabel then
		UIRefs.StatusLabel.Text = anyAutomationActive() and "STATUS: ACTIVE" or "STATUS: READY"
	end

	if UIRefs.FloatingRingStroke then
		UIRefs.FloatingRingStroke.Color = anyAutomationActive() and ROOT_GLOW or SILVER_LIGHT
	end

	applyDualModeLayout()
end

local function setDeviceMode(mode)
	if State.ScriptTerminated then
		return
	end
	State.DeviceMode = (mode == "Lite") and "Lite" or "Full"
	if State.DeviceMode == "Full" then
		State.Minimized = false
		State.Visible = true
		if UIRefs.MainFrame and not splashActive then
			UIRefs.MainFrame.Visible = true
		end
	end
	refreshAllVisuals()
end

local function setPanelMinimized(minimized)
	if State.ScriptTerminated then
		return
	end
	State.Minimized = minimized
	State.Visible = not minimized
	if UIRefs.MainFrame and not splashActive then
		UIRefs.MainFrame.Visible = State.Visible
	end
	applyDualModeLayout()
end

local function setPanelVisible(vis)
	if State.ScriptTerminated then
		return
	end
	State.Visible = vis
	State.Minimized = not vis
	if UIRefs.MainFrame and not splashActive then
		UIRefs.MainFrame.Visible = vis
	end
	applyDualModeLayout()
end

local function onStateToggled(stateKey, value)
	if State.ScriptTerminated then
		return
	end
	State[stateKey] = value

	if stateKey == "FullBright" then
		if value then
			State.NightMode = false
		end
		applyLightingState()
	elseif stateKey == "NightMode" then
		if value then
			State.FullBright = false
		end
		applyLightingState()
	elseif stateKey == "WalkRun" and not value then
		sendKeyUp(AutoFeatureMeta.WalkRun.actionKey)
		walkRunHeld = false
	elseif stateKey == "NoClip" then
		setCharacterCollisions(not value)
	elseif stateKey == "AutoClickerEnabled" then
		updateClickCursorVisibility()
	end

	refreshAllVisuals()
end

local function stopAllAutomations()
	State.AutoMove = false
	State.AutoJump = false
	State.AutoForward = false
	State.AutoSideward = false
	State.AutoPunch = false
	State.AutoOrb = false
	State.AutoBulletPunch = false
	State.AutoSoulAttack = false
	State.WalkRun = false
	State.AuraToggle = false
	State.AutoClickerEnabled = false
	State.NoClip = false
	State.ListeningForUiKey = false
	sendKeyUp(AutoFeatureMeta.WalkRun.actionKey)
	walkRunHeld = false
	setCharacterCollisions(true)
	if not State.ScriptTerminated then
		refreshAllVisuals()
	end
end

local function terminateScript()
	if State.ScriptTerminated then
		return
	end
	State.ScriptTerminated = true
	splashToken += 1
	splashActive = false

	stopAllAutomations()
	State.FullBright = false
	State.NightMode = false
	applyLightingState()

	for _, conn in ipairs(Connections) do
		if conn and conn.Connected then
			pcall(function()
				conn:Disconnect()
			end)
		end
	end
	table.clear(Connections)

	if activeSkipBtn and activeSkipBtn.Parent then
		activeSkipBtn:Destroy()
		activeSkipBtn = nil
	end
	if screenGui and screenGui.Parent then
		screenGui:Destroy()
		screenGui = nil
	end
end

screenGui = Instance.new("ScreenGui")
screenGui.Name = "EnhancedMacroSptsGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = guiParent

local clickCursor = Instance.new("Frame")
clickCursor.Name = "AutoClickerCursor"
clickCursor.AnchorPoint = Vector2.new(0.5, 0.5)
clickCursor.Size = UDim2.fromOffset(54, 54)
clickCursor.Position = UDim2.fromScale(0.5, 0.5)
clickCursor.BackgroundColor3 = BG_MAIN
clickCursor.BackgroundTransparency = 0.25
clickCursor.BorderSizePixel = 0
clickCursor.Active = true
clickCursor.Visible = false
clickCursor.ZIndex = 70
clickCursor.Parent = screenGui
UIRefs.ClickCursorFrame = clickCursor
addCorner(clickCursor, 999)
local cursorStroke = applyMetallicSilverStroke(clickCursor, 2, 0.05)
cursorStroke.Color = ROOT_GLOW

local cursorInner = Instance.new("Frame")
cursorInner.Size = UDim2.fromOffset(10, 10)
cursorInner.Position = UDim2.fromScale(0.5, 0.5)
cursorInner.AnchorPoint = Vector2.new(0.5, 0.5)
cursorInner.BackgroundColor3 = ROOT_GLOW
cursorInner.BorderSizePixel = 0
cursorInner.ZIndex = 71
cursorInner.Parent = clickCursor
addCorner(cursorInner, 999)

local cursorLabel = Instance.new("TextLabel")
cursorLabel.Size = UDim2.new(1, 24, 0, 16)
cursorLabel.Position = UDim2.new(0.5, 0, 1, 4)
cursorLabel.AnchorPoint = Vector2.new(0.5, 0)
cursorLabel.BackgroundColor3 = BG_HEADER
cursorLabel.BackgroundTransparency = 0.15
cursorLabel.Text = "DRAG"
cursorLabel.TextColor3 = ROOT_GLOW
cursorLabel.Font = FONT_TITLE
cursorLabel.TextSize = 10
cursorLabel.ZIndex = 71
cursorLabel.Parent = clickCursor
UIRefs.ClickCursorLabel = cursorLabel
addCorner(cursorLabel, 4)

attachDrag(clickCursor, clickCursor, nil, function(target)
	local center = target.AbsolutePosition + (target.AbsoluteSize * 0.5)
	State.AutoClickPosX = center.X
	State.AutoClickPosY = center.Y
end)

local floatingBtn = Instance.new("TextButton")
floatingBtn.Name = "FloatingYggdrasilBtn"
floatingBtn.Size = UDim2.fromOffset(60, 60)
floatingBtn.Position = UDim2.new(0, 18, 0.5, -30)
floatingBtn.BackgroundColor3 = BG_HEADER
floatingBtn.Text = ""
floatingBtn.AutoButtonColor = false
floatingBtn.Visible = false
floatingBtn.ZIndex = 30
floatingBtn.Parent = screenGui
UIRefs.FloatingBadgeBtn = floatingBtn
addCorner(floatingBtn, 16)
local floatingStroke = applyMetallicSilverStroke(floatingBtn, 2, 0.05)
UIRefs.FloatingRingStroke = floatingStroke

local floatingSigil = createYggdrasilSigil(floatingBtn, 50, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5), 31)
floatingSigil.InputEnded:Connect(function() end)

local floatingDragged = false
attachDrag(floatingBtn, floatingBtn, function(didMove)
	floatingDragged = didMove
end)

floatingBtn.MouseButton1Click:Connect(function()
	if floatingDragged then
		floatingDragged = false
		return
	end
	setPanelMinimized(false)
end)

local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainPanel"
mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
mainFrame.Size = UDim2.fromOffset(BASE_WIDTH, BASE_HEIGHT)
mainFrame.Position = UDim2.fromScale(0.5, 0.5)
mainFrame.BackgroundColor3 = BG_MAIN
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Visible = false
mainFrame.ZIndex = 5
mainFrame.Parent = screenGui
UIRefs.MainFrame = mainFrame
table.insert(UIRefs.SkinnableFrames, mainFrame)
addCorner(mainFrame, 14)
applyMetallicSilverStroke(mainFrame, 2.2, 0.05)
addFullModeAura(mainFrame)

local uiScale = Instance.new("UIScale")
uiScale.Scale = 1.0
uiScale.Parent = mainFrame
UIRefs.UiScale = uiScale

local header = Instance.new("Frame")
header.Name = "Header"
header.Size = UDim2.new(1, -24, 0, 62)
header.Position = UDim2.fromOffset(12, 12)
header.BackgroundColor3 = BG_HEADER
header.BorderSizePixel = 0
header.ZIndex = 7
header.Parent = mainFrame
addCorner(header, 9)
applyMetallicSilverStroke(header, 1.3, 0.25)
attachDrag(header, mainFrame)

createYggdrasilSigil(header, 46, UDim2.fromOffset(33, 31), Vector2.new(0.5, 0.5), 8)

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -156, 0, 26)
titleLabel.Position = UDim2.fromOffset(66, 8)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "SPTS: DOOMSDAY"
titleLabel.TextColor3 = TEXT_WHITE
titleLabel.Font = FONT_TITLE
titleLabel.TextSize = 19
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.ZIndex = 8
titleLabel.Parent = header

local subtitleLabel = Instance.new("TextLabel")
subtitleLabel.Size = UDim2.new(1, -156, 0, 18)
subtitleLabel.Position = UDim2.fromOffset(66, 34)
subtitleLabel.BackgroundTransparency = 1
subtitleLabel.RichText = true
subtitleLabel.Text = 'FOR I AM <font color="rgb(24, 58, 41)"><s>DOOM</s></font> AFK'
subtitleLabel.TextColor3 = ROOT_GLOW
subtitleLabel.Font = FONT_BODY
subtitleLabel.TextSize = 12
subtitleLabel.TextXAlignment = Enum.TextXAlignment.Left
subtitleLabel.ZIndex = 8
subtitleLabel.Parent = header

local minBtn = Instance.new("TextButton")
minBtn.Name = "MinimizeButton"
minBtn.Size = UDim2.fromOffset(32, 32)
minBtn.Position = UDim2.new(1, -80, 0.5, -16)
minBtn.BackgroundColor3 = BG_BTN_OFF
minBtn.BorderSizePixel = 0
minBtn.Text = "—"
minBtn.TextColor3 = ROOT_GLOW
minBtn.Font = FONT_TITLE
minBtn.TextSize = 15
minBtn.ZIndex = 8
minBtn.Parent = header
addCorner(minBtn, 6)
applyMetallicSilverStroke(minBtn, 1.1, 0.25)
minBtn.MouseButton1Click:Connect(function()
	setPanelMinimized(true)
end)

local closeBtn = Instance.new("TextButton")
closeBtn.Name = "CloseButton"
closeBtn.Size = UDim2.fromOffset(32, 32)
closeBtn.Position = UDim2.new(1, -42, 0.5, -16)
closeBtn.BackgroundColor3 = BG_BTN_OFF
closeBtn.BorderSizePixel = 0
closeBtn.Text = "X"
closeBtn.TextColor3 = ROOT_GLOW
closeBtn.Font = FONT_TITLE
closeBtn.TextSize = 14
closeBtn.ZIndex = 8
closeBtn.Parent = header
addCorner(closeBtn, 6)
applyMetallicSilverStroke(closeBtn, 1.1, 0.25)
closeBtn.MouseButton1Click:Connect(function()
	setPanelVisible(false)
end)

local tabBar = Instance.new("Frame")
tabBar.Name = "TabBar"
tabBar.Size = UDim2.new(1, -24, 0, 40)
tabBar.Position = UDim2.fromOffset(12, 82)
tabBar.BackgroundColor3 = BG_TABBAR
tabBar.BorderSizePixel = 0
tabBar.ZIndex = 7
tabBar.Parent = mainFrame
addCorner(tabBar, 9)
applyMetallicSilverStroke(tabBar, 1.1, 0.35)

local function createTabButton(tabId, displayText, index, total)
	local widthScale = 1 / total
	local holder = Instance.new("Frame")
	holder.Size = UDim2.new(widthScale, -8, 1, -6)
	holder.Position = UDim2.new((index - 1) * widthScale, 4, 0, 3)
	holder.BackgroundTransparency = 1
	holder.ZIndex = 8
	holder.Parent = tabBar

	local glow = Instance.new("Frame")
	glow.Size = UDim2.new(1, 4, 1, 4)
	glow.Position = UDim2.fromScale(0.5, 0.5)
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.BackgroundColor3 = ROOT_GLOW
	glow.BackgroundTransparency = 1
	glow.BorderSizePixel = 0
	glow.ZIndex = 7
	glow.Parent = holder
	addCorner(glow, 8)

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromScale(1, 1)
	btn.BackgroundColor3 = BG_BTN_OFF
	btn.BorderSizePixel = 0
	btn.Text = displayText
	btn.TextColor3 = TEXT_SOFT
	btn.Font = FONT_TITLE
	btn.TextSize = 14
	btn.ZIndex = 9
	btn.Parent = holder
	addCorner(btn, 6)

	local underline = Instance.new("Frame")
	underline.Name = "ActiveBar"
	underline.Size = UDim2.new(0.7, 0, 0, 2)
	underline.Position = UDim2.new(0.15, 0, 1, -3)
	underline.BackgroundColor3 = ROOT_GLOW
	underline.BorderSizePixel = 0
	underline.Visible = false
	underline.ZIndex = 10
	underline.Parent = btn
	addCorner(underline, 1)

	local page = Instance.new("ScrollingFrame")
	page.Name = tabId .. "Page"
	page.Size = UDim2.new(1, -24, 1, -170)
	page.Position = UDim2.fromOffset(12, 130)
	page.BackgroundTransparency = 1
	page.BorderSizePixel = 0
	page.ScrollBarThickness = 6
	page.ScrollBarImageColor3 = ROOT_GLOW
	page.ScrollingDirection = Enum.ScrollingDirection.Y
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	page.CanvasSize = UDim2.fromOffset(0, 1)
	page.ClipsDescendants = true
	page.Visible = false
	page.ZIndex = 8
	page.Parent = mainFrame

	local listLayout = Instance.new("UIListLayout")
	listLayout.Padding = UDim.new(0, 8)
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Parent = page

	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 3)
	pad.PaddingBottom = UDim.new(0, 24)
	pad.Parent = page

	local function syncCanvas()
		local y = listLayout.AbsoluteContentSize.Y + 28
		page.CanvasSize = UDim2.fromOffset(0, math.max(y, page.AbsoluteSize.Y + 1))
	end
	trackConn(listLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(syncCanvas))
	table.insert(UIRefs.ScrollSyncFns, syncCanvas)

	UIRefs.TabHolders[tabId] = holder
	UIRefs.TabPages[tabId] = page
	UIRefs.TabButtons[tabId] = btn
	UIRefs.TabGlows[tabId] = { glow = glow, bar = underline }

	btn.MouseButton1Click:Connect(function()
		selectTab(tabId)
	end)

	return page
end

local function addSectionHeader(parent, text, order)
	local holder = Instance.new("Frame")
	holder.Size = UDim2.new(1, -10, 0, 24)
	holder.BackgroundTransparency = 1
	holder.LayoutOrder = order
	holder.Parent = parent

	local bar = Instance.new("Frame")
	bar.Size = UDim2.fromOffset(4, 15)
	bar.Position = UDim2.fromOffset(2, 4)
	bar.BackgroundColor3 = ROOT_GLOW
	bar.BorderSizePixel = 0
	bar.Parent = holder
	addCorner(bar, 2)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -14, 1, 0)
	lbl.Position = UDim2.fromOffset(12, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = text:upper()
	lbl.TextColor3 = ROOT_GLOW
	lbl.Font = FONT_TITLE
	lbl.TextSize = 13
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = holder
end

local function createConcentricToggle(parent, stateKey)
	local holder = Instance.new("Frame")
	holder.Size = UDim2.fromOffset(94, 40)
	holder.Position = UDim2.new(1, -100, 0.5, -20)
	holder.BackgroundTransparency = 1
	holder.Parent = parent

	local glow = Instance.new("Frame")
	glow.Size = UDim2.new(1, 4, 1, 4)
	glow.Position = UDim2.fromScale(0.5, 0.5)
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.BackgroundColor3 = ROOT_GLOW
	glow.BackgroundTransparency = 1
	glow.BorderSizePixel = 0
	glow.Parent = holder
	addCorner(glow, 10)

	local outerRing = Instance.new("Frame")
	outerRing.Size = UDim2.new(1, 2, 1, 2)
	outerRing.Position = UDim2.fromScale(0.5, 0.5)
	outerRing.AnchorPoint = Vector2.new(0.5, 0.5)
	outerRing.BackgroundTransparency = 1
	outerRing.Visible = false
	outerRing.Parent = holder
	addCorner(outerRing, 9)
	local sOuter = Instance.new("UIStroke")
	sOuter.Color = ROOT_GLOW
	sOuter.Thickness = 1.1
	sOuter.Transparency = 0.35
	sOuter.Parent = outerRing

	local innerRing = Instance.new("Frame")
	innerRing.Size = UDim2.fromOffset(86, 32)
	innerRing.Position = UDim2.fromScale(0.5, 0.5)
	innerRing.AnchorPoint = Vector2.new(0.5, 0.5)
	innerRing.BackgroundTransparency = 1
	innerRing.Visible = false
	innerRing.Parent = holder
	addCorner(innerRing, 7)
	local sInner = Instance.new("UIStroke")
	sInner.Color = SILVER_LIGHT
	sInner.Thickness = 1
	sInner.Transparency = 0.55
	sInner.Parent = innerRing

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromOffset(82, 28)
	btn.Position = UDim2.fromScale(0.5, 0.5)
	btn.AnchorPoint = Vector2.new(0.5, 0.5)
	btn.BackgroundColor3 = BG_BTN_OFF
	btn.BorderSizePixel = 0
	btn.Text = "OFF"
	btn.TextColor3 = TEXT_WHITE
	btn.Font = FONT_TITLE
	btn.TextSize = 12
	btn.Parent = holder
	addCorner(btn, 6)
	applyMetallicSilverStroke(btn, 1, 0.35)

	UIRefs.ToggleButtons[stateKey] = btn
	UIRefs.ToggleRings[stateKey] = { outer = outerRing, inner = innerRing, glow = glow }
	return btn
end

local function addAutoFeatureRow(parent, stateKey, order)
	local meta = AutoFeatureMeta[stateKey]

	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -10, 0, 44)
	row.BackgroundColor3 = BG_ROW
	row.BorderSizePixel = 0
	row.LayoutOrder = order
	row.Parent = parent
	addCorner(row, 7)
	applyMetallicSilverStroke(row, 1, 0.45)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(0.54, -10, 1, 0)
	lbl.Position = UDim2.fromOffset(12, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = meta.label
	lbl.TextColor3 = TEXT_WHITE
	lbl.Font = FONT_BODY
	lbl.TextSize = 14
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
	lbl.Parent = row

	local keyLbl = Instance.new("TextLabel")
	keyLbl.Size = UDim2.fromOffset(76, 26)
	keyLbl.Position = UDim2.new(1, -184, 0.5, -13)
	keyLbl.BackgroundColor3 = BG_INPUT
	keyLbl.BorderSizePixel = 0
	keyLbl.Text = meta.keyLabel
	keyLbl.TextColor3 = TEXT_SOFT
	keyLbl.Font = FONT_BODY
	keyLbl.TextSize = 12
	keyLbl.Parent = row
	addCorner(keyLbl, 5)
	applyMetallicSilverStroke(keyLbl, 1, 0.55)

	local btn = createConcentricToggle(row, stateKey)
	btn.MouseButton1Click:Connect(function()
		onStateToggled(stateKey, not State[stateKey])
	end)

	UIRefs.AutoRows[stateKey] = row
	return row
end

local function addToggleRow(parent, labelText, stateKey, order, liteEligible, keyTag)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -10, 0, 44)
	row.BackgroundColor3 = BG_ROW
	row.BorderSizePixel = 0
	row.LayoutOrder = order
	row.Parent = parent
	addCorner(row, 7)
	applyMetallicSilverStroke(row, 1, 0.45)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(0.54, -10, 1, 0)
	lbl.Position = UDim2.fromOffset(12, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = labelText
	lbl.TextColor3 = TEXT_WHITE
	lbl.Font = FONT_BODY
	lbl.TextSize = 14
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
	lbl.Parent = row

	if keyTag then
		local keyLbl = Instance.new("TextLabel")
		keyLbl.Size = UDim2.fromOffset(76, 26)
		keyLbl.Position = UDim2.new(1, -184, 0.5, -13)
		keyLbl.BackgroundColor3 = BG_INPUT
		keyLbl.BorderSizePixel = 0
		keyLbl.Text = keyTag
		keyLbl.TextColor3 = TEXT_SOFT
		keyLbl.Font = FONT_BODY
		keyLbl.TextSize = 12
		keyLbl.Parent = row
		addCorner(keyLbl, 5)
		applyMetallicSilverStroke(keyLbl, 1, 0.55)
	end

	local btn = createConcentricToggle(row, stateKey)
	btn.MouseButton1Click:Connect(function()
		onStateToggled(stateKey, not State[stateKey])
	end)

	if liteEligible then
		table.insert(UIRefs.LiteSettingsRows, row)
	else
		table.insert(UIRefs.FullOnlySettingsRows, row)
	end
	return row
end

local function addEditableNumberRow(parent, labelText, getValueFn, setValueFn, stepAmount, minVal, maxVal, formatTextFn, parseInputFn, order, liteEligible)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -10, 0, 44)
	row.BackgroundColor3 = BG_ROW
	row.BorderSizePixel = 0
	row.LayoutOrder = order
	row.Parent = parent
	addCorner(row, 7)
	applyMetallicSilverStroke(row, 1, 0.45)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(0.50, -10, 1, 0)
	lbl.Position = UDim2.fromOffset(12, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = labelText
	lbl.TextColor3 = TEXT_WHITE
	lbl.Font = FONT_BODY
	lbl.TextSize = 14
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
	lbl.Parent = row

	local minusBtn = Instance.new("TextButton")
	minusBtn.Size = UDim2.fromOffset(30, 28)
	minusBtn.Position = UDim2.new(1, -166, 0.5, -14)
	minusBtn.BackgroundColor3 = BG_BTN_OFF
	minusBtn.BorderSizePixel = 0
	minusBtn.Text = "-"
	minusBtn.TextColor3 = ROOT_GLOW
	minusBtn.Font = FONT_TITLE
	minusBtn.TextSize = 15
	minusBtn.Parent = row
	addCorner(minusBtn, 5)
	applyMetallicSilverStroke(minusBtn, 1, 0.4)

	local box = Instance.new("TextBox")
	box.Size = UDim2.fromOffset(94, 28)
	box.Position = UDim2.new(1, -130, 0.5, -14)
	box.BackgroundColor3 = BG_INPUT
	box.BorderSizePixel = 0
	box.ClearTextOnFocus = false
	box.Text = formatTextFn(getValueFn())
	box.TextColor3 = TEXT_WHITE
	box.Font = FONT_BODY
	box.TextSize = 13
	box.Parent = row
	addCorner(box, 5)
	applyMetallicSilverStroke(box, 1, 0.45)

	local plusBtn = Instance.new("TextButton")
	plusBtn.Size = UDim2.fromOffset(30, 28)
	plusBtn.Position = UDim2.new(1, -32, 0.5, -14)
	plusBtn.BackgroundColor3 = ROOT_ACTIVE
	plusBtn.BorderSizePixel = 0
	plusBtn.Text = "+"
	plusBtn.TextColor3 = TEXT_WHITE
	plusBtn.Font = FONT_TITLE
	plusBtn.TextSize = 15
	plusBtn.Parent = row
	addCorner(plusBtn, 5)

	local function syncBox()
		box.Text = formatTextFn(getValueFn())
	end

	local function applyClamped(num)
		local clamped = math.clamp(num, minVal, maxVal)
		setValueFn(clamped)
		syncBox()
	end

	minusBtn.MouseButton1Click:Connect(function()
		applyClamped(getValueFn() - stepAmount)
	end)

	plusBtn.MouseButton1Click:Connect(function()
		applyClamped(getValueFn() + stepAmount)
	end)

	box.FocusLost:Connect(function()
		local parsed = parseInputFn(box.Text)
		if parsed then
			applyClamped(parsed)
		else
			syncBox()
		end
	end)

	table.insert(UIRefs.NumberSyncFns, syncBox)
	if liteEligible then
		table.insert(UIRefs.LiteSettingsRows, row)
	else
		table.insert(UIRefs.FullOnlySettingsRows, row)
	end
	return row
end

local function addCalcInputRow(parent, labelText, initialText, placeholderText, onChangedFn, order)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -10, 0, 44)
	row.BackgroundColor3 = BG_ROW
	row.BorderSizePixel = 0
	row.LayoutOrder = order
	row.Parent = parent
	addCorner(row, 7)
	applyMetallicSilverStroke(row, 1, 0.45)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(0.54, -10, 1, 0)
	lbl.Position = UDim2.fromOffset(12, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = labelText
	lbl.TextColor3 = TEXT_WHITE
	lbl.Font = FONT_BODY
	lbl.TextSize = 13
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
	lbl.Parent = row

	local box = Instance.new("TextBox")
	box.Size = UDim2.new(0.43, -10, 0, 28)
	box.Position = UDim2.new(0.56, 0, 0.5, -14)
	box.BackgroundColor3 = BG_INPUT
	box.BorderSizePixel = 0
	box.ClearTextOnFocus = false
	box.PlaceholderText = placeholderText or ""
	box.PlaceholderColor3 = TEXT_SOFT
	box.Text = initialText
	box.TextColor3 = TEXT_WHITE
	box.Font = FONT_BODY
	box.TextSize = 13
	box.Parent = row
	addCorner(box, 5)
	applyMetallicSilverStroke(box, 1, 0.45)

	box.FocusLost:Connect(function()
		onChangedFn(box.Text)
		if UIRefs.CalcUpdateFn then
			pcall(UIRefs.CalcUpdateFn)
		end
	end)

	return box
end

local autoPage = createTabButton("AUTO", "AUTO", 1, 3)
local calcPage = createTabButton("Calculator", "CALCULATOR", 2, 3)
local settingsPage = createTabButton("Settings", "SETTINGS", 3, 3)

addSectionHeader(autoPage, "Movements", 1)
addAutoFeatureRow(autoPage, "AutoMove", 2)
addAutoFeatureRow(autoPage, "AutoJump", 3)
addAutoFeatureRow(autoPage, "AutoForward", 4)
addAutoFeatureRow(autoPage, "AutoSideward", 5)

addSectionHeader(autoPage, "Combat", 6)
addAutoFeatureRow(autoPage, "AutoPunch", 7)
addAutoFeatureRow(autoPage, "AutoOrb", 8)
addAutoFeatureRow(autoPage, "AutoBulletPunch", 9)
addAutoFeatureRow(autoPage, "AutoSoulAttack", 10)

addSectionHeader(autoPage, "Toggles", 11)
addAutoFeatureRow(autoPage, "WalkRun", 12)
addAutoFeatureRow(autoPage, "AuraToggle", 13)

addSectionHeader(calcPage, "Quick Mode Stat Calculator", 1)

local statSelectorBtn = nil
do
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -10, 0, 44)
	row.BackgroundColor3 = BG_ROW
	row.BorderSizePixel = 0
	row.LayoutOrder = 2
	row.Parent = calcPage
	addCorner(row, 7)
	applyMetallicSilverStroke(row, 1, 0.45)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(0.45, -10, 1, 0)
	lbl.Position = UDim2.fromOffset(12, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = "Stat"
	lbl.TextColor3 = TEXT_WHITE
	lbl.Font = FONT_BODY
	lbl.TextSize = 14
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = row

	statSelectorBtn = Instance.new("TextButton")
	statSelectorBtn.Size = UDim2.new(0.51, -10, 0, 28)
	statSelectorBtn.Position = UDim2.new(0.48, 0, 0.5, -14)
	statSelectorBtn.BackgroundColor3 = BG_BTN_OFF
	statSelectorBtn.BorderSizePixel = 0
	statSelectorBtn.Text = STAT_LIST[State.CalcStatIndex] .. " >"
	statSelectorBtn.TextColor3 = ROOT_GLOW
	statSelectorBtn.Font = FONT_TITLE
	statSelectorBtn.TextSize = 13
	statSelectorBtn.Parent = row
	addCorner(statSelectorBtn, 5)
	applyMetallicSilverStroke(statSelectorBtn, 1, 0.35)

	statSelectorBtn.MouseButton1Click:Connect(function()
		State.CalcStatIndex = (State.CalcStatIndex % #STAT_LIST) + 1
		if UIRefs.CalcUpdateFn then
			pcall(UIRefs.CalcUpdateFn)
		end
	end)
end

addCalcInputRow(calcPage, "Gain Per Tick (With Presence)", State.CalcGainRaw, "e.g. 1M, 250K", function(txt)
	State.CalcGainRaw = txt
end, 3)

addCalcInputRow(calcPage, "Current Stat", State.CalcCurrentRaw, "0", function(txt)
	State.CalcCurrentRaw = txt
end, 4)

addCalcInputRow(calcPage, "Target Stat", State.CalcTargetRaw, "e.g. 1M, 10Qa", function(txt)
	State.CalcTargetRaw = txt
end, 5)

local calcResultLabel = nil
do
	local card = Instance.new("Frame")
	card.Size = UDim2.new(1, -10, 0, 128)
	card.BackgroundColor3 = BG_ROW
	card.BorderSizePixel = 0
	card.LayoutOrder = 6
	card.Parent = calcPage
	addCorner(card, 8)
	applyMetallicSilverStroke(card, 1.5, 0.15)

	calcResultLabel = Instance.new("TextLabel")
	calcResultLabel.Size = UDim2.new(1, -20, 1, -14)
	calcResultLabel.Position = UDim2.fromOffset(10, 7)
	calcResultLabel.BackgroundTransparency = 1
	calcResultLabel.Text = "Calculating..."
	calcResultLabel.TextColor3 = TEXT_WHITE
	calcResultLabel.Font = FONT_BODY
	calcResultLabel.TextSize = 13
	calcResultLabel.TextWrapped = true
	calcResultLabel.TextXAlignment = Enum.TextXAlignment.Left
	calcResultLabel.TextYAlignment = Enum.TextYAlignment.Top
	calcResultLabel.Parent = card
end

UIRefs.CalcUpdateFn = function()
	local statName = STAT_LIST[State.CalcStatIndex] or "FS/BT/PP"
	if statSelectorBtn then
		statSelectorBtn.Text = statName .. " >"
	end

	local tickSeconds = STAT_TICK_SECONDS[statName] or 0.72
	local ticksPerSec = 1 / tickSeconds
	local gainPerTick = parseStatNumber(State.CalcGainRaw)
	local currentStat = parseStatNumber(State.CalcCurrentRaw) or 0
	local targetStat = parseStatNumber(State.CalcTargetRaw) or 0

	if not gainPerTick or gainPerTick <= 0 then
		if calcResultLabel then
			calcResultLabel.Text = string.format("[%s  %.2fs/t  %.2f t/s]\nEnter A Valid Positive Gain Per Tick (e.g. 1M, 500K, 10T).", statName, tickSeconds, ticksPerSec)
		end
		return
	end

	local remaining = math.max(0, targetStat - currentStat)
	local ticksNeeded = (remaining > 0) and math.ceil(remaining / gainPerTick) or 0
	local totalSeconds = ticksNeeded * tickSeconds

	local perSecond = gainPerTick / tickSeconds
	local perMinute = perSecond * 60
	local perHour = perSecond * 3600

	if calcResultLabel then
		calcResultLabel.Text = string.format(
			"[%s  %.2fs/t  %.2f t/s]  Time: %s\nPer Tick: +%s  |  Per Second: %s  |  Per Minute: %s\nPer Hour: %s  |  Remaining: %s  |  Ticks Needed: %s",
			statName,
			tickSeconds,
			ticksPerSec,
			formatDurationShort(totalSeconds),
			formatCompactStat(gainPerTick),
			formatCompactStat(perSecond),
			formatCompactStat(perMinute),
			formatCompactStat(perHour),
			formatCompactStat(remaining),
			formatCompactStat(ticksNeeded)
		)
	end
end

addSectionHeader(settingsPage, "Settings", 1)

do
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -10, 0, 44)
	row.BackgroundColor3 = BG_ROW
	row.BorderSizePixel = 0
	row.LayoutOrder = 2
	row.Parent = settingsPage
	addCorner(row, 7)
	applyMetallicSilverStroke(row, 1, 0.45)
	table.insert(UIRefs.LiteSettingsRows, row)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(0.58, -10, 1, 0)
	lbl.Position = UDim2.fromOffset(12, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = "Device Mode (Full / Lite)"
	lbl.TextColor3 = TEXT_WHITE
	lbl.Font = FONT_BODY
	lbl.TextSize = 14
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = row

	local modeBtn = Instance.new("TextButton")
	modeBtn.Size = UDim2.fromOffset(110, 28)
	modeBtn.Position = UDim2.new(1, -120, 0.5, -14)
	modeBtn.BackgroundColor3 = BG_BTN_OFF
	modeBtn.BorderSizePixel = 0
	modeBtn.Text = State.DeviceMode
	modeBtn.TextColor3 = TEXT_WHITE
	modeBtn.Font = FONT_TITLE
	modeBtn.TextSize = 13
	modeBtn.Parent = row
	addCorner(modeBtn, 5)
	applyMetallicSilverStroke(modeBtn, 1, 0.35)
	UIRefs.DeviceModeBtn = modeBtn

	modeBtn.MouseButton1Click:Connect(function()
		setDeviceMode((State.DeviceMode == "Full") and "Lite" or "Full")
	end)
end

addToggleRow(settingsPage, "Auto Clicker (Cursor)", "AutoClickerEnabled", 3, true)

addEditableNumberRow(
	settingsPage,
	"Auto Click Interval",
	function() return State.AutoClickInterval end,
	function(v) State.AutoClickInterval = tonumber(string.format("%.2f", v)) or v end,
	0.02,
	0.03,
	5.00,
	function(v) return string.format("%.2fs", v) end,
	function(txt)
		local cleaned = txt:gsub("s", ""):gsub("^%s+", ""):gsub("%s+$", "")
		return tonumber(cleaned)
	end,
	4,
	true
)

do
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -10, 0, 44)
	row.BackgroundColor3 = BG_ROW
	row.BorderSizePixel = 0
	row.LayoutOrder = 5
	row.Parent = settingsPage
	addCorner(row, 7)
	applyMetallicSilverStroke(row, 1, 0.45)
	table.insert(UIRefs.LiteSettingsRows, row)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(0.62, -10, 1, 0)
	lbl.Position = UDim2.fromOffset(12, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = "Auto Clicker Cursor Position"
	lbl.TextColor3 = TEXT_WHITE
	lbl.Font = FONT_BODY
	lbl.TextSize = 13
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
	lbl.Parent = row

	local centerBtn = Instance.new("TextButton")
	centerBtn.Size = UDim2.fromOffset(110, 28)
	centerBtn.Position = UDim2.new(1, -120, 0.5, -14)
	centerBtn.BackgroundColor3 = BG_BTN_OFF
	centerBtn.BorderSizePixel = 0
	centerBtn.Text = "Center"
	centerBtn.TextColor3 = ROOT_GLOW
	centerBtn.Font = FONT_TITLE
	centerBtn.TextSize = 12
	centerBtn.Parent = row
	addCorner(centerBtn, 5)
	applyMetallicSilverStroke(centerBtn, 1, 0.35)

	centerBtn.MouseButton1Click:Connect(function()
		State.AutoClickPosX = nil
		State.AutoClickPosY = nil
		syncClickCursorPosition()
		updateClickCursorVisibility()
	end)
end

addEditableNumberRow(
	settingsPage,
	"Move Hold",
	function() return State.MoveHold end,
	function(v) State.MoveHold = tonumber(string.format("%.2f", v)) or v end,
	0.05,
	0.05,
	3.00,
	function(v) return string.format("%.2fs", v) end,
	function(txt)
		local cleaned = txt:gsub("s", ""):gsub("^%s+", ""):gsub("%s+$", "")
		return tonumber(cleaned)
	end,
	6,
	true
)

do
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -10, 0, 44)
	row.BackgroundColor3 = BG_ROW
	row.BorderSizePixel = 0
	row.LayoutOrder = 7
	row.Parent = settingsPage
	addCorner(row, 7)
	applyMetallicSilverStroke(row, 1, 0.45)
	table.insert(UIRefs.LiteSettingsRows, row)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(0.44, -10, 1, 0)
	lbl.Position = UDim2.fromOffset(12, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = "Jump Interval (Def 0.15s)"
	lbl.TextColor3 = TEXT_WHITE
	lbl.Font = FONT_BODY
	lbl.TextSize = 13
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
	lbl.Parent = row

	local box = Instance.new("TextBox")
	box.Size = UDim2.fromOffset(78, 28)
	box.Position = UDim2.new(1, -200, 0.5, -14)
	box.BackgroundColor3 = BG_INPUT
	box.BorderSizePixel = 0
	box.ClearTextOnFocus = false
	box.Text = string.format("%.2fs", State.JumpInterval)
	box.TextColor3 = TEXT_WHITE
	box.Font = FONT_BODY
	box.TextSize = 13
	box.Parent = row
	addCorner(box, 5)
	applyMetallicSilverStroke(box, 1, 0.45)

	local okBtn = Instance.new("TextButton")
	okBtn.Size = UDim2.fromOffset(42, 28)
	okBtn.Position = UDim2.new(1, -116, 0.5, -14)
	okBtn.BackgroundColor3 = BG_BTN_OFF
	okBtn.BorderSizePixel = 0
	okBtn.Text = "OK"
	okBtn.TextColor3 = ROOT_GLOW
	okBtn.Font = FONT_TITLE
	okBtn.TextSize = 12
	okBtn.Parent = row
	addCorner(okBtn, 5)
	applyMetallicSilverStroke(okBtn, 1, 0.35)

	local toggleBtn = Instance.new("TextButton")
	toggleBtn.Size = UDim2.fromOffset(66, 28)
	toggleBtn.Position = UDim2.new(1, -68, 0.5, -14)
	toggleBtn.BackgroundColor3 = BG_BTN_OFF
	toggleBtn.BorderSizePixel = 0
	toggleBtn.Text = "OFF"
	toggleBtn.TextColor3 = TEXT_WHITE
	toggleBtn.Font = FONT_TITLE
	toggleBtn.TextSize = 12
	toggleBtn.Parent = row
	addCorner(toggleBtn, 5)

	local function syncJumpIntervalUI()
		box.Text = string.format("%.2fs", State.JumpInterval)
		toggleBtn.Text = State.CustomJumpInterval and "ON" or "OFF"
		toggleBtn.BackgroundColor3 = State.CustomJumpInterval and ROOT_ACTIVE or BG_BTN_OFF
	end

	local function commitJumpInterval()
		local cleaned = box.Text:gsub("s", ""):gsub("^%s+", ""):gsub("%s+$", "")
		local parsed = tonumber(cleaned)
		if parsed then
			State.JumpInterval = tonumber(string.format("%.2f", math.clamp(parsed, 0.05, 5.00))) or State.DefaultJumpInterval
		end
		syncJumpIntervalUI()
	end

	okBtn.MouseButton1Click:Connect(commitJumpInterval)
	box.FocusLost:Connect(commitJumpInterval)

	toggleBtn.MouseButton1Click:Connect(function()
		State.CustomJumpInterval = not State.CustomJumpInterval
		syncJumpIntervalUI()
	end)

	table.insert(UIRefs.NumberSyncFns, syncJumpIntervalUI)
end

addToggleRow(settingsPage, "No Clip", "NoClip", 8, true, State.NoClipKey.Name)
addToggleRow(settingsPage, "Full Bright", "FullBright", 9, true)
addToggleRow(settingsPage, "Night Mode", "NightMode", 10, true)

do
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -10, 0, 44)
	row.BackgroundColor3 = BG_ROW
	row.BorderSizePixel = 0
	row.LayoutOrder = 11
	row.Parent = settingsPage
	addCorner(row, 7)
	applyMetallicSilverStroke(row, 1, 0.45)
	table.insert(UIRefs.FullOnlySettingsRows, row)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(0.55, -10, 1, 0)
	lbl.Position = UDim2.fromOffset(12, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = "UI Toggle"
	lbl.TextColor3 = TEXT_WHITE
	lbl.Font = FONT_BODY
	lbl.TextSize = 14
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = row

	local keyBtn = Instance.new("TextButton")
	keyBtn.Size = UDim2.fromOffset(138, 28)
	keyBtn.Position = UDim2.new(1, -148, 0.5, -14)
	keyBtn.BackgroundColor3 = BG_BTN_OFF
	keyBtn.BorderSizePixel = 0
	keyBtn.Text = "Key: " .. State.UiToggleKey.Name
	keyBtn.TextColor3 = ROOT_GLOW
	keyBtn.Font = FONT_TITLE
	keyBtn.TextSize = 12
	keyBtn.Parent = row
	addCorner(keyBtn, 5)
	applyMetallicSilverStroke(keyBtn, 1, 0.35)

	UIRefs.KeybindButtons["UiToggle"] = keyBtn
	keyBtn.MouseButton1Click:Connect(function()
		State.ListeningForUiKey = not State.ListeningForUiKey
		refreshAllVisuals()
	end)
end

addEditableNumberRow(
	settingsPage,
	"Panel Transparency",
	function() return math.round(State.Transparency * 100) end,
	function(v)
		State.Transparency = math.clamp(v / 100, 0, 0.80)
		refreshAllVisuals()
	end,
	5,
	0,
	80,
	function(v) return tostring(math.round(v)) .. "%" end,
	function(txt)
		local cleaned = txt:gsub("%%", ""):gsub("^%s+", ""):gsub("%s+$", "")
		return tonumber(cleaned)
	end,
	12,
	false
)

do
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -10, 0, 46)
	row.BackgroundColor3 = BG_ROW
	row.BorderSizePixel = 0
	row.LayoutOrder = 13
	row.Parent = settingsPage
	addCorner(row, 7)
	applyMetallicSilverStroke(row, 1, 0.45)
	table.insert(UIRefs.FullOnlySettingsRows, row)

	local copyBtn = Instance.new("TextButton")
	copyBtn.Size = UDim2.new(1, -16, 0, 32)
	copyBtn.Position = UDim2.fromOffset(8, 7)
	copyBtn.BackgroundColor3 = BG_BTN_OFF
	copyBtn.BorderSizePixel = 0
	copyBtn.Text = "Copy Wiki Link (superpowertrainingsimulator.wiki)"
	copyBtn.TextColor3 = ROOT_GLOW
	copyBtn.Font = FONT_TITLE
	copyBtn.TextSize = 13
	copyBtn.Parent = row
	addCorner(copyBtn, 6)
	applyMetallicSilverStroke(copyBtn, 1, 0.35)

	copyBtn.MouseButton1Click:Connect(function()
		if CopyToClipboard then
			pcall(function()
				CopyToClipboard(WIKI_CALC_URL)
			end)
			copyBtn.Text = "Copied! Paste Link In Your Browser Tab"
		else
			copyBtn.Text = "Clipboard Unsupported: superpowertrainingsimulator.wiki"
		end
		task.delay(2, function()
			if copyBtn and not State.ScriptTerminated then
				copyBtn.Text = "Copy Wiki Link (superpowertrainingsimulator.wiki)"
			end
		end)
	end)
end

do
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -10, 0, 46)
	row.BackgroundColor3 = BG_ROW
	row.BorderSizePixel = 0
	row.LayoutOrder = 14
	row.Parent = settingsPage
	addCorner(row, 7)
	applyMetallicSilverStroke(row, 1, 0.45)
	table.insert(UIRefs.FullOnlySettingsRows, row)

	local stopBtn = Instance.new("TextButton")
	stopBtn.Size = UDim2.new(1, -16, 0, 32)
	stopBtn.Position = UDim2.fromOffset(8, 7)
	stopBtn.BackgroundColor3 = ROOT_ACTIVE
	stopBtn.BorderSizePixel = 0
	stopBtn.Text = "STOP ALL"
	stopBtn.TextColor3 = TEXT_WHITE
	stopBtn.Font = FONT_TITLE
	stopBtn.TextSize = 13
	stopBtn.Parent = row
	addCorner(stopBtn, 6)
	applyMetallicSilverStroke(stopBtn, 1, 0.25)
	stopBtn.MouseButton1Click:Connect(stopAllAutomations)
end

do
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -10, 0, 46)
	row.BackgroundColor3 = BG_ROW
	row.BorderSizePixel = 0
	row.LayoutOrder = 15
	row.Parent = settingsPage
	addCorner(row, 7)
	applyMetallicSilverStroke(row, 1, 0.45)
	table.insert(UIRefs.LiteSettingsRows, row)

	local termBtn = Instance.new("TextButton")
	termBtn.Size = UDim2.new(1, -16, 0, 32)
	termBtn.Position = UDim2.fromOffset(8, 7)
	termBtn.BackgroundColor3 = Color3.fromRGB(120, 28, 36)
	termBtn.BorderSizePixel = 0
	termBtn.Text = "TERMINATE SCRIPT"
	termBtn.TextColor3 = TEXT_WHITE
	termBtn.Font = FONT_TITLE
	termBtn.TextSize = 13
	termBtn.Parent = row
	addCorner(termBtn, 6)
	applyMetallicSilverStroke(termBtn, 1, 0.25)
	termBtn.MouseButton1Click:Connect(terminateScript)
end

local footer = Instance.new("Frame")
footer.Name = "FooterStrip"
footer.Size = UDim2.new(1, -24, 0, 28)
footer.Position = UDim2.new(0, 12, 1, -40)
footer.BackgroundColor3 = BG_FOOTER
footer.BorderSizePixel = 0
footer.ZIndex = 7
footer.Parent = mainFrame
addCorner(footer, 7)
applyMetallicSilverStroke(footer, 1, 0.5)

local statusLbl = Instance.new("TextLabel")
statusLbl.Size = UDim2.new(0.32, 0, 1, 0)
statusLbl.Position = UDim2.fromOffset(10, 0)
statusLbl.BackgroundTransparency = 1
statusLbl.Text = "STATUS: READY"
statusLbl.TextColor3 = ROOT_GLOW
statusLbl.Font = FONT_BODY
statusLbl.TextSize = 11
statusLbl.TextXAlignment = Enum.TextXAlignment.Left
statusLbl.ZIndex = 8
statusLbl.Parent = footer
UIRefs.StatusLabel = statusLbl

local modeLbl = Instance.new("TextLabel")
modeLbl.Size = UDim2.new(0.32, 0, 1, 0)
modeLbl.Position = UDim2.fromScale(0.34, 0)
modeLbl.BackgroundTransparency = 1
modeLbl.Text = "MODE: " .. (State.DeviceMode == "Lite" and "LITE" or "FULL")
modeLbl.TextColor3 = TEXT_SOFT
modeLbl.Font = FONT_BODY
modeLbl.TextSize = 11
modeLbl.TextXAlignment = Enum.TextXAlignment.Center
modeLbl.ZIndex = 8
modeLbl.Parent = footer
UIRefs.ModeFooterLabel = modeLbl

local creditLbl = Instance.new("TextLabel")
creditLbl.Size = UDim2.new(0.32, -10, 1, 0)
creditLbl.Position = UDim2.new(0.68, 0, 0, 0)
creditLbl.BackgroundTransparency = 1
creditLbl.Text = "BY MCU"
creditLbl.TextColor3 = SILVER_LIGHT
creditLbl.Font = FONT_BODY
creditLbl.TextSize = 11
creditLbl.TextXAlignment = Enum.TextXAlignment.Right
creditLbl.ZIndex = 8
creditLbl.Parent = footer

local function playSplashThenOpen(duration)
	if State.ScriptTerminated then
		return
	end
	splashToken += 1
	local myToken = splashToken
	splashActive = true
	mainFrame.Visible = false
	floatingBtn.Visible = false
	updateClickCursorVisibility()

	if activeSkipBtn and activeSkipBtn.Parent then
		activeSkipBtn:Destroy()
		activeSkipBtn = nil
	end

	local splashFrame = Instance.new("Frame")
	splashFrame.Name = "DoomsdaySplash"
	splashFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	splashFrame.Size = UDim2.fromOffset(468, 286)
	splashFrame.Position = UDim2.fromScale(0.5, 0.5)
	splashFrame.BackgroundColor3 = BG_MAIN
	splashFrame.BackgroundTransparency = 0
	splashFrame.BorderSizePixel = 0
	splashFrame.ClipsDescendants = true
	splashFrame.ZIndex = 50
	splashFrame.Parent = screenGui
	addCorner(splashFrame, 14)
	applyMetallicSilverStroke(splashFrame, 2, 0.05)

	local splashScale = Instance.new("UIScale")
	splashScale.Scale = (State.DeviceMode == "Lite") and 0.78 or 1.0
	splashScale.Parent = splashFrame

	local skipSplashBtn = Instance.new("TextButton")
	skipSplashBtn.Name = "SkipSplashButton"
	skipSplashBtn.AnchorPoint = Vector2.new(0, 1)
	skipSplashBtn.Size = UDim2.fromOffset(78, 30)
	skipSplashBtn.Position = UDim2.new(0.5, 156, 0.5, -151)
	skipSplashBtn.BackgroundColor3 = BG_HEADER
	skipSplashBtn.BorderSizePixel = 0
	skipSplashBtn.Text = "SKIP"
	skipSplashBtn.TextColor3 = ROOT_GLOW
	skipSplashBtn.Font = FONT_TITLE
	skipSplashBtn.TextSize = 12
	skipSplashBtn.ZIndex = 60
	skipSplashBtn.Parent = screenGui
	addCorner(skipSplashBtn, 7)
	applyMetallicSilverStroke(skipSplashBtn, 1.2, 0.2)
	activeSkipBtn = skipSplashBtn

	local function finishSplash()
		splashToken += 1
		if skipSplashBtn and skipSplashBtn.Parent then
			skipSplashBtn:Destroy()
		end
		if activeSkipBtn == skipSplashBtn then
			activeSkipBtn = nil
		end
		if splashFrame and splashFrame.Parent then
			splashFrame:Destroy()
		end
		splashActive = false
		if State.ScriptTerminated then
			return
		end
		selectTab("AUTO")
		refreshAllVisuals()
	end

	skipSplashBtn.MouseButton1Click:Connect(finishSplash)

	createYggdrasilSigil(splashFrame, 68, UDim2.new(0.5, 0, 0, 48), Vector2.new(0.5, 0.5), 52)

	local splashTitle = Instance.new("TextLabel")
	splashTitle.Size = UDim2.new(1, -32, 0, 28)
	splashTitle.Position = UDim2.new(0.5, 0, 0, 90)
	splashTitle.AnchorPoint = Vector2.new(0.5, 0)
	splashTitle.BackgroundTransparency = 1
	splashTitle.Text = "SPTS: Doomsday"
	splashTitle.TextColor3 = TEXT_WHITE
	splashTitle.Font = FONT_TITLE
	splashTitle.TextSize = 21
	splashTitle.TextXAlignment = Enum.TextXAlignment.Center
	splashTitle.ZIndex = 52
	splashTitle.Parent = splashFrame

	local byLabel = Instance.new("TextLabel")
	byLabel.Size = UDim2.new(1, -32, 0, 16)
	byLabel.Position = UDim2.new(0.5, 0, 0, 122)
	byLabel.AnchorPoint = Vector2.new(0.5, 0)
	byLabel.BackgroundTransparency = 1
	byLabel.Text = "by"
	byLabel.TextColor3 = SILVER_LIGHT
	byLabel.Font = FONT_BODY
	byLabel.TextSize = 12
	byLabel.TextXAlignment = Enum.TextXAlignment.Center
	byLabel.ZIndex = 52
	byLabel.Parent = splashFrame

	local mcuLabel = Instance.new("TextLabel")
	mcuLabel.Name = "McuLabel"
	mcuLabel.Size = UDim2.new(1, -32, 0, 28)
	mcuLabel.Position = UDim2.new(0.5, 0, 0, 140)
	mcuLabel.AnchorPoint = Vector2.new(0.5, 0)
	mcuLabel.BackgroundTransparency = 1
	mcuLabel.Text = "MCU"
	mcuLabel.TextColor3 = ROOT_GLOW
	mcuLabel.Font = FONT_TITLE
	mcuLabel.TextSize = 21
	mcuLabel.TextXAlignment = Enum.TextXAlignment.Center
	mcuLabel.ZIndex = 53
	mcuLabel.Parent = splashFrame

	local subtitleSplash = Instance.new("TextLabel")
	subtitleSplash.Size = UDim2.new(1, -32, 0, 20)
	subtitleSplash.Position = UDim2.new(0.5, 0, 0, 170)
	subtitleSplash.AnchorPoint = Vector2.new(0.5, 0)
	subtitleSplash.BackgroundTransparency = 1
	subtitleSplash.Text = "Macro Command Unit"
	subtitleSplash.TextColor3 = TEXT_SOFT
	subtitleSplash.Font = FONT_BODY
	subtitleSplash.TextSize = 13
	subtitleSplash.TextXAlignment = Enum.TextXAlignment.Center
	subtitleSplash.ZIndex = 53
	subtitleSplash.Parent = splashFrame

	local barTrack = Instance.new("Frame")
	barTrack.Name = "ProgressTrack"
	barTrack.Size = UDim2.new(1, -56, 0, 14)
	barTrack.Position = UDim2.new(0.5, 0, 0, 212)
	barTrack.AnchorPoint = Vector2.new(0.5, 0)
	barTrack.BackgroundColor3 = BG_INPUT
	barTrack.BorderSizePixel = 0
	barTrack.ClipsDescendants = true
	barTrack.ZIndex = 52
	barTrack.Parent = splashFrame
	addCorner(barTrack, 7)
	applyMetallicSilverStroke(barTrack, 1, 0.35)

	local barFill = Instance.new("Frame")
	barFill.Name = "ProgressFill"
	barFill.Size = UDim2.new(0, 0, 1, 0)
	barFill.BackgroundColor3 = ROOT_ACTIVE
	barFill.BorderSizePixel = 0
	barFill.ZIndex = 53
	barFill.Parent = barTrack
	addCorner(barFill, 7)

	local statusText = Instance.new("TextLabel")
	statusText.Size = UDim2.new(0.68, 0, 0, 18)
	statusText.Position = UDim2.new(0, 28, 0, 238)
	statusText.BackgroundTransparency = 1
	statusText.Text = "LOADING... 0%"
	statusText.TextColor3 = TEXT_SOFT
	statusText.Font = FONT_BODY
	statusText.TextSize = 11
	statusText.TextXAlignment = Enum.TextXAlignment.Left
	statusText.ZIndex = 52
	statusText.Parent = splashFrame

	local timeText = Instance.new("TextLabel")
	timeText.Size = UDim2.new(0.30, 0, 0, 18)
	timeText.Position = UDim2.new(1, -28, 0, 238)
	timeText.AnchorPoint = Vector2.new(1, 0)
	timeText.BackgroundTransparency = 1
	timeText.Text = string.format("%.1fs", duration)
	timeText.TextColor3 = ROOT_GLOW
	timeText.Font = FONT_BODY
	timeText.TextSize = 11
	timeText.TextXAlignment = Enum.TextXAlignment.Right
	timeText.ZIndex = 52
	timeText.Parent = splashFrame

	local elapsed = 0
	while elapsed < duration and splashToken == myToken and not State.ScriptTerminated do
		local dt = task.wait(0.1)
		if State.ScriptTerminated or splashToken ~= myToken then
			break
		end
		elapsed = math.min(duration, elapsed + dt)
		local alpha = elapsed / duration
		barFill.Size = UDim2.new(alpha, 0, 1, 0)
		statusText.Text = string.format("LOADING... %d%%", math.floor(alpha * 100 + 0.5))
		timeText.Text = string.format("%.1fs", math.max(0, duration - elapsed))
	end

	if splashToken == myToken and not State.ScriptTerminated then
		finishSplash()
	end
end

selectTab("AUTO")
refreshAllVisuals()
mainFrame.Visible = false
floatingBtn.Visible = false
updateClickCursorVisibility()

do
	local cam = Workspace.CurrentCamera
	if cam then
		trackConn(cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			if State.ScriptTerminated then
				return
			end
			if State.DeviceMode == "Lite" then
				applyDualModeLayout()
			end
		end))
	end
end

trackConn(LocalPlayer.CharacterAdded:Connect(function(char)
	if State.ScriptTerminated then
		return
	end
	SavedCollisions = {}
	local hum = char:WaitForChild("Humanoid", 5)
	if hum then
		pcall(function()
			hum.AutoRotate = true
		end)
	end
	task.wait(0.25)
	if State.ScriptTerminated then
		return
	end
	if State.NoClip then
		setCharacterCollisions(false)
	end
	if State.WalkRun and State.DeviceMode == "Full" then
		sendKeyDown(AutoFeatureMeta.WalkRun.actionKey)
		walkRunHeld = true
	else
		sendKeyUp(AutoFeatureMeta.WalkRun.actionKey)
		walkRunHeld = false
	end
end))

trackConn(UserInputService.InputBegan:Connect(function(input, gameProcessedEvent)
	if State.ScriptTerminated or input.UserInputType ~= Enum.UserInputType.Keyboard then
		return
	end

	if State.ListeningForUiKey then
		if input.KeyCode ~= Enum.KeyCode.Unknown then
			State.UiToggleKey = input.KeyCode
		end
		State.ListeningForUiKey = false
		refreshAllVisuals()
		return
	end

	if input.KeyCode == State.UiToggleKey then
		setPanelVisible(not State.Visible)
		return
	end

	if gameProcessedEvent then
		return
	end

	if State.DeviceMode == "Lite" then
		return
	end

	if input.KeyCode == State.NoClipKey then
		onStateToggled("NoClip", not State.NoClip)
		return
	end

	for stateKey, meta in pairs(AutoFeatureMeta) do
		if meta.toggleKey and input.KeyCode == meta.toggleKey then
			onStateToggled(stateKey, not State[stateKey])
			return
		end
	end
end))

trackConn(RunService.Stepped:Connect(function()
	if State.ScriptTerminated or not State.NoClip then
		return
	end
	setCharacterCollisions(false)
end))

task.spawn(function()
	local moveIdx = 1
	local sideIdx = 1
	while not State.ScriptTerminated do
		if State.AutoMove then
			local seq = AutoFeatureMeta.AutoMove.actionKeys
			local keyCode = seq[moveIdx]
			moveIdx = (moveIdx % #seq) + 1
			holdKey(keyCode, State.MoveHold)
		elseif State.AutoSideward then
			local seq = AutoFeatureMeta.AutoSideward.actionKeys
			local keyCode = seq[sideIdx]
			sideIdx = (sideIdx % #seq) + 1
			holdKey(keyCode, State.MoveHold)
		elseif State.AutoForward and State.DeviceMode == "Full" then
			holdKey(AutoFeatureMeta.AutoForward.actionKey, State.MoveHold)
		else
			task.wait(0.05)
		end
	end
end)

task.spawn(function()
	while not State.ScriptTerminated do
		if State.AutoJump then
			tapKey(AutoFeatureMeta.AutoJump.actionKey, 0.03)
			local waitTime = State.CustomJumpInterval and State.JumpInterval or State.DefaultJumpInterval
			task.wait(waitTime)
		else
			task.wait(0.05)
		end
	end
end)

task.spawn(function()
	while not State.ScriptTerminated do
		if State.AutoPunch and State.DeviceMode == "Full" then
			tapKey(AutoFeatureMeta.AutoPunch.actionKey, 0.03)
			task.wait(0.08)
		else
			task.wait(0.05)
		end
	end
end)

task.spawn(function()
	while not State.ScriptTerminated do
		if State.AutoOrb and State.DeviceMode == "Full" then
			tapKey(AutoFeatureMeta.AutoOrb.actionKey, 0.03)
			task.wait(0.08)
		else
			task.wait(0.05)
		end
	end
end)

task.spawn(function()
	while not State.ScriptTerminated do
		if State.AutoBulletPunch and State.DeviceMode == "Full" then
			tapKey(AutoFeatureMeta.AutoBulletPunch.actionKey, 0.03)
			task.wait(0.08)
		else
			task.wait(0.05)
		end
	end
end)

task.spawn(function()
	while not State.ScriptTerminated do
		if State.AutoSoulAttack and State.DeviceMode == "Full" then
			tapKey(AutoFeatureMeta.AutoSoulAttack.actionKey, 0.03)
			task.wait(0.08)
		else
			task.wait(0.05)
		end
	end
end)

task.spawn(function()
	while not State.ScriptTerminated do
		if State.WalkRun and State.DeviceMode == "Full" then
			sendKeyDown(AutoFeatureMeta.WalkRun.actionKey)
			walkRunHeld = true
			task.wait(0.20)
		else
			if walkRunHeld then
				sendKeyUp(AutoFeatureMeta.WalkRun.actionKey)
				walkRunHeld = false
			end
			task.wait(0.05)
		end
	end
end)

task.spawn(function()
	while not State.ScriptTerminated do
		if State.AuraToggle then
			tapKey(AutoFeatureMeta.AuraToggle.actionKey, 0.03)
			task.wait(0.25)
		else
			task.wait(0.05)
		end
	end
end)

task.spawn(function()
	while not State.ScriptTerminated do
		if State.AutoClickerEnabled and not splashActive then
			triggerAutoClickAtCurrentTarget()
			task.wait(math.clamp(State.AutoClickInterval, 0.03, 5.00))
		else
			task.wait(0.08)
		end
	end
end)

task.spawn(function()
	playSplashThenOpen(SPLASH_DURATION)
end)
