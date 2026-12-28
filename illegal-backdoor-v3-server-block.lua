--[[
=====================================================================
  BACKDOOR SPAWNER v3  ·  Illegal Soccer  ·  Delta (PC + mobile)
             v3 = SERVER ECHO + no-freeze block placement
=====================================================================
  0) SERVER ECHO (v3)  - the BLOCK button now also fires the best
               server route found (WIN / sweep) at the same spot so
               the MAIN account sees a real prop. "SEND SERVER [B]"
               = full sweep: spawn-ish remotes x block payloads; the
               first one that makes the SERVER spawn a part is saved
               and reused by every block/wall/platform after that.
               Blocks are placed CLEAR of your character (never on
               your feet) and auto-slide out of you if they overlap,
               so you don't get frozen inside your own block.
  1) SPAWN   - real-ball clone / big ball / block / wall / platform /
               throw, all at your crosshair.
  2) PROBE   - fires every spawn-looking remote with 11 payload shapes
               (each one also tries whatever ITEM is selected, e.g.
               RocketPunch — I cycles items, R probes item remotes)
               and watches Workspace.DescendantAdded. Anything that
               makes the SERVER create a part/model (so everyone sees
               it) lands in the WIN list. Tap a WIN to fire it again
               at your crosshair.
  3) LOG     - hooks __namecall and records every remote the GAME
               itself fires (with args). Tap a log line to re-fire it
               with its Vector3/CFrame swapped to your crosshair.

  KEYS: F = ball   G = block   P = probe smart   T = throw ball
        R = probe ITEM remotes   I = cycle ITEM (RocketPunch...)   C = clear
=====================================================================
]]

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local WS = game:GetService("Workspace")
local LP = Players.LocalPlayer
local G = getgenv()

do
	local old = G.BackdoorSpawner
	if type(old) == "table" and type(old.Destroy) == "function" then
		pcall(old.Destroy)
	end
end

local function exFn(name)
	local ok, f = pcall(function() return rawget(getfenv(), name) end)
	if ok and type(f) == "function" then return f end
	if type(G[name]) == "function" then return G[name] end
	return nil
end
local hookMeta = exFn("hookmetamethod")
local getNamecall = exFn("getnamecallmethod")

local S = {
	logOn = true,
	swap = true,
	aimRay = 260,
	mine = {},
	folder = nil,
	gui = nil,
	dead = false,
	hookDone = false,
	calls = {},
	wins = {},
	remotes = {},
	probing = false,
	info = "ready — F ball / G block / P probe",
	ballCache = nil,
	item = nil,
	items = {},
	probeItem = nil,
	conns = {},
	echoBusy = false,
	realRoute = nil,
	realKind = nil,
	autoServer = true,
	stickUntil = 0,
}

local KEYWORDS = {
	"spawn","create","reset","ball","item","prop","object","drop","place","throw",
	"use","fire","effect","fx","tool","admin","debug","command","give","summon",
	"clone","part","model","projectile","barricade","goal","celebrat","confetti",
	"firework","weapon","gun","grapple","jetpack","kick","trap","mine","c4","bomb","spray",
}

local function mineFolder()
	local f = S.folder
	if f and f.Parent then return f end
	f = WS:FindFirstChild("BackdoorProps")
	if not f then
		f = Instance.new("Folder")
		f.Name = "BackdoorProps"
		f.Parent = WS
	end
	S.folder = f
	return f
end

local function itemNames()
	local out, seen = {}, {}
	local function add(n)
		n = tostring(n)
		if #n > 0 and #n <= 32 and not seen[n] then
			seen[n] = true
			table.insert(out, n)
		end
	end
	local mods = RS:FindFirstChild("Modules")
	local items = mods and mods:FindFirstChild("Items")
	local okF, found = pcall(function() return mods and mods:FindFirstChild("Items", true) end)
	if okF and found then items = found end
	if items then
		if items:IsA("ModuleScript") then add(items.Name) end
		for _, c in ipairs(items:GetChildren()) do
			if c:IsA("ModuleScript") or c:IsA("Folder") or c:IsA("Configuration") then add(c.Name) end
		end
	end
	-- fallback: hunt for item/rocket/punch-named things anywhere in ReplicatedStorage
	if #out == 0 then
		local okA, all = pcall(function() return RS:GetDescendants() end)
		if okA then
			for _, d in ipairs(all) do
				if d:IsA("ModuleScript") or d:IsA("StringValue") or d:IsA("Folder") then
					local l = d.Name:lower()
					if l:find("rocket") or l:find("punch") or l:find("grapple")
						or l:find("jetpack") or l:find("item") or l:find("powerup") then
						add(d.Name)
					end
				end
			end
		end
	end
	table.sort(out)
	return out
end

local function aimCF(pushUp)
	local cam = WS.CurrentCamera
	if not cam then return CFrame.new(0, 20, 0) end
	local cf = cam.CFrame
	local params = RaycastParams.new()
	pcall(function() params.FilterType = Enum.RaycastFilterType.Exclude end)
	local excludeOk = false
	pcall(function()
		excludeOk = params.FilterType == Enum.RaycastFilterType.Exclude
		if not excludeOk then params.FilterType = Enum.RaycastFilterType.Blacklist end
	end)
	local ignore = { mineFolder() }
	if LP.Character then table.insert(ignore, LP.Character) end
	params.FilterDescendantsInstances = ignore
	pcall(function() params.IgnoreWater = true end)
	local hit = WS:Raycast(cf.Position, cf.LookVector * S.aimRay, params)
	if hit then
		return CFrame.new(hit.Position + hit.Normal * (pushUp or 0.5)), hit
	end
	return CFrame.new(cf.Position + cf.LookVector * 35), nil
end

local function track(inst)
	table.insert(S.mine, inst)
	return inst
end

local function findRealBallPart()
	local cached = S.ballCache
	if cached and cached.Parent and not cached:IsDescendantOf(mineFolder()) then return cached end
	local best = nil
	for _, d in ipairs(WS:GetDescendants()) do
		if d:IsA("BasePart") and not d:IsDescendantOf(mineFolder()) then
			local n = d.Name:lower()
			if n == "ball" or n == "soccerball" or n == "matchball" or n == "football" then
				best = d
				if n == "ball" then break end
			end
		end
	end
	S.ballCache = best
	return best
end

local function makeBall(scale, thrown)
	local cf = aimCF(2)
	local real = findRealBallPart()
	local part = nil
	if real then
		local ok, c = pcall(function() return real:Clone() end)
		if ok and typeof(c) == "Instance" and c:IsA("BasePart") then part = c end
	end
	if not part then
		part = Instance.new("Part")
		part.Shape = Enum.PartType.Ball
		part.Size = Vector3.new(3, 3, 3)
		part.Color = Color3.fromRGB(245, 245, 245)
		part.Material = Enum.Material.SmoothPlastic
	end
	part.Name = "BD_Ball"
	part.Anchored = false
	part.CanCollide = true
	if scale and scale ~= 1 then part.Size = part.Size * scale end
	pcall(function() part:SetNetworkOwner(LP) end)
	part.Parent = mineFolder()
	part.CFrame = cf
	if thrown then
		local cam = WS.CurrentCamera
		local dir = cam and cam.CFrame.LookVector or Vector3.new(0, 0, -1)
		pcall(function() part.AssemblyLinearVelocity = dir * 85 + Vector3.new(0, 12, 0) end)
	end
	track(part)
	S.info = thrown and "threw ball" or "spawned ball"
	return part
end

local function charBox(pad)
	local char = LP.Character
	if not char then return nil end
	pad = pad or 0.4
	local ok, cf, size = pcall(function() return char:GetBoundingBox() end)
	if ok and typeof(cf) == "CFrame" and typeof(size) == "Vector3" then
		return cf.Position, size + Vector3.new(pad * 2, pad * 2, pad * 2)
	end
	local root = char:FindFirstChild("HumanoidRootPart")
	if root then return root.Position, Vector3.new(4 + pad * 2, 6 + pad * 2, 4 + pad * 2) end
	return nil
end

local function boxHit(c1, s1, c2, s2)
	return math.abs(c1.X - c2.X) <= (s1.X + s2.X) * 0.5
		and math.abs(c1.Y - c2.Y) <= (s1.Y + s2.Y) * 0.5
		and math.abs(c1.Z - c2.Z) <= (s1.Z + s2.Z) * 0.5
end

-- push a prop out of your own hitbox so the character can never be trapped in it
local function clearSpot(cf, size)
	local cpos, csize = charBox(2.0)
	if not cpos then return cf end
	local pos = cf.Position
	if not boxHit(pos, size, cpos, csize) then return cf end
	local cam = WS.CurrentCamera
	local dir = cam and cam.CFrame.LookVector or Vector3.new(0, 0, -1)
	local flat = Vector3.new(dir.X, 0, dir.Z)
	if flat.Magnitude < 0.25 then
		flat = Vector3.new(pos.X - cpos.X, 0, pos.Z - cpos.Z)
	end
	if flat.Magnitude < 0.25 then flat = Vector3.new(0, 0, -1) end
	flat = flat.Unit
	local p = pos
	for _ = 1, 40 do
		p = p + flat * 0.5
		if not boxHit(p, size, cpos, csize) then break end
	end
	return CFrame.new(p) * cf.Rotation
end

local function makeProp(kind)
	local cam = WS.CurrentCamera
	local cf = aimCF(2)
	local p = Instance.new("Part")
	p.Name = "BD_" .. kind
	p.Anchored = true
	p.CanCollide = true
	p.Color = Color3.fromRGB(90, 200, 255)
	p.Material = Enum.Material.Neon
	p.Transparency = 0.2
	if kind == "Block" then
		p.Size = Vector3.new(4, 4, 4)
		p.CFrame = aimCF(2)
	elseif kind == "Wall" then
		local pos = aimCF(8).Position
		local dir = cam and cam.CFrame.LookVector or Vector3.new(0, 0, -1)
		local flat = Vector3.new(dir.X, 0, dir.Z)
		if flat.Magnitude < 0.05 then flat = Vector3.new(0, 0, -1) end
		flat = flat.Unit
		p.Size = Vector3.new(20, 16, 2)
		p.CFrame = CFrame.lookAt(pos, pos + flat)
	else -- Platform
		p.Size = Vector3.new(18, 1, 18)
		p.CFrame = aimCF(1)
		p.Transparency = 0.35
	end
	p.CFrame = clearSpot(p.CFrame, p.Size)
	p.Parent = mineFolder()
	track(p)
	S.stickUntil = os.clock() + 2.5
	S.info = "spawned " .. kind:lower()
	return p
end

-- slide any of OUR props that ended up overlapping you back out (no freeze)
local function unstick()
	local cpos, csize = charBox(0.4)
	if not cpos then return end
	for _, inst in ipairs(S.mine) do
		if inst and inst.Parent and inst:IsA("BasePart") and inst.Anchored then
			local pos = inst.Position
			if boxHit(pos, inst.Size, cpos, csize) then
				local flat = Vector3.new(pos.X - cpos.X, 0, pos.Z - cpos.Z)
				if flat.Magnitude < 0.25 then
					local cam = WS.CurrentCamera
					local d = cam and cam.CFrame.LookVector or Vector3.new(0, 0, -1)
					flat = Vector3.new(d.X, 0, d.Z)
				end
				if flat.Magnitude < 0.25 then flat = Vector3.new(0, 0, -1) end
				flat = flat.Unit
				local p = pos
				for _ = 1, 40 do
					p = p + flat * 0.5
					if not boxHit(p, inst.Size, cpos, csize) then break end
				end
				pcall(function() inst.CFrame = CFrame.new(p) * inst.CFrame.Rotation end)
			end
		end
	end
end

-- =====================================================================
--  REMOTES + REPLAY
-- =====================================================================
local function short(inst)
	local p = inst:GetFullName()
	p = p:gsub("^ReplicatedStorage%.", "")
	p = p:gsub("^ReplicatedFirst%.", "RF.")
	return p
end

local function fmtVal(v, depth)
	depth = depth or 0
	local t = typeof(v)
	if t == "Vector3" then
		return string.format("V3(%.0f,%.0f,%.0f)", v.X, v.Y, v.Z)
	elseif t == "CFrame" then
		local p = v.Position
		return string.format("CF(%.0f,%.0f,%.0f)", p.X, p.Y, p.Z)
	elseif t == "Instance" then
		return v.Name
	elseif t == "string" then
		if #v > 16 then return '"' .. v:sub(1, 14) .. '.."' end
		return '"' .. v .. '"'
	elseif t == "table" then
		if depth >= 2 then return "{..}" end
		local parts, n = {}, 0
		for k, x in pairs(v) do
			n += 1
			if n > 5 then table.insert(parts, "..") break end
			table.insert(parts, tostring(k) .. "=" .. fmtVal(x, depth + 1))
		end
		return "{" .. table.concat(parts, ",") .. "}"
	end
	return tostring(v)
end

local function fmtArgs(args)
	local parts = {}
	local n = args.n or #args
	for i = 1, n do
		if args[i] ~= nil then table.insert(parts, fmtVal(args[i])) end
	end
	return table.concat(parts, ", ")
end

local refreshUI

local function recordCall(remote, method, args)
	if not S.logOn or S.dead then return end
	local text = short(remote) .. " : " .. fmtArgs(args)
	table.insert(S.calls, 1, { remote = remote, method = method, args = args, text = text })
	if #S.calls > 10 then table.remove(S.calls, 11) end
	refreshUI()
end

local originalNamecall
local function installHook()
	if S.hookDone or S.dead then return end
	S.hookDone = true
	if not hookMeta or not getNamecall then return end
	pcall(function()
		originalNamecall = hookMeta(game, "__namecall", function(self, ...)
			if S.dead then return originalNamecall(self, ...) end
			local okM, method = pcall(getNamecall)
			if okM and (method == "FireServer" or method == "InvokeServer") and typeof(self) == "Instance"
				and (self:IsA("RemoteEvent") or self:IsA("UnreliableRemoteEvent") or self:IsA("RemoteFunction")) then
				pcall(recordCall, self, method, table.pack(...))
			end
			return originalNamecall(self, ...)
		end)
	end)
end

local function swapAim(v, pos, cf)
	local t = typeof(v)
	if t == "Vector3" then
		return pos
	elseif t == "CFrame" then
		return cf
	elseif t == "table" then
		local c = {}
		local any = false
		for k, x in pairs(v) do
			local nt = typeof(x)
			if nt == "Vector3" or nt == "CFrame" or nt == "table" then
				any = true
				c[k] = swapAim(x, pos, cf)
			else
				c[k] = x
			end
		end
		if not any then
			if c.Position == nil then c.Position = pos end
			if c.CFrame == nil then c.CFrame = cf end
		end
		return c
	end
	return v
end

local function fire(remote, method, args, useSwap, cfOverride)
	if not remote or not remote.Parent then return false end
	local n = args and (args.n or #args) or 0
	local out = table.pack()
	local cf = cfOverride
	if not cf then cf = aimCF(1) end
	local pos = cf.Position
	for i = 1, n do
		local v = args[i]
		if useSwap and S.swap then
			out[i] = swapAim(v, pos, cf)
		else
			out[i] = v
		end
	end
	out.n = n
	local ok, err = pcall(function()
		if method == "InvokeServer" and remote:IsA("RemoteFunction") then
			remote:InvokeServer(table.unpack(out, 1, n))
		else
			remote:FireServer(table.unpack(out, 1, n))
		end
	end)
	return ok, err
end

local function collectRemotes()
	local list, seen = {}, {}
	local function addAll(root)
		if not root then return end
		for _, d in ipairs(root:GetDescendants()) do
			if not seen[d] and (d:IsA("RemoteEvent") or d:IsA("UnreliableRemoteEvent") or d:IsA("RemoteFunction")) then
				seen[d] = true
				table.insert(list, d)
			end
		end
	end
	addAll(RS)
	addAll(game:GetService("ReplicatedFirst"))
	table.sort(list, function(a, b) return a:GetFullName() < b:GetFullName() end)
	S.remotes = list
	return list
end

local function isRelevant(remote)
	local name = remote:GetFullName():lower()
	for _, w in ipairs(KEYWORDS) do
		if name:find(w, 1, true) then return true end
	end
	for _, it in ipairs(itemNames()) do
		if name:find(it:lower(), 1, true) then return true end
	end
	return false
end

local function buildPayloads(pos, cf, item)
	item = (type(item) == "string" and #item > 0) and item or "Ball"
	return {
		{ "pos", { pos } },
		{ "item+pos", { item, pos } },
		{ "tbl-item", { { Item = item, Position = pos, CFrame = cf } } },
		{ "action-item", { { Action = "Spawn", Item = item, Name = item, Position = pos, CFrame = cf } } },
		{ "use-item", { { Use = item, Item = item, Position = pos, CFrame = cf, Direction = cf.LookVector } } },
		{ "kind-item", { { Kind = item, Name = item, Type = item, Position = pos, CFrame = cf } } },
		{ "str+pos", { item, pos } },
		{ "tbl-pos", { { Position = pos } } },
		{ "tbl-cf", { { CFrame = cf } } },
		{ "kind-spawn", { { Kind = "Spawn", Position = pos, Name = item, Type = item } } },
		{ "nil", {} },
	}
end

local function probeList(list, label)
	if S.probing then return end
	S.probing = true
	S.info = "probing " .. label .. " (" .. #list .. " remotes)..."
	refreshUI()
	task.spawn(function()
		local found = 0
		for _, remote in ipairs(list) do
			if S.dead then break end
			if remote.Parent then
				local method = remote:IsA("RemoteFunction") and "InvokeServer" or "FireServer"
				local cf, _ = aimCF(1)
				local pos = cf.Position
				for _, pl in ipairs(buildPayloads(pos, cf, S.probeItem or S.item)) do
					if S.dead then break end
					local payload = pl[2]
					local added = {}
					local conn = WS.DescendantAdded:Connect(function(d)
						table.insert(added, d)
					end)
					pcall(function()
						if method == "InvokeServer" then
							task.spawn(function()
								pcall(function() remote:InvokeServer(table.unpack(payload, 1, #payload)) end)
							end)
						else
							remote:FireServer(table.unpack(payload, 1, #payload))
						end
					end)
					task.wait(0.14)
					conn:Disconnect()
					local rep = nil
					for _, d in ipairs(added) do
						if d.Parent and not d:IsDescendantOf(mineFolder())
							and not (LP.Character and d:IsDescendantOf(LP.Character)) then
							if d:IsA("Model") or d:IsA("BasePart") then
								rep = d
								break
							end
							if not rep and (d:IsA("Folder") or d:IsA("Attachment")) then rep = d end
						end
					end
					if rep then
						local win = {
							remote = remote, method = method, args = payload, label = pl[1],
							kind = rep.ClassName .. " " .. rep.Name,
						}
						table.insert(S.wins, 1, win)
						if #S.wins > 8 then table.remove(S.wins, 9) end
						if not S.realRoute then S.realRoute = win end
						found += 1
						S.info = "WIN " .. short(remote) .. " [" .. pl[1] .. "] -> " .. win.kind
						refreshUI()
						task.wait(0.05)
						break
					end
				end
			end
		end
		S.probing = false
		S.info = "probed " .. label .. " · " .. #list .. " remotes · " .. found .. " new · " .. #S.wins .. " wins"
		refreshUI()
		pcall(function() if BACKDOOR_spawnSound then BACKDOOR_spawnSound() end end)
	end)
end

local function smartList()
	local out = {}
	for _, r in ipairs(S.remotes) do
		if r.Parent and isRelevant(r) then table.insert(out, r) end
	end
	if #out == 0 then out = S.remotes end
	return out
end

local ITEM_WORDS = { "item", "use", "tool", "weapon", "projectile", "rocket", "punch", "give", "equip", "action", "powerup", "ability" }

local function itemList()
	local out = {}
	local chosen = (S.item or ""):lower()
	for _, r in ipairs(S.remotes) do
		if r.Parent then
			local n = r:GetFullName():lower()
			local hit = false
			for _, w in ipairs(ITEM_WORDS) do
				if n:find(w, 1, true) then hit = true break end
			end
			if not hit and chosen ~= "" and n:find(chosen, 1, true) then hit = true end
			if not hit then
				for _, it in ipairs(S.items) do
					if n:find(it:lower(), 1, true) then hit = true break end
				end
			end
			if hit then table.insert(out, r) end
		end
	end
	if #out == 0 then out = smartList() end
	return out
end

local function pickDefaultItem()
	for _, n in ipairs(S.items or {}) do
		local l = n:lower()
		if l:find("rocket") or l:find("punch") then return n end
	end
	if S.items and #S.items > 0 then return S.items[1] end
	return "Ball"
end

local function cycleItem()
	S.items = itemNames()
	if #S.items == 0 then S.items = { "Ball" } end
	local idx = 0
	for i, n in ipairs(S.items) do
		if n == S.item then idx = i break end
	end
	S.item = S.items[(idx % #S.items) + 1]
	S.info = "item: " .. S.item .. " (R / PROBE ITEM = spawn-probe with this item)"
	refreshUI()
end

local function clearMine()
	local n = 0
	for _, inst in ipairs(S.mine) do
		if inst and inst.Parent then
			pcall(function() inst:Destroy() end)
			n += 1
		end
	end
	table.clear(S.mine)
	local f = S.folder
	if f and f.Parent then
		for _, c in ipairs(f:GetChildren()) do
			pcall(function() c:Destroy() end)
		end
	end
	S.info = "cleared " .. n .. " props"
	refreshUI()
end

-- =====================================================================
--  SERVER ECHO  —  make the block REAL (main / everyone sees it)
-- =====================================================================
local function blockPayloads(pos, cf, size)
	local sz = size or Vector3.new(4, 4, 4)
	return {
		{ "blk-use", { { Use = "Block", Item = "Block", Kind = "Block", Position = pos, CFrame = cf, Size = sz, Anchored = true } } },
		{ "blk-part", { { Class = "Part", Type = "Block", Name = "Block", Action = "Spawn", Position = pos, CFrame = cf, Size = sz, Anchored = true } } },
		{ "blk-args", { "Block", pos, sz } },
		{ "blk-cf", { "Block", cf, sz } },
		{ "barricade", { "Barricade", pos } },
		{ "barricade-tbl", { { Item = "Barricade", Position = pos, CFrame = cf, Direction = cf.LookVector } } },
	}
end

local function isServerNew(d)
	return d ~= nil and d.Parent ~= nil
		and not d:IsDescendantOf(mineFolder())
		and not (LP.Character and d:IsDescendantOf(LP.Character))
		and (d:IsA("BasePart") or d:IsA("Model"))
end

local function watchFire(remote, method, args, useSwap, waitT, cfOverride)
	local added = {}
	local conn = WS.DescendantAdded:Connect(function(d) table.insert(added, d) end)
	fire(remote, method, args, useSwap, cfOverride)
	task.wait(waitT or 0.26)
	conn:Disconnect()
	for _, d in ipairs(added) do
		if isServerNew(d) then return d end
	end
	return nil
end

-- echo a prop to the server. deep=false: reuse known WIN routes only (fast).
-- deep=true: sweep every spawn-ish remote with block payloads (V).
local function serverEcho(cf, size, kind, deep)
	if S.echoBusy then return end
	S.echoBusy = true
	S.info = "server echo (" .. tostring(kind or "Block") .. ")..."
	refreshUI()
	task.spawn(function()
		local pos = cf.Position
		local hit, route = nil, nil
		local cands, seenR = {}, {}
		local function addCand(remote, method, args, label)
			if remote and remote.Parent and not seenR[remote] then
				seenR[remote] = true
				table.insert(cands, {
					remote = remote,
					method = method or (remote:IsA("RemoteFunction") and "InvokeServer" or "FireServer"),
					args = args,
					label = label or "win",
				})
			end
		end
		if S.realRoute then addCand(S.realRoute.remote, S.realRoute.method, S.realRoute.args, S.realRoute.label) end
		for _, w in ipairs(S.wins) do addCand(w.remote, w.method, w.args, w.label) end
		for i, c in ipairs(cands) do
			if S.dead then break end
			S.info = "echo try " .. i .. "/" .. #cands .. " " .. short(c.remote)
			refreshUI()
			local d = watchFire(c.remote, c.method, c.args, true, 0.26, cf)
			if d then
				hit = d
				route = c
				break
			end
		end

		if not hit and deep then
			if #S.remotes == 0 then collectRemotes() end
			local list, seen2 = {}, {}
			for _, r in ipairs(smartList()) do
				if r.Parent and not seen2[r] then seen2[r] = true table.insert(list, r) end
			end
			for _, r in ipairs(itemList()) do
				if r.Parent and not seen2[r] then seen2[r] = true table.insert(list, r) end
			end
			for i, r in ipairs(list) do
				if S.dead then break end
				S.info = "server sweep " .. i .. "/" .. #list .. " " .. short(r)
				refreshUI()
				local method = r:IsA("RemoteFunction") and "InvokeServer" or "FireServer"
				for _, pl in ipairs(blockPayloads(pos, cf, size)) do
					local d = watchFire(r, method, pl[2], false, 0.16, cf)
					if d then
						hit = d
						route = { remote = r, method = method, args = pl[2], label = pl[1] }
						break
					end
				end
				if hit then break end
			end
		end

		S.echoBusy = false
		if hit then
			S.realRoute = route
			S.realKind = hit.Name
			S.info = "REAL " .. hit.ClassName .. " " .. hit.Name .. " — main sees it (via " .. short(route.remote) .. ")"
		elseif deep then
			S.info = "no server spawn — PROBE SMART [P], then tap a WIN, or LOG a real prop use"
		else
			S.info = "local only (no WIN yet) — press B for the full server sweep"
		end
		refreshUI()
	end)
end

-- spawn a prop and (auto) echo it to the server at the same spot
local function spawnProp(kind, deep)
	local ok, p = pcall(makeProp, kind)
	if not ok or not p then return nil end
	if S.autoServer and not S.echoBusy then
		pcall(serverEcho, p.CFrame, p.Size, kind, deep == true)
	end
	return p
end

-- =====================================================================
--  UI
-- =====================================================================
local gui = Instance.new("ScreenGui")
gui.Name = "BackdoorSpawnerUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 60
gui.IgnoreGuiInset = true
gui.Parent = LP:WaitForChild("PlayerGui")
S.gui = gui

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.new(0, 272, 0, 0)
panel.AutomaticSize = Enum.AutomaticSize.Y
panel.Position = UDim2.new(1, -284, 0, 72)
panel.BackgroundColor3 = Color3.fromRGB(14, 18, 24)
panel.BackgroundTransparency = 0.06
panel.BorderSizePixel = 0
panel.Active = true
panel.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = panel

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(255, 170, 60)
stroke.Thickness = 1.5
stroke.Transparency = 0.35
stroke.Parent = panel

local pad = Instance.new("UIPadding")
pad.PaddingTop = UDim.new(0, 8)
pad.PaddingBottom = UDim.new(0, 10)
pad.PaddingLeft = UDim.new(0, 10)
pad.PaddingRight = UDim.new(0, 10)
pad.Parent = panel

local list = Instance.new("UIListLayout")
list.Padding = UDim.new(0, 5)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Parent = panel

local function newRow(order, height)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, height)
	row.BackgroundTransparency = 1
	row.LayoutOrder = order
	row.Parent = panel
	return row
end

local function makeBtn(parent, text, col, count, bg, textSize)
	local gap = 5
	local w = 1 / count
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(w, -gap, 1, 0)
	b.Position = UDim2.new(col * w, gap * 0.5, 0, 0)
	b.BackgroundColor3 = bg or Color3.fromRGB(30, 38, 48)
	b.BorderSizePixel = 0
	b.TextColor3 = Color3.fromRGB(240, 245, 250)
	b.TextSize = textSize or 12
	b.Font = Enum.Font.GothamBold
	b.Text = text
	b.AutoButtonColor = true
	b.TextTruncate = Enum.TextTruncate.AtEnd
	b.Parent = parent
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 8)
	c.Parent = b
	return b
end

local titleRow = newRow(1, 24)
titleRow.Active = true
local titleLbl = Instance.new("TextLabel")
titleLbl.Size = UDim2.new(0.58, 0, 1, 0)
titleLbl.BackgroundTransparency = 1
titleLbl.Text = "BACKDOOR SPAWNER"
titleLbl.TextColor3 = Color3.fromRGB(255, 190, 90)
titleLbl.Font = Enum.Font.GothamBlack
titleLbl.TextSize = 13
titleLbl.TextXAlignment = Enum.TextXAlignment.Left
titleLbl.Parent = titleRow
local statusLbl = Instance.new("TextLabel")
statusLbl.Size = UDim2.new(0.42, 0, 1, 0)
statusLbl.Position = UDim2.new(0.58, 0, 0, 0)
statusLbl.BackgroundTransparency = 1
statusLbl.Text = "local"
statusLbl.TextColor3 = Color3.fromRGB(160, 170, 180)
statusLbl.Font = Enum.Font.GothamBold
statusLbl.TextSize = 11
statusLbl.TextXAlignment = Enum.TextXAlignment.Right
statusLbl.Parent = titleRow

local rowS1 = newRow(2, 30)
local ballBtn = makeBtn(rowS1, "BALL [F]", 0, 3, Color3.fromRGB(34, 84, 60))
local bigBtn = makeBtn(rowS1, "BIG BALL", 1, 3, Color3.fromRGB(34, 84, 60))
local blockBtn = makeBtn(rowS1, "BLOCK [G]", 2, 3, Color3.fromRGB(34, 62, 90))

local rowS2 = newRow(3, 30)
local wallBtn = makeBtn(rowS2, "WALL", 0, 3, Color3.fromRGB(34, 62, 90))
local platBtn = makeBtn(rowS2, "PLATFORM", 1, 3, Color3.fromRGB(34, 62, 90))
local throwBtn = makeBtn(rowS2, "THROW [T]", 2, 3, Color3.fromRGB(34, 84, 60))

local rowS3 = newRow(8, 30)
local echoBtn = makeBtn(rowS3, "SEND SERVER [B]", 0, 2, Color3.fromRGB(120, 70, 24))
local autoBtn = makeBtn(rowS3, "AUTO-SRV: ON", 1, 2, Color3.fromRGB(34, 102, 74))

local rowP = newRow(4, 30)
local probeS = makeBtn(rowP, "PROBE SMART [P]", 0, 2, Color3.fromRGB(90, 56, 24))
local probeA = makeBtn(rowP, "PROBE ALL", 1, 2, Color3.fromRGB(90, 56, 24))

local rowI = newRow(7, 30)
local itemBtn = makeBtn(rowI, "ITEM: - [I]", 0, 2, Color3.fromRGB(108, 46, 88))
local probeI = makeBtn(rowI, "PROBE ITEM [R]", 1, 2, Color3.fromRGB(108, 46, 88))

local rowT = newRow(5, 26)
local swapBtn = makeBtn(rowT, "AIM SWAP: ON", 0, 2, Color3.fromRGB(30, 38, 48), 11)
local logBtn = makeBtn(rowT, "LOG: ON", 1, 2, Color3.fromRGB(30, 38, 48), 11)

local infoLbl = Instance.new("TextLabel")
infoLbl.LayoutOrder = 6
infoLbl.Size = UDim2.new(1, 0, 0, 0)
infoLbl.AutomaticSize = Enum.AutomaticSize.Y
infoLbl.BackgroundTransparency = 1
infoLbl.TextWrapped = true
infoLbl.Text = S.info
infoLbl.TextColor3 = Color3.fromRGB(255, 200, 120)
infoLbl.Font = Enum.Font.Gotham
infoLbl.TextSize = 11
infoLbl.TextXAlignment = Enum.TextXAlignment.Left
infoLbl.Parent = panel

local winBtns = {}
for i = 1, 4 do
	local b = makeBtn(panel, "", 0, 1, Color3.fromRGB(74, 46, 120), 11)
	b.LayoutOrder = 10 + i
	b.Size = UDim2.new(1, 0, 0, 24)
	b.Visible = false
	b.Position = UDim2.fromOffset(0, 0)
	b.TextXAlignment = Enum.TextXAlignment.Left
	b.Parent = panel
	winBtns[i] = b
end

local logBtns = {}
for i = 1, 5 do
	local b = makeBtn(panel, "", 0, 1, Color3.fromRGB(24, 44, 56), 10)
	b.LayoutOrder = 20 + i
	b.Size = UDim2.new(1, 0, 0, 22)
	b.Visible = false
	b.Position = UDim2.fromOffset(0, 0)
	b.TextXAlignment = Enum.TextXAlignment.Left
	b.Parent = panel
	logBtns[i] = b
end

local function trimText(s, max)
	if #s <= max then return s end
	return s:sub(1, max - 2) .. ".."
end

refreshUI = function()
	if S.dead or not gui then return end
	infoLbl.Text = S.info
	statusLbl.Text = S.probing and "probing..." or (S.echoBusy and "echo..." or (S.realRoute and "SERVER ok" or (S.logOn and "log on" or "local")))
	echoBtn.Text = S.echoBusy and "SERVER..." or "SEND SERVER [B]"
	autoBtn.Text = "AUTO-SRV: " .. (S.autoServer and "ON" or "OFF")
	autoBtn.BackgroundColor3 = S.autoServer and Color3.fromRGB(34, 102, 74) or Color3.fromRGB(30, 38, 48)
	probeS.Text = S.probing and "PROBING..." or "PROBE SMART [P]"
	itemBtn.Text = "ITEM: " .. trimText(S.item or "-", 15) .. " [I]"
	probeI.Text = S.probing and "PROBING..." or "PROBE ITEM [R]"
	swapBtn.Text = "AIM SWAP: " .. (S.swap and "ON" or "OFF")
	swapBtn.BackgroundColor3 = S.swap and Color3.fromRGB(34, 102, 74) or Color3.fromRGB(30, 38, 48)
	logBtn.Text = "LOG: " .. (S.logOn and "ON" or "OFF")
	logBtn.BackgroundColor3 = S.logOn and Color3.fromRGB(34, 102, 74) or Color3.fromRGB(30, 38, 48)
	for i, b in ipairs(winBtns) do
		local w = S.wins[i]
		if w then
			b.Visible = true
			b.Text = "WIN " .. trimText(short(w.remote), 26) .. " [" .. w.label .. "]"
		else
			b.Visible = false
		end
	end
	for i, b in ipairs(logBtns) do
		local c = S.calls[i]
		if c then
			b.Visible = true
			b.Text = "LOG " .. trimText(c.text, 42)
		else
			b.Visible = false
		end
	end
end

ballBtn.MouseButton1Click:Connect(function() pcall(makeBall, 1, false) refreshUI() end)
bigBtn.MouseButton1Click:Connect(function() pcall(makeBall, 2.6, false) refreshUI() end)
blockBtn.MouseButton1Click:Connect(function() spawnProp("Block") refreshUI() end)
wallBtn.MouseButton1Click:Connect(function() spawnProp("Wall") refreshUI() end)
platBtn.MouseButton1Click:Connect(function() spawnProp("Platform") refreshUI() end)
echoBtn.MouseButton1Click:Connect(function()
	pcall(serverEcho, aimCF(2), Vector3.new(4, 4, 4), "Block", true)
end)
autoBtn.MouseButton1Click:Connect(function()
	S.autoServer = not S.autoServer
	refreshUI()
end)
throwBtn.MouseButton1Click:Connect(function() pcall(makeBall, 1, true) refreshUI() end)
probeS.MouseButton1Click:Connect(function()
	collectRemotes()
	probeList(smartList(), "smart")
end)
probeA.MouseButton1Click:Connect(function()
	collectRemotes()
	probeList(S.remotes, "all")
end)
probeI.MouseButton1Click:Connect(function()
	collectRemotes()
	probeList(itemList(), "item " .. tostring(S.item))
end)
itemBtn.MouseButton1Click:Connect(function()
	cycleItem()
end)
swapBtn.MouseButton1Click:Connect(function()
	S.swap = not S.swap
	refreshUI()
end)
logBtn.MouseButton1Click:Connect(function()
	S.logOn = not S.logOn
	refreshUI()
end)
for i, b in ipairs(winBtns) do
	b.MouseButton1Click:Connect(function()
		local w = S.wins[i]
		if not w then return end
		local ok, err = fire(w.remote, w.method, w.args, true)
		S.info = ok and ("fired " .. trimText(short(w.remote), 30)) or ("err " .. tostring(err))
		refreshUI()
	end)
end
for i, b in ipairs(logBtns) do
	b.MouseButton1Click:Connect(function()
		local c = S.calls[i]
		if not c then return end
		local ok, err = fire(c.remote, c.method, c.args, true)
		S.info = ok and ("re-fired " .. trimText(short(c.remote), 30)) or ("err " .. tostring(err))
		refreshUI()
	end)
end

-- title bar drag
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

local function onKey(key)
	if key == Enum.KeyCode.F then
		pcall(makeBall, 1, false)
	elseif key == Enum.KeyCode.G then
		spawnProp("Block")
	elseif key == Enum.KeyCode.B then
		pcall(serverEcho, aimCF(2), Vector3.new(4, 4, 4), "Block", true)
	elseif key == Enum.KeyCode.Y then
		S.autoServer = not S.autoServer
		S.info = "auto server echo: " .. (S.autoServer and "ON" or "OFF")
	elseif key == Enum.KeyCode.P then
		collectRemotes()
		probeList(smartList(), "smart")
	elseif key == Enum.KeyCode.R then
		collectRemotes()
		probeList(itemList(), "item " .. tostring(S.item))
	elseif key == Enum.KeyCode.I then
		cycleItem()
	elseif key == Enum.KeyCode.T then
		pcall(makeBall, 1, true)
	elseif key == Enum.KeyCode.C then
		clearMine()
	end
	refreshUI()
end

table.insert(S.conns, UIS.InputBegan:Connect(function(input, gp)
	if gp or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
	onKey(input.KeyCode)
end))

-- =====================================================================
--  BOOT
-- =====================================================================
installHook()
collectRemotes()
S.items = itemNames()
S.item = pickDefaultItem()
local icons = S.items
S.info = "remotes " .. #S.remotes .. " · items: " .. (#icons > 0 and table.concat(icons, ", ") or "-") .. " · item: " .. tostring(S.item) .. " — P probe · B send server · G block"
refreshUI()

-- watchdog: if one of our blocks ends up overlapping you, slide it out (no freeze)
task.spawn(function()
	while not S.dead do
		task.wait(0.2)
		if os.clock() < S.stickUntil then
			pcall(unstick)
		end
	end
end)

function _G.BD3Echo(deep)
	pcall(serverEcho, aimCF(2), Vector3.new(4, 4, 4), "Block", deep ~= false)
end

function S.Destroy()
	S.dead = true
	pcall(clearMine)
	for _, c in ipairs(S.conns) do pcall(function() c:Disconnect() end) end
	table.clear(S.conns)
	if gui then pcall(function() gui:Destroy() end) end
	S.gui = nil
	if G.BackdoorSpawner == S then G.BackdoorSpawner = nil end
end

G.BackdoorSpawner = S
print("[Backdoor v3] ready. F=ball G=block P=probe B=send-server T=throw R=item probe I=cycle item C=clear — item: " .. tostring(S.item))
