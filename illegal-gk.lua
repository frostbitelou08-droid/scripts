-- ============================================================
--  Illegal Soccer - Goalkeeper lock  (illegal-gk.lua)  v2
--  Holds you as the goalkeeper: keeps you on the keeper spot between the ball
--  and your own goal even when the ball and the play are far outside the box.
--  v2: PINS the game's keeper status (the ActiveGoalkeeper character attribute,
--  read by MatchSettings.IsGoalkeeperCharacter) every frame, so the game keep
--  treating you as the goalkeeper ANYWHERE on the field (and keep your keeper
--  damage immunity). Turn GK LOCK off to keep only the pin and steer yourself.
--  Keys: G toggle GK lock, P toggle keeper pin, H unload.  Panel: the rest.
-- ============================================================

local VERSION = "2"
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer

local env = (type(getgenv) == "function" and getgenv()) or _G
if env.IllegalGKStop then pcall(env.IllegalGKStop) end

local S = {
  alive = true,
  lock = true, rush = true, role = true, jump = true,
  rushRange = 20, goalSwap = false,
  char = nil, root = nil, hum = nil,
  moveDir = nil, moveChar = nil,
  lastJump = -10, nextRole = 0, nextClaim = 0, nextStamina = 0, nextUi = 0,
  roleApi = nil, claimNote = "-",
  lastReason = "starting", moves = 0, errs = 0, lastErr = "",
  conns = {}, gui = nil, ui = {}, mods = {},
  pin = true, pinNames = {}, pinFixes = 0,
  gkChar = nil, gkDmg = nil, gkZone = nil, gkPath = nil,
}

local MOD_PATHS = {
  controllers = "Modules.Characters.CharacterControllers",
  match = "Modules.Gameplay.MatchSettings",
  teams = "Client.Gameplay.ActorTeams",
  sprint = "Client.Gameplay.Player.Sprint",
}

local READ_NAMES = { "IsGoalkeeperCharacter", "IsGoalkeeper", "IsGoalkeeperPlayer", "IsKeeper", "IsGoalkeeperPlayerCharacter" }
local TEAM_FNS = { "GetActorTeamName", "GetCharacterTeamName", "GetPlayerTeamName", "GetTeamName", "GetTeam" }

local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function flatDist(a, b) return (flat(a) - flat(b)).Magnitude end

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

local function loadMods(force)
  for k, path in pairs(MOD_PATHS) do
    if force or S.mods[k] == nil then S.mods[k] = requirePath(path) end
  end
end

local function normTeam(name)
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

local function teamOf(other)
  local teams = S.mods.teams
  if teams then
    for _, fn in ipairs(TEAM_FNS) do
      if type(teams[fn]) == "function" then
        local ok, v = pcall(teams[fn], other)
        if ok then
          local n = normTeam(v)
          if n then return n end
        end
      end
    end
  end
  if other and other.Team then return normTeam(other.Team.Name) end
  return nil
end

local function teamName() return teamOf(player) end

local function sameTeam(other)
  local a, b = teamName(), teamOf(other)
  if a and b then return a == b end
  return false
end

local function goalCenter(side)
  local map = workspace:FindFirstChild("Map")
  local data = map and map:FindFirstChild("Data")
  local holder = data and data:FindFirstChild(side)
  local goal = holder and holder:FindFirstChild("Goal")
  if not goal then return nil end
  if goal:IsA("BasePart") then return goal.Position end
  local ok, cf = pcall(function() return goal:GetBoundingBox() end)
  if ok and cf then return cf.Position end
  return nil
end

local function ownGoalSide()
  local mine = teamName()
  if not mine then return nil end
  if S.goalSwap then mine = (mine == "Team1") and "Team2" or "Team1" end
  return mine
end

local function ballInfo()
  local ball = workspace:FindFirstChild("Ball")
  if not ball then ball = workspace:FindFirstChild("Ball", true) end
  if not ball then return nil, nil end
  if ball:IsA("BasePart") then return ball.Position, ball.AssemblyLinearVelocity end
  local okP, p = pcall(function() return ball.Position end)
  if okP and typeof(p) == "Vector3" then return p, Vector3.zero end
  local part = ball:FindFirstChildWhichIsA("BasePart", true)
  if part then return part.Position, part.AssemblyLinearVelocity end
  return nil, nil
end

local function roleKeeperApi(actor)
  local match = S.mods.match
  if not match or not actor then return nil end
  for _, fn in ipairs(READ_NAMES) do
    if type(match[fn]) == "function" then
      local ok, res = pcall(match[fn], actor.Character or actor)
      if ok and type(res) == "boolean" then return res end
    end
  end
  return nil
end

local function keeperFns()
  local list = {}
  local match = S.mods.match
  if not match then return list end
  for k, v in pairs(match) do
    if type(v) == "function" and type(k) == "string" then
      local lk = k:lower()
      if lk:find("keeper", 1, true) or lk:find("goalkeeper", 1, true) then list[#list + 1] = k end
    end
  end
  table.sort(list)
  return list
end

local function claimKeeper(char)
  local match = S.mods.match
  if not match or not char then return end
  for _, name in ipairs(keeperFns()) do
    local lk = name:lower()
    local isRead = lk:sub(1, 2) == "is" or lk:sub(1, 3) == "has" or lk:sub(1, 3) == "get"
    if not isRead then
      local ok = pcall(match[name], char)
      S.claimNote = name .. "(char) ok=" .. tostring(ok)
      return
    end
  end
  S.claimNote = "no setter found"
end

local function keeperAttrs(inst)
  local out = {}
  if not inst then return out end
  local ok, attrs = pcall(function() return inst:GetAttributes() end)
  if ok and type(attrs) == "table" then
    for k, v in pairs(attrs) do
      local lk = tostring(k):lower()
      if lk:find("keeper", 1, true) or lk:find("goalkeeper", 1, true) or lk == "gk" or lk:find("role", 1, true) then
        out[#out + 1] = tostring(k) .. "=" .. tostring(v)
      end
    end
  end
  return out
end

local function matchCall(name, arg)
  local match = S.mods.match
  if not match or type(match[name]) ~= "function" then return nil end
  local ok, res = pcall(match[name], arg)
  if ok and type(res) == "boolean" then return res end
  return nil
end

local function pinKeeper(char)
  if not S.pin or not char then return end
  local ok, attrs = pcall(function() return char:GetAttributes() end)
  if ok and type(attrs) == "table" then
    for k, v in pairs(attrs) do
      local lk = tostring(k):lower()
      local isKeeperName = lk:find("keeper", 1, true) or lk:find("goalkeeper", 1, true) or lk == "gk"
        or lk:find("keeperzone", 1, true) or lk:find("goalkeeperzone", 1, true)
      if isKeeperName and type(v) == "boolean" then
        S.pinNames[k] = true
        if v ~= true then
          pcall(function() char:SetAttribute(k, true) end)
          S.pinFixes += 1
        end
      end
    end
  end
  for k in pairs(S.pinNames) do
    if char:GetAttribute(k) ~= true then
      pcall(function() char:SetAttribute(k, true) end)
      S.pinFixes += 1
    end
  end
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
      if n:find("keeper", 1, true) or n:find("goalkeeper", 1, true) then
        list[#list + 1] = d:GetFullName() .. " [" .. d.ClassName .. "]"
      end
    end
  end
  return list
end

local function setMove(char, dir)
  local ctrl = S.mods.controllers
  if ctrl and type(ctrl.SetMoveCommand) == "function" then
    return pcall(ctrl.SetMoveCommand, char, dir)
  end
  return false
end

local function grantStamina()
  local sprint = S.mods.sprint
  if sprint and type(sprint.SetUnlimitedStamina) == "function" then
    pcall(sprint.SetUnlimitedStamina, "IllegalGK", true)
  end
end

local function keeperSpot(root, ballPos, goalPos)
  local rp = root.Position
  local goal = Vector3.new(goalPos.X, rp.Y, goalPos.Z)
  local toBall = flat(ballPos - goal)
  local ballDist = toBall.Magnitude
  local dir = ballDist > 0.5 and toBall.Unit or Vector3.new(0, 0, 1)
  local lateral = Vector3.new(-dir.Z, 0, dir.X)
  if S.rush and ballDist <= S.rushRange then
    return Vector3.new(ballPos.X, rp.Y, ballPos.Z), string.format("RUSH %.0f", ballDist)
  end
  local latch = toBall:Dot(lateral)
  local shift = math.clamp(latch * 0.45, -7, 7)
  local depth = math.clamp(3 + ballDist * 0.02, 3, 7)
  local spot = goal + dir * depth + lateral * shift
  return Vector3.new(spot.X, rp.Y, spot.Z), string.format("HOLD %.0f", ballDist)
end

local function moveTowards(char, root, target)
  local delta = flat(target - root.Position)
  if delta.Magnitude > 0.9 then
    local dir = delta.Unit
    S.moveDir = dir
    S.moveChar = char
    S.moves += 1
    setMove(char, dir)
  elseif S.moveDir then
    S.moveDir = nil
    setMove(char, Vector3.zero)
  end
end

local function tick()
  local now = os.clock()
  local char = player.Character
  S.char = char
  if not char or not char.Parent then
    S.lastReason = "no character"
    return
  end
  local root = char:FindFirstChild("HumanoidRootPart")
  local hum = char:FindFirstChildOfClass("Humanoid")
  if not root or not hum then
    S.lastReason = "no root"
    return
  end
  S.root, S.hum = root, hum

  if now >= S.nextStamina then
    S.nextStamina = now + 1.0
    grantStamina()
  end

  pinKeeper(char)

  if now >= S.nextRole then
    S.nextRole = now + 0.5
    S.gkChar = matchCall("IsGoalkeeperCharacter", char)
    S.gkDmg = matchCall("IsGoalkeeperDamageEnabled", char)
    S.gkZone = matchCall("IsGoalkeeperZoneMode", char)
    S.gkPath = matchCall("AreGoalkeeperPathsEnabled", char)
    S.roleApi = S.gkChar
    if S.roleApi == nil then S.roleApi = roleKeeperApi(player) end
    if S.role and S.roleApi == false and now >= S.nextClaim then
      S.nextClaim = now + 2.0
      claimKeeper(char)
    end
  end

  if not S.lock then
    S.lastReason = "lock off"
    return
  end

  local side = ownGoalSide()
  local gp = side and goalCenter(side)
  if not gp then
    S.lastReason = "no goal part"
    return
  end
  local bp = ballInfo()
  if not bp then
    S.lastReason = "no ball (holding goal)"
    moveTowards(char, root, gp)
    return
  end
  local target, reason = keeperSpot(root, bp, gp)
  S.lastReason = reason
  moveTowards(char, root, target)

  if S.jump and now - S.lastJump > 0.8 then
    local d = flatDist(bp, root.Position)
    local dy = bp.Y - root.Position.Y
    if d < 4.5 and dy > 1.2 and dy < 6 then
      S.lastJump = now
      pcall(function() hum.Jump = true end)
    end
  end
end

local function scanText()
  local out = {}
  local function add(s) out[#out + 1] = tostring(s) end
  add("=== ILLEGAL GK v" .. VERSION .. " SCAN ===")
  add("team=" .. tostring(teamName()) .. " goalSide=" .. tostring(ownGoalSide()) .. " swap=" .. tostring(S.goalSwap))
  local gp = ownGoalSide() and goalCenter(ownGoalSide())
  add("goalCenter=" .. tostring(gp))
  local char = player.Character
  local root = char and char:FindFirstChild("HumanoidRootPart")
  add("rootPos=" .. tostring(root and root.Position))
  if root and gp then add("rootToGoal=" .. string.format("%.1f", flatDist(root.Position, gp))) end
  local bp, bv = ballInfo()
  add("ballPos=" .. tostring(bp) .. " ballVel=" .. tostring(bv))
  if bp and gp then add("ballToGoal=" .. string.format("%.1f", flatDist(bp, gp)) .. " rushRange=" .. tostring(S.rushRange)) end
  add("lock=" .. tostring(S.lock) .. " rush=" .. tostring(S.rush) .. " role=" .. tostring(S.role) .. " jump=" .. tostring(S.jump))
  add("reason=" .. tostring(S.lastReason) .. " moves=" .. tostring(S.moves) .. " errs=" .. tostring(S.errs) .. " lastErr=" .. tostring(S.lastErr))
  add("roleApi(player)=" .. tostring(S.roleApi) .. " claimNote=" .. tostring(S.claimNote))
  local match = S.mods.match
  add("matchModule=" .. (match and "yes" or "no"))
  if match then
    local fns = keeperFns()
    add("match keeper fns(" .. #fns .. ")=" .. table.concat(fns, ", "))
    for _, name in ipairs(fns) do
      local ok, res = pcall(match[name], char or player)
      add("  " .. name .. "(char) ok=" .. tostring(ok) .. " res=" .. tostring(res))
    end
  end
  local ca = keeperAttrs(char)
  add("pin=" .. tostring(S.pin) .. " pinFixes=" .. tostring(S.pinFixes) .. " pinNames=" .. table.concat((function() local t = {} for k in pairs(S.pinNames) do t[#t+1] = tostring(k) end return t end)(), ","))
  add("gk api: IsGoalkeeperCharacter=" .. tostring(S.gkChar) .. " IsGoalkeeperDamageEnabled=" .. tostring(S.gkDmg)
    .. " IsGoalkeeperZoneMode=" .. tostring(S.gkZone) .. " AreGoalkeeperPathsEnabled=" .. tostring(S.gkPath))
  add("char keeper attrs=" .. (#ca > 0 and table.concat(ca, ", ") or "(none)"))
  local pa = keeperAttrs(player)
  add("player keeper attrs=" .. (#pa > 0 and table.concat(pa, ", ") or "(none)"))
  local rem = keeperRemotes()
  add("keeper remotes=" .. (#rem > 0 and table.concat(rem, " | ") or "(none)"))
  local prompts = {}
  local okp, desc = pcall(function() return workspace:GetDescendants() end)
  if okp and type(desc) == "table" then
    for _, d in ipairs(desc) do
      if d:IsA("ProximityPrompt") then
        local text = tostring(d.ActionText or "") .. " " .. tostring(d.ObjectText or "")
        local lt = text:lower()
        if lt:find("keeper", 1, true) or lt:find("goalkeeper", 1, true) then
          prompts[#prompts + 1] = d:GetFullName() .. " text='" .. text .. "' enabled=" .. tostring(d.Enabled)
        end
      end
    end
  end
  add("keeper prompts(" .. #prompts .. ")=" .. (#prompts > 0 and table.concat(prompts, " | ") or "(none)"))
  local near = {}
  for _, other in ipairs(Players:GetPlayers()) do
    if other ~= player and other.Character then
      local r = other.Character:FindFirstChild("HumanoidRootPart")
      if r and gp and sameTeam(other) then
        near[#near + 1] = other.Name .. " d=" .. string.format("%.0f", flatDist(r.Position, gp)) .. " api=" .. tostring(roleKeeperApi(other))
      end
    end
  end
  add("teammates=" .. table.concat(near, ", "))
  return table.concat(out, "\n")
end

local function makeBtn(parent, text, x, y, w, h, onClick)
  local b = Instance.new("TextButton")
  b.Size = UDim2.new(0, w, 0, h)
  b.Position = UDim2.new(0, x, 0, y)
  b.BackgroundColor3 = Color3.fromRGB(48, 55, 72)
  b.TextColor3 = Color3.fromRGB(240, 244, 255)
  b.TextSize = 13
  b.Font = Enum.Font.GothamMedium
  b.Text = text
  b.AutoButtonColor = false
  b.BorderSizePixel = 0
  b.Parent = parent
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, 8)
  corner.Parent = b
  b.MouseButton1Click:Connect(function()
    local ok, e = pcall(onClick)
    if not ok then
      S.errs += 1
      S.lastErr = tostring(e)
    end
  end)
  return b
end

local ON_COLOR = Color3.fromRGB(40, 90, 150)
local OFF_COLOR = Color3.fromRGB(48, 55, 72)

local function refresh()
  local b = S.ui
  if not b or not b.root then return end
  b.btnLock.Text = "GK LOCK: " .. (S.lock and "ON" or "OFF")
  b.btnLock.BackgroundColor3 = S.lock and ON_COLOR or OFF_COLOR
  b.btnRush.Text = "RUSH " .. tostring(math.floor(S.rushRange)) .. ": " .. (S.rush and "ON" or "OFF")
  b.btnRush.BackgroundColor3 = S.rush and ON_COLOR or OFF_COLOR
  b.btnRole.Text = "ROLE: " .. (S.role and "ON" or "OFF")
  b.btnRole.BackgroundColor3 = S.role and ON_COLOR or OFF_COLOR
  b.btnJump.Text = "JUMP: " .. (S.jump and "ON" or "OFF")
  b.btnJump.BackgroundColor3 = S.jump and ON_COLOR or OFF_COLOR
  b.btnGoal.Text = "GOAL: " .. tostring(ownGoalSide() or "?") .. " (swap)"
  b.btnPin.Text = "KEEPER PIN: " .. (S.pin and "ON" or "OFF")
  b.btnPin.BackgroundColor3 = S.pin and ON_COLOR or OFF_COLOR
end

local function updateStatus()
  local b = S.ui
  if not b or not b.status then return end
  local roleTxt = S.gkChar == true and "GK yes" or (S.gkChar == false and "GK NO" or "api?")
  local dmgTxt = S.gkDmg == false and "immune" or (S.gkDmg == true and "hittable" or "?")
  b.status.Text = "LOCK: " .. (S.lock and "ON" or "OFF") .. "  PIN: " .. (S.pin and "ON" or "OFF") .. "  |  " .. tostring(S.lastReason) .. "\nrole: " .. roleTxt .. "  dmg: " .. dmgTxt
  b.diag.Text = "pinFixes " .. S.pinFixes .. "  moves " .. S.moves .. "  errs " .. S.errs .. "  claim: " .. tostring(S.claimNote)
    .. (S.lastErr ~= "" and ("\nerr: " .. tostring(S.lastErr):sub(1, 120)) or "")
end

local function buildUI()
  local guiParent = nil
  local okG, hui = pcall(function() return gethui and gethui() end)
  if okG and hui then guiParent = hui end
  if not guiParent then
    local okC, cg = pcall(function() return game:GetService("CoreGui") end)
    if okC then guiParent = cg end
  end
  if not guiParent then guiParent = player:WaitForChild("PlayerGui") end

  local gui = Instance.new("ScreenGui")
  gui.Name = "IllegalGKPanel"
  gui.ResetOnSpawn = false
  pcall(function() gui.Parent = guiParent end)
  if not gui.Parent then gui.Parent = player:WaitForChild("PlayerGui") end
  S.gui = gui

  local frame = Instance.new("Frame")
  frame.Name = "Frame"
  frame.Size = UDim2.new(0, 262, 0, 366)
  frame.Position = UDim2.new(0, 20, 0, 140)
  frame.BackgroundColor3 = Color3.fromRGB(18, 22, 32)
  frame.BackgroundTransparency = 0.08
  frame.BorderSizePixel = 0
  frame.Active = true
  frame.Parent = gui
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, 10)
  corner.Parent = frame

  local title = Instance.new("TextLabel")
  title.Size = UDim2.new(1, 0, 0, 26)
  title.BackgroundTransparency = 1
  title.Text = "Illegal GK v" .. VERSION .. "  (drag)"
  title.TextColor3 = Color3.fromRGB(160, 210, 255)
  title.Font = Enum.Font.GothamBold
  title.TextSize = 14
  title.Parent = frame

  local dragging, dragStart, startPos = false, nil, nil
  title.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
      dragging = true
      dragStart = input.Position
      startPos = frame.Position
      input.Changed:Connect(function()
        if input.UserInputState == Enum.UserInputState.End then dragging = false end
      end)
    end
  end)
  local moveConn = UIS.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
      local delta = input.Position - dragStart
      frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
  end)
  S.conns[#S.conns + 1] = moveConn

  S.ui.root = frame
  S.ui.btnLock = makeBtn(frame, "GK LOCK: ON", 10, 32, 118, 30, function()
    S.lock = not S.lock
    refresh()
  end)
  S.ui.btnRush = makeBtn(frame, "RUSH 20: ON", 134, 32, 118, 30, function()
    S.rush = not S.rush
    refresh()
  end)
  S.ui.btnRMinus = makeBtn(frame, "R -", 10, 68, 56, 30, function()
    S.rushRange = math.max(8, S.rushRange - 4)
    refresh()
  end)
  S.ui.btnRPlus = makeBtn(frame, "R +", 72, 68, 56, 30, function()
    S.rushRange = math.min(60, S.rushRange + 4)
    refresh()
  end)
  S.ui.btnRole = makeBtn(frame, "ROLE: ON", 134, 68, 118, 30, function()
    S.role = not S.role
    refresh()
  end)
  S.ui.btnJump = makeBtn(frame, "JUMP: ON", 10, 104, 118, 30, function()
    S.jump = not S.jump
    refresh()
  end)
  S.ui.btnScan = makeBtn(frame, "SCAN", 134, 104, 118, 30, function()
    local text = scanText()
    print(text)
    pcall(function() setclipboard(text) end)
    pcall(function()
      if type(writefile) == "function" then writefile("illegal-gk-scan.txt", text) end
    end)
    S.claimNote = "scan copied"
  end)
  S.ui.btnGoal = makeBtn(frame, "GOAL: ? (swap)", 10, 140, 118, 30, function()
    S.goalSwap = not S.goalSwap
    refresh()
  end)
  S.ui.btnUnload = makeBtn(frame, "UNLOAD [H]", 134, 140, 118, 30, function()
    S.stop()
  end)
  S.ui.btnPin = makeBtn(frame, "KEEPER PIN: ON", 10, 176, 118, 30, function()
    S.pin = not S.pin
    refresh()
  end)

  local status = Instance.new("TextLabel")
  status.Size = UDim2.new(1, -20, 0, 44)
  status.Position = UDim2.new(0, 10, 0, 214)
  status.BackgroundTransparency = 1
  status.TextColor3 = Color3.fromRGB(215, 228, 245)
  status.Font = Enum.Font.GothamMedium
  status.TextSize = 12
  status.TextWrapped = true
  status.TextXAlignment = Enum.TextXAlignment.Left
  status.TextYAlignment = Enum.TextYAlignment.Top
  status.Text = "starting..."
  status.Parent = frame
  S.ui.status = status

  local diag = Instance.new("TextLabel")
  diag.Size = UDim2.new(1, -20, 0, 70)
  diag.Position = UDim2.new(0, 10, 0, 262)
  diag.BackgroundTransparency = 1
  diag.TextColor3 = Color3.fromRGB(150, 165, 185)
  diag.Font = Enum.Font.Gotham
  diag.TextSize = 11
  diag.TextWrapped = true
  diag.TextXAlignment = Enum.TextXAlignment.Left
  diag.TextYAlignment = Enum.TextYAlignment.Top
  diag.Parent = frame
  S.ui.diag = diag

  local hint = Instance.new("TextLabel")
  hint.Size = UDim2.new(1, -20, 0, 24)
  hint.Position = UDim2.new(0, 10, 0, 334)
  hint.BackgroundTransparency = 1
  hint.TextColor3 = Color3.fromRGB(110, 125, 145)
  hint.Font = Enum.Font.Gotham
  hint.TextSize = 10
  hint.Text = "G lock | P keeper pin | H unload"
  hint.Parent = frame
end

S.stop = function()
  if not S.alive then return end
  S.alive = false
  if S.moveChar then
    local ctrl = S.mods.controllers
    if ctrl and type(ctrl.SetMoveCommand) == "function" then pcall(ctrl.SetMoveCommand, S.moveChar, Vector3.zero) end
    S.moveChar = nil
  end
  local sprint = S.mods.sprint
  if sprint and type(sprint.SetUnlimitedStamina) == "function" then
    pcall(sprint.SetUnlimitedStamina, "IllegalGK", false)
  end
  for _, c in ipairs(S.conns) do pcall(function() c:Disconnect() end) end
  S.conns = {}
  if S.gui then pcall(function() S.gui:Destroy() end) S.gui = nil end
end

env.IllegalGKStop = S.stop

-- ============================================================
--  START
-- ============================================================
loadMods(true)
buildUI()
refresh()

S.conns[#S.conns + 1] = UIS.InputBegan:Connect(function(input, processed)
  if processed then return end
  if input.KeyCode == Enum.KeyCode.G then
    S.lock = not S.lock
    refresh()
  elseif input.KeyCode == Enum.KeyCode.P then
    S.pin = not S.pin
    refresh()
  elseif input.KeyCode == Enum.KeyCode.H then
    S.stop()
  end
end)

S.conns[#S.conns + 1] = RunService.RenderStepped:Connect(function()
  if not S.alive then return end
  local ok, err = pcall(tick)
  if not ok then
    S.errs += 1
    S.lastErr = tostring(err)
  end
  local now = os.clock()
  if now >= S.nextUi then
    S.nextUi = now + 0.15
    pcall(updateStatus)
  end
end)

task.spawn(function()
  while S.alive do
    task.wait(2)
    pcall(function() loadMods(false) end)
  end
end)
