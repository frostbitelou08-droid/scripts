1	--[[
2	  /ghost  — swag chat command (standalone, runs next to any illegal-possession script)
3	  Type  /ghost  (or  ghost ) in chat:
4	    - 6s half-transparent body (alpha 0.55)
5	    - limbs non-collidable (feet kept on the floor so you don't fall through)
6	    - a loose ball within 14 studs sticks to your feet, like it's on a string
7	    - 8s cooldown, panel prints [GHOST] lines in the console
8	  Also callable from code:  getgenv().GhostTrigger()
9	]]
10	
11	local Players = game:GetService("Players")
12	local RunService = game:GetService("RunService")
13	local RS = game:GetService("ReplicatedStorage")
14	local LP = Players.LocalPlayer
15	
16	if getgenv().GhostCmd and type(getgenv().GhostCmd.destroy) == "function" then
17		pcall(getgenv().GhostCmd.destroy)
18	end
19	
20	local CFG = { TIME = 6, COOLDOWN = 8, ALPHA = 0.55, PULL = 14, PULL_SPEED = 85, MAX_GLUE = 11 }
21	
22	local S = { on = false, endAt = 0, cdAt = 0, saved = {}, conns = {}, ball = nil, ballScan = 0, cooldown = false }
23	
24	local function parts()
25		local c = LP.Character
26		if not c then return nil end
27		local root = c:FindFirstChild("HumanoidRootPart")
28		local hum = c:FindFirstChildOfClass("Humanoid")
29		if root and hum and hum.Health > 0 then return c, root, hum end
30	end
31	
32	local function toast(t)
33		print("[GHOST] " .. t)
34	end
35	
36	local function applyGhost()
37		local c = parts()
38		if not c then return false end
39		local list = {}
40		for _, d in ipairs(c:GetDescendants()) do
41			if d:IsA("BasePart") then table.insert(list, d) end
42		end
43		-- keep the lowest part solid so you still stand on the floor
44		local floorPart, lowY = nil, math.huge
45		for _, p in ipairs(list) do
46			local y = p.Position.Y
47			if y < lowY then lowY, floorPart = y, p end
48		end
49		S.saved = {}
50		for _, p in ipairs(list) do
51			table.insert(S.saved, {
52				part = p,
53				tr = p.Transparency,
54				ltm = p.LocalTransparencyModifier,
55				cc = p.CanCollide,
56			})
57			pcall(function()
58				p.Transparency = math.max(p.Transparency, CFG.ALPHA)
59				p.LocalTransparencyModifier = math.max(p.LocalTransparencyModifier, CFG.ALPHA)
60				if p ~= floorPart then p.CanCollide = false end
61			end)
62		end
63		S.on = true
64		S.endAt = os.clock() + CFG.TIME
65		S.cdAt = S.endAt + CFG.COOLDOWN
66		S.cooldown = true
67		return true
68	end
69	
70	local function restoreGhost()
71		for _, s in ipairs(S.saved) do
72			local p = s.part
73			if p and p.Parent then
74				pcall(function()
75					p.Transparency = s.tr
76					p.LocalTransparencyModifier = s.ltm
77					p.CanCollide = s.cc
78				end)
79			end
80		end
81		S.saved = {}
82		S.on = false
83	end
84	
85	local function findBall(root)
86		local now = os.clock()
87		if S.ball and S.ball.Parent and (S.ball.Position - root.Position).Magnitude <= CFG.PULL then
88			return S.ball
89		end
90		if now - S.ballScan < 0.25 then return S.ball end
91		S.ballScan = now
92		local best, bestD = nil, CFG.PULL
93		for _, d in ipairs(workspace:GetDescendants()) do
94			if d:IsA("BasePart") and d.Name:lower():find("ball") then
95				local dist = (d.Position - root.Position).Magnitude
96				if dist < bestD then best, bestD = d, dist end
97			end
98		end
99		S.ball = best
100		return best
101	end
102	
103	local function glue(dt)
104		local c, root = parts()
105		if not root then return end
106		local ball = findBall(root)
107		if not ball then return end
108		local target = root.CFrame * CFrame.new(0, -2.2, 2.0)
109		local d = target.Position - ball.Position
110		local dist = d.Magnitude
111		if dist > CFG.MAX_GLUE then return end
112		pcall(function() ball:SetNetworkOwner(LP) end)
113		local v = d * 14
114		if v.Magnitude > CFG.PULL_SPEED then v = v.Unit * CFG.PULL_SPEED end
115		ball.AssemblyLinearVelocity = Vector3.new(v.X, v.Y, v.Z)
116	end
117	
118	local function tick(dt)
119		local now = os.clock()
120		if S.on and now >= S.endAt then
121			restoreGhost()
122			toast("off")
123		end
124		if S.cooldown and not S.on and now >= S.cdAt then
125			S.cooldown = false
126			toast("ready")
127		end
128		if S.on then glue(dt) end
129	end
130	
131	local function trigger()
132		if S.on then restoreGhost() toast("off (early)") return end
133		if os.clock() < S.cdAt then
134			toast(string.format("cooldown %.1fs", S.cdAt - os.clock()))
135			return
136		end
137		if applyGhost() then
138			toast("ON " .. CFG.TIME .. "s — blind them")
139		else
140			toast("no character — spawn in first")
141		end
142	end
143	
144	getgenv().GhostTrigger = trigger
145	
146	-- chat hooks: new chat (TextChatService) + legacy chat, plus the panel's own Chat frame
147	local function watch(text)
148		if type(text) ~= "string" then return end
149		local cmd = text:lower():match("^%s*[/!]?%s*(%a+)%s*$")
150		if cmd == "ghost" then trigger() end
151	end
152	
153	-- new chat
154	pcall(function()
155		if TextChatService and TextChatService.SendingMessage then
156			table.insert(S.conns, TextChatService.SendingMessage:Connect(function(msg)
157				watch(msg and msg.Text)
158			end))
159		end
160	end)
161	-- legacy chat + anything the panel itself listens to
162	pcall(function()
163		local ev = RS:WaitForChild("DefaultChatSystemChatEvents", 5)
164		if ev and ev:FindFirstChild("SayMessageRequest") then
165			table.insert(S.conns, ev.SayMessageRequest.OnClientEvent:Connect(function(msg)
166				watch(msg)
167			end))
168		end
169	end)
170	
171	
172	table.insert(S.conns, RunService.RenderStepped:Connect(tick))
173	table.insert(S.conns, LP.CharacterAdded:Connect(function()
174		if S.on then restoreGhost() end
175	end))
176	
177	function getgenv().GhostCmd_destroy()
178		pcall(restoreGhost)
179		for _, c in ipairs(S.conns) do pcall(function() c:Disconnect() end) end
180		table.clear(S.conns)
181		toast("unloaded")
182	end
183	getgenv().GhostCmd = { destroy = getgenv().GhostCmd_destroy, trigger = trigger }
184	
185	toast("loaded — type /ghost in chat")