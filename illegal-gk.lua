-- ============================================================
--  Illegal Soccer - GK ANYWHERE  (illegal-gk.lua)  v15
--  v15: your v14 scan showed the BALL was still NOT found (BALL: NIL) even while
--  you had it, because the script only looked at workspace.Ball. New:
--   - the ball is found by exact name ANYWHERE in the Workspace, else any
--     BasePart with "ball" in its name (nearest to you); SCAN lists them all,
--     dumps Workspace attributes, the Modules.Ball.* modules and Remotes.Ball
--   - SCAN now log EVERY Kick/Tackle/ActionUpdate packet both ways (untruncated)
--     so a working Pass and the rejected Kick can be compared
--   - the keeper clear is a KICK-kind "Throw" command (GetClearCommand); v15
--     also try the game's own forced-clear path (GoalkeeperRole.HandleForcedClear,
--     Shoot.StartForcedClear) and ActionRemoteProtocol.Send/Start with the
--     clear command, plus GoalkeeperActions.TryKickCrowdingOpponent/StartJump
--  v14 header kept:
--  v14: YOUR v13 SCAN SHOWED NO BALL IN THE WORLD (ball=nil), so every kick was
--  rejected by the server for that reason. New:
--   - SCAN starts with a BALL line (position + distance) and PUNCH LOG records
--     the ball distance at every attempt
--   - the keeper clear is also sent in the game's real ActionCommand shape
--     (ShotTime / ActionId / AimDirection vector / Mode / PlayerVelocity - the
--     exact fields the game's own GoalkeeperDive command carries), trying
--     Mode = GoalkeeperClear, GoalkeeperPunch, Clear, Punch, Kick
--   - SCAN dumps the action modules (ActionCommands, ActionRemoteProtocol,
--     ActionMotion, ChargedAction, KickCore, Shoot, GoalkeeperRole): keys +
--     function internals (constants/upvalues)
--   - the game's own Kick input is now held 0.12s (was press+release instantly)
--  v13: user bindings: Kick = key "0", GK punch = Left mouse button.
--   - PUNCH also send a REAL left-mouse click through VirtualInputManager (the
--     game's own keeper-punch input path), press + release 0.14s later
--   - SCAN dumps the Controls module: every action name, what it is bound to,
--     and whether CreateInput / IsAvailable work for it
--   - ClearBall is called with the context in arg 4 (its real signature)
--   - synthetic clear context now also carries GetAttackGoalPosition +
--     GetFieldDirections, and a RequestInput that returns a mock input
--  v12: PUNCH context fix. The v11 scan proved ClearBall/GetClearCommand take a
--  context object (arg 2) with RequestInput + GetDefendGoalPosition; passing a
--  Vector3/nil made every clear call error out. v12:
--   - SCAN searches every ModuleScript for a table with RequestInput /
--     GetDefendGoalPosition (the clear context) and dumps it
--   - SCAN dumps ClearBall/GetClearCommand internals (upvalues + constants when
--     the executor exposes debug.getupvalue / getupvalues / getconstants)
--   - PUNCH TEST call GetClearCommand / ClearBall with that context (the game's
--     own if found, else a synthetic one), log every attempt on its own line
--     (no more 900-char joined message that cut the list off)
--   - GoalkeeperRole.HandleInputBegan / HandleInputEnded are wrapped too, so the
--     game's own keeper input path shows up in ROLE LOG
--  v10: FAST STANDUP. Patch the game's GoalkeeperDive timings (movement restore
--  1.125s -> 0.4s, animation stop 1.3s -> 0.5s, repeat delay 1.875 -> 0.35,
--  ragdoll buffer 2 -> 0.15), stop the dive/get-up animation right after the dive,
--  call GoalkeeperDivePresentation.Stop + CharacterControllers.ReleaseWalking/
--  EndActionMotionOwnership/Resume, and keep unlimited stamina while GK ANYWHERE
--  is ON. SCAN prints FAST STANDUP / DIVE ANIM IDS / DIVE CONSTS / STAND LOG.
--  v9: PUNCH TEST (tries every keeper-clear path, logs arity + full error +
--  v9: PUNCH TEST (tries every keeper-clear path, logs arity + full error +
--  which one got a reply from the server), and NO STANDUP (kills the get-up
--  animation after a keeper dive: humanoid GettingUp state + getup anim tracks).
--  v8 header kept below:
--  v8: keeper PUNCH fix. The punch (keeper clear) never worked because the
--  game only send a normal Kick (Mode="Kick") which the server reject. v8 drive
--  the game's own keeper clear (Modules.Actions.GoalkeeperActions: ClearBall /
--  GetClearCommand) directly whenever you kick while GK ANYWHERE is ON, it also
--  force the game's keeper checks (MatchSettings keeper predicates +
--  GoalkeeperRole.IsGoalkeeper) to answer true, and it find the Tackle remote to
--  send the clear command. New PUNCH button + P key to test, SCAN prints
--  PRED WRAP and PUNCH LOG. v7 header kept below:
--  v7: the scans proved the server accept the keeper dive INSIDE the box and
--  reject it outside, so v7 measure WHAT the gate is. Every dive (sent and
--  answered) is logged together with your position, the ball position/velocity
--  and your distance to the goal keeper parts (DIVE VERDICT + DIVE CTX lines in
--  SCAN, and the dive line on the panel now say ACCEPTED / REJECTED).
--  Keeper API probes now print the error text, and more keeper functions are
--  probed (dive distance/travel/direction, positioning field directions, clear).
--  the server answer TackleEffect "GoalkeeperDiveStarted" now count as ACCEPTED.
--  v6 header kept below:
--  v6: SCAN now find out WHY the server reject the keeper dive/punch:
--  - full untruncated dump of the Tackle ActionCommand both ways
--  - hooks the game's GoalkeeperRole module (HandleExecuteRejected, Dive,
--    OnRoleChanged, UpdateControlState, IsGoalkeeper...) and logs the calls
--  - probes the keeper API with your character (IsGoalkeeper, validation
--    distance range, home position, dive/catch state)
--  - dumps every goalkeeper module Constants table
--  - panel status line shows the server's verdict (ACCEPTED / REJECTED)
--  v4 header kept below:
--  Holds the game's keeper flag on YOUR character anywhere on the field
--  (ActiveGoalkeeper attribute + any keeper-ish attribute the game uses).
--  Never walks you. Buttons: GK ANYWHERE ON/OFF | SCAN | UNLOAD [H]  (key G)
--  v4: SCAN also sniffs game remotes (what the server/game send when you
--  really become keeper), ProximityPrompts, keeper value objects, the
--  attribute change log, and every keeper-ish MatchSettings function.
--  v5: SCAN now find out WHO walks you: it wrap the game's
--  CharacterControllers.SetMoveCommand, record which module call it and block
--  keeper-positioning calls while ON, log the controller's move command +
--  your position, and dump the keys of every goalkeeper module.
-- ============================================================

local VERSION = "15"
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer

local env = (type(getgenv) == "function" and getgenv()) or _G
if env.IllegalGKStop then pcall(env.IllegalGKStop) end

local S = {
  alive = true, on = true,
  names = { ActiveGoalkeeper = true },
  pinFixes = 0, lastPin = 0, nextUi = 0, errs = 0, lastErr = "",
  gk = nil, dmg = nil, zone = nil, paths = nil,
  char = nil, ui = nil, conns = {},
  setterTried = {}, setterNote = "-",
  scanTest = "-",
  selfSet = false,
  ctl = nil, ctlOrig = nil, wrapNote = "-", ctlTried = 0,
  moveCalls = 0, walkBlock = 0, moveSrc = {}, moveLog = {},
  posLog = {}, nextPosLog = 0,
  attrLog = {},
  outLog = {}, inLog = {},
  inHook = false, hookErr = "none", hookOk = false,
  outN = 0, inN = 0,
  tackLog = {}, roleLog = {}, verdict = "-",
  roleMod = nil, roleTried = 0, roleHookNote = "-",
  diveVerdict = "-", diveAt = "",
  predWrapped = 0, predOrig = {}, roleGkForced = false, predNote = "-",
  tackleRemote = nil, punchArmed = false, punchSent = nil, pendingPunch = nil,
  lastPunch = 0, punchNote = "-", punchLog = {}, punchFires = 0, punchTries = 0,
  punchReplies = {}, punchLabel = nil, punchLabelAt = 0, punchShootPath = "-",
  noStandup = true, animNote = "-", animChar = nil, animLog = {}, stateLog = {},
  standupKills = 0, stateKills = 0, lastDiveSeen = -99,
  diveConstNote = "-", diveConstDone = false, diveAnimIds = {}, diveStart = -99,
  fastStage = 0, fastRestores = 0, fastStops = 0, standLog = {},
  stamNote = "-", stamNext = 0, lastKickAt = 0, releaseAt = nil, unfreezeN = 0, kickLog = {}, frozenNote = "-", diveCtlForced = false, nextCtlState = 0,
  clearCtx = nil, clearCtxPath = "-", clearCtxHits = {}, clearCtxDone = false,
  clickN = 0, clickNote = "-", clickLog = {},
  ballPart = nil, ballAt = 0,
}

local MATCH_PATH = "Modules.Gameplay.MatchSettings"
local CTL_PATH = "Modules.Characters.CharacterControllers"
local KEEPER_MOD_PATHS = {
  "Modules.Gameplay.GoalkeeperPositioning",
  "Modules.Gameplay.GoalkeeperPrediction",
  "Client.Gameplay.Player.GoalkeeperRole",
  "Modules.Actions.GoalkeeperActions",
  "Modules.Actions.GoalkeeperDive",
  "Modules.Actions.GoalkeeperDiveAssist",
  "Modules.Actions.GoalkeeperCatch",
  "Modules.Actions.GoalkeeperDiveReplication",
  "Client.Gameplay.Actions.GoalkeeperDivePresentation",
}
local SKIP = {
  MovementUpdate = true, MovementSnapshot = true, MovementCorrection = true,
  MovementRehandshake = true, DiagnosticPing = true, StreamStall = true,
  MovementBoost = true, Typing = true, Presence = true, State = true, Tilt = true,
}
local RING = 70

local function requireMatch()
  local ok, mod = pcall(function()
    local node = RS
    for part in string.gmatch(MATCH_PATH, "[^.]+") do
      node = node and node:FindFirstChild(part)
      if not node then return nil end
    end
    if not node or not node:IsA("ModuleScript") then return nil end
    return require(node)
  end)
  if ok then return mod end
  return nil
end

local matchMod = nil

local function matchFn(name, arg)
  if not matchMod then matchMod = requireMatch() end
  if not matchMod or type(matchMod[name]) ~= "function" then return nil end
  local ok, res = pcall(matchMod[name], arg)
  if ok and type(res) == "boolean" then return res end
  return nil
end

local function requirePath(path)
  local ok, mod = pcall(function()
    local node = RS
    for part in string.gmatch(path, "[^.]+") do
      node = node and node:FindFirstChild(part)
      if not node then return nil end
    end
    if not node or not node:IsA("ModuleScript") then return nil end
    return require(node)
  end)
  if ok then return mod end
  return nil
end

-- wrap the game's CharacterControllers.SetMoveCommand so we can see (and while
-- GK ANYWHERE is ON, block) the keeper-positioning auto-walk.
local function installWalkBlock()
  local now = os.clock()
  if S.ctl then return end
  if now < S.ctlTried + 1 then return end
  S.ctlTried = now
  local ctl = requirePath(CTL_PATH)
  if not ctl then S.wrapNote = "no module"; return end
  S.ctl = ctl
  local orig = ctl.SetMoveCommand
  if type(orig) ~= "function" then S.wrapNote = "no SetMoveCommand"; return end
  S.ctlOrig = orig
  local okW, errW = pcall(function()
    ctl.SetMoveCommand = function(character, dir, ...)
      S.moveCalls += 1
      local okD, dSrc, dLine, dName = false, nil, nil, nil
      if type(debug) == "table" and type(debug.info) == "function" then
        okD, dSrc, dLine, dName = pcall(debug.info, 3, "sln")
      end
      local src = "?" .. ":" .. tostring(dLine or 0) .. " " .. tostring(dName or "?")
      if okD and dSrc then src = tostring(dSrc) .. ":" .. tostring(dLine or 0) .. " " .. tostring(dName or "?") end
      local lsrc = string.lower(src)
      local keeperCall = (lsrc:find("keeper", 1, true) ~= nil) or (lsrc:find("goalkeeper", 1, true) ~= nil)
      S.moveSrc[src] = (S.moveSrc[src] or 0) + 1
      if S.on and keeperCall then
        S.walkBlock += 1
        if #S.moveLog < 14 then
          S.moveLog[#S.moveLog + 1] = string.format("%.1f BLOCK %s v=%s", os.clock() % 1000, src, tostring(dir))
        end
        return
      end
      if #S.moveLog < 14 and S.moveCalls % 20 == 1 then
        S.moveLog[#S.moveLog + 1] = string.format("%.1f pass %s v=%s", os.clock() % 1000, src, tostring(dir))
      end
      return orig(character, dir, ...)
    end
  end)
  if okW then S.wrapNote = "wrapped" else S.wrapNote = "wrap err: " .. tostring(errW) end
end

local function dumpMod(path)
  local mod = requirePath(path)
  if not mod then return nil end
  if type(mod) ~= "table" then return path .. " -> " .. typeof(mod) end
  local keys, n = {}, 0
  for k, v in pairs(mod) do
    n += 1
    if n <= 44 then
      local sv = tostring(k) .. ":" .. typeof(v)
      if type(v) == "boolean" or type(v) == "number" or type(v) == "string" then sv = sv .. "=" .. tostring(v) end
      keys[#keys + 1] = sv
    end
  end
  table.sort(keys)
  return path .. " (" .. n .. "): " .. table.concat(keys, ", ")
end

local function scanKeeperModules()
  local out = {}
  for _, p in ipairs(KEEPER_MOD_PATHS) do
    local ok, line = pcall(dumpMod, p)
    if ok and line then out[#out + 1] = line end
  end
  return out
end

-- compact one-line description of a value (for the remote sniffer)
local function descVal(v, depth)
  depth = depth or 0
  local okT, t = pcall(typeof, v)
  if not okT then t = type(v) end
  if t == "Vector3" or t == "Vector2" or t == "CFrame" or t == "Color3" or t == "UDim2" or t == "Instance" then return tostring(v) end
  if t == "table" and depth < 2 then
    local parts, n = {}, 0
    for k, val in pairs(v) do
      n += 1
      if n > 8 then parts[#parts + 1] = "..."; break end
      parts[#parts + 1] = tostring(k) .. "=" .. descVal(val, depth + 1)
    end
    return "{" .. table.concat(parts, ",") .. "}"
  end
  return t .. ":" .. tostring(v)
end

local function descArgs(...)
  local packed = table.pack(...)
  local parts = {}
  for i = 1, math.min(packed.n, 8) do parts[i] = descVal(packed[i]) end
  return table.concat(parts, " | ")
end

-- deep, untruncated dump (for the keeper ActionCommand traffic)
local function deepVal(v, depth, seen)
  depth = depth or 0
  local okT, t = pcall(typeof, v)
  if not okT then t = type(v) end
  if t == "table" then
    if depth >= 4 then return "{...}" end
    seen = seen or {}
    if seen[v] then return "{cycle}" end
    seen[v] = true
    local parts, n = {}, 0
    for k, val in pairs(v) do
      n += 1
      if n > 34 then parts[#parts + 1] = "...more"; break end
      parts[#parts + 1] = tostring(k) .. "=" .. deepVal(val, depth + 1, seen)
    end
    seen[v] = nil
    return "{" .. table.concat(parts, ",") .. "}"
  end
  if t == "string" then return "\"" .. tostring(v) .. "\"" end
  if t == "function" then return "fn" end
  return t .. ":" .. tostring(v)
end

local function descDeep(...)
  local packed = table.pack(...)
  local parts = {}
  for i = 1, math.min(packed.n, 6) do parts[i] = deepVal(packed[i], 0, nil) end
  return table.concat(parts, " | ")
end

local function pushRing(ring, line)
  ring[#ring + 1] = line
  if #ring > RING then table.remove(ring, 1) end
end

-- every Goalkeeper part in the map (team keeper home spots)
local function findKeeperParts()
  local out = {}
  local okM, map = pcall(function() return game:GetService("Workspace"):FindFirstChild("Map") end)
  if not okM or not map then return out end
  local okD, data = pcall(function() return map:FindFirstChild("Data") end)
  if not okD or not data then return out end
  pcall(function()
    for _, team in ipairs(data:GetChildren()) do
      local gk = team:FindFirstChild("Goalkeeper")
      if gk and gk:IsA("BasePart") then out[#out + 1] = { name = tostring(team.Name) .. ".Goalkeeper", pos = gk.Position } end
      local pf = team:FindFirstChild("Positions")
      local pk = pf and pf:FindFirstChild("Goalkeeper")
      if pk and pk:IsA("BasePart") then out[#out + 1] = { name = tostring(team.Name) .. ".Positions.Goalkeeper", pos = pk.Position } end
    end
  end)
  return out
end

-- one-line snapshot of where I am, where the ball is, how far the goal spots are
local function ctxNow()
  local parts = {}
  local root = S.char and S.char:FindFirstChild("HumanoidRootPart")
  local myPos = root and root.Position
  if myPos then parts[#parts + 1] = string.format("me=%.1f,%.1f,%.1f", myPos.X, myPos.Y, myPos.Z) end
  local bp = ballNow()
  if bp then
    local bd = myPos and (bp - myPos).Magnitude or nil
    parts[#parts + 1] = string.format("ball=%.1f,%.1f,%.1f d=%s", bp.X, bp.Y, bp.Z, bd and string.format("%.1f", bd) or "?")
  else
    parts[#parts + 1] = "ball=nil"
  end
  local best, bestD = nil, nil
  for _, kp in ipairs(findKeeperParts()) do
    if myPos then
      local d = (kp.pos - myPos).Magnitude
      if (not bestD) or d < bestD then bestD = d best = kp.name end
    end
  end
  if best then parts[#parts + 1] = string.format("home %s d=%.1f", best, bestD) end
  return table.concat(parts, " ")
end

-- v15: the ball is not necessarily named "Ball" at the Workspace root. Look for it
-- by exact name anywhere in the Workspace, then by any part with "ball" in the name.
local function findBallPart()
  local okR, res = pcall(function()
    local ws = game:GetService("Workspace")
    local a = ws:FindFirstChild("Ball", true)
    if a and a:IsA("BasePart") then return a end
    local b = ws:FindFirstChild("SoccerBall", true)
    if b and b:IsA("BasePart") then return b end
    local best, bestD = nil, nil
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local my = root and root.Position
    local ok, desc = pcall(function() return ws:GetDescendants() end)
    if ok and type(desc) == "table" then
      for _, d in ipairs(desc) do
        if d:IsA("BasePart") then
          local nm = d.Name
          if type(nm) == "string" and string.find(string.lower(nm), "ball", 1, true) then
            local okP, p = pcall(function() return d.Position end)
            if okP and p then
              local dd = my and (p - my).Magnitude or 0
              if not best or dd < bestD then best = d bestD = dd end
            end
          end
        end
      end
    end
    return best
  end)
  if okR then return res end
  return nil
end

local function ballCandidates()
  local out = {}
  local ok, desc = pcall(function() return game:GetService("Workspace"):GetDescendants() end)
  if not ok or type(desc) ~= "table" then return out end
  for _, d in ipairs(desc) do
    local okP, isPart = pcall(function() return d:IsA("BasePart") end)
    if okP and isPart then
      local okN, nm = pcall(function() return d.Name end)
      if okN and type(nm) == "string" and string.find(string.lower(nm), "ball", 1, true) then
        out[#out + 1] = d
        if #out >= 24 then break end
      end
    end
  end
  return out
end

local function ballNow()
  local ok, res = pcall(function()
    local now = os.clock()
    local b = S.ballPart
    if b and not b.Parent then b = nil end
    if (not b) or now >= (S.ballAt or 0) + 1.5 then
      S.ballAt = now
      local nb = findBallPart()
      if nb then S.ballPart = nb b = nb end
    end
    if b then return b.Position end
    return nil
  end)
  if ok then return res end
  return nil
end

-- record outgoing remote calls (skip movement chatter)
local function recordFire(selfObj, ...)
  local okN, nm = pcall(function() return selfObj.Name end)
  if not okN or type(nm) ~= "string" or SKIP[nm] or nm == "Ping" then return end
  S.outN += 1
  local okA, args = pcall(descArgs, ...)
  pushRing(S.outLog, nm .. "(" .. (okA and args or "?") .. ")")
  local okD, d = pcall(descDeep, ...)
  local txt = okD and d or "?"
  local flat = string.gsub(txt, "\n", " ")
  if S.punchArmed and not S.punchSent then S.punchSent = nm end
  if nm == "Kick" or nm == "Tackle" or nm == "ActionUpdate" or nm == "Pass" or nm == "Lob" or nm == "RainbowFlick" then
    pushRing(S.tackLog, "OUT " .. nm .. " " .. flat .. "  @[" .. ctxNow() .. "]")
  end
  if nm == "Kick" and S.on and not S.punchArmed then
    local nowK = os.clock()
    if nowK >= (S.lastKickAt or 0) + 0.25 then
      S.lastKickAt = nowK
      pushRing(S.kickLog, string.format("%.2f OUT Kick %s", nowK % 1000, flat:sub(1, 700)))
      if not S.pendingPunch then S.pendingPunch = nowK + 0.02 S.punchReason = "auto-on-kick-remote" end
      S.releaseAt = nowK + 0.40
    end
  end
  if nm == "Tackle" and not S.punchArmed and S.on then
    if not S.pendingPunch and string.find(txt, 'Mode="Kick"', 1, true) and not string.find(txt, "Goalkeeper", 1, true) then
      S.pendingPunch = os.clock() + 0.02
      S.punchReason = "auto-on-kick"
    end
  end
  if nm == "Tackle" and string.find(txt, 'Mode="GoalkeeperDive"', 1, true) then
    S.lastDiveSeen = os.clock() S.diveStart = os.clock() S.fastStage = 0
    if S.diveVerdict ~= "PENDING" then S.diveVerdict = "PENDING" S.diveAt = ctxNow() end
  end
end

-- record incoming remote events (skip movement chatter)
local function recordIncoming(nm, ...)
  if SKIP[nm] then return end
  S.inN += 1
  local okA, args = pcall(descArgs, ...)
  if nm ~= "Ping" then pushRing(S.inLog, nm .. "(" .. (okA and args or "?") .. ")") end
  if nm == "TackleEffect" then
    local raw = select(1, ...)
    local kind = type(raw) == "string" and raw or ""
    if string.find(kind, "GoalkeeperDive", 1, true) then
      local who = select(2, ...)
      local dirn = select(3, ...)
      S.diveVerdict = "ACCEPTED " .. kind .. " me?=" .. tostring(who == player.UserId) .. " dir=" .. tostring(dirn)
      S.diveAt = ctxNow()
      S.lastDiveSeen = os.clock()
      if who == player.UserId then S.diveStart = os.clock() S.fastStage = 0 end
      pushRing(S.tackLog, "IN TackleEffect " .. kind .. " user=" .. tostring(who) .. " dir=" .. tostring(dirn))
    end
  end
  if nm == "Tackle" or nm == "Kick" then
    local okD, d = pcall(descDeep, ...)
    local txt = okD and d or "?"
    txt = string.gsub(txt, "\n", " ")
    if nm == "Tackle" and string.find(txt, 'Mode="GoalkeeperDive"', 1, true) then
      if string.find(txt, "ExecuteRejected", 1, true) or string.find(txt, "StartRejected", 1, true) then
        S.diveVerdict = "REJECTED " .. tostring(string.match(txt, 'Phase="[^"]*"'))
        S.diveAt = ctxNow()
      end
    end
    pushRing(S.tackLog, "IN " .. nm .. " " .. txt)
    if S.punchLabel and (os.clock() - (S.punchLabelAt or 0)) < 2.5 then
      local rp = string.match(txt, 'Phase="[^"]*"') or "reply"
      pushRing(S.punchReplies, S.punchLabel .. " => " .. rp)
    end
    local ph = string.match(txt, "Phase=[^,}]*") or ""
    local rn = string.match(txt, "Reason=[^,}]*") or ""
    if ph ~= "" then S.verdict = string.gsub(ph, "string:", "") end
    if rn ~= "" then S.verdict = S.verdict .. " " .. string.gsub(rn, "string:", "") end
  end
end


-- write true to every keeper-ish boolean attribute on the character
local function pinKeeper(char)
  if not S.on or not char then return end
  local ok, attrs = pcall(function() return char:GetAttributes() end)
  if ok and type(attrs) == "table" then
    for k, v in pairs(attrs) do
      local lk = tostring(k):lower()
      if type(v) == "boolean" and (lk:find("keeper", 1, true) or lk:find("goalkeeper", 1, true) or lk == "gk" or lk:find("keeperzone", 1, true)) then
        S.names[k] = true
      end
    end
  end
  for k in pairs(S.names) do
    local ok2, cur = pcall(function() return char:GetAttribute(k) end)
    if ok2 and cur ~= true then
      S.selfSet = true
      pcall(function() char:SetAttribute(k, true) end)
      S.selfSet = false
      S.pinFixes += 1
    end
  end
end

-- if the game exposes a setter that claims keeper, call it once (feature-detected)
local function trySetters(char)
  if not matchMod then matchMod = requireMatch() end
  if not matchMod or not char then return end
  for name, fn in pairs(matchMod) do
    if type(fn) == "function" and not S.setterTried[name] then
      local ln = tostring(name):lower()
      local isKeeper = ln:find("keeper", 1, true) or ln:find("goalkeeper", 1, true)
      local isSetter = ln:sub(1, 3) == "set" or ln:sub(1, 5) == "force" or ln:sub(1, 6) == "enable"
        or ln:sub(1, 6) == "assign" or ln:sub(1, 5) == "claim" or ln:sub(1, 6) == "toggle"
      if isKeeper and isSetter then
        S.setterTried[name] = true
        local ok, res = pcall(fn, char)
        S.setterNote = tostring(name) .. "(char) ok=" .. tostring(ok) .. " res=" .. tostring(res)
      end
    end
  end
end

local function watchAttr(char)
  if not char or S.attrChar == char then return end
  S.attrChar = char
  pcall(function()
    char:GetAttributeChangedSignal("ActiveGoalkeeper"):Connect(function()
      local v = char:GetAttribute("ActiveGoalkeeper")
      pushRing(S.attrLog, string.format("%.2f ActiveGoalkeeper=%s %s", os.clock() % 1000, tostring(v), S.selfSet and "pin" or "GAME"))
    end)
  end)
end

local function readState()
  local char = player.Character
  S.gk = matchFn("IsGoalkeeperCharacter", char)
  S.dmg = matchFn("IsGoalkeeperDamageEnabled", char)
  S.zone = matchFn("IsGoalkeeperZoneMode", char)
  S.paths = matchFn("AreGoalkeeperPathsEnabled", char)
  S.char = char
end

local function keeperAttrs(obj)
  local out = {}
  local ok, attrs = pcall(function() return obj:GetAttributes() end)
  if ok and type(attrs) == "table" then
    for k, v in pairs(attrs) do
      local lk = tostring(k):lower()
      if lk:find("keeper", 1, true) or lk:find("goalkeeper", 1, true) or lk == "gk" then
        out[#out + 1] = tostring(k) .. "=" .. tostring(v)
      end
    end
  end
  return out
end

local function keeperRemotes()
  local list = {}
  local remotes = RS:FindFirstChild("Remotes")
  if not remotes then return list end
  local ok, desc = pcall(function() return remotes:GetDescendants() end)
  if not ok or type(desc) ~= "table" then return list end
  for _, d in ipairs(desc) do
    if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
      local n = d.Name:lower()
      if n:find("keeper", 1, true) or n:find("goalkeeper", 1, true) or n:find("gk", 1, true)
        or n:find("zone", 1, true) or n:find("role", 1, true) or n:find("force", 1, true) then
        list[#list + 1] = d:GetFullName() .. " [" .. d.ClassName .. "]"
      end
    end
  end
  return list
end

local function scanKeepersWorld()
  local out = {}
  local n = 0
  local function walk(node, depth)
    if n >= 26 or depth > 6 then return end
    local ok, kids = pcall(function() return node:GetChildren() end)
    if not ok then return end
    for _, c in ipairs(kids) do
      local nm = tostring(c.Name):lower()
      local hit = nm:find("keeper", 1, true) or nm:find("goalkeeper", 1, true) or nm == "gk"
      if hit then
        n += 1
        local extra = ""
        if c:IsA("BoolValue") or c:IsA("StringValue") or c:IsA("ObjectValue") or c:IsA("IntValue") or c:IsA("NumberValue") then
          local okV, v = pcall(function() return c.Value end)
          extra = "=" .. tostring(okV and v or "?")
        end
        local attrs = {}
        local okA, at = pcall(function() return c:GetAttributes() end)
        if okA and type(at) == "table" then
          for k, v in pairs(at) do attrs[#attrs + 1] = tostring(k) .. "=" .. tostring(v) end
        end
        out[#out + 1] = c:GetFullName() .. " [" .. c.ClassName .. "]" .. extra .. (#attrs > 0 and (" attrs:" .. table.concat(attrs, ",")) or "")
      elseif c:IsA("Folder") or c:IsA("Model") or c:IsA("Configuration") or c:IsA("Actor") then
        walk(c, depth + 1)
      end
    end
  end
  pcall(walk, game:GetService("Workspace"), 1)
  pcall(walk, RS, 1)
  return out
end

local function scanPrompts()
  local out = {}
  local ok, desc = pcall(function() return game:GetService("Workspace"):GetDescendants() end)
  if not ok or type(desc) ~= "table" then return out end
  for _, d in ipairs(desc) do
    if d:IsA("ProximityPrompt") then
      local n = d.Name:lower()
      if n:find("keeper", 1, true) or n:find("goal", 1, true) or n:find("gk", 1, true) or n:find("kit", 1, true) or #out < 8 then
        out[#out + 1] = d:GetFullName() .. " action=" .. tostring(d.ActionText) .. " obj=" .. tostring(d.ObjectText)
      end
      if #out >= 26 then break end
    end
  end
  return out
end

local function scanMatchDeep()
  local out = {}
  if not matchMod then matchMod = requireMatch() end
  if not matchMod then return out end
  for name, v in pairs(matchMod) do
    if type(v) == "table" then
      local sub = {}
      for k, vv in pairs(v) do
        local s = tostring(k) .. "=" .. descVal(vv)
        local sl = s:lower()
        if sl:find("keeper", 1, true) or sl:find("goal", 1, true) or sl:find("zone", 1, true) then sub[#sub + 1] = s end
      end
      if #sub > 0 then out[#out + 1] = tostring(name) .. ": " .. table.concat(sub, " ") end
    end
  end
  local keys = {}
  for k, v in pairs(matchMod) do keys[#keys + 1] = tostring(k) .. ":" .. typeof(v) end
  table.sort(keys)
  out[#out + 1] = "keys=" .. table.concat(keys, ", ")
  return out
end

local ROLE_PATH = "Client.Gameplay.Player.GoalkeeperRole"
local ROLE_FNS = {
  "HandleExecuteRejected", "OnRoleChanged", "Dive", "HandleDiveCatch", "HandleGoalkeeperImpact",
  "HandleForcedClear", "OnDivePerformed", "Init", "UpdatePossession", "UpdateControlState",
  "HandleInputBegan", "HandleInputEnded",
}
local ROLE_WATCH = { "IsGoalkeeper", "IsForcedClearActive", "IsDiveControl" }

local function installRoleHook()
  local now = os.clock()
  if S.roleMod then return end
  if now < S.roleTried + 1 then return end
  S.roleTried = now
  local mod = requirePath(ROLE_PATH)
  if not mod or type(mod) ~= "table" then S.roleHookNote = "no module"; return end
  S.roleMod = mod
  S.roleWatch = S.roleWatch or {}
  local n = 0
  for _, name in ipairs(ROLE_FNS) do
    local orig = mod[name]
    if type(orig) == "function" then
      local okW = pcall(function()
        mod[name] = function(...)
          if name == "Dive" and S.noStandup then S.diveStart = os.clock() S.fastStage = 0 end
          local okD, d = pcall(descDeep, ...)
          local res = table.pack(pcall(orig, ...))
          if name ~= "UpdateControlState" then
            pushRing(S.roleLog, name .. "(" .. (okD and d or "?") .. ") -> " .. (res[1] and tostring(res[2]) or ("ERR " .. tostring(res[2]))))
          end
          if res[1] then return table.unpack(res, 2, res.n) end
          error(res[2], 0)
        end
      end)
      if okW then n += 1 end
    end
  end
  for _, name in ipairs(ROLE_WATCH) do
    local orig = mod[name]
    if type(orig) == "function" then
      local okW = pcall(function()
        mod[name] = function(...)
          local res = table.pack(pcall(orig, ...))
          local v = res[1] and tostring(res[2]) or ("ERR " .. tostring(res[2]))
          if S.roleWatch[name] ~= v then
            S.roleWatch[name] = v
            local okD, d = pcall(descDeep, ...)
            pushRing(S.roleLog, name .. "(" .. (okD and d or "?") .. ") -> " .. v .. " (changed)")
          end
          if res[1] then return table.unpack(res, 2, res.n) end
          error(res[2], 0)
        end
      end)
      if okW then n += 1 end
    end
  end
  S.roleHookNote = "wrapped " .. tostring(n)
end

local function dumpKeeperConstants()
  local out = {}
  for _, path in ipairs(KEEPER_MOD_PATHS) do
    local mod = requirePath(path)
    if mod and type(mod) == "table" and type(mod.Constants) == "table" then
      local ok, d = pcall(deepVal, mod.Constants, 0, nil)
      if ok then out[#out + 1] = "  " .. path .. ".Constants = " .. tostring(d) end
    end
  end
  return out
end

local function probeKeeperApi()
  local out = {}
  local function try(label, fn, ...)
    if type(fn) ~= "function" then out[#out + 1] = "  " .. label .. " -> (no fn)"; return end
    local ok, res = pcall(fn, ...)
    local shown = "?"
    if ok then
      local okD, d = pcall(deepVal, res, 0, nil)
      shown = okD and d or tostring(res)
    else
      shown = "ERR " .. tostring(res)
    end
    out[#out + 1] = "  " .. label .. " -> ok=" .. tostring(ok) .. " res=" .. shown
  end
  local char = player.Character
  local role = requirePath("Client.Gameplay.Player.GoalkeeperRole")
  local dive = requirePath("Modules.Actions.GoalkeeperDive")
  local pos = requirePath("Modules.Gameplay.GoalkeeperPositioning")
  local acts = requirePath("Modules.Actions.GoalkeeperActions")
  local pred = requirePath("Modules.Gameplay.GoalkeeperPrediction")
  local assist = requirePath("Modules.Actions.GoalkeeperDiveAssist")
  if role then
    try("GoalkeeperRole.IsGoalkeeper(char)", role.IsGoalkeeper, char)
    try("GoalkeeperRole.IsGoalkeeper()", role.IsGoalkeeper)
    try("GoalkeeperRole.IsDiveControl()", role.IsDiveControl)
    try("GoalkeeperRole.IsForcedClearActive()", role.IsForcedClearActive)
  end
  if dive then
    try("GoalkeeperDive.GetValidationDistanceRange(char)", dive.GetValidationDistanceRange, char)
    try("GoalkeeperDive.GetValidationDistanceRange()", dive.GetValidationDistanceRange)
    try("GoalkeeperDive.GetRepeatDelayRemaining()", dive.GetRepeatDelayRemaining)
    try("GoalkeeperDive.IsDiveConstraintActive()", dive.IsDiveConstraintActive)
    try("GoalkeeperDive.GetDistance(char)", dive.GetDistance, char)
    try("GoalkeeperDive.GetTravel(char)", dive.GetTravel, char)
    try("GoalkeeperDive.GetWorldDirection(char)", dive.GetWorldDirection, char)
  end
  if pos then
    try("GoalkeeperPositioning.GetHomePosition(char)", pos.GetHomePosition, char)
    try("GoalkeeperPositioning.GetHomePosition()", pos.GetHomePosition)
    try("GoalkeeperPositioning.GetFieldDirections(char)", pos.GetFieldDirections, char)
  end
  if acts then
    try("GoalkeeperActions.IsLanded(char)", acts.IsLanded, char)
    try("GoalkeeperActions.GetClearCommand(char)", acts.GetClearCommand, char)
    try("GoalkeeperActions.GetClearTargetPosition(char)", acts.GetClearTargetPosition, char)
  end
  if assist then
    try("GoalkeeperDiveAssist.GetAssist()", assist.GetAssist)
  end
  if pred then
    try("GoalkeeperPrediction.GetAnyGoalCrossing()", pred.GetAnyGoalCrossing)
  end
  if #out == 0 then out[1] = "  (no keeper modules found)" end
  return out
end

-- ===== v8: keeper PUNCH (keeper clear) =====
local PRED_NAMES = {
  "IsGoalkeeperCharacter", "IsGoalkeeperDamageEnabled", "IsGoalkeeperZoneMode",
  "AreGoalkeeperPathsEnabled", "ShowsGoalkeepers",
}

local function rawMatchFn(name, arg)
  local fn = S.predOrig and S.predOrig[name]
  if type(fn) ~= "function" then
    if not matchMod then matchMod = requireMatch() end
    fn = matchMod and matchMod[name]
  end
  if type(fn) ~= "function" then return nil end
  local ok, res = pcall(fn, arg)
  if ok and type(res) == "boolean" then return res end
  return nil
end

-- force the game's keeper checks to answer yes for us anywhere on the field
local function installPredWrap()
  if not S.diveCtlForced then
    local roleM = S.roleMod or requirePath(ROLE_PATH)
    if roleM and type(roleM.IsDiveControl) == "function" then
      local okD = pcall(function() roleM.IsDiveControl = function(...) return true end end)
      if okD then S.diveCtlForced = true end
    end
  end
  if S.predWrapDone then return end
  local char = player.Character
  if not char then return end
  if not matchMod then matchMod = requireMatch() end
  if matchMod then
    for _, n in ipairs(PRED_NAMES) do
      local orig = matchMod[n]
      if type(orig) == "function" and not S.predOrig[n] then
        S.predOrig[n] = orig
        local okW = pcall(function()
          matchMod[n] = function(arg, ...)
            if arg == nil or arg == char or arg == player then return true end
            return orig(arg, ...)
          end
        end)
        if okW then S.predWrapped += 1 end
      end
    end
  end
  local role = S.roleMod or requirePath(ROLE_PATH)
  if role and type(role.IsGoalkeeper) == "function" and not S.roleGkForced then
    local orig = role.IsGoalkeeper
    local okW = pcall(function()
      role.IsGoalkeeper = function(...) return true end
    end)
    if okW then S.roleGkForced = true S.roleOrigGk = orig end
  end
  if (S.predWrapped or 0) >= 5 and S.roleGkForced then S.predWrapDone = true end
  S.predNote = "wrapped " .. tostring(S.predWrapped) .. " match preds roleGk=" .. tostring(S.roleGkForced) .. " diveCtl=" .. tostring(S.diveCtlForced)
end

local function findTackle()
  if S.tackleRemote and S.tackleRemote.Parent then return S.tackleRemote end
  local remotes = RS:FindFirstChild("Remotes")
  if not remotes then return nil end
  local ok, d = pcall(function() return remotes:FindFirstChild("Tackle", true) end)
  if ok and d and d:IsA("RemoteEvent") then S.tackleRemote = d return d end
  return nil
end

-- horizontal direction to punch/clear toward: camera look, else away from our goal
local function punchDir()
  local cam = workspace.CurrentCamera
  if cam then
    local ok, lv = pcall(function() return cam.CFrame.LookVector end)
    if ok and lv then
      local flat = Vector3.new(lv.X, 0, lv.Z)
      if flat.Magnitude > 0.05 then return flat.Unit end
    end
  end
  local char = player.Character
  local root = char and char:FindFirstChild("HumanoidRootPart")
  if root then
    local gz = nil
    pcall(function()
      local tname = player.Team and player.Team.Name
      local map = workspace:FindFirstChild("Map")
      local data = map and map:FindFirstChild("Data")
      local td = data and tname and data:FindFirstChild(tname)
      local pos = td and td:FindFirstChild("Positions")
      local g = pos and pos:FindFirstChild("Goalkeeper")
      if g then gz = g.Position end
    end)
    if gz then
      local away = Vector3.new(root.Position.X - gz.X, 0, root.Position.Z - gz.Z)
      if away.Magnitude > 1 then return away.Unit end
    end
  end
  return Vector3.new(0, 0, 1)
end

local function fireTackle(payload)
  local r = findTackle()
  if not r then S.punchNote = "no Tackle remote" return false end
  local ok, err = pcall(function() r:FireServer(payload) end)
  if ok then S.punchFires += 1 return true end
  S.punchNote = "fire err " .. tostring(err)
  return false
end

local function sendClearCmd(cmd)
  if type(cmd) ~= "table" then return false end
  if type(cmd.Command) == "table" then
    if cmd.Protocol then return fireTackle(cmd) end
    return fireTackle({ Protocol = "ActionCommand", Command = cmd.Command })
  end
  return fireTackle({ Protocol = "ActionCommand", Command = cmd })
end

local function fnArity(fn)
  if type(debug) == "table" and type(debug.info) == "function" then
    local okA, a1 = pcall(function() return debug.info(fn, "a") end)
    if okA then return tostring(a1) end
  end
  return "?"
end

-- ===== v12: find the keeper-clear CONTEXT object =====
-- GoalkeeperActions.ClearBall / GetClearCommand take a context table as arg 2
-- that must have .RequestInput and .GetDefendGoalPosition (v11 scan proved it).
local function scanClearCtx()
  local out = {}
  if S.clearCtxDone then
    out[#out + 1] = "cached ctx=" .. tostring(S.clearCtxPath) .. " hits=" .. #(S.clearCtxHits or {})
    for _, l in ipairs(S.clearCtxHits or {}) do out[#out + 1] = "  " .. l end
    return out
  end
  local n = 0
  local hits = {}
  local function check(path, v, depth)
    if type(v) ~= "table" or depth > 2 then return end
    local ri, gd = v.RequestInput, v.GetDefendGoalPosition
    if ri ~= nil or gd ~= nil then
      hits[#hits + 1] = path .. " RequestInput=" .. type(ri) .. " GetDefendGoalPosition=" .. type(gd)
      if type(ri) == "function" and type(gd) == "function" and not S.clearCtx then
        S.clearCtx = v
        S.clearCtxPath = path
      end
    end
    local okM, mt = pcall(getmetatable, v)
    local idx = okM and type(mt) == "table" and (mt.__index or mt)
    if type(idx) == "table" and idx ~= v then
      local ri2, gd2 = idx.RequestInput, idx.GetDefendGoalPosition
      if ri2 ~= nil or gd2 ~= nil then
        hits[#hits + 1] = path .. " (mt) RequestInput=" .. type(ri2) .. " GetDefendGoalPosition=" .. type(gd2)
        if type(ri2) == "function" and type(gd2) == "function" and not S.clearCtx then
          S.clearCtx = v
          S.clearCtxPath = path
        end
      end
    end
  end
  local function walk(node, prefix, depth)
    if depth > 6 or n >= 400 then return end
    local ok, kids = pcall(function() return node:GetChildren() end)
    if not ok then return end
    for _, c in ipairs(kids) do
      if c:IsA("ModuleScript") then
        n += 1
        local p = prefix .. c.Name
        local okR, mod = pcall(require, c)
        if okR and type(mod) == "table" then
          check(p, mod, 0)
          local cnt = 0
          for k, v in pairs(mod) do
            cnt += 1
            if cnt > 60 then break end
            if type(v) == "table" then check(p .. "." .. tostring(k), v, 1) end
          end
        end
      elseif c:IsA("Folder") then
        walk(c, prefix .. c.Name .. ".", depth + 1)
      end
    end
  end
  pcall(walk, RS, "", 1)
  S.clearCtxDone = true
  S.clearCtxHits = hits
  out[#out + 1] = "modules=" .. n .. " hits=" .. #hits .. " ctx=" .. tostring(S.clearCtxPath)
  for _, l in ipairs(hits) do out[#out + 1] = "  " .. l end
  return out
end

local function findDebugFn(nm)
  if type(debug) == "table" and type(debug[nm]) == "function" then return debug[nm] end
  if type(env) == "table" and type(env[nm]) == "function" then return env[nm] end
  local ok, g = pcall(function() return rawget(_G, nm) end)
  if ok and type(g) == "function" then return g end
  return nil
end

-- dump the internals of a game function (upvalues / constants) when the
-- executor's debug helpers exist - tells us what the function expect.
local function fnInternals(fn, label)
  local out = {}
  if type(fn) ~= "function" then out[1] = label .. ": (no fn)" return out end
  local okA, a1, a2 = pcall(function() return debug.info(fn, "a") end)
  out[#out + 1] = label .. " arity=" .. tostring(okA and a1 or "?") .. (okA and a2 and " vararg" or "")
  local gu = findDebugFn("getupvalue")
  if gu then
    for i = 1, 24 do
      local okU, nm2, val = pcall(gu, fn, i)
      if not okU or nm2 == nil then break end
      local okD, d = pcall(descVal, val)
      out[#out + 1] = "  upvalue[" .. i .. "] " .. tostring(nm2) .. " = " .. (okD and d or type(val)):sub(1, 200)
      if type(val) == "table" then
        local tk = {}
        local tn = 0
        for kk in pairs(val) do tn += 1 if tn <= 16 then tk[#tk + 1] = tostring(kk) end end
        if tn > 0 then out[#out + 1] = "    ^ keys(" .. tn .. "): " .. table.concat(tk, ","):sub(1, 220) end
      end
    end
  else
    out[#out + 1] = "  (no getupvalue)"
  end
  local gus = findDebugFn("getupvalues")
  if gus and not gu then
    local okG, ups = pcall(gus, fn)
    if okG and type(ups) == "table" then
      local cnt = 0
      for k, v in pairs(ups) do
        cnt += 1
        if cnt > 24 then break end
        local okD, d = pcall(descVal, v)
        out[#out + 1] = "  upvalues[" .. tostring(k) .. "] = " .. (okD and d or type(v)):sub(1, 200)
      end
    end
  end
  local gc = findDebugFn("getconstants")
  if gc then
    local okC, cs = pcall(gc, fn)
    if okC and type(cs) == "table" then
      local parts = {}
      for i = 1, math.min(#cs, 60) do parts[#parts + 1] = tostring(cs[i]) end
      out[#out + 1] = "  constants=" .. table.concat(parts, ", "):sub(1, 700)
    end
  end
  return out
end

-- ===== v13: real mouse click (user's GK punch key = Left mouse button) =====
local function fireMouseClick(label)
  local vim = nil
  pcall(function() vim = game:GetService("VirtualInputManager") end)
  if not vim then S.clickNote = "no VirtualInputManager" return false end
  local vp = nil
  pcall(function() vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize end)
  local x, y = 400, 300
  if vp then x, y = math.floor(vp.X * 0.5), math.floor(vp.Y * 0.5) end
  pcall(function() vim:SendMouseMoveEvent(x, y, false) end)
  local okDown, errDown = pcall(function() vim:SendMouseButtonEvent(x, y, 1, true, false) end)
  if not okDown then
    okDown, errDown = pcall(function() vim:SendMouseButtonEvent(x, y, Enum.UserInputType.MouseButton1, true, false) end)
  end
  if not okDown then
    S.clickNote = "down ERR " .. tostring(errDown):sub(1, 80)
    pushRing(S.clickLog, label .. " LMB down ERR " .. tostring(errDown):sub(1, 120))
    return false
  end
  S.clickN += 1
  S.clickNote = "clicked " .. tostring(x) .. "," .. tostring(y) .. " n=" .. tostring(S.clickN)
  pushRing(S.clickLog, label .. " LMB down at " .. tostring(x) .. "," .. tostring(y))
  task.delay(0.14, function()
    local uOk, uErr = pcall(function() vim:SendMouseButtonEvent(x, y, 1, false, false) end)
    if not uOk then
      uOk, uErr = pcall(function() vim:SendMouseButtonEvent(x, y, Enum.UserInputType.MouseButton1, false, false) end)
    end
    pushRing(S.clickLog, label .. " LMB up ok=" .. tostring(uOk) .. (uOk and "" or (" err " .. tostring(uErr):sub(1, 80))))
  end)
  return true
end

-- ===== v13: dump the Controls module (action names + bindings) =====
local function scanControls()
  local out = {}
  local ctl = requirePath("Modules.Gameplay.Controls")
  if type(ctl) ~= "table" then out[1] = "Controls module: NOT FOUND (Modules.Gameplay.Controls)" return out end
  local keys = {}
  for k, v in pairs(ctl) do keys[#keys + 1] = tostring(k) .. ":" .. typeof(v) end
  table.sort(keys)
  out[#out + 1] = "keys(" .. #keys .. "): " .. table.concat(keys, ", "):sub(1, 1400)
  local acts = { "Shoot", "Kick", "KickCharge", "ShootCharge", "Clear", "Punch", "KeeperClear", "GoalkeeperClear", "KeeperPunch", "GoalkeeperPunch", "Lob", "LobKick", "LobShot", "Flick", "FlickShot", "DribblePast", "Curve", "CurveShot", "Swerve", "Slide", "Tackle", "SlideTackle", "Jump", "Sprint", "Pass", "PassBall", "Through", "ThroughBall", "Dodge", "Dribble" }
  for _, act in ipairs(acts) do
    local avail = "-"
    if type(ctl.IsAvailable) == "function" then
      local okA, r = pcall(ctl.IsAvailable, act)
      avail = okA and tostring(r) or ("ERR " .. tostring(r):sub(1, 50))
    end
    local kc = "-"
    for _, fn in ipairs({ "GetKeyCodeForAction", "GetBoundKey", "GetKey", "GetKeybind", "GetKeyForAction" }) do
      if type(ctl[fn]) == "function" then
        local okK, r = pcall(ctl[fn], act)
        if okK and r ~= nil then kc = fn .. "=" .. tostring(r) break end
      end
    end
    local okI, inp = false, nil
    if type(ctl.CreateInput) == "function" then okI, inp = pcall(ctl.CreateInput, act) end
    local ik = ""
    if okI and inp ~= nil then
      pcall(function() ik = " key=" .. tostring(inp.KeyCode) .. " type=" .. tostring(inp.UserInputType) end)
    elseif not okI then
      ik = " ERR " .. tostring(inp):sub(1, 60)
    end
    out[#out + 1] = "  " .. act .. " avail=" .. tostring(avail) .. " bound=" .. tostring(kc) .. " create=" .. tostring(okI) .. ik
  end
  for k, v in pairs(ctl) do
    if type(v) == "table" then
      local n = 0
      local some = {}
      for kk, vv in pairs(v) do n += 1 if n <= 14 then some[#some + 1] = tostring(kk) .. "=" .. tostring(vv) end end
      if n > 0 then out[#out + 1] = "  sub " .. tostring(k) .. "(" .. n .. "): " .. table.concat(some, ", "):sub(1, 240) end
    end
  end
  return out
end

-- ===== v14: dump the action protocol modules (how the game sends commands) =====
local ACTION_MODS = {
  "Modules.Actions.ActionCommands",
  "Modules.Actions.ActionRemoteProtocol",
  "Modules.Actions.ActionMotion",
  "Modules.Actions.ActionChargeState",
  "Modules.Actions.ActionLocks",
  "Modules.Actions.ChargedAction",
  "Modules.Actions.KickCore",
  "Modules.Actions.Shoot",
  "Modules.Actions.Kick",
  "Client.Gameplay.Actions.Shoot",
  "Client.Gameplay.Actions.ChargedKick",
  "Client.Gameplay.Player.GoalkeeperRole",
}
local function scanActionMods()
  local out = {}
  local budget = 34
  for _, p in ipairs(ACTION_MODS) do
    local m = requirePath(p)
    if type(m) ~= "table" then
      out[#out + 1] = p .. ": NOT FOUND"
    else
      local ks, fns = {}, {}
      for k, v in pairs(m) do
        ks[#ks + 1] = tostring(k) .. ":" .. typeof(v)
        if type(v) == "function" then fns[#fns + 1] = tostring(k) end
      end
      table.sort(ks)
      table.sort(fns)
      out[#out + 1] = p .. "(" .. #ks .. "): " .. table.concat(ks, ", "):sub(1, 700)
      for _, nm in ipairs(fns) do
        local ln = string.lower(nm)
        if budget > 0 and (ln:find("command", 1, true) or ln:find("send", 1, true) or ln:find("fire", 1, true)
          or ln:find("protocol", 1, true) or ln:find("clear", 1, true) or ln:find("input", 1, true)
          or ln:find("dive", 1, true) or ln:find("start", 1, true) or ln:find("encode", 1, true)) then
          budget -= 1
          for _, l in ipairs(fnInternals(m[nm], p .. "." .. nm)) do out[#out + 1] = "  " .. l end
        end
      end
    end
  end
  return out
end

local function tryKeeperClear(reason, forceAll)
  local now = os.clock()
  if now < S.lastPunch + 0.30 then return false end
  S.lastPunch = now
  S.punchTries += 1
  local char = player.Character
  if not char then return false end
  local ga = requirePath("Modules.Actions.GoalkeeperActions")
  local role = S.roleMod or requirePath(ROLE_PATH)
  local aim = punchDir()
  if forceAll and not S.clearCtxDone then pcall(scanClearCtx) end
  local notes = {}
  local fired = false
  local function note(s)
    notes[#notes + 1] = s
    pushRing(S.punchLog, reason .. " | " .. s)
  end
  local function stopNow() return fired and not forceAll end
  do
    local bp0 = ballNow()
    local root0 = char:FindFirstChild("HumanoidRootPart")
    if bp0 and root0 then
      note("ball " .. string.format("%.1f", (bp0 - root0.Position).Magnitude) .. " studs")
    else
      note("NO BALL in workspace (server rejects kicks with no ball)")
    end
  end
  -- v13: the game's own punch is the Left mouse button - click it for real
  if S.on then
    local clicked = fireMouseClick(reason)
    note("LMB click -> " .. (clicked and tostring(S.clickNote) or ("fail " .. tostring(S.clickNote))))
  end
  local function callIt(label, fn, ...)
    if type(fn) ~= "function" then return nil end
    S.punchLabel = label
    S.punchLabelAt = os.clock()
    S.punchArmed = true
    S.punchSent = nil
    local res = table.pack(pcall(fn, ...))
    local sent = S.punchSent
    S.punchArmed = false
    if sent then fired = true end
    local shown = "?"
    if res[1] then
      if type(res[2]) == "table" then
        local okD, d = pcall(deepVal, res[2], 0, nil)
        shown = okD and d or "table"
      else
        shown = tostring(res[2])
      end
    else
      shown = "ERR " .. tostring(res[2])
    end
    note(label .. " a=" .. fnArity(fn) .. " ok=" .. tostring(res[1]) .. " sent=" .. tostring(sent or "-") .. " res=" .. shown:sub(1, 260))
    if res[1] then return res[2] end
    return nil
  end
  local function fireReturned(label, r)
    if stopNow() then return end
    if type(r) == "table" then
      S.punchLabel = label
      S.punchLabelAt = os.clock()
      local okS = sendClearCmd(r)
      note(label .. " -> sendClearCmd=" .. tostring(okS))
    end
  end
  -- v12: build the clear CONTEXT candidates. The clear functions take a context
  -- object as arg 2 with .RequestInput and .GetDefendGoalPosition; v11 passed a
  -- Vector3/nil there and every call errored. Use the game's own context when
  -- the module search found it, plus a synthetic one as fallback.
  local ctxs = {}
  if S.clearCtx then
    ctxs[#ctxs + 1] = { name = "gameCtx(" .. tostring(S.clearCtxPath) .. ")", v = S.clearCtx }
  end
  do
    local home = nil
    local tname = tostring(player.Team and player.Team.Name or "")
    for _, kp in ipairs(findKeeperParts()) do
      if tname ~= "" and string.find(kp.name, tname, 1, true) then home = kp.pos break end
    end
    local syn = {}
    syn.GetDefendGoalPosition = function(self, ...) return home or Vector3.new(0, 0, 0) end
    syn.GetAttackGoalPosition = function(self, ...)
      local h = home or Vector3.new(0, 0, 0)
      return Vector3.new(h.X, h.Y, -h.Z)
    end
    syn.GetFieldDirections = function(self, ...)
      local h = home or Vector3.new(0, 0, 0)
      local fwd = Vector3.new(h.X, 0, h.Z)
      if fwd.Magnitude < 0.1 then fwd = Vector3.new(0, 1, 0) else fwd = fwd.Unit end
      return fwd, Vector3.new(1, 0, 0), Vector3.new(0, 1, 0)
    end
    syn.RequestInput = function(self, ...)
      pushRing(S.punchLog, reason .. " | synth.RequestInput(" .. descArgs(...) .. ")")
      return nil
    end
    ctxs[#ctxs + 1] = { name = "synthCtx", v = syn }
  end
  if ga then
    local cmdT = { AimDirection = aim, Kind = "Tackle" }
    for _, c in ipairs(ctxs) do
      if stopNow() then break end
      local nm, ctx = c.name, c.v
      if not stopNow() then
        local r = callIt("GetClearCommand(char," .. nm .. ")", ga.GetClearCommand, char, ctx)
        fireReturned("GetClearCommand#" .. nm, r)
      end
      if not stopNow() then
        local r = callIt("GetClearCommand(char," .. nm .. ",cmd)", ga.GetClearCommand, char, ctx, { AimDirection = aim, Kind = "Tackle" })
        fireReturned("GetClearCommand#" .. nm .. "#cmd", r)
      end
      if not stopNow() then
        local r = callIt("ClearBall(char," .. nm .. ")", ga.ClearBall, char, ctx)
        fireReturned("ClearBall#" .. nm, r)
      end
      if not stopNow() then
        local r = callIt("ClearBall(char," .. nm .. ",cmd)", ga.ClearBall, char, ctx, cmdT)
        fireReturned("ClearBall#" .. nm .. "#cmd", r)
      end
      -- v13: the v12 scan showed ClearBall index its 4th arg as the context
      if not stopNow() then
        local r = callIt("ClearBall(char,aim,cmd," .. nm .. ")", ga.ClearBall, char, aim, cmdT, ctx)
        fireReturned("ClearBall#" .. nm .. "#aim#cmd#ctx", r)
      end
      if not stopNow() then
        local r = callIt("ClearBall(char,cmd,cmd," .. nm .. ")", ga.ClearBall, char, cmdT, cmdT, ctx)
        fireReturned("ClearBall#" .. nm .. "#cmd#cmd#ctx", r)
      end
      if not stopNow() then
        local r = callIt("ClearBall(char," .. nm .. ",cmd,1)", ga.ClearBall, char, ctx, cmdT, 1)
        fireReturned("ClearBall#" .. nm .. "#cmd#1", r)
      end
      if not stopNow() then callIt("GetClearTargetPosition(char," .. nm .. ")", ga.GetClearTargetPosition, char, ctx) end
      if not stopNow() then callIt("GetClearForwardDirection(char," .. nm .. ")", ga.GetClearForwardDirection, char, ctx) end
      if not stopNow() then callIt("GetPassTargetPosition(char," .. nm .. ")", ga.GetPassTargetPosition, char, ctx) end
      if not stopNow() then callIt("ClampClearAimDirection(char," .. nm .. ",aim)", ga.ClampClearAimDirection, char, ctx, aim) end
    end
  else
    note("no GoalkeeperActions module")
  end
  local ctl = requirePath("Modules.Gameplay.Controls")
  if not stopNow() and role and type(role.HandleInputBegan) == "function" and ctl and type(ctl.CreateInput) == "function" then
    for _, act in ipairs({ "Shoot", "Kick", "ShootCharge", "KickCharge", "Clear", "Punch", "KeeperClear", "GoalkeeperClear", "Lob", "LobKick", "LobShot" }) do
      if stopNow() then break end
      local okI, input = pcall(function() return ctl.CreateInput(act) end)
      if okI and input ~= nil then
        callIt("role.Began(" .. act .. ")", role.HandleInputBegan, input, false)
        if not stopNow() and type(role.HandleInputEnded) == "function" then
          callIt("role.Ended(" .. act .. ")", role.HandleInputEnded, input, false)
        end
      end
    end
  end
  -- the game's own shoot/kick client (it may turn a keeper kick into the clear)
  if not stopNow() and ctl and type(ctl.CreateInput) == "function" then
    local sc = nil
    for _, p in ipairs({ "Client.Gameplay.Actions.Shoot", "Client.Gameplay.Actions.Kick", "Modules.Actions.Kick", "Client.Gameplay.Actions.KickCharge" }) do
      local m = requirePath(p)
      if m and type(m.HandleInputBegan) == "function" then sc = m S.punchShootPath = p break end
    end
    if sc then
      for _, act in ipairs({ "Shoot", "Kick", "ShootCharge", "KickCharge" }) do
        if stopNow() then break end
        local okI, input = pcall(function() return ctl.CreateInput(act) end)
        if okI and input ~= nil then
          callIt("shoot(" .. S.punchShootPath .. ").Began(" .. act .. ")", sc.HandleInputBegan, input, false)
          if type(sc.HandleInputEnded) == "function" then
            local endAct = act
            if string.find(endAct, "Charge", 1, true) then
              task.delay(0.45, function()
                pcall(function() sc.HandleInputEnded(input, false) end)
              end)
            elseif endAct == "Kick" then
              task.delay(0.12, function()
                local okE, errE = pcall(function() sc.HandleInputEnded(input, false) end)
                pushRing(S.punchLog, "shoot.Ended(Kick) +0.12s ok=" .. tostring(okE) .. (okE and "" or (" " .. tostring(errE):sub(1, 60))))
              end)
            else
              callIt("shoot.Ended(" .. endAct .. ")", sc.HandleInputEnded, input, false)
            end
          end
        end
      end
    else
      note("no shoot client module")
    end
  end
  -- v14: the clear command in the game's own ActionCommand shape (the exact
  -- fields the game's GoalkeeperDive command carries) with every likely Mode
  if ga then
    local ctx = S.clearCtx
    if not ctx then
      for _, c in ipairs(ctxs) do if c.name == "synthCtx" then ctx = c.v end end
    end
    if ctx then
      local okC, base = pcall(ga.GetClearCommand, char, ctx)
      if okC and type(base) == "table" then
        local okD, dir = pcall(ga.GetClearForwardDirection, char, ctx)
        if not okD or typeof(dir) ~= "Vector3" then dir = aim end
        local rootV = char:FindFirstChild("HumanoidRootPart")
        local pvel = (rootV and rootV.AssemblyLinearVelocity) or Vector3.new(0, 0, 0)
        local modes = { "GoalkeeperClear", "GoalkeeperPunch", "Clear", "Punch", "Kick" }
        for _, mode in ipairs(modes) do
          local cmd = {}
          for k, v in pairs(base) do cmd[k] = v end
          cmd.ShotTime = os.clock()
          cmd.ActionId = 3596570000000000 + math.floor(os.clock() * 1000) % 1000000000
          cmd.AimDirection = dir
          cmd.PlayerVelocity = pvel
          cmd.Mode = mode
          cmd.DirectionName = "F"
          cmd.Kind = "Tackle"
          S.punchLabel = "ActionCommand/" .. mode
          S.punchLabelAt = os.clock()
          S.punchArmed = true
          S.punchSent = nil
          local okF = fireTackle({ Protocol = "ActionCommand", Command = cmd })
          S.punchArmed = false
          if okF then fired = true end
          note("ActionCommand Mode=" .. mode .. " dir=" .. tostring(dir) .. " fired=" .. tostring(okF))
        end
      else
        note("GetClearCommand(base) err: " .. tostring(base):sub(1, 100))
      end
    end
  end
  -- v15: the game's OWN keeper-clear path (this is what the keeper punch is)
  if forceAll then
    local roleM = S.roleMod or requirePath(ROLE_PATH)
    if roleM then
      if type(roleM.HandleForcedClear) == "function" then
        callIt("role.HandleForcedClear()", roleM.HandleForcedClear)
      end
      if type(roleM.OnForcedClearStarted) == "function" then
        callIt("role.OnForcedClearStarted()", roleM.OnForcedClearStarted)
      end
    end
    do
      local sc = nil
      for _, p in ipairs({ "Client.Gameplay.Actions.Shoot", "Client.Gameplay.Actions.Kick" }) do
        local m = requirePath(p)
        if m and type(m.StartForcedClear) == "function" then sc = m S.punchShootPath = p break end
      end
      if sc then
        callIt("shoot.StartForcedClear(nil)", sc.StartForcedClear, nil)
        task.delay(0.05, function()
          local okS, errS = pcall(function() sc.StartForcedClear(true) end)
          pushRing(S.punchLog, "delayed StartForcedClear(true) ok=" .. tostring(okS) .. (okS and "" or (" " .. tostring(errS):sub(1, 80))))
        end)
      else
        note("no StartForcedClear")
      end
    end
    do
      local arp = requirePath("Modules.Actions.ActionRemoteProtocol")
      local ctx3 = S.clearCtx
      if not ctx3 then for _, c in ipairs(ctxs) do if c.name == "synthCtx" then ctx3 = c.v end end end
      local cc = nil
      if ga and ctx3 then
        local okCC, r = pcall(ga.GetClearCommand, char, ctx3)
        if okCC and type(r) == "table" then cc = r end
      end
      if arp and cc then
        if type(arp.Send) == "function" then callIt("ActionRemoteProtocol.Send(clearCmd)", arp.Send, cc) end
        if type(arp.Start) == "function" then callIt("ActionRemoteProtocol.Start(clearCmd)", arp.Start, cc) end
      end
      if ga then
        callIt("GoalkeeperActions.TryKickCrowdingOpponent(char)", ga.TryKickCrowdingOpponent, char)
        callIt("GoalkeeperActions.StartJump(char)", ga.StartJump, char)
      end
    end
  end
  local msg = reason .. ": " .. (fired and "SENT " or "none sent") .. " | " .. table.concat(notes, " | ")
  if #msg > 400 then msg = msg:sub(1, 400) .. "..." end
  S.punchNote = msg
  pushRing(S.punchLog, reason .. " == " .. (fired and "SENT" or "none sent") .. " (" .. #notes .. " tries)")
  return fired
end

-- ===== v9: kill the stand-up animation after a keeper dive =====
local STANDUP_WORDS = {
  "getup", "get up", "get_up", "standup", "stand up", "stand_up",
  "gettingup", "getting up", "recover", "getted", "kneel", "rise",
}
local function isStandupName(name)
  if type(name) ~= "string" then return false end
  local ln = string.lower(name)
  for _, w in ipairs(STANDUP_WORDS) do
    if string.find(ln, w, 1, true) then return true end
  end
  return false
end

local function installAnimHook(char)
  if S.animChar == char then return end
  S.animChar = char
  local notes = {}
  local hum = char:FindFirstChildOfClass("Humanoid")
  if hum then
    local okC, conn = pcall(function()
      return hum.StateChanged:Connect(function(oldS, newS)
        local nn = string.gsub(tostring(newS), "Enum.HumanoidStateType.", "")
        pushRing(S.stateLog, string.format("%.2f -> %s", os.clock() % 1000, nn))
        if S.noStandup and newS == Enum.HumanoidStateType.GettingUp then
          S.stateKills += 1
          pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
          pushRing(S.stateLog, string.format("%.2f GettingUp killed", os.clock() % 1000))
        end
      end)
    end)
    if okC then S.conns[#S.conns + 1] = conn notes[#notes + 1] = "state" end
  else
    notes[#notes + 1] = "no-humanoid"
  end
  local animator = char:FindFirstChildOfClass("Animator") or (hum and hum:FindFirstChildOfClass("Animator"))
  if not animator then
    for _, d in ipairs(char:GetDescendants()) do
      if d:IsA("Animator") then animator = d break end
    end
  end
  if animator then
    local okA, conn = pcall(function()
      return animator.AnimationPlayed:Connect(function(track)
        local okN, an = pcall(function() return track.Animation end)
        local nm = okN and an and an.Name or "?"
        local aid = okN and an and tostring(an.AnimationId) or "?"
        pushRing(S.animLog, string.format("%.2f %s %s", os.clock() % 1000, tostring(nm), aid))
        if S.noStandup and (isStandupName(nm) or isStandupName(aid)) then
          S.standupKills += 1
          pcall(function() track:Stop(0) end)
        end
      end)
    end)
    if okA then S.conns[#S.conns + 1] = conn notes[#notes + 1] = "anim" end
  else
    notes[#notes + 1] = "no-animator"
  end
  S.animNote = table.concat(notes, "+")
end

-- ===== v10: fast stand-up after a keeper dive =====
-- The slow get-up is the game's GoalkeeperDive module timing: it restore movement
-- at Constants.MovementRestoreStartsAtSeconds (1.125s) and stop the dive animation
-- at AnimationStopSeconds (1.3s). v10 patch those constants to short values, stop
-- the dive/get-up animation right after the dive and hand movement back.
local DIVE_PATH = "Modules.Actions.GoalkeeperDive"
local PRES_PATH = "Client.Gameplay.Actions.GoalkeeperDivePresentation"
local DIVE_TIMINGS = {
  MovementRestoreStartsAtSeconds = 0.40,
  MovementRestoreSeconds = 0.12,
  AnimationStopSeconds = 0.50,
  AnimationStopFadeSeconds = 0.08,
  CaughtMovementRestoreStartsAtSeconds = 0.35,
  CaughtAnimationStopSeconds = 0.50,
  RepeatDelaySeconds = 0.35,
  ServerRagdollBufferSeconds = 0.15,
  LateKnockStartsAtSeconds = 0.08,
}

local function collectAnimIds(t, out, seen, depth)
  if type(t) ~= "table" or (depth or 0) > 3 then return end
  if seen[t] then return end
  seen[t] = true
  for _, v in pairs(t) do
    if type(v) == "string" then
      out[v] = true
    elseif type(v) == "number" then
      out["rbxassetid://" .. tostring(v)] = true
    elseif type(v) == "table" then
      collectAnimIds(v, out, seen, (depth or 0) + 1)
    end
  end
end

local function loadDiveAnimIds()
  local mod = requirePath(DIVE_PATH)
  if type(mod) ~= "table" then return end
  local got = {}
  pcall(collectAnimIds, mod.AnimationIds, got, {}, 0)
  pcall(collectAnimIds, mod.CaughtAnimationIds, got, {}, 0)
  if next(got) then S.diveAnimIds = got end
end

local function patchDiveConsts()
  local mod = requirePath(DIVE_PATH)
  if type(mod) ~= "table" or type(mod.Constants) ~= "table" then
    S.diveConstNote = "no module/Constants"
    S.diveConstDone = true
    return
  end
  local c = mod.Constants
  local n, total = 0, 0
  for k, v in pairs(DIVE_TIMINGS) do
    total += 1
    local ok = pcall(function()
      if type(c[k]) == "number" then c[k] = v n += 1 end
    end)
    if not ok then end
  end
  S.diveConstDone = true
  S.diveConstNote = "patched " .. tostring(n) .. "/" .. tostring(total)
end

local function diveConstsText()
  local mod = requirePath(DIVE_PATH)
  if type(mod) ~= "table" or type(mod.Constants) ~= "table" then return "(no Constants)" end
  local c = mod.Constants
  local out = {}
  local keys = {
    "MovementRestoreStartsAtSeconds", "MovementRestoreSeconds", "AnimationStopSeconds",
    "AnimationStopFadeSeconds", "CaughtMovementRestoreStartsAtSeconds", "CaughtAnimationStopSeconds",
    "RepeatDelaySeconds", "ServerRagdollBufferSeconds", "DurationSeconds", "HitboxCurveSeconds",
    "SaveWindowSeconds",
  }
  for _, k in ipairs(keys) do out[#out + 1] = k .. "=" .. tostring(c[k]) end
  return table.concat(out, " ")
end

local function stopDiveAnims()
  local char = S.char
  if not char then return 0 end
  local hum = char:FindFirstChildOfClass("Humanoid")
  local animator = char:FindFirstChildOfClass("Animator") or (hum and hum:FindFirstChildOfClass("Animator"))
  if not animator then return 0 end
  local ok, tracks = pcall(function() return animator:GetPlayingAnimationTracks() end)
  if not ok or type(tracks) ~= "table" then return 0 end
  local stopped = 0
  for _, tr in ipairs(tracks) do
    local okA, an = pcall(function() return tr.Animation end)
    local aid = okA and an and tostring(an.AnimationId) or ""
    if aid ~= "" and S.diveAnimIds[aid] then
      pcall(function() tr:Stop(0.05) end)
      stopped += 1
    end
  end
  return stopped
end

local function fastCtlCall(name, char)
  local ctl = S.ctl
  local fn = ctl and ctl[name]
  if type(fn) ~= "function" then return name .. "=nofn" end
  local ok, res = pcall(fn, char)
  if not ok then ok, res = pcall(fn) end
  return name .. "=" .. (ok and "ok" or ("err:" .. tostring(res):sub(1, 36)))
end

local function unfreeze(char, why, now)
  if not char then return end
  local notes = {}
  if S.ctl then
    notes[#notes + 1] = fastCtlCall("EndActionMotionOwnership", char)
    notes[#notes + 1] = fastCtlCall("ReleaseWalking", char)
    notes[#notes + 1] = fastCtlCall("Resume", char)
  else
    notes[#notes + 1] = "no ctl"
  end
  local hum = char:FindFirstChildOfClass("Humanoid")
  if hum then
    pcall(function()
      if hum:GetState() ~= Enum.HumanoidStateType.Running then hum:ChangeState(Enum.HumanoidStateType.Running) end
    end)
  end
  S.unfreezeN += 1
  S.frozenNote = why .. " @" .. string.format("%.2f", (now or os.clock()) % 1000)
  pushRing(S.standLog, string.format("%.2f unfreeze %s %s", (now or os.clock()) % 1000, why, table.concat(notes, " ")))
end

local function fastStandTick(now, char)
  if not S.noStandup then return end
  if (S.diveStart or -99) < 0 then return end
  local t = now - S.diveStart
  if t < 0 or t > 2.0 then return end
  if not S.diveConstDone then patchDiveConsts() end
  if not next(S.diveAnimIds) then loadDiveAnimIds() end
  if S.fastStage < 1 and t >= 0.05 then
    S.fastStage = 1
    S.fastRestores += 1
    pushRing(S.standLog, string.format("%.2f fastStand t=%.2f %s", now % 1000, t, S.diveConstNote))
  end
  if S.fastStage < 2 and t >= 0.30 then
    S.fastStage = 2
    local n = stopDiveAnims()
    S.fastStops += n
    local pres = requirePath(PRES_PATH)
    local presNote = "no-pres"
    if type(pres) == "table" and type(pres.Stop) == "function" then
      local okS = pcall(pres.Stop, char)
      if not okS then okS = pcall(pres.Stop) end
      presNote = "presStop=" .. tostring(okS)
    end
    pushRing(S.standLog, string.format("%.2f stage2 t=%.2f stopped=%d %s", now % 1000, t, n, presNote))
  end
  if S.fastStage < 3 and t >= 0.55 then
    S.fastStage = 3
    local notes = {}
    if S.ctl then
      notes[#notes + 1] = fastCtlCall("EndActionMotionOwnership", char)
      notes[#notes + 1] = fastCtlCall("ReleaseWalking", char)
      notes[#notes + 1] = fastCtlCall("Resume", char)
    else
      notes[#notes + 1] = "no ctl"
    end
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
      pcall(function()
        if hum:GetState() ~= Enum.HumanoidStateType.Running then
          hum:ChangeState(Enum.HumanoidStateType.Running)
        end
      end)
    end
    pushRing(S.standLog, string.format("%.2f stage3 t=%.2f %s", now % 1000, t, table.concat(notes, " ")))
  end
  if S.fastStage < 4 and t >= 0.95 then
    S.fastStage = 4
    unfreeze(char, "stage4", now)
  end
  if S.fastStage < 5 and t >= 1.45 then
    S.fastStage = 5
    unfreeze(char, "stage5", now)
  end
end

-- unlimited stamina while ON (the game's own Sprint module)
local SPRINT_PATH = "Client.Gameplay.Player.Sprint"
local function applyStamina()
  local mod = requirePath(SPRINT_PATH)
  if type(mod) ~= "table" or type(mod.SetUnlimitedStamina) ~= "function" then
    S.stamNote = "no sprint module"
    return
  end
  local ok, err = pcall(mod.SetUnlimitedStamina, "IllegalGK", S.on == true)
  S.stamNote = ok and ("unlimited=" .. tostring(S.on)) or ("err " .. tostring(err):sub(1, 60))
end

local function scanText()
  local out = {}
  local function add(s) out[#out + 1] = tostring(s) end
  readState()
  local char = S.char
  add("=== GK ANYWHERE v" .. VERSION .. " SCAN ===")
  add("ON=" .. tostring(S.on) .. " pinFixes=" .. tostring(S.pinFixes) .. " errs=" .. tostring(S.errs) .. " lastErr=" .. tostring(S.lastErr))
  local pn = {}
  for k in pairs(S.names) do pn[#pn + 1] = tostring(k) end
  add("pinNames=" .. table.concat(pn, ","))
  add("IsGoalkeeperCharacter=" .. tostring(S.gk) .. " IsGoalkeeperDamageEnabled=" .. tostring(S.dmg)
    .. " IsGoalkeeperZoneMode=" .. tostring(S.zone) .. " AreGoalkeeperPathsEnabled=" .. tostring(S.paths))
  local root = char and char:FindFirstChild("HumanoidRootPart")
  add("charPos=" .. tostring(root and root.Position))
  do
    local bp = ballNow()
    if bp then
      local bd = (root and root.Position) and (bp - root.Position).Magnitude or nil
      add(string.format("BALL: pos=%.1f,%.1f,%.1f distToMe=%s", bp.X, bp.Y, bp.Z, bd and string.format("%.1f", bd) or "?"))
    else
      add("BALL: NIL in workspace - the server rejects kicks/punch without the ball (test while the ball is in play)")
    end
  end
  do
    local cands = ballCandidates()
    add("BALL CANDIDATES(" .. #cands .. "):")
    if #cands == 0 then add("  (no BasePart in Workspace has 'ball' in its name)") end
    local rt = char and char:FindFirstChild("HumanoidRootPart")
    local mp = rt and rt.Position
    for i = 1, math.min(#cands, 14) do
      local d = cands[i]
      local okP, p = pcall(function() return d.Position end)
      local okName, fn = pcall(function() return d:GetFullName() end)
      add(string.format("  %s [%s] pos=%s meDist=%s", tostring(okName and fn or d.Name), tostring(d.ClassName),
        okP and p and string.format("%.1f,%.1f,%.1f", p.X, p.Y, p.Z) or "?",
        (okP and p and mp and string.format("%.1f", (p - mp).Magnitude)) or "?"))
    end
    local ws = game:GetService("Workspace")
    local okAt, attrs = pcall(function() return ws:GetAttributes() end)
    local ap = {}
    if okAt and type(attrs) == "table" then for k, v in pairs(attrs) do ap[#ap + 1] = tostring(k) .. "=" .. tostring(v) end end
    add("WS ATTRS: " .. (#ap > 0 and table.concat(ap, ", ") or "(none)"))
    local okM, ballFolder = pcall(function()
      local m = RS:FindFirstChild("Modules")
      return m and m:FindFirstChild("Ball") or nil
    end)
    if okM and ballFolder then
      add("BALL MODULES (Modules.Ball):")
      for _, c in ipairs(ballFolder:GetChildren()) do
        if c:IsA("ModuleScript") then
          local okR, mod = pcall(require, c)
          local ks = {}
          if okR and type(mod) == "table" then
            for k, v in pairs(mod) do ks[#ks + 1] = tostring(k) .. ":" .. typeof(v) end
            table.sort(ks)
          end
          add("  " .. c.Name .. " req=" .. tostring(okR) .. " keys(" .. #ks .. ")=" .. table.concat(ks, ", "):sub(1, 900))
        else
          add("  " .. c.Name .. " [" .. c.ClassName .. "]")
        end
      end
    else
      add("BALL MODULES: Modules.Ball NOT FOUND")
    end
    local okRm, rem = pcall(function()
      local r = RS:FindFirstChild("Remotes")
      return r and r:FindFirstChild("Ball") or nil
    end)
    if okRm and rem then
      local names = {}
      for _, c in ipairs(rem:GetDescendants()) do names[#names + 1] = c.Name .. "[" .. c.ClassName .. "]" end
      add("REMOTES.BALL(" .. #names .. "): " .. table.concat(names, " | "):sub(1, 900))
    else
      add("REMOTES.BALL: not found")
    end
  end
  add("matchModule=" .. (matchMod and "yes" or "no") .. " setterNote=" .. tostring(S.setterNote))
  local ca = keeperAttrs(char)
  add("char keeper attrs=" .. (#ca > 0 and table.concat(ca, ", ") or "(none)"))
  local pa = keeperAttrs(player)
  add("player keeper attrs=" .. (#pa > 0 and table.concat(pa, ", ") or "(none)"))
  local kr = keeperRemotes()
  add("keeper remotes=" .. (#kr > 0 and table.concat(kr, " | ") or "(none)"))
  if char then
    S.selfSet = true
    local ok1 = pcall(function() char:SetAttribute("ActiveGoalkeeper", false) end)
    S.selfSet = false
    local offRes = rawMatchFn("IsGoalkeeperCharacter", char)
    S.selfSet = true
    local ok2 = pcall(function() char:SetAttribute("ActiveGoalkeeper", true) end)
    S.selfSet = false
    local onRes = rawMatchFn("IsGoalkeeperCharacter", char)
    S.scanTest = "cleared->" .. tostring(offRes) .. " (set ok=" .. tostring(ok1) .. "), set->" .. tostring(onRes) .. " (set ok=" .. tostring(ok2) .. ")"
    add("TEST flag flip: " .. S.scanTest)
  end
  add("PRED WRAP: " .. tostring(S.predNote) .. " roleGkForced=" .. tostring(S.roleGkForced) .. " diveCtlForced=" .. tostring(S.diveCtlForced))
  add("UNFREEZE n=" .. tostring(S.unfreezeN) .. " last=" .. tostring(S.frozenNote))
  add("KICK SESSIONS(" .. #S.kickLog .. "):")
  for i = math.max(1, #S.kickLog - 12), #S.kickLog do add("  " .. S.kickLog[i]) end
  add("PUNCH: fires=" .. tostring(S.punchFires) .. " tries=" .. tostring(S.punchTries) .. " last=" .. tostring(S.punchNote))
  add("PUNCH LOG(" .. #S.punchLog .. "):")
  for i = math.max(1, #S.punchLog - 45), #S.punchLog do add("  " .. tostring(S.punchLog[i]):sub(1, 420)) end
  add("CLICK: n=" .. tostring(S.clickN) .. " note=" .. tostring(S.clickNote))
  add("CLICK LOG(" .. #S.clickLog .. "):")
  for i = math.max(1, #S.clickLog - 10), #S.clickLog do add("  " .. S.clickLog[i]) end
  add("CONTROLS:")
  for _, l in ipairs(scanControls()) do add("  " .. l) end
  add("PUNCH REPLIES(" .. #S.punchReplies .. "):")
  for i = math.max(1, #S.punchReplies - 12), #S.punchReplies do add("  " .. S.punchReplies[i]) end
  add("shootClient=" .. tostring(S.punchShootPath))
  add("CLEAR CTX SEARCH:")
  for _, l in ipairs(scanClearCtx()) do add("  " .. l) end
  add("CLEAR FN INTERNALS:")
  do
    local gaD = requirePath("Modules.Actions.GoalkeeperActions")
    if gaD then
      for _, nmI in ipairs({ "ClearBall", "GetClearCommand", "GetClearTargetPosition", "GetClearForwardDirection", "ClampClearAimDirection", "GetPassTargetPosition", "TryKickCrowdingOpponent", "StartJump" }) do
        for _, l in ipairs(fnInternals(gaD[nmI], "GoalkeeperActions." .. nmI)) do add("  " .. l) end
      end
    end
  end
  add("ACTION MODULES:")
  for _, l in ipairs(scanActionMods()) do add("  " .. l) end
  do
    local found = {}
    local function walk(node, prefix, depth)
      if depth > 5 or #found > 40 then return end
      local ok, kids = pcall(function() return node:GetChildren() end)
      if not ok then return end
      for _, c in ipairs(kids) do
        if c:IsA("ModuleScript") then
          local ln = string.lower(c.Name)
          if string.find(ln, "kick", 1, true) or string.find(ln, "shoot", 1, true) or string.find(ln, "clear", 1, true)
            or string.find(ln, "punch", 1, true) or string.find(ln, "action", 1, true) or string.find(ln, "goalkeeper", 1, true) then
            local okR, mod = pcall(require, c)
            local began = okR and type(mod) == "table" and type(mod.HandleInputBegan) == "function"
            found[#found + 1] = prefix .. c.Name .. " began=" .. tostring(began) .. " req=" .. tostring(okR)
          end
        elseif c:IsA("Folder") then
          walk(c, prefix .. c.Name .. ".", depth + 1)
        end
      end
    end
    pcall(walk, RS, "", 1)
    add("SHOOT/KICK MODULES(" .. #found .. "):")
    for _, s in ipairs(found) do add("  " .. s) end
  end
  add("ANIM: note=" .. tostring(S.animNote) .. " hooked=" .. tostring(S.animChar ~= nil)
    .. " noStandup=" .. tostring(S.noStandup) .. " kills=" .. tostring(S.standupKills) .. " stateKills=" .. tostring(S.stateKills))
  add("FAST STANDUP: on=" .. tostring(S.noStandup) .. " const=" .. tostring(S.diveConstNote)
    .. " restores=" .. tostring(S.fastRestores) .. " stops=" .. tostring(S.fastStops) .. " stage=" .. tostring(S.fastStage))
  do
    local ids = {}
    for k in pairs(S.diveAnimIds) do ids[#ids + 1] = k end
    add("DIVE ANIM IDS(" .. #ids .. ")=" .. table.concat(ids, ", "))
  end
  add("DIVE CONSTS: " .. diveConstsText())
  add("STAMINA: " .. tostring(S.stamNote))
  add("STAND LOG(" .. #S.standLog .. "):")
  for i = math.max(1, #S.standLog - 10), #S.standLog do add("  " .. S.standLog[i]) end
  add("ANIM LOG(" .. #S.animLog .. "):")
  for i = math.max(1, #S.animLog - 16), #S.animLog do add("  " .. S.animLog[i]) end
  add("STATE LOG(" .. #S.stateLog .. "):")
  for i = math.max(1, #S.stateLog - 16), #S.stateLog do add("  " .. S.stateLog[i]) end
  add("DIVE VERDICT: " .. tostring(S.diveVerdict))
  add("DIVE CTX: " .. tostring(S.diveAt))
  add("GEOMETRY: " .. ctxNow())
  add("KEEPER PARTS:")
  do
    local root = S.char and S.char:FindFirstChild("HumanoidRootPart")
    for _, kp in ipairs(findKeeperParts()) do
      local d = (root and root.Position) and (kp.pos - root.Position).Magnitude or -1
      add(string.format("  %s pos=%.1f,%.1f,%.1f meDist=%.1f", kp.name, kp.pos.X, kp.pos.Y, kp.pos.Z, d))
    end
  end
  add("hook=" .. tostring(S.hookOk) .. " hookErr=" .. tostring(S.hookErr) .. " outN=" .. tostring(S.outN) .. " inN=" .. tostring(S.inN))
  add("WALK: wrap=" .. tostring(S.wrapNote) .. " ctl=" .. (S.ctl and "yes" or "no") .. " moveCalls=" .. tostring(S.moveCalls) .. " blocked=" .. tostring(S.walkBlock))
  local srcKeys = {}
  for k, v in pairs(S.moveSrc) do srcKeys[#srcKeys + 1] = tostring(v) .. "x " .. tostring(k) end
  table.sort(srcKeys)
  add("SetMoveCommand callers(" .. #srcKeys .. "): " .. (#srcKeys > 0 and table.concat(srcKeys, " | ") or "(none yet)"))
  add("MOVE LOG(" .. #S.moveLog .. "):")
  for _, l in ipairs(S.moveLog) do add("  " .. l) end
  add("POS LOG(" .. #S.posLog .. "):")
  for i = math.max(1, #S.posLog - 11), #S.posLog do add("  " .. S.posLog[i]) end
  add("KEEPER MODULES:")
  for _, l in ipairs(scanKeeperModules()) do add("  " .. l) end
  add("ROLE HOOK: " .. tostring(S.roleHookNote) .. "  lastVerdict=" .. tostring(S.verdict))
  add("ROLE LOG(" .. #S.roleLog .. "):")
  for i = math.max(1, #S.roleLog - 26), #S.roleLog do add("  " .. S.roleLog[i]) end
  add("TACKLE TRAFFIC(" .. #S.tackLog .. "):")
  for i = math.max(1, #S.tackLog - 24), #S.tackLog do add("  " .. S.tackLog[i]) end
  add("KEEPER CONSTANTS:")
  for _, l in ipairs(dumpKeeperConstants()) do add(l) end
  add("KEEPER API PROBE:")
  for _, l in ipairs(probeKeeperApi()) do add(l) end
  add("ATTR LOG(" .. #S.attrLog .. "):")
  for i = math.max(1, #S.attrLog - 14), #S.attrLog do add("  " .. S.attrLog[i]) end
  add("OUT remotes(" .. #S.outLog .. "):")
  for i = math.max(1, #S.outLog - 34), #S.outLog do add("  " .. S.outLog[i]) end
  add("IN remotes(" .. #S.inLog .. "):")
  for i = math.max(1, #S.inLog - 34), #S.inLog do add("  " .. S.inLog[i]) end
  add("KEEPER WORLD:")
  for _, l in ipairs(scanKeepersWorld()) do add("  " .. l) end
  add("PROMPTS:")
  for _, l in ipairs(scanPrompts()) do add("  " .. l) end
  if matchMod then
    local names = {}
    for k, v in pairs(matchMod) do
      if type(v) == "function" and (tostring(k):lower():find("keeper", 1, true)) then names[#names + 1] = k end
    end
    table.sort(names)
    add("match keeper fns=" .. table.concat(names, ", "))
  end
  add("MATCH DEEP:")
  for _, l in ipairs(scanMatchDeep()) do add("  " .. l) end
  return table.concat(out, "\n")
end

local function makeBtn(parent, text, y, onClick)
  local b = Instance.new("TextButton")
  b.Size = UDim2.new(1, -20, 0, 30)
  b.Position = UDim2.new(0, 10, 0, y)
  b.BackgroundColor3 = Color3.fromRGB(48, 55, 72)
  b.TextColor3 = Color3.fromRGB(240, 244, 255)
  b.TextSize = 14
  b.Font = Enum.Font.GothamMedium
  b.Text = text
  b.AutoButtonColor = false
  b.BorderSizePixel = 0
  b.Parent = parent
  local c = Instance.new("UICorner")
  c.CornerRadius = UDim.new(0, 8)
  c.Parent = b
  b.MouseButton1Click:Connect(function()
    local ok, e = pcall(onClick)
    if not ok then S.errs += 1 S.lastErr = tostring(e) end
  end)
  return b
end

local function refresh()
  local ui = S.ui
  if not ui then return end
  ui.toggle.Text = "GK ANYWHERE: " .. (S.on and "ON" or "OFF")
  ui.toggle.BackgroundColor3 = S.on and Color3.fromRGB(40, 90, 150) or Color3.fromRGB(48, 55, 72)
  local role = S.gk == true and "GK yes" or (S.gk == false and "GK NO" or "GK ?")
  local dmg = S.dmg == true and "immune" or (S.dmg == false and "hittable" or "dmg ?")
  local dv = tostring(S.diveVerdict or "-")
  if #dv > 30 then dv = dv:sub(1, 30) end
  local pv = tostring(S.punchNote or "-")
  if #pv > 40 then pv = pv:sub(1, 40) end
  ui.status.Text = role .. "  " .. dmg .. "  pin " .. tostring(S.pinFixes) .. "\ndive: " .. dv .. "\npunch: " .. pv
    .. "\nstandup: " .. (S.noStandup and ("FAST " .. tostring(S.fastRestores) .. " dives, " .. tostring(S.fastStops) .. " anims, " .. tostring(S.diveConstNote)) or "OFF")
  if ui.btnStand then
    ui.btnStand.Text = "FAST STANDUP: " .. (S.noStandup and "ON" or "OFF")
    ui.btnStand.BackgroundColor3 = S.noStandup and Color3.fromRGB(40, 90, 150) or Color3.fromRGB(48, 55, 72)
  end
end

local function buildUi()
  local gui = Instance.new("ScreenGui")
  gui.Name = "IllegalGKPanel"
  gui.ResetOnSpawn = false
  gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
  pcall(function() gui.Parent = player:WaitForChild("PlayerGui") end)
  if not gui.Parent then pcall(function() gui.Parent = game:GetService("CoreGui") end) end
  local frame = Instance.new("Frame")
  frame.Size = UDim2.new(0, 230, 0, 300)
  frame.Position = UDim2.new(0, 20, 0, 140)
  frame.BackgroundColor3 = Color3.fromRGB(24, 28, 38)
  frame.BorderSizePixel = 0
  frame.Parent = gui
  local fc = Instance.new("UICorner"); fc.CornerRadius = UDim.new(0, 10); fc.Parent = frame
  local title = Instance.new("TextLabel")
  title.Size = UDim2.new(1, -20, 0, 20)
  title.Position = UDim2.new(0, 10, 0, 6)
  title.BackgroundTransparency = 1
  title.TextColor3 = Color3.fromRGB(190, 205, 230)
  title.TextSize = 13
  title.Font = Enum.Font.GothamBold
  title.TextXAlignment = Enum.TextXAlignment.Left
  title.Text = "GK ANYWHERE v" .. VERSION
  title.Parent = frame
  local ui = {}
  ui.toggle = makeBtn(frame, "GK ANYWHERE: ON", 30, function()
    S.on = not S.on
    pcall(applyStamina)
    refresh()
  end)
  ui.btnScan = makeBtn(frame, "SCAN (copy to clipboard)", 62, function()
    local text = scanText()
    print(text)
    pcall(function() setclipboard(text) end)
    pcall(function() writefile("illegal-gk-scan.txt", text) end)
    refresh()
  end)
  ui.btnPunch = makeBtn(frame, "PUNCH TEST (all clear paths) [P]", 94, function()
    local okP, errP = pcall(tryKeeperClear, "button", true)
    if not okP then S.errs += 1 S.lastErr = tostring(errP) end
    refresh()
  end)
  ui.btnStand = makeBtn(frame, "FAST STANDUP: ON", 126, function()
    S.noStandup = not S.noStandup
    refresh()
  end)
  ui.btnUnload = makeBtn(frame, "UNLOAD [H]", 158, function()
    S.alive = false
    if env.IllegalGKStop == unload then env.IllegalGKStop = nil end
    pcall(function() gui:Destroy() end)
  end)
  local status = Instance.new("TextLabel")
  status.Size = UDim2.new(1, -20, 0, 130)
  status.Position = UDim2.new(0, 10, 0, 192)
  status.BackgroundTransparency = 1
  status.TextColor3 = Color3.fromRGB(190, 205, 230)
  status.TextSize = 12
  status.Font = Enum.Font.GothamMedium
  status.TextWrapped = true
  status.TextXAlignment = Enum.TextXAlignment.Left
  status.Text = "..."
  status.Parent = frame
  ui.status = status
  ui.root = gui
  S.ui = ui
  refresh()
end

-- hook every remote (namecall) and every inbound RemoteEvent to log traffic
local function installSniff()
  local okH, errH = pcall(function()
    local wrap = (type(newcclosure) == "function" and newcclosure) or function(f) return f end
    local old = nil
    local hookFn = function(selfObj, ...)
      if not S.inHook then
        local okM, method = pcall(function() return getnamecallmethod() end)
        if okM and method == "FireServer" then
          S.inHook = true
          pcall(recordFire, selfObj, ...)
          S.inHook = false
        end
      end
      return old(selfObj, ...)
    end
    if type(hookmetamethod) == "function" then
      old = hookmetamethod(game, "__namecall", wrap(hookFn))
    elseif type(getrawmetatable) == "function" then
      local mt = getrawmetatable(game)
      old = mt.__namecall
      if type(setreadonly) == "function" then pcall(setreadonly, mt, false) end
      mt.__namecall = wrap(hookFn)
      if type(setreadonly) == "function" then pcall(setreadonly, mt, true) end
    else
      error("no hookmetamethod / getrawmetatable")
    end
    if type(old) ~= "function" then error("no old namecall") end
    S.hookOk = true
  end)
  if not okH then S.hookErr = tostring(errH) end
  pcall(function()
    local remotes = RS:FindFirstChild("Remotes")
    if not remotes then return end
    local okAll, desc = pcall(function() return remotes:GetDescendants() end)
    if not okAll or type(desc) ~= "table" then return end
    for _, d in ipairs(desc) do
      if d:IsA("RemoteEvent") or d:IsA("UnreliableRemoteEvent") then
        local nm = d.Name
        pcall(function()
          d.OnClientEvent:Connect(function(...)
            pcall(recordIncoming, nm, ...)
          end)
        end)
      end
    end
  end)
end

local function tick()
  local now = os.clock()
  local char = player.Character
  if char then
    watchAttr(char)
    if S.animChar ~= char then installAnimHook(char) end
    fastStandTick(now, char)
    if now >= S.stamNext then
      S.stamNext = now + 1.5
      applyStamina()
    end
    if not S.ctl then installWalkBlock() end
    if not S.roleMod then installRoleHook() end
    if S.on then installPredWrap() end
    if S.on and S.roleMod and type(S.roleMod.UpdateControlState) == "function" and now >= (S.nextCtlState or 0) then
      S.nextCtlState = now + 0.25
      pcall(S.roleMod.UpdateControlState)
    end
    if S.releaseAt and now >= S.releaseAt then
      S.releaseAt = nil
      unfreeze(char, "kick-release", now)
    end
    if S.on then
      pinKeeper(char)
      if now >= S.lastPin + 1 then
        S.lastPin = now
        readState()
        trySetters(char)
      end
    end
    if S.on and S.releaseAt == nil and (S.diveStart or -99) > 0 and now > S.diveStart + 1.6 and now < S.diveStart + 4.0 and now >= (S.nextWatch or 0) then
      S.nextWatch = now + 0.5
      local okM, mc = pcall(function() return S.ctl and S.ctl.GetMoveCommand and S.ctl.GetMoveCommand(char) end)
      local okH, hum = pcall(function() return char:FindFirstChildOfClass("Humanoid") end)
      local idle = okM and typeof(mc) == "Vector3" and mc.Magnitude < 0.01
      local humIdle = okH and hum and hum.MoveDirection and hum.MoveDirection.Magnitude < 0.01
      if idle and humIdle then unfreeze(char, "idle-watch", now) end
    end
    if S.pendingPunch and now >= S.pendingPunch then
      S.pendingPunch = nil
      if S.on then
        local okP, errP = pcall(tryKeeperClear, S.punchReason or "auto")
        if not okP then S.errs += 1 S.lastErr = tostring(errP) end
      end
    end
    if now >= S.nextPosLog then
      S.nextPosLog = now + 0.25
      local okP, root = pcall(function() return char:FindFirstChild("HumanoidRootPart") end)
      if okP and root then
        local cmd = "(no ctl)"
        local gmc = S.ctl and S.ctl.GetMoveCommand
        if type(gmc) == "function" then
          local okC, mc = pcall(gmc, char)
          if okC then cmd = tostring(mc) end
        end
        local md = "?"
        local okH, hum = pcall(function() return char:FindFirstChildOfClass("Humanoid") end)
        if okH and hum then md = tostring(hum.MoveDirection) end
        S.posLog[#S.posLog + 1] = string.format("%.1f pos=%s cmd=%s md=%s", now % 1000, tostring(root.Position), cmd, md)
        if #S.posLog > 24 then table.remove(S.posLog, 1) end
      end
    end
  end
  if now >= S.nextUi then
    S.nextUi = now + 0.4
    if not S.on or not S.gk or not S.dmg then readState() end
    refresh()
  end
end

local function bindKeys()
  local ok, conn = pcall(function()
    return game:GetService("UserInputService").InputBegan:Connect(function(input, processed)
      if processed then return end
      if input.KeyCode == Enum.KeyCode.G then
        S.on = not S.on
        pcall(applyStamina)
        refresh()
      elseif input.KeyCode == Enum.KeyCode.P then
        if S.on then
          local okP, errP = pcall(tryKeeperClear, "key P", true)
          if not okP then S.errs += 1 S.lastErr = tostring(errP) end
          refresh()
        end
      elseif input.KeyCode == Enum.KeyCode.H then
        S.alive = false
        if env.IllegalGKStop == unload then env.IllegalGKStop = nil end
        if S.ui and S.ui.root then pcall(function() S.ui.root:Destroy() end) end
      end
    end)
  end)
  if ok then S.conns[#S.conns + 1] = conn end
end

function unload()
  S.alive = false
  S.on = false
  pcall(applyStamina)
  for _, c in ipairs(S.conns) do pcall(function() c:Disconnect() end) end
  S.conns = {}
  if env.IllegalGKStop == unload then env.IllegalGKStop = nil end
  if S.ui and S.ui.root then pcall(function() S.ui.root:Destroy() end) end
end

env.IllegalGKStop = unload

buildUi()
installSniff()
readState()
refresh()
bindKeys()

task.spawn(function()
  while S.alive do
    local ok, e = pcall(tick)
    if not ok then S.errs += 1 S.lastErr = tostring(e) end
    task.wait(0.05)
  end
end)
