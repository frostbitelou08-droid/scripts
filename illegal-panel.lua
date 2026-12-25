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
panel.Size = UDim2.fromOffset(220, 130)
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
local stopButton = makeButton("UNEXECUTE [H]", 68)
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

local function stop()
	if not alive then return end
	alive = false
	enabled = false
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
