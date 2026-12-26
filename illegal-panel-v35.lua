-- Illegal Soccer auto-play bot, v35 (clean rebuild).
-- Delta (MuMu Player): run while in a match:
--   loadstring(game:HttpGet("https://raw.githubusercontent.com/frostbitelou08-droid/scripts/main/illegal-panel-v35.lua"))()
-- Keys: O = auto play on/off, H = unload. Panel buttons toggle everything else.

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G
if type(env.IllegalPanelStop) == "function" then pcall(env.IllegalPanelStop) end
if type(env.IllegalDodgeStop) == "function" then pcall(env.IllegalDodgeStop) end
local VERSION = "38"

local TUNE = {
  TickRate = 20,
  FastTickRate = 32,
  ShotRange = 65,
  DirectRange = 55,
  OpenGoalClearance = 5,
  OwnKeeperLaneRadius = 12,
  OwnKeeperHardRadius = 5,
  FlickMinDistance = 48,
  FlickReach = 14,
  ShotCandidateX = { -0.36, -0.18, 0, 0.18, 0.36 },
  ShotCandidateY = { -0.28, 0.02, 0.26 },
  Gravity = 196.2,
  Power = { s0 = 35, s1 = 85, base = 0.40, perStud = 0.008, min = 0.30, max = 1.05 },
  CurvePower = { base = 0.32, perStud = 0.0045, min = 0.35, max = 0.85 },
  LobPower = { base = 0.18, perStud = 0.0055, min = 0.22, max = 1.0 },
  Clearance = { pressured = 4, normal = 6, open = 7 },
  HoldTime = { pressured = 0.22, normal = 0.55, urgent = 2.5 },
  PressuredRange = 25,
  KeeperCloseRange = 26,
  FlickSafetyRange = 20,
  FlickKeeperSafety = 26,
  FlickThreatLead = 0.8,
  ContestRange = 8,
  TackleRange = 4.0,
  TeammateYieldMargin = 4,
  MarkCoverDistance = 8,
  MarkGoalRadius = 22,
  GK = { lineOffset = 2, maxOffset = 4, nearPost = 0.30, rushRange = 22, outFrac = 0.10, saveEta = 0.9, saveRange = 34, goalHalf = 9, bodyReach = 2.4, saveHeight = 9, pounceRange = 8, pounceCooldown = 1.1, pounceHold = 0.18 },
  Spin = { speed = 18.0 },
  DiveChain = { max = 4, reset = 1.4 },
  KeeperReach = 3.2,
  KeeperDiveReach = 5.5,
  FieldReach = 2.6,
  Jump = { lead = 0.3, radius = 3.5, heightMin = 1.0, heightMax = 6.0, cooldown = 0.7, hold = 0.16 },
  Dive = { minDist = 2.5, maxDist = 26, maxY = 8, cooldown = 0.55, releaseAt = 0.42, animStopAt = 0.28, rearmAt = 0.75, inputReleaseAt = 0.14 },
  CarryJump = { range = 6.5, cooldown = 0.9, hold = 0.14 },
  Pass = { minDist = 8, maxDist = 65, lane = 4, lead = 0.25, leadCap = 4, cooldown = 1.1 },
  Dribble = { range = 7.5, touchRange = 3.4, closing = 2.5, cooldown = 0.45, hold = 0.115 },
  Sprint = { carryGap = 8 },
  Runs = { aheadMin = 10, aheadMax = 16, gap = 5 },
  Follow = { time = 1.2 },
  Stuck = { window = 1.2, minMove = 0.5, cooldown = 2.0 },
  Speed = { carry = 24 },
  Evade = { cooldown = 0.4 },
  ShotCooldown = 1.15,
  ItemCooldown = 1.2,
}

local cfg = {
  debug = false, dryRun = false, flick = true, pass = true, tackle = true, jump = true, sprint = true,
  gkRush = true, evade = true, runs = true, follow = true, ego = false, speed = true, items = true, aggression = 1,
  dive = true, carryJump = true, spin = true,
}

local C = {
  CONFIG_FILE = "illegal-bot-v35-config.json",
  POWER_FILE = "illegal-bot-v35-power.json",
  CFG_KEYS = { "debug", "dryRun", "flick", "pass", "tackle", "jump", "sprint", "gkRush", "evade", "runs", "follow", "ego", "speed", "items", "aggression", "dive", "carryJump", "spin" },
  AGGRESSION = { "NORMAL", "AGGRESSIVE", "CAUTIOUS" },
  STATE_HOLD = { CARRY = 0.25, DEFEND = 0.25, OPEN = 0.30, MARK = 0.35, CHASE = 0.15 },
  MODULES = {
    dodge = "Client.Gameplay.Actions.Dodge",
    controls = "Modules.Gameplay.Controls",
    slide = "Modules.Actions.SlideTackle",
    teams = "Client.Gameplay.ActorTeams",
    hitboxes = "Modules.Gameplay.HitboxSettings",
    match = "Modules.Gameplay.MatchSettings",
    controllers = "Modules.Characters.CharacterControllers",
    renderer = "Client.Gameplay.Ball.Renderer",
    sprint = "Client.Gameplay.Player.Sprint",
    gkRole = "Client.Gameplay.Player.GoalkeeperRole",
    gkDive = "Modules.Actions.GoalkeeperDive",
    gkPres = "Client.Gameplay.Actions.GoalkeeperDivePresentation",
  },
  DIVE_TIMINGS = { MovementRestoreStartsAtSeconds = 0.40, MovementRestoreSeconds = 0.12, AnimationStopSeconds = 0.50, AnimationStopFadeSeconds = 0.08, CaughtMovementRestoreStartsAtSeconds = 0.35, CaughtAnimationStopSeconds = 0.50, RepeatDelaySeconds = 0.35, ServerRagdollBufferSeconds = 0.15, LateKnockStartsAtSeconds = 0.08 },
  DIVE_ACTIONS = { "Dive", "GoalkeeperDive", "KeeperDive" },
  SHOOT_PATHS = { "Client.Gameplay.Actions.Shoot", "Client.Gameplay.Actions.Kick", "Modules.Actions.Kick" },
  ACTIONS = {
    shot = { "Shoot", "Kick", "KickCharge", "ShootCharge" },
    lob = { "Lob", "LobKick", "LobShot" },
    flick = { "Flick", "FlickShot", "DribblePast" },
    curve = { "Curve", "CurveShot", "Swerve" },
    slide = { "Slide", "Tackle", "SlideTackle" },
    jump = { "Jump" },
    sprint = { "Sprint" },
    pass = { "Pass", "PassBall", "Through", "ThroughBall" },
  },
  ITEM_ACTIONS = { "Item1", "Item2", "UseItem", "UseItem1", "UseItem2", "Item", "Gadget", "Ability" },
}

local M = { cache = {}, retryAt = {}, staminaSource = "IllegalBot35" }

local UI = { toggles = {}, invertGoal = false, lastStatus = "", lastDebug = "", lastCurve = "" }

local K = {
  held = {}, taps = {}, heldKeys = {}, moveChar = nil, ownedMove = nil,
  sprintHeld = false, sprintMethod = nil, lastSprintRefresh = 0, lastDodge = -10,
  vim = nil, hasKeypress = false, diveInput = nil,
}

local W = {
  slide = { ready = false, delay = 0, active = 0, total = 0, travel = 0, dashDistance = 0, dashSeconds = 0, reachMax = 0, boxHalf = 2.5 },
  keeperDives = {},
  deadBallUntil = 0, deadBallReason = "",
  lastDefensiveKick = -10, nextDefensiveChoice = 0,
  centerRecovery = false, keeperOrig = {},
}

local SHOT = {
  chargingShot = false, phase = "idle", token = 0, started = 0, spinTime = 0.35,
  aimTarget = nil, isLob = false, isCurve = false, cameraFov = nil,
  flickBackDirection = nil, runDirection = nil, curveDir = 1, curveSweepUntil = 0,
  nextShot = 0, nextPass = 0, nextDribble = 0, lastTackle = -10, lastDryShot = -10,
  ignoreAutoOUntil = 0,
  lastShot = { point = nil, time = -100, mode = "straight", cornerIndex = 0 },
  memory = {},
  power = { s0 = 35, s1 = 85, calibrated = false },
  calibration = { active = false, index = 0, holds = { 0.35, 0.5, 0.65, 0.8, 0.95 }, samples = {}, measuring = false, measureStart = 0, startPos = nil, nextAt = 0 },
  snapRestore = nil, lobRestore = nil,
}

local AI = {}

local S = {
  alive = true, playing = false, state = "IDLE", reason = "", stateSince = 0, lockUntil = 0,
  lastTick = 0, lastAutoJump = -10, lastContestJump = -10, possessionSince = 0, previousOwner = nil,
  pickupGuardUntil = 0, character = nil, ballistic = nil, attacks = {}, attacksConnected = false,
  nextFeint = 0, feintStart = 0, feintSide = 1, nextCall = 0, diveUntil = 0, nextSave = 0,
  recovering = {}, stuck = { x = 0, z = 0, t = 0, nextNudge = 0 },
  connections = {}, heartbeat = nil, keyConnection = nil, moveConnection = nil, simConnection = nil,
  carrying = false, speedHumanoid = nil, speedBefore = nil, speedSet = nil,
  diveStart = -99, diveStage = 0, diveCooldownUntil = 0, diveHits = 0, diveFails = 0, diveNote = "", diveTimingsDone = false,
  diveAnimIds = nil, diveRetry = nil, rolePinnedFor = nil, rolePinnedAt = 0, carryJumpAt = -10, lastEvadeJump = -10, evadeDir = nil, evadeKind = nil,
  diveChain = 0, diveChainAt = -99, spinAngle = 0, spinLast = 0, spinJoint = nil, spinOrig = nil, spinFacing = nil,
  spinJoints = nil, spinChar = nil, pinRoleDive = nil, pinRoleGk = nil, pinMatch = nil, pinChar = nil, pinAttrChar = nil, pinAttrPrev = nil, pinActive = false, nextKeeperJump = 0, diveDir = nil,
}

local DBG = { mode = "", clearance = nil, required = nil, heldFor = 0, flickSafe = nil, ownKeeperSafe = nil, plan = nil, note = "" }

-- ============================================================
--  CONFIG
-- ============================================================

cfg.load = function()
  if type(isfile) ~= "function" or type(readfile) ~= "function" then return end
  pcall(function()
    if not isfile(C.CONFIG_FILE) then return end
    for line in string.gmatch(readfile(C.CONFIG_FILE), "[^\n]+") do
      local key, value = string.match(line, "^([%w_]+)=(.+)$")
      if key and value then
        if value == "true" then value = true elseif value == "false" then value = false elseif tonumber(value) then value = tonumber(value) end
        if cfg[key] ~= nil and type(cfg[key]) == type(value) then cfg[key] = value end
      end
    end
    if type(cfg.aggression) ~= "number" then cfg.aggression = 1 end
    cfg.aggression = math.clamp(math.floor(cfg.aggression), 1, #C.AGGRESSION)
  end)
end

cfg.save = function()
  if type(writefile) ~= "function" then return end
  pcall(function()
    local lines = {}
    for _, k in ipairs(C.CFG_KEYS) do table.insert(lines, k .. "=" .. tostring(cfg[k])) end
    writefile(C.CONFIG_FILE, table.concat(lines, "\n"))
  end)
end

-- ============================================================
--  MODULES
-- ============================================================

M.usable = function(mod, need)
  return type(mod) == "table" and (need == nil or type(mod[need]) == "function")
end

M.find = function(path)
  local node = RS
  for part in string.gmatch(path, "[^.]+") do
    node = node and node:FindFirstChild(part)
    if not node then return nil end
  end
  if not node or not node:IsA("ModuleScript") then return nil end
  local ok, result = pcall(require, node)
  if ok and type(result) == "table" then return result end
  return nil
end

M.get = function(key, need)
  local cached = M.cache[key]
  if cached and (need == nil or M.usable(cached, need)) then return cached end
  local now = os.clock()
  if M.retryAt[key] and now < M.retryAt[key] then return cached end
  local fresh = M.find(C.MODULES[key])
  if fresh then
    M.cache[key] = fresh
    if need and not M.usable(fresh, need) then M.retryAt[key] = now + 2 else M.retryAt[key] = nil end
    return fresh
  end
  M.retryAt[key] = now + 2
  return cached
end

M.getShoot = function()
  local cached = M.cache.shoot
  if M.usable(cached, "HandleInputBegan") then return cached end
  for _, path in ipairs(C.SHOOT_PATHS) do
    local mod = M.find(path)
    if M.usable(mod, "HandleInputBegan") then M.cache.shoot = mod; return mod end
  end
  return cached
end

M.refresh = function(force)
  if force or not M.usable(M.cache.dodge, "HandleInputBegan") then M.cache.dodge = M.get("dodge", "HandleInputBegan") end
  if force or not M.usable(M.cache.controls, "CreateInput") then M.cache.controls = M.get("controls", "CreateInput") end
  if force or not M.usable(M.cache.slide, "GetSlidingUntil") then M.cache.slide = M.get("slide", "GetSlidingUntil") end
  if force or not M.usable(M.cache.controllers, "SetMoveCommand") then M.cache.controllers = M.get("controllers", "SetMoveCommand") end
  if force or not M.usable(M.cache.teams) then M.cache.teams = M.get("teams") end
  if force or not M.usable(M.cache.match) then M.cache.match = M.get("match") end
  if force or not M.usable(M.cache.hitboxes) then M.cache.hitboxes = M.get("hitboxes") end
  if force or not M.usable(M.cache.renderer) then M.cache.renderer = M.get("renderer") end
  if force or not M.usable(M.cache.sprint) then M.cache.sprint = M.get("sprint") end
  if force or not M.usable(M.cache.shoot, "HandleInputBegan") then M.getShoot() end
end

M.setStamina = function(on)
  local sprint = M.cache.sprint
  if not sprint or type(sprint.SetUnlimitedStamina) ~= "function" then return false end
  local ok, result = pcall(sprint.SetUnlimitedStamina, M.staminaSource, on)
  return ok and result ~= false
end

-- ============================================================
--  KEY / INPUT LAYER
-- ============================================================

K.init = function()
  local ok, vim = pcall(function() return game:GetService("VirtualInputManager") end)
  if ok and vim then K.vim = vim else K.vim = nil end
  K.hasKeypress = type(keypress) == "function" and type(keyrelease) == "function"
end

K.keyUp = function(method, keyEnum)
  if method == "executor" and keyEnum then
    pcall(keyrelease, keyEnum.Value)
  elseif method == "virtual" and K.vim and keyEnum then
    pcall(function() K.vim:SendKeyEvent(false, keyEnum, false, game) end)
  end
end

K.keyDownRaw = function(keyEnum)
  if not keyEnum then return nil end
  if K.hasKeypress then
    local ok = pcall(keypress, keyEnum.Value)
    if ok then return "executor" end
  end
  if K.vim then
    local ok = pcall(function() K.vim:SendKeyEvent(true, keyEnum, false, game) end)
    if ok then return "virtual" end
  end
  return nil
end

K.resolve = function(actions, fallbackEnum)
  local controls = M.cache.controls
  if controls then
    for _, fnName in ipairs({ "GetKeyCodeForAction", "GetBoundKey", "GetKey", "GetKeybind", "GetKeyForAction" }) do
      if type(controls[fnName]) == "function" then
        for _, action in ipairs(actions) do
          local ok, res = pcall(controls[fnName], action)
          if ok and typeof(res) == "EnumItem" and res.EnumType == Enum.KeyCode then return res end
          if ok and type(res) == "table" and typeof(res.KeyCode) == "EnumItem" and res.KeyCode.EnumType == Enum.KeyCode then return res.KeyCode end
        end
      end
    end
  end
  return fallbackEnum
end

K.makeInput = function(action)
  local controls = M.cache.controls
  if not controls or type(controls.CreateInput) ~= "function" then return nil end
  if type(controls.IsAvailable) == "function" then
    local ok, available = pcall(controls.IsAvailable, action)
    if not ok or not available then return nil end
  end
  local ok, input = pcall(controls.CreateInput, action)
  if ok and input then
    if type(input) == "table" and input.UserInputState == nil then
      pcall(function() input.UserInputState = Enum.UserInputState.Begin end)
    end
    return input
  end
  return nil
end

K.tryAction = function(handler, actions, down, storedInput)
  local fnName = down and "HandleInputBegan" or "HandleInputEnded"
  if not (handler and type(handler[fnName]) == "function") then return false end
  if not down then
    if storedInput and storedInput ~= true then
      local ok = pcall(handler[fnName], storedInput, false)
      return ok
    end
    return false
  end
  local controls = M.cache.controls
  if not controls or type(controls.CreateInput) ~= "function" then return false end
  for _, action in ipairs(actions) do
    local available = true
    if type(controls.IsAvailable) == "function" then
      local okA, a = pcall(controls.IsAvailable, action)
      available = okA and a
    end
    if available then
      local okC, input = pcall(controls.CreateInput, action)
      if okC and input then
        if type(input) == "table" and input.UserInputState == nil then
          pcall(function() input.UserInputState = Enum.UserInputState.Begin end)
        end
        local okF = pcall(handler[fnName], input, false)
        if okF then return input end
      end
    end
  end
  return false
end

K.pressHold = function(handler, actions, fallbackEnum)
  local input = K.tryAction(handler, actions, true)
  if input then return "controls", input end
  local key = K.resolve(actions, fallbackEnum)
  local method = K.keyDownRaw(key)
  if method then return method, key end
  return nil, nil
end

K.releaseHold = function(method, ref, handler, actions)
  if method == "controls" then
    K.tryAction(handler, actions or {}, false, ref)
  elseif method == "executor" or method == "virtual" then
    K.keyUp(method, ref)
  end
end

K.hold = function(name, handler, actions, fallbackEnum)
  if K.held[name] then return true end
  local method, ref = K.pressHold(handler, actions, fallbackEnum)
  if not method then return false end
  K.held[name] = { method = method, ref = ref, handler = handler, actions = actions }
  return true
end

K.release = function(name)
  local rec = K.held[name]
  if not rec then return end
  K.held[name] = nil
  K.releaseHold(rec.method, rec.ref, rec.handler, rec.actions)
end

K.tap = function(name, keyEnum, duration)
  if K.taps[name] or not keyEnum then return false end
  local method = K.keyDownRaw(keyEnum)
  if not method then return false end
  local held = { method = method, key = keyEnum }
  K.taps[name] = held
  task.delay(duration or 0.1, function()
    if K.taps[name] == held then K.releaseTap(name) end
  end)
  return true
end

K.releaseTap = function(name)
  local held = K.taps[name]
  if not held then return end
  K.taps[name] = nil
  K.keyUp(held.method, held.key)
end

K.sprint = function(on)
  local now = os.clock()
  if on then
    if K.sprintHeld and now - K.lastSprintRefresh < 1 then return end
    local ok = false
    if K.hasKeypress and (not K.sprintHeld or K.sprintMethod == "executor") then
      ok = pcall(keypress, 0x10)
      if ok then K.sprintMethod = "executor" end
    end
    if not ok and (not K.sprintHeld or K.sprintMethod == "virtual") and K.vim then
      ok = pcall(function() K.vim:SendKeyEvent(true, Enum.KeyCode.LeftShift, false, game) end)
      if ok then K.sprintMethod = "virtual" end
    end
    if ok then
      K.sprintHeld = true
      K.lastSprintRefresh = now
    end
  elseif K.sprintHeld then
    if K.sprintMethod == "executor" then pcall(keyrelease, 0x10)
    elseif K.sprintMethod == "virtual" and K.vim then pcall(function() K.vim:SendKeyEvent(false, Enum.KeyCode.LeftShift, false, game) end) end
    K.sprintHeld, K.sprintMethod, K.lastSprintRefresh = false, nil, 0
  end
end

K.releaseAll = function()
  for name in pairs(K.held) do K.release(name) end
  for name in pairs(K.taps) do K.releaseTap(name) end
  K.sprint(false)
end

K.fireDodge = function()
  if cfg.dryRun then return true end
  local now = os.clock()
  if now - K.lastDodge < TUNE.Evade.cooldown then return false end
  local dodge = M.cache.dodge
  if not dodge then return false end
  if type(dodge.IsDribbling) == "function" then
    local ok, active = pcall(dodge.IsDribbling)
    if ok and active then return false end
  end
  local input = K.makeInput("Dribble")
  if input and type(dodge.HandleInputBegan) == "function" then
    local ok = pcall(dodge.HandleInputBegan, input, false)
    if ok then K.lastDodge = now; return true end
  end
  return false
end


-- ============================================================
--  DIVE (keeper lunge while chasing) + EVADE JUMP  (v36)
-- ============================================================

AI.patchDiveTimings = function()
  if S.diveTimingsDone then return end
  local mod = M.get("gkDive")
  if type(mod) ~= "table" or type(mod.Constants) ~= "table" then return end
  local c = mod.Constants
  for k, v in pairs(C.DIVE_TIMINGS) do
    pcall(function() if type(c[k]) == "number" then c[k] = v end end)
  end
  S.diveTimingsDone = true
end

AI.pinKeeper = function(character)
  if not character then return end
  if S.pinAttrChar ~= character then
    local ok, prev = pcall(function() return character:GetAttribute("ActiveGoalkeeper") end)
    S.pinAttrChar = character
    S.pinAttrPrev = (ok and prev == true) or false
  end
  pcall(function() character:SetAttribute("ActiveGoalkeeper", true) end)
  local role = M.get("gkRole")
  if type(role) == "table" then
    if type(role.IsDiveControl) == "function" and not S.pinRoleDive then
      S.pinRoleDive = role.IsDiveControl
      pcall(function() role.IsDiveControl = function(...) return true end end)
    end
    if type(role.IsGoalkeeper) == "function" and not S.pinRoleGk then
      S.pinRoleGk = role.IsGoalkeeper
      pcall(function() role.IsGoalkeeper = function(...) return true end end)
    end
    if type(role.UpdateControlState) == "function" then pcall(role.UpdateControlState) end
  end
  local match = M.get("match")
  if type(match) == "table" then
    S.pinMatch = S.pinMatch or {}
    for _, fnName in ipairs({ "IsGoalkeeperCharacter", "IsGoalkeeper", "IsGoalkeeperPlayer", "IsGoalkeeperDamageEnabled", "AreGoalkeeperPathsEnabled", "IsGoalkeeperZoneMode" }) do
      if type(match[fnName]) == "function" and not S.pinMatch[fnName] then
        S.pinMatch[fnName] = match[fnName]
        pcall(function() match[fnName] = function(...) return true end end)
      end
    end
  end
end

AI.unpinKeeper = function()
  local role = M.get("gkRole")
  if type(role) == "table" then
    if S.pinRoleDive then pcall(function() role.IsDiveControl = S.pinRoleDive end) end
    if S.pinRoleGk then pcall(function() role.IsGoalkeeper = S.pinRoleGk end) end
  end
  S.pinRoleDive, S.pinRoleGk = nil, nil
  local match = M.get("match")
  if type(match) == "table" and S.pinMatch then
    for fnName, orig in pairs(S.pinMatch) do
      pcall(function() match[fnName] = orig end)
    end
  end
  S.pinMatch = nil
  local c = S.pinAttrChar
  if c and c.Parent then pcall(function() c:SetAttribute("ActiveGoalkeeper", S.pinAttrPrev == true) end) end
  S.pinAttrChar, S.pinAttrPrev = nil, nil
  S.pinActive, S.pinChar = false, nil
end

AI.diveInputMake = function()
  local controls = M.cache.controls
  if not (controls and type(controls.CreateInput) == "function") then return nil end
  for _, name in ipairs(C.DIVE_ACTIONS) do
    local ok, input = pcall(controls.CreateInput, name)
    if ok and input then
      if type(input) == "table" and input.UserInputState == nil then
        pcall(function() input.UserInputState = Enum.UserInputState.Begin end)
      end
      return input
    end
  end
  return nil
end

AI.triggerDive = function(character, dir, now)
  local role = M.get("gkRole")
  if type(role) ~= "table" or type(role.HandleInputBegan) ~= "function" then S.diveNote = "no gkRole"; return false end
  AI.patchDiveTimings()
  if not S.pinActive or S.pinChar ~= character then
    pcall(AI.unpinKeeper)
    AI.pinKeeper(character)
    S.pinActive = true
    S.pinChar = character
  end
  local input = AI.diveInputMake()
  if not input then S.diveNote = "no Dive input"; return false end
  if dir and dir.Magnitude > 0.05 then W.setMove(character, dir.Unit) end
  local ok = pcall(role.HandleInputBegan, input, false)
  K.diveInput = input
  task.delay(TUNE.Dive.inputReleaseAt, function()
    if K.diveInput == input then
      K.diveInput = nil
      if type(role.HandleInputEnded) == "function" then pcall(role.HandleInputEnded, input, false) end
      if type(input) == "table" then pcall(function() input.UserInputState = Enum.UserInputState.End end) end
    end
  end)
  S.diveStart = now
  S.diveStage = 0
  S.diveRetry = nil
  S.diveCooldownUntil = now + TUNE.Dive.cooldown
  S.diveNote = ok and "dive -> gkRole" or "dive call failed"
  return ok
end

AI.diveChainOk = function(now)
  if not cfg.dive then return false end
  if now < (S.diveCooldownUntil or 0) then return false end
  if (now - (S.diveStart or -99)) < TUNE.Dive.rearmAt then return false end
  if (now - (S.diveChainAt or -99)) > TUNE.DiveChain.reset then S.diveChain = 0 end
  if (S.diveChain or 0) >= TUNE.DiveChain.max then return false end
  return true
end

AI.tryChainDive = function(character, now, dir)
  if not AI.diveChainOk(now) then return false end
  if AI.triggerDive(character, dir, now) then
    S.diveChain = ((now - (S.diveChainAt or -99)) > TUNE.DiveChain.reset) and 1 or ((S.diveChain or 0) + 1)
    S.diveChainAt = now
    return true
  end
  return false
end

AI.fireChaseDive = function(ctx)
  return AI.triggerDive(ctx.character, nil, ctx.now)
end

AI.stopDiveAnims = function(character)
  local diveMod = M.get("gkDive")
  if not S.diveAnimIds then
    local ids = {}
    S.diveAnimIds = ids
    local function collect(t, depth)
      if type(t) ~= "table" or depth > 3 then return end
      for _, v in pairs(t) do
        if type(v) == "string" then ids[v] = true
        elseif type(v) == "number" then ids["rbxassetid://" .. tostring(v)] = true
        elseif type(v) == "table" then collect(v, depth + 1) end
      end
    end
    if type(diveMod) == "table" then
      pcall(collect, diveMod.AnimationIds, 0)
      pcall(collect, diveMod.CaughtAnimationIds, 0)
    end
  end
  local hum = character and character:FindFirstChildOfClass("Humanoid")
  local animator = character and (character:FindFirstChildOfClass("Animator") or (hum and hum:FindFirstChildOfClass("Animator")))
  if not animator then return end
  local ok, tracks = pcall(function() return animator:GetPlayingAnimationTracks() end)
  if not ok or type(tracks) ~= "table" then return end
  for _, tr in ipairs(tracks) do
    local okA, an = pcall(function() return tr.Animation end)
    local aid = okA and an and tostring(an.AnimationId) or ""
    if aid ~= "" and S.diveAnimIds[aid] then pcall(function() tr:Stop(0.05) end) end
  end
end

AI.freeControl = function(character)
  if not character then return end
  local ctl = M.get("controllers")
  if type(ctl) == "table" then
    for _, fnName in ipairs({ "EndActionMotionOwnership", "ReleaseWalking", "Resume" }) do
      if type(ctl[fnName]) == "function" then
        local ok = pcall(ctl[fnName], character)
        if not ok then pcall(ctl[fnName]) end
      end
    end
  end
  local hum = character:FindFirstChildOfClass("Humanoid")
  if hum then
    pcall(function()
      local st = hum:GetState()
      if st ~= Enum.HumanoidStateType.Running and st ~= Enum.HumanoidStateType.Jumping and st ~= Enum.HumanoidStateType.Freefall then
        hum:ChangeState(Enum.HumanoidStateType.Running)
      end
    end)
  end
end

AI.diveTick = function()
  if (S.diveStart or -99) < 0 then return end
  local now = os.clock()
  local t = now - S.diveStart
  if t > 1.6 then S.diveStart = -99; pcall(AI.unpinKeeper); return end
  local character = player.Character
  if not character then S.diveStart = -99 return end
  if S.diveStage < 1 and t >= 0.06 then
    S.diveStage = 1
    local diveMod = M.get("gkDive")
    local started = false
    if type(diveMod) == "table" and type(diveMod.GetRepeatDelayRemaining) == "function" then
      local ok, remain = pcall(diveMod.GetRepeatDelayRemaining)
      started = ok and type(remain) == "number" and remain > 0
    end
    if started then
      S.diveHits = (S.diveHits or 0) + 1
    else
      local role = M.get("gkRole")
      if type(role) == "table" and type(role.Dive) == "function" and not S.diveRetry then
        S.diveRetry = true
        local okD = pcall(role.Dive)
        S.diveNote = okD and "dive -> role.Dive()" or "role.Dive err"
        if okD then S.diveHits = (S.diveHits or 0) + 1 end
      else
        S.diveFails = (S.diveFails or 0) + 1
        S.diveNote = "dive not started"
      end
    end
  end
  if S.diveStage < 2 and t >= TUNE.Dive.animStopAt then
    S.diveStage = 2
    AI.stopDiveAnims(character)
    local pres = M.get("gkPres")
    if type(pres) == "table" and type(pres.Stop) == "function" then
      local okP = pcall(pres.Stop, character)
      if not okP then pcall(pres.Stop) end
    end
  end
  if S.diveStage < 3 and t >= TUNE.Dive.releaseAt then
    S.diveStage = 3
    AI.freeControl(character)
  end
  if S.diveStage < 4 and t >= TUNE.Dive.rearmAt then
    S.diveStage = 4
    AI.freeControl(character)
    pcall(AI.unpinKeeper)
    S.diveStart = -99
  end
end

AI.ballJump = function(ctx)
  if not cfg.carryJump then return end
  local now = ctx.now
  if now - (S.carryJumpAt or -10) < TUNE.CarryJump.cooldown then return end
  if SHOT.chargingShot or K.held.shot then return end
  local hum = ctx.humanoid
  if not hum or hum.FloorMaterial == Enum.Material.Air then return end
  local nearest = math.huge
  for _, item in ipairs(ctx.snap.opponents) do
    local d = item.dist or W.flat(item.pos - ctx.root.Position).Magnitude
    if d < nearest then nearest = d end
  end
  if nearest > TUNE.CarryJump.range and (S.lastEvadeJump or -10) < now - 0.25 then return end
  S.carryJumpAt = now
  if cfg.dryRun then DBG.note = "Ball jump (dry)" return end
  AI.contestJump(hum, true, TUNE.CarryJump.hold)
  DBG.note = "Ball jump"
end

AI.evadeRespond = function(character, root, now)
  local kind = S.evadeKind or "slide"
  if S.evadeDir and S.evadeDir.Magnitude > 0.1 then
    W.setMove(character, S.evadeDir.Unit)
  end
  if kind == "slide" then
    if not K.fireDodge() then AI.tryChainDive(character, now, S.evadeDir) end
    S.lastDodge = now
    DBG.note = "Evade: SIDE DODGE"
  else
    if not K.fireDodge() then AI.tryChainDive(character, now, S.evadeDir) end
    S.lastDodge = now
    DBG.note = "Evade: SLIDE-OUT"
  end
end

-- ============================================================
--  WORLD / PERCEPTION
-- ============================================================

W.flat = function(v)
  return Vector3.new(v.X, 0, v.Z)
end

W.normTeam = function(name)
  if type(name) ~= "string" then return nil end
  local low = name:lower():gsub("%s+", "")
  if low == "team1" then return "Team1" end
  if low == "team2" then return "Team2" end
  local has1 = low:find("1", 1, true)
  local has2 = low:find("2", 1, true)
  if has1 and not has2 then return "Team1" end
  if has2 and not has1 then return "Team2" end
  return nil
end

W.teamName = function(character)
  local teams = M.cache.teams
  if teams then
    for _, fnName in ipairs({ "GetActorTeamName", "GetCharacterTeamName", "GetPlayerTeamName", "GetTeamName", "GetTeam" }) do
      if type(teams[fnName]) == "function" then
        local ok, v = pcall(teams[fnName], player)
        if ok then
          local n = W.normTeam(v)
          if n then return n end
        end
        if character then
          local ok2, v2 = pcall(teams[fnName], character)
          if ok2 then
            local n = W.normTeam(v2)
            if n then return n end
          end
        end
      end
    end
  end
  if player.Team then return W.normTeam(player.Team.Name) end
  return nil
end

W.teamOf = function(other)
  local teams = M.cache.teams
  if teams then
    for _, fnName in ipairs({ "GetActorTeamName", "GetCharacterTeamName", "GetPlayerTeamName", "GetTeamName", "GetTeam" }) do
      if type(teams[fnName]) == "function" then
        local ok, v = pcall(teams[fnName], other)
        if ok then
          local n = W.normTeam(v)
          if n then return n end
        end
        local c = other.Character
        if c then
          local ok2, v2 = pcall(teams[fnName], c)
          if ok2 then
            local n = W.normTeam(v2)
            if n then return n end
          end
        end
      end
    end
  end
  if other.Team then return W.normTeam(other.Team.Name) end
  return nil
end

W.sameTeam = function(other)
  if not other or other == player then return false end
  local mine = W.teamName(player.Character)
  local theirs = W.teamOf(other)
  if mine and theirs then return mine == theirs end
  if player.Team and other.Team then return player.Team == other.Team end
  return false
end

W.isOpponent = function(other)
  if not other or other == player then return false end
  local mine = W.teamName(player.Character)
  local theirs = W.teamOf(other)
  if mine and theirs then return mine ~= theirs end
  if player.Team and other.Team then return player.Team ~= other.Team end
  return false
end

W.isKeeper = function(actor)
  if not actor then return false end
  local match = M.cache.match
  if match then
    for _, fnName in ipairs({ "IsGoalkeeperCharacter", "IsGoalkeeper", "IsGoalkeeperPlayer" }) do
      local fn = (S.pinMatch and S.pinMatch[fnName]) or (W.keeperOrig and W.keeperOrig[fnName]) or match[fnName]
      if type(fn) == "function" then
        local ok, res = pcall(fn, actor.Character or actor)
        if ok then
          if res == true then return true end
          if res == false then return false end
        end
      end
    end
  end
  return false
end

W.goalPart = function(side)
  local map = workspace:FindFirstChild("Map")
  local data = map and map:FindFirstChild("Data")
  local holder = data and data:FindFirstChild(side)
  return holder and holder:FindFirstChild("Goal")
end

W.goalCenterOf = function(goal)
  if not goal then return nil end
  if goal:IsA("BasePart") then return goal.Position end
  if goal:IsA("Model") then
    local ok, pivot = pcall(function() return goal:GetPivot() end)
    if ok and pivot then return pivot.Position end
  end
  return nil
end

W.opposingGoal = function(character, lowAim)
  local mine = W.teamName(character)
  if not mine then return nil end
  local targetSide = mine == "Team1" and "Team2" or "Team1"
  if UI.invertGoal then targetSide = targetSide == "Team1" and "Team2" or "Team1" end
  local goal = W.goalPart(targetSide)
  if not goal then return nil end
  local cf, size
  if goal:IsA("BasePart") then
    cf, size = goal.CFrame, goal.Size
  elseif goal:IsA("Model") then
    local ok, c, s = pcall(goal.GetBoundingBox, goal)
    if ok then cf, size = c, s end
  end
  if not cf then return W.goalCenterOf(goal) end
  local point = lowAim and (cf * CFrame.new(0, -size.Y * 0.22, 0)).Position or cf.Position
  return point, cf, size
end

W.ownGoalPoint = function(character)
  local mine = W.teamName(character)
  if not mine then return nil end
  local ownSide = mine
  if UI.invertGoal then ownSide = ownSide == "Team1" and "Team2" or "Team1" end
  return W.goalCenterOf(W.goalPart(ownSide))
end

W.ownKeeperRoot = function(character)
  local ownPos = W.ownGoalPoint(character)
  local best, bestScore = nil, math.huge
  for _, other in ipairs(Players:GetPlayers()) do
    if other ~= player and other.Character and W.sameTeam(other) then
      local r = other.Character:FindFirstChild("HumanoidRootPart")
      if r then
        local score = ownPos and W.flat(r.Position - ownPos).Magnitude or 0
        if W.isKeeper(other) then score -= 1000 end
        if score < bestScore then best, bestScore = r, score end
      end
    end
  end
  return best
end

W.laneClearance = function(a, b, point)
  local ab = W.flat(b - a)
  local len2 = ab:Dot(ab)
  if len2 < 1e-3 then return math.huge end
  local p = W.flat(point)
  local t = math.clamp((p - a):Dot(ab) / len2, 0, 1)
  return (p - (a + ab * t)).Magnitude
end

W.ownKeeperClearance = function(root, point, gk)
  if not gk then return math.huge end
  return W.laneClearance(root.Position, point, gk.Position)
end

W.ownKeeperLaneSafe = function(character, root, point, gk)
  if gk == nil then gk = W.ownKeeperRoot(character) end
  if not gk then return true end
  if point then return W.laneClearance(root.Position, point, gk.Position) > TUNE.OwnKeeperLaneRadius end
  return W.flat(gk.Position - root.Position).Magnitude > TUNE.OwnKeeperLaneRadius - 2
end

W.raycast = function(origin, direction, params)
  local ok, hit = pcall(workspace.Raycast, workspace, origin, direction, params)
  if ok then return hit end
  return nil
end

W.ball = function()
  local renderer = M.cache.renderer
  if renderer then
    local ok, owner = pcall(renderer.GetOwnedUserId)
    if ok then
      local pos, vel
      if owner then
        local holder = Players:GetPlayerByUserId(owner)
        local root = holder and holder.Character and holder.Character:FindFirstChild("HumanoidRootPart")
        if root then pos, vel = root.Position, root.AssemblyLinearVelocity end
      end
      if type(renderer.GetAuthoritativeMovementState) == "function" then
        local ok2, state = pcall(renderer.GetAuthoritativeMovementState)
        if ok2 and type(state) == "table" then
          if not pos and typeof(state.Position) == "Vector3" then pos = state.Position end
          if typeof(state.Velocity) == "Vector3" then vel = state.Velocity
          elseif typeof(state.LinearVelocity) == "Vector3" then vel = state.LinearVelocity end
        end
      end
      if not pos then
        local ballPart = workspace:FindFirstChild("Ball")
        if ballPart and ballPart:IsA("BasePart") then pos, vel = ballPart.Position, ballPart.AssemblyLinearVelocity end
      end
      if pos then return owner, pos, vel, true end
    end
  end
  local ballPart = workspace:FindFirstChild("Ball")
  if ballPart and ballPart:IsA("BasePart") then
    return nil, ballPart.Position, ballPart.AssemblyLinearVelocity, true
  end
  return nil, nil, nil, false
end

W.snapshot = function(character, root)
  local snap = { players = {}, opponents = {}, teammates = {}, byPlayer = {} }
  local myPos = root.Position
  for _, other in ipairs(Players:GetPlayers()) do
    if other ~= player then
      local c = other.Character
      local r = c and c:FindFirstChild("HumanoidRootPart")
      if r then
        local pos = r.Position
        local vel = r.AssemblyLinearVelocity
        local item = {
          player = other, character = c, root = r, pos = pos,
          flat = W.flat(pos), vel = vel, flatVel = W.flat(vel),
          dist = W.flat(pos - myPos).Magnitude,
          opponent = false, teammate = false, keeper = false,
          diving = false, diveSide = 0, diveAge = 99,
        }
        item.opponent = W.isOpponent(other)
        item.teammate = (not item.opponent) and W.sameTeam(other) or false
        if item.opponent or item.teammate then item.keeper = W.isKeeper(other) end
        table.insert(snap.players, item)
        if item.opponent then table.insert(snap.opponents, item) elseif item.teammate then table.insert(snap.teammates, item) end
        snap.byPlayer[other] = item
      end
    end
  end
  return snap
end

W.updateKeeperMemory = function(snap, goalFrame)
  local now = os.clock()
  for _, item in ipairs(snap.players) do
    if item.keeper then
      local diving = math.abs(item.root.CFrame.UpVector.Y) < 0.45
      if not diving then
        local ok, v = pcall(function() return item.character:GetAttribute("Diving") or item.character:GetAttribute("IsDiving") end)
        if ok and v == true then diving = true end
      end
      if not diving then
        local ok, v = pcall(function() return item.player:GetAttribute("Diving") or item.player:GetAttribute("IsDiving") end)
        if ok and v == true then diving = true end
      end
      local rec = W.keeperDives[item.player]
      if diving then
        if not rec or now - rec.since > 1.6 then
          local side = 0
          if goalFrame then
            local kp = goalFrame:PointToObjectSpace(item.pos)
            side = kp.X >= 0 and 1 or -1
          end
          rec = { since = now, side = side }
          W.keeperDives[item.player] = rec
        end
        item.diving, item.diveSide, item.diveAge = true, rec.side, now - rec.since
      else
        if rec and now - rec.since > 1.8 then W.keeperDives[item.player] = nil end
      end
    end
  end
end

W.keeperReach = function(item, aimSide)
  local reach = TUNE.KeeperReach
  if item.diving and item.diveAge < 1.4 then
    if item.diveSide ~= 0 and aimSide ~= 0 and item.diveSide ~= aimSide then
      reach = TUNE.KeeperReach * 0.45
    else
      local commitment = math.clamp(item.diveAge / 0.35, 0, 1)
      reach = TUNE.KeeperReach + (TUNE.KeeperDiveReach - TUNE.KeeperReach) * commitment
    end
  end
  return reach
end

W.loadSlide = function()
  local tackle = M.cache.slide
  if not (tackle and type(tackle.GetSlidingUntil) == "function") then return false end
  local constants = tackle.Constants
  if type(constants) ~= "table" then return false end
  local function finite(n)
    return type(n) == "number" and n == n and math.abs(n) < math.huge
  end
  local delay, active, total = constants.HitboxDelaySeconds, constants.HitboxSeconds, constants.TotalMotionSeconds
  local travel, dashDistance, dashSeconds = constants.Distance, constants.StartupDashDistance, constants.StartupDashSeconds
  if not (finite(delay) and finite(active) and finite(total) and finite(travel) and finite(dashDistance) and finite(dashSeconds)) then return false end
  if dashSeconds <= 0 or total <= dashSeconds or dashDistance <= 0 then return false end
  local s = W.slide
  s.delay, s.active, s.total, s.travel, s.dashDistance, s.dashSeconds = delay, active, total, travel, dashDistance, dashSeconds
  local reachMax = constants.TargetReachMaximumStuds
  if finite(reachMax) and reachMax > 0 then s.reachMax = reachMax end
  local hitboxes = M.cache.hitboxes
  local box = hitboxes and hitboxes.SlideTackle
  if type(box) == "table" and typeof(box.Size) == "Vector3" then
    s.boxHalf = math.max(box.Size.X, box.Size.Z) * 0.5
  end
  s.ready = true
  return true
end

W.slideAge = function(character, now)
  local tackle = M.cache.slide
  if not (tackle and type(tackle.GetSlidingUntil) == "function") then return nil end
  local ok, untilTime = pcall(tackle.GetSlidingUntil, character)
  if ok and type(untilTime) == "number" and untilTime == untilTime and math.abs(untilTime) < math.huge then
    if W.slide.total <= 0 then return nil end
    return now - (untilTime - W.slide.total)
  end
  return nil
end

W.slideTravelAt = function(age)
  if age <= 0 then return 0 end
  local tackle = M.cache.slide
  if tackle and type(tackle.GetTravel) == "function" then
    local ok, v = pcall(tackle.GetTravel, age)
    if ok and type(v) == "number" and v == v and math.abs(v) < math.huge then return v end
  end
  local s = W.slide
  if not s.ready then return 0 end
  local dashSpeed = s.dashDistance / s.dashSeconds
  if age <= s.dashSeconds then return dashSpeed * age end
  local rest = math.max(0, s.travel - s.dashDistance)
  local restTime = s.total - s.dashSeconds
  return s.dashDistance + rest * math.clamp((age - s.dashSeconds) / restTime, 0, 1)
end

-- v37: slide-threat predictor (ported from the first prototype): only true when the
-- opponent's slide is actually going to travel into us, not just when they are near.
W.slideThreat = function(hrp, otherRoot, otherCharacter, now, lead, otherPlayer)
  local s = W.slide
  if not s.ready then return nil end
  local half = s.boxHalf or 2.5
  local contact = half + 1.2
  local qualify = half + 5
  local windowStart = s.delay or 0
  local windowEnd = windowStart + (s.active or 0.2)
  local offset = W.flat(hrp.Position - otherRoot.Position)
  local distance = offset.Magnitude
  if distance > 44 or distance < 0.05 then return nil end
  local age = W.slideAge(otherCharacter, now)
  local record = otherPlayer and S.attacks[otherPlayer] or nil
  if record and record.kind == "slide" and record.started and now - (record.seen or 0) < 2.5 then
    local packetAge = now - record.started
    if not age or packetAge < age then age = packetAge end
  end
  if age == nil or age < -0.06 or age > windowEnd + 0.06 then return nil end
  local direction = record and record.direction and W.flat(record.direction) or nil
  if not direction or direction.Magnitude < 0.01 then
    local v = W.flat(otherRoot.AssemblyLinearVelocity)
    if v.Magnitude > 4 then direction = v end
  end
  if not direction or direction.Magnitude < 0.01 then direction = W.flat(otherRoot.CFrame.LookVector) end
  if direction.Magnitude < 0.01 then return nil end
  direction = direction.Unit
  local myVelocity = W.flat(hrp.AssemblyLinearVelocity)
  local travelNow = W.slideTravelAt(math.max(age, 0))
  local from = math.max(age, windowStart)
  local contactAt, closestAt, closest = nil, nil, distance
  local steps = 12
  for index = 0, steps do
    local moment = from + (windowEnd - from) * (index / steps)
    if moment >= age then
      local advance = math.max(0, W.slideTravelAt(moment) - travelNow)
      local theirPoint = W.flat(otherRoot.Position + direction * advance)
      local myPoint = W.flat(hrp.Position + myVelocity * (moment - age))
      local gap = (myPoint - theirPoint).Magnitude
      if gap < closest then closest, closestAt = gap, moment end
      if contactAt == nil and gap <= contact then contactAt = moment end
    end
  end
  local alreadyOnTop = distance <= contact + 2
  if distance <= contact then
    contactAt = math.max(age, windowStart)
    if closestAt == nil then closestAt = contactAt end
  end
  local target = contactAt
  if target == nil and closestAt ~= nil and closest <= qualify then target = closestAt end
  if target == nil then return nil end
  if age > target + 0.06 and not alreadyOnTop then return nil end
  return { target = target, direction = direction }
end

W.goalVolumeContains = function(ball)
  for _, side in ipairs({ "Team1", "Team2" }) do
    local goal = W.goalPart(side)
    if goal then
      local cf, size
      if goal:IsA("BasePart") then
        cf, size = goal.CFrame, goal.Size
      elseif goal:IsA("Model") then
        local ok, c, s = pcall(goal.GetBoundingBox, goal)
        if ok then cf, size = c, s end
      end
      if cf and size then
        local p = cf:PointToObjectSpace(ball)
        if math.abs(p.X) <= size.X * 0.5 + 1.5 and math.abs(p.Y) <= size.Y * 0.5 + 1.5 and math.abs(p.Z) <= size.Z * 0.5 + 4 then
          return true
        end
      end
    end
  end
  return false
end

W.detectDeadBall = function(ball, owner)
  local now = os.clock()
  local match = M.cache.match
  if match then
    for _, fnName in ipairs({ "IsRoundActive", "IsPlaying", "IsMatchActive", "IsGameActive" }) do
      if type(match[fnName]) == "function" then
        local ok, res = pcall(match[fnName])
        if ok and res == false then
          W.deadBallUntil = math.max(W.deadBallUntil, now + 0.3)
          return true, "MATCH STATE"
        end
      end
    end
    for _, fnName in ipairs({ "GetMatchState", "GetRoundState", "GetState" }) do
      if type(match[fnName]) == "function" then
        local ok, res = pcall(match[fnName])
        if ok and type(res) == "string" then
          local low = res:lower()
          if low:find("goal", 1, true) or low:find("celebrat", 1, true) or low:find("kickoff", 1, true) or low:find("ended", 1, true) or low:find("halftime", 1, true) then
            W.deadBallUntil = math.max(W.deadBallUntil, now + 0.3)
            return true, "STATE " .. res
          end
        end
      end
    end
  end
  for _, scope in ipairs({ workspace, player }) do
    for _, attr in ipairs({ "Celebrating", "IsCelebrating", "GoalScored" }) do
      local ok, v = pcall(function() return scope:GetAttribute(attr) end)
      if ok and v == true then
        W.deadBallUntil = math.max(W.deadBallUntil, now + 0.3)
        return true, "CELEBRATION"
      end
    end
  end
  if ball and not owner then
    if W.goalVolumeContains(ball) then
      W.deadBallUntil = math.max(W.deadBallUntil, now + 2.0)
      W.deadBallReason = "GOAL"
      return true, "GOAL"
    end
    if now < W.deadBallUntil then return true, W.deadBallReason end
  end
  return false
end

W.keeperTarget = function(character, root, ball, owner, ballVel, ownPos, snap, goal)
  local ballPos = ball or root.Position
  local toBall = W.flat(ballPos - ownPos)
  local ballDist = toBall.Magnitude
  local axis = goal and W.flat(goal - ownPos) or nil
  axis = axis and axis.Magnitude > 1 and axis.Unit or Vector3.new(0, 0, 1)
  local lateral = Vector3.new(-axis.Z, 0, axis.X)
  local myDist = W.flat(ballPos - root.Position).Magnitude
  local ballLat = toBall:Dot(lateral)
  local nearestOpponentToBall = math.huge
  for _, item in ipairs(snap.opponents) do
    nearestOpponentToBall = math.min(nearestOpponentToBall, W.flat(item.pos - ballPos).Magnitude)
  end
  local canRush = cfg.gkRush and ballDist <= TUNE.GK.rushRange and (owner == player.UserId or owner == nil or nearestOpponentToBall >= myDist - 1.0)
  if canRush then
    return Vector3.new(ballPos.X, root.Position.Y, ballPos.Z), "KEEPER: RUSH"
  end
  local goalWidth = TUNE.GK.goalHalf * 2
  local bv = ballVel and W.flat(ballVel) or Vector3.zero
  local approach = bv:Dot(axis)
  if approach < -4 then
    local timeToLine = (ownPos - ballPos):Dot(axis) / approach
    if timeToLine > 0 and timeToLine < 2.2 then
      local crossing = ballPos + Vector3.new(bv.X * timeToLine, 0, bv.Z * timeToLine)
      local lateralOffset = (crossing - ownPos):Dot(lateral)
      lateralOffset = math.clamp(lateralOffset, -goalWidth * 0.9, goalWidth * 0.9)
      local spot = ownPos + axis * TUNE.GK.lineOffset + lateral * lateralOffset
      return Vector3.new(spot.X, root.Position.Y, spot.Z), "KEEPER: TRACK"
    end
  end
  local shade = math.clamp(ballLat * 0.55, -TUNE.GK.goalHalf * 0.7, TUNE.GK.goalHalf * 0.7)
  local outDist = math.clamp(ballDist * TUNE.GK.outFrac, 1.2, TUNE.GK.maxOffset)
  local guard = ownPos + axis * outDist + lateral * shade
  return Vector3.new(guard.X, root.Position.Y, guard.Z), "KEEPER"
end

W.goalSideEscape = function(character, root, goal, goalSize)
  local mine = W.teamName(character)
  local data = workspace:FindFirstChild("Map")
  data = data and data:FindFirstChild("Data")
  local ownSide = mine
  if UI.invertGoal and ownSide then ownSide = ownSide == "Team1" and "Team2" or "Team1" end
  local holder = ownSide and data and data:FindFirstChild(ownSide)
  local ownGoal = holder and holder:FindFirstChild("Goal")
  local ownPos = W.goalCenterOf(ownGoal)
  if not ownPos then return nil end
  local axis = W.flat(goal - ownPos)
  if axis.Magnitude < 1 then return nil end
  axis = axis.Unit
  local offset = W.flat(root.Position - goal)
  local depth = -offset:Dot(axis)
  local lateral = Vector3.new(-axis.Z, 0, axis.X)
  local width = goalSize and goalSize.X or 20
  if depth < -4 or (depth < 18 and math.abs(offset:Dot(lateral)) > math.max(8, width * 0.4)) then
    local escape = goal - axis * 32
    return Vector3.new(escape.X, root.Position.Y, escape.Z)
  end
  return nil
end

W.centerLaneTarget = function(character, root, goal)
  local ownPos = W.ownGoalPoint(character)
  if not ownPos then W.centerRecovery = false; return nil end
  local field = W.flat(goal - ownPos)
  local length = field.Magnitude
  if length < 50 then W.centerRecovery = false; return nil end
  local axis = field.Unit
  local lateral = Vector3.new(-axis.Z, 0, axis.X)
  local relative = W.flat(root.Position - ownPos)
  local offset = relative:Dot(lateral)
  if W.centerRecovery then
    if math.abs(offset) < 10 then W.centerRecovery = false end
  elseif math.abs(offset) > 18 then
    W.centerRecovery = true
  end
  if not W.centerRecovery then return nil end
  local progress = math.clamp(relative:Dot(axis) + 8, 0, math.max(0, length - 32))
  local destination = ownPos + axis * progress
  return Vector3.new(destination.X, root.Position.Y, destination.Z)
end

W.setMove = function(character, direction)
  if cfg.dryRun then return true end
  local controllers = M.cache.controllers
  if not M.usable(controllers, "SetMoveCommand") then controllers = M.get("controllers", "SetMoveCommand") end
  if not controllers or type(controllers.SetMoveCommand) ~= "function" then return false end
  local ok = pcall(controllers.SetMoveCommand, character, direction)
  if ok then
    K.moveChar, K.ownedMove = character, direction
    if cfg.sprint then K.sprint(true) end
  end
  return ok
end

W.stopMove = function()
  K.sprint(false)
  local controllers = M.cache.controllers
  if K.moveChar and K.ownedMove and M.usable(controllers, "GetMoveCommand") then
    local ok, current = pcall(controllers.GetMoveCommand, K.moveChar)
    if ok and typeof(current) == "Vector3" and (current - K.ownedMove).Magnitude < 0.05 then
      pcall(controllers.SetMoveCommand, K.moveChar, Vector3.zero)
    end
  end
  K.moveChar = nil
  K.ownedMove = nil
end

W.reapplyMove = function()
  if not S.alive or not S.playing or cfg.dryRun then return end
  local char = K.moveChar
  if not char or not char.Parent or not K.ownedMove then return end
  if UIS:GetFocusedTextBox() or UIS:IsKeyDown(Enum.KeyCode.W) or UIS:IsKeyDown(Enum.KeyCode.A) or UIS:IsKeyDown(Enum.KeyCode.S) or UIS:IsKeyDown(Enum.KeyCode.D) then return end
  local committed = SHOT.chargingShot
  if not committed then
    local dodge = M.cache.dodge
    if dodge and type(dodge.IsDribbling) == "function" then
      local ok, active = pcall(dodge.IsDribbling)
      if ok and active then return end
    end
  end
  local controllers = M.cache.controllers
  if M.usable(controllers, "SetMoveCommand") then
    pcall(controllers.SetMoveCommand, char, K.ownedMove)
  end
end

-- ============================================================
--  SHOOTING
-- ============================================================

SHOT.loadPower = function()
  if type(isfile) ~= "function" or type(readfile) ~= "function" then return end
  pcall(function()
    if not isfile(C.POWER_FILE) then return end
    local a, b = string.match(readfile(C.POWER_FILE), "([%-%d%.]+),([%-%d%.]+)")
    local s0, s1 = tonumber(a), tonumber(b)
    if s0 and s1 and s1 > 10 and s0 >= 0 then
      SHOT.power.s0, SHOT.power.s1, SHOT.power.calibrated = s0, s1, true
    end
  end)
end

SHOT.savePower = function()
  if type(writefile) ~= "function" then return end
  pcall(function()
    writefile(C.POWER_FILE, string.format("%.3f,%.3f", SHOT.power.s0, SHOT.power.s1))
  end)
end

SHOT.speedForHold = function(hold)
  return SHOT.power.s0 + SHOT.power.s1 * hold
end

SHOT.holdForDistance = function(distance, kind)
  if kind == "lob" then
    local P = TUNE.LobPower
    return math.clamp(P.base + P.perStud * distance, P.min, P.max)
  elseif kind == "curve" then
    local P = TUNE.CurvePower
    return math.clamp(P.base + P.perStud * distance, P.min, P.max)
  end
  local P = TUNE.Power
  return math.clamp(P.base + P.perStud * distance, P.min, P.max)
end

SHOT.fitPower = function(samples)
  local n, sx, sy, sxx, sxy = 0, 0, 0, 0, 0
  for _, sample in ipairs(samples) do
    n += 1
    sx += sample.hold
    sy += sample.speed
    sxx += sample.hold * sample.hold
    sxy += sample.hold * sample.speed
  end
  local denom = n * sxx - sx * sx
  if n >= 2 and math.abs(denom) > 1e-6 then
    local s1 = (n * sxy - sx * sy) / denom
    local s0 = (sy - s1 * sx) / n
    if s1 > 10 and s0 >= 0 then
      SHOT.power.s0, SHOT.power.s1, SHOT.power.calibrated = s0, s1, true
      SHOT.savePower()
      return true
    end
  end
  return false
end

SHOT.calibrationTick = function(owner, ball, known)
  local cal = SHOT.calibration
  if not cal.active then return end
  local now = os.clock()
  if cal.measuring then
    if now - cal.measureStart < 0.28 then return end
    cal.measuring = false
    if known and ball and cal.startPos then
      local moved = W.flat(ball - cal.startPos).Magnitude
      local speed = moved / math.max(now - cal.measureStart - 0.05, 0.05)
      table.insert(cal.samples, { hold = cal.holds[cal.index], speed = speed })
    end
    cal.index += 1
    cal.nextAt = now + 1.4
    if cal.index > #cal.holds then
      cal.active = false
      local ok = SHOT.fitPower(cal.samples)
      UI.curve(ok and ("Power calibrated: s0=" .. string.format("%.1f", SHOT.power.s0) .. " s1=" .. string.format("%.1f", SHOT.power.s1)) or "Calibration failed (no ball readings)")
      UI.status("Auto Play: ON")
    else
      UI.curve("Calibrating " .. cal.index .. "/" .. #cal.holds .. " (hold " .. cal.holds[cal.index] .. "s)")
    end
  end
end

SHOT.startCalibration = function()
  local cal = SHOT.calibration
  if cal.active then
    cal.active = false
    UI.curve("Calibration cancelled")
    return
  end
  if not S.playing then
    UI.curve("Turn Auto Play on first")
    return
  end
  cal.active = true
  cal.index = 1
  cal.samples = {}
  cal.measuring = false
  cal.nextAt = os.clock() + 0.3
  UI.curve("Calibrating 1/" .. #cal.holds .. " (hold " .. cal.holds[1] .. "s)")
end

SHOT.resetPower = function()
  SHOT.power.s0, SHOT.power.s1, SHOT.power.calibrated = TUNE.Power.s0, TUNE.Power.s1, false
  SHOT.savePower()
  UI.curve("Power model reset to default")
end

SHOT.chooseFlickDirection = function(character, root, goal, snap, gk, ownGoal)
  local toward = W.flat(goal - root.Position)
  if toward.Magnitude < 0.1 then return nil end
  local forward = toward.Unit
  local side = Vector3.new(-forward.Z, 0, forward.X)
  local choices = { side, -side, (side * 0.65 + forward * 0.76).Unit, (-side * 0.65 + forward * 0.76).Unit }
  if toward.Magnitude < 32 then table.insert(choices, -forward) end
  local players = snap and snap.players or {}
  local opponents = snap and snap.opponents or {}
  local okP, params = pcall(function()
    local p = RaycastParams.new()
    p.FilterType = Enum.RaycastFilterType.Exclude
    return p
  end)
  local ignored = { character }
  for _, item in ipairs(players) do table.insert(ignored, item.character) end
  if okP and params then params.FilterDescendantsInstances = ignored end
  local best, bestScore = nil, nil
  for _, direction in ipairs(choices) do
    local score = 0
    local endpoint = root.Position + direction * TUNE.FlickReach
    local backEndpoint = root.Position - direction * TUNE.FlickReach
    local worst = math.huge
    for _, item in ipairs(opponents) do
      local reach = item.keeper and TUNE.KeeperDiveReach or TUNE.FieldReach
      local c1 = W.laneClearance(root.Position, endpoint, item.pos) - reach
      local c2 = W.laneClearance(root.Position, backEndpoint, item.pos) - reach
      worst = math.min(worst, c1, c2)
    end
    if worst < 2 then score -= (2 - worst) * 30 end
    local gkClear = math.min(W.ownKeeperClearance(root, endpoint, gk), W.ownKeeperClearance(root, backEndpoint, gk))
    if gkClear < TUNE.OwnKeeperLaneRadius then score -= (TUNE.OwnKeeperLaneRadius - gkClear) * 16 end
    if gkClear < TUNE.OwnKeeperHardRadius then score -= 400 end
    if ownGoal then
      local nowDist = W.flat(root.Position - ownGoal).Magnitude
      local futureDist = W.flat(endpoint - ownGoal).Magnitude
      if futureDist < nowDist - 1 then score -= (nowDist - futureDist) * 3 end
    end
    if okP and params then
      local hit = W.raycast(root.Position, direction * 10, params)
      if hit and hit.Instance and hit.Instance:IsA("BasePart") and hit.Instance.CanCollide and math.abs(hit.Normal.Y) < 0.5 then
        score -= 60 * (1 - math.clamp(hit.Distance / 10, 0, 1))
      end
    end
    for _, item in ipairs(opponents) do
      local future = W.flat(root.Position + direction * 8 - item.pos).Magnitude
      score += math.min(future, 35) * 0.3
    end
    if not bestScore or score > bestScore then best, bestScore = direction, score end
  end
  if bestScore == nil or bestScore < -300 then return nil end
  return best
end

SHOT.saferShotRun = function(character, root, goal, snap)
  local toward = W.flat(goal - root.Position)
  if toward.Magnitude < 0.1 then return nil end
  local desired = toward.Unit
  local okP, params = pcall(function()
    local p = RaycastParams.new()
    p.FilterType = Enum.RaycastFilterType.Exclude
    return p
  end)
  local ignored = { character }
  local keepers = {}
  if snap then
    for _, item in ipairs(snap.players) do
      table.insert(ignored, item.character)
      if item.keeper then table.insert(keepers, item.root) end
    end
  end
  if okP and params then params.FilterDescendantsInstances = ignored end
  local best, bestScore = desired, -math.huge
  for _, angle in ipairs({ 0, 0.5, -0.5, 1, -1, 1.6, -1.6, 2.3, -2.3, math.pi }) do
    local direction = CFrame.Angles(0, angle, 0):VectorToWorldSpace(desired)
    local score = direction:Dot(desired) * 4
    if okP and params then
      local hit = W.raycast(root.Position, direction * 12, params)
      if hit and hit.Instance and hit.Instance:IsA("BasePart") and hit.Instance.CanCollide and math.abs(hit.Normal.Y) < 0.5 then
        score -= 80 * (1 - math.clamp(hit.Distance / 12, 0, 1))
      end
    end
    for _, keeper in ipairs(keepers) do
      local nowDist = W.flat(root.Position - keeper.Position).Magnitude
      local futureDist = W.flat(root.Position + direction * 10 - keeper.Position).Magnitude
      if futureDist < 20 then score -= (20 - futureDist) * 7 end
      if nowDist < 20 then score += (futureDist - nowDist) * 2 end
    end
    if not bestScore or score > bestScore then best, bestScore = direction, score end
  end
  return best
end

SHOT.simulateArc = function(from, target, speed, flight, snap, aimSide)
  local d = W.flat(target - from)
  local dist = d.Magnitude
  if dist < 0.5 or flight <= 0.02 then return nil end
  local g = TUNE.Gravity
  local h = target.Y - from.Y
  local vy = (h + 0.5 * g * flight * flight) / flight
  local dir = d.Unit
  local minClearance, blocker = math.huge, nil
  local steps = 10
  for i = 1, steps do
    local t = flight * (i / steps)
    local p = Vector3.new(from.X + dir.X * speed * t, from.Y + vy * t - 0.5 * g * t * t, from.Z + dir.Z * speed * t)
    for _, item in ipairs(snap.players) do
      local predicted = item.pos + Vector3.new(item.flatVel.X * t, 0, item.flatVel.Z * t)
      local gap = (p - predicted).Magnitude
      local reach = TUNE.FieldReach
      if item.keeper then reach = W.keeperReach(item, aimSide) end
      local clear = gap - reach
      if clear < minClearance then minClearance, blocker = clear, item end
    end
  end
  return { clearance = minClearance, flight = flight, blocker = blocker }
end

SHOT.plan = function(character, root, snap, goalFrame, goalSize, goal, gkItem)
  local from = root.Position
  local dist = W.flat(goal - from).Magnitude
  local best = nil
  local modes = { "straight", "curve", "lob" }
  local gate = cfg.aggression == 2 and 1.15 or (cfg.aggression == 3 and 0.85 or 1.0)
  local ownGk = W.ownKeeperRoot(character)
  local mem = gkItem and SHOT.memory[gkItem.player.UserId] or nil
  local memFresh = mem ~= nil and (os.clock() - (mem.time or 0) < 25)
  for xi, fx in ipairs(TUNE.ShotCandidateX) do
    for yi, fy in ipairs(TUNE.ShotCandidateY) do
      local point = (goalFrame * CFrame.new(goalSize.X * fx, goalSize.Y * fy, 0)).Position
      if W.flat(point - from).Magnitude > 0.5 then
        local localX = goalFrame:PointToObjectSpace(point).X
        local aimSide = localX >= 0 and 1 or -1
        local cornerIndex = (xi - 1) * #TUNE.ShotCandidateY + yi
        for _, mode in ipairs(modes) do
          local allowed = mode == "straight" or (mode == "curve" and dist >= 16 and dist <= 62) or (mode == "lob" and dist >= 14 and dist <= 70)
          if allowed then
            local hold = SHOT.holdForDistance(dist, mode)
            local speed = SHOT.speedForHold(hold) * (mode == "curve" and 0.94 or 1)
            local flight = math.clamp(dist / math.max(speed, 12), 0.12, 2.2)
            local sim = SHOT.simulateArc(from, point, speed, flight, snap, aimSide)
            local okOwnKeeper, ownClear = true, math.huge
            if ownGk then
              ownClear = W.ownKeeperClearance(root, point, ownGk)
              if ownClear < TUNE.OwnKeeperLaneRadius then okOwnKeeper = false end
            end
            if sim then
              local prob = math.clamp((sim.clearance + 0.5) / 4.5, 0, 1)
              if mode == "curve" then prob *= 0.86 elseif mode == "lob" then prob *= 0.80 end
              if mode == "lob" and dist < 22 then prob *= 0.45 end
              if mode == "straight" and dist > 52 then prob *= 0.78 end
              prob *= gate
              if math.abs(fx) > 0.1 then prob += 0.04 end
              if gkItem then
                if gkItem.diving and gkItem.diveSide ~= 0 and gkItem.diveSide ~= aimSide then prob += 0.15
                elseif gkItem.diving and gkItem.diveSide == aimSide then prob -= 0.15 end
              end
              if not okOwnKeeper and ownClear < TUNE.OwnKeeperHardRadius then prob -= 0.5
              elseif not okOwnKeeper then prob -= 0.15 end
              local last = SHOT.lastShot
              if last.point and os.clock() - last.time < 14 and mode == last.mode and W.flat(point - last.point).Magnitude < goalSize.X * 0.35 then
                prob -= 0.08
              end
              if memFresh and (cornerIndex == mem.c1 or cornerIndex == mem.c2) then prob -= 0.06 end
              if not best or prob > best.probability then
                best = {
                  point = point, mode = mode, hold = hold, speed = speed, flight = flight,
                  clearance = sim.clearance, probability = prob, aimSide = aimSide,
                  fx = fx, fy = fy, cornerIndex = cornerIndex, blocker = sim.blocker,
                  keeperId = gkItem and gkItem.player.UserId or nil,
                }
              end
            end
          end
        end
      end
    end
  end
  if best and gkItem and gkItem.dist < 4 then best.hold = best.hold * 0.85 end
  return best
end

SHOT.try = function(plan, directShot, flickDir)
  local now = os.clock()
  if SHOT.chargingShot or K.held.shot then return false end
  if now < SHOT.nextShot then return false end
  if plan.mode ~= "lob" and now - K.lastDodge < 0.6 then return false end
  local dodge = M.cache.dodge
  if dodge and type(dodge.IsDribbling) == "function" then
    local ok, active = pcall(dodge.IsDribbling)
    if ok and active then return false end
  end
  local character = player.Character
  local humanoid = character and character:FindFirstChildOfClass("Humanoid")
  local root = character and character:FindFirstChild("HumanoidRootPart")
  if not humanoid or not root then return false end
  local useLob = plan.mode == "lob"
  local useCurve = plan.mode == "curve"
  if not directShot then
    SHOT.flickBackDirection = flickDir
    if not SHOT.flickBackDirection then return false end
  else
    SHOT.flickBackDirection = nil
  end
  if cfg.dryRun then
    SHOT.lastDryShot = now
    SHOT.lastShot = { point = plan.point, time = now, mode = plan.mode, cornerIndex = plan.cornerIndex or 0 }
    return true
  end
  SHOT.token += 1
  local token = SHOT.token
  SHOT.aimTarget = plan.point
  env.FrostShotTarget = plan.point
  SHOT.chargingShot = true
  SHOT.phase = directShot and "charge" or "flick"
  SHOT.started = now
  SHOT.isLob = useLob
  SHOT.isCurve = useCurve
  if type(env.GoalSnipe) == "table" then env.GoalSnipe.chaos = false end
  local cam = workspace.CurrentCamera
  if cam then SHOT.cameraFov = cam.FieldOfView end
  K.sprint(false)
  if plan.keeperId then
    local m = SHOT.memory[plan.keeperId] or {}
    m.c2 = m.c1
    m.c1 = plan.cornerIndex or 0
    m.time = now
    SHOT.memory[plan.keeperId] = m
  end
  task.spawn(function()
    local function valid()
      return S.alive and S.playing and SHOT.chargingShot and token == SHOT.token and player.Character == character
    end
    if not directShot then
      if SHOT.flickBackDirection then W.setMove(character, SHOT.flickBackDirection) end
      task.wait(0.08)
      if not valid() then return end
      K.hold("flick", nil, C.ACTIONS.flick, Enum.KeyCode.Q)
      task.wait(0.117)
      K.release("flick")
      task.wait(0.83)
      if not valid() then return end
      SHOT.phase = "jump"
      AI.contestJump(humanoid, true, 0.176)
      task.wait(0.05)
      if not valid() then return end
    end
    local camera = workspace.CurrentCamera
    if camera and SHOT.aimTarget then
      local eye = camera.CFrame.Position
      if (SHOT.aimTarget - eye).Magnitude > 0.1 then camera.CFrame = CFrame.lookAt(eye, SHOT.aimTarget) end
    end
    if useLob and type(env.GoalSnipe) == "table" then
      SHOT.lobRestore = { instance = env.GoalSnipe, value = env.GoalSnipe.powerOn }
      env.GoalSnipe.powerOn = false
    end
    if useCurve then
      if type(env.GoalSnipe) == "table" then
        SHOT.snapRestore = { instance = env.GoalSnipe, value = env.GoalSnipe.snapOn }
        env.GoalSnipe.snapOn = false
      end
      local cam2 = workspace.CurrentCamera
      local goalCenter = W.opposingGoal(character)
      if cam2 and goalCenter and SHOT.aimTarget then
        local targetScreen = cam2:WorldToViewportPoint(SHOT.aimTarget)
        local centerScreen = cam2:WorldToViewportPoint(goalCenter)
        SHOT.curveDir = targetScreen.X >= centerScreen.X and 1 or -1
      end
      if not K.hold("curve", nil, C.ACTIONS.curve, Enum.KeyCode.L) then
        SHOT.finish()
        UI.status("Auto: curve key unavailable")
        SHOT.nextShot = os.clock() + 1
        return
      end
      task.wait(0.05)
      if not valid() then return end
    end
    SHOT.ignoreAutoOUntil = os.clock() + 0.25
    local shotActions = useLob and C.ACTIONS.lob or C.ACTIONS.shot
    local fallbackKey = useLob and Enum.KeyCode.F or Enum.KeyCode.O
    if not K.hold("shot", M.getShoot(), shotActions, fallbackKey) then
      SHOT.finish()
      SHOT.nextShot = os.clock() + 1
      return
    end
    SHOT.phase = "charge"
    SHOT.started = os.clock()
    if useCurve then SHOT.curveSweepUntil = SHOT.started + 0.3 end
    local holdTime = plan.hold or SHOT.holdForDistance(W.flat(SHOT.aimTarget - root.Position).Magnitude, plan.mode)
    local snapLead = (useLob or useCurve) and 0.1 or 0.42
    SHOT.spinTime = math.max(0.05, holdTime - snapLead)
    task.wait(SHOT.spinTime)
    if not valid() then return end
    SHOT.phase = "snap"
    task.wait(snapLead)
    if not valid() then return end
    K.release("shot")
    local finishedTarget = SHOT.aimTarget
    SHOT.lastShot = { point = plan.point, time = os.clock(), mode = plan.mode, cornerIndex = plan.cornerIndex or 0 }
    task.delay(0.6, function()
      if env.FrostShotTarget == finishedTarget then env.FrostShotTarget = nil end
    end)
    SHOT.nextShot = os.clock() + TUNE.ShotCooldown
    SHOT.finish()
  end)
  return true
end

SHOT.finish = function()
  if SHOT.snapRestore then
    if env.GoalSnipe == SHOT.snapRestore.instance then env.GoalSnipe.snapOn = SHOT.snapRestore.value end
    SHOT.snapRestore = nil
  end
  if SHOT.lobRestore then
    if env.GoalSnipe == SHOT.lobRestore.instance then env.GoalSnipe.powerOn = SHOT.lobRestore.value end
    SHOT.lobRestore = nil
  end
  K.release("flick")
  K.release("shot")
  K.release("curve")
  SHOT.chargingShot = false
  SHOT.phase = "idle"
  SHOT.isLob = false
  SHOT.isCurve = false
  SHOT.runDirection = nil
  SHOT.flickBackDirection = nil
  local cam = workspace.CurrentCamera
  if cam and SHOT.cameraFov then cam.FieldOfView = SHOT.cameraFov end
  SHOT.cameraFov = nil
end

SHOT.cameraBind = function()
  if not S.alive or not S.playing or not SHOT.chargingShot then return end
  if SHOT.phase ~= "charge" and SHOT.phase ~= "snap" then return end
  if SHOT.phase == "charge" and SHOT.isCurve and K.held.curve and os.clock() < SHOT.curveSweepUntil then
    local moved = false
    if type(mousemoverel) == "function" then moved = pcall(mousemoverel, SHOT.curveDir * 4, 0) end
    if not moved and K.vim then
      pcall(function()
        local pos = UIS:GetMouseLocation()
        K.vim:SendMouseMoveEvent(pos.X + SHOT.curveDir * 4, pos.Y, game)
      end)
    end
  end
  local camera = workspace.CurrentCamera
  local character = player.Character
  local target = character and W.opposingGoal(character)
  if not camera or not target then return end
  local eye = camera.CFrame.Position
  if (target - eye).Magnitude < 0.1 then return end
  local aim = CFrame.lookAt(eye, target)
  if SHOT.phase == "charge" then
    if not SHOT.isCurve then
      local t = math.clamp((os.clock() - SHOT.started) / math.max(SHOT.spinTime, 0.05), 0, 1)
      camera.CFrame = aim * CFrame.Angles(0, t * math.pi * 2, 0)
    end
  else
    camera.CFrame = aim
  end
end

-- ============================================================
--  DECISIONS
-- ============================================================

AI.setState = function(name, reason)
  S.reason = reason or name
  if name == S.state then return end
  local now = os.clock()
  if now < S.lockUntil and name ~= "SHOOT" and name ~= "DEADBALL" and name ~= "KEEPER" and name ~= "CARRY" then return end
  S.state = name
  S.stateSince = now
  S.lockUntil = now + (C.STATE_HOLD[name] or 0.2)
end

AI.contestJump = function(humanoid, deliberate, holdTime)
  if cfg.dryRun then return end
  if K.held.jump then return end
  if K.hold("jump", nil, C.ACTIONS.jump, Enum.KeyCode.Space) then
    local rec = K.held.jump
    task.delay(holdTime or 0.08, function()
      if K.held.jump == rec then K.release("jump") end
    end)
  elseif humanoid then
    pcall(function() humanoid.Jump = true end)
  end
end

AI.opponentDodging = function(other)
  local character = other and other.Character
  if not character then return false end
  local hum = character:FindFirstChildOfClass("Humanoid")
  local animator = hum and hum:FindFirstChildOfClass("Animator")
  if animator then
    local ok, tracks = pcall(animator.GetPlayingAnimationTracks, animator)
    if ok and type(tracks) == "table" then
      for _, track in ipairs(tracks) do
        local anim = track.Animation
        local name = ((anim and anim.Name) or track.Name or ""):lower()
        local movementLoop = name:find("idle", 1, true) or name:find("walk", 1, true) or name:find("run", 1, true) or track.Looped
        if not movementLoop and (name:find("dodge", 1, true) or name:find("dribble", 1, true) or name:find("juke", 1, true) or name:find("flick", 1, true)) then
          return true
        end
      end
    end
  end
  return false
end

AI.tryTackle = function(targetPlayer)
  if K.held.shot or SHOT.chargingShot then return false end
  if targetPlayer and AI.opponentDodging(targetPlayer) then return false end
  local dodge = M.cache.dodge
  if dodge and type(dodge.IsDribbling) == "function" then
    local ok, active = pcall(dodge.IsDribbling)
    if ok and active then return true end
  end
  if os.clock() - K.lastDodge < 0.65 or os.clock() - SHOT.lastTackle < 1.2 then return true end
  if cfg.dryRun then SHOT.lastTackle = os.clock(); return true end
  if not cfg.tackle then return false end
  if not K.hold("tackle", nil, C.ACTIONS.slide, Enum.KeyCode.E) then return false end
  SHOT.lastTackle = os.clock()
  local rec = K.held.tackle
  task.delay(0.12, function()
    if K.held.tackle == rec then K.release("tackle") end
  end)
  return true
end

AI.tryDefensiveKick = function()
  local now = os.clock()
  if SHOT.chargingShot or K.held.shot then return false end
  if now - W.lastDefensiveKick < 1.4 or now - K.lastDodge < 0.65 then return false end
  local dodge = M.cache.dodge
  if dodge and type(dodge.IsDribbling) == "function" then
    local ok, active = pcall(dodge.IsDribbling)
    if ok and active then return false end
  end
  if cfg.dryRun then W.lastDefensiveKick = now; return true end
  if not K.hold("shot", M.getShoot(), C.ACTIONS.shot, Enum.KeyCode.O) then return false end
  W.lastDefensiveKick = now
  local rec = K.held.shot
  task.delay(0.8, function()
    if K.held.shot == rec and not SHOT.chargingShot then K.release("shot") end
  end)
  return true
end

AI.passTarget = function(root, goal, snap)
  local toGoal = W.flat(goal - root.Position)
  if toGoal.Magnitude < 0.1 then return nil end
  local nearest = math.huge
  for _, enemy in ipairs(snap.opponents) do nearest = math.min(nearest, enemy.dist) end
  local best, bestScore = nil, nil
  for _, mate in ipairs(snap.teammates) do
    if not mate.keeper then
      local lead = mate.flatVel * TUNE.Pass.lead
      if lead.Magnitude > TUNE.Pass.leadCap then lead = lead.Unit * TUNE.Pass.leadCap end
      local predicted = mate.pos + lead
      local lane = W.flat(predicted - root.Position)
      local distance = lane.Magnitude
      if distance >= TUNE.Pass.minDist and distance <= TUNE.Pass.maxDist then
        local progress = toGoal.Magnitude - W.flat(goal - predicted).Magnitude
        local clearance = math.huge
        local receiverGap = math.huge
        for _, enemy in ipairs(snap.opponents) do
          receiverGap = math.min(receiverGap, W.flat(enemy.pos - predicted).Magnitude)
          clearance = math.min(clearance, W.laneClearance(root.Position, predicted, enemy.pos))
        end
        if clearance >= TUNE.Pass.lane and receiverGap >= 6 and progress > 2 and (nearest < 20 or progress >= 18) then
          local score = progress + math.min(clearance, 25) * 0.4 + math.min(receiverGap, 25) * 0.5 - distance * 0.08
          if not bestScore or score > bestScore then best, bestScore = predicted, score end
        end
      end
    end
  end
  return best
end

AI.tryPass = function(character, root, target)
  local now = os.clock()
  if UI.ego or now < SHOT.nextPass or SHOT.chargingShot or K.held.shot or now - K.lastDodge < 0.6 then return false end
  local camera = workspace.CurrentCamera
  if not camera then return false end
  local previous = camera.CFrame
  camera.CFrame = CFrame.lookAt(camera.CFrame.Position, target)
  local key = K.resolve(C.ACTIONS.pass, Enum.KeyCode.N)
  if not K.tap("pass", key, 0.18) then
    camera.CFrame = previous
    return false
  end
  SHOT.nextPass = now + TUNE.Pass.cooldown
  task.delay(0.2, function()
    if workspace.CurrentCamera == camera and not SHOT.chargingShot then camera.CFrame = previous end
  end)
  return true
end

AI.teamRequest = function(ctx)
  local now = os.clock()
  if now < S.nextCall then return end
  local holder = ctx.holder
  if not holder or W.isKeeper(holder) then return end
  local carrier = holder.Character and holder.Character:FindFirstChild("HumanoidRootPart")
  if not carrier then return end
  local range = W.flat(carrier.Position - ctx.root.Position).Magnitude
  if range < 12 or range > 55 then return end
  for _, enemy in ipairs(ctx.snap.opponents) do
    if enemy.dist < 12 then return end
  end
  if K.tap("request", Enum.KeyCode.R, 0.08) then
    S.nextCall = now + 6
  end
end

AI.fireDribbleAction = function()
  local dodge = M.cache.dodge
  if not dodge then return false end
  local input = K.makeInput("Dribble")
  if input and type(dodge.HandleInputBegan) == "function" then
    local ok = pcall(dodge.HandleInputBegan, input, false)
    if ok then
      task.delay(TUNE.Dribble.hold, function()
        if type(dodge.HandleInputEnded) == "function" then pcall(dodge.HandleInputEnded, input, false) end
      end)
      return true
    end
  end
  if K.hold("dribble", dodge, C.ACTIONS.flick, Enum.KeyCode.Q) then
    local rec = K.held.dribble
    task.delay(TUNE.Dribble.hold, function()
      if K.held.dribble == rec then K.release("dribble") end
    end)
    return true
  end
  return false
end

AI.autoDribble = function(ctx, nearest)
  if not cfg.flick then return end
  local now = os.clock()
  if now - SHOT.nextDribble < TUNE.Dribble.cooldown then return end
  if nearest > TUNE.Dribble.range then return end
  if SHOT.chargingShot or K.held.shot then return end
  local dodge = M.cache.dodge
  if dodge and type(dodge.IsDribbling) == "function" then
    local ok, active = pcall(dodge.IsDribbling)
    if ok and active then return end
  end
  local myVel = ctx.root.AssemblyLinearVelocity
  local threatened = false
  for _, item in ipairs(ctx.snap.opponents) do
    if not item.keeper then
      local offset = W.flat(item.pos - ctx.root.Position)
      local d = offset.Magnitude
      if d <= TUNE.Dribble.touchRange then
        threatened = true
        break
      end
      if d <= TUNE.Dribble.range and d > 0.1 then
        local approachSpeed = W.flat(myVel - item.flatVel):Dot(offset) / d
        if approachSpeed >= TUNE.Dribble.closing then
          threatened = true
          break
        end
      end
    end
  end
  if not threatened then return end
  local dir = SHOT.chooseFlickDirection(ctx.character, ctx.root, ctx.goal, ctx.snap, W.ownKeeperRoot(ctx.character), W.ownGoalPoint(ctx.character))
  if dir then W.setMove(ctx.character, dir) end
  if cfg.dryRun then
    SHOT.nextDribble = now
    DBG.note = "Dribble (dry)"
    return
  end
  if AI.fireDribbleAction() then
    SHOT.nextDribble = now
    K.lastDodge = now
    DBG.note = "Dribble"
  end
end

AI.itemsTick = function(ctx)
  if not cfg.items then return end
  local now = os.clock()
  if now < (S.nextItem or 0) then return end
  local controls = M.cache.controls
  if not controls or type(controls.IsAvailable) ~= "function" then return end
  for _, name in ipairs(C.ITEM_ACTIONS) do
    local ok, available = pcall(controls.IsAvailable, name)
    if ok and available then
      local key = K.resolve({ name }, nil)
      if key and K.tap("item", key, 0.08) then
        S.nextItem = now + TUNE.ItemCooldown
        DBG.note = "item " .. name
      end
      break
    end
  end
end

AI.autoJump = function(ctx, carrying)
  if not cfg.jump or carrying or SHOT.chargingShot or K.held.shot then return end
  local now = os.clock()
  if now - S.lastAutoJump < TUNE.Jump.cooldown then return end
  local hum = ctx.humanoid
  if hum.FloorMaterial == Enum.Material.Air then return end
  local ball = ctx.ball
  if not ball then return end
  local bv = ctx.ballVel or Vector3.zero
  local t = TUNE.Jump.lead
  local g = TUNE.Gravity
  local py = ball.Y + bv.Y * t - 0.5 * g * t * t
  local horiz = W.flat(ball + Vector3.new(bv.X * t, 0, bv.Z * t) - ctx.root.Position).Magnitude
  local relY = py - ctx.root.Position.Y
  if horiz <= TUNE.Jump.radius and relY >= TUNE.Jump.heightMin - 2 and relY <= TUNE.Jump.heightMax + 3 then
    if cfg.dryRun then
      S.lastAutoJump = now
      DBG.note = "Jump (dry)"
      return
    end
    S.lastAutoJump = now
    AI.contestJump(hum, true, TUNE.Jump.hold)
  end
end

AI.antiStuck = function(ctx)
  local now = ctx.now
  local st = S.stuck
  local root = ctx.root
  if S.state == "DEADBALL" or S.state == "WAIT" or S.state == "IDLE" then
    st.t, st.x, st.z = now, root.Position.X, root.Position.Z
    return
  end
  if now - st.t < TUNE.Stuck.window then return end
  local moved = W.flat(root.Position - Vector3.new(st.x, root.Position.Y, st.z)).Magnitude
  local wantMove = K.ownedMove ~= nil
  st.t, st.x, st.z = now, root.Position.X, root.Position.Z
  if wantMove and moved < TUNE.Stuck.minMove and now >= st.nextNudge then
    st.nextNudge = now + TUNE.Stuck.cooldown
    local move = K.ownedMove
    if move then
      W.setMove(ctx.character, Vector3.new(-move.Z, 0, move.X))
    end
    AI.contestJump(ctx.humanoid, true, 0.12)
    DBG.note = "anti-stuck"
  end
end

AI.keeperDive = function(ctx)
  local now = ctx.now
  if now < S.nextSave then return false end
  local own = ctx.ownGoal
  if not own then return false end
  local root = ctx.root
  local axis = W.flat(ctx.goal - own)
  if axis.Magnitude < 1 then return false end
  axis = axis.Unit
  local lateral = Vector3.new(-axis.Z, 0, axis.X)
  local ballPos = ctx.ball
  local ballVel = ctx.ballVel
  if not ballPos or not ballVel then return false end
  local velocity = W.flat(ballVel)
  local approach = ballVel:Dot(axis)
  if approach >= -5 or velocity.Magnitude < 8 then return false end
  local gap = W.flat(ballPos - root.Position).Magnitude
  if gap > TUNE.GK.saveRange then return false end
  local myDepth = (root.Position - ballPos):Dot(axis)
  local etaMe = myDepth / approach
  if not (etaMe > -0.05 and etaMe <= TUNE.GK.saveEta) then return false end
  if etaMe < 0.02 then etaMe = 0.02 end
  local pred = ballPos + ballVel * etaMe
  local etaLine = (own - ballPos):Dot(axis) / approach
  local linePred = ballPos + ballVel * math.max(etaLine, etaMe)
  local lineLat = W.flat(linePred - own):Dot(lateral)
  if math.abs(lineLat) > TUNE.GK.goalHalf + 7 then return false end
  local myLat = W.flat(root.Position - own):Dot(lateral)
  local deltaLat = lineLat - myLat
  local horiz = W.flat(pred - root.Position)
  local high = pred.Y - root.Position.Y
  if high > TUNE.GK.saveHeight then return false end
  local sideSign = 1
  if math.abs(deltaLat) > 0.4 then
    sideSign = deltaLat >= 0 and 1 or -1
  elseif horiz.Magnitude > 0.1 then
    sideSign = horiz:Dot(lateral) >= 0 and 1 or -1
  end
  local dir = (lateral * sideSign + axis * 0.12)
  if dir.Magnitude < 0.01 then dir = lateral * sideSign end
  dir = dir.Unit
  S.diveDir = dir
  if high > 4.2 and horiz.Magnitude < 3.2 then
    if ctx.humanoid and ctx.humanoid.FloorMaterial ~= Enum.Material.Air and now - (S.lastAutoJump or -10) > 0.4 then
      S.lastAutoJump = now
      if not cfg.dryRun then AI.contestJump(ctx.humanoid, true, 0.18) end
      S.nextSave = now + 0.25
      DBG.note = "GK jump save eta " .. string.format("%.2f", etaMe)
      return true
    end
    return false
  end
  if horiz.Magnitude < TUNE.GK.bodyReach and high < 4.2 then
    local stepDir = W.flat(pred - root.Position)
    if stepDir.Magnitude > 0.2 then W.setMove(ctx.character, stepDir.Unit) else W.setMove(ctx.character, dir) end
    return false
  end
  if cfg.dryRun then
    S.nextSave = now + TUNE.Dive.cooldown
    S.diveUntil = now + 0.45
    DBG.note = "GK save dive (dry) eta " .. string.format("%.2f", etaMe)
    return true
  end
  W.setMove(ctx.character, dir)
  S.nextSave = now + TUNE.Dive.cooldown
  if AI.tryChainDive(ctx.character, now, dir) then
    S.diveUntil = now + 0.45
    DBG.note = "GK save dive eta " .. string.format("%.2f", etaMe) .. " lat " .. string.format("%.1f", deltaLat)
    return true
  end
  K.release("tackle")
  local key = K.resolve(C.ACTIONS.slide, Enum.KeyCode.E)
  if K.tap("dive", key, 0.08) then
    S.nextSave = now + TUNE.Dive.cooldown
    S.diveUntil = now + 0.45
    DBG.note = "GK save (key) eta " .. string.format("%.2f", etaMe)
    return true
  end
  return false
end

AI.keeper = function(ctx)
  AI.setState("KEEPER", "KEEPER")
  local character, root = ctx.character, ctx.root
  local now = ctx.now
  if now < S.diveUntil then
    UI.status("Auto: GK DIVE")
    return
  end
  if AI.keeperDive(ctx) then
    UI.status("Auto: GK DIVE")
    return
  end
  if cfg.gkRush then
    local nearestItem, nearestDist = nil, math.huge
    for _, item in ipairs(ctx.snap.opponents) do
      if not item.keeper then
        local d = W.flat(item.pos - root.Position).Magnitude
        if d < nearestDist then nearestItem, nearestDist = item, d end
      end
    end
    if nearestItem and nearestDist <= TUNE.GK.pounceRange and now >= (S.nextKeeperJump or 0) then
      local towards = W.flat(nearestItem.pos - root.Position)
      if towards.Magnitude > 0.1 then W.setMove(character, towards.Unit) end
      local hum = ctx.humanoid
      if hum and hum.FloorMaterial ~= Enum.Material.Air then
        S.nextKeeperJump = now + TUNE.GK.pounceCooldown
        if cfg.dryRun then
          DBG.note = "GK pounce (dry)"
        else
          AI.contestJump(hum, true, TUNE.GK.pounceHold)
          DBG.note = "GK pounce jump"
        end
        UI.status("Auto: GK POUNCE")
        return
      end
    end
  end
  local target, mode = W.keeperTarget(character, root, ctx.ball, ctx.owner, ctx.ballVel, ctx.ownGoal, ctx.snap, ctx.goal)
  if target then
    local delta = W.flat(target - root.Position)
    if delta.Magnitude > 1.2 then
      W.setMove(character, delta.Unit)
      if mode == "KEEPER: RUSH" and delta.Magnitude >= 6 and AI.diveChainOk(now) then
        if AI.tryChainDive(character, now, delta.Unit) then
          UI.status("Auto: GK DIVE")
          return
        end
      end
    else
      W.stopMove()
    end
  else
    W.stopMove()
  end
  UI.status("Auto: " .. (mode or "KEEPER"))
  DBG.mode = mode or "KEEPER"
end

AI.markTarget = function(ctx)
  local ownPos = ctx.ownGoal
  local bestOpp, bestScore = nil, -math.huge
  for _, item in ipairs(ctx.snap.opponents) do
    if not item.keeper then
      local danger = ownPos and W.flat(item.pos - ownPos).Magnitude or item.dist
      local score = -danger
      local covered = false
      for _, mate in ipairs(ctx.snap.teammates) do
        local d = W.flat(mate.pos - item.pos).Magnitude
        if d < TUNE.MarkCoverDistance and d < W.flat(ctx.root.Position - item.pos).Magnitude then covered = true; break end
      end
      if not covered then score += 15 end
      if score > bestScore then bestOpp, bestScore = item, score end
    end
  end
  if not bestOpp then return nil end
  local target = bestOpp.pos
  if ownPos then
    local away = W.flat(bestOpp.pos - ownPos)
    if away.Magnitude > 10 then
      local mark = ownPos + away.Unit * math.min(away.Magnitude - 6, 20)
      target = Vector3.new(mark.X, ctx.root.Position.Y, mark.Z)
    end
  end
  return target, "MARK PLAYER"
end

AI.defend = function(ctx)
  local now = ctx.now
  AI.setState("DEFEND", "DEFEND")
  local holder = ctx.holder
  local holderItem = ctx.snap.byPlayer[holder]
  local holderRoot = holderItem and holderItem.root
  local mode = "DEFEND"

  if cfg.tackle and holderRoot then
    local toward = W.flat(ctx.ball - ctx.root.Position)
    local facing = AI.myFacing(ctx.root)
    local relative = W.flat(holderRoot.AssemblyLinearVelocity - ctx.root.AssemblyLinearVelocity)
    local predicted = toward + relative * 0.25
    local holderHum = holder.Character and holder.Character:FindFirstChildOfClass("Humanoid")
    local state = holderHum and holderHum:GetState()
    local down = state == Enum.HumanoidStateType.Ragdoll or state == Enum.HumanoidStateType.FallingDown
    if down then S.recovering[holder] = now end
    local justRecovered = S.recovering[holder] and not down and (now - S.recovering[holder] < 0.6)
    local closeAndFacing = toward.Magnitude <= TUNE.TackleRange and predicted.Magnitude <= TUNE.TackleRange + 0.5
      and toward.Magnitude > 0.01 and predicted.Magnitude > 0.01 and facing.Magnitude > 0.01 and facing.Unit:Dot(predicted.Unit) > 0.75
    local slideAge = now - SHOT.lastTackle
    local slideCooling = slideAge < 1.2
    if closeAndFacing and not down and ((slideCooling and slideAge >= 0.22) or justRecovered) then
      if not K.held.shot and AI.tryDefensiveKick() then mode = "DEFEND: KICK" end
    elseif not slideCooling then
      if not AI.tryTackle(holder) then mode = "DEFEND: NO TACKLE" end
    end
  end

  local myBallDist = W.flat(ctx.ball - ctx.root.Position).Magnitude
  local target = ctx.ball
  local closestTeammate = nil
  for _, mate in ipairs(ctx.snap.teammates) do
    local d = W.flat(mate.pos - ctx.ball).Magnitude
    if d < myBallDist - 2 and (not closestTeammate or d < W.flat(closestTeammate.pos - ctx.ball).Magnitude) then closestTeammate = mate end
  end
  if holderItem and holderItem.keeper then
    local markTarget, markMode = AI.markTarget(ctx)
    if markTarget then target, mode = markTarget, markMode end
  elseif closestTeammate and myBallDist > 12 then
    local markTarget, markMode = AI.markTarget(ctx)
    if markTarget then target, mode = markTarget, markMode end
  end

  local chargeEntry = S.attacks[holder]
  if chargeEntry and chargeEntry.kind == "kick" and os.clock() - chargeEntry.seen < 0.8 and ctx.ownGoal and mode == "DEFEND" then
    local toGoal = W.flat(ctx.ownGoal - ctx.ball)
    if toGoal.Magnitude > 1 then
      local blockPoint = ctx.ball + toGoal.Unit * math.min(toGoal.Magnitude * 0.5, 8)
      if W.flat(blockPoint - ctx.root.Position).Magnitude < 12 then
        target, mode = blockPoint, "BLOCK LANE"
      end
    end
  end

  local bv = ctx.ballVel and W.flat(ctx.ballVel) or nil
  if bv and bv.Magnitude > 8 and mode == "DEFEND" then
    local lead = math.clamp(myBallDist / math.max(bv.Magnitude, 12), 0, 0.85)
    target = ctx.ball + Vector3.new(bv.X * lead, 0, bv.Z * lead)
    mode = "DEFEND: PREDICT"
  end

  local delta = W.flat(target - ctx.root.Position)
  if delta.Magnitude <= 1.5 then
    W.stopMove()
  else
    W.setMove(ctx.character, delta.Unit)
  end
  UI.status("Auto: " .. mode)
  DBG.mode = mode
  return mode
end

AI.chase = function(ctx)
  local now = ctx.now
  AI.setState("CHASE", "CHASE")
  local root = ctx.root
  local ball = ctx.ball
  local target = ball
  local mode = "CHASE"
  local myBallDist = W.flat(ball - root.Position).Magnitude
  local closer = nil
  for _, mate in ipairs(ctx.snap.teammates) do
    local offset = W.flat(ball - mate.flat)
    local d = offset.Magnitude
    local toward = offset.Magnitude > 0.1 and mate.flatVel:Dot(offset.Unit) or 0
    if d < myBallDist - TUNE.TeammateYieldMargin and (toward > 1 or d < myBallDist - 8) then closer = mate; break end
  end
  if closer then
    local attackDir = W.flat(ctx.goal - ball).Magnitude > 0.1 and W.flat(ctx.goal - ball).Unit or ctx.forward
    local lateral = Vector3.new(-attackDir.Z, 0, attackDir.X)
    local side = lateral:Dot(W.flat(root.Position - ball)) >= 0 and lateral or -lateral
    target = ball + attackDir * 10 + side * 12
    mode = "CHASE: YIELD"
  end
  if myBallDist < 14 then
    local nearestOpponent, nearestDistance = nil, math.huge
    for _, item in ipairs(ctx.snap.opponents) do
      local distance = W.flat(item.pos - ball).Magnitude
      if distance < nearestDistance then nearestOpponent, nearestDistance = item, distance end
    end
    if nearestOpponent and nearestDistance < 12 then
      local rivalRoot = nearestOpponent.root
      local rivalOffset = W.flat(rivalRoot.Position - root.Position)
      local face = AI.myFacing(root)
      local relative = W.flat(rivalRoot.AssemblyLinearVelocity - root.AssemblyLinearVelocity)
      local predicted = rivalOffset + relative * 0.25
      if rivalOffset.Magnitude < 8 and predicted.Magnitude < 7 and predicted.Magnitude > 0.1 and myBallDist <= nearestDistance + 5
        and face.Magnitude > 0.1 and face.Unit:Dot(predicted.Unit) > 0.65 and not AI.opponentDodging(nearestOpponent.player)
        and now - SHOT.lastTackle >= 1.2 then
        if AI.tryTackle(nearestOpponent.player) then mode = "CONTEST: SLIDE" end
      elseif cfg.jump and now - S.lastContestJump > 1 and myBallDist < 5 then
        AI.contestJump(ctx.humanoid, false, 0.1)
        S.lastContestJump = now
        mode = "CONTEST: JUMP"
      end
    end
  end
  local bv = ctx.ballVel and W.flat(ctx.ballVel) or nil
  if bv and bv.Magnitude > 5 and not closer then
    local lead = math.clamp(myBallDist / math.max(bv.Magnitude, 12), 0, 0.85)
    target = ball + Vector3.new(bv.X * lead, 0, bv.Z * lead)
    if mode == "CHASE" then mode = "CHASE: LEAD" end
  end
  if (mode == "CHASE" or mode == "CHASE: LEAD") and AI.diveChainOk(now) then
    local ballDelta = W.flat(ball - root.Position)
    local ballDist = ballDelta.Magnitude
    local relY = ball.Y - root.Position.Y
    if ballDist >= TUNE.Dive.minDist and ballDist <= TUNE.Dive.maxDist and relY >= -2.5 and relY <= TUNE.Dive.maxY then
      local moveDir = W.flat(target - root.Position)
      if moveDir.Magnitude > 0.1 and moveDir.Unit:Dot(ballDelta.Unit) > 0.5 then
        W.setMove(ctx.character, moveDir.Unit)
        if AI.tryChainDive(ctx.character, now, moveDir.Unit) then mode = "CHASE: DIVE" end
      end
    end
  end
  if cfg.follow and now - SHOT.lastShot.time < TUNE.Follow.time and SHOT.lastShot.point and mode == "CHASE" then
    mode = "FOLLOW"
  end
  local delta = W.flat(target - root.Position)
  local stopDist = (mode == "CHASE: YIELD") and 2 or ((mode == "CONTEST: SLIDE" or mode == "CONTEST: JUMP") and 0.8 or (mode == "CHASE" and 0.6 or 3))
  if delta.Magnitude <= stopDist then
    W.stopMove()
  else
    W.setMove(ctx.character, delta.Unit)
  end
  UI.status("Auto: " .. mode)
  DBG.mode = mode
  return mode
end

AI.offball = function(ctx)
  AI.setState("OPEN", "OPEN")
  local toGoal = W.flat(ctx.goal - ctx.ball)
  local attackDir = toGoal.Magnitude > 0.01 and toGoal.Unit or ctx.forward
  local lateral = Vector3.new(-attackDir.Z, 0, attackDir.X)
  local ahead = math.clamp((TUNE.Runs.aheadMin + TUNE.Runs.aheadMax) * 0.5, TUNE.Runs.aheadMin, TUNE.Runs.aheadMax)
  local left = ctx.ball + attackDir * ahead + lateral * 12
  local right = ctx.ball + attackDir * ahead - lateral * 12
  local leftScore, rightScore = math.huge, math.huge
  for _, item in ipairs(ctx.snap.opponents) do
    leftScore = math.min(leftScore, W.flat(item.pos - left).Magnitude)
    rightScore = math.min(rightScore, W.flat(item.pos - right).Magnitude)
  end
  local target = leftScore >= rightScore and left or right
  local delta = W.flat(target - ctx.root.Position)
  if delta.Magnitude > 2.5 then W.setMove(ctx.character, delta.Unit) else W.stopMove() end
  local openNow = ctx.now or os.clock()
  if delta.Magnitude >= 8 and delta.Magnitude <= TUNE.Dive.maxDist and AI.diveChainOk(openNow) then
    if AI.tryChainDive(ctx.character, openNow, delta.Unit) then DBG.note = "run dive" end
  end
  AI.teamRequest(ctx)
  UI.status("Auto: OPEN")
  DBG.mode = "OPEN"
end

AI.steer = function(ctx, desired)
  local now = os.clock()
  local root, snap, character = ctx.root, ctx.snap, ctx.character
  local nearest = math.huge
  for _, item in ipairs(snap.opponents) do
    local offset = W.flat(item.pos - root.Position)
    if offset.Magnitude > 0.01 and desired:Dot(offset.Unit) > 0.1 then
      nearest = math.min(nearest, offset.Magnitude)
    end
  end
  local dodgeCooling = false
  local controls = M.cache.controls
  if controls and type(controls.GetCooldownRemaining) == "function" then
    local ok, remaining = pcall(controls.GetCooldownRemaining, "Dribble")
    dodgeCooling = ok and type(remaining) == "number" and remaining > 0.05
  elseif controls and type(controls.IsOnCooldown) == "function" then
    local ok, cooling = pcall(controls.IsOnCooldown, "Dribble")
    dodgeCooling = ok and cooling == true
  end
  local passive = dodgeCooling and nearest < 15
  local inCarry = ctx.carrying
  if inCarry and nearest < 19 and not passive and now >= S.nextFeint then
    S.feintStart = now
    S.nextFeint = now + 2.2 + math.random() * 0.8
    S.feintSide = math.random(0, 1) == 0 and -1 or 1
  end
  local feint = 0
  if inCarry and not passive and nearest < 20 and S.feintStart > 0 then
    local age = now - S.feintStart
    if age < 0.18 then feint = S.feintSide * 0.8 elseif age < 0.60 then feint = -S.feintSide * 1.1 end
  end
  local okP, wallParams = pcall(function()
    local p = RaycastParams.new()
    p.FilterType = Enum.RaycastFilterType.Exclude
    return p
  end)
  if okP then
    local ignored = { character }
    for _, item in ipairs(snap.players) do table.insert(ignored, item.character) end
    wallParams.FilterDescendantsInstances = ignored
  end
  local wallNearby = false
  if okP then
    for _, turn in ipairs({ 0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4, math.pi }) do
      local direction = CFrame.Angles(0, turn, 0):VectorToWorldSpace(desired)
      local hit = W.raycast(root.Position, direction * 6, wallParams)
      if hit and hit.Instance and hit.Instance:IsA("BasePart") and hit.Instance.CanCollide and math.abs(hit.Normal.Y) < 0.5 then
        wallNearby = true
        break
      end
    end
  end
  local weave = 0
  if inCarry and not passive and ctx.goalVector and ctx.goalVector.Magnitude > 18 then
    weave = math.sin(now * 3.2) >= 0 and 0.22 or -0.22
  end
  local ownGk = W.ownKeeperRoot(character)
  local bestDirection, bestScore = desired, -math.huge
  for _, angle in ipairs({ 0, 0.22, -0.22, 0.45, -0.45, 0.65, -0.65, 1.05, -1.05, 1.45, -1.45, 2.1, -2.1, math.pi }) do
    local candidate = CFrame.Angles(0, angle, 0):VectorToWorldSpace(desired)
    local sample = root.Position + candidate * 8
    local score = candidate:Dot(desired) * (passive and 1.5 or 5)
    if wallNearby and okP then
      local wallHit = W.raycast(root.Position, candidate * 8, wallParams)
      if wallHit and wallHit.Instance and wallHit.Instance:IsA("BasePart") and wallHit.Instance.CanCollide and math.abs(wallHit.Normal.Y) < 0.5 then
        score -= 35 * (1 - math.clamp(wallHit.Distance / 8, 0, 1))
      end
    end
    if inCarry then
      score += feint * angle * 4
      if weave ~= 0 then score -= math.abs(angle - weave) * 1.1 end
    end
    for _, item in ipairs(snap.opponents) do
      local projected = item.pos + item.flatVel * 0.3
      local gap = W.flat(sample - projected).Magnitude
      local currentGap = W.flat(root.Position - item.pos).Magnitude
      if gap < 14 then
        local weight = passive and 2.5 or 1.6
        if currentGap < 7 then weight += 0.8 end
        score -= (14 - gap) * weight
      end
    end
    if ownGk then
      local laneClear = W.laneClearance(root.Position, root.Position + candidate * 10, ownGk.Position)
      if laneClear < TUNE.OwnKeeperLaneRadius then score -= (TUNE.OwnKeeperLaneRadius - laneClear) * 12 end
    end
    if score > bestScore then bestScore, bestDirection = score, candidate end
  end
  W.setMove(character, bestDirection)
end

AI.carry = function(ctx)
  local now = ctx.now
  local root, character = ctx.root, ctx.character
  AI.setState("CARRY", "CARRY")
  local nearest = math.huge
  local flickThreat = false
  local myVel = root.AssemblyLinearVelocity
  for _, item in ipairs(ctx.snap.opponents) do
    local offset = W.flat(item.pos - root.Position)
    local distance = offset.Magnitude
    if distance < nearest then nearest = distance end
    local rel = W.flat(item.flatVel - myVel)
    local predicted = (offset + rel * TUNE.FlickThreatLead).Magnitude
    local safetyRange = item.keeper and TUNE.FlickKeeperSafety or TUNE.FlickSafetyRange
    if distance < safetyRange or predicted < safetyRange * 0.85 then flickThreat = true end
  end
  local heldFor = S.possessionSince > 0 and (now - S.possessionSince) or 0
  local pressured = nearest < TUNE.PressuredRange

  local gkItem = nil
  for _, item in ipairs(ctx.snap.opponents) do
    if item.keeper and (not gkItem or item.dist < gkItem.dist) then gkItem = item end
  end
  local keeperClose = gkItem ~= nil and gkItem.dist < TUNE.KeeperCloseRange
  local keeperDiving = gkItem ~= nil and gkItem.diving == true
  local ownGk = W.ownKeeperRoot(character)

  if SHOT.calibration.active and not SHOT.calibration.measuring and now >= SHOT.calibration.nextAt then
    local cal = SHOT.calibration
    local hold = cal.holds[cal.index]
    local calPlan = { point = ctx.goal, mode = "straight", hold = hold, cornerIndex = 0, clearance = 99, probability = 1 }
    if SHOT.try(calPlan, true, nil) then
      cal.startPos = ctx.ball
      cal.measuring = true
      cal.measureStart = os.clock() + hold
      UI.curve("Calibrating " .. cal.index .. "/" .. #cal.holds .. " (hold " .. hold .. "s)")
      UI.status("Auto: CALIBRATE")
      return
    end
  end

  local goodAngle = true
  if ctx.goalFrame and ctx.goalSize then
    local localPos = ctx.goalFrame:PointToObjectSpace(root.Position)
    local sideLimit = math.max(2, ctx.goalSize.X * 0.5 - 1) + math.max(0, math.abs(localPos.Z) - 8) * 0.4
    goodAngle = math.abs(localPos.X) <= sideLimit
  end

  local opposingNearGoal, uncertainTeamNearGoal = false, false
  for _, item in ipairs(ctx.snap.players) do
    if W.flat(item.pos - ctx.goal).Magnitude < 32 then
      if item.opponent then opposingNearGoal = true
      elseif not player.Team or not item.player.Team then uncertainTeamNearGoal = true end
    end
  end

  local plan = nil
  if ctx.goalFrame and ctx.goalSize and goodAngle and ctx.goalVector.Magnitude <= TUNE.ShotRange and (not keeperClose or keeperDiving) then
    plan = SHOT.plan(character, root, ctx.snap, ctx.goalFrame, ctx.goalSize, ctx.goal, gkItem)
  end

  local agg = cfg.aggression
  local requiredClearance = (pressured or heldFor > TUNE.HoldTime.urgent) and TUNE.Clearance.pressured or TUNE.Clearance.normal
  local triggerHold = pressured and TUNE.HoldTime.pressured or TUNE.HoldTime.normal
  if agg == 2 then triggerHold *= 0.6 elseif agg == 3 then triggerHold *= 1.5 end
  local shotClearance = plan and plan.clearance or -math.huge
  local probability = plan and plan.probability or 0
  local openGoal = plan ~= nil and plan.clearance >= TUNE.OpenGoalClearance and not keeperClose and not opposingNearGoal and not uncertainTeamNearGoal
  local ownKeeperSafe = true
  if plan then ownKeeperSafe = W.ownKeeperLaneSafe(character, root, plan.point, ownGk) end
  local directShot = plan ~= nil and (plan.mode ~= "straight" or openGoal or probability >= 0.55
    or (flickThreat and shotClearance >= requiredClearance and ctx.goalVector.Magnitude <= TUNE.DirectRange)
    or (not ownKeeperSafe and ctx.goalVector.Magnitude <= TUNE.DirectRange + 5))
  local readyToShoot = plan ~= nil and (openGoal or (heldFor >= triggerHold and goodAngle and shotClearance >= requiredClearance and probability >= 0.4))
  local flickSafe = plan ~= nil and cfg.flick and not keeperDiving and not keeperClose and not flickThreat and ownKeeperSafe
    and ctx.goalVector.Magnitude >= TUNE.FlickMinDistance and shotClearance >= requiredClearance

  DBG.clearance = plan and plan.clearance or nil
  DBG.required = requiredClearance
  DBG.heldFor = heldFor
  DBG.flickSafe = flickSafe
  DBG.ownKeeperSafe = ownKeeperSafe
  DBG.plan = plan

  if readyToShoot and (directShot or flickSafe) and not SHOT.chargingShot then
    local flickDir = nil
    if not directShot then
      flickDir = SHOT.chooseFlickDirection(character, root, ctx.goal, ctx.snap, ownGk, W.ownGoalPoint(character))
      if not flickDir then readyToShoot = false end
    end
    if readyToShoot and SHOT.try(plan, directShot, flickDir) then
      local direction = flickDir or SHOT.saferShotRun(character, root, ctx.goal, ctx.snap)
      SHOT.runDirection = direction
      if direction then W.setMove(character, direction) end
      local label
      if cfg.dryRun then label = "DRY " .. string.upper(plan.mode)
      elseif plan.mode == "curve" then label = "CURVE"
      elseif plan.mode == "lob" then label = "LOB"
      elseif directShot then label = "SHOOT"
      else label = "FLICK" end
      UI.status("Auto: " .. label)
      AI.setState("SHOOT", label .. " p=" .. string.format("%.2f", probability))
      DBG.mode = label
      return
    end
  end

  local shouldPass = nearest < 5 or plan == nil or probability < 0.35 or (not readyToShoot and nearest < 14 and heldFor > 0.4)
  if cfg.pass and not UI.ego and shouldPass and now >= SHOT.nextPass and heldFor > 0.12 then
    local passTarget = AI.passTarget(root, ctx.goal, ctx.snap)
    if passTarget and AI.tryPass(character, root, passTarget) then
      UI.status("Auto: PASS")
      DBG.mode = "PASS"
      return
    end
  end

  if cfg.flick and nearest <= TUNE.Dribble.range then
    AI.autoDribble(ctx, nearest)
  end

  local target = ctx.goal
  local mode = "CARRY"
  local sideEscape = W.goalSideEscape(character, root, ctx.goal, ctx.goalSize)
  local centerTarget = W.centerLaneTarget(character, root, ctx.goal)
  if sideEscape then
    target, mode = sideEscape, "LEAVE GOAL SIDE"
  elseif centerTarget then
    target, mode = centerTarget, "RETURN CENTER"
  elseif (ctx.goalVector.Magnitude < 44 or keeperClose) and not keeperDiving then
    target, mode = root.Position - ctx.forward * 14, "MAKE SPACE"
  elseif not goodAngle and ctx.goalVector.Magnitude < 85 and ctx.goalFrame then
    if ctx.goalVector.Magnitude > 0.1 then
      target = root.Position + ctx.forward * math.min(14, math.max(5, ctx.goalVector.Magnitude - 38))
    end
    mode = "FIND ANGLE"
  end
  local delta = W.flat(target - root.Position)
  if delta.Magnitude <= 2 then
    W.stopMove()
  else
    AI.steer(ctx, delta.Unit)
  end
  UI.status("Auto: " .. mode)
  DBG.mode = mode
  AI.setState("CARRY", mode)
end

AI.shotRun = function(character, root, goal)
  local snap = W.snapshot(character, root)
  local direction = SHOT.saferShotRun(character, root, goal, snap)
  if SHOT.phase == "flick" and SHOT.flickBackDirection then direction = SHOT.flickBackDirection end
  local owner, ball, ballVel, known = W.ball()
  if SHOT.phase ~= "flick" and known and not owner and ball then
    local towardBall = W.flat(ball - root.Position)
    if towardBall.Magnitude > 1.5 and towardBall.Magnitude < 24 then
      local blended = towardBall.Unit * 0.8 + (direction or towardBall.Unit) * 0.2
      if blended.Magnitude > 0.01 then direction = blended.Unit end
    end
  end
  if direction then
    if SHOT.runDirection and SHOT.phase ~= "flick" then
      local smooth = SHOT.runDirection:Lerp(direction, 0.15)
      if smooth.Magnitude > 0.01 then direction = smooth.Unit end
    end
    SHOT.runDirection = direction
    W.setMove(character, direction)
  end
end

AI.evadeTick = function()
  if not S.playing or not S.alive then return end
  if not cfg.evade then return end
  local now = os.clock()
  if now - K.lastDodge < TUNE.Evade.cooldown then return end
  if now < S.pickupGuardUntil then return end
  local character = player.Character
  local root = character and character:FindFirstChild("HumanoidRootPart")
  if not root then return end
  S.evadeDir = nil
  S.evadeKind = nil
  local dodge = M.cache.dodge
  if not dodge then return end
  if type(dodge.IsDribbling) == "function" then
    local ok, active = pcall(dodge.IsDribbling)
    if ok and active then return end
  end
  local slide = M.cache.slide
  if not slide then return end
  if not W.slide.ready then pcall(W.loadSlide) end
  local sNow = workspace:GetServerTimeNow()
  local threat = false
  if W.slide.ready then
    for _, other in ipairs(Players:GetPlayers()) do
      if other ~= player and other.Character and W.isOpponent(other) then
        local r = other.Character:FindFirstChild("HumanoidRootPart")
        if r and (r.Position - root.Position).Magnitude <= 44 then
          local hit = W.slideThreat(root, r, other.Character, sNow, 0.10, other)
          if hit then
            threat = true
            S.evadeKind = "slide"
            local direction = hit.direction
            local sideVec = Vector3.new(-direction.Z, 0, direction.X)
            local sideSign = sideVec:Dot(W.flat(root.Position - r.Position)) >= 0 and 1 or -1
            S.evadeDir = (sideVec * sideSign).Unit
            break
          end
        end
      end
    end
  end
  if not threat and S.state ~= "KEEPER" then
    for other, attack in pairs(S.attacks) do
      if attack.kind == "kick" and now - attack.seen < 1.2 and other.Character then
        local enemy = other.Character:FindFirstChild("HumanoidRootPart")
        if enemy then
          local offset = W.flat(root.Position - enemy.Position)
          local distance = offset.Magnitude
          local charging = attack.chargeStarted ~= nil and attack.releasedAt == nil
          local charge = attack.chargeDuration or (attack.chargeStarted and (sNow - attack.chargeStarted)) or nil
          local fresh = attack.releasedAt ~= nil and (sNow - attack.releasedAt) <= 0.22
          local aboutToKick = (charging and charge ~= nil and charge >= 0.30) or (fresh and (attack.chargeDuration or 0) >= 0.30)
          local dir = attack.direction or W.flat(enemy.CFrame.LookVector)
          local facing = distance > 0.01 and dir.Magnitude > 0.01 and dir.Unit:Dot(offset.Unit) or 0
          if aboutToKick and distance <= 6.5 and facing >= 0.6 then
            threat = true
            S.evadeKind = "kick"
            local shotDir = dir.Magnitude > 0.01 and dir.Unit or offset.Unit
            local sideVec = Vector3.new(-shotDir.Z, 0, shotDir.X)
            local sideSign = sideVec:Dot(offset) >= 0 and 1 or -1
            S.evadeDir = sideVec * sideSign
            break
          end
        end
      end
    end
  end
  if threat then
    if cfg.dryRun then K.lastDodge = now; DBG.note = "Evade (dry) " .. tostring(S.evadeKind); return end
    AI.evadeRespond(character, root, now)
  end
end


-- ============================================================
--  MAIN TICK
-- ============================================================

AI.tick = function()
  if not S.playing or not S.alive then return end
  local now = os.clock()
  local fast = S.state == "CARRY" or S.state == "DEFEND" or S.state == "SHOOT" or S.state == "KEEPER"
  if now - (S.lastTick or 0) < 1 / (fast and TUNE.FastTickRate or TUNE.TickRate) then return end
  S.lastTick = now
  pcall(AI.diveTick)
  if not cfg.sprint and K.sprintHeld then K.sprint(false) end
  local character = player.Character
  local root = character and character:FindFirstChild("HumanoidRootPart")
  local humanoid = character and character:FindFirstChildOfClass("Humanoid")
  if not root or not humanoid or humanoid.Health <= 0 then
    if K.moveChar then W.stopMove() end
    S.character = nil
    return
  end
  if S.character ~= character then
    S.character = character
    S.state = "IDLE"
    K.releaseAll()
    W.centerRecovery = false
  end
  if UIS:GetFocusedTextBox() or UIS:IsKeyDown(Enum.KeyCode.W) or UIS:IsKeyDown(Enum.KeyCode.A) or UIS:IsKeyDown(Enum.KeyCode.S) or UIS:IsKeyDown(Enum.KeyCode.D) then
    W.stopMove()
    return
  end
  local goal, goalFrame, goalSize = W.opposingGoal(character)
  if not goal then
    W.stopMove()
    UI.status("Auto: waiting for team")
    return
  end
  if SHOT.chargingShot then
    AI.shotRun(character, root, goal)
    UI.status("Auto: " .. string.upper(SHOT.phase or "SHOOT"))
    return
  end
  local owner, ball, ballVel, known = W.ball()
  if known then SHOT.calibrationTick(owner, ball, true) end
  if not known then
    W.stopMove()
    UI.status("Auto: waiting for ball")
    return
  end
  local snap = W.snapshot(character, root)
  W.updateKeeperMemory(snap, goalFrame)
  local holder = owner and Players:GetPlayerByUserId(owner)
  local carrying = owner == player.UserId
  local holderItem = holder and snap.byPlayer[holder] or nil
  local enemyHas = holderItem and holderItem.opponent or false
  local teammateHas = holderItem and holderItem.teammate or false
  if holder and holder ~= player and not enemyHas and not teammateHas then
    if W.isOpponent(holder) then
      enemyHas = true
    elseif W.sameTeam(holder) then
      teammateHas = true
    else
      W.stopMove()
      UI.status("Auto: unknown ball owner")
      return
    end
  end
  for other, attack in pairs(S.attacks) do
    if now - attack.seen > 2.0 then S.attacks[other] = nil end
  end
  local goalVector = W.flat(goal - root.Position)
  local forward = goalVector.Magnitude > 0.01 and goalVector.Unit or Vector3.new(0, 0, -1)
  local dead, deadReason = W.detectDeadBall(ball, owner)
  if dead then
    W.deadBallUntil = now + 2.5
    W.deadBallReason = deadReason or "DEAD BALL"
    if SHOT.chargingShot then SHOT.token += 1; SHOT.finish() end
    K.release("tackle")
    W.stopMove()
    AI.setState("DEADBALL", deadReason or "DEAD BALL")
    UI.status("Auto: DEAD BALL (" .. tostring(deadReason) .. ")")
    DBG.mode = "DEAD BALL"
    DBG.render()
    return
  end
  DBG.mode = ""
  DBG.note = ""
  DBG.clearance, DBG.required, DBG.plan, DBG.flickSafe, DBG.ownKeeperSafe, DBG.heldFor = nil, nil, nil, nil, nil, 0
  if carrying and S.previousOwner ~= player.UserId then
    S.possessionSince = now
    S.pickupGuardUntil = now + 0.15
  end
  S.previousOwner = owner
  S.carrying = carrying
  local ctx = {
    character = character, root = root, humanoid = humanoid, snap = snap, goal = goal, goalFrame = goalFrame,
    goalSize = goalSize, ball = ball, ballVel = ballVel, owner = owner, holder = holder, now = now,
    forward = forward, goalVector = goalVector, carrying = carrying, ownGoal = W.ownGoalPoint(character),
  }
  if carrying then
    AI.carry(ctx)
  elseif W.isKeeper(player) then
    AI.keeper(ctx)
  elseif enemyHas and holder then
    AI.defend(ctx)
  elseif teammateHas then
    AI.offball(ctx)
  else
    AI.chase(ctx)
  end
  pcall(AI.itemsTick, ctx)
  if S.state ~= "KEEPER" then AI.autoJump(ctx, carrying) end
  if carrying then AI.ballJump(ctx) end
  AI.antiStuck(ctx)
  DBG.render()
end

AI.myFacing = function(root)
  if S.spinJoint then
    if K.ownedMove and K.ownedMove.Magnitude > 0.1 then return W.flat(K.ownedMove).Unit end
    if S.spinFacing and S.spinFacing.Magnitude > 0.1 then return S.spinFacing end
  end
  return W.flat(root.CFrame.LookVector)
end

AI.spinRestore = function()
  if S.spinJoints then
    for _, rec in ipairs(S.spinJoints) do
      if rec.joint and rec.joint.Parent then pcall(function() rec.joint.C1 = rec.orig end) end
    end
  end
  if S.spinJoint and S.spinOrig then pcall(function() S.spinJoint.C1 = S.spinOrig end) end
  S.spinJoints, S.spinJoint, S.spinOrig = nil, nil, nil
end

AI.spinUpdate = function()
  if not S.alive then return end
  local character = player.Character
  local root = character and character:FindFirstChild("HumanoidRootPart")
  if not root then
    AI.spinRestore()
    return
  end
  local now = os.clock()
  local active = S.playing and cfg.spin and not SHOT.chargingShot
    and not (S.diveStart and S.diveStart > 0 and now - S.diveStart < 1.0)
    and S.state ~= "KEEPER" and S.state ~= "DEADBALL"
  if not active then
    AI.spinRestore()
    S.spinFacing = W.flat(root.CFrame.LookVector)
    S.spinLast = now
    return
  end
  if S.spinChar ~= character then
    AI.spinRestore()
    S.spinChar = character
  end
  local dt = math.clamp(now - (S.spinLast or now), 0, 0.1)
  S.spinLast = now
  S.spinAngle = ((S.spinAngle or 0) + dt * TUNE.Spin.speed) % (math.pi * 2)
  if not S.spinFacing or S.spinFacing.Magnitude < 0.1 then S.spinFacing = W.flat(root.CFrame.LookVector) end
  if not S.spinJoints then
    local list = {}
    for _, d in ipairs(character:GetDescendants()) do
      if d:IsA("Motor6D") and (d.Part0 == root or d.Name == "Root" or d.Name == "Waist") then
        list[#list + 1] = { joint = d, orig = d.C1 }
      end
    end
    S.spinJoints = list
    S.spinJoint = list[1] and list[1].joint or nil
    S.spinOrig = list[1] and list[1].orig or nil
  end
  local rotated = false
  for _, rec in ipairs(S.spinJoints or {}) do
    local j = rec.joint
    if j.Parent and j.Part0 then
      local ok = pcall(function() j.C1 = rec.orig * CFrame.Angles(0, S.spinAngle, 0) end)
      if ok then rotated = true end
    end
  end
  if rotated then return end
  pcall(function() root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, S.spinAngle, 0) end)
end

AI.speedTick = function()
  local character = player.Character
  local hum = character and character:FindFirstChildOfClass("Humanoid")
  local active = cfg.speed and S.alive and S.playing and hum ~= nil and (S.carrying or SHOT.chargingShot or K.held.shot ~= nil)
  if S.speedHumanoid and (not active or S.speedHumanoid ~= hum) then
    if S.speedHumanoid.Parent and S.speedBefore and S.speedSet and math.abs(S.speedHumanoid.WalkSpeed - S.speedSet) < 0.01 then
      S.speedHumanoid.WalkSpeed = S.speedBefore
    end
    S.speedHumanoid, S.speedBefore, S.speedSet = nil, nil, nil
  end
  if active then
    if not S.speedHumanoid then S.speedHumanoid, S.speedBefore = hum, hum.WalkSpeed end
    local requested = math.max(TUNE.Speed.carry, S.speedBefore or 24)
    hum.WalkSpeed = requested
    S.speedSet = requested
  end
end

AI.start = function()
  if S.playing or not S.alive then return end
  if not M.usable(M.cache.controllers, "SetMoveCommand") or not M.cache.teams then
    UI.status("Auto Play: unavailable")
    return
  end
  if S.ballistic then S.ballistic.on = true end
  S.playing = true
  S.state = "IDLE"
  S.lastTick = 0
  M.setStamina(true)
  if not (M.cache.dodge and M.cache.controls) then
    UI.status("Auto: dodge unavailable")
  else
    UI.status("Auto Play: ON")
  end
end

AI.pause = function()
  if not S.playing then return end
  S.playing = false
  SHOT.token += 1
  SHOT.finish()
  K.releaseAll()
  pcall(AI.unpinKeeper)
  W.stopMove()
  M.setStamina(false)
  if S.ballistic then S.ballistic.on = false end
  UI.status("Auto Play: OFF [O]")
end

AI.stop = function()
  if not S.alive then return end
  S.alive = false
  S.playing = false
  SHOT.calibration.active = false
  SHOT.token += 1
  SHOT.finish()
  K.releaseAll()
  pcall(AI.unpinKeeper)
  if K.diveInput and type(M.cache.gkRole) == "table" and type(M.cache.gkRole.HandleInputEnded) == "function" then pcall(M.cache.gkRole.HandleInputEnded, K.diveInput, false) end
  K.diveInput = nil
  if (S.diveStart or -99) > 0 then pcall(AI.freeControl, player.Character) end
  W.stopMove()
  pcall(function() RunService:UnbindFromRenderStep("IllegalPanelShotCamera") end)
  env.FrostShotTarget = nil
  if S.ballistic and type(S.ballistic.Destroy) == "function" then pcall(S.ballistic.Destroy) end
  S.ballistic = nil
  for _, c in ipairs(S.connections) do
    pcall(function() if c and c.Disconnect then c:Disconnect() end end)
  end
  pcall(AI.spinRestore)
  for _, c in ipairs({ S.heartbeat, S.keyConnection, S.moveConnection, S.simConnection, S.spinConnection }) do
    if c then pcall(function() c:Disconnect() end) end
  end
  M.setStamina(false)
  if env.IllegalPanelStop == AI.stop then env.IllegalPanelStop = nil end
  pcall(function() UI.gui:Destroy() end)
end

AI.loop = function()
  while S.alive do
    if S.playing then pcall(M.setStamina, true) end
    pcall(M.refresh, false)
    if not S.attacksConnected then
      S.attacksConnected = S.connectAttacks()
    end
    task.wait(1)
  end
end

AI.loadBallistic = function()
  pcall(function()
    local source = game:HttpGet("https://raw.githubusercontent.com/frostbitelou08-droid/scripts/main/ballistic-fixed.lua")
    local chunk = assert(loadstring(source))
    chunk()
    S.ballistic = env.GoalSnipe
    if type(S.ballistic) == "table" then
      S.ballistic.chaos = false
      S.ballistic.spot = 1
    end
  end)
end

S.onBallEvent = function(kind, userId, ...)
  if type(userId) ~= "number" or type(kind) ~= "string" then return end
  local other = Players:GetPlayerByUserId(userId)
  if not other or not W.isOpponent(other) then return end
  local now = os.clock()
  local entry = S.attacks[other]
  if kind == "TackleStarted" then
    S.attacks[other] = { kind = "slide", started = workspace:GetServerTimeNow(), seen = now }
    return
  end
  if kind == "KickChargeStarted" then
    local dir = nil
    for i = 1, select("#", ...) do
      local v = select(i, ...)
      if typeof(v) == "Vector3" and v.Magnitude > 0.95 and v.Magnitude < 1.05 then
        local d = W.flat(v)
        if d.Magnitude > 0.01 then dir = d.Unit end
      end
    end
    S.attacks[other] = { kind = "kick", chargeStarted = workspace:GetServerTimeNow(), seen = now, direction = dir }
    return
  end
  if kind == "KickChargeCanceled" then
    if entry and entry.kind == "kick" then S.attacks[other] = nil end
    return
  end
  if kind == "KickChargeUpdated" or kind == "KickReleased" then
    if not entry or entry.kind ~= "kick" then
      entry = { kind = "kick", chargeStarted = workspace:GetServerTimeNow() }
      S.attacks[other] = entry
    end
    entry.seen = now
    if kind == "KickReleased" then
      entry.releasedAt = workspace:GetServerTimeNow()
      entry.chargeDuration = entry.releasedAt - (entry.chargeStarted or entry.releasedAt)
    end
  end
end

S.connectAttacks = function()
  local remotes = RS:FindFirstChild("Remotes")
  local folder = remotes and remotes:FindFirstChild("Ball")
  if not folder then return false end
  local connected = false
  for _, remote in ipairs(folder:GetChildren()) do
    if remote.Name ~= "State" and (remote:IsA("RemoteEvent") or remote:IsA("UnreliableRemoteEvent")) then
      local ok = pcall(function()
        local conn = remote.OnClientEvent:Connect(function(kind, userId, ...)
          if not S.alive then return end
          pcall(S.onBallEvent, kind, userId, ...)
        end)
        table.insert(S.connections, conn)
      end)
      if ok then connected = true end
    end
  end
  return connected
end

-- ============================================================
--  UI
-- ============================================================

UI.build = function()
  local waitOk = pcall(function() UI.gui = Instance.new("ScreenGui"); UI.gui.Name = "IllegalStaminaPanel"; UI.gui.ResetOnSpawn = false; UI.gui.Parent = player:WaitForChild("PlayerGui") end)
  if not waitOk or not UI.gui then
    pcall(function()
      UI.gui = Instance.new("ScreenGui")
      UI.gui.Name = "IllegalStaminaPanel"
      UI.gui.ResetOnSpawn = false
      UI.gui.Parent = player:FindFirstChild("PlayerGui") or player
    end)
  end
  UI.panel = Instance.new("Frame")
  UI.panel.Size = UDim2.fromOffset(264, 556)
  UI.panel.Position = UDim2.fromOffset(20, 60)
  UI.panel.BackgroundColor3 = Color3.fromRGB(25, 28, 38)
  UI.panel.Parent = UI.gui
  Instance.new("UICorner", UI.panel)

  UI.versionBox = Instance.new("TextLabel")
  UI.versionBox.Size = UDim2.fromOffset(48, 30)
  UI.versionBox.Position = UDim2.new(0, 0, 0, -35)
  UI.versionBox.BackgroundColor3 = Color3.fromRGB(48, 55, 72)
  UI.versionBox.TextColor3 = Color3.new(1, 1, 1)
  UI.versionBox.TextSize = 20
  UI.versionBox.Text = VERSION
  UI.versionBox.Parent = UI.panel
  Instance.new("UICorner", UI.versionBox)

  UI.makeButton = function(text, x, y, w, h, size)
    local button = Instance.new("TextButton")
    button.Size = UDim2.fromOffset(w, h)
    button.Position = UDim2.fromOffset(x, y)
    button.BackgroundColor3 = Color3.fromRGB(48, 55, 72)
    button.TextColor3 = Color3.new(1, 1, 1)
    button.TextSize = size or 14
    button.Text = text
    button.Parent = UI.panel
    Instance.new("UICorner", button)
    return button
  end

  UI.playButton = Instance.new("TextLabel")
  UI.playButton.Size = UDim2.new(1, -16, 0, 30)
  UI.playButton.Position = UDim2.fromOffset(8, 6)
  UI.playButton.BackgroundTransparency = 1
  UI.playButton.TextColor3 = Color3.new(1, 1, 1)
  UI.playButton.TextSize = 15
  UI.playButton.Text = "Auto Play: starting"
  UI.playButton.Parent = UI.panel

  local defs = {
    { key = "debug", on = "DEBUG: ON", off = "DEBUG: OFF" },
    { key = "dryRun", on = "DRY RUN: ON", off = "DRY RUN: OFF", warn = true },
    { key = "flick", on = "DRIBBLE: ON", off = "DRIBBLE: OFF" },
    { key = "pass", on = "PASS: ON", off = "PASS: OFF" },
    { key = "tackle", on = "TACKLE: ON", off = "TACKLE: OFF" },
    { key = "jump", on = "JUMP: ON", off = "JUMP: OFF" },
    { key = "dive", on = "DIVE: ON", off = "DIVE: OFF" },
    { key = "carryJump", on = "BALL JUMP: ON", off = "BALL JUMP: OFF" },
    { key = "sprint", on = "SPRINT: ON", off = "SPRINT: OFF" },
    { key = "gkRush", on = "GK RUSH: ON", off = "GK RUSH: OFF" },
    { key = "evade", on = "EVADE: ON", off = "EVADE: OFF" },
    { key = "runs", on = "RUNS: ON", off = "RUNS: OFF" },
    { key = "follow", on = "FOLLOW: ON", off = "FOLLOW: OFF" },
    { key = "items", on = "ITEMS: ON", off = "ITEMS: OFF" },
    { key = "ego", on = "EGO: ON", off = "EGO: OFF" },
    { key = "speed", on = "SPEED: ON", off = "SPEED: OFF" },
    { key = "spin", on = "SPINBOT: ON", off = "SPINBOT: OFF" },
    { key = "aggression", cycle = true },
    { key = "goal", special = true },
  }
  for i, def in ipairs(defs) do
    local col = (i - 1) % 2
    local row = math.floor((i - 1) / 2)
    local btn = UI.makeButton("", 8 + col * 128, 38 + row * 28, 120, 26, 13)
    btn.Activated:Connect(function()
      if def.special then
        UI.invertGoal = not UI.invertGoal
      elseif def.cycle then
        cfg.aggression = (cfg.aggression % #C.AGGRESSION) + 1
        cfg.save()
      else
        cfg[def.key] = not cfg[def.key]
        cfg.save()
      end
      UI.refreshButtons()
    end)
    def.button = btn
    table.insert(UI.toggles, def)
  end

  UI.calibrateButton = UI.makeButton("CALIBRATE POWER", 8, 322, 248, 26, 14)
  UI.resetPowerButton = UI.makeButton("RESET POWER MODEL", 8, 350, 248, 26, 14)
  UI.stopButton = UI.makeButton("UNEXECUTE [H]", 8, 378, 248, 26, 14)
  UI.calibrateButton.Activated:Connect(function() SHOT.startCalibration() end)
  UI.resetPowerButton.Activated:Connect(function() SHOT.resetPower() end)
  UI.stopButton.Activated:Connect(function() AI.stop() end)

  UI.curveStatus = Instance.new("TextLabel")
  UI.curveStatus.Position = UDim2.fromOffset(8, 406)
  UI.curveStatus.Size = UDim2.new(1, -16, 0, 24)
  UI.curveStatus.BackgroundTransparency = 1
  UI.curveStatus.TextColor3 = Color3.fromRGB(190, 200, 215)
  UI.curveStatus.TextSize = 11
  UI.curveStatus.TextWrapped = true
  UI.curveStatus.Text = "Curve: waiting for shot"
  UI.curveStatus.Parent = UI.panel

  UI.debugLabel = Instance.new("TextLabel")
  UI.debugLabel.Position = UDim2.fromOffset(8, 432)
  UI.debugLabel.Size = UDim2.new(1, -16, 0, 118)
  UI.debugLabel.BackgroundTransparency = 1
  UI.debugLabel.TextColor3 = Color3.fromRGB(255, 235, 150)
  UI.debugLabel.TextSize = 11
  UI.debugLabel.TextWrapped = true
  UI.debugLabel.TextXAlignment = Enum.TextXAlignment.Left
  UI.debugLabel.TextYAlignment = Enum.TextYAlignment.Top
  UI.debugLabel.Text = ""
  UI.debugLabel.Parent = UI.panel

  UI.refreshButtons()
end

UI.refreshButtons = function()
  for _, def in ipairs(UI.toggles) do
    local b = def.button
    if not b then continue end
    local text, active
    if def.special then
      text = UI.invertGoal and "GOAL: SWAPPED" or "GOAL: AUTO"
      active = UI.invertGoal
    elseif def.cycle then
      text = "SHOTS: " .. C.AGGRESSION[cfg.aggression or 1]
      active = (cfg.aggression or 1) ~= 1
    else
      text = cfg[def.key] and def.on or def.off
      active = cfg[def.key] == true
    end
    b.Text = text
    if def.warn and active then
      b.BackgroundColor3 = Color3.fromRGB(110, 70, 40)
    elseif active then
      b.BackgroundColor3 = Color3.fromRGB(40, 90, 150)
    else
      b.BackgroundColor3 = Color3.fromRGB(48, 55, 72)
    end
  end
end

UI.status = function(text)
  if UI.lastStatus ~= text then
    UI.lastStatus = text
    if UI.playButton then UI.playButton.Text = text end
  end
end

UI.curve = function(text)
  if UI.lastCurve ~= text then
    UI.lastCurve = text
    if UI.curveStatus then UI.curveStatus.Text = text end
  end
end

DBG.render = function()
  if not cfg.debug then
    if UI.lastDebug ~= "" then
      UI.lastDebug = ""
      if UI.debugLabel then UI.debugLabel.Text = "" end
    end
    return
  end
  local lines = {}
  table.insert(lines, "state: " .. tostring(S.state) .. "  reason: " .. tostring(S.reason))
  table.insert(lines, "mode: " .. tostring(DBG.mode))
  table.insert(lines, "clearance: " .. (DBG.clearance and string.format("%.2f", DBG.clearance) or "-") .. " / req " .. (DBG.required and string.format("%.2f", DBG.required) or "-"))
  table.insert(lines, "heldFor: " .. string.format("%.2f", DBG.heldFor or 0) .. "s  flickSafe: " .. tostring(DBG.flickSafe))
  table.insert(lines, "ownKeeperSafe: " .. tostring(DBG.ownKeeperSafe))
  if DBG.plan then
    table.insert(lines, "plan: " .. DBG.plan.mode .. " p=" .. string.format("%.2f", DBG.plan.probability) .. " flight=" .. string.format("%.2f", DBG.plan.flight))
  end
  table.insert(lines, "power: " .. string.format("%.0f+%.0f*h", SHOT.power.s0, SHOT.power.s1) .. (SHOT.power.calibrated and " (cal)" or " (def)"))
  table.insert(lines, "dive: " .. (S.diveNote ~= "" and S.diveNote or "-") .. " hits=" .. tostring(S.diveHits or 0) .. " fails=" .. tostring(S.diveFails or 0) .. " chain=" .. tostring(S.diveChain or 0))
  table.insert(lines, "spin: " .. (cfg.spin and (S.spinJoint and "ON joint" or "ON root") or "OFF") .. "  evade: " .. tostring(S.evadeKind or "-"))
  if DBG.note ~= "" then table.insert(lines, DBG.note) end
  local text = table.concat(lines, "\n")
  if UI.lastDebug ~= text then
    UI.lastDebug = text
    if UI.debugLabel then UI.debugLabel.Text = text end
  end
end

-- ============================================================
--  BOOT
-- ============================================================

K.init()
cfg.load()
SHOT.loadPower()
UI.build()
M.refresh(true)
pcall(AI.patchDiveTimings)

S.connectAttacks()
pcall(function() RunService:BindToRenderStep("IllegalPanelShotCamera", Enum.RenderPriority.Camera.Value + 2, SHOT.cameraBind) end)

S.heartbeat = RunService.Heartbeat:Connect(function()
  if not S.alive then return end
  if S.playing then
    local ok, err = pcall(AI.tick)
    if not ok then
      W.stopMove()
      UI.status("Auto error: " .. tostring(err):sub(1, 64))
      DBG.note = tostring(err)
    end
    if S.playing then pcall(AI.evadeTick) end
    pcall(AI.speedTick)
  elseif S.speedHumanoid then
    pcall(AI.speedTick)
  end
end)

S.moveConnection = RunService.RenderStepped:Connect(function()
  W.reapplyMove()
  pcall(AI.spinUpdate)
end)
if RunService.PreSimulation then
  S.simConnection = RunService.PreSimulation:Connect(function()
    W.reapplyMove()
    pcall(AI.spinUpdate)
  end)
end
S.spinConnection = RunService.Heartbeat:Connect(function() pcall(AI.spinUpdate) end)

S.keyConnection = UIS.InputBegan:Connect(function(input, processed)
  if UIS:GetFocusedTextBox() then return end
  if input.KeyCode == Enum.KeyCode.H and not processed then
    AI.stop()
  elseif input.KeyCode == Enum.KeyCode.O and os.clock() > SHOT.ignoreAutoOUntil then
    if S.playing then AI.pause() else AI.start() end
  end
end)

env.IllegalPanelStop = AI.stop

AI.loadBallistic()
AI.start()
task.spawn(AI.loop)

