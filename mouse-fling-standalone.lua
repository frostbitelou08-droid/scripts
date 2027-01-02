-- Point at another player and press E. Use only one running copy at a time.
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local me=Players.LocalPlayer
if not me then return end
local env=(getgenv and getgenv()) or _G
if env.MouseFlingStop then pcall(env.MouseFlingStop) end
local state={alive=true,enabled=true,busy=false}
local mouse=me:GetMouse()
local function status(s) if state.label then state.label.Text=s end end
local function characterParts()
 local c=me.Character
 local h=c and c:FindFirstChildOfClass("Humanoid")
 local r=c and c:FindFirstChild("HumanoidRootPart")
 if c and h and r and h.Health>0 then return c,h,r end
end
local function getTarget()
 local part=mouse.Target
 local model=part and part:FindFirstAncestorOfClass("Model")
 local player=model and Players:GetPlayerFromCharacter(model)
 if not player or player==me then return end
 local character=player.Character
 local hum=character and character:FindFirstChildOfClass("Humanoid")
 local root=character and character:FindFirstChild("HumanoidRootPart")
 if root and hum and hum.Health>0 then return player,root end
end
local function fling()
 if not state.alive or not state.enabled or state.busy then return end
 local player,target=getTarget()
 local character,hum,root=characterParts()
 if not player then status("Point at a player, then press E");return end
 if not root then status("Waiting for your character");return end
 state.busy=true
 task.spawn(function()
  local original=root.CFrame
  local oldLinear=root.AssemblyLinearVelocity
  local oldAngular=root.AssemblyAngularVelocity
  local oldAuto=hum.AutoRotate
  local deadline=os.clock()+0.7
  local ok,err=xpcall(function()
   status("Flinging "..player.Name)
   hum.AutoRotate=false
   while state.alive and state.enabled and os.clock()<deadline and root.Parent==character and target.Parent and me.Character==character do
    root.CFrame=target.CFrame*CFrame.new(0,0.5,0)
    root.AssemblyLinearVelocity=Vector3.new(0,250,0)
    root.AssemblyAngularVelocity=Vector3.new(0,180,0)
    RunService.Heartbeat:Wait()
   end
  end, function(e)return tostring(e)end)
  pcall(function()
   if root.Parent==character and me.Character==character then
    root.AssemblyLinearVelocity=Vector3.zero
    root.AssemblyAngularVelocity=Vector3.zero
    root.CFrame=original
    root.AssemblyLinearVelocity=oldLinear
    root.AssemblyAngularVelocity=oldAngular
   end
   if hum.Parent==character then hum.AutoRotate=oldAuto end
  end)
  state.busy=false
  if state.alive then status(ok and "Ready: point at a player and press E" or ("Error: "..err)) end
 end)
end
local function makeUI(parent)
 local gui=Instance.new("ScreenGui");gui.Name="MouseFling";gui.ResetOnSpawn=false;gui.Parent=parent
 local frame=Instance.new("Frame");frame.Size=UDim2.fromOffset(260,120);frame.Position=UDim2.new(0,20,0.5,-60);frame.BackgroundColor3=Color3.fromRGB(26,26,34);frame.Active=true;frame.Draggable=true;frame.Parent=gui
 local round=Instance.new("UICorner");round.CornerRadius=UDim.new(0,8);round.Parent=frame
 local label=Instance.new("TextLabel");label.Size=UDim2.new(1,-16,0,42);label.Position=UDim2.fromOffset(8,4);label.BackgroundTransparency=1;label.TextColor3=Color3.new(1,1,1);label.TextSize=13;label.TextWrapped=true;label.Text="Ready: point at a player and press E";label.Parent=frame;state.label=label
 local toggle=Instance.new("TextButton");toggle.Size=UDim2.fromOffset(116,30);toggle.Position=UDim2.fromOffset(8,52);toggle.Text="FLING: ON";toggle.Parent=frame
 toggle.Activated:Connect(function()state.enabled=not state.enabled;toggle.Text=state.enabled and "FLING: ON" or "FLING: OFF" end)
 local close=Instance.new("TextButton");close.Size=UDim2.fromOffset(116,30);close.Position=UDim2.fromOffset(136,52);close.Text="STOP";close.Parent=frame
 close.Activated:Connect(function()if env.MouseFlingStop then env.MouseFlingStop() end end)
 local hint=Instance.new("TextLabel");hint.BackgroundTransparency=1;hint.TextColor3=Color3.fromRGB(190,190,200);hint.Size=UDim2.new(1,-16,0,25);hint.Position=UDim2.fromOffset(8,89);hint.Text="Aim with mouse  •  E to fling";hint.TextSize=12;hint.Parent=frame
 state.gui=gui
end
local guiParent
if type(gethui)=="function" then local ok,p=pcall(gethui);if ok then guiParent=p end end
guiParent=guiParent or me:FindFirstChildOfClass("PlayerGui") or me:WaitForChild("PlayerGui",10)
if guiParent then local ok,err=pcall(makeUI,guiParent);if not ok then warn("[MouseFling] UI:",err) end end
state.input=UIS.InputBegan:Connect(function(input,processed)
 if not processed and not UIS:GetFocusedTextBox() and input.KeyCode==Enum.KeyCode.E then fling() end
end)
local function stop()
 state.alive=false;state.enabled=false
 if state.input then state.input:Disconnect() end
 if state.gui then state.gui:Destroy() end
 if env.MouseFlingStop==stop then env.MouseFlingStop=nil end
end
env.MouseFlingStop=stop
print("[MouseFling] Ready: point at a player and press E.")

