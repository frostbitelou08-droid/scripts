local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer
local env = getgenv and getgenv() or _G
for _, name in ipairs({"FrostSpin100Stop", "FrostChaosStop", "FrostSwagStop", "FrostAutoplaySpinStop"}) do
    if type(env[name]) == "function" then pcall(env[name]) end
end
local gui = Instance.new("ScreenGui")
gui.Name = "FrostSpin100"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")
local button = Instance.new("TextButton")
button.Size = UDim2.fromOffset(220, 60)
button.Position = UDim2.fromOffset(20, 180)
button.BackgroundColor3 = Color3.fromRGB(42, 25, 62)
button.TextColor3 = Color3.new(1, 1, 1)
button.TextSize = 18
button.Text = "SPIN: ON | H: STOP"
button.Parent = gui
Instance.new("UICorner", button)
local alive, enabled = true, true
local humanoid, oldAutoRotate
local angle = 0
local function restore()
    if humanoid and humanoid.Parent and oldAutoRotate ~= nil then
        humanoid.AutoRotate = oldAutoRotate
    end
    humanoid, oldAutoRotate = nil, nil
end
button.Activated:Connect(function()
    enabled = not enabled
    button.Text = enabled and "SPIN: ON | H: STOP" or "SPIN: OFF | H: STOP"
    if not enabled then restore() end
end)
local render = RunService.RenderStepped:Connect(function(dt)
    if not alive or not enabled then return end
    local character = player.Character
    local h = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if humanoid and humanoid ~= h then restore() end
    if not h or not root or h.Health <= 0 then return end
    if not humanoid then humanoid, oldAutoRotate = h, h.AutoRotate end
    h.AutoRotate = false
    angle = (angle + dt * 100 * 2 * math.pi) % (2 * math.pi)
    root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, angle, 0)
end)
local key
local function stop()
    if not alive then return end
    alive = false
    render:Disconnect()
    if key then key:Disconnect() end
    restore()
    if env.FrostSpin100Stop == stop then env.FrostSpin100Stop = nil end
    gui:Destroy()
end
env.FrostSpin100Stop = stop
key = UIS.InputBegan:Connect(function(input, processed)
    if not processed and not UIS:GetFocusedTextBox() and input.KeyCode == Enum.KeyCode.H then stop() end
end)
