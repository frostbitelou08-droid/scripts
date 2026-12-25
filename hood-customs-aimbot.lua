--[[
    Hood Customs - Aimbot v1   (Roblox / Delta executor, MuMu Player)
    - Camera aimbot: smoothly lock the camera onto the closest enemy inside the FOV circle
    - Silent aim: keep the game's own aim remote (MainEvent "UpdateMousePos") on the target and
      flick the camera so the shot ray through your cursor goes straight through them
    - Triggerbot: fire the equipped tool automatically when a target is in range
    - FOV circle, target highlight, small draggable panel

    Load in Delta:
      loadstring(game:HttpGet("https://raw.githubusercontent.com/frostbitelou08-droid/scripts/main/hood-customs-aimbot.lua"))()

    Keys: Z = toggle aimbot, X = toggle silent aim, C = toggle triggerbot
]]

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local LP = Players.LocalPlayer

-- ===== settings =====
local PART_MODES = { "HumanoidRootPart", "Head", "Closest", "Torso" }
local CONFIG = {
    aim = true,          -- camera aimbot
    silent = true,       -- silent aim (UpdateMousePos + camera flick + Shoot table redirect)
    trigger = false,     -- auto fire when a target is in range
    wall = false,        -- only target enemies the camera can actually see (map wall check)
    predict = true,      -- lead moving targets
    sticky = true,       -- keep the current target while it stays in FOV
    part = 1,            -- aim part: 1 = HumanoidRootPart, 2 = Head, 3 = Closest, 4 = Torso
    fov = 130,           -- FOV circle: radius = fov/180 * half of the screen width
    smooth = 30,         -- camera smoothness: 0 = instant snap, higher = slower
    predTime = 0.10,     -- seconds of velocity lead
}

-- ===== state =====
local conns = {}
local target = nil          -- Player
local targetPart = nil      -- BasePart
local aimPos = Vector3.zero -- predicted point to aim at
local haveTarget = false
local flickSaved = nil
local trigLast = 0
local lastStatus = 0
local velCache = setmetatable({}, { __mode = "k" })
local crewCache = setmetatable({}, { __mode = "k" })
local mainEvent = nil

local COL_ON = Color3.fromRGB(40, 90, 150)
local COL_OFF = Color3.fromRGB(48, 55, 72)
local COL_BG = Color3.fromRGB(18, 20, 30)
local COL_TXT = Color3.fromRGB(240, 242, 250)

-- ===== unload a previous copy =====
local genv = (type(getgenv) == "function" and getgenv()) or _G
if type(genv.HoodAimbotUnload) == "function" then pcall(genv.HoodAimbotUnload) end

local function connect(sig, fn)
    local c = sig:Connect(fn)
    conns[#conns + 1] = c
    return c
end

-- ===== small helpers =====
local function screenDist(cam, pos)
    local sp, on = cam:WorldToViewportPoint(pos)
    if not on or sp.Z <= 0 then return math.huge end
    local vs = cam.ViewportSize
    local dx = sp.X - vs.X * 0.5
    local dy = sp.Y - vs.Y * 0.5
    return math.sqrt(dx * dx + dy * dy)
end

local function fovPx(cam)
    return (CONFIG.fov / 180) * (cam.ViewportSize.X * 0.5)
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function wallClear(cam, part, char)
    if not CONFIG.wall then return true end
    rayParams.FilterDescendantsInstances = { LP.Character, char }
    local origin = cam.CFrame.Position
    local dir = part.Position - origin
    if dir.Magnitude < 0.1 then return true end
    return workspace:Raycast(origin, dir, rayParams) == nil
end

local function crewOf(p)
    local now = os.clock()
    local c = crewCache[p]
    if c and now - c.t < 5 then return c.v end
    local v = nil
    pcall(function()
        local df = p:FindFirstChild("DataFolder")
        local info = df and df:FindFirstChild("Information")
        local crew = info and info:FindFirstChild("Crew")
        if crew and crew:IsA("ValueBase") then
            local s = tostring(crew.Value)
            if s ~= "" then v = s end
        end
    end)
    crewCache[p] = { t = now, v = v }
    return v
end

local function isEnemy(p)
    if p == LP then return false end
    local ch = p.Character
    if not ch then return false end
    local hum = ch:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return false end
    local lt = LP.Team
    if lt ~= nil and p.Team == lt then return false end
    local a, b = crewOf(LP), crewOf(p)
    if a and b and a == b then return false end
    return true
end

local BODY_PARTS = {
    "Head", "UpperTorso", "LowerTorso", "Torso", "HumanoidRootPart",
    "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand",
    "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot",
    "Left Arm", "Right Arm", "Left Leg", "Right Leg",
}

local function pickPart(char, cam)
    local mode = PART_MODES[CONFIG.part] or "HumanoidRootPart"
    local root = char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
    if mode == "HumanoidRootPart" then return root or char:FindFirstChild("Head") end
    if mode == "Head" then return char:FindFirstChild("Head") or root end
    if mode == "Torso" then return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or root end
    -- Closest: whatever body part sits nearest the crosshair
    local vs = cam.ViewportSize
    local cx, cy = vs.X * 0.5, vs.Y * 0.5
    local best, bestD = nil, math.huge
    for _, name in ipairs(BODY_PARTS) do
        local p = char:FindFirstChild(name)
        if p and p:IsA("BasePart") then
            local sp, on = cam:WorldToViewportPoint(p.Position)
            if on and sp.Z > 0 then
                local dx, dy = sp.X - cx, sp.Y - cy
                local d = math.sqrt(dx * dx + dy * dy)
                if d < bestD then best, bestD = p, d end
            end
        end
    end
    return best or root
end

-- Velocity measured from how the position actually changes (AssemblyLinearVelocity can be
-- spoofed by the game's anti-lock on moving players).
local function measuredVel(p, root)
    local now = os.clock()
    local pos = root.Position
    local s = velCache[p]
    if not s then
        velCache[p] = { pos = pos, t = now, vel = Vector3.zero }
        return Vector3.zero
    end
    if (pos - s.pos).Magnitude > 0.001 then
        local el = now - s.t
        if el > 0.004 then
            local inst = (pos - s.pos) / el
            if inst.Magnitude < 300 then
                s.vel = s.vel:Lerp(inst, 0.6)
            else
                s.vel = Vector3.zero
            end
            s.pos, s.t = pos, now
        end
    elseif now - s.t > 0.2 then
        s.vel = s.vel * 0.8
    end
    return s.vel
end

local function computeAimPos(p, ch, part)
    if not CONFIG.predict then return part.Position end
    local root = ch:FindFirstChild("HumanoidRootPart") or part
    local v = measuredVel(p, root)
    return part.Position + v * CONFIG.predTime
end

-- ===== target selection =====
local function refreshTarget(cam)
    local radius = fovPx(cam)

    -- sticky: stay on the current target while it is still valid and inside the FOV
    if CONFIG.sticky and target and target.Parent == Players and isEnemy(target) then
        local ch = target.Character
        if ch then
            local part = pickPart(ch, cam)
            if part and screenDist(cam, part.Position) <= radius and wallClear(cam, part, ch) then
                targetPart = part
                aimPos = computeAimPos(target, ch, part)
                haveTarget = true
                return
            end
        end
    end

    local best, bestD, bestPart = nil, math.huge, nil
    for _, p in ipairs(Players:GetPlayers()) do
        if isEnemy(p) then
            local ch = p.Character
            local part = ch and pickPart(ch, cam)
            if part then
                local d = screenDist(cam, part.Position)
                if d <= radius and d < bestD then
                    if wallClear(cam, part, ch) then
                        best, bestD, bestPart = p, d, part
                    end
                end
            end
        end
    end

    target = best
    targetPart = bestPart
    if best and bestPart then
        haveTarget = true
        aimPos = computeAimPos(best, best.Character, bestPart)
    else
        haveTarget = false
    end
end

-- ===== main event (silent aim) =====
local function getMainEvent()
    if not (mainEvent and mainEvent.Parent) then
        mainEvent = RS:FindFirstChild("MainEvent")
    end
    return mainEvent
end

local function holdingTool()
    local ch = LP.Character
    return ch ~= nil and ch:FindFirstChildOfClass("Tool") ~= nil
end

local function sendAim(pos)
    local ev = getMainEvent()
    if ev then
        pcall(function() ev:FireServer("UpdateMousePos", pos) end)
    end
end

local function silentActive()
    return CONFIG.silent and haveTarget and targetPart and targetPart.Parent and holdingTool()
end

local function silentPush()
    if silentActive() then sendAim(aimPos) end
end

-- Point the camera so the ray through the cursor goes through the target, then put the real
-- camera back at RenderPriority.First before the camera module reads it.
local function flickCamera(aim)
    local cam = workspace.CurrentCamera
    if not cam then return end
    local head = LP.Character and LP.Character:FindFirstChild("Head")
    local camPos = head and head.Position or cam.CFrame.Position
    local to = aim - camPos
    if to.Magnitude < 0.05 then return end
    local real = cam.CFrame
    local base = CFrame.lookAt(camPos, aim)
    cam.CFrame = base
    local mp = UIS:GetMouseLocation()
    local ray = cam:ViewportPointToRay(mp.X, mp.Y).Direction
    local toTarget = to.Unit
    local axis = ray:Cross(toTarget)
    if axis.Magnitude >= 1e-5 then
        local angle = math.acos(math.clamp(ray:Dot(toTarget), -1, 1))
        cam.CFrame = CFrame.new(camPos) * CFrame.fromAxisAngle(axis.Unit, angle) * base.Rotation
    end
    flickSaved = real
end

RunService:BindToRenderStep("HCFlickRestore", Enum.RenderPriority.First.Value, function()
    if flickSaved then
        local cam = workspace.CurrentCamera
        if cam then cam.CFrame = flickSaved end
        flickSaved = nil
    end
end)

-- Camera aimbot: runs right after Roblox's own camera update every frame
RunService:BindToRenderStep("HCCameraAim", Enum.RenderPriority.Camera.Value + 1, function(dt)
    if not CONFIG.aim or not haveTarget or not targetPart or not targetPart.Parent then return end
    local cam = workspace.CurrentCamera
    if not cam then return end
    local cf = cam.CFrame
    if (aimPos - cf.Position).Magnitude < 0.1 then return end
    local want = CFrame.lookAt(cf.Position, aimPos)
    if CONFIG.smooth <= 0 then
        cam.CFrame = want
    else
        local k = 1 - math.exp(-((100 - CONFIG.smooth) / 100) * 40 * dt)
        cam.CFrame = cf:Lerp(want, k)
    end
end)

-- ===== triggerbot =====
local function tryTrigger()
    if not CONFIG.trigger or not haveTarget or not targetPart then return end
    local ch = LP.Character
    local tool = ch and ch:FindFirstChildOfClass("Tool")
    if not tool then return end
    local cam = workspace.CurrentCamera
    if not cam then return end
    local now = os.clock()
    if now - trigLast < 0.13 then return end
    local d = screenDist(cam, targetPart.Position)
    local limit = CONFIG.silent and fovPx(cam) or 48
    if d > limit then return end
    trigLast = now
    pcall(function() tool:Activate() end)
end

-- ===== optional: redirect the game's Shoot remote at the target too =====
do
    local okHook = pcall(function()
        if type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" then return end
        local oldNamecall
        oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
            local method = getnamecallmethod()
            if method == "FireServer" and self and self.Name == "MainEvent" then
                local a = { ... }
                if a[1] == "Shoot" and CONFIG.silent and haveTarget and targetPart and targetPart.Parent then
                    pcall(function()
                        local groups = a[2]
                        local hits = type(groups) == "table" and groups[1]
                        if type(hits) == "table" then
                            for _, t in pairs(hits) do
                                if type(t) == "table" then t.Instance = targetPart end
                            end
                        end
                        local parts = type(groups) == "table" and groups[2]
                        if type(parts) == "table" then
                            for _, t in pairs(parts) do
                                if type(t) == "table" then
                                    t.thePart = targetPart
                                    t.theOffset = CFrame.new()
                                end
                            end
                        end
                    end)
                end
                return oldNamecall(self, table.unpack(a))
            end
            return oldNamecall(self, ...)
        end)
    end)
end

-- ===== UI =====
local gui = Instance.new("ScreenGui")
gui.Name = "HoodCustomsAimbot"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = LP:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.new(0, 252, 0, 330)
panel.Position = UDim2.new(0, 16, 0, 120)
panel.BackgroundColor3 = COL_BG
panel.BackgroundTransparency = 0.08
panel.BorderSizePixel = 0
panel.Active = true
panel.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = panel

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(70, 110, 190)
stroke.Thickness = 1.5
stroke.Transparency = 0.25
stroke.Parent = panel

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -70, 0, 26)
title.Position = UDim2.new(0, 10, 0, 4)
title.BackgroundTransparency = 1
title.Text = "HOOD CUSTOMS AIMBOT  v1"
title.TextColor3 = COL_TXT
title.TextXAlignment = Enum.TextXAlignment.Left
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.Parent = panel

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -16, 0, 32)
status.Position = UDim2.new(0, 8, 0, 30)
status.BackgroundTransparency = 1
status.Text = "Target: none"
status.TextColor3 = Color3.fromRGB(190, 220, 255)
status.TextXAlignment = Enum.TextXAlignment.Left
status.Font = Enum.Font.GothamMedium
status.TextSize = 11
status.Parent = panel

local function mkButton(x, y, w, h, text, onClick)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, w, 0, h)
    b.Position = UDim2.new(0, x, 0, y)
    b.BackgroundColor3 = COL_OFF
    b.BorderSizePixel = 0
    b.Text = text
    b.TextColor3 = COL_TXT
    b.Font = Enum.Font.GothamMedium
    b.TextSize = 12
    b.AutoButtonColor = false
    b.Parent = panel
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 7)
    c.Parent = b
    b.MouseButton1Click:Connect(onClick)
    return b
end

local function mkValue(x, y, w, h, text)
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(0, w, 0, h)
    l.Position = UDim2.new(0, x, 0, y)
    l.BackgroundTransparency = 1
    l.Text = text
    l.TextColor3 = COL_TXT
    l.Font = Enum.Font.GothamBold
    l.TextSize = 12
    l.Parent = panel
    return l
end

local btnAim, btnSilent, btnTrigger, btnWall, btnPredict, btnSticky, btnPart
local lblFov, lblSmooth, lblPred

local function onOff(v) return v and "ON" or "OFF" end

local function refreshUI()
    if not btnAim then return end
    btnAim.Text = "AIMBOT: " .. onOff(CONFIG.aim)
    btnAim.BackgroundColor3 = CONFIG.aim and COL_ON or COL_OFF
    btnSilent.Text = "SILENT: " .. onOff(CONFIG.silent)
    btnSilent.BackgroundColor3 = CONFIG.silent and COL_ON or COL_OFF
    btnTrigger.Text = "TRIGGER: " .. onOff(CONFIG.trigger)
    btnTrigger.BackgroundColor3 = CONFIG.trigger and COL_ON or COL_OFF
    btnWall.Text = "WALL: " .. onOff(CONFIG.wall)
    btnWall.BackgroundColor3 = CONFIG.wall and COL_ON or COL_OFF
    btnPredict.Text = "PREDICT: " .. onOff(CONFIG.predict)
    btnPredict.BackgroundColor3 = CONFIG.predict and COL_ON or COL_OFF
    btnSticky.Text = "STICKY: " .. onOff(CONFIG.sticky)
    btnSticky.BackgroundColor3 = CONFIG.sticky and COL_ON or COL_OFF
    local mode = PART_MODES[CONFIG.part] or "?"
    if mode == "HumanoidRootPart" then mode = "Root" end
    btnPart.Text = "PART: " .. mode
    lblFov.Text = "FOV: " .. CONFIG.fov
    lblSmooth.Text = "SMOOTH: " .. CONFIG.smooth
    lblPred.Text = "PRED: " .. string.format("%.2f", CONFIG.predTime)
end

btnAim = mkButton(8, 64, 114, 26, "AIMBOT: ON", function() CONFIG.aim = not CONFIG.aim; refreshUI() end)
btnSilent = mkButton(130, 64, 114, 26, "SILENT: ON", function() CONFIG.silent = not CONFIG.silent; refreshUI() end)
btnTrigger = mkButton(8, 96, 114, 26, "TRIGGER: OFF", function() CONFIG.trigger = not CONFIG.trigger; refreshUI() end)
btnWall = mkButton(130, 96, 114, 26, "WALL: OFF", function() CONFIG.wall = not CONFIG.wall; refreshUI() end)
btnPredict = mkButton(8, 128, 114, 26, "PREDICT: ON", function() CONFIG.predict = not CONFIG.predict; refreshUI() end)
btnSticky = mkButton(130, 128, 114, 26, "STICKY: ON", function() CONFIG.sticky = not CONFIG.sticky; refreshUI() end)

mkButton(8, 160, 56, 26, "- FOV", function() CONFIG.fov = math.clamp(CONFIG.fov - 10, 20, 400); refreshUI() end)
lblFov = mkValue(68, 160, 116, 26, "FOV: 130")
mkButton(188, 160, 56, 26, "+ FOV", function() CONFIG.fov = math.clamp(CONFIG.fov + 10, 20, 400); refreshUI() end)

mkButton(8, 192, 56, 26, "- SMOOTH", function() CONFIG.smooth = math.clamp(CONFIG.smooth + 5, 0, 95); refreshUI() end)
lblSmooth = mkValue(68, 192, 116, 26, "SMOOTH: 30")
mkButton(188, 192, 56, 26, "+ SMOOTH", function() CONFIG.smooth = math.clamp(CONFIG.smooth - 5, 0, 95); refreshUI() end)

mkButton(8, 224, 56, 26, "- PRED", function() CONFIG.predTime = math.clamp(CONFIG.predTime - 0.02, 0, 0.30); refreshUI() end)
lblPred = mkValue(68, 224, 116, 26, "PRED: 0.10")
mkButton(188, 224, 56, 26, "+ PRED", function() CONFIG.predTime = math.clamp(CONFIG.predTime + 0.02, 0, 0.30); refreshUI() end)

btnPart = mkButton(8, 256, 236, 26, "PART: Root", function()
    CONFIG.part = (CONFIG.part % #PART_MODES) + 1
    refreshUI()
end)

local hint = mkValue(8, 288, 236, 20, "Z aim | X silent | C trigger")
hint.TextSize = 10
hint.TextColor3 = Color3.fromRGB(140, 155, 190)

local btnUnload = mkButton(196, 6, 50, 20, "UNLOAD", function()
    if type(genv.HoodAimbotUnload) == "function" then pcall(genv.HoodAimbotUnload) end
end)
btnUnload.TextSize = 10

refreshUI()

-- drag the panel by its title
do
    local dragging = false
    local dragStart, startPos = nil, nil
    title.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = inp.Position
            startPos = panel.Position
        end
    end)
    connect(UIS.InputEnded, function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    connect(UIS.InputChanged, function(inp)
        if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
            local d = inp.Position - dragStart
            panel.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
end

-- ===== FOV circle (Drawing) =====
local fovCircle = nil
do
    local ok = pcall(function()
        fovCircle = Drawing.new("Circle")
        fovCircle.Thickness = 1.5
        fovCircle.Color = Color3.fromRGB(255, 210, 90)
        fovCircle.Transparency = 0.75
        fovCircle.Filled = false
        fovCircle.Visible = false
    end)
    if not ok then fovCircle = nil end
end

-- ===== target highlight =====
local highlight = nil
do
    local ok = pcall(function()
        highlight = Instance.new("Highlight")
        highlight.FillColor = Color3.fromRGB(80, 220, 120)
        highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
        highlight.FillTransparency = 0.55
        highlight.OutlineTransparency = 0.1
        highlight.Enabled = false
        highlight.Parent = gui
    end)
    if not ok then highlight = nil end
end

-- ===== main loops =====
local function updateVisualsAndStatus(now)
    local cam = workspace.CurrentCamera
    if fovCircle then
        pcall(function()
            local vs = cam.ViewportSize
            fovCircle.Position = Vector2.new(vs.X * 0.5, vs.Y * 0.5)
            fovCircle.Radius = fovPx(cam)
            fovCircle.Visible = CONFIG.aim or CONFIG.silent or CONFIG.trigger
        end)
    end
    if highlight then
        pcall(function()
            if haveTarget and target and target.Character then
                if highlight.Adornee ~= target.Character then highlight.Adornee = target.Character end
                highlight.Enabled = true
            else
                highlight.Enabled = false
            end
        end)
    end
    if now - lastStatus > 0.15 then
        lastStatus = now
        if haveTarget and target then
            local lr = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
            local tr = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
            local dist = (lr and tr) and math.floor((tr.Position - lr.Position).Magnitude + 0.5) or 0
            status.Text = string.format("Target: %s  (%d studs)\nAIM %s | SILENT %s | TRIGGER %s",
                target.Name, dist, onOff(CONFIG.aim), onOff(CONFIG.silent), onOff(CONFIG.trigger))
        else
            status.Text = string.format("Target: none\nAIM %s | SILENT %s | TRIGGER %s",
                onOff(CONFIG.aim), onOff(CONFIG.silent), onOff(CONFIG.trigger))
        end
    end
end

connect(RunService.Heartbeat, function()
    local cam = workspace.CurrentCamera
    if not cam then return end
    local now = os.clock()
    refreshTarget(cam)

    -- silent aim: keep the server's mouse position pinned to the target, and flick the camera
    if silentActive() then
        sendAim(aimPos)
        flickCamera(aimPos)
    end

    tryTrigger()
    updateVisualsAndStatus(now)
end)

connect(RunService.Stepped, silentPush)
connect(RunService.RenderStepped, silentPush)

connect(UIS.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.MouseButton2
        or input.UserInputType == Enum.UserInputType.Touch then
        silentPush()
    end
end)

connect(UIS.InputBegan, function(input, gpe)
    if gpe then return end
    if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
    local k = input.KeyCode
    if k == Enum.KeyCode.Z then
        CONFIG.aim = not CONFIG.aim
        refreshUI()
    elseif k == Enum.KeyCode.X then
        CONFIG.silent = not CONFIG.silent
        refreshUI()
    elseif k == Enum.KeyCode.C then
        CONFIG.trigger = not CONFIG.trigger
        refreshUI()
    end
end)

-- ===== unload =====
local function unload()
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    conns = {}
    pcall(RunService.UnbindFromRenderStep, RunService, "HCFlickRestore")
    pcall(RunService.UnbindFromRenderStep, RunService, "HCCameraAim")
    if flickSaved then
        pcall(function() workspace.CurrentCamera.CFrame = flickSaved end)
        flickSaved = nil
    end
    if fovCircle then pcall(function() fovCircle:Remove() end) fovCircle = nil end
    if gui then pcall(function() gui:Destroy() end) gui = nil end
    if genv.HoodAimbotUnload == unload then genv.HoodAimbotUnload = nil end
end

genv.HoodAimbotUnload = unload
