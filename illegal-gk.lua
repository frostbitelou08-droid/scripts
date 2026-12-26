-- ============================================================
--  Illegal Soccer - GK ANYWHERE  (illegal-gk.lua)  v3
--  ONE thing only: keeps you the goalkeeper ANYWHERE on the field by
--  holding the game's ActiveGoalkeeper flag on your character (and any
--  other keeper flag the game uses). It never walks you anywhere.
--  Buttons: GK ANYWHERE  ON/OFF  |  SCAN  |  UNLOAD  (keys: G, H)
-- ============================================================

local VERSION = "3"
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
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
}

local MATCH_PATH = "Modules.Gameplay.MatchSettings"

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
      pcall(function() char:SetAttribute(k, true) end)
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
      if n:find("keeper", 1, true) or n:find("goalkeeper", 1, true) then
        list[#list + 1] = d:GetFullName() .. " [" .. d.ClassName .. "]"
      end
    end
  end
  return list
end

local function scanText()
  local out = {}
  local function add(s) out[#out + 1] = tostring(s) end
  readState()
  local char = S.char
  add("=== GK ANYWHERE v" .. VERSION .. " SCAN ===")
  add("ON=" .. tostring(S.on) .. " pinFixes=" .. tostring(S.pinFixes) .. " errs=" .. tostring(S.errs) .. " lastErr=" .. tostring(S.lastErr))
  add("pinNames=" .. table.concat((function() local t = {} for k in pairs(S.names) do t[#t+1] = tostring(k) end return t end)(), ","))
  add("IsGoalkeeperCharacter=" .. tostring(S.gk) .. " IsGoalkeeperDamageEnabled=" .. tostring(S.dmg)
    .. " IsGoalkeeperZoneMode=" .. tostring(S.zone) .. " AreGoalkeeperPathsEnabled=" .. tostring(S.paths))
  local root = char and char:FindFirstChild("HumanoidRootPart")
  add("charPos=" .. tostring(root and root.Position))
  add("matchModule=" .. (matchMod and "yes" or "no") .. " setterNote=" .. tostring(S.setterNote))
  local ca = keeperAttrs(char)
  add("char keeper attrs=" .. (#ca > 0 and table.concat(ca, ", ") or "(none)"))
  local pa = keeperAttrs(player)
  add("player keeper attrs=" .. (#pa > 0 and table.concat(pa, ", ") or "(none)"))
  add("keeper remotes=" .. (#keeperRemotes() > 0 and table.concat(keeperRemotes(), " | ") or "(none)"))
  -- experiment: does clearing the flag make the game say NOT keeper, and setting it say yes?
  if char then
    local ok1, before = pcall(function() char:SetAttribute("ActiveGoalkeeper", false) end)
    local offRes = matchFn("IsGoalkeeperCharacter", char)
    local ok2, _ = pcall(function() char:SetAttribute("ActiveGoalkeeper", true) end)
    local onRes = matchFn("IsGoalkeeperCharacter", char)
    S.scanTest = "cleared->" .. tostring(offRes) .. " (set ok=" .. tostring(ok1) .. "), set->" .. tostring(onRes) .. " (set ok=" .. tostring(ok2) .. ")"
    add("TEST flag flip: " .. S.scanTest)
  end
  if matchMod then
    local names = {}
    for k, v in pairs(matchMod) do
      if type(v) == "function" and (tostring(k):lower():find("keeper", 1, true)) then names[#names + 1] = k end
    end
    table.sort(names)
    add("match keeper fns=" .. table.concat(names, ", "))
  end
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
  ui.status.Text = role .. "  " .. dmg .. "  pin " .. tostring(S.pinFixes)
end

local function buildUi()
  local gui = Instance.new("ScreenGui")
  gui.Name = "IllegalGKPanel"
  gui.ResetOnSpawn = false
  gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
  pcall(function() gui.Parent = player:WaitForChild("PlayerGui") end)
  if not gui.Parent then pcall(function() gui.Parent = game:GetService("CoreGui") end) end
  local frame = Instance.new("Frame")
  frame.Size = UDim2.new(0, 210, 0, 170)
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
    refresh()
  end)
  ui.btnScan = makeBtn(frame, "SCAN (copy to clipboard)", 62, function()
    local text = scanText()
    print(text)
    pcall(function() setclipboard(text) end)
    pcall(function() writefile("illegal-gk-scan.txt", text) end)
    refresh()
  end)
  ui.btnUnload = makeBtn(frame, "UNLOAD [H]", 94, function()
    S.alive = false
    if env.IllegalGKStop == unload then env.IllegalGKStop = nil end
    pcall(function() gui:Destroy() end)
  end)
  local status = Instance.new("TextLabel")
  status.Size = UDim2.new(1, -20, 0, 34)
  status.Position = UDim2.new(0, 10, 0, 130)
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

local function tick()
  local now = os.clock()
  local char = player.Character
  if S.on and char then
    pinKeeper(char)
    if now >= S.lastPin + 1 then
      S.lastPin = now
      readState()
      trySetters(char)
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
        refresh()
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
  for _, c in ipairs(S.conns) do pcall(function() c:Disconnect() end) end
  S.conns = {}
  if env.IllegalGKStop == unload then env.IllegalGKStop = nil end
  if S.ui and S.ui.root then pcall(function() S.ui.root:Destroy() end) end
end

env.IllegalGKStop = unload

buildUi()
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

