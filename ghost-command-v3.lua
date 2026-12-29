--[[
=====================================================================
  /ghost  v3  —  MAIN-VISIBLE  (float + orbit + spin + chat shout)
=====================================================================
  WHY the other account ("main") could not see v2:
    Transparency, Highlights, CanCollide and client-made parts are
    LOCAL ONLY - Roblox never replicates them to other players.
    What DOES replicate from your client:
      * your character's position / velocity (you own your root)
      * the ball's position (once you own it: setnetworkowner)
      * chat messages (TextChatService / SayMessageRequest)
  So v3 does all the 'looks like a ghost to everyone' stuff through
  the replicated channels:

    FLOAT  - root lifts ~3.2 studs and bobs (velocity -> replicates)
    ORBIT  - the ball is owned by you and spins around your body
             at 4.2 studs, 9.5 rad/s, bobbing (everyone sees it)
    SPIN   - your whole body twirls 13 rad/s while you float
    SHOUT  - real chat line so the server sees it too
    (plus the old local purple outline / transparency for YOUR eyes)

  UI: draggable panel bottom-left
      big GHOST (G) button
      MAIN / ORBIT / CHAT / SPIN  - 4 little on/off switches
      status line: ready / 5.1s / cd 7.9s

  FIRE IT:  type /ghost (or ghost) in game chat  |  press G  |  tap button
=====================================================================
]]

local Players      = game:GetService("Players")
local RunService   = game:GetService("RunService")
local UIS          = game:GetService("UserInputService")
local RS           = game:GetService("ReplicatedStorage")
local StarterGui   = game:GetService("StarterGui")
local LP           = Players.LocalPlayer
local env          = (getgenv and getgenv()) or _G

-- unload an older copy (v1/v2/v3)
pcall(function()
	local old = env.GhostCmd
	if type(old) == "table" and type(old.destroy) == "function" then pcall(old.destroy) end
	if type(env.GhostCmd_destroy) == "function" then pcall(env.GhostCmd_destroy) end
end)

local CFG = {
	TIME = 6,
	COOLDOWN = 8,
	ALPHA = 0.5,
	-- ball
	PULL = 16, PULL_SPEED = 120, STICK = 3.0,
	ORBIT_R = 4.2, ORBIT_H = 1.6, ORBIT_SPIN = 9.5, ORBIT_BOB = 0.35,
	ORBIT_REACH = 95, ORBIT_SPEED = 260,
	-- float
	FLOAT_H = 3.2, FLOAT_FREQ = 2.6, FLOAT_BOB = 0.32,
	-- spin
	SPIN_SPEED = 13,
	KEY = Enum.KeyCode.G,
}

local PURPLE = Color3.fromRGB(170, 120, 255)
local DARK   = Color3.fromRGB(22, 16, 34)
local CYAN   = Color3.fromRGB(120, 220, 255)

local S = {
	on = false, startAt = 0, endAt = 0, cdAt = 0, cd = false,
	saved = {}, hum = nil, char = nil, baseY = nil, spinAngle = 0,
	spinSaved = nil, lastLift = 0,
	conns = {}, gui = nil, btn = nil, statusLbl = nil, cdBar = nil, footLbl = nil,
	toggles = { main = true, orbit = true, shout = true, spin = true },
	tgBtn = {},
	ball = nil, ballScan = 0, nextOwn = 0, lastTrigger = 0,
	hl = nil, lastHud = 0, boxText = {},
}

local toastColor = PURPLE

local function toast(t)
	print("[GHOST] " .. tostring(t))
	pcall(function()
		StarterGui:SetCore("SendNotification", { Title = "GHOST", Text = tostring(t), Duration = 2.2 })
	end)
end

-- =====================================================================
--  UI FIRST  (so the panel is on screen no matter what happens later)
-- =====================================================================
local refreshHud, refreshToggles, trigger

local function makeInst(cls, parent, props)
	local i = Instance.new(cls)
	if props then
		for k, v in pairs(props) do
			if k ~= "Parent" then pcall(function() i[k] = v end) end
		end
	end
	i.Parent = parent
	return i
end

local function buildUI()
	local guiParent = LP:FindFirstChild("PlayerGui")
	if not guiParent then
		local okp, pg = pcall(function() return LP:WaitForChild("PlayerGui", 5) end)
		if okp and pg then guiParent = pg end
	end
	if not guiParent then
		local okh, h = pcall(function() return gethui and gethui() end)
		if okh and h then guiParent = h end
	end
	if not guiParent then guiParent = game:GetService("CoreGui") end

	local gui = makeInst("ScreenGui", guiParent, {
		Name = "GhostCmdUI", ResetOnSpawn = false, DisplayOrder = 65, IgnoreGuiInset = true,
	})
	S.gui = gui

	local panel = makeInst("Frame", gui, {
		Name = "Panel", Active = true, BorderSizePixel = 0,
		BackgroundColor3 = DARK, BackgroundTransparency = 0.04,
		Position = UDim2.new(0, 12, 1, -238),
		Size = UDim2.new(0, 200, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
	})
	makeInst("UICorner", panel, { CornerRadius = UDim.new(0, 10) })
	makeInst("UIStroke", panel, { Color = PURPLE, Thickness = 1.4, Transparency = 0.25 })
	local pad = makeInst("UIPadding", panel, {
		PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 8),
		PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8),
	})
	local list = makeInst("UIListLayout", panel, {
		Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder,
	})
	local function row(order, h)
		return makeInst("Frame", panel, {
			BackgroundTransparency = 1, BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, h), LayoutOrder = order,
		})
	end

	-- title row (drag handle) ---------------------------------------
	local titleRow = row(1, 20)
	titleRow.Active = true
	makeInst("TextLabel", titleRow, {
		BackgroundTransparency = 1, Size = UDim2.new(0.5, 0, 1, 0),
		Text = "GHOST", Font = Enum.Font.GothamBlack, TextSize = 15,
		TextColor3 = PURPLE, TextXAlignment = Enum.TextXAlignment.Left,
	})
	local statusLbl = makeInst("TextLabel", titleRow, {
		BackgroundTransparency = 1, Position = UDim2.new(0.5, 0, 0, 0),
		Size = UDim2.new(0.5, 0, 1, 0), Text = "ready",
		Font = Enum.Font.GothamBold, TextSize = 11,
		TextColor3 = Color3.fromRGB(150, 230, 170), TextXAlignment = Enum.TextXAlignment.Right,
	})
	S.statusLbl = statusLbl

	-- big GO button -------------------------------------------------
	local goRow = row(2, 34)
	local goBtn = makeInst("TextButton", goRow, {
		Size = UDim2.new(1, 0, 1, 0), BorderSizePixel = 0, AutoButtonColor = true,
		BackgroundColor3 = Color3.fromRGB(62, 30, 118),
		Text = "GHOST [G]", Font = Enum.Font.GothamBlack, TextSize = 15,
		TextColor3 = Color3.fromRGB(230, 210, 255),
	})
	makeInst("UICorner", goBtn, { CornerRadius = UDim.new(0, 8) })
	makeInst("UIStroke", goBtn, { Color = PURPLE, Thickness = 1.2, Transparency = 0.35 })
	S.btn = goBtn
	goBtn.MouseButton1Click:Connect(function() trigger() end)

	-- toggles row ---------------------------------------------------
	local tgRow = row(3, 26)
	local defs = { { "main", "MAIN" }, { "orbit", "ORBIT" }, { "shout", "CHAT" }, { "spin", "SPIN" } }
	for i, d in ipairs(defs) do
		local b = makeInst("TextButton", tgRow, {
			Size = UDim2.new(0.25, -3, 1, 0),
			Position = UDim2.fromOffset((i - 1) * (200 - 16) / 4, 0),
			BorderSizePixel = 0, AutoButtonColor = true,
			BackgroundColor3 = Color3.fromRGB(40, 30, 62),
			Text = d[2], Font = Enum.Font.GothamBold, TextSize = 10,
			TextColor3 = Color3.fromRGB(200, 190, 220),
		})
		makeInst("UICorner", b, { CornerRadius = UDim.new(0, 6) })
		S.tgBtn[d[1]] = b
		b.MouseButton1Click:Connect(function()
			S.toggles[d[1]] = not S.toggles[d[1]]
			if refreshToggles then refreshToggles() end
			toast(d[2]:lower() .. (S.toggles[d[1]] and " ON" or " OFF"))
		end)
	end

	-- cd bar --------------------------------------------------------
	local cdRow = row(4, 4)
	local cdBack = makeInst("Frame", cdRow, {
		Size = UDim2.new(1, 0, 1, 0), BorderSizePixel = 0,
		BackgroundColor3 = Color3.fromRGB(40, 32, 60),
	})
	makeInst("UICorner", cdBack, { CornerRadius = UDim.new(0, 2) })
	local cdBar = makeInst("Frame", cdBack, {
		Size = UDim2.new(0, 0, 1, 0), BorderSizePixel = 0,
		BackgroundColor3 = PURPLE,
	})
	makeInst("UICorner", cdBar, { CornerRadius = UDim.new(0, 2) })
	S.cdBar = cdBar

	-- footer --------------------------------------------------------
	local footRow = row(5, 24)
	local footLbl = makeInst("TextLabel", footRow, {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0),
		Text = "MAIN sees: float + ball orbit + spin + chat",
		Font = Enum.Font.Gotham, TextSize = 10, TextWrapped = true,
		TextColor3 = Color3.fromRGB(140, 130, 165), TextXAlignment = Enum.TextXAlignment.Left,
	})
	S.footLbl = footLbl

	-- drag by title row --------------------------------------------
	local dragging, dragStart, startPos = false, nil, nil
	titleRow.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = panel.Position
		end
	end)
	table.insert(S.conns, UIS.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - dragStart
			panel.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end))
	table.insert(S.conns, UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))
	return true
end

local okUI, errUI = pcall(buildUI)
if not okUI then
	toast("UI error: " .. tostring(errUI))
end

refreshToggles = function()
	for k, b in pairs(S.tgBtn) do
		local on = S.toggles[k] == true
		pcall(function()
			b.BackgroundColor3 = on and Color3.fromRGB(86, 44, 160) or Color3.fromRGB(34, 26, 50)
			b.TextColor3 = on and Color3.fromRGB(235, 220, 255) or Color3.fromRGB(120, 110, 145)
		end)
	end
end

refreshHud = function()
	if not S.gui or not S.gui.Parent then return end
	local now = os.clock()
	local lbl = S.statusLbl
	if not lbl then return end
	if S.on then
		local left = math.max(0, S.endAt - now)
		lbl.Text = string.format("%.1fs", left)
		lbl.TextColor3 = CYAN
	elseif S.cd and now < S.cdAt then
		lbl.Text = string.format("cd %.1fs", S.cdAt - now)
		lbl.TextColor3 = Color3.fromRGB(150, 140, 175)
	else
		lbl.Text = "ready"
		lbl.TextColor3 = Color3.fromRGB(150, 230, 170)
	end
	if S.cdBar then
		local span = CFG.TIME + CFG.COOLDOWN
		local since = now - (S.cdAt - span)
		pcall(function()
			S.cdBar.Size = UDim2.new(math.clamp(since / span, 0, 1), 0, 1, 0)
		end)
	end
end

-- =====================================================================
--  MODULE + BALL LOOKUP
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
--  CHAT SEND (replicates to the server -> main sees it)
-- =====================================================================
local function sendChat(msg)
	local sent = false
	pcall(function()
		local tcs = game:GetService("TextChatService")
		local channels = tcs:FindFirstChild("TextChannels")
		local ch = channels and channels:FindFirstChild("RBXGeneral")
		if ch and type(ch.SendAsync) == "function" then
			ch:SendAsync(msg)
			sent = true
		end
	end)
	if not sent then
		pcall(function()
			local folder = RS:FindFirstChild("DefaultChatSystemChatEvents")
			local remote = folder and folder:FindFirstChild("SayMessageRequest")
			if remote then
				remote:FireServer(msg, "All")
				sent = true
			end
		end)
	end
	return sent
end

-- =====================================================================
--  GHOST VISUAL (local look) + MAIN-VISIBLE MOTION
-- =====================================================================
local function applyVisual()
	for _, s in ipairs(S.saved) do
		local p = s.part
		if p and p.Parent then
			pcall(function()
				p.Transparency = s.tr >= 1 and s.tr or s.alpha
				p.LocalTransparencyModifier = s.ltm >= 1 and s.ltm or s.alpha
				p.CanCollide = s.collide
			end)
		end
	end
	if S.hl and S.hl.Parent then
		S.hl.FillTransparency = 0.72
		S.hl.OutlineTransparency = 0.1
	end
end

local function beginGhost()
	local c, root, hum = charParts()
	if not c or not root then return false end
	S.saved = {}
	local list = {}
	for _, d in ipairs(c:GetDescendants()) do
		if d:IsA("BasePart") then table.insert(list, d) end
	end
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

	S.char = c
	S.hum = hum
	S.baseY = root.Position.Y
	S.spinAngle = 0
	S.spinSaved = { autoRotate = hum.AutoRotate }
	if S.toggles.main and S.toggles.spin then
		pcall(function() hum.AutoRotate = false end)
	end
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
	if S.hl then pcall(function() S.hl:Destroy() end) S.hl = nil end
	if S.hum and S.hum.Parent and S.spinSaved then
		local ar = S.spinSaved.autoRotate
		pcall(function() S.hum.AutoRotate = ar ~= false end)
	end
	S.spinSaved = nil
	S.hum = nil
	S.char = nil
	S.on = false
end

-- =====================================================================
--  MAIN-VISIBLE TICK: float + spin (replicated via own root)
-- =====================================================================
local function motionTick(dt, now)
	local c, root, hum = charParts()
	if not root or not hum then return end
	local t = now - S.startAt

	if S.toggles.main then
		-- FLOAT: hold ~FLOAT_H studs above the height we started at, bobbing
		local targetY = S.baseY + CFG.FLOAT_H + math.sin(t * CFG.FLOAT_FREQ) * CFG.FLOAT_BOB
		local dy = targetY - root.Position.Y
		local vy = math.clamp(dy * 8, -18, 18)
		local v = root.AssemblyLinearVelocity
		pcall(function()
			root.AssemblyLinearVelocity = Vector3.new(v.X, vy, v.Z)
		end)
		-- detach from the ground once so the lift actually happens
		if vy > 2 and math.abs(v.Y) < 1 and now - S.lastLift > 0.12 then
			S.lastLift = now
			pcall(function() hum:ChangeState(Enum.HumanoidStateType.Freefall) end)
		end
	end

	if S.toggles.main and S.toggles.spin then
		pcall(function() hum.AutoRotate = false end)
		S.spinAngle = (S.spinAngle + CFG.SPIN_SPEED * dt) % (math.pi * 2)
		local pos = root.Position
		pcall(function()
			root.CFrame = CFrame.new(pos) * CFrame.Angles(0, S.spinAngle, 0)
		end)
	end
end

-- =====================================================================
--  BALL: orbit (main-visible) or classic magnet-to-feet
-- =====================================================================
local function ballTick(now)
	local c, root = charParts()
	if not root then return end
	local ball = findBall(root)
	if not ball or not ball.Parent then return end
	local fromRoot = ball.Position - root.Position
	local dist = fromRoot.Magnitude

	-- a ball you just hit is a shot: don't recall it
	local bv = ball.AssemblyLinearVelocity
	if bv.Magnitude > 60 then
		local away = bv.Unit:Dot((root.Position - ball.Position).Unit)
		if away < 0.25 then return end
	end

	if S.toggles.orbit then
		if dist > CFG.ORBIT_REACH then return end
		if now >= S.nextOwn then
			S.nextOwn = now + 0.09
			own(ball)
		end
		local t = now - S.startAt
		local ang = t * CFG.ORBIT_SPIN
		local target = root.Position + Vector3.new(
			math.cos(ang) * CFG.ORBIT_R,
			CFG.ORBIT_H + math.sin(t * 4.2) * CFG.ORBIT_BOB,
			math.sin(ang) * CFG.ORBIT_R
		)
		local d = target - ball.Position
		local dm = d.Magnitude
		local ok = pcall(function()
			if dm <= 1.4 then
				ball.CFrame = CFrame.new(target) * ball.CFrame.Rotation
				ball.AssemblyLinearVelocity = root.AssemblyLinearVelocity
				ball.AssemblyAngularVelocity = Vector3.zero
			else
				local v = d * 18 + root.AssemblyLinearVelocity
				if v.Magnitude > CFG.ORBIT_SPEED then v = v.Unit * CFG.ORBIT_SPEED end
				ball.AssemblyLinearVelocity = v
				ball.AssemblyAngularVelocity = Vector3.zero
			end
		end)
		if not ok then S.ball = nil end
		return
	end

	-- classic magnet-to-feet
	if dist > CFG.PULL then return end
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
trigger = function()
	local now = os.clock()
	if now - S.lastTrigger < 0.7 then return end
	S.lastTrigger = now
	if S.on then
		restoreGhost()
		if S.toggles.shout then sendChat("ghost off") end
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
		S.startAt = now
		S.endAt = now + CFG.TIME
		S.cdAt = S.endAt + CFG.COOLDOWN
		S.cd = true
		if S.toggles.shout then sendChat("ghost mode 6s") end
		toast("ON " .. CFG.TIME .. "s")
	else
		toast("no character - spawn in first")
	end
	refreshHud()
end

local function tick(dt)
	local now = os.clock()
	if S.on then
		if now >= S.endAt then
			restoreGhost()
			if S.toggles.shout then sendChat("ghost off") end
			toast("off")
		else
			applyVisual()
			motionTick(dt, now)
			ballTick(now)
		end
	end
	if S.cd and not S.on and now >= S.cdAt then
		S.cd = false
	end
	if now - S.lastHud >= 0.08 then
		S.lastHud = now
		refreshHud()
	end
end

-- =====================================================================
--  CHAT HOOKS (every path Roblox chat can use)
-- =====================================================================
local function watch(text)
	if type(text) ~= "string" then return end
	local clean = text:gsub("^%s+", ""):gsub("%s+$", "")
	local cmd = clean:match("^[/!]?%s*(%a+)")
	if cmd and cmd:lower() == "ghost" then trigger() end
end

table.insert(S.conns, LP.Chatted:Connect(function(msg) watch(msg) end))

pcall(function()
	local tcs = game:GetService("TextChatService")
	if tcs.MessageReceived then
		table.insert(S.conns, tcs.MessageReceived:Connect(function(message)
			local src = message.TextSource
			if src and src.UserId == LP.UserId then watch(message.Text) end
		end))
	end
	if tcs.SendingMessage then
		table.insert(S.conns, tcs.SendingMessage:Connect(function(msg)
			if msg then watch(msg.Text) end
		end))
	end
end)

pcall(function()
	local folder = RS:FindFirstChild("DefaultChatSystemChatEvents")
	local ev = folder and folder:FindFirstChild("OnMessageDoneFiltering")
	if ev and ev:IsA("RemoteEvent") then
		table.insert(S.conns, ev.OnClientEvent:Connect(function(data)
			if type(data) == "table" and data.SpeakerUserId == LP.UserId then watch(data.Message) end
		end))
	end
end)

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

if refreshToggles then pcall(refreshToggles) end
pcall(refreshHud)
toast("v3 loaded - /ghost in chat, G key, or the panel button")
