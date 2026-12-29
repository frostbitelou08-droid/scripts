--[[
=====================================================================
  /ghost  v2  —  swag chat command (standalone; run next to the main bot)
=====================================================================
  WHY v1 DID NOTHING
    - v1 only listened to TextChatService.SendingMessage + a legacy
      event that never fires on the client. The chat hook the bot's own
      command parser uses (Player.Chatted + TextChatService.MessageReceived)
      was not in v1 -> typing /ghost was never seen.
    - v1 called ball:SetNetworkOwner(LP) -- that is server-only, the
      pcall quietly failed, so the server kept the ball and the magnet
      did nothing.
    - v1 printed to the console only (you never saw it on mobile).

  HOW TO FIRE IT  (any of these)
    1. type   /ghost   (or  ghost )  in game chat
    2. press  G
    3. tap the  GHOST  button on screen

  WHAT IT DOES  (6 seconds, 8s cooldown)
    - body fades to 0.55 + purple outline, re-applied every frame
    - limbs non-colliding (feet stay solid)
    - loose ball within 15 studs is owned by you and pulled to your feet
=====================================================================
]]

local Players      = game:GetService("Players")
local RunService   = game:GetService("RunService")
local UIS          = game:GetService("UserInputService")
local RS           = game:GetService("ReplicatedStorage")
local StarterGui   = game:GetService("StarterGui")
local LP           = Players.LocalPlayer
local env          = (getgenv and getgenv()) or _G

-- unload an older copy (v1 or v2)
pcall(function()
	local old = env.GhostCmd
	if type(old) == "table" and type(old.destroy) == "function" then pcall(old.destroy) end
	if type(env.GhostCmd_destroy) == "function" then pcall(env.GhostCmd_destroy) end
end)

local CFG = {
	TIME = 6,
	COOLDOWN = 8,
	ALPHA = 0.5,
	PULL = 15,          -- studs the magnet reaches
	PULL_SPEED = 95,    -- max studs/s the ball is dragged at
	STICK = 3.2,        -- inside this it is glued to your feet
	KEEP = 52,          -- ball faster than this leaving you = a shot, ignore it
	KEY = Enum.KeyCode.G,
}

local S = {
	on = false, endAt = 0, cdAt = 0, cd = false,
	saved = {}, conns = {}, gui = nil, btn = nil, lbl = nil,
	ball = nil, ballScan = 0, nextOwn = 0, lastTrigger = 0,
	hl = nil, lastHud = 0, boxText = {},
}

local toastColor = Color3.fromRGB(170, 120, 255)

local function toast(t)
	print("[GHOST] " .. tostring(t))
	pcall(function()
		StarterGui:SetCore("SendNotification", { Title = "GHOST", Text = tostring(t), Duration = 2.5 })
	end)
end

-- =====================================================================
--  MODULE + BALL LOOKUP  (same paths the main bot / puppet ball use)
-- =====================================================================
local moduleCache = {}
local function requirePath(path)
	local node = RS
	for part in string.gmatch(path, "[^.]+") do
		node = node and node:FindFirstChild(part)
	end
	if not node or not node:IsA("ModuleScript") then return nil end
	local ok, res = pcall(require, node)
	return ok and type(res) == "table" and res or nil
end
local function getModule(path, need)
	local c = moduleCache[path]
	if c and (not need or type(c[need]) == "function") then return c end
	local fresh = requirePath(path)
	if fresh then moduleCache[path] = fresh end
	return fresh
end

local function ballFromRenderer()
	for _, path in ipairs({ "Client.Gameplay.Ball.Renderer", "Modules.Ball.Renderer", "Client.Ball.Renderer" }) do
		local r = getModule(path, "GetBall")
		if r and type(r.GetBall) == "function" then
			local ok, obj = pcall(r.GetBall)
			if ok and typeof(obj) == "Instance" then
				if obj:IsA("BasePart") then return obj end
				local okp, part = pcall(function() return obj:FindFirstChildWhichIsA("BasePart", true) end)
				if okp and typeof(part) == "Instance" and part:IsA("BasePart") then return part end
			end
		end
	end
	return nil
end

local function charParts()
	local c = LP.Character
	if not c then return nil end
	local root = c:FindFirstChild("HumanoidRootPart")
	local hum = c:FindFirstChildOfClass("Humanoid")
	if root and hum and hum.Health > 0 then return c, root, hum end
	return nil
end

local function findBall(root)
	local b = ballFromRenderer()
	if b and b.Parent then S.ball = b return b end
	if S.ball and S.ball.Parent and S.ball:IsA("BasePart") then return S.ball end
	local now = os.clock()
	if now - S.ballScan < 0.3 then return nil end
	S.ballScan = now
	local best, bestD = nil, 1e6
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") then
			local n = d.Name:lower()
			if n == "ball" or n == "soccerball" or n == "matchball" or n:find("^ball") or n:find("ball$") then
				local dist = (d.Position - root.Position).Magnitude
				if dist < bestD then best, bestD = d, dist end
			end
		end
	end
	S.ball = best
	return best
end

local function own(part)
	if not part or not part.Parent then return end
	if type(setnetworkowner) == "function" then
		pcall(setnetworkowner, part, LP)
	else
		pcall(function() part:SetNetworkOwner(LP) end)
	end
end

-- =====================================================================
--  GHOST VISUAL + COLLISION
-- =====================================================================
local function applyVisual()
	for _, s in ipairs(S.saved) do
		local p = s.part
		if p and p.Parent then
			p.Transparency = s.tr >= 1 and s.tr or s.alpha
			p.LocalTransparencyModifier = s.ltm >= 1 and s.ltm or s.alpha
			p.CanCollide = s.collide
		end
	end
	if S.hl and S.hl.Parent then
		S.hl.FillTransparency = 0.72
		S.hl.OutlineTransparency = 0.1
	end
end

local function beginGhost()
	local c, root = charParts()
	if not c or not root then return false end
	S.saved = {}
	local list = {}
	for _, d in ipairs(c:GetDescendants()) do
		if d:IsA("BasePart") then table.insert(list, d) end
	end
	-- keep the lowest part solid so you still stand on the floor
	local floorPart, lowY = nil, math.huge
	for _, p in ipairs(list) do
		if p.Position.Y < lowY then lowY, floorPart = p.Position.Y, p end
	end
	for _, p in ipairs(list) do
		local tr, ltm, cc = p.Transparency, p.LocalTransparencyModifier, p.CanCollide
		table.insert(S.saved, {
			part = p, tr = tr, ltm = ltm, cc = cc,
			alpha = math.max(tr, CFG.ALPHA),
			collide = (p == floorPart) and cc or false,
		})
	end
	-- purple outline so it actually reads as "ghost"
	pcall(function()
		local h = Instance.new("Highlight")
		h.Name = "GhostHL"
		h.FillColor = Color3.fromRGB(90, 40, 170)
		h.FillTransparency = 0.72
		h.OutlineColor = toastColor
		h.OutlineTransparency = 0.1
		h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		h.Adornee = c
		h.Parent = c
		S.hl = h
	end)
	applyVisual()
	return true
end

local function restoreGhost()
	for _, s in ipairs(S.saved) do
		local p = s.part
		if p and p.Parent then
			pcall(function()
				p.Transparency = s.tr
				p.LocalTransparencyModifier = s.ltm
				p.CanCollide = s.cc
			end)
		end
	end
	S.saved = {}
	if S.hl then
		pcall(function() S.hl:Destroy() end)
		S.hl = nil
	end
	S.on = false
end

-- =====================================================================
--  BALL MAGNET  (own it properly, then pull it to your feet)
-- =====================================================================
local function magnet()
	local c, root = charParts()
	if not root then return end
	local ball = findBall(root)
	if not ball or not ball.Parent then return end
	local fromRoot = ball.Position - root.Position
	local dist = fromRoot.Magnitude
	if dist > CFG.PULL then return end

	-- a ball you just hit is a shot: don't recall it
	local bv = ball.AssemblyLinearVelocity
	if bv.Magnitude > CFG.KEEP then
		local away = bv.Unit:Dot((root.Position - ball.Position).Unit)
		if away < 0.25 then return end
	end

	local now = os.clock()
	if now >= S.nextOwn then
		S.nextOwn = now + 0.12
		own(ball)
	end

	local target = root.CFrame * CFrame.new(0, -1.6, 2.3)
	local d = target.Position - ball.Position
	local dm = d.Magnitude
	local ok = pcall(function()
		if dm <= CFG.STICK then
			ball.CFrame = CFrame.new(target.Position) * ball.CFrame.Rotation
			ball.AssemblyLinearVelocity = root.AssemblyLinearVelocity
			ball.AssemblyAngularVelocity = Vector3.zero
		else
			local v = d * 16 + root.AssemblyLinearVelocity
			if v.Magnitude > CFG.PULL_SPEED then v = v.Unit * CFG.PULL_SPEED end
			ball.AssemblyLinearVelocity = v
		end
	end)
	if not ok then S.ball = nil end
end

-- =====================================================================
--  TRIGGER + TICK
-- =====================================================================
local refreshHud
local function trigger()
	local now = os.clock()
	if now - S.lastTrigger < 0.7 then return end   -- several chat hooks can fire for one message
	S.lastTrigger = now
	if S.on then
		restoreGhost()
		toast("off (early)")
		refreshHud()
		return
	end
	if S.cd and now < S.cdAt then
		toast(string.format("cooldown %.1fs", S.cdAt - now))
		return
	end
	if beginGhost() then
		S.on = true
		S.endAt = now + CFG.TIME
		S.cdAt = S.endAt + CFG.COOLDOWN
		S.cd = true
		toast("ON " .. CFG.TIME .. "s")
	else
		toast("no character — spawn in first")
	end
	refreshHud()
end

local function tick()
	local now = os.clock()
	if S.on then
		if now >= S.endAt then
			restoreGhost()
			toast("off")
		else
			applyVisual()
			magnet()
		end
	end
	if S.cd and not S.on and now >= S.cdAt then
		S.cd = false
	end
	refreshHud()
end

-- =====================================================================
--  CHAT HOOKS  (every path Roblox chat can use)
-- =====================================================================
local function watch(text)
	if type(text) ~= "string" then return end
	local clean = text:gsub("^%s+", ""):gsub("%s+$", "")
	local cmd = clean:match("^[/!]?%s*(%a+)")
	if cmd and cmd:lower() == "ghost" then trigger() end
end

-- 1) Player.Chatted (the hook the main bot's own command parser uses)
table.insert(S.conns, LP.Chatted:Connect(function(msg) watch(msg) end))

-- 2) TextChatService.MessageReceived (modern chat, same as the main bot)
pcall(function()
	local tcs = game:GetService("TextChatService")
	if tcs.MessageReceived then
		table.insert(S.conns, tcs.MessageReceived:Connect(function(message)
			local src = message.TextSource
			if src and src.UserId == LP.UserId then watch(message.Text) end
		end))
	end
	-- 3) SendingMessage (fires locally the instant you hit enter)
	if tcs.SendingMessage then
		table.insert(S.conns, tcs.SendingMessage:Connect(function(msg)
			if msg then watch(msg.Text) end
		end))
	end
end)

-- 4) legacy chat: OnMessageDoneFiltering fires on the client for your own messages
pcall(function()
	local folder = RS:FindFirstChild("DefaultChatSystemChatEvents")
	local ev = folder and folder:FindFirstChild("OnMessageDoneFiltering")
	if ev and ev:IsA("RemoteEvent") then
		table.insert(S.conns, ev.OnClientEvent:Connect(function(data)
			if type(data) == "table" and data.SpeakerUserId == LP.UserId then watch(data.Message) end
		end))
	end
end)

-- 5) raw text box watcher (works with ANY chat UI, and the panel's own chat box)
local function hookBox(box)
	if not box or S.boxText[box] ~= nil then return end
	S.boxText[box] = ""
	table.insert(S.conns, box.TextChanged:Connect(function()
		S.boxText[box] = box.Text
	end))
	table.insert(S.conns, box.FocusLost:Connect(function(enter)
		local t = S.boxText[box] or ""
		S.boxText[box] = ""
		if enter then watch(t) end
	end))
end
table.insert(S.conns, UIS.TextBoxFocused:Connect(hookBox))

-- hotkey G
table.insert(S.conns, UIS.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == CFG.KEY then
		trigger()
	end
end))

table.insert(S.conns, RunService.RenderStepped:Connect(tick))
table.insert(S.conns, LP.CharacterAdded:Connect(function()
	if S.on then restoreGhost() end
end))

-- =====================================================================
--  TINY ON-SCREEN BUTTON  (drag it anywhere)
-- =====================================================================
local gui = Instance.new("ScreenGui")
gui.Name = "GhostCmdUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 60
gui.IgnoreGuiInset = true
gui.Parent = LP:WaitForChild("PlayerGui")
S.gui = gui

local btn = Instance.new("TextButton")
btn.Name = "GhostBtn"
btn.Size = UDim2.fromOffset(126, 34)
btn.Position = UDim2.new(0, 12, 1, -96)
btn.BackgroundColor3 = Color3.fromRGB(22, 16, 34)
btn.BorderSizePixel = 0
btn.AutoButtonColor = true
btn.Text = "GHOST [G]"
btn.Font = Enum.Font.GothamBold
btn.TextSize = 13
btn.TextColor3 = Color3.fromRGB(200, 170, 255)
btn.TextXAlignment = Enum.TextXAlignment.Left
btn.Active = true
btn.Parent = gui
S.btn = btn

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = btn

local stroke = Instance.new("UIStroke")
stroke.Color = toastColor
stroke.Thickness = 1.4
stroke.Transparency = 0.35
stroke.Parent = btn

local padL = Instance.new("UIPadding")
padL.PaddingLeft = UDim.new(0, 10)
padL.PaddingRight = UDim.new(0, 8)
padL.Parent = btn

local lbl = Instance.new("TextLabel")
lbl.Size = UDim2.new(1, -10, 1, 0)
lbl.Position = UDim2.fromOffset(10, 0)
lbl.BackgroundTransparency = 1
lbl.Text = "ready"
lbl.Font = Enum.Font.GothamBold
lbl.TextSize = 11
lbl.TextColor3 = Color3.fromRGB(150, 140, 175)
lbl.TextXAlignment = Enum.TextXAlignment.Right
lbl.Parent = btn
S.lbl = lbl

refreshHud = function()
	if not S.gui or not S.gui.Parent then return end
	local now = os.clock()
	if now - S.lastHud < 0.08 then return end
	S.lastHud = now
	if S.on then
		btn.Text = "GHOST [G]"
		btn.BackgroundColor3 = Color3.fromRGB(52, 26, 96)
		local left = math.max(0, S.endAt - now)
		lbl.Text = string.format("%.1fs", left)
		lbl.TextColor3 = Color3.fromRGB(210, 180, 255)
	elseif S.cd and now < S.cdAt then
		btn.Text = "GHOST [G]"
		btn.BackgroundColor3 = Color3.fromRGB(22, 16, 34)
		lbl.Text = string.format("cd %.1fs", S.cdAt - now)
		lbl.TextColor3 = Color3.fromRGB(140, 130, 160)
	else
		btn.Text = "GHOST [G]"
		btn.BackgroundColor3 = Color3.fromRGB(22, 16, 34)
		lbl.Text = "ready"
		lbl.TextColor3 = Color3.fromRGB(150, 230, 170)
	end
end

btn.MouseButton1Click:Connect(function() trigger() end)

-- drag by the button
local dragging, dragStart, startPos = false, nil, nil
btn.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPos = btn.Position
	end
end)
table.insert(S.conns, UIS.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local d = input.Position - dragStart
		if d.Magnitude > 6 then
			btn.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end
end))
table.insert(S.conns, UIS.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = false
	end
end))

-- =====================================================================
--  API + UNLOAD
-- =====================================================================
env.GhostTrigger = trigger
env.GhostCmd_destroy = function()
	pcall(restoreGhost)
	for _, c in ipairs(S.conns) do pcall(function() c:Disconnect() end) end
	table.clear(S.conns)
	table.clear(S.boxText)
	if S.gui then pcall(function() S.gui:Destroy() end) S.gui = nil end
	print("[GHOST] unloaded")
end
env.GhostCmd = { destroy = env.GhostCmd_destroy, trigger = trigger, state = S }

refreshHud()
toast("loaded — /ghost in chat, G key, or the GHOST button")
