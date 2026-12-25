-- Illegal Soccer full API probe v3 (for the from-scratch project)
-- Run this in Delta (MuMu Player) while you are IN A MATCH.
-- Read-only: it presses no keys and moves nothing.
-- It prints a full API dump and copies it to the clipboard.

local RS = game:GetService("ReplicatedStorage")
local PLRS = game:GetService("Players")
local MARKET = game:GetService("MarketplaceService")
local TEAMS = game:GetService("Teams")
local out = {}
local total = 0
local MAXLINES = 2600
local cut = false

local function add(s)
	total += 1
	if #out < MAXLINES then
		out[#out + 1] = tostring(s)
	else
		cut = true
	end
end

local function instPath(inst)
	if inst == nil then
		return "nil"
	end
	local ok, s = pcall(function()
		return inst:GetFullName()
	end)
	return (ok and s) or tostring(inst)
end

local function valStr(v)
	local t = typeof(v)
	if t == "string" then
		if #v > 160 then
			v = string.sub(v, 1, 160) .. "..."
		end
		return string.format("%q", v)
	elseif t == "Instance" then
		return "Instance<" .. instPath(v) .. ">"
	elseif t == "EnumItem" then
		return "Enum." .. tostring(v)
	elseif t == "table" then
		return "table"
	elseif t == "function" then
		return "function"
	else
		return tostring(v)
	end
end

local function addAttrs(label, inst)
	if inst == nil then
		return
	end
	local ok, attrs = pcall(function()
		return inst:GetAttributes()
	end)
	if not ok or type(attrs) ~= "table" then
		return
	end
	local keys = {}
	for k in pairs(attrs) do
		keys[#keys + 1] = k
	end
	table.sort(keys, function(a, b)
		return tostring(a) < tostring(b)
	end)
	for _, k in ipairs(keys) do
		add("  " .. label .. " attr " .. tostring(k) .. " : " .. typeof(attrs[k]) .. " = " .. valStr(attrs[k]))
	end
end

add("===== ILLEGAL SOCCER API PROBE v3 =====")
add("Read-only dump. Run while IN A MATCH. PlaceId=" .. tostring(game.PlaceId) .. " JobId=" .. tostring(game.JobId))
local okG, gi = pcall(function()
	return MARKET:GetProductInfo(game.PlaceId)
end)
if okG and type(gi) == "table" then
	add("Game: " .. tostring(gi.Name) .. " | creator: " .. tostring(gi.Creator and gi.Creator.Name) .. " | updated: " .. tostring(gi.Updated))
end
if type(identifyexecutor) == "function" then
	local okE, en = pcall(identifyexecutor)
	add("Executor: " .. tostring(okE and en or "?"))
end
local okDate, dateStr = pcall(os.date, "!%Y-%m-%dT%H:%M:%SZ")
add("UTC: " .. tostring(okDate and dateStr or "?"))

-- 1. every ModuleScript under ReplicatedStorage / ReplicatedFirst
local modules = {}
local seenMod = {}
local function walkMods(node, prefix, depth)
	if depth > 7 then
		return
	end
	local ok, kids = pcall(function()
		return node:GetChildren()
	end)
	if not ok then
		return
	end
	for _, c in ipairs(kids) do
		if c:IsA("ModuleScript") then
			if not seenMod[c] then
				seenMod[c] = true
				modules[#modules + 1] = { path = prefix .. c.Name, obj = c }
			end
		elseif c:IsA("Folder") or c:IsA("Configuration") or c:IsA("Model") or c:IsA("Actor") then
			walkMods(c, prefix .. c.Name .. ".", depth + 1)
		end
	end
end
walkMods(RS, "", 0)
local okRF, RF = pcall(function()
	return game:GetService("ReplicatedFirst")
end)
if okRF and RF then
	walkMods(RF, "ReplicatedFirst.", 0)
end

local PRIORITY = {
	"Controls", "Dodge", "Slide", "Shoot", "Kick", "Sprint", "CharacterControllers",
	"Hitbox", "ActorTeams", "Pass", "Ball", "Lob", "Flick", "Curve", "Goal", "Keeper",
	"Team", "Match", "Input", "Action", "Player", "Character", "Item", "Gadget",
}
local function rankPath(p)
	for i, k in ipairs(PRIORITY) do
		if string.find(p, k, 1, true) then
			return i
		end
	end
	return #PRIORITY + 1
end
table.sort(modules, function(a, b)
	local ra, rb = rankPath(a.path), rankPath(b.path)
	if ra ~= rb then
		return ra < rb
	end
	return a.path < b.path
end)

add("")
add("----- MODULE TREE (" .. #modules .. " ModuleScripts, priority order) -----")
for i, e in ipairs(modules) do
	add(string.format("%3d. %s", i, e.path))
end

-- 2. require + dump every module (bounded)
local function dumpTable(tbl, indent, depth, maxDepth, seen, budget)
	if budget.used >= budget.max then
		budget.cut = true
		return
	end
	local keys = {}
	for k in pairs(tbl) do
		keys[#keys + 1] = k
	end
	table.sort(keys, function(a, b)
		return tostring(a) < tostring(b)
	end)
	for _, k in ipairs(keys) do
		if budget.used >= budget.max then
			budget.cut = true
			return
		end
		local v = tbl[k]
		local tv = typeof(v)
		budget.used += 1
		if tv == "table" then
			local n = 0
			for _ in pairs(v) do
				n += 1
			end
			add(indent .. tostring(k) .. " : table[" .. n .. "]")
			if depth < maxDepth and n > 0 and n <= 120 and not seen[v] then
				seen[v] = true
				dumpTable(v, indent .. "  ", depth + 1, maxDepth, seen, budget)
			end
		else
			add(indent .. tostring(k) .. " : " .. tv .. " = " .. valStr(v))
		end
	end
end

local function hasFunction(mod, name)
	local ok, res = pcall(function()
		return type(mod[name]) == "function"
	end)
	return ok and res
end

add("")
add("----- MODULE DETAILS -----")
local controlsMod, controlsPath = nil, nil
for _, e in ipairs(modules) do
	local ok, mod = pcall(require, e.obj)
	add("")
	add("## " .. e.path .. " | require=" .. (ok and "OK" or ("ERROR: " .. tostring(mod))))
	if ok then
		add("   returns: " .. typeof(mod))
		if type(mod) == "table" then
			local isPriority = rankPath(e.path) <= #PRIORITY
			local isControls = string.find(e.path, "Controls", 1, true) ~= nil
			local budget = { used = 0, max = isControls and 220 or (isPriority and 110 or 50) }
			local seen = { [mod] = true }
			local okDump, dumpErr = pcall(dumpTable, mod, "   ", 0, isControls and 4 or (isPriority and 2 or 1), seen, budget)
			if not okDump then
				add("   (dump error: " .. tostring(dumpErr) .. ")")
			end
			if budget.cut then
				add("   ...(module dump cut at " .. budget.max .. " lines)")
			end
			local okMt, mt = pcall(function()
				return getmetatable(mod)
			end)
			if okMt and type(mt) == "table" then
				add("   [metatable]")
				local b2 = { used = 0, max = 40 }
				dumpTable(mt, "     ", 0, 1, { [mt] = true, [mod] = true }, b2)
				if b2.cut then
					add("     ...(metatable cut)")
				end
			end
			if hasFunction(mod, "IsAvailable") and hasFunction(mod, "CreateInput") and not controlsMod then
				controlsMod, controlsPath = mod, e.path
			end
		end
		if type(mod) == "table" and not controlsMod and string.find(string.lower(e.path), "controls", 1, true) then
			controlsMod, controlsPath = mod, e.path
		end
	end
end

-- 3. test candidate action names against the Controls module
add("")
if controlsMod then
	add("----- CONTROLS ACTIONS (" .. tostring(controlsPath) .. ") -----")
	local ACTION_CANDIDATES = {
		"Shoot", "Kick", "KickCharge", "ShootCharge", "Lob", "LobKick", "LobShot",
		"Flick", "FlickShot", "DribblePast", "Dribble", "Curve", "CurveShot", "Swerve",
		"Slide", "Tackle", "SlideTackle", "Jump", "Sprint", "Pass", "PassBall",
		"Through", "ThroughBall", "Chip", "ChipShot", "Volley", "Header", "Block",
		"Switch", "SwitchPlayer", "Request", "RequestBall", "CallForPass", "Item",
		"Item1", "Item2", "UseItem", "Punch", "Hit", "PowerShot", "Finesse", "FinesseShot",
		"CurveLeft", "CurveRight", "Action1", "Action2", "Dodge", "DribblePastPlayer",
	}
	local names, seenN = {}, {}
	local function pushName(s)
		if type(s) ~= "string" then
			return
		end
		if #s < 2 or #s > 44 then
			return
		end
		if not string.match(s, "^[%a][%w_ ]*$") then
			return
		end
		if not seenN[s] then
			seenN[s] = true
			names[#names + 1] = s
		end
	end
	for _, s in ipairs(ACTION_CANDIDATES) do
		pushName(s)
	end
	local seenT, explored = {}, 0
	local function collectNames(tbl, depth)
		if type(tbl) ~= "table" or seenT[tbl] or depth > 4 or explored >= 300 then
			return
		end
		seenT[tbl] = true
		for k, v in pairs(tbl) do
			explored += 1
			if type(k) == "string" then
				pushName(k)
			end
			if type(v) == "string" then
				pushName(v)
			elseif type(v) == "table" then
				collectNames(v, depth + 1)
			end
			if explored >= 300 then
				break
			end
		end
	end
	collectNames(controlsMod, 0)
	table.sort(names)
	local availCount = 0
	for _, nm in ipairs(names) do
		local okA, res = pcall(function()
			return controlsMod.IsAvailable(nm)
		end)
		if not okA then
			okA, res = pcall(function()
				return controlsMod:IsAvailable(nm)
			end)
		end
		if okA and res == true then
			availCount += 1
		end
		local line = "  " .. nm .. " | available=" .. (okA and tostring(res) or ("ERR " .. tostring(res)))
		local bparts = {}
		for k, f in pairs(controlsMod) do
			if type(f) == "function" and type(k) == "string" then
				local lk = string.lower(k)
				if string.find(lk, "key", 1, true) or string.find(lk, "bind", 1, true) then
					local okB, r = pcall(f, nm)
					if not okB or r == nil then
						okB, r = pcall(f, controlsMod, nm)
					end
					if okB and r ~= nil then
						bparts[#bparts + 1] = k .. "=" .. valStr(r)
					end
				end
			end
		end
		table.sort(bparts)
		if #bparts > 0 then
			line = line .. " | " .. table.concat(bparts, ", ")
		end
		add(line)
	end
	add("  tested=" .. #names .. " available=" .. availCount)
else
	add("----- CONTROLS ACTIONS: module not found -----")
end

-- 4. remotes and ValueBase state objects under ReplicatedStorage
local okD, desc = pcall(function()
	return RS:GetDescendants()
end)

add("")
add("----- REMOTES (RemoteEvent / UnreliableRemoteEvent / RemoteFunction / BindableEvent) -----")
local remoteCount = 0
if okD then
	for _, c in ipairs(desc) do
		local cls = c.ClassName
		if cls == "RemoteEvent" or cls == "UnreliableRemoteEvent" or cls == "RemoteFunction" or cls == "BindableEvent" then
			remoteCount += 1
			if remoteCount <= 180 then
				local p = string.gsub(instPath(c), "^ReplicatedStorage%.", "")
				add("  " .. p .. " : " .. cls)
			end
		end
	end
end
if remoteCount > 180 then
	add("  ...(" .. remoteCount .. " total)")
end
add("  total=" .. remoteCount)

add("")
add("----- VALUE OBJECTS UNDER ReplicatedStorage -----")
local valueCount = 0
if okD then
	for _, c in ipairs(desc) do
		if c:IsA("ValueBase") then
			valueCount += 1
			if valueCount <= 80 then
				local pv = "?"
				pcall(function()
					pv = valStr(c.Value)
				end)
				local p = string.gsub(instPath(c), "^ReplicatedStorage%.?", "")
				add("  " .. p .. " : " .. c.ClassName .. " = " .. pv)
			end
		end
	end
end
if valueCount > 80 then
	add("  ...(" .. valueCount .. " total)")
end
add("  total=" .. valueCount)

-- 5. ball
add("")
add("----- BALL -----")
local ball = nil
pcall(function()
	ball = workspace:FindFirstChild("Ball")
	if not ball then
		ball = workspace:FindFirstChild("Ball", true)
	end
end)
if ball then
	add("path=" .. instPath(ball) .. " | class=" .. ball.ClassName .. " | parent=" .. instPath(ball.Parent))
	if ball:IsA("BasePart") then
		add("position=" .. tostring(ball.Position) .. " | size=" .. tostring(ball.Size) .. " | velocity=" .. tostring(ball.AssemblyLinearVelocity))
		add("canCollide=" .. tostring(ball.CanCollide) .. " | anchored=" .. tostring(ball.Anchored) .. " | massless=" .. tostring(ball.Massless))
		pcall(function()
			add("shape=" .. tostring(ball.Shape))
			add("customPhysicalProperties=" .. tostring(ball.CustomPhysicalProperties))
		end)
	end
	addAttrs("Ball", ball)
	local okC, kids = pcall(function()
		return ball:GetChildren()
	end)
	if okC then
		for _, c in ipairs(kids) do
			add("  child " .. c.Name .. " : " .. c.ClassName)
		end
	end
else
	add("Ball NOT FOUND (is a match loaded?)")
end

-- 6. workspace: root objects + goal-like parts
add("")
add("----- WORKSPACE ROOT -----")
local okW, wkids = pcall(function()
	return workspace:GetChildren()
end)
if okW then
	for _, c in ipairs(wkids) do
		if c:IsA("Folder") or c:IsA("Model") then
			local kc = 0
			pcall(function()
				kc = #c:GetChildren()
			end)
			add("  " .. c.Name .. " : " .. c.ClassName .. " children=" .. kc)
		else
			add("  " .. c.Name .. " : " .. c.ClassName)
		end
	end
end
add("Workspace.Gravity=" .. tostring(workspace.Gravity))

add("")
add("----- GOAL-LIKE PARTS (BaseParts with goal/net/pitch/field/ball in the name) -----")
local okWD, wdesc = pcall(function()
	return workspace:GetDescendants()
end)
if okWD then
	local shown = 0
	local matches = 0
	for _, c in ipairs(wdesc) do
		if c:IsA("BasePart") then
			local nm = string.lower(c.Name)
			if string.find(nm, "goal", 1, true) or string.find(nm, "net", 1, true) or string.find(nm, "pitch", 1, true) or string.find(nm, "field", 1, true) or string.find(nm, "ball", 1, true) then
				matches += 1
				if shown < 60 then
					shown += 1
					add("  " .. instPath(c) .. " : " .. c.ClassName)
				end
			end
		end
	end
	if matches > shown then
		add("  ...(" .. matches .. " matches, showing " .. shown .. ")")
	end
	add("  matches=" .. matches)
else
	add("  (workspace descendants unavailable)")
end

-- 7. players, teams, local character
add("")
add("----- PLAYERS / TEAMS -----")
local okT, teams = pcall(function()
	return TEAMS:GetTeams()
end)
if okT and teams then
	add("Teams service: " .. #teams .. " teams")
	for _, t in ipairs(teams) do
		add("  team " .. t.Name .. " color=" .. tostring(t.TeamColor))
	end
end
local plr = PLRS.LocalPlayer
if plr then
	add("LocalPlayer: " .. tostring(plr.Name) .. " | Team=" .. tostring(plr.Team) .. " | TeamColor=" .. tostring(plr.TeamColor))
	addAttrs("LocalPlayer", plr)
	local ch = plr.Character
	if ch then
		add("Character: " .. instPath(ch) .. " class=" .. ch.ClassName)
		local okCh, chKids = pcall(function()
			return ch:GetChildren()
		end)
		if okCh then
			for _, c in ipairs(chKids) do
				add("  child " .. c.Name .. " : " .. c.ClassName)
			end
		end
		addAttrs("Character", ch)
		local hum = nil
		pcall(function()
			hum = ch:FindFirstChildOfClass("Humanoid")
		end)
		if hum then
			add("Humanoid: Health=" .. tostring(hum.Health) .. " MaxHealth=" .. tostring(hum.MaxHealth) .. " WalkSpeed=" .. tostring(hum.WalkSpeed) .. " JumpPower=" .. tostring(hum.JumpPower) .. " State=" .. tostring(hum:GetState()))
		end
	else
		add("Character: nil")
	end
end
local okP, players = pcall(function()
	return PLRS:GetPlayers()
end)
if okP and players then
	add("Players: " .. #players)
	local n = 0
	for _, p in ipairs(players) do
		n += 1
		if n <= 40 then
			local tn = "?"
			pcall(function()
				tn = tostring(p.Team)
			end)
			add("  " .. tostring(p.Name) .. " | Team=" .. tn .. " | char=" .. tostring(p.Character ~= nil))
		end
	end
end

add("")
add("----- ATTRIBUTES (ROOT) -----")
addAttrs("ReplicatedStorage", RS)
addAttrs("Workspace", workspace)

if cut then
	out[#out + 1] = "...[probe truncated at " .. MAXLINES .. " lines; total attempted " .. total .. "]"
end
out[#out + 1] = "===== END PROBE ====="
local text = table.concat(out, "\n")
print(text)
local okClip, clipErr = pcall(function()
	setclipboard(text)
end)
if okClip then
	print("[probe] Copied " .. #text .. " chars to clipboard. Paste it under PROBE OUTPUT in the ChatGPT prompt.")
else
	print("[probe] Clipboard failed (" .. tostring(clipErr) .. ") - copy the text above from the console.")
end
local okWr = pcall(function()
	writefile("illegal-probe-output.txt", text)
end)
if okWr then
	print("[probe] Also saved illegal-probe-output.txt in your executor workspace.")
end
return text
