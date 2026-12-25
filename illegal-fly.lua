--[[
    Illegal Soccer - Fly v1   (Roblox / Delta executor, MuMu Player)
    - Toggle a smooth client-side flight on/off (key F or the FLY button in the panel)
    - While flying: WASD steers (camera relative), Space climbs, Shift/Ctrl dives,
      the on-panel UP / DOWN buttons climb and dive by holding them,
      LOOK mode flies wherever the camera points.
    - Works on the character's own network-owned HumanoidRootPart: a LinearVelocity
      constraint cancels gravity and drives the character smoothly; the game's
      walking controller is parked with PlatformStand while you fly.

    Load in Delta:
      loadstring(game:HttpGet("https://raw.githubusercontent.com/frostbitelou08-droid/scripts/main/illegal-fly.lua"))()

    Keys: F = fly on/off, W A S D = steer, Space = up, LeftShift / LeftCtrl = down
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local LP = Players.LocalPlayer

local genv = (type(getgenv) == "function" and getgenv()) or _G
if type(genv.IllegalFlyStop) == "function" then pcall(genv.IllegalFlyStop) end

local CFG_FILE = "illegal-fly-config.json"
local COL_ON = Color3.fromRGB(40, 90, 150)
local COL_OFF = Color3.fromRGB(48, 55, 72)
local COL_BG = Color3.fromRGB(18, 20, 30)
local COL_TXT = Color3.fromRGB(240, 242, 250)
local COL_DIM = Color3.fromRGB(150, 160, 180)

local S = {
  on = false,
  speed = 70,      -- studs per second
  look = false,    -- fly along the camera look direction
  smooth = 12,     -- velocity response (higher = snappier)
  gui = nil, frame = nil, status = nil, flyBtn = nil, lookBtn = nil, spdLabel = nil, smLabel = nil,
  lv = nil, att = nil, root = nil, hum = nil,
  conns = {},
  keys = {},
  holdUp = false, holdDown = false,
}

local function setp(obj, prop, value)
  local ok = pcall(function() obj[prop] = value end)
  return ok
end

local function connect(sig, fn)
  local c = sig:Connect(fn)
  S.conns[#S.conns + 1] = c
  return c
end

local function loadCfg()
  pcall(function()
    if type(isfile) == "function" and type(readfile) == "function" and isfile(CFG_FILE) then
      local t = readfile(CFG_FILE)
      if type(t) ~= "string" then return end
      local sp = t:match('"speed"%s*:%s*([%d%.]+)')
      if sp then S.speed = math.clamp(tonumber(sp) or 70, 10, 400) end
      local sm = t:match('"smooth"%s*:%s*([%d%.]+)')
      if sm then S.smooth = math.clamp(tonumber(sm) or 12, 2, 40) end
      if t:find('"look"%s*:%s*true') then S.look = true end
    end
  end)
end

local function saveCfg()
  pcall(function()
    if type(writefile) == "function" then
      writefile(CFG_FILE, string.format('{"speed":%d,"smooth":%d,"look":%s}', math.floor(S.speed + 0.5), math.floor(S.smooth + 0.5), S.look and "true" or "false"))
    end
  end)
end

-- ===== character rig =====
local function getRig()
  local char = LP.Character
  if not char then return nil end
  local root = char:FindFirstChild("HumanoidRootPart")
  local hum = char:FindFirstChildOfClass("Humanoid")
  if root and root:IsA("BasePart") and hum and hum.Health > 0 then
    return root, hum
  end
  return nil
end

local function destroyRig()
  if S.lv then pcall(function() S.lv:Destroy() end) end
  if S.att then pcall(function() S.att:Destroy() end) end
  S.lv, S.att, S.root = nil, nil, nil
end

local function buildRig(root)
  destroyRig()
  local att = Instance.new("Attachment")
  att.Name = "IllegalFlyAtt"
  att.Parent = root
  local lv = Instance.new("LinearVelocity")
  lv.Name = "IllegalFlyLV"
  lv.Attachment0 = att
  setp(lv, "RelativeTo", Enum.ActuatorRelativeTo.World)
  setp(lv, "VelocityConstraintMode", Enum.VelocityConstraintMode.Vector)
  setp(lv, "ForceLimitMode", Enum.ForceLimitMode.PerAxis)
  setp(lv, "MaxForce", Vector3.new(1e6, 1e6, 1e6))
  if not setp(lv, "VectorVelocity", Vector3.zero) then setp(lv, "Velocity", Vector3.zero) end
  lv.Parent = root
  S.att = att
  S.lv = lv
  S.root = root
end

local function driveConstraint(vel)
  if S.lv and S.lv.Parent then
    if not setp(S.lv, "VectorVelocity", vel) then setp(S.lv, "Velocity", vel) end
    return true
  end
  return false
end

-- ===== flight tick =====
local lastUi = 0
local function pushStatus(pos, vel)
  if not S.status then return end
  local now = os.clock()
  if now - lastUi < 0.1 then return end
  lastUi = now
  if not S.on then
    S.status.Text = "FLY: OFF  [F]"
  else
    S.status.Text = string.format("FLY: ON  y=%.0f  spd=%.0f  x%d", pos and pos.Y or 0, vel and vel.Magnitude or 0, math.floor(S.speed + 0.5))
  end
end

local function step(dt)
  if not S.on then return end
  local root, hum = getRig()
  if not root then
    destroyRig()
    return
  end
  if S.root ~= root or (S.att and S.att.Parent ~= root) then buildRig(root) end
  S.hum = hum
  if hum.PlatformStand ~= true then pcall(function() hum.PlatformStand = true end) end
  pcall(function() hum:ChangeState(Enum.HumanoidStateType.Physics) end)

  local cam = Workspace.CurrentCamera
  local camCf = (cam and cam.CFrame) or root.CFrame
  local look = camCf.LookVector
  local flatLook = Vector3.new(look.X, 0, look.Z)
  if flatLook.Magnitude < 1e-3 then flatLook = Vector3.new(0, 0, -1) else flatLook = flatLook.Unit end
  local flatRight = Vector3.new(camCf.RightVector.X, 0, camCf.RightVector.Z)
  if flatRight.Magnitude < 1e-3 then flatRight = Vector3.new(1, 0, 0) else flatRight = flatRight.Unit end

  local move = Vector3.zero
  local k = S.keys
  if k.w then move += flatLook end
  if k.s then move -= flatLook end
  if k.d then move += flatRight end
  if k.a then move -= flatRight end
  if move.Magnitude < 0.01 then
    local md = hum.MoveDirection
    if md and md.Magnitude > 0.1 then
      move = Vector3.new(md.X, 0, md.Z)
    end
  end
  if move.Magnitude > 1 then move = move.Unit end

  local vertical = 0
  if k.up or S.holdUp then vertical += 1 end
  if k.down or S.holdDown then vertical -= 1 end

  local dir
  if S.look then
    dir = look + move * 0.6 + Vector3.new(0, vertical, 0) * 0.8
  else
    dir = move + Vector3.new(0, vertical, 0)
  end
  if dir.Magnitude > 1 then dir = dir.Unit end
  local target = dir * S.speed

  local d = math.clamp(dt or 0.016, 0.001, 0.1)
  local cur = root.AssemblyLinearVelocity
  local vel = cur:Lerp(target, 1 - math.exp(-d * S.smooth))
  if not driveConstraint(vel) then
    pcall(function() root.AssemblyLinearVelocity = vel end)
  end

  local flatVel = Vector3.new(vel.X, 0, vel.Z)
  if flatVel.Magnitude > 6 then
    local want = CFrame.lookAt(root.Position, root.Position + flatVel)
    pcall(function()
      root.CFrame = root.CFrame:Lerp(want, math.clamp(d * 8, 0, 1))
    end)
  end

  pushStatus(root.Position, vel)
end

-- ===== toggle / stop =====
local refreshUi

local function setFly(on)
  on = on and true or false
  if S.on == on then return end
  if on then
    local root, hum = getRig()
    if not root then
      if refreshUi then refreshUi() end
      return
    end
    S.on = true
    buildRig(root)
    S.hum = hum
    pcall(function() hum.PlatformStand = true end)
  else
    S.on = false
    local hum = S.hum
    local root = S.root
    destroyRig()
    if hum then
      pcall(function() hum.PlatformStand = false end)
      pcall(function() hum:ChangeState(Enum.HumanoidStateType.Freefall) end)
    end
    if root and root.Parent then
      pcall(function() root.AssemblyLinearVelocity = Vector3.new(0, 0, 0) end)
    end
    S.hum = nil
  end
  if refreshUi then refreshUi() end
  pushStatus(nil, nil)
end

local function stopAll()
  pcall(function() setFly(false) end)
  for _, c in ipairs(S.conns) do pcall(function() c:Disconnect() end) end
  S.conns = {}
  destroyRig()
  if S.gui then pcall(function() S.gui:Destroy() end) end
  S.gui = nil
  if genv.IllegalFlyStop == stopAll then genv.IllegalFlyStop = nil end
end

-- ===== UI =====
local function mkBtn(parent, text, x, y, w, h, size)
  local b = Instance.new("TextButton")
  b.AutoButtonColor = true
  b.BackgroundColor3 = COL_OFF
  b.BorderSizePixel = 0
  b.TextColor3 = COL_TXT
  b.Font = Enum.Font.GothamBold
  b.TextSize = size or 13
  b.Text = text
  b.Position = UDim2.new(0, x, 0, y)
  b.Size = UDim2.new(0, w, 0, h)
  b.Parent = parent
  local c = Instance.new("UICorner")
  c.CornerRadius = UDim.new(0, 6)
  c.Parent = b
  return b
end

local function buildUi()
  local pg = LP:FindFirstChildOfClass("PlayerGui")
  if not pg then
    local ok, res = pcall(function() return LP:WaitForChild("PlayerGui", 5) end)
    pg = ok and res or nil
  end
  if not pg then return end

  local g = Instance.new("ScreenGui")
  g.Name = "IllegalFlyGui"
  g.ResetOnSpawn = false
  g.IgnoreGuiInset = true
  g.DisplayOrder = 60
  g.Parent = pg
  S.gui = g

  local f = Instance.new("Frame")
  f.Name = "Panel"
  f.BackgroundColor3 = COL_BG
  f.BackgroundTransparency = 0.08
  f.BorderSizePixel = 0
  f.Position = UDim2.new(0, 8, 0, 420)
  f.Size = UDim2.new(0, 236, 0, 242)
  f.Active = true
  f.Parent = g
  S.frame = f
  local fc = Instance.new("UICorner")
  fc.CornerRadius = UDim.new(0, 10)
  fc.Parent = f

  local title = Instance.new("TextLabel")
  title.BackgroundTransparency = 1
  title.TextColor3 = COL_TXT
  title.Font = Enum.Font.GothamBlack
  title.TextSize = 14
  title.Text = "ILLEGAL FLY  v1"
  title.Position = UDim2.new(0, 10, 0, 6)
  title.Size = UDim2.new(0, 216, 0, 20)
  title.TextXAlignment = Enum.TextXAlignment.Left
  title.Parent = f

  -- drag by the title
  do
    local dragging, dragStart, startPos = false, nil, nil
    title.InputBegan:Connect(function(input)
      if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = f.Position
        input.Changed:Connect(function()
          if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
      end
    end)
    UIS.InputChanged:Connect(function(input)
      if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local dx = input.Position.X - dragStart.X
        local dy = input.Position.Y - dragStart.Y
        f.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + dx, startPos.Y.Scale, startPos.Y.Offset + dy)
      end
    end)
  end

  local status = Instance.new("TextLabel")
  status.BackgroundTransparency = 1
  status.TextColor3 = COL_DIM
  status.Font = Enum.Font.Gotham
  status.TextSize = 12
  status.Text = "FLY: OFF  [F]"
  status.Position = UDim2.new(0, 10, 0, 28)
  status.Size = UDim2.new(0, 216, 0, 18)
  status.TextXAlignment = Enum.TextXAlignment.Left
  status.Parent = f
  S.status = status

  local fly = mkBtn(f, "FLY: OFF  [F]", 8, 52, 220, 34, 15)
  fly.MouseButton1Click:Connect(function() setFly(not S.on) end)
  S.flyBtn = fly

  local look = mkBtn(f, "LOOK: OFF", 8, 92, 108, 30)
  look.MouseButton1Click:Connect(function()
    S.look = not S.look
    saveCfg()
    if refreshUi then refreshUi() end
  end)
  S.lookBtn = look

  local unload = mkBtn(f, "UNLOAD [H]", 128, 92, 100, 30)
  unload.MouseButton1Click:Connect(function() pcall(stopAll) end)

  local spdMinus = mkBtn(f, "SPEED -", 8, 128, 68, 30)
  spdMinus.MouseButton1Click:Connect(function()
    S.speed = math.clamp(S.speed - 10, 10, 400)
    saveCfg()
    if refreshUi then refreshUi() end
  end)
  local spdLabel = Instance.new("TextLabel")
  spdLabel.BackgroundTransparency = 1
  spdLabel.TextColor3 = COL_TXT
  spdLabel.Font = Enum.Font.GothamBold
  spdLabel.TextSize = 12
  spdLabel.Text = "SPD 70"
  spdLabel.Position = UDim2.new(0, 78, 0, 128)
  spdLabel.Size = UDim2.new(0, 68, 0, 30)
  spdLabel.Parent = f
  S.spdLabel = spdLabel
  local spdPlus = mkBtn(f, "SPEED +", 148, 128, 80, 30)
  spdPlus.MouseButton1Click:Connect(function()
    S.speed = math.clamp(S.speed + 10, 10, 400)
    saveCfg()
    if refreshUi then refreshUi() end
  end)

  local up = mkBtn(f, "UP  (hold)", 8, 164, 108, 30)
  up.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then S.holdUp = true end
  end)
  up.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then S.holdUp = false end
  end)
  local down = mkBtn(f, "DOWN  (hold)", 128, 164, 100, 30)
  down.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then S.holdDown = true end
  end)
  down.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then S.holdDown = false end
  end)

  local smMinus = mkBtn(f, "SMOOTH -", 8, 200, 108, 30)
  smMinus.MouseButton1Click:Connect(function()
    S.smooth = math.clamp(S.smooth - 2, 2, 40)
    saveCfg()
    if refreshUi then refreshUi() end
  end)
  local smPlus = mkBtn(f, "SMOOTH +", 128, 200, 100, 30)
  smPlus.MouseButton1Click:Connect(function()
    S.smooth = math.clamp(S.smooth + 2, 2, 40)
    saveCfg()
    if refreshUi then refreshUi() end
  end)
  S.smLabel = nil

  refreshUi = function()
    if S.flyBtn then
      S.flyBtn.Text = S.on and "FLY: ON  [F]" or "FLY: OFF  [F]"
      S.flyBtn.BackgroundColor3 = S.on and COL_ON or COL_OFF
    end
    if S.lookBtn then
      S.lookBtn.Text = S.look and "LOOK: ON" or "LOOK: OFF"
      S.lookBtn.BackgroundColor3 = S.look and COL_ON or COL_OFF
    end
    if S.spdLabel then S.spdLabel.Text = string.format("SPD %d", math.floor(S.speed + 0.5)) end
  end
  refreshUi()
  pushStatus(nil, nil)
end

-- ===== inputs =====
local KEYMAP = {
  [Enum.KeyCode.W] = "w",
  [Enum.KeyCode.A] = "a",
  [Enum.KeyCode.S] = "s",
  [Enum.KeyCode.D] = "d",
  [Enum.KeyCode.Space] = "up",
  [Enum.KeyCode.LeftShift] = "down",
  [Enum.KeyCode.LeftControl] = "down",
}

local function onInputBegan(input, gp)
  if gp then return end
  if input.KeyCode == Enum.KeyCode.F then
    setFly(not S.on)
    return
  end
  if input.KeyCode == Enum.KeyCode.H then
    pcall(stopAll)
    return
  end
  local n = KEYMAP[input.KeyCode]
  if n then S.keys[n] = true end
end

local function onInputEnded(input)
  local n = KEYMAP[input.KeyCode]
  if n then S.keys[n] = false end
end

-- ===== boot =====
loadCfg()
local okUi, errUi = pcall(buildUi)
if not okUi then warn("[IllegalFly] UI error: " .. tostring(errUi)) end

connect(UIS.InputBegan, onInputBegan)
connect(UIS.InputEnded, onInputEnded)
connect(RunService.RenderStepped, step)
connect(LP.CharacterAdded, function()
  S.keys = {}
  S.root = nil
  if S.on then
    -- rig rebuilds itself on the next tick
  end
end)

genv.IllegalFlyStop = stopAll

return "Illegal Fly v1 loaded: press F (or tap FLY) to fly"
