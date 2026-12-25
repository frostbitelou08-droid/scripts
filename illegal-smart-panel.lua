local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local env = getgenv and getgenv() or _G
if type(env.IllegalPanelStop) == "function" then pcall(env.IllegalPanelStop) end

local gui = Instance.new("ScreenGui")
gui.Name = "IllegalStaminaPanel"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(220, 234)
panel.Position = UDim2.fromOffset(20, 160)
panel.BackgroundColor3 = Color3.fromRGB(25, 28, 38)
panel.Parent = gui
Instance.new("UICorner", panel)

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

local staminaButton = makeButton("Stamina: OFF", 8)
local dodgeButton = makeButton("Auto Dodge: OFF", 60)
local playButton = makeButton("Auto Play: OFF", 112)
local stopButton = makeButton("UNEXECUTE [H]", 164)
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
local dodgeEnabled, dodge, controls, slide, teams, hitboxes, attackConnection = false, nil, nil, nil, nil, nil, nil
local attackEvents, attacks = {}, {}
local lastDodge = 0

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
				if not dodgeEnabled or type(userId) ~= "number" then return end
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
	if #attackEvents == 0 and not connectAttacks() then return false end
	return true
end

local function dodgeTick()
	if not dodgeEnabled or os.clock() - lastDodge < 0.4 then return end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then return end
	if type(dodge.IsDribbling) == "function" then
		local ok, active = pcall(dodge.IsDribbling)
		if ok and active then return end
	end
	local now = workspace:GetServerTimeNow()
	-- Read the game's slide state even if the start event was missed.
	local constants = slide.Constants
	if type(slide.GetSlidingUntil) == "function" and type(constants) == "table"
		and type(constants.TotalMotionSeconds) == "number" then
		for _, other in ipairs(Players:GetPlayers()) do
			local otherRoot = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
			if otherRoot and isOpponent(other) and (otherRoot.Position - root.Position).Magnitude <= 12 then
				local ok, untilTime = pcall(slide.GetSlidingUntil, other.Character)
				if ok and type(untilTime) == "number" then
					local age = now - (untilTime - constants.TotalMotionSeconds)
					if age >= -0.06 and age <= constants.TotalMotionSeconds + 0.06 then
						local previous = attacks[other]
						local started = untilTime - constants.TotalMotionSeconds
						if not previous or previous.kind ~= "slide" or math.abs(previous.started - started) > 0.15 then
							previous = { kind = "slide", started = started }
							attacks[other] = previous
						end
						previous.seen = now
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
			elseif attack.kind == "slide" and distance <= 12 and facing >= 0.4 then
				local age = math.max(0, now - attack.started)
				local constants = slide.Constants
				if type(constants) == "table" and type(slide.GetTravel) == "function" then
					local first = constants.HitboxDelaySeconds
					local span = constants.HitboxSeconds
					if type(first) == "number" and type(span) == "number" and age <= first + span + 0.06 then
						local beginAt = math.max(age, first)
						local endAt = math.min(first + span, age + 0.25)
						local box = hitboxes and hitboxes.SlideTackle
						local radius = 4.5
						if type(box) == "table" and typeof(box.Size) == "Vector3" then
							radius = math.clamp(math.max(box.Size.X, box.Size.Z) * 0.5 + 0.7, 3, 5.5)
						end
						local okCurrent, currentTravel = pcall(slide.GetTravel, age)
						if okCurrent and type(currentTravel) == "number" and endAt >= beginAt then
							for i = 0, 6 do
								local moment = beginAt + (endAt - beginAt) * i / 6
								local okFuture, futureTravel = pcall(slide.GetTravel, moment)
								if okFuture and type(futureTravel) == "number" then
									local advance = math.max(0, futureTravel - currentTravel)
									local theirs = flat(otherRoot.Position) + direction * advance
									local mine = flat(root.Position) + flat(root.AssemblyLinearVelocity) * (moment - age)
									if (mine - theirs).Magnitude <= radius then danger = true; break end
								end
							end
						end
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

-- Simple field movement. Only target the opposing goal when team identity is known.
local playing, controllers, moveChar = false, nil, nil
local lastMove = 0

local function stopMoving()
	if moveChar and controllers and type(controllers.SetMoveCommand) == "function" then
		pcall(controllers.SetMoveCommand, moveChar, Vector3.zero)
	end
	moveChar = nil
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

local function opposingGoal(character)
	local mine = teamName(character)
	if not mine then return nil end
	local map = workspace:FindFirstChild("Map")
	local data = map and map:FindFirstChild("Data")
	local side = data and data:FindFirstChild(mine == "Team1" and "Team2" or "Team1")
	local goal = side and side:FindFirstChild("Goal")
	if not goal then return nil end
	if goal:IsA("BasePart") then return goal.Position end
	if goal:IsA("Model") then
		local cf = goal:GetBoundingBox()
		return cf.Position
	end
	return nil
end

local function playTick()
	if not playing or os.clock() - lastMove < 0.05 then return end
	lastMove = os.clock()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then stopMoving(); return end
	-- Manual movement takes priority.
	if UIS:GetFocusedTextBox() or UIS:IsKeyDown(Enum.KeyCode.W) or UIS:IsKeyDown(Enum.KeyCode.A)
		or UIS:IsKeyDown(Enum.KeyCode.S) or UIS:IsKeyDown(Enum.KeyCode.D) then
		stopMoving()
		return
	end
	local goal = opposingGoal(character)
	if not goal then
		stopMoving()
		playButton.Text = "Auto Play: waiting for team"
		return
	end
	playButton.Text = "Auto Play: ON"
	local toward = flat(goal - root.Position)
	if toward.Magnitude < 10 then stopMoving(); return end
	local direction = toward.Unit
	local nearest, nearDistance = nil, math.huge
	for _, other in ipairs(Players:GetPlayers()) do
		if isOpponent(other) then
			local otherRoot = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
			if otherRoot then
				local offset = flat(otherRoot.Position - root.Position)
				local distance = offset.Magnitude
				if distance > 0.01 and distance < nearDistance then
					nearest, nearDistance = otherRoot, distance
				end
			end
		end
	end
	if nearest and nearDistance < 12 then
		local away = flat(root.Position - nearest.Position).Unit
		local combined = direction + away * (1 - nearDistance / 12) * 1.5
		if combined.Magnitude > 0.01 then direction = combined.Unit end
	end
	if moveChar and moveChar ~= character then stopMoving() end
	local ok = pcall(controllers.SetMoveCommand, character, direction)
	if ok then moveChar = character end
	if nearest and nearDistance <= 6 and os.clock() - lastDodge >= 0.4 then
		if not dodge or not controls then getDodgeModules() end
		if dodge and controls and type(controls.IsAvailable) == "function" then
			local ready, available = pcall(controls.IsAvailable, "Dribble")
			if ready and available then
				local made, input = pcall(controls.CreateInput, "Dribble")
				if made and input then
					if type(input) == "table" and input.UserInputState == nil then
						pcall(function() input.UserInputState = Enum.UserInputState.Begin end)
					end
					if pcall(dodge.HandleInputBegan, input, false) then lastDodge = os.clock() end
				end
			end
		end
	end
end

playButton.Activated:Connect(function()
	if playing then
		playing = false
		stopMoving()
		playButton.Text = "Auto Play: OFF"
		return
	end
	controllers = controllers or getModule("Modules.Characters.CharacterControllers")
	teams = teams or getModule("Client.Gameplay.ActorTeams")
	if not controllers or type(controllers.SetMoveCommand) ~= "function" or not teams then
		playButton.Text = "Auto Play: unavailable"
		return
	end
	playing = true
	playButton.Text = "Auto Play: ON"
end)

dodgeButton.Activated:Connect(function()
	if dodgeEnabled then
		dodgeEnabled = false
		table.clear(attacks)
		dodgeButton.Text = "Auto Dodge: OFF"
	elseif getDodgeModules() then
		dodgeEnabled = true
		dodgeButton.Text = "Auto Dodge: ON"
	else
		dodgeButton.Text = "Auto Dodge: unavailable"
	end
end)
attackConnection = RunService.Heartbeat:Connect(function()
	if alive and dodgeEnabled then pcall(dodgeTick) end
	if alive and playing then pcall(playTick) end
end)

local function stop()
	if not alive then return end
	alive = false
	enabled = false
	dodgeEnabled = false
	playing = false
	stopMoving()
	if attackConnection then attackConnection:Disconnect() end
	for _, connection in ipairs(attackEvents) do connection:Disconnect() end
	table.clear(attacks)
	if sprint then pcall(sprint.SetUnlimitedStamina, sourceName, false) end
	if keyConnection then keyConnection:Disconnect() end
	if env.IllegalPanelStop == stop then env.IllegalPanelStop = nil end
	gui:Destroy()
end
env.IllegalPanelStop = stop

staminaButton.Activated:Connect(function()
	if enabled then
		enabled = false
		setStamina(false)
		staminaButton.Text = "Stamina: OFF"
		return
	end
	if not setStamina(true) then
		staminaButton.Text = "Sprint module unavailable"
		return
	end
	enabled = true
	staminaButton.Text = "Stamina: ON"
end)

stopButton.Activated:Connect(stop)
keyConnection = UIS.InputBegan:Connect(function(input, processed)
	if not processed and not UIS:GetFocusedTextBox() and input.KeyCode == Enum.KeyCode.H then
		stop()
	end
end)

task.spawn(function()
	while alive do
		if enabled then
			if not setStamina(true) then
				enabled = false
				if alive then staminaButton.Text = "Stamina: unavailable" end
			end
		end
		task.wait(1)
	end
end)
