local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local env = getgenv and getgenv() or _G
if type(env.IllegalDodgeStop) == "function" then pcall(env.IllegalDodgeStop) end
local alive = true
local gui = Instance.new("ScreenGui")
gui.Name = "IllegalAutoDodge"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")
local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(200, 110)
panel.Position = UDim2.fromOffset(20, 160)
panel.BackgroundColor3 = Color3.fromRGB(25, 28, 38)
panel.Parent = gui
Instance.new("UICorner", panel)
local function button(label, y)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, -16, 0, 42)
	b.Position = UDim2.fromOffset(8, y)
	b.BackgroundColor3 = Color3.fromRGB(48, 55, 72)
	b.TextColor3 = Color3.new(1, 1, 1)
	b.TextSize = 16
	b.Text = label
	b.Parent = panel
	Instance.new("UICorner", b)
	return b
end
local toggle = Instance.new("TextLabel")
toggle.Size = UDim2.new(1, -16, 0, 42)
toggle.Position = UDim2.fromOffset(8, 8)
toggle.BackgroundTransparency = 1
 toggle.TextColor3 = Color3.new(1, 1, 1)
toggle.TextSize = 15
toggle.Text = "Assists starting..."
toggle.Parent = panel
local close = button("UNEXECUTE [H]", 60)
-- Close-range opponent attack detection, based on the game's replicated Ball events.
local RunService = game:GetService("RunService")
local playing = false
local dodgeEnabled, dodge, controls, slide, teams, hitboxes, attackConnection = false, nil, nil, nil, nil, nil, nil
local attackEvents, attacks = {}, {}
local lastDodge = 0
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
				if not isOpponent(other) then return end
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

local function dodgeTick()
	if not (dodgeEnabled or playing) or os.clock() - lastDodge < 0.4 then return end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then return end
	if type(dodge.IsDribbling) == "function" then
		local ok, active = pcall(dodge.IsDribbling)
		if ok and active then return end
	end
	local now = workspace:GetServerTimeNow()
	local slideConstants = slide.Constants
	if type(slide.GetSlidingUntil) == "function" and type(slideConstants) == "table"
		and type(slideConstants.TotalMotionSeconds) == "number" then
		for _, other in ipairs(Players:GetPlayers()) do
			local r = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
			if r and isOpponent(other) and (r.Position - root.Position).Magnitude <= 15 then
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
			elseif attack.kind == "slide" then
				-- Sample the game's active hit window, following the public auto-dribble approach.
				local constants = slide.Constants
				local age = math.max(0, now - attack.started)
				if type(constants) == "table" and type(slide.GetTravel) == "function"
					and type(constants.HitboxDelaySeconds) == "number" and type(constants.HitboxSeconds) == "number" then
					local first = constants.HitboxDelaySeconds
					local last = first + constants.HitboxSeconds
					local box = hitboxes and hitboxes.SlideTackle
					local half = box and typeof(box.Size) == "Vector3" and math.max(box.Size.X, box.Size.Z) * 0.5 or 3
					local contact, qualify = half + 1.2, half + 5
					local startAt = math.max(age, first)
					local ok0, travelNow = pcall(slide.GetTravel, age)
					if ok0 and type(travelNow) == "number" and startAt <= last then
						local nearest, nearestTime, contactTime = distance, nil, nil
						for i = 0, 12 do
							local moment = startAt + (last - startAt) * i / 12
							local ok1, travel = pcall(slide.GetTravel, moment)
							if ok1 and type(travel) == "number" then
								local enemy = flat(otherRoot.Position) + direction * math.max(0, travel - travelNow)
								local mine = flat(root.Position) + flat(root.AssemblyLinearVelocity) * (moment - age)
								local gap = (mine - enemy).Magnitude
								if gap < nearest then nearest, nearestTime = gap, moment end
								if not contactTime and gap <= contact then contactTime = moment end
							end
						end
						local target = contactTime or (nearest <= qualify and nearestTime)
						if distance <= contact + 2 then danger = true
						elseif target and target - age <= 0.10 and age <= target + 0.06 then danger = true end
					end
				end
			end
			if danger and not attack.fired then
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


local function enable()
	if getDodgeModules() then
		dodgeEnabled = true
		toggle.Text = "Dodge + tackle assist: ON"
	else
		toggle.Text = "Required modules unavailable"
	end
end
local vimOK, vim = pcall(game.GetService, game, "VirtualInputManager")
local tackleHeld, tackleMethod, lastTackle = false, nil, 0
local renderer
local function releaseTackle()
	if not tackleHeld then return end
	if tackleMethod == "executor" then pcall(keyrelease, 0x45)
	elseif tackleMethod == "virtual" and vimOK and vim then
		pcall(function() vim:SendKeyEvent(false, Enum.KeyCode.E, false, game) end)
	end
	tackleHeld, tackleMethod = false, nil
end
local function tackleAssist()
	if not alive or not dodgeEnabled or os.clock() - lastTackle < 1.2
		or os.clock() - lastDodge < 0.65 or UIS:GetFocusedTextBox()
		or UIS:IsKeyDown(Enum.KeyCode.E) then return end
	if dodge and type(dodge.IsDribbling) == "function" then
		local ok, active = pcall(dodge.IsDribbling)
		if ok and active then return end
	end
	renderer = renderer or getModule("Client.Gameplay.Ball.Renderer")
	if not renderer or type(renderer.GetOwnedUserId) ~= "function" then return end
	local ok, owner = pcall(renderer.GetOwnedUserId)
	local opponent = ok and type(owner) == "number" and Players:GetPlayerByUserId(owner)
	if not opponent or not isOpponent(opponent) then return end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local target = opponent.Character and opponent.Character:FindFirstChild("HumanoidRootPart")
	if not root or not target or not humanoid or humanoid.Health <= 0 then return end
	local offset = flat(target.Position + flat(target.AssemblyLinearVelocity) * 0.12 - root.Position)
	local limit = slide.Constants and slide.Constants.TargetReachMaximumStuds
	limit = type(limit) == "number" and math.clamp(limit, 3, 8) or 6
	if offset.Magnitude < 0.1 or offset.Magnitude > limit then return end
	local pressed = false
	if type(keypress) == "function" and type(keyrelease) == "function" then
		pressed = pcall(keypress, 0x45)
		if pressed then tackleMethod = "executor" end
	elseif vimOK and vim then
		pressed = pcall(function() vim:SendKeyEvent(true, Enum.KeyCode.E, false, game) end)
		if pressed then tackleMethod = "virtual" end
	end
	if pressed then
		tackleHeld = true
		lastTackle = os.clock()
		task.delay(0.1, releaseTackle)
		pcall(function() root.CFrame = CFrame.lookAt(root.Position, root.Position + offset.Unit) end)
	end
end
attackConnection = RunService.Heartbeat:Connect(function()
	if alive and dodgeEnabled then
		local ok = pcall(dodgeTick)
		if not ok then toggle.Text = "Dodge error" end
		pcall(tackleAssist)
	end
end)
local keyConnection
local function stop()
	if not alive then return end
	alive = false
	dodgeEnabled = false
	releaseTackle()
	if attackConnection then attackConnection:Disconnect() end
	for _, c in ipairs(attackEvents) do c:Disconnect() end
	table.clear(attacks)
	if keyConnection then keyConnection:Disconnect() end
	if env.IllegalDodgeStop == stop then env.IllegalDodgeStop = nil end
	gui:Destroy()
end
env.IllegalDodgeStop = stop
close.Activated:Connect(stop)
keyConnection = UIS.InputBegan:Connect(function(input, processed)
	if not processed and not UIS:GetFocusedTextBox() and input.KeyCode == Enum.KeyCode.H then stop() end
end)
enable()
