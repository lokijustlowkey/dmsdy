-- SPTS: DOOMSDAY (FOR I AM <s>DOOM</s> AFK)
-- Dual-Mode: Full / Lite | Header: [— X] | Toggle UI: Delete | Sideward: F4 | NoClip: N (Full mode hotkey)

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

-- Optional: set to "rbxassetid://YOUR_ID" if you upload the Yggdrasil emblem as a Roblox decal.
-- Leave blank to use the built-in hex-rune Yggdrasil emblem.
local YGGDRASIL_ASSET_ID = ""

-- Splash duration & progress bar settings (8 seconds, static/no animation)
local SPLASH_DURATION = 8.0

-- ==========================================
-- DOOMSDAY / YGGDRASIL PALETTE & FONTS
-- ==========================================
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
	AutoOrb = true,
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

-- ==========================================
-- CONFIGURATION STATE
-- ==========================================
local initialMode = detectInitialDeviceMode()
local splashActive = true
local splashToken = 0

local State = {
	DeviceMode = initialMode, -- "Full" | "Lite"
	ActiveTab = "AUTO",
	AimAtCamera = (initialMode == "Lite"),
	Visible = true,
	Minimized = false,
	UiToggleKey = Enum.KeyCode.Delete,
	NoClipKey = Enum.KeyCode.N,
	ListeningForUiKey = false,

	-- AUTO > Movements (Dash replaced by Sideward on F4)
	AutoMove = false,
	AutoJump = false,
	AutoForward = false,
	AutoSideward = false,

	-- AUTO > Combat
	AutoPunch = false,
	AutoOrb = false,
	AutoBulletPunch = false,
	AutoSoulAttack = false,

	-- AUTO > Toggles
	WalkRun = false,
	AuraToggle = false,

	-- Calculator (Quick Mode)
	CalcStatIndex = 1,
	CalcGainRaw = "1M",
	CalcCurrentRaw = "0",
	CalcTargetRaw = "1M",

	-- Settings & Visuals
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
	AimAtCameraBtn = nil,
	StatusLabel = nil,
	ModeFooterLabel = nil,
	CalcUpdateFn = nil,
}

-- ==========================================
-- STYLE, HEX-YGGDRASIL EMBLEM & HELPERS
-- ==========================================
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

local function attachDrag(handle, target, onDragStateChanged)
	local dragging = false
	local activeInput = nil
	local dragStart = nil
	local startPos = nil
	local moved = false

	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			moved = false
			activeInput = input
			dragStart = input.Position
			startPos = target.Position
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if not dragging or input ~= activeInput then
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
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if dragging and input == activeInput then
			dragging = false
			activeInput = nil
			if onDragStateChanged then
				onDragStateChanged(moved)
			end
		end
	end)
end

local function sendKeyDown(keyCode)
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
	sendKeyDown(keyCode)
	task.wait(holdTime or 0.03)
	sendKeyUp(keyCode)
end

local function shouldAlignAimToCamera()
	return (State.DeviceMode == "Lite") or State.AimAtCamera
end

-- Third-person safe camera-priority aim helper: never locks MouseBehavior or warps cursor
local function alignAimToCamera()
	if not shouldAlignAimToCamera() then
		return nil
	end

	local cam = Workspace.CurrentCamera
	local char = LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if cam and root and humanoid and humanoid.Health > 0 then
		local look = cam.CFrame.LookVector
		local flatLook = Vector3.new(look.X, 0, look.Z)
		if flatLook.Magnitude > 0.01 then
			pcall(function()
				humanoid.AutoRotate = false
				root.CFrame = CFrame.lookAt(root.Position, root.Position + flatLook)
			end)
			return humanoid
		end
	end
	return nil
end

local function restoreAimBehavior(prevHumanoid)
	if prevHumanoid then
		pcall(function()
			prevHumanoid.AutoRotate = true
		end)
	end
end

local function tapCombatKey(keyCode, holdTime)
	local prevHum = alignAimToCamera()
	tapKey(keyCode, holdTime)
	restoreAimBehavior(prevHum)
end

local function holdKey(keyCode, duration)
	sendKeyDown(keyCode)
	task.wait(duration)
	sendKeyUp(keyCode)
end

local function setCharacterCollisions(enabled)
	local char = LocalPlayer.Character
	if not char then
		return
	end
	for _, part in ipairs(char:GetDescendants()) do
		if part:IsA("BasePart") then
			if not enabled then
				part.CanCollide = false
			elseif part.Name ~= "HumanoidRootPart" then
				part.CanCollide = true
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
		or State.NoClip
end

local function syncAllScrollFrames()
	task.defer(function()
		for _, syncFn in ipairs(UIRefs.ScrollSyncFns) do
			pcall(syncFn)
		end
	end)
end

-- ==========================================
-- LIGHTING, TAB & DUAL MODE HELPERS
-- ==========================================
local function applyLight
