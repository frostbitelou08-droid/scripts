--[[
=====================================================================
  BALLISTIC v1  ·  Illegal Soccer  ·  Delta (mobile + PC)
=====================================================================
  GOALSNIPE v3 with a camera that go completely BALLISTIC.
    * Your view whip around in every direction, super fast, rolling and
      zooming wildly - then the very instant you shoot, it SNAP onto
      the enemy goal like GoalSnipe, and as soon as the ball is gone it
      go back to flipping out.
    * Same silent aim, same low safe aim point, same automatic goal
      snap as GoalSnipe v3 - the camera effect is purely visual.
    * Turn the crazy camera off/on with K (or the BALLISTIC CAM button)
      - with it off this script behave exactly like GoalSnipe v3.

  KEYS
    X .......... aim ON / OFF              (or tap AIM)
    B .......... force goal: AUTO -> T1 -> T2   (or tap GOAL)
    K .......... ballistic camera ON / OFF
    C .......... hold: camera lock on goal
=====================================================================
]]

local RS = game:GetService("ReplicatedStorage")
local WS = game:GetService("Workspace")
local UIS = game:GetService("UserInputService")
local RUN = game:GetService("RunService")
local PLRS = game:GetService("Players")
local LP = PLRS.LocalPlayer

local prev = getgenv and getgenv().GoalSnipe
if type(prev) == "table" and type(prev.Destroy) == "function" then pcall(prev.Destroy) end
if not game:IsLoaded() then game.Loaded:Wait() end

local CFG = {
	ToggleKey = Enum.KeyCode.X,
	SwapKey = Enum.KeyCode.B,
	LockKey = Enum.KeyCode.C,
	ChaosKey = Enum.KeyCode.K,
	SnapTime = 0.9,       -- camera stay on goal this long after the kick
HoldTime = 2.4,       -- max time the camera stay on goal while charging
CornerPct = 0.55,     -- 0 = middle of goal, 1 = the post
AimHeight = 0.28,     -- fraction of the HALF height (lower = ground-hugging shot)
}

local SPOTS = { "AUTO", "LEFT", "RIGHT", "CENTER" }

local S = {
	on = true,
	snapOn = true,
	powerOn = true,
	chaos = true,
	wasChaos = false,
	camFov = nil,
	spot = 1,
	lock = false,
	snapUntil = 0,
	snapPos = nil,
	chargeAt = 0,
	shots = 0,
	aims = 0,
	proto = nil, cmds = nil, teams = nil, match = nil, shoot = nil,
    shooting = false,
	orig = {},
	hooked = false,
	conns = {},
	goalA = nil, goalB = nil,     -- Team1's goal part, Team2's goal part
	roundSide = nil,              -- "Team1"/"Team2" = the end we attack this round
	roundSrc = "",                -- team / spawn / ""
	override = nil,               -- nil (auto) or "Team1"/"Team2" (pressed B)
	scanAt = 0,
	animChar = nil,
}

local refresh, note

-- =====================================================================
--  SMALL HELPERS
-- =====================================================================
local function mod(...)
	local n = RS
	for _, v in ipairs({ ... }) do
		n = n and n:FindFirstChild(v)
	end
	if not n then return nil end
	local ok, m = pcall(require, n)
	return ok and m or nil
end

local function getRoot(c)
	return c and c:FindFirstChild("HumanoidRootPart")
end

local function asPart(x)
	if not x then return nil end
	if x:IsA("BasePart") then return x end
	if x:IsA("Model") then return x.PrimaryPart or x:FindFirstChildWhichIsA("BasePart", true) end
	return nil
end

local function teamHolder(side)
	local map = WS:FindFirstChild("Map")
	local data = map and map:FindFirstChild("Data")
	return data and data:FindFirstChild(side)
end

-- =====================================================================
--  TEAM / GOAL DETECTION
-- =====================================================================
local function goalMouth(object)
	if not object then return nil end
	local cf, size
	if object:IsA("Model") then
		local ok, a, b = pcall(function() return object:GetBoundingBox() end)
		if not ok then return nil end
		cf, size = a, b
	elseif object:IsA("BasePart") then
		cf, size = object.CFrame, object.Size
	else
		return nil
	end
	-- The wider horizontal dimension is the goal width.
	if size.Z > size.X then
		cf = cf * CFrame.Angles(0, math.pi / 2, 0)
		size = Vector3.new(size.Z, size.Y, size.X)
	end
	if size.X < 2 or size.Y < 2 then return nil end
	return { CFrame = cf, Size = size, Position = cf.Position }
end

local function scanGoals()
	local t1, t2 = teamHolder("Team1"), teamHolder("Team2")
	S.goalA = goalMouth(t1 and t1:FindFirstChild("Goal"))
	S.goalB = goalMouth(t2 and t2:FindFirstChild("Goal"))
end

local function sideForLabel(label)
	if type(label) ~= "string" or label == "" then return nil end
	local low = label:lower()
	if low == "team1" or low == "team 1" then return "Team1" end
	if low == "team2" or low == "team 2" then return "Team2" end
	for _, s in ipairs({ "Team1", "Team2" }) do
		local m = teamHolder(s)
		if m then
			if m.Name == label then return s end
			for _, v in pairs(m:GetAttributes()) do
				if v == label then return s end
			end
		end
	end
	if low:find("1") and not low:find("2") then return "Team1" end
	if low:find("2") and not low:find("1") then return "Team2" end
	return nil
end

local function myTeamSide()
	-- 1) the game's own team module / match module
	local char = LP.Character
	for _, api in pairs({ S.teams, S.match }) do
		if type(api) == "table" then
			for _, fn in ipairs({ "GetCharacterTeamName", "GetCharacterTeam", "GetTeamName", "GetTeam", "GetPlayerTeamName", "GetPlayerTeam" }) do
				if type(api[fn]) == "function" then
					local ok, t = pcall(api[fn], char)
					local side = ok and sideForLabel(t)
					if not side then ok, t = pcall(api[fn], LP); side = ok and sideForLabel(t) end
					if side then return side, "team" end
				end
			end
		end
	end
	-- 2) attributes on character / player
	for _, obj in pairs({ char, LP }) do
		if obj then
			for _, an in ipairs({ "Team", "TeamName", "TeamId", "TeamSide", "Side", "Club", "ClubName" }) do
				local ok, v = pcall(function() return obj:GetAttribute(an) end)
				if ok then
					local side = sideForLabel(v)
					if side then return side, "team" end
				end
			end
		end
	end
	-- 3) real Roblox Team
	local ok, side = pcall(function()
		if LP.Team then
			local s = sideForLabel(LP.Team.Name)
			if s then return s end
			for _, v in pairs(LP.Team:GetAttributes()) do
				s = sideForLabel(v)
				if s then return s end
			end
		end
	end)
	if ok and side then return side, "team" end
	return nil, ""
end

local function enemyGoal()
	scanGoals()
	local mine, src = myTeamSide()
	if not mine or not S.goalA or not S.goalB then
		S.roundSide = nil
		S.roundSrc = ""
		return nil
	end
	S.roundSide = mine == "Team1" and "Team2" or "Team1"
	S.roundSrc = src
	return S.roundSide == "Team1" and S.goalA or S.goalB
end

local function lockRoundGoal()
	enemyGoal()
	if refresh then refresh() end
end

-- =====================================================================
--  AIMING
-- =====================================================================
local function keeper(goal)
	local best, closest = nil, math.huge
	for _, player in ipairs(PLRS:GetPlayers()) do
		if player ~= LP then
			local root = getRoot(player.Character)
			local theirSide
			if S.teams and type(S.teams.GetCharacterTeamName) == "function" and player.Character then
				local ok, label = pcall(S.teams.GetCharacterTeamName, player.Character)
				if ok then theirSide = sideForLabel(label) end
			end
			local enemy = theirSide and S.roundSide and theirSide == S.roundSide
			if not theirSide and player.Team and LP.Team then
				enemy = player.Team ~= LP.Team
			end
			if root and enemy then
				local distance = (root.Position - goal.Position).Magnitude
				local limit = math.max(goal.Size.X, goal.Size.Y) + 25
				if distance < closest and distance <= limit then
					best, closest = root, distance
				end
			end
		end
	end
	return best
end

local function spotSide(goal)
	local mode = SPOTS[S.spot]
	if mode == "LEFT" then return -1 end
	if mode == "RIGHT" then return 1 end
	if mode == "CENTER" then return 0 end
	local k = keeper(goal)
	if not k then return 0 end
	local localKeeper = goal.CFrame:PointToObjectSpace(k.Position)
	return localKeeper.X >= 0 and -1 or 1
end

local function pointOn(goal, side)
	local halfW = math.max(goal.Size.X * 0.5, 1)
	local halfH = math.max(goal.Size.Y * 0.5, 1)
	local safeW = math.max(0, halfW - 0.5)
	local safeH = math.max(0, halfH - 0.5)
	local x = math.clamp(side * halfW * CFG.CornerPct, -safeW, safeW)
	local y = math.clamp(halfH * CFG.AimHeight, -safeH, safeH)
	local k = keeper(goal)
	if SPOTS[S.spot] == "AUTO" and k then
		-- Compare the four safely inset corners with the keeper's position.
		local localKeeper = goal.CFrame:PointToObjectSpace(k.Position)
		local bestDistance = -1
		for _, cx in ipairs({-safeW * 0.55, safeW * 0.55}) do
			for _, cy in ipairs({-safeH * 0.35, safeH * 0.35}) do
				local distance = (cx - localKeeper.X)^2 + (cy - localKeeper.Y)^2
				if distance > bestDistance then
					bestDistance, x, y = distance, cx, cy
				end
			end
		end
	end
	return (goal.CFrame * CFrame.new(x, y, 0)).Position
end

local function isshot(c)
	if c == S.proto then return false end
	if c.PassType == "Shot" or c.Mode == "Volley" then return true end
	if S.cmds then
		for _, fn in ipairs({ "IsVolley", "IsShot", "IsKick" }) do
			if type(S.cmds[fn]) == "function" then
				local ok, v = pcall(S.cmds[fn], c)
				if ok and v then return true end
			end
		end
	end
	if c.PassType ~= nil then return false end
	-- no PassType field at all: a kick-like command has an aim + a kick vector
	if typeof(c.AimDirection) == "table" and (c.KickDirection ~= nil or c.TargetPosition ~= nil) then
		return true
	end
	return false
end

local function aimat(c, pos)
	local aim = c.AimDirection
	local has = typeof(aim) == "table"
	local origin = has and aim.Origin
	if typeof(origin) ~= "Vector3" then
		local r = getRoot(LP.Character)
		origin = r and r.Position
	end
	if not origin or (pos - origin).Magnitude < 0.1 then return end
	local dir = (pos - origin).Unit
	if has then
		aim.TargetPosition = pos
		aim.Direction = dir
	end
	c.TargetPosition = pos
	local flat = Vector3.new(dir.X, 0, dir.Z)
	if flat.Magnitude > 0 then c.KickDirection = flat.Unit end
end

local function edit(c, phase)
	if type(c) ~= "table" or not S.on or c == S.proto then return nil end
	if S.powerOn and type(c.MaximumChargeSeconds) == "number" then
		c.ChargeSeconds = c.MaximumChargeSeconds
	end
	if not isshot(c) then return nil end
	local g = enemyGoal()
	if not g then return nil end
	local p = pointOn(g, spotSide(g))
	local previewPhase = phase == "Start" or phase == "Update" or phase == "Charge" or phase == "ChargeStart" or phase == "KickStart"
	if previewPhase and S.chaos then
		-- Aim intermediate updates along the moving camera; final commands use the goal.
		local cam = WS.CurrentCamera
		if cam then
			local direction = cam.CFrame.LookVector
			local origin = typeof(c.AimDirection) == "table" and c.AimDirection.Origin
			if typeof(origin) ~= "Vector3" then
				local root = getRoot(LP.Character)
				origin = root and root.Position
			end
			if origin then aimat(c, origin + direction * 300) end
		end
	else
		aimat(c, p)
	end
	S.aims += 1
	if (phase == "Start" or phase == "Update") and os.clock() - S.chargeAt > 0.1 then
		S.shots += 1
	end
	S.snapPos = p
	if phase == "Release" or phase == "Send" or phase == "Shoot" or phase == "Kick" or phase == "Fire" or phase == "Trigger" then
		S.chargeAt = 0
		S.shooting = false
		S.snapUntil = os.clock() + CFG.SnapTime
		-- Set the direction synchronously before the original shot is sent.
		local cam = WS.CurrentCamera
		if S.snapOn and cam then
			local eye = cam.CFrame.Position
			if (p - eye).Magnitude > 0.5 then cam.CFrame = CFrame.lookAt(eye, p) end
			if S.wasChaos then cam.FieldOfView = S.camFov or 70; S.wasChaos = false end
		end
	else
		S.chargeAt = os.clock()
	end
	refresh()
	return p
end

-- =====================================================================
--  HOOK
-- =====================================================================
local function install()
	local proto = S.proto
	if not proto or S.hooked then return end
	local any = false
	for _, name in ipairs({ "Send", "Start", "Update", "Release", "Charge", "ChargeStart", "ChargeEnd", "Shoot", "Kick", "KickStart", "KickEnd", "Fire", "Trigger" }) do
		local og = proto[name]
		if typeof(og) == "function" and not S.orig[name] then
			local wrapped = function(c, ...)
				local target = nil
				if typeof(c) == "table" and c ~= proto then
					local ok, res = pcall(edit, c, name)
					if ok then target = res end
				end
				
				return og(c, ...)
			end
			proto[name] = wrapped
			S.orig[name] = og
			any = true
		end
	end
	S.hooked = any
end

local function refreshMods()
	local proto = mod("Modules", "Actions", "ActionRemoteProtocol")
	if proto ~= S.proto then
		S.proto = proto
		S.orig = {}
		S.hooked = false
	end
	if not S.cmds then S.cmds = mod("Modules", "Actions", "ActionCommands") end
	if not S.shoot then S.shoot = mod("Client", "Gameplay", "Actions", "Shoot") end
	if not S.teams then
		S.teams = mod("Client", "Gameplay", "ActorTeams") or mod("Modules", "Gameplay", "ActorTeams") or mod("Client", "ActorTeams")
	end
	if not S.match then
		S.match = mod("Modules", "Gameplay", "MatchSettings") or mod("Modules", "Match", "MatchSettings")
	end
	scanGoals()
	install()
end

-- every time a kick/shoot animation start playing, snap the camera to the goal too
-- (works even when the game change its remote / protocol names)
local function bindAnim()
	local char = LP.Character
	if not char or S.animChar == char then return end
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	S.animChar = char
	table.insert(S.conns, hum.AnimationPlayed:Connect(function(track)
		local ok, nm = pcall(function() return track.Animation and track.Animation.Name or "" end)
		if not ok or type(nm) ~= "string" then return end
		local low = nm:lower()
		if S.on and S.snapOn and (low:find("kick") or low:find("shoot") or low:find("shot")) then
			local g = enemyGoal()
			if g then
				S.snapPos = pointOn(g, spotSide(g))
				S.snapUntil = os.clock() + CFG.SnapTime
				S.chargeAt = 0
			end
		end
	end))
end

-- =====================================================================
--  CAMERA : snaps onto the goal by itself while the shot is charging
--           and for a split second after it leaves your foot
-- =====================================================================
RUN:BindToRenderStep("GoalSnipeCam", Enum.RenderPriority.Camera.Value + 1, function()
	local cam = WS.CurrentCamera
	if not cam then return end
	if not S.camFov then S.camFov = cam.FieldOfView end
	local now = os.clock()
	local pos = nil
	if S.lock then
		local g = enemyGoal()
		if g then pos = pointOn(g, spotSide(g)) end
	elseif S.on and S.snapOn and now < S.snapUntil then
		pos = S.snapPos
		if not pos then
			local g = enemyGoal()
			if g then pos = pointOn(g, spotSide(g)) end
		end
	end
	if pos then
		-- the shot is on: freeze the chaos and stare at the goal
		local eye = cam.CFrame.Position
		if (pos - eye).Magnitude > 0.5 then
			cam.CFrame = CFrame.lookAt(eye, pos)
		end
		if S.wasChaos then
			cam.FieldOfView = S.camFov or 70
			S.wasChaos = false
		end
		return
	end
	-- Use the game's charging state: idle and UI clicks never start the effect.
	local charging = false
	if S.on and S.chaos and S.shoot and type(S.shoot.IsCharging) == "function" then
		local ok, value = pcall(S.shoot.IsCharging)
		charging = ok and value == true
	end
	if not charging then
		if S.wasChaos then
			cam.FieldOfView = S.camFov or 70
			S.wasChaos = false
		end
		return
	end
	S.wasChaos = true
	-- ===== BALLISTIC CAMERA : orbit + random look + roll + zoom, remixed ~60x a second =====
	local root = getRoot(LP.Character)
	local base = root and (root.Position + Vector3.new(0, 3, 0)) or cam.CFrame.Position
	local a1, a2 = now * 31.0, now * 23.0
	local orbit = Vector3.new(
		math.cos(a1) * (9 + 5 * math.noise(now * 19.0, 1.3)),
		math.sin(a2) * 7 + 2,
		math.sin(a1 * 1.37) * (9 + 5 * math.noise(now * 17.0, 5.1))
	)
	local eye = base + orbit
	local dir = Vector3.new(
		math.noise(now * 67.3, 0.11),
		math.noise(now * 71.9, 3.37) * 1.5,
		math.noise(now * 63.1, 7.77)
	)
	if dir.Magnitude < 1e-3 then dir = Vector3.new(1, 0, 0) end
	dir = dir.Unit
	cam.CFrame = CFrame.lookAt(eye, eye + dir * 40) * CFrame.Angles(0, 0, now * 71.0)
	cam.FieldOfView = math.clamp((S.camFov or 70) + 38 * math.abs(math.noise(now * 43.0, 2.2)), 20, 120)
end)

-- =====================================================================
--  UI
-- =====================================================================
local gui = Instance.new("ScreenGui")
gui.Name = "GoalSnipeUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 60
gui.IgnoreGuiInset = true
gui.Parent = LP:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.new(0, 228, 0, 0)
panel.AutomaticSize = Enum.AutomaticSize.Y
panel.Position = UDim2.new(0, 12, 0, 100)
panel.BackgroundColor3 = Color3.fromRGB(14, 18, 24)
panel.BackgroundTransparency = 0.06
panel.BorderSizePixel = 0
panel.Active = true
panel.Parent = gui

local pc = Instance.new("UICorner")
pc.CornerRadius = UDim.new(0, 12)
pc.Parent = panel
local ps = Instance.new("UIStroke")
ps.Color = Color3.fromRGB(255, 210, 80)
ps.Thickness = 1.5
ps.Transparency = 0.3
ps.Parent = panel
local pp = Instance.new("UIPadding")
pp.PaddingTop = UDim.new(0, 8)
pp.PaddingBottom = UDim.new(0, 10)
pp.PaddingLeft = UDim.new(0, 10)
pp.PaddingRight = UDim.new(0, 10)
pp.Parent = panel
local list = Instance.new("UIListLayout")
list.Padding = UDim.new(0, 6)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Parent = panel

local function newRow(order, height)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, height)
	row.BackgroundTransparency = 1
	row.LayoutOrder = order
	row.Parent = panel
	return row
end

local function makeButton(parent, text, size, pos, bg, textSize)
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = bg or Color3.fromRGB(30, 38, 48)
	b.BorderSizePixel = 0
	b.TextColor3 = Color3.fromRGB(240, 245, 250)
	b.TextSize = textSize or 12
	b.Font = Enum.Font.GothamBold
	b.Text = text
	b.AutoButtonColor = true
	b.Parent = parent
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 8)
	c.Parent = b
	return b
end

local titleRow = newRow(1, 24)
titleRow.Active = true
local titleLbl = Instance.new("TextLabel")
titleLbl.Size = UDim2.new(0.58, 0, 1, 0)
titleLbl.BackgroundTransparency = 1
titleLbl.Text = "BALLISTIC v1"
titleLbl.TextColor3 = Color3.fromRGB(255, 215, 90)
titleLbl.Font = Enum.Font.GothamBlack
titleLbl.TextSize = 15
titleLbl.TextXAlignment = Enum.TextXAlignment.Left
titleLbl.Parent = titleRow
local statusLbl = Instance.new("TextLabel")
statusLbl.Size = UDim2.new(0.42, 0, 1, 0)
statusLbl.Position = UDim2.new(0.58, 0, 0, 0)
statusLbl.BackgroundTransparency = 1
statusLbl.Text = "READY"
statusLbl.TextColor3 = Color3.fromRGB(160, 170, 180)
statusLbl.Font = Enum.Font.GothamBold
statusLbl.TextSize = 11
statusLbl.TextXAlignment = Enum.TextXAlignment.Right
statusLbl.Parent = titleRow

local rowA = newRow(2, 34)
local aimBtn = makeButton(rowA, "AIM: ON", UDim2.new(1, -80, 1, 0), UDim2.fromOffset(0, 0), nil, 12)
local spotBtn = makeButton(rowA, "SPOT: AUTO", UDim2.fromOffset(74, 34), UDim2.new(1, -74, 0, 0), nil, 11)

local rowB = newRow(3, 32)
local snapBtn = makeButton(rowB, "CAM SNAP: ON", UDim2.new(0.5, -3, 1, 0), UDim2.fromOffset(0, 0), nil, 11)
local pwrBtn = makeButton(rowB, "POWER: ON", UDim2.new(0.5, -3, 1, 0), UDim2.new(0.5, 3, 0, 0), nil, 11)

local rowC = newRow(4, 24)
local goalLbl = Instance.new("TextLabel")
goalLbl.Size = UDim2.new(1, 0, 1, 0)
goalLbl.BackgroundTransparency = 1
goalLbl.TextColor3 = Color3.fromRGB(160, 210, 180)
goalLbl.Font = Enum.Font.GothamBold
goalLbl.TextSize = 11
goalLbl.Text = "GOAL: detecting team"
goalLbl.Parent = rowC

local rowE = newRow(6, 30)
local chaosBtn = makeButton(rowE, "BALLISTIC CAM: ON [K]", UDim2.new(1, 0, 1, 0), UDim2.fromOffset(0, 0), Color3.fromRGB(92, 40, 150), 11)
chaosBtn.MouseButton1Click:Connect(function()
	S.chaos = not S.chaos
	refresh()
end)

local tipLbl = Instance.new("TextLabel")
tipLbl.Size = UDim2.new(1, 0, 0, 28)
tipLbl.LayoutOrder = 7
tipLbl.BackgroundTransparency = 1
tipLbl.TextWrapped = true
tipLbl.TextColor3 = Color3.fromRGB(150, 165, 180)
tipLbl.Font = Enum.Font.Gotham
tipLbl.TextSize = 11
tipLbl.TextXAlignment = Enum.TextXAlignment.Left
tipLbl.Parent = panel

local dragging, dragStart, startPos
titleRow.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPos = panel.Position
	end
end)
UIS.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local d = input.Position - dragStart
		panel.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
	end
end)
UIS.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = false
	end
end)

local goalText = "GOAL: ..."
local goalColor = Color3.fromRGB(26, 46, 56)

local noteToken = 0
refresh = function()
	if not gui or not gui.Parent then return end
	aimBtn.Text = S.on and "AIM: ON" or "AIM: OFF"
	aimBtn.BackgroundColor3 = S.on and Color3.fromRGB(34, 150, 92) or Color3.fromRGB(30, 38, 48)
	snapBtn.Text = S.snapOn and "CAM SNAP: ON" or "CAM SNAP: OFF"
	snapBtn.BackgroundColor3 = S.snapOn and Color3.fromRGB(40, 90, 150) or Color3.fromRGB(30, 38, 48)
	pwrBtn.Text = S.powerOn and "POWER: ON" or "POWER: OFF"
	pwrBtn.BackgroundColor3 = S.powerOn and Color3.fromRGB(40, 90, 150) or Color3.fromRGB(30, 38, 48)
	chaosBtn.Text = S.chaos and ("BALLISTIC CAM: ON [" .. CFG.ChaosKey.Name .. "]") or ("BALLISTIC CAM: OFF [" .. CFG.ChaosKey.Name .. "]")
	chaosBtn.BackgroundColor3 = S.chaos and Color3.fromRGB(110, 50, 170) or Color3.fromRGB(30, 38, 48)
	spotBtn.Text = "SPOT: " .. SPOTS[S.spot]
	local side = S.roundSide
	if side then
		local how = S.roundSrc
		goalText = "SHOT INTO " .. side:upper() .. " GOAL  (" .. how .. ")"
		goalColor = Color3.fromRGB(26, 60, 46)
	else
		goalText = "GOAL: ... waiting for teams"
		goalColor = Color3.fromRGB(60, 46, 26)
	end
	goalLbl.Text = goalText
	statusLbl.Text = S.hooked and ("ON · " .. S.shots) or "WAITING"
	statusLbl.TextColor3 = S.hooked and Color3.fromRGB(120, 255, 170) or Color3.fromRGB(255, 180, 90)
	if S.note then
		tipLbl.Text = S.note
	elseif S.hooked then
		tipLbl.Text = "charging: ballistic · release: goal snap · shots " .. S.shots .. " · " .. CFG.ChaosKey.Name .. " cam"
	else
		tipLbl.Text = "waiting for ActionRemoteProtocol module..."
	end
end

note = function(text)
	S.note = text
	noteToken += 1
	local mine = noteToken
	refresh()
	task.delay(3.5, function()
		if mine == noteToken then S.note = nil refresh() end
	end)
end

aimBtn.MouseButton1Click:Connect(function()
	S.on = not S.on
	if not S.on then S.snapUntil = 0 S.chargeAt = 0 end
	refresh()
end)
snapBtn.MouseButton1Click:Connect(function()
	S.snapOn = not S.snapOn
	refresh()
end)
pwrBtn.MouseButton1Click:Connect(function()
	S.powerOn = not S.powerOn
	refresh()
end)
spotBtn.MouseButton1Click:Connect(function()
	S.spot = (S.spot % #SPOTS) + 1
	refresh()
end)

table.insert(S.conns, UIS.InputBegan:Connect(function(input, gp)
	if gp or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
	if input.KeyCode == CFG.ToggleKey then
		S.on = not S.on
		if not S.on then S.snapUntil = 0 S.chargeAt = 0 end
		refresh()
	elseif input.KeyCode == CFG.ChaosKey then
		S.chaos = not S.chaos
		refresh()
	end
end))
table.insert(S.conns, UIS.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == CFG.LockKey then
		S.lock = false
	end
end))

-- every time you spawn, re-lock which goal is the enemy's for that round
table.insert(S.conns, LP.CharacterAdded:Connect(function()
	S.roundSide = nil
	S.roundSrc = ""
	lockRoundGoal()
	bindAnim()
end))
if LP.Character then
	task.spawn(lockRoundGoal)
end

-- watchdog: re-find modules, goals, team and redraw the panel
local wd = 0
table.insert(S.conns, RUN.Heartbeat:Connect(function(dt)
	wd += dt
	if wd >= 0.5 then
		wd = 0
		refreshMods()
		bindAnim()
		enemyGoal()
		refresh()
	end
end))

function S.Destroy()
	for name, og in pairs(S.orig) do
		if S.proto then pcall(function() S.proto[name] = og end) end
	end
	S.orig = {}
	local cam0 = WS.CurrentCamera
	if cam0 and S.camFov then pcall(function() cam0.FieldOfView = S.camFov end) end
	pcall(RUN.UnbindFromRenderStep, RUN, "GoalSnipeCam")
	for _, c in ipairs(S.conns) do pcall(function() c:Disconnect() end) end
	table.clear(S.conns)
	if gui then pcall(function() gui:Destroy() end) gui = nil end
	if getgenv and getgenv().GoalSnipe == S then getgenv().GoalSnipe = nil end
end

getgenv().GoalSnipe = S
refreshMods()
refresh()
print("[BALLISTIC v1] loaded. Camera go wild, snap to the goal on every shot. X aim, B goal, K ballistic cam, C lock.")
