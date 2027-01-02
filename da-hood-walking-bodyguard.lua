-- Walking bodyguard for Da Hood. Configure the names before running.
-- Damage attribution depends on the game exposing an attacker tag or attribute.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local me = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G
local OWNER_NAME = "tradeblair"
local GUARD_NAME = ("ImSooooShyyyy"):lower()
if not me then warn("[Bodyguard] Local player is not ready. Run it again after joining.");return end
local guardAllowed=me.Name:lower()==GUARD_NAME
if env.DaHoodBodyguardStop then pcall(env.DaHoodBodyguardStop) end
local state = {alive=true, target=nil, targetUntil=0, lastFire=0, oldHumanoid=nil, objects={}, visual={}, watchers={}, following=false}
local function say(text)
 if state.label then state.label.Text=text end
 if state.lastMessage~=text then print("[Bodyguard] "..text);state.lastMessage=text end
end
local function ownerPlayer()
 for _,p in ipairs(Players:GetPlayers()) do
  if p.Name:lower()==OWNER_NAME then return p end
 end
end
local function liveRoot(character)
 local h=character and character:FindFirstChildOfClass("Humanoid")
 local r=character and character:FindFirstChild("HumanoidRootPart")
 if h and r and h.Health>0 then return r,h end
end
local function resolvePlayer(value)
 if typeof(value)=="Instance" then
  if value:IsA("Player") then return value end
  local model=value:IsA("Model") and value or value:FindFirstAncestorOfClass("Model")
  return model and Players:GetPlayerFromCharacter(model) or nil
 elseif type(value)=="number" then
  return Players:GetPlayerByUserId(value)
 elseif type(value)=="string" then
  for _,p in ipairs(Players:GetPlayers()) do if p.Name:lower()==value:lower() then return p end end
 end
end
local function identifyAttacker(victim,hum)
 local char=victim.Character
 for _,container in ipairs({hum,char}) do
  if container then
   for _,name in ipairs({"creator","Creator","attacker","Attacker","LastAttacker"}) do
    local item=container:FindFirstChild(name)
    if item and (item:IsA("ObjectValue") or item:IsA("IntValue") or item:IsA("NumberValue") or item:IsA("StringValue")) then
     local p=resolvePlayer(item.Value)
     if p and p~=me then return p end
    end
    local ok,value=pcall(container.GetAttribute,container,name)
    if ok then
     local p=resolvePlayer(value)
     if p and p~=me then return p end
    end
   end
  end
 end
 return nil
end
local function gunLike(tool)
 if not tool or not tool:IsA("Tool") then return false end
 local name=tool.Name:lower()
 for _,word in ipairs({"gun","revolver","glock","pistol","rifle","smg","shotgun","silencer","tactical","ak47","ar-15"}) do
  if name:find(word,1,true) then return true end
 end
 return tool:FindFirstChild("Ammo",true)~=nil
end
local vimOK,vim=pcall(game.GetService,game,"VirtualInputManager")
local function slotOneInput()
 if vimOK and vim then
  local ok=pcall(function() vim:SendKeyEvent(true,Enum.KeyCode.One,false,game) end)
  if ok then task.delay(0.05,function()pcall(function()vim:SendKeyEvent(false,Enum.KeyCode.One,false,game)end)end);return true end
 end
 if type(keypress)=="function" and type(keyrelease)=="function" then
  local ok=pcall(keypress,0x31)
  if ok then task.delay(0.05,function()pcall(keyrelease,0x31)end);return true end
 end
 return false
end
local function equipSlotOne(character)
 for _,item in ipairs(character:GetChildren()) do if gunLike(item) then return item end end
 if state.slotRequestedAt and os.clock()-state.slotRequestedAt>=0.15 then
  for _,item in ipairs(character:GetChildren()) do if item:IsA("Tool") then return item end end
 end
 if not state.slotRequestedAt or os.clock()-state.slotRequestedAt>=1.2 then
  state.slotRequestedAt=os.clock()
  if not slotOneInput() then say("Can't select slot 1; equip weapon manually") end
 end
end
local function clearObjects(list)
 for _,item in ipairs(list) do pcall(function() item:Destroy() end) end
 table.clear(list)
end
local function clearCharacter()
 if state.oldHumanoid and state.oldHumanoid.Parent and state.oldRotate~=nil then
  pcall(function() state.oldHumanoid.AutoRotate=state.oldRotate end)
 end
 clearObjects(state.objects);clearObjects(state.visual)
 state.root=nil;state.oldHumanoid=nil;state.oldRotate=nil
end
local function setupCharacter(character,root,hum)
 clearCharacter()
 state.root=root;state.oldHumanoid=hum;state.oldRotate=hum.AutoRotate
 -- These cosmetics are created locally and may not appear for other players.
 local light=Instance.new("PointLight")
 light.Name="BodyguardGlow";light.Color=Color3.fromRGB(198,34,55);light.Range=12;light.Brightness=1.2;light.Parent=root
 table.insert(state.visual,light)
 local aura=Instance.new("ParticleEmitter")
 aura.Name="BodyguardAura";aura.Color=ColorSequence.new(Color3.fromRGB(15,15,20),Color3.fromRGB(140,22,42))
 aura.LightEmission=0.35;aura.Rate=16;aura.Lifetime=NumberRange.new(0.5,1.1)
 aura.Speed=NumberRange.new(0.3,1.2);aura.SpreadAngle=Vector2.new(180,180)
 aura.Size=NumberSequence.new(0.35);aura.Parent=root;table.insert(state.visual,aura)
 local highlight=Instance.new("Highlight")
 highlight.Name="BodyguardOutline";highlight.Adornee=character;highlight.DepthMode=Enum.HighlightDepthMode.Occluded
 highlight.FillTransparency=1;highlight.OutlineColor=Color3.fromRGB(220,35,65);highlight.OutlineTransparency=0.25;highlight.Parent=character
 table.insert(state.visual,highlight)
end
local function watchVictim(victim,hum,key)
 local watch=state.watchers[key]
 if watch and watch.character==victim.Character and watch.humanoid==hum then return end
 if watch and watch.connection then watch.connection:Disconnect() end
 watch={character=victim.Character,humanoid=hum,health=hum.Health}
 state.watchers[key]=watch
 watch.connection=hum.HealthChanged:Connect(function(value)
  local previous=watch.health
  watch.health=value
  if previous and value<previous-0.01 then
   task.delay(0.12,function()
    if not state.alive or victim.Character~=watch.character then return end
    local attacker=identifyAttacker(victim,hum)
    if attacker and liveRoot(attacker.Character) then
     state.target=attacker;state.targetUntil=os.clock()+6;state.noAttackerUntil=0
     state.slotRequestedAt=nil
     say("Responding to "..attacker.Name)
    else
     state.noAttackerUntil=os.clock()+3;say("Damage: attacker not identified")
    end
   end)
  end
 end)
end
local function canSee(character,targetCharacter,from,to)
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
 params.FilterDescendantsInstances={character}
 local hit=Workspace:Raycast(from,to-from,params)
 return not hit or (hit.Instance and hit.Instance:IsDescendantOf(targetCharacter))
end
local function aimAndShoot(character,gun,targetRoot)
 local camera=Workspace.CurrentCamera
 if not camera or not gun or not targetRoot then return false end
 if not canSee(character,targetRoot.Parent,camera.CFrame.Position,targetRoot.Position) then return false end
 camera.CFrame=CFrame.lookAt(camera.CFrame.Position,targetRoot.Position)
 if vimOK and vim then
  local size=camera.ViewportSize
  pcall(function() vim:SendMouseMoveEvent(size.X*0.5,size.Y*0.5,game) end)
 end
 -- Let the camera and mouse update before the tool reads its aim.
 task.spawn(function()
  RunService.RenderStepped:Wait()
  if state.alive and gun.Parent==character and targetRoot.Parent
   and state.target and state.target.Character==targetRoot.Parent then
   pcall(function()gun:Activate()end)
  end
 end)
 return true
end
local function createPanel(parent)
 local old=parent:FindFirstChild("FloatingBodyguard")
 if old then old:Destroy() end
 local gui=Instance.new("ScreenGui");gui.Name="FloatingBodyguard";gui.ResetOnSpawn=false;gui.DisplayOrder=10000;gui.Parent=parent
 local frame=Instance.new("Frame");frame.Size=UDim2.fromOffset(270,78);frame.Position=UDim2.new(0,18,0.5,-39)
 frame.BackgroundColor3=Color3.fromRGB(20,20,27);frame.BorderSizePixel=0;frame.Active=true;frame.Draggable=true;frame.Parent=gui
 local corner=Instance.new("UICorner",frame);corner.CornerRadius=UDim.new(0,9)
 local label=Instance.new("TextLabel");label.BackgroundTransparency=1;label.Position=UDim2.fromOffset(10,8);label.Size=UDim2.fromOffset(250,28)
 label.Text="BODYGUARD: starting";label.TextColor3=Color3.fromRGB(245,230,233);label.TextSize=13;label.Font=Enum.Font.GothamSemibold;label.TextWrapped=true;label.Parent=frame
 state.label=label
 local close=Instance.new("TextButton");close.Position=UDim2.fromOffset(10,42);close.Size=UDim2.fromOffset(250,27);close.Text="STOP BODYGUARD"
 close.BackgroundColor3=Color3.fromRGB(110,25,40);close.BorderSizePixel=0;close.TextColor3=Color3.new(1,1,1);close.Font=Enum.Font.GothamBold;close.TextSize=12;close.Parent=frame
 local round=Instance.new("UICorner",close);round.CornerRadius=UDim.new(0,6)
 state.gui=gui;close.Activated:Connect(function()if env.DaHoodBodyguardStop then env.DaHoodBodyguardStop() end end)
 return gui
end
local hiddenParent=nil
if type(gethui)=="function" then
 local ok,value=pcall(gethui)
 if ok and value then hiddenParent=value end
end
local playerGui=me:FindFirstChildOfClass("PlayerGui")
local uiOk,uiError=false,nil
if hiddenParent then uiOk,uiError=pcall(createPanel,hiddenParent) end
if not uiOk then
 playerGui=playerGui or me:WaitForChild("PlayerGui",10)
 if playerGui and playerGui~=hiddenParent then uiOk,uiError=pcall(createPanel,playerGui) end
end
if not uiOk then warn("[Bodyguard] Could not create UI: "..tostring(uiError)) end
local function stop()
 if not state.alive then return end
 state.alive=false
 if state.loop then state.loop:Disconnect() end
 for _,watch in pairs(state.watchers) do if watch.connection then watch.connection:Disconnect() end end
 if state.oldHumanoid and state.oldHumanoid.Parent and state.root then
  pcall(function()state.oldHumanoid:MoveTo(state.root.Position)end)
 end
 clearCharacter()
 if state.gui then state.gui:Destroy() end
 if env.DaHoodBodyguardStop==stop then env.DaHoodBodyguardStop=nil end
end
env.DaHoodBodyguardStop=stop
if not guardAllowed then
 say("Wrong account: run on ImSooooShyyyy")
 return
end
local lastTick=0
state.loop=RunService.Heartbeat:Connect(function()
 if not state.alive or os.clock()-lastTick<0.08 then return end
 lastTick=os.clock()
 local owner=ownerPlayer()
 local ownerRoot,ownerHum
 if owner then ownerRoot,ownerHum=liveRoot(owner.Character) end
 local character=me.Character
 local root,hum=liveRoot(character)
 if root then watchVictim(me,hum,"guard") end
 if ownerRoot then watchVictim(owner,ownerHum,"owner") end
 if not root then
  if state.root then clearCharacter() end
  say("Waiting for guard character")
  return
 end
 if state.root~=root then setupCharacter(character,root,hum) end
 local target=state.target
 local targetRoot=target and liveRoot(target.Character)
 if not targetRoot or os.clock()>state.targetUntil then state.target=nil;targetRoot=nil end
 if not ownerRoot and not targetRoot then say("Waiting for Tradeblair");return end
 -- Walk at the game's own speed, trailing the owner's current motion.
 if ownerRoot and not UIS:GetFocusedTextBox() and not UIS:IsKeyDown(Enum.KeyCode.W)
  and not UIS:IsKeyDown(Enum.KeyCode.A) and not UIS:IsKeyDown(Enum.KeyCode.S)
  and not UIS:IsKeyDown(Enum.KeyCode.D) then
  local desired=ownerRoot.Position-ownerRoot.CFrame.LookVector*3+ownerRoot.CFrame.RightVector*2
  local velocity=ownerRoot.AssemblyLinearVelocity
  if velocity.Magnitude<60 then desired=desired+velocity*0.12 end
  local gap=(desired-root.Position).Magnitude
  if gap>4 then
   pcall(function()hum:MoveTo(desired)end);state.following=true
  elseif state.following then
   pcall(function()hum:MoveTo(root.Position)end);state.following=false
  end
 end
 if targetRoot then
  local gun=equipSlotOne(character)
  if not gun then say("Selecting weapon in slot 1");return end
  if os.clock()-state.lastFire>=0.22 then
   state.lastFire=os.clock()
   if aimAndShoot(character,gun,targetRoot) then say("Aiming at "..target.Name)
   else say("Target blocked or aim unavailable") end
  end
 else
  if owner and state.label and os.clock()>=(state.noAttackerUntil or 0) then state.label.Text="BODYGUARD: following "..owner.Name end
 end
end)
say("Ready. Following Tradeblair.")

