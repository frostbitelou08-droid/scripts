local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local env = getgenv and getgenv() or _G
if type(env.IllegalPanelStop) == "function" then pcall(env.IllegalPanelStop) end
if type(env.IllegalDodgeStop) == "function" then pcall(env.IllegalDodgeStop) end

local gui = Instance.new("ScreenGui")
gui.Name = "IllegalStaminaPanel"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(220, 310)
panel.Position = UDim2.fromOffset(20, 160)
panel.BackgroundColor3 = Color3.fromRGB(25, 28, 38)
panel.Parent = gui
Instance.new("UICorner", panel)
local versionBox = Instance.new("TextLabel")
versionBox.Size = UDim2.fromOffset(48, 30)
versionBox.Position = UDim2.new(0, 0, 0, -35)
versionBox.BackgroundColor3 = Color3.fromRGB(48, 55, 72)
versionBox.TextColor3 = Color3.new(1, 1, 1)
versionBox.TextSize = 20
versionBox.Text = "27"
versionBox.Parent = panel
Instance.new("UICorner", versionBox)

local function makeButton(text, y)
	local button = Instance.new("TextButton")
	button.Size = UDim2.new(1, -16, 0, 46)
	button.Position = UDim2.fromOffset(8, y)
	button.BackgroundColor3 = Color3.fromRGB(48, 55, 72)
	button.TextColor3 = Color3.new(1, 1, 1)
	button.TextSize = 16
	button.Text = text
	button.Parent = panel
	Instance.new("UICorner", button)
	return button
end

local playButton = Instance.new("TextLabel")
playButton.Size = UDim2.new(1, -16, 0, 46)
playButton.Position = UDim2.fromOffset(8, 8)
playButton.BackgroundTransparency = 1
playButton.TextColor3 = Color3.new(1, 1, 1)
playButton.TextSize = 16
playButton.Text = "Auto Play: starting"
playButton.Parent = panel
local goalButton = makeButton("Goal: AUTO", 60)
local makeWayButton = makeButton("MAKE WAY: OFF", 112)
local stopButton = makeButton("UNEXECUTE [H]", 164)
local speedButton = makeButton("SPEED: ON", 210)
local speedEnabled = true
speedButton.Activated:Connect(function()
	speedEnabled = not speedEnabled
	speedButton.Text = speedEnabled and "SPEED: ON" or "SPEED: OFF"
end)
local speedStatus = Instance.new("TextLabel")
speedStatus.Position = UDim2.fromOffset(8, 258)
speedStatus.Size = UDim2.new(1, -16, 0, 20)
speedStatus.BackgroundTransparency = 1
speedStatus.TextColor3 = Color3.new(1, 1, 1)
speedStatus.TextSize = 12
speedStatus.Text = "Speed: waiting"
speedStatus.Parent = panel
local curveStatus = Instance.new("TextLabel")
curveStatus.Position = UDim2.fromOffset(8, 278)
curveStatus.Size = UDim2.new(1, -16, 0, 32)
curveStatus.BackgroundTransparency = 1
curveStatus.TextColor3 = Color3.new(1, 1, 1)
curveStatus.TextSize = 12
curveStatus.TextWrapped = true
curveStatus.Text = "Curve: waiting for shot"
curveStatus.Parent = panel
local makeWay = false
makeWayButton.Activated:Connect(function()
	makeWay = not makeWay
	makeWayButton.Text = makeWay and "MAKE WAY: ON" or "MAKE WAY: OFF"
end)
local invertGoal = false
goalButton.Activated:Connect(function()
	invertGoal = not invertGoal
	goalButton.Text = invertGoal and "Goal: SWAPPED" or "Goal: AUTO"
end)
local keyConnection
local alive, enabled, sprint = true, false, nil
local sourceName = "FrostPanel_Stamina"

local function getSprint()
	local client = RS:FindFirstChild("Client")
	local gameplay = client and client:FindFirstChild("Gameplay")
	local plr = gameplay and gameplay:FindFirstChild("Player")
	local module = plr and plr:FindFirstChild("Sprint")
	if not module or not module:IsA("ModuleScript") then return nil end
	local ok, result = pcall(require, module)
	if ok and type(result) == "table" and type(result.SetUnlimitedStamina) == "function" then
		return result
	end
	return nil
end

local function setStamina(on)
	if not sprint then sprint = getSprint() end
	if not sprint then return false end
	local ok, result = pcall(sprint.SetUnlimitedStamina, sourceName, on)
	return ok and result ~= false
end

-- Close-range opponent attack detection, based on the game's replicated Ball events.
local RunService = game:GetService("RunService")
local playing = false
local dodgeEnabled, dodge, controls, slide, teams, hitboxes, attackConnection = false, nil, nil, nil, nil, nil, nil
local attackEvents, attacks, passCharges = {}, {}, {}
local lastDodge = 0
local pickupGuardUntil, lastPickupServerTime, previousBallOwner = 0, 0, nil
local possessionSince = 0
local prepareForSlideDodge

local function getModule(path)
	local node = RS
	for part in string.gmatch(path, "[^.]+") do
		node = node and node:FindFirstChild(part)
	end
	if not node or not node:IsA("ModuleScript") then return nil end
	local ok, result = pcall(require, node)
	return ok and type(result) == "table" and result or nil
end

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function isOpponent(other)
	if not other or other == player then return false end
	if teams and type(teams.GetActorTeamName) == "function" then
		local ok1, mine = pcall(teams.GetActorTeamName, player)
		local ok2, theirs = pcall(teams.GetActorTeamName, other)
		if ok1 and ok2 and mine and theirs then return mine ~= theirs end
	end
	if player.Team and other.Team then return player.Team ~= other.Team end
	return false -- Do not trigger when teams cannot be identified.
end

local function connectAttacks()
	local remotes = RS:FindFirstChild("Remotes")
	local folder = remotes and remotes:FindFirstChild("Ball")
	if not folder then return false end
	for _, remote in ipairs(folder:GetChildren()) do
		if remote.Name ~= "State" and (remote:IsA("RemoteEvent") or remote:IsA("UnreliableRemoteEvent")) then
			local connection = remote.OnClientEvent:Connect(function(kind, userId, ...)
				if not (dodgeEnabled or playing) or type(userId) ~= "number" then return end
				local other = Players:GetPlayerByUserId(userId)
				if not isOpponent(other) or type(kind) ~= "string" then return end
				if kind == "KickChargeCanceled" or kind == "KickReleased" then passCharges[other] = nil end
				if kind == "KickChargeStarted" then passCharges[other] = nil end
				local passing = false
				local passDirection
				for i = 1, select("#", ...) do
					local value = select(i, ...)
					if type(value) == "string" then
						local label = value:lower()
						if label:find("pass", 1, true) or label:find("lob", 1, true) then passing = true end
					elseif typeof(value) == "Vector3" and value.Magnitude > 0.95 and value.Magnitude < 1.05 then
						local direction = flat(value)
						if direction.Magnitude > 0.1 then passDirection = direction.Unit end
					end
				end
				local kindLower = kind:lower()
				local passStart = (kind == "KickChargeStarted" or kind == "KickChargeUpdated")
					or ((kindLower:find("pass", 1, true) or kindLower:find("lob", 1, true))
						and (kindLower:find("start", 1, true) or kindLower:find("charg", 1, true)))
				if passStart and (passing or passCharges[other] ~= nil or kindLower:find("pass", 1, true) or kindLower:find("lob", 1, true)) then
					local signal = passCharges[other] or {}
					signal.seen = workspace:GetServerTimeNow()
					signal.direction = passDirection or signal.direction
					passCharges[other] = signal
					attacks[other] = nil
					return
				end
				if kind == "KickChargeCanceled" then
					attacks[other] = nil
					return
				end
				if kind ~= "TackleStarted" and kind ~= "KickChargeStarted"
					and kind ~= "KickChargeUpdated" and kind ~= "KickReleased" then return end
				local now = workspace:GetServerTimeNow()
				local entry = attacks[other] or {}
				if kind == "TackleStarted" or kind == "KickChargeStarted" then entry = {} end
				entry.kind = kind == "TackleStarted" and "slide" or "kick"
				entry.seen = now
				entry.started = entry.started or now
				if kind == "KickChargeStarted" then entry.chargeStarted = now end
				if kind == "KickChargeUpdated" and not entry.chargeStarted then entry.chargeStarted = now end
				if kind == "KickReleased" then
					entry.releasedAt = now
					entry.chargeDuration = entry.chargeStarted and (now - entry.chargeStarted) or nil
				end
				if kind == "TackleStarted" then entry.direction = nil end
				for i = 1, select("#", ...) do
					local value = select(i, ...)
					if typeof(value) == "Vector3" and value.Magnitude > 0.95 and value.Magnitude < 1.05 then
						local direction = flat(value)
						if direction.Magnitude > 0.01 then entry.direction = direction.Unit end
					elseif kind == "TackleStarted" and type(value) == "number" and math.abs(value - now) < 3 then
						entry.started = value
					end
				end
				attacks[other] = entry
			end)
			table.insert(attackEvents, connection)
		end
	end
	return #attackEvents > 0
end

local function getDodgeModules()
	dodge = dodge or getModule("Client.Gameplay.Actions.Dodge")
	controls = controls or getModule("Modules.Gameplay.Controls")
	slide = slide or getModule("Modules.Actions.SlideTackle")
	teams = teams or getModule("Client.Gameplay.ActorTeams")
	hitboxes = hitboxes or getModule("Modules.Gameplay.HitboxSettings")
	if not (dodge and controls and slide and teams) then return false end
	if type(dodge.HandleInputBegan) ~= "function" or type(controls.CreateInput) ~= "function"
		or type(controls.IsAvailable) ~= "function" then return false end
	if #attackEvents == 0 then connectAttacks() end
	return true
end

-- Slide timing from akiradv/scriptsroblox, adapted to this panel's existing event tracking.
local IS_M = {}
local IS_Slide = { delay = 0, active = 0, total = 0, travel = 0, dashDistance = 0, dashSeconds = 0, reachMax = 0, ready = false }
local IS_BoxHalf = 0
local IS_Slides = setmetatable({}, {__mode = "k"})
local IS_Flat = flat
local IS_Tune = {QualifyPadding = 5, ContactPadding = 1.2, CloseNow = 2, ScanRange = 44, InterceptSteps = 12, FireLead = 0.10, FireGrace = 0.06, RearAim = 0.55, RearBehind = 0.20}
local function IS_Finite(n)
	return type(n) == "number" and n == n and math.abs(n) < math.huge
end
local function IS_LoadSlide()
    local tackle = IS_M.SlideTackle
    if type(tackle) ~= "table" then return false end
    if type(tackle.GetSlidingUntil) ~= "function" then return false end
    if type(tackle.GetTravel) ~= "function" then return false end
    local constants = tackle.Constants
    if type(constants) ~= "table" then return false end
    local delay = constants.HitboxDelaySeconds
    local active = constants.HitboxSeconds
    local total = constants.TotalMotionSeconds
    local travel = constants.Distance
    local dashDistance = constants.StartupDashDistance
    local dashSeconds = constants.StartupDashSeconds
    if not (IS_Finite(delay) and IS_Finite(active) and IS_Finite(total)
        and IS_Finite(travel) and IS_Finite(dashDistance) and IS_Finite(dashSeconds)) then
        return false
    end
    if dashSeconds <= 0 or total <= dashSeconds or dashDistance <= 0 then return false end
    local box = IS_M.Hitboxes and IS_M.Hitboxes.SlideTackle
    if type(box) ~= "table" or typeof(box.Size) ~= "Vector3" then return false end
    IS_Slide.delay = delay
    IS_Slide.active = active
    IS_Slide.total = total
    IS_Slide.travel = travel
    IS_Slide.dashDistance = dashDistance
    IS_Slide.dashSeconds = dashSeconds
    local reachMax = constants.TargetReachMaximumStuds
    if IS_Finite(reachMax) and reachMax > 0 then
        IS_Slide.reachMax = reachMax
    end
    IS_BoxHalf = math.max(box.Size.X, box.Size.Z) * 0.5
    IS_Slide.ready = true
    return true
end

local function IS_SlideAge(character, now)
    local ok, untilTime = pcall(IS_M.SlideTackle.GetSlidingUntil, character)
    if not (ok and IS_Finite(untilTime)) then return nil end
    return now - (untilTime - IS_Slide.total)
end

local function IS_TravelAt(age)
    if age <= 0 then return 0 end
    local ok, value = pcall(IS_M.SlideTackle.GetTravel, age)
    if ok and IS_Finite(value) then return value end
    local dashSpeed = IS_Slide.dashDistance / IS_Slide.dashSeconds
    if age <= IS_Slide.dashSeconds then return dashSpeed * age end
    local rest = math.max(0, IS_Slide.travel - IS_Slide.dashDistance)
    local restTime = IS_Slide.total - IS_Slide.dashSeconds
    return IS_Slide.dashDistance + rest * math.clamp((age - IS_Slide.dashSeconds) / restTime, 0, 1)
end

local function IS_SlideThreat(hrp, entry, now, lead)
    local root, character = entry.root, entry.character
    local qualify = IS_BoxHalf + IS_Tune.QualifyPadding
    local contact = IS_BoxHalf + IS_Tune.ContactPadding
    local windowStart = IS_Slide.delay
    local windowEnd = IS_Slide.delay + IS_Slide.active
    local offset = IS_Flat(hrp.Position - root.Position)
    local distance = offset.Magnitude
    if distance > IS_Tune.ScanRange or distance < 0.05 then return nil end

    local age = IS_SlideAge(character, now)
    local direction
    local record = IS_Slides[character]
    if record and now - record.seen < 2.5 then
        local packetAge = now - record.started
        if not age or packetAge < age then age = packetAge end
        direction = record.direction
    end
    if not age or age < -0.06 or age > windowEnd + IS_Tune.FireGrace then return nil end
    if not direction then
        local look = IS_Flat(root.CFrame.LookVector)
        if look.Magnitude > 0.01 then direction = look.Unit end
    end
    if not direction then return nil end

    local myVelocity = IS_Flat(hrp.AssemblyLinearVelocity)
    local travelNow = IS_TravelAt(age)
    local from = math.max(age, windowStart)
    local contactAt, closestAt, closest = nil, nil, distance
    local steps = IS_Tune.InterceptSteps
    for index = 0, steps do
        local moment = from + (windowEnd - from) * (index / steps)
        if moment >= age then
            local advance = math.max(0, IS_TravelAt(moment) - travelNow)
            local theirPoint = IS_Flat(root.Position + direction * advance)
            local myPoint = IS_Flat(hrp.Position + myVelocity * (moment - age))
            local gap = (myPoint - theirPoint).Magnitude
            if gap < closest then
                closest, closestAt = gap, moment
            end
            if contactAt == nil and gap <= contact then
                contactAt = moment
            end
        end
    end

    local alreadyOnTop = distance <= contact + IS_Tune.CloseNow
    if distance <= contact then
        contactAt = math.max(age, windowStart)
        if closestAt == nil then closestAt = contactAt end
    end

    local target = contactAt
    if target == nil and closestAt ~= nil and closest <= qualify then
        target = closestAt
    end

    local rear = false
    if target == nil and IS_Slide.reachMax > 0 and distance <= IS_Slide.reachMax then
        local heading = myVelocity
        if heading.Magnitude < 2 then heading = IS_Flat(hrp.CFrame.LookVector) end
        if heading.Magnitude > 0.01 then
            local trailing = offset.Unit:Dot(heading.Unit)
            local aim = direction:Dot(offset.Unit)
            if trailing >= IS_Tune.RearBehind and aim >= IS_Tune.RearAim then
                target = math.max(age, windowStart)
                rear = true
            end
        end
    end

    if target == nil then return nil end
    if age > target + IS_Tune.FireGrace and not alreadyOnTop and not rear then return nil end

    local fireAt = math.max(0, target - lead)
    if alreadyOnTop or rear then fireAt = 0 end

    return { root = root, kind = "SLIDE", fireAt = fireAt, score = target }
end


local function dodgeTick()
	if not (dodgeEnabled or playing) or os.clock() - lastDodge < 0.4 or os.clock() < pickupGuardUntil then return end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then return end
	if type(dodge.IsDribbling) == "function" then
		local ok, active = pcall(dodge.IsDribbling)
		if ok and active then return end
	end
	local now = workspace:GetServerTimeNow()
	IS_M.SlideTackle, IS_M.Hitboxes = slide, hitboxes
	if not IS_Slide.ready then pcall(IS_LoadSlide) end
	local slideConstants = slide.Constants
	if type(slide.GetSlidingUntil) == "function" and type(slideConstants) == "table"
		and type(slideConstants.TotalMotionSeconds) == "number" then
		for _, other in ipairs(Players:GetPlayers()) do
			local r = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
			if r and isOpponent(other) and (r.Position - root.Position).Magnitude <= 44 then
				local ok, untilTime = pcall(slide.GetSlidingUntil, other.Character)
				if ok and type(untilTime) == "number" then
					local started = untilTime - slideConstants.TotalMotionSeconds
					local age = now - started
					if age >= -0.06 and age <= slideConstants.TotalMotionSeconds + 0.06 then
						local entry = attacks[other]
						if not entry or entry.kind ~= "slide" or math.abs(entry.started - started) > 0.15 then
							entry = {kind = "slide", started = started}
							attacks[other] = entry
						end
						entry.seen = now
					end
				end
			end
		end
	end
	for other, attack in pairs(attacks) do
		local otherRoot = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
		if not otherRoot or not isOpponent(other) or now - attack.seen > 1.0 then
			attacks[other] = nil
		else
			local offset = flat(root.Position - otherRoot.Position)
			local distance = offset.Magnitude
			local direction = attack.direction or flat(otherRoot.CFrame.LookVector)
			if direction.Magnitude > 0.01 then direction = direction.Unit end
			local facing = distance > 0.01 and direction:Dot(offset.Unit) or 1
			local danger = false
			if attack.kind == "kick" then
				-- Ignore short taps; time charge from the first observed charge event.
				local charge = attack.chargeDuration or (attack.chargeStarted and now - attack.chargeStarted)
				local fresh = not attack.releasedAt or now - attack.releasedAt <= 0.35
				-- If the start event was missed, allow a nearby released kick.
				local charged = charge and charge >= 0.225 or (charge == nil and attack.releasedAt ~= nil)
				danger = fresh and charged and distance <= 8 and facing >= 0.55
			elseif attack.kind == "slide" and IS_Slide.ready then
				IS_Slides[other.Character] = attack
				local threat = IS_SlideThreat(root, {root = otherRoot, character = other.Character}, now, IS_Tune.FireLead)
				danger = threat ~= nil and os.clock() >= threat.fireAt
			end
			local prePickupAttack = playing and previousBallOwner == player.UserId
				and type(attack.started) == "number" and attack.started <= lastPickupServerTime
			if danger and not attack.fired and not prePickupAttack then
				local ok, available = pcall(controls.IsAvailable, "Dribble")
				if ok and available then
					local made, input = pcall(controls.CreateInput, "Dribble")
					if made and input then
						if type(input) == "table" and input.UserInputState == nil then
							pcall(function() input.UserInputState = Enum.UserInputState.Begin end)
						end
						local fired = pcall(dodge.HandleInputBegan, input, false)
						if fired then
							lastDodge = os.clock()
							attack.fired = true
						end
					end
				end
			end
		end
	end
end


-- Simple field movement. Only target the opposing goal when team identity is known.
local controllers, moveChar = nil, nil
local lastMove = 0
local lastContestJump = 0
local autoJumpEnabled = false -- Temporary isolation test for unexpected dribbles.
local nextFreeJump = os.clock() + math.random(6, 11)
local recovering = {}
local jukeUntil, jukeDirection = 0, nil
local passSeen = {}
local feintStart, nextFeint, feintSide = 0, 0, 1
local vimOk, vim = pcall(game.GetService, game, "VirtualInputManager")
local jumpHeld, jumpMethod = false, nil
local function releaseJump()
	if not jumpHeld then return end
	if jumpMethod == "executor" then pcall(keyrelease, 0x20)
	elseif jumpMethod == "virtual" and vimOk and vim then
		pcall(function() vim:SendKeyEvent(false, Enum.KeyCode.Space, false, game) end)
	end
	jumpHeld, jumpMethod = false, nil
end
local function contestJump(humanoid, deliberate, holdTime)
	if (not autoJumpEnabled and not deliberate) or jumpHeld then return end
	local ok = false
	if type(keypress) == "function" and type(keyrelease) == "function" then

		ok = pcall(keypress, 0x20)
		if ok then jumpMethod = "executor" end
	elseif vimOk and vim then

		ok = pcall(function() vim:SendKeyEvent(true, Enum.KeyCode.Space, false, game) end)
		if ok then jumpMethod = "virtual" end
	end
	if ok then jumpHeld = true; task.delay(holdTime or 0.08, releaseJump)
	else humanoid.Jump = true end
end
local renderMoveConnection, simulationMoveConnection

local ownedMove

local sprintHeld, sprintMethod, lastSprintRefresh = false, nil, 0
local function autoSprint(on)
	local now = os.clock()
	if on then
		if sprintHeld and now - lastSprintRefresh < 1 then return end
		local ok = false
		if (not sprintHeld or sprintMethod == "executor")
			and type(keypress) == "function" and type(keyrelease) == "function" then

			ok = pcall(keypress, 0x10)
			if ok then sprintMethod = "executor" end
		end
		if not ok and (not sprintHeld or sprintMethod == "virtual") and vimOk and vim then

			ok = pcall(function() vim:SendKeyEvent(true, Enum.KeyCode.LeftShift, false, game) end)
			if ok then sprintMethod = "virtual" end
		end
		if ok then sprintHeld = true; lastSprintRefresh = now end
	elseif sprintHeld then
		if sprintMethod == "executor" then pcall(keyrelease, 0x10)
		elseif sprintMethod == "virtual" and vimOk and vim then
			pcall(function() vim:SendKeyEvent(false, Enum.KeyCode.LeftShift, false, game) end)
		end
		sprintHeld, sprintMethod, lastSprintRefresh = false, nil, 0
	end
end
local function stopMoving()
	autoSprint(false)
	if moveChar and ownedMove and controllers and type(controllers.GetMoveCommand) == "function" then
		local ok, current = pcall(controllers.GetMoveCommand, moveChar)
		if ok and typeof(current) == "Vector3" and (current - ownedMove).Magnitude < 0.05 then
			pcall(controllers.SetMoveCommand, moveChar, Vector3.zero)
		end
	end
	moveChar, ownedMove = nil, nil
end

local function teamName(character)
	if teams and type(teams.GetCharacterTeamName) == "function" then
		local ok, name = pcall(teams.GetCharacterTeamName, character)
		if ok and type(name) == "string" then
			local low = name:lower():gsub("%s+", "")
			if low == "team1" then return "Team1" end
			if low == "team2" then return "Team2" end
		end
	end
	if teams and type(teams.GetActorTeamName) == "function" then
		local ok, name = pcall(teams.GetActorTeamName, player)
		if ok and type(name) == "string" then
			local low = name:lower():gsub("%s+", "")
			if low == "team1" then return "Team1" end
			if low == "team2" then return "Team2" end
		end
	end
	return nil
end

local function opposingGoal(character, lowAim)
	local mine = teamName(character)
	if not mine then return nil end
	local map = workspace:FindFirstChild("Map")
	local data = map and map:FindFirstChild("Data")
	local targetSide = mine == "Team1" and "Team2" or "Team1"
	if invertGoal then targetSide = targetSide == "Team1" and "Team2" or "Team1" end
	local side = data and data:FindFirstChild(targetSide)
	local goal = side and side:FindFirstChild("Goal")
	if not goal then return nil end
	if goal:IsA("BasePart") then
		return lowAim and (goal.CFrame * CFrame.new(0, -goal.Size.Y * 0.22, 0)).Position or goal.Position, goal.CFrame, goal.Size
	end
	if goal:IsA("Model") then
		local cf, size = goal:GetBoundingBox()
		return lowAim and (cf * CFrame.new(0, -size.Y * 0.22, 0)).Position or cf.Position, cf, size
	end
	return nil
end

-- Use game state for possession. Inputs are attempted only when exposed by the game.
local renderer, shootClient, tackleInput
local lastTackle, nextShot, shotToken = 0, 0, 0
local chargingShot, shotInput, shotCameraFov = false, nil, nil
local shotStarted, shotSnapUntil = 0, 0
local shotSpinTime = 0.35
local shotAimTarget
local flickBackDirection
local shotRunDirection
local shotFinalizing = false
local shotIsLob = false
local shotIsCurve = false
local curveHeld, curveMethod = false, nil
local curveDirection, curveSweepUntil = 1, 0
local curveLogging, curveSawL, curveSawO, curveMoves = false, false, false, 0
local curveSnapRestore
local curveInputBegan = UIS.InputBegan:Connect(function(input)
	if not curveLogging then return end
	if input.KeyCode == Enum.KeyCode.L then curveSawL = true end
	if input.KeyCode == Enum.KeyCode.O then curveSawO = true end
end)
local curveInputChanged = UIS.InputChanged:Connect(function(input)
	if curveLogging and input.UserInputType == Enum.UserInputType.MouseMovement then curveMoves += 1 end
end)
local shotPhase = "idle"
local shotProtocolUntil = 0
local lastPickupJump = -100
local pickupRunUntil, pickupRunDirection = 0, nil
local shotHeld, shotMethod = false, nil
local lobPowerRestore
local shotKeyCode, shotVirtualKey = 0x4F, Enum.KeyCode.O
local ignoreAutoOUntil = 0
local function releaseMouse()
	if not shotHeld then return end
	if shotMethod == "executor" then pcall(keyrelease, shotKeyCode)
	elseif shotMethod == "virtual" and vimOk and vim then
		pcall(function() vim:SendKeyEvent(false, shotVirtualKey, false, game) end)
	end
	shotHeld, shotMethod = false, nil
end
local flickHeld, flickMethod = false, nil
local function releaseFlick()
	if not flickHeld then return end
	if flickMethod == "executor" then pcall(keyrelease, 0x51)
	elseif flickMethod == "virtual" and vimOk and vim then
		pcall(function() vim:SendKeyEvent(false, Enum.KeyCode.Q, false, game) end)
	end
	flickHeld, flickMethod = false, nil
end
local cameraConnection

local function releaseCurve()
	if not curveHeld then return end
	if curveMethod == "executor" then pcall(keyrelease, 0x4C)
	elseif curveMethod == "virtual" and vimOk and vim then
		pcall(function() vim:SendKeyEvent(false, Enum.KeyCode.L, false, game) end)
	end
	curveHeld, curveMethod, curveSweepUntil = false, nil, 0
end

local function finishShotVisual()
	if curveLogging then
		curveLogging = false
		curveStatus.Text = "Curve seen: L " .. tostring(curveSawL) .. " | O " .. tostring(curveSawO) .. " | mouse " .. tostring(curveMoves)
	end
	if curveSnapRestore then
		if env.GoalSnipe == curveSnapRestore.instance then curveSnapRestore.instance.snapOn = curveSnapRestore.value end
		curveSnapRestore = nil
	end
	if lobPowerRestore then
		if env.GoalSnipe == lobPowerRestore.instance then lobPowerRestore.instance.powerOn = lobPowerRestore.value end
		lobPowerRestore = nil
	end
	releaseFlick()
	releaseMouse()
	releaseCurve()
	chargingShot = false
	shotPhase = "idle"
	shotIsLob = false
	shotIsCurve = false
	shotRunDirection = nil
	flickBackDirection = nil
	local cam = workspace.CurrentCamera
	if cam and shotCameraFov then cam.FieldOfView = shotCameraFov end
	shotCameraFov = nil
end

local function ballInfo()
	if not renderer then renderer = getModule("Client.Gameplay.Ball.Renderer") end
	if not renderer or type(renderer.GetOwnedUserId) ~= "function" then return nil, nil, false end
	local ok, owner = pcall(renderer.GetOwnedUserId)
	if not ok then return nil, nil, false end
	local position
	if owner then
		local holder = Players:GetPlayerByUserId(owner)
		local holderRoot = holder and holder.Character and holder.Character:FindFirstChild("HumanoidRootPart")
		if holderRoot then position = holderRoot.Position end
	end
	if not position and type(renderer.GetAuthoritativeMovementState) == "function" then
		local success, state = pcall(renderer.GetAuthoritativeMovementState)
		if success and type(state) == "table" and typeof(state.Position) == "Vector3" then
			position = state.Position
		end
	end
	return owner, position, position ~= nil
end

local matchSettings
local function isGoalkeeper(actor)
	if not actor or not actor.Character then return false end
	matchSettings = matchSettings or getModule("Modules.Gameplay.MatchSettings")
	if not matchSettings or type(matchSettings.IsGoalkeeperCharacter) ~= "function" then return false end
	local ok, result = pcall(matchSettings.IsGoalkeeperCharacter, actor.Character)
	return ok and result == true
end

local function makeInput(action)
	if not controls or type(controls.CreateInput) ~= "function" then return nil end
	if type(controls.IsAvailable) == "function" then
		local ok, available = pcall(controls.IsAvailable, action)
		if not ok or not available then return nil end
	end
	local ok, input = pcall(controls.CreateInput, action)
	if ok and input then return input end
	return nil
end

local function fireDodge(onPickup)
	if not dodge or type(dodge.HandleInputBegan) ~= "function" or (not onPickup and os.clock() - lastDodge < 0.4) then return end
	local input = makeInput("Dribble")
	if not input then return end
	if type(input) == "table" and input.UserInputState == nil then
		pcall(function() input.UserInputState = Enum.UserInputState.Begin end)
	end
	local ok = pcall(dodge.HandleInputBegan, input, false)
	if ok then lastDodge = os.clock() end
end

local tackleHeld, tackleMethod = false, nil
local function releaseTackle()
	if not tackleHeld then return end
	if tackleMethod == "executor" then pcall(keyrelease, 0x45)
	elseif tackleMethod == "virtual" and vimOk and vim then
		pcall(function() vim:SendKeyEvent(false, Enum.KeyCode.E, false, game) end)
	end
	tackleHeld, tackleMethod = false, nil
end
prepareForSlideDodge = function()
	if chargingShot then
		shotToken += 1
		finishShotVisual()
		nextShot = os.clock() + 0.7
	end
	if tackleHeld then releaseTackle() end
end
local function opponentDodging(other)
	local character = other and other.Character
	if not character then return false end
	for _, obj in ipairs({other, character}) do
		for _, name in ipairs({"Dodging", "IsDodging"}) do
			if obj:GetAttribute(name) == true then return true end
		end
	end
	local hum = character:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if animator then
		local ok, tracks = pcall(animator.GetPlayingAnimationTracks, animator)
		if ok then
			for _, track in ipairs(tracks) do
				local anim = track.Animation
				local name = ((anim and anim.Name) or track.Name or ""):lower()
				local movementLoop = name:find("idle", 1, true) or name:find("walk", 1, true)
					or name:find("run", 1, true) or track.Looped
				if not movementLoop and (name:find("dodge", 1, true) or name:find("dribble", 1, true)) then return true end
			end
		end
	end
	return false
end

local function tryTackle(targetPlayer)
	if shotHeld or chargingShot or (targetPlayer and opponentDodging(targetPlayer)) then return false end
	if dodge and type(dodge.IsDribbling) == "function" then
		local ok, active = pcall(dodge.IsDribbling)
		if ok and active then return true end
	end
	if os.clock() - lastDodge < 0.65 then return true end
	if os.clock() - lastTackle < 1.2 then return true end
	local ok = false
	if type(keypress) == "function" and type(keyrelease) == "function" then

		ok = pcall(keypress, 0x45)
		if ok then tackleMethod = "executor" end
	elseif vimOk and vim then

		ok = pcall(function() vim:SendKeyEvent(true, Enum.KeyCode.E, false, game) end)
		if ok then tackleMethod = "virtual" end
	end
	if not ok then return false end
	tackleHeld = true
	lastTackle = os.clock()
	task.delay(0.12, releaseTackle)
	return true
end

local lastDefensiveKick, nextDefensiveChoice = 0, 0
local function tryDefensiveKick()
	if chargingShot or shotHeld or os.clock() - lastDefensiveKick < 1.4 or os.clock() - lastDodge < 0.65 then return false end
	if dodge and type(dodge.IsDribbling) == "function" then
		local ok, active = pcall(dodge.IsDribbling)
		if ok and active then return false end
	end
	local ok = false
	shotKeyCode, shotVirtualKey = 0x4F, Enum.KeyCode.O
	ignoreAutoOUntil = os.clock() + 0.25
	if type(keypress) == "function" and type(keyrelease) == "function" then

		ok = pcall(keypress, 0x4F)
		if ok then shotMethod = "executor" end
	elseif vimOk and vim then

		ok = pcall(function() vim:SendKeyEvent(true, Enum.KeyCode.O, false, game) end)
		if ok then shotMethod = "virtual" end
	end
	if ok then
		shotHeld = true
		lastDefensiveKick = os.clock()
		task.delay(0.8, function() if not chargingShot then releaseMouse() end end)
	end
	return ok
end

-- Choose a moving direction that gives goalkeepers and solid walls room.
local function saferShotRun(character, root, goal)
	local toward = flat(goal - root.Position)
	if toward.Magnitude < 0.1 then return nil end
	local desired = toward.Unit
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignored = {character}
	local keepers = {}
	for _, other in ipairs(Players:GetPlayers()) do
		if other.Character then
			table.insert(ignored, other.Character)
			local r = other.Character:FindFirstChild("HumanoidRootPart")
			if r and isOpponent(other) and isGoalkeeper(other) then table.insert(keepers, r) end
		end
	end
	params.FilterDescendantsInstances = ignored
	local best, bestScore
	for _, angle in ipairs({0, 0.5, -0.5, 1, -1, 1.6, -1.6, 2.3, -2.3, math.pi}) do
		local direction = CFrame.Angles(0, angle, 0):VectorToWorldSpace(desired)
		local score = direction:Dot(desired) * 4
		local hit = workspace:Raycast(root.Position, direction * 12, params)
		if hit and hit.Instance:IsA("BasePart") and hit.Instance.CanCollide and math.abs(hit.Normal.Y) < 0.5 then
			score -= 80 * (1 - math.clamp(hit.Distance / 12, 0, 1))
		end
		for _, keeper in ipairs(keepers) do
			local nowDist = flat(root.Position - keeper.Position).Magnitude
			local futureDist = flat(root.Position + direction * 10 - keeper.Position).Magnitude
			if futureDist < 20 then score -= (20 - futureDist) * 7 end
			if nowDist < 20 then score += (futureDist - nowDist) * 2 end
		end
		if not bestScore or score > bestScore then best, bestScore = direction, score end
	end
	return best
end

local function chooseFlickDirection(character, root, goal)
	local toward = flat(goal - root.Position)
	if toward.Magnitude < 0.1 then return nil end
	local forward = toward.Unit
	local side = Vector3.new(-forward.Z, 0, forward.X)
	local choices = {side, -side}
	if toward.Magnitude < 32 then table.insert(choices, -forward) end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignored = {character}
	for _, other in ipairs(Players:GetPlayers()) do if other.Character then table.insert(ignored, other.Character) end end
	params.FilterDescendantsInstances = ignored
	local best, bestScore
	for _, direction in ipairs(choices) do
		local score = 0
		local hit = workspace:Raycast(root.Position, direction * 10, params)
		if hit and hit.Instance:IsA("BasePart") and hit.Instance.CanCollide and math.abs(hit.Normal.Y) < 0.5 then
			score -= 60 * (1 - math.clamp(hit.Distance / 10, 0, 1))
		end
		for _, other in ipairs(Players:GetPlayers()) do
			local rival = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
			if rival and isOpponent(other) then
				local future = flat(root.Position + direction * 8 - rival.Position).Magnitude
				score += math.min(future, 35) * 0.3
			end
		end
		if not bestScore or score > bestScore then best, bestScore = direction, score end
	end
	return best
end

local function goalSideEscape(character, root, goal, goalSize)
	local mine = teamName(character)
	local data = workspace:FindFirstChild("Map")
	data = data and data:FindFirstChild("Data")
	local ownSide = mine
	if invertGoal and ownSide then ownSide = ownSide == "Team1" and "Team2" or "Team1" end
	local holder = ownSide and data and data:FindFirstChild(ownSide)
	local ownGoal = holder and holder:FindFirstChild("Goal")
	local ownPos
	if ownGoal and ownGoal:IsA("BasePart") then ownPos = ownGoal.Position
	elseif ownGoal and ownGoal:IsA("Model") then ownPos = ownGoal:GetPivot().Position end
	if not ownPos then return nil end
	local axis = flat(goal - ownPos)
	if axis.Magnitude < 1 then return nil end
	axis = axis.Unit
	local offset = flat(root.Position - goal)
	local depth = -offset:Dot(axis)
	local lateral = Vector3.new(-axis.Z, 0, axis.X)
	local width = goalSize and goalSize.X or 20
	if depth < -4 or (depth < 18 and math.abs(offset:Dot(lateral)) > math.max(8, width * 0.4)) then
		local escape = goal - axis * 32
		return Vector3.new(escape.X, root.Position.Y, escape.Z)
	end
	return nil
end

-- Return to the central lane using the line between the actual match goals.
local centerRecovery = false
local function centerLaneTarget(character, root, goal)
	local mine = teamName(character)
	local map = workspace:FindFirstChild("Map")
	local data = map and map:FindFirstChild("Data")
	local ownSide = mine
	if invertGoal and ownSide then ownSide = ownSide == "Team1" and "Team2" or "Team1" end
	local holder = ownSide and data and data:FindFirstChild(ownSide)
	local ownGoal = holder and holder:FindFirstChild("Goal")
	local ownPos
	if ownGoal and ownGoal:IsA("BasePart") then ownPos = ownGoal.Position
	elseif ownGoal and ownGoal:IsA("Model") then ownPos = ownGoal:GetPivot().Position end
	if not ownPos then centerRecovery = false; return nil end
	local field = flat(goal - ownPos)
	local length = field.Magnitude
	if length < 50 then centerRecovery = false; return nil end
	local axis = field.Unit
	local lateral = Vector3.new(-axis.Z, 0, axis.X)
	local relative = flat(root.Position - ownPos)
	local offset = relative:Dot(lateral)
	-- Hysteresis keeps the bot from repeatedly reversing at the edge.
	if centerRecovery then
		if math.abs(offset) < 10 then centerRecovery = false end
	elseif math.abs(offset) > 18 then
		centerRecovery = true
	end
	if not centerRecovery then return nil end
	local progress = math.clamp(relative:Dot(axis) + 8, 0, math.max(0, length - 32))
	local destination = ownPos + axis * progress
	return Vector3.new(destination.X, root.Position.Y, destination.Z)
end

local function tryShot(goal, directShot, useLob, useCurve)
	if chargingShot or shotHeld or os.clock() < nextShot or (not useLob and os.clock() - lastDodge < 0.6) then return false end
	if dodge and type(dodge.IsDribbling) == "function" then
		local ok, active = pcall(dodge.IsDribbling)
		if ok and active then return false end
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root then return false end
	if not directShot then
		flickBackDirection = chooseFlickDirection(character, root, goal)
		if not flickBackDirection then return false end
	end
	shotToken += 1
	local token = shotToken
	shotAimTarget = goal
	env.FrostShotTarget = goal
	chargingShot = true
	shotFinalizing = false
	shotIsLob = useLob == true
	shotIsCurve = useCurve == true
	if type(env.GoalSnipe) == "table" then env.GoalSnipe.chaos = false end
	shotPhase = directShot and "charge" or "flick"
	shotStarted = os.clock()
	local cam = workspace.CurrentCamera
	if cam then shotCameraFov = cam.FieldOfView end
	task.spawn(function()
		local function valid()
			return alive and playing and chargingShot and token == shotToken and player.Character == character
		end
		if not directShot then
			if flickBackDirection then
				local moving = pcall(controllers.SetMoveCommand, character, flickBackDirection)
				if moving then moveChar, ownedMove = character, flickBackDirection; autoSprint(true) end
				task.wait(0.08)
				if not valid() then return end
			end
			local ok = false
			if type(keypress) == "function" and type(keyrelease) == "function" then
				ok = pcall(keypress, 0x51)
				if ok then flickMethod = "executor" end
			elseif vimOk and vim then
				ok = pcall(function() vim:SendKeyEvent(true, Enum.KeyCode.Q, false, game) end)
				if ok then flickMethod = "virtual" end
			end
			if ok then flickHeld = true end
			task.wait(0.117)
			releaseFlick()
			task.wait(0.83)
			if not valid() then return end
			shotPhase = "jump"
			contestJump(humanoid, true, 0.176)
			task.wait(0.05)
			if not valid() then return end
		end
		do
			local currentCamera = workspace.CurrentCamera
			if currentCamera and shotAimTarget then
				local eye = currentCamera.CFrame.Position
				if (shotAimTarget - eye).Magnitude > 0.1 then
					currentCamera.CFrame = CFrame.lookAt(eye, shotAimTarget)
				end
			end
		end
		if useLob and type(env.GoalSnipe) == "table" then
			lobPowerRestore = {instance = env.GoalSnipe, value = env.GoalSnipe.powerOn}
			env.GoalSnipe.powerOn = false
		end
		if useCurve then
			curveSawL, curveSawO, curveMoves, curveLogging = false, false, 0, true
			if type(env.GoalSnipe) == "table" then
				curveSnapRestore = {instance = env.GoalSnipe, value = env.GoalSnipe.snapOn}
				env.GoalSnipe.snapOn = false
			end
			local camera = workspace.CurrentCamera
			local goalCenter = character and opposingGoal(character)
			if camera and goalCenter and shotAimTarget then
				local targetScreen = camera:WorldToViewportPoint(shotAimTarget)
				local centerScreen = camera:WorldToViewportPoint(goalCenter)
				curveDirection = targetScreen.X >= centerScreen.X and 1 or -1
			end
			local curveOk = false
			if type(keypress) == "function" and type(keyrelease) == "function" then
				curveOk = pcall(keypress, 0x4C)
				if curveOk then curveMethod = "executor" end
			elseif vimOk and vim then
				curveOk = pcall(function() vim:SendKeyEvent(true, Enum.KeyCode.L, false, game) end)
				if curveOk then curveMethod = "virtual" end
			end
			if not curveOk then
				finishShotVisual()
				playButton.Text = "Auto: curve key unavailable"
				nextShot = os.clock() + 1
				return
			end
			curveHeld = true
			task.wait(0.05)
			if not valid() then return end
		end
		local pressed = false
		shotKeyCode = useLob and 0x46 or 0x4F
		shotVirtualKey = useLob and Enum.KeyCode.F or Enum.KeyCode.O
		ignoreAutoOUntil = os.clock() + 0.25
		if type(keypress) == "function" and type(keyrelease) == "function" then
			pressed = pcall(keypress, shotKeyCode)
			if pressed then shotMethod = "executor" end
		elseif vimOk and vim then
			pressed = pcall(function() vim:SendKeyEvent(true, shotVirtualKey, false, game) end)
			if pressed then shotMethod = "virtual" end
		end
		if not pressed then finishShotVisual(); nextShot = os.clock() + 1; return end
		shotHeld = true
		shotPhase = "charge"
		shotStarted = os.clock()
		if useCurve then curveSweepUntil = shotStarted + 0.3 end
		local holdTime = useCurve and 0.52 or 0.85
		if useLob then
			local r = character:FindFirstChild("HumanoidRootPart")
			local distance = r and shotAimTarget and flat(shotAimTarget - r.Position).Magnitude or 58
			holdTime = math.clamp(0.18 + distance * 0.0055, 0.22, 1.0)
		end
		local snapLead = (useLob or useCurve) and 0.1 or 0.5
		shotSpinTime = math.max(0.05, holdTime - snapLead)
		task.wait(shotSpinTime)
		if not valid() then return end
		shotFinalizing = true
		shotPhase = "snap"
		shotSnapUntil = os.clock() + 0.4
		-- The ballistic helper controls the shot aim and final camera snap.
		-- Hold the goal-facing view through the final part of the charge.
		task.wait(snapLead)
		if not valid() then return end
		shotProtocolUntil = os.clock() + 0.4
		releaseMouse()
		local finishedTarget = shotAimTarget
		task.delay(0.6, function() if env.FrostShotTarget == finishedTarget then env.FrostShotTarget = nil end end)
		nextShot = os.clock() + 1.5
		finishShotVisual()
	end)
	return true
end

local cameraBindName = "IllegalPanelShotCamera"
RunService:BindToRenderStep(cameraBindName, Enum.RenderPriority.Camera.Value + 2, function()
	if not alive or not playing or not chargingShot or (shotPhase ~= "charge" and shotPhase ~= "snap") then return end
	if shotPhase == "charge" and shotIsCurve and curveHeld and os.clock() < curveSweepUntil then
		local moved = false
		if type(mousemoverel) == "function" then moved = pcall(mousemoverel, curveDirection * 4, 0) end
		if not moved and vimOk and vim then
			pcall(function()
				local pos = UIS:GetMouseLocation()
				vim:SendMouseMoveEvent(pos.X + curveDirection * 4, pos.Y, game)
			end)
		end
	end
	local camera = workspace.CurrentCamera
	local character = player.Character
	local target = character and opposingGoal(character)
	if not camera or not target then return end
	local eye = camera.CFrame.Position
	if (target - eye).Magnitude < 0.1 then return end
	local aim = CFrame.lookAt(eye, target)
	if shotPhase == "charge" and shotIsCurve then
		-- Leave camera input free while the mouse sweep is being applied.
	elseif shotPhase == "charge" then
		local t = math.clamp((os.clock() - shotStarted) / shotSpinTime, 0, 1)
		camera.CFrame = aim * CFrame.Angles(0, t * math.pi * 2, 0)
	else
		camera.CFrame = aim
	end
end)

local function playTick()
	if not playing or os.clock() - lastMove < 0.05 then return end
	lastMove = os.clock()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then stopMoving(); return end
	if UIS:GetFocusedTextBox() or UIS:IsKeyDown(Enum.KeyCode.W) or UIS:IsKeyDown(Enum.KeyCode.A)
		or UIS:IsKeyDown(Enum.KeyCode.S) or UIS:IsKeyDown(Enum.KeyCode.D) then
		stopMoving()
		return
	end
	local goal, goalFrame, goalSize = opposingGoal(character)
	if not goal then stopMoving(); playButton.Text = "Auto: waiting for team"; return end
	if chargingShot then
		local direction = saferShotRun(character, root, goal)
		if shotPhase == "flick" and flickBackDirection then direction = flickBackDirection end
		local owner, ball, known = ballInfo()
		if shotPhase ~= "flick" and known and not owner and ball then
			local towardBall = flat(ball - root.Position)
			if towardBall.Magnitude > 1.5 and towardBall.Magnitude < 24 then
				local blended = towardBall.Unit * 0.8 + (direction or towardBall.Unit) * 0.2
				if blended.Magnitude > 0.01 then direction = blended.Unit end
			end
		end
		if direction then
			if shotRunDirection and shotPhase ~= "flick" then
				local smooth = shotRunDirection:Lerp(direction, 0.15)
				if smooth.Magnitude > 0.01 then direction = smooth.Unit end
			end
			shotRunDirection = direction
			local ok = pcall(controllers.SetMoveCommand, character, direction)
			if ok then moveChar, ownedMove = character, direction; autoSprint(true) end
		end
		playButton.Text = "Auto: " .. string.upper(shotPhase)
		return
	end
	if pickupRunDirection and os.clock() < pickupRunUntil then
		local ok = pcall(controllers.SetMoveCommand, character, pickupRunDirection)
		if ok then moveChar, ownedMove = character, pickupRunDirection; autoSprint(true) end
		playButton.Text = "Auto: PICKUP JUMP"
		return
	end
	local owner, ball, known = ballInfo()
	if not known then stopMoving(); playButton.Text = "Auto: waiting for ball"; return end
	local holder = owner and Players:GetPlayerByUserId(owner)
	local carrying = owner == player.UserId
	local enemyHas = holder and isOpponent(holder)
	local teammateHas = false
	if holder and holder ~= player and teams and type(teams.GetActorTeamName) == "function" then
		local okMine, mine = pcall(teams.GetActorTeamName, player)
		local okOther, theirs = pcall(teams.GetActorTeamName, holder)
		teammateHas = okMine and okOther and mine ~= nil and mine == theirs
	elseif holder and holder ~= player and player.Team and holder.Team then
		teammateHas = player.Team == holder.Team
	end
	if holder and holder ~= player and not enemyHas and not teammateHas then
		stopMoving(); playButton.Text = "Auto: unknown ball owner"; return
	end
	if shotHeld and not chargingShot and (not enemyHas or opponentDodging(holder)) then releaseMouse() end
	local goalVector = flat(goal - root.Position)
	local forward = goalVector.Magnitude > 0.01 and goalVector.Unit or Vector3.new(0, 0, -1)
	if autoJumpEnabled and carrying and not chargingShot and not shotHeld and goalVector.Magnitude > 50
		and humanoid.FloorMaterial ~= Enum.Material.Air and os.clock() >= nextFreeJump then
		local safe = true
		if dodge and type(dodge.IsDribbling) == "function" then
			local ok, active = pcall(dodge.IsDribbling)
			if ok and active then safe = false end
		end
		for _, other in ipairs(Players:GetPlayers()) do
			local r = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
			if r and isOpponent(other) and flat(r.Position - root.Position).Magnitude < 18 then safe = false; break end
		end
		if safe then contestJump(humanoid) end
		nextFreeJump = os.clock() + math.random(6, 11)
	end
	local target, mode
	local centerTarget = carrying and centerLaneTarget(character, root, goal) or nil
	if not carrying then centerRecovery = false end
	if carrying then
		target, mode = goal, "CARRY"
		local sideEscapeTarget = goalSideEscape(character, root, goal, goalSize)
		local goodAngle = true
		if goalFrame and goalSize then
			local localPos = goalFrame:PointToObjectSpace(root.Position)
			local sideLimit = math.max(2, goalSize.X * 0.5 - 1) + math.max(0, math.abs(localPos.Z) - 8) * 0.4
			goodAngle = math.abs(localPos.X) <= sideLimit and math.abs(localPos.Z) >= 2
		end
		local keeperClose, keeperDiving, keeperInLane = false, false, false
		local keeperDistance = math.huge
		local keeperRootPart = nil
		local opposingNearGoal = false
		local uncertainTeamNearGoal = false
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player and other.Character then
				local rival = other.Character:FindFirstChild("HumanoidRootPart")
				if rival and flat(rival.Position - goal).Magnitude < 32 then
					if isOpponent(other) then opposingNearGoal = true
					elseif not player.Team or not other.Team then uncertainTeamNearGoal = true end
				end
			end
		end
		for _, other in ipairs(Players:GetPlayers()) do
			local c = other.Character
			if c and isOpponent(other) and isGoalkeeper(other) then
				local keeperRoot = c:FindFirstChild("HumanoidRootPart")
				if keeperRoot then
					keeperRootPart = keeperRoot
					keeperDistance = math.min(keeperDistance, flat(keeperRoot.Position - root.Position).Magnitude)
					if math.abs(keeperRoot.CFrame.UpVector.Y) < 0.45 then keeperDiving = true end
				end
				for _, obj in ipairs({other, c}) do
					if obj:GetAttribute("Diving") == true or obj:GetAttribute("IsDiving") == true
						or obj:GetAttribute("Ragdolled") == true then keeperDiving = true end
				end
				local h = c:FindFirstChildOfClass("Humanoid")
				local animator = h and h:FindFirstChildOfClass("Animator")
				if animator then
					local ok, tracks = pcall(animator.GetPlayingAnimationTracks, animator)
					if ok then
						for _, track in ipairs(tracks) do
							local name = ((track.Animation and track.Animation.Name) or track.Name or ""):lower()
							if name:find("dive", 1, true) then keeperDiving = true; break end
						end
					end
				end
			end
		end
		for _, other in ipairs(Players:GetPlayers()) do
			local r = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
			if r and isOpponent(other) and isGoalkeeper(other) and flat(r.Position - root.Position).Magnitude < 26 then
				keeperClose = true
				break
			end
		end
		local verifiedGoalkeeperState = matchSettings and type(matchSettings.IsGoalkeeperCharacter) == "function"
		local missedDive = false
		if keeperDiving and keeperRootPart and keeperDistance > 12 then
			local keeperToPlayer = flat(root.Position - keeperRootPart.Position)
			local keeperVelocity = flat(keeperRootPart.AssemblyLinearVelocity)
			local towardPlayer = keeperToPlayer.Magnitude > 0.1 and keeperVelocity:Dot(keeperToPlayer.Unit) or 0
			missedDive = towardPlayer < 1 or math.abs(keeperRootPart.CFrame.UpVector.Y) < 0.45
		end
		local vacantGoal = verifiedGoalkeeperState and not keeperRootPart and not opposingNearGoal and not uncertainTeamNearGoal
		local urgentLob = missedDive or vacantGoal
		local shotTarget, shotClearance, cornerScore = nil, -math.huge, -math.huge
		if goalFrame and goalSize and goodAngle and goalVector.Magnitude <= 65 and (urgentLob or (goalVector.Magnitude >= 15 and not keeperClose)) then
			for _, corner in ipairs({{-1,1},{1,1},{-1,-1},{1,-1}}) do
				local point = (goalFrame * CFrame.new(goalSize.X * 0.20 * corner[1], goalSize.Y * 0.14 * corner[2], 0)).Position
				local lane = flat(point - root.Position)
				local clearance = math.huge
				if lane.Magnitude > 0.1 then
					for _, other in ipairs(Players:GetPlayers()) do
						local enemy = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
						if enemy and isOpponent(other) then
							local offset = flat(enemy.Position - root.Position)
							local t = offset:Dot(lane) / lane:Dot(lane)
							if t > 0 and t < 1 then
								clearance = math.min(clearance, (offset - lane * t).Magnitude)
							end
						end
					end
					local keeperGap = keeperRootPart and (point - keeperRootPart.Position).Magnitude or 20
					local score = math.min(clearance, 20) + math.min(keeperGap, 35) * 0.6
					if score > cornerScore then shotTarget, shotClearance, cornerScore = point, clearance, score end
				end
			end
		end
		local useLob = false
		local keeperAway = keeperRootPart and flat(keeperRootPart.Position - goal).Magnitude > 32
		local openGoal = shotTarget and not opposingNearGoal and not uncertainTeamNearGoal and shotClearance >= 5
		local useCurve = shotTarget and (urgentLob or openGoal)
		local nearestDefender = math.huge
		local flickThreat = false
		for _, opponent in ipairs(Players:GetPlayers()) do
			local rival = opponent.Character and opponent.Character:FindFirstChild("HumanoidRootPart")
			if rival and isOpponent(opponent) then
				local offset = flat(rival.Position - root.Position)
				local distance = offset.Magnitude
				nearestDefender = math.min(nearestDefender, distance)
				local velocity = flat(rival.AssemblyLinearVelocity - root.AssemblyLinearVelocity)
				local predicted = (offset + velocity * 0.8).Magnitude
				local safetyRange = isGoalkeeper(opponent) and 26 or 20
				if distance < safetyRange or predicted < safetyRange then flickThreat = true end
			end
		end
		local directShot = useCurve or openGoal or (shotTarget and flickThreat and shotClearance >= 7 and goalVector.Magnitude <= 55)
		local heldFor = possessionSince > 0 and os.clock() - possessionSince or 0
		local pressured = nearestDefender < 25
		local requiredClearance = (pressured or heldFor > 2.5) and 4 or 6
		local readyToShoot = urgentLob or openGoal or (heldFor >= (pressured and 0.35 or 0.9) and goodAngle and shotClearance >= requiredClearance)
		local flickSafe = shotTarget and not keeperDiving and not keeperClose and not flickThreat
			and goalVector.Magnitude >= 48 and shotClearance >= requiredClearance
		if not makeWay and not sideEscapeTarget and shotTarget and readyToShoot and (directShot or flickSafe) and not chargingShot then
			if tryShot(shotTarget, directShot, useLob, useCurve) then
				local direction = flickBackDirection or saferShotRun(character, root, goal)
				shotRunDirection = direction
				if direction then
					local ok = pcall(controllers.SetMoveCommand, character, direction)
					if ok then moveChar, ownedMove = character, direction; autoSprint(true) end
				end
				playButton.Text = useCurve and "Auto: CURVE" or (directShot and "Auto: SHOOT" or "Auto: FLICK")
				return
			else
				mode = "NO SHOT CONTROL"
			end
		elseif not goodAngle then
			mode = "FIND ANGLE"
		end
		if (goalVector.Magnitude < 44 or keeperClose) and not keeperDiving and not chargingShot then
			target = root.Position - forward * 14
			mode = "MAKE SPACE"
		elseif not goodAngle and goalVector.Magnitude < 85 and goalFrame then
			-- Move toward the center rather than continue along the sideline.
			local towardCenter = flat(goal - root.Position)
			if towardCenter.Magnitude > 0.1 then
				target = root.Position + towardCenter.Unit * math.min(14, math.max(5, towardCenter.Magnitude - 38))
				mode = "FIND ANGLE"
			end
		end
		if makeWay then
			local threat, threatDistance = nil, math.huge
			for _, opponent in ipairs(Players:GetPlayers()) do
				local rival = opponent.Character and opponent.Character:FindFirstChild("HumanoidRootPart")
				if rival and isOpponent(opponent) then
					local d = flat(rival.Position - root.Position).Magnitude
					if d < threatDistance then threat, threatDistance = rival, d end
				end
			end
			local side = Vector3.new(-forward.Z, 0, forward.X)
			if threat and side:Dot(flat(threat.Position - root.Position)) > 0 then side = -side end
			local advance = threat and threatDistance < 22 and -forward * 0.6 or forward
			local move = advance + side * (threat and threatDistance < 30 and 0.8 or 0.15)
			if move.Magnitude > 0.1 then target = root.Position + move.Unit * 14 end
			mode = "MAKE WAY TEST"
		end
		if sideEscapeTarget and not chargingShot then
			target = sideEscapeTarget
			mode = "LEAVE GOAL SIDE"
		end
		if centerTarget then
			target, mode = centerTarget, "RETURN CENTER"
		end
	elseif teammateHas then
		local toGoal = flat(goal - ball)
		local attackDir = toGoal.Magnitude > 0.01 and toGoal.Unit or forward
		local lateral = Vector3.new(-attackDir.Z, 0, attackDir.X)
		local left, right = ball + attackDir * 10 + lateral * 12, ball + attackDir * 10 - lateral * 12
		local leftScore, rightScore = math.huge, math.huge
		for _, other in ipairs(Players:GetPlayers()) do
			local r = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
			if r and isOpponent(other) then
				leftScore = math.min(leftScore, flat(r.Position - left).Magnitude)
				rightScore = math.min(rightScore, flat(r.Position - right).Magnitude)
			end
		end
		target, mode = leftScore >= rightScore and left or right, "OPEN"
	elseif enemyHas and isGoalkeeper(holder) then
		local nearest, distance = nil, math.huge
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= holder and isOpponent(other) and not isGoalkeeper(other) then
				local r = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
				if r then
					local d = flat(r.Position - root.Position).Magnitude
					if d < distance then nearest, distance = r, d end
				end
			end
		end
		target, mode = nearest and nearest.Position or root.Position, nearest and "MARK PLAYER" or "WAIT FOR PLAYER"
	else
		target, mode = ball, enemyHas and "DEFEND" or "CHASE"
		if not owner and flat(ball - root.Position).Magnitude < 14 then
			local nearestOpponent, nearestDistance = nil, math.huge
			for _, other in ipairs(Players:GetPlayers()) do
				local r = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
				if r and isOpponent(other) then
					local distance = flat(r.Position - ball).Magnitude
					if distance < nearestDistance then nearestOpponent, nearestDistance = other, distance end
				end
			end
			if nearestOpponent and nearestDistance < 12 then
				local rivalRoot = nearestOpponent.Character and nearestOpponent.Character:FindFirstChild("HumanoidRootPart")
				local rivalOffset = rivalRoot and flat(rivalRoot.Position - root.Position)
				local face = flat(root.CFrame.LookVector)
				local relative = rivalRoot and flat(rivalRoot.AssemblyLinearVelocity - root.AssemblyLinearVelocity) or Vector3.zero
				local predicted = rivalOffset and (rivalOffset + relative * 0.25)
				local myDistance = flat(ball - root.Position).Magnitude
				if rivalOffset and predicted and rivalOffset.Magnitude < 8 and predicted.Magnitude < 7
					and predicted.Magnitude > 0.1 and myDistance <= nearestDistance + 5
					and face.Magnitude > 0.1 and face.Unit:Dot(predicted.Unit) > 0.65
					and not opponentDodging(nearestOpponent) and os.clock() - lastTackle >= 1.2 then
					tryTackle(nearestOpponent)
					mode = "CONTEST: SLIDE"
				elseif autoJumpEnabled and os.clock() - lastContestJump > 1 then
					contestJump(humanoid)
					lastContestJump = os.clock()
					mode = "CONTEST: JUMP"
				end
			end
		end
		local interceptPoint
		local signal = enemyHas and passCharges[holder]
		if signal and workspace:GetServerTimeNow() - signal.seen < 0.8 then
			local holderRoot = holder.Character and holder.Character:FindFirstChild("HumanoidRootPart")
			if holderRoot then
				local direction = signal.direction or flat(holderRoot.CFrame.LookVector)
				if direction.Magnitude > 0.1 then
					direction = direction.Unit
					local along = flat(root.Position - holderRoot.Position):Dot(direction)
					local point = holderRoot.Position + direction * math.clamp(along, 4, 12)
					if flat(point - root.Position).Magnitude <= 18 and along >= 0 then
						interceptPoint = point
					end
				end
			end
		end
		if interceptPoint then
			target, mode = interceptPoint, "INTERCEPT PASS"
			if autoJumpEnabled and flat(interceptPoint - root.Position).Magnitude <= 6
				and humanoid.FloorMaterial ~= Enum.Material.Air and os.clock() - lastContestJump > 0.9 then
				contestJump(humanoid)
				lastContestJump = os.clock()
			end
		elseif enemyHas and opponentDodging(holder) then
			mode = "WAIT: OPPONENT DODGE"
			if shotHeld and not chargingShot then releaseMouse() end
		elseif enemyHas and flat(ball - root.Position).Magnitude <= 7 and os.clock() >= nextDefensiveChoice then
			local toward = flat(ball - root.Position)
			local facing = flat(root.CFrame.LookVector)
			local holderRoot = holder and holder.Character and holder.Character:FindFirstChild("HumanoidRootPart")
			local relative = holderRoot and flat(holderRoot.AssemblyLinearVelocity - root.AssemblyLinearVelocity) or Vector3.zero
			local predicted = toward + relative * 0.25
			local holderHumanoid = holder and holder.Character and holder.Character:FindFirstChildOfClass("Humanoid")
			local state = holderHumanoid and holderHumanoid:GetState()
			local down = state == Enum.HumanoidStateType.Ragdoll or state == Enum.HumanoidStateType.FallingDown
			if down then recovering[holder] = os.clock() end
			local justRecovered = recovering[holder] and not down and os.clock() - recovering[holder] < 0.6
			local closeAndFacing = holderRoot ~= nil and toward.Magnitude <= 4.0 and predicted.Magnitude <= 4.5
				and toward.Magnitude > 0.01 and predicted.Magnitude > 0.01
				and facing.Magnitude > 0.01 and facing.Unit:Dot(predicted.Unit) > 0.75
			local stationary = holderRoot ~= nil and flat(holderRoot.AssemblyLinearVelocity).Magnitude < 1.2
			local slideAge = os.clock() - lastTackle
			local slideCooling = slideAge < 1.2
			nextDefensiveChoice = os.clock() + 0.12
			if shotHeld then
				mode = "DEFEND: CHARGING"
			elseif closeAndFacing and not down and ((slideCooling and slideAge >= 0.22) or justRecovered) then
				if tryDefensiveKick() then mode = "DEFEND: KICK" end
			elseif not slideCooling then
				if not tryTackle(holder) then mode = "DEFEND: NO TACKLE" end
			end
		end
	end
	playButton.Text = "Auto: " .. mode
	local dodgeUnavailable = false
	if controls and type(controls.IsAvailable) == "function" then
		local ok, available = pcall(controls.IsAvailable, "Dribble")
		dodgeUnavailable = ok and available == false
	end
	if controls and type(controls.GetCooldownRemaining) == "function" then
		local ok, remaining = pcall(controls.GetCooldownRemaining, "Dribble")
		if ok and type(remaining) == "number" and remaining > 0.05 then dodgeUnavailable = true end
	end
	if dodgeUnavailable and IS_Slide.ready then
		local serverNow = workspace:GetServerTimeNow()
		for other, attack in pairs(attacks) do
			local enemy = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
			if attack.kind == "slide" and enemy and isOpponent(other) then
				IS_Slides[other.Character] = attack
				local ok, threat = pcall(IS_SlideThreat, root, {root = enemy, character = other.Character}, serverNow, IS_Tune.FireLead)
				if ok and threat then
					local direction = attack.direction or flat(enemy.AssemblyLinearVelocity)
					if direction.Magnitude < 0.1 then direction = flat(enemy.CFrame.LookVector) end
					if direction.Magnitude > 0.1 then
						direction = direction.Unit
						local side = Vector3.new(-direction.Z, 0, direction.X)
						local offset = flat(root.Position - enemy.Position)
						if side:Dot(offset) < 0 then side = -side end
						local sideMove = side + forward * 0.2
						if sideMove.Magnitude > 0.01 then
							local cmd = sideMove.Unit
							local moved = pcall(controllers.SetMoveCommand, character, cmd)
							if moved then moveChar, ownedMove = character, cmd; autoSprint(true) end
							playButton.Text = "Auto: SLIDE ESCAPE"
							return
						end
					end
				end
			end
		end
	end
	if carrying and not chargingShot and not centerTarget then
		for _, other in ipairs(Players:GetPlayers()) do
			local rival = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
			if rival and isOpponent(other) then
				local offset = flat(rival.Position - root.Position)
				local distance = offset.Magnitude
				local along = offset:Dot(forward)
				if distance < 14 and along > 1 then
					passSeen[other] = true
				elseif passSeen[other] and distance < 12 and along < -0.5 and os.clock() >= jukeUntil then
					local side = Vector3.new(-forward.Z, 0, forward.X)
					local leftPoint = root.Position + (forward + side) * 5
					local rightPoint = root.Position + (forward - side) * 5
					local leftSpace, rightSpace = math.huge, math.huge
					for _, p in ipairs(Players:GetPlayers()) do
						local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
						if r and isOpponent(p) then
							leftSpace = math.min(leftSpace, flat(r.Position - leftPoint).Magnitude)
							rightSpace = math.min(rightSpace, flat(r.Position - rightPoint).Magnitude)
						end
					end
					local chosen = leftSpace >= rightSpace and side or -side
					local cut = forward * 0.7 + chosen
					if cut.Magnitude > 0.01 then jukeDirection, jukeUntil = cut.Unit, os.clock() + 0.45 end
					passSeen[other] = nil
				elseif distance >= 18 then
					passSeen[other] = nil
				end
			else
				passSeen[other] = nil
			end
		end
	else
		table.clear(passSeen)
	end
	if carrying and not chargingShot then
		local now, serverNow = os.clock(), workspace:GetServerTimeNow()
		if now >= jukeUntil then
			jukeDirection = nil
			local motion = flat(root.AssemblyLinearVelocity)
			local forwardDir = motion.Magnitude > 2 and motion.Unit or forward
			for other, attack in pairs(attacks) do
				local enemyRoot = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
				if enemyRoot and isOpponent(other) and attack.kind == "kick" and attack.releasedAt
					and serverNow - attack.releasedAt < 0.35 then
					local offset = flat(enemyRoot.Position - root.Position)
					if offset.Magnitude > 0.1 and offset.Magnitude < 12 and forwardDir:Dot(offset.Unit) < -0.15 then
						local side = Vector3.new(-forwardDir.Z, 0, forwardDir.X)
						if side:Dot(offset) > 0 then side = -side end
						local combined = forwardDir + side * 0.85
						if combined.Magnitude > 0.01 then
							jukeDirection, jukeUntil = combined.Unit, now + 0.3
						end
						break
					end
				end
			end
		end
		if jukeDirection and now < jukeUntil then
			local ok = pcall(controllers.SetMoveCommand, character, jukeDirection)
			if ok then moveChar, ownedMove = character, jukeDirection; autoSprint(true) end
			playButton.Text = "Auto: JUKE"
			return
		end
	else
		jukeUntil, jukeDirection = 0, nil
	end
	if not chargingShot then
		local nowServer = workspace:GetServerTimeNow()
		for other, attack in pairs(attacks) do
			local threat = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
			if attack.kind == "slide" and threat and isOpponent(other)
				and nowServer - attack.seen < 0.65 and other.UserId % 2 == 0 then
				local offset = flat(root.Position - threat.Position)
				local velocity = flat(threat.AssemblyLinearVelocity - root.AssemblyLinearVelocity)
				if offset.Magnitude < 16 and velocity.Magnitude > 2 then
					local t = math.clamp(offset:Dot(velocity) / velocity:Dot(velocity), 0, 0.45)
					if t > 0 and (offset - velocity * t).Magnitude < 6 then
						local side = Vector3.new(-velocity.Z, 0, velocity.X).Unit
						if side:Dot(offset) < 0 then side = -side end
						local ok = pcall(controllers.SetMoveCommand, character, side)
						if ok then moveChar, ownedMove = character, side; autoSprint(true) end
						playButton.Text = "Auto: EVADE"
						return
					end
				end
			end
		end
	end

	local delta = flat(target - root.Position)
	local stopDistance = teammateHas and 4 or (carrying and 2 or (enemyHas and 1.5 or 3))
	if delta.Magnitude <= stopDistance then stopMoving(); return end

	-- Feint briefly, then cut away when carrying near a defender.
	local desired = delta.Unit

	local nearest = math.huge
	if carrying then
		for _, other in ipairs(Players:GetPlayers()) do
			local r = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
			if r and isOpponent(other) then
				local offset = flat(r.Position - root.Position)
				if offset.Magnitude > 0.01 and desired:Dot(offset.Unit) > 0.1 then
					nearest = math.min(nearest, offset.Magnitude)
				end
			end
		end
	end
	local now = os.clock()
	local dodgeCooling = false
	if controls and type(controls.GetCooldownRemaining) == "function" then
		local ok, remaining = pcall(controls.GetCooldownRemaining, "Dribble")
		dodgeCooling = ok and type(remaining) == "number" and remaining > 0.05
	elseif controls and type(controls.IsOnCooldown) == "function" then
		local ok, cooling = pcall(controls.IsOnCooldown, "Dribble")
		dodgeCooling = ok and cooling == true
	end
	local passive = carrying and dodgeCooling and nearest < 15
	if carrying and not centerTarget and nearest < 19 and not passive and now >= nextFeint then
		feintStart, nextFeint = now, now + 2.2 + math.random() * 0.8
		feintSide = math.random(0, 1) == 0 and -1 or 1
	end
	local feint = 0
	if carrying and not centerTarget and not passive and nearest < 20 and feintStart > 0 then
		local age = now - feintStart
		if age < 0.18 then feint = feintSide * 0.8
		elseif age < 0.60 then feint = -feintSide * 1.1 end
	end
	local bestDirection, bestScore = desired, -math.huge
	local wallParams, wallNearby
	if carrying then
		wallParams = RaycastParams.new()
		wallParams.FilterType = Enum.RaycastFilterType.Exclude
		local ignored = {character}
		for _, p in ipairs(Players:GetPlayers()) do
			if p.Character and p.Character ~= character then table.insert(ignored, p.Character) end
		end
		wallParams.FilterDescendantsInstances = ignored
		for _, turn in ipairs({0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4, math.pi}) do
			local direction = CFrame.Angles(0, turn, 0):VectorToWorldSpace(desired)
			local hit = workspace:Raycast(root.Position, direction * 6, wallParams)
			if hit and hit.Instance:IsA("BasePart") and hit.Instance.CanCollide and math.abs(hit.Normal.Y) < 0.5 then
				wallNearby = true
				break
			end
		end
	end

	local weave = 0
	if carrying and not centerTarget and not passive and delta.Magnitude > 18 then
		weave = math.sin(now * 3.2) >= 0 and 0.22 or -0.22
	end
	for _, angle in ipairs({0, 0.22, -0.22, 0.45, -0.45, 0.65, -0.65, 1.05, -1.05, 1.45, -1.45, 2.1, -2.1, math.pi}) do
		local candidate = CFrame.Angles(0, angle, 0):VectorToWorldSpace(desired)
		local sample = root.Position + candidate * 8
		local score = candidate:Dot(desired) * (passive and 1.5 or 5)
		if wallNearby then
			local wallHit = workspace:Raycast(root.Position, candidate * 8, wallParams)
			if wallHit and wallHit.Instance:IsA("BasePart") and wallHit.Instance.CanCollide and math.abs(wallHit.Normal.Y) < 0.5 then
				score -= 35 * (1 - math.clamp(wallHit.Distance / 8, 0, 1))
			end
		end
		if carrying then
			score += feint * angle * 4
			if weave ~= 0 then score -= math.abs(angle - weave) * 1.1 end
		end
		for _, other in ipairs(Players:GetPlayers()) do
			if isOpponent(other) and not (enemyHas and other == holder) then
				local r = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
				if r then
					local projected = r.Position + flat(r.AssemblyLinearVelocity) * 0.3
					local gap = flat(sample - projected).Magnitude
					local currentGap = flat(root.Position - r.Position).Magnitude
					-- Give the goalkeeper space while finding a route back to the middle.
					if centerTarget and isGoalkeeper(other) then
						local safeDistance = 22
						if gap < safeDistance then
							score -= (safeDistance - gap) * 4
						end
						if currentGap < safeDistance then
							score += (gap - currentGap) * 2
						end
					end
					if gap < 14 then
						local weight = passive and 2.5 or 1.6
						if currentGap < 7 then weight += 0.8 end
						score -= (14 - gap) * weight
					end
				end
			end
		end
		if score > bestScore then bestScore, bestDirection = score, candidate end
	end
	if moveChar and moveChar ~= character then stopMoving() end
	local ok = pcall(controllers.SetMoveCommand, character, bestDirection)
	if ok then moveChar, ownedMove = character, bestDirection; autoSprint(true) end
end

local ballisticInstance
local function startAutoplay()
	if ballisticInstance then ballisticInstance.on = true end
	controllers = controllers or getModule("Modules.Characters.CharacterControllers")
	teams = teams or getModule("Client.Gameplay.ActorTeams")
	controls = controls or getModule("Modules.Gameplay.Controls")
	if not controllers or type(controllers.SetMoveCommand) ~= "function" or not teams then
		playButton.Text = "Auto Play: unavailable"
		return
	end
	playing = true
	enabled = setStamina(true)
	if not getDodgeModules() then
		playButton.Text = "Auto: dodge unavailable"
	else
		playButton.Text = "Auto Play: ON"
	end
end

local speedHumanoid, speedBefore, speedSet, lastSpeedTick = nil, nil, nil, 0
local function restoreSpeed()
	if speedHumanoid and speedHumanoid.Parent and speedBefore and speedSet
		and math.abs(speedHumanoid.WalkSpeed - speedSet) < 0.01 then
		speedHumanoid.WalkSpeed = speedBefore
	end
	speedHumanoid, speedBefore, speedSet = nil, nil, nil
end
local function updateSpeed()
	if os.clock() - lastSpeedTick < 0.1 then return end
	lastSpeedTick = os.clock()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local owner = ballInfo()
	local active = alive and playing and speedEnabled and hum and (owner == player.UserId or chargingShot or shotHeld)
	if speedHumanoid and (not active or speedHumanoid ~= hum) then restoreSpeed() end
	if active then
		if not speedHumanoid then speedHumanoid, speedBefore = hum, hum.WalkSpeed end
		local requested = math.max(22.5, speedBefore)
		hum.WalkSpeed = requested
		speedSet = requested
	end
	local actual = root and flat(root.AssemblyLinearVelocity).Magnitude or 0
	speedStatus.Text = string.format("Speed: %.1f | %s", actual, active and "trying" or "idle")
end

local function reapplyMove()
	if not alive or not playing or not moveChar or not moveChar.Parent or not ownedMove then return end
	if UIS:GetFocusedTextBox() or UIS:IsKeyDown(Enum.KeyCode.W) or UIS:IsKeyDown(Enum.KeyCode.A)
		or UIS:IsKeyDown(Enum.KeyCode.S) or UIS:IsKeyDown(Enum.KeyCode.D) then return end
	local committedRun = chargingShot or (pickupRunDirection and os.clock() < pickupRunUntil)
	if not committedRun and dodge and type(dodge.IsDribbling) == "function" then
		local ok, active = pcall(dodge.IsDribbling)
		if ok and active then return end
	end
	pcall(controllers.SetMoveCommand, moveChar, ownedMove)
end
renderMoveConnection = RunService.RenderStepped:Connect(reapplyMove)
if RunService.PreSimulation then
	simulationMoveConnection = RunService.PreSimulation:Connect(reapplyMove)
end
attackConnection = RunService.Heartbeat:Connect(function()
	if alive then pcall(updateSpeed) end
	if alive and playing then
		renderer = renderer or getModule("Client.Gameplay.Ball.Renderer")
		if renderer and type(renderer.GetOwnedUserId) == "function" then
			local ok, owner = pcall(renderer.GetOwnedUserId)
			if ok then
				if owner == player.UserId and previousBallOwner ~= player.UserId then
					pickupGuardUntil = os.clock() + 0.15
					possessionSince = os.clock()

					lastPickupServerTime = workspace:GetServerTimeNow()
				end
				previousBallOwner = owner
			end
		end
	end
	if alive and (dodgeEnabled or playing) and dodge and controls and slide and teams then pcall(dodgeTick) end
	if alive and playing then
		local ok, err = pcall(playTick)
		if not ok then
			stopMoving()
			playButton.Text = "Auto error: " .. tostring(err):sub(1, 65)
		end
	end
end)

local function stop()
	if not alive then return end
	alive = false
	enabled = false
	dodgeEnabled = false
	playing = false
	restoreSpeed()
	shotToken += 1
	finishShotVisual()
	releaseMouse()
	releaseJump()
	releaseTackle()
	stopMoving()
	RunService:UnbindFromRenderStep(cameraBindName)
	env.FrostShotTarget = nil
	if ballisticInstance and type(ballisticInstance.Destroy) == "function" then
		pcall(ballisticInstance.Destroy)
		ballisticInstance = nil
	end
	if cameraConnection then cameraConnection:Disconnect() end
	if renderMoveConnection then renderMoveConnection:Disconnect() end
	if simulationMoveConnection then simulationMoveConnection:Disconnect() end
	if attackConnection then attackConnection:Disconnect() end
	for _, connection in ipairs(attackEvents) do connection:Disconnect() end
	table.clear(attacks)
	table.clear(passCharges)
	if sprint then pcall(sprint.SetUnlimitedStamina, sourceName, false) end
	if keyConnection then keyConnection:Disconnect() end
	curveInputBegan:Disconnect()
	curveInputChanged:Disconnect()
	if env.IllegalPanelStop == stop then env.IllegalPanelStop = nil end
	gui:Destroy()
end
env.IllegalPanelStop = stop

stopButton.Activated:Connect(stop)
keyConnection = UIS.InputBegan:Connect(function(input, processed)
	if UIS:GetFocusedTextBox() then return end
	if input.KeyCode == Enum.KeyCode.H and not processed then
		stop()
	elseif input.KeyCode == Enum.KeyCode.O and os.clock() > ignoreAutoOUntil then
		if playing then
			playing = false
			pickupRunUntil, pickupRunDirection = 0, nil
			if ballisticInstance then ballisticInstance.on = false end
			shotToken += 1
			finishShotVisual()
			releaseJump()
			releaseTackle()
			stopMoving()
			setStamina(false)
			playButton.Text = "Auto Play: OFF [O]"
		else
			startAutoplay()
		end
	end
end)

local ballisticOk = pcall(function()
	local source = game:HttpGet("https://raw.githubusercontent.com/frostbitelou08-droid/scripts/main/ballistic-fixed.lua")
	local chunk = assert(loadstring(source))
	chunk()
	ballisticInstance = env.GoalSnipe
	if ballisticInstance then ballisticInstance.chaos = false; ballisticInstance.spot = 1 end
end)
startAutoplay()
if not ballisticOk or not ballisticInstance then playButton.Text = "Auto: ballistic load failed" end

task.spawn(function()
	while alive do
		if playing then
			local available = setStamina(true)
			enabled = available
		end
		task.wait(1)
	end
end)


