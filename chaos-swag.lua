-- Frost chaos: character rotation effects.
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer
local env = getgenv and getgenv() or _G
for _, name in ipairs({"FrostChaosStop", "FrostSwagStop", "FrostAutoplaySpinStop"}) do
    if type(env[name]) == "function" then pcall(env[name]) end
end
local gui = Instance.new("ScreenGui")
gui.Name = "FrostChaos"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")
local button = Instance.new("TextButton")
button.Size = UDim2.fromOffset(220, 60)
button.Position = UDim2.fromOffset(20, 180)
button.BackgroundColor3 = Color3.fromRGB(42, 25, 62)
button.TextColor3 = Color3.new(1, 1, 1)
button.TextSize = 18
button.Text = "CHAOS: ON  |  H: STOP"
button.Parent = gui
Instance.new("UICorner", button)
local alive, enabled = true, true
local savedHum, originalAutoRotate
local t = 0
local function restore()
    if savedHum and savedHum.Parent and originalAutoRotate ~= nil then
        savedHum.AutoRotate = originalAutoRotate
    end
    savedHum, originalAutoRotate = nil, nil
    local char = player.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if root then
        local look = root.CFrame.LookVector
        local flat = Vector3.new(look.X, 0, look.Z)
        if flat.Magnitude < 0.01 then flat = Vector3.new(0, 0, -1) end
        root.CFrame = CFrame.lookAt(root.Position, root.Position + flat.Unit)
    end
end
button.Activated:Connect(function()
    enabled = not enabled
    button.Text = enabled and "CHAOS: ON  |  H: STOP" or "CHAOS: OFF  |  H: STOP"
    if not enabled then restore() end
end)
local render = Run.RenderStepped:Connect(function(dt)
    if not alive or not enabled then return end
    local character = player.Character
    local hum = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if savedHum and hum ~= savedHum then restore() end
    if not hum or not root or hum.Health <= 0 then return end
    if not savedHum then savedHum, originalAutoRotate = hum, hum.AutoRotate end
    hum.AutoRotate = false
    t += math.min(dt, 0.1)
    local rotation = CFrame.Angles(t * 11, t * 31, t * 17)
    root.CFrame = CFrame.new(root.Position) * rotation
end)
local key
local function stop()
    if not alive then return end
    alive = false
    render:Disconnect()
    if key then key:Disconnect() end
    restore()
    if env.FrostChaosStop == stop then env.FrostChaosStop = nil end
    gui:Destroy()
end
env.FrostChaosStop = stop
key = UIS.InputBegan:Connect(function(input, processed)
    if not processed and not UIS:GetFocusedTextBox() and input.KeyCode == Enum.KeyCode.H then stop() end
end)
