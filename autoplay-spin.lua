-- Autoplay wrapper for Frost; autoplay includes credited third-party components.
-- Wrapper and spin toggle for Frost.
local env = getgenv and getgenv() or _G
if type(env.FrostAutoplaySpinStop) == "function" then pcall(env.FrostAutoplaySpinStop) end
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer
local alive, spin = true, true
local humanoid, savedAutoRotate
local gui = Instance.new("ScreenGui")
gui.Name = "FrostAutoplaySpin"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")
local button = Instance.new("TextButton")
button.Size = UDim2.fromOffset(180, 50)
button.Position = UDim2.fromOffset(20, 290)
button.BackgroundColor3 = Color3.fromRGB(35, 40, 55)
button.TextColor3 = Color3.new(1, 1, 1)
button.TextSize = 17
button.Text = "SPIN: ON"
button.Parent = gui
Instance.new("UICorner", button)
local function restore()
    if humanoid and humanoid.Parent and savedAutoRotate ~= nil then
        humanoid.AutoRotate = savedAutoRotate
    end
    humanoid, savedAutoRotate = nil, nil
end
button.Activated:Connect(function()
    spin = not spin
    button.Text = spin and "SPIN: ON" or "SPIN: OFF"
    if not spin then restore() end
end)
local connection = RunService.RenderStepped:Connect(function(dt)
    if not spin then return end
    local char = player.Character
    local h = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if humanoid and humanoid ~= h then restore() end
    if h and root and h.Health > 0 then
        if not humanoid then humanoid, savedAutoRotate = h, h.AutoRotate end
        h.AutoRotate = false
        root.CFrame = root.CFrame * CFrame.Angles(0, math.rad(2160) * math.min(dt, 0.1), 0)
    end
end)
local input
local function stop()
    if not alive then return end
    alive = false
    connection:Disconnect()
    if input then input:Disconnect() end
    restore()
    if type(env.IllegalPanelStop) == "function" then pcall(env.IllegalPanelStop) end
    if env.FrostAutoplaySpinStop == stop then env.FrostAutoplaySpinStop = nil end
    gui:Destroy()
end
env.FrostAutoplaySpinStop = stop
input = UIS.InputBegan:Connect(function(key, processed)
    if not processed and not UIS:GetFocusedTextBox() and key.KeyCode == Enum.KeyCode.H then stop() end
end)
task.spawn(function()
    local ok, err = pcall(function()
        local source = game:HttpGet("https://raw.githubusercontent.com/frostbitelou08-droid/scripts/3d3bca1f7c1e4798575fc98d4d35ad6bf2c0bbe6/illegal-full-panel.lua")
        if not alive then return end
        assert(loadstring(source))()
    end)
    if not alive and type(env.IllegalPanelStop) == "function" then pcall(env.IllegalPanelStop) end
    if not ok and alive then button.Text = "AUTO LOAD FAILED"; warn("Autoplay load failed: " .. tostring(err)) end
end)
