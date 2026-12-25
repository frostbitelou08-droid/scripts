-- Swag run: spin, pursue the ball, and carry it toward the opposing goal.
local P = game:GetService("Players")
local R = game:GetService("RunService")
local U = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local player = P.LocalPlayer
local env = getgenv and getgenv() or _G
for _, name in ipairs({"FrostSwagStop", "FrostAutoplaySpinStop", "IllegalPanelStop"}) do
    if type(env[name]) == "function" then pcall(env[name]) end
end
local function module(path)
    local node = RS
    for part in path:gmatch("[^.]+") do node = node and node:FindFirstChild(part) end
    if not node or not node:IsA("ModuleScript") then return nil end
    local ok, value = pcall(require, node)
    return ok and type(value) == "table" and value or nil
end
local controllers = module("Modules.Characters.CharacterControllers")
local renderer = module("Client.Gameplay.Ball.Renderer")
local teams = module("Client.Gameplay.ActorTeams")
local gui = Instance.new("ScreenGui")
gui.Name = "FrostSwagRun"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")
local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(220, 165)
frame.Position = UDim2.fromOffset(20, 170)
frame.BackgroundColor3 = Color3.fromRGB(25, 28, 38)
frame.Parent = gui
Instance.new("UICorner", frame)
local function button(text, y)
    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(204, 43)
    b.Position = UDim2.fromOffset(8, y)
    b.BackgroundColor3 = Color3.fromRGB(48, 55, 72)
    b.TextColor3 = Color3.new(1, 1, 1)
    b.TextSize = 16
    b.Text = text
    b.Parent = frame
    Instance.new("UICorner", b)
    return b
end
local status = button("SWAG RUN: starting", 7)
local spinButton = button("SPIN: ON", 59)
local stopButton = button("UNEXECUTE [H]", 111)
local alive, moving, spin = true, true, true
local savedHum, oldRotate, controlledChar
local lastMove = 0
local function stopMovement()
    if controlledChar and controllers and type(controllers.SetMoveCommand) == "function" then
        pcall(controllers.SetMoveCommand, controlledChar, Vector3.zero)
    end
    controlledChar = nil
end
local function restoreRotate()
    if savedHum and savedHum.Parent and oldRotate ~= nil then savedHum.AutoRotate = oldRotate end
    savedHum, oldRotate = nil, nil
end
local function goalFor(char)
    if not teams then return nil end
    local name
    if type(teams.GetCharacterTeamName) == "function" then
        local ok, value = pcall(teams.GetCharacterTeamName, char)
        if ok then name = value end
    end
    if type(name) ~= "string" and type(teams.GetActorTeamName) == "function" then
        local ok, value = pcall(teams.GetActorTeamName, player)
        if ok then name = value end
    end
    if type(name) ~= "string" then return nil end
    name = name:lower():gsub("%s+", "")
    if name ~= "team1" and name ~= "team2" then return nil end
    local map = workspace:FindFirstChild("Map")
    local data = map and map:FindFirstChild("Data")
    local side = data and data:FindFirstChild(name == "team1" and "Team2" or "Team1")
    local goal = side and side:FindFirstChild("Goal")
    if goal and goal:IsA("BasePart") then return goal.Position end
    if goal and goal:IsA("Model") then return goal:GetPivot().Position end
end
local function ballInfo()
    if not renderer or type(renderer.GetOwnedUserId) ~= "function" then return nil end
    local ok, owner = pcall(renderer.GetOwnedUserId)
    if not ok then return nil end
    if owner == player.UserId then return owner end
    local holder = owner and P:GetPlayerByUserId(owner)
    local holderRoot = holder and holder.Character and holder.Character:FindFirstChild("HumanoidRootPart")
    if holderRoot then return owner, holderRoot.Position end
    if type(renderer.GetAuthoritativeMovementState) == "function" then
        local success, state = pcall(renderer.GetAuthoritativeMovementState)
        if success and type(state) == "table" and typeof(state.Position) == "Vector3" then
            return owner, state.Position
        end
    end
    return owner
end
status.Activated:Connect(function()
    moving = not moving
    if not moving then stopMovement(); status.Text = "SWAG RUN: OFF" end
end)
spinButton.Activated:Connect(function()
    spin = not spin
    spinButton.Text = spin and "SPIN: ON" or "SPIN: OFF"
    if not spin then restoreRotate() end
end)
local render = R.RenderStepped:Connect(function(dt)
    if not alive or not spin then return end
    local char = player.Character
    local h = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if savedHum and savedHum ~= h then restoreRotate() end
    if h and root and h.Health > 0 then
        if not savedHum then savedHum, oldRotate = h, h.AutoRotate end
        h.AutoRotate = false
        root.CFrame = root.CFrame * CFrame.Angles(0, math.rad(2160) * math.min(dt, 0.1), 0)
    end
end)
local heartbeat = R.Heartbeat:Connect(function()
    if not alive or not moving or os.clock() - lastMove < 0.05 then return end
    lastMove = os.clock()
    local char = player.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then stopMovement(); status.Text = "Waiting for character"; return end
    if not controllers or type(controllers.SetMoveCommand) ~= "function" then
        stopMovement(); status.Text = "Movement unavailable"; return
    end
    local owner, ball = ballInfo()
    local target, mode
    if owner == player.UserId then target, mode = goalFor(char), "TO GOAL"
    else target, mode = ball, "TO BALL" end
    if not target then stopMovement(); status.Text = "Waiting for " .. (owner == player.UserId and "goal" or "ball"); return end
    local diff = target - root.Position
    local flat = Vector3.new(diff.X, 0, diff.Z)
    if flat.Magnitude < (owner == player.UserId and 5 or 2) then
        stopMovement(); status.Text = "SWAG: ARRIVED"; return
    end
    local ok = pcall(controllers.SetMoveCommand, char, flat.Unit)
    if ok then controlledChar = char; status.Text = "SWAG: " .. mode
    else status.Text = "Movement error" end
end)
local input
local function stop()
    if not alive then return end
    alive = false
    render:Disconnect(); heartbeat:Disconnect()
    if input then input:Disconnect() end
    stopMovement(); restoreRotate()
    if env.FrostSwagStop == stop then env.FrostSwagStop = nil end
    gui:Destroy()
end
env.FrostSwagStop = stop
stopButton.Activated:Connect(stop)
input = U.InputBegan:Connect(function(key, processed)
    if not processed and not U:GetFocusedTextBox() and key.KeyCode == Enum.KeyCode.H then stop() end
end)
