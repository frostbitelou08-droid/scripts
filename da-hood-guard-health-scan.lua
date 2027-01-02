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
local state = {alive=true, target=nil, targetUntil=0, lastFire=0, oldHumanoid=nil, objects={}, visual={}, watchers={}, following=false, flyEnabled=false, noclipEnabled=false, collisions={}, damageCount=0}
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
 local containers={hum,char,victim}
 local effects=char and char:FindFirstChild("BodyEffects")
 if effects then containers[#containers+1]=effects end
 for _,container in ipairs(containers) do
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
 for _,word in ipairs({"gun","revolver","glock","pistol","rifle","smg","shotgun","double-barrel","silencer","tactical","ak47","ar-15"}) do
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
local function equipSlotOne(character,hum)
 for _,item in ipairs(character:GetChildren()) do
  if gunLike(item) then state.lastWeapon=item.Name;return item end
 end
 state.lastWeapon=nil
 if UIS:GetFocusedTextBox() then return nil end
 local now=os.clock()
 if not state.slotRequestedAt or now-state.slotRequestedAt>=3 then
  state.slotRequestedAt=now
  state.lastEquipResult=slotOneInput() and "slot 1 input sent" or "slot 1 input unavailable"
 end
 -- Synthetic keys do not always reach the hotbar. Equip a recognized firearm
 -- from the Backpack after giving slot 1 time to process.
 if state.slotRequestedAt and now-state.slotRequestedAt>=0.30 then
  local bag=me:FindFirstChildOfClass("Backpack")
  if bag and hum then
   for _,item in ipairs(bag:GetChildren()) do
    if gunLike(item) then
     local ok=pcall(function()hum:EquipTool(item)end)
     state.lastEquipResult=ok and ("equip attempted: "..item.Name) or "equip failed"
     break
    end
   end
  end
 end
end
local function clearObjects(list)
 for _,item in ipairs(list) do pcall(function() item:Destroy() end) end
 table.clear(list)
end
local function stopFlight()
 if state.flyPosition then pcall(function()state.flyPosition:Destroy()end);state.flyPosition=nil end
 if state.flyGyro then pcall(function()state.flyGyro:Destroy()end);state.flyGyro=nil end
 if state.oldHumanoid and state.oldHumanoid.Parent and state.oldRotate~=nil then
  pcall(function()state.oldHumanoid.AutoRotate=state.oldRotate end)
 end
end
local function restoreCollisions()
 for part,original in pairs(state.collisions) do
  pcall(function() if part.Parent then part.CanCollide=original end end)
 end
 table.clear(state.collisions)
end
local function clearCharacter()
 stopFlight()
 restoreCollisions()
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
local function noteDamage(victim,hum,watch,kind)
 state.damageCount=state.damageCount+1
 state.lastDamage=kind.." damage to "..victim.Name
 state.lastDamageAt=os.clock()
 local immediateAttacker=identifyAttacker(victim,hum)
 task.delay(0.12,function()
  if not state.alive then return end
  local attacker=immediateAttacker
  if not attacker and victim.Character==watch.character then attacker=identifyAttacker(victim,hum) end
  if attacker and liveRoot(attacker.Character) then
   state.target=attacker;state.noAttackerUntil=0
   state.lastAttribution=attacker.Name
   say("Responding to "..attacker.Name)
  else
   state.target=nil;state.lastAttribution="not identified";state.noAttackerUntil=os.clock()+5
   say("Damage: attacker not identified - press SCAN")
  end
 end)
end
local function updateFlight(root,hum,desired,lookAt)
 if not state.flyEnabled then
  if state.flyPosition or state.flyGyro then stopFlight() end
  return false
 end
 if not state.flyPosition or state.flyPosition.Parent~=root or not state.flyGyro or state.flyGyro.Parent~=root then
  stopFlight()
  if state.following then pcall(function()hum:MoveTo(root.Position)end);state.following=false end
  local ok,err=pcall(function()
   local position=Instance.new("BodyPosition");state.flyPosition=position
   position.Name="BodyguardFlight";position.MaxForce=Vector3.new(60000,60000,60000)
   position.P=2200;position.D=500;position.Position=root.Position;position.Parent=root
   local gyro=Instance.new("BodyGyro");state.flyGyro=gyro
   gyro.Name="BodyguardFacing";gyro.MaxTorque=Vector3.new(0,60000,0)
   gyro.P=4000;gyro.D=500;gyro.CFrame=root.CFrame;gyro.Parent=root
   hum.AutoRotate=false
  end)
  if not ok then stopFlight();state.flyEnabled=false;if state.flyButton then state.flyButton.Text="FLY: OFF" end;state.lastError="flight: "..tostring(err);return false end
 end
 state.flyPosition.Position=desired
 local flat=Vector3.new(lookAt.X,root.Position.Y,lookAt.Z)
 if (flat-root.Position).Magnitude>0.1 then state.flyGyro.CFrame=CFrame.lookAt(root.Position,flat) end
 return true
end
local function watchVictim(victim,hum,key)
 local watch=state.watchers[key]
 if not watch or watch.character~=victim.Character or watch.humanoid~=hum then
  state.watchHistory=state.watchHistory or {}
  local history=state.watchHistory[key] or {characters=0,events=0,lowest=nil}
  if watch then
   history.events=history.events+watch.healthEvents
   if watch.lowestHealth~=nil then history.lowest=history.lowest and math.min(history.lowest,watch.lowestHealth) or watch.lowestHealth end
  end
  history.characters=history.characters+1;state.watchHistory[key]=history
  if watch and watch.connection then watch.connection:Disconnect() end
  if watch and watch.armorConnection then watch.armorConnection:Disconnect() end
  watch={character=victim.Character,humanoid=hum,health=hum.Health,lowestHealth=hum.Health,healthEvents=0}
  state.watchers[key]=watch
  watch.connection=hum.HealthChanged:Connect(function(value)
   local previous=watch.health;watch.health=value;watch.healthEvents=watch.healthEvents+1
   watch.lowestHealth=math.min(watch.lowestHealth,value)
   if previous and value<previous-0.01 then noteDamage(victim,hum,watch,"health") end
  end)
 end
 -- Polling catches replicated health changes missed between event subscriptions.
 local current=hum.Health
 if current<watch.health-0.01 then
  watch.health=current;watch.lowestHealth=math.min(watch.lowestHealth,current)
  noteDamage(victim,hum,watch,"health (poll)")
 elseif current>watch.health then watch.health=current end
 -- Some experiences absorb damage in an Armor value before health changes.
 if not watch.armor or not watch.armor.Parent then
  local ok,armor=pcall(function()return victim.Character:FindFirstChild("Armor",true)end)
  if ok and armor and (armor:IsA("NumberValue") or armor:IsA("IntValue")) then
   if watch.armorConnection then watch.armorConnection:Disconnect() end
   watch.armor=armor;watch.armorValue=armor.Value
   watch.armorConnection=armor.Changed:Connect(function(value)
    local previous=watch.armorValue;watch.armorValue=value
    if type(previous)=="number" and type(value)=="number" and value<previous then
     noteDamage(victim,hum,watch,"armor")
    end
   end)
  end
 end
end
local function canSee(character,targetCharacter,from,to)
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
 params.FilterDescendantsInstances={character}
 local hit=Workspace:Raycast(from,to-from,params)
 return not hit or (hit.Instance and hit.Instance:IsDescendantOf(targetCharacter))
end
local function aimAndShoot(character,gun,targetRoot)
 local camera=Workspace.CurrentCamera
 if not camera or not gun or not targetRoot then state.lastFireResult="camera, weapon, or target unavailable";return false end
 if not canSee(character,targetRoot.Parent,camera.CFrame.Position,targetRoot.Position) then state.lastFireResult="line of sight blocked";return false end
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
   local ok,err=pcall(function()gun:Activate()end)
   state.lastFireResult=ok and "tool activation attempted" or ("activation error: "..tostring(err))
   if ok and type(gun.Deactivate)=="function" then task.delay(0.05,function()pcall(function()gun:Deactivate()end)end) end
  else
   state.lastFireResult="target or weapon no longer valid"
  end
 end)
 return true
end
local function runScan()
 local lines={"DA HOOD BODYGUARD SCAN (local observations)","Guard: "..me.Name,"Owner: "..OWNER_NAME,
  "Flight: "..(state.flyEnabled and "on" or "off"),"Noclip: "..(state.noclipEnabled and "on" or "off"),"Flight corrections: "..tostring(state.flightCorrections or 0),"Damage events: "..tostring(state.damageCount),
  "Last damage: "..tostring(state.lastDamage or "none"),"Attacker: "..tostring(state.lastAttribution or "not observed"),
  "Target: "..tostring(state.target and state.target.Name or "none"),
  "Slot 1: "..tostring(state.lastEquipResult or "not attempted"),"Equipped gun: "..tostring(state.lastWeapon or "none"),
  "Fire: "..tostring(state.lastFireResult or "not attempted"),"Error: "..tostring(state.lastError or "none")}
 for key,watch in pairs(state.watchers) do
  local history=state.watchHistory and state.watchHistory[key]
  lines[#lines+1]=key.." health="..tostring(watch.health).." lowest="..tostring(watch.lowestHealth).." health events="..tostring(watch.healthEvents).." armor="..tostring(watch.armorValue or "not found")
  if history then lines[#lines+1]=key.." characters observed="..tostring(history.characters).." earlier health events="..tostring(history.events).." earlier lowest="..tostring(history.lowest or "none") end
  -- Report only potential attack markers, so a missing tag can be diagnosed.
  local markers,containers={},{}
  if watch.humanoid then containers[#containers+1]=watch.humanoid end
  if watch.character then
   containers[#containers+1]=watch.character
   local ok,effects=pcall(function()return watch.character:FindFirstChild("BodyEffects")end)
   if ok and effects then containers[#containers+1]=effects end
  end
  local function relevant(name)
   local low=name:lower()
   return low:find("creator",1,true) or low:find("attack",1,true) or low:find("shoot",1,true)
    or low:find("damage",1,true) or low:find("killer",1,true) or low:find("source",1,true) or low:find("last",1,true)
  end
  local function show(value)
   if typeof(value)=="Instance" then return value.Name end
   local kind=type(value)
   if kind=="string" or kind=="number" or kind=="boolean" then return tostring(value) end
   return "?"
  end
  for _,container in ipairs(containers) do
   local ok,children=pcall(function()return container:GetChildren()end)
   if ok then for _,item in ipairs(children) do
    if #markers<30 and relevant(item.Name) then
     local got,value=pcall(function()return item.Value end)
     markers[#markers+1]=item.Name.."("..item.ClassName..")="..(got and show(value) or "?")
    end
   end end
   local got,attributes=pcall(function()return container:GetAttributes()end)
   if got and type(attributes)=="table" then for name,value in pairs(attributes) do
    if #markers<30 and relevant(name) then markers[#markers+1]="@"..name.."="..show(value) end
   end end
  end
  lines[#lines+1]=key.." attack markers: "..(#markers>0 and table.concat(markers,", ") or "none visible")
  -- Some games store health or protection outside Humanoid.Health.
  local values={}
  if watch.character then
   local ok,descendants=pcall(function()return watch.character:GetDescendants()end)
   if ok and type(descendants)=="table" then
    for _,item in ipairs(descendants) do
     local name=item.Name:lower()
     if #values<30 and (name:find("health",1,true) or name:find("armor",1,true) or name:find("armour",1,true) or name:find("shield",1,true) or name:find("defense",1,true)) then
      local got,value=pcall(function()return item.Value end)
      if got and (type(value)=="number" or type(value)=="boolean" or type(value)=="string") then
       local pathOk,path=pcall(function()return item:GetFullName()end)
       values[#values+1]=(pathOk and path or item.Name).."="..tostring(value)
      end
     end
    end
   end
  end
  lines[#lines+1]=key.." visible health values: "..(#values>0 and table.concat(values,", ") or "none")
 end
 local character=me.Character
 if character then
  local equipped={}
  for _,item in ipairs(character:GetChildren()) do if item:IsA("Tool") then equipped[#equipped+1]=item.Name end end
  lines[#lines+1]="Equipped tools: "..(#equipped>0 and table.concat(equipped,", ") or "none")
 end
 local backpack=me:FindFirstChildOfClass("Backpack")
 if backpack then
  local names={}
  for _,item in ipairs(backpack:GetChildren()) do if item:IsA("Tool") then names[#names+1]=item.Name end end
  lines[#lines+1]="Backpack tools: "..(#names>0 and table.concat(names,", ") or "none")
 end
 local report=table.concat(lines,"\n")
 print(report)
 local copy=type(setclipboard)=="function" and setclipboard or (type(toclipboard)=="function" and toclipboard or nil)
 local ok=copy and pcall(copy,report)
 state.scanStatusUntil=os.clock()+4
 say(ok and "Scan copied - paste it here" or "Scan printed in console")
 return report
end
local function createPanel(parent)
 local old=parent:FindFirstChild("FloatingBodyguard")
 if old then old:Destroy() end
 local gui=Instance.new("ScreenGui");gui.Name="FloatingBodyguard";gui.ResetOnSpawn=false;gui.DisplayOrder=10000;gui.Parent=parent
 local frame=Instance.new("Frame");frame.Size=UDim2.fromOffset(270,157);frame.Position=UDim2.new(0,18,0.5,-78)
 frame.BackgroundColor3=Color3.fromRGB(20,20,27);frame.BorderSizePixel=0;frame.Active=true;frame.Draggable=true;frame.Parent=gui
 local corner=Instance.new("UICorner",frame);corner.CornerRadius=UDim.new(0,9)
 local label=Instance.new("TextLabel");label.BackgroundTransparency=1;label.Position=UDim2.fromOffset(10,8);label.Size=UDim2.fromOffset(250,28)
 label.Text="BODYGUARD: starting";label.TextColor3=Color3.fromRGB(245,230,233);label.TextSize=13;label.Font=Enum.Font.GothamSemibold;label.TextWrapped=true;label.Parent=frame
 state.label=label
 local fly=Instance.new("TextButton");fly.Name="FlightToggle";fly.Position=UDim2.fromOffset(10,42);fly.Size=UDim2.fromOffset(118,27)
 state.flyButton=fly
 fly.Text=state.flyEnabled and "FLY: ON" or "FLY: OFF";fly.BackgroundColor3=Color3.fromRGB(48,55,70);fly.BorderSizePixel=0;fly.TextColor3=Color3.new(1,1,1);fly.Font=Enum.Font.GothamBold;fly.TextSize=12;fly.Parent=frame
 local flyCorner=Instance.new("UICorner",fly);flyCorner.CornerRadius=UDim.new(0,6)
 fly.Activated:Connect(function()state.flyEnabled=not state.flyEnabled;state.flightCorrections=0;state.previousDistance=nil;fly.Text=state.flyEnabled and "FLY: ON" or "FLY: OFF";if not state.flyEnabled then stopFlight() end end)
 local scan=Instance.new("TextButton");scan.Name="Scan";scan.Position=UDim2.fromOffset(140,42);scan.Size=UDim2.fromOffset(120,27)
 scan.Text="SCAN";scan.BackgroundColor3=Color3.fromRGB(48,55,70);scan.BorderSizePixel=0;scan.TextColor3=Color3.new(1,1,1);scan.Font=Enum.Font.GothamBold;scan.TextSize=12;scan.Parent=frame
 local scanCorner=Instance.new("UICorner",scan);scanCorner.CornerRadius=UDim.new(0,6)
 scan.Activated:Connect(runScan)
 local noclip=Instance.new("TextButton");noclip.Name="NoclipToggle";noclip.Position=UDim2.fromOffset(10,79);noclip.Size=UDim2.fromOffset(250,27)
 noclip.Text="NOCLIP: OFF";noclip.BackgroundColor3=Color3.fromRGB(48,55,70);noclip.BorderSizePixel=0;noclip.TextColor3=Color3.new(1,1,1);noclip.Font=Enum.Font.GothamBold;noclip.TextSize=12;noclip.Parent=frame
 local noclipCorner=Instance.new("UICorner",noclip);noclipCorner.CornerRadius=UDim.new(0,6)
 noclip.Activated:Connect(function()state.noclipEnabled=not state.noclipEnabled;noclip.Text=state.noclipEnabled and "NOCLIP: ON" or "NOCLIP: OFF";if not state.noclipEnabled then restoreCollisions() end end)
 local close=Instance.new("TextButton");close.Position=UDim2.fromOffset(10,118);close.Size=UDim2.fromOffset(250,27);close.Text="STOP BODYGUARD"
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
 for _,watch in pairs(state.watchers) do
  if watch.connection then watch.connection:Disconnect() end
  if watch.armorConnection then watch.armorConnection:Disconnect() end
 end
 if state.oldHumanoid and state.oldHumanoid.Parent and state.root then
  pcall(function()state.oldHumanoid:MoveTo(state.root.Position)end)
 end
 clearCharacter()
 if state.gui then state.gui:Destroy() end
 if env.DaHoodBodyguardStop==stop then env.DaHoodBodyguardStop=nil end
 if env.DaHoodBodyguardScan==runScan then env.DaHoodBodyguardScan=nil end
end
env.DaHoodBodyguardStop=stop
env.DaHoodBodyguardScan=runScan
if not guardAllowed then
 say("Wrong account: run on ImSooooShyyyy")
 return
end
local lastTick=0
local function tick()
 if not state.alive or os.clock()-lastTick<0.08 then return end
 lastTick=os.clock()
 local owner=ownerPlayer()
 local ownerRoot,ownerHum
 if owner then ownerRoot,ownerHum=liveRoot(owner.Character) end
 local character=me.Character
 local root,hum=liveRoot(character)
 local guardHum=character and character:FindFirstChildOfClass("Humanoid")
 local ownerCharacter=owner and owner.Character
 local watchedOwnerHum=ownerCharacter and ownerCharacter:FindFirstChildOfClass("Humanoid")
 if guardHum then watchVictim(me,guardHum,"guard") end
 if watchedOwnerHum then watchVictim(owner,watchedOwnerHum,"owner") end
 if not root then
  if state.root then clearCharacter() end
  say("Waiting for guard character")
  return
 end
 if state.root~=root then setupCharacter(character,root,hum) end
 if state.noclipEnabled then
  for _,part in ipairs(character:GetDescendants()) do
   if part:IsA("BasePart") then
    if state.collisions[part]==nil then state.collisions[part]=part.CanCollide end
    part.CanCollide=false
   end
  end
 end
 -- Large repeated backwards position jumps while flying suggest correction.
 if state.flyEnabled and ownerRoot then
  local distance=(root.Position-ownerRoot.Position).Magnitude
  if state.previousDistance and state.previousPosition and state.previousOwnerPosition and os.clock()-(state.positionAt or 0)<0.4 then
   local ownerMove=(ownerRoot.Position-state.previousOwnerPosition).Magnitude
   local guardMove=(root.Position-state.previousPosition).Magnitude
   if ownerMove<3 and guardMove>8 and distance-state.previousDistance>5 then
    if os.clock()-(state.lastCorrectionAt or 0)>5 then state.flightCorrections=0 end
    state.lastCorrectionAt=os.clock()
    state.flightCorrections=(state.flightCorrections or 0)+1
    if state.flightCorrections>=2 then
     state.flyEnabled=false;stopFlight();if state.flyButton then state.flyButton.Text="FLY: OFF" end
     state.lastError="possible flight corrections: switched to walking"
    end
   end
  end
  state.previousDistance=distance;state.previousPosition=root.Position;state.previousOwnerPosition=ownerRoot.Position;state.positionAt=os.clock()
 else state.previousDistance=nil;state.previousPosition=nil;state.previousOwnerPosition=nil end
 local target=state.target
 local targetRoot=target and liveRoot(target.Character)
 if not targetRoot then state.target=nil;targetRoot=nil end
 local gun=equipSlotOne(character,hum)
 if not ownerRoot and not targetRoot then say("Waiting for Tradeblair");return end
 -- Move toward the owner without teleporting. Flight may be rejected by the game.
 if ownerRoot and not UIS:GetFocusedTextBox() and not UIS:IsKeyDown(Enum.KeyCode.W)
  and not UIS:IsKeyDown(Enum.KeyCode.A) and not UIS:IsKeyDown(Enum.KeyCode.S)
  and not UIS:IsKeyDown(Enum.KeyCode.D) then
  local desired=ownerRoot.Position-ownerRoot.CFrame.LookVector*3+ownerRoot.CFrame.RightVector*2
  local velocity=ownerRoot.AssemblyLinearVelocity
  if velocity.Magnitude<60 then desired=desired+velocity*0.12 end
  if state.flyEnabled then
   desired=desired+Vector3.new(0,3.5,0)
   local lookAt=targetRoot and targetRoot.Position or ownerRoot.Position+ownerRoot.CFrame.LookVector*12
   updateFlight(root,hum,desired,lookAt)
  else
   if state.flyPosition then stopFlight() end
   local gap=(desired-root.Position).Magnitude
   if gap>4 then
    if not state.lastWalkTarget or (desired-state.lastWalkTarget).Magnitude>2 or os.clock()-(state.lastWalkAt or 0)>1 then
     pcall(function()hum:MoveTo(desired)end);state.following=true;state.lastWalkTarget=desired;state.lastWalkAt=os.clock()
    end
   elseif state.following then
    pcall(function()hum:MoveTo(root.Position)end);state.following=false;state.lastWalkTarget=nil
   end
  end
 end
 if targetRoot then
  if not gun then say("No equipped gun - check slot 1 and press SCAN");return end
  if os.clock()-state.lastFire>=0.22 then
   state.lastFire=os.clock()
   if aimAndShoot(character,gun,targetRoot) then say("Aiming at "..target.Name)
   else say("Target blocked or aim unavailable") end
  end
 else
  if owner and state.label and os.clock()>=(state.noAttackerUntil or 0) and os.clock()>=(state.scanStatusUntil or 0) then
   state.label.Text=gun and ("BODYGUARD: following "..owner.Name) or "BODYGUARD: equip gun in slot 1"
  end
 end
end
state.loop=RunService.Heartbeat:Connect(function()
 local ok,err=pcall(tick)
 if not ok then state.lastError=tostring(err);say("Error - press SCAN") end
end)
say("Ready. Following Tradeblair.")

