-- Goalkeeping by AkiraDev: https://github.com/akiradv/scriptsroblox
-- Wrapper and spin toggle for Frost.
local env = getgenv and getgenv() or _G
if type(env.FrostKeeperStop) == "function" then pcall(env.FrostKeeperStop) end
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer
local alive, spin = true, true
local humanoid, savedAutoRotate
local gui = Instance.new("ScreenGui")
gui.Name = "FrostKeeperSpin"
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
        root.CFrame = root.CFrame * CFrame.Angles(0, math.rad(720) * math.min(dt, 0.1), 0)
    end
end)
local input
local function stop()
    if not alive then return end
    alive = false
    connection:Disconnect()
    if input then input:Disconnect() end
    restore()
    if type(env.IS_HubCleanup) == "function" then pcall(env.IS_HubCleanup) end
    if env.FrostKeeperStop == stop then env.FrostKeeperStop = nil end
    gui:Destroy()
end
env.FrostKeeperStop = stop
input = UIS.InputBegan:Connect(function(key, processed)
    if not processed and not UIS:GetFocusedTextBox() and key.KeyCode == Enum.KeyCode.H then stop() end
end)
task.spawn(function()
    local ok, err = pcall(function()
        local source = game:HttpGet("https://raw.githubusercontent.com/akiradv/scriptsroblox/refs/heads/main/scripts/illegal.lua")
        if not alive then return end
        assert(loadstring(source))()
    end)
    if not alive and type(env.IS_HubCleanup) == "function" then pcall(env.IS_HubCleanup) end
    if not ok and alive then button.Text = "GK LOAD FAILED"; warn("GK load failed: " .. tostring(err)) end
end)
