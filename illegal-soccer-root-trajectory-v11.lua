local Players=game:GetService("Players")local UIS=game:GetService("UserInputService")local RS=game:GetService("ReplicatedStorage")local RunService=game:GetService("RunService")local player=Players.LocalPlayer local voidCleanup=function()end local env=getgenv and getgenv()or _G if type(env.IllegalPanelStop)=="function"then pcall(env.IllegalPanelStop)end if type(env.IllegalDodgeStop)=="function"then pcall(env.IllegalDodgeStop)end pcall(function()local character=player.Character local humanoid=character and character:FindFirstChildOfClass("Humanoid") if humanoid then humanoid.AutoRotate=true end end) local VERSION="333"
-- Final in-game keybinds from the user's settings screen. Keep O for Kick;
-- autoplay uses P so a real kick cannot toggle the bot.
local BINDS={
 kick=Enum.KeyCode.O, kickPrep=Enum.KeyCode.C, pass=Enum.KeyCode.N,
 curve=Enum.KeyCode.L, dribble=Enum.KeyCode.Space, dive=Enum.KeyCode.E,
 flick=Enum.KeyCode.Q, tackle=Enum.KeyCode.E, lob=Enum.KeyCode.M,
 request=Enum.KeyCode.R, sprint=Enum.KeyCode.LeftShift, toggle=Enum.KeyCode.P,
}
local TUNE={TickRate=20,FastTickRate=32,ShotRange=65,DirectRange=55,OpenGoalClearance=5,FlickMinDistance=38,OwnKeeperLaneRadius=12,OwnKeeperHardRadius=5,FlickReach=14,ShotCandidateX={-0.42,0.42},ShotCandidateY={-0.38,-0.32},Gravity=196.2,Power={s0=35,s1=85,base=0.40,perStud=0.008,min=0.30,max=0.80},CurvePower={base=0.32,perStud=0.0045,min=0.35,max=0.85},LobPower={base=0.18,perStud=0.0055,min=0.22,max=1.0},Clearance={pressured=4,normal=5.5,open=7},HoldTime={pressured=0.20,normal=0.42,urgent=2.5},PressuredRange=25,KeeperCloseRange=27.3,FlickSafetyRange=20,FlickKeeperSafety=27.3,FlickThreatLead=0.8,ContestRange=8,TackleRange=4.0,TeammateYieldMargin=4,MarkCoverDistance=8,MarkGoalRadius=22,GK={lineOffset=3,maxOffset=10,nearPost=0.30,rushRange=24},KeeperReach=3.2,KeeperDiveReach=5.5,FieldReach=2.6,}local CONFIG_FILE="illegal-panel-v28-config.json"local AGGRESSION={"NORMAL","AGGRESSIVE","CAUTIOUS"}local cfg={debug=false,dryRun=false,flick=true,aggression=1,gkRush=true,autoEvade=true,subtle=true,}local function saveConfig()if type(writefile)~="function"then return end pcall(function()local lines={}for _,k in ipairs({"debug","dryRun","flick","gkRush","autoEvade","subtle"})do table.insert(lines,k.."="..tostring(cfg[k]))end table.insert(lines,"aggression="..tostring(cfg.aggression))writefile(CONFIG_FILE,table.concat(lines,"\n"))end)end local function loadConfig()if type(isfile)~="function"or type(readfile)~="function"then return end pcall(function()if not isfile(CONFIG_FILE)then return end for line in string.gmatch(readfile(CONFIG_FILE),"[^\n]+")do local key,value=string.match(line,"^([%w_]+)=(.+)$")if key and value then if value=="true"then value=true elseif value=="false"then value=false elseif tonumber(value)then value=tonumber(value)end if cfg[key]~=nil and type(cfg[key])==type(value)then cfg[key]=value end end end end)end loadConfig() cfg.debug=false cfg.dryRun=false cfg.flick=false cfg.gkRush=true cfg.autoEvade=true cfg.aggression=1 cfg.subtle=true -- Headless state; no interface is created.
local UI={invertGoal=false,ego=false,makeWay=false,ballLock=false,roleOverride="AUTO",autoGK=true,autoDribble=true,playButton={Text=""},curveStatus={Text=""},debugLabel={Text=""}}
local function bootStatusPanel()
 pcall(function()
  local playerGui=player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui",8)
  if not playerGui then return end
  local old=playerGui:FindFirstChild("IllegalAutoplayMenu")
  if old then old:Destroy() end
  local gui=Instance.new("ScreenGui")
  gui.Name="IllegalAutoplayMenu";gui.ResetOnSpawn=false;gui.DisplayOrder=100;gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;gui.Parent=playerGui
  local frame=Instance.new("Frame")
  frame.Name="Panel";frame.Size=UDim2.fromOffset(292,78);frame.Position=UDim2.new(0,16,0.5,-39)
  frame.BackgroundColor3=Color3.fromRGB(20,25,34);frame.BorderSizePixel=0;frame.Active=true;frame.Draggable=true;frame.Parent=gui
  local corner=Instance.new("UICorner",frame);corner.CornerRadius=UDim.new(0,10)
  local title=Instance.new("TextLabel")
  title.BackgroundTransparency=1;title.Position=UDim2.fromOffset(14,9);title.Size=UDim2.fromOffset(264,22)
  title.Text="MATCH BOT  •  v317";title.TextColor3=Color3.fromRGB(235,241,248);title.TextSize=16;title.Font=Enum.Font.GothamBold;title.TextXAlignment=Enum.TextXAlignment.Left;title.Parent=frame
  local status=Instance.new("TextLabel")
  status.BackgroundTransparency=1;status.Position=UDim2.fromOffset(14,37);status.Size=UDim2.fromOffset(264,24)
  status.Text="Starting...";status.TextColor3=Color3.fromRGB(153,166,183);status.TextSize=13;status.Font=Enum.Font.GothamSemibold;status.TextXAlignment=Enum.TextXAlignment.Left;status.Parent=frame
  UI.gui=gui;UI.playButton=status
 end)
end
bootStatusPanel()
local keyConnection local alive,enabled,sprint=true,false,nil local sourceName="FrostPanel_Stamina"local sprintModule local function getSprint()local client=RS:FindFirstChild("Client")local gameplay=client and client:FindFirstChild("Gameplay")local plr=gameplay and gameplay:FindFirstChild("Player")local module=plr and plr:FindFirstChild("Sprint")if not module or not module:IsA("ModuleScript")then return nil end local ok,result=pcall(require,module)if ok and type(result)=="table"and type(result.SetUnlimitedStamina)=="function"then return result end return nil end local function setStamina(on)if not sprint or type(sprint.SetUnlimitedStamina)~="function"then sprint=getSprint()end if not sprint then return false end local ok,result=pcall(sprint.SetUnlimitedStamina,sourceName,on)return ok and result~=false end local moduleCache={}local function requirePath(path)local node=RS for part in string.gmatch(path,"[^.]+")do node=node and node:FindFirstChild(part)end if not node or not node:IsA("ModuleScript")then return nil end local ok,result=pcall(require,node)return ok and type(result)=="table"and result or nil end local function getModule(path,need)local cached=moduleCache[path]if cached and(not need or type(cached[need])=="function")then return cached end local fresh=requirePath(path)if fresh then moduleCache[path]=fresh end return fresh end local function moduleUsable(mod,need)return type(mod)=="table"and(not need or type(mod[need])=="function")end local function flat(v)return Vector3.new(v.X,0,v.Z)end local playing=false local dodgeEnabled=false local IS_Slide local dodge,controls,slide,teams,hitboxes local attackConnection local attackEvents,attacks,passCharges={},{},{} local attackBotIds,attackBotScanAt={},-math.huge local attackSignalFolder=nil local lastDodge=0 local pickupGuardUntil,lastPickupServerTime,previousBallOwner=0,0,nil local possessionSince=0 local prepareForSlideDodge local MODULE_PATHS={dodge={path="Client.Gameplay.Actions.Dodge",need="HandleInputBegan"},controls={path="Modules.Gameplay.Controls",need="CreateInput"},slide={path="Modules.Actions.SlideTackle",need="GetSlidingUntil"},teams={path="Client.Gameplay.ActorTeams",need="GetActorTeamName"},hitboxes={path="Modules.Gameplay.HitboxSettings"},}local function refreshCoreModules(force)if force or not moduleUsable(dodge,"HandleInputBegan")then dodge=getModule(MODULE_PATHS.dodge.path,"HandleInputBegan")end if force or not moduleUsable(controls,"CreateInput")then controls=getModule(MODULE_PATHS.controls.path,"CreateInput")end if force or not moduleUsable(slide,"GetSlidingUntil")then slide=getModule(MODULE_PATHS.slide.path,"GetSlidingUntil")end if force or not moduleUsable(teams,"GetActorTeamName")then teams=getModule(MODULE_PATHS.teams.path,"GetActorTeamName")end if force or not moduleUsable(hitboxes)then hitboxes=getModule(MODULE_PATHS.hitboxes.path)end end local function isOpponent(other)if not other or other==player then return false end
 if typeof(other)=="Instance" and other:IsA("Model") then
  local own=player.Character
  if not own then return false end
  if not moduleUsable(teams) then teams=getModule(MODULE_PATHS.teams.path) end
  local function getCharacterTeam(character)
   local value=nil
   if teams and type(teams.GetCharacterTeamName)=="function" then
    local ok,result=pcall(teams.GetCharacterTeamName,character)
    if ok then value=result end
   end
   if type(value)=="string" then
    local n=value:lower():gsub("%s+","")
    if n=="team1" or n=="team2" then return n end
   end
   for _,name in ipairs({"TeamName","Team","TeamId","MatchTeam"}) do
    local ok,result=pcall(character.GetAttribute,character,name)
    if ok and type(result)=="string" then
     local n=result:lower():gsub("%s+","")
     if n=="team1" or n=="team2" then return n end
    end
   end
   return nil
  end
  local mine=getCharacterTeam(own)
  if not mine and teams and type(teams.GetActorTeamName)=="function" then
   local ok,value=pcall(teams.GetActorTeamName,player)
   if ok and type(value)=="string" then
    local n=value:lower():gsub("%s+","")
    if n=="team1" or n=="team2" then mine=n end
   end
  end
  local theirs=getCharacterTeam(other)
  return mine~=nil and theirs~=nil and mine~=theirs
 end if not moduleUsable(teams,"GetActorTeamName")then teams=getModule(MODULE_PATHS.teams.path,"GetActorTeamName")end if teams and type(teams.GetActorTeamName)=="function"then local ok1,mine=pcall(teams.GetActorTeamName,player)local ok2,theirs=pcall(teams.GetActorTeamName,other)if ok1 and ok2 and mine and theirs then return mine~=theirs end end
 local ownTeam=IS_Slide and IS_Slide.characterTeam and IS_Slide.characterTeam(player.Character)
 local otherTeam=IS_Slide and IS_Slide.characterTeam and IS_Slide.characterTeam(other.Character)
 if ownTeam and otherTeam then return ownTeam~=otherTeam end
 if player.Team and other.Team then return player.Team~=other.Team end return false end local function sameTeam(other)if not other or other==player then return false end
 if typeof(other)=="Instance" and other:IsA("Model") then
  local own=player.Character
  if not own then return false end
  if not moduleUsable(teams) then teams=getModule(MODULE_PATHS.teams.path) end
  local function getTeam(character)
   local value=nil
   if teams and type(teams.GetCharacterTeamName)=="function" then
    local ok,result=pcall(teams.GetCharacterTeamName,character);if ok then value=result end
   end
   if type(value)=="string" then
    local n=value:lower():gsub("%s+","");if n=="team1" or n=="team2" then return n end
   end
   for _,name in ipairs({"TeamName","Team","TeamId","MatchTeam"}) do
    local ok,result=pcall(character.GetAttribute,character,name)
    if ok and type(result)=="string" then
     local n=result:lower():gsub("%s+","");if n=="team1" or n=="team2" then return n end
    end
   end
  end
  local mine=getTeam(own)
  if not mine and teams and type(teams.GetActorTeamName)=="function" then
   local ok,value=pcall(teams.GetActorTeamName,player)
   if ok and type(value)=="string" then
    local n=value:lower():gsub("%s+","");if n=="team1" or n=="team2" then mine=n end
   end
  end
  local theirs=getTeam(other)
  return mine~=nil and theirs~=nil and mine==theirs
 end if not moduleUsable(teams,"GetActorTeamName")then teams=getModule(MODULE_PATHS.teams.path,"GetActorTeamName")end if teams and type(teams.GetActorTeamName)=="function"then local ok1,mine=pcall(teams.GetActorTeamName,player)local ok2,theirs=pcall(teams.GetActorTeamName,other)if ok1 and ok2 and mine and theirs then return mine==theirs end end
 local ownTeam=IS_Slide and IS_Slide.characterTeam and IS_Slide.characterTeam(player.Character)
 local otherTeam=IS_Slide and IS_Slide.characterTeam and IS_Slide.characterTeam(other.Character)
 if ownTeam and otherTeam then return ownTeam==otherTeam end
 if player.Team and other.Team then return player.Team==other.Team end return false end local function connectAttacks()for _,c in ipairs(attackEvents)do pcall(c.Disconnect,c)end table.clear(attackEvents)local remotes=RS:FindFirstChild("Remotes")local folder=remotes and remotes:FindFirstChild("Ball")attackSignalFolder=folder if not folder then return false end for _,remote in ipairs(folder:GetChildren())do if remote.Name~="State"and(remote:IsA("RemoteEvent")or remote:IsA("UnreliableRemoteEvent"))then local connection=remote.OnClientEvent:Connect(function(kind,userId,...)if not(UI.autoDribble or playing)or type(userId)~="number"then return end local lookupOk,other=pcall(Players.GetPlayerByUserId,Players,userId)
 if not lookupOk then other=nil end
 if not other then
  local actors=getModule("Modules.Characters.Actors")
  if actors and type(actors.GetByUserId)=="function" and type(actors.GetCharacter)=="function" then
   local found,actor=pcall(actors.GetByUserId,userId)
   if found and actor then
    local got,c=pcall(actors.GetCharacter,actor)
    if got and typeof(c)=="Instance" and c:IsA("Model") then other=Players:GetPlayerFromCharacter(c) or c end
   end
  end
 end
 if not other and userId<0 then
  -- Match bots use negative user IDs. Some clients do not resolve them via
  -- Actors.GetByUserId, so map IDs from the live NPC folder as a fallback.
  if os.clock()-attackBotScanAt>=0.5 then
   attackBotScanAt=os.clock()
   local actors=getModule("Modules.Characters.Actors")
   if actors and type(actors.GetNpcsFolder)=="function" then
    local ok,folder=pcall(actors.GetNpcsFolder)
    if ok and folder then
     local scanned,models=pcall(function()return folder:GetDescendants()end)
     if scanned and type(models)=="table" then
      local ids={}
      for _,obj in ipairs(models) do
       if obj:IsA("Model") then
        local okId,id=pcall(obj.GetAttribute,obj,"UserId")
        if okId and type(id)=="number" and id<0 then ids[id]=obj end
       end
      end
      attackBotIds=ids
     end
    end
   end
  end
  local bot=attackBotIds[userId]
  if bot and bot.Parent then other=bot end
 end
 if not isOpponent(other)or type(kind)~="string"then return end if kind=="KickChargeCanceled"or kind=="KickReleased"then passCharges[other]=nil end if kind=="KickChargeStarted"then passCharges[other]=nil end local passing=false local passDirection for i=1,select("#",...)do local value=select(i,...)if type(value)=="string"then local label=value:lower()if label:find("pass",1,true)or label:find("lob",1,true)then passing=true end elseif typeof(value)=="Vector3"and value.Magnitude>0.95 and value.Magnitude<1.05 then local direction=flat(value)if direction.Magnitude>0.1 then passDirection=direction.Unit end end end local kindLower=kind:lower()local passStart=(kind=="KickChargeStarted"or kind=="KickChargeUpdated")or((kindLower:find("pass",1,true)or kindLower:find("lob",1,true))and(kindLower:find("start",1,true)or kindLower:find("charg",1,true)))if passStart and(passing or passCharges[other]~=nil or kindLower:find("pass",1,true)or kindLower:find("lob",1,true))then local signal=passCharges[other]or{}signal.seen=workspace:GetServerTimeNow()signal.direction=passDirection or signal.direction passCharges[other]=signal if attacks[other] and attacks[other].kind=="kick" then attacks[other]=nil end return end if kind=="KickChargeCanceled"then if attacks[other] and attacks[other].kind=="kick" then attacks[other]=nil end return end if kind~="TackleStarted"and kind~="KickChargeStarted"and kind~="KickChargeUpdated"and kind~="KickReleased"then return end local now=workspace:GetServerTimeNow()local entry=attacks[other]or{}if kind=="TackleStarted"or kind=="KickChargeStarted"then entry={}end entry.kind=kind=="TackleStarted"and"slide"or"kick"entry.seen=now entry.started=entry.started or now if kind=="KickChargeStarted"then entry.chargeStarted=now end if kind=="KickChargeUpdated"and not entry.chargeStarted then entry.chargeStarted=now end if kind=="KickReleased"then entry.releasedAt=now entry.chargeDuration=entry.chargeStarted and(now-entry.chargeStarted)or nil end if kind=="TackleStarted"then
 entry.direction=nil;entry.source="remote"
 if IS_Slide and IS_Slide.traceEvent then IS_Slide.traceEvent(other,"signal","slide remote") end
 end for i=1,select("#",...)do local value=select(i,...)if typeof(value)=="Vector3"and value.Magnitude>0.95 and value.Magnitude<1.05 then local direction=flat(value)if direction.Magnitude>0.01 then entry.direction=direction.Unit end elseif kind=="TackleStarted"and type(value)=="number"and math.abs(value-now)<3 then entry.started=value end end attacks[other]=entry end)table.insert(attackEvents,connection)end end return#attackEvents>0 end local function getDodgeModules()refreshCoreModules(false)if dodge and controls and #attackEvents==0 then connectAttacks()end if not(dodge and controls)then return false end if type(dodge.HandleInputBegan)~="function"or type(controls.CreateInput)~="function"or type(controls.IsAvailable)~="function"then return false end return true end local vimOk,vim=pcall(game.GetService,game,"VirtualInputManager")local INPUT_ACTIONS={shot={"Shoot","Kick","KickCharge","ShootCharge"},lob={"Lob","LobKick","LobShot"},flick={"Flick","FlickShot","DribblePast"},curve={"Curve","CurveShot","Swerve"},slide={"Slide","Tackle","SlideTackle"},jump={"Jump"},sprint={"Sprint"},}local function defaultVirtualKey(enumName)local ok,key=pcall(function()return Enum.KeyCode[enumName]end)return ok and key or nil end local function resolveBoundKey(actions,fallbackEnum)if moduleUsable(controls)then for _,fnName in ipairs({"GetKeyCodeForAction","GetBoundKey","GetKey","GetKeybind","GetKeyForAction"})do if type(controls[fnName])=="function"then for _,action in ipairs(actions)do local ok,res=pcall(controls[fnName],action)if ok and typeof(res)=="EnumItem"and res.EnumType==Enum.KeyCode and res.Name~="Slash" and res.Name~="Return" and res.Name~="KeypadEnter" and res.Name~="Unknown" then return res end if ok and type(res)=="table"and typeof(res.KeyCode)=="EnumItem"and res.KeyCode.EnumType==Enum.KeyCode and res.KeyCode.Name~="Slash" and res.KeyCode.Name~="Return" and res.KeyCode.Name~="KeypadEnter" and res.KeyCode.Name~="Unknown" then return res.KeyCode end end end end end return fallbackEnum or defaultVirtualKey("O")end local function tryControlsAction(module,actions,down,storedInput)if down and UIS:GetFocusedTextBox() then return false end local fn=down and"HandleInputBegan"or"HandleInputEnded"if not(module and moduleUsable(controls,"CreateInput")and type(module[fn])=="function")then return false end if not down then if storedInput and storedInput~=true then if type(storedInput)=="table" then pcall(function()storedInput.UserInputState=Enum.UserInputState.End end)end local ok=pcall(module[fn],storedInput,false)return ok end return false end for _,action in ipairs(actions)do local available=true if type(controls.IsAvailable)=="function"then local okAvail,avail=pcall(controls.IsAvailable,action)available=okAvail and avail end if available then local ok,input=pcall(controls.CreateInput,action)if ok and input then if type(input)=="table"and input.UserInputState==nil then pcall(function()input.UserInputState=Enum.UserInputState.Begin end)end local fired=pcall(module[fn],input,false)if fired then return input end end end end return false end local function keyDownViaVim(keyEnum)if UIS:GetFocusedTextBox() or not(vimOk and vim and keyEnum)then return false end return pcall(function()vim:SendKeyEvent(true,keyEnum,false,game)end)end local function keyUpViaVim(keyEnum)if not(vimOk and vim and keyEnum)then return false end return pcall(function()vim:SendKeyEvent(false,keyEnum,false,game)end)end local function keyDownRaw(keyEnum)if not keyEnum or UIS:GetFocusedTextBox() or keyEnum.Name=="Slash" or keyEnum.Name=="Return" or keyEnum.Name=="KeypadEnter" or keyEnum.Name=="Unknown" then return nil end if type(keypress)=="function"and type(keyrelease)=="function"then local ok=pcall(keypress,keyEnum.Value)if ok then return"executor"end end if keyDownViaVim(keyEnum)then return"virtual"end return nil end local function keyUpMethod(method,keyEnum)if method=="executor"and keyEnum then pcall(keyrelease,keyEnum.Value)elseif method=="virtual"and keyEnum then keyUpViaVim(keyEnum)end end local currentState,stateReason,stateSince="IDLE","",0 local stateLockUntil=0 local STATE_HOLD={CARRY=0.25,DEFEND=0.25,OPEN=0.30,MARK=0.35,CHASE=0.15}local passSeen={}local jukeUntil,jukeDirection=0,nil local function enterState(name,reason)if name==currentState then stateReason=reason or name return end local now=os.clock()if now<stateLockUntil and name~="SHOOT"and name~="DEADBALL"and name~="KEEPER"then stateReason=reason or name return end currentState,stateReason,stateSince=name,reason or name,now stateLockUntil=now+(STATE_HOLD[name]or 0.2)if name~="CARRY"then table.clear(passSeen)jukeUntil,jukeDirection=0,nil end end local IS_M={}IS_Slide={delay=0,active=0,total=0,travel=0,dashDistance=0,dashSeconds=0,reachMax=0,ready=false}local IS_BoxHalf=0 local IS_Slides=setmetatable({},{__mode="k"})local IS_Flat=flat local IS_Tune={QualifyPadding=5,ContactPadding=1.2,CloseNow=2,ScanRange=44,InterceptSteps=12,FireLead=0.10,FireGrace=0.06,RearAim=0.55,RearBehind=0.20}local function IS_Finite(n)return type(n)=="number"and n==n and math.abs(n)<math.huge end local function IS_LoadSlide()IS_M.SlideTackle,IS_M.Hitboxes=slide,hitboxes local tackle=IS_M.SlideTackle if type(tackle)~="table"then return false end if type(tackle.GetSlidingUntil)~="function"then return false end if type(tackle.GetTravel)~="function"then return false end local constants=tackle.Constants if type(constants)~="table"then return false end local delay,active,total=constants.HitboxDelaySeconds,constants.HitboxSeconds,constants.TotalMotionSeconds local travel,dashDistance,dashSeconds=constants.Distance,constants.StartupDashDistance,constants.StartupDashSeconds if not(IS_Finite(delay)and IS_Finite(active)and IS_Finite(total)and IS_Finite(travel)and IS_Finite(dashDistance)and IS_Finite(dashSeconds))then return false end if dashSeconds<=0 or total<=dashSeconds or dashDistance<=0 then return false end local box=IS_M.Hitboxes and IS_M.Hitboxes.SlideTackle if type(box)~="table"or typeof(box.Size)~="Vector3"then return false end IS_Slide.delay=delay IS_Slide.active=active IS_Slide.total=total IS_Slide.travel=travel IS_Slide.dashDistance=dashDistance IS_Slide.dashSeconds=dashSeconds local reachMax=constants.TargetReachMaximumStuds if IS_Finite(reachMax)and reachMax>0 then IS_Slide.reachMax=reachMax end IS_BoxHalf=math.max(box.Size.X,box.Size.Z)*0.5 IS_Slide.ready=true return true end local function IS_SlideAge(character,now)local ok,untilTime=pcall(IS_M.SlideTackle.GetSlidingUntil,character)if not(ok and IS_Finite(untilTime))then return nil end return now-(untilTime-IS_Slide.total)end local function IS_TravelAt(age)if age<=0 then return 0 end local ok,value=pcall(IS_M.SlideTackle.GetTravel,age)if ok and IS_Finite(value)then return value end local dashSpeed=IS_Slide.dashDistance/IS_Slide.dashSeconds if age<=IS_Slide.dashSeconds then return dashSpeed*age end local rest=math.max(0,IS_Slide.travel-IS_Slide.dashDistance)local restTime=IS_Slide.total-IS_Slide.dashSeconds return IS_Slide.dashDistance+rest*math.clamp((age-IS_Slide.dashSeconds)/restTime,0,1)end -- Restored the pre-Akira tackle/kick dodge logic from version 243.
-- Some public matches expose character team data before the player-team API.
-- Recognize only the two known match teams; do not guess unknown actors.
IS_Slide.characterTeam=function(character)
 if not character then return nil end
 local function normalized(value)
  if type(value)~="string" then return nil end
  local name=value:lower():gsub("%s+","")
  if name=="team1" or name=="team2" then return name end
 end
 if teams and type(teams.GetCharacterTeamName)=="function" then
  local ok,value=pcall(teams.GetCharacterTeamName,character)
  local result=ok and normalized(value)
  if result then return result end
 end
 for _,key in ipairs({"TeamName","Team","TeamId","MatchTeam"}) do
  local ok,value=pcall(character.GetAttribute,character,key)
  local result=ok and normalized(value)
  if result then return result end
 end
 return nil
end
local function IS_SlideThreat(hrp, entry, now, lead)
    local root, character = entry.root, entry.character
    local qualify = IS_BoxHalf + IS_Tune.QualifyPadding
    local contact = IS_BoxHalf + IS_Tune.ContactPadding
    local windowStart = IS_Slide.delay
    local windowEnd = IS_Slide.delay + IS_Slide.active
    local offset = IS_Flat(hrp.Position - root.Position)
    local distance = offset.Magnitude
    if distance > IS_Tune.ScanRange or distance < 0.05 then return nil end

    local age = IS_SlideAge(character, now)
    local direction
    local record = IS_Slides[character]
    if record and now - record.seen < 2.5 then
        local packetAge = now - record.started
        if not age or packetAge < age then age = packetAge end
        direction = record.direction
    end
    if not age or age < -0.06 or age > windowEnd + IS_Tune.FireGrace then return nil end
    if not direction then
        local look = IS_Flat(root.CFrame.LookVector)
        if look.Magnitude > 0.01 then direction = look.Unit end
    end
    -- A slide's original packet direction can be stale after a fast turn.
    -- Use a fresh observed motion sample when it is moving toward the carrier.
    local sample = IS_Slide.motionSamples and IS_Slide.motionSamples[character]
    if sample and sample.velocity and sample.measuredAt and now-sample.measuredAt>=0 and now-sample.measuredAt<=0.12 then
        local measuredRelative=IS_Flat(sample.velocity)
        local measuredEnemy=measuredRelative+IS_Flat(hrp.AssemblyLinearVelocity)
        if measuredEnemy.Magnitude>=8 and measuredRelative:Dot(offset.Unit)>3
            and measuredEnemy.Unit:Dot(offset.Unit)>0.2 then
            direction=measuredEnemy.Unit
        end
    end
    if not direction then return nil end

    local myVelocity = IS_Flat(hrp.AssemblyLinearVelocity)
    local travelNow = IS_TravelAt(age)
    local from = math.max(age, windowStart)
    local contactAt, closestAt, closest = nil, nil, distance
    local steps = IS_Tune.InterceptSteps
    for index = 0, steps do
        local moment = from + (windowEnd - from) * (index / steps)
        if moment >= age then
            local advance = math.max(0, IS_TravelAt(moment) - travelNow)
            local theirPoint = IS_Flat(root.Position + direction * advance)
            local myPoint = IS_Flat(hrp.Position + myVelocity * (moment - age))
            local gap = (myPoint - theirPoint).Magnitude
            if gap < closest then
                closest, closestAt = gap, moment
            end
            if contactAt == nil and gap <= contact then
                contactAt = moment
            end
        end
    end

    local alreadyOnTop = distance <= contact + IS_Tune.CloseNow
    if distance <= contact then
        contactAt = math.max(age, windowStart)
        if closestAt == nil then closestAt = contactAt end
    end

    local target = contactAt
    if target == nil and closestAt ~= nil and closest <= qualify then
        target = closestAt
    end

    local rear = false
    if target == nil and IS_Slide.reachMax > 0 and distance <= IS_Slide.reachMax then
        local heading = myVelocity
        if heading.Magnitude < 2 then heading = IS_Flat(hrp.CFrame.LookVector) end
        if heading.Magnitude > 0.01 then
            local trailing = offset.Unit:Dot(heading.Unit)
            local aim = direction:Dot(offset.Unit)
            if trailing >= IS_Tune.RearBehind and aim >= IS_Tune.RearAim then
                target = math.max(age, windowStart)
                rear = true
            end
        end
    end

    if target == nil then return nil end
    if age > target + IS_Tune.FireGrace and not alreadyOnTop and not rear then return nil end

    local fireAt = math.max(0, target - lead)
    if alreadyOnTop or rear then fireAt = 0 end

    return { root = root, kind = "SLIDE", fireAt = fireAt, score = target, age = age, direction = direction, contact = contact, hasContact = contactAt ~= nil }
end

-- Bound the extra reaction lead for network delay; never use it to turn an
-- unconfirmed approach into an attack.
IS_Slide.reactionBuffer=function()
 local t=os.clock()
 if t<(IS_Slide.pingSampleUntil or 0) then return IS_Slide.pingLead or 0 end
 IS_Slide.pingSampleUntil=t+1
 local valid,ping=pcall(function()return player:GetNetworkPing()end)
 IS_Slide.pingLead=(valid and type(ping)=="number" and ping==ping)
  and math.clamp(ping*0.5,0,0.06) or 0
 return IS_Slide.pingLead
end
-- Read slide animation IDs only from the game's own slide modules. This
-- covers tracks named simply "Animation" without guessing IDs.
IS_Slide.refreshSlideIds=function()
 local now=os.clock()
 if now<(IS_Slide.nextSlideIds or 0) then return end
 IS_Slide.nextSlideIds=now+4
 local found,seen={},{}
 local function collect(value,path,depth)
  if depth>6 then return end
  local name=path:lower()
  local anim=name:find("anim",1,true)~=nil
  local excluded=name:find("idle",1,true) or name:find("walk",1,true)
   or name:find("run",1,true) or name:find("pass",1,true) or name:find("jump",1,true)
  if typeof(value)=="Instance" then
   if anim and not excluded and value:IsA("Animation") then collect(value.AnimationId,path,depth+1) end
  elseif type(value)=="string" and anim and not excluded then
   local id=value:match("%d+")
   if id and #id>=6 then found[id]=true end
  elseif type(value)=="number" and anim and not excluded and value>=100000 then
   found[string.format("%.0f",value)]=true
  elseif type(value)=="table" and not seen[value] then
   seen[value]=true
   for key,child in pairs(value) do collect(child,path.."."..tostring(key),depth+1) end
  end
 end
 for _,path in ipairs({"Modules.Actions.SlideTackle","Client.Gameplay.Actions.SlideTackleInput"}) do
  local ok,module=pcall(getModule,path)
  if ok and type(module)=="table" then collect(module,path,0) end
 end
 IS_Slide.slideAnimationIds=found
end
IS_Slide.isSlideAnimation=function(track)
 if not track or track.Looped then return false end
 local animation=track.Animation
 local name=string.lower((animation and animation.Name or "").." "..(track.Name or ""))
 if name:find("idle",1,true) or name:find("pass",1,true) then return false end
 if name:find("slide",1,true) or name:find("tackle",1,true) then return true end
 IS_Slide.refreshSlideIds()
 local id=animation and type(animation.AnimationId)=="string" and animation.AnimationId:match("%d+")
 return id~=nil and IS_Slide.slideAnimationIds and IS_Slide.slideAnimationIds[id]==true or false
end
-- Some players' slide events or movement state arrive late. Track explicitly
-- named, non-looping slide animations as a second confirmed-attack source.
IS_Slide.scanHumanSlideAnimations=function(root,now)
 if os.clock()<(IS_Slide.nextHumanAnimationScan or 0) then return end
 IS_Slide.nextHumanAnimationScan=os.clock()+0.035
 for _,other in ipairs(Players:GetPlayers()) do
  local scanned,err=pcall(function()
  if other~=player and isOpponent(other) then
   local c=other.Character
   local r=c and c:FindFirstChild("HumanoidRootPart")
   local h=c and c:FindFirstChildOfClass("Humanoid")
   if r and h and h.Health>0 and flat(r.Position-root.Position).Magnitude<=24 then
    local animator=h:FindFirstChildOfClass("Animator")
    local got,tracks=false,nil
    if animator then got,tracks=pcall(animator.GetPlayingAnimationTracks,animator) end
    if got and type(tracks)=="table" then
     for _,track in ipairs(tracks) do
      if IS_Slide.isSlideAnimation(track) then
       local position=math.max(0,tonumber(track.TimePosition) or 0)
       local speed=math.max(0.1,math.abs(tonumber(track.Speed) or 1))
       local entry=attacks[other]
       local restart=entry and entry.kind=="slide" and entry.track==track
        and entry.trackPosition and position+0.05<entry.trackPosition
       if not entry or entry.kind~="slide" or restart or (entry.track~=nil and entry.track~=track)
        or (entry.source~="human-slide-animation" and now-(entry.seen or 0)>0.15) then
        entry={kind="slide",started=now-position/speed,track=track,source="human-slide-animation"}
        attacks[other]=entry
       end
       entry.seen=now;entry.track=track;entry.trackPosition=position
       break
      end
     end
    end
   end
  end
  end)
  if not scanned and IS_Slide.traceError then IS_Slide.traceError("human slide actor",err) end
 end
end
-- Track short position changes independently of attack events so a sudden
-- direction reversal is visible when replicated velocity is briefly stale.
IS_Slide.motionSamples=setmetatable({},{__mode="k"})
IS_Slide.ballMotionSamples=setmetatable({},{__mode="k"})
IS_Slide.sampleRelativeMotion=function(root,model,now)
 if not root or not model then return end
 local enemy=model:FindFirstChild("HumanoidRootPart")
 if not enemy then return end
 local ball=IS_Slide.heldBall
 local ballAt=IS_Slide.heldBallAt
 if ball and ballAt and os.clock()-ballAt>=0 and os.clock()-ballAt<=0.12 then
  local ballOffset=flat(ball-enemy.Position)
  local previous=IS_Slide.ballMotionSamples[model]
  if not previous then IS_Slide.ballMotionSamples[model]={offset=ballOffset,at=now,ballAt=ballAt}
  else
   local dt=now-previous.at
   if dt>=0.035 and dt<=0.20 and ballAt~=previous.ballAt then
    local measured=(previous.offset-ballOffset)/dt
    previous.offset=ballOffset;previous.at=now;previous.ballAt=ballAt
    if measured.Magnitude<=100 then previous.velocity=measured;previous.measuredAt=now end
   elseif dt<0 or dt>0.20 then
    IS_Slide.ballMotionSamples[model]={offset=ballOffset,at=now,ballAt=ballAt}
   end
  end
 else IS_Slide.ballMotionSamples[model]=nil end
 local offset=flat(root.Position-enemy.Position)
 local old=IS_Slide.motionSamples[model]
 if not old then IS_Slide.motionSamples[model]={offset=offset,at=now};return end
 local dt=now-old.at
 if dt>=0.04 and dt<=0.25 then
  local measured=(old.offset-offset)/dt
  old.offset=offset;old.at=now
  if measured.Magnitude<=100 then old.velocity=measured;old.measuredAt=now end
 elseif dt<0 or dt>0.25 then
  IS_Slide.motionSamples[model]={offset=offset,at=now}
 end
end
-- A confirmed slide can reach the carrier before full hitbox metadata loads,
-- or before the trajectory planner yields a contact time. Use live relative
-- motion for a short close-range fallback; a slide moving away is ignored.
IS_Slide.closeEmergency=function(root,enemy,attack,now)
 if not root or not enemy or not attack or attack.kind~="slide"
  or type(attack.started)~="number" or type(attack.seen)~="number"
  or now-attack.seen>0.75 or now-attack.seen< -0.06
  or now-attack.started< -0.06 or now-attack.started>0.75 then return nil end
 if IS_Slide.ready and type(IS_Slide.delay)=="number" and type(IS_Slide.active)=="number"
  and IS_Slide.active>0 and now-attack.started>IS_Slide.delay+IS_Slide.active+0.06 then return nil end
 local offset=flat(root.Position-enemy.Position)
 local distance=offset.Magnitude
 if distance>9.5 then return nil end
 local velocity=flat(enemy.AssemblyLinearVelocity-root.AssemblyLinearVelocity)
 local sample=enemy.Parent and IS_Slide.motionSamples[enemy.Parent]
 if distance>0.05 and sample and sample.velocity and sample.measuredAt
  and now-sample.measuredAt>=0 and now-sample.measuredAt<=0.12
  and sample.velocity:Dot(offset.Unit)>velocity:Dot(offset.Unit)+3 then
  velocity=sample.velocity
 end
 local heading=flat(enemy.AssemblyLinearVelocity)
 if distance>0.05 and velocity.Magnitude>=8 and velocity:Dot(offset.Unit)>3
  and (heading.Magnitude<3 or heading:Dot(offset.Unit)<velocity:Dot(offset.Unit)*0.5) then
  heading=velocity
 end
 if heading.Magnitude<3 then heading=attack.direction or flat(enemy.CFrame.LookVector) end
 if heading.Magnitude<0.1 then return nil end
 heading=heading.Unit
 local aim=distance>0.05 and heading:Dot(offset.Unit) or 1
 local closing=distance>0.05 and velocity:Dot(offset.Unit) or 0
 -- A fresh, face-on slide already in reach needs an immediate response,
 -- including the brief startup before replicated velocity has accelerated.
 local look=enemy.CFrame and flat(enemy.CFrame.LookVector) or heading
 local facing=distance>0.05 and look.Magnitude>0.1 and look.Unit:Dot(offset.Unit) or 1
 local startupAligned=velocity.Magnitude<8
 if not startupAligned and distance>0.05 then
  local speed2=velocity:Dot(velocity)
  local closestTime=math.clamp(offset:Dot(velocity)/speed2,0,0.30)
  startupAligned=(offset-velocity*closestTime).Magnitude<=4.0
 end
 if distance<=5 and math.abs(enemy.Position.Y-root.Position.Y)<=7
  and facing>=0.65 and closing>=-2 and startupAligned then
  return {root=enemy,age=now-attack.started,score=now-attack.started,fireAt=0,direction=heading,source="close face-on"}
 end
 -- A lateral cut can take the carrier across a confirmed slide even if
 -- the slider is not aimed at the carrier's current location. Calculate the
 -- first relative-motion intersection rather than relying on facing alone.
 local ownVelocity=flat(root.AssemblyLinearVelocity)
 if distance>0.05 and distance<=8.5 and ownVelocity.Magnitude>=3
  and math.abs(ownVelocity.Unit:Dot(heading))<0.65
  and ownVelocity:Dot(-offset.Unit)>1 and closing>1 then
  local a=velocity:Dot(velocity)
  local b=-2*offset:Dot(velocity)
  local c=offset:Dot(offset)-4.3*4.3
  local discriminant=b*b-4*a*c
  if a>0.01 and discriminant>=0 then
   local t=(-b-math.sqrt(discriminant))/(2*a)
   if (c<=0 or t>=0) and t<=0.34 then
    return {root=enemy,age=now-attack.started,score=now-attack.started,fireAt=0,direction=heading}
   end
  end
 end
 -- Side and rear slides can converge even when the attacker is not
 -- pointing directly at the current position. Use relative motion to check
 -- whether a confirmed slide can reach the carrier in the next few frames.
 local carrierHeading=flat(root.AssemblyLinearVelocity)
 if carrierHeading.Magnitude<2 and root.CFrame then carrierHeading=flat(root.CFrame.LookVector) end
 if distance>0.05 and carrierHeading.Magnitude>0.1 and distance<=8.5 then
  local attackSide=(-offset.Unit):Dot(carrierHeading.Unit)
  local speed2=velocity:Dot(velocity)
  if attackSide<0.35 and closing>=3 and speed2>0.01 then
   local t=math.clamp(offset:Dot(velocity)/speed2,0,0.38)
   local gap=(offset-velocity*t).Magnitude
   local timeToReach=math.max(0,(distance-4.3)/closing)
   if t>0 and gap<=4.3 and timeToReach<=0.38 then
    return {root=enemy,age=now-attack.started,score=now-attack.started,fireAt=0,direction=heading}
   end
  end
 end
 if distance<=3.5 and (aim>0.2 or distance<=1.5) then
  return {root=enemy,age=now-attack.started,score=now-attack.started,fireAt=0,direction=heading}
 end
 -- A confirmed close slide that is actually closing can hit before the
 -- sampled trajectory reports its exact contact. Avoid long-range triggers.
 if distance<=6.25 and aim>=0.60 and closing>=3 then
  return {root=enemy,age=now-attack.started,score=now-attack.started,fireAt=0,direction=heading}
 end
 -- Replicated slide velocity can briefly read as zero in a crowded match.
 -- During a confirmed slide's active hitbox window, a nearby attacker who is
 -- facing us is still dangerous even if the velocity sample has not arrived.
 local age=now-attack.started
 local start=IS_Slide.ready and IS_Slide.delay or 0.27
 local duration=IS_Slide.ready and IS_Slide.active or 0.30
 local reach=math.min(5,math.max(4.4,IS_BoxHalf+IS_Tune.ContactPadding))
 if age>=math.max(0,start-0.02) and age<=start+duration+0.06
  and distance<=reach and aim>=0.55 then
  return {root=enemy,age=age,score=age,fireAt=0,direction=heading}
 end
 if closing<=2 or aim<0.45 or (distance>7 and closing<10) then return nil end
 local speed2=velocity:Dot(velocity)
 if speed2<0.01 then return nil end
 local t=math.clamp(offset:Dot(velocity)/speed2,0,0.30)
 local contactTime=math.max(0,(distance-4.3)/closing)
 -- At the edge of the scan range, a fast confirmed slide can arrive in
 -- under a third of a second. Predict the close approach, not distance alone.
 if contactTime>0.28+(IS_Slide.reactionBuffer and IS_Slide.reactionBuffer() or 0) or (offset-velocity*t).Magnitude>4.3 then return nil end
 return {root=enemy,age=now-attack.started,score=now-attack.started,fireAt=0,direction=heading}
end

-- Predict contact with the carrier independently of the rendered ball. A
-- confirmed, fresh slide and a fresh measured relative velocity are required;
-- being nearby alone is never enough. The intersection must occur during the
-- game's active hitbox window and inside its normal contact radius.
IS_Slide.observedCarrierRootThreat=function(root,enemy,attack,now)
 if attack then attack.rootProbe="insufficient fresh carrier motion" end
 if not IS_Slide.ready or not root or not enemy or not attack or attack.kind~="slide"
  or IS_Slide.previousPossession~="self" or type(attack.started)~="number"
  or type(attack.seen)~="number" or now-attack.seen< -0.06 or now-attack.seen>0.12
  or math.abs(root.Position.Y-enemy.Position.Y)>7 then return nil end
 local age=now-attack.started
 if age< -0.06 or IS_Slide.active<=0 or age>IS_Slide.delay+IS_Slide.active then return nil end
 local sample=enemy.Parent and IS_Slide.motionSamples[enemy.Parent]
 if not sample or not sample.velocity or not sample.measuredAt
  or now-sample.measuredAt<0 or now-sample.measuredAt>0.12 then return nil end
 local offset=flat(root.Position-enemy.Position)
 local distance=offset.Magnitude
 if distance<0.05 or distance>24 then return nil end
 local velocity=sample.velocity
 local speed2=velocity:Dot(velocity)
 local closing=velocity:Dot(offset.Unit)
 if speed2<100 or closing<5 then
  attack.rootProbe="not closing; rate="..tostring(math.floor(closing*10)/10);return nil
 end
 local first=math.max(0,IS_Slide.delay-age)
 local last=math.min(0.35+(IS_Slide.reactionBuffer and IS_Slide.reactionBuffer() or 0),IS_Slide.delay+IS_Slide.active-age)
 if last<first then return nil end
 local radius=math.clamp(IS_BoxHalf+IS_Tune.ContactPadding,1.5,5)
 local closest=math.clamp(offset:Dot(velocity)/speed2,first,last)
 local gap=(offset-velocity*closest).Magnitude
 attack.rootProbe=string.format("gap=%.1f radius=%.1f closing=%.1f offset=(%.1f,%.1f) relative=(%.1f,%.1f) window=%.2f-%.2f",
  gap,radius,closing,offset.X,offset.Z,velocity.X,velocity.Z,first,last)
 if gap>radius then return nil end
 local along=offset:Dot(velocity)
 local discriminant=along*along-speed2*(offset:Dot(offset)-radius*radius)
 if discriminant<0 then return nil end
 local enter=(along-math.sqrt(discriminant))/speed2
 local leave=(along+math.sqrt(discriminant))/speed2
 local contact=math.max(first,enter,0)
 if contact>last or contact>leave then return nil end
 local enemyVelocity=velocity+flat(root.AssemblyLinearVelocity)
 local direction=enemyVelocity.Magnitude>=3 and enemyVelocity.Unit or flat(enemy.CFrame.LookVector)
 return {root=enemy,age=age,score=age+contact,fireAt=0,direction=direction,source="observed carrier root"}
end

-- A server-side tackle may register despite a wider locally measured pass.
-- This limited fallback needs a fresh confirmed slide, sustained closing, a
-- nearby carried ball and alignment toward it. It is deliberately separate
-- from exact contact so the report identifies this uncertain decision.
IS_Slide.uncertainSlideThreat=function(root,enemy,attack,now)
 if not IS_Slide.ready or IS_Slide.previousPossession~="self" or not root or not enemy or not attack
  or attack.kind~="slide" or type(attack.started)~="number" or type(attack.seen)~="number"
  or now-attack.seen<0 or now-attack.seen>0.12 then return nil end
 local age=now-attack.started
 if age<0.08 or age>0.28 or age>IS_Slide.delay+IS_Slide.active then return nil end
 local ball=IS_Slide.heldBall
 if not ball or not IS_Slide.heldBallAt or os.clock()-IS_Slide.heldBallAt<0 or os.clock()-IS_Slide.heldBallAt>0.12
  or flat(ball-root.Position).Magnitude>8 or math.abs(root.Position.Y-enemy.Position.Y)>7 then return nil end
 local sample=enemy.Parent and IS_Slide.motionSamples[enemy.Parent]
 if not sample or not sample.velocity or not sample.measuredAt or now-sample.measuredAt<0 or now-sample.measuredAt>0.12 then return nil end
 local offset=flat(root.Position-enemy.Position)
 local distance=offset.Magnitude
 if distance<=9.5 or distance>12 then return nil end
 local velocity=sample.velocity
 local speed2=velocity:Dot(velocity)
 local closing=velocity:Dot(offset.Unit)
 if speed2<144 or closing<12 then return nil end
 local rawVelocity=flat(enemy.AssemblyLinearVelocity-root.AssemblyLinearVelocity)
 local rawClosing=rawVelocity:Dot(offset.Unit)
 if closing-rawClosing<15 then return nil end
 local first=math.max(0,IS_Slide.delay-age)
 local last=math.min(0.35+(IS_Slide.reactionBuffer and IS_Slide.reactionBuffer() or 0),IS_Slide.delay+IS_Slide.active-age)
 if last<first then return nil end
 local closest=math.clamp(offset:Dot(velocity)/speed2,first,last)
 local gap=(offset-velocity*closest).Magnitude
 if gap>9.1 then return nil end
 local ballOffset=flat(ball-enemy.Position)
 if ballOffset.Magnitude<0.05 then return nil end
 local heading=typeof(attack.direction)=="Vector3" and flat(attack.direction) or flat(enemy.CFrame.LookVector)
 local measured=velocity+flat(root.AssemblyLinearVelocity)
 if measured.Magnitude>=8 and measured:Dot(ballOffset.Unit)>3 then heading=measured end
 if heading.Magnitude<0.1 or heading.Unit:Dot(ballOffset.Unit)<0.70 then return nil end
 attack.uncertainProbe=string.format("gap=%.1f closing=%.1f rawClosing=%.1f ballAim=%.2f",gap,closing,rawClosing,heading.Unit:Dot(ballOffset.Unit))
 return {root=enemy,age=age,score=age+closest,fireAt=0,direction=heading.Unit,source="uncertain converging slide"}
end

-- When the carried-ball offset is stable for a short interval, predict its
-- approach using observed carrier-to-slider motion as a second hypothesis.
-- A confirmed slide and an actual intersection are still required.
IS_Slide.carrierOffsetThreat=function(root,enemy,attack,now)
 if attack then attack.carrierProbe="insufficient fresh carrier motion" end
 local ball=IS_Slide.heldBall
 local sample=enemy.Parent and IS_Slide.motionSamples[enemy.Parent]
 local observedBall=enemy.Parent and IS_Slide.ballMotionSamples[enemy.Parent]
 if not IS_Slide.ready or not ball or not IS_Slide.heldBallAt or os.clock()-IS_Slide.heldBallAt<0 or os.clock()-IS_Slide.heldBallAt>0.12
  or not sample or not sample.velocity or not sample.measuredAt or now-sample.measuredAt<0 or now-sample.measuredAt>0.12
  or not observedBall or not observedBall.velocity or not observedBall.measuredAt or now-observedBall.measuredAt<0 or now-observedBall.measuredAt>0.12
  or not attack or attack.kind~="slide" or type(attack.started)~="number" or type(attack.seen)~="number"
  or now-attack.seen< -0.06 or now-attack.seen>0.12 or math.abs(ball.Y-enemy.Position.Y)>7 then return nil end
 local age=now-attack.started
 if age< -0.06 or age>IS_Slide.delay+IS_Slide.active or IS_Slide.active<=0 then return nil end
 local ballOffset=flat(ball-root.Position)
 if ballOffset.Magnitude<0.4 or ballOffset.Magnitude>8 then return nil end
 local offset=flat(ball-enemy.Position)
 local distance=offset.Magnitude
 if distance<0.05 or distance>15 then return nil end
 local velocity=sample.velocity
 local speed2=velocity:Dot(velocity)
 local closing=velocity:Dot(offset.Unit)
 -- Reject widely inconsistent samples rather than treating noise as an attack.
 local difference=(velocity-observedBall.velocity).Magnitude
 if speed2<100 or closing<8 then
  attack.carrierProbe="not closing; rate="..tostring(math.floor(closing*10)/10);return nil
 end
 if difference>20 then
  attack.carrierProbe="samples disagree by "..tostring(math.floor(difference*10)/10);return nil
 end
 local first=math.max(0,IS_Slide.delay-age)
 local last=math.min(0.35+(IS_Slide.reactionBuffer and IS_Slide.reactionBuffer() or 0),IS_Slide.delay+IS_Slide.active-age)
 if last<first then return nil end
 local t=math.clamp(offset:Dot(velocity)/speed2,first,last)
 local gap=(offset-velocity*t).Magnitude
 local radius=math.clamp(IS_BoxHalf+IS_Tune.ContactPadding,1.5,5)
 attack.carrierProbe="gap="..tostring(math.floor(gap*10)/10).." radius="..tostring(math.floor(radius*10)/10).." closing="..tostring(math.floor(closing*10)/10)
 if gap>radius then return nil end
 local ballVelocity=flat(root.AssemblyLinearVelocity)
 if IS_Slide.heldBallVelocity and IS_Slide.heldBallVelocityAt
  and os.clock()-IS_Slide.heldBallVelocityAt>=0 and os.clock()-IS_Slide.heldBallVelocityAt<=0.12 then ballVelocity=IS_Slide.heldBallVelocity end
 local enemyVelocity=velocity+ballVelocity
 local direction=enemyVelocity.Magnitude>=3 and enemyVelocity.Unit or flat(enemy.CFrame.LookVector)
 return {root=enemy,age=age,score=age+t,fireAt=0,direction=direction,source="observed carrier trajectory"}
end

-- Independently predict the ball-to-slider separation from recent observed
-- positions. This avoids trusting a stale instantaneous player velocity when
-- a slider changes direction, while retaining the actual active hitbox window.
IS_Slide.observedBallThreat=function(root,enemy,attack,now)
 if attack then attack.observedBallProbe="insufficient fresh ball motion" end
 local ball=IS_Slide.heldBall
 local sample=enemy.Parent and IS_Slide.ballMotionSamples[enemy.Parent]
 if not IS_Slide.ready or not ball or not IS_Slide.heldBallAt or os.clock()-IS_Slide.heldBallAt<0 or os.clock()-IS_Slide.heldBallAt>0.12
  or not sample or not sample.velocity or not sample.measuredAt or now-sample.measuredAt<0 or now-sample.measuredAt>0.12
  or not attack or attack.kind~="slide" or type(attack.started)~="number" or type(attack.seen)~="number"
  or now-attack.seen< -0.06 or now-attack.seen>0.25 or math.abs(ball.Y-enemy.Position.Y)>7 then return nil end
 local age=now-attack.started
 if age< -0.06 or age>IS_Slide.delay+IS_Slide.active or IS_Slide.active<=0 then return nil end
 local offset=flat(ball-enemy.Position)
 local distance=offset.Magnitude
 if distance<0.05 or distance>15 then return nil end
 local velocity=sample.velocity
 local speed2=velocity:Dot(velocity)
 local closing=velocity:Dot(offset.Unit)
 if speed2<25 or closing<3 then
  attack.observedBallProbe="not closing; rate="..tostring(math.floor(closing*10)/10)
  return nil
 end
 local first=math.max(0,IS_Slide.delay-age)
 local last=math.min(0.28+(IS_Slide.reactionBuffer and IS_Slide.reactionBuffer() or 0),IS_Slide.delay+IS_Slide.active-age)
 if last<first then return nil end
 local t=math.clamp(offset:Dot(velocity)/speed2,first,last)
 local gap=(offset-velocity*t).Magnitude
 local radius=math.clamp(IS_BoxHalf+IS_Tune.ContactPadding,1.5,5)
 attack.observedBallProbe="gap="..tostring(math.floor(gap*10)/10).." radius="..tostring(math.floor(radius*10)/10).." closing="..tostring(math.floor(closing*10)/10)
 if gap>radius then return nil end
 local ballVelocity=flat(root.AssemblyLinearVelocity)
 if IS_Slide.heldBallVelocity and IS_Slide.heldBallVelocityAt
  and os.clock()-IS_Slide.heldBallVelocityAt>=0 and os.clock()-IS_Slide.heldBallVelocityAt<=0.12 then ballVelocity=IS_Slide.heldBallVelocity end
 local enemyVelocity=velocity+ballVelocity
 local direction=enemyVelocity.Magnitude>=3 and enemyVelocity.Unit or flat(enemy.CFrame.LookVector)
 return {root=enemy,age=age,score=age+t,fireAt=0,direction=direction,source="observed ball trajectory"}
end

-- Check the actual carried ball when its position is available. The target
-- remains a small hitbox along the slide path, not a distance-only trigger.
IS_Slide.carriedBallThreat=function(root,enemy,attack,now)
 local ball=IS_Slide.heldBall
 if not IS_Slide.ready or not ball or not IS_Slide.heldBallAt
  or os.clock()-IS_Slide.heldBallAt>0.12 or not attack or attack.kind~="slide"
  or type(attack.started)~="number" or type(attack.seen)~="number"
  or now-attack.seen< -0.06 or now-attack.seen>0.25 then return nil end
 local age=now-attack.started
 local windowEnd=IS_Slide.delay+IS_Slide.active
 if age< -0.06 or age>windowEnd or IS_Slide.active<=0 then return nil end
 local ballOffset=flat(ball-root.Position)
 if ballOffset.Magnitude<0.4 or ballOffset.Magnitude>8 or math.abs(ball.Y-root.Position.Y)>7
  or math.abs(ball.Y-enemy.Position.Y)>7 then return nil end
 local offset=flat(ball-enemy.Position)
 if offset.Magnitude<0.05 or offset.Magnitude>15 then return nil end
 local heading=typeof(attack.direction)=="Vector3" and flat(attack.direction) or flat(enemy.CFrame.LookVector)
 local sample=enemy.Parent and IS_Slide.motionSamples[enemy.Parent]
 if sample and sample.velocity and sample.measuredAt and now-sample.measuredAt>=0
  and now-sample.measuredAt<=0.12 then
  local measured=flat(sample.velocity)+flat(root.AssemblyLinearVelocity)
  if measured.Magnitude>=8 and measured:Dot(offset.Unit)>3 then heading=measured end
 end
 if heading.Magnitude<0.1 then return nil end
 heading=heading.Unit
 local aim=heading:Dot(offset.Unit)
 if aim<0.15 then attack.ballProbe="aim away dot="..tostring(math.floor(aim*100)/100);return nil end
 local travelNow=IS_TravelAt(math.max(0,age))
 local horizon=math.min(0.24+(IS_Slide.reactionBuffer and IS_Slide.reactionBuffer() or 0),math.max(0,windowEnd-age))
 local radius=math.clamp(IS_BoxHalf+IS_Tune.ContactPadding,1.5,5)
 local ballVelocity=flat(root.AssemblyLinearVelocity)
 local ballVelocitySource="player"
 if IS_Slide.heldBallVelocity and IS_Slide.heldBallVelocityAt
  and os.clock()-IS_Slide.heldBallVelocityAt>=0 and os.clock()-IS_Slide.heldBallVelocityAt<=0.12 then
  local observed=IS_Slide.heldBallVelocity
  if observed.Magnitude>1 or ballVelocity.Magnitude<3 then ballVelocity=observed;ballVelocitySource="ball" end
 end
 local minimum=math.huge
 for step=0,12 do
  local t=horizon*step/12
  if age+t>=IS_Slide.delay and horizon>0 then
   local advance=math.max(0,IS_TravelAt(age+t)-travelNow)
   local gap=(offset+ballVelocity*t-heading*advance).Magnitude
   minimum=math.min(minimum,gap)
   if gap<=radius then
    attack.ballProbe="contact gap="..tostring(math.floor(gap*10)/10).." radius="..tostring(math.floor(radius*10)/10).." velocity="..ballVelocitySource
    return {root=enemy,age=age,score=age+t,fireAt=0,direction=heading,source="carried ball path"}
   end
  end
 end
 if minimum==math.huge then attack.ballProbe="no active-window sample"
 else attack.ballProbe="miss gap="..tostring(math.floor(minimum*10)/10).." radius="..tostring(math.floor(radius*10)/10).." aim="..tostring(math.floor(aim*100)/100).." velocity="..ballVelocitySource end
 return nil
end

-- React to a close converging path only while the game timer and hitbox
-- window are live; a long animation or a slide moving away is insufficient.
IS_Slide.timerOverlapThreat=function(root,enemy,attack,now)
 if not IS_Slide.ready or not root or not enemy or not attack or attack.kind~="slide"
  or type(attack.started)~="number" or type(attack.timerUntil)~="number"
  or type(attack.seen)~="number" or now-attack.seen<0 or now-attack.seen>0.12
  or now>attack.timerUntil or now-attack.started<0 or now-attack.started>1.25
  or math.abs(root.Position.Y-enemy.Position.Y)>7 then return nil end
 if IS_Slide.ready and type(IS_Slide.delay)=="number" and type(IS_Slide.active)=="number"
  and (IS_Slide.active<=0 or now-attack.started<IS_Slide.delay-0.10
   or now-attack.started>IS_Slide.delay+IS_Slide.active+0.06) then return nil end
 local offset=flat(root.Position-enemy.Position)
 local distance=offset.Magnitude
 if distance<0.05 or distance>7 then return nil end
 local velocity=flat(enemy.AssemblyLinearVelocity-root.AssemblyLinearVelocity)
 local sample=IS_Slide.motionSamples[enemy.Parent]
 if sample and sample.velocity and sample.measuredAt and now-sample.measuredAt>=0
  and now-sample.measuredAt<=0.12 and sample.velocity:Dot(offset.Unit)>velocity:Dot(offset.Unit)+3 then
  velocity=sample.velocity
 end
 local speed2=velocity:Dot(velocity)
 if speed2<4 or velocity:Dot(offset.Unit)<2 then return nil end
 local age=now-attack.started
 local first=math.max(0,IS_Slide.delay-age)
 local last=math.min(0.22,IS_Slide.delay+IS_Slide.active-age)
 if last<first then return nil end
 local closest=math.clamp(offset:Dot(velocity)/speed2,first,last)
 if (offset-velocity*closest).Magnitude>4.3 then return nil end
 return {root=enemy,age=now-attack.started,score=now-attack.started,fireAt=0,direction=velocity.Unit,source="active timer close"}
end

-- Only a fresh confirmed slide can trigger this early dodge. Calculate the
-- earliest predicted contact from live relative motion instead of distance alone.
IS_Slide.farContactThreat=function(root,enemy,attack,now)
 if not root or not enemy or not attack or attack.kind~="slide"
  or type(attack.started)~="number" or type(attack.seen)~="number" then return nil end
 local age=now-attack.started
 local signalAge=now-attack.seen
 if age< -0.06 or age>0.85 or signalAge< -0.06 or signalAge>0.75 then return nil end
 if IS_Slide.ready and type(IS_Slide.delay)=="number" and type(IS_Slide.active)=="number"
  and age>IS_Slide.delay+IS_Slide.active+0.06 then return nil end
 local offset=flat(root.Position-enemy.Position)
 local distance=offset.Magnitude
 if distance<=9.5 or distance>24 then return nil end
 local velocity=flat(enemy.AssemblyLinearVelocity-root.AssemblyLinearVelocity)
 local sample=enemy.Parent and IS_Slide.motionSamples[enemy.Parent]
 if sample and sample.velocity and sample.measuredAt
  and now-sample.measuredAt>=0 and now-sample.measuredAt<=0.12
  and sample.velocity:Dot(offset.Unit)>velocity:Dot(offset.Unit)+3 then velocity=sample.velocity end
 local speed2=velocity:Dot(velocity)
 local closing=velocity:Dot(offset.Unit)
 local radius=3.6
 local lead=0.26+(IS_Slide.reactionBuffer and IS_Slide.reactionBuffer() or 0)
 -- A newly confirmed slide can accelerate before replicated velocity catches
 -- up. Model the game's own travel curve over the remaining hitbox window.
 local currentPathMiss=false
 if speed2>=100 and closing>0 then
  -- Test the line's lateral miss independently of the current speed. A
  -- confirmed slide can accelerate and reach an aligned carrier sooner.
  local closestTime=math.max(0,offset:Dot(velocity)/speed2)
  currentPathMiss=(offset-velocity*closestTime).Magnitude>radius
 end
 if not currentPathMiss and IS_Slide.ready and type(IS_Slide.total)=="number" and type(IS_Slide.delay)=="number"
  and type(IS_Slide.active)=="number" and age<=IS_Slide.total then
  local heading=typeof(attack.direction)=="Vector3" and flat(attack.direction) or flat(enemy.CFrame.LookVector)
  local enemyVelocity=flat(enemy.AssemblyLinearVelocity)
  if sample and sample.velocity and sample.measuredAt and now-sample.measuredAt>=0 and now-sample.measuredAt<=0.12 then
   local measuredEnemy=flat(sample.velocity)+flat(root.AssemblyLinearVelocity)
   if measuredEnemy.Magnitude>=8 and sample.velocity:Dot(offset.Unit)>3
    and measuredEnemy.Unit:Dot(offset.Unit)>0.2 then heading=measuredEnemy.Unit end
  end
  if heading.Magnitude>0.1 and velocity:Dot(offset.Unit)>=-3 then
   heading=heading.Unit
   if heading:Dot(offset.Unit)>=0.5 then
    local horizon=math.min(lead,math.max(0,IS_Slide.total-age),math.max(0,IS_Slide.delay+IS_Slide.active-age))
    local startTravel=IS_TravelAt(age)
    local myVelocity=flat(root.AssemblyLinearVelocity)
    for step=1,12 do
     local t=horizon*step/12
     if age+t>=IS_Slide.delay and horizon>0 then
      local advance=math.max(0,IS_TravelAt(age+t)-startTravel)
      local gap=offset+myVelocity*t-heading*advance
      if gap.Magnitude<=radius then
       return {root=enemy,age=age,score=age+t,fireAt=0,direction=heading,farContact=true,source="slide travel"}
      end
     end
    end
   end
  end
 end
 if closing<10 or speed2<0.01 then return nil end
 local b=offset:Dot(velocity)
 local discriminant=b*b-speed2*(offset:Dot(offset)-radius*radius)
 if discriminant<0 then return nil end
 local contact=(b-math.sqrt(discriminant))/speed2
 if contact<0 or contact>lead then return nil end
 return {root=enemy,age=age,score=age+contact,fireAt=0,direction=velocity.Unit,farContact=true}
end

-- Bounded local trace for diagnosing detection and attempted inputs. Actor IDs
-- are assigned locally; a sent input does not imply server acceptance.
IS_Slide.trace={events={},actors=setmetatable({},{__mode="k"}),nextActor=0}
IS_Slide.traceEvent=function(actor,kind,detail)
 local trace=IS_Slide.trace
 local id=0
 if actor then
  id=trace.actors[actor]
  if not id then trace.nextActor=trace.nextActor+1;id=trace.nextActor;trace.actors[actor]=id end
 end
 local events=trace.events
 events[#events+1]={at=os.clock(),actor=id,kind=kind,detail=detail or ""}
 if #events>360 then table.remove(events,1) end
end
IS_Slide.traceState=function(reason)
 local trace=IS_Slide.trace
 if trace.state~=reason then trace.state=reason;IS_Slide.traceEvent(nil,"state",reason) end
end
IS_Slide.traceError=function(source,err)
 local trace=IS_Slide.trace
 trace.errors=trace.errors or {}
 local detail=source..": "..tostring(err):sub(1,100)
 local now=os.clock()
 local previous=trace.errors[source]
 if not previous or previous.detail~=detail or now-previous.at>=2 then
  trace.errors[source]={detail=detail,at=now};IS_Slide.traceEvent(nil,"error",detail)
 end
end
IS_Slide.runScanner=function(source,scanner,...)
 local ok,err=pcall(scanner,...)
 if not ok then IS_Slide.traceError(source,err) end
end
IS_Slide.readinessFunction=function(name,originalName,wrapperName)
 local subtle=env and env.FrostSubtle
 if type(subtle)=="table" and type(subtle[originalName])=="function" then return subtle[originalName] end
 local current=controls and controls[name]
 if type(subtle)=="table" and subtle[wrapperName] and current==subtle[wrapperName] then return nil end
 return current
end
IS_Slide.originalDodgeReady=function()
 local avail=IS_Slide.readinessFunction("IsAvailable","availOrig","availWrap")
 local cooldown=IS_Slide.readinessFunction("GetCooldownRemaining","ctrlOrig","ctrlWrap")
 if type(avail)~="function" or type(cooldown)~="function" then return false end
 local gotAvail,value=pcall(avail,"Dribble")
 local gotCD,remaining=pcall(cooldown,"Dribble")
 return gotAvail and value==true and gotCD and type(remaining)=="number"
  and remaining==remaining and remaining<=0.05
end
IS_Slide.createReport=function()
 local now=os.clock()
 local trace=IS_Slide.trace
 local function observed(fn)
  if type(fn)~="function" then return "unavailable" end
  local ok,value=pcall(fn,"Dribble")
  if not ok then return "error" end
  if type(value)=="number" then return string.format("%.2f",value) end
  if type(value)=="boolean" then return tostring(value) end
  return "unknown"
 end
 local rawCD=IS_Slide.readinessFunction("GetCooldownRemaining","ctrlOrig","ctrlWrap")
 local rawAvail=IS_Slide.readinessFunction("IsAvailable","availOrig","availWrap")
 local dribbling="unavailable"
 if dodge and type(dodge.IsDribbling)=="function" then
  local ok,value=pcall(dodge.IsDribbling)
  if ok and type(value)=="boolean" then dribbling=tostring(value) elseif not ok then dribbling="error" end
 end
 local lines={"DODGE SCAN: local observations; input sent is not server confirmation.",
  "Predictor revision: carrier-root-v11",
  "Auto dribble="..tostring(UI.autoDribble).."; autoplay="..tostring(playing).."; predictor="..(IS_Slide.ready and "ready" or "metadata unavailable"),
  "Last decision="..tostring(IS_Slide.lastDecision or "none"),
  "Now: dribbling="..dribbling.."; modified cooldown="..observed(controls and controls.GetCooldownRemaining).."; modified available="..observed(controls and controls.IsAvailable),
  "Original cooldown="..observed(rawCD).."; original available="..observed(rawAvail),
  "Trace state="..tostring(trace.state or "not evaluated"),
  "Carried ball observation="..tostring(IS_Slide.heldBallStatus or "not sampled"),
  string.format("Slide metadata: delay=%.2f active=%.2f total=%.2f boxhalf=%.2f reach=%.2f",IS_Slide.delay or 0,IS_Slide.active or 0,IS_Slide.total or 0,IS_BoxHalf or 0,IS_Slide.reachMax or 0),
  "Events are seconds before this scan; actor numbers link observations."}
 local headerLines=#lines
 for _,event in ipairs(trace.events) do
  if now-event.at<=20 then lines[#lines+1]=string.format("-%.2fs actor=%d %s %s",now-event.at,event.actor,event.kind,event.detail) end
 end
 if #lines==headerLines then lines[#lines+1]="No recent events recorded." end
 return table.concat(lines,"\n")
end
-- Handler calls and synthetic keys only report that an input was attempted.
-- If the game itself still reports no dribble and original readiness, permit
-- one re-evaluation of the same still-live attack; never assume server success.
IS_Slide.verifyInputLater=function(handler,attack,actor,serverAttempt,localAttempt,character,fallback,previousDodge)
 if type(handler.IsDribbling)~="function" then return end
 task.delay(0.16,function()
  if not alive or not UI.autoDribble or player.Character~=character or lastDodge~=localAttempt
   or attack.firedAt~=serverAttempt or attack.keyRetry then return end
  local same=actor and (attacks[actor]==attack or (IS_Slide.airDiveRecords and IS_Slide.airDiveRecords[actor]==attack))
  if not same then return end
  local checked,active=pcall(handler.IsDribbling)
  if not checked or active~=false then
   IS_Slide.traceEvent(actor,"verify",checked and "dribble active" or "dribble state unavailable")
   return
  end
  local cdFn=IS_Slide.readinessFunction("GetCooldownRemaining","ctrlOrig","ctrlWrap")
  local availFn=IS_Slide.readinessFunction("IsAvailable","availOrig","availWrap")
  if type(cdFn)~="function" then
   IS_Slide.traceEvent(actor,"verify","original readiness unavailable; no retry")
   return
  end
  local gotCD,cd=pcall(cdFn,"Dribble")
  -- If neither active dribble nor an original cooldown is observed, undo the
  -- temporary local attempt marker. A real cooldown must never be cleared.
  if gotCD and type(cd)=="number" and cd==cd and cd<=0.05 and type(previousDodge)=="number" then
   lastDodge=previousDodge
   if IS_Slide.recentDodgeAt==localAttempt then
    IS_Slide.recentDodgeAt=nil;IS_Slide.recentDodgeUntil=0;IS_Slide.recentOpponent=nil
   end
   IS_Slide.traceEvent(actor,"verify",(fallback and "unconfirmed key" or "unconfirmed handler").." attempt; local cooldown restored")
  end
  local gotAvail,available=false,nil
  if type(availFn)=="function" then gotAvail,available=pcall(availFn,"Dribble") end
  if gotCD and type(cd)=="number" and cd==cd and cd<=0.05 and gotAvail and available==true then
   attack.keyRetry=true;attack.fired=false;IS_Slide.retryPermit=true
   local slideAttack=actor and attacks[actor]
   if slideAttack and slideAttack~=attack and slideAttack.firedAt==serverAttempt then slideAttack.fired=false end
   local air=actor and IS_Slide.airDiveRecords and IS_Slide.airDiveRecords[actor]
   if air and air~=attack and air.firedAt==serverAttempt then air.fired=false end
   IS_Slide.lastDecision="input unconfirmed; rechecking threat";IS_Slide.decisionAt=os.clock()
   IS_Slide.traceEvent(actor,"verify","not active; original ready; rechecking once")
  else
   IS_Slide.traceEvent(actor,"verify","not active; original readiness not confirmed")
  end
 end)
end

-- Keep the position history warm during the input holdoff and the game's
-- active dodge. This only observes motion: it never sends a second input.
IS_Slide.primeMotionSamples=function()
 local character=player.Character
 local root=character and character:FindFirstChild("HumanoidRootPart")
 if not root then return end
 local now=workspace:GetServerTimeNow()
 for _,other in ipairs(Players:GetPlayers()) do
  if other~=player and isOpponent(other) and other.Character then
   IS_Slide.sampleRelativeMotion(root,other.Character,now)
  end
 end
 for actor in pairs(attacks) do
  local model=actor:IsA("Player") and actor.Character or (actor:IsA("Model") and actor or nil)
  if model then IS_Slide.sampleRelativeMotion(root,model,now) end
 end
end
local function dodgeTick()
 if IS_Slide.trackPossession then pcall(IS_Slide.trackPossession) end
 if UIS:GetFocusedTextBox() then IS_Slide.traceState("text focused");return end
 if not UI.autoDribble then IS_Slide.traceState("auto dribble off");return end
 if not(UI.autoDribble or playing) then IS_Slide.traceState("inactive");return end
 if os.clock()-lastDodge<0.22 and not IS_Slide.retryPermit then
  pcall(IS_Slide.primeMotionSamples)
  IS_Slide.traceState("recent input holdoff");return
 end
 IS_Slide.retryPermit=false
 local character=player.Character
 local root=character and character:FindFirstChild("HumanoidRootPart")
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 if not root or not humanoid or humanoid.Health<=0 then IS_Slide.traceState("character unavailable");return end
 if IS_Slide.refreshHeldBall then
  local ok,err=pcall(IS_Slide.refreshHeldBall,root)
  if not ok and IS_Slide.traceError then IS_Slide.traceError("held ball",err) end
 end
 if not moduleUsable(dodge,"IsDribbling") then dodge=getModule(MODULE_PATHS.dodge.path,"HandleInputBegan") end
 if dodge and type(dodge.IsDribbling)=="function" then
  local ok,active=pcall(dodge.IsDribbling)
  if ok and active then pcall(IS_Slide.primeMotionSamples);IS_Slide.traceState("dribble active");return end
 end
 local now=workspace:GetServerTimeNow()if not moduleUsable(slide,"GetSlidingUntil")then slide=getModule(MODULE_PATHS.slide.path,"GetSlidingUntil")end if not IS_Slide.ready then pcall(IS_LoadSlide)end local slideConstants=slide and slide.Constants if slideConstants and type(slide.GetSlidingUntil)=="function"and type(slideConstants)=="table"and type(slideConstants.TotalMotionSeconds)=="number"then for _,other in ipairs(Players:GetPlayers())do pcall(function() local r=other.Character and other.Character:FindFirstChild("HumanoidRootPart")if r and isOpponent(other)and(r.Position-root.Position).Magnitude<=44 then local ok,untilTime=pcall(slide.GetSlidingUntil,other.Character)if ok and type(untilTime)=="number"then local started=untilTime-slideConstants.TotalMotionSeconds local age=now-started if age>=-0.06 and age<=slideConstants.TotalMotionSeconds+0.06 then local entry=attacks[other]if not entry or entry.kind~="slide"or type(entry.started)~="number" or math.abs(entry.started-started)>0.15 then entry={kind="slide",started=started,source="timer"}attacks[other]=entry end entry.seen=now entry.timerUntil=untilTime end end end end) end end if IS_Slide.scanKeeperPunch then IS_Slide.runScanner("scanKeeperPunch",IS_Slide.scanKeeperPunch,root,now) end if IS_Slide.scanNPCAttacks then IS_Slide.runScanner("scanNPCAttacks",IS_Slide.scanNPCAttacks,root,now) end if IS_Slide.scanHumanSlideAnimations then IS_Slide.runScanner("scanHumanSlideAnimations",IS_Slide.scanHumanSlideAnimations,root,now) end
-- Sample nearby opponents even before a slide signal arrives.
for _,other in ipairs(Players:GetPlayers()) do
 if other~=player and isOpponent(other) and other.Character then
  IS_Slide.sampleRelativeMotion(root,other.Character,now)
 end
end
for actor in pairs(attacks) do
 local model=actor:IsA("Player") and actor.Character or (actor:IsA("Model") and actor or nil)
 if model then IS_Slide.sampleRelativeMotion(root,model,now) end
end
local bestAttack,bestScore,bestKind
local dangerCount,pendingCount=0,0
local attackScanFailed=false
for other,attack in pairs(attacks) do
 local scanned,scanError=pcall(function()
  if type(attack)~="table" or type(attack.seen)~="number" then return end
 local model=other:IsA("Player") and other.Character or (other:IsA("Model") and other or nil)
 local otherRoot=model and model:FindFirstChild("HumanoidRootPart")
 local opponent=false
 if other:IsA("Player") then opponent=isOpponent(other)
 elseif IS_Slide.isNPCOpponent then opponent=IS_Slide.isNPCOpponent(model)==true end
 if not otherRoot or not opponent or now-attack.seen>1.0 then
  attacks[other]=nil
 else
  -- An attack marked handled before a new pickup may still be dangerous.
  -- Rearm it once for this possession; the game cooldown still applies.
  if attack.fired and attack.firedAt and lastPickupServerTime>0
   and attack.firedAt<lastPickupServerTime and now-lastPickupServerTime>=0
   and now-lastPickupServerTime<=0.6 and attack.rearmedPickup~=lastPickupServerTime then
   attack.fired=false;attack.rearmedPickup=lastPickupServerTime
  end
  local offset=flat(root.Position-otherRoot.Position)
  local distance=offset.Magnitude
  local direction=attack.direction or flat(otherRoot.CFrame.LookVector)
  if direction.Magnitude>0.01 then direction=direction.Unit end
  local facing=distance>0.01 and direction:Dot(offset.Unit) or 1
  local danger,score=false,math.huge
  if attack.kind=="kick" then
   local charge=attack.chargeDuration or (attack.chargeStarted and now-attack.chargeStarted)
   local fresh=not attack.releasedAt or now-attack.releasedAt<=0.45
   local keeperAttack=attack.goalkeeperPunch or (IS_Slide.isKeeper and IS_Slide.isKeeper(other)) local charged=keeperAttack or (charge and charge>=(distance<=3 and 0.18 or (distance<=4 and 0.20 or 0.225))) or (charge==nil and attack.releasedAt~=nil)
   danger=fresh and charged and distance<=(keeperAttack and 8.4 or 8.65) and (facing>=0.55 or distance<=3 or (keeperAttack and distance<=4))
   -- A second nearby kick that is already charging makes a movement-only
   -- slide escape unsafe; preserve the dodge for the combined threat.
   if fresh and not charged and not attack.fired and charge and charge>=0.10
    and distance<=8.65 and (facing>=0.55 or distance<=3) then pendingCount+=1 end
   if danger then
    -- Give overlap and the soonest approaching kick priority in a crowd.
    local relative=flat(otherRoot.AssemblyLinearVelocity-root.AssemblyLinearVelocity)
    local closing=distance>0.01 and math.max(0,relative:Dot(offset.Unit)) or 0
    score=distance<=3 and 0 or math.clamp((distance-3)/math.max(12,closing+12),0.02,0.35)
   end
  elseif attack.kind=="slide" and distance<=24 then
   IS_Slides[model]=attack
   local threat=nil
   local predictorStatus=IS_Slide.ready and "ready" or "metadata missing"
   if distance<=9.5 then
    if IS_Slide.ready then
     local extraLead=IS_Slide.reactionBuffer and IS_Slide.reactionBuffer() or 0
     local ok,predicted=pcall(IS_SlideThreat,root,{root=otherRoot,character=model},now,IS_Tune.FireLead+extraLead)
     if ok then
      -- A near miss or an intercept far in the future is not an immediate hit.
      if predicted and predicted.hasContact and predicted.age>=predicted.fireAt then threat=predicted end
     else predictorStatus="error";if IS_Slide.traceError then IS_Slide.traceError("close prediction",predicted) end end
    end
    local checked,emergency=pcall(IS_Slide.closeEmergency,root,otherRoot,attack,now)
    if checked and emergency then threat=emergency elseif not checked and IS_Slide.traceError then IS_Slide.traceError("close emergency",emergency) end
    if not threat and IS_Slide.timerOverlapThreat then
     local lateOK,late=pcall(IS_Slide.timerOverlapThreat,root,otherRoot,attack,now)
     if lateOK and late then threat=late elseif not lateOK and IS_Slide.traceError then IS_Slide.traceError("timer overlap",late) end
    end
   else
    local checked,predicted=pcall(IS_Slide.farContactThreat,root,otherRoot,attack,now)
    if checked then threat=predicted else predictorStatus="error";if IS_Slide.traceError then IS_Slide.traceError("far prediction",predicted) end end
   end
   attack.ballProbe=nil;attack.observedBallProbe=nil;attack.carrierProbe=nil;attack.rootProbe=nil;attack.uncertainProbe=nil
   if not threat and IS_Slide.observedCarrierRootThreat then
    local checked,predicted=pcall(IS_Slide.observedCarrierRootThreat,root,otherRoot,attack,now)
    if checked and predicted then threat=predicted elseif not checked and IS_Slide.traceError then IS_Slide.traceError("carrier root prediction",predicted) end
   end
   if attack.rootProbe then
    local ok,extra=pcall(function()
     local own=flat(root.AssemblyLinearVelocity)
     local theirs=flat(otherRoot.AssemblyLinearVelocity)
     local packet=typeof(attack.direction)=="Vector3" and flat(attack.direction) or nil
     local look=flat(otherRoot.CFrame.LookVector)
     local heading=packet or look
     local aim=distance>0.05 and heading.Magnitude>0.05 and heading.Unit:Dot(offset.Unit) or 0
     return string.format(" rawEnemy=(%.1f,%.1f) rawSelf=(%.1f,%.1f) %sAim=%.2f",theirs.X,theirs.Z,own.X,own.Z,packet and "packet" or "look",aim)
    end)
    if ok then attack.rootProbe=attack.rootProbe..extra end
   end
   if not threat and IS_Slide.uncertainSlideThreat then
    local checked,predicted=pcall(IS_Slide.uncertainSlideThreat,root,otherRoot,attack,now)
    if checked and predicted then threat=predicted elseif not checked and IS_Slide.traceError then IS_Slide.traceError("uncertain slide prediction",predicted) end
   end
   if not threat and IS_Slide.observedBallThreat then
    local checked,predicted=pcall(IS_Slide.observedBallThreat,root,otherRoot,attack,now)
    if checked and predicted then threat=predicted elseif not checked and IS_Slide.traceError then IS_Slide.traceError("observed ball prediction",predicted) end
   end
   if not threat and IS_Slide.carrierOffsetThreat then
    local checked,predicted=pcall(IS_Slide.carrierOffsetThreat,root,otherRoot,attack,now)
    if checked and predicted then threat=predicted elseif not checked and IS_Slide.traceError then IS_Slide.traceError("carrier path prediction",predicted) end
   end
   if not threat and IS_Slide.carriedBallThreat then
    local checked,predicted=pcall(IS_Slide.carriedBallThreat,root,otherRoot,attack,now)
    if checked and predicted then threat=predicted elseif not checked and IS_Slide.traceError then IS_Slide.traceError("carried ball prediction",predicted) end
   end
   -- Report relative closing speed and signal age so a miss can be
   -- distinguished from a slide going away or a stale replication update.
   local closing=0
   if distance>0.05 then closing=flat(otherRoot.AssemblyLinearVelocity-root.AssemblyLinearVelocity):Dot(offset.Unit) end
   local slideAge=type(attack.started)=="number" and math.max(0,now-attack.started) or -1
   local signalAge=math.max(0,now-attack.seen)
   IS_Slide.lastSlideAudit=string.format("slide %.1f: %s; close %.1f; age %.2f; signal %.2f; predictor %s",distance,threat and "threat" or "no hit",closing,slideAge,signalAge,predictorStatus)
   IS_Slide.lastSlideAuditAt=os.clock()
   local traceKind=threat and "threat" or "no hit"
   local traceAt=os.clock()
   local traceInterval=distance<=12 and 0.08 or 0.22
   if attack.traceResult~=traceKind or traceAt-(attack.traceAt or -math.huge)>=traceInterval then
    attack.traceResult=traceKind;attack.traceAt=traceAt
    local measured=IS_Slide.motionSamples[model]
    local observed=measured and measured.velocity and distance>0.05 and measured.velocity:Dot(offset.Unit) or 0
    local timer=type(attack.timerUntil)=="number" and attack.timerUntil-now or -1
    IS_Slide.traceEvent(other,"slide",string.format("distance=%.1f closing=%.1f measured=%.1f age=%.2f signal=%.2f timer=%.2f result=%s source=%s",distance,closing,observed,slideAge,signalAge,timer,traceKind,tostring(threat and threat.source or attack.source or "timer/remote")))
    if not attack.ballAuditAt or traceAt-attack.ballAuditAt>=(distance<=12 and 0.08 or 0.35) then
     attack.ballAuditAt=traceAt
     IS_Slide.traceEvent(other,"ball",tostring(IS_Slide.heldBallStatus or "not sampled"))
     if attack.rootProbe then IS_Slide.traceEvent(other,"root-path",attack.rootProbe) end
     if attack.uncertainProbe then IS_Slide.traceEvent(other,"uncertain-path",attack.uncertainProbe) end
     if attack.observedBallProbe then IS_Slide.traceEvent(other,"observed-path",attack.observedBallProbe) end
     if attack.carrierProbe then IS_Slide.traceEvent(other,"carrier-path",attack.carrierProbe) end
     if attack.ballProbe then IS_Slide.traceEvent(other,"ball-path",attack.ballProbe) end
    end
   end
   -- Capture readiness while the ball is still held, even when the path is
   -- rejected. Waiting until a later scan can show a completely different
   -- possession or cooldown after the tackle has already landed.
   if not threat and distance<=15 and IS_Slide.previousPossession=="self" and not attack.preThreatRecorded then
    attack.preThreatRecorded=true
    local function read(fn)
     if type(fn)~="function" then return "unknown" end
     local ok,value=pcall(fn,"Dribble")
     if not ok then return "error" end
     if type(value)=="number" or type(value)=="boolean" then return tostring(value) end
     return "unknown"
    end
    local rawAvailable=IS_Slide.readinessFunction and IS_Slide.readinessFunction("IsAvailable","availOrig","availWrap")
    local rawCooldown=IS_Slide.readinessFunction and IS_Slide.readinessFunction("GetCooldownRemaining","ctrlOrig","ctrlWrap")
    IS_Slide.traceEvent(other,"pre-threat readiness","raw available="..read(rawAvailable).." cooldown="..read(rawCooldown).."; modified available="..read(controls and controls.IsAvailable).." cooldown="..read(controls and controls.GetCooldownRemaining))
    if IS_Slide.actionSnapshot then
     local ok,detail=pcall(IS_Slide.actionSnapshot,character,humanoid)
     if ok then IS_Slide.traceEvent(other,"pre-threat context",detail) end
    end
   end
   -- Freeze the first in-range observation for this specific slide; continuing
   -- animation updates otherwise replace the useful beginning with stale data.
   if not attack.firstAuditCaptured then
    attack.firstAuditCaptured=true
    IS_Slide.firstSlideAudit=string.format("start %.1f studs %s closing %.1f age %.2f %s",distance,threat and "threat" or "no hit",closing,slideAge,predictorStatus)
    IS_Slide.firstSlideAuditAt=os.clock()
   end
   if threat then
    -- Capture readiness at the first detected threat, before sending input;
    -- the cooldown queried later in chat may be completely different.
    if not attack.readinessRecorded then
     attack.readinessRecorded=true
     local cdText="unknown"
     if type(controls.GetCooldownRemaining)=="function" then
      local cdOK,cd=pcall(controls.GetCooldownRemaining,"Dribble")
      if cdOK and type(cd)=="number" and cd==cd then cdText=string.format("%.2fs",math.max(0,cd)) end
     end
     local availText="unknown"
     if type(controls.IsAvailable)=="function" then
      local availOK,avail=pcall(controls.IsAvailable,"Dribble")
      if availOK and type(avail)=="boolean" then availText=avail and "yes" or "no" end
     end
     -- The optional client wrappers alter these reported values. Capture the
     -- original functions separately; neither observation confirms server state.
     local rawCD,rawAvailable="unknown","unknown"
     local subtle=env and env.FrostSubtle
     local cdFn=IS_Slide.readinessFunction and IS_Slide.readinessFunction("GetCooldownRemaining","ctrlOrig","ctrlWrap")
     local availFn=IS_Slide.readinessFunction and IS_Slide.readinessFunction("IsAvailable","availOrig","availWrap")
     if not IS_Slide.readinessFunction and type(subtle)=="table" then cdFn=subtle.ctrlOrig;availFn=subtle.availOrig end
     if type(cdFn)=="function" then
      local ok,v=pcall(cdFn,"Dribble")
      if ok and type(v)=="number" and v==v then rawCD=string.format("%.2fs",math.max(0,v)) end
     end
     if type(availFn)=="function" then
      local ok,v=pcall(availFn,"Dribble")
      if ok and type(v)=="boolean" then rawAvailable=v and "yes" or "no" end
     end
     IS_Slide.lastThreatReadiness="raw cd "..rawCD.." avail "..rawAvailable.."; mod cd "..cdText.." avail "..availText
     IS_Slide.lastThreatReadinessAt=os.clock()
     IS_Slide.traceEvent(other,"readiness",IS_Slide.lastThreatReadiness)
    end
    danger=true
    score=math.max(0,threat.score-threat.age)
    attack.slideThreat=threat
   end
  end
  if danger and not attack.fired then
   dangerCount+=1
   if not bestScore or score<bestScore then
    bestAttack,bestScore,bestKind=attack,score,attack.kind
    bestAttack.opponent=other
   end
  end
 end
 end)
 if not scanned then
  attackScanFailed=true
  IS_Slide.lastDecision="slide scan error; retrying";IS_Slide.decisionAt=os.clock()
  if IS_Slide.traceError then IS_Slide.traceError("attack scan",scanError) end
 elseif type(attack)~="table" or type(attack.seen)~="number" then attacks[other]=nil end
end
if IS_Slide.airDiveDanger then
 local ok,air=pcall(IS_Slide.airDiveDanger,root,now)
 if ok and air and not air.fired then
  dangerCount+=1
  if not bestScore or air.score<bestScore then bestAttack,bestScore,bestKind=air,air.score,"airDive" end
 end
end
if not bestAttack and not attackScanFailed then IS_Slide.traceState("scanning") end
if bestAttack then
 if cfg.dryRun then bestAttack.fired=true;return end
 if not bestAttack.contextRecorded and IS_Slide.actionSnapshot then
  local observed,detail=pcall(IS_Slide.actionSnapshot,character,humanoid)
  if observed then IS_Slide.traceEvent(bestAttack.opponent,"context",detail);bestAttack.contextRecorded=true end
 end
 local approachDodge=false
 if IS_Slide.previousPossession=="self" and bestKind=="slide" and bestAttack.slideThreat and bestAttack.slideThreat.root
  and IS_Slide.originalDodgeReady and IS_Slide.originalDodgeReady() then
  approachDodge=flat(bestAttack.slideThreat.root.Position-root.Position).Magnitude>9.5
 end

 -- A safe sidestep can save the dodge. Keep scanning and use the dodge if
 -- the predicted contact remains imminent or the movement fails to clear it.
 local imminentRootDodge=bestKind=="slide" and bestAttack.slideThreat and bestAttack.slideThreat.source=="observed carrier root"
  and IS_Slide.previousPossession=="self" and IS_Slide.originalDodgeReady and IS_Slide.originalDodgeReady()
 if not approachDodge and not imminentRootDodge and bestKind=="slide" and dangerCount==1 and pendingCount==0 and bestAttack.slideThreat and IS_Slide.tryEvade then
  local ok,moved=pcall(IS_Slide.tryEvade,character,root,humanoid,bestAttack,bestAttack.slideThreat)
  if ok and moved then
   IS_Slide.lastDecision="moving from slide; watching contact";IS_Slide.decisionAt=os.clock()
   IS_Slide.traceState("movement evade")
   return
  end
 end
 IS_Slide.evadeUntil=0
 if type(controls.GetCooldownRemaining)=="function" then
  local valid,remaining=pcall(controls.GetCooldownRemaining,"Dribble")
  if valid and type(remaining)=="number" and remaining>0.05 then
   IS_Slide.lastDecision="cooldown - "..bestKind;IS_Slide.decisionAt=os.clock();IS_Slide.traceState("cooldown");return
  end
 end
 if prepareForSlideDodge and not prepareForSlideDodge() then
  IS_Slide.lastDecision="shot cancel unavailable";IS_Slide.decisionAt=os.clock();IS_Slide.traceState("shot cancel unavailable");return
 end
 local ok,available=pcall(controls.IsAvailable,"Dribble")
 if ok and available==true then
  local made,input=pcall(controls.CreateInput,"Dribble")
  if made and input then
   if type(input)=="table" and input.UserInputState==nil then
    pcall(function() input.UserInputState=Enum.UserInputState.Begin end)
   end
   local handler=dodge
   -- Set the movement direction immediately before the slide dodge input.
   -- Kicks and other dodge types keep their existing direction.
   local aimToken=nil
   if approachDodge and IS_Slide.beginSlideAim then
    local aimed,token=pcall(IS_Slide.beginSlideAim,character,root,bestAttack)
    if aimed then aimToken=token end
    IS_Slide.traceEvent(bestAttack.opponent,"aim",aimToken and "toward slider" or "not applied")
   end
   local fired,result=pcall(handler.HandleInputBegan,input,false)
   IS_Slide.traceEvent(bestAttack.opponent,"handler",(fired and "returned " or "error ")..tostring(result))
   local fallback=false
   local fallbackReason=nil
   local allowFallback=not fired
   if fired and result==false then
    -- A cached owner can lag a pickup. When the game reports the action is
    -- available, try the normal bound input after a rejected handler call.
    local active=false
    if type(handler.IsDribbling)=="function" then
     local checked,value=pcall(handler.IsDribbling)
     active=checked and value==true
    end
    if active then result=true else allowFallback=true end
   end
   if not fired then warn("[AutoDribble] Input handler error: "..tostring(result)) end
   if allowFallback then
    -- A normal bound-key attempt is allowed only after the game's availability
    -- and cooldown checks above. It does not imply the server accepted it.
    local key=resolveBoundKey({"Dribble"},BINDS.dribble)
    local held=key and UIS:IsKeyDown(key)
    local method=key and not held and keyDownRaw(key) or nil
    if method then
     task.delay(0.04,function()keyUpMethod(method,key)end)
     fired=true;result=true;fallback=true
    else
     fallbackReason=held and "key already held" or "key input unavailable"
    end
   end
   if fired and result~=false then
    if aimToken and IS_Slide.confirmSlideAim then IS_Slide.confirmSlideAim(aimToken) end
    if not fallback and type(handler.HandleInputEnded)=="function" then
     task.delay(0.04,function()
      if type(input)=="table" then pcall(function()input.UserInputState=Enum.UserInputState.End end) end
      pcall(handler.HandleInputEnded,input,false)
     end)
    end
    local previousDodge=lastDodge
    lastDodge=os.clock()
    IS_Slide.lastDecision=(fallback and "key input sent: " or "dodge input: ")..bestKind;IS_Slide.decisionAt=lastDodge
    IS_Slide.traceEvent(bestAttack.opponent,"input",(fallback and "key sent " or "handler sent ")..bestKind)
    bestAttack.fired=true
    bestAttack.firedAt=now
    -- A jump-slide can be reported by both the slide and air-dive scanners.
    local actor=bestAttack.opponent
    local sameAttack=actor and attacks[actor]
    if sameAttack and sameAttack.kind=="slide" then sameAttack.fired=true;sameAttack.firedAt=now end
    local airRecord=actor and IS_Slide.airDiveRecords and IS_Slide.airDiveRecords[actor]
    if airRecord and bestKind=="slide" then airRecord.fired=true;airRecord.firedAt=now end
    IS_Slide.verifyInputLater(handler,bestAttack,actor,now,lastDodge,character,fallback,previousDodge)
    IS_Slide.recentOpponent=actor
    IS_Slide.recentDodgeAt=lastDodge
    IS_Slide.recentDodgeUntil=lastDodge+1.2
   else
    if aimToken and IS_Slide.cancelSlideAim then IS_Slide.cancelSlideAim(aimToken) end
    IS_Slide.lastDecision=(fired and "handler returned false" or "dodge handler error")..(fallbackReason and ("; "..fallbackReason) or "")
    IS_Slide.decisionAt=os.clock()
    IS_Slide.traceState(IS_Slide.lastDecision)
   end
  else
   IS_Slide.lastDecision="dodge input unavailable";IS_Slide.decisionAt=os.clock();IS_Slide.traceState(IS_Slide.lastDecision)
  end
 else
  IS_Slide.lastDecision=ok and ("dodge availability: "..tostring(available)) or "dodge availability error"
  IS_Slide.decisionAt=os.clock();IS_Slide.traceState(IS_Slide.lastDecision)
 end
end
end
local controllers,moveChar=nil,nil local lastMove=0 local lastContestJump=0 local autoJumpEnabled=false local nextFreeJump=os.clock()+math.random(6,11)local recovering={}local feintStart,nextFeint,feintSide=0,0,1 local KEY={}
KEY.lobStatus="waiting"
KEY.lobMaxRange=85
KEY.lobNote=function(message)
 KEY.lobStatus=message
 KEY.lobStatusUntil=os.clock()+2
end
-- Periodically let the game's normal speed apply for 0.1 seconds.
KEY.normalSpeedWindow=function()
 if not playing or not KEY.speedCycleStart then return false end
 local elapsed=os.clock()-KEY.speedCycleStart
 return elapsed>=1 and elapsed%1<0.1
end
-- Preserve the player's normal movement speed during the dribble action.
do
 local character,humanoid,manager
 local humNormal,managerNormal
 local humApplied,managerApplied
 local humBefore,managerBefore
 local constants,originalConstant,lastConstant
 local nextConstantCheck=0
 local active=true
 local function restoreProperties()
  if humanoid and humApplied then pcall(function()
   if humanoid.WalkSpeed==humApplied and humNormal then humanoid.WalkSpeed=humNormal end
  end) end
  if manager and managerApplied then pcall(function()
   if manager.BaseMoveSpeed==managerApplied and managerNormal then manager.BaseMoveSpeed=managerNormal end
  end) end
  humApplied,managerApplied=nil,nil
  humBefore,managerBefore=nil,nil
 end
 local function pauseOverrides()
  if humanoid and humApplied and humBefore~=nil then pcall(function()
   if humanoid.WalkSpeed==humApplied then humanoid.WalkSpeed=humBefore end
  end) end
  if manager and managerApplied and managerBefore~=nil then pcall(function()
   if manager.BaseMoveSpeed==managerApplied then manager.BaseMoveSpeed=managerBefore end
  end) end
  humApplied,managerApplied=nil,nil
  humBefore,managerBefore=nil,nil
 end
 local function restoreConstant()
  if constants and originalConstant~=nil and lastConstant~=nil then pcall(function()
   if constants.WalkSpeed==lastConstant then constants.WalkSpeed=originalConstant end
  end) end
  constants,originalConstant,lastConstant=nil,nil,nil
 end
 KEY.dribbleSpeedRestore=function()
  active=false
  restoreProperties()
  restoreConstant()
 end
 KEY.dribbleSpeedStep=function()
  if not active then return end
  if KEY.normalSpeedWindow() then
   pauseOverrides()
   restoreConstant()
   nextConstantCheck=0
   return
  end
  local char=player.Character
  if char~=character then
   restoreProperties()
   character,humanoid,manager=char,nil,nil
   humNormal,managerNormal=nil,nil
  end
  if not char then return end
  if not humanoid or not humanoid.Parent then humanoid=char:FindFirstChildOfClass("Humanoid") end
  if not manager or not manager.Parent then manager=char:FindFirstChildOfClass("ControllerManager") end
  local ok,dribbling=pcall(char.GetAttribute,char,"Dribbling")
  dribbling=ok and dribbling==true
  if not dribbling and dodge and type(dodge.IsDribbling)=="function" then
   local found,value=pcall(dodge.IsDribbling)
   dribbling=found and value==true
  end
  local paused=false
  for _,attribute in ipairs({"Ragdolled","Stunned"}) do
   local found,value=pcall(char.GetAttribute,char,attribute)
   if found and value==true then paused=true;break end
  end
  if not dribbling then
   restoreProperties()
   if humanoid then pcall(function()
    local v=humanoid.WalkSpeed
    if type(v)=="number" and v>=8 and v<=60 then humNormal=v end
   end) end
   if manager then pcall(function()
    local v=manager.BaseMoveSpeed
    if type(v)=="number" and v>=8 and v<=60 then managerNormal=v end
   end) end
  elseif not paused then
   if humanoid and humNormal then pcall(function()
    if humanoid.WalkSpeed<humNormal then if not humApplied then humBefore=humanoid.WalkSpeed end humanoid.WalkSpeed=humNormal;humApplied=humNormal end
   end) end
   if manager and managerNormal then pcall(function()
    if manager.BaseMoveSpeed<managerNormal then if not managerApplied then managerBefore=manager.BaseMoveSpeed end manager.BaseMoveSpeed=managerNormal;managerApplied=managerNormal end
   end) end
  else
   restoreProperties()
  end
  local now=os.clock()
  if now<nextConstantCheck then return end
  nextConstantCheck=now+0.5
  if not constants then
   local shared=getModule("Modules.Actions.Dodge")
   local c=shared and shared.Constants
   if type(c)=="table" and type(c.WalkSpeed)=="number" then
    constants,originalConstant=c,c.WalkSpeed
   end
  end
  if constants then pcall(function()
   local target=math.max(16,humNormal or 0,managerNormal or 0)
   if constants.WalkSpeed~=target then constants.WalkSpeed=target end
   if constants.WalkSpeed==target then lastConstant=target end
  end) end
 end
end

-- Keep the bot's shot count across reloads in the same server.
KEY.matchShots=type(env.FrostMatchShotState)=="table" and env.FrostMatchShotState or nil
if not KEY.matchShots or KEY.matchShots.placeId~=game.PlaceId or KEY.matchShots.jobId~=game.JobId then
 KEY.matchShots={placeId=game.PlaceId,jobId=game.JobId,count=0,resultsVisible=false}
end
env.FrostMatchShotState=KEY.matchShots
KEY.updateMatchShotCount=function()
 local now=os.clock()
 if now<(KEY.nextMatchCheck or 0) then return end
 KEY.nextMatchCheck=now+0.5
 local state=KEY.matchShots
 local foundId=nil
 for _,scope in ipairs({workspace,RS,player}) do
  for _,name in ipairs({"MatchId","MatchID","CurrentMatchId","ActiveMatchId"}) do
   local ok,value=pcall(scope.GetAttribute,scope,name)
   if ok and (type(value)=="string" or type(value)=="number") and tostring(value)~="" then foundId=tostring(value);break end
  end
  if foundId then break end
 end
 if foundId then
  if state.matchId~=nil and state.matchId~=foundId then state.count=0;KEY.fakeStreak=0;KEY.realShotStreak=0 end
  state.matchId=foundId
 end
 local results=getModule("Client.Interface.MatchResults","IsResultsVisible")
 if results then
  local ok,visible=pcall(results.IsResultsVisible)
  if ok and type(visible)=="boolean" then
   if visible and not state.resultsVisible then state.count=0;KEY.fakeStreak=0;KEY.realShotStreak=0 end
   state.resultsVisible=visible
  end
 end
end
KEY.jumpHeld,KEY.jumpMethod=false,nil
KEY.releaseJump=function()
 KEY.jumpToken=(KEY.jumpToken or 0)+1
 if not KEY.jumpHeld then return end
 keyUpMethod(KEY.jumpMethod,KEY.jumpKey or BINDS.dribble)
 KEY.jumpHeld,KEY.jumpMethod,KEY.jumpKey=false,nil,nil
end
KEY.contestJump=function(humanoid,deliberate,holdTime)
 if UIS:GetFocusedTextBox() then return end
 if cfg.dryRun or ((not autoJumpEnabled and not deliberate) or KEY.jumpHeld) then return end
 local key=resolveBoundKey(INPUT_ACTIONS.jump,BINDS.dribble)
 local method=keyDownRaw(key)
 if method then
  KEY.jumpMethod,KEY.jumpKey,KEY.jumpHeld=method,key,true
  KEY.jumpToken=(KEY.jumpToken or 0)+1
  local token=KEY.jumpToken
  task.delay(holdTime or 0.08,function()if KEY.jumpToken==token then KEY.releaseJump() end end)
 else humanoid.Jump=true end
end local renderMoveConnection,simulationMoveConnection KEY.ownedMove=nil KEY.sprintHeld,KEY.sprintMethod,KEY.lastSprintRefresh=false,nil,0 KEY.autoSprint=function(on)
 local now=os.clock()
 if on then
  if UIS:GetFocusedTextBox() then KEY.autoSprint(false);return end
  -- Re-arm Shift if the game lost its held state during kickoff or respawn.
  if KEY.sprintHeld and now-(KEY.lastSprintCheck or 0)>=0.6 then
   KEY.lastSprintCheck=now
   local sprintClient=sprint or getSprint()
   if sprintClient and type(sprintClient.IsKeyHeld)=="function" then
    local checked,held=pcall(sprintClient.IsKeyHeld)
    if checked and held==false then
     if KEY.sprintMethod=="executor" then pcall(keyrelease,0x10)
     elseif KEY.sprintMethod=="virtual" and vimOk and vim then
      pcall(function() vim:SendKeyEvent(false,BINDS.sprint,false,game) end)
     end
     KEY.sprintHeld,KEY.sprintMethod,KEY.lastSprintRefresh=false,nil,0
    end
   end
  end
  if KEY.sprintHeld and now-KEY.lastSprintRefresh<1 then return end
  local ok=false
  if (not KEY.sprintHeld or KEY.sprintMethod=="executor") and type(keypress)=="function" and type(keyrelease)=="function" then
   ok=pcall(keypress,0x10)
   if ok then KEY.sprintMethod="executor" end
  end
  if not ok and (not KEY.sprintHeld or KEY.sprintMethod=="virtual") and vimOk and vim then
   ok=pcall(function() vim:SendKeyEvent(true,BINDS.sprint,false,game) end)
   if ok then KEY.sprintMethod="virtual" end
  end
  if ok then KEY.sprintHeld=true KEY.lastSprintRefresh=now end
 elseif KEY.sprintHeld then
  if KEY.sprintMethod=="executor" then pcall(keyrelease,0x10)
  elseif KEY.sprintMethod=="virtual" and vimOk and vim then
   pcall(function() vim:SendKeyEvent(false,BINDS.sprint,false,game) end)
  end
  KEY.sprintHeld,KEY.sprintMethod,KEY.lastSprintRefresh=false,nil,0
 end
end
local function stopMoving()KEY.straightRunState=nil KEY.autoSprint(false)if moveChar and KEY.ownedMove and moduleUsable(controllers,"GetMoveCommand")and type(controllers.GetMoveCommand)=="function"then local ok,current=pcall(controllers.GetMoveCommand,moveChar)if ok and typeof(current)=="Vector3"and(current-KEY.ownedMove).Magnitude<0.05 then pcall(controllers.SetMoveCommand,moveChar,Vector3.zero)end end moveChar,KEY.ownedMove=nil,nil end
KEY.ownDodgeActive=function(character)
 if character then
  local ok,value=pcall(function()return character:GetAttribute("Dribbling")end)
  if ok and value==true then return true end
 end
 if dodge and type(dodge.IsDribbling)=="function" then
  local ok,value=pcall(dodge.IsDribbling)
  if ok and value==true then return true end
 end
 return false
end
local function setMove(character,direction)if cfg.dryRun then return true end if KEY.straightRunAdjust then direction=KEY.straightRunAdjust(character,direction) end if not moduleUsable(controllers,"SetMoveCommand")then controllers=getModule("Modules.Characters.CharacterControllers","SetMoveCommand")end if not controllers then return false end local ok=pcall(controllers.SetMoveCommand,character,direction)if ok then moveChar,KEY.ownedMove=character,direction;KEY.autoSprint(true)end return ok end
-- Briefly align movement toward the confirmed slider for the dodge input.
IS_Slide.beginSlideAim=function(character,root,attack)
 if not character or not root or not attack or attack.kind~="slide" or not attack.slideThreat then return nil end
 if UIS:GetFocusedTextBox() or UIS:IsKeyDown(Enum.KeyCode.W) or UIS:IsKeyDown(Enum.KeyCode.A)
  or UIS:IsKeyDown(Enum.KeyCode.S) or UIS:IsKeyDown(Enum.KeyCode.D) or KEY.inKeeperMode() then return nil end
 local enemy=attack.slideThreat.root
 if not enemy or not enemy.Parent then return nil end
 local toward=flat(enemy.Position-root.Position)
 if toward.Magnitude<0.5 then return nil end
 local token={character=character,direction=toward.Unit,previousChar=moveChar,previousMove=KEY.ownedMove}
 if not setMove(character,token.direction) then return nil end
 return token
end
IS_Slide.confirmSlideAim=function(token)
 token.untilTime=os.clock()+0.16
 IS_Slide.slideAim=token
end
IS_Slide.cancelSlideAim=function(token)
 if IS_Slide.slideAim==token then IS_Slide.slideAim=nil end
 if token.previousChar==token.character and token.previousMove then setMove(token.character,token.previousMove)
 else stopMoving() end
end
local function teamName(character)if not moduleUsable(teams,"GetCharacterTeamName")then local fresh=getModule(MODULE_PATHS.teams.path)if fresh and type(fresh.GetCharacterTeamName)=="function"then teams=fresh end end if teams and type(teams.GetCharacterTeamName)=="function"then local ok,name=pcall(teams.GetCharacterTeamName,character)if ok and type(name)=="string"then local low=name:lower():gsub("%s+","")if low=="team1"then return"Team1"end if low=="team2"then return"Team2"end end end if teams and type(teams.GetActorTeamName)=="function"then local ok,name=pcall(teams.GetActorTeamName,player)if ok and type(name)=="string"then local low=name:lower():gsub("%s+","")if low=="team1"then return"Team1"end if low=="team2"then return"Team2"end end end return nil end local function goalPart(side)local map=workspace:FindFirstChild("Map")local data=map and map:FindFirstChild("Data")local holder=data and data:FindFirstChild(side)return holder and holder:FindFirstChild("Goal")end local function goalCenterOf(goal)if not goal then return nil end if goal:IsA("BasePart")then return goal.Position end if goal:IsA("Model")then return goal:GetPivot().Position end return nil end local function opposingGoal(character,lowAim)local mine=teamName(character)if not mine then return nil end local targetSide=mine=="Team1"and"Team2"or"Team1"if UI.invertGoal then targetSide=targetSide=="Team1"and"Team2"or"Team1"end local goal=goalPart(targetSide)if not goal then return nil end if goal:IsA("BasePart")then return lowAim and(goal.CFrame*CFrame.new(0,-goal.Size.Y*0.22,0)).Position or goal.Position,goal.CFrame,goal.Size end if goal:IsA("Model")then local cf,size=goal:GetBoundingBox()return lowAim and(cf*CFrame.new(0,-size.Y*0.22,0)).Position or cf.Position,cf,size end return nil end local function ownGoalPoint(character)local mine=teamName(character)if not mine then return nil end local ownSide=mine if UI.invertGoal then ownSide=ownSide=="Team1"and"Team2"or"Team1"end return goalCenterOf(goalPart(ownSide))end local isGoalkeeper 
KEY.rememberedOpponentKeeper=function(character,opponent,now)
 local remembered=KEY.lastOppKeeper
 return opponent and remembered~=nil and remembered.character==character
  and remembered.team==teamName(player.Character)
  and now-(remembered.seen or 0)>=0 and now-(remembered.seen or 0)<=10
end
local function buildSnapshot(character,root)
 local snap={players={},opponents={},teammates={},byPlayer={}}
 local myPos=root.Position
 local function add(actor,c,opponent,teammate)
  local r=c and c:FindFirstChild("HumanoidRootPart")
  local h=c and c:FindFirstChildOfClass("Humanoid")
  if not r or not h or h.Health<=0 then return end
  local keeper=isGoalkeeper(actor) or (IS_Slide.isKeeper and IS_Slide.isKeeper(actor)) or KEY.rememberedOpponentKeeper(c,opponent,os.clock())
  local item={player=actor,character=c,root=r,pos=r.Position,flat=flat(r.Position),
   vel=r.AssemblyLinearVelocity,flatVel=flat(r.AssemblyLinearVelocity),
   dist=flat(r.Position-myPos).Magnitude,opponent=opponent,teammate=teammate,
   keeper=keeper,diving=false,diveSide=0,diveAge=99}
  table.insert(snap.players,item)
  if opponent then table.insert(snap.opponents,item) elseif teammate then table.insert(snap.teammates,item) end
  snap.byPlayer[actor]=item
 end
 for _,other in ipairs(Players:GetPlayers()) do
  if other~=player then add(other,other.Character,isOpponent(other),sameTeam(other)) end
 end
 if KEY.matchNPCs and KEY.npcTeam then
  local mine=teamName(character)
  for _,model in ipairs(KEY.matchNPCs()) do
   local theirs=KEY.npcTeam(model)
   if mine and theirs then add(model,model,theirs~=mine,theirs==mine) end
  end
 end
 return snap
end
local keeperDives={}local function updateKeeperMemory(snap,goalFrame)local now=os.clock()for _,item in ipairs(snap.players)do if item.keeper then local diving=math.abs(item.root.CFrame.UpVector.Y)<0.45 for _,obj in ipairs({item.player,item.character})do if obj:GetAttribute("Diving")==true or obj:GetAttribute("IsDiving")==true or obj:GetAttribute("Ragdolled")==true then diving=true end end if not diving then local hum=item.character:FindFirstChildOfClass("Humanoid")local animator=hum and hum:FindFirstChildOfClass("Animator")if animator then local ok,tracks=pcall(animator.GetPlayingAnimationTracks,animator)if ok then for _,track in ipairs(tracks)do local name=((track.Animation and track.Animation.Name)or track.Name or""):lower()if name:find("dive",1,true)then diving=true;break end end end end end if not diving and KEY.fakeKeeperDiving then
 local ok,active=pcall(KEY.fakeKeeperDiving,item.player)
 if ok and active then diving=true end
end item.diving=diving local rec=keeperDives[item.player]if diving then if not rec then local side=0 if goalFrame then local kp=goalFrame:PointToObjectSpace(item.root.Position)side=kp.X>=0 and 1 or-1 local vel=item.flatVel local lateral=flat(goalFrame.RightVector)if lateral.Magnitude>0.01 and math.abs(vel:Dot(lateral.Unit))>3 then side=vel:Dot(lateral.Unit)>0 and 1 or-1 end end rec={start=now,side=side}keeperDives[item.player]=rec end rec.age=now-rec.start rec.lastSeen=now item.diveSide=rec.side item.diveAge=rec.age else if rec and now-(rec.lastSeen or rec.start)>0.45 then keeperDives[item.player]=nil;rec=nil end item.diveSide=rec and rec.side or 0 item.recentDive=rec~=nil and now-(rec.lastSeen or rec.start)<0.4 item.diveAge=rec and (item.recentDive and math.min(now-rec.start,0.84) or now-rec.start) or 99 end end end end local function keeperReachAgainst(item,aimSide)local reach=TUNE.KeeperReach if item.diving and item.diveAge<1.4 then if item.diveSide~=0 and aimSide~=0 and item.diveSide~=aimSide then return TUNE.KeeperReach*0.45 end local commitment=math.clamp(item.diveAge/0.35,0,1)reach=TUNE.KeeperReach+(TUNE.KeeperDiveReach-TUNE.KeeperReach)*commitment end return reach end local function ownKeeperRoot(character)local ownPos=ownGoalPoint(character)local best,bestDist=nil,math.huge for _,other in ipairs(Players:GetPlayers())do if other~=player and other.Character and isGoalkeeper(other)and sameTeam(other)then local r=other.Character:FindFirstChild("HumanoidRootPart")if r then local d=ownPos and flat(r.Position-ownPos).Magnitude or 0 if d<bestDist then best,bestDist=r,d end end end end
 if KEY.matchNPCs and KEY.npcTeam then
  local mine=teamName(character)
  for _,model in ipairs(KEY.matchNPCs()) do
   if mine and KEY.npcTeam(model)==mine and isGoalkeeper(model) then
    local r=model:FindFirstChild("HumanoidRootPart")
    local h=model:FindFirstChildOfClass("Humanoid")
    if r and h and h.Health>0 then
     local d=ownPos and flat(r.Position-ownPos).Magnitude or 0
     if d<bestDist then best,bestDist=r,d end
    end
   end
  end
 end
 return best end local function laneClearance(a,b,point)local ab=flat(b-a)local len2=ab:Dot(ab)if len2<1e-3 then return math.huge end local p=flat(point)local t=math.clamp((p-a):Dot(ab)/len2,0,1)return(p-(a+ab*t)).Magnitude end local function ownKeeperLaneSafe(character,root,point,gk)if gk==nil then gk=ownKeeperRoot(character)end if not gk then return true end if point then return laneClearance(root.Position,point,gk.Position)>TUNE.OwnKeeperLaneRadius end return flat(gk.Position-root.Position).Magnitude>TUNE.OwnKeeperLaneRadius-2 end local function ownKeeperLaneClearance(root,point,gk)if not gk then return math.huge end return laneClearance(root.Position,point,gk.Position)end local renderer,shootClient local SHOT={} SHOT.lastTackle,SHOT.nextShot,SHOT.shotToken=0,0,0 SHOT.chargingShot,SHOT.shotInput,SHOT.shotCameraFov=false,nil,nil SHOT.shotStarted,SHOT.shotSnapUntil=0,0 SHOT.shotSpinTime=0.35 SHOT.shotAimTarget=nil SHOT.flickBackDirection=nil SHOT.shotRunDirection=nil SHOT.shotFinalizing=false SHOT.shotIsLob=false SHOT.shotIsCurve=false KEY.curveHeld,KEY.curveMethod,KEY.curveKey=false,nil,BINDS.curve SHOT.curveDirection,SHOT.curveSweepUntil=1,0 SHOT.curveLogging,SHOT.curveSawL,SHOT.curveSawO,SHOT.curveMoves=false,false,false,0 KEY.curveSnapRestore=nil KEY.curveInputBegan=UIS.InputBegan:Connect(function(input)if not SHOT.curveLogging then return end if input.KeyCode==BINDS.curve then SHOT.curveSawL=true end if input.KeyCode==BINDS.kick then SHOT.curveSawO=true end end)KEY.curveInputChanged=UIS.InputChanged:Connect(function(input)if SHOT.curveLogging and input.UserInputType==Enum.UserInputType.MouseMovement then SHOT.curveMoves+=1 end end)SHOT.shotPhase="idle"SHOT.shotProtocolUntil=0 SHOT.lastPickupJump=-100 SHOT.pickupRunUntil,SHOT.pickupRunDirection=0,nil KEY.shotHeld,KEY.shotMethod,KEY.shotInputRef,KEY.shotKeyEnum=false,nil,nil,BINDS.kick KEY.lobPowerRestore=nil SHOT.ignoreAutoOUntil=0 KEY.flickHeld,KEY.flickMethod,KEY.flickInputRef,KEY.flickKeyEnum=false,nil,nil,BINDS.flick KEY.tackleHeld,KEY.tackleMethod,KEY.tackleInputRef,KEY.tackleKeyEnum=false,nil,nil,BINDS.tackle KEY.curveInputRef=nil local function getShootClient()if moduleUsable(shootClient,"HandleInputBegan")then return shootClient end for _,path in ipairs({"Client.Gameplay.Actions.Shoot","Client.Gameplay.Actions.Kick","Modules.Actions.Kick"})do local m=getModule(path)if moduleUsable(m,"HandleInputBegan")then shootClient=m;return m end end return nil end local function pressShootHold(handler)
 -- O is configured as a shoot key; hold it down until the planned release.
 local method=keyDownRaw(BINDS.kick)
 if method then return method,BINDS.kick end
 local input=tryControlsAction(handler,INPUT_ACTIONS.shot,true)
 if input then return "controls",input end
 return nil,nil
end
local function pressHold(actions,fallbackEnum,handler)local input=tryControlsAction(handler,actions,true)if input then return"controls",input,fallbackEnum end local key=resolveBoundKey(actions,fallbackEnum)local method=keyDownRaw(key)if method then return method,key,key end return nil,nil,key end local function releaseHold(method,ref,handler,actions)if method=="controls"then tryControlsAction(handler,actions or{},false,ref)elseif method=="executor"or method=="virtual"then keyUpMethod(method,ref)end end local function releaseMouse()if not KEY.shotHeld then return end releaseHold(KEY.shotMethod,KEY.shotInputRef or KEY.shotKeyEnum,SHOT.shotIsLob and (KEY.lobHeldClient or shootClient) or shootClient,SHOT.shotIsLob and INPUT_ACTIONS.lob or INPUT_ACTIONS.shot)KEY.lobHeldClient=nil KEY.shotHeld,KEY.shotMethod,KEY.shotInputRef=false,nil,nil end local function releaseFlick()if not KEY.flickHeld then return end if KEY.flickMethod=="flick-q-executor" then pcall(keyrelease,0x51) else releaseHold(KEY.flickMethod,KEY.flickInputRef or KEY.flickKeyEnum,nil,INPUT_ACTIONS.flick) end KEY.flickHeld,KEY.flickMethod,KEY.flickInputRef=false,nil,nil end local function releaseCurve()if not KEY.curveHeld then return end releaseHold(KEY.curveMethod,KEY.curveInputRef or KEY.curveKey,nil,INPUT_ACTIONS.curve)KEY.curveHeld,KEY.curveMethod,KEY.curveInputRef,SHOT.curveSweepUntil=false,nil,nil,0 end local function releaseTackle()
 if not KEY.tackleHeld then return end
 if KEY.tackleMethod=="executor" then pcall(keyrelease,0x45)
 elseif KEY.tackleMethod=="virtual" and vimOk and vim then
  pcall(function() vim:SendKeyEvent(false,BINDS.tackle,false,game) end)
 end
 KEY.tackleHeld,KEY.tackleMethod,KEY.tackleInputRef=false,nil,nil
end local function finishShotVisual()local abandonedTarget=env.FrostShotTarget env.FrostSweepAim=nil SHOT.oppositeAimTarget=nil SHOT.previewCenter=nil SHOT.shotCameraOffset=nil if SHOT.curveLogging then SHOT.curveLogging=false UI.curveStatus.Text="Curve seen: L "..tostring(SHOT.curveSawL).." | O "..tostring(SHOT.curveSawO).." | mouse "..tostring(SHOT.curveMoves)end if KEY.curveSnapRestore then if env.GoalSnipe==KEY.curveSnapRestore.instance then KEY.curveSnapRestore.instance.snapOn=KEY.curveSnapRestore.value end KEY.curveSnapRestore=nil end if KEY.lobPowerRestore then if env.GoalSnipe==KEY.lobPowerRestore.instance then KEY.lobPowerRestore.instance.powerOn=KEY.lobPowerRestore.value end KEY.lobPowerRestore=nil end releaseFlick()releaseMouse()releaseCurve()SHOT.chargingShot=false if os.clock()>=SHOT.shotProtocolUntil then task.delay(0.3,function()if env.FrostShotTarget==abandonedTarget and not SHOT.chargingShot then env.FrostShotTarget=nil end end)end SHOT.shotPhase="idle"SHOT.missedKeeperShot=false SHOT.keeperDiveLob=nil SHOT.shotIsLob=false SHOT.shotIsCurve=false SHOT.outsideKeeperCurve=false SHOT.shotRunDirection=nil SHOT.flickBackDirection=nil local cam=workspace.CurrentCamera if cam and SHOT.shotCameraFov then cam.FieldOfView=SHOT.shotCameraFov end SHOT.shotCameraFov=nil end 
KEY.actorCharacter=function(actor)
 if not actor or typeof(actor)~="Instance" then return nil end
 if actor:IsA("Player") then return actor.Character end
 if actor:IsA("Model") then return actor end
 return nil
end
KEY.resolveBallActor=function(owner)
 if type(owner)~="number" or owner==0 then return nil end
 local ok,human=pcall(Players.GetPlayerByUserId,Players,owner)
 if ok and human then return human end
 local actors=getModule("Modules.Characters.Actors")
 if not actors or type(actors.GetByUserId)~="function" or type(actors.GetCharacter)~="function" then return nil end
 local got,actor=pcall(actors.GetByUserId,owner)
 if not got or not actor then return nil end
 local gotCharacter,character=pcall(actors.GetCharacter,actor)
 if not gotCharacter or typeof(character)~="Instance" or not character:IsA("Model") then return nil end
 return Players:GetPlayerFromCharacter(character) or character
end
local function ballInfo()
 if not moduleUsable(renderer,"GetOwnedUserId") then renderer=getModule("Client.Gameplay.Ball.Renderer","GetOwnedUserId") end
 if not renderer or type(renderer.GetOwnedUserId)~="function" then return nil,nil,false,nil end
 local ok,owner=pcall(renderer.GetOwnedUserId)
 if not ok then return nil,nil,false,nil end
 local matchId=nil
 if type(renderer.GetMatchBallId)=="function" then
  local got,id=pcall(renderer.GetMatchBallId)
  if got and id~=nil and id~=0 then matchId=id end
 end
 if matchId and type(renderer.GetMainMatchOwnerUserId)=="function" then
  local got,mainOwner=pcall(renderer.GetMainMatchOwnerUserId)
  if got and (mainOwner==nil or type(mainOwner)=="number") then owner=mainOwner end
 end
 local position,velocity=nil,nil
 local holder=KEY.resolveBallActor(owner)
 local holderCharacter=KEY.actorCharacter(holder)
 local holderRoot=holderCharacter and holderCharacter:FindFirstChild("HumanoidRootPart")
 if holderRoot then position=holderRoot.Position;velocity=holderRoot.AssemblyLinearVelocity end
 local state=nil
 if matchId and type(renderer.GetAuthoritativeMovementStateById)=="function" then
  local success,value=pcall(renderer.GetAuthoritativeMovementStateById,matchId)
  if success and type(value)=="table" then state=value end
 end
 if not state and type(renderer.GetAuthoritativeMovementState)=="function" then
  local success,value=pcall(renderer.GetAuthoritativeMovementState)
  if success and type(value)=="table" then state=value end
 end
 if state then
  if not position and typeof(state.Position)=="Vector3" then position=state.Position end
  if typeof(state.Velocity)=="Vector3" then velocity=state.Velocity
  elseif typeof(state.LinearVelocity)=="Vector3" then velocity=state.LinearVelocity end
 end
 if not position and matchId and type(renderer.GetMainMatchPosition)=="function" then
  local got,value=pcall(renderer.GetMainMatchPosition)
  if got and typeof(value)=="Vector3" then position=value end
 end
 if not position then
  for _,name in ipairs({"GetMainMatchPosition","GetPosition"}) do
   if type(renderer[name])=="function" then
    local got,value=pcall(renderer[name])
    if got and typeof(value)=="Vector3" then position=value;break end
   end
  end
 end
 if not velocity and (owner==nil or owner==0) and type(renderer.GetTargetVelocity)=="function" then
  local got,value=pcall(renderer.GetTargetVelocity)
  if got and typeof(value)=="Vector3" then velocity=value end
 end
 return owner,position,position~=nil,velocity
end
-- Use a real ball position only while possession belongs to this player;
-- never treat the holder's root position as a separate ball observation.
IS_Slide.refreshHeldBall=function(root)
 local now=os.clock()
 if now<(IS_Slide.nextHeldBallSample or 0) then return end
 IS_Slide.nextHeldBallSample=now+0.04
 IS_Slide.heldBall=nil;IS_Slide.heldBallAt=nil
 IS_Slide.heldBallVelocity=nil;IS_Slide.heldBallVelocityAt=nil
 local ok,owner=pcall(ballInfo)
 if not ok or owner~=player.UserId or not renderer then
  IS_Slide.heldBallSample=nil;IS_Slide.heldBallStatus="not carrying or owner unknown";return
 end
 IS_Slide.heldBallStatus="position unavailable or outside validation"
 for _,name in ipairs({"GetMainMatchPosition","GetPosition"}) do
  local getter=renderer[name]
  if type(getter)=="function" then
   local got,value=pcall(getter)
   if got and typeof(value)=="Vector3" then
    local delta=value-root.Position
    if flat(delta).Magnitude<=8 and math.abs(delta.Y)<=7 then
     local previous=IS_Slide.heldBallSample
     if previous and previous.character==player.Character then
      local dt=now-previous.at
      if dt>=0.025 and dt<=0.20 then
       local velocity=flat((value-previous.position)/dt)
       if velocity.Magnitude<=70 then IS_Slide.heldBallVelocity=velocity;IS_Slide.heldBallVelocityAt=now end
      end
     end
     IS_Slide.heldBallSample={position=value,at=now,character=player.Character}
     IS_Slide.heldBall=value;IS_Slide.heldBallAt=now
     IS_Slide.heldBallStatus=string.format("available; offset %.1f studs",flat(delta).Magnitude);return
    end
   end
  end
 end
 IS_Slide.heldBallSample=nil
end
local matchSettings isGoalkeeper=function(actor)
 if not actor then return false end
 local character=actor:IsA("Player") and actor.Character or (actor:IsA("Model") and actor or nil)
 if not character then return false end if not moduleUsable(matchSettings,"IsGoalkeeperCharacter")then matchSettings=getModule("Modules.Gameplay.MatchSettings","IsGoalkeeperCharacter")or getModule("Modules.Gameplay.MatchSettings")end if not moduleUsable(matchSettings,"IsGoalkeeperCharacter")then return false end local ok,result=pcall(matchSettings.IsGoalkeeperCharacter,character)return ok and result==true end IS_Slide.isKeeper=function(target) if not target then return false end local ok,result=pcall(isGoalkeeper,target) if ok and result then return true end if target:GetAttribute("ActiveGoalkeeper")==true then return true end local c=target:IsA("Player") and target.Character or (target:IsA("Model") and target or nil) return c and c:GetAttribute("ActiveGoalkeeper")==true or false end

-- Include match NPCs: Players:GetPlayers() does not contain AI-controlled characters.
-- Scans are cached so the match loop does not traverse the map every frame.
KEY.matchNPCs=function()
 local now=os.clock()
 if KEY.npcScanAt and now-KEY.npcScanAt<0.5 then return KEY.npcCharacters or {} end
 KEY.npcScanAt=now
 local found={}
 local rootFolder=nil
 local actors=getModule("Modules.Characters.Actors")
 if actors and type(actors.GetNpcsFolder)=="function" then
  local ok,folder=pcall(actors.GetNpcsFolder)
  if ok and typeof(folder)=="Instance" then rootFolder=folder end
 end
 for _,obj in ipairs((rootFolder or workspace):GetDescendants()) do
  if obj:IsA("Humanoid") and obj.Health>0 then
   local model=obj.Parent
   if model and model:IsA("Model") and model:FindFirstChild("HumanoidRootPart")
    and not Players:GetPlayerFromCharacter(model) then table.insert(found,model) end
  end
 end
 KEY.npcCharacters=found
 return found
end
KEY.npcTeam=function(character)
 if teams and type(teams.GetCharacterTeamName)=="function" then
  local ok,value=pcall(teams.GetCharacterTeamName,character)
  if ok and type(value)=="string" then
   local name=value:lower():gsub("%s+","")
   if name=="team1" then return "Team1" elseif name=="team2" then return "Team2" end
  end
 end
 for _,key in ipairs({"TeamName","Team","TeamId","MatchTeam"}) do
  local value=character:GetAttribute(key)
  if type(value)=="string" then
   local name=value:lower():gsub("%s+","")
   if name=="team1" then return "Team1" elseif name=="team2" then return "Team2" end
  end
 end
 return nil
end
-- Recognize opposing AI characters as well as human players.
IS_Slide.isNPCOpponent=function(model)
 if not model or not model.Parent or not player.Character then return false end
 local mine=teamName(player.Character)
 local theirs=KEY.npcTeam(model)
 return mine~=nil and theirs~=nil and mine~=theirs
end
-- Match unnamed NPC kick animations by IDs from the game's own animation
-- definitions; never classify pass, lob or dribble animations as attacks.
IS_Slide.refreshNPCKickIds=function()
 local now=os.clock()
 if now<(IS_Slide.nextNPCKickIdScan or 0) then return end
 IS_Slide.nextNPCKickIdScan=now+4
 local module=getModule("Client.Gameplay.Actions.KickAnimations")
 local sets=module and module.AnimationSets
 if type(sets)~="table" then return end
 local found,seen={},{}
 local function collect(value,path,depth)
  if depth>6 then return end
  local low=path:lower()
  local allowed=(low:find("kick",1,true) or low:find("punch",1,true))
   and not low:find("pass",1,true) and not low:find("lob",1,true)
   and not low:find("dribble",1,true)
  if typeof(value)=="Instance" then
   if value:IsA("Animation") then collect(value.AnimationId,path,depth+1) end
  elseif type(value)=="string" and allowed then
   local id=value:match("%d+")
   if id and #id>=6 then found[id]=true end
  elseif type(value)=="number" and allowed and value>=100000 then
   found[string.format("%.0f",value)]=true
  elseif type(value)=="table" and not seen[value] then
   seen[value]=true
   for key,child in pairs(value) do collect(child,path.."."..tostring(key),depth+1) end
  end
 end
 collect(sets,"",0)
 IS_Slide.npcKickIds=found
end
IS_Slide.npcKickAnimation=function(track,isKeeper)
 if not track then return false end
 local animation=track.Animation
 local label=string.lower((animation and animation.Name or "").." "..(track.Name or ""))
 if label:find("pass",1,true) or label:find("lob",1,true) or label:find("dribble",1,true) then return false end
 local id=animation and type(animation.AnimationId)=="string" and animation.AnimationId:match("%d+")
 local named=label:find("kick",1,true)~=nil or (isKeeper and label:find("punch",1,true)~=nil)
 return named or (id and IS_Slide.npcKickIds and IS_Slide.npcKickIds[id]==true) or false
end
IS_Slide.scanNPCAttacks=function(root,now)
 if os.clock()<(IS_Slide.nextNPCScan or 0) then return end
 IS_Slide.nextNPCScan=os.clock()+0.025
 IS_Slide.refreshNPCKickIds()
 local canSlide=moduleUsable(slide,"GetSlidingUntil")
 local constants=canSlide and slide.Constants
 local total=type(constants)=="table" and tonumber(constants.TotalMotionSeconds)
 for _,model in ipairs(KEY.matchNPCs()) do
  -- A disappearing bot or malformed track must not hide other threats.
  local scanned,err=pcall(function()
   if not IS_Slide.isNPCOpponent(model) then return end
   local r=model:FindFirstChild("HumanoidRootPart")
   local hum=model:FindFirstChildOfClass("Humanoid")
   if not r or not hum or hum.Health<=0 then return end
   local distance=flat(r.Position-root.Position).Magnitude
   if distance>44 then return end
   local started=nil
   if canSlide and total and total>0 then
    local ok,untilTime=pcall(slide.GetSlidingUntil,model)
    started=ok and type(untilTime)=="number" and untilTime-total or nil
   end
   if started and now-started>=-0.06 and now-started<=total+0.06 then
    local entry=attacks[model]
    if not entry or entry.kind~="slide" or type(entry.started)~="number" or math.abs(entry.started-started)>0.15 then
     entry={kind="slide",started=started};attacks[model]=entry
    end
    entry.seen=now
    return
   end
   local animator=hum:FindFirstChildOfClass("Animator")
   -- Match the human slide-animation scan range when the NPC slide timer is
   -- not replicated; kick recognition below remains limited to close range.
   if not animator or distance>24 then return end
   local got,tracks=pcall(animator.GetPlayingAnimationTracks,animator)
   if not got or type(tracks)~="table" then return end
   -- The game may not expose its slide timer for bots. A named slide track
   -- offers the same fallback already used for human opponents.
   for _,track in ipairs(tracks) do
    if IS_Slide.isSlideAnimation(track) then
     local position=math.max(0,tonumber(track.TimePosition) or 0)
     local speed=math.max(0.1,math.abs(tonumber(track.Speed) or 1))
     local entry=attacks[model]
     local restart=entry and entry.kind=="slide" and entry.track==track
      and entry.trackPosition and position+0.05<entry.trackPosition
     if not entry or entry.kind~="slide" or restart or (entry.track~=nil and entry.track~=track)
      or (entry.source~="npc-slide-animation" and now-(entry.seen or 0)>0.15) then
      entry={kind="slide",started=now-position/speed,track=track,source="npc-slide-animation"};attacks[model]=entry
     end
     entry.seen=now;entry.track=track;entry.trackPosition=position
     return
    end
   end
   if distance>9 then return end
   local keeper=IS_Slide.isKeeper and IS_Slide.isKeeper(model)==true
   for _,track in ipairs(tracks) do
    if IS_Slide.npcKickAnimation(track,keeper) then
     local position=math.max(0,tonumber(track.TimePosition) or 0)
     local speed=math.max(0.1,math.abs(tonumber(track.Speed) or 1))
     local entry=attacks[model]
     local restart=entry and entry.source=="npc-animation" and entry.track==track
      and entry.trackPosition and position+0.05<entry.trackPosition
     if not entry or entry.kind~="kick" or (entry.source=="npc-animation" and (entry.track~=track or restart or now-entry.seen>0.20))
      or (entry.source~="npc-animation" and now-(entry.seen or 0)>0.12) then
      entry={kind="kick",started=now-position/speed,chargeStarted=now-position/speed,
       track=track,trackPosition=position,source="npc-animation",goalkeeperPunch=keeper}
      attacks[model]=entry
     end
     if entry.kind=="kick" and entry.source=="npc-animation" then entry.seen=now;entry.trackPosition=position end
     break
    end
   end
  end)
  if not scanned and IS_Slide.traceError then IS_Slide.traceError("NPC attack actor",err) end
 end
end
-- Check the mouth of the goal rather than treating every keeper in the match
-- (or every opponent in the box) as if they were still covering the net.
KEY.enemyGoalOccupied=function(character,goal,ignorePlayer)
 if not goal then return true end
 local mine=teamName(character)
 local own=ownGoalPoint(character)
 local _,_,size=opposingGoal(character)
 local axis=own and flat(goal-own) or nil
 if not axis or axis.Magnitude<1 then return true end
 axis=axis.Unit
 local lateral=Vector3.new(-axis.Z,0,axis.X)
 local settings=getModule("Modules.Gameplay.GoalkeeperPositioning")
 local constants=settings and settings.Constants or {}
 local keeperWidth=tonumber(constants.GoalHalfWidth) or 21
 local boxDepth=tonumber(constants.GoalkeeperAreaDepth) or 28
 -- Use the larger marked box, based on the same game dimensions as the
 -- earlier front-of-goal logic. Keep a radius fallback for goal-model pivots.
 local halfWidth=math.max(keeperWidth*1.8,size and size.X*0.5+3 or 0)
 local coverDepth=math.clamp(boxDepth*2.2,40,62)
 local nearRadius=math.max(26,keeperWidth+7)
 local function inMouth(root)
  if not root then return false end
  local offset=flat(root.Position-goal)
  local depth=-offset:Dot(axis)
  return offset.Magnitude<=nearRadius
   or (depth>=-12 and depth<=coverDepth and math.abs(offset:Dot(lateral))<=halfWidth)
 end
 for _,model in ipairs(KEY.matchNPCs()) do
  local r=model:FindFirstChild("HumanoidRootPart")
  local hum=model:FindFirstChildOfClass("Humanoid")
  local team=KEY.npcTeam(model)
  if model:IsDescendantOf(workspace) and r and hum and hum.Health>0
   and (not mine or not team or team~=mine) and inMouth(r) then return true end
 end
 for _,other in ipairs(Players:GetPlayers()) do
  if other~=player and other~=ignorePlayer and other.Character and not sameTeam(other) then
   local r=other.Character:FindFirstChild("HumanoidRootPart")
   local hum=other.Character:FindFirstChildOfClass("Humanoid")
   if r and hum and hum.Health>0 and inMouth(r) then return true end
  end
 end
 return false
end
KEY.coveredGoalShotRange=function(character)
 local own=ownGoalPoint(character)
 local goal=opposingGoal(character)
 if own and goal then return math.min(TUNE.DirectRange,flat(goal-own).Magnitude*0.25) end
 return math.min(TUNE.DirectRange,40)
end
-- Record each character's initial position once; merely entering the box later is not a keeper spawn.

KEY.keeperSpawnZone=function(character,position)
 local own=ownGoalPoint(character)
 local other=opposingGoal(character)
 if not own or not other or typeof(position)~="Vector3" then return nil end
 local axis=flat(other-own)
 if axis.Magnitude<1 then return nil end
 local forward=axis.Unit
 local side=Vector3.new(-forward.Z,0,forward.X)
 local offset=flat(position-own)
 local depth=offset:Dot(forward)
 local positionSettings=getModule("Modules.Gameplay.GoalkeeperPositioning")
 local constants=positionSettings and positionSettings.Constants or {}
 local width=tonumber(constants.GoalHalfWidth) or 21
 return depth>=-8 and depth<=12 and math.abs(offset:Dot(side))<=width and math.abs(position.Y-own.Y)<=25
end
KEY.activeGoalkeeperRole=function()
 local active=IS_Slide.isKeeper(player)==true
 local role=getModule("Client.Gameplay.Player.GoalkeeperRole","IsGoalkeeper")
 if not active and role then
  local ok,value=pcall(role.IsGoalkeeper)
  active=ok and value==true
 end
 return active
end
KEY.captureSpawn=function(character,alreadyPresent)
 KEY.spawnCharacter=character
 KEY.spawnPosition=nil
 KEY.spawnGoalkeeper=nil
 KEY.spawnTeam=nil
 KEY.keeperCharacter=nil
 KEY.keeperTeam=nil
 KEY.spawnPending=true
 KEY.keeperResetHoldUntil=0
 KEY.roleFrozen=false
 KEY.roleMovedDuringReset=false
 local function sample()
  local root=character:FindFirstChild("HumanoidRootPart") or character:WaitForChild("HumanoidRootPart",10)
  if not alreadyPresent then task.wait(0.6) end
  if not alive or player.Character~=character or KEY.spawnCharacter~=character then return end
  KEY.spawnPosition=root and root.Position or nil
  KEY.spawnCapturedAt=os.clock()
  KEY.roleDecisionSource=alreadyPresent and "attached" or "character"
  KEY.roleEvidence=KEY.activeGoalkeeperRole()
  KEY.roleProbeUntil=not alreadyPresent and os.clock()+1 or os.clock()
  KEY.spawnPending=false
 end
 if alreadyPresent then sample() else task.spawn(sample) end
end
KEY.spawnConnection=player.CharacterAdded:Connect(function(character)
 if SHOT.chargingShot then SHOT.shotToken+=1;finishShotVisual() end
 KEY.autoSprint(false) enabled=false KEY.nextStaminaRetry=0
 KEY.captureSpawn(character,false)
end)
if player.Character then KEY.captureSpawn(player.Character,true) end
KEY.inKeeperMode=function()
 local character=player.Character
 if not character then
  if KEY.externalGK and KEY.externalGK.setEligible then KEY.externalGK.setEligible(false) end
  return false
 end
 if KEY.spawnCharacter~=character then KEY.captureSpawn(character,true) end
 local root=character:FindFirstChild("HumanoidRootPart")
 local currentTeam=teamName(character)
 if KEY.spawnTeam and currentTeam and KEY.spawnTeam~=currentTeam then
  KEY.spawnPosition=root and root.Position or nil
  KEY.spawnGoalkeeper=nil
  KEY.spawnTeam=nil
  KEY.roleDecisionSource="team change"
  KEY.roleEvidence=KEY.activeGoalkeeperRole()
  KEY.roleProbeUntil=os.clock()+0.5
 end
 local kickoff=getModule("Client.Gameplay.KickoffFreeze")
 local frozen=nil
 if kickoff and type(kickoff.IsFrozen)=="function" then
  local ok,value=pcall(kickoff.IsFrozen)
  if ok and type(value)=="boolean" then frozen=value end
 end
 if frozen==true and root then
  if not KEY.roleFrozen then
   KEY.roleFrozen=true
   KEY.roleFreezeOrigin=root.Position
   KEY.roleMovedDuringReset=false
  elseif KEY.roleFreezeOrigin and flat(root.Position-KEY.roleFreezeOrigin).Magnitude>8 then
   KEY.roleMovedDuringReset=true
  end
 elseif frozen==false and KEY.roleFrozen then
  KEY.roleFrozen=false
  if root and KEY.roleMovedDuringReset then
   KEY.spawnPosition=root.Position
   KEY.spawnCapturedAt=os.clock()
   KEY.spawnGoalkeeper=nil
   KEY.spawnTeam=nil
   KEY.roleDecisionSource="kickoff"
   KEY.roleEvidence=KEY.activeGoalkeeperRole()
   KEY.roleProbeUntil=os.clock()+1
  end
  KEY.roleMovedDuringReset=false
 end
 if KEY.spawnGoalkeeper==nil and KEY.spawnPosition and currentTeam then
  local atKeeperSpawn=KEY.keeperSpawnZone(character,KEY.spawnPosition)
  if atKeeperSpawn~=nil then
   local roleNow=KEY.activeGoalkeeperRole()
   local stillAtSpawn=root and flat(root.Position-KEY.spawnPosition).Magnitude<8
   if atKeeperSpawn and (KEY.roleEvidence or (stillAtSpawn and roleNow)) then
    KEY.spawnGoalkeeper=true
    KEY.roleReason=KEY.roleDecisionSource or "spawn"
   elseif atKeeperSpawn and os.clock()<(KEY.roleProbeUntil or 0) then
    KEY.keeperResetHoldUntil=KEY.roleProbeUntil
   else
    KEY.spawnGoalkeeper=false
    KEY.roleReason="field spawn"
   end
   if KEY.spawnGoalkeeper~=nil then KEY.spawnTeam=currentTeam end
  end
 end
 local locked=(KEY.spawnGoalkeeper==true and KEY.spawnCharacter==character) or KEY.activeGoalkeeperRole()==true
 if UI.roleOverride=="GK" then locked=true elseif UI.roleOverride=="FIELD" then locked=false end
 if locked then
  KEY.keeperCharacter=character
  KEY.keeperTeam=currentTeam
 else
  KEY.keeperCharacter=nil
  KEY.keeperTeam=nil
 end
 if KEY.externalGK and type(KEY.externalGK.setEligible)=="function" then
  pcall(KEY.externalGK.setEligible,locked and UI.autoGK)
 end
 return locked
end
-- Recognize replicated goalkeeper punch animations in addition to kick events.
IS_Slide.punchTracks=setmetatable({},{__mode="k"})
IS_Slide.punchIds={}
IS_Slide.refreshPunchIds=function()
 local now=os.clock()
 if now<(IS_Slide.nextPunchIdScan or 0) then return end
 IS_Slide.nextPunchIdScan=now+3
 local animations=getModule("Client.Gameplay.Actions.KickAnimations")
 local punch=animations and animations.AnimationSets and animations.AnimationSets.GoalkeeperPunch
 if type(punch)~="table" then return end
 local seen={}
 local function collect(value,depth)
  if depth>5 then return end
  if typeof(value)=="Instance" then
   if value:IsA("Animation") then collect(value.AnimationId,depth+1) end
  elseif type(value)=="string" then
   local id=value:match("%d+")
   if id and #id>=6 then IS_Slide.punchIds[id]=true end
  elseif type(value)=="number" then
   if value>=100000 then IS_Slide.punchIds[string.format("%.0f",value)]=true end
  elseif type(value)=="table" and not seen[value] then
   seen[value]=true
   for _,v in pairs(value) do collect(v,depth+1) end
  end
 end
 collect(punch.Charge,0)
 collect(punch.Kick,0)
end
IS_Slide.scanKeeperPunch=function(root,serverNow)
 IS_Slide.refreshPunchIds()
 for _,other in ipairs(Players:GetPlayers()) do
  local c=other.Character
  local r=c and c:FindFirstChild("HumanoidRootPart")
  if r and isOpponent(other) and IS_Slide.isKeeper(other) and flat(r.Position-root.Position).Magnitude<=8 then
   local humanoid=c:FindFirstChildOfClass("Humanoid")
   local animator=humanoid and humanoid:FindFirstChildOfClass("Animator")
   if animator then
    local ok,tracks=pcall(animator.GetPlayingAnimationTracks,animator)
    if ok then
     for _,track in ipairs(tracks) do
      if not IS_Slide.punchTracks[track] then
       local animation=track.Animation
       local name=string.lower((animation and animation.Name or "").." "..(track.Name or ""))
       local id=animation and animation.AnimationId:match("%d+")
       local punch=name:find("punch",1,true)~=nil or (id and IS_Slide.punchIds[id]==true)
       if punch and track.TimePosition<=0.45 then
        IS_Slide.punchTracks[track]=true
        local animationSpeed=math.max(math.abs(track.Speed),0.1)
        local entry={kind="kick",started=serverNow-track.TimePosition/animationSpeed,seen=serverNow,goalkeeperPunch=true}
        attacks[other]=entry
       end
      end
     end
    end
   end
  end
 end
end
local function makeInput(action)if not moduleUsable(controls,"CreateInput")then controls=getModule(MODULE_PATHS.controls.path,"CreateInput")end if not controls or type(controls.CreateInput)~="function"then return nil end if type(controls.IsAvailable)=="function"then local ok,available=pcall(controls.IsAvailable,action)if not ok or not available then return nil end end local ok,input=pcall(controls.CreateInput,action)if ok and input then return input end return nil end local function fireDodge(onPickup)if cfg.dryRun or not UI.autoDribble then return end if not dodge or type(dodge.HandleInputBegan)~="function"or(not onPickup and os.clock()-lastDodge<0.4)then return end local input=makeInput("Dribble")if not input then return end if type(input)=="table"and input.UserInputState==nil then pcall(function()input.UserInputState=Enum.UserInputState.Begin end)end local ok=pcall(dodge.HandleInputBegan,input,false)if ok then lastDodge=os.clock()end end prepareForSlideDodge=function()
 if KEY.teamPassPending and KEY.cancelTeamPass then KEY.cancelTeamPass() end
 if SHOT.chargingShot then
  if KEY.shotHeld then
   local client=getShootClient()
   if not client or type(client.CancelCharge)~="function" then return false end
   local ok,result=pcall(client.CancelCharge)
   if not ok or result==false then return false end
  end
  SHOT.shotToken+=1
  finishShotVisual()
  SHOT.nextShot=os.clock()+0.7
 end
 if KEY.flickHeld then releaseFlick() end
 if KEY.tackleHeld then releaseTackle() end
 return true
end
IS_Slide.actionSnapshot=function(character,humanoid)
 local ownerLabel="unknown"
 local ok,owner,_,known=pcall(ballInfo)
 if ok and known then
  if owner==player.UserId then ownerLabel="self" elseif owner==0 or owner==nil then ownerLabel="loose" else ownerLabel="other" end
 end
 local state="unknown"
 if humanoid and type(humanoid.GetState)=="function" then
  local got,value=pcall(humanoid.GetState,humanoid)
  if got then state=tostring(value) end
 end
 local key="unknown"
 local got,down=pcall(UIS.IsKeyDown,UIS,BINDS.dribble)
 if got then key=tostring(down) end
 return "ball="..ownerLabel.." shot="..tostring(SHOT.chargingShot)
  .." shotHeld="..tostring(KEY.shotHeld).." flickHeld="..tostring(KEY.flickHeld)
  .." tackleHeld="..tostring(KEY.tackleHeld).." teamPass="..tostring(KEY.teamPassPending~=nil and KEY.teamPassPending~=false)
  .." dribbleKey="..key.." humanoid="..state
end
IS_Slide.trackPossession=function()
 local now=os.clock()
 if now<(IS_Slide.nextPossessionSample or 0) then return end
 IS_Slide.nextPossessionSample=now+0.05
 local ok,owner,_,known=pcall(ballInfo)
 local label="unknown"
 if ok and known then
  if owner==player.UserId then label="self" elseif owner==0 or owner==nil then label="loose" else label="other" end
 end
 if label~=IS_Slide.previousPossession then
  IS_Slide.previousPossession=label
  IS_Slide.traceEvent(nil,"possession",label)
 end
end
KEY.opponentDodgeUntil=setmetatable({},{__mode="k"})
local function opponentDodging(other)
 local character=other and (other:IsA("Player") and other.Character or (other:IsA("Model") and other or nil))
 if not character then return false end
 local active=false
 for _,obj in ipairs({other,character}) do
  for _,name in ipairs({"Dribbling","Dodging","IsDodging","IsDribbling"}) do
   local ok,value=pcall(obj.GetAttribute,obj,name)
   if ok and value==true then active=true;break end
  end
  if active then break end
 end
 if not active then
  local shared=getModule("Modules.Actions.Dodge")
  if shared and type(shared.IsDribbling)=="function" then
   local ok,value=pcall(shared.IsDribbling,character)
   if ok and value==true then active=true end
  end
 end
 if not active then
  local hum=character:FindFirstChildOfClass("Humanoid")
  local animator=hum and hum:FindFirstChildOfClass("Animator")
  if animator then
   local ok,tracks=pcall(animator.GetPlayingAnimationTracks,animator)
   if ok then
    for _,track in ipairs(tracks) do
     local animation=track.Animation
     local name=((animation and animation.Name) or track.Name or ""):lower()
     local movementLoop=name:find("idle",1,true) or name:find("walk",1,true)
       or name:find("run",1,true) or track.Looped
     if not movementLoop and (name:find("dodge",1,true) or name:find("dribble",1,true)) then active=true;break end
    end
   end
  end
 end
 if active then KEY.opponentDodgeUntil[other]=os.clock()+0.25;return true end
 return os.clock()<(KEY.opponentDodgeUntil[other] or 0)
end
local function tryTackle(targetPlayer)
 if UIS:GetFocusedTextBox() then return false end
 if KEY.shotHeld or SHOT.chargingShot or (targetPlayer and opponentDodging(targetPlayer)) then return false end
 if dodge and type(dodge.IsDribbling)=="function" then
  local ok,active=pcall(dodge.IsDribbling)
  if ok and active then return true end
 end
 if os.clock()-lastDodge<0.65 or os.clock()-SHOT.lastTackle<1.2 then return true end
 if cfg.dryRun then SHOT.lastTackle=os.clock();return true end
 local ok=false
 if type(keypress)=="function" and type(keyrelease)=="function" then
  ok=pcall(keypress,0x45)
  if ok then KEY.tackleMethod="executor" end
 end
 if not ok and vimOk and vim then
  ok=pcall(function() vim:SendKeyEvent(true,BINDS.tackle,false,game) end)
  if ok then KEY.tackleMethod="virtual" end
 end
 if not ok then return false end
 KEY.tackleHeld=true
 SHOT.lastTackle=os.clock()
 task.delay(0.12,releaseTackle)
 return true
end
local lastDefensiveKick,nextDefensiveChoice=0,0 local function tryDefensiveKick()if SHOT.chargingShot or KEY.shotHeld or os.clock()-lastDefensiveKick<1.4 or os.clock()-lastDodge<0.65 then return false end if dodge and type(dodge.IsDribbling)=="function"then local ok,active=pcall(dodge.IsDribbling)if ok and active then return false end end if cfg.dryRun then lastDefensiveKick=os.clock();return true end SHOT.shotIsLob=false SHOT.ignoreAutoOUntil=os.clock()+0.25 local method,ref=pressHold(INPUT_ACTIONS.shot,BINDS.kick,getShootClient())if not method then return false end KEY.shotMethod,KEY.shotInputRef,KEY.shotKeyEnum=method,ref,ref KEY.shotHeld=true lastDefensiveKick=os.clock()task.delay(0.8,function()if not SHOT.chargingShot then releaseMouse()end end)return true end local POWER_FILE="illegal-panel-v28-power.json"local powerModel={s0=TUNE.Power.s0,s1=TUNE.Power.s1,calibrated=false}local function loadPowerModel()if type(isfile)~="function"or type(readfile)~="function"then return end pcall(function()if not isfile(POWER_FILE)then return end local s0,s1=string.match(readfile(POWER_FILE),"([%-%d%.]+),([%-%d%.]+)")s0,s1=tonumber(s0),tonumber(s1)if s0 and s1 and s1>10 then powerModel.s0,powerModel.s1,powerModel.calibrated=s0,s1,true end end)end local function savePowerModel()if type(writefile)~="function"then return end pcall(function()writefile(POWER_FILE,string.format("%.3f,%.3f",powerModel.s0,powerModel.s1))end)end loadPowerModel()local function shotSpeedForHold(hold)return powerModel.s0+powerModel.s1*hold end local function holdForDistance(distance,kind)if kind=="lob"then local P=TUNE.LobPower return math.clamp(P.base+P.perStud*distance,P.min,P.max)elseif kind=="curve"then local P=TUNE.CurvePower return math.clamp(P.base+P.perStud*distance,P.min,P.max)end local P=TUNE.Power return math.clamp(P.base+P.perStud*distance,P.min,P.max)end local calibration={active=false,index=0,holds={0.35,0.5,0.65,0.8,0.95},samples={},waitUntil=0,shotAt=0,measuring=false,measureStart=0,startPos=nil,nextAt=0}local function fitPowerModel(samples)local n,sx,sy,sxx,sxy=0,0,0,0,0 for _,sample in ipairs(samples)do n+=1;sx+=sample.hold;sy+=sample.speed;sxx+=sample.hold*sample.hold;sxy+=sample.hold*sample.speed end local denom=n*sxx-sx*sx if n>=2 and math.abs(denom)>1e-6 then local s1=(n*sxy-sx*sy)/denom local s0=(sy-s1*sx)/n if s1>10 and s0>=0 then powerModel.s0,powerModel.s1,powerModel.calibrated=s0,s1,true savePowerModel()return true end end return false end local function calibrationTick(owner,ball,known,velocity)if not calibration.active then return end local now=os.clock()if calibration.measuring then if now-calibration.measureStart<0.28 then return end calibration.measuring=false if known and ball and calibration.startPos then local moved=flat(ball-calibration.startPos).Magnitude local speed=moved/math.max(now-calibration.measureStart-0.05,0.05)table.insert(calibration.samples,{hold=calibration.holds[calibration.index],speed=speed})end calibration.index+=1 calibration.nextAt=now+1.4 if calibration.index>#calibration.holds then calibration.active=false local okFit=fitPowerModel(calibration.samples)UI.curveStatus.Text=okFit and("Power calibrated: s0="..string.format("%.1f",powerModel.s0).." s1="..string.format("%.1f",powerModel.s1))or"Calibration failed (no ball readings)"UI.playButton.Text="Auto Play: ON"else UI.curveStatus.Text="Calibrating "..calibration.index.."/"..#calibration.holds.." (hold "..calibration.holds[calibration.index].."s)"end return end if now<calibration.nextAt then return end if owner==player.UserId then calibration.shotAt=now calibration.startPos=ball calibration.measuring=true calibration.measureStart=now+calibration.holds[calibration.index]SHOT.nextShot=0 calibration.shot=true end end local lastShot={point=nil,time=-100,mode="straight",cornerIndex=0}local function simulateShotArc(from,target,speed,flight,snap,aimSide)local d=flat(target-from)local dist=d.Magnitude if dist<0.5 or flight<=0.02 then return nil end local g=TUNE.Gravity local h=target.Y-from.Y local vy=(h+0.5*g*flight*flight)/flight local dir=d.Unit local minClearance,blocker=math.huge,nil local steps=10 for i=1,steps do local t=flight*(i/steps)local p=Vector3.new(from.X+dir.X*speed*t,from.Y+vy*t-0.5*g*t*t,from.Z+dir.Z*speed*t)for _,item in ipairs(snap.opponents)do local predicted=item.pos+Vector3.new(item.flatVel.X*t,0,item.flatVel.Z*t)local gap=(p-predicted).Magnitude local reach=TUNE.FieldReach if item.keeper then reach=keeperReachAgainst(item,aimSide)end local clear=gap-reach if clear<minClearance then minClearance,blocker=clear,item end end end return{clearance=minClearance,flight=flight,blocker=blocker}end local function planShot(character,root,snap,goalFrame,goalSize,goal,gkItem,preferStraight)local from=root.Position local dist=flat(goal-from).Magnitude local best=nil local modes={"straight"}local gate=cfg.aggression==2 and 1.15 or(cfg.aggression==3 and 0.85 or 1.0) local nearFieldDefenders=0 for _,opponent in ipairs(snap.opponents) do if not opponent.keeper and opponent.dist<=30 then nearFieldDefenders+=1 end end local allowCentral=false local shotXs={TUNE.ShotCandidateX[1],TUNE.ShotCandidateX[2]} if allowCentral then table.insert(shotXs,-0.14);table.insert(shotXs,0.14);table.insert(shotXs,0) end for xi,fx in ipairs(shotXs)do for yi,fy in ipairs(TUNE.ShotCandidateY)do local point=(goalFrame*CFrame.new(goalSize.X*fx,goalSize.Y*fy,0)).Position if flat(point-from).Magnitude>0.5 then local localX=goalFrame:PointToObjectSpace(point).X local aimSide=localX>=0 and 1 or-1 for _,mode in ipairs(modes)do local keeperX=gkItem and goalFrame:PointToObjectSpace(gkItem.pos).X
local awayFromKeeper=keeperX==nil or fx==0 or (keeperX>=0 and fx<0) or (keeperX<0 and fx>0)
local allowed=awayFromKeeper and (mode=="straight"or(mode=="curve"and dist>=16 and dist<=62)or(mode=="lob"and dist>=14 and dist<=70))if allowed then local hold=holdForDistance(dist,mode)local speed=shotSpeedForHold(hold)*(mode=="curve"and 0.94 or 1)local flight=math.clamp(dist/math.max(speed,12),0.12,2.2)local sim=simulateShotArc(from,point,speed,flight,snap,aimSide)local okOwnKeeper,ownClear=true,math.huge local ownGk=ownKeeperRoot(character)if ownGk then ownClear=ownKeeperLaneClearance(root,point,ownGk)if ownClear<TUNE.OwnKeeperLaneRadius then okOwnKeeper=false end end if sim and (math.abs(fx)>=0.3 or (allowCentral and sim.clearance>=5.5 and okOwnKeeper)) then local prob=math.clamp((sim.clearance+0.5)/4.5,0,1)if mode=="curve"then prob*=0.86 elseif mode=="lob"then prob*=0.80 end if mode=="lob"and dist<22 then prob*=0.45 end if mode=="straight"and dist>52 then prob*=0.78 end prob*=gate if allowCentral and math.abs(fx)<0.2 then prob+=math.abs(fx)<0.03 and 0.04 or 0.06 elseif math.abs(fx)>0.3 then prob+=0.35 end if fy<0 then prob+=0.04 end if gkItem then if gkItem.diving and gkItem.diveSide~=0 and gkItem.diveSide~=aimSide then prob+=0.15 elseif gkItem.diving and gkItem.diveSide==aimSide then prob-=0.15 end end if not okOwnKeeper and ownClear<TUNE.OwnKeeperHardRadius then prob-=0.5 elseif not okOwnKeeper then prob-=0.15 end if lastShot.point and os.clock()-lastShot.time<14 and mode==lastShot.mode and flat(point-lastShot.point).Magnitude<goalSize.X*0.35 then prob-=0.08 end if not best or prob>best.probability then best={point=point,mode=mode,hold=hold,speed=speed,flight=flight,clearance=sim.clearance,probability=prob,aimSide=aimSide,fx=fx,fy=fy,cornerIndex=(xi-1)*#TUNE.ShotCandidateY+yi,blocker=sim.blocker,}end end end end end end end return best end local function chooseFlickDirection(character,root,goal,snap,gk,ownGoal)local toward=flat(goal-root.Position)if toward.Magnitude<0.1 then return nil end local forward=toward.Unit local side=Vector3.new(-forward.Z,0,forward.X)local choices={(side*0.65+forward*0.76).Unit,(-side*0.65+forward*0.76).Unit} local params=RaycastParams.new()params.FilterType=Enum.RaycastFilterType.Exclude local ignored={character}for _,item in ipairs(snap.players)do table.insert(ignored,item.character)end params.FilterDescendantsInstances=ignored local best,bestScore=nil,nil local flickPressing=KEY.shotPressure and KEY.shotPressure(root,snap) or false local insideFlickBox=KEY.inNoFlickBox and KEY.inNoFlickBox(character,root) or false local towardMiddle=nil local fieldSideAxis=nil local fieldForward=nil local fieldOffset=0
if ownGoal then
 local fieldAxis=flat(goal-ownGoal)
 if fieldAxis.Magnitude>1 then
  fieldAxis=fieldAxis.Unit
  fieldForward=fieldAxis
  fieldSideAxis=Vector3.new(-fieldAxis.Z,0,fieldAxis.X)
  fieldOffset=flat(root.Position-goal):Dot(fieldSideAxis)
  if math.abs(fieldOffset)>2 then towardMiddle=fieldOffset>0 and -fieldSideAxis or fieldSideAxis end
 end
end
if not towardMiddle or math.abs(fieldOffset)<8 then return nil end
local positioning=getModule("Modules.Gameplay.GoalkeeperPositioning")
local shotConstants=positioning and positioning.Constants or {}
local shotSideLimit=math.clamp(tonumber(shotConstants.GoalHalfWidth) or 21,14,21)
for _,direction in ipairs(choices) do
 local score=direction:Dot(forward)*(flickPressing and 3 or 16)
 -- Forward flicks need more room; direct shots remain available closer in.
 if direction:Dot(forward)>0.8 and toward.Magnitude<48 then score-=10000 end
 if towardMiddle then
  score+=direction:Dot(towardMiddle)*10
  -- Flicks must go inward and forward along the pitch.
  if direction:Dot(towardMiddle)<0.10 or direction:Dot(fieldForward)<0.20 then score-=10000 end
 end
 if fieldSideAxis then
  local estimatedOffset=fieldOffset+direction:Dot(fieldSideAxis)*TUNE.FlickReach
  score-=math.abs(estimatedOffset)*0.8
  if math.abs(estimatedOffset)>shotSideLimit-1 then score-=10000 end
 end if insideFlickBox and (not KEY.safeInsideFlick or not KEY.safeInsideFlick(root,direction,snap,goal)) then score-=10000 end for _,opponent in ipairs(snap.opponents) do if opponent.keeper then local gap=flat(opponent.pos-root.Position) local positioning=getModule("Modules.Gameplay.GoalkeeperPositioning") local constants=positioning and positioning.Constants or {} local frontMinimum=(tonumber(constants.GoalkeeperAreaDepth) or 28)*1.20 if gap.Magnitude>0.1 and gap.Magnitude<frontMinimum and direction:Dot(gap.Unit)>0.35 then score-=10000 end end end local endpoint=root.Position+direction*TUNE.FlickReach local backEndpoint=root.Position-direction*TUNE.FlickReach local worst=math.huge for _,item in ipairs(snap.opponents)do local reach=item.keeper and TUNE.KeeperDiveReach or TUNE.FieldReach local c1=laneClearance(root.Position,endpoint,item.pos)-reach local c2=laneClearance(root.Position,backEndpoint,item.pos)-reach worst=math.min(worst,c1,c2)end if worst<2 then score-=(2-worst)*30 end local gkClear=math.min(ownKeeperLaneClearance(root,endpoint,gk),ownKeeperLaneClearance(root,backEndpoint,gk))if gkClear<TUNE.OwnKeeperLaneRadius then score-=(TUNE.OwnKeeperLaneRadius-gkClear)*16 end if gkClear<TUNE.OwnKeeperHardRadius then score-=400 end if ownGoal then local nowDist=flat(root.Position-ownGoal).Magnitude local futureDist=flat(endpoint-ownGoal).Magnitude if futureDist<nowDist-1 then score-=(nowDist-futureDist)*3 end end local hit=workspace:Raycast(root.Position,direction*10,params)if hit and hit.Instance:IsA("BasePart")and hit.Instance.CanCollide and math.abs(hit.Normal.Y)<0.5 then score-=60*(1-math.clamp(hit.Distance/10,0,1))end for _,item in ipairs(snap.opponents)do local future=flat(root.Position+direction*8-item.pos).Magnitude score+=math.min(future,35)*0.3 end if not bestScore or score>bestScore then best,bestScore=direction,score end end if bestScore==nil or bestScore<-300 then return nil end return best end local function saferShotRun(character,root,goal,snap)local toward=flat(goal-root.Position)if toward.Magnitude<0.1 then return nil end local desired=toward.Unit local params=RaycastParams.new()params.FilterType=Enum.RaycastFilterType.Exclude local ignored={character}local keepers={}for _,item in ipairs(snap.players)do table.insert(ignored,item.character)if item.keeper then table.insert(keepers,item.root)end end params.FilterDescendantsInstances=ignored local best,bestScore for _,angle in ipairs({0,0.5,-0.5,1,-1,1.6,-1.6,2.3,-2.3,math.pi})do local direction=CFrame.Angles(0,angle,0):VectorToWorldSpace(desired)local score=direction:Dot(desired)*4 local hit=workspace:Raycast(root.Position,direction*12,params)if hit and hit.Instance:IsA("BasePart")and hit.Instance.CanCollide and math.abs(hit.Normal.Y)<0.5 then score-=80*(1-math.clamp(hit.Distance/12,0,1))end for _,keeper in ipairs(keepers)do local nowDist=flat(root.Position-keeper.Position).Magnitude local futureDist=flat(root.Position+direction*10-keeper.Position).Magnitude local safeGap=KEY.keeperIsPressuring(root,keeper) and 30.45 or 27.3 if futureDist<safeGap then score-=(safeGap-futureDist)*7 end if nowDist<safeGap then score+=(futureDist-nowDist)*2 end end if not bestScore or score>bestScore then best,bestScore=direction,score end end return best end local function goalSideEscape(character,root,goal,goalSize)local mine=teamName(character)local data=workspace:FindFirstChild("Map")data=data and data:FindFirstChild("Data")local ownSide=mine if UI.invertGoal and ownSide then ownSide=ownSide=="Team1"and"Team2"or"Team1"end local holder=ownSide and data and data:FindFirstChild(ownSide)local ownGoal=holder and holder:FindFirstChild("Goal")local ownPos=goalCenterOf(ownGoal)if not ownPos then return nil end local axis=flat(goal-ownPos)if axis.Magnitude<1 then return nil end axis=axis.Unit local offset=flat(root.Position-goal)local depth=-offset:Dot(axis)local lateral=Vector3.new(-axis.Z,0,axis.X)local width=goalSize and goalSize.X or 20 if depth<-4 or(depth<18 and math.abs(offset:Dot(lateral))>math.max(8,width*0.4))then local escape=goal-axis*32 return Vector3.new(escape.X,root.Position.Y,escape.Z)end return nil end KEY.frontShotZone=function(character,root,allowLongOpenGoal)
 local own=ownGoalPoint(character)
 local enemy,_,size=opposingGoal(character)
 if not own or not enemy or not size or not root then return false end
 local axis=flat(enemy-own)
 if axis.Magnitude<1 then return false end
 axis=axis.Unit
 local relative=flat(root.Position-enemy)
 local depth=-relative:Dot(axis)
 local lateral=Vector3.new(-axis.Z,0,axis.X)
 local positioning=getModule("Modules.Gameplay.GoalkeeperPositioning")
 local constants=positioning and positioning.Constants or {}
 local areaDepth=tonumber(constants.GoalkeeperAreaDepth) or 28
 local halfGoal=tonumber(constants.GoalHalfWidth) or 21
 local depthLimit=math.clamp(areaDepth*2.2,40,62)
 local sideLimit=math.clamp(halfGoal,14,21)
 -- The same central lane applies within the box and on longer open shots.
 if depth<0 or math.abs(relative:Dot(lateral))>sideLimit then return false end
 return allowLongOpenGoal or depth<=depthLimit
end
-- Wider angles are only used for verified open nets or a missed-dive lob.
KEY.wideShotZone=function(character,root,outsideBoxOnly)
 local own=ownGoalPoint(character)
 local goal,_,size=opposingGoal(character)
 if not own or not goal or not size or not root then return false end
 local axis=flat(goal-own)
 if axis.Magnitude<1 then return false end
 axis=axis.Unit
 local rel=flat(root.Position-goal)
 local depth=-rel:Dot(axis)
 local lateral=Vector3.new(-axis.Z,0,axis.X)
 local positioning=getModule("Modules.Gameplay.GoalkeeperPositioning")
 local areaDepth=tonumber(positioning and positioning.Constants and positioning.Constants.GoalkeeperAreaDepth) or 28
 if depth<4 or (outsideBoxOnly and depth<=areaDepth) then return false end
 -- Missed-dive lobs can start wider than ordinary open-goal shots.
 local angleFactor=outsideBoxOnly and 1.6 or 3.0
 return math.abs(rel:Dot(lateral))<=math.max(size.X*0.5,depth*angleFactor)
end
KEY.shotZoneForPlan=function(character,root,plan)
 if plan.commandShot then return true end
 if KEY.frontShotZone(character,root,plan.openTop or plan.keeperMiss or plan.keeperOpening) then return true end
 if plan.keeperMiss and plan.mode=="lob" then return KEY.wideShotZone(character,root,false) end
 if plan.openTop or plan.keeperOpening then return KEY.wideShotZone(character,root,true) end
 return false
end
-- Keep the open-goal range 40% below the former 68.75%-field limit.
KEY.emptyGoalShotRange=function(character)
 local own=ownGoalPoint(character)
 local enemy=opposingGoal(character)
 if not own or not enemy then return TUNE.ShotRange*0.6 end
 return flat(enemy-own).Magnitude*0.4125
end
local centerRecovery=false local function centerLaneTarget(character,root,goal)local ownPos=ownGoalPoint(character)if not ownPos then centerRecovery=false;return nil end local field=flat(goal-ownPos)local length=field.Magnitude if length<50 or flat(goal-root.Position).Magnitude>70 then centerRecovery=false;return nil end local axis=field.Unit local lateral=Vector3.new(-axis.Z,0,axis.X)local relative=flat(root.Position-ownPos)local offset=relative:Dot(lateral)if centerRecovery then if math.abs(offset)<12 then centerRecovery=false end elseif math.abs(offset)>24 then centerRecovery=true end if not centerRecovery then return nil end local progress=math.clamp(relative:Dot(axis)+8,0,math.max(0,length-32))local destination=ownPos+axis*progress+lateral*math.clamp(offset,-11,11) return Vector3.new(destination.X,root.Position.Y,destination.Z)end local lastDryShot=0
-- Recheck the defending keeper immediately before the shot is released.
KEY.aimAwayFromKeeper=function(character,fallback,preferHigh)
 local goal,frame,size=opposingGoal(character)
 if not goal or not frame or not size or not fallback then return fallback end
 local keeper,keeperDistance=nil,math.huge
 local defender,defenderDistance=nil,math.huge
 for _,other in ipairs(Players:GetPlayers()) do
  if other~=player and isOpponent(other) then
   local r=other.Character and other.Character:FindFirstChild("HumanoidRootPart")
   if r then
    local distance=flat(r.Position-goal).Magnitude
    if (isGoalkeeper(other) or (IS_Slide.isKeeper and IS_Slide.isKeeper(other))) and distance<keeperDistance then keeper,keeperDistance=r,distance end
    if distance<45 and distance<defenderDistance then defender,defenderDistance=r,distance end
   end
  end
 end
 local old=frame:PointToObjectSpace(fallback)
 local threat=keeper or defender
 local side=old.X>=0 and 1 or -1
 if threat then
  local predicted=threat.Position+flat(threat.AssemblyLinearVelocity)*0.25
  local threatX=frame:PointToObjectSpace(predicted).X
  side=threatX>=0 and -1 or 1
 end
 -- Lower the open-goal target with distance to leave more crossbar clearance.
 local y=math.clamp(old.Y,-size.Y*0.38,-size.Y*0.32)
 if preferHigh and not keeper then
  local root=character and character:FindFirstChild("HumanoidRootPart")
  local distance=root and flat(root.Position-goal).Magnitude or 45
  local longBlend=math.clamp((distance-45)/75,0,1)
  y=size.Y*(0.22-0.20*longBlend)
 end
 return (frame*CFrame.new(size.X*0.42*side,y,0)).Position
end
-- Estimate the red goal area from the game's keeper-area dimensions.
KEY.inNoFlickBox=function(character,root)
 local own=ownGoalPoint(character)
 local enemy=opposingGoal(character)
 if not own or not enemy or not root then return true end
 local axis=flat(enemy-own)
 if axis.Magnitude<1 then return true end
 axis=axis.Unit
 local lateral=Vector3.new(-axis.Z,0,axis.X)
 local relative=flat(root.Position-enemy)
 local depth=-relative:Dot(axis)
 local positioning=getModule("Modules.Gameplay.GoalkeeperPositioning")
 local constants=positioning and positioning.Constants or {}
 local boxDepth=(tonumber(constants.GoalkeeperAreaDepth) or 28)*1.2
 local halfWidth=(tonumber(constants.GoalHalfWidth) or 21)*1.25
 return depth>=-2 and depth<=boxDepth and math.abs(relative:Dot(lateral))<=halfWidth
end
-- Give long-range shots a little more crossbar clearance.
KEY.lowerLongRangeAim=function(character,root,point,frame,size)
 if not character or not root or not point or not frame or not size
  or KEY.inNoFlickBox(character,root) then return point end
 local localPoint=frame:PointToObjectSpace(point)
 local lowered=math.max(localPoint.Y-size.Y*0.03,-size.Y*0.42)
 if lowered>=localPoint.Y then return point end
 return (frame*CFrame.new(localPoint.X,lowered,localPoint.Z)).Position
end

-- Inside the box, allow a forward flick only when the keeper is sufficiently far away.
KEY.safeInsideFlick=function(root,direction,snap,goal)
 if not root or not direction or not snap or not goal then return false end
 local toGoal=flat(goal-root.Position)
 if toGoal.Magnitude<12 then return false end
 local forward=toGoal.Unit
 if direction:Dot(forward)>0.20 then
  local positioning=getModule("Modules.Gameplay.GoalkeeperPositioning")
  local constants=positioning and positioning.Constants or {}
  local frontMinimum=(tonumber(constants.GoalkeeperAreaDepth) or 28)*1.20
  for _,opponent in ipairs(snap.opponents) do
   if opponent.keeper and flat(opponent.pos-root.Position).Magnitude<frontMinimum then return false end
  end
 end
 for _,opponent in ipairs(snap.opponents) do
  local velocity=flat(opponent.flatVel or Vector3.zero)
  if velocity.Magnitude>24 then velocity=velocity.Unit*24 end
  local minimum=opponent.keeper and math.max(14.7,TUNE.KeeperDiveReach+7.35) or 7.5
  for _,t in ipairs({0,0.35,0.70,1.05}) do
   local predictedPlayer=root.Position+direction*math.min(20*t,18)
   local predictedOpponent=opponent.pos+velocity*math.min(t,0.5)
   if flat(predictedPlayer-predictedOpponent).Magnitude<minimum then return false end
  end
 end
 return true
end
-- Recheck the keeper distance before a forward flick.
KEY.canForwardFlick=function(root,direction,snap)
 if not root or not direction or not snap then return false end
 local positioning=getModule("Modules.Gameplay.GoalkeeperPositioning")
 local constants=positioning and positioning.Constants or {}
 local minimum=(tonumber(constants.GoalkeeperAreaDepth) or 28)*1.20
 for _,opponent in ipairs(snap.opponents) do
  if opponent.keeper then
   local gap=flat(opponent.pos-root.Position)
   if gap.Magnitude>0.1 and gap.Magnitude<minimum and direction:Dot(gap.Unit)>0.35 then return false end
  end
 end
 return true
end
-- Pressing means an opponent is running toward the bot. Estimate time to reach it.
KEY.shotPressure=function(root,snap)
 local pressing=false
 local enough=true
 if not root or not snap then return false,false end
 local myVelocity=flat(root.AssemblyLinearVelocity)
 for _,opponent in ipairs(snap.opponents) do
  local toward=flat(root.Position-opponent.pos)
  local distance=toward.Magnitude
  if distance>0.1 and distance<55 then
   local opponentVelocity=flat(opponent.flatVel or Vector3.zero)
   local approach=opponentVelocity:Dot(toward.Unit)
   local closing=(opponentVelocity-myVelocity):Dot(toward.Unit)
   if approach>3 then
    pressing=true
    local reach=opponent.keeper and 10 or 6
    local seconds=(distance-reach)/math.max(closing,0.01)
    if seconds<0.68 then enough=false end
   end
  end
 end
 return pressing,enough
end
KEY.keeperAggressive=function(root,snap)
 if not root or not snap or not KEY.keeperIsPressuring then return false end
 for _,opponent in ipairs(snap.opponents) do
  if opponent.keeper and opponent.root and flat(opponent.pos-root.Position).Magnitude<=55
   and KEY.keeperIsPressuring(root,opponent.root) then return true end
 end
 return false
end
-- Check opponent density and predicted keeper separation before committing to a flick.
KEY.flickSituationSafe=function(root,snap,direction)
 if not root or not snap then return false end
 local nearby=0
 for _,enemy in ipairs(snap.opponents) do
  local gap=flat(enemy.pos-root.Position)
  if gap.Magnitude<35 then nearby+=1 end
  if enemy.keeper then
   local vel=flat(enemy.flatVel or Vector3.zero)
   if vel.Magnitude>24 then vel=vel.Unit*24 end
   local endpoint=root.Position+(direction or Vector3.zero)*(direction and TUNE.FlickReach or 0)
   if gap.Magnitude<36 or flat((enemy.pos+vel*0.5)-endpoint).Magnitude<27 then return false end
  end
 end
 return nearby<3
end
-- A nearby field defender makes a fake too risky, including during the charge.
KEY.nearbyFieldDefender=function(root,snap,range)
 if not root or not snap then return false end
 for _,enemy in ipairs(snap.opponents or {}) do
  if not enemy.keeper and enemy.pos and flat(enemy.pos-root.Position).Magnitude<=range then return true end
 end
 return false
end
KEY.passedDefenderShot=function(root,goal,snap)
 if not root or not goal or not snap then return false end
 local forward=flat(goal-root.Position)
 if forward.Magnitude<1 then return false end
 forward=forward.Unit
 local passed=false
 for _,enemy in ipairs(snap.opponents or {}) do
  if not enemy.keeper and enemy.pos then
   local offset=flat(enemy.pos-root.Position)
   local distance=offset.Magnitude
   if distance<=32 then
    if offset:Dot(forward)<=-3 and distance>=7 then passed=true
    elseif distance<16 then return false end
   end
  end
 end
 return passed
end
-- Prefer flicks against a lone keeper. With field defenders, only consider
-- them when each defender is clearly beaten or too far away to catch up.
KEY.flickDefenderAssessment=function(character,root,snap,goal)
 if not root or not snap or not goal then return 1,false end
 local toGoal=flat(goal-root.Position)
 if toGoal.Magnitude<0.1 then return 1,false end
 local forward=toGoal.Unit
 local count=0
 local allPassed=true
 local function consider(pos,velocity)
  local gap=flat(pos-root.Position)
  if gap.Magnitude>65 then return end
  count+=1
  local v=flat(velocity)
  if v.Magnitude>24 then v=v.Unit*24 end
  local predicted=flat((pos+v*0.8)-(root.Position+forward*12))
  if gap:Dot(forward)>-5 or gap.Magnitude<14 or predicted.Magnitude<14 then allPassed=false end
 end
 for _,enemy in ipairs(snap.opponents) do
  local hum=enemy.character and enemy.character:FindFirstChildOfClass("Humanoid")
  local keeper=enemy.keeper or (IS_Slide.isKeeper and IS_Slide.isKeeper(enemy.player))
  if hum and hum.Health>0 and not keeper then consider(enemy.pos,enemy.flatVel or Vector3.zero) end
 end
 local mine=teamName(character)
 for _,model in ipairs(KEY.matchNPCs()) do
  local r=model:FindFirstChild("HumanoidRootPart")
  local h=model:FindFirstChildOfClass("Humanoid")
  local team=KEY.npcTeam(model)
  if model:IsDescendantOf(workspace) and r and h and h.Health>0 and not snap.byPlayer[model] and (not mine or not team or team~=mine) then
   local keeper=model:GetAttribute("ActiveGoalkeeper")==true
   if not keeper and moduleUsable(matchSettings,"IsGoalkeeperCharacter") then
    local ok,isKeeper=pcall(matchSettings.IsGoalkeeperCharacter,model)
    keeper=ok and isKeeper==true
   end
   if not keeper then consider(r.Position,r.AssemblyLinearVelocity) end
  end
 end
 return count,allPassed
end
KEY.lastFlickAt=0
KEY.flickReady=function()
 local flick=getModule("Modules.Actions.RainbowFlick")
 local duration=(flick and flick.Constants and tonumber(flick.Constants.CooldownSeconds)) or 3
 if KEY.lastFlickAt>0 and os.clock()-KEY.lastFlickAt<duration then return false end
 if moduleUsable(controls,"GetCooldownRemaining") then
  local ok,remaining=pcall(controls.GetCooldownRemaining,"RainbowFlick")
  if ok and type(remaining)=="number" and remaining>0.05 then return false end
 elseif moduleUsable(controls,"IsOnCooldown") then
  local ok,cooling=pcall(controls.IsOnCooldown,"RainbowFlick")
  if ok and cooling==true then return false end
 end
 return true
end
KEY.lobHoldForDistance=function(distance)
 local pass=getModule("Modules.Actions.Pass")
 local constants=pass and pass.Constants and pass.Constants.LobKick or {}
 local minimum=tonumber(constants.MinimumChargeSeconds) or 0.1
 local maximum=tonumber(constants.MaximumChargeSeconds) or 0.3
 if minimum<0 or maximum<=minimum or maximum>3 then minimum,maximum=0.1,0.3 end
 -- Use a lighter hold nearby and smoothly approach the prior long-range hold.
 local blend=math.clamp((distance-35)/50,0,1)
 local fraction=0.18+0.47*blend
 return math.clamp(minimum+(maximum-minimum)*fraction,minimum,maximum)
end
-- Prefer a short move away from the keeper; near the edge, move inward.
KEY.lobSideDirection=function(root,frame,keeperPosition)
 local side=flat(frame.RightVector)
 if side.Magnitude<0.1 then return nil end
 side=side.Unit
 local ownX=frame:PointToObjectSpace(root.Position).X
 local keeperX=keeperPosition and frame:PointToObjectSpace(keeperPosition).X or 0
 local sign=ownX>=keeperX and 1 or -1
 if math.abs(ownX)>12 then sign=ownX>0 and -1 or 1 end
 return side*sign
end
local function tryShot(plan,directShot)
-- Never replace a fake follow-up with a lob; after a confirmed dive wait for a pass.
if plan.mode=="lob" and KEY.fakeKeeper and os.clock()<(KEY.fakeFollowUntil or 0) then return false end
directShot=true -- Q flicks are reserved for incoming teammate passes.
if SHOT.chargingShot or KEY.shotHeld or os.clock()<SHOT.nextShot or (not plan.followFake and plan.mode~="lob" and os.clock()-lastDodge<0.6) then return false end
if dodge and type(dodge.IsDribbling)=="function" then
 local ok,active=pcall(dodge.IsDribbling)
 if ok and active and plan.followFake and type(dodge.EndDribbleForStrike)=="function" then
  pcall(dodge.EndDribbleForStrike)
  ok,active=pcall(dodge.IsDribbling)
 end
 if ok and active then return false end
end local character=player.Character local humanoid=character and character:FindFirstChildOfClass("Humanoid")local root=character and character:FindFirstChild("HumanoidRootPart")if not humanoid or not root or not KEY.shotZoneForPlan(character,root,plan) then return false end local useLob=plan.mode=="lob"local useCurve=plan.mode=="curve"
local fakeEligible=false
local didFlick=false
if not plan.noFake and not plan.openTop and not plan.followFake and not useLob and not useCurve and (KEY.matchShots.count or 0)>=2 and (KEY.fakeStreak or 0)<2
 and not KEY.nearbyFieldDefender(root,buildSnapshot(character,root),25) then
 local fakeClient=getShootClient()
 fakeEligible=fakeClient~=nil and type(fakeClient.CancelCharge)=="function"
end
if not directShot then local shotSnap=buildSnapshot(character,root) SHOT.flickBackDirection=plan.flickDirection or chooseFlickDirection(character,root,plan.point,shotSnap,ownKeeperRoot(character),ownGoalPoint(character)) if not SHOT.flickBackDirection then return false end end if cfg.dryRun then lastDryShot=os.clock()lastShot={point=plan.point,time=os.clock(),mode=plan.mode,cornerIndex=plan.cornerIndex or 0}return true end local _,goalFrame,goalSize=opposingGoal(character)
if not goalFrame or not goalSize or typeof(plan.point)~="Vector3" then return false end
SHOT.shotToken+=1 local token=SHOT.shotToken
SHOT.shotAimTarget=(plan.outsideKeeperCurve or plan.keeperMiss) and plan.point or (KEY.aimAwayFromKeeper(character,plan.point,plan.openTop) or plan.point)
local unloweredShotTarget=SHOT.shotAimTarget
SHOT.shotAimTarget=KEY.lowerLongRangeAim(character,root,unloweredShotTarget,goalFrame,goalSize)
if env.FrostHacks and env.FrostHacks.magnet then SHOT.shotAimTarget=env.FrostHacks.magnet(goalFrame,goalSize,SHOT.shotAimTarget) end
plan.point=SHOT.shotAimTarget
local finalLocal=goalFrame:PointToObjectSpace(SHOT.shotAimTarget)
-- Keep the final target and charge timing unchanged; expand only the preview.
SHOT.previewCenter=goalFrame.Position
local oppositeX=finalLocal.X>=0 and -1 or 1
local oppositeY=finalLocal.Y>=0 and -1 or 1
SHOT.oppositeAimTarget=(goalFrame*CFrame.new(goalSize.X*0.42*oppositeX,goalSize.Y*0.38*oppositeY,0)).Position
env.FrostShotTarget=SHOT.shotAimTarget
env.FrostSweepAim=SHOT.previewCenter
SHOT.chargingShot=true SHOT.missedKeeperShot=plan.keeperMiss==true SHOT.keeperDiveLob=plan.keeperDiveLob and {keeper=plan.keeperActor} or nil SHOT.shotFinalizing=false SHOT.shotIsLob=useLob SHOT.shotIsCurve=useCurve SHOT.outsideKeeperCurve=plan.outsideKeeperCurve==true if type(env.GoalSnipe)=="table"then env.GoalSnipe.chaos=false end SHOT.shotPhase="preaim" SHOT.shotStarted=os.clock()local cam=workspace.CurrentCamera if cam then SHOT.shotCameraFov=cam.FieldOfView end task.spawn(function()local function valid()return alive and playing and SHOT.chargingShot and token==SHOT.shotToken and player.Character==character end
-- Give missed-dive lobs a small lateral step before pressing M.
if useLob and plan.keeperMiss then
 local before=KEY.ownedMove
 local manual=UIS:GetFocusedTextBox() or UIS:IsKeyDown(Enum.KeyCode.W) or UIS:IsKeyDown(Enum.KeyCode.A)
  or UIS:IsKeyDown(Enum.KeyCode.S) or UIS:IsKeyDown(Enum.KeyCode.D)
 local step=not manual and KEY.lobSideDirection(root,goalFrame,plan.keeperPosition) or nil
 local moved=step and setMove(character,step)
 if moved then
  KEY.lobNote("sidestep then lob")
  -- Keep sidestepping briefly while the lob starts, without delaying its input.
  task.delay(0.16,function()
   local manualNow=UIS:GetFocusedTextBox() or UIS:IsKeyDown(Enum.KeyCode.W) or UIS:IsKeyDown(Enum.KeyCode.A)
    or UIS:IsKeyDown(Enum.KeyCode.S) or UIS:IsKeyDown(Enum.KeyCode.D)
   if not manualNow and alive and playing and token==SHOT.shotToken and player.Character==character
    and KEY.ownedMove==step and before then setMove(character,before) end
  end)
 end
 task.wait(0.05)
else
 task.wait(plan.forcePressureShot and 0.10 or (plan.quickShot and 0.25 or 0.75))
end
if not valid() then return end
do
 local owner,_,known=ballInfo()
 if known and owner~=player.UserId then
  env.FrostShotTarget=nil
  finishShotVisual()
  SHOT.nextShot=os.clock()+0.15
  return
 end
end
local liveSnap=buildSnapshot(character,root)
local livePressing,liveHasTime=KEY.shotPressure(root,liveSnap)
if livePressing and not liveHasTime and not plan.forcePressureShot then finishShotVisual();SHOT.nextShot=os.clock()+0.2;return end
if livePressing or KEY.keeperAggressive(root,liveSnap) or not KEY.flickReady() or not KEY.flickSituationSafe(root,liveSnap,SHOT.flickBackDirection) then directShot=true end
if not directShot then
 local defenders,beaten=KEY.flickDefenderAssessment(character,root,liveSnap,opposingGoal(character))
 if defenders>0 and not beaten then directShot=true end
end
if not directShot and not KEY.canForwardFlick(root,SHOT.flickBackDirection,liveSnap) then directShot=true end
if not directShot and KEY.inNoFlickBox(character,root) and not KEY.safeInsideFlick(root,SHOT.flickBackDirection,liveSnap,opposingGoal(character)) then directShot=true end
if not directShot then
 SHOT.shotPhase="flick"
 if SHOT.flickBackDirection then
  setMove(character,SHOT.flickBackDirection)
  task.wait(0.08)
  if not valid() then return end
 end
 local beforeQ=buildSnapshot(character,root)
 local pressingBeforeQ,enoughBeforeQ=KEY.shotPressure(root,beforeQ)
 if pressingBeforeQ and not enoughBeforeQ and not plan.forcePressureShot then finishShotVisual();SHOT.nextShot=os.clock()+0.2;return end
 if pressingBeforeQ or KEY.keeperAggressive(root,beforeQ) or not KEY.flickReady() or not KEY.flickSituationSafe(root,beforeQ,SHOT.flickBackDirection) then directShot=true end
 if not directShot then
  local defenders,beaten=KEY.flickDefenderAssessment(character,root,beforeQ,opposingGoal(character))
  if defenders>0 and not beaten then directShot=true end
 end
 if not directShot and not KEY.canForwardFlick(root,SHOT.flickBackDirection,beforeQ) then directShot=true end
 if not directShot and KEY.inNoFlickBox(character,root) and not KEY.safeInsideFlick(root,SHOT.flickBackDirection,beforeQ,opposingGoal(character)) then directShot=true end
 if not directShot then
 local method=nil
 if not UIS:GetFocusedTextBox() and type(keypress)=="function" and type(keyrelease)=="function" and pcall(keypress,0x51) then
  method="flick-q-executor"
 elseif keyDownViaVim(BINDS.flick) then
  method="virtual"
 end
 local ref=BINDS.flick
 KEY.flickMethod,KEY.flickInputRef,KEY.flickKeyEnum=method,ref,ref
 if not method then
  finishShotVisual();SHOT.nextShot=os.clock()+1
  warn("[Autoplay] Flick input unavailable.")
  return
 end
 KEY.flickHeld=true
 didFlick=true
 KEY.lastFlickAt=os.clock()
 -- Recorded input: Q down 0.117s, jump 1.017s after Q down.
 task.wait(0.117)
 releaseFlick()
 task.wait(0.900)
 if not valid() then return end
 SHOT.shotPhase="jump"
 KEY.contestJump(humanoid,true,0.108)
 -- Recorded shot begins 0.068s after jump; movement and sprint continue.
 task.wait(0.068)
 if not valid() then return end
 end
end
-- Against an aggressive keeper, shoot after landing instead of jumping into the shot.
if directShot and not (useLob and plan.keeperMiss) and KEY.keeperAggressive(root,buildSnapshot(character,root)) then
 local deadline=os.clock()+0.8
 while valid() and humanoid.FloorMaterial==Enum.Material.Air and os.clock()<deadline do task.wait() end
 if not valid() then return end
 local owner,_,known=ballInfo()
 if humanoid.FloorMaterial==Enum.Material.Air or (known and owner~=player.UserId) then
  finishShotVisual();SHOT.nextShot=os.clock()+0.15;return
 end
end
if not KEY.shotZoneForPlan(character,root,plan) then if plan.keeperMiss then KEY.lobNote("outside shooting angle") end;finishShotVisual();SHOT.nextShot=os.clock()+0.15;return end
-- Recheck goal coverage for every shot, not just plans labeled open-goal.
do
 local liveGoal=opposingGoal(character)
 if not liveGoal then finishShotVisual();SHOT.nextShot=os.clock()+0.15;return end
 local covered=KEY.enemyGoalOccupied(character,liveGoal)
 local shotDistance=flat(liveGoal-root.Position).Magnitude
 if not plan.commandShot and ((plan.keeperOpening and (shotDistance>100 or not KEY.keeperOpening(root,liveGoal,buildSnapshot(character,root))))
  or (plan.openTop and (covered or shotDistance>KEY.emptyGoalShotRange(character)))
  or (covered and not plan.keeperMiss and not plan.keeperOpening and shotDistance>KEY.coveredGoalShotRange(character))) then
  finishShotVisual();SHOT.nextShot=os.clock()+0.15;return
 end
end
if useLob and type(env.GoalSnipe)=="table"then KEY.lobPowerRestore={instance=env.GoalSnipe,value=env.GoalSnipe.powerOn}env.GoalSnipe.powerOn=false end if useCurve and not plan.outsideKeeperCurve then SHOT.curveSawL,SHOT.curveSawO,SHOT.curveMoves,SHOT.curveLogging=false,false,0,true if type(env.GoalSnipe)=="table"then KEY.curveSnapRestore={instance=env.GoalSnipe,value=env.GoalSnipe.snapOn}env.GoalSnipe.snapOn=false end local camera=workspace.CurrentCamera local goalCenter=character and opposingGoal(character)if camera and goalCenter and SHOT.shotAimTarget then local targetScreen=camera:WorldToViewportPoint(SHOT.shotAimTarget)local centerScreen=camera:WorldToViewportPoint(goalCenter)SHOT.curveDirection=targetScreen.X>=centerScreen.X and 1 or-1 end local cMethod,cRef if plan.outsideKeeperCurve then cMethod=keyDownRaw(BINDS.curve);cRef=BINDS.curve else cMethod,cRef=pressHold(INPUT_ACTIONS.curve,BINDS.curve,nil) end KEY.curveMethod,KEY.curveInputRef,KEY.curveKey=cMethod,cRef,cRef if not cMethod then finishShotVisual()UI.playButton.Text="Auto: curve key unavailable"SHOT.nextShot=os.clock()+1 return end KEY.curveHeld=true task.wait(0.05)if not valid()then return end end SHOT.shotIsLob=useLob SHOT.ignoreAutoOUntil=os.clock()+1 local shotActions=useLob and INPUT_ACTIONS.lob or INPUT_ACTIONS.shot
if plan.keeperMiss then
 local liveSnap=buildSnapshot(character,root)
 updateKeeperMemory(liveSnap,goalFrame)
 local stillDiving=false
 for _,enemy in ipairs(liveSnap.opponents) do
  local memo=KEY.recentMissedDive
  local recentMiss=useLob and memo and memo.character==character and memo.keeper==enemy.player
   and os.clock()<memo.expires and flat(enemy.pos-root.Position).Magnitude>=1.5
  if enemy.player==plan.keeperActor and enemy.keeper and (enemy.diving or (enemy.recentDive and enemy.diveAge<0.85) or recentMiss) then stillDiving=true;break end
 end
 if not stillDiving or not KEY.fakeTapLaneClear(character,root,plan.point,liveSnap,plan.keeperActor,true,useLob) then
  KEY.lobNote(not stillDiving and "dive no longer detected" or "shot lane blocked")
  finishShotVisual();SHOT.nextShot=os.clock()+0.15;return
 end
end
local fallbackKey=useLob and BINDS.lob or BINDS.kick
local client
if useLob then client=getModule("Client.Gameplay.Actions.Pass","HandleInputBegan") else client=getShootClient() end
local method,ref
if useLob then
 KEY.lobHeldClient=client
 method=keyDownRaw(BINDS.lob)
 if method then ref=BINDS.lob else method,ref=pressHold(shotActions,fallbackKey,client) end
else method,ref=pressShootHold(client) end
KEY.shotMethod,KEY.shotInputRef,KEY.shotKeyEnum=method,ref,ref
if not method then
 if useLob then UI.playButton.Text="Auto: M LOB INPUT UNAVAILABLE";warn("[Autoplay] Could not send the M lob input.") end
 finishShotVisual();SHOT.nextShot=os.clock()+1;return
end
if useLob and plan.keeperMiss then KEY.lobNote("M pressed");print("[Autoplay] Sending M lob after missed dive.") end
-- Use a stable offset behind the character during the whole charge.
local viewDirection=flat(goalFrame.Position-root.Position)
if viewDirection.Magnitude>0.1 then
 SHOT.shotCameraOffset=Vector3.new(0,5,0)-viewDirection.Unit*10
 local camera=workspace.CurrentCamera
 local eye=root.Position+SHOT.shotCameraOffset
 if camera and SHOT.previewCenter and (SHOT.previewCenter-eye).Magnitude>0.1 then
  camera.CFrame=CFrame.lookAt(eye,SHOT.previewCenter)
 end
end
KEY.shotHeld=true
SHOT.shotPhase="charge"
SHOT.shotStarted=os.clock()
if useCurve and plan.outsideKeeperCurve then
 -- Start the shot first, then hold L while the mouse turns.
 SHOT.curveSawL,SHOT.curveSawO,SHOT.curveMoves,SHOT.curveLogging=false,false,0,true
 if type(env.GoalSnipe)=="table" then
  KEY.curveSnapRestore={instance=env.GoalSnipe,value=env.GoalSnipe.snapOn}
  env.GoalSnipe.snapOn=false
 end
 RunService.Heartbeat:Wait()
 if not valid() then return end
 local method=keyDownRaw(BINDS.curve)
 if method then
  KEY.curveMethod=method;KEY.curveInputRef=BINDS.curve;KEY.curveKey=BINDS.curve;KEY.curveHeld=true
 else
  -- Keep the already-started shot even when L cannot be injected.
  useCurve=false;SHOT.shotIsCurve=false;SHOT.outsideKeeperCurve=false
  plan.outsideKeeperCurve=false
  UI.playButton.Text="Auto: CURVE UNAVAILABLE"
 end
end
if useCurve then SHOT.curveSweepUntil=SHOT.shotStarted+0.3 if plan.outsideKeeperCurve and plan.curveSide then local camera=workspace.CurrentCamera local worldRight=flat(goalFrame.RightVector) local screenRight=camera and flat(camera.CFrame.RightVector) if screenRight and worldRight.Magnitude>0.1 and screenRight.Magnitude>0.1 then SHOT.curveDirection=plan.curveSide*worldRight.Unit:Dot(screenRight.Unit)>=0 and 1 or -1 end end end
local shotCore=getModule("Modules.Actions.Shoot")
local kickConstants=shotCore and shotCore.Constants and shotCore.Constants.Kick or {}
local maxCharge=tonumber(kickConstants.MaximumChargeSeconds) or 0.4
local aimLock=tonumber(kickConstants.AimLockSeconds) or 0.1
local upper=math.max(0.22,math.min(0.36,maxCharge-0.04))
-- On longer open-goal shots, use more of the game's available charge if supported.
if plan.openTop and flat(SHOT.shotAimTarget-root.Position).Magnitude>TUNE.ShotRange then
 upper=math.max(upper,math.min(TUNE.Power.max,maxCharge-0.04))
end
local holdTime
if useLob then
 holdTime=KEY.lobHoldForDistance(flat(SHOT.shotAimTarget-root.Position).Magnitude)
else
 holdTime=math.clamp(plan.hold or holdForDistance(flat(SHOT.shotAimTarget-root.Position).Magnitude,plan.mode),math.min(0.26,upper),upper)
 -- Regular shots charge fully; calibration keeps its requested sample holds.
 if not calibration.active then holdTime=math.max(0.05,maxCharge) end
end
-- Settle the final aim with enough time for the game's aim lock and a render frame.
local snapLead=math.min(math.max(0.18,aimLock+0.09),math.max(0.04,holdTime-0.10))
SHOT.shotSpinTime=math.max(0.05,holdTime-snapLead)
local function confirmCharge(timeout)
 if not client or type(client.IsCharging)~="function" then return nil end
 local seen=false
 local deadline=os.clock()+timeout
 repeat
  if not valid() then return nil end
  local ok,value=pcall(client.IsCharging)
  if ok and type(value)=="boolean" then
   seen=true
   if value then return true end
  end
  task.wait()
 until os.clock()>=deadline
 if seen then return false end
 return nil
end
local confirmed=nil
confirmed=confirmCharge(0.10)
if not valid() then return end
if confirmed==false and method~="controls" then
 -- If key injection did not begin a charge, try the game's own input once.
 env.FrostSweepAim=nil
 releaseMouse()
 if useLob then KEY.lobHeldClient=client end
 local controlInput=tryControlsAction(client,shotActions,true)
 if controlInput then
  method,ref="controls",controlInput
  KEY.shotMethod,KEY.shotInputRef,KEY.shotKeyEnum=method,ref,fallbackKey
  KEY.shotHeld=true
  SHOT.shotStarted=os.clock()
  env.FrostSweepAim=SHOT.previewCenter
  confirmed=confirmCharge(0.10)
 end
end
if not valid() then return end
if confirmed==false then
 finishShotVisual()
 SHOT.nextShot=os.clock()+1
 if useLob then KEY.lobNote("M did not charge") end
 UI.playButton.Text=useLob and "Auto: M lob did not charge" or "Auto: shot did not charge"
 warn(useLob and "[Autoplay] M lob did not begin charging." or "[Autoplay] Shoot input did not begin charging.")
 return
end
-- The preview moves center -> opposite side, then remains on the final side.
task.wait(math.max(0,SHOT.shotStarted+SHOT.shotSpinTime-os.clock()))
if not valid() then return end
-- If the net became covered while charging, cancel the open-goal attempt when
-- the game's charge-cancel method is available. Do not fire a stale open shot.
if (plan.openTop or plan.keeperOpening) and client and type(client.CancelCharge)=="function" then
 local liveGoal=opposingGoal(character)
 local blocked=not liveGoal or (plan.keeperOpening and (flat(liveGoal-root.Position).Magnitude>100
  or not KEY.keeperOpening(root,liveGoal,buildSnapshot(character,root))))
  or (plan.openTop and KEY.enemyGoalOccupied(character,liveGoal))
 if blocked then
  local canceled,result=pcall(client.CancelCharge)
  if canceled and result~=false then
   finishShotVisual();SHOT.nextShot=os.clock()+0.15;return
  end
 end
end
SHOT.shotFinalizing=true
SHOT.shotPhase="snap"
-- Re-evaluate the corner just before the final snap if the keeper moved.
if not plan.outsideKeeperCurve and not plan.keeperMiss then unloweredShotTarget=KEY.aimAwayFromKeeper(character,unloweredShotTarget,plan.openTop) or unloweredShotTarget end
SHOT.shotAimTarget=KEY.lowerLongRangeAim(character,root,unloweredShotTarget,goalFrame,goalSize)
if env.FrostHacks and env.FrostHacks.magnet then SHOT.shotAimTarget=env.FrostHacks.magnet(goalFrame,goalSize,SHOT.shotAimTarget) end
env.FrostSweepAim=nil
env.FrostShotTarget=SHOT.shotAimTarget
plan.point=SHOT.shotAimTarget
-- Apply the final camera direction immediately; do not wait for the next render callback.
do
 local camera=workspace.CurrentCamera
 if camera and root.Parent and SHOT.shotAimTarget then
  local eye=SHOT.shotCameraOffset and root.Position+SHOT.shotCameraOffset or camera.CFrame.Position
  if (SHOT.shotAimTarget-eye).Magnitude>0.1 then
   camera.CFrame=CFrame.lookAt(eye,SHOT.shotAimTarget)
  end
  if SHOT.shotCameraFov then camera.FieldOfView=SHOT.shotCameraFov end
 end
end
SHOT.shotSnapUntil=os.clock()+0.4
local releaseAt=SHOT.shotStarted+holdTime
local cLead=math.min(0.06,snapLead*0.5)
task.wait(math.max(0,releaseAt-cLead-os.clock()))
if not valid() then return end
if fakeEligible and (KEY.fakeStreak or 0)<2 and client and type(client.CancelCharge)=="function"
 and not KEY.nearbyFieldDefender(root,buildSnapshot(character,root),25)
 and ((KEY.realShotStreak or 0)>=(didFlick and 1 or 3) or math.random()<(didFlick and 0.70 or 0.35)) then
 local fakeSnap=buildSnapshot(character,root)
 updateKeeperMemory(fakeSnap,goalFrame)
 local fakeKeeper=nil
 for _,opponent in ipairs(fakeSnap.opponents) do
  if opponent.keeper and opponent.root and not opponent.diving then fakeKeeper=opponent;break end
 end
 if fakeKeeper then
  -- Hold the preview on the final goal target until just before release.
  env.FrostSweepAim=nil
  env.FrostShotTarget=SHOT.shotAimTarget
  SHOT.shotPhase="snap"
  task.wait(math.max(0,releaseAt-0.025-os.clock()))
  if not valid() then return end
  local owner,_,known=ballInfo()
  if known and owner~=player.UserId then finishShotVisual();SHOT.nextShot=os.clock()+0.15;return end
  local currentCamera=workspace.CurrentCamera
  if currentCamera and SHOT.shotAimTarget then
   local eye=SHOT.shotCameraOffset and root.Position+SHOT.shotCameraOffset or currentCamera.CFrame.Position
   if (SHOT.shotAimTarget-eye).Magnitude>0.1 then currentCamera.CFrame=CFrame.lookAt(eye,SHOT.shotAimTarget) end
  end
  local stillCharging=true
  if type(client.IsCharging)=="function" then
   local ok,current=pcall(client.IsCharging)
   if ok and type(current)=="boolean" then stillCharging=current end
  end
  if stillCharging then
   local canceled,cancelResult=pcall(client.CancelCharge)
   if canceled and cancelResult~=false then
     local fakeTime=os.clock()
     KEY.fakeStreak=(KEY.fakeStreak or 0)+1
     KEY.realShotStreak=0
     KEY.fakeStarted=fakeTime
     KEY.fakeKeeperOrigin=fakeKeeper.root and fakeKeeper.root.Position or nil
     -- Record the preview's actual goal side at the instant of the fake.
     local fakedLocal=SHOT.shotAimTarget and goalFrame:PointToObjectSpace(SHOT.shotAimTarget)
     if fakedLocal and math.abs(fakedLocal.X)>0.01 then
      KEY.fakeAimSide=fakedLocal.X>0 and 1 or -1
     else
      KEY.fakeAimSide=nil
     end
     KEY.fakeKeeper=fakeKeeper.player
     KEY.fakePassOnlyUntil=nil
     KEY.keeperDiveLobPending=nil
     KEY.fakeFollowUntil=fakeTime+3
     SHOT.nextShot=fakeTime+0.08
     finishShotVisual()
     UI.playButton.Text="Auto: SHOT FAKE"
     return
   end
  end
 end
end
local cMethod=not useLob and keyDownRaw(BINDS.kickPrep) or nil
if cMethod then task.delay(cLead+0.05,function() keyUpMethod(cMethod,BINDS.kickPrep) end) end
task.wait(math.max(0,releaseAt-os.clock()))
if not valid() then return end

env.FrostShotTarget=SHOT.shotAimTarget
plan.point=SHOT.shotAimTarget
do local currentCamera=workspace.CurrentCamera
 if currentCamera and SHOT.shotAimTarget then
  local eye=SHOT.shotCameraOffset and root.Position+SHOT.shotCameraOffset or currentCamera.CFrame.Position
  if (SHOT.shotAimTarget-eye).Magnitude>0.1 then currentCamera.CFrame=CFrame.lookAt(eye,SHOT.shotAimTarget) end
 end
end
KEY.matchShots.count=(KEY.matchShots.count or 0)+1 KEY.fakeStreak=0 KEY.realShotStreak=(KEY.realShotStreak or 0)+1 KEY.fakeFollowUntil=nil KEY.fakePassOnlyUntil=nil KEY.fakeKeeper=nil KEY.fakeAimSide=nil KEY.fakeKeeperOrigin=nil SHOT.shotProtocolUntil=os.clock()+0.4 releaseMouse()local finishedTarget=SHOT.shotAimTarget lastShot={point=plan.point,time=os.clock(),mode=plan.mode,cornerIndex=plan.cornerIndex or 0}task.delay(0.6,function()if env.FrostShotTarget==finishedTarget then env.FrostShotTarget=nil end end)SHOT.nextShot=os.clock()+1.15 finishShotVisual() if not useLob and KEY.afterShotRetreat then KEY.afterShotRetreat(character,root) end end)return true end local cameraBindName="IllegalPanelShotCamera"
RunService:BindToRenderStep(cameraBindName,Enum.RenderPriority.Camera.Value+2,function()
 if not alive or not playing or not SHOT.chargingShot then return end
 if SHOT.shotPhase~="charge" and SHOT.shotPhase~="snap" then return end
 if SHOT.shotPhase=="charge" and SHOT.shotIsCurve and KEY.curveHeld and os.clock()<SHOT.curveSweepUntil then
  local moved=false
  if type(mousemoverel)=="function" then moved=pcall(mousemoverel,SHOT.curveDirection*4,0) end
  if not moved and vimOk and vim then pcall(function()local pos=UIS:GetMouseLocation() vim:SendMouseMoveEvent(pos.X+SHOT.curveDirection*4,pos.Y,game) end) end
 end
 local camera=workspace.CurrentCamera
 local character=player.Character
 local root=character and character:FindFirstChild("HumanoidRootPart")
 if not camera or not root then return end
 local eye=SHOT.shotCameraOffset and root.Position+SHOT.shotCameraOffset or camera.CFrame.Position
 local target=SHOT.shotAimTarget
 if SHOT.missedKeeperShot and target then
  env.FrostSweepAim=target
  if SHOT.shotCameraFov then camera.FieldOfView=SHOT.shotCameraFov end
  if (target-eye).Magnitude>0.1 then camera.CFrame=CFrame.lookAt(eye,target) end
  return
 end
 if SHOT.outsideKeeperCurve and target and (target-eye).Magnitude>0.1 then
  local aim=CFrame.lookAt(eye,target)
  if SHOT.shotPhase=="charge" then
   local elapsed=os.clock()-SHOT.shotStarted
   local progress=math.clamp(elapsed/math.max(SHOT.shotSpinTime or 0,0.05),0,1)
   aim=aim*CFrame.Angles(0,SHOT.curveDirection*math.rad(8)*progress,0)
  end
  camera.CFrame=aim
  env.FrostSweepAim=target
  return
 end
 if SHOT.shotPhase=="charge" then
  -- Original ballistic camera during charge, then snap to final aim.
  local elapsed=os.clock()-SHOT.shotStarted
  local duration=math.max(SHOT.shotSpinTime or 0,0.05)
  local progress=math.clamp(elapsed/duration,0,1)
  if progress<1 then
   local t=os.clock()/2.5
   -- Run the ballistic camera at 40% speed without changing shot timing.
   local a1,a2=t*31.0,t*23.0
   local base=root.Position+Vector3.new(0,3,0)
   local orbit=Vector3.new(
    math.cos(a1)*(9+5*math.noise(t*19.0,1.3)),
    math.sin(a2)*7+2,
    math.sin(a1*1.37)*(9+5*math.noise(t*17.0,5.1))
   )
   local crazyEye=base+orbit
   local dir=Vector3.new(
    math.noise(t*67.3,0.11),
    math.noise(t*71.9,3.37)*1.5,
    math.noise(t*63.1,7.77)
   )
   -- Preserve the original random heading and add near-vertical sweeps.
   local horizontal=Vector3.new(dir.X,0,dir.Z)
   if horizontal.Magnitude<0.001 then horizontal=Vector3.new(1,0,0) end
   horizontal=horizontal.Unit
   local pitch=math.rad(86)*math.sin(progress*4*math.pi/2.5)
   dir=Vector3.new(horizontal.X*math.cos(pitch),math.sin(pitch),horizontal.Z*math.cos(pitch))
   camera.CFrame=CFrame.lookAt(crazyEye,crazyEye+dir*40)*CFrame.Angles(0,0,t*71.0)
   camera.FieldOfView=math.clamp((SHOT.shotCameraFov or 70)+38*math.abs(math.noise(t*43.0,2.2)),20,120)
   env.FrostSweepAim=root.Position+dir*300
   return
  end
  if progress<0.20 then target=SHOT.previewCenter else target=SHOT.oppositeAimTarget end
  env.FrostSweepAim=target
 else
  env.FrostSweepAim=nil
 end
 if SHOT.shotCameraFov then camera.FieldOfView=SHOT.shotCameraFov end
 if not target then return end
 if (target-eye).Magnitude>0.1 then camera.CFrame=CFrame.lookAt(eye,target) end
end)
-- Track the match ball only during the active goalkeeper role.
KEY.updateKeeperBallCamera=function()
 if KEY.externalGK and KEY.externalGK.setShotActive then KEY.externalGK.setShotActive(SHOT.chargingShot) end
 -- Ball lock is an explicit state so spinbot and other commands cannot silently
 -- leave the keeper looking away. It defaults on and can be toggled in chat.
 if UI.ballLock==false then
  KEY.gkCameraTarget=nil
  if not alive or not playing or not UI.autoGK or SHOT.chargingShot or KEY.shotHeld
   or KEY.teamPassPending or UIS:GetFocusedTextBox() then return end
  local char=player.Character
  local root=char and char:FindFirstChild("HumanoidRootPart")
  local roleOK,isKeeper=pcall(KEY.activeGoalkeeperRole)
  if not root or not roleOK or not isKeeper then return end
  local got,owner,_,known=pcall(ballInfo)
  if got and known and owner==player.UserId then return end
  local own=ownGoalPoint(char)
  local goal=opposingGoal(char)
  local camera=workspace.CurrentCamera
  local axis=own and goal and flat(goal-own)
  if camera and axis and axis.Magnitude>1 then
   local eye=camera.CFrame.Position
   camera.CFrame=CFrame.lookAt(eye,eye+axis.Unit*100)
  end
  return
 end
 if not alive or not playing or SHOT.chargingShot or KEY.shotHeld or KEY.teamPassPending
  or UIS:GetFocusedTextBox() then KEY.gkCameraTarget=nil;return end
 local character=player.Character
 local root=character and character:FindFirstChild("HumanoidRootPart")
 if not root then KEY.gkCameraTarget=nil;return end
 local roleOK,isKeeper=pcall(KEY.activeGoalkeeperRole)
 if not roleOK or not isKeeper then KEY.gkCameraTarget=nil;return end
 if KEY.gkCameraCharacter~=character then
  KEY.gkCameraCharacter=character
  KEY.gkCameraTarget=nil
  KEY.gkCameraNext=0
 end
 local now=os.clock()
 if now>=(KEY.gkCameraNext or 0) then
  KEY.gkCameraNext=now+0.05
  KEY.gkCameraTarget=nil
  local ok,owner,position,known=pcall(ballInfo)
  if ok and known and owner~=player.UserId and typeof(position)=="Vector3" then
   local attrOK,inHands=pcall(function()return character:GetAttribute("GoalkeeperCarryBallHigh")end)
   if not (attrOK and inHands==true and (position-root.Position).Magnitude<7) then
    KEY.gkCameraTarget=position
   end
  end
 end
 local target=KEY.gkCameraTarget
 if not target then return end
 -- Release promptly if the keeper catches the ball between position updates.
 local attrOK,inHands=pcall(function()return character:GetAttribute("GoalkeeperCarryBallHigh")end)
 if attrOK and inHands==true and (target-root.Position).Magnitude<7 then
  KEY.gkCameraTarget=nil;return
 end
 if renderer and type(renderer.GetOwnedUserId)=="function" then
  local ok,owner=pcall(renderer.GetOwnedUserId)
  if ok and owner==player.UserId then
   KEY.gkCameraTarget=nil;return
  end
 end
 local camera=workspace.CurrentCamera
 if camera and (target-camera.CFrame.Position).Magnitude>0.5 then
  camera.CFrame=CFrame.lookAt(camera.CFrame.Position,target)
 end
end
KEY.fieldCameraBind="IllegalPanelFieldGoalCamera"
RunService:UnbindFromRenderStep(KEY.fieldCameraBind)
KEY.gkCameraBind="IllegalPanelGKBallCamera"
RunService:UnbindFromRenderStep(KEY.gkCameraBind)
RunService:BindToRenderStep(KEY.gkCameraBind,Enum.RenderPriority.Camera.Value+1,function()
 if alive and playing then pcall(KEY.updateKeeperBallCamera) end
end)

local deadBallUntil=0 local deadBallReason=""local function goalVolumeContains(ball)for _,side in ipairs({"Team1","Team2"})do local goal=goalPart(side)if goal then local cf,size if goal:IsA("BasePart")then cf,size=goal.CFrame,goal.Size elseif goal:IsA("Model")then local ok,c,s=pcall(goal.GetBoundingBox,goal);if ok then cf,size=c,s end end if cf and size then local p=cf:PointToObjectSpace(ball)if math.abs(p.X)<=size.X*0.5+1.5 and math.abs(p.Y)<=size.Y*0.5+1.5 and math.abs(p.Z)<=size.Z*0.5+4 then return true end end end end return false end local function detectDeadBall(ball,owner)
 local now=os.clock()
 if moduleUsable(matchSettings)then
  for _,fnName in ipairs({"IsRoundActive","IsPlaying","IsMatchActive","IsGameActive"})do
   if type(matchSettings[fnName])=="function"then local ok,res=pcall(matchSettings[fnName])if ok and res==false then deadBallUntil,deadBallReason=now+0.3,"MATCH STATE"return true,"MATCH STATE"end end
  end
  for _,fnName in ipairs({"GetMatchState","GetRoundState","GetState"})do
   if type(matchSettings[fnName])=="function"then local ok,res=pcall(matchSettings[fnName])if ok and type(res)=="string"then local low=res:lower()if low:find("goal",1,true)or low:find("celebrat",1,true)or low:find("kickoff",1,true)or low:find("ended",1,true)or low:find("halftime",1,true)then local reason="STATE "..res deadBallUntil,deadBallReason=now+0.3,reason return true,reason end end end
  end
 end
 for _,scope in ipairs({workspace,player})do
  for _,attr in ipairs({"Celebrating","IsCelebrating","GoalScored"})do local ok,v=pcall(function()return scope:GetAttribute(attr)end)if ok and v==true then deadBallUntil,deadBallReason=now+0.3,"CELEBRATION"return true,"CELEBRATION"end end
 end
 if not ball then return true,"NO BALL"end
 if ball and (owner==nil or owner==0) then
  if goalVolumeContains(ball)then deadBallUntil,deadBallReason=now+0.3,"GOAL"return true,"GOAL"end
  if now<deadBallUntil then return true,deadBallReason end
 end
 return false
end
local function keeperTarget(character,root,ball,owner,ballVel,ownPos,snap,goal)
 local ballPos=ball or root.Position
 local toBall=flat(ballPos-ownPos)
 local ballDist=toBall.Magnitude
 local axis=goal and flat(goal-ownPos)
 axis=axis and axis.Magnitude>1 and axis.Unit or Vector3.new(0,0,1)
 local lateral=Vector3.new(-axis.Z,0,axis.X)
 local myDist=flat(ballPos-root.Position).Magnitude
 local nearestOpponentToBall=math.huge
 for _,item in ipairs(snap.opponents)do nearestOpponentToBall=math.min(nearestOpponentToBall,flat(item.pos-ballPos).Magnitude)end
 local carrierThreat=false
 if owner and owner~=player.UserId then
  for _,item in ipairs(snap.opponents or {})do
   if item.player and item.player.UserId==owner then
    local fromGoal=flat(item.pos-ownPos)
    local carrierDepth=(item.pos-ownPos):Dot(axis)
    carrierThreat=fromGoal.Magnitude<=34 and carrierDepth>-6 and carrierDepth<36
    break
   end
  end
 end
 local canRush=cfg.gkRush and ballDist<=TUNE.GK.rushRange
  and(owner==player.UserId or nearestOpponentToBall>=myDist-1.5 or carrierThreat)
 if canRush then return Vector3.new(ballPos.X,root.Position.Y,ballPos.Z),"KEEPER: RUSH"end
 local bv=ballVel and flat(ballVel)or Vector3.zero
 local approach=bv:Dot(axis)
 local lateralVelocity=bv:Dot(lateral)
 local depth=(ballPos-ownPos):Dot(axis)
 local lateralOffset=(ballPos-ownPos):Dot(lateral)
 local goalWidth=18
 -- Track a direct shot even when it was passed softly. The old -4 threshold
 -- ignored slow approaches before the keeper had time to move.
 if approach<-1 and owner==nil then
  local timeToLine=(ownPos-ballPos):Dot(axis)/approach
  if timeToLine>0 and timeToLine<2.2 then
   local crossing=ballPos+bv*math.clamp(timeToLine,0.12,2.2)
   local predictedLateral=(crossing-ownPos):Dot(lateral)
   local clamped=math.clamp(predictedLateral,-goalWidth*0.88,goalWidth*0.88)
   local spot=ownPos+axis*TUNE.GK.lineOffset+lateral*clamped
   return Vector3.new(spot.X,root.Position.Y,spot.Z),"KEEPER: TRACK"
  end
 end
 -- Side and diagonal passes can have very little goal-line velocity. Keep a
 -- small lead on the ball and move into the lane instead of waiting for it.
 local sidePass=owner==nil and ballDist<55 and depth>-8 and depth<38
  and bv.Magnitude>=1.2 and math.abs(lateralVelocity)>=0.6
 if sidePass then
  local lead=math.clamp(ballDist/math.max(bv.Magnitude,2)*0.12,0.18,0.65)
  local predicted=ballPos+bv*lead
  local predictedLateral=math.clamp((predicted-ownPos):Dot(lateral),-goalWidth*0.86,goalWidth*0.86)
  local spot=ownPos+axis*TUNE.GK.lineOffset+lateral*predictedLateral
  return Vector3.new(spot.X,root.Position.Y,spot.Z),"KEEPER: SIDE TRACK"
 end
 -- A soft pass may already be nearly stopped; keep the keeper slightly
 -- aligned with its lateral lane without sending them all the way to a post.
 if owner==nil and ballDist<42 and depth>-8 and depth<32 and math.abs(lateralOffset)>4 then
  local aligned=math.clamp(lateralOffset*0.72,-goalWidth*0.76,goalWidth*0.76)
  local spot=ownPos+axis*TUNE.GK.lineOffset+lateral*aligned
  return Vector3.new(spot.X,root.Position.Y,spot.Z),"KEEPER: SOFT TRACK"
 end
 local ballLateral=lateralOffset
 if math.abs(ballLateral)>goalWidth*0.85 then
  local postOffset=math.clamp(ballLateral,-goalWidth,goalWidth)*TUNE.GK.nearPost
  local spot=ownPos+axis*TUNE.GK.lineOffset+lateral*postOffset
  return Vector3.new(spot.X,root.Position.Y,spot.Z),"KEEPER: NEAR POST"
 end
 if ballDist>0.5 then
  local guard=ownPos+toBall.Unit*math.clamp(ballDist*0.14,3,TUNE.GK.maxOffset)
  return Vector3.new(guard.X,root.Position.Y,guard.Z),"KEEPER"
 end
 return nil,"KEEPER"
end
local debugInfo={mode="",state="",clearance=nil,required=nil,heldFor=0,flickSafe=nil,ownKeeperSafe=nil,plan=nil,note=""}local function updateDebugOverlay()if not cfg.debug then if UI.debugLabel.Text~=""then UI.debugLabel.Text=""end return end local lines={}table.insert(lines,"state: "..tostring(currentState).."  reason: "..tostring(stateReason))table.insert(lines,"mode: "..tostring(debugInfo.mode))table.insert(lines,"clearance: "..(debugInfo.clearance and string.format("%.2f",debugInfo.clearance)or"-").." / req "..(debugInfo.required and string.format("%.2f",debugInfo.required)or"-"))table.insert(lines,"heldFor: "..string.format("%.2f",debugInfo.heldFor or 0).."s  flickSafe: "..tostring(debugInfo.flickSafe))table.insert(lines,"ownKeeperSafe: "..tostring(debugInfo.ownKeeperSafe))if debugInfo.plan then table.insert(lines,"plan: "..debugInfo.plan.mode.." p="..string.format("%.2f",debugInfo.plan.probability).." flight="..string.format("%.2f",debugInfo.plan.flight))end table.insert(lines,"power: "..string.format("%.0f+%.0f*h",powerModel.s0,powerModel.s1)..(powerModel.calibrated and" (cal)"or" (def)"))if debugInfo.note and debugInfo.note~=""then table.insert(lines,debugInfo.note)end UI.debugLabel.Text=table.concat(lines,"\n")end local teamNextPass,teamNextCall,teamNextSave,teamPassUntil,teamDiveUntil=0,0,0,0,0
local teamHeld={}
local function teamRelease(name)
 local held=teamHeld[name]
 if not held then return end
 teamHeld[name]=nil
 if held.method=="executor" then pcall(keyrelease,held.code)
 elseif held.method=="virtual" and vimOk and vim then
  pcall(function() vim:SendKeyEvent(false,held.key,false,game) end)
 end
end
local function teamTap(name,code,key,duration)
 if UIS:GetFocusedTextBox() or teamHeld[name] then return false end
 local method
 if type(keypress)=="function" and type(keyrelease)=="function" then
  local ok=pcall(keypress,code)
  if ok then method="executor" end
 end
 if not method and vimOk and vim then
  local ok=pcall(function() vim:SendKeyEvent(true,key,false,game) end)
  if ok then method="virtual" end
 end
 if not method then return false end
 local held={method=method,code=code,key=key}
 teamHeld[name]=held
 task.delay(duration,function() if teamHeld[name]==held then teamRelease(name) end end)
 return true
end
-- Check that the ball is moving toward the bot and can pass close to it.
KEY.offBallIncoming=function(root,ball,velocity)
 if not root or typeof(ball)~="Vector3" or typeof(velocity)~="Vector3" then return false end
 local toBot=flat(root.Position-ball)
 local ballVelocity=flat(velocity)
 if ballVelocity.Magnitude<2 then return false end
 if toBot.Magnitude<1 then return true end
 if ballVelocity:Dot(toBot.Unit)<1 then return false end
 local relative=ballVelocity-flat(root.AssemblyLinearVelocity)
 local speed2=relative:Dot(relative)
 if speed2<0.01 then return false end
 local time=toBot:Dot(relative)/speed2
 if time<0 then return false end
 return (toBot-relative*time).Magnitude<=12
end
-- Require a recent teammate release, a loose ball, and an incoming path.
KEY.teammatePassIncoming=function(root,owner,ball,velocity)
 if owner~=nil and owner~=0 then return false end
 local last=KEY.lastBallOwner
 local released=KEY.lastBallOwnerAt
 if not last or last==0 or last==player.UserId or type(released)~="number"
  or os.clock()-released>3 or os.clock()<released or KEY.lastFlickPassAt==released then return false end
 local source=KEY.resolveBallActor(last)
 return source~=nil and source~=player and sameTeam(source)
  and KEY.offBallIncoming(root,ball,velocity)
end
-- Check all nearby characters, even when their team has not been identified.
-- This runs immediately before the automatic flick input.
KEY.offBallFlickSafe=function(root,snap,direction)
 if not root or not snap or type(snap.opponents)~="table" then return false end
 local function tooClose(pos,velocity)
  if typeof(pos)~="Vector3" then return false end
  local offset=flat(pos-root.Position)
  if offset.Magnitude<=20 then return true end
  local otherVelocity=typeof(velocity)=="Vector3" and flat(velocity) or Vector3.zero
  local relative=flat(otherVelocity-root.AssemblyLinearVelocity)
  if (offset+relative*0.35).Magnitude<=20 then return true end
  -- Test the planned flick's whole path, not just today's position or a
  -- short extrapolation of current running velocity.
  if typeof(direction)=="Vector3" and flat(direction).Magnitude>0.1 then
   local flickDirection=flat(direction).Unit
   for _,t in ipairs({0.20,0.40,0.60,0.80}) do
    local travel=math.min(TUNE.FlickReach,20*t)
    local selfPoint=root.Position+flickDirection*travel
    local otherPoint=pos+otherVelocity*t
    if flat(selfPoint-otherPoint).Magnitude<12 then return true end
   end
  end
  return false
 end
 for _,group in ipairs({snap.players or {},snap.opponents}) do
  for _,item in ipairs(group) do
   if tooClose(item.pos,item.flatVel) then return false end
  end
 end
 local function closeCharacter(model)
  if not model or model==player.Character then return false end
  local hrp=model:FindFirstChild("HumanoidRootPart")
  local hum=model:FindFirstChildOfClass("Humanoid")
  return hrp and hum and hum.Health>0 and tooClose(hrp.Position,hrp.AssemblyLinearVelocity)
 end
 for _,other in ipairs(Players:GetPlayers()) do
  if other~=player and closeCharacter(other.Character) then return false end
 end
 if KEY.matchNPCs then
  for _,model in ipairs(KEY.matchNPCs()) do
   if closeCharacter(model) then return false end
  end
 end
 return true
end
-- Keep one direction for the initial flick rather than restoring the old move
-- or immediately steering toward a new prediction.
KEY.commitOffBallFlick=function(character,direction,now)
 if not character or typeof(direction)~="Vector3" or flat(direction).Magnitude<0.1 then return false end
 KEY.flickCommitCharacter=character
 KEY.flickCommitDirection=flat(direction).Unit
 KEY.flickCommitUntil=now+0.40
 setMove(character,KEY.flickCommitDirection)
 return true
end
-- Tap Q only while the ball is moving toward the bot.
KEY.offBallFlickTick=function()
 local now=os.clock()
 local held=teamHeld.offBallFlick~=nil
 if not alive or not playing or cfg.dryRun then
  if held then teamRelease("offBallFlick") end
  return
 end
 if not held and now<(KEY.nextOffBallFlick or 0) then return end
 local owner,ball,known,velocity=ballInfo()
 local character=player.Character
 local root=character and character:FindFirstChild("HumanoidRootPart")
 if held then
  -- Let the scheduled key-up finish, unless the ball is already picked up.
  if not known or owner==player.UserId then teamRelease("offBallFlick") end
  return
 end
 if not known or not KEY.teammatePassIncoming(root,owner,ball,velocity) then return end
 if KEY.flickHeld or SHOT.chargingShot or KEY.shotHeld
  or UIS:GetFocusedTextBox() or UIS:IsKeyDown(BINDS.flick) then return end
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 if not humanoid or humanoid.Health<=0 then return end
 local manual=UIS:IsKeyDown(Enum.KeyCode.W) or UIS:IsKeyDown(Enum.KeyCode.A)
  or UIS:IsKeyDown(Enum.KeyCode.S) or UIS:IsKeyDown(Enum.KeyCode.D)
 if manual or KEY.inKeeperMode() or KEY.defensiveSlideQueued or KEY.stationaryJumpPending
  or now<(KEY.ballSlideUntil or 0) then return end
 local snap=buildSnapshot(character,root)
 if not KEY.offBallFlickSafe(root,snap) then return end
 local direction=KEY.ownedMove and flat(KEY.ownedMove) or flat(velocity)
 if direction.Magnitude<0.1 then direction=flat(velocity) end
 if direction.Magnitude<0.1 then return end
 direction=direction.Unit
 -- A defender may be clear now but directly in the intended flick lane.
 local liveSnap=buildSnapshot(character,root)
 if not KEY.offBallFlickSafe(root,liveSnap,direction) then return end
 setMove(character,direction)
 if teamTap("offBallFlick",0x51,BINDS.flick,0.02) then
  KEY.commitOffBallFlick(character,direction,now)
  KEY.lastFlickPassAt=KEY.lastBallOwnerAt
  KEY.flickChaseCharacter=character
  KEY.flickChaseUntil=now+1.5
  KEY.nextOffBallFlick=now+0.05
 else
  KEY.nextOffBallFlick=now+0.05
 end
end
-- Jump and flick for a reachable airborne loose ball while continuing to run.
KEY.airBallFlickTick=function()
 local now=os.clock()
 if not alive or not playing or cfg.dryRun or now<(KEY.nextAirBallJump or 0)
  or now<(KEY.nextPickupJump or 0) or KEY.inKeeperMode() or KEY.faceoffActiveUntil
  or KEY.defensiveSlideQueued or KEY.stationaryJumpPending or now<(KEY.ballSlideUntil or 0)
  or SHOT.chargingShot or KEY.shotHeld or KEY.jumpHeld or KEY.flickHeld or teamHeld.offBallFlick
  or UIS:GetFocusedTextBox() or UIS:IsKeyDown(BINDS.flick)
  or UIS:IsKeyDown(Enum.KeyCode.W) or UIS:IsKeyDown(Enum.KeyCode.A)
  or UIS:IsKeyDown(Enum.KeyCode.S) or UIS:IsKeyDown(Enum.KeyCode.D) then return end
 local character=player.Character
 local root=character and character:FindFirstChild("HumanoidRootPart")
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 local owner,ball,known,velocity=ballInfo()
 if not root or not humanoid or humanoid.Health<=0 or humanoid.FloorMaterial==Enum.Material.Air
  or not known or (owner~=nil and owner~=0) or typeof(ball)~="Vector3"
  or typeof(velocity)~="Vector3" or detectDeadBall(ball,owner)
  or not KEY.teammatePassIncoming(root,owner,ball,velocity) then return end
 local height=ball.Y-root.Position.Y
 local offset=flat(ball-root.Position)
 if height<1.8 or height>9 or offset.Magnitude>14 then return end
 local relative=flat(velocity-root.AssemblyLinearVelocity)
 local speed2=relative:Dot(relative)
 local arrival=speed2>1 and math.clamp(-offset:Dot(relative)/speed2,0,0.45) or 0
 local closest=(offset+relative*arrival).Magnitude
 if closest>6.5 or (offset.Magnitude>7 and arrival<=0) then return end
 local snap=buildSnapshot(character,root)
 local point=KEY.predictLooseBall(character,root,humanoid,ball,velocity,snap,now) or ball
 local run=flat(point-root.Position)
 if run.Magnitude<0.5 then run=KEY.ownedMove and flat(KEY.ownedMove) or flat(velocity) end
 if run.Magnitude<0.5 then return end
 if KEY.startPickupAirJump(character,root,humanoid,run.Unit,false) then
  KEY.nextAirBallJump=now+1.2
  if KEY.offBallFlickSafe(root,buildSnapshot(character,root),run.Unit) and teamTap("offBallFlick",0x51,BINDS.flick,0.02) then
   KEY.commitOffBallFlick(character,run.Unit,now)
   KEY.lastFlickPassAt=KEY.lastBallOwnerAt
   KEY.flickChaseCharacter=character
   KEY.flickChaseUntil=now+1.5
   KEY.nextOffBallFlick=now+0.05
  end
 end
end
-- Slide toward the ball late, then steer toward a hittable opponent or into space.
KEY.cancelBallSlide=function()
 if KEY.stationaryJumpPending then KEY.stationaryJumpPending=nil;KEY.releaseJump() end
 KEY.ballSlideToken=(KEY.ballSlideToken or 0)+1
 KEY.ballSlideUntil=0
 KEY.looseMoveUntil=0
 KEY.looseMoveDirection=nil
 KEY.defensiveSlideTarget=nil
 teamRelease("looseContest")
end
-- Pick a reachable opponent based on the slide's remaining travel and hit window.
KEY.slideTarget=function(root,ball)
 if not root then return nil end
 local elapsed=math.max(0,os.clock()-SHOT.lastTackle)
 local window=IS_Slide.ready and math.clamp(IS_Slide.delay+IS_Slide.active-elapsed,0,0.40) or 0.40
 local radius=math.clamp((IS_BoxHalf or 0)+2,4,9)
 local best,bestPoint,bestScore=nil,nil,-math.huge
 for _,other in ipairs(Players:GetPlayers()) do
  if other~=player and isOpponent(other) and not opponentDodging(other) then
   local c=other.Character
   local r=c and c:FindFirstChild("HumanoidRootPart")
   local h=c and c:FindFirstChildOfClass("Humanoid")
   if r and h and h.Health>0 then
    local immune=false
    for _,name in ipairs({"Invulnerable","IsInvulnerable","Immune","HitImmune","ImmuneToTackles"}) do
     if c:GetAttribute(name)==true or other:GetAttribute(name)==true then immune=true;break end
    end
    if not immune then
     local vel=flat(r.AssemblyLinearVelocity)
     if vel.Magnitude>28 then vel=vel.Unit*28 end
     for _,t in ipairs({0,0.10,0.22,0.40}) do
      if t<=window+0.001 then
       local point=r.Position+vel*t
       local gap=flat(point-root.Position).Magnitude
       local travel=IS_Slide.ready and math.max(0,IS_TravelAt(elapsed+t)-IS_TravelAt(elapsed)) or 18*t
       local shortfall=gap-travel-radius
       if math.abs(point.Y-root.Position.Y)<=7 and shortfall<=1 then
        local score=-shortfall-t*4
        if score>bestScore then best,bestPoint,bestScore=other,point,score end
       end
      end
     end
    end
   end
  end
 end
 return best,bestPoint
end

-- For an even race or an opponent just behind, aim the slide through that opponent.
KEY.raceActorRoot=function(actor)
 if not actor then return nil end
 local model
 if actor:IsA("Player") then
  if not isOpponent(actor) or opponentDodging(actor) or isGoalkeeper(actor) then return nil end
  model=actor.Character
 elseif actor:IsA("Model") then
  model=actor
  local mine=player.Character and teamName(player.Character)
  local theirs=KEY.npcTeam(model)
  if not mine or not theirs or mine==theirs then return nil end
  if moduleUsable(matchSettings,"IsGoalkeeperCharacter") then
   local ok,keeper=pcall(matchSettings.IsGoalkeeperCharacter,model)
   if ok and keeper then return nil end
  end
  for _,attribute in ipairs({"Dribbling","Dodging","IsDodging","IsDribbling","ActiveGoalkeeper"}) do
   if model:GetAttribute(attribute)==true then return nil end
  end
  local shared=getModule("Modules.Actions.Dodge")
  if shared and type(shared.IsDribbling)=="function" then
   local ok,dribbling=pcall(shared.IsDribbling,model)
   if ok and dribbling then return nil end
  end
 else return nil end
 local r=model and model:FindFirstChild("HumanoidRootPart")
 local h=model and model:FindFirstChildOfClass("Humanoid")
 if not model or not model:IsDescendantOf(workspace) or not r or not h or h.Health<=0 then return nil end
 for _,attribute in ipairs({"Invulnerable","IsInvulnerable","Immune","HitImmune","ImmuneToTackles"}) do
  if model:GetAttribute(attribute)==true or actor:GetAttribute(attribute)==true then return nil end
 end
 return r
end
KEY.findRaceOpponent=function(root,ball)
 if not root or typeof(ball)~="Vector3" then return nil end
 local toBall=flat(ball-root.Position)
 local mine=toBall.Magnitude
 if mine<0.1 or mine>16 then return nil end
 local best,bestDistance=nil,math.huge
 local function consider(actor)
  local r=KEY.raceActorRoot(actor)
  if not r or math.abs(r.Position.Y-root.Position.Y)>6 then return end
  local toEnemy=flat(r.Position-root.Position)
  local enemyToBall=flat(r.Position-ball).Magnitude
  local distance=toEnemy.Magnitude
  local approachingBall=enemyToBall<3 or (enemyToBall>0.1
   and flat(r.AssemblyLinearVelocity):Dot(flat(ball-r.Position).Unit)>0.5)
  if enemyToBall<=mine+5 and distance<=12
   and (approachingBall or distance<=7)
   and (distance<7 or toEnemy.Unit:Dot(toBall.Unit)>0.15) and distance<bestDistance then
   best,bestDistance=actor,distance
  end
 end
 for _,other in ipairs(Players:GetPlayers()) do if other~=player then consider(other) end end
 for _,model in ipairs(KEY.matchNPCs()) do consider(model) end
 return best
end

-- After a pickup, favor a genuinely nearby, hittable opposing player.
KEY.nearHittableActor=function(root)
 if not root then return nil,nil end
 local best,bestRoot,bestDistance=nil,nil,7
 local function consider(actor)
  local r=KEY.raceActorRoot(actor)
  if not r or math.abs(r.Position.Y-root.Position.Y)>6 then return end
  local predicted=r.Position+flat(r.AssemblyLinearVelocity)*0.12
  local d=flat(predicted-root.Position).Magnitude
  if d<bestDistance then best,bestRoot,bestDistance=actor,r,d end
 end
 for _,other in ipairs(Players:GetPlayers()) do if other~=player then consider(other) end end
 for _,model in ipairs(KEY.matchNPCs()) do consider(model) end
 return best,bestRoot
end
KEY.slideEscape=function(character,root)
 local away=Vector3.zero
 local enemies={}
 local ignored={character}
 for _,other in ipairs(Players:GetPlayers()) do
  local c=other.Character
  if c then table.insert(ignored,c) end
  if other~=player and isOpponent(other) then
   local r=c and c:FindFirstChild("HumanoidRootPart")
   local h=c and c:FindFirstChildOfClass("Humanoid")
   if r and h and h.Health>0 then
    table.insert(enemies,r)
    local offset=flat(root.Position-r.Position)
    local d=offset.Magnitude
    if d>0.1 and d<45 then away+=offset.Unit*(45-d) end
   end
  end
 end
 local mine=teamName(character)
 for _,model in ipairs(KEY.matchNPCs()) do
  local r=model:FindFirstChild("HumanoidRootPart")
  local h=model:FindFirstChildOfClass("Humanoid")
  local team=KEY.npcTeam(model)
  if model:IsDescendantOf(workspace) and r and h and h.Health>0 and mine and team and team~=mine then
   table.insert(ignored,model)
   table.insert(enemies,r)
   local offset=flat(root.Position-r.Position)
   local d=offset.Magnitude
   if d>0.1 and d<45 then away+=offset.Unit*(45-d) end
  end
 end
 local goal=opposingGoal(character)
 local base=away.Magnitude>0.1 and away.Unit or (goal and flat(goal-root.Position) or flat(root.CFrame.LookVector))
 if base.Magnitude<0.1 then return nil end
 base=base.Unit
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Exclude
 params.FilterDescendantsInstances=ignored
 local best,bestScore=nil,-math.huge
 for _,angle in ipairs({0,0.55,-0.55,1.10,-1.10,1.65,-1.65,math.pi}) do
  local candidate=CFrame.Angles(0,angle,0):VectorToWorldSpace(base)
  local future=root.Position+candidate*10
  local nearest=45
  for _,enemy in ipairs(enemies) do nearest=math.min(nearest,flat(future-enemy.Position).Magnitude) end
  local score=nearest+candidate:Dot(base)*2
  local wall=workspace:Raycast(root.Position,candidate*10,params)
  if wall and wall.Instance:IsA("BasePart") and wall.Instance.CanCollide and math.abs(wall.Normal.Y)<0.5 then score-=80 end
  if score>bestScore then best,bestScore=candidate,score end
 end
 return best
end
-- Yield a loose ball only when a teammate is clearly first and no enemy is closer.
KEY.teammateHasClearClaim=function(root,ball)
 if not root or typeof(ball)~="Vector3" then return false end
 local mine=flat(root.Position-ball).Magnitude
 local nearestEnemy=math.huge
 for _,other in ipairs(Players:GetPlayers()) do
  if other~=player and isOpponent(other) and other.Character then
   local r=other.Character:FindFirstChild("HumanoidRootPart")
   local h=other.Character:FindFirstChildOfClass("Humanoid")
   if r and h and h.Health>0 then nearestEnemy=math.min(nearestEnemy,flat(r.Position-ball).Magnitude) end
  end
 end
 -- Include opposing NPCs before deciding whether any teammate is first.
 local npcs=KEY.matchNPCs()
 local ownTeam=player.Character and teamName(player.Character)
 for _,model in ipairs(npcs) do
  local theirs=KEY.npcTeam(model)
  local r=model:FindFirstChild("HumanoidRootPart")
  local h=model:FindFirstChildOfClass("Humanoid")
  if ownTeam and theirs and theirs~=ownTeam and r and h and h.Health>0 then
   nearestEnemy=math.min(nearestEnemy,flat(r.Position-ball).Magnitude)
  end
 end
 local function teammateFirst(r)
  if not r then return false end
  local offset=flat(ball-r.Position)
  local distance=offset.Magnitude
  local approach=distance>0.1 and flat(r.AssemblyLinearVelocity):Dot(offset.Unit) or 0
  return distance+4<mine and nearestEnemy>distance+3 and (distance<4 or approach>1.5)
 end
 for _,other in ipairs(Players:GetPlayers()) do
  if other~=player and sameTeam(other) and other.Character and not isGoalkeeper(other) then
   local r=other.Character:FindFirstChild("HumanoidRootPart")
   local h=other.Character:FindFirstChildOfClass("Humanoid")
   if r and h and h.Health>0 and teammateFirst(r) then return true end
  end
 end
 for _,model in ipairs(npcs) do
  local r=model:FindFirstChild("HumanoidRootPart")
  local h=model:FindFirstChildOfClass("Humanoid")
  if ownTeam and KEY.npcTeam(model)==ownTeam and r and h and h.Health>0
   and not isGoalkeeper(model) and teammateFirst(r) then return true end
 end
 return false
end
KEY.beginBallSlide=function(character,root)
 if not alive or not playing or cfg.dryRun or not root or not root.Parent
  or KEY.inKeeperMode() or os.clock()<(KEY.nextLooseContest or 0)
  or os.clock()-SHOT.lastTackle<1.2 then return false end
 local owner,ball,known,velocity=ballInfo()
 if not known or (owner~=nil and owner~=0) or not ball
  or detectDeadBall(ball,owner) or KEY.teammateHasClearClaim(root,ball) then return false end
 local toBall=flat(ball-root.Position)
 if toBall.Magnitude<0.1 then return false end
 KEY.cancelBallSlide()
 local token=KEY.ballSlideToken
 local now=os.clock()
 KEY.nextLooseContest=now+1.2
 KEY.ballSlideUntil=now+0.95
 local ballVelocity=typeof(velocity)=="Vector3" and flat(velocity) or Vector3.zero
 local initial=toBall+ballVelocity*0.08
 if initial.Magnitude<0.1 then initial=toBall end
 KEY.looseMoveDirection=initial.Unit
 KEY.looseMoveUntil=now+0.95
 setMove(character,KEY.looseMoveDirection)
 -- Trigger E immediately, before the next physics frame can claim the ball.
 if not teamTap("looseContest",0x45,BINDS.tackle,0.12) then
  KEY.nextLooseContest=now+0.15
  KEY.cancelBallSlide()
  UI.playButton.Text="Auto: SLIDE INPUT FAILED"
  return false
 end
 SHOT.lastTackle=now
 task.spawn(function()
  local deadline=os.clock()+0.85
  local contact=false
  while alive and playing and player.Character==character and root.Parent
   and token==KEY.ballSlideToken and not KEY.inKeeperMode() and os.clock()<deadline do
   local currentOwner,currentBall,available,currentVelocity=ballInfo()
   if not available or not currentBall or detectDeadBall(currentBall,currentOwner) then break end
   local holder=KEY.resolveBallActor(currentOwner)
   if currentOwner~=nil and currentOwner~=0 and currentOwner~=player.UserId
    and (not holder or not isOpponent(holder)) then break end
   local delta=flat(currentBall-root.Position)
   if currentOwner==player.UserId or delta.Magnitude<=4 then contact=true end
   local direction=nil
   if contact then
    -- Hittable opponents exclude teammates, dodging players and goalkeepers.
    local _,enemyRoot=KEY.nearHittableActor(root)
    local enemyOffset=enemyRoot and flat(enemyRoot.Position-root.Position) or nil
    if enemyOffset and enemyOffset.Magnitude>0.1 then
     direction=enemyOffset.Unit
    elseif enemyRoot then
     direction=KEY.looseMoveDirection
    else
     direction=KEY.slideEscape(character,root)
    end
   elseif delta.Magnitude>0.1 then
    local moving=typeof(currentVelocity)=="Vector3" and flat(currentVelocity) or Vector3.zero
    local intercept=delta+moving*0.08
    direction=intercept.Magnitude>0.1 and intercept.Unit or delta.Unit
   end
   if direction then
    KEY.looseMoveDirection=direction
    KEY.looseMoveUntil=deadline
    setMove(character,direction)
   end
   RunService.Heartbeat:Wait()
  end
  if token==KEY.ballSlideToken then KEY.cancelBallSlide();lastMove=0 end
 end)
 return true
end
-- Retreat toward our half only after a real shot releases the ball.
KEY.cancelShotRetreat=function()
 KEY.postShotToken=(KEY.postShotToken or 0)+1
 KEY.postShotUntil=0
 KEY.postShotDirection=nil
 teamRelease("shotRetreat")
end
KEY.afterShotRetreat=function(character,root)
 KEY.cancelShotRetreat()
 local token=KEY.postShotToken
 task.spawn(function()
  local deadline=os.clock()+0.45
  local owner,ball,known
  repeat
   RunService.Heartbeat:Wait()
   if not alive or not playing or token~=KEY.postShotToken or player.Character~=character
    or not root.Parent or KEY.inKeeperMode() then return end
   owner,ball,known=ballInfo()
   if known and owner~=player.UserId and ball then break end
  until os.clock()>=deadline
  if not known or owner==player.UserId or not ball then return end
  if detectDeadBall(ball,owner) then return end
  local own=ownGoalPoint(character)
  local enemy=opposingGoal(character)
  local retreat=own and flat(own-root.Position) or (enemy and flat(root.Position-enemy))
  if not retreat or retreat.Magnitude<0.1 then return end
  retreat=retreat.Unit
  KEY.postShotDirection=retreat
  KEY.postShotUntil=os.clock()+0.40
  setMove(character,retreat)
  RunService.Heartbeat:Wait()
  if not alive or not playing or token~=KEY.postShotToken or player.Character~=character
   or KEY.inKeeperMode() then return end
  local ownerNow,ballNow,knownNow=ballInfo()
  if not knownNow or ownerNow==player.UserId or not ballNow or detectDeadBall(ballNow,ownerNow) then
   KEY.postShotUntil=0
   KEY.postShotDirection=nil
   return
  end
  if teamTap("shotRetreat",0x45,BINDS.tackle,0.12) then SHOT.lastTackle=os.clock() end
 end)
end
-- Pass into an open goal only from a reasonable range with a clear lane.
KEY.cancelGoalPass=function()
 local restore=KEY.goalPassAimRestore
 if restore and env.GoalSnipe==restore.instance and restore.instance.on==false then
  restore.instance.on=restore.value
 end
 KEY.goalPassAimRestore=nil
 KEY.goalPassToken=(KEY.goalPassToken or 0)+1
 KEY.missedTapPending=nil
 if KEY.releaseFakePass then KEY.releaseFakePass() end
 teamRelease("goalPass")
 RunService:UnbindFromRenderStep("IllegalOpenGoalPass")
end
KEY.goalPassClear=function(character,root,goal,snap,aim,downKeeper)
 if not root or not goal or not snap or not KEY.frontShotZone(character,root) then return false end
 -- The player snapshot omits NPC keepers, so recheck the goal before passing into it.
 if KEY.enemyGoalOccupied(character,goal,downKeeper) then return false end
 if not moduleUsable(matchSettings,"IsGoalkeeperCharacter") then
  matchSettings=getModule("Modules.Gameplay.MatchSettings","IsGoalkeeperCharacter")
 end
 if not moduleUsable(matchSettings,"IsGoalkeeperCharacter") then return false end
 local lane=flat((aim or goal)-root.Position)
 local distance=lane.Magnitude
 if distance<(downKeeper and 3 or 8) or distance>40 then return false end
 -- Conservative estimate: a ground pass travels around 60 studs/sec,
 -- while an opponent can move about 20 studs/sec plus reach.
 for _,other in ipairs(snap.players) do
  if not other.teammate then
   local isKeeper=other.keeper or (IS_Slide.isKeeper and IS_Slide.isKeeper(other.player))
   local down=downKeeper and other.player==downKeeper
   local reach=down and 5 or (isKeeper and 7 or 4.5)
   for step=0,8 do
    local fraction=step/8
    local time=0.20+distance*fraction/60
    local ballPoint=flat(root.Position)+lane*fraction
    local projected=flat(other.pos+(other.flatVel or Vector3.zero)*math.min(time,down and 0.10 or 0.20))
    -- A committed dive still blocks the pass if the body lies in the lane.
    local possibleReach=down and reach or reach+20*math.max(0,time-0.12)
    if (ballPoint-projected).Magnitude<=possibleReach then return false end
   end
  end
 end
 -- The snapshot covers players; check AI opponents along the lane as well.
 local mine=teamName(character)
 for _,model in ipairs(KEY.matchNPCs()) do
  local npcRoot=model:FindFirstChild("HumanoidRootPart")
  local hum=model:FindFirstChildOfClass("Humanoid")
  local team=KEY.npcTeam(model)
  if model:IsDescendantOf(workspace) and npcRoot and hum and hum.Health>0
   and (not mine or not team or team~=mine) then
   local npcVelocity=flat(npcRoot.AssemblyLinearVelocity)
   for step=0,8 do
    local fraction=step/8
    local time=0.20+distance*fraction/60
    local ballPoint=flat(root.Position)+lane*fraction
    local projected=flat(npcRoot.Position+npcVelocity*math.min(time,0.20))
    local possibleReach=4.5+20*math.max(0,time-0.12)
    if (ballPoint-projected).Magnitude<=possibleReach then return false end
   end
  end
 end
 return true
end
KEY.tryOpenGoalPass=function(character,root,goal,goalFrame,goalSize,snap)
 if cfg.dryRun or not alive or not playing or SHOT.chargingShot or KEY.shotHeld
  or os.clock()-lastShot.time<0.75
  or os.clock()<teamNextPass or os.clock()<(KEY.nextGoalPass or 0)
  or os.clock()-lastDodge<0.15 or not goalFrame or not goalSize then return false end
 local middle=(goalFrame*CFrame.new(0,-goalSize.Y*0.35,0)).Position
 local aim=KEY.aimAwayFromKeeper(character,middle) or middle
 if not KEY.goalPassClear(character,root,goal,snap,aim) or not workspace.CurrentCamera then return false end
 KEY.cancelGoalPass()
 local token=KEY.goalPassToken
 KEY.nextGoalPass=os.clock()+1.5
 teamPassUntil=os.clock()+0.55
 RunService:BindToRenderStep("IllegalOpenGoalPass",Enum.RenderPriority.Camera.Value+10,function()
  if not alive or not playing or token~=KEY.goalPassToken or player.Character~=character then return end
  local camera=workspace.CurrentCamera
  if camera and (aim-camera.CFrame.Position).Magnitude>0.1 then
   camera.CFrame=CFrame.lookAt(camera.CFrame.Position,aim)
  end
 end)
 task.spawn(function()
  RunService.RenderStepped:Wait()
  if token~=KEY.goalPassToken then return end
  local owner,_,known=ballInfo()
  local liveSnap=buildSnapshot(character,root)
  aim=KEY.aimAwayFromKeeper(character,aim) or aim
  if not alive or not playing or player.Character~=character or not known or owner~=player.UserId
   or not KEY.goalPassClear(character,root,goal,liveSnap,aim) then
   teamPassUntil=0
   KEY.cancelGoalPass()
   return
  end
  local camera=workspace.CurrentCamera
  if not camera or (aim-camera.CFrame.Position).Magnitude<=0.1 then
   teamPassUntil=0
   KEY.cancelGoalPass()
   return
  end
  camera.CFrame=CFrame.lookAt(camera.CFrame.Position,aim)
  if not teamTap("goalPass",0x4E,BINDS.pass,0.20) then
   teamPassUntil=0
   KEY.cancelGoalPass()
   return
  end
  task.wait(0.22)
  if token~=KEY.goalPassToken then return end
  KEY.matchShots.count=(KEY.matchShots.count or 0)+1
  teamNextPass=os.clock()+2
  KEY.cancelGoalPass()
 end)
 return true
end

-- Immediately take a short pass into the net if a fake drew the keeper into
-- a dive and neither that keeper nor another opponent blocks the path.
KEY.fakeKeeperDiving=function(keeper)
 if not keeper or not isOpponent(keeper) then return false end
 local c=KEY.actorCharacter(keeper)
 local r=c and c:FindFirstChild("HumanoidRootPart")
 local h=c and c:FindFirstChildOfClass("Humanoid")
 if not r or not h or h.Health<=0 then return false end
 local dive=getModule("Modules.Actions.GoalkeeperDive")
 if dive and type(dive.IsDiveConstraintActive)=="function" then
  local ok,active=pcall(dive.IsDiveConstraintActive,r)
  if ok and active then return true end
 end
 for _,obj in ipairs({keeper,c}) do
  for _,name in ipairs({"Diving","IsDiving"}) do
   if obj:GetAttribute(name)==true then return true end
  end
 end
 local animator=h:FindFirstChildOfClass("Animator")
 if animator then
  local ok,tracks=pcall(animator.GetPlayingAnimationTracks,animator)
  if ok then
   for _,track in ipairs(tracks) do
    local animation=track.Animation
    local name=((animation and animation.Name or "").." "..(track.Name or "")):lower()
    local asset=animation and tostring(animation.AnimationId):match("%d+")
    if name:find("dive",1,true) then return true end
    if asset and dive then
     for _,list in ipairs({dive.AnimationIds or {},dive.CaughtAnimationIds or {}}) do
      for _,id in pairs(list) do if tostring(id)==asset then return true end end
     end
    end
   end
  end
 end
 return false
end
-- Detect committed airborne keeper dives and airborne slides aimed at the carrier.
IS_Slide.airDiveRecords=setmetatable({},{__mode="k"})
IS_Slide.airDiveDanger=function(root,serverNow)
 local chosen,best=nil,math.huge
 local function consider(actor,character)
  if not actor or not character or not isOpponent(actor) then return end
  local enemy=character:FindFirstChild("HumanoidRootPart")
  local hum=character:FindFirstChildOfClass("Humanoid")
  if not enemy or not hum or hum.Health<=0 then return end
  local offset=flat(enemy.Position-root.Position)
  local gap=offset.Magnitude
  if gap>24 then return end
  local airborne=hum.FloorMaterial==Enum.Material.Air or enemy.Position.Y-root.Position.Y>1
  if not airborne then return end
  local attack=attacks[actor]
  -- Playing animation tracks can keep refreshing seen after their hit window.
  -- Check when the slide started too, so an old track cannot become a new
  -- airborne attack or consume a dodge long after the slide ended.
  local slideAge=attack and type(attack.started)=="number" and serverNow-attack.started or math.huge
  local duration=IS_Slide.ready and IS_Slide.total or 0.75
  local maxAge=math.min(0.85,math.max(0.1,(tonumber(duration) or 0.75)+0.06))
  local slideActive=attack and attack.kind=="slide" and type(attack.seen)=="number"
   and serverNow-attack.seen<0.8 and slideAge>=-0.06 and slideAge<=maxAge
  -- Some jump-slides have a live slide state before their attack event arrives.
  if not slideActive and slide and type(slide.GetSlidingUntil)=="function" then
   local ok,untilTime=pcall(slide.GetSlidingUntil,character)
   slideActive=ok and type(untilTime)=="number" and untilTime>serverNow
  end
  local keeperDive=IS_Slide.isKeeper and IS_Slide.isKeeper(actor) and KEY.fakeKeeperDiving(actor)
  if not slideActive and not keeperDive then return end
  local record=IS_Slide.airDiveRecords[actor]
  if not record or serverNow-(record.lastSeen or 0)>0.35 then
   record={kind="airDive",opponent=actor,root=enemy};IS_Slide.airDiveRecords[actor]=record
  end
  record.lastSeen=serverNow
  local velocity=flat(enemy.AssemblyLinearVelocity-root.AssemblyLinearVelocity)
  -- On a quick reversal, positional samples can lead replicated velocity.
  local sample=IS_Slide.motionSamples and IS_Slide.motionSamples[character]
  if gap>0.05 and sample and sample.velocity and sample.measuredAt
   and serverNow-sample.measuredAt>=0 and serverNow-sample.measuredAt<=0.12 then
   local measured=flat(sample.velocity)
   if measured:Dot(offset.Unit)<velocity:Dot(offset.Unit)-3 then velocity=measured end
  end
  local speed2=velocity:Dot(velocity)
  local closing=offset:Dot(velocity)<0
  local time=speed2>0.01 and math.clamp(-offset:Dot(velocity)/speed2,0,0.6) or 0
  local closest=(offset+velocity*time).Magnitude
  local height=math.abs((enemy.Position.Y-root.Position.Y)+(enemy.AssemblyLinearVelocity.Y-root.AssemblyLinearVelocity.Y)*time)
  if (closing or gap<=4.5) and closest<=4.0 and height<=9 and not record.fired then
   record.seen=serverNow;record.score=time;record.direction=velocity.Magnitude>0.1 and velocity.Unit or flat(enemy.CFrame.LookVector)
   if time<best then chosen,best=record,time end
  end
 end
 for _,other in ipairs(Players:GetPlayers()) do
  if other~=player then consider(other,other.Character) end
 end
 if KEY.matchNPCs then for _,model in ipairs(KEY.matchNPCs()) do consider(model,model) end end
 return chosen
end
-- For a committed dive, test actual lanes instead of treating the whole
-- penalty area as blocked. All other opponents remain obstacles.
KEY.fakeTapLaneClear=function(character,root,aim,snap,keeper,keeperMiss,ignoreMissedKeeper)
 local lane=flat(aim-root.Position)
 local distance=lane.Magnitude
 if distance<(keeperMiss and 0.5 or 3) or distance>(ignoreMissedKeeper and (KEY.lobMaxRange+10) or (keeperMiss and 52 or 45)) then return false end
 local len2=lane:Dot(lane)
 local function blocks(pos,velocity,diving)
  local offset=flat(pos-root.Position)
  -- A committed keeper who has passed behind us and is separating is no
  -- longer between the shooter and the goal.
  local relative=flat(velocity)-flat(root.AssemblyLinearVelocity)
  if keeperMiss and diving and offset:Dot(lane)<-distance and offset:Dot(relative)>=0 then return false end
  local fraction=math.clamp(offset:Dot(lane)/len2,0,1)
  local flight=0.08+distance*fraction/60
  local v=flat(velocity)
  if v.Magnitude>24 then v=v.Unit*24 end
  local projected=flat(pos+v*math.min(flight,diving and 0.42 or 0.20))
  local t=math.clamp((projected-flat(root.Position)):Dot(lane)/len2,0,1)
  local closest=flat(root.Position)+lane*t
  local reach=diving and 4.5 or 4.5+math.min(6,14*flight)
  return (projected-closest).Magnitude<=reach
 end
 for _,item in ipairs(snap.players) do
  if not item.teammate and item.root and item.character and not (ignoreMissedKeeper and item.player==keeper) then
   local h=item.character:FindFirstChildOfClass("Humanoid")
   if h and h.Health>0 and blocks(item.pos,item.flatVel or Vector3.zero,item.player==keeper) then return false end
  end
 end
 local mine=teamName(character)
 for _,model in ipairs(KEY.matchNPCs()) do
  local npcRoot=model:FindFirstChild("HumanoidRootPart")
  local hum=model:FindFirstChildOfClass("Humanoid")
  local team=KEY.npcTeam(model)
  if model:IsDescendantOf(workspace) and npcRoot and hum and hum.Health>0
   and not (snap.byPlayer and snap.byPlayer[model])
   and not (ignoreMissedKeeper and model==keeper)
   and (not mine or not team or team~=mine)
   and blocks(npcRoot.Position,npcRoot.AssemblyLinearVelocity,model==keeper) then return false end
 end
 return true
end
-- Use the keeper's observed position and short-term movement for pass placement.
KEY.passKeeperSide=function(frame,position,velocity)
 local current=frame:PointToObjectSpace(position).X
 local right=flat(frame.RightVector)
 local v=velocity and flat(velocity) or Vector3.zero
 local speed=right.Magnitude>0.1 and v:Dot(right.Unit) or 0
 -- Predict where the keeper will be as a short pass approaches, rather
 -- than committing to the side shown by the fake shot preview.
 local projected=current+math.clamp(speed,-24,24)*0.35
 if math.abs(speed)>=3 and math.abs(projected)<3 then return speed>0 and 1 or -1 end
 if math.abs(projected)>=1.5 then return projected>0 and 1 or -1 end
 if math.abs(current)>=2 then return current>0 and 1 or -1 end
 return nil
end
KEY.fakeKeeperLaneClear=function(root,aim,keeperRoot)
 local lane=flat(aim-root.Position)
 local length2=lane:Dot(lane)
 if length2<0.01 then return false end
 local offset=flat(keeperRoot.Position-root.Position)
 local velocity=flat(keeperRoot.AssemblyLinearVelocity)
 if velocity.Magnitude>24 then velocity=velocity.Unit*24 end
 -- A keeper already behind and separating cannot intercept the forward lane.
 if offset:Dot(lane)<0 and offset.Magnitude>=3 and offset:Dot(velocity-flat(root.AssemblyLinearVelocity))>=0 then return true end
 for _,time in ipairs({0,0.10,0.20,0.35}) do
  local position=offset+velocity*time
  local t=math.clamp(position:Dot(lane)/length2,0,1)
  if (position-lane*t).Magnitude<5.5 then return false end
 end
 return true
end
KEY.fakeTapTarget=function(character,root,goal,frame,size,snap,keeper)
 local item=snap and snap.byPlayer and snap.byPlayer[keeper]
 local dived=KEY.fakeKeeperDiving(keeper) or (item and (item.diving or item.recentDive))
 if not dived or not KEY.frontShotZone(character,root,true) then return nil end
 local keeperCharacter=KEY.actorCharacter(keeper)
 local keeperRoot=keeperCharacter and keeperCharacter:FindFirstChild("HumanoidRootPart")
 if not keeperRoot then return nil end
 -- Use observed keeper position and actual lateral dive motion, not the fake aim.
 local current=frame:PointToObjectSpace(keeperRoot.Position).X
 local right=flat(frame.RightVector)
 local speed=right.Magnitude>0.1 and flat(keeperRoot.AssemblyLinearVelocity):Dot(right.Unit) or 0
 local side=KEY.passKeeperSide(frame,keeperRoot.Position,keeperRoot.AssemblyLinearVelocity)
 -- If still centered, require actual displacement or measured motion.
 if not side and KEY.fakeKeeperOrigin then
  local movement=current-frame:PointToObjectSpace(KEY.fakeKeeperOrigin).X
  if math.abs(movement)>=1.5 then side=movement>0 and 1 or -1 end
 end
 if not side and math.abs(speed)>=3 then side=speed>0 and 1 or -1 end
 if not side then return nil end
 local opposite=-side
 -- Pass only toward the opposite side, and only if the lane is clear.
 for _,offset in ipairs({opposite*0.42,opposite*0.38,opposite*0.34}) do
  local aim=(frame*CFrame.new(size.X*offset,-size.Y*0.35,0)).Position
  if KEY.fakeKeeperLaneClear(root,aim,keeperRoot)
   and KEY.fakeTapLaneClear(character,root,aim,snap,keeper) then return aim end
 end
 return nil
end
-- Prefer the game's Pass action; X and right mouse are fallback inputs.
KEY.releaseFakePass=function()
 local held=KEY.fakePassHeld
 if not held then return end
 KEY.fakePassHeld=nil
 if held.client and held.input then
  tryControlsAction(held.client,{"Pass"},false,held.input)
 elseif held.mouse and type(mouse2release)=="function" then pcall(mouse2release) end
end
KEY.sendFakePassTap=function()
 local client=getModule("Client.Gameplay.Actions.Pass","HandleInputBegan")
 if client and controls and type(controls.CreateInput)=="function" then
  local made,input=pcall(controls.CreateInput,"Pass")
  if made and input then
   if type(input)=="table" and input.UserInputState==nil then
    pcall(function() input.UserInputState=Enum.UserInputState.Begin end)
   end
   local called,result=pcall(client.HandleInputBegan,input,false)
   if called and result~=false then
    local held={client=client,input=input}
    KEY.fakePassHeld=held
    task.delay(0.10,function() if KEY.fakePassHeld==held then KEY.releaseFakePass() end end)
    return true
   end
  end
 end
 if teamTap("goalPass",0x4E,BINDS.pass,0.10) then return true end
 if type(mouse2press)=="function" and type(mouse2release)=="function" then
  local ok=pcall(mouse2press)
  if ok then
   local held={mouse=true}
   KEY.fakePassHeld=held
   task.delay(0.10,function() if KEY.fakePassHeld==held then KEY.releaseFakePass() end end)
   return true
  end
 end
 if type(mouse2click)=="function" then return pcall(mouse2click) end
 return false
end
-- Detect a verified opposing keeper behind or well to the side of the carrier.
KEY.keeperOpening=function(root,goal,snap)
 if not root or not goal or not snap then return false end
 local forward=flat(goal-root.Position)
 if forward.Magnitude<0.1 then return false end
 forward=forward.Unit
 local lateral=Vector3.new(-forward.Z,0,forward.X)
 local found=false
 for _,item in ipairs(snap.opponents or {}) do
  if item.keeper and item.root and item.pos then
   found=true
   local offset=flat(item.pos-root.Position)
   if offset:Dot(forward)>-3 and math.abs(offset:Dot(lateral))<10 then return false end
  end
 end
 return found
end
-- A verified keeper behind the carrier is not an obstacle in front of the pass.
KEY.keeperBehind=function(root,goal,snap,onlyActor)
 if not root or not goal or not snap then return nil end
 local forward=flat(goal-root.Position)
 if forward.Magnitude<0.1 then return nil end
 forward=forward.Unit
 for _,item in ipairs(snap.opponents or {}) do
  if item.keeper and item.root and item.pos and (not onlyActor or item.player==onlyActor)
   and flat(item.pos-root.Position):Dot(forward)<=-3 then return item end
 end
 return nil
end
-- Choose a short, unobstructed pass into the opposing goal.
KEY.closeOpenTapTarget=function(character,root,goal,frame,size,snap,keeperOpening)
 if not character or not root or not goal or not frame or not size or not snap
  or not KEY.frontShotZone(character,root,false) then return nil end
 local distance=flat(goal-root.Position).Magnitude
 if distance<2.5 or distance>(keeperOpening and 45 or 24) then return nil end
 if keeperOpening and not KEY.keeperOpening(root,goal,snap) then return nil end
 local keeperX=nil
 local closestKeeper=math.huge
 for _,item in ipairs(snap.opponents or {}) do
  if item.keeper and item.root and item.pos then
   local gap=flat(item.pos-root.Position).Magnitude
   if gap<10 and not keeperOpening then return nil end
   local goalGap=flat(item.pos-goal).Magnitude
   if goalGap<closestKeeper then
    closestKeeper=goalGap
    keeperX=frame:PointToObjectSpace(item.pos).X
   end
  end
 end
 local side=keeperX and (keeperX>=0 and -1 or 1) or 0
 local choices=side==0 and {0,-0.22,0.22,-0.38,0.38} or {side*0.38,side*0.30,side*0.20,0,-side*0.38}
 local behind=keeperOpening and KEY.keeperBehind(root,goal,snap) or nil
 for _,x in ipairs(choices) do
  local aim=(frame*CFrame.new(size.X*x,-size.Y*0.35,0)).Position
  -- Only exempt the behind keeper if its present/projected body is clear;
  -- all other opponents still undergo the normal lane check.
  if behind and KEY.fakeKeeperLaneClear(root,aim,behind.root)
   and KEY.fakeTapLaneClear(character,root,aim,snap,behind.player,true,true) then return aim end
  if KEY.fakeTapLaneClear(character,root,aim,snap,nil,true) then return aim end
 end
 return nil
end
KEY.tryCloseOpenTap=function(character,root,goal,frame,size,snap,keeperOpening)
 local now=os.clock()
 if cfg.dryRun or not alive or not playing or SHOT.chargingShot or KEY.shotHeld
  or KEY.inKeeperMode() or KEY.teamPassPending or now<teamPassUntil
  or now<(KEY.nextGoalPass or 0) or (not keeperOpening and now<teamNextPass) or now-lastShot.time<0.75
  or now-lastDodge<0.15 or KEY.ownDodgeActive(character) or not workspace.CurrentCamera then return false end
 local aim=KEY.closeOpenTapTarget(character,root,goal,frame,size,snap,keeperOpening)
 if not aim then return false end
 KEY.cancelGoalPass()
 local token=KEY.goalPassToken
 KEY.nextGoalPass=now+0.9
 teamPassUntil=now+0.5
 RunService:BindToRenderStep("IllegalOpenGoalPass",Enum.RenderPriority.Camera.Value+10,function()
  if not alive or not playing or token~=KEY.goalPassToken or player.Character~=character then return end
  local camera=workspace.CurrentCamera
  if camera and (aim-camera.CFrame.Position).Magnitude>0.1 then camera.CFrame=CFrame.lookAt(camera.CFrame.Position,aim) end
 end)
 task.spawn(function()
  RunService.RenderStepped:Wait()
  if token~=KEY.goalPassToken then return end
  local owner,_,known=ballInfo()
  local liveGoal,liveFrame,liveSize=opposingGoal(character)
  local liveSnap=buildSnapshot(character,root)
  if not alive or not playing or player.Character~=character or not known or owner~=player.UserId
   or not liveGoal or flat(liveGoal-goal).Magnitude>1 then
   teamPassUntil=0;KEY.cancelGoalPass();return
  end
  aim=KEY.closeOpenTapTarget(character,root,liveGoal,liveFrame,liveSize,liveSnap,keeperOpening)
  local camera=workspace.CurrentCamera
  if not aim or not camera or (aim-camera.CFrame.Position).Magnitude<=0.1 then
   teamPassUntil=0;KEY.cancelGoalPass();return
  end
  camera.CFrame=CFrame.lookAt(camera.CFrame.Position,aim)
  if not teamTap("goalPass",0x4E,BINDS.pass,0.10) and not KEY.sendFakePassTap() then teamPassUntil=0;KEY.cancelGoalPass();return end
  KEY.matchShots.count=(KEY.matchShots.count or 0)+1
  teamNextPass=os.clock()+2
  task.wait(0.16)
  if token==KEY.goalPassToken then KEY.cancelGoalPass() end
 end)
 return true
end
KEY.fakeShotSettled=function()
 local client=getShootClient()
 if client and type(client.IsCharging)=="function" then
  local ok,charging=pcall(client.IsCharging)
  if ok and charging==true then return false end
 end
 return true
end
KEY.tryFakeTapIn=function(character,root,goal,frame,size,snap)
 local now=os.clock()
 local keeper=KEY.fakeKeeper
 if cfg.dryRun or not alive or not playing or SHOT.chargingShot or KEY.shotHeld
  or now-lastShot.time<0.75
  or KEY.inKeeperMode() or KEY.teamPassPending or now<teamPassUntil
  or now>=(KEY.fakeFollowUntil or 0) or now<(KEY.nextGoalPass or 0)
  or now<(KEY.fakeStarted or 0)+0.18 or not KEY.fakeShotSettled()
  or not goal or not frame or not size or not workspace.CurrentCamera then return false end
 local keeperItem=snap and snap.byPlayer and snap.byPlayer[keeper]
 local diving=KEY.fakeKeeperDiving(keeper) or (keeperItem and (keeperItem.diving or keeperItem.recentDive))
 if not diving then return false end
 local seen=KEY.fakeDiveObservation
 if not seen or seen.keeper~=keeper or seen.fakeStarted~=KEY.fakeStarted then
  seen={keeper=keeper,fakeStarted=KEY.fakeStarted,since=now}
  KEY.fakeDiveObservation=seen
 end
 if now-seen.since<0.12 then return false end
 local aim=KEY.fakeTapTarget(character,root,goal,frame,size,snap,keeper)
 if not aim then return false end
 KEY.cancelGoalPass()
 if type(env.GoalSnipe)=="table" then
  KEY.goalPassAimRestore={instance=env.GoalSnipe,value=env.GoalSnipe.on}
  env.GoalSnipe.on=false
 end
 local token=KEY.goalPassToken
 KEY.nextGoalPass=now+0.4
 teamPassUntil=now+0.6
 RunService:BindToRenderStep("IllegalOpenGoalPass",Enum.RenderPriority.Camera.Value+10,function()
  if not alive or not playing or token~=KEY.goalPassToken or player.Character~=character then return end
  local camera=workspace.CurrentCamera
  if camera and (aim-camera.CFrame.Position).Magnitude>0.1 then camera.CFrame=CFrame.lookAt(camera.CFrame.Position,aim) end
 end)
 task.spawn(function()
  local ok,err=pcall(function()
   RunService.RenderStepped:Wait()
   if token~=KEY.goalPassToken then return end
   if not alive or not playing or player.Character~=character or KEY.inKeeperMode()
    or keeper~=KEY.fakeKeeper or os.clock()>=(KEY.fakeFollowUntil or 0)
    or not KEY.fakeShotSettled() or UIS:GetFocusedTextBox() then return end
   local owner,_,known=ballInfo()
   if not known or owner~=player.UserId then return end
   local liveGoal,liveFrame,liveSize=opposingGoal(character)
   if not liveGoal or not liveFrame or not liveSize then return end
   local liveSnap=buildSnapshot(character,root)
   updateKeeperMemory(liveSnap,liveFrame)
   local liveAim=KEY.fakeTapTarget(character,root,liveGoal,liveFrame,liveSize,liveSnap,keeper)
   if not liveAim then return end
   aim=liveAim
   local camera=workspace.CurrentCamera
   if not camera or (aim-camera.CFrame.Position).Magnitude<=0.1 then return end
   camera.CFrame=CFrame.lookAt(camera.CFrame.Position,aim)
   -- Use one brief pass input, with X or right mouse as fallbacks.
   if not KEY.sendFakePassTap() then return end
   KEY.matchShots.count=(KEY.matchShots.count or 0)+1
   KEY.fakeStreak=0
   KEY.realShotStreak=0
   KEY.fakeFollowUntil=nil
   KEY.fakePassOnlyUntil=nil
   KEY.fakeKeeper=nil
   KEY.fakeAimSide=nil
   KEY.fakeKeeperOrigin=nil
   teamNextPass=os.clock()+2
   task.wait(0.10)
  end)
  if token==KEY.goalPassToken then
   teamPassUntil=0
   KEY.cancelGoalPass()
  end
  if not ok then warn("[Autoplay] Fake tap-in failed: "..tostring(err)) end
 end)
 return true
end
-- Require a continuous clear lane against players and AI characters.
KEY.safeTeamPassLane=function(root,target,receiver,snap,keeperPass)
 local delta=flat(target-root.Position)
 local length=delta.Magnitude
 if length<1 then return false end
 local flight=math.clamp(length/55,0.15,1.2)
 local function blocked(r)
  if not r or not r.Parent then return false end
  local offset=flat(r.Position-root.Position)
  local u=math.clamp(offset:Dot(delta)/(length*length),0,1)
  if u<=0.02 then return false end
  local velocity=flat(r.AssemblyLinearVelocity)
  if velocity.Magnitude>24 then velocity=velocity.Unit*24 end
  local passPoint=delta*u
  local currentGap=(offset-passPoint).Magnitude
  local futureGap=(offset+velocity*(flight*u)-passPoint).Magnitude
  for _,step in ipairs({0.10,0.25,0.40,0.55,0.70,0.85,0.95}) do
   local playerAt=offset+velocity*(flight*step)
   local ballAt=delta*step
   if (playerAt-ballAt).Magnitude<(keeperPass and 5.5 or 7) then return true end
  end
  if u>0.04 and u<0.98 and math.min(currentGap,futureGap)<(keeperPass and 6 or 8) then return true end
  if u>=0.80 and math.min(flat(r.Position-target).Magnitude,flat(r.Position+velocity*flight-target).Magnitude)<(keeperPass and 8 or 10) then return true end
  return false
 end
 for _,item in ipairs(snap.players) do if item.player~=receiver and blocked(item.root) then return false end end
 for _,model in ipairs(KEY.matchNPCs()) do
  local hum=model:FindFirstChildOfClass("Humanoid")
  if model~=receiver and not (snap.byPlayer and snap.byPlayer[model])
   and hum and hum.Health>0 and blocked(model:FindFirstChild("HumanoidRootPart")) then return false end
 end
 return true
end
KEY.friendlyPassReceiver=function(actor)
 if not actor then return false end
 if actor:IsA("Player") then return actor.Character~=nil and sameTeam(actor) end
 if actor:IsA("Model") then
  local mine=player.Character and teamName(player.Character)
  local theirs=KEY.npcTeam(actor)
  local hum=actor:FindFirstChildOfClass("Humanoid")
  return actor:IsDescendantOf(workspace) and mine~=nil and theirs==mine and hum~=nil and hum.Health>0
 end
 return false
end
-- Lead a moving teammate using a bounded estimate of shot travel time.
KEY.predictKeeperReceiver=function(root,mate)
 local velocity=typeof(mate.flatVel)=="Vector3" and flat(mate.flatVel) or Vector3.zero
 -- Some characters report zero assembly velocity while their game-controlled
 -- positions still move. Prefer the game's motion data, then measured travel.
 if velocity.Magnitude<1 and mate.character then
  local motion=getModule("Modules.Characters.CharacterMotion","GetVelocity")
  if motion and type(motion.GetVelocity)=="function" then
   local ok,v=pcall(motion.GetVelocity,mate.character)
   if ok and typeof(v)=="Vector3" and flat(v).Magnitude>=1 then velocity=flat(v) end
  end
 end
 if mate.player then
  KEY.keeperReceiverSamples=KEY.keeperReceiverSamples or setmetatable({},{__mode="k"})
  local now=os.clock()
  local previous=KEY.keeperReceiverSamples[mate.player]
  if not previous or now-previous.time>0.7 then
   KEY.keeperReceiverSamples[mate.player]={position=mate.pos,time=now}
  elseif now-previous.time>=0.045 then
   local measured=flat(mate.pos-previous.position)*(1/(now-previous.time))
   if measured.Magnitude<=40 then previous.velocity=measured else previous.velocity=nil end
   previous.position=mate.pos;previous.time=now
  end
  previous=KEY.keeperReceiverSamples[mate.player]
  if velocity.Magnitude<1 and previous and previous.velocity and now-previous.time<=0.25 then velocity=previous.velocity end
 end
 if velocity.Magnitude>24 then velocity=velocity.Unit*24 end
 local estimatedSpeed=math.clamp(shotSpeedForHold(0.4),40,105)
 local predicted=mate.pos
 for _=1,2 do
  local flight=math.clamp(flat(predicted-root.Position).Magnitude/estimatedSpeed,0.1,1.6)
  local lead=velocity*(flight*0.55)
  if lead.Magnitude>12 then lead=lead.Unit*12 end
  predicted=mate.pos+lead
 end
 return predicted
end
local function teamPassTarget(root,goal,snap,keeperPass,selectedReceiver)
 local toGoal=flat(goal-root.Position)
 if toGoal.Magnitude<0.1 then return nil end
 local nearest=math.huge
 for _,enemy in ipairs(snap.opponents) do nearest=math.min(nearest,enemy.dist) end
 local best,bestPlayer,bestScore
 local candidates={}
 for _,mate in ipairs(snap.teammates) do
  if not selectedReceiver or mate.player==selectedReceiver then table.insert(candidates,mate) end
 end
 for _,model in ipairs(KEY.matchNPCs()) do
  if (not selectedReceiver or model==selectedReceiver) and KEY.friendlyPassReceiver(model) and not snap.byPlayer[model] then
   local r=model:FindFirstChild("HumanoidRootPart")
   if r then
    local keeper=false
    if moduleUsable(matchSettings,"IsGoalkeeperCharacter") then
     local ok,value=pcall(matchSettings.IsGoalkeeperCharacter,model)
     keeper=ok and value==true
    end
    table.insert(candidates,{player=model,pos=r.Position,flatVel=flat(r.AssemblyLinearVelocity),keeper=keeper})
   end
  end
 end
 for _,mate in ipairs(candidates) do
  local predicted=KEY.predictKeeperReceiver(root,mate)
  if env.FrostHacks and env.FrostHacks.on and env.FrostHacks.passBias then predicted=env.FrostHacks.passBias(root,predicted,snap.opponents,mate) or predicted end
  local lane=flat(predicted-root.Position)
  local distance=lane.Magnitude
  if distance>=(keeperPass and 6 or 10) and distance<=(keeperPass and 180 or 90) then
   local progress=toGoal.Magnitude-flat(goal-predicted).Magnitude
   local clearance=math.huge
   local receiverGap=math.huge
   local flight=math.clamp(distance/55,0.15,1.2)
   for _,enemy in ipairs(snap.opponents) do
    local enemyVel=enemy.flatVel or Vector3.zero
    if enemyVel.Magnitude>24 then enemyVel=enemyVel.Unit*24 end
    receiverGap=math.min(receiverGap,flat(enemy.pos+enemyVel*flight-predicted).Magnitude)
    for _,u in ipairs({0,0.25,0.50,0.75,1}) do
     local ballPoint=flat(root.Position)+lane*u
     local enemyPoint=flat(enemy.pos)+enemyVel*(flight*u)
     clearance=math.min(clearance,(enemyPoint-ballPoint).Magnitude)
    end
   end
   if clearance>=(keeperPass and 5.5 or 7) and receiverGap>=(keeperPass and 8 or 10)
      and (keeperPass or progress>0 or (nearest<12 and progress>=-8 and receiverGap>=nearest+5))
      and KEY.safeTeamPassLane(root,predicted,mate.player,snap,keeperPass)
      and (keeperPass or nearest<20 or progress>=18) and not mate.keeper and not (mate.player:IsA("Player") and IS_Slide.isKeeper and IS_Slide.isKeeper(mate.player)) then
    local score=progress+math.min(clearance,25)*0.4+math.min(receiverGap,25)*0.5-distance*0.08
    if not bestScore or score>bestScore then best,bestPlayer,bestScore=predicted,mate.player,score end
   end
  end
 end
 return best,bestPlayer
end
-- Aim at a safe receiver briefly and re-check the lane before sending the pass.
-- Pass to teammates using a controlled shot instead of the pass action.
KEY.cancelTeamPass=function()
 KEY.teamPassToken=(KEY.teamPassToken or 0)+1
 RunService:UnbindFromRenderStep("IllegalTeamPassCamera")
 teamRelease("pass")
 if KEY.teamPassShotOwned then
  KEY.teamPassShotOwned=false
  local client=getShootClient()
  if KEY.shotHeld and client and type(client.CancelCharge)=="function" then pcall(client.CancelCharge) end
  releaseMouse()
 end
 local restore=KEY.teamPassAimRestore
 if restore and env.GoalSnipe==restore.instance and restore.instance.on==false then restore.instance.on=restore.value end
 KEY.teamPassAimRestore=nil
 KEY.teamPassPending=false
 KEY.corePassMeActive=false
 teamPassUntil=0
end
-- Explicit pass: use the requesting authorized player's current position even
-- if the usual distance or passing-lane heuristics reject the pass.
KEY.corePassMeTarget=function(root)
 if not KEY.corePassMe or not root then return nil end
 for _,receiver in ipairs(Players:GetPlayers()) do
  if receiver~=player and receiver.UserId==KEY.corePassMeUserId then
   local character=receiver.Character
   local receiverRoot=character and character:FindFirstChild("HumanoidRootPart")
   local receiverHumanoid=character and character:FindFirstChildOfClass("Humanoid")
   if receiverRoot and receiverHumanoid and receiverHumanoid.Health>0 then
    local velocity=flat(receiverRoot.AssemblyLinearVelocity)
    return KEY.predictKeeperReceiver(root,{pos=receiverRoot.Position,flatVel=velocity,character=character,player=receiver}),receiver
   end
  end
 end
 return nil
end
local function teamTryPass(root,goal,snap,force,forceOwner)
 local ownerPass=forceOwner==true and KEY.corePassMe==true
 if (UI.ego and not ownerPass and not (force and KEY.inKeeperMode())) or cfg.dryRun or KEY.teamPassPending or os.clock()<teamNextPass or os.clock()<teamPassUntil
  or os.clock()-lastShot.time<0.75 or SHOT.chargingShot or KEY.shotHeld or (not ownerPass and os.clock()-lastDodge<0.6) then return false end
 local target,receiver
 if ownerPass then target,receiver=KEY.corePassMeTarget(root)
 else target,receiver=teamPassTarget(root,goal,snap,force) end
 local character=player.Character
 local client=getShootClient()
 -- A charge must be cancellable if the lane closes or a dodge is needed.
 if not target or not receiver or not character or not workspace.CurrentCamera
  or not client or type(client.CancelCharge)~="function" then return false end
 KEY.cancelTeamPass()
 local token=KEY.teamPassToken
 KEY.teamPassPending=true
 KEY.corePassMeActive=ownerPass
 teamPassUntil=os.clock()+1.5
 teamNextPass=os.clock()+0.5
 local function valid()
  return alive and playing and (not ownerPass or KEY.corePassMe)
   and (ownerPass or not UI.ego or (force and KEY.inKeeperMode())) and token==KEY.teamPassToken
   and player.Character==character and root.Parent~=nil and not UIS:GetFocusedTextBox()
 end
 local function pointAtReceiver()
  return Vector3.new(target.X,target.Y-2,target.Z)
 end
 RunService:BindToRenderStep("IllegalTeamPassCamera",Enum.RenderPriority.Camera.Value+10,function()
  if not valid() then return end
  local camera=workspace.CurrentCamera
  local aim=pointAtReceiver()
  if camera and (aim-camera.CFrame.Position).Magnitude>0.1 then camera.CFrame=CFrame.lookAt(camera.CFrame.Position,aim) end
 end)
 task.delay(1.5,function()
  if token==KEY.teamPassToken and KEY.teamPassPending then KEY.cancelTeamPass() end
 end)
 task.spawn(function()
  local ok,err=pcall(function()
   RunService.RenderStepped:Wait()
   if not valid() then if token==KEY.teamPassToken then KEY.cancelTeamPass() end;return end
   local owner,_,known=ballInfo()
   local liveSnap=buildSnapshot(character,root)
   local liveTarget,liveReceiver
   if ownerPass then liveTarget,liveReceiver=KEY.corePassMeTarget(root)
   else liveTarget,liveReceiver=teamPassTarget(root,goal,liveSnap,force,receiver) end
   if not known or owner~=player.UserId or liveReceiver~=receiver or not liveTarget
    or (not ownerPass and (not KEY.friendlyPassReceiver(receiver) or not KEY.safeTeamPassLane(root,liveTarget,receiver,liveSnap,force))) then
    KEY.cancelTeamPass();return
   end
   target=liveTarget
   local camera=workspace.CurrentCamera
   local aim=pointAtReceiver()
   if not camera or (aim-camera.CFrame.Position).Magnitude<=0.1 then KEY.cancelTeamPass();return end
   if type(env.GoalSnipe)=="table" then
    KEY.teamPassAimRestore={instance=env.GoalSnipe,value=env.GoalSnipe.on}
    env.GoalSnipe.on=false
   end
   camera.CFrame=CFrame.lookAt(camera.CFrame.Position,aim)
   RunService.RenderStepped:Wait()
   if not valid() then if token==KEY.teamPassToken then KEY.cancelTeamPass() end;return end
   owner,_,known=ballInfo()
   if not known or owner~=player.UserId then KEY.cancelTeamPass();return end
   local range=flat(target-root.Position).Magnitude
   local shootModule=getModule("Modules.Actions.Shoot")
   local kick=shootModule and shootModule.Constants and shootModule.Constants.Kick or {}
   local maxCharge=tonumber(kick.MaximumChargeSeconds) or 0.4
   local maxHold=math.max(0.05,math.min((force or ownerPass) and 0.6 or 0.36,maxCharge))
   local hold=(force or ownerPass) and math.clamp(0.18+range/200,math.min(0.20,maxHold),maxHold)
    or math.clamp(0.10+range/250,math.min(0.14,maxHold),maxHold)
   SHOT.ignoreAutoOUntil=os.clock()+hold+0.5
   SHOT.shotIsLob=false
   local method,ref=pressHold(INPUT_ACTIONS.shot,BINDS.kick,client)
   if not method then KEY.cancelTeamPass();return end
   KEY.shotMethod,KEY.shotInputRef,KEY.shotKeyEnum=method,ref,ref
   KEY.shotHeld=true
   KEY.teamPassShotOwned=true
   do
    -- Key injection can succeed without the game starting a charge.
    local function charging()
     local seen=false
     for _,name in ipairs({"IsCharging","IsForcedClearCharging"}) do
      if type(client[name])=="function" then
       local ok,value=pcall(client[name])
       if ok and type(value)=="boolean" then seen=true;if value then return true end end
      end
     end
     if seen then return false end
     return nil
    end
    local status=charging()
    local deadline=os.clock()+0.10
    while status==false and os.clock()<deadline and valid() do task.wait(0.02);status=charging() end
    if not valid() then KEY.cancelTeamPass();return end
    if status==false and method~="controls" then
     releaseMouse()
     local input=tryControlsAction(client,INPUT_ACTIONS.shot,true)
     if input then
      method,ref="controls",input
      KEY.shotMethod,KEY.shotInputRef,KEY.shotKeyEnum=method,ref,BINDS.kick
      KEY.shotHeld=true
      deadline=os.clock()+0.10
      status=charging()
      while status==false and os.clock()<deadline and valid() do task.wait(0.02);status=charging() end
     end
    end
    if not valid() or status==false or not KEY.shotHeld then KEY.cancelTeamPass();return end
   end
   local started=os.clock()
   while os.clock()-started<hold do
    task.wait(0.04)
    if not valid() or not KEY.teamPassShotOwned or not KEY.shotHeld then
     if token==KEY.teamPassToken then KEY.cancelTeamPass() end;return
    end
    owner,_,known=ballInfo()
    local currentSnap=buildSnapshot(character,root)
    local nextTarget,nextReceiver
    if ownerPass then nextTarget,nextReceiver=KEY.corePassMeTarget(root)
    else nextTarget,nextReceiver=teamPassTarget(root,goal,currentSnap,force,receiver) end
    if not known or owner~=player.UserId or nextReceiver~=receiver or not nextTarget
     or (not ownerPass and (not KEY.friendlyPassReceiver(receiver) or not KEY.safeTeamPassLane(root,nextTarget,receiver,currentSnap,force))) then
     KEY.cancelTeamPass();return
    end
    target=nextTarget
   end
   if not valid() then if token==KEY.teamPassToken then KEY.cancelTeamPass() end;return end
   camera=workspace.CurrentCamera
   aim=pointAtReceiver()
   if not camera or (aim-camera.CFrame.Position).Magnitude<=0.1 then KEY.cancelTeamPass();return end
   camera.CFrame=CFrame.lookAt(camera.CFrame.Position,aim)
   KEY.teamPassShotOwned=false
   releaseMouse()
   teamNextPass=os.clock()+3
   task.wait(0.10)
   if token==KEY.teamPassToken then KEY.cancelTeamPass() end
  end)
  if not ok then
   if token==KEY.teamPassToken then KEY.cancelTeamPass() end
   warn("[Autoplay] Shot pass failed: "..tostring(err))
  end
 end)
 return true
end

local function teamRequest(root,holder,snap)
 if os.clock()<teamNextCall or not holder then return end
 local carrierCharacter=KEY.actorCharacter(holder)
 local carrier=carrierCharacter and carrierCharacter:FindFirstChild("HumanoidRootPart")
 if not carrier then return end
 local initialLane=flat(root.Position-carrier.Position)
 local range=initialLane.Magnitude
 if range<12 or range>55 then return end
 -- Request only if the receiver will still be open when the pass arrives.
 local receiverVelocity=flat(root.AssemblyLinearVelocity)
 if receiverVelocity.Magnitude>24 then receiverVelocity=receiverVelocity.Unit*24 end
 local receiveTime=math.clamp(range/42,0.15,0.8)
 local receivingPoint=root.Position+receiverVelocity*receiveTime
 local lane=flat(receivingPoint-carrier.Position)
 local laneSquared=lane:Dot(lane)
 if laneSquared<1 then return end
 local carrierDanger=math.huge
 for _,enemy in ipairs(snap.opponents) do
  local velocity=enemy.flatVel or Vector3.zero
  if velocity.Magnitude>24 then velocity=velocity.Unit*24 end
  local current=flat(enemy.pos-root.Position).Magnitude
  local predicted=flat(enemy.pos+velocity*receiveTime-receivingPoint).Magnitude
  if current<13 or predicted<12 then return end
  carrierDanger=math.min(carrierDanger,flat(enemy.pos-carrier.Position).Magnitude)
  local u=math.clamp(flat(enemy.pos-carrier.Position):Dot(lane)/laneSquared,0,1)
  local travel=math.clamp(range/42*u,0,0.8)
  local projected=flat(enemy.pos+velocity*travel-carrier.Position)
  local adjusted=math.clamp(projected:Dot(lane)/laneSquared,0,1)
  if adjusted>0.08 and adjusted<0.95 and (projected-lane*adjusted).Magnitude<5.5 then return end
 end
 local goal=opposingGoal(player.Character)
 if goal and flat(goal-root.Position).Magnitude>flat(goal-carrier.Position).Magnitude+12 and carrierDanger>15 then return end
 if teamTap("request",0x52,BINDS.request,0.08) then teamNextCall=os.clock()+6 end
end
-- Keep a distribution step clear of opponents, but permit moving away when
-- already under pressure. Check a short step, not the whole distant route.
KEY.keeperDistributionSafe=function(root,point,snap)
 local delta=flat(point-root.Position)
 if delta.Magnitude<0.1 then return false end
 local step=root.Position+delta.Unit*math.min(delta.Magnitude,6)
 for _,enemy in ipairs(snap.opponents or {}) do
  if enemy.pos then
   local velocity=enemy.flatVel or Vector3.zero
   if velocity.Magnitude>24 then velocity=velocity.Unit*24 end
   local nowGap=flat(enemy.pos-root.Position).Magnitude
   local futureGap=flat(enemy.pos+velocity*0.25-step).Magnitude
   if futureGap<7 and futureGap<nowGap+0.75 then return false end
  end
 end
 return true
end
-- Move within the keeper area while searching for a safer distribution lane.
KEY.keeperDistributionMove=function(character,root,goal,snap,now)
 local own=ownGoalPoint(character)
 if not own or not root or not goal or not snap then return false end
 local forward=flat(goal-own)
 if forward.Magnitude<1 then return false end
 forward=forward.Unit
 local side=Vector3.new(-forward.Z,0,forward.X)
 -- Match the goalkeeper's loose-ball area, measured from our own goal.
 local maxDepth,maxSide=60,35
 local current=flat(root.Position-own)
 local depth=current:Dot(forward)
 local lateral=current:Dot(side)
 local state=KEY.keeperDistributionState
 if state and state.character==character and now<state.untilTime
  and state.own and flat(state.own-own).Magnitude<1
  and state.goal and flat(state.goal-goal).Magnitude<1 then
  local delta=flat(state.target-root.Position)
  if delta.Magnitude>1 and KEY.keeperDistributionSafe(root,state.target,snap) then
   return setMove(character,delta.Unit)
  end
 end
 local best,bestScore=nil,-math.huge
 local turn=(state and state.turn or -1)*-1
 local candidates={{0,0},{0,turn*10},{0,-turn*10},{10,0},{-6,0},
  {10,turn*8},{10,-turn*8},{16,0}}
 for _,offset in ipairs(candidates) do
  local d=math.clamp(depth+offset[1],4,maxDepth)
  local s=math.clamp(lateral+offset[2],-maxSide,maxSide)
  local raw=own+forward*d+side*s
  local point=Vector3.new(raw.X,root.Position.Y,raw.Z)
  local move=flat(point-root.Position)
  local score=math.min(move.Magnitude,10)*0.16-math.abs(s)*0.025+math.max(0,d-depth)*0.035
  for _,enemy in ipairs(snap.opponents or {}) do
   if enemy.pos then
    local distance=flat(enemy.pos-point).Magnitude
    if distance<8 then score-=30 else score+=math.min(distance,30)*0.015 end
   end
  end
  local probe={Position=point}
  for _,mate in ipairs(snap.teammates or {}) do
   if mate.player and mate.pos and not mate.keeper then
    local target=KEY.predictKeeperReceiver(probe,mate)
    local range=flat(target-point).Magnitude
    if range>=6 and range<=150 and KEY.safeTeamPassLane(probe,target,mate.player,snap,true) then score+=4 end
   end
  end
  if move.Magnitude>1 and score>bestScore and KEY.keeperDistributionSafe(root,point,snap) then
   best,bestScore=point,score
  end
 end
 if not best then
  KEY.keeperDistributionState=nil
  if KEY.ownedMove then stopMoving() end
  return false
 end
 KEY.keeperDistributionState={character=character,own=own,goal=goal,target=best,untilTime=now+0.25,turn=turn}
 local move=flat(best-root.Position)
 if move.Magnitude<0.1 then return false end
 return setMove(character,move.Unit)
end
local function teamKeeperSave(character,root,goal,ball,owner,ballVel)
 if owner or not ball or not ballVel or not KEY.inKeeperMode() or os.clock()<teamNextSave then return end
 local own=ownGoalPoint(character)
 if not own then return end
 local axis=flat(goal-own)
 local velocity=flat(ballVel)
 local speed=velocity.Magnitude
 if axis.Magnitude<1 or speed<0.35 then return end
 axis=axis.Unit
 local lateral=Vector3.new(-axis.Z,0,axis.X)
 local approach=velocity:Dot(axis)
 local gap=flat(ball-root.Position).Magnitude
 if approach>=-0.35 and gap>11 then return end
 local eta=nil
 if approach < -0.35 then eta=(own-ball):Dot(axis)/approach end
 local nearBall=gap<=11 and (speed<1.6 or approach<0.2)
 local maxEta=math.clamp(0.72+gap/58,0.72,1.55)
 local lineThreat=eta and eta>0 and eta<=maxEta and gap<52
 if not lineThreat and not nearBall then return end
 local crossing=lineThreat and (ball+velocity*math.clamp(eta,0.08,maxEta)) or ball
 local lateralError=(crossing-own):Dot(lateral)
 if math.abs(lateralError)>26 then return end
 local target=Vector3.new(crossing.X,root.Position.Y,crossing.Z)
 local delta=flat(target-root.Position)
 if delta.Magnitude>0.35 then setMove(character,delta.Unit) end
 local predictedHeight=(ball.Y-root.Position.Y)+(ballVel.Y*math.clamp(eta or 0,0,1.2))
 if predictedHeight>2.6 and gap<38 then teamTap("jump",0x20,BINDS.dribble,0.07) end
 local diveReady=(delta.Magnitude<=9.5) or (lineThreat and eta<=0.72) or nearBall
 if not diveReady then return end
 if KEY.tackleHeld then releaseTackle() end
 if teamTap("dive",0x45,BINDS.tackle,0.08) then
  teamNextSave=os.clock()+1.05
  teamDiveUntil=os.clock()+0.28
  return true
 end
end
-- Recover when movement is blocked near the edge of the field.
KEY.cornerRecovery=function(character,root,humanoid,goal,snap,now)
 local state=KEY.cornerState
 if not state or state.character~=character or now-(state.seen or 0)>1.5 then
  state={character=character,position=root.Position,since=now,seen=now}
  KEY.cornerState=state
 end
 state.seen=now
 if state.untilTime and now<state.untilTime then
  if flat(root.Position-state.escapeStart).Magnitude<4 then return state.direction end
  state.untilTime=nil;state.position=root.Position;state.since=now
 end
 if humanoid.FloorMaterial==Enum.Material.Air or not KEY.ownedMove or flat(KEY.ownedMove).Magnitude<0.1 then
  state.position=root.Position;state.since=now;return nil
 end
 if flat(root.Position-state.position).Magnitude>=1.2 then
  state.position=root.Position;state.since=now;return nil
 end
 if now-state.since<1 then return nil end
 local own=ownGoalPoint(character)
 if not own then state.since=now;return nil end
 local inward=flat((own+goal)*0.5-root.Position)
 if inward.Magnitude<1 then state.since=now;return nil end
 inward=inward.Unit
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Exclude
 local ignored={character}
 for _,item in ipairs(snap.players)do if item.character then table.insert(ignored,item.character)end end
 params.FilterDescendantsInstances=ignored
 pcall(function()params.RespectCanCollide=true end)
 -- Only use wall recovery when an obstacle is actually in the commanded path.
 -- A tackle, lag or a temporary movement lock can also leave us stationary.
 local commanded=flat(KEY.ownedMove)
 local forwardHit=workspace:Raycast(root.Position,commanded.Unit*4,params)
 if not (forwardHit and forwardHit.Instance and forwardHit.Instance.CanCollide) then
  state.position=root.Position;state.since=now
  return nil
 end
 local best,bestScore=inward,-math.huge
 for _,angle in ipairs({0,0.55,-0.55,1.1,-1.1,1.57,-1.57,3.14159})do
  local direction=CFrame.Angles(0,angle,0):VectorToWorldSpace(inward)
  local hit=workspace:Raycast(root.Position,direction*10,params)
  local clearance=hit and hit.Distance or 10
  local score=clearance+direction:Dot(inward)*3
  if score>bestScore then best,bestScore=direction,score end
 end
 state.direction=best;state.escapeStart=root.Position;state.untilTime=now+1.2
 state.position=root.Position;state.since=now+1.2
 return best
end
-- Be willing to approach one field defender when a dodge is available.
KEY.chooseApproachDefender=function(root,snap,desired)
 if not UI.autoDribble then return nil end
 if not controls or type(controls.IsAvailable)~="function" then return nil end
 local ok,available=pcall(controls.IsAvailable,"Dribble")
 if not ok or available~=true or os.clock()-lastDodge<0.65 then return nil end
 if dodge and type(dodge.IsDribbling)=="function" then
  local success,active=pcall(dodge.IsDribbling)
  if not success or active then return nil end
 end
 local chosen,bestDistance=nil,math.huge
 for _,item in ipairs(snap.opponents) do
  local offset=flat(item.pos-root.Position)
  local distance=offset.Magnitude
  if not item.keeper and distance>0.1 and distance<22 and desired:Dot(offset.Unit)>0.2 and distance<bestDistance then
   chosen,bestDistance=item.player,distance
  end
 end
 return chosen
end
-- Use the two match goals to measure width relative to the middle lanes.
KEY.fieldLane=function(character,root,goal)
 local own=ownGoalPoint(character)
 if not own then return nil end
 local axis=flat(goal-own)
 if axis.Magnitude<50 then return nil end
 axis=axis.Unit
 local lateral=Vector3.new(-axis.Z,0,axis.X)
 return {origin=own,lateral=lateral,offset=flat(root.Position-own):Dot(lateral)}
end
-- Attempt a brief physical sidestep before spending the dribble dodge.
IS_Slide.tryEvade=function(character,root,humanoid,attack,threat)
 if not threat or not IS_Slide.ready or SHOT.chargingShot or KEY.shotHeld or humanoid.FloorMaterial==Enum.Material.Air then return false end
 local remaining=threat.score-threat.age
 local now=os.clock()
 if IS_Slide.evadeAttack==attack and now<(IS_Slide.evadeUntil or 0) then
  local pingLead=IS_Slide.reactionBuffer and IS_Slide.reactionBuffer() or 0
  if remaining<=0.14+pingLead then return false end
  if now>=(IS_Slide.verifyAt or 0) then
   local moved=flat(root.Position-IS_Slide.evadeStart):Dot(IS_Slide.evadeDirection)
   if moved<0.5 then return false end
  end
  -- Movement can be real and still remain in the slider's path after a turn.
  -- Recheck clearance using the latest trajectory before postponing the dodge.
  local enemy=threat.root
  local direction=threat.direction
  if not enemy or not enemy.Parent or not direction or direction.Magnitude<0.1 or not IS_Slide.ready then return false end
  direction=direction.Unit
  local observed=flat(root.AssemblyLinearVelocity)
  local speed=math.min(12,math.max(6,observed.Magnitude)*0.65)
  local radius=IS_BoxHalf+IS_Tune.ContactPadding+1.5
  for step=1,4 do
   local t=remaining*step/4
   local own=flat(root.Position+observed*math.min(t,0.12)+IS_Slide.evadeDirection*speed*math.max(0,t-0.12))
   local advance=math.max(0,IS_TravelAt(threat.age+t)-IS_TravelAt(threat.age))
   local theirs=flat(enemy.Position+direction*advance)
   if (own-theirs).Magnitude<=radius then return false end
  end
  return true
 end
 if attack.moveTried or remaining<0.22 then return false end
 local enemy=threat.root
 if not enemy or not enemy.Parent or flat(root.Position-enemy.Position).Magnitude<=IS_BoxHalf+IS_Tune.ContactPadding+5 then return false end
 local observed=flat(root.AssemblyLinearVelocity)
 if observed.Magnitude<6 then return false end
 local speed=math.min(12,observed.Magnitude*0.65)
 local forward=threat.direction
 if not forward or forward.Magnitude<0.1 then return false end
 local lateral=Vector3.new(-forward.Z,0,forward.X)
 local back=flat(root.CFrame.LookVector)
 if back.Magnitude<0.1 then back=-forward else back=-back.Unit end
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Exclude
 params.FilterDescendantsInstances={character,enemy.Parent}
 pcall(function() params.RespectCanCollide=true end)
 local selected,bestClearance=nil,-math.huge
 local hitRadius=IS_BoxHalf+IS_Tune.ContactPadding+1.5
 for _,candidate in ipairs({lateral,-lateral,back}) do
  local travel=speed*math.max(0,remaining-0.12)
  local wall=workspace:Raycast(root.Position,candidate*(travel+2),params)
  local landing=root.Position+candidate*travel
  local floor=workspace:Raycast(landing,Vector3.new(0,-9,0),params)
  local minimum=math.huge
  for step=0,4 do
   local t=remaining*step/4
   local own=flat(root.Position+observed*math.min(t,0.12)+candidate*speed*math.max(0,t-0.12))
   local advance=math.max(0,IS_TravelAt(threat.age+t)-IS_TravelAt(threat.age))
   local theirs=flat(enemy.Position+forward*advance)
   minimum=math.min(minimum,(own-theirs).Magnitude)
  end
  if not wall and floor and minimum>hitRadius then
   local otherClearance=24
   local safe=true
   for _,other in ipairs(Players:GetPlayers()) do
    if other~=player and other.Character~=enemy.Parent and isOpponent(other) and other.Character then
     local rival=other.Character:FindFirstChild("HumanoidRootPart")
     local h=other.Character:FindFirstChildOfClass("Humanoid")
     if rival and h and h.Health>0 then
      for step=1,4 do
       local t=remaining*step/4
       local own=flat(root.Position+observed*math.min(t,0.12)+candidate*speed*math.max(0,t-0.12))
       local predicted=flat(rival.Position+rival.AssemblyLinearVelocity*math.min(t,0.6))
       local gap=(own-predicted).Magnitude
       otherClearance=math.min(otherClearance,gap)
       if gap<hitRadius+1 then safe=false end
      end
     end
    end
   end

   if KEY.matchNPCs and IS_Slide.isNPCOpponent then
    for _,model in ipairs(KEY.matchNPCs()) do
     if model~=enemy.Parent and IS_Slide.isNPCOpponent(model) then
      local rival=model:FindFirstChild("HumanoidRootPart")
      local h=model:FindFirstChildOfClass("Humanoid")
      if rival and h and h.Health>0 then
       for step=1,4 do
        local t=remaining*step/4
        local own=flat(root.Position+observed*math.min(t,0.12)+candidate*speed*math.max(0,t-0.12))
        local predicted=flat(rival.Position+rival.AssemblyLinearVelocity*math.min(t,0.6))
        local gap=(own-predicted).Magnitude
        otherClearance=math.min(otherClearance,gap)
        if gap<hitRadius+1 then safe=false end
       end
      end
     end
    end
   end
   local score=minimum+math.min(otherClearance,20)*0.25+math.random()*0.15
   if safe and score>bestClearance then selected,bestClearance=candidate,score end
  end
 end
 if not selected or not setMove(character,selected) then return false end
 attack.moveTried=true
 IS_Slide.evadeAttack=attack
 IS_Slide.evadeDirection=selected
 IS_Slide.evadeStart=root.Position
 IS_Slide.verifyAt=now+0.14
 IS_Slide.evadeUntil=now+math.min(0.32,remaining-0.14)
 return true
end
-- On a confirmed, farther slide, move out of its lane before considering a
-- dribble input. Close-range slide and kick detection remain unchanged.
IS_Slide.moveGap=function(offset,enemyVelocity,carrierVelocity,direction,speed,t)
 -- Model the short time needed to redirect. The new direction replaces the
 -- current velocity; adding both for the entire interval counts movement twice.
 local before=math.min(t,0.12)
 local after=math.max(0,t-before)
 return (offset-enemyVelocity*t+carrierVelocity*before+direction*(speed*after)).Magnitude
end
IS_Slide.observedEnemyVelocity=function(root,enemy,now)
 local velocity=flat(enemy.AssemblyLinearVelocity)
 local sample=IS_Slide.motionSamples and enemy.Parent and IS_Slide.motionSamples[enemy.Parent]
 local offset=flat(root.Position-enemy.Position)
 if sample and sample.velocity and sample.measuredAt and now-sample.measuredAt>=0
  and now-sample.measuredAt<=0.12 and offset.Magnitude>0.05 then
  local measured=flat(sample.velocity)+flat(root.AssemblyLinearVelocity)
  if measured:Dot(offset.Unit)>velocity:Dot(offset.Unit)+3 then return measured end
 end
 return velocity
end
KEY.tryFarSlideMove=function(character,root,goal)
 if not playing or not UI.autoDribble or SHOT.chargingShot or KEY.shotHeld or KEY.inKeeperMode() then return false end
 if os.clock()-lastDodge<0.22 then KEY.farSlideMove=nil;return false end
 local owner,_,known=ballInfo()
 if not known or owner~=player.UserId then KEY.farSlideMove=nil;return false end
 -- Keep normal forward dribbling when the game reports that a dodge is ready.
 -- Close slide detection remains responsible for deciding when to use it.
 local dodgeReady=false
 local availFn=IS_Slide.readinessFunction and IS_Slide.readinessFunction("IsAvailable","availOrig","availWrap")
 local cdFn=IS_Slide.readinessFunction and IS_Slide.readinessFunction("GetCooldownRemaining","ctrlOrig","ctrlWrap")
 if type(availFn)=="function" and type(cdFn)=="function" then
  local ok,available=pcall(availFn,"Dribble")
  local cooldownReady=true
  if type(cdFn)=="function" then
   local cdOK,cd=pcall(cdFn,"Dribble")
   cooldownReady=cdOK and type(cd)=="number" and cd==cd and cd<=0.05
  end
  if ok and available==true and cooldownReady then
   dodgeReady=true
  end
 end
 if dodgeReady and KEY.farSlideMove and KEY.farSlideMove.attack.proactive then KEY.farSlideMove=nil end
 -- When the real dodge is ready, preserve forward play until a confirmed
 -- contact path triggers the dribble; do not sidestep merely for a slide.
 if dodgeReady then KEY.farSlideMove=nil;return false end
 local serverNow=workspace:GetServerTimeNow()
 local now=os.clock()
 local candidate,candidateRoot,candidateModel,best=nil,nil,nil,math.huge
 for actor,attack in pairs(attacks) do
  if type(attack)=="table" and attack.kind=="slide" and type(attack.started)=="number" and type(attack.seen)=="number" then
   local model=actor:IsA("Player") and actor.Character or (actor:IsA("Model") and actor or nil)
   local opponent=actor:IsA("Player") and isOpponent(actor) or (IS_Slide.isNPCOpponent and IS_Slide.isNPCOpponent(model))
   local enemy=model and model:FindFirstChild("HumanoidRootPart")
   if opponent and enemy then
    local toward=flat(root.Position-enemy.Position)
    local distance=toward.Magnitude
    local age=serverNow-attack.started
    local recent=serverNow-attack.seen
    if distance<=12.5 and age>=0 and age<=0.85 and recent>=0 and recent<=0.3 then
     KEY.farSlideMove=nil;return false -- the original close dodge has priority
    end
    if distance>12.5 and distance<=26 and age>=0 and age<=0.85 and recent>=0 and recent<=0.3 and not attack.farMoveUsed then
     local heading=IS_Slide.observedEnemyVelocity(root,enemy,serverNow)
     if heading.Magnitude<5 or heading:Dot(toward.Unit)<=2 then
      heading=attack.direction and flat(attack.direction) or flat(enemy.CFrame.LookVector)
     end
     if heading.Magnitude>0.1 then
      heading=heading.Unit
      local along=toward:Dot(heading)
      local sideGap=(toward-heading*along).Magnitude
      if along>0 and heading:Dot(toward.Unit)>=0.65 and sideGap<=8 and distance<best then
       candidate,candidateRoot,candidateModel,best=attack,enemy,model,distance
      end
     end
    end
   end
  end
 end
 -- Do not depend solely on the slide event: a rapidly closing opponent can
 -- reach us before their slide state replicates. This path only chooses a
 -- movement escape; it never spends the dodge input.
 KEY.farSlideSamples=KEY.farSlideSamples or setmetatable({},{__mode="k"})
 KEY.farApproaches=KEY.farApproaches or setmetatable({},{__mode="k"})
 local function considerApproach(actor,model,opponent)
  if dodgeReady or not opponent or not model or actor==player then return end
  local enemy=model:FindFirstChild("HumanoidRootPart")
  local h=model:FindFirstChildOfClass("Humanoid")
  if not enemy or not h or h.Health<=0 then return end
  local offset=flat(root.Position-enemy.Position)
  local distance=offset.Magnitude
  if distance<=12.5 or distance>30 then KEY.farSlideSamples[model]=nil;return end
  local relative=flat(enemy.AssemblyLinearVelocity-root.AssemblyLinearVelocity)
  local previous=KEY.farSlideSamples[model]
  if not previous then
   KEY.farSlideSamples[model]={at=now,offset=offset}
  else
   local dt=now-previous.at
   if dt>=0.08 and dt<=0.30 then
    local measured=(previous.offset-offset)/dt
    if measured.Magnitude<=65 and measured:Dot(offset.Unit)>relative:Dot(offset.Unit)+3 then relative=measured end
    KEY.farSlideSamples[model]={at=now,offset=offset}
   elseif dt<0 or dt>0.30 then KEY.farSlideSamples[model]={at=now,offset=offset} end
  end
  local speed2=relative:Dot(relative)
  local closing=relative:Dot(offset.Unit)
  if closing<24 or speed2<0.01 then return end
  local intercept=math.clamp(offset:Dot(relative)/speed2,0,0.65)
  if (offset-relative*intercept).Magnitude>6.5 then return end
  local entry=KEY.farApproaches[model]
  if not entry or serverNow-(entry.seen or 0)>0.3 then
   entry={kind="approach",started=serverNow,proactive=true};KEY.farApproaches[model]=entry
  end
  entry.seen=serverNow;entry.direction=relative.Unit
  if not entry.farMoveUsed and distance<best then candidate,candidateRoot,candidateModel,best=entry,enemy,model,distance end
 end
 for _,other in ipairs(Players:GetPlayers()) do
  if other~=player then considerApproach(other,other.Character,isOpponent(other)) end
 end
 if KEY.matchNPCs and IS_Slide.isNPCOpponent then
  for _,model in ipairs(KEY.matchNPCs()) do considerApproach(model,model,IS_Slide.isNPCOpponent(model)) end
 end
 local active=KEY.farSlideMove
 if active then
  local attack=active.attack
  local enemy=active.enemy
  local age=type(attack.started)=="number" and serverNow-attack.started or math.huge
  local recent=type(attack.seen)=="number" and serverNow-attack.seen or math.huge
  if enemy and enemy.Parent and now<active.untilTime and age>=0 and age<=0.85 and recent>=0 and recent<=0.3 and flat(root.Position-enemy.Position).Magnitude>12.5 then
   local offset=flat(root.Position-enemy.Position)
   local enemyVelocity=IS_Slide.observedEnemyVelocity(root,enemy,serverNow)
   local carrierVelocity=flat(root.AssemblyLinearVelocity)
   local unsafe=false
   for step=1,4 do
    local t=step*0.1
    if IS_Slide.moveGap(offset,enemyVelocity,carrierVelocity,active.direction,12,t)<4.5 then unsafe=true;break end
   end
   if not unsafe then
    if setMove(character,active.direction) then UI.playButton.Text="Auto: MOVE FROM SLIDE";return true end
   elseif dodgeReady and attack.kind=="slide" and offset.Magnitude>0.1 then
    -- When the escape is no longer clear, approach the slider while the
    -- independent contact check chooses when to press the dodge.
    KEY.farSlideMove=nil
    if setMove(character,-offset.Unit) then UI.playButton.Text="Auto: DODGE APPROACH";return true end
   end
  end
  KEY.farSlideMove=nil
 end
 if not candidate then return false end
 local toward=flat(root.Position-candidateRoot.Position)
 local heading=IS_Slide.observedEnemyVelocity(root,candidateRoot,serverNow)
 if candidate.proactive and candidate.direction then
  heading=flat(candidate.direction)
 elseif heading.Magnitude<5 or heading:Dot(toward.Unit)<=2 then
  heading=candidate.direction and flat(candidate.direction) or flat(candidateRoot.CFrame.LookVector)
 end
 if heading.Magnitude<0.1 then return false end
 heading=heading.Unit
 local lateral=Vector3.new(-heading.Z,0,heading.X)
 local forward=flat(goal-root.Position)
 if forward.Magnitude>0.1 then forward=forward.Unit else forward=Vector3.zero end
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
 params.FilterDescendantsInstances={character,candidateModel}
 pcall(function()params.RespectCanCollide=true end)
 local chosen,bestScore=nil,-math.huge
 local enemyVelocity=IS_Slide.observedEnemyVelocity(root,candidateRoot,serverNow)
 if candidate.proactive and candidate.direction and enemyVelocity.Magnitude<24 then
  enemyVelocity=candidate.direction*24
 end
 local carrierVelocity=flat(root.AssemblyLinearVelocity)
 -- Estimate whether ordinary movement clears the approach. Retreat is a full
 -- candidate, not merely a wall fallback.
 for _,side in ipairs({lateral+heading*0.75,-lateral+heading*0.75,lateral,-lateral,heading}) do
  local vector=side+forward*0.08
  if vector.Magnitude>0.1 then
   vector=vector.Unit
   local ok,wall,floor=pcall(function()
    return workspace:Raycast(root.Position,vector*6,params),workspace:Raycast(root.Position+vector*6,Vector3.new(0,-9,0),params)
   end)
   if ok and not (wall and wall.Instance and wall.Instance.CanCollide) and floor and floor.Instance and floor.Instance.CanCollide then
    local landing=root.Position+vector*6
    local clearance=26
    for _,other in ipairs(Players:GetPlayers()) do
     if other~=player and other.Character~=candidateModel and isOpponent(other) and other.Character then
      local otherRoot=other.Character:FindFirstChild("HumanoidRootPart")
      if otherRoot then clearance=math.min(clearance,flat(landing-otherRoot.Position).Magnitude) end
     end
    end
    local nearest=math.huge
    for step=1,5 do
     local t=step*0.12
     local gap=IS_Slide.moveGap(toward,enemyVelocity,carrierVelocity,vector,12,t)
     nearest=math.min(nearest,gap)
    end
    if nearest>=4.5 then
     local score=math.min(clearance,20)*0.1+vector:Dot(forward)*0.25+math.min(nearest,12)*0.4+math.max(0,vector:Dot(heading))*0.4
     if score>bestScore then chosen,bestScore=vector,score end
    end
   end
  end
 end
 if not chosen then
  -- If the confirmed slide cannot be cleared with walking and the dodge is
  -- ready, keep approaching the slider so the dodge can carry through them.
  -- The separate contact check still decides when to send the dodge input.
  local fallback=(dodgeReady and candidate.kind=="slide" and toward.Magnitude>0.1) and -toward.Unit or forward
  if fallback.Magnitude>0.1 then
   local ok,wall,floor=pcall(function()
    return workspace:Raycast(root.Position,fallback*6,params),workspace:Raycast(root.Position+fallback*6,Vector3.new(0,-9,0),params)
   end)
   if ok and not (wall and wall.Instance and wall.Instance.CanCollide) and floor and floor.Instance and floor.Instance.CanCollide then chosen=fallback end
  end
 end
 if not chosen then return false end
 candidate.farMoveUsed=true
 KEY.farSlideMove={attack=candidate,enemy=candidateRoot,direction=chosen,untilTime=now+0.45}
 if setMove(character,chosen) then UI.playButton.Text="Auto: MOVE FROM SLIDE";return true end
 KEY.farSlideMove=nil;candidate.farMoveUsed=false
 return false
end
-- Keep slightly more space when a goalkeeper is alongside, slightly less head-on.
-- Keep more space from an advancing keeper; allow a slightly closer approach when they stay back.
KEY.keeperIsPressuring=function(root,keeper)
 if not root or not keeper then return true end
 local towardPlayer=flat(root.Position-keeper.Position)
 if towardPlayer.Magnitude<0.1 then return true end
 if math.abs(keeper.CFrame.UpVector.Y)<0.45 then return true end
 return flat(keeper.AssemblyLinearVelocity):Dot(towardPlayer.Unit)>3
end
KEY.keeperSafetyRange=function(root,keeper,goal,base)
 local toward=flat(goal-root.Position)
 local offset=flat(keeper.Position-root.Position)
 if toward.Magnitude<0.1 or offset.Magnitude<0.1 then return base end
 local lateral=1-math.abs(toward.Unit:Dot(offset.Unit))
 local passiveReduction=KEY.keeperIsPressuring(root,keeper) and 0 or 3
 return base-1+3.5*math.clamp(lateral,0,1)-passiveReduction
end
KEY.keeperRetreat=function(root,keeper,forward)
 if not keeper or not keeper.Parent then return -forward end
 local away=flat(root.Position-keeper.Position)
 if away.Magnitude<0.1 then return -forward end
 local direction=-forward+away.Unit*0.65
 return direction.Magnitude>0.1 and direction.Unit or -forward
end
-- Recover if angle positioning asks for no movement or makes no progress.
KEY.angleUnstick=function(character,root,goal,snap,now,mode,target)
 if mode~="FIND ANGLE" and mode~="RETURN CENTER" and mode~="LEAVE GOAL SIDE" then
  KEY.angleRecoveryState=nil
  return nil
 end
 local state=KEY.angleRecoveryState
 if not state or state.character~=character then
  state={character=character,position=root.Position,since=now,attempt=0}
  KEY.angleRecoveryState=state
 end
 -- Do not turn a goalkeeper safety retreat into a move toward the keeper.
 for _,item in ipairs(snap.opponents) do
  if item.keeper and item.root then
   local safety=KEY.keeperSafetyRange(root,item.root,goal,TUNE.KeeperCloseRange)+3
   if flat(root.Position-item.pos).Magnitude<safety then
    state.position=root.Position;state.since=now;state.untilTime=nil
    return nil
   end
  end
 end
 if flat(root.Position-state.position).Magnitude>=1.2 then
  state.position=root.Position;state.since=now;state.untilTime=nil;state.attempt=0
  return nil
 end
 local noTarget=not target or flat(target-root.Position).Magnitude<=2
 if not state.untilTime or now>=state.untilTime then
  if not noTarget and now-state.since<1.1 then return nil end
  state.untilTime=now+0.9
  state.attempt=state.attempt+1
  state.position=root.Position
  state.since=now
 end
 local own=ownGoalPoint(character)
 if not own then return nil end
 local axis=flat(goal-own)
 if axis.Magnitude<1 then return nil end
 axis=axis.Unit
 local depth=math.clamp(-flat(root.Position-goal):Dot(axis),32,48)
 local destination=goal-axis*depth
 local desired=flat(destination-root.Position)
 if desired.Magnitude<0.1 then desired=-axis end
 desired=desired.Unit
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Exclude
 local ignored={character}
 for _,item in ipairs(snap.players) do if item.character then table.insert(ignored,item.character) end end
 params.FilterDescendantsInstances=ignored
 pcall(function()params.RespectCanCollide=true end)
 local best,bestScore=nil,-math.huge
 for _,angle in ipairs({0,0.55,-0.55,1.1,-1.1,1.57,-1.57,3.14159}) do
  local direction=CFrame.Angles(0,angle,0):VectorToWorldSpace(desired)
  local hit=workspace:Raycast(root.Position,direction*8,params)
  local score=direction:Dot(desired)*5+(hit and math.min(hit.Distance,8) or 8)*0.5
  if hit and hit.Instance and hit.Instance.CanCollide and hit.Distance<3 then score-=100 end
  for _,item in ipairs(snap.opponents) do
   if item.keeper and item.root then
    local current=flat(root.Position-item.pos).Magnitude
    local predicted=flat(root.Position+direction*8-(item.pos+item.flatVel*0.3)).Magnitude
    local safety=KEY.keeperSafetyRange(root,item.root,goal,TUNE.KeeperCloseRange)
    if predicted<safety and predicted<current then score-=100 end
   end
  end
  if state.attempt%2==0 and angle<0 then score+=0.2 elseif state.attempt%2==1 and angle>0 then score+=0.2 end
  if score>bestScore then best,bestScore=direction,score end
 end
 if bestScore< -50 then return nil end
 return best
end
-- After an accepted dodge, use a clear route toward goal without ignoring other threats.
KEY.openRunAfterDodge=function(character,root,goal,snap,now)
 if not IS_Slide.recentOpponent or now>=(IS_Slide.recentDodgeUntil or 0) then return nil end
 if not dodge or type(dodge.IsDribbling)~="function" then return nil end
 local ok,active=pcall(dodge.IsDribbling)
 if not ok or active then return nil end
 local toGoal=flat(goal-root.Position)
 if toGoal.Magnitude<18 then return nil end
 local direction=toGoal.Unit
 local dodged=snap.byPlayer[IS_Slide.recentOpponent]
 if not dodged or flat(dodged.pos-root.Position):Dot(direction)>=-2 then return nil end
 for _,item in ipairs(snap.opponents) do
  local offset=flat(item.pos-root.Position)
  local forward=offset:Dot(direction)
  local lateral=(offset-direction*forward).Magnitude
  local relative=flat(item.root.AssemblyLinearVelocity-root.AssemblyLinearVelocity)
  local speedSquared=relative:Dot(relative)
  local time=0
  if speedSquared>0.01 then time=math.clamp(-offset:Dot(relative)/speedSquared,0,0.55) end
  local closest=(offset+relative*time).Magnitude
  -- A passed player is safe only while behind and not closing into contact.
  local passed=item.player==IS_Slide.recentOpponent and forward < -2
   and closest>4 and (offset:Dot(relative)>=0 or closest>8)
  if not passed then
   if item.keeper and offset.Magnitude<KEY.keeperSafetyRange(root,item.root,goal,30) then return nil end
   if forward> -4 and forward<20 and lateral<9 then return nil end
   if offset.Magnitude<14 and closest<8 then return nil end
   local attack=attacks[item.player]
   local serverNow=workspace:GetServerTimeNow()
   if IS_Slide.ready and attack and attack.kind=="slide" and serverNow-attack.seen<1 then
    local checked,threat=pcall(IS_SlideThreat,root,{root=item.root,character=item.character},serverNow,IS_Tune.FireLead)
    if not checked or threat then return nil end
   end
  end
 end
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Exclude
 local ignored={character}
 for _,item in ipairs(snap.players) do
  if item.character then table.insert(ignored,item.character) end
 end
 params.FilterDescendantsInstances=ignored
 pcall(function() params.RespectCanCollide=true end)
 local wall=workspace:Raycast(root.Position,direction*12,params)
 if wall and wall.Instance and wall.Instance.CanCollide then return nil end
 return direction
end
-- Pick a forward-capable route that leaves room for nearby moving defenders.
-- Used after a dodge and while charging a shot or pass; returns nil when clear.
KEY.safeCarryDirection=function(character,root,goal,snap)
 if not character or not root or not goal or not snap or type(snap.opponents)~="table" then return nil end
 local toGoal=flat(goal-root.Position)
 if toGoal.Magnitude<0.1 then return nil end
 local forward=toGoal.Unit
 local side=Vector3.new(-forward.Z,0,forward.X)
 local threats={}
 for _,item in ipairs(snap.opponents) do
  if item.root and item.pos then
   local offset=flat(item.pos-root.Position)
   if offset.Magnitude<22 then
    local velocity=flat(item.flatVel or item.root.AssemblyLinearVelocity or Vector3.zero)
    if velocity.Magnitude>50 then velocity=velocity.Unit*50 end
    local relative=velocity-flat(root.AssemblyLinearVelocity)
    local speed2=relative:Dot(relative)
    local t=speed2>0.01 and math.clamp(-offset:Dot(relative)/speed2,0,0.55) or 0
    local closest=(offset+relative*t).Magnitude
    if offset:Dot(forward)>-5 or closest<10 then
     table.insert(threats,{pos=item.pos,velocity=velocity})
    end
   end
  end
 end
 if #threats==0 then return nil end
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
 local ignored={character}
 for _,item in ipairs(snap.players or {}) do if item.character then table.insert(ignored,item.character) end end
 params.FilterDescendantsInstances=ignored
 pcall(function()params.RespectCanCollide=true end)
 local best,bestScore=nil,-math.huge
 for _,candidate in ipairs({forward,forward+side*0.8,forward-side*0.8,side,-side,-forward}) do
  local direction=candidate.Unit
  local hit=workspace:Raycast(root.Position,direction*8,params)
  if not (hit and hit.Instance and hit.Instance.CanCollide) then
   local score=direction:Dot(forward)*6
   for _,threat in ipairs(threats) do
    local minimum=math.huge
    for _,t in ipairs({0.15,0.35,0.55}) do
     local ourPoint=root.Position+direction*(12*t)
     local theirPoint=threat.pos+threat.velocity*t
     minimum=math.min(minimum,flat(ourPoint-theirPoint).Magnitude)
    end
    score=score-math.max(0,10-minimum)*5
   end
   if score>bestScore then best,bestScore=direction,score end
  end
 end
 return best
end
-- Look for a match ball spawn marker; use midfield if the map exposes none.
local function noBallSpawn(character, enemyGoal)
 local own=ownGoalPoint(character)
 if not own or not enemyGoal then return nil end
 local center=(own+enemyGoal)*0.5
 local map=workspace:FindFirstChild("Map")
 local now=os.clock()
 if KEY.spawnMarkerMap~=map or now>=(KEY.nextSpawnMarkerScan or 0) then
  KEY.spawnMarkerMap=map
  KEY.nextSpawnMarkerScan=now+5
  KEY.ballSpawnMarker=nil
  local data=map and map:FindFirstChild("Data")
  local search=data or map
  if search then
   local names={ballspawn=true,ballspawnpoint=true,ballstart=true,ballstartposition=true,kickoffballspawn=true,kickoffspawn=true}
   for _,obj in ipairs(search:GetDescendants()) do
    local name=string.lower(obj.Name):gsub("[^%w]","")
    if names[name] and (obj:IsA("BasePart") or obj:IsA("Attachment") or obj:IsA("Vector3Value") or obj:IsA("Model")) then
     local ok,pos=pcall(function()
      if obj:IsA("Attachment") then return obj.WorldPosition end
      if obj:IsA("Vector3Value") then return obj.Value end
      if obj:IsA("Model") then return obj:GetPivot().Position end
      return obj.Position
     end)
     if ok and typeof(pos)=="Vector3" and flat(pos-center).Magnitude<=flat(enemyGoal-own).Magnitude*0.3 then
      KEY.ballSpawnMarker=obj
      break
     end
    end
   end
  end
 end
 local marker=KEY.ballSpawnMarker
 if marker and marker.Parent then
  local ok,pos=pcall(function()
   if marker:IsA("Attachment") then return marker.WorldPosition end
   if marker:IsA("Vector3Value") then return marker.Value end
   if marker:IsA("Model") then return marker:GetPivot().Position end
   return marker.Position
  end)
  if ok and typeof(pos)=="Vector3" then return pos end
 end
 return center
end
-- Reuse an intercept only while both ball and player still match the sample.
-- Re-plan immediately on a floor bounce, a sharp turn, or a large player move.
KEY.loosePredictionReusable=function(cached,character,root,ball,velocity,now)
 if not cached or cached.character~=character or now>=cached.untilTime or not cached.root
  or flat(root.Position-cached.root).Magnitude>1.5 or flat(ball-cached.ball).Magnitude>=4 then return false end
 if cached.velocity.Y< -0.5 and velocity.Y>0.5 then return false end
 local horizontal=flat(velocity)
 local old=cached.horizontal
 local aligned=(horizontal.Magnitude<0.1 and old.Magnitude<0.1)
  or (horizontal.Magnitude>=0.1 and old.Magnitude>=0.1 and horizontal.Unit:Dot(old.Unit)>0.90)
 return aligned and (velocity-cached.velocity).Magnitude<6
end
-- Predict a loose ball's short path, reflecting off collidable walls.
-- Cache briefly to limit raycasts and abandon the estimate on a sharp trajectory change.
KEY.predictLooseBall=function(character,root,humanoid,ball,ballVelocity,snap,now)
 if typeof(ball)~="Vector3" or typeof(ballVelocity)~="Vector3" then return ball end
 local rawHorizontal=flat(ballVelocity)
 local distance=flat(ball-root.Position).Magnitude
 if ballVelocity.Magnitude<3 or distance<5 then return ball end
 local cached=KEY.looseBallPrediction
 if KEY.loosePredictionReusable(cached,character,root,ball,ballVelocity,now) then return cached.target end
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Exclude
 local ignored={character}
 for _,item in ipairs(snap.players) do if item.character then table.insert(ignored,item.character) end end
 if renderer and type(renderer.GetBall)=="function" then
  local ok,obj=pcall(renderer.GetBall)
  if ok and typeof(obj)=="Instance" then table.insert(ignored,obj) end
 end
 params.FilterDescendantsInstances=ignored
 pcall(function() params.RespectCanCollide=true end)
 local physics=getModule("Modules.Ball.Physics")
 local constants=physics and physics.Constants or {}
 local air=constants.Air or {}
 local rollingConfig=constants.Rolling or {}
 local bounce=constants.Bounce or {}
 local gravity=typeof(air.Gravity)=="Vector3" and air.Gravity or Vector3.new(0,-100,0)
 local airDamping=tonumber(air.Damping) or 0.5
 local rollDamping=tonumber(rollingConfig.Damping) or 2
 local radius=math.clamp(tonumber(physics and physics.BallRadius) or 1,0.25,3)
 local pos=ball
 local velocity=ballVelocity.Magnitude>150 and ballVelocity.Unit*150 or ballVelocity
 local grounded=false
 local ok,ground=pcall(workspace.Raycast,workspace,pos,Vector3.new(0,-(radius+0.4),0),params)
 if ok and ground and ground.Normal.Y>0.55 and velocity.Y<=2 then
  grounded=true
  velocity=flat(velocity)
 end
 local moveSpeed=math.clamp(math.max(humanoid.WalkSpeed,flat(root.AssemblyLinearVelocity).Magnitude),14,30)
 local best,bestGap=ball,math.huge
 local step=0.15
 for i=1,10 do
  local nextVelocity
  if grounded then
   nextVelocity=flat(velocity)*math.exp(-rollDamping*step)
  else
   nextVelocity=(velocity+gravity*step)*math.exp(-airDamping*step)
  end
  local segment=(velocity+nextVelocity)*(0.5*step)
  local hit=nil
  if segment.Magnitude>0.05 then
   local cast=segment.Unit*(segment.Magnitude+radius)
   local success,result=pcall(workspace.Raycast,workspace,pos,cast,params)
   if success and result and result.Distance<=segment.Magnitude+radius then hit=result end
  end
  if hit and hit.Instance and hit.Instance:IsA("BasePart") and hit.Instance.CanCollide then
   local normal=hit.Normal
   local before=math.clamp((hit.Distance-radius)/math.max(segment.Magnitude,0.01),0,1)
   local impact=pos+segment*before
   local incoming=nextVelocity:Dot(normal)
   if incoming<0 then
    local tangent=nextVelocity-normal*incoming
    local normalRetention,tangentRetention
    if normal.Y>0.55 then
     normalRetention=tonumber(bounce.GroundNormalRetention) or 0.6
     tangentRetention=1
    else
     normalRetention=tonumber(bounce.WallNormalRetention) or 0.58
     tangentRetention=tonumber(bounce.WallTangentRetention) or 0.38
     local isBarricade=false
     pcall(function() isBarricade=hit.Instance:GetAttribute("IsBarricadeBoundary")==true end)
     if isBarricade then
      normalRetention=tonumber(bounce.BarricadeNormalRetention) or 0.9
      tangentRetention=tonumber(bounce.BarricadeTangentRetention) or 0.8
     end
    end
    nextVelocity=tangent*tangentRetention-normal*incoming*normalRetention
    if normal.Y>0.55 and math.abs(nextVelocity.Y)<5 then grounded=true;nextVelocity=flat(nextVelocity)
    end
   end
   pos=impact+normal*0.05+nextVelocity*(step*(1-before))
  else
   pos=pos+segment
  end
  velocity=nextVelocity
  local elapsed=i*step
  local heightPenalty=math.max(0,pos.Y-root.Position.Y-4.5)
  local gap=flat(pos-root.Position).Magnitude-(moveSpeed*elapsed+3)+heightPenalty
  if gap<bestGap then best,bestGap=pos,gap end
  if gap<=0 and heightPenalty<=0.5 then break end
 end
 KEY.looseBallPrediction={character=character,root=root.Position,untilTime=now+0.08,ball=ball,velocity=ballVelocity,horizontal=rawHorizontal,target=best}
 return best
end
-- Estimate arrival at the same predicted intercept for all players.  A small
-- turn penalty accounts for momentum without treating direction as fixed.
KEY.looseRaceETA=function(pos,velocity,walkSpeed,point)
 local delta=flat(point-pos)
 local distance=delta.Magnitude
 if distance<=2.5 then return 0 end
 local motion=flat(velocity or Vector3.zero)
 local speed=math.clamp(math.max(tonumber(walkSpeed) or 16,motion.Magnitude,14),14,26)
 local turn=0
 if motion.Magnitude>2 and distance>0.1 then
  turn=(1-math.clamp(motion.Unit:Dot(delta.Unit),-1,1))*0.08
 end
 return math.max(0,distance-2.5)/speed+turn
end
KEY.looseRaceEstimate=function(root,humanoid,point,snap)
 local ours=KEY.looseRaceETA(root.Position,root.AssemblyLinearVelocity,humanoid.WalkSpeed,point)
 local bestMate,mateTime,bestOpponent,opponentTime=nil,math.huge,nil,math.huge
 local function arrival(item)
  if not item or not item.pos or not item.root then return math.huge end
  local h=item.character and item.character:FindFirstChildOfClass("Humanoid")
  return KEY.looseRaceETA(item.pos,item.flatVel,h and h.WalkSpeed,point)
 end
 for _,item in ipairs(snap.teammates) do
  local t=arrival(item)
  if t<mateTime then bestMate,mateTime=item,t end
 end
 for _,item in ipairs(snap.opponents) do
  local t=arrival(item)
  if t<opponentTime then bestOpponent,opponentTime=item,t end
 end
 return {ours=ours,mate=bestMate,mateTime=mateTime,opponent=bestOpponent,opponentTime=opponentTime,
  win=ours+0.10<mateTime and ours+0.10<opponentTime}
end
-- Only ground-level loose balls trigger a slide; airborne passes use interception logic.
KEY.isGroundBall=function(root,ball,velocity,alreadyJumped)
 if not root or typeof(ball)~="Vector3" then return false end
 local height=ball.Y-root.Position.Y
 if height>3 or (not alreadyJumped and height< -7) then return false end
 return true
end
-- Do not take the post-dodge straight run into another nearby defender.
-- A player safely behind and no longer closing does not block the run.
KEY.safeOpenRunIfNoDodge=function(root,goal,snap)
 if not root or not goal or not snap or type(snap.opponents)~="table" then return false end
 local toward=flat(goal-root.Position)
 if toward.Magnitude<0.1 then return false end
 local forward=toward.Unit
 for _,enemy in ipairs(snap.opponents) do
  if enemy.pos then
   local offset=flat(enemy.pos-root.Position)
   local distance=offset.Magnitude
   if distance<24 then
    local relative=flat((enemy.flatVel or Vector3.zero)-root.AssemblyLinearVelocity)
    local closing=distance>0.1 and relative:Dot(-offset.Unit) or 0
    if offset:Dot(forward)>-3 or closing>2 then return false end
   end
  end
 end
 return true
end
-- Score sharp carry directions against all opponents and the nearby field.
KEY.carryTactics=function(character,root,goal,snap,now,dodgeUnavailable)
 local toGoal=flat(goal-root.Position)
 if toGoal.Magnitude<0.1 then return nil end
 local forward=toGoal.Unit
 local side=Vector3.new(-forward.Z,0,forward.X)
 local state=KEY.carryTacticsState
 if not state or state.character~=character then
  state={character=character,since=now,best=toGoal.Magnitude,bias=1,nextBias=0}
  KEY.carryTacticsState=state
 end
 if toGoal.Magnitude<state.best-3 then
  state.best=toGoal.Magnitude
  state.since=now
 elseif now-state.since>=2.2 then
  if toGoal.Magnitude<100 then state.repositionUntil=now+0.55 end
  state.best=toGoal.Magnitude
  state.since=now
 end
 local reposition=now<(state.repositionUntil or 0)
 local serverNow=workspace:GetServerTimeNow()
 local urgent=false
 local immediate=false
 local enemies={}
 local nearbyCount,nearestThreat=0,math.huge
 for _,item in ipairs(snap.opponents) do
  if item.root then
   local offset=flat(item.pos-root.Position)
   local distance=offset.Magnitude
   if distance<22 then nearbyCount+=1;nearestThreat=math.min(nearestThreat,distance) end
   local velocity=flat(item.flatVel or Vector3.zero)
   if velocity.Magnitude>24 then velocity=velocity.Unit*24 end
   local relative=velocity-flat(root.AssemblyLinearVelocity)
   local speed2=relative:Dot(relative)
   local t=speed2>0.01 and math.clamp(-offset:Dot(relative)/speed2,0,0.65) or 0
   local closest=(offset+relative*t).Magnitude
   local behind=offset:Dot(forward)<-3 and closest>8
    and (offset:Dot(relative)>=0 or closest>11)
   local attack=attacks[item.player]
   local sliding=attack and attack.kind=="slide" and type(attack.seen)=="number"
    and serverNow-attack.seen>=-0.1 and serverNow-attack.seen<0.8
   local recentKick=attack and attack.kind=="kick" and type(attack.releasedAt)=="number"
    and serverNow-attack.releasedAt>=-0.1 and serverNow-attack.releasedAt<0.65
   local kickWindup=attack and attack.kind=="kick" and type(attack.chargeStarted)=="number"
    and serverNow-attack.chargeStarted>=0.18 and serverNow-attack.chargeStarted<1.2
    and type(attack.seen)=="number" and serverNow-attack.seen<0.4
   local facing=item.root.CFrame and flat(item.root.CFrame.LookVector)
   local aimed=not facing or facing.Magnitude<0.1 or distance<0.1 or facing.Unit:Dot(-offset.Unit)>0.15
   local kickThreat=(recentKick or kickWindup) and aimed and distance<12
   if (not behind and distance<(dodgeUnavailable and 28 or 19))
    or (sliding and distance<18 and closest<11)
    or (recentKick and distance<18) or kickThreat then urgent=true end
   if (sliding and distance<12 and closest<8) or (not behind and distance<7)
    or (dodgeUnavailable and not behind and distance<11)
    or (recentKick and distance<10) or kickThreat then immediate=true end
   table.insert(enemies,{item=item,velocity=velocity,distance=distance,behind=behind,sliding=sliding,attack=attack,kickThreat=kickThreat})
  end
 end
 if not urgent and not reposition then return nil end
 if now>=(state.nextBias or 0) then
  state.bias=math.random(0,1)==0 and -1 or 1
  state.nextBias=now+0.45
 end
 if now<(state.nextChoice or 0) and state.direction and not immediate
  and nearbyCount==(state.nearbyCount or -1)
  and nearestThreat>=(state.nearestThreat or math.huge)-2 then return state.direction end
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Exclude
 local ignored={character}
 for _,item in ipairs(snap.players) do if item.character then table.insert(ignored,item.character) end end
 params.FilterDescendantsInstances=ignored
 pcall(function() params.RespectCanCollide=true end)
 local speed=math.clamp(flat(root.AssemblyLinearVelocity).Magnitude,14,20)
 local best,bestScore=nil,-math.huge
 for _,angle in ipairs({0,0.55,-0.55,1.05,-1.05,1.57,-1.57,2.25,-2.25,math.pi}) do
  local direction=CFrame.Angles(0,angle,0):VectorToWorldSpace(forward)
  local score=direction:Dot(forward)*(dodgeUnavailable and 2.5 or 7)
  score+=direction:Dot(side)*state.bias*0.25
  if reposition then score+=math.abs(direction:Dot(side))*2 end
  -- Reward a decisive cut only under immediate pressure; do not zigzag
  -- down an empty field. Retain direction briefly when danger is lower.
  if immediate then
   score+=math.abs(direction:Dot(side))*2.5
   if state.direction then score+=direction:Dot(state.direction)*0.65 end
  elseif state.direction then score+=direction:Dot(state.direction)*1.3 end
  local wall=workspace:Raycast(root.Position,direction*10,params)
  if wall and wall.Instance and wall.Instance:IsA("BasePart") and wall.Instance.CanCollide
   and math.abs(wall.Normal.Y)<0.5 then score-=60 end
  for _,enemy in ipairs(enemies) do
   local item=enemy.item
   local closest=math.huge
   local lastGap=enemy.distance
   local attack=enemy.attack
   local slideAge=enemy.sliding and IS_Slide.ready and IS_SlideAge(item.character,serverNow) or nil
   local slideDirection=attack and attack.direction
   if typeof(slideDirection)~="Vector3" or flat(slideDirection).Magnitude<0.1 then slideDirection=enemy.velocity end
   if flat(slideDirection).Magnitude<0.1 and item.root.CFrame then slideDirection=flat(item.root.CFrame.LookVector) end
   if typeof(slideDirection)=="Vector3" and flat(slideDirection).Magnitude>0.1 then slideDirection=flat(slideDirection).Unit else slideDirection=nil end
   for _,t in ipairs(dodgeUnavailable and {0.20,0.40,0.65,0.85} or {0.20,0.40,0.65}) do
    local predicted=item.pos+enemy.velocity*t
    if slideAge and slideDirection then
     local advance=math.max(0,IS_TravelAt(slideAge+t)-IS_TravelAt(slideAge))
     predicted=item.pos+slideDirection*advance
    end
    local momentum=flat(root.AssemblyLinearVelocity)
    local turnDelay=math.min(t,0.10)
    local own=root.Position+momentum*turnDelay+direction*speed*math.max(0,t-turnDelay)
    local gap=flat(own-predicted).Magnitude
    closest=math.min(closest,gap)
    lastGap=gap
   end
   local movingPast=enemy.behind and lastGap>enemy.distance
   if not movingPast then
    local safe=dodgeUnavailable and 24 or 15
    if item.keeper then safe=math.max(safe,KEY.keeperSafetyRange(root,item.root,goal,TUNE.KeeperCloseRange)) end
    if closest<safe then score-=(safe-closest)*(dodgeUnavailable and 7 or 3.2) end
    if dodgeUnavailable and not enemy.behind and enemy.distance<25 then
     local toward=flat(item.pos-root.Position)
     if toward.Magnitude>0.1 then
      score-=math.max(0,direction:Dot(toward.Unit))*(25-enemy.distance)*1.15
     end
    end
    if enemy.sliding and closest<10 then score-=(10-closest)*6.5 end
    if enemy.kickThreat and closest<9 then score-=(9-closest)*7 end
   end
  end
  for _,mate in ipairs(snap.teammates) do
   local gap=flat(root.Position+direction*8-(mate.pos+(mate.flatVel or Vector3.zero)*0.4)).Magnitude
   if gap<5 then score-=(5-gap)*0.4 end
  end
  if score>bestScore then best,bestScore=direction,score end
 end
 state.direction=best
 state.nearbyCount=nearbyCount
 state.nearestThreat=nearestThreat
 state.nextChoice=now+(immediate and 0.04 or 0.12)
 return best
end
-- Prefer a clear side or forward lane to retreating just because a defender
-- is nearby. Preserve the original escape for close or active attacks.
KEY.preferForwardCarry=function(character,root,goal,snap,direction)
 if not direction or direction.Magnitude<0.1 or not goal or not snap then return direction end
 local toward=flat(goal-root.Position)
 if toward.Magnitude<0.1 then return direction end
 local forward=toward.Unit
 if direction.Unit:Dot(forward)>-0.30 then return direction end
 local now=workspace:GetServerTimeNow()
 for _,item in ipairs(snap.opponents) do
  local off=flat(item.pos-root.Position)
  local distance=off.Magnitude
  local attack=attacks[item.player]
  local active=attack and type(attack.seen)=="number" and now-attack.seen>=-0.1
   and now-attack.seen<0.7 and (attack.kind=="slide" or attack.kind=="kick")
  local closing=0
  if item.root and distance>0.1 then
   local relative=flat(item.root.AssemblyLinearVelocity-root.AssemblyLinearVelocity)
   closing=math.max(0,relative:Dot((root.Position-item.pos).Unit))
  end
  -- Do not retreat merely because a defender is standing close. Preserve
  -- the emergency escape only for an active nearby attack or a crowd.
  if active and distance<8 and (closing>2 or distance<4) then return direction end
  if item.keeper and item.root and distance<KEY.keeperSafetyRange(root,item.root,goal,TUNE.KeeperCloseRange)+2 then
   return direction
  end
 end
 local side=Vector3.new(-forward.Z,0,forward.X)
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Exclude
 local ignored={character}
 for _,item in ipairs(snap.players) do if item.character then table.insert(ignored,item.character) end end
 params.FilterDescendantsInstances=ignored
 pcall(function() params.RespectCanCollide=true end)
 local best,bestScore=nil,-math.huge
 for _,candidate in ipairs({forward,(forward+side).Unit,(forward-side).Unit,side,-side}) do
  local wall=workspace:Raycast(root.Position,candidate*7,params)
  local blocked=wall and wall.Instance and wall.Instance:IsA("BasePart")
   and wall.Instance.CanCollide and math.abs(wall.Normal.Y)<0.5
  if not blocked then
   local landing=root.Position+candidate*5
   local clearance=24
   local safe=true
   for _,item in ipairs(snap.opponents) do
    local velocity=flat(item.flatVel or Vector3.zero)
    if velocity.Magnitude>24 then velocity=velocity.Unit*24 end
    local gap=flat(landing-(item.pos+velocity*0.3)).Magnitude
    local current=flat(item.pos-root.Position).Magnitude
    clearance=math.min(clearance,gap)
    if gap<7 or gap<current-3.5 then safe=false end
   end
   if safe then
    local score=candidate:Dot(forward)*2+math.min(clearance,18)*0.25
    if score>bestScore then best,bestScore=candidate,score end
   end
  end
 end
 return best or direction
end
-- Detect an opposing slide that is actually moving toward the bot.

KEY.incomingSlideTime=function(root)
 if not root or not moduleUsable(slide,"GetSlidingUntil") then return nil end
 local best=nil
 local serverNow=workspace:GetServerTimeNow()
 local function inspect(character)
  local enemy=character and character:FindFirstChild("HumanoidRootPart")
  local h=character and character:FindFirstChildOfClass("Humanoid")
  if not enemy or not h or h.Health<=0 then return end
  local offset=flat(enemy.Position-root.Position)
  local distance=offset.Magnitude
  if distance<=0.1 or distance>=18 then return end
  local ok,untilTime=pcall(slide.GetSlidingUntil,character)
  local enemyVel=flat(enemy.AssemblyLinearVelocity)
  local relative=enemyVel-flat(root.AssemblyLinearVelocity)
  local speed2=relative:Dot(relative)
  if ok and type(untilTime)=="number" and untilTime>serverNow
   and enemyVel:Dot(-offset.Unit)>2 and speed2>4 then
   local contact=math.clamp(-offset:Dot(relative)/speed2,0,0.8)
   local nearest=(offset+relative*contact).Magnitude
   if nearest<=6.5 and (best==nil or contact<best) then best=contact end
  end
 end
 for _,other in ipairs(Players:GetPlayers()) do
  if other~=player and isOpponent(other) then inspect(other.Character) end
 end
 for _,model in ipairs(KEY.matchNPCs()) do
  if IS_Slide.isNPCOpponent and IS_Slide.isNPCOpponent(model) then inspect(model) end
 end
 return best
end
-- Recognize a reachable airborne loose ball even when several players are
-- contesting it and the last owner is unknown. Ground pickups retain their
-- existing slide behavior.
KEY.airPickupApproach=function(root,ball,velocity)
 if not root or typeof(ball)~="Vector3" or typeof(velocity)~="Vector3" then return nil end
 local height=ball.Y-root.Position.Y
 if height<1.8 or height>9 then return nil end
 local offset=flat(ball-root.Position)
 local distance=offset.Magnitude
 if distance>24 then return nil end
 local relative=flat(velocity-root.AssemblyLinearVelocity)
 local closing=distance>0.05 and -relative:Dot(offset.Unit) or 0
 if distance>3.5 and closing<=1 then return nil end
 local t=distance<=3.5 and 0 or (distance-3.5)/closing
 if t>1.2 then return nil end
 local projected=(offset+relative*t).Magnitude
 if projected>5.5 then return nil end
 return t
end
-- A recently released ball heading into the player's path is treated as a pass.
KEY.pickupJumpReason=function(root,ball,velocity)
 if not root or not ball then return nil end
 local slideTime=KEY.incomingSlideTime(root)
 if slideTime then return "slide" end
 if KEY.airPickupApproach(root,ball,velocity) then return "air" end
 if typeof(velocity)~="Vector3" or type(KEY.lastBallOwner)~="number"
  or KEY.lastBallOwner==player.UserId or os.clock()-(KEY.lastBallOwnerAt or 0)>3 then return nil end
 local source=KEY.resolveBallActor(KEY.lastBallOwner)
 if not source or source==player then return nil end
 local ballVel=flat(velocity)
 local toPlayer=flat(root.Position-ball)
 if ballVel.Magnitude<6 or toPlayer.Magnitude<0.1 or ballVel:Dot(toPlayer.Unit)<2 then return nil end
 local offset=flat(ball-root.Position)
 local relative=ballVel-flat(root.AssemblyLinearVelocity)
 local speed2=relative:Dot(relative)
 if speed2<1 then return nil end
 local intercept=-offset:Dot(relative)/speed2
 if intercept>=0 and intercept<=1.4 and (offset+relative*intercept).Magnitude<=5.5 then return "pass" end
 return nil
end
KEY.jumpablePickup=function(root,ball,velocity,reason)
 if not reason then return false end
 if KEY.isGroundBall(root,ball,velocity,false) then return true end
 return (reason=="pass" or reason=="air") and math.abs(ball.Y-root.Position.Y)<=9
end
-- Keep an adaptive run direction during pickup jumps; consider only opposing slides and the keeper.
KEY.pickupAirSteer=function(character,root,owner,ball,goal,velocity,humanoid,now)
 local base=KEY.pickupAirMove
 if typeof(base)~="Vector3" or flat(base).Magnitude<0.05 then base=flat(root.AssemblyLinearVelocity) end
 if typeof(base)~="Vector3" or flat(base).Magnitude<0.05 then base=flat(root.CFrame.LookVector) end
 base=flat(base)
 if base.Magnitude<0.05 then return nil end
 base=base.Unit
 if owner==player.UserId then
  local toGoal=flat(goal-root.Position)
  if toGoal.Magnitude>1 then
   local blended=base*0.45+toGoal.Unit*0.55
   if blended.Magnitude>0.05 then base=blended.Unit end
  end
 elseif ball then
  local point=ball
  if typeof(velocity)=="Vector3" and humanoid then
   local snap=buildSnapshot(character,root)
   point=KEY.predictLooseBall(character,root,humanoid,ball,velocity,snap,now or os.clock()) or ball
  end
  local toBall=flat(point-root.Position)
  if toBall.Magnitude>1 then base=toBall.Unit end
 end
 local risks={}
 local serverNow=workspace:GetServerTimeNow()
 for _,other in ipairs(Players:GetPlayers()) do
  if other~=player and isOpponent(other) and other.Character then
   local enemy=other.Character:FindFirstChild("HumanoidRootPart")
   local h=other.Character:FindFirstChildOfClass("Humanoid")
   if enemy and h and h.Health>0 then
    local offset=flat(root.Position-enemy.Position)
    local dist=offset.Magnitude
    local vel=flat(enemy.AssemblyLinearVelocity)
    local activeSlide=false
    if dist<24 and moduleUsable(slide,"GetSlidingUntil") then
     local ok,untilTime=pcall(slide.GetSlidingUntil,other.Character)
     activeSlide=ok and type(untilTime)=="number" and untilTime>serverNow
      and (dist<0.1 or vel:Dot(offset.Unit)>1)
    end
    local keeper=(isGoalkeeper(other) or (IS_Slide.isKeeper and IS_Slide.isKeeper(other))) and dist<35
    if activeSlide or keeper then
     table.insert(risks,{root=enemy,velocity=vel,sliding=activeSlide,keeper=keeper})
    end
   end
  end
 end
 if #risks==0 then return base end
 local best,bestScore=base,-math.huge
 for _,angle in ipairs({0,0.5,-0.5,1.0,-1.0,1.5,-1.5,2.2,-2.2,math.pi}) do
  local candidate=CFrame.Angles(0,angle,0):VectorToWorldSpace(base)
  local score=candidate:Dot(base)*8
  for _,risk in ipairs(risks) do
   local nearest=math.huge
   for _,t in ipairs({0.15,0.30,0.50}) do
    local ownSpeed=humanoid and math.clamp(math.max(humanoid.WalkSpeed,flat(root.AssemblyLinearVelocity).Magnitude),14,30) or 18
    local me=root.Position+candidate*ownSpeed*t
    local enemy=risk.root.Position+risk.velocity*t
    nearest=math.min(nearest,flat(me-enemy).Magnitude)
   end
   if risk.sliding and nearest<10 then score-=(10-nearest)*5 end
   if risk.keeper then
    local safe=KEY.keeperSafetyRange(root,risk.root,goal,TUNE.KeeperCloseRange)
    if nearest<safe then score-=(safe-nearest)*3 end
   end
  end
  if score>bestScore then best,bestScore=candidate,score end
 end
 return best
end
KEY.startPickupAirJump=function(character,root,humanoid,run,defensive)
 if typeof(run)~="Vector3" or flat(run).Magnitude<0.05 then
  run=flat(root.AssemblyLinearVelocity)
 end
 if typeof(run)~="Vector3" or flat(run).Magnitude<0.05 then
  run=flat(root.CFrame.LookVector)
 end
 if flat(run).Magnitude<0.05 then return false end
 KEY.pickupAirCharacter=character
 KEY.pickupAirMove=flat(run).Unit
 KEY.pickupAirStarted=os.clock()
 KEY.pickupAirUntil=KEY.pickupAirStarted+0.8
 KEY.pickupAirSawAir=false
 KEY.pickupAirDefensive=defensive==true
 setMove(character,KEY.pickupAirMove)
 KEY.contestJump(humanoid,true,0.10)
 KEY.nextPickupJump=os.clock()+1.0
 return true
end
KEY.watchPickupJump=function(character,root,humanoid)
 if KEY.pickupJumpWatching or os.clock()<(KEY.nextPickupJump or 0) then return end
 KEY.pickupJumpWatching=true
 task.spawn(function()
  local deadline=os.clock()+3
  while alive and playing and player.Character==character and root.Parent and os.clock()<deadline do
   local dt=RunService.Heartbeat:Wait()
   if not alive or not playing or player.Character~=character or KEY.inKeeperMode()
    or KEY.faceoffActiveUntil or SHOT.chargingShot or KEY.shotHeld then break end
   local owner,ball,known,velocity=ballInfo()
   if not known or (owner~=nil and owner~=0) or not ball or detectDeadBall(ball,owner) then break end
   local jumpReason=KEY.pickupJumpReason(root,ball,velocity)
   if not KEY.jumpablePickup(root,ball,velocity,jumpReason) then break end
   -- Ground pickups slide unless a slide is actually arriving at the player.
   if KEY.isGroundBall(root,ball,velocity,false) and jumpReason~="slide" and jumpReason~="pass" then break end
   if jumpReason~="pass" and jumpReason~="air" and KEY.findRaceOpponent(root,ball) and not KEY.incomingSlideTime(root) then break end
   local offset=flat(ball-root.Position)
   local distance=offset.Magnitude
   if distance>28 then break end
   local relative=flat((typeof(velocity)=="Vector3" and velocity or Vector3.zero)-root.AssemblyLinearVelocity)
   local closing=distance>0.01 and -relative:Dot(offset.Unit) or 0
   local frame=math.clamp(dt,1/240,1/30)
   -- Keep moving-ball timing unchanged; stationary ground pickups get a small lead.
   local speed=typeof(velocity)=="Vector3" and flat(velocity).Magnitude or 0
   local groundPickupLead=speed<3 and 0.075 or 0
   local airArrival=jumpReason=="air" and KEY.airPickupApproach(root,ball,velocity) or nil
   local airReady=airArrival~=nil and airArrival<=0.24
   local passReady=distance>3.5 and closing>1 and distance-3.5<=closing*(frame*0.8+groundPickupLead)+0.10
   if (airReady or passReady) and humanoid.FloorMaterial~=Enum.Material.Air and not KEY.jumpHeld then
    local run=KEY.ownedMove
    if typeof(run)~="Vector3" or flat(run).Magnitude<0.05 then run=offset.Unit end
    KEY.startPickupAirJump(character,root,humanoid,run,false)
    break
   end
  end
  KEY.pickupJumpWatching=false
 end)
end


-- Learn only from measured faceoffs, grouped by starting distance. Small
-- bounded probes are compared against the original timing and win rate.
KEY.faceoffFile="FrostFaceoffLearning_"..tostring(game.PlaceId)..".json"
KEY.faceoffLearn=type(env.FrostFaceoffLearning)=="table" and env.FrostFaceoffLearning or nil
if not KEY.faceoffLearn or KEY.faceoffLearn.placeId~=game.PlaceId or type(KEY.faceoffLearn.groups)~="table" then
 KEY.faceoffLearn={placeId=game.PlaceId,groups={}}
 if type(isfile)=="function" and type(readfile)=="function" then
  pcall(function()
   if isfile(KEY.faceoffFile) then
    local raw=readfile(KEY.faceoffFile)
    if type(raw)=="string" and #raw<30000 then
     local data=game:GetService("HttpService"):JSONDecode(raw)
     if type(data)=="table" and data.placeId==game.PlaceId and type(data.groups)=="table" then KEY.faceoffLearn=data end
    end
   end
  end)
 end
end
env.FrostFaceoffLearning=KEY.faceoffLearn
KEY.faceoffOffsets={0,-1.5,1.5}
KEY.beginFaceoffTrial=function(character,distance,now)
 if KEY.faceoffTrial or type(distance)~="number" or distance<5 or distance>75 then return end
 local bucket=tostring(math.floor(distance/10+0.5)*10)
 local groups=KEY.faceoffLearn.groups
 local group=groups[bucket]
 if type(group)~="table" or type(group.variants)~="table" then
  group={trials=0,variants={{n=0,wins=0,total=0},{n=0,wins=0,total=0},{n=0,wins=0,total=0}}}
  groups[bucket]=group
 end
 for i=1,3 do
  local v=group.variants[i]
  if type(v)~="table" or type(v.n)~="number" or type(v.wins)~="number" or type(v.total)~="number"
   or v.n<0 or v.wins<0 or v.wins>v.n then group.variants[i]={n=0,wins=0,total=0} end
 end
 group.trials=math.max(0,tonumber(group.trials) or 0)
 local baseline=group.variants[1]
 local selected=1
 if baseline.n>=3 and baseline.wins>=2 then
  local minRate=math.max(0,baseline.wins/baseline.n-0.10)
  local best=baseline.total/baseline.wins
  for i=2,3 do
   local variant=group.variants[i]
   if variant.n>=3 and variant.wins>=2 and variant.wins/variant.n>=minRate then
    local average=variant.total/variant.wins
    if average+0.05<best then best=average;selected=i end
   end
  end
  -- Probe only once every four faceoffs, leaving the proven setting in use otherwise.
  if group.trials%4==3 then selected=(math.floor(group.trials/4)%2)+2 end
 end
 local released=KEY.faceoffReleaseAt
 local started=released and now-released>=0 and now-released<=2 and released or now
 KEY.faceoffTrial={character=character,start=started,index=selected,group=group,action=false}
end
KEY.finishFaceoffTrial=function(owner,now)
 local trial=KEY.faceoffTrial
 if not trial then return end
 if trial.character~=player.Character or not alive or not playing then KEY.faceoffTrial=nil;return end
 local elapsed=now-trial.start
 if elapsed>8 then KEY.faceoffTrial=nil;return end
 if owner==nil or owner==0 then return end
 KEY.faceoffTrial=nil
 -- Do not learn from a teammate's pass or a possession before our faceoff action.
 if not trial.action or elapsed<0.1 then return end
 local variant=trial.group.variants[trial.index]
 variant.n+=1
 trial.group.trials=(trial.group.trials or 0)+1
 if owner==player.UserId then variant.wins+=1;variant.total+=elapsed end
 if type(writefile)=="function" then
  pcall(function()
   local encoded=game:GetService("HttpService"):JSONEncode(KEY.faceoffLearn)
   writefile(KEY.faceoffFile,encoded)
  end)
 end
end
-- Observe the actual kickoff freeze outside the movement planner too. Some
-- movement branches return early and must not hide the freeze transition.
KEY.updateFaceoffClock=function(now)
 local kickoff=getModule("Client.Gameplay.KickoffFreeze")
 local frozen=nil
 if kickoff and type(kickoff.IsFrozen)=="function" then
  local ok,value=pcall(kickoff.IsFrozen)
  if ok and type(value)=="boolean" then frozen=value end
 end
 if frozen==true and not KEY.faceoffSawFreeze then
  KEY.wingFaceoff=nil;KEY.faceoffTrial=nil;KEY.faceoffActiveUntil=nil
  KEY.faceoffSawFreeze=true
  KEY.faceoffToken=(KEY.faceoffToken or 0)+1
 elseif frozen==false and KEY.faceoffSawFreeze then
  KEY.faceoffSawFreeze=false;KEY.nextFaceoff=0
  KEY.faceoffReleaseAt=now;KEY.faceoffActiveUntil=now+7
 end
 return frozen
end
-- Remember a verified opposing goalkeeper briefly after they leave their area.
KEY.trackOpposingKeeper=function()
 local now=os.clock()
 if now<(KEY.nextOppKeeperScan or 0) then return end
 KEY.nextOppKeeperScan=now+0.25
 local character=player.Character
 local goal=character and opposingGoal(character)
 local myTeam=character and teamName(character)
 if not character or not goal or not myTeam then return end
 local chosen,chosenDistance=nil,math.huge
 for _,other in ipairs(Players:GetPlayers()) do
  if other~=player and other.Character and isOpponent(other) and (isGoalkeeper(other) or (IS_Slide.isKeeper and IS_Slide.isKeeper(other))) then
   local r=other.Character:FindFirstChild("HumanoidRootPart")
   local h=other.Character:FindFirstChildOfClass("Humanoid")
   if r and h and h.Health>0 then
    local d=flat(r.Position-goal).Magnitude
    if d<chosenDistance then chosen={character=other.Character,player=other,team=myTeam,seen=now};chosenDistance=d end
   end
  end
 end
 if KEY.matchNPCs and KEY.npcTeam then
  for _,model in ipairs(KEY.matchNPCs()) do
   local r=model:FindFirstChild("HumanoidRootPart")
   local h=model:FindFirstChildOfClass("Humanoid")
   local otherTeam=KEY.npcTeam(model)
   if r and h and h.Health>0 and otherTeam and otherTeam~=myTeam then
    local keeper=IS_Slide.isKeeper and IS_Slide.isKeeper(model)
    if not keeper and moduleUsable(matchSettings,"IsGoalkeeperCharacter") then
     local ok,result=pcall(matchSettings.IsGoalkeeperCharacter,model)
     keeper=ok and result==true
    end
    local d=flat(r.Position-goal).Magnitude
    if keeper and d<chosenDistance then chosen={character=model,team=myTeam,seen=now};chosenDistance=d end
   end
  end
 end
 if chosen then KEY.lastOppKeeper=chosen end
end
-- Keep the opposing keeper distinct from field players while they clear.
KEY.opponentKeeperClear=function(character,owner,ball,goal)
 if not ball or not goal or owner==player.UserId then return nil end
 if type(owner)=="number" and owner~=0 then
  local carrier=KEY.resolveBallActor(owner)
  if carrier and sameTeam(carrier) then return nil end
 end
 local mine=teamName(character)
 if not mine then return nil end
 local best,bestGap=nil,math.huge
 local function consider(model,actor,verified)
  if not model or not model:IsDescendantOf(workspace) then return end
  local r=model:FindFirstChild("HumanoidRootPart")
  local h=model:FindFirstChildOfClass("Humanoid")
  if not r or not h or h.Health<=0 then return end
  local distanceToGoal=flat(r.Position-goal).Magnitude
  local gap=flat(ball-r.Position).Magnitude
  local resolved=KEY.resolveBallActor(owner)
  local owns=resolved~=nil and (resolved==actor or resolved==model)
  -- If role replication is unavailable, a ball at the feet of a character in
  -- the goalmouth is only treated as a keeper clearance for a short window.
  local inferred=not verified and distanceToGoal<=12 and gap<=5
  if (verified or inferred) and distanceToGoal<=45 and (owns or gap<=8) and gap<bestGap then
   best,bestGap={character=model,player=actor,root=r},gap
  end
 end
 local remembered=KEY.lastOppKeeper
 if remembered and remembered.character and remembered.team==mine
  and os.clock()-(remembered.seen or 0)<12 then
  consider(remembered.character,remembered.player,true)
 end
 for _,other in ipairs(Players:GetPlayers()) do
  if other~=player and other.Character and isOpponent(other) then
   local role=isGoalkeeper(other) or other:GetAttribute("ActiveGoalkeeper")==true
    or other.Character:GetAttribute("ActiveGoalkeeper")==true
   consider(other.Character,other,role)
  end
 end
 for _,model in ipairs(KEY.matchNPCs()) do
  local theirs=KEY.npcTeam(model)
  local npcRoot=model:FindFirstChild("HumanoidRootPart")
  -- An unlabelled bot immediately in front of the opposite goal can still
  -- be the clearing keeper; only infer this while the ball is at their feet.
  local nearOpposingMouth=not theirs and npcRoot and flat(npcRoot.Position-goal).Magnitude<=12
   and flat(ball-npcRoot.Position).Magnitude<=5
  if (theirs and theirs~=mine) or nearOpposingMouth then
   local role=model:GetAttribute("ActiveGoalkeeper")==true or model:GetAttribute("IsGoalkeeper")==true
   if not role and moduleUsable(matchSettings,"IsGoalkeeperCharacter") then
    local ok,result=pcall(matchSettings.IsGoalkeeperCharacter,model)
    role=ok and result==true
   end
   consider(model,model,role)
  end
 end
 if best then
  KEY.keeperClearState={character=best.character,player=best.player,untilTime=os.clock()+0.85}
  return best
 end
 local rec=KEY.keeperClearState
 if rec and os.clock()<rec.untilTime and rec.character and rec.character:IsDescendantOf(workspace) then
  local r=rec.character:FindFirstChild("HumanoidRootPart")
  if r and flat(ball-r.Position).Magnitude<18 and flat(r.Position-goal).Magnitude<45 then
   return {character=rec.character,player=rec.player,root=r}
  end
 end
 KEY.keeperClearState=nil
 return nil
end
KEY.markFieldDuringKeeperClear=function(character,root,goal,keeper)
 local own=ownGoalPoint(character)
 if not own then return nil end
 local mine=teamName(character)
 local best,bestScore=nil,-math.huge
 local function consider(model,actor)
  if not model or model==keeper.character or not model:IsDescendantOf(workspace) then return end
  local r=model:FindFirstChild("HumanoidRootPart")
  local hum=model:FindFirstChildOfClass("Humanoid")
  if not r or not hum or hum.Health<=0 then return end
  if moduleUsable(matchSettings,"IsGoalkeeperCharacter") then
   local ok,value=pcall(matchSettings.IsGoalkeeperCharacter,model)
   if ok and value==true then return end
  end
  local towardOwn=flat(own-r.Position)
  if towardOwn.Magnitude<0.1 then return end
  local point=r.Position+towardOwn.Unit*6
  if flat(point-keeper.root.Position).Magnitude<22 then return end
  local score=-flat(point-root.Position).Magnitude*0.4-flat(r.Position-own).Magnitude*0.1
  if score>bestScore then best,bestScore=point,score end
 end
 for _,other in ipairs(Players:GetPlayers()) do
  if other~=player and isOpponent(other) then consider(other.Character,other) end
 end
 for _,model in ipairs(KEY.matchNPCs()) do
  local theirs=KEY.npcTeam(model)
  if mine and theirs and theirs~=mine then consider(model,nil) end
 end
 if not best then
  -- Hold a midfield lane rather than camping in the keeper's face.
  best=own+(goal-own)*0.48
 end
 return Vector3.new(best.X,root.Position.Y,best.Z)
end
-- Only curve when that keeper is outside the keeper area and near the shot lane.
KEY.outsideKeeperForCurve=function(character,root,goal,goalSize)
 local rec=KEY.lastOppKeeper
 if not rec or os.clock()-(rec.seen or 0)>12 or rec.team~=teamName(character)
  or not rec.character or not rec.character:IsDescendantOf(workspace) then return nil end
 if rec.player and (rec.player.Character~=rec.character or not isOpponent(rec.player)) then return nil end
 if not rec.player then
  local otherTeam=KEY.npcTeam(rec.character)
  if not otherTeam or otherTeam==rec.team then return nil end
 end
 local r=rec.character:FindFirstChild("HumanoidRootPart")
 local h=rec.character:FindFirstChildOfClass("Humanoid")
 local own=ownGoalPoint(character)
 if not r or not h or h.Health<=0 or not own then return nil end
 local pitch=flat(goal-own)
 local toGoal=flat(goal-root.Position)
 if pitch.Magnitude<1 or toGoal.Magnitude<1 then return nil end
 local axis=pitch.Unit
 local lateral=Vector3.new(-axis.Z,0,axis.X)
 local offset=flat(r.Position-goal)
 local depth=-offset:Dot(axis)
 local setting=getModule("Modules.Gameplay.GoalkeeperPositioning")
 local constants=setting and setting.Constants or {}
 local areaDepth=tonumber(constants.GoalkeeperAreaDepth) or 28
 local halfWidth=tonumber(constants.GoalHalfWidth) or 21
 if depth>=-2 and depth<=areaDepth and math.abs(offset:Dot(lateral))<=halfWidth then return nil end
 local rel=flat(r.Position-root.Position)
 local along=rel:Dot(toGoal.Unit)
 local laneGap=(rel-toGoal.Unit*along).Magnitude
 if along<0 or along>toGoal.Magnitude+3 or laneGap>math.max(10,(goalSize and goalSize.X or 20)) then return nil end
 return {root=r,pos=r.Position,velocity=flat(r.AssemblyLinearVelocity)}
end
-- Infer AI possession from an ownership marker or a ball moving with a nearby teammate.
KEY.allyBotCarrier=function(character,owner,ball,velocity)
 if not ball or owner==player.UserId then return nil end
 local resolved=KEY.resolveBallActor(owner)
 if resolved then
  if resolved:IsA("Model") and sameTeam(resolved) then return resolved:FindFirstChild("HumanoidRootPart") end
  return nil
 end
 local mine=teamName(character)
 if not mine then return nil end
 local best,bestGap=nil,math.huge
 for _,model in ipairs(KEY.matchNPCs()) do
  local r=model:FindFirstChild("HumanoidRootPart")
  local hum=model:FindFirstChildOfClass("Humanoid")
  if r and hum and hum.Health>0 and KEY.npcTeam(model)==mine then
   local gap=flat(ball-r.Position).Magnitude
   if gap<5 and math.abs(ball.Y-r.Position.Y)<7 then
    local marked=model:GetAttribute("HasBall")==true or model:GetAttribute("PossessingBall")==true
    -- A stationary teammate goalkeeper with the ball at their feet is treated as the likely carrier.
    if not marked and gap<=2.5 and moduleUsable(matchSettings,"IsGoalkeeperCharacter") then
     local ok,isKeeper=pcall(matchSettings.IsGoalkeeperCharacter,model)
     if ok and isKeeper==true then marked=true end
    end
    for _,name in ipairs({"UserId","ActorId","PlayerId","OwnerId"}) do
     local value=model:GetAttribute(name)
     if owner~=nil and owner~=0 and value~=nil and tostring(value)==tostring(owner) then marked=true end
    end
    local bv=typeof(velocity)=="Vector3" and flat(velocity) or Vector3.zero
    local rv=flat(r.AssemblyLinearVelocity)
    local movingTogether=gap<3.5 and rv.Magnitude>2 and (bv-rv).Magnitude<4
    -- An unresolved owner ID alone does not identify this nearby teammate.
    if (marked or movingTogether) and gap<bestGap then best,bestGap=r,gap end
   end
  end
 end
 return best
end
KEY.openSupportPoint=function(character,root,anchor,goal,snap)
 local own=ownGoalPoint(character)
 local axis=own and flat(goal-own) or flat(goal-anchor)
 if axis.Magnitude<0.1 then return nil end
 axis=axis.Unit
 local side=Vector3.new(-axis.Z,0,axis.X)
 local best,bestScore=nil,-math.huge
 local threats={}
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Exclude
 local ignored={character}
 if snap then
  for _,item in ipairs(snap.players) do if item.character then table.insert(ignored,item.character) end end
  for _,item in ipairs(snap.opponents) do table.insert(threats,item.root) end
 end
 params.FilterDescendantsInstances=ignored
 pcall(function()params.RespectCanCollide=true end)
 local mine=teamName(character)
 for _,model in ipairs(KEY.matchNPCs()) do
  local r=model:FindFirstChild("HumanoidRootPart")
  local hum=model:FindFirstChildOfClass("Humanoid")
  local otherTeam=KEY.npcTeam(model)
  if r and hum and hum.Health>0 and (not snap or not snap.byPlayer[model]) and (not mine or not otherTeam or mine~=otherTeam) then table.insert(threats,r) end
 end
 for _,advance in ipairs({-6,8,15,25,35}) do
  for _,width in ipairs({-25,-15,15,25}) do
   local candidate=anchor+axis*advance+side*width
   local distanceFromGoal=flat(candidate-goal).Magnitude
   local score=math.min(flat(candidate-anchor).Magnitude,35)*0.25-flat(candidate-root.Position).Magnitude*0.06
   if distanceFromGoal<28 then score-=(28-distanceFromGoal)*3 end
   if own then
    local fieldLength=flat(goal-own).Magnitude
    local depth=flat(candidate-own):Dot(axis)
    if depth<6 or depth>fieldLength-8 then score-=80 end
   end
   local travel=flat(candidate-root.Position)
   if travel.Magnitude>0.1 then
    local wall=workspace:Raycast(root.Position,travel,params)
    if wall and wall.Instance and wall.Instance:IsA("BasePart") and wall.Instance.CanCollide
     and math.abs(wall.Normal.Y)<0.5 then score-=80 end
   end
   if snap then
    for _,mate in ipairs(snap.teammates) do
     if mate.pos then
      local gap=flat(candidate-(mate.pos+(mate.flatVel or Vector3.zero)*0.25)).Magnitude
      if gap<12 then score-=(12-gap)*1.5 end
     end
    end
   end
   for _,enemy in ipairs(threats) do
    if enemy and enemy.Parent then
     local predicted=enemy.Position+flat(enemy.AssemblyLinearVelocity)*0.3
     local gap=flat(candidate-predicted).Magnitude
     if gap<20 then score-=(20-gap)*2.5 end
     local passingLane=laneClearance(flat(anchor),flat(candidate),flat(predicted))
     if passingLane<7 then score-=(7-passingLane)*2 end
    end
   end
   if score>bestScore then best,bestScore=candidate,score end
  end
 end
 return best and Vector3.new(best.X,root.Position.Y,best.Z) or nil
end
-- Confirm that a loose ball is stationary from both velocity and recent positions.
KEY.stationaryGroundBall=function(character,ball,velocity,now)
 if typeof(velocity)=="Vector3" and velocity.Magnitude>1.2 then
  KEY.stationaryGroundSample=nil
  return false,false
 end
 local sample=KEY.stationaryGroundSample
 if not sample or sample.character~=character or now-sample.time>0.35 then
  KEY.stationaryGroundSample={character=character,position=ball,time=now}
  return false,true
 end
 if (ball-sample.position).Magnitude>0.3 then
  KEY.stationaryGroundSample={character=character,position=ball,time=now}
  return false,false
 end
 if now-sample.time<0.05 then return false,true end
 return true,false
end

-- Jump while running toward the ball; slide as soon as the jump is observed.
KEY.stationaryJumpSlide=function(character,root,humanoid,ball)
 if KEY.stationaryJumpPending or not alive or not playing or not root.Parent then return false end
 local toward=flat(ball-root.Position)
 if toward.Magnitude<0.1 then return false end
 KEY.cancelBallSlide()
 local token=KEY.ballSlideToken
 local pending={character=character,token=token,ball=ball}
 KEY.stationaryJumpPending=pending
 KEY.looseMoveDirection=toward.Unit
 KEY.looseMoveUntil=os.clock()+0.4
 setMove(character,KEY.looseMoveDirection)
 KEY.releaseJump()
 KEY.contestJump(humanoid,true,0.10)
 humanoid.Jump=true
 pcall(function()humanoid:ChangeState(Enum.HumanoidStateType.Jumping)end)
 task.spawn(function()
  local deadline=os.clock()+0.30
  repeat
   RunService.Heartbeat:Wait()
   if not alive or not playing or player.Character~=character or not root.Parent
    or KEY.stationaryJumpPending~=pending or KEY.ballSlideToken~=token or KEY.inKeeperMode()
    or SHOT.chargingShot or KEY.shotHeld or UIS:GetFocusedTextBox()
    or UIS:IsKeyDown(Enum.KeyCode.W) or UIS:IsKeyDown(Enum.KeyCode.A)
    or UIS:IsKeyDown(Enum.KeyCode.S) or UIS:IsKeyDown(Enum.KeyCode.D) then break end
   local owner,current,known,velocity=ballInfo()
   if not known or (owner~=nil and owner~=0) or not current or detectDeadBall(current,owner)
    or (current-pending.ball).Magnitude>0.6
    or (typeof(velocity)=="Vector3" and velocity.Magnitude>1.2) then break end
   local delta=flat(current-root.Position)
   if delta.Magnitude>0.1 then
    KEY.looseMoveDirection=delta.Unit
    KEY.looseMoveUntil=deadline
    setMove(character,delta.Unit)
   end
   local stateOk,state=pcall(function()return humanoid:GetState()end)
   local started=humanoid.FloorMaterial==Enum.Material.Air
    or (stateOk and (state==Enum.HumanoidStateType.Jumping or state==Enum.HumanoidStateType.Freefall))
    or root.AssemblyLinearVelocity.Y>1
   if started then
    KEY.stationaryJumpPending=nil
    if KEY.beginBallSlide(character,root) then
     UI.playButton.Text="Auto: JUMP SLIDE TO BALL"
    else
     KEY.nextStationaryJumpRetry=os.clock()+0.35
     KEY.cancelBallSlide()
    end
    return
   end
   humanoid.Jump=true
  until os.clock()>=deadline
  if KEY.stationaryJumpPending==pending then
   KEY.nextStationaryJumpRetry=os.clock()+0.35
   KEY.cancelBallSlide()
  end
 end)
 return true
end

-- Check each physics frame so normal movement states cannot hide a ground-ball opportunity.
KEY.groundBallSlideWatch=function()
 if not alive or not playing or cfg.dryRun or KEY.spawnPending or os.clock()<(KEY.keeperResetHoldUntil or 0) or SHOT.chargingShot or KEY.shotHeld
  or KEY.inKeeperMode() or KEY.stationaryJumpPending or KEY.jumpHeld or os.clock()<(KEY.nextLooseContest or 0)
  or os.clock()-SHOT.lastTackle<1.2 then return end
 if UIS:GetFocusedTextBox() or UIS:IsKeyDown(Enum.KeyCode.W) or UIS:IsKeyDown(Enum.KeyCode.A)
  or UIS:IsKeyDown(Enum.KeyCode.S) or UIS:IsKeyDown(Enum.KeyCode.D) then return end
 local now=os.clock()
 if KEY.faceoffActiveUntil and now<KEY.faceoffActiveUntil then return end
 local character=player.Character
 local root=character and character:FindFirstChild("HumanoidRootPart")
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 if not root or not humanoid or humanoid.Health<=0 or humanoid.FloorMaterial==Enum.Material.Air
  or (KEY.pickupAirCharacter==character and now<(KEY.pickupAirUntil or 0)) then return end
 local owner,ball,known,velocity=ballInfo()
 local enemyGoal=opposingGoal(character)
 if not known or (owner~=nil and owner~=0) or not ball or detectDeadBall(ball,owner)
  or not KEY.isGroundBall(root,ball,velocity,false) or KEY.allyBotCarrier(character,owner,ball,velocity)
  or (enemyGoal and KEY.opponentKeeperClear(character,owner,ball,enemyGoal)) then return end
 local delta=flat(ball-root.Position)
 local distance=delta.Magnitude
 if distance<0.1 or distance>30 then return end
 local stationary,sampling=KEY.stationaryGroundBall(character,ball,velocity,now)
 -- Incoming passes use the receiving jump, rather than the ground-ball slide.
 local reason=KEY.pickupJumpReason(root,ball,velocity)
 if reason=="pass" then
  if distance<24 then KEY.watchPickupJump(character,root,humanoid) end
  return
 end
 -- Preserve the separate jump response to an opponent sliding into us.
 local impact=KEY.incomingSlideTime(root)
 if impact and impact<=0.22 then return end
 local ballVelocity=typeof(velocity)=="Vector3" and flat(velocity) or Vector3.zero
 local relative=flat(root.AssemblyLinearVelocity)-ballVelocity
 local closing=relative:Dot(delta.Unit)
 local commanded=KEY.ownedMove and flat(KEY.ownedMove) or Vector3.zero
 local movingToward=commanded.Magnitude>0.1 and commanded.Unit:Dot(delta.Unit)>0.4
 if closing<1 and not movingToward and distance>5 then return end
 -- Estimate distance crossed before E takes effect, with room for network delay.
 local startDistance=math.clamp(7+math.max(0,closing)*0.32,10,20)
 -- Outside faceoffs, wait until nearly at the ball before jumping.
 local jumpDistance=math.clamp(1.35+math.max(0,closing)*0.075,1.8,3.25)
 if stationary or sampling then
  if stationary and distance<=jumpDistance and now>=(KEY.nextStationaryJumpRetry or 0)
   and KEY.stationaryJumpSlide(character,root,humanoid,ball) then
   UI.playButton.Text="Auto: JUMP SLIDE TO BALL"
  end
  return
 end
 if distance<=startDistance and KEY.beginBallSlide(character,root) then
  UI.playButton.Text="Auto: SLIDE TO BALL"
 end
end

-- Give the controller a physics frame to face a nearby opponent before E.

KEY.queueDefensiveTackle=function(character,root,actor,enemyRoot)
 if KEY.defensiveSlideQueued or not actor or not enemyRoot or not enemyRoot.Parent then return false end
 if cfg.dryRun then return tryTackle(actor) end
 local function valid()
  if not alive or not playing or player.Character~=character or not root.Parent or not enemyRoot.Parent
   or KEY.inKeeperMode() or SHOT.chargingShot or KEY.shotHeld or UIS:GetFocusedTextBox()
   or UIS:IsKeyDown(Enum.KeyCode.W) or UIS:IsKeyDown(Enum.KeyCode.A)
   or UIS:IsKeyDown(Enum.KeyCode.S) or UIS:IsKeyDown(Enum.KeyCode.D) then return false end
  local owner,_,known=ballInfo()
  local liveHolder=known and KEY.resolveBallActor(owner) or nil
  return liveHolder==actor and isOpponent(actor) and not isGoalkeeper(actor)
   and not opponentDodging(actor) and math.abs(enemyRoot.Position.Y-root.Position.Y)<=6
 end
 local function toward()
  local delta=flat(enemyRoot.Position-root.Position)
  local velocity=flat(enemyRoot.AssemblyLinearVelocity)
  local lead=velocity*0.12
  if lead.Magnitude>3 then lead=lead.Unit*3 end
  local aim=delta+lead
  if aim.Magnitude<0.3 then aim=velocity end
  if aim.Magnitude<0.3 then aim=flat(root.CFrame.LookVector) end
  return aim.Magnitude>0.1 and aim.Unit or nil
 end
 KEY.defensiveSlideQueued=true
 task.spawn(function()
  local fired=false
  local ok,err=pcall(function()
   if not valid() then return end
   -- A very close stationary target can be passed before the hitbox starts.
   -- Open a little room first, for at most 0.22 seconds.
   local start=os.clock()
   for _=1,12 do
    if not valid() then return end
    local gap=flat(root.Position-enemyRoot.Position)
    local enemySpeed=flat(enemyRoot.AssemblyLinearVelocity).Magnitude
    if gap.Magnitude>=5 or enemySpeed>3 or os.clock()-start>=0.22 then break end
    local away=gap.Magnitude>0.3 and gap.Unit or -flat(root.CFrame.LookVector)
    if away.Magnitude<0.1 then break end
    setMove(character,away.Unit)
    RunService.Heartbeat:Wait()
   end
   if not valid() then return end
   -- Let the body turn toward the target, but never wait indefinitely.
   local aim=toward()
   if not aim then return end
   for _=1,4 do
    if not valid() then return end
    aim=toward()
    if not aim then return end
    setMove(character,aim)
    local facing=flat(root.CFrame.LookVector)
    if facing.Magnitude>0.1 and facing.Unit:Dot(aim)>0.82 then break end
    RunService.Heartbeat:Wait()
   end
   if not valid() or flat(enemyRoot.Position-root.Position).Magnitude>10 then return end
   aim=toward() or aim
   setMove(character,aim)
   local before=SHOT.lastTackle
   if not tryTackle(actor) or SHOT.lastTackle<=before then return end
   local now=os.clock()
   KEY.looseMoveDirection=aim
   KEY.looseMoveUntil=now+0.35
   KEY.ballSlideUntil=now+0.35
   KEY.defensiveSlideTarget=actor
   UI.playButton.Text="Auto: DEFEND: SLIDE"
   enterState("DEFEND","SLIDE")
   fired=true
  end)
  KEY.defensiveSlideQueued=false
  if not ok then warn("[Autoplay] Tackle: "..tostring(err)) end
  if fired then
   -- Keep aiming at the moving opponent during the initial slide.
   local deadline=os.clock()+0.30
   for _=1,20 do
    if not alive or not playing or player.Character~=character or not root.Parent or not enemyRoot.Parent
     or opponentDodging(actor) or os.clock()>=deadline then break end
    local aim=toward()
    if aim then KEY.looseMoveDirection=aim end
    RunService.Heartbeat:Wait()
   end
  end
 end)
 return true
end


KEY.findMissedKeeper=function(root,snap,insideBox)
 if not root or not snap then return nil,nil end
 for _,item in ipairs(snap.opponents) do
  if item.keeper and item.root and (item.diving or item.recentDive) and type(item.diveAge)=="number"
   and item.diveAge>=0.10 and item.diveAge<0.85 then
   local gap=flat(item.pos-root.Position)
   local distance=gap.Magnitude
   local relative=flat(item.flatVel or Vector3.zero)-flat(root.AssemblyLinearVelocity)
   local speed2=relative:Dot(relative)
   local t=speed2>0.01 and math.clamp(-gap:Dot(relative)/speed2,0,0.35) or 0
   local nearest=(gap+relative*t).Magnitude
   local separating=gap:Dot(relative)>=0
   if distance<=38 and ((distance>=6.5 and nearest>=8.5)
    or (separating and distance>=4.5 and nearest>=4.5)
    or (insideBox and (separating or speed2<1) and item.diveAge>=0.15 and distance>=1.5 and nearest>=1.5)
    or (insideBox and item.diveAge>=0.28 and distance>=2.5 and nearest>=2.0)) then return item,distance end
  end
 end
 return nil,nil
end
-- Watch for a missed dive even while the movement state is finishing a slide.
KEY.watchMissedDive=function()
 local now=os.clock()
 if now<(KEY.nextMissedDiveWatch or 0) then return end
 KEY.nextMissedDiveWatch=now+0.08
 local character=player.Character
 local root=character and character:FindFirstChild("HumanoidRootPart")
 if not root or KEY.inKeeperMode() then return end
 local owner,_,known=ballInfo()
 if not known or owner~=player.UserId then KEY.recentMissedDive=nil;return end
 local goal,frame=opposingGoal(character)
 if not goal or not frame then KEY.lobStatus="goal not identified";return end
 if flat(goal-root.Position).Magnitude>KEY.lobMaxRange then KEY.lobStatus="outside lob range ("..math.floor(flat(goal-root.Position).Magnitude).." studs)";return end
 if not KEY.frontShotZone(character,root,true) and not KEY.wideShotZone(character,root,false) then KEY.lobStatus="outside shooting angle";return end
 local snap=buildSnapshot(character,root)
 updateKeeperMemory(snap,frame)
 local chosen=KEY.findMissedKeeper(root,snap,KEY.inNoFlickBox(character,root))
 if not chosen and now>=(KEY.lobStatusUntil or 0) then
  local keeper=nil
  for _,item in ipairs(snap.opponents) do if item.keeper then keeper=item;break end end
  KEY.lobStatus=not keeper and "keeper not identified" or ((keeper.diving or keeper.recentDive) and "dive seen; checking space" or "waiting for keeper dive")
 end
 if chosen then
  local memo=KEY.recentMissedDive
  if not memo or memo.character~=character or memo.keeper~=chosen.player or now>=memo.expires then
   print("[Autoplay] Missed keeper dive detected; preparing M lob.")
   KEY.lobNote("dive detected")
  end
  KEY.recentMissedDive={character=character,keeper=chosen.player,expires=now+1.8}
 end
end
-- Prefer a pass when the keeper is clearly behind or to the side.
KEY.keeperOutOfPassingLane=function(root,goal,keeper)
 if not root or not goal or not keeper or not keeper.pos then return false end
 local forward=flat(goal-root.Position)
 if forward.Magnitude<0.1 then return false end
 forward=forward.Unit
 local lateral=Vector3.new(-forward.Z,0,forward.X)
 local offset=flat(keeper.pos-root.Position)
 return offset:Dot(forward)<=-3 or math.abs(offset:Dot(lateral))>=10
end
-- After a missed dive in close range, take a short step and pass into a clear lane.
KEY.missedKeeperTap=function(character,root,goal,frame,size,snap,keeper)
 local now=os.clock()
 if cfg.dryRun or not workspace.CurrentCamera or now<(KEY.nextGoalPass or 0)
  or KEY.ownDodgeActive(character) then return false end
 local function selectAim(currentSnap,currentFrame,currentSize,keeperItem)
  local keeperX=currentFrame:PointToObjectSpace(keeperItem.pos).X
  local velocity=keeperItem.flatVel or (keeperItem.root and keeperItem.root.AssemblyLinearVelocity)
  local side=KEY.passKeeperSide(currentFrame,keeperItem.pos,velocity)
  -- When the keeper's lateral side is uncertain, test several lanes against
  -- their actual position and movement instead of waiting forever.
  local offsets=side and {-side*0.42,-side*0.38,-side*0.34} or {-0.38,0.38,0}
  for _,offset in ipairs(offsets) do
   local aim=(currentFrame*CFrame.new(currentSize.X*offset,-currentSize.Y*0.35,0)).Position
   if keeperItem.root and KEY.fakeKeeperLaneClear(root,aim,keeperItem.root)
    and KEY.fakeTapLaneClear(character,root,aim,currentSnap,keeper.player,true,true) then return aim end
  end
  return nil
 end
 local aim=selectAim(snap,frame,size,keeper)
 if not aim then KEY.lobNote("pass lane blocked");return false end
 local step=KEY.lobSideDirection(root,frame,keeper.pos)
 KEY.cancelGoalPass()
 local token=KEY.goalPassToken
 local pending={token=token,character=character,step=step,stepUntil=now+0.14,expires=now+0.85}
 KEY.missedTapPending=pending
 teamPassUntil=now+0.65
 KEY.nextGoalPass=now+0.5
 KEY.lobNote("sidestep then pass")
 if step then setMove(character,step) end
 task.spawn(function()
  local ok,err=pcall(function()
   task.wait(0.14)
   if token~=KEY.goalPassToken or not alive or not playing or player.Character~=character or KEY.inKeeperMode() then return end
   if UIS:GetFocusedTextBox() or UIS:IsKeyDown(Enum.KeyCode.W) or UIS:IsKeyDown(Enum.KeyCode.A)
    or UIS:IsKeyDown(Enum.KeyCode.S) or UIS:IsKeyDown(Enum.KeyCode.D) then return end
   local owner,_,known=ballInfo()
   if not known or owner~=player.UserId then return end
   local liveGoal,liveFrame,liveSize=opposingGoal(character)
   if not liveGoal or not liveFrame or not liveSize or flat(liveGoal-root.Position).Magnitude>51 then return end
   local liveSnap=buildSnapshot(character,root)
   updateKeeperMemory(liveSnap,liveFrame)
   local liveKeeper=liveSnap.byPlayer[keeper.player]
   local memo=KEY.recentMissedDive
   if not liveKeeper or not liveKeeper.keeper or not memo or memo.keeper~=keeper.player
    or os.clock()>=memo.expires or flat(liveKeeper.pos-root.Position).Magnitude<1.5 then return end
   aim=selectAim(liveSnap,liveFrame,liveSize,liveKeeper)
   if not aim then KEY.lobNote("pass lane blocked");return end
   -- Keep the sidestep moving while lining up the pass.
   RunService:BindToRenderStep("IllegalOpenGoalPass",Enum.RenderPriority.Camera.Value+10,function()
    if not alive or not playing or token~=KEY.goalPassToken then return end
    local camera=workspace.CurrentCamera
    if camera and (aim-camera.CFrame.Position).Magnitude>0.1 then camera.CFrame=CFrame.lookAt(camera.CFrame.Position,aim) end
   end)
   RunService.RenderStepped:Wait()
   if token~=KEY.goalPassToken or not alive or not playing then return end
   local finalOwner,_,finalKnown=ballInfo()
   if not finalKnown or finalOwner~=player.UserId then return end
   -- Check the keeper's live position again after the render-step wait.
   local finalSnap=buildSnapshot(character,root)
   local finalKeeper=finalSnap.byPlayer[keeper.player]
   if not finalKeeper or not finalKeeper.keeper then return end
   aim=selectAim(finalSnap,liveFrame,liveSize,finalKeeper)
   if not aim then KEY.lobNote("pass lane blocked");return end
   local camera=workspace.CurrentCamera
   if not camera or (aim-camera.CFrame.Position).Magnitude<=0.1 then return end
   camera.CFrame=CFrame.lookAt(camera.CFrame.Position,aim)
   if not teamTap("goalPass",0x4E,BINDS.pass,0.10) and not KEY.sendFakePassTap() then KEY.lobNote("pass input unavailable");return end
   KEY.lobNote("pass sent")
   KEY.matchShots.count=(KEY.matchShots.count or 0)+1
   teamNextPass=os.clock()+2
   task.wait(0.12)
  end)
  if token==KEY.goalPassToken then teamPassUntil=0;KEY.cancelGoalPass() end
  if not ok then KEY.lobNote("pass error");warn("[Autoplay] Missed-dive pass: "..tostring(err)) end
 end)
 return true
end
-- Choose the pass or lob after a confirmed miss.
KEY.tryKeeperMissShot=function(character,root,goal,goalFrame,goalSize,snap,now)
 if not goal or not goalFrame or not goalSize or not root or not snap then return false end
 if SHOT.chargingShot or KEY.shotHeld or KEY.inKeeperMode() or KEY.teamPassPending or now<teamPassUntil then return false end
 if (not KEY.frontShotZone(character,root,true) and not KEY.wideShotZone(character,root,false))
  or flat(goal-root.Position).Magnitude>KEY.lobMaxRange then return false end
 local chosen=KEY.findMissedKeeper(root,snap,KEY.inNoFlickBox(character,root))
 if chosen then
  KEY.recentMissedDive={character=character,keeper=chosen.player,expires=now+1.8}
 else
  local memo=KEY.recentMissedDive
  if memo and memo.character==character and now<memo.expires then
   for _,item in ipairs(snap.opponents) do
    if item.player==memo.keeper and item.keeper and item.root
     and flat(item.pos-root.Position).Magnitude>=1.5 then chosen=item;break end
   end
  end
 end
 if not chosen then return false end
 local distance=flat(goal-root.Position).Magnitude
 local preferPass=distance<=38 or (distance<=50 and KEY.keeperOutOfPassingLane(root,goal,chosen))
 if preferPass and KEY.missedKeeperTap(character,root,goal,goalFrame,goalSize,snap,chosen) then return true end
 if distance<=38 or (KEY.fakeKeeper and now<(KEY.fakeFollowUntil or 0)) then return false end
 local keeperX=goalFrame:PointToObjectSpace(chosen.pos).X
 local farSide=keeperX>=0 and -1 or 1
 local aim=nil
 for _,side in ipairs({farSide,-farSide}) do
  local candidate=(goalFrame*CFrame.new(goalSize.X*0.32*side,-goalSize.Y*0.30,0)).Position
  if KEY.fakeTapLaneClear(character,root,candidate,snap,chosen.player,true,true) then aim=candidate;break end
 end
 if not aim then KEY.lobNote("shot lane blocked");return false end
 local plan={point=aim,mode="lob",hold=KEY.lobHoldForDistance(flat(goal-root.Position).Magnitude),
  clearance=0,probability=0.5,noFake=true,keeperMiss=true,keeperActor=chosen.player,keeperPosition=chosen.pos,quickShot=true,forcePressureShot=true}
 SHOT.flickBackDirection=nil
 if tryShot(plan,true) then
  KEY.fakeFollowUntil=0
  KEY.lobNote("starting M lob")
  UI.playButton.Text="Auto: LOB AFTER DIVE"
  enterState("SHOOT","KEEPER MISSED")
  return true
 end
 KEY.lobNote("waiting for shot or dodge")
 return false
end
-- If the avatar remains motionless in the air near the goal, stop retrying
-- the pickup jump and steer away briefly. Do not change character physics.
KEY.goalAirUnstick=function(character,root,humanoid,goal,now)
 local s=KEY.goalAirStuck
 if s and s.character==character and s.escapeUntil and now<s.escapeUntil then
  if humanoid.FloorMaterial==Enum.Material.Air and not SHOT.chargingShot and not KEY.shotHeld then
   setMove(character,s.escapeDirection)
   return true
  end
  KEY.goalAirStuck=nil
  return false
 end
 if humanoid.FloorMaterial~=Enum.Material.Air or SHOT.chargingShot or KEY.shotHeld
  or not KEY.ownedMove or (KEY.faceoffActiveUntil and now<KEY.faceoffActiveUntil)
  or flat(goal-root.Position).Magnitude>40 then KEY.goalAirStuck=nil;return false end
 if not s or s.character~=character or s.escapeUntil or (root.Position-s.position).Magnitude>0.8 then
  KEY.goalAirStuck={character=character,position=root.Position,since=now}
  return false
 end
 if now-s.since<1.3 then return false end
 local away=flat(root.Position-goal)
 if away.Magnitude<0.1 then KEY.goalAirStuck=nil;return false end
 away=away.Unit
 local side=Vector3.new(-away.Z,0,away.X)
 local current=flat(KEY.ownedMove)
 if current:Dot(side)<0 then side=-side end
 local direction=(away+side*0.45).Unit
 KEY.releaseJump()
 KEY.cancelBallSlide()
 humanoid.Jump=false
 KEY.pickupAirUntil=0
 KEY.pickupAirCharacter=nil
 KEY.pickupAirMove=nil
 KEY.goalAirStuck={character=character,escapeDirection=direction,escapeUntil=now+0.45}
 setMove(character,direction)
 return true
end
-- Detect repeated backward position corrections while moving and briefly
-- try a different path; this never changes the requested movement speed.
KEY.positionCorrectionRecovery=function(character,root,humanoid,now)
 local state=KEY.positionCorrectionState
 if not state or state.character~=character then
  state={character=character,count=0};KEY.positionCorrectionState=state
 end
 if state.escapeUntil and now<state.escapeUntil then
  if humanoid.FloorMaterial~=Enum.Material.Air and not SHOT.chargingShot and not KEY.shotHeld
   and not KEY.ownDodgeActive(character) and not KEY.faceoffActiveUntil then
   setMove(character,state.escapeDirection);return true
  end
  state.escapeUntil=nil
 end
 local direction=KEY.ownedMove and flat(KEY.ownedMove)
 if humanoid.FloorMaterial==Enum.Material.Air or SHOT.chargingShot or KEY.shotHeld
  or KEY.ownDodgeActive(character) or KEY.faceoffActiveUntil or not direction or direction.Magnitude<0.1 then
  state.position=nil;state.count=0;return false
 end
 direction=direction.Unit
 if state.position and state.lastDirection then
  local elapsed=now-state.time
  local displacement=flat(root.Position-state.position)
  if elapsed>0 and elapsed<0.4 and displacement.Magnitude<20
   and displacement:Dot(state.lastDirection)<-1.5 then
   if now-(state.lastCorrection or 0)>1.5 then state.count=0 end
   state.count=state.count+1;state.lastCorrection=now
  elseif now-(state.lastCorrection or 0)>1.5 then state.count=0 end
 end
 state.position=root.Position;state.time=now;state.lastDirection=direction
 if state.count<2 then return false end
 state.count=0
 state.side=-(state.side or -1)
 local side=Vector3.new(-direction.Z,0,direction.X)*state.side
 state.escapeDirection=(direction*0.3+side).Unit
 state.escapeUntil=now+0.35
 state.position=nil
 setMove(character,state.escapeDirection)
 return true
end
-- A tiny, brief alternating adjustment after sustained straight running.
KEY.straightRunAdjust=function(character,direction)
 local now=os.clock()
 local root=character and character:FindFirstChild("HumanoidRootPart")
 local hum=character and character:FindFirstChildOfClass("Humanoid")
 local correction=KEY.positionCorrectionState
 local airStuck=KEY.goalAirStuck
 if typeof(direction)~="Vector3" or not root or not hum or hum.FloorMaterial==Enum.Material.Air
  or flat(root.AssemblyLinearVelocity).Magnitude<3 or SHOT.chargingShot or KEY.shotHeld
  or KEY.keeperCharacter==character or UI.roleOverride=="GK" or KEY.ownDodgeActive(character)
  or KEY.faceoffActiveUntil or KEY.stationaryJumpPending or now<(KEY.ballSlideUntil or 0)
  or (correction and correction.escapeUntil and now<correction.escapeUntil)
  or (airStuck and airStuck.escapeUntil and now<airStuck.escapeUntil)
  or UIS:GetFocusedTextBox() or UIS:IsKeyDown(Enum.KeyCode.W) or UIS:IsKeyDown(Enum.KeyCode.A)
  or UIS:IsKeyDown(Enum.KeyCode.S) or UIS:IsKeyDown(Enum.KeyCode.D) then
  KEY.straightRunState=nil;return direction
 end
 local move=flat(direction)
 if move.Magnitude<0.1 then KEY.straightRunState=nil;return direction end
 move=move.Unit
 local state=KEY.straightRunState
 if not state or state.character~=character or now-(state.lastAt or now)>0.4 or state.basis:Dot(move)<0.995 then
  KEY.straightRunState={character=character,basis=move,since=now,lastAt=now}
  return direction
 end
 state.lastAt=now
 if state.nudgeUntil and now<state.nudgeUntil then
  local side=Vector3.new(-move.Z,0,move.X)*state.sign
  return (move+side*0.045).Unit
 end
 if state.nudgeUntil then state.nudgeUntil=nil;state.since=now end
 if now-state.since>=2 then
  KEY.straightNudgeSign=-(KEY.straightNudgeSign or -1)
  state.sign=KEY.straightNudgeSign
  state.nudgeUntil=now+0.16
  local side=Vector3.new(-move.Z,0,move.X)*state.sign
  return (move+side*0.045).Unit
 end
 return direction
end
-- React to nearby committed kicks or slide tackles before shot placement.
KEY.survivalMove=function(root,now)
 if now<(KEY.survivalUntil or 0) then return KEY.survivalDirection end
 if now<(KEY.nextSurvival or 0) then return nil end
 local serverNow=workspace:GetServerTimeNow()
 local chosen,heading,best=nil,nil,math.huge
 for actor,attack in pairs(attacks) do
  local model=KEY.actorCharacter(actor)
  local enemy=model and model:FindFirstChild("HumanoidRootPart")
  if enemy and isOpponent(actor) and type(attack.seen)=="number" and serverNow-attack.seen<=0.7 then
   local offset=flat(root.Position-enemy.Position)
   local gap=offset.Magnitude
   local dir=attack.direction and flat(attack.direction) or flat(enemy.CFrame.LookVector)
   if dir.Magnitude>0.1 then dir=dir.Unit end
   local facing=gap<0.1 or (dir.Magnitude>0.1 and dir:Dot(offset.Unit)>=0.30)
   local dangerous=false
   if attack.kind=="kick" and gap<=9.40 and facing then
    local charge=attack.chargeDuration or (attack.chargeStarted and serverNow-attack.chargeStarted) or 0
    dangerous=attack.releasedAt~=nil or charge>=0.17 or attack.goalkeeperPunch==true
   elseif attack.kind=="slide" and gap<=13.5 and IS_Slide.ready then
    local ok,threat=pcall(IS_SlideThreat,root,{root=enemy,character=model},serverNow,IS_Tune.FireLead)
    dangerous=ok and threat~=nil and ((not threat.headOn and gap<=6) or (threat.fireAt or 0)-(threat.age or 0)<=(threat.headOn and 0.08 or 0.20))
   end
   if dangerous and gap<best and dir.Magnitude>0.1 then chosen,heading,best=enemy,dir,gap end
  end
 end
 if IS_Slide.airDiveDanger then
  local ok,air=pcall(IS_Slide.airDiveDanger,root,serverNow)
  if ok and air and air.root and air.direction and air.direction.Magnitude>0.1 then
   local gap=flat(root.Position-air.root.Position).Magnitude
   if gap<best then chosen,heading,best=air.root,air.direction.Unit,gap end
  end
 end
 if not chosen then return nil end
 local left=Vector3.new(-heading.Z,0,heading.X)
 local away=flat(root.Position-chosen.Position)
 if left:Dot(away)<0 then left=-left end
 KEY.survivalDirection=left
 KEY.survivalUntil=now+0.22
 KEY.nextSurvival=now+0.4
 return left
end
-- A nearby or fast-closing keeper takes priority over centering and charging.
KEY.closingKeeper=function(root,snap)
 local nearest=nil
 local best=math.huge
 for _,opponent in ipairs(snap and snap.opponents or {}) do
  if opponent.keeper and opponent.root and opponent.pos then
   local offset=flat(opponent.pos-root.Position)
   local distance=offset.Magnitude
   local keeperVel=typeof(opponent.flatVel)=="Vector3" and flat(opponent.flatVel) or flat(opponent.root.AssemblyLinearVelocity)
   local relative=keeperVel-flat(root.AssemblyLinearVelocity)
   local closing=distance>0.1 and -relative:Dot(offset.Unit) or 0
   local predicted=(offset+relative*0.45).Magnitude
   if (distance<10 or (distance<20 and closing>1.5 and predicted<13)) and distance<best then
    nearest,best=opponent,distance
   end
  end
 end
 return nearest
end
KEY.keeperEscapeDirection=function(character,root,goal,keeper)
 local away=flat(root.Position-keeper.pos)
 local goalward=flat(goal-root.Position)
 if away.Magnitude<0.1 then away=-goalward end
 if away.Magnitude<0.1 then return nil end
 away=away.Unit
 local side=Vector3.new(-away.Z,0,away.X)
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Exclude
 params.FilterDescendantsInstances={character,keeper.root.Parent}
 pcall(function() params.RespectCanCollide=true end)
 local best,bestScore=nil,-math.huge
 for _,raw in ipairs({away,away+side*0.7,away-side*0.7,side,-side}) do
  if raw.Magnitude>0.1 then
   local direction=raw.Unit
   local hit=workspace:Raycast(root.Position,direction*8,params)
   local score=direction:Dot(away)*5
   if goalward.Magnitude>0.1 then score-=math.max(0,direction:Dot(goalward.Unit))*1.5 end
   if hit and hit.Instance and hit.Instance.CanCollide then score-=math.max(0,8-hit.Distance)*5 end
   if score>bestScore then best,bestScore=direction,score end
  end
 end
 return best
end
-- Identify an active opposing goalkeeper dive aimed at the current carrier.
KEY.keeperDiveAtCarrier=function(root,snap,goal)
 local best,bestTime=nil,math.huge
 local forward=goal and flat(goal-root.Position) or nil
 if forward and forward.Magnitude>0.1 then forward=forward.Unit else forward=nil end
 for _,item in ipairs(snap and snap.opponents or {}) do
  if item.keeper and item.root and item.pos then
   local h=item.root.Parent and item.root.Parent:FindFirstChildOfClass("Humanoid")
   local airborne=h and h.FloorMaterial==Enum.Material.Air and item.root.AssemblyLinearVelocity.Y>1
   local offset=flat(item.pos-root.Position)
   local distance=offset.Magnitude
   local velocity=flat((item.flatVel or item.root.AssemblyLinearVelocity)-root.AssemblyLinearVelocity)
   local speed2=velocity:Dot(velocity)
   local closing=offset:Dot(velocity)<0
   local time=speed2>0.01 and math.clamp(-offset:Dot(velocity)/speed2,0,0.7) or 0
   local closest=(offset+velocity*time).Magnitude
   local closeFront=distance<=13 and forward and offset:Dot(forward)>=-1
    and (closing or speed2<4 or distance<=6)
   local genuineThreat=(item.diving and (closeFront or (distance<=7 and (closing or speed2<4 or distance<=4))
    or (closing and closest<=8 and time<=0.7)))
    or (airborne and closing and closest<=8 and time<=0.7)
   if distance<=24 and genuineThreat and time<bestTime then
    best,bestTime=item,time
   end
  end
 end
 return best
end
-- Cancel the currently held shot only after the game's own cancel succeeds.
KEY.watchShotKeeperDive=function()
 if not alive or not playing or not SHOT.chargingShot or SHOT.shotIsLob or KEY.inKeeperMode() then return end
 if KEY.fakeKeeper and os.clock()<(KEY.fakeFollowUntil or 0) then return end
 local character=player.Character
 local root=character and character:FindFirstChild("HumanoidRootPart")
 if not root then return end
 local owner,_,known=ballInfo()
 if not known or owner~=player.UserId then return end
 local goal,frame=opposingGoal(character)
 if not goal or not frame or flat(goal-root.Position).Magnitude>KEY.lobMaxRange then return end
 local snap=buildSnapshot(character,root)
 updateKeeperMemory(snap,frame)
 local keeper=KEY.keeperDiveAtCarrier(root,snap,goal)
 if not keeper or not prepareForSlideDodge or not prepareForSlideDodge() then return end
 local now=os.clock()
 KEY.keeperDiveLobPending={character=character,keeper=keeper.player,expires=now+2}
 -- Preserve the confirmed dive briefly even if its animation finishes before M starts.
 KEY.recentMissedDive={character=character,keeper=keeper.player,expires=now+1.8}
 SHOT.nextShot=now
 KEY.fakeFollowUntil=nil
 KEY.fakeKeeper=nil
 UI.playButton.Text="Auto: LOB AFTER DIVE"
end
-- Try the queued lob using the existing M charge and aim system.
KEY.tryQueuedKeeperLob=function(character,root,goal,frame,size,snap,now)
 if KEY.fakeKeeper and now<(KEY.fakeFollowUntil or 0) then
  KEY.keeperDiveLobPending=nil;return false
 end
 local pending=KEY.keeperDiveLobPending
 if not pending then return false end
 if pending.character~=character or now>=pending.expires or not goal or not frame or not size then
  KEY.keeperDiveLobPending=nil;return false
 end
 local owner,_,known=ballInfo()
 if not known or owner~=player.UserId then KEY.keeperDiveLobPending=nil;return false end
 if SHOT.chargingShot or KEY.shotHeld or KEY.teamPassPending or now<teamPassUntil then return true end
 if flat(goal-root.Position).Magnitude>KEY.lobMaxRange or (not KEY.frontShotZone(character,root,true) and not KEY.wideShotZone(character,root,false)) then
  KEY.keeperDiveLobPending=nil;return false
 end
 local keeper=snap.byPlayer and snap.byPlayer[pending.keeper]
 if not keeper or not keeper.keeper or not keeper.root then
  KEY.keeperDiveLobPending=nil;return false
 end
 -- Prefer a safe pass when close, or when the missed keeper is out of the lane.
 local distance=flat(goal-root.Position).Magnitude
 if distance<=38 or (distance<=50 and KEY.keeperOutOfPassingLane(root,goal,keeper)) then
  local missed=KEY.findMissedKeeper(root,snap,KEY.inNoFlickBox(character,root))
  if missed and missed.player==keeper.player and KEY.missedKeeperTap(character,root,goal,frame,size,snap,keeper) then
   KEY.keeperDiveLobPending=nil
   UI.playButton.Text="Auto: PASS AFTER DIVE"
   return true
  end
  if distance<=38 or not missed or missed.player~=keeper.player then return true end
 end
 local keeperX=frame:PointToObjectSpace(keeper.pos).X
 local side=keeperX>=0 and -1 or 1
 local aim=nil
 for _,sign in ipairs({side,-side}) do
  local candidate=(frame*CFrame.new(size.X*0.32*sign,-size.Y*0.30,0)).Position
  if KEY.fakeTapLaneClear(character,root,candidate,snap,keeper.player,true,true) then aim=candidate;break end
 end
 if not aim then return true end
 local plan={point=aim,mode="lob",hold=KEY.lobHoldForDistance(flat(goal-root.Position).Magnitude),
  noFake=true,keeperMiss=true,keeperDiveLob=true,keeperActor=keeper.player,keeperPosition=keeper.pos,quickShot=true,forcePressureShot=true}
 if tryShot(plan,true) then
  KEY.keeperDiveLobPending=nil
  UI.playButton.Text="Auto: LOB AFTER DIVE"
 end
 return true
end
-- Clear the goal line before handing control back to normal ball chasing.
KEY.midfieldExitDirection=function(rootPos,own,goal,keeperActive,ball)
 local field=flat(goal-own)
 if field.Magnitude<20 then return nil,true end
 local axis=field.Unit
 local rel=flat(rootPos-own)
 local depth=rel:Dot(axis)
 if not keeperActive and depth>=field.Magnitude*0.46 then return nil,true end
 -- Leaving GK should aim at the central midfield lane, never at the far
 -- touchline or straight through the opponent keeper.  Keep a small lateral
 -- offset only when a live ball is genuinely nearby.
 local lateral=Vector3.new(-axis.Z,0,axis.X)
 local midpoint=own+field*0.50
 local currentLateral=flat(rootPos-midpoint):Dot(lateral)
 local desiredLateral=0
 if ball then
  local ballOffset=flat(ball-midpoint)
  if ballOffset.Magnitude<18 then desiredLateral=math.clamp(ballOffset:Dot(lateral),-7,7) end
 end
 local target=midpoint+lateral*desiredLateral
 if ball then
  local toBall=flat(ball-rootPos)
  if toBall.Magnitude>3 and toBall.Magnitude<22 and toBall.Unit:Dot(axis)>=0.35 and math.abs(toBall:Dot(lateral))<12 then
   return toBall.Unit,false
  end
 end
 local toCenter=flat(target-rootPos)
 if toCenter.Magnitude<2.5 then return nil,true end
 local candidates={toCenter.Unit,(toCenter.Unit+lateral*0.18).Unit,(toCenter.Unit-lateral*0.18).Unit}
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Exclude
 local character=player.Character
 params.FilterDescendantsInstances=character and {character} or {}
 local best,bestScore=axis,-math.huge
 for _,candidate in ipairs(candidates) do
  local hit=workspace:Raycast(rootPos+Vector3.new(0,1,0),candidate*9,params)
  local blocked=hit and hit.Instance and hit.Instance:IsA("BasePart") and hit.Instance.CanCollide
  local score=candidate:Dot(toCenter.Unit)*5+(blocked and -100 or 0)
  if not blocked and score>bestScore then best,bestScore=candidate,score end
 end
 return best,false
end
-- Midfield mode keeps an off-ball base near halfway, while nearby contests,
-- goalkeeper logic, possession and urgent passes keep their normal priority.
KEY.coreMidfieldTarget=function(own,goal,ball)
 if not own or not goal or not ball then return nil end
 local center=(own+goal)*0.5
 local toward=flat(ball-center)
 if toward.Magnitude>20 then toward=toward.Unit*20 end
 return center+toward*0.3
end
local function playTick()if not playing then return end local now=os.clock()local fastState=currentState=="CARRY"or currentState=="DEFEND"or currentState=="SHOOT"or currentState=="KEEPER"if now-lastMove<1/(fastState and TUNE.FastTickRate or TUNE.TickRate)then return end lastMove=now local character=player.Character local root=character and character:FindFirstChild("HumanoidRootPart")local humanoid=character and character:FindFirstChildOfClass("Humanoid")if not root or not humanoid or humanoid.Health<=0 then stopMoving();return end if KEY.spawnPending and UI.roleOverride~="GK" then stopMoving();UI.playButton.Text="Auto: checking spawn";return end if KEY.defensiveSlideQueued then UI.playButton.Text="Auto: DEFEND: ALIGN";return end KEY.inKeeperMode() if UI.roleOverride~="GK" and KEY.spawnGoalkeeper~=true and now<(KEY.keeperResetHoldUntil or 0) then stopMoving();UI.playButton.Text="Auto: checking goalkeeper";return end if UIS:GetFocusedTextBox()or UIS:IsKeyDown(Enum.KeyCode.W)or UIS:IsKeyDown(Enum.KeyCode.A)or UIS:IsKeyDown(Enum.KeyCode.S)or UIS:IsKeyDown(Enum.KeyCode.D)then stopMoving()return end if IS_Slide.evadeDirection and now<(IS_Slide.evadeUntil or 0) and not SHOT.chargingShot and not KEY.shotHeld and not KEY.inKeeperMode() then setMove(character,IS_Slide.evadeDirection);UI.playButton.Text="Auto: EVADE SLIDE";return end
local slideAim=IS_Slide.slideAim
if slideAim then
 if slideAim.character==character and now<slideAim.untilTime and UI.autoDribble and not KEY.inKeeperMode() then
  setMove(character,slideAim.direction);return
 end
 IS_Slide.slideAim=nil
end
local goal,goalFrame,goalSize=opposingGoal(character)if not goal then stopMoving();UI.playButton.Text="Auto: waiting for team";return end
if KEY.tryFarSlideMove(character,root,goal) then return end
-- While the game still considers the character a keeper, leave the box before
-- allowing field shooting or keeper-distribution actions to start again.
if KEY.leaveKeeperPending then
 if KEY.leaveKeeperPending~=character or UI.roleOverride~="FIELD" or not KEY.activeGoalkeeperRole() then
  KEY.leaveKeeperPending=nil
 else
  local own=ownGoalPoint(character)
  if own then
   local direction=KEY.midfieldExitDirection(root.Position,own,goal,true,nil)
   if direction then setMove(character,direction) else stopMoving() end
  else stopMoving() end
  UI.playButton.Text="Auto: LEAVING GOAL"
  return
 end
end
if KEY.coreShootUntil then
 if now>=KEY.coreShootUntil then KEY.coreShootUntil=nil
 else
  local shotOwner,_,shotKnown=ballInfo()
  if shotKnown and shotOwner~=player.UserId then KEY.coreShootUntil=nil
  elseif shotKnown and not KEY.inKeeperMode() and not KEY.teamPassPending and not SHOT.chargingShot then
   local plan={point=goal,mode="straight",hold=holdForDistance(flat(goal-root.Position).Magnitude,"straight"),
    noFake=true,quickShot=true,forcePressureShot=true,commandShot=true}
   if tryShot(plan,true) then KEY.coreShootUntil=nil;UI.playButton.Text="Auto: COMMAND SHOT";return end
  end
 end
end
if KEY.corePassMe then
 local passOwner,_,passKnown=ballInfo()
 if passKnown and passOwner==player.UserId then
  if KEY.teamPassPending and KEY.corePassMeActive then UI.playButton.Text="Auto: PASS TO REQUESTER";return end
  local passTarget=KEY.corePassMeTarget(root)
  if passTarget and not SHOT.chargingShot and not KEY.shotHeld then
   local passSnap=buildSnapshot(character,root)
   if teamTryPass(root,goal,passSnap,KEY.inKeeperMode(),true) then
    UI.playButton.Text="Auto: PASS TO REQUESTER";return
   end
   UI.playButton.Text="Auto: WAIT TO PASS";return
  end
 end
end
if KEY.inKeeperMode() then
 local keeperOwner,_,keeperKnown=ballInfo()
 local keeperHasBall=keeperKnown and keeperOwner==player.UserId
 if KEY.ownedMove and (not keeperHasBall or not UI.autoGK) then stopMoving() end
  if not UI.autoGK then UI.playButton.Text="Auto: GK MANUAL";return end
 if KEY.externalGK and KEY.externalGK.isEnabled() then
  local activeKeeper=isGoalkeeper(player)
  local role=getModule("Client.Gameplay.Player.GoalkeeperRole","IsGoalkeeper")
  if not activeKeeper and role then
   local ok,value=pcall(role.IsGoalkeeper)
   activeKeeper=ok and value==true
  end
  if keeperHasBall then
   if type(KEY.externalGK.releaseForDistribution)=="function" then KEY.externalGK.releaseForDistribution() end
   if KEY.teamPassPending or KEY.shotHeld then UI.playButton.Text="Auto: GK PASS";return end
   local keeperSnap=buildSnapshot(character,root)
   if teamTryPass(root,goal,keeperSnap,true) then UI.playButton.Text="Auto: GK PASS";return end
   if KEY.keeperDistributionMove(character,root,goal,keeperSnap,now) then UI.playButton.Text="Auto: GK FIND PASS";return end
  else
   KEY.keeperDistributionState=nil
   if not activeKeeper and type(KEY.externalGK.recover)=="function" then
    local moving=KEY.externalGK.recover()
    UI.playButton.Text=moving and "Auto: GK RETURN TO BOX" or "Auto: GK WAITING FOR MOVEMENT"
    return
   end
  end
  UI.playButton.Text="Auto: AKIRA GK"
 else
  -- Retry the adapter if its dependencies were not ready when the match began.
  if KEY.externalGK and now>=(KEY.nextKeeperAdapterRetry or 0) then
   KEY.nextKeeperAdapterRetry=now+2
   task.spawn(function()
    if alive and playing and KEY.externalGK and KEY.inKeeperMode() then
     pcall(KEY.externalGK.setEnabled,true)
    end
   end)
  end
  UI.playButton.Text=(KEY.externalGK and KEY.externalGK.lastError) and ("Auto: GK "..tostring(KEY.externalGK.lastError):sub(1,45)) or "Auto: GK LOADING"
 end
 return
end
-- A temporary ball-chase request expires and yields to normal play on contact.
if KEY.coreGrabUntil then
 local owner,ball,known=ballInfo()
 if now>=KEY.coreGrabUntil or not known or not ball or owner==player.UserId or detectDeadBall(ball,owner) then
  KEY.coreGrabUntil=nil
 else
  local toBall=flat(ball-root.Position)
  if toBall.Magnitude>3 then
   setMove(character,toBall.Unit);UI.playButton.Text="Auto: GRAB BALL";return
  else KEY.coreGrabUntil=nil end
 end
end
-- Follow a requested player until stopped or the player leaves.
if KEY.coreFollowUserId and not SHOT.chargingShot and not KEY.shotHeld then
 local followed=Players:GetPlayerByUserId(KEY.coreFollowUserId)
 local followRoot=followed and followed.Character and followed.Character:FindFirstChild("HumanoidRootPart")
 if followRoot then
  local toward=flat(followRoot.Position-root.Position)
  if toward.Magnitude>6 then setMove(character,toward.Unit) else stopMoving() end
  UI.playButton.Text="Auto: FOLLOW "..followed.Name;return
 else KEY.coreFollowUserId=nil end
end
-- Hand off cleanly from keeper control to the field player.
if KEY.midfieldExit then
 local exit=KEY.midfieldExit
 if not KEY.coreMidfield or exit.character~=character or now>exit.untilTime then
  KEY.midfieldExit=nil
 else
  local owner,ball,known=ballInfo()
  local keeperActive=KEY.activeGoalkeeperRole()==true
  local dead=detectDeadBall(ball,owner)
  local nearBall=known and ball and flat(ball-root.Position).Magnitude<22
  if not keeperActive and (owner==player.UserId or nearBall or dead) then
   KEY.midfieldExit=nil
  else
   local own=ownGoalPoint(character)
   if own then
    local direction,done=KEY.midfieldExitDirection(root.Position,own,goal,keeperActive,known and ball or nil)
    if done then KEY.midfieldExit=nil
    elseif direction then
     setMove(character,direction)
     UI.playButton.Text="Auto: LEAVING GOAL"
     return
    end
   end
  end
 end
end
-- A keeper-dive lob started from a canceled shot runs before normal shot planners.
if KEY.keeperDiveLobPending then
 local lobSnap=buildSnapshot(character,root)
 updateKeeperMemory(lobSnap,goalFrame)
 local pending=KEY.keeperDiveLobPending
 if KEY.tryQueuedKeeperLob(character,root,goal,goalFrame,goalSize,lobSnap,now) then
  if KEY.missedTapPending then UI.playButton.Text="Auto: PASS AFTER DIVE";return end
  local direction=SHOT.shotRunDirection or KEY.ownedMove
  if not SHOT.chargingShot then
   local keeper=lobSnap.byPlayer and lobSnap.byPlayer[pending.keeper]
   if keeper and keeper.root then direction=KEY.keeperEscapeDirection(character,root,goal,keeper) or direction end
  end
  if typeof(direction)~="Vector3" or flat(direction).Magnitude<0.1 then direction=flat(goal-root.Position) end
  if direction.Magnitude>0.1 then setMove(character,direction.Unit) end
  UI.playButton.Text="Auto: LOB AFTER DIVE"
  return
 end
end
-- Abort a charge safely if the keeper can reach us, then move out of reach.
do
 local owner,_,known=ballInfo()
 if known and owner==player.UserId and not KEY.ownDodgeActive(character) then
  local snap=buildSnapshot(character,root)
  local threat=KEY.closingKeeper(root,snap)
  local committedLob=SHOT.chargingShot and SHOT.keeperDiveLob
   and threat and SHOT.keeperDiveLob.keeper==threat.player
  if threat and not committedLob and not KEY.keeperOpening(root,goal,snap) then
   local canMove=not KEY.shotHeld
   if SHOT.chargingShot and KEY.shotHeld then
    local client=SHOT.shotIsLob and getModule("Client.Gameplay.Actions.Pass") or getShootClient()
    if client and type(client.CancelCharge)=="function" then
     local ok,result=pcall(client.CancelCharge)
     canMove=ok and result~=false
    end
   end
   if canMove then
    if SHOT.chargingShot then
     SHOT.shotToken+=1
     finishShotVisual()
     SHOT.nextShot=now+0.35
    end
    local escape=KEY.keeperEscapeDirection(character,root,goal,threat)
    if escape then
     setMove(character,escape)
     UI.playButton.Text="Auto: EVADE KEEPER"
     return
    end
   end
  end
 end
end
-- Defend possession before aiming or starting the missed-dive follow-up.
do
 local owner,_,known=ballInfo()
 if known and owner==player.UserId and not KEY.ownDodgeActive(character) then
  local escape=KEY.survivalMove(root,now)
  if escape then
   local canMove=true
   if SHOT.chargingShot and KEY.shotHeld then
    local client=SHOT.shotIsLob and getModule("Client.Gameplay.Actions.Pass") or getShootClient()
    if client and type(client.CancelCharge)=="function" then
     local ok,result=pcall(client.CancelCharge);canMove=ok and result~=false
    else canMove=false end
   end
   if canMove then
    if SHOT.chargingShot then SHOT.shotToken+=1;finishShotVisual();SHOT.nextShot=now+0.2 end
    if KEY.teamPassPending and KEY.cancelTeamPass then KEY.cancelTeamPass() end
    if KEY.missedTapPending then teamPassUntil=0;KEY.cancelGoalPass() end
    setMove(character,escape);UI.playButton.Text="Auto: AVOID HIT";return
   end
  end
 end
end
if KEY.missedTapPending and KEY.missedTapPending.character==character then
 if now>=(KEY.missedTapPending.expires or 0) then
  teamPassUntil=0;KEY.cancelGoalPass()
 else
  if KEY.missedTapPending.step then setMove(character,KEY.missedTapPending.step) end
  UI.playButton.Text="Auto: SIDE PASS";return
 end
end
-- A verified keeper behind us should not hold up a clear close-range tap-in.
if not SHOT.chargingShot and not KEY.shotHeld and goalFrame and goalSize then
 local owner,_,known=ballInfo()
 if known and owner==player.UserId and flat(goal-root.Position).Magnitude<=45 then
  local behindSnap=buildSnapshot(character,root)
  local behind=KEY.keeperBehind(root,goal,behindSnap)
  updateKeeperMemory(behindSnap,goalFrame)
  local fakeItem=KEY.fakeKeeper and behindSnap.byPlayer and behindSnap.byPlayer[KEY.fakeKeeper]
  local fakeDive=KEY.fakeKeeper and now<(KEY.fakeFollowUntil or 0)
   and (KEY.fakeKeeperDiving(KEY.fakeKeeper) or (fakeItem and (fakeItem.diving or fakeItem.recentDive)))
  if behind and not fakeDive and KEY.keeperOpening(root,goal,behindSnap)
   and KEY.tryCloseOpenTap(character,root,goal,goalFrame,goalSize,behindSnap,true) then
   KEY.fakeFollowUntil=nil
   KEY.fakePassOnlyUntil=nil
   KEY.fakeKeeper=nil
   UI.playButton.Text="Auto: KEEPER BEHIND PASS"
   return
  end
 end
end
-- A confirmed fake and dive take priority over generic keeper passes.
if KEY.fakeKeeper and now<(KEY.fakeFollowUntil or 0) and not SHOT.chargingShot and not KEY.shotHeld then
 local owner,_,known=ballInfo()
 if known and owner==player.UserId then
  local fakeSnap=buildSnapshot(character,root)
  updateKeeperMemory(fakeSnap,goalFrame)
  local item=fakeSnap.byPlayer and fakeSnap.byPlayer[KEY.fakeKeeper]
  local dived=KEY.fakeKeeperDiving(KEY.fakeKeeper) or (item and (item.diving or item.recentDive))
  if dived then
   if KEY.tryFakeTapIn(character,root,goal,goalFrame,goalSize,fakeSnap) then
    UI.playButton.Text="Auto: FAKE TAP-IN";return
   end
   -- Once a clear lane is available, wait briefly for the dive to settle
   -- instead of advancing into the goalkeeper before the tap-in.
   if now<(KEY.fakeStarted or 0)+0.75 and goal and goalFrame and goalSize and KEY.fakeTapTarget(character,root,goal,goalFrame,goalSize,fakeSnap,KEY.fakeKeeper) then
    stopMoving(); UI.playButton.Text="Auto: FAKE TAP-IN READY"; return
   end
   -- Keep moving while observing the dive. If no safe pass appears quickly,
   -- let ordinary movement and shot decisions continue instead of blocking them.
   if now<(KEY.fakeStarted or 0)+0.50 then
    local direction=KEY.ownedMove
    if item and item.root and item.pos and flat(item.pos-root.Position).Magnitude<16 then
     direction=KEY.keeperEscapeDirection(character,root,goal,item) or direction
    end
    if typeof(direction)~="Vector3" or flat(direction).Magnitude<0.1 then direction=flat(goal-root.Position) end
    if direction.Magnitude>0.1 then setMove(character,direction.Unit) end
    UI.playButton.Text="Auto: FIND SAFE FAKE PASS";return
   end
  end
 end
end
-- A confirmed missed dive takes priority over pickup movement while we have the ball.
if KEY.recentMissedDive and not SHOT.chargingShot and not KEY.shotHeld then
 local owner,_,known=ballInfo()
 if known and owner==player.UserId then
  local snap=buildSnapshot(character,root)
  updateKeeperMemory(snap,goalFrame)
  if KEY.tryKeeperMissShot(character,root,goal,goalFrame,goalSize,snap,now) then return end
 end
end
-- Keep a local copy for the current movement decision; the heartbeat also
-- watches the freeze so early returns here cannot miss a kickoff.
local frozen=KEY.updateFaceoffClock(now)
if KEY.positionCorrectionRecovery(character,root,humanoid,now) then UI.playButton.Text="Auto: RECOVER PATH";return end
if KEY.goalAirUnstick(character,root,humanoid,goal,now) then UI.playButton.Text="Auto: CLEAR GOAL";return end
-- Do not chase or mark their goalkeeper while they are clearing.
if not SHOT.chargingShot and not KEY.shotHeld then
 local clearOwner,clearBall,clearKnown=ballInfo()
 local keeper=clearKnown and KEY.opponentKeeperClear(character,clearOwner,clearBall,goal)
 if keeper then
  local mark=KEY.markFieldDuringKeeperClear(character,root,goal,keeper)
  if mark then
   local offset=flat(mark-root.Position)
   if offset.Magnitude>3 then setMove(character,offset.Unit) else stopMoving() end
   UI.playButton.Text="Auto: MARK FIELD"
   enterState("MARK","MARK FIELD")
   return
  end
 end
end
-- Hold the selected flick direction briefly before normal ball tracking resumes.
if KEY.flickCommitCharacter==character and now<(KEY.flickCommitUntil or 0)
 and KEY.flickCommitDirection and not KEY.inKeeperMode() and not SHOT.chargingShot and not KEY.shotHeld then
 setMove(character,KEY.flickCommitDirection)
 UI.playButton.Text="Auto: FLICK FOLLOW"
 return
end
if KEY.flickCommitCharacter==character then
 KEY.flickCommitCharacter=nil;KEY.flickCommitDirection=nil;KEY.flickCommitUntil=0
end
-- After a Q flick, follow the loose airborne ball's predicted landing/intercept.
if KEY.flickChaseCharacter==character and now<(KEY.flickChaseUntil or 0)
 and not SHOT.chargingShot and not KEY.shotHeld and not KEY.inKeeperMode() then
 local flickOwner,flickBall,flickKnown,flickVelocity=ballInfo()
 local ownAirBall=flickOwner==player.UserId and flickBall and flickBall.Y-root.Position.Y>1.8
 if flickKnown and (flickOwner==nil or flickOwner==0 or ownAirBall) and flickBall
  and flat(flickBall-root.Position).Magnitude<38 and not detectDeadBall(flickBall,flickOwner) then
  local snap=buildSnapshot(character,root)
  local velocity=typeof(flickVelocity)=="Vector3" and flickVelocity or Vector3.zero
  local point=KEY.predictLooseBall(character,root,humanoid,flickBall,velocity,snap,now) or flickBall
  local direction=flat(point-root.Position)
  if direction.Magnitude<1.5 then direction=flat(velocity) end
  if direction.Magnitude<0.5 and KEY.ownedMove then direction=flat(KEY.ownedMove) end
  if direction.Magnitude>0.5 then
   setMove(character,direction.Unit)
   UI.playButton.Text="Auto: FOLLOW FLICK"
   return
  end
 elseif flickKnown and flickOwner and flickOwner~=0 then
  KEY.flickChaseUntil=0
  KEY.flickChaseCharacter=nil
 end
end
-- Reapply and steer movement until landing, without interrupting manual controls or goalkeeper mode.
if KEY.pickupAirCharacter==character and now<(KEY.pickupAirUntil or 0)
 and not SHOT.chargingShot and not KEY.shotHeld and not KEY.inKeeperMode() then
 local airOwner,airBall,airKnown,airVelocity=ballInfo()
 if airKnown and (KEY.pickupAirDefensive or airOwner==nil or airOwner==0 or airOwner==player.UserId)
  and airBall and not detectDeadBall(airBall,airOwner) then
  if humanoid.FloorMaterial==Enum.Material.Air then KEY.pickupAirSawAir=true end
  if not KEY.pickupAirSawAir or humanoid.FloorMaterial==Enum.Material.Air
   or now-(KEY.pickupAirStarted or now)<0.10 then
   local direction=KEY.pickupAirSteer(character,root,airOwner,airBall,goal,airVelocity,humanoid,now)
   if direction then
    KEY.pickupAirMove=direction
    setMove(character,direction)
    UI.playButton.Text="Auto: PICKUP JUMP"
    return
   end
  end
 end
 KEY.pickupAirUntil=0
 KEY.pickupAirCharacter=nil
 KEY.pickupAirMove=nil
end
if KEY.postShotDirection and now<(KEY.postShotUntil or 0) and not KEY.inKeeperMode() then
 local postOwner,postBall=ballInfo()
 if postBall and not detectDeadBall(postBall,postOwner) and postOwner~=player.UserId then
  setMove(character,KEY.postShotDirection)
  UI.playButton.Text="Auto: RETURN TO DEFENSE"
  return
 end
 KEY.postShotUntil=0
 KEY.postShotDirection=nil
end
if KEY.defensiveSlideTarget and (now>=(KEY.looseMoveUntil or 0) or opponentDodging(KEY.defensiveSlideTarget)) then
 KEY.looseMoveUntil=0
 KEY.looseMoveDirection=nil
 KEY.defensiveSlideTarget=nil
end
if KEY.looseMoveDirection and now<(KEY.looseMoveUntil or 0) and not KEY.inKeeperMode() and not SHOT.missedKeeperShot then
 local ownerNow,ballNow,knownNow=ballInfo()
 if knownNow and (ownerNow==nil or ownerNow==0
  or (ownerNow==player.UserId and now<(KEY.ballSlideUntil or 0))
  or (type(ownerNow)=="number" and ownerNow~=0 and now<(KEY.ballSlideUntil or 0)
   and isOpponent(KEY.resolveBallActor(ownerNow))
   and not opponentDodging(KEY.resolveBallActor(ownerNow))))
  and ballNow and not detectDeadBall(ballNow,ownerNow) then
  setMove(character,KEY.looseMoveDirection)
  UI.playButton.Text="Auto: CONTEST BALL"
  return
 end
 KEY.looseMoveUntil=0
 KEY.looseMoveDirection=nil
end
if KEY.spawnPosition and KEY.spawnGoalkeeper==nil then KEY.inKeeperMode() if KEY.spawnGoalkeeper==nil then stopMoving();UI.playButton.Text="Auto: checking spawn";return end end
if KEY.inKeeperMode() and SHOT.chargingShot then
 SHOT.shotToken+=1
 finishShotVisual()
 stopMoving()
end
if SHOT.chargingShot and not SHOT.missedKeeperShot and not KEY.inKeeperMode()
 and goal and goalFrame and goalSize and KEY.frontShotZone(character,root,false)
 and flat(goal-root.Position).Magnitude<=45 then
 local shotOwner,_,ownerKnown=ballInfo()
 if ownerKnown and shotOwner==player.UserId then
  local diveSnap=buildSnapshot(character,root)
  updateKeeperMemory(diveSnap,goalFrame)
  if KEY.findMissedKeeper(root,diveSnap,KEY.inNoFlickBox(character,root)) and prepareForSlideDodge and prepareForSlideDodge() then
   SHOT.nextShot=math.min(SHOT.nextShot,now+0.05)
  end
 end
end
-- A keeper may dive while a follow-up shot is being prepared. Cancel that
-- charge only when the fake tap-in is available and its lane is clear.
if SHOT.chargingShot and KEY.fakeKeeper and now<(KEY.fakeFollowUntil or 0)
 and now>=(KEY.nextGoalPass or 0) and not KEY.teamPassPending and now>=teamPassUntil
 and goalFrame and goalSize and KEY.fakeKeeperDiving(KEY.fakeKeeper) then
 local fakeOwner,fakeBall,fakeKnown=ballInfo()
 if fakeKnown and fakeOwner==player.UserId and fakeBall and not detectDeadBall(fakeBall,fakeOwner) then
  local fakeSnap=buildSnapshot(character,root)
  local fakeAim=KEY.fakeTapTarget(character,root,goal,goalFrame,goalSize,fakeSnap,KEY.fakeKeeper)
  if fakeAim then
   local canCancel=not KEY.shotHeld
   if KEY.shotHeld then
    local client=getShootClient()
    if client and type(client.CancelCharge)=="function" then
     local ok,result=pcall(client.CancelCharge)
     canCancel=ok and result~=false
    end
   end
   if canCancel then
    SHOT.shotToken+=1
    finishShotVisual()
    if KEY.tryFakeTapIn(character,root,goal,goalFrame,goalSize,fakeSnap) then
     UI.playButton.Text="Auto: FAKE TAP-IN";return
    end
   end
  end
 end
end
if SHOT.chargingShot then local snapCharge=buildSnapshot(character,root)local shotThreatMove=KEY.safeCarryDirection(character,root,goal,snapCharge) local direction=shotThreatMove or saferShotRun(character,root,goal,snapCharge) local flickCommit=SHOT.flickBackDirection and (SHOT.shotPhase=="flick" or SHOT.shotPhase=="jump") if flickCommit then direction=SHOT.flickBackDirection end local owner,ball,known=ballInfo()if not flickCommit and known and not owner and ball then local towardBall=flat(ball-root.Position)if towardBall.Magnitude>1.5 and towardBall.Magnitude<24 then local blended=towardBall.Unit*0.8+(direction or towardBall.Unit)*0.2 if blended.Magnitude>0.01 then direction=blended.Unit end end end if direction then if SHOT.shotRunDirection and not flickCommit and not shotThreatMove then local smooth=SHOT.shotRunDirection:Lerp(direction,0.15)if smooth.Magnitude>0.01 then direction=smooth.Unit end end if not flickCommit then
 local towardGoal=flat(goal-root.Position)
 local keeperSeen,keeperPressing=false,false
 for _,opponent in ipairs(snapCharge.opponents) do
  if opponent.keeper and opponent.root then
   keeperSeen=true
   if KEY.keeperIsPressuring(root,opponent.root) then keeperPressing=true end
  end
 end
 local approachLimit=keeperSeen and not keeperPressing and 33.6 or 42
 if towardGoal.Magnitude>0.1 and towardGoal.Magnitude<approachLimit then
  local f=towardGoal.Unit local approach=direction:Dot(f)
  if approach>0 then local sideways=direction-f*approach if sideways.Magnitude>0.05 then direction=sideways.Unit else direction=Vector3.new(-f.Z,0,f.X) end end
 end
end
if not flickCommit then
 for _,opponent in ipairs(snapCharge.opponents) do
  if opponent.keeper and opponent.root then
   local current=flat(root.Position-opponent.pos)
   local predictedKeeper=opponent.pos+opponent.flatVel*0.4
   local predictedGap=flat(root.Position+direction*8-predictedKeeper)
   local extra=KEY.keeperIsPressuring(root,opponent.root) and 6 or 3
   local safety=KEY.keeperSafetyRange(root,opponent.root,goal,TUNE.KeeperCloseRange)+extra
   if predictedGap.Magnitude<safety and predictedGap.Magnitude<current.Magnitude then
    local away=flat(root.Position-predictedKeeper)
    if away.Magnitude>0.1 then direction=away.Unit end
   end
  end
 end
end
SHOT.shotRunDirection=direction setMove(character,direction)end UI.playButton.Text="Auto: "..string.upper(SHOT.shotPhase)return end if SHOT.pickupRunDirection and os.clock()<SHOT.pickupRunUntil and not KEY.inKeeperMode() then setMove(character,SHOT.pickupRunDirection)UI.playButton.Text="Auto: PICKUP JUMP"return end local owner,ball,known,ballVel=ballInfo()
-- Teammate AI may not be represented by a Player user ID.
local allyCarrier=known and ball and KEY.allyBotCarrier(character,owner,ball,ballVel)
if allyCarrier and not detectDeadBall(ball,owner) then
 local allySnap=buildSnapshot(character,root)
 local allyActor=KEY.resolveBallActor(owner)
 if allyActor and sameTeam(allyActor) then teamRequest(root,allyActor,allySnap) end
 local support=KEY.openSupportPoint(character,root,allyCarrier.Position,goal,allySnap)
 if support then
  local toward=flat(support-root.Position)
  if toward.Magnitude>3 then setMove(character,toward.Unit) else stopMoving() end
  UI.playButton.Text="Auto: GET OPEN"
  return
 end
end
-- A completed play takes priority over loose-ball contests.
do
 local earlyDead,earlyReason=detectDeadBall(ball,owner)
 KEY.suppressLooseContest=earlyDead
 local reason=string.lower(tostring(earlyReason or ""))
 if earlyDead and earlyReason~="NO BALL" and earlyReason~="MATCH STATE"
  and not reason:find("kickoff",1,true) then
  KEY.cancelShotRetreat()
  KEY.cancelBallSlide()
  local destination=noBallSpawn(character,goal)
  local delta=destination and flat(destination-root.Position)
  if delta and delta.Magnitude>4 then
   setMove(character,delta.Unit)
   UI.playButton.Text="Auto: BALL SPAWN"
  else
   stopMoving()
   UI.playButton.Text=destination and "Auto: WAIT AT BALL SPAWN" or "Auto: DEAD BALL"
  end
  enterState("DEADBALL",earlyReason or "DEAD BALL")
  debugInfo.mode="DEAD BALL";debugInfo.note=tostring(earlyReason);updateDebugOverlay()
  return
 end
end
local noOwner=owner==nil or owner==0
local restartSpot=noBallSpawn(character,goal)
if KEY.faceoffActiveUntil and now>KEY.faceoffActiveUntil then KEY.faceoffActiveUntil=nil;KEY.wingFaceoff=nil end
if not noOwner then KEY.faceoffActiveUntil=nil;KEY.wingFaceoff=nil end
if frozen~=true and KEY.faceoffActiveUntil and noOwner and not SHOT.chargingShot and now>=(KEY.nextFaceoff or 0) then
 local target=ball or restartSpot
 local delta=target and flat(target-root.Position)
 if delta and delta.Magnitude>1 and delta.Magnitude<75 then
  local own=ownGoalPoint(character)
  local pitch=own and flat(goal-own)
  if pitch and pitch.Magnitude>1 then
   local forward=pitch.Unit
   local side=Vector3.new(-forward.Z,0,forward.X)
   local lateral=flat(root.Position-target):Dot(side)
   local behind=flat(root.Position-target):Dot(forward)
   local wing=KEY.wingFaceoff
   if not wing and math.abs(lateral)>=12 and behind<0 then
    wing={sign=lateral>0 and 1 or -1,untilTime=now+1.1}
    KEY.wingFaceoff=wing
   end
   if wing then
    local direction=forward-side*wing.sign
    if now<wing.untilTime then setMove(character,direction.Unit) else stopMoving() end
    UI.playButton.Text="Auto: WING FACEOFF"
    return
   end
  end
  KEY.beginFaceoffTrial(character,delta.Magnitude,now)
  setMove(character,delta.Unit)
  UI.playButton.Text="Auto: FACEOFF"
  local approach=math.max(0,flat(root.AssemblyLinearVelocity):Dot(delta.Unit))
  local trial=KEY.faceoffTrial
  local adjustment=trial and KEY.faceoffOffsets[trial.index] or 0
  local startDistance=math.clamp(15+math.max(approach,12)*0.46+adjustment,19,36)
  if delta.Magnitude<=startDistance then
   KEY.nextFaceoff=now+12
   KEY.nextLooseContest=now+1.2
   KEY.faceoffActiveUntil=nil
   -- Clear any stale held jump and retry briefly if the opening freeze swallowed it.
   KEY.releaseJump()
   KEY.contestJump(humanoid,true,0.10)
   humanoid.Jump=true
   pcall(function() humanoid:ChangeState(Enum.HumanoidStateType.Jumping) end)
   local faceoffToken=KEY.faceoffToken
   task.spawn(function()
    local deadline=os.clock()+0.30
    repeat
     RunService.Heartbeat:Wait()
     if not alive or not playing or player.Character~=character or KEY.inKeeperMode()
      or KEY.faceoffToken~=faceoffToken then return end
     local state=humanoid:GetState()
     if humanoid.FloorMaterial==Enum.Material.Air or state==Enum.HumanoidStateType.Freefall
      or root.AssemblyLinearVelocity.Y>1 then break end
     if not KEY.jumpHeld then KEY.contestJump(humanoid,true,0.10) end
     humanoid.Jump=true
    until os.clock()>=deadline
    local sent=false
    local sendDeadline=os.clock()+0.20
    repeat
     if not alive or not playing or player.Character~=character or KEY.inKeeperMode()
      or KEY.faceoffToken~=faceoffToken then return end
     sent=teamTap("faceoff",0x45,BINDS.tackle,0.12)
     if not sent then RunService.Heartbeat:Wait() end
    until sent or os.clock()>=sendDeadline
    if sent then
     SHOT.lastTackle=os.clock()
     if trial and KEY.faceoffTrial==trial then trial.action=true end
     -- After the kickoff slide reaches the ball, keep steering into a
     -- reachable opponent or away from threats as on other ground balls.
     KEY.ballSlideUntil=os.clock()+1.0
     local contactDeadline=os.clock()+0.70
     while os.clock()<contactDeadline and alive and playing and player.Character==character do
      local currentOwner,currentBall,knownNow=ballInfo()
      if not knownNow or not currentBall or KEY.inKeeperMode() then break end
      if currentOwner==player.UserId or flat(currentBall-root.Position).Magnitude<=3.5 then
       local untilTime=os.clock()+0.40
       KEY.ballSlideUntil=untilTime
       repeat
        local _,enemyRoot=KEY.nearHittableActor(root)
        local enemyDir=enemyRoot and flat(enemyRoot.Position-root.Position) or nil
        local direction=enemyDir and enemyDir.Magnitude>0.1 and enemyDir.Unit
         or (enemyRoot and KEY.looseMoveDirection) or KEY.slideEscape(character,root)
        if direction then
         KEY.looseMoveDirection=direction
         KEY.looseMoveUntil=untilTime
         setMove(character,direction)
        end
        RunService.Heartbeat:Wait()
       until os.clock()>=untilTime or not alive or not playing or player.Character~=character or KEY.inKeeperMode()
       break
      end
      if currentOwner~=nil and currentOwner~=0 then break end
      RunService.Heartbeat:Wait()
     end
    end
   end)
  end
  return
 end
end
-- Off the ball, jump when an incoming opposing slide is about to reach us.
local slideImpact=known and owner~=player.UserId and KEY.incomingSlideTime(root) or nil
if slideImpact and slideImpact<=0.22 and not KEY.suppressLooseContest
 and not SHOT.chargingShot and not KEY.shotHeld and not KEY.jumpHeld
 and humanoid.FloorMaterial~=Enum.Material.Air and now>=(KEY.nextPickupJump or 0) then
 local run=KEY.ownedMove
 if typeof(run)~="Vector3" or flat(run).Magnitude<0.05 then run=flat(goal-root.Position) end
 if KEY.startPickupAirJump(character,root,humanoid,run,true) then
  UI.playButton.Text="Auto: JUMP SLIDE"
  return
 end
end
-- Jump for an approaching pass or an opponent sliding at us; otherwise slide to the ball.
local jumpReason=known and noOwner and ball and KEY.pickupJumpReason(root,ball,ballVel) or nil
local jumpPickup=known and noOwner and ball and not KEY.suppressLooseContest
 and now>=(KEY.nextPickupJump or 0) and KEY.jumpablePickup(root,ball,ballVel,jumpReason)
local groundPickup=known and noOwner and ball and KEY.isGroundBall(root,ball,ballVel,false)
local incomingSlide=jumpPickup and KEY.incomingSlideTime(root) or nil
local contestedRace=jumpPickup and KEY.findRaceOpponent(root,ball)~=nil and not incomingSlide
if jumpPickup and (jumpReason=="pass" or jumpReason=="air" or not groundPickup or jumpReason=="slide")
 and (jumpReason=="pass" or jumpReason=="air" or not contestedRace) and flat(ball-root.Position).Magnitude<24 then KEY.watchPickupJump(character,root,humanoid) end
-- Ground-ball slide detection runs on Heartbeat, independent of movement-state returns.
if not known then
 KEY.noBallSince=KEY.noBallSince or now
 if now-KEY.noBallSince<0.25 then UI.playButton.Text="Auto: waiting for ball";return end
 KEY.cancelShotRetreat()
 local destination=noBallSpawn(character,goal)
 local delta=destination and flat(destination-root.Position)
 if delta and delta.Magnitude>4 then
  setMove(character,delta.Unit)
  UI.playButton.Text="Auto: BALL SPAWN"
 else
  stopMoving()
  UI.playButton.Text=destination and "Auto: WAIT AT BALL SPAWN" or "Auto: waiting for ball"
 end
 return
end
if ball then KEY.noBallSince=nil end
local holder=KEY.resolveBallActor(owner)
local carrying=owner==player.UserId
if not carrying then KEY.shotAreaEntry=nil;KEY.flickSetupState=nil;KEY.gkFlickBackState=nil;KEY.carryTacticsState=nil end
local snap=buildSnapshot(character,root)updateKeeperMemory(snap,goalFrame)local holderItem=holder and snap.byPlayer[holder]or nil local enemyHas=holderItem and holderItem.opponent or false local teammateHas=holderItem and holderItem.teammate or false if holder and holder~=player and not enemyHas and not teammateHas then local maybeOpponent=isOpponent(holder)if maybeOpponent then enemyHas=true elseif sameTeam(holder)then teammateHas=true else stopMoving();UI.playButton.Text="Auto: unknown ball owner";return end end if KEY.shotHeld and not SHOT.chargingShot and not KEY.teamPassPending and(not enemyHas or opponentDodging(holder))then releaseMouse()end local goalVector=flat(goal-root.Position)local forward=goalVector.Magnitude>0.01 and goalVector.Unit or Vector3.new(0,0,-1)local dead,deadReason=detectDeadBall(ball,owner)
if dead then
 deadBallReason=deadReason or "DEAD BALL"
 if deadReason=="NO BALL" then
  KEY.noBallSince=KEY.noBallSince or now
  if now-KEY.noBallSince<0.25 then UI.playButton.Text="Auto: waiting for ball";return end
 end
 if SHOT.chargingShot then SHOT.shotToken+=1;finishShotVisual() end
 if KEY.tackleHeld then releaseTackle() end
 KEY.cancelShotRetreat()
 local destination=noBallSpawn(character,goal)
 local delta=destination and flat(destination-root.Position)
 if delta and delta.Magnitude>4 then
  setMove(character,delta.Unit)
  UI.playButton.Text="Auto: BALL SPAWN"
 else
  stopMoving()
  UI.playButton.Text=destination and "Auto: WAIT AT BALL SPAWN" or "Auto: DEAD BALL"
 end
 enterState("DEADBALL",deadReason or "DEAD BALL")
 debugInfo.mode="DEAD BALL";debugInfo.note=tostring(deadReason);updateDebugOverlay();return
end
-- Ground-ball interception is handled by the same Heartbeat slide detector.
if KEY.teamPassPending or now<teamPassUntil then
 if carrying and not KEY.inKeeperMode() then
  local passMove=KEY.safeCarryDirection(character,root,goal,snap) or saferShotRun(character,root,goal,snap)
  if passMove and passMove.Magnitude>0.1 then setMove(character,passMove.Unit) end
 end
 UI.playButton.Text="Auto: PASS";return
end
-- After the boost ends, re-evaluate defenders before returning to a straight run.
if carrying and IS_Slide.recentOpponent and now<(IS_Slide.recentDodgeUntil or 0) and not KEY.inKeeperMode() then
 local stillDodging=false
 if dodge and type(dodge.IsDribbling)=="function" then
  local ok,value=pcall(dodge.IsDribbling);stillDodging=not ok or value==true
 end
 if not stillDodging then
  local safe=KEY.safeCarryDirection(character,root,goal,snap)
  if safe and setMove(character,safe) then UI.playButton.Text="Auto: POST DODGE";return end
 end
end
-- Refresh goalkeeper data even when there are no other characters to trigger it.
if not moduleUsable(matchSettings,"IsGoalkeeperCharacter") then
 matchSettings=getModule("Modules.Gameplay.MatchSettings","IsGoalkeeperCharacter")
end
-- A keeper out of the way takes priority over fakes and ordinary shot setup.
if carrying and goalFrame and goalSize and KEY.keeperOpening(root,goal,snap)
 and flat(goal-root.Position).Magnitude<=100
 and (KEY.frontShotZone(character,root,true) or KEY.wideShotZone(character,root,true)) and not SHOT.chargingShot and not KEY.shotHeld then
 local distance=flat(goal-root.Position).Magnitude
 if distance<=45 then
  if KEY.tryCloseOpenTap(character,root,goal,goalFrame,goalSize,snap,true) then
   UI.playButton.Text="Auto: OPEN KEEPER PASS";return
  end
  if not KEY.frontShotZone(character,root,true) and KEY.wideShotZone(character,root,true) then
   local aim=(goalFrame*CFrame.new(0,-goalSize.Y*0.35,0)).Position
   if KEY.fakeTapLaneClear(character,root,aim,snap,nil,true) then
    local plan={point=aim,mode="straight",hold=holdForDistance(distance,"straight"),clearance=0,probability=1,
     noFake=true,keeperOpening=true,quickShot=true,forcePressureShot=true}
    if tryShot(plan,true) then UI.playButton.Text="Auto: OPEN KEEPER SHOT";return end
   end
  end
 else
  local aim=KEY.aimAwayFromKeeper(character,(goalFrame*CFrame.new(0,-goalSize.Y*0.35,0)).Position)
  local plan={point=aim,mode="straight",hold=holdForDistance(distance,"straight"),clearance=0,probability=1,
   noFake=true,keeperOpening=true,quickShot=true,forcePressureShot=true}
  if tryShot(plan,true) then
   UI.playButton.Text="Auto: OPEN KEEPER SHOT";return
  end
 end
 -- A blocked pass must not prevent movement or ordinary shot planning.
end
-- Lob after a missed dive before choosing an ordinary open-goal tap-in.
if carrying and KEY.tryKeeperMissShot(character,root,goal,goalFrame,goalSize,snap,now) then return end
if carrying and KEY.tryCloseOpenTap(character,root,goal,goalFrame,goalSize,snap) then
 UI.playButton.Text="Auto: OPEN GOAL TAP";return
end
if not carrying then KEY.missedKeeperState=nil end
-- Try the fake follow-up before the normal shot or team-pass planners.
if carrying and KEY.tryFakeTapIn(character,root,goal,goalFrame,goalSize,snap) then
 UI.playButton.Text="Auto: FAKE TAP-IN";return
end
-- A goalkeeper who has come out does not by itself make the goal occupied.
local emptyKeeperGoal=not KEY.enemyGoalOccupied(character,goal)
local outsideKeeper=carrying and goalFrame and goalSize and KEY.outsideKeeperForCurve(character,root,goal,goalSize) or nil
local keeperCurveShot=outsideKeeper and KEY.frontShotZone(character,root,emptyKeeperGoal)
 and goalVector.Magnitude<=(emptyKeeperGoal and KEY.emptyGoalShotRange(character) or KEY.coveredGoalShotRange(character))
-- A curve opportunity must not keep blocking the original shot indefinitely.
if keeperCurveShot and now>=(KEY.outsideCurveRetryAt or 0) then
 local pending=KEY.outsideCurveOpportunity
 if not pending or pending.character~=character or pending.keeper~=outsideKeeper.root then
  pending={character=character,keeper=outsideKeeper.root,since=now}
  KEY.outsideCurveOpportunity=pending
 end
 if now-pending.since>=0.8 then
  KEY.outsideCurveRetryAt=now+2
  KEY.outsideCurveOpportunity=nil
  keeperCurveShot=false
 end
elseif keeperCurveShot then
 keeperCurveShot=false
 KEY.outsideCurveOpportunity=nil
else
 KEY.outsideCurveOpportunity=nil
end
if carrying and emptyKeeperGoal and not keeperCurveShot and goalVector.Magnitude<=KEY.emptyGoalShotRange(character)
 and not KEY.inKeeperMode() and KEY.tryOpenGoalPass(character,root,goal,goalFrame,goalSize,snap) then
 UI.playButton.Text="Auto: OPEN GOAL";return
end
if carrying and not keeperCurveShot and not (emptyKeeperGoal and goalVector.Magnitude<=KEY.emptyGoalShotRange(character) and (KEY.frontShotZone(character,root,true) or KEY.wideShotZone(character,root,true))) and now>=(KEY.fakeFollowUntil or 0) and teamTryPass(root,goal,snap) then UI.playButton.Text="Auto: PASS";return end
if KEY.inKeeperMode() and not carrying then
 if now<teamDiveUntil then UI.playButton.Text="Auto: GK DIVE";return end
 if teamKeeperSave(character,root,goal,ball,owner,ballVel) then UI.playButton.Text="Auto: GK DIVE";return end
 local own=ownGoalPoint(character)
 if own then
  local target,mode=keeperTarget(character,root,ball,owner,ballVel,own,snap,goal)
  if target then
   local diff=flat(target-root.Position)
   if diff.Magnitude>1.2 then setMove(character,diff.Unit) else stopMoving() end
   UI.playButton.Text="Auto: "..(mode or "KEEPER")
   enterState("KEEPER",mode or "KEEPER")
   return
  end
 end
 stopMoving();UI.playButton.Text="Auto: waiting for keeper goal";return
end
if teammateHas then teamRequest(root,holder,snap) end
local target,mode local centerTarget=carrying and centerLaneTarget(character,root,goal)or nil if not carrying then centerRecovery=false end debugInfo.clearance=nil debugInfo.plan=nil debugInfo.flickSafe=nil debugInfo.ownKeeperSafe=nil debugInfo.note=""if carrying then target,mode=goal,"CARRY"enterState("CARRY","CARRY")local sideEscapeTarget=goalSideEscape(character,root,goal,goalSize)local goodAngle=KEY.frontShotZone(character,root,emptyKeeperGoal) or (emptyKeeperGoal and KEY.wideShotZone(character,root,true)) if calibration.active then local nowC=os.clock()if calibration.measuring then if nowC-calibration.measureStart>=0.28 then calibration.measuring=false local moved=0 if known and ball and calibration.startPos then moved=flat(ball-calibration.startPos).Magnitude end if moved>1 then table.insert(calibration.samples,{hold=calibration.holds[calibration.index],speed=moved/math.max(nowC-calibration.measureStart-0.03,0.05)})end calibration.index+=1 calibration.nextAt=nowC+1.2 if calibration.index>#calibration.holds then calibration.active=false calibration.holdOverride=nil local okFit=fitPowerModel(calibration.samples)UI.curveStatus.Text=okFit and("Power calibrated: s0="..string.format("%.1f",powerModel.s0).." s1="..string.format("%.1f",powerModel.s1))or"Calibration failed (no ball readings)"else calibration.holdOverride=calibration.holds[calibration.index]UI.curveStatus.Text="Calibrating "..calibration.index.."/"..#calibration.holds end end elseif nowC>=calibration.nextAt and goalFrame then local hold=calibration.holdOverride or calibration.holds[calibration.index]calibration.startPos=ball calibration.measuring=true calibration.measureStart=nowC+hold+0.08 SHOT.nextShot=0 local cplan={point=goal,mode="straight",hold=hold,cornerIndex=0,clearance=99,probability=1}if tryShot(cplan,true)then UI.playButton.Text="Auto: CALIBRATE"return end end end KEY.nearKeeperRoot=nil KEY.nearKeeperDistance=math.huge local keeperItem,keeperClose,opposingNearGoal,uncertainTeamNearGoal=nil,false,false,false for _,item in ipairs(snap.players)do if flat(item.pos-goal).Magnitude<32 then if item.opponent then opposingNearGoal=true elseif not item.teammate then uncertainTeamNearGoal=true end end if item.opponent and item.keeper then if not keeperItem or flat(item.pos-goal).Magnitude<flat(keeperItem.pos-goal).Magnitude then keeperItem=item end if item.dist<KEY.nearKeeperDistance then KEY.nearKeeperRoot=item.root KEY.nearKeeperDistance=item.dist end if item.dist<KEY.keeperSafetyRange(root,item.root,goal,TUNE.KeeperCloseRange) then keeperClose=true end end end local keeperDiving=keeperItem and keeperItem.diving or false local keeperRootPart=keeperItem and keeperItem.root or nil local keeperDistance=keeperItem and keeperItem.dist or math.huge local verifiedGoalkeeperState=moduleUsable(matchSettings,"IsGoalkeeperCharacter")local missedDive=false if keeperDiving and keeperRootPart and keeperDistance>12 then local keeperToPlayer=flat(root.Position-keeperRootPart.Position)local keeperVelocity=flat(keeperRootPart.AssemblyLinearVelocity)local towardPlayer=keeperToPlayer.Magnitude>0.1 and keeperVelocity:Dot(keeperToPlayer.Unit)or 0 missedDive=towardPlayer<1 or math.abs(keeperRootPart.CFrame.UpVector.Y)<0.45 end local vacantGoal=verifiedGoalkeeperState and not keeperRootPart and not opposingNearGoal and not uncertainTeamNearGoal local urgentLob=missedDive
-- When defenders are distant and the goalkeeper is not charging, take the available shot.
local keeperClosing=0
if keeperRootPart then
 local toPlayer=flat(root.Position-keeperRootPart.Position)
 if toPlayer.Magnitude>0.1 then keeperClosing=flat(keeperRootPart.AssemblyLinearVelocity):Dot(toPlayer.Unit) end
end
local fieldThreat=false
for _,opponent in ipairs(snap.opponents) do
 if not opponent.keeper and opponent.dist<22 then fieldThreat=true;break end
end
local freeShotOpportunity=goodAngle and goalVector.Magnitude<=TUNE.ShotRange
 and not keeperClose and not fieldThreat and not uncertainTeamNearGoal
 and (not keeperRootPart or (keeperDistance>=30 and keeperClosing<=3 and not KEY.keeperIsPressuring(root,keeperRootPart)))
local isPressing,hasShotTime=KEY.shotPressure(root,snap)
if KEY.keeperAggressive(root,snap) then isPressing=true end
local pressureNearest=math.huge
for _,opponent in ipairs(snap.opponents) do pressureNearest=math.min(pressureNearest,opponent.dist) end
local fieldOwn=ownGoalPoint(character)
local middleAligned=false
if fieldOwn and goalSize then
 local axis=flat(goal-fieldOwn)
 if axis.Magnitude>1 then
  axis=axis.Unit
  local lateral=Vector3.new(-axis.Z,0,axis.X)
  middleAligned=math.abs(flat(root.Position-goal):Dot(lateral))<=math.max(12,goalSize.X*0.5)
 end
end
-- Track time in the shooting area so an aggressive keeper cannot cause indefinite stalling.
if goodAngle and goalVector.Magnitude<=TUNE.DirectRange then
 if not KEY.shotAreaEntry or KEY.shotAreaEntry.character~=character then
  KEY.shotAreaEntry={character=character,since=now}
 end
else
 KEY.shotAreaEntry=nil
end
local pressureTimeout=isPressing and KEY.shotAreaEntry and now-KEY.shotAreaEntry.since>=2.0
local forcePressureShot=isPressing and goodAngle and goalVector.Magnitude<=TUNE.DirectRange
 and ((middleAligned and pressureNearest>=8.4) or pressureTimeout)
local urgentPressShot=isPressing and (hasShotTime or forcePressureShot)
local passedDefender=goodAngle and goalVector.Magnitude<=TUNE.DirectRange and KEY.passedDefenderShot(root,goal,snap)
local fakeOpening=keeperItem and keeperDiving and KEY.fakeKeeper==keeperItem.player
 and now<(KEY.fakeFollowUntil or 0)
local insideShotBox=KEY.inNoFlickBox(character,root)
local plan=nil
if goalFrame and goalSize and goodAngle and ((not emptyKeeperGoal and goalVector.Magnitude<=TUNE.ShotRange) or (emptyKeeperGoal and goalVector.Magnitude<=KEY.emptyGoalShotRange(character))) and(urgentLob or fakeOpening or not keeperClose or urgentPressShot or (insideShotBox and not isPressing))then
 plan=planShot(character,root,snap,goalFrame,goalSize,goal,keeperItem,freeShotOpportunity)
end
if emptyKeeperGoal and not plan and goalFrame and goalSize and goodAngle and goalVector.Magnitude<=KEY.emptyGoalShotRange(character) then
 local aim=(goalFrame*CFrame.new(goalSize.X*0.42,goalSize.Y*0.22,0)).Position
 plan={point=aim,mode="straight",hold=holdForDistance(goalVector.Magnitude,"straight"),clearance=0,probability=0.5}
end
if emptyKeeperGoal and plan then
 plan.mode="straight"
 plan.openTop=true
 plan.point=(goalFrame*CFrame.new(goalSize.X*0.42,goalSize.Y*0.22,0)).Position
end
if (pressureTimeout or passedDefender) and not plan and goalFrame and goalSize and goodAngle and (not emptyKeeperGoal or goalVector.Magnitude<=KEY.emptyGoalShotRange(character)) then
 local aim=(goalFrame*CFrame.new(0,-goalSize.Y*0.35,0)).Position
 plan={point=aim,mode="straight",hold=holdForDistance(goalVector.Magnitude,"straight"),clearance=0,probability=0.5}
end
if passedDefender and plan then plan.noFake=true end
if fakeOpening and not plan and goalFrame and goalSize and goodAngle and goalVector.Magnitude<=TUNE.ShotRange then
 local keeperX=goalFrame:PointToObjectSpace(keeperItem.pos).X
 local aimX=keeperX>=0 and -0.43 or 0.43
 local aim=(goalFrame*CFrame.new(goalSize.X*aimX,-goalSize.Y*0.35,0)).Position
 plan={point=aim,mode="straight",hold=holdForDistance(goalVector.Magnitude,"straight"),clearance=0,probability=0.5}
end
if fakeOpening and plan and goalFrame and goalSize then
 local keeperX=goalFrame:PointToObjectSpace(keeperItem.pos).X
 local aimX=keeperX>=0 and -0.43 or 0.43
 plan.point=(goalFrame*CFrame.new(goalSize.X*aimX,-goalSize.Y*0.35,0)).Position
end
-- For a verified keeper outside the box, select a low target on their far side.
local curveWanted=keeperCurveShot and not fakeOpening
if curveWanted then
 local predicted=outsideKeeper.pos+outsideKeeper.velocity*0.20
 local keeperX=goalFrame:PointToObjectSpace(predicted).X
 local side=keeperX>=0 and -1 or 1
 local target=(goalFrame*CFrame.new(goalSize.X*side*0.36,-goalSize.Y*0.34,0)).Position
 if not plan then plan={point=target,hold=holdForDistance(goalVector.Magnitude,"curve"),clearance=0,probability=0.5} end
 plan.point=target;plan.mode="curve";plan.outsideKeeperCurve=true;plan.curveSide=side;plan.openTop=false
end
-- An occupied net is never treated as an open-goal shot from midfield.
if plan and not emptyKeeperGoal and goalVector.Magnitude>KEY.coveredGoalShotRange(character) then plan=nil end
local nearestDefender=math.huge local flickThreat=false for _,item in ipairs(snap.opponents)do local offset=flat(item.pos-root.Position)local distance=offset.Magnitude nearestDefender=math.min(nearestDefender,distance)local rel=flat(item.flatVel-root.AssemblyLinearVelocity)local predicted=(offset+rel*TUNE.FlickThreatLead).Magnitude local safetyRange=item.keeper and KEY.keeperSafetyRange(root,item.root,goal,TUNE.FlickKeeperSafety) or TUNE.FlickSafetyRange if distance<safetyRange or predicted<safetyRange then flickThreat=true end end local ownGk=ownKeeperRoot(character)local ownKeeperSafe=true if plan then ownKeeperSafe=ownKeeperLaneSafe(character,root,plan.point,ownGk)end local heldFor=possessionSince>0 and os.clock()-possessionSince or 0 local pressured=nearestDefender<TUNE.PressuredRange local aggr=cfg.aggression local requiredClearance=(pressured or heldFor>TUNE.HoldTime.urgent)and TUNE.Clearance.pressured or TUNE.Clearance.normal if aggr==2 then requiredClearance=math.max(1.5,requiredClearance-1.5)elseif aggr==3 then requiredClearance=requiredClearance+1.5 end local triggerHold=pressured and TUNE.HoldTime.pressured or TUNE.HoldTime.normal if aggr==2 then triggerHold*=0.7 elseif aggr==3 then triggerHold*=1.3 end local shotClearance=plan and plan.clearance or-math.huge local probability=plan and plan.probability or 0 local openGoal=emptyKeeperGoal and plan~=nil and plan.clearance>=TUNE.OpenGoalClearance and not opposingNearGoal and not uncertainTeamNearGoal and not keeperClose local clearEarlyShot=plan~=nil and goodAngle and goalVector.Magnitude>=38 and goalVector.Magnitude<=TUNE.ShotRange and shotClearance>=TUNE.OpenGoalClearance and probability>=0.4 and not keeperClose local freeShot=plan~=nil and freeShotOpportunity and shotClearance>=0 local directShot=plan~=nil and(plan.mode~="straight"or openGoal or clearEarlyShot or freeShot or probability>=0.52 or(flickThreat and shotClearance>=7 and goalVector.Magnitude<=TUNE.DirectRange)or(not ownKeeperSafe and shotClearance>=6 and goalVector.Magnitude<=TUNE.DirectRange+5))local keeperStayingBack=keeperRootPart and not keeperDiving and not KEY.keeperIsPressuring(root,keeperRootPart) local awaitCloser=keeperStayingBack and keeperDistance>35.7 and goalVector.Magnitude>35.7 local flickOpportunity=plan~=nil and ownKeeperSafe and goodAngle and not isPressing and (not keeperClose or insideShotBox) and not fieldThreat and goalVector.Magnitude<=46 and shotClearance>=0 and probability>=0.3 local oneOnOneFlick=false
if plan and keeperItem and not keeperDiving and not keeperClose and not isPressing and ownKeeperSafe
 and goalVector.Magnitude>=math.max(30,TUNE.FlickMinDistance-4)
 and goalVector.Magnitude<=KEY.coveredGoalShotRange(character)
 and shotClearance>=0 and probability>=0.25 and KEY.flickReady() and KEY.flickSituationSafe(root,snap) then
 local defenders=KEY.flickDefenderAssessment(character,root,snap,goal)
 oneOnOneFlick=defenders==0
end
local readyToShoot=plan~=nil and ownKeeperSafe and (not awaitCloser or curveWanted or emptyKeeperGoal or freeShot or flickOpportunity or oneOnOneFlick or forcePressureShot or fakeOpening or passedDefender) and(curveWanted or emptyKeeperGoal or fakeOpening or urgentLob or openGoal or clearEarlyShot or freeShot or flickOpportunity or oneOnOneFlick or forcePressureShot or passedDefender or(urgentPressShot and shotClearance>=-1 and goalVector.Magnitude<=TUNE.DirectRange) or(heldFor>=triggerHold and goodAngle and shotClearance>=requiredClearance and probability>=0.4))local flickSafe=plan~=nil and cfg.flick and not keeperDiving and not keeperClose and not flickThreat and ownKeeperSafe and goalVector.Magnitude>=TUNE.FlickMinDistance and shotClearance>=requiredClearance debugInfo.clearance=plan and plan.clearance or nil debugInfo.required=requiredClearance debugInfo.heldFor=heldFor debugInfo.flickSafe=flickSafe debugInfo.ownKeeperSafe=ownKeeperSafe debugInfo.plan=plan
-- Briefly back away for a little extra keeper room when there is time to flick.
local backForFlick=not UI.makeWay and not curveWanted and plan and cfg.flick and keeperRootPart
 and not keeperDiving and not isPressing and not fieldThreat and not fakeOpening
 and not KEY.keeperAggressive(root,snap) and goodAngle and goalVector.Magnitude>=30
 and goalVector.Magnitude<=53 and keeperDistance>=24 and keeperDistance<36 and KEY.flickReady()
if backForFlick then
 local back=KEY.gkFlickBackState
 if not back and now>=(KEY.nextGkFlickBack or 0) then
  back={character=character,since=now}
  KEY.gkFlickBackState=back
 end
 if back and back.character==character and now-back.since<0.30 then
  setMove(character,-forward)
  UI.playButton.Text="Auto: FLICK SPACE"
  return
 elseif back then
  KEY.gkFlickBackState=nil
  KEY.nextGkFlickBack=now+3
 end
elseif KEY.gkFlickBackState then
 KEY.gkFlickBackState=nil
 KEY.nextGkFlickBack=now+3
end
-- If the keeper stays back, step slightly to one side so the existing Q flick cuts inward.
if cfg.flick and not UI.makeWay and not curveWanted and keeperItem and keeperRootPart and not keeperDiving and not isPressing
 and not keeperClose and keeperDistance>36 and not fieldThreat and ownKeeperSafe and KEY.flickSituationSafe(root,snap)
 and goodAngle and fieldOwn and goalVector.Magnitude>=30 and goalVector.Magnitude<=53
 and KEY.flickReady() and now>=(KEY.nextFlickSetup or 0) and not fakeOpening then
 local pitch=flat(goal-fieldOwn)
 if pitch.Magnitude>1 then
  pitch=pitch.Unit
  local lateral=Vector3.new(-pitch.Z,0,pitch.X)
  local offset=flat(root.Position-goal):Dot(lateral)
  if math.abs(offset)<8.5 then
   local setup=KEY.flickSetupState
   if not setup or setup.character~=character then
    local keeperOffset=flat(keeperRootPart.Position-goal):Dot(lateral)
    setup={character=character,since=now,side=keeperOffset>=0 and -1 or 1}
    KEY.flickSetupState=setup
   end
   if now-setup.since<1.2 then
    local targetOffset=setup.side*10.5
    local shift=targetOffset-offset
    if math.abs(shift)>0.2 then
     setMove(character,lateral*(shift>0 and 1 or -1))
     UI.playButton.Text="Auto: FLICK SETUP"
     return
    end
   end
   KEY.flickSetupState=nil
   KEY.nextFlickSetup=now+3
  elseif KEY.flickSetupState then
   KEY.flickSetupState=nil
   KEY.nextFlickSetup=now+3
  end
 end
else
 KEY.flickSetupState=nil
end
local fakeReactionWait=KEY.fakeKeeper and now<(KEY.fakeFollowUntil or 0)
 and now<(KEY.fakeStarted or 0)+0.50
if not UI.makeWay and plan and readyToShoot and not SHOT.chargingShot and not fakeReactionWait then
 local defenders,beaten=KEY.flickDefenderAssessment(character,root,snap,goal)
 -- Prefer flicks in a keeper-only matchup. Against field defenders, choose
 -- them less often, and only after the defenders have been passed safely.
 local preferFlick=defenders==0 or (beaten and math.random()<0.35)
 local direct=emptyKeeperGoal or isPressing or fakeOpening or not cfg.flick or not preferFlick
  or plan.mode~="straight" or not KEY.flickReady() or not KEY.flickSituationSafe(root,snap)
 if direct then SHOT.flickBackDirection=nil end
 if direct and isPressing and not hasShotTime and not forcePressureShot and not fakeOpening and not emptyKeeperGoal and not curveWanted then
  mode="MAKE SPACE"
  target=root.Position-forward*12
 else
  if not direct then
   SHOT.flickBackDirection=chooseFlickDirection(character,root,goal,snap,ownGk,ownGoalPoint(character))
   plan.flickDirection=SHOT.flickBackDirection
   if not SHOT.flickBackDirection then direct=true end
  end
  if direct or SHOT.flickBackDirection then
   plan.quickShot=emptyKeeperGoal or freeShot or flickOpportunity or fakeOpening or passedDefender or (direct and isPressing)
   plan.followFake=fakeOpening and true or false
   plan.forcePressureShot=emptyKeeperGoal or forcePressureShot or fakeOpening or curveWanted or passedDefender
   if tryShot(plan,direct) then
    local direction=SHOT.flickBackDirection or saferShotRun(character,root,goal,snap)
    SHOT.shotRunDirection=direction
    if direction then setMove(character,direction) end
    local label=direct and "SHOOT" or "FLICK"
    UI.playButton.Text="Auto: "..label
    enterState("SHOOT",label.." p="..string.format("%.2f",plan.probability or 0))
    updateDebugOverlay()
    return
   else
    mode="NO SHOT CONTROL"
   end
  else
   mode="FIND FLICK SPACE"
  end
 end
elseif not goodAngle then mode="FIND ANGLE"end local retreatDepth=keeperStayingBack and 37.8 or 42 if(goalVector.Magnitude<(keeperRootPart and KEY.keeperSafetyRange(root,keeperRootPart,goal,retreatDepth) or 42) or keeperClose)and not keeperDiving and not SHOT.chargingShot then target=root.Position+(keeperClose and KEY.keeperRetreat(root,KEY.nearKeeperRoot,forward) or -forward)*14 mode="MAKE SPACE"enterState("CARRY","MAKE SPACE")elseif not goodAngle and goalVector.Magnitude<85 and goalFrame then local own=ownGoalPoint(character) local axis=own and flat(goal-own) if axis and axis.Magnitude>1 then axis=axis.Unit local depth=math.clamp(-flat(root.Position-goal):Dot(axis),35,55) local lanePoint=goal-axis*depth local towardCenter=flat(lanePoint-root.Position) if towardCenter.Magnitude>0.1 then target=root.Position+towardCenter.Unit*math.min(14,towardCenter.Magnitude) mode="FIND ANGLE" end end end if UI.makeWay then local threat,threatDistance=nil,math.huge for _,item in ipairs(snap.opponents)do if item.dist<threatDistance then threat,threatDistance=item,item.dist end end local side=Vector3.new(-forward.Z,0,forward.X)if threat and side:Dot(flat(threat.pos-root.Position))>0 then side=-side end local advance=threat and threatDistance<22 and-forward*0.6 or forward local move=advance+side*(threat and threatDistance<30 and 0.8 or 0.15)if move.Magnitude>0.1 then target=root.Position+move.Unit*14 end mode="MAKE WAY TEST"end if sideEscapeTarget and not SHOT.chargingShot and not keeperClose and mode~="MAKE SPACE" then target=sideEscapeTarget mode="LEAVE GOAL SIDE"end if centerTarget and not keeperClose and mode~="MAKE SPACE" then target,mode=centerTarget,"RETURN CENTER"end elseif teammateHas then
 local holderLead=holderItem and holderItem.flatVel*0.35 or Vector3.zero
 if holderLead.Magnitude>6 then holderLead=holderLead.Unit*6 end
 target=KEY.openSupportPoint(character,root,ball+holderLead,goal,snap) or root.Position
 mode="OPEN"
 enterState("OPEN","OPEN")elseif enemyHas and holderItem and holderItem.keeper then local ownPos=ownGoalPoint(character)local bestOpp,bestScore=nil,-math.huge for _,item in ipairs(snap.opponents)do if not item.keeper then local danger=ownPos and flat(item.pos-ownPos).Magnitude or item.dist local score=-danger local covered=false for _,mate in ipairs(snap.teammates)do local d=flat(mate.pos-item.pos).Magnitude if d<TUNE.MarkCoverDistance and d<flat(root.Position-item.pos).Magnitude then covered=true;break end end if not covered then score+=15 end if score>bestScore then bestOpp,bestScore=item,score end end end if bestOpp then target,mode=bestOpp.pos,"MARK PLAYER"enterState("MARK","MARK PLAYER")if ownPos then local away=flat(bestOpp.pos-ownPos)if away.Magnitude>10 then local mark=ownPos+away.Unit*math.min(away.Magnitude-6,20)target=Vector3.new(mark.X,root.Position.Y,mark.Z)end end else target,mode=root.Position,"WAIT FOR PLAYER"enterState("WAIT","WAIT FOR PLAYER")end else target,mode=ball,enemyHas and"DEFEND"or"CHASE"
if (owner==nil or owner==0) and ballVel then
 local predicted=KEY.predictLooseBall(character,root,humanoid,ball,ballVel,snap,now)
 if predicted then target=predicted end
end
enterState(enemyHas and"DEFEND"or"CHASE",mode)if (owner==nil or owner==0) and not enemyHas and not KEY.inKeeperMode() then
 local chasePoint=target or ball
 local race=KEY.looseRaceEstimate(root,humanoid,chasePoint,snap)
 if race.win then
  target=chasePoint;mode="CHASE: FIRST"
  enterState("CHASE",mode)
 elseif race.mate and race.mateTime+0.18<race.ours and race.mateTime+0.10<race.opponentTime then
  local attackDir=flat(goal-chasePoint).Magnitude>0.1 and flat(goal-chasePoint).Unit or forward
  local lateral=Vector3.new(-attackDir.Z,0,attackDir.X)
  local side=lateral:Dot(flat(root.Position-chasePoint))>=0 and lateral or-lateral
  target=chasePoint+attackDir*10+side*12;mode="CHASE: YIELD"
  enterState("CHASE",mode)
 end
end if (owner==nil or owner==0) and flat(ball-root.Position).Magnitude<14 then local nearestOpponent,nearestDistance=nil,math.huge for _,item in ipairs(snap.opponents)do local distance=flat(item.pos-ball).Magnitude if distance<nearestDistance then nearestOpponent,nearestDistance=item,distance end end if nearestOpponent and nearestDistance<12 then local rivalRoot=nearestOpponent.root local rivalOffset=flat(rivalRoot.Position-root.Position)local face=flat(root.CFrame.LookVector)local relative=flat(rivalRoot.AssemblyLinearVelocity-root.AssemblyLinearVelocity)local predicted=rivalOffset+relative*0.25 local myDistance=flat(ball-root.Position).Magnitude if rivalOffset.Magnitude<8 and predicted.Magnitude<7 and predicted.Magnitude>0.1 and myDistance<=nearestDistance+5 and face.Magnitude>0.1 and face.Unit:Dot(predicted.Unit)>0.65 and not opponentDodging(nearestOpponent.player)and os.clock()-SHOT.lastTackle>=1.2 then tryTackle(nearestOpponent.player)mode="CONTEST: SLIDE"end end end local interceptPoint local signal=enemyHas and holder and passCharges[holder]if signal and workspace:GetServerTimeNow()-signal.seen<0.8 then local holderRoot=holderItem and holderItem.root or(KEY.actorCharacter(holder) and KEY.actorCharacter(holder):FindFirstChild("HumanoidRootPart"))if holderRoot then local direction=signal.direction or flat(holderRoot.CFrame.LookVector)if direction.Magnitude>0.1 then direction=direction.Unit local bv=ballVel and flat(ballVel)or nil local speed=bv and bv.Magnitude or 0 if speed<8 then local along=flat(root.Position-holderRoot.Position):Dot(direction)local lead=math.clamp(along/42,0,0.7)local point=ball+direction*(42*lead)+flat(root.Position-ball)*0.05 if flat(point-root.Position).Magnitude<=20 and along>=0 then interceptPoint=point end else local myDist=flat(ball-root.Position).Magnitude local lead=math.clamp(myDist/math.max(speed,12),0,0.85)local point=KEY.predictLooseBall(character,root,humanoid,ball,ballVel,snap,now) or ball+Vector3.new(bv.X*lead,0,bv.Z*lead)local along=flat(point-holderRoot.Position):Dot(direction)if flat(point-root.Position).Magnitude<=22 and along>=0 then interceptPoint=point end end end end end if interceptPoint then target,mode=interceptPoint,"INTERCEPT PASS"
 if flat(interceptPoint-root.Position).Magnitude<=9 and humanoid.FloorMaterial~=Enum.Material.Air
  and now>=(KEY.nextPickupJump or 0) then
  local toward=flat(interceptPoint-root.Position)
  if toward.Magnitude>0.1 and KEY.startPickupAirJump(character,root,humanoid,toward.Unit,true) then
   UI.playButton.Text="Auto: BLOCK PASS"
   return
  end
 end
 if false and flat(interceptPoint-root.Position).Magnitude<=9 and humanoid.FloorMaterial~=Enum.Material.Air
  and now>=(KEY.nextLooseContest or 0) and os.clock()-SHOT.lastTackle>=1.2 then
  local toward=flat(interceptPoint-root.Position)
  if toward.Magnitude>0.1 then
   KEY.nextLooseContest=now+1.2
   setMove(character,toward.Unit)
   task.spawn(function()
    RunService.Heartbeat:Wait()
    if not alive or not playing or player.Character~=character or KEY.inKeeperMode() then return end
    local ownerNow,_,knownNow=ballInfo()
    if not knownNow or ownerNow==player.UserId or (holder and opponentDodging(holder)) then return end
    local currentHolder=KEY.resolveBallActor(ownerNow)
    if currentHolder and sameTeam(currentHolder) then return end
    if teamTap("looseContest",0x45,BINDS.tackle,0.12) then SHOT.lastTackle=os.clock() end
   end)
  end
 end
elseif enemyHas and opponentDodging(holder)then mode="WAIT: OPPONENT DODGE"if KEY.shotHeld and not SHOT.chargingShot then releaseMouse()end elseif enemyHas and (flat(ball-root.Position).Magnitude<=8 or (holderItem and holderItem.dist<=8)) and os.clock()>=nextDefensiveChoice then local toward=flat(ball-root.Position)local facing=flat(root.CFrame.LookVector)local holderRoot=holderItem and holderItem.root or(KEY.actorCharacter(holder) and KEY.actorCharacter(holder):FindFirstChild("HumanoidRootPart"))local relative=holderRoot and flat(holderRoot.AssemblyLinearVelocity-root.AssemblyLinearVelocity)or Vector3.zero local predicted=toward+relative*0.25 local holderHumanoid=KEY.actorCharacter(holder) and KEY.actorCharacter(holder):FindFirstChildOfClass("Humanoid")local state=holderHumanoid and holderHumanoid:GetState()local down=state==Enum.HumanoidStateType.Ragdoll or state==Enum.HumanoidStateType.FallingDown if down then recovering[holder]=os.clock()end local justRecovered=recovering[holder]and not down and os.clock()-recovering[holder]<0.6 local closeAndFacing=holderRoot~=nil and toward.Magnitude<=TUNE.TackleRange and predicted.Magnitude<=TUNE.TackleRange+0.5 and toward.Magnitude>0.01 and predicted.Magnitude>0.01 and facing.Magnitude>0.01 and facing.Unit:Dot(predicted.Unit)>0.75 local slideAge=os.clock()-SHOT.lastTackle local slideCooling=slideAge<1.2 nextDefensiveChoice=os.clock()+0.12 if KEY.shotHeld then mode="DEFEND: CHARGING"elseif closeAndFacing and not down and((slideCooling and slideAge>=0.22)or justRecovered)then if tryDefensiveKick()then mode="DEFEND: KICK"end elseif not slideCooling then
 if KEY.queueDefensiveTackle(character,root,holder,holderRoot) then
  UI.playButton.Text="Auto: DEFEND: ALIGN"
  enterState("DEFEND","ALIGN")
  return
 else
  mode="DEFEND: NO TACKLE"
 end
end end end
-- A commanded mark applies off the ball; carrying and goalkeeper play retain priority.
if not carrying and KEY.coreTargetUserId then
 local marked=Players:GetPlayerByUserId(KEY.coreTargetUserId)
 local markedRoot=marked and marked.Character and marked.Character:FindFirstChild("HumanoidRootPart")
 if marked and markedRoot and isOpponent(marked) then target=markedRoot.Position;mode="MARK "..marked.Name
 else KEY.coreTargetUserId=nil end
end
UI.playButton.Text="Auto: "..mode
local dodgeUnavailable,dodgeKnown=false,false
if moduleUsable(controls,"IsAvailable") then
 local ok,available=pcall(controls.IsAvailable,"Dribble")
 if ok and type(available)=="boolean" then dodgeKnown=true;dodgeUnavailable=not available end
end
if moduleUsable(controls,"GetCooldownRemaining") then
 local ok,remaining=pcall(controls.GetCooldownRemaining,"Dribble")
 if ok and type(remaining)=="number" then
  dodgeKnown=true
  if remaining>0.05 then dodgeUnavailable=true end
 end
end
if not UI.autoDribble or os.clock()-lastDodge<0.65 or not dodgeKnown then dodgeUnavailable=true end
if carrying and not SHOT.chargingShot and not KEY.shotHeld then
 local openRun=(not dodgeUnavailable or KEY.safeOpenRunIfNoDodge(root,goal,snap))
  and KEY.openRunAfterDodge(character,root,goal,snap,now) or nil
 if openRun then
  local escape=KEY.cornerRecovery(character,root,humanoid,goal,snap,now)
  setMove(character,escape or openRun)
  UI.playButton.Text=escape and "Auto: ESCAPE" or "Auto: OPEN RUN"
  return
 end
end
if carrying and not SHOT.chargingShot and not KEY.shotHeld then
 local tacticalMove=KEY.carryTactics(character,root,goal,snap,now,dodgeUnavailable)
 if tacticalMove and not dodgeUnavailable then tacticalMove=KEY.preferForwardCarry(character,root,goal,snap,tacticalMove) end
 if tacticalMove and setMove(character,tacticalMove) then
  UI.playButton.Text=dodgeUnavailable and "Auto: SAFE CARRY" or "Auto: EVADE"
  enterState("CARRY",dodgeUnavailable and "SAFE CARRY" or "EVADE")
  updateDebugOverlay()
  return
 end
end
if dodgeUnavailable and IS_Slide.ready then local serverNow=workspace:GetServerTimeNow()for other,attack in pairs(attacks)do local model=other:IsA("Player") and other.Character or (other:IsA("Model") and other or nil) local enemy=model and model:FindFirstChild("HumanoidRootPart") local opponent=other:IsA("Player") and isOpponent(other) or (IS_Slide.isNPCOpponent and IS_Slide.isNPCOpponent(model)) if attack.kind=="slide"and enemy and opponent then IS_Slides[model]=attack local ok,threat=pcall(IS_SlideThreat,root,{root=enemy,character=model},serverNow,IS_Tune.FireLead)if ok and threat then local direction=attack.direction or flat(enemy.AssemblyLinearVelocity)if direction.Magnitude<0.1 then direction=flat(enemy.CFrame.LookVector)end if direction.Magnitude>0.1 then direction=direction.Unit local side=Vector3.new(-direction.Z,0,direction.X)local offset=flat(root.Position-enemy.Position)if side:Dot(offset)<0 then side=-side end local sideMove=side+forward*0.2 if sideMove.Magnitude>0.01 then setMove(character,sideMove.Unit)UI.playButton.Text="Auto: SLIDE ESCAPE"enterState("CARRY","SLIDE ESCAPE")updateDebugOverlay()return end end end end end end
if dodgeUnavailable and carrying and not SHOT.chargingShot and not centerTarget then
 local passiveEnemy,passiveDist,passiveAlong=nil,math.huge,0
 for _,item in ipairs(snap.opponents)do
  local off=flat(item.pos-root.Position)
  local d=off.Magnitude
  local along=off:Dot(forward)
  if d<passiveDist and d<15 and not (along<-3 and d>9) then passiveEnemy,passiveDist,passiveAlong=item,d,along end
 end
 if passiveEnemy then
  local away=flat(root.Position-passiveEnemy.pos)
  local side=Vector3.new(-forward.Z,0,forward.X)
  if side:Dot(away)<0 then side=-side end
  local retreat=away.Magnitude>0.1 and away.Unit+side*0.35 or -forward+side*0.35
  if retreat.Magnitude>0.1 then
   local safeMove=retreat.Unit
   setMove(character,safeMove)
   UI.playButton.Text="Auto: PASSIVE (NO DODGE)"
   enterState("CARRY","PASSIVE NO DODGE")
   updateDebugOverlay()
   return
  end
 end
end
if carrying and not SHOT.chargingShot and not centerTarget then for _,item in ipairs(snap.opponents)do local other=item.player local offset=flat(item.pos-root.Position)local distance=offset.Magnitude local along=offset:Dot(forward)if distance<14 and along>1 then passSeen[other]=true elseif passSeen[other]and distance<12 and along<-0.5 and os.clock()>=jukeUntil then local side=Vector3.new(-forward.Z,0,forward.X)local leftPoint=root.Position+(forward+side)*5 local rightPoint=root.Position+(forward-side)*5 local leftSpace,rightSpace=math.huge,math.huge for _,p in ipairs(snap.opponents)do leftSpace=math.min(leftSpace,flat(p.pos-leftPoint).Magnitude)rightSpace=math.min(rightSpace,flat(p.pos-rightPoint).Magnitude)end local chosen=leftSpace>=rightSpace and side or-side local cut=forward*0.7+chosen if cut.Magnitude>0.01 then jukeDirection,jukeUntil=cut.Unit,os.clock()+0.45 end passSeen[other]=nil elseif distance>=18 then passSeen[other]=nil end end else table.clear(passSeen)end if carrying and not SHOT.chargingShot then local nowC,serverNow=os.clock(),workspace:GetServerTimeNow()if nowC>=jukeUntil then jukeDirection=nil local motion=flat(root.AssemblyLinearVelocity)local forwardDir=motion.Magnitude>2 and motion.Unit or forward for other,attack in pairs(attacks)do local attackCharacter=KEY.actorCharacter(other) local enemyRoot=attackCharacter and attackCharacter:FindFirstChild("HumanoidRootPart")if enemyRoot and isOpponent(other)and attack.kind=="kick"and attack.releasedAt and serverNow-attack.releasedAt<0.35 then local offset=flat(enemyRoot.Position-root.Position)if offset.Magnitude>0.1 and offset.Magnitude<12 and forwardDir:Dot(offset.Unit)<-0.15 then local side=Vector3.new(-forwardDir.Z,0,forwardDir.X)if side:Dot(offset)>0 then side=-side end local combined=(-offset.Unit)+side*0.65 if combined.Magnitude>0.01 then jukeDirection,jukeUntil=combined.Unit,nowC+0.3 end break end end end end if jukeDirection and nowC<jukeUntil then setMove(character,jukeDirection)UI.playButton.Text="Auto: JUKE"enterState("CARRY","JUKE")updateDebugOverlay()return end else jukeUntil,jukeDirection=0,nil end if not SHOT.chargingShot and cfg.autoEvade and (not carrying or not (IS_Slide.originalDodgeReady and IS_Slide.originalDodgeReady())) then local nowServer=workspace:GetServerTimeNow()for other,attack in pairs(attacks)do local attackCharacter=KEY.actorCharacter(other) local threat=attackCharacter and attackCharacter:FindFirstChild("HumanoidRootPart")if attack.kind=="slide"and threat and isOpponent(other)and nowServer-attack.seen<0.65 then local offset=flat(root.Position-threat.Position)local velocity=flat(threat.AssemblyLinearVelocity-root.AssemblyLinearVelocity)if offset.Magnitude<16 and velocity.Magnitude>2 then local t=math.clamp(offset:Dot(velocity)/velocity:Dot(velocity),0,0.45)if t>0 and(offset-velocity*t).Magnitude<6 then local side=Vector3.new(-velocity.Z,0,velocity.X).Unit if side:Dot(offset)<0 then side=-side end setMove(character,side)UI.playButton.Text="Auto: EVADE"updateDebugOverlay()return end end end end end if not SHOT.chargingShot and not carrying and KEY.inKeeperMode()then local ownPos=ownGoalPoint(character)if ownPos then local gkTarget,gkMode=keeperTarget(character,root,ball,owner,ballVel,ownPos,snap,goal)if gkTarget then target,mode=gkTarget,gkMode or"KEEPER"enterState("KEEPER",mode)end end end local delta=flat(target-root.Position) if carrying then local recover=KEY.angleUnstick(character,root,goal,snap,now,mode,target) if recover and setMove(character,recover) then UI.playButton.Text="Auto: RESET ANGLE";return end else KEY.angleRecoveryState=nil end local stopDistance=teammateHas and 4 or(carrying and 2 or(enemyHas and 1.5 or 3))if mode=="KEEPER"or(mode and tostring(mode):sub(1,6)=="KEEPER")then stopDistance=1.2 end if delta.Magnitude<=stopDistance then stopMoving()debugInfo.mode=mode updateDebugOverlay()return end local desired=delta.Unit
KEY.cornerDirection=KEY.cornerRecovery(character,root,humanoid,goal,snap,now)
if KEY.cornerDirection then setMove(character,KEY.cornerDirection);UI.playButton.Text="Auto: ESCAPE";return end
KEY.approachTarget=carrying and KEY.chooseApproachDefender(root,snap,desired) or nil local nearest=math.huge if carrying then for _,item in ipairs(snap.opponents)do local offset=flat(item.pos-root.Position)if offset.Magnitude>0.01 and desired:Dot(offset.Unit)>0.1 then nearest=math.min(nearest,offset.Magnitude)end end end local nowM=os.clock()local dodgeCooling=false if moduleUsable(controls,"GetCooldownRemaining")then local ok,remaining=pcall(controls.GetCooldownRemaining,"Dribble")dodgeCooling=ok and type(remaining)=="number"and remaining>0.05 elseif moduleUsable(controls,"IsOnCooldown")then local ok,cooling=pcall(controls.IsOnCooldown,"Dribble")dodgeCooling=ok and cooling==true end local passive=carrying and dodgeCooling and nearest<15 if carrying and not centerTarget and nearest<19 and not passive and nowM>=nextFeint then feintStart,nextFeint=nowM,nowM+2.2+math.random()*0.8 feintSide=math.random(0,1)==0 and-1 or 1 end local feint=0 if carrying and not centerTarget and not passive and nearest<20 and feintStart>0 then local age=nowM-feintStart if age<0.18 then feint=feintSide*0.8 elseif age<0.60 then feint=-feintSide*1.1 end end KEY.fieldLaneState=carrying and KEY.fieldLane(character,root,goal) or nil local bestDirection,bestScore=desired,-math.huge local wallParams,wallNearby if carrying then wallParams=RaycastParams.new()wallParams.FilterType=Enum.RaycastFilterType.Exclude local ignored={character}for _,item in ipairs(snap.players)do table.insert(ignored,item.character)end wallParams.FilterDescendantsInstances=ignored for _,turn in ipairs({0,0.8,-0.8,1.6,-1.6,2.4,-2.4,math.pi})do local direction=CFrame.Angles(0,turn,0):VectorToWorldSpace(desired)local hit=workspace:Raycast(root.Position,direction*12,wallParams)if hit and hit.Instance:IsA("BasePart")and hit.Instance.CanCollide and math.abs(hit.Normal.Y)<0.5 then wallNearby=true break end end end local weave=0 if carrying and not centerTarget and not passive and nearest<24 and delta.Magnitude>18 then weave=math.sin(nowM*3.2)>=0 and 0.22 or-0.22 end for _,angle in ipairs({0,0.22,-0.22,0.45,-0.45,0.65,-0.65,1.05,-1.05,1.45,-1.45,2.1,-2.1,math.pi})do local candidate=CFrame.Angles(0,angle,0):VectorToWorldSpace(desired)local sample=root.Position+candidate*8 local score=candidate:Dot(desired)*(passive and 1.5 or 5)
if carrying and KEY.fieldLaneState then
 local lane=KEY.fieldLaneState
 local nextOffset=flat(sample-lane.origin):Dot(lane.lateral)
 local widePenalty=math.min(6,math.max(0,math.abs(nextOffset)-16)*0.18)
 local inwardReward=math.abs(lane.offset)>16 and math.clamp((math.abs(lane.offset)-math.abs(nextOffset))*0.22,-2,2) or 0
 score+=inwardReward-widePenalty
end
if wallNearby then local wallHit=workspace:Raycast(root.Position,candidate*12,wallParams)if wallHit and wallHit.Instance:IsA("BasePart")and wallHit.Instance.CanCollide and math.abs(wallHit.Normal.Y)<0.5 then score-=70*(1-math.clamp(wallHit.Distance/12,0,1))end end if carrying then score+=feint*angle*4 if weave~=0 then score-=math.abs(angle-weave)*1.1 end end for _,item in ipairs(snap.opponents)do if not(enemyHas and item.player==holder)then local projected=item.pos+item.flatVel*0.3 local gap=flat(sample-projected).Magnitude local currentGap=flat(root.Position-item.pos).Magnitude if carrying and item.keeper then local safeDistance=KEY.keeperSafetyRange(root,item.root,goal,TUNE.KeeperCloseRange) if gap<safeDistance then score-=(safeDistance-gap)*7 end if currentGap<safeDistance then score+=(gap-currentGap)*2 end end if gap<14 then if carrying and item.player==KEY.approachTarget and not passive then if gap<8 then score-=(8-gap)*0.9 end else local weight=passive and 2.5 or 1.6 if currentGap<7 then weight+=0.8 end score-=(14-gap)*weight end end
if carrying then
 local futureSelf=root.Position+candidate*12
 local futureEnemy=item.pos+item.flatVel*0.65
 local futureGap=flat(futureSelf-futureEnemy).Magnitude
 local willing=not passive and item.player==KEY.approachTarget
 local safety=passive and 17 or (willing and 9 or 15)
 if futureGap<safety then score-=(safety-futureGap)*(passive and 2.0 or (willing and 0.8 or 1.4)) end
 if currentGap<15 and futureGap<currentGap then score-=(currentGap-futureGap)*(willing and 0.35 or 1.5) end
end
end end if score>bestScore then bestScore,bestDirection=score,candidate end end if carrying and mode~="MAKE SPACE" and not dodgeUnavailable then bestDirection=KEY.preferForwardCarry(character,root,goal,snap,bestDirection) end if moveChar and moveChar~=character then stopMoving()end setMove(character,bestDirection)debugInfo.mode=mode updateDebugOverlay()end
-- Avoid spending a dribble on the player whose ball we are trying to tackle.
KEY.pauseDodgeForEnemyCarrier=function()
 if not playing then return false end
 local ok,owner,ball,known=pcall(ballInfo)
 if not ok or not known or type(owner)~="number" or owner==0 or owner==player.UserId then return false end
 local resolved,actor=pcall(KEY.resolveBallActor,owner)
 if not resolved or not actor then return false end
 local checked,opponent=pcall(isOpponent,actor)
 return checked and opponent==true
end
local ballisticInstance local function startAutoplay()if ballisticInstance then ballisticInstance.on=true end controllers=getModule("Modules.Characters.CharacterControllers","SetMoveCommand")teams=getModule(MODULE_PATHS.teams.path,"GetActorTeamName")controls=getModule(MODULE_PATHS.controls.path,"CreateInput")if not moduleUsable(controllers,"SetMoveCommand")or not teams then UI.playButton.Text="Auto Play: unavailable"return end playing=true KEY.speedCycleStart=os.clock() if KEY.externalGK then task.spawn(function() if alive and playing and KEY.externalGK then KEY.externalGK.setEnabled(true) end end) end enabled=setStamina(true)if not getDodgeModules()then UI.playButton.Text="Auto: dodge unavailable"else UI.playButton.Text="Auto Play: ON"end end local function reapplyMove()if alive then pcall(KEY.dribbleSpeedStep) end if not alive or not playing or cfg.dryRun or not moveChar or not moveChar.Parent or not KEY.ownedMove then return end if UIS:GetFocusedTextBox()or UIS:IsKeyDown(Enum.KeyCode.W)or UIS:IsKeyDown(Enum.KeyCode.A)or UIS:IsKeyDown(Enum.KeyCode.S)or UIS:IsKeyDown(Enum.KeyCode.D)then return end KEY.autoSprint(true) if moduleUsable(controllers,"SetMoveCommand")then pcall(controllers.SetMoveCommand,moveChar,KEY.ownedMove)end end refreshCoreModules(false)renderMoveConnection=RunService.RenderStepped:Connect(reapplyMove)if RunService.PreSimulation then simulationMoveConnection=RunService.PreSimulation:Connect(reapplyMove)end attackConnection=RunService.Heartbeat:Connect(function()if alive then KEY.updateMatchShotCount();pcall(KEY.updateFaceoffClock,os.clock()) end if alive and playing and not enabled and os.clock()>=(KEY.nextStaminaRetry or 0) then KEY.nextStaminaRetry=os.clock()+2 enabled=setStamina(true) end if alive and playing then if not moduleUsable(renderer,"GetOwnedUserId")then renderer=getModule("Client.Gameplay.Ball.Renderer","GetOwnedUserId")end if renderer and type(renderer.GetOwnedUserId)=="function"then local ok,owner=pcall(renderer.GetOwnedUserId)
 if ok and type(renderer.GetMatchBallId)=="function" and type(renderer.GetMainMatchOwnerUserId)=="function" then
  local got,id=pcall(renderer.GetMatchBallId)
  if got and id~=nil and id~=0 then
   local valid,mainOwner=pcall(renderer.GetMainMatchOwnerUserId)
   if valid and (mainOwner==nil or type(mainOwner)=="number") then owner=mainOwner end
  end
 end
 if ok then if KEY.faceoffTrial then KEY.finishFaceoffTrial(owner,os.clock()) end if previousBallOwner and previousBallOwner~=0 and owner~=previousBallOwner then KEY.lastBallOwner=previousBallOwner;KEY.lastBallOwnerAt=os.clock() end if owner==player.UserId and previousBallOwner~=player.UserId then pickupGuardUntil=0 possessionSince=os.clock()lastPickupServerTime=workspace:GetServerTimeNow() if os.clock()>=(KEY.ballSlideUntil or 0) then KEY.looseMoveUntil=0 KEY.looseMoveDirection=nil end SHOT.pickupRunUntil=0 SHOT.pickupRunDirection=nil KEY.cancelShotRetreat() lastMove=0 end previousBallOwner=owner end end end if alive and playing then pcall(KEY.airBallFlickTick);pcall(KEY.offBallFlickTick) end if alive and playing then pcall(KEY.trackOpposingKeeper);pcall(KEY.watchShotKeeperDive) end if alive and(UI.autoDribble or playing) and not KEY.inKeeperMode() then if not moduleUsable(dodge,"HandleInputBegan")or not moduleUsable(controls,"CreateInput")or not moduleUsable(slide,"GetSlidingUntil")then refreshCoreModules(false)end if moduleUsable(dodge,"HandleInputBegan") and moduleUsable(controls,"CreateInput") and type(controls.IsAvailable)=="function" then
 if os.clock()>=(IS_Slide.nextEventRetry or 0) then
  IS_Slide.nextEventRetry=os.clock()+2
  local remotes=RS:FindFirstChild("Remotes")
  local folder=remotes and remotes:FindFirstChild("Ball")
  if #attackEvents==0 or folder~=attackSignalFolder then pcall(connectAttacks) end
 end
 if KEY.pauseDodgeForEnemyCarrier() then
  IS_Slide.lastDecision="defending ball carrier; dodge paused";IS_Slide.decisionAt=os.clock()
  IS_Slide.traceState("defending enemy carrier")
 else
  local ok,err=pcall(dodgeTick)
  if not ok then IS_Slide.lastDecision="dodge error: "..tostring(err):sub(1,50);IS_Slide.decisionAt=os.clock();IS_Slide.traceState(IS_Slide.lastDecision) end
 end
 else IS_Slide.traceState("dodge or control module unavailable")
 end
elseif alive then
 IS_Slide.traceState(UI.autoDribble and "keeper mode or inactive" or "auto dribble off")
end if alive and playing then local ok,err=pcall(KEY.watchMissedDive) if not ok then KEY.lobNote("error: "..tostring(err):sub(1,36)) end end if alive and playing then local ok,err=pcall(playTick)if not ok then stopMoving()UI.playButton.Text="Auto error: "..tostring(err):sub(1,65)debugInfo.note=tostring(err)end local slideOk,slideErr=pcall(KEY.groundBallSlideWatch) if not slideOk then debugInfo.note="Ground slide: "..tostring(slideErr) end end end)local function stop()if not alive then return end alive=false if KEY.chatControl then pcall(KEY.chatControl.stop);KEY.chatControl=nil end pcall(KEY.dribbleSpeedRestore) if env.FrostSubtle then pcall(env.FrostSubtle.teardown) end pcall(voidCleanup) if KEY.externalGK then pcall(KEY.externalGK.shutdown) KEY.externalGK=nil end KEY.cancelGoalPass() KEY.cancelTeamPass() KEY.cancelShotRetreat() KEY.cancelBallSlide() KEY.pickupAirUntil=0 KEY.pickupAirCharacter=nil KEY.pickupAirMove=nil teamRelease("pass") teamRelease("request") teamRelease("dive") teamRelease("faceoff") teamRelease("offBallFlick") enabled=false dodgeEnabled=false playing=false calibration.active=false SHOT.shotToken+=1 finishShotVisual()releaseMouse()KEY.releaseJump()releaseTackle()stopMoving()RunService:UnbindFromRenderStep(cameraBindName) if KEY.fieldCameraBind then RunService:UnbindFromRenderStep(KEY.fieldCameraBind) end if KEY.gkCameraBind then RunService:UnbindFromRenderStep(KEY.gkCameraBind) end if KEY.spawnConnection then KEY.spawnConnection:Disconnect();KEY.spawnConnection=nil end env.FrostShotTarget=nil if ballisticInstance and type(ballisticInstance.Destroy)=="function"then pcall(ballisticInstance.Destroy)ballisticInstance=nil end if cameraConnection then cameraConnection:Disconnect()end if renderMoveConnection then renderMoveConnection:Disconnect()end if simulationMoveConnection then simulationMoveConnection:Disconnect()end if attackConnection then attackConnection:Disconnect()end for _,connection in ipairs(attackEvents)do connection:Disconnect()end table.clear(attacks)table.clear(passCharges)if sprint then pcall(sprint.SetUnlimitedStamina,sourceName,false)end if keyConnection then keyConnection:Disconnect()end KEY.curveInputBegan:Disconnect()KEY.curveInputChanged:Disconnect()if UI.gui then UI.gui:Destroy();UI.gui=nil end if env.IllegalPanelStop==stop then env.IllegalPanelStop=nil end end env.IllegalPanelStop=stop
-- Local-only black environment with reversible scenery hiding.
pcall(function()
 local lighting=game:GetService("Lighting")
 local vault=Instance.new("Folder")
 vault.Name="FrostVoidSavedEnvironment"
 local saved={FogColor=lighting.FogColor,FogStart=lighting.FogStart,FogEnd=lighting.FogEnd}
 local voidSky=Instance.new("Sky")
 voidSky.Name="FrostVoidSky"
 voidSky.CelestialBodiesShown=false
 voidSky.StarCount=0
 for _,face in ipairs({"SkyboxBk","SkyboxDn","SkyboxFt","SkyboxLf","SkyboxRt","SkyboxUp"}) do voidSky[face]="rbxassetid://0" end
 local hidden={}
 local sceneryConnection=nil
 local backdrop=nil
 local closed=false
 voidCleanup=function()
  closed=true
  if sceneryConnection then sceneryConnection:Disconnect() end
  if backdrop then backdrop:Destroy() end
  for object,oldValue in pairs(hidden) do
   pcall(function()
    if object:IsA("BasePart") then object.LocalTransparencyModifier=oldValue
    elseif object:IsA("Decal") or object:IsA("Texture") then object.Transparency=oldValue end
   end)
  end
  voidSky:Destroy()
  for _,object in ipairs(vault:GetChildren()) do object.Parent=lighting end
  lighting.FogColor=saved.FogColor
  lighting.FogStart=saved.FogStart
  lighting.FogEnd=saved.FogEnd
  vault:Destroy()
 end
 for _,object in ipairs(lighting:GetChildren()) do
  if object:IsA("Sky") or object:IsA("Atmosphere") then object.Parent=vault end
 end
 voidSky.Parent=lighting
 lighting.FogColor=Color3.new(0,0,0)
 lighting.FogStart=350
 lighting.FogEnd=650
 task.spawn(function()
  local deadline=os.clock()+20
  local map,goalA,goalB
  repeat
   map=workspace:FindFirstChild("Map")
   goalA=goalPart("Team1")
   goalB=goalPart("Team2")
   if map and goalA and goalB then break end
   task.wait(0.25)
  until closed or os.clock()>deadline
  if closed or not map then return end
  local words={"scenery","landscape","backdrop","background","mountain","hill","tree","forest","cliff","rock","decoration","decorative","skybox"}
  -- Only hide snow whose full bounds are outside the protected pitch area.
  local firstGoal=goalA and goalCenterOf(goalA)
  local lastGoal=goalB and goalCenterOf(goalB)
  local fieldAxis=firstGoal and lastGoal and flat(lastGoal-firstGoal)
  local fieldCenter,fieldHalfLength,fieldHalfWidth,fieldSide
  if fieldAxis and fieldAxis.Magnitude>1 then
   fieldHalfLength=fieldAxis.Magnitude*0.5+20
   fieldAxis=fieldAxis.Unit
   fieldCenter=(firstGoal+lastGoal)*0.5
   fieldSide=Vector3.new(-fieldAxis.Z,0,fieldAxis.X)
   local goalWidth=0
   if goalA:IsA("BasePart") then goalWidth=goalA.Size.X
   elseif goalA:IsA("Model") then local _,size=goalA:GetBoundingBox();goalWidth=size.X end
   fieldHalfWidth=math.max(60,goalWidth*1.6)
  end
  local function snowOutsidePitch(object)
   local part=object:IsA("BasePart") and object or object:FindFirstAncestorWhichIsA("BasePart")
   if not part or not fieldCenter then return false end
   local cf,size=part.CFrame,part.Size
   local function extent(axis)
    return (math.abs(cf.RightVector:Dot(axis))*size.X+math.abs(cf.UpVector:Dot(axis))*size.Y+math.abs(cf.LookVector:Dot(axis))*size.Z)*0.5
   end
   local offset=flat(part.Position-fieldCenter)
   return math.abs(offset:Dot(fieldSide))-extent(fieldSide)>fieldHalfWidth
       or math.abs(offset:Dot(fieldAxis))-extent(fieldAxis)>fieldHalfLength
  end
  local function scenery(object)
   local isVisual=object:IsA("BasePart") or object:IsA("Decal") or object:IsA("Texture")
   if not isVisual then return end
   local current=object
   local found,snow=false,false
   while current and current~=map do
    local name=string.lower(current.Name)
    if name:find("goal",1,true) or name:find("field",1,true) or name:find("pitch",1,true) or name:find("ball",1,true) then return end
    if name:find("snow",1,true) then snow=true end
    for _,word in ipairs(words) do if name:find(word,1,true) then found=true end end
    current=current.Parent
   end
   if snow and snowOutsidePitch(object) then found=true end
   if not found or hidden[object]~=nil then return end
   if object:IsA("BasePart") then hidden[object]=object.LocalTransparencyModifier;object.LocalTransparencyModifier=1
   else hidden[object]=object.Transparency;object.Transparency=1 end
  end
  for _,object in ipairs(map:GetDescendants()) do if closed then return end;pcall(scenery,object) end
  sceneryConnection=map.DescendantAdded:Connect(function(object) if not closed then pcall(scenery,object) end end)
  if not goalA or not goalB then return end
  local first,last=goalCenterOf(goalA),goalCenterOf(goalB)
  if not first or not last then return end
  local direction=flat(last-first)
  if direction.Magnitude<1 then return end
  local width=0
  if goalA:IsA("BasePart") then width=goalA.Size.X
  elseif goalA:IsA("Model") then local _,size=goalA:GetBoundingBox();width=size.X end
  local halfWidth=math.max(100,width*2.7)
  local halfLength=direction.Magnitude/2+60
  local center=(first+last)/2
  local frame=CFrame.lookAt(center,center+direction.Unit)
  backdrop=Instance.new("Folder")
  backdrop.Name="FrostVoidBackdrop"
  backdrop.Parent=workspace
  local function wall(size,offset)
   local part=Instance.new("Part")
   part.Name="Void"
   part.Anchored=true
   part.CanCollide=false
   part.CanTouch=false
   part.CanQuery=false
   part.CastShadow=false
   part.Material=Enum.Material.Neon
   part.Color=Color3.new(0,0,0)
   part.Size=size
   part.CFrame=frame*CFrame.new(offset)
   part.Parent=backdrop
  end
  wall(Vector3.new(1,800,halfLength*2),Vector3.new(-halfWidth,0,0))
  wall(Vector3.new(1,800,halfLength*2),Vector3.new(halfWidth,0,0))
  wall(Vector3.new(halfWidth*2,800,1),Vector3.new(0,0,-halfLength))
  wall(Vector3.new(halfWidth*2,800,1),Vector3.new(0,0,halfLength))
  wall(Vector3.new(halfWidth*2,1,halfLength*2),Vector3.new(0,400,0))
 end)
end)
UI.toggleAutoplay=function()
 if not alive then return end
 if playing then
  playing=false
  KEY.keeperCharacter=nil
  KEY.keeperTeam=nil
  if KEY.externalGK then task.spawn(function() if KEY.externalGK then KEY.externalGK.setEnabled(false) end end) end
  KEY.cancelGoalPass() KEY.cancelTeamPass() KEY.cancelShotRetreat() KEY.cancelBallSlide() teamRelease("pass") teamRelease("request") teamRelease("dive") teamRelease("faceoff") teamRelease("offBallFlick")
  SHOT.pickupRunUntil,SHOT.pickupRunDirection=0,nil
  KEY.pickupAirUntil=0 KEY.pickupAirCharacter=nil KEY.pickupAirMove=nil
  if ballisticInstance then ballisticInstance.on=false end
  SHOT.shotToken+=1
  finishShotVisual() KEY.releaseJump() releaseTackle() stopMoving() setStamina(false)
  UI.playButton.Text="Auto Play: OFF [O]"
 else startAutoplay() end
end
-- SUBTLE HACKS v200 (K): +4% speed, no sprint wind-up, soft aim magnet, slide reach, hop slide tackles,
-- rainbow flick cooldown, dodge cooldown + i-frames, snappy cuts, first-touch magnet, kickoff head start,
-- pass accuracy, keeper assist
local Subtle={on=cfg.subtle~=false,speedPercent=5,lastStatus="",jogOrig=nil,runOrig=nil,jogWrap=nil,runWrap=nil,
 flick=nil,flickOrig=nil,ctrlOrig=nil,ctrlWrap=nil,availOrig=nil,availWrap=nil,
 slideMod=nil,slideOrig={},bag={},ctBase=nil,
 kfOrig=nil,kfWrap=nil,frozenSince=nil,
 lastHop=0,hopOk=0,hopTry=0,bjBusy=0,hopToken=nil,hopOn=true}
env.FrostSubtle=Subtle
env.FrostHacks=Subtle

function Subtle.mutate(tbl,label,pattern,fn)
 if type(tbl)~="table" then return 0 end
 local n=0
 local function walk(t,path,depth)
  if type(t)~="table" or depth>2 then return end
  for k,v in pairs(t) do
   if type(k)=="string" then
    if type(v)=="number" then
     if k:lower():match(pattern) then
      local ks=label.."/"..path..k
      local rec=Subtle.bag[ks]
      if not rec then rec={t=t,k=k,orig=v}; Subtle.bag[ks]=rec end
      local goal
      if Subtle.on then goal=fn(rec.orig) else goal=rec.orig end
      if type(goal)=="number" and goal==goal and goal~=t[k] then pcall(function() t[k]=goal end) end
      n+=1
     end
    elseif type(v)=="table" and v~=t then
     walk(v,path..k..".",depth+1)
    end
   end
  end
 end
 walk(tbl,"",0)
 return n
end

function Subtle.restoreBag()
 for _,rec in pairs(Subtle.bag) do
  pcall(function() if type(rec.t)=="table" and rec.t[rec.k]~=nil then rec.t[rec.k]=rec.orig end end)
 end
 table.clear(Subtle.bag)
end

function Subtle.passBias(root,predicted,opponents,mate)
 if not Subtle.on or typeof(predicted)~="Vector3" then return nil end
 local pt=predicted
 local moved=false
 if mate and typeof(mate.flatVel)=="Vector3" then
  local lead=mate.flatVel*0.07
  if lead.Magnitude>0.01 then pt=pt+lead moved=true end
 end
 local nearest=nil
 local nd=math.huge
 for _,e in ipairs(opponents or {}) do
  if type(e)=="table" and typeof(e.pos)=="Vector3" then
   local d=flat(e.pos-pt).Magnitude
   if d<nd then nd=d; nearest=e end
  end
 end
 if nearest and nd<7.5 then
  local away=flat(pt-nearest.pos)
  if away.Magnitude<0.1 then away=flat(pt-root.Position) end
  if away.Magnitude>0.1 then
   local push=math.min(1.8,7.5-nd)
   pt=pt+away.Unit*push
   moved=true
  end
 end
 if moved then return pt end
 return nil
end

function Subtle.magnet(goalFrame,goalSize,pt)
 if not Subtle.on or typeof(pt)~="Vector3" or typeof(goalFrame)~="CFrame" or typeof(goalSize)~="Vector3" then return pt end
 local ok,l=pcall(function() return goalFrame:PointToObjectSpace(pt) end)
 if not ok or typeof(l)~="Vector3" or goalSize.X<=0 or goalSize.Y<=0 then return pt end
 local sx=l.X>=0 and 1 or -1
 local tx=sx*math.clamp(math.abs(l.X)+goalSize.X*0.06,0,goalSize.X*0.44)
 local ty=math.clamp(l.Y-goalSize.Y*0.03,-goalSize.Y*0.42,-goalSize.Y*0.16)
 if math.abs(tx-l.X)<1e-4 and math.abs(ty-l.Y)<1e-4 then return pt end
 local ok2,out=pcall(function() return (goalFrame*CFrame.new(tx,ty,l.Z)).Position end)
 if ok2 and typeof(out)=="Vector3" then return out end
 return pt
end

function Subtle.carryJump(hum,root)
 if cfg.dryRun or not hum or not root or hum.Health<=0 or KEY.ownDodgeActive(player.Character) then return end
 local now=os.clock()
 if now<Subtle.bjBusy then return end
 if hum.FloorMaterial==Enum.Material.Air then return end
 if SHOT.chargingShot or KEY.shotHeld then return end
 Subtle.bjBusy=now+0.7
 local startY=root.Position.Y
 local token={}
 Subtle.hopToken=token
 local function air() return hum.FloorMaterial==Enum.Material.Air or (root.Parent~=nil and root.Position.Y>startY+0.5) end
 task.spawn(function()
  pcall(function() hum.Jump=true end)
  task.wait(0.05)
  if Subtle.hopToken~=token or KEY.ownDodgeActive(player.Character) then return end
  if air() then Subtle.hopOk+=1 return end
  pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Jumping,true) end)
  pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
  pcall(function() hum.Jump=true end)
  task.wait(0.06)
  if Subtle.hopToken~=token or KEY.ownDodgeActive(player.Character) then return end
  if air() then Subtle.hopOk+=1 return end
  local power=50
  local p=hum.JumpPower
  if hum.UseJumpPower and type(p)=="number" and p>=20 then power=math.max(p,40) end
  for _=1,10 do
   if Subtle.hopToken~=token or KEY.ownDodgeActive(player.Character) or air() or root.Parent==nil then break end
   pcall(function()
    local v=root.AssemblyLinearVelocity
    root.AssemblyLinearVelocity=Vector3.new(v.X,math.max(v.Y,power),v.Z)
   end)
   pcall(function() hum:ChangeState(Enum.HumanoidStateType.Freefall) end)
   task.wait(0.02)
  end
  if air() then Subtle.hopOk+=1 end
 end)
end

function Subtle.hopTick()
 if UIS:GetFocusedTextBox() then return end
 if not Subtle.on or not Subtle.hopOn or not playing then return end
 local char=player.Character
 if not char then return end
 local root=char:FindFirstChild("HumanoidRootPart")
 local hum=char:FindFirstChildOfClass("Humanoid")
 if not root or not hum or hum.Health<=0 then return end
 if hum.FloorMaterial==Enum.Material.Air then return end
 if SHOT.chargingShot or KEY.shotHeld then return end
 local now=os.clock()
 if now<Subtle.lastHop+0.9 then return end
 local owner,_,known=ballInfo()
 local carrying=(known and owner==player.UserId) or currentState=="CARRY"
 if not carrying then return end
 local tackle=slide
 if not moduleUsable(tackle,"GetSlidingUntil") then tackle=getModule("Modules.Actions.SlideTackle","GetSlidingUntil") slide=tackle end
 local danger=false
 local nowS=workspace:GetServerTimeNow()
 if moduleUsable(tackle,"GetSlidingUntil") then
  for _,other in ipairs(Players:GetPlayers()) do
   if other~=player and isOpponent(other) then
    local oc=other.Character
    local orr=oc and oc:FindFirstChild("HumanoidRootPart")
    if orr then
     local d=flat(orr.Position-root.Position).Magnitude
     if d<=10 then
      local ok,untilTime=pcall(tackle.GetSlidingUntil,oc)
      if ok and type(untilTime)=="number" and untilTime>nowS then
       local away=flat(root.Position-orr.Position)
       local moving=flat(root.AssemblyLinearVelocity)
       local toward=away.Magnitude>0.1 and moving.Magnitude>2 and moving.Unit:Dot(away.Unit)<-0.35
       if not toward then danger=true;break end
       if IS_Slide.ready then
        local checked,threat=pcall(IS_SlideThreat,root,{root=orr,character=oc},nowS,IS_Tune.FireLead)
        if checked and threat and threat.age>=threat.fireAt then danger=true;break end
       end
      end
     end
    end
   end
  end
 end
 if not danger then
  for _,other in ipairs(Players:GetPlayers()) do
   if other~=player and isOpponent(other) then
    local oc=other.Character
    local orr=oc and oc:FindFirstChild("HumanoidRootPart")
    if orr then
     local off=flat(orr.Position-root.Position)
     if off.Magnitude<=4.6 and off.Magnitude>0.1 then
      local v=flat(orr.AssemblyLinearVelocity)
      if v.Magnitude>18 and v:Dot(off.Unit)>10 then danger=true break end
     end
    end
   end
  end
 end
 if danger then
  Subtle.lastHop=now
  Subtle.hopTry+=1
  Subtle.carryJump(hum,root)
 end
end

KEY.keeperBoostEligible=function(character)
 if not character or KEY.keeperCharacter~=character then return false end
 local root=character:FindFirstChild("HumanoidRootPart")
 local goal=ownGoalPoint(character)
 return root~=nil and goal~=nil and flat(root.Position-goal).Magnitude<=40
end

function Subtle.apply()
 local bits={}
 local am=getModule("Modules.Actions.ActionMovement")
 if type(am)=="table" then
  local function scaleWrap(orig,gain)
   return function(base,carrying,...)
    if Subtle.on and carrying==true and not KEY.normalSpeedWindow() then carrying=false end
    local v=orig(base,carrying,...)
    if Subtle.on and type(v)=="number" then
      local bonus=Subtle.speedPercent
      return v*(1+bonus/100)
     end
    return v
   end
  end
  if type(am.GetJogWalkSpeed)=="function" and am.GetJogWalkSpeed~=Subtle.jogWrap then
   Subtle.jogOrig=am.GetJogWalkSpeed
   Subtle.jogWrap=scaleWrap(Subtle.jogOrig,1.04)
   am.GetJogWalkSpeed=Subtle.jogWrap
  end
  if type(am.GetRunWalkSpeed)=="function" and am.GetRunWalkSpeed~=Subtle.runWrap then
   Subtle.runOrig=am.GetRunWalkSpeed
   Subtle.runWrap=scaleWrap(Subtle.runOrig,1.04)
   am.GetRunWalkSpeed=Subtle.runWrap
  end
 end
 bits[#bits+1]=type(Subtle.jogWrap)=="function" and "spd" or "-"

 local fm=getModule("Modules.Actions.RainbowFlick")
 local fc=type(fm)=="table" and type(fm.Constants)=="table" and fm.Constants
 if type(fc)=="table" then
  if Subtle.flick~=fm then Subtle.flick=fm Subtle.flickOrig=tonumber(fc.CooldownSeconds) end
  if type(Subtle.flickOrig)=="number" then
   local target=Subtle.on and math.min(Subtle.flickOrig,0.6) or Subtle.flickOrig
   if fc.CooldownSeconds~=target then pcall(function() fc.CooldownSeconds=target end) end
  end
 end
 local ctrl=controls
 if not moduleUsable(ctrl,"GetCooldownRemaining") then ctrl=getModule("Modules.Gameplay.Controls","GetCooldownRemaining") end
 if type(ctrl)=="table" and type(ctrl.GetCooldownRemaining)=="function" and ctrl.GetCooldownRemaining~=Subtle.ctrlWrap then
  local orig=ctrl.GetCooldownRemaining
  Subtle.ctrlOrig=orig
  Subtle.ctrlWrap=function(name,...)
   local v=orig(name,...)
   if Subtle.on and type(v)=="number" then
    if name=="RainbowFlick" then
     if v>0.5 then return 0.5 end
    elseif name=="Dribble" then
     local rec=Subtle.bag["dodgeCool/Constants.CooldownSeconds"]
     local original=rec and rec.orig
     if type(original)=="number" and original>0 then
      local target=original*0.5
      local since=lastDodge>0 and math.max(0,os.clock()-lastDodge) or nil
      local timeLeft=since and math.max(0,target-since) or 0
      return math.max(0,timeLeft,v-target)
     end
     return v
    end
   end
   return v
  end
  ctrl.GetCooldownRemaining=Subtle.ctrlWrap
 end
 if type(ctrl)=="table" and type(ctrl.IsAvailable)=="function" and ctrl.IsAvailable~=Subtle.availWrap then
  local orig=ctrl.IsAvailable
  Subtle.availOrig=orig
  Subtle.availWrap=function(action,...)
   local ok,v=pcall(orig,action,...)
   if not ok then return v end
   if Subtle.on and action=="Dribble" and v==false then return true end
   return v
  end
  ctrl.IsAvailable=Subtle.availWrap
 end
 bits[#bits+1]=(type(Subtle.flick)=="table" and type(Subtle.flickOrig)=="number") and "flk" or "-"

 local sl=getModule("Modules.Actions.SlideTackle","GetSlidingUntil")
 if type(sl)=="table" and type(sl.Constants)=="table" then
  local c=sl.Constants
  Subtle.slideMod=sl
  if Subtle.slideOrig.reach==nil and type(c.TargetReachMaximumStuds)=="number" then Subtle.slideOrig.reach=c.TargetReachMaximumStuds end
  if type(Subtle.slideOrig.reach)=="number" then
   local target=Subtle.on and math.max(Subtle.slideOrig.reach,5.5) or Subtle.slideOrig.reach
   if c.TargetReachMaximumStuds~=target then pcall(function() c.TargetReachMaximumStuds=target end) end
   if type(IS_Slide)=="table" and type(IS_Slide.reachMax)=="number" then
    if Subtle.slideOrig.isMax==nil then Subtle.slideOrig.isMax=IS_Slide.reachMax end
    local want=Subtle.on and math.max(Subtle.slideOrig.isMax,target) or Subtle.slideOrig.isMax
    if IS_Slide.reachMax~=want then IS_Slide.reachMax=want end
   end
  end
 end
 bits[#bits+1]=(type(Subtle.slideMod)=="table") and "sld" or "-"

 local bp=getModule("Modules.Ball.Physics")
 local tc=0
 if type(bp)=="table" then
  tc+=Subtle.mutate(bp,"ball","contact|padding|pickup|control|magnet|stick|capture|grab|touch|possess|dribble",function(o) if o>0 then return o*1.15 end return o end)
 end
 if Subtle.ctBase==nil and type(IS_Tune)=="table" and type(IS_Tune.ContactPadding)=="number" then Subtle.ctBase=IS_Tune.ContactPadding end
 if type(IS_Tune)=="table" and type(IS_Tune.ContactPadding)=="number" and type(Subtle.ctBase)=="number" then
  local want=Subtle.on and math.max(Subtle.ctBase,1.5) or Subtle.ctBase
  if IS_Tune.ContactPadding~=want then IS_Tune.ContactPadding=want end
 end
 bits[#bits+1]=(tc>0) and "tch" or "-"

 local dm=getModule("Modules.Actions.Dodge")
 local dc=0
 if type(dm)=="table" then
  -- Lua patterns have no | alternation; target the two known dodge delays.
  dc+=Subtle.mutate(dm,"dodgeCool","^cooldownseconds$",function(o) if o>0.05 then return math.max(0.05,o*0.5) end return o end)
  dc+=Subtle.mutate(dm,"dodgeCool","^repeatdelayseconds$",function(o) if o>0.05 then return math.max(0.05,o*0.5) end return o end)
  dc+=Subtle.mutate(dm,"dodgeIfr","invul|iframe|i_frame|graze|grace|immun|protect|window",function(o) if o>0 and o<=3 then return o*1.35 end return o end)
 end
 bits[#bits+1]=(dc>0) and "dge" or "-"

 local c1=getModule("Client.Player.CharacterMotionSmoothing")
 local c2=getModule("Modules.Characters.CharacterMotion")
 local cc=0
 for _,m in ipairs({c1,c2}) do
  if type(m)=="table" then
   cc+=Subtle.mutate(m,"cuts","smooth|blend|lerp|fade|damp|spring|respons|interp",function(o) if o>0.02 and o<=2.5 then return math.max(0.02,o*0.55) end return o end)
  end
 end
 bits[#bits+1]=(cc>0) and "cut" or "-"

 local sp=getModule("Client.Gameplay.Player.Sprint")
 local mv=getModule("Client.Gameplay.Player.Movement")
 local sw=0
 for _,m in ipairs({sp,mv}) do
  if type(m)=="table" then
   sw+=Subtle.mutate(m,"sprint","wind|ramp|accel|rise|startup|delay|buildup|spin|threshold",function(o) if o>0 and o<=3 then return math.max(0.01,o*0.15) end return o end)
  end
 end
 bits[#bits+1]=(sw>0) and "spr" or "-"

 local kf=getModule("Client.Gameplay.KickoffFreeze")
 local ko=0
 if type(kf)=="table" then
  ko+=Subtle.mutate(kf,"kickoff","delay|duration|time|freeze|count|wait|hold",function(o) if o>0 and o<=10 then return math.max(0.05,o*0.35) end return o end)
  if type(kf.IsFrozen)=="function" and kf.IsFrozen~=Subtle.kfWrap then
   local orig=kf.IsFrozen
   Subtle.kfOrig=orig
   Subtle.kfWrap=function(...)
    local ok,v=pcall(orig,...)
    if not ok then return v end
    if v~=true then Subtle.frozenSince=nil return v end
    if not Subtle.on then return v end
    local now=os.clock()
    if Subtle.frozenSince==nil then Subtle.frozenSince=now end
    if now-Subtle.frozenSince>0.45 then return false end
    return true
   end
   kf.IsFrozen=Subtle.kfWrap
  end
 end
 bits[#bits+1]=((ko>0) or type(Subtle.kfWrap)=="function") and "kck" or "-"

 local ga=getModule("Modules.Actions.GoalkeeperDiveAssist")
 local gd=getModule("Modules.Actions.GoalkeeperDive")
 local gk=0
 for _,m in ipairs({ga,gd}) do
  if type(m)=="table" then
   gk+=Subtle.mutate(m,"keeper","reach|height|hitbox|window|curve|duration|radius|padding|assist|grace|buffer|lead|max|range|size",function(o) if o>0 and o<=60 then return math.min(o*1.12,o+3) end return o end)
  end
 end
 bits[#bits+1]=(gk>0) and "gka" or "-"

 bits[#bits+1]="hop"
 bits[#bits+1]="aim"
 bits[#bits+1]="pas"
 Subtle.lastStatus=table.concat(bits,"+")
end

function Subtle.teardown()
 Subtle.on=false
 local m=getModule("Modules.Actions.ActionMovement")
 if type(m)=="table" then
  if Subtle.jogOrig and Subtle.jogWrap and m.GetJogWalkSpeed==Subtle.jogWrap then pcall(function() m.GetJogWalkSpeed=Subtle.jogOrig end) end
  if Subtle.runOrig and Subtle.runWrap and m.GetRunWalkSpeed==Subtle.runWrap then pcall(function() m.GetRunWalkSpeed=Subtle.runOrig end) end
 end
 if type(Subtle.flick)=="table" and type(Subtle.flickOrig)=="number" and type(Subtle.flick.Constants)=="table" then
  pcall(function() Subtle.flick.Constants.CooldownSeconds=Subtle.flickOrig end)
 end
 local ctrl=controls
 if not moduleUsable(ctrl,"GetCooldownRemaining") then ctrl=getModule("Modules.Gameplay.Controls","GetCooldownRemaining") end
 if type(ctrl)=="table" then
  if Subtle.ctrlOrig and Subtle.ctrlWrap and ctrl.GetCooldownRemaining==Subtle.ctrlWrap then pcall(function() ctrl.GetCooldownRemaining=Subtle.ctrlOrig end) end
  if Subtle.availOrig and Subtle.availWrap and ctrl.IsAvailable==Subtle.availWrap then pcall(function() ctrl.IsAvailable=Subtle.availOrig end) end
 end
 if type(Subtle.slideMod)=="table" and type(Subtle.slideMod.Constants)=="table" then
  local c=Subtle.slideMod.Constants
  if type(Subtle.slideOrig.reach)=="number" then pcall(function() c.TargetReachMaximumStuds=Subtle.slideOrig.reach end) end
 end
 if type(IS_Slide)=="table" and type(Subtle.slideOrig.isMax)=="number" then pcall(function() IS_Slide.reachMax=Subtle.slideOrig.isMax end) end
 if type(IS_Tune)=="table" and type(Subtle.ctBase)=="number" then pcall(function() IS_Tune.ContactPadding=Subtle.ctBase end) end
 local kf=Subtle.kfOrig and getModule("Client.Gameplay.KickoffFreeze")
 if type(kf)=="table" and Subtle.kfOrig and Subtle.kfWrap and kf.IsFrozen==Subtle.kfWrap then pcall(function() kf.IsFrozen=Subtle.kfOrig end) end
 Subtle.kfOrig=nil Subtle.kfWrap=nil Subtle.frozenSince=nil
 pcall(Subtle.restoreBag)
 Subtle.lastStatus=""
end

function Subtle.toggle()
 Subtle.on=not Subtle.on
 cfg.subtle=Subtle.on
 pcall(saveConfig)
 if Subtle.on then pcall(Subtle.apply) else pcall(Subtle.teardown) end
 pcall(function() if UI and UI.playButton then end end)
end
pcall(Subtle.apply)
task.spawn(function()
 while alive do
  if Subtle.on then pcall(Subtle.apply) end
  task.wait(0.5)
 end
end)
task.spawn(function()
 while alive do
  if Subtle.on then pcall(Subtle.hopTick) end
  task.wait(0.05)
 end
end)
-- Compact panel: the main screen shows only the two primary controls.
local uiOk,uiError=pcall(function()
 local playerGui=player:WaitForChild("PlayerGui",10)
 if not playerGui then return end
 local old=playerGui:FindFirstChild("IllegalAutoplayMenu")
 if old then old:Destroy() end
 local gui=Instance.new("ScreenGui")
 gui.Name="IllegalAutoplayMenu";gui.ResetOnSpawn=false
 gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;gui.DisplayOrder=100;gui.Parent=playerGui
 UI.gui=gui
 local ink=Color3.fromRGB(235,241,248)
 local muted=Color3.fromRGB(153,166,183)
 local panel=Color3.fromRGB(20,25,34)
 local surface=Color3.fromRGB(31,39,51)
 local active=Color3.fromRGB(40,105,91)
 local frame=Instance.new("Frame")
 frame.Name="Panel";frame.Size=UDim2.fromOffset(292,166)
 frame.Position=UDim2.new(0,16,0.5,-83);frame.BackgroundColor3=panel
 frame.BorderSizePixel=0;frame.Active=true;frame.Draggable=true;frame.Parent=gui
 local round=Instance.new("UICorner",frame);round.CornerRadius=UDim.new(0,10)
 local stroke=Instance.new("UIStroke",frame);stroke.Color=Color3.fromRGB(64,78,94);stroke.Thickness=1
 local function label(name,text,x,y,w,h,size,color,font)
  local item=Instance.new("TextLabel")
  item.Name=name;item.Text=text;item.Position=UDim2.fromOffset(x,y);item.Size=UDim2.fromOffset(w,h)
  item.BackgroundTransparency=1;item.TextXAlignment=Enum.TextXAlignment.Left
  item.TextColor3=color;item.TextSize=size;item.Font=font or Enum.Font.Gotham
  item.TextTruncate=Enum.TextTruncate.AtEnd;item.Parent=frame
  return item
 end
 local function button(name,text,x,y,w,h,color)
  local item=Instance.new("TextButton")
  item.Name=name;item.Text=text;item.Position=UDim2.fromOffset(x,y);item.Size=UDim2.fromOffset(w,h)
  item.BackgroundColor3=color or surface;item.BorderSizePixel=0;item.TextColor3=ink
  item.TextSize=12;item.Font=Enum.Font.GothamSemibold;item.AutoButtonColor=true;item.Parent=frame
  local corner=Instance.new("UICorner",item);corner.CornerRadius=UDim.new(0,6)
  return item
 end
 label("Title","MATCH BOT",14,9,190,23,16,ink,Enum.Font.GothamBold)
 label("Version","v"..VERSION,240,12,40,16,10,muted)
 local status=label("Status","Starting...",14,36,264,22,13,muted,Enum.Font.GothamSemibold)
 local lobLine=label("LobStatus","Lob: waiting",14,58,264,12,10,muted)
 UI.playButton=status
 local auto=button("Autoplay","AUTOPLAY",14,72,127,34)
 local more=button("More","MORE",151,72,127,34)
 local scan=button("DodgeScan","SCAN MISSED DODGE",14,112,264,32)
 local details=Instance.new("Frame")
 details.Name="Details";details.BackgroundTransparency=1
 details.Position=UDim2.fromOffset(0,160);details.Size=UDim2.fromOffset(292,322)
 details.Visible=false;details.Parent=frame
 local function detail(item) item.Parent=details;return item end
 local gk=detail(button("AutoGoalkeeper","AUTO GK: ON",14,4,127,32))
 local dodge=detail(button("AutoDribble","AUTO DRIBBLE: ON",151,4,127,32))
 local passing=detail(button("Passing","PASSING: ON",14,43,127,32))
 local roleButton=detail(button("RoleOverride","ROLE: AUTO",151,43,127,32))
 local roleLine=detail(label("Role","Role: checking",14,86,264,18,11,muted))
 local ballLine=detail(label("Ball","Ball: checking",14,106,264,18,11,muted))
 local infoLine=detail(label("Info","Dodge: checking",14,126,264,18,11,muted))
 local close=detail(button("Unexecute","UNEXECUTE [H]",14,159,264,32,Color3.fromRGB(92,49,58)))
 local hacks=detail(button("SubtleHacks","SUBTLE HACKS: ON [K]",14,197,264,32))
 local speedLabel=detail(label("SpeedLabel","Speed bonus (%)",14,241,137,23,11,ink,Enum.Font.GothamSemibold))
 local spinLabel=detail(label("SpinLabel","Spin (turns/sec)",14,280,137,23,11,ink,Enum.Font.GothamSemibold))
 local function numberBox(name,x,y,width,placeholder)
  local box=Instance.new("TextBox")
  box.Name=name;box.Position=UDim2.fromOffset(x,y);box.Size=UDim2.fromOffset(width,30)
  box.BackgroundColor3=surface;box.BorderSizePixel=0;box.TextColor3=ink
  box.PlaceholderColor3=muted;box.PlaceholderText=placeholder;box.Text=""
  box.TextSize=12;box.Font=Enum.Font.GothamSemibold;box.ClearTextOnFocus=false
  box.TextXAlignment=Enum.TextXAlignment.Center;box.Parent=details
  local corner=Instance.new("UICorner",box);corner.CornerRadius=UDim.new(0,6)
  return box
 end
 local speedBox=numberBox("SpeedPercent",151,237,127,"0–500")
 local spinBox=numberBox("SpinRate",151,276,58,"0–100")
 local spinToggle=detail(button("SpinToggle","OFF",215,276,63,30))
 local function numberInRange(text,maximum)
  local n=tonumber(text)
  if not n or n~=n or n<0 or n>maximum then return nil end
  return n
 end
 speedBox.FocusLost:Connect(function()
  local value=numberInRange(speedBox.Text,500)
  if value then Subtle.speedPercent=value end
  speedBox.Text=tostring(Subtle.speedPercent)
 end)
 spinBox.FocusLost:Connect(function()
  local chat=KEY.chatControl
  local value=numberInRange(spinBox.Text,100)
  if chat and chat.active and value then chat.spinRate=value end
  spinBox.Text=tostring(chat and chat.spinRate or 10)
 end)
 spinToggle.Activated:Connect(function()
  local chat=KEY.chatControl
  if not chat or not chat.active then return end
  chat.spinning=not chat.spinning
  if not chat.spinning and type(chat.restoreSpin)=="function" then chat.restoreSpin() end
 end)
 hacks.Activated:Connect(function() Subtle.toggle() end)
 more.Activated:Connect(function()
  details.Visible=not details.Visible
  more.Text=details.Visible and "LESS" or "MORE"
  frame.Size=UDim2.fromOffset(292,details.Visible and 487 or 166)
 end)
 -- Capture a frozen local timeline, with selectable text if clipboard access
 -- is unavailable. No report is transmitted automatically.
 local reportPanel=Instance.new("Frame")
 reportPanel.Name="DodgeReport";reportPanel.Size=UDim2.new(0.9,0,0.58,0)
 reportPanel.Position=UDim2.new(0.05,0,0.21,0);reportPanel.BackgroundColor3=panel
 reportPanel.BorderSizePixel=0;reportPanel.Visible=false;reportPanel.ZIndex=20;reportPanel.Parent=gui
 local reportTitle=Instance.new("TextLabel")
 reportTitle.BackgroundTransparency=1;reportTitle.Position=UDim2.fromOffset(12,8);reportTitle.Size=UDim2.new(1,-85,0,30)
 reportTitle.Text="DODGE SCAN - select text to copy";reportTitle.TextColor3=ink;reportTitle.TextSize=13
 reportTitle.TextXAlignment=Enum.TextXAlignment.Left;reportTitle.Font=Enum.Font.GothamSemibold;reportTitle.ZIndex=21;reportTitle.Parent=reportPanel
 local reportClose=Instance.new("TextButton")
 reportClose.Size=UDim2.fromOffset(65,28);reportClose.Position=UDim2.new(1,-74,0,8);reportClose.Text="CLOSE"
 reportClose.BackgroundColor3=surface;reportClose.TextColor3=ink;reportClose.BorderSizePixel=0;reportClose.ZIndex=21;reportClose.Parent=reportPanel
 local scroll=Instance.new("ScrollingFrame")
 scroll.Position=UDim2.fromOffset(8,44);scroll.Size=UDim2.new(1,-16,1,-52);scroll.BackgroundColor3=surface
 scroll.BorderSizePixel=0;scroll.ScrollBarThickness=6;scroll.CanvasSize=UDim2.fromOffset(0,0);scroll.AutomaticCanvasSize=Enum.AutomaticSize.Y
 scroll.ZIndex=21;scroll.Parent=reportPanel
 local reportBox=Instance.new("TextBox")
 reportBox.Name="ReportText";reportBox.Position=UDim2.fromOffset(6,6);reportBox.Size=UDim2.new(1,-18,0,0);reportBox.AutomaticSize=Enum.AutomaticSize.Y
 reportBox.BackgroundTransparency=1;reportBox.ClearTextOnFocus=false;reportBox.MultiLine=true;reportBox.TextWrapped=true
 reportBox.TextXAlignment=Enum.TextXAlignment.Left;reportBox.TextYAlignment=Enum.TextYAlignment.Top
 reportBox.Font=Enum.Font.Code;reportBox.TextSize=14;reportBox.TextColor3=ink;reportBox.ZIndex=22;reportBox.Parent=scroll
 reportClose.Activated:Connect(function() reportPanel.Visible=false end)
 scan.Activated:Connect(function()
  local ok,report=pcall(IS_Slide.createReport)
  if not ok then scan.Text="SCAN ERROR - SEE F9";warn("[DodgeScan] "..tostring(report));return end
  print("[DodgeScan] "..report)
  local copy=type(setclipboard)=="function" and setclipboard or (type(toclipboard)=="function" and toclipboard or nil)
  local copied=false
  if copy then local didCall,result=pcall(copy,report);copied=didCall and result~=false end
  if copied then scan.Text="COPIED - PASTE REPORT";reportPanel.Visible=false
  else reportBox.Text=report;reportPanel.Visible=true;scan.Text="REPORT OPEN" end
  task.delay(4,function()if alive and scan.Parent then scan.Text="SCAN MISSED DODGE" end end)
 end)
 auto.Activated:Connect(function() UI.toggleAutoplay() end)
 gk.Activated:Connect(function()
  UI.autoGK=not UI.autoGK
  KEY.inKeeperMode()
 end)
 dodge.Activated:Connect(function() UI.autoDribble=not UI.autoDribble end)
 passing.Activated:Connect(function()
  UI.ego=not UI.ego
  if UI.ego then KEY.cancelTeamPass() end
 end)
 roleButton.Activated:Connect(function()
  if UI.roleOverride=="AUTO" then UI.roleOverride="FIELD"
  elseif UI.roleOverride=="FIELD" then UI.roleOverride="GK"
  else UI.roleOverride="AUTO" end
  if UI.roleOverride=="GK" then
   UI.autoGK=true
   if not playing then startAutoplay() end
   lastMove=0
  end
  KEY.inKeeperMode()
 end)
 close.Activated:Connect(stop)
 task.spawn(function()
  while alive and gui.Parent do
   local ok,err=pcall(function()
    auto.Text=playing and "AUTOPLAY: ON [O]" or "AUTOPLAY: OFF [O]"
    auto.BackgroundColor3=playing and active or surface
    gk.Text=UI.autoGK and "AUTO GK: ON" or "AUTO GK: OFF"
    gk.BackgroundColor3=UI.autoGK and active or surface
    dodge.Text=UI.autoDribble and "AUTO DRIBBLE: ON" or "AUTO DRIBBLE: OFF"
    dodge.BackgroundColor3=UI.autoDribble and active or surface
    hacks.Text=Subtle.on and ("SUBTLE HACKS: ON [K] "..Subtle.lastStatus) or "SUBTLE HACKS: OFF [K]"
    hacks.BackgroundColor3=Subtle.on and active or surface
    speedLabel.Text=Subtle.on and "Speed bonus (%)" or "Speed: boosts off"
    if not speedBox:IsFocused() then speedBox.Text=tostring(Subtle.speedPercent) end
    local spinChat=KEY.chatControl
    if not spinBox:IsFocused() then spinBox.Text=tostring(spinChat and spinChat.spinRate or 10) end
    spinToggle.Text=spinChat and spinChat.spinning and "ON" or "OFF"
    spinToggle.BackgroundColor3=spinChat and spinChat.spinning and active or surface
    passing.Text=UI.ego and "PASSING: OFF" or "PASSING: ON"
    roleButton.Text="ROLE: "..UI.roleOverride
    local locked=UI.roleOverride=="GK" or (UI.roleOverride=="AUTO" and KEY.spawnGoalkeeper==true)
    roleLine.Text="Role: "..(locked and "Goalkeeper" or "Field").."  •  "..UI.roleOverride
    local owner,_,known=ballInfo()
    if not known then ballLine.Text="Ball: waiting for data"
    elseif owner==player.UserId then ballLine.Text="Ball: yours"
    elseif owner==nil or owner==0 then ballLine.Text="Ball: loose"
    else
     local carrier=KEY.resolveBallActor(owner)
     ballLine.Text=carrier and ("Ball: "..carrier.Name) or "Ball: held by another player"
    end
    local dodgeText="unknown"
    if controls and type(controls.GetCooldownRemaining)=="function" then
     local valid,remaining=pcall(controls.GetCooldownRemaining,"Dribble")
     if valid and type(remaining)=="number" then
      dodgeText=remaining>0.05 and string.format("%.1fs",remaining) or "ready"
     end
    end
    local decision=IS_Slide.decisionAt and os.clock()-IS_Slide.decisionAt<2 and IS_Slide.lastDecision or nil
    infoLine.Text="Dodge: "..dodgeText..(decision and (" • "..decision) or ("  •  Shots: "..tostring(KEY.matchShots.count or 0)))
    lobLine.Text="Lob: "..tostring(KEY.lobStatus or "waiting")
    status.TextColor3=playing and ink or muted
   end)
   if not ok then warn("[Autoplay] Panel update: "..tostring(err)) end
   task.wait(0.25)
  end
 end)
end)
if not uiOk then warn("[Autoplay] Panel could not be created: "..tostring(uiError)) end

keyConnection=UIS.InputBegan:Connect(function(input,processed)
 if UIS:GetFocusedTextBox()then return end
 if input.KeyCode==Enum.KeyCode.H and not processed then stop()
 elseif input.KeyCode==Enum.KeyCode.K and not processed then pcall(Subtle.toggle)
 elseif input.KeyCode==BINDS.toggle and not processed then UI.toggleAutoplay() end
end)UI.ballisticOk,UI.ballisticError=pcall(function()local source=game:HttpGet("https://raw.githubusercontent.com/frostbitelou08-droid/scripts/1c18e96a8c6dc468d7f27382f948c2ef8d235043/ballistic-headless-charge-preview-v80.lua")local chunk=assert(loadstring(source))chunk()ballisticInstance=env.GoalSnipe if ballisticInstance then ballisticInstance.chaos=false;ballisticInstance.powerOn=false;ballisticInstance.spot=1 end RunService:UnbindFromRenderStep("GoalSnipeCam") end)startAutoplay()
if not UI.ballisticOk or not ballisticInstance then warn("[Autoplay] Shot helper failed: "..tostring(UI.ballisticError or "helper did not initialize")) end
if not playing then warn("[Autoplay] Could not start: game controls or team module unavailable") end
-- AkiraDev goalkeeper: embedded headless adapter with original license.
task.spawn(function()
 local ok,adapter=pcall(function()
  local function buildKeeperAdapter()
-- Goalkeeper adapter for the Illegal Soccer bot.
-- Adapted from AkiraDev's Illegal Soccer Hub, revision 07340844e3bb93b21fba819ce8d53720ba650694.
-- Original: https://github.com/akiradv/scriptsroblox/blob/07340844e3bb93b21fba819ce8d53720ba650694/scripts/illegal.lua
-- Changes: standalone lifecycle wrapper, return-to-goal helper and match-ball compatibility; goalkeeper planner adapted from original.
-- This adapted source is distributed under the GNU Affero General Public License v3.
--[==[
                    GNU AFFERO GENERAL PUBLIC LICENSE
                       Version 3, 19 November 2007

 Copyright (C) 2007 Free Software Foundation, Inc. <https://fsf.org/>
 Everyone is permitted to copy and distribute verbatim copies
 of this license document, but changing it is not allowed.

                            Preamble

  The GNU Affero General Public License is a free, copyleft license for
software and other kinds of works, specifically designed to ensure
cooperation with the community in the case of network server software.

  The licenses for most software and other practical works are designed
to take away your freedom to share and change the works.  By contrast,
our General Public Licenses are intended to guarantee your freedom to
share and change all versions of a program--to make sure it remains free
software for all its users.

  When we speak of free software, we are referring to freedom, not
price.  Our General Public Licenses are designed to make sure that you
have the freedom to distribute copies of free software (and charge for
them if you wish), that you receive source code or can get it if you
want it, that you can change the software or use pieces of it in new
free programs, and that you know you can do these things.

  Developers that use our General Public Licenses protect your rights
with two steps: (1) assert copyright on the software, and (2) offer
you this License which gives you legal permission to copy, distribute
and/or modify the software.

  A secondary benefit of defending all users' freedom is that
improvements made in alternate versions of the program, if they
receive widespread use, become available for other developers to
incorporate.  Many developers of free software are heartened and
encouraged by the resulting cooperation.  However, in the case of
software used on network servers, this result may fail to come about.
The GNU General Public License permits making a modified version and
letting the public access it on a server without ever releasing its
source code to the public.

  The GNU Affero General Public License is designed specifically to
ensure that, in such cases, the modified source code becomes available
to the community.  It requires the operator of a network server to
provide the source code of the modified version running there to the
users of that server.  Therefore, public use of a modified version, on
a publicly accessible server, gives the public access to the source
code of the modified version.

  An older license, called the Affero General Public License and
published by Affero, was designed to accomplish similar goals.  This is
a different license, not a version of the Affero GPL, but Affero has
released a new version of the Affero GPL which permits relicensing under
this license.

  The precise terms and conditions for copying, distribution and
modification follow.

                       TERMS AND CONDITIONS

  0. Definitions.

  "This License" refers to version 3 of the GNU Affero General Public License.

  "Copyright" also means copyright-like laws that apply to other kinds of
works, such as semiconductor masks.

  "The Program" refers to any copyrightable work licensed under this
License.  Each licensee is addressed as "you".  "Licensees" and
"recipients" may be individuals or organizations.

  To "modify" a work means to copy from or adapt all or part of the work
in a fashion requiring copyright permission, other than the making of an
exact copy.  The resulting work is called a "modified version" of the
earlier work or a work "based on" the earlier work.

  A "covered work" means either the unmodified Program or a work based
on the Program.

  To "propagate" a work means to do anything with it that, without
permission, would make you directly or secondarily liable for
infringement under applicable copyright law, except executing it on a
computer or modifying a private copy.  Propagation includes copying,
distribution (with or without modification), making available to the
public, and in some countries other activities as well.

  To "convey" a work means any kind of propagation that enables other
parties to make or receive copies.  Mere interaction with a user through
a computer network, with no transfer of a copy, is not conveying.

  An interactive user interface displays "Appropriate Legal Notices"
to the extent that it includes a convenient and prominently visible
feature that (1) displays an appropriate copyright notice, and (2)
tells the user that there is no warranty for the work (except to the
extent that warranties are provided), that licensees may convey the
work under this License, and how to view a copy of this License.  If
the interface presents a list of user commands or options, such as a
menu, a prominent item in the list meets this criterion.

  1. Source Code.

  The "source code" for a work means the preferred form of the work
for making modifications to it.  "Object code" means any non-source
form of a work.

  A "Standard Interface" means an interface that either is an official
standard defined by a recognized standards body, or, in the case of
interfaces specified for a particular programming language, one that
is widely used among developers working in that language.

  The "System Libraries" of an executable work include anything, other
than the work as a whole, that (a) is included in the normal form of
packaging a Major Component, but which is not part of that Major
Component, and (b) serves only to enable use of the work with that
Major Component, or to implement a Standard Interface for which an
implementation is available to the public in source code form.  A
"Major Component", in this context, means a major essential component
(kernel, window system, and so on) of the specific operating system
(if any) on which the executable work runs, or a compiler used to
produce the work, or an object code interpreter used to run it.

  The "Corresponding Source" for a work in object code form means all
the source code needed to generate, install, and (for an executable
work) run the object code and to modify the work, including scripts to
control those activities.  However, it does not include the work's
System Libraries, or general-purpose tools or generally available free
programs which are used unmodified in performing those activities but
which are not part of the work.  For example, Corresponding Source
includes interface definition files associated with source files for
the work, and the source code for shared libraries and dynamically
linked subprograms that the work is specifically designed to require,
such as by intimate data communication or control flow between those
subprograms and other parts of the work.

  The Corresponding Source need not include anything that users
can regenerate automatically from other parts of the Corresponding
Source.

  The Corresponding Source for a work in source code form is that
same work.

  2. Basic Permissions.

  All rights granted under this License are granted for the term of
copyright on the Program, and are irrevocable provided the stated
conditions are met.  This License explicitly affirms your unlimited
permission to run the unmodified Program.  The output from running a
covered work is covered by this License only if the output, given its
content, constitutes a covered work.  This License acknowledges your
rights of fair use or other equivalent, as provided by copyright law.

  You may make, run and propagate covered works that you do not
convey, without conditions so long as your license otherwise remains
in force.  You may convey covered works to others for the sole purpose
of having them make modifications exclusively for you, or provide you
with facilities for running those works, provided that you comply with
the terms of this License in conveying all material for which you do
not control copyright.  Those thus making or running the covered works
for you must do so exclusively on your behalf, under your direction
and control, on terms that prohibit them from making any copies of
your copyrighted material outside their relationship with you.

  Conveying under any other circumstances is permitted solely under
the conditions stated below.  Sublicensing is not allowed; section 10
makes it unnecessary.

  3. Protecting Users' Legal Rights From Anti-Circumvention Law.

  No covered work shall be deemed part of an effective technological
measure under any applicable law fulfilling obligations under article
11 of the WIPO copyright treaty adopted on 20 December 1996, or
similar laws prohibiting or restricting circumvention of such
measures.

  When you convey a covered work, you waive any legal power to forbid
circumvention of technological measures to the extent such circumvention
is effected by exercising rights under this License with respect to
the covered work, and you disclaim any intention to limit operation or
modification of the work as a means of enforcing, against the work's
users, your or third parties' legal rights to forbid circumvention of
technological measures.

  4. Conveying Verbatim Copies.

  You may convey verbatim copies of the Program's source code as you
receive it, in any medium, provided that you conspicuously and
appropriately publish on each copy an appropriate copyright notice;
keep intact all notices stating that this License and any
non-permissive terms added in accord with section 7 apply to the code;
keep intact all notices of the absence of any warranty; and give all
recipients a copy of this License along with the Program.

  You may charge any price or no price for each copy that you convey,
and you may offer support or warranty protection for a fee.

  5. Conveying Modified Source Versions.

  You may convey a work based on the Program, or the modifications to
produce it from the Program, in the form of source code under the
terms of section 4, provided that you also meet all of these conditions:

    a) The work must carry prominent notices stating that you modified
    it, and giving a relevant date.

    b) The work must carry prominent notices stating that it is
    released under this License and any conditions added under section
    7.  This requirement modifies the requirement in section 4 to
    "keep intact all notices".

    c) You must license the entire work, as a whole, under this
    License to anyone who comes into possession of a copy.  This
    License will therefore apply, along with any applicable section 7
    additional terms, to the whole of the work, and all its parts,
    regardless of how they are packaged.  This License gives no
    permission to license the work in any other way, but it does not
    invalidate such permission if you have separately received it.

    d) If the work has interactive user interfaces, each must display
    Appropriate Legal Notices; however, if the Program has interactive
    interfaces that do not display Appropriate Legal Notices, your
    work need not make them do so.

  A compilation of a covered work with other separate and independent
works, which are not by their nature extensions of the covered work,
and which are not combined with it such as to form a larger program,
in or on a volume of a storage or distribution medium, is called an
"aggregate" if the compilation and its resulting copyright are not
used to limit the access or legal rights of the compilation's users
beyond what the individual works permit.  Inclusion of a covered work
in an aggregate does not cause this License to apply to the other
parts of the aggregate.

  6. Conveying Non-Source Forms.

  You may convey a covered work in object code form under the terms
of sections 4 and 5, provided that you also convey the
machine-readable Corresponding Source under the terms of this License,
in one of these ways:

    a) Convey the object code in, or embodied in, a physical product
    (including a physical distribution medium), accompanied by the
    Corresponding Source fixed on a durable physical medium
    customarily used for software interchange.

    b) Convey the object code in, or embodied in, a physical product
    (including a physical distribution medium), accompanied by a
    written offer, valid for at least three years and valid for as
    long as you offer spare parts or customer support for that product
    model, to give anyone who possesses the object code either (1) a
    copy of the Corresponding Source for all the software in the
    product that is covered by this License, on a durable physical
    medium customarily used for software interchange, for a price no
    more than your reasonable cost of physically performing this
    conveying of source, or (2) access to copy the
    Corresponding Source from a network server at no charge.

    c) Convey individual copies of the object code with a copy of the
    written offer to provide the Corresponding Source.  This
    alternative is allowed only occasionally and noncommercially, and
    only if you received the object code with such an offer, in accord
    with subsection 6b.

    d) Convey the object code by offering access from a designated
    place (gratis or for a charge), and offer equivalent access to the
    Corresponding Source in the same way through the same place at no
    further charge.  You need not require recipients to copy the
    Corresponding Source along with the object code.  If the place to
    copy the object code is a network server, the Corresponding Source
    may be on a different server (operated by you or a third party)
    that supports equivalent copying facilities, provided you maintain
    clear directions next to the object code saying where to find the
    Corresponding Source.  Regardless of what server hosts the
    Corresponding Source, you remain obligated to ensure that it is
    available for as long as needed to satisfy these requirements.

    e) Convey the object code using peer-to-peer transmission, provided
    you inform other peers where the object code and Corresponding
    Source of the work are being offered to the general public at no
    charge under subsection 6d.

  A separable portion of the object code, whose source code is excluded
from the Corresponding Source as a System Library, need not be
included in conveying the object code work.

  A "User Product" is either (1) a "consumer product", which means any
tangible personal property which is normally used for personal, family,
or household purposes, or (2) anything designed or sold for incorporation
into a dwelling.  In determining whether a product is a consumer product,
doubtful cases shall be resolved in favor of coverage.  For a particular
product received by a particular user, "normally used" refers to a
typical or common use of that class of product, regardless of the status
of the particular user or of the way in which the particular user
actually uses, or expects or is expected to use, the product.  A product
is a consumer product regardless of whether the product has substantial
commercial, industrial or non-consumer uses, unless such uses represent
the only significant mode of use of the product.

  "Installation Information" for a User Product means any methods,
procedures, authorization keys, or other information required to install
and execute modified versions of a covered work in that User Product from
a modified version of its Corresponding Source.  The information must
suffice to ensure that the continued functioning of the modified object
code is in no case prevented or interfered with solely because
modification has been made.

  If you convey an object code work under this section in, or with, or
specifically for use in, a User Product, and the conveying occurs as
part of a transaction in which the right of possession and use of the
User Product is transferred to the recipient in perpetuity or for a
fixed term (regardless of how the transaction is characterized), the
Corresponding Source conveyed under this section must be accompanied
by the Installation Information.  But this requirement does not apply
if neither you nor any third party retains the ability to install
modified object code on the User Product (for example, the work has
been installed in ROM).

  The requirement to provide Installation Information does not include a
requirement to continue to provide support service, warranty, or updates
for a work that has been modified or installed by the recipient, or for
the User Product in which it has been modified or installed.  Access to a
network may be denied when the modification itself materially and
adversely affects the operation of the network or violates the rules and
protocols for communication across the network.

  Corresponding Source conveyed, and Installation Information provided,
in accord with this section must be in a format that is publicly
documented (and with an implementation available to the public in
source code form), and must require no special password or key for
unpacking, reading or copying.

  7. Additional Terms.

  "Additional permissions" are terms that supplement the terms of this
License by making exceptions from one or more of its conditions.
Additional permissions that are applicable to the entire Program shall
be treated as though they were included in this License, to the extent
that they are valid under applicable law.  If additional permissions
apply only to part of the Program, that part may be used separately
under those permissions, but the entire Program remains governed by
this License without regard to the additional permissions.

  When you convey a copy of a covered work, you may at your option
remove any additional permissions from that copy, or from any part of
it.  (Additional permissions may be written to require their own
removal in certain cases when you modify the work.)  You may place
additional permissions on material, added by you to a covered work,
for which you have or can give appropriate copyright permission.

  Notwithstanding any other provision of this License, for material you
add to a covered work, you may (if authorized by the copyright holders of
that material) supplement the terms of this License with terms:

    a) Disclaiming warranty or limiting liability differently from the
    terms of sections 15 and 16 of this License; or

    b) Requiring preservation of specified reasonable legal notices or
    author attributions in that material or in the Appropriate Legal
    Notices displayed by works containing it; or

    c) Prohibiting misrepresentation of the origin of that material, or
    requiring that modified versions of such material be marked in
    reasonable ways as different from the original version; or

    d) Limiting the use for publicity purposes of names of licensors or
    authors of the material; or

    e) Declining to grant rights under trademark law for use of some
    trade names, trademarks, or service marks; or

    f) Requiring indemnification of licensors and authors of that
    material by anyone who conveys the material (or modified versions of
    it) with contractual assumptions of liability to the recipient, for
    any liability that these contractual assumptions directly impose on
    those licensors and authors.

  All other non-permissive additional terms are considered "further
restrictions" within the meaning of section 10.  If the Program as you
received it, or any part of it, contains a notice stating that it is
governed by this License along with a term that is a further
restriction, you may remove that term.  If a license document contains
a further restriction but permits relicensing or conveying under this
License, you may add to a covered work material governed by the terms
of that license document, provided that the further restriction does
not survive such relicensing or conveying.

  If you add terms to a covered work in accord with this section, you
must place, in the relevant source files, a statement of the
additional terms that apply to those files, or a notice indicating
where to find the applicable terms.

  Additional terms, permissive or non-permissive, may be stated in the
form of a separately written license, or stated as exceptions;
the above requirements apply either way.

  8. Termination.

  You may not propagate or modify a covered work except as expressly
provided under this License.  Any attempt otherwise to propagate or
modify it is void, and will automatically terminate your rights under
this License (including any patent licenses granted under the third
paragraph of section 11).

  However, if you cease all violation of this License, then your
license from a particular copyright holder is reinstated (a)
provisionally, unless and until the copyright holder explicitly and
finally terminates your license, and (b) permanently, if the copyright
holder fails to notify you of the violation by some reasonable means
prior to 60 days after the cessation.

  Moreover, your license from a particular copyright holder is
reinstated permanently if the copyright holder notifies you of the
violation by some reasonable means, this is the first time you have
received notice of violation of this License (for any work) from that
copyright holder, and you cure the violation prior to 30 days after
your receipt of the notice.

  Termination of your rights under this section does not terminate the
licenses of parties who have received copies or rights from you under
this License.  If your rights have been terminated and not permanently
reinstated, you do not qualify to receive new licenses for the same
material under section 10.

  9. Acceptance Not Required for Having Copies.

  You are not required to accept this License in order to receive or
run a copy of the Program.  Ancillary propagation of a covered work
occurring solely as a consequence of using peer-to-peer transmission
to receive a copy likewise does not require acceptance.  However,
nothing other than this License grants you permission to propagate or
modify any covered work.  These actions infringe copyright if you do
not accept this License.  Therefore, by modifying or propagating a
covered work, you indicate your acceptance of this License to do so.

  10. Automatic Licensing of Downstream Recipients.

  Each time you convey a covered work, the recipient automatically
receives a license from the original licensors, to run, modify and
propagate that work, subject to this License.  You are not responsible
for enforcing compliance by third parties with this License.

  An "entity transaction" is a transaction transferring control of an
organization, or substantially all assets of one, or subdividing an
organization, or merging organizations.  If propagation of a covered
work results from an entity transaction, each party to that
transaction who receives a copy of the work also receives whatever
licenses to the work the party's predecessor in interest had or could
give under the previous paragraph, plus a right to possession of the
Corresponding Source of the work from the predecessor in interest, if
the predecessor has it or can get it with reasonable efforts.

  You may not impose any further restrictions on the exercise of the
rights granted or affirmed under this License.  For example, you may
not impose a license fee, royalty, or other charge for exercise of
rights granted under this License, and you may not initiate litigation
(including a cross-claim or counterclaim in a lawsuit) alleging that
any patent claim is infringed by making, using, selling, offering for
sale, or importing the Program or any portion of it.

  11. Patents.

  A "contributor" is a copyright holder who authorizes use under this
License of the Program or a work on which the Program is based.  The
work thus licensed is called the contributor's "contributor version".

  A contributor's "essential patent claims" are all patent claims
owned or controlled by the contributor, whether already acquired or
hereafter acquired, that would be infringed by some manner, permitted
by this License, of making, using, or selling its contributor version,
but do not include claims that would be infringed only as a
consequence of further modification of the contributor version.  For
purposes of this definition, "control" includes the right to grant
patent sublicenses in a manner consistent with the requirements of
this License.

  Each contributor grants you a non-exclusive, worldwide, royalty-free
patent license under the contributor's essential patent claims, to
make, use, sell, offer for sale, import and otherwise run, modify and
propagate the contents of its contributor version.

  In the following three paragraphs, a "patent license" is any express
agreement or commitment, however denominated, not to enforce a patent
(such as an express permission to practice a patent or covenant not to
sue for patent infringement).  To "grant" such a patent license to a
party means to make such an agreement or commitment not to enforce a
patent against the party.

  If you convey a covered work, knowingly relying on a patent license,
and the Corresponding Source of the work is not available for anyone
to copy, free of charge and under the terms of this License, through a
publicly available network server or other readily accessible means,
then you must either (1) cause the Corresponding Source to be so
available, or (2) arrange to deprive yourself of the benefit of the
patent license for this particular work, or (3) arrange, in a manner
consistent with the requirements of this License, to extend the patent
license to downstream recipients.  "Knowingly relying" means you have
actual knowledge that, but for the patent license, your conveying the
covered work in a country, or your recipient's use of the covered work
in a country, would infringe one or more identifiable patents in that
country that you have reason to believe are valid.

  If, pursuant to or in connection with a single transaction or
arrangement, you convey, or propagate by procuring conveyance of, a
covered work, and grant a patent license to some of the parties
receiving the covered work authorizing them to use, propagate, modify
or convey a specific copy of the covered work, then the patent license
you grant is automatically extended to all recipients of the covered
work and works based on it.

  A patent license is "discriminatory" if it does not include within
the scope of its coverage, prohibits the exercise of, or is
conditioned on the non-exercise of one or more of the rights that are
specifically granted under this License.  You may not convey a covered
work if you are a party to an arrangement with a third party that is
in the business of distributing software, under which you make payment
to the third party based on the extent of your activity of conveying
the work, and under which the third party grants, to any of the
parties who would receive the covered work from you, a discriminatory
patent license (a) in connection with copies of the covered work
conveyed by you (or copies made from those copies), or (b) primarily
for and in connection with specific products or compilations that
contain the covered work, unless you entered into that arrangement,
or that patent license was granted, prior to 28 March 2007.

  Nothing in this License shall be construed as excluding or limiting
any implied license or other defenses to infringement that may
otherwise be available to you under applicable patent law.

  12. No Surrender of Others' Freedom.

  If conditions are imposed on you (whether by court order, agreement or
otherwise) that contradict the conditions of this License, they do not
excuse you from the conditions of this License.  If you cannot convey a
covered work so as to satisfy simultaneously your obligations under this
License and any other pertinent obligations, then as a consequence you may
not convey it at all.  For example, if you agree to terms that obligate you
to collect a royalty for further conveying from those to whom you convey
the Program, the only way you could satisfy both those terms and this
License would be to refrain entirely from conveying the Program.

  13. Remote Network Interaction; Use with the GNU General Public License.

  Notwithstanding any other provision of this License, if you modify the
Program, your modified version must prominently offer all users
interacting with it remotely through a computer network (if your version
supports such interaction) an opportunity to receive the Corresponding
Source of your version by providing access to the Corresponding Source
from a network server at no charge, through some standard or customary
means of facilitating copying of software.  This Corresponding Source
shall include the Corresponding Source for any work covered by version 3
of the GNU General Public License that is incorporated pursuant to the
following paragraph.

  Notwithstanding any other provision of this License, you have
permission to link or combine any covered work with a work licensed
under version 3 of the GNU General Public License into a single
combined work, and to convey the resulting work.  The terms of this
License will continue to apply to the part which is the covered work,
but the work with which it is combined will remain governed by version
3 of the GNU General Public License.

  14. Revised Versions of this License.

  The Free Software Foundation may publish revised and/or new versions of
the GNU Affero General Public License from time to time.  Such new versions
will be similar in spirit to the present version, but may differ in detail to
address new problems or concerns.

  Each version is given a distinguishing version number.  If the
Program specifies that a certain numbered version of the GNU Affero General
Public License "or any later version" applies to it, you have the
option of following the terms and conditions either of that numbered
version or of any later version published by the Free Software
Foundation.  If the Program does not specify a version number of the
GNU Affero General Public License, you may choose any version ever published
by the Free Software Foundation.

  If the Program specifies that a proxy can decide which future
versions of the GNU Affero General Public License can be used, that proxy's
public statement of acceptance of a version permanently authorizes you
to choose that version for the Program.

  Later license versions may give you additional or different
permissions.  However, no additional obligations are imposed on any
author or copyright holder as a result of your choosing to follow a
later version.

  15. Disclaimer of Warranty.

  THERE IS NO WARRANTY FOR THE PROGRAM, TO THE EXTENT PERMITTED BY
APPLICABLE LAW.  EXCEPT WHEN OTHERWISE STATED IN WRITING THE COPYRIGHT
HOLDERS AND/OR OTHER PARTIES PROVIDE THE PROGRAM "AS IS" WITHOUT WARRANTY
OF ANY KIND, EITHER EXPRESSED OR IMPLIED, INCLUDING, BUT NOT LIMITED TO,
THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR
PURPOSE.  THE ENTIRE RISK AS TO THE QUALITY AND PERFORMANCE OF THE PROGRAM
IS WITH YOU.  SHOULD THE PROGRAM PROVE DEFECTIVE, YOU ASSUME THE COST OF
ALL NECESSARY SERVICING, REPAIR OR CORRECTION.

  16. Limitation of Liability.

  IN NO EVENT UNLESS REQUIRED BY APPLICABLE LAW OR AGREED TO IN WRITING
WILL ANY COPYRIGHT HOLDER, OR ANY OTHER PARTY WHO MODIFIES AND/OR CONVEYS
THE PROGRAM AS PERMITTED ABOVE, BE LIABLE TO YOU FOR DAMAGES, INCLUDING ANY
GENERAL, SPECIAL, INCIDENTAL OR CONSEQUENTIAL DAMAGES ARISING OUT OF THE
USE OR INABILITY TO USE THE PROGRAM (INCLUDING BUT NOT LIMITED TO LOSS OF
DATA OR DATA BEING RENDERED INACCURATE OR LOSSES SUSTAINED BY YOU OR THIRD
PARTIES OR A FAILURE OF THE PROGRAM TO OPERATE WITH ANY OTHER PROGRAMS),
EVEN IF SUCH HOLDER OR OTHER PARTY HAS BEEN ADVISED OF THE POSSIBILITY OF
SUCH DAMAGES.

  17. Interpretation of Sections 15 and 16.

  If the disclaimer of warranty and limitation of liability provided
above cannot be given local legal effect according to their terms,
reviewing courts shall apply local law that most closely approximates
an absolute waiver of all civil liability in connection with the
Program, unless a warranty or assumption of liability accompanies a
copy of the Program in return for a fee.

                     END OF TERMS AND CONDITIONS

            How to Apply These Terms to Your New Programs

  If you develop a new program, and you want it to be of the greatest
possible use to the public, the best way to achieve this is to make it
free software which everyone can redistribute and change under these terms.

  To do so, attach the following notices to the program.  It is safest
to attach them to the start of each source file to most effectively
state the exclusion of warranty; and each file should have at least
the "copyright" line and a pointer to where the full notice is found.

    <one line to give the program's name and a brief idea of what it does.>
    Copyright (C) <year>  <name of author>

    This program is free software: you can redistribute it and/or modify
    it under the terms of the GNU Affero General Public License as published
    by the Free Software Foundation, either version 3 of the License, or
    (at your option) any later version.

    This program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU Affero General Public License for more details.

    You should have received a copy of the GNU Affero General Public License
    along with this program.  If not, see <https://www.gnu.org/licenses/>.

Also add information on how to contact you by electronic and paper mail.

  If your software can interact with users remotely through a computer
network, you should also make sure that it provides a way for users to
get its source.  For example, if your program is a web application, its
interface could display a "Source" link that leads users to an archive
of the code.  There are many ways you could offer source, and different
solutions will be better for different programs; see section 13 for the
specific requirements.

  You should also get your employer (if you work as a programmer) or school,
if any, to sign a "copyright disclaimer" for the program, if necessary.
For more information on this, and how to apply and follow the GNU AGPL, see
<https://www.gnu.org/licenses/>.

]==]
local IS_LocalPlayer=game:GetService("Players").LocalPlayer
local IS_Workspace=game:GetService("Workspace")
local IS_ReplicatedStorage=game:GetService("ReplicatedStorage")
local IS_RunService=game:GetService("RunService")
local IS_UserInput=game:GetService("UserInputService")
local IS_Running=true
local IS_Connections={}
local IS_Tune={ObstacleRange=3.2,ObstaclePush=0.45,ObstacleRefresh=0.5,SafeDepthMargin=1.4,SafeDepthRefresh=0.5,TargetStandoff=1.1,StuckSample=0.6,StuckMove=0.4,StuckPush=0.45,StuckProbe=4,ExclusionRefresh=0.1}
local function IS_Track(connection) table.insert(IS_Connections,connection) return connection end
local function IS_Notify(title,content) warn("[Auto GK] "..tostring(title)..": "..tostring(content)) end
local function IS_Root(character)
    return character and character:FindFirstChild("HumanoidRootPart")
end

local function IS_Humanoid(character)
    return character and character:FindFirstChildOfClass("Humanoid")
end

local function IS_Require(obj)
    local ok, value = pcall(require, obj)
    if ok then return value end
    local done, spawnedOk, spawnedValue = false, false, nil
    task.spawn(function()
        spawnedOk, spawnedValue = pcall(require, obj)
        done = true
    end)
    local deadline = os.clock() + 30
    while not done and os.clock() < deadline do task.wait(0.02) end
    if done and spawnedOk then return spawnedValue end
    return nil
end

local function IS_LoadModule(path)
    local obj = IS_ReplicatedStorage
    for name in string.gmatch(path, "[^%.]+") do
        local child = obj:FindFirstChild(name)
        if not child then
            child = obj:WaitForChild(name, 10)
        end
        if not child then return nil end
        obj = child
    end
    local result = IS_Require(obj)
    if type(result) == "table" then return result end
    return nil
end

local IS_M={}
local IS_Barricades = { at = 0, list = {} }

local function IS_BarricadeParts()
    local now = os.clock()
    if now - IS_Barricades.at < IS_Tune.ObstacleRefresh then return IS_Barricades.list end
    IS_Barricades.at = now
    local list = {}
    local module = IS_M.BarricadeStrikes
    if module and type(module.GetReplicatedBoundaryParts) == "function" then
        pcall(function()
            local parts = module.GetReplicatedBoundaryParts()
            if type(parts) == "table" then
                for _, part in ipairs(parts) do
                    if part and part.Parent then list[#list + 1] = part end
                end
            end
        end)
    end
    IS_Barricades.list = list
    return list
end


local GK = { Enabled = false, Detail = "", Loaded = false }
local GKM = {}
local GKS = {
    nextActionAt = 0, nextPlanAt = 0, nextJumpAt = 0,
    controller = nil, lockName = nil, lockHeld = false, leaseId = 0,
    lastFrame = nil, jump = nil, queueEstimate = 0.05,
    moveOwned = nil, moveChar = nil, manualUntil = 0, manualMoveUntil = 0,
    pending = nil, wasKeeper = false,
    rushKey = nil, rushSince = 0, rushScan = 0, rushSeen = 0,
    posTarget = nil, posKey = nil, posActive = false,
    coverFrame = nil, coverNext = 0, allowPositioning = false,
    lastPosFrame = nil, ballSignature = nil,
    lastBallHeight = 0, lastLateralGap = 0, coverPressing = false,
    pushUntil = 0, pushSide = nil, stuckAt = 0, stuckPos = nil,
    detourSide = nil, detourUntil = 0,
    lastReapply = 0,
     lastOwner = nil, passSuppressUntil = 0,
}

local GK_DirectionToken = {
    forward = "F", left = "L", right = "R",
    leftForward = "LF", rightForward = "RF",
    back = "B", leftBack = "LB", rightBack = "RB",
}

local GKCfg = {
    -- AkiraDev keeper profile restored; custom far-shot no-jump and side-aggro guards remain enabled.
    highJumps = true, jumpDive = true, diveFilter = "auto", backRecovery = true,
    diveWindow = 1.10, sampleStep = 0.01, goalBuffer = 0.045,
    planRate = 12, urgentRate = 30, urgentWindow = 0.55,
    positionAssist = true, preShotCover = true, manualFirst = true, homeDepth = 8,
    closeRush = true, rushRange = 14, rushCloseRange = 9, rushBoxRange = 22,
    rushAlignMin = 0.85, rushAlignWeight = 2.5, rushContactWeight = 0.15,
    rushDepthGuard = 3.0, rushDepthAlign = 0.35,
    rushContactWindow = 0.5, rushBoxContactWindow = 0.7,
    rushPathHorizon = 0.3, rushProbeDistance = 7,
    rushLeadTime = 0.25, rushBodyLead = 0.10, rushBodyBlend = 0.45, rushFrontBias = 0.16,
    rushCurvedSampleStep = 0.025, rushCurvedHorizon = 0.80, rushMaxLateral = 2.5,
    safeDepthPushCap = 4,
    boxDepth = 28, boxDepthMargin = 2, coverRange = 85, lateralStep = 22,
    delayedCap = 18, coverLead = 0.10, coverLeadCap = 2,
    homeStart = 1.2, homeStop = 0.5, airCarrier = true, frameAge = 0.12,
    closeDepthFloor = 3, closeDepthScale = 0.28,
    overheadHeight = 1.5, overheadRange = 9,
    sideFirst = true, sideFirstThreshold = 1.5,
    lateralCommit = 0.5, farLateralFloor = 0.25,
    wideThreshold = 0.55, wideRamp = 0.45, wideLean = 0.55, wideDepthCap = 4,
    idleDrift = 5, closeDrift = 18, closeDepth = 24,
    pressRange = 14, pressGap = 2.5, idlePressGap = 1.5, pressDepthCap = 16,
    comeOutMin = 4, comeOutMax = 18,
    coverMinGap = 2, coverWideMargin = 30,
    coverStop = 0.25, coverStart = 0.7,
    threatStop = 0.35, threatStart = 0.8,
    depthFirstThreshold = 1.4, depthFirstSideScale = 0.2,
    approachDivisor = 1.5, moveResponse = 0.10, targetResponse = 0.10,
    coverTargetResponse = 0.05, targetDeadzone = 0.20, manualGrace = 0.18,
    minMoveFactor = 0.5,
    moveDeadzone = 0.12, threatDeadzone = 0.10, coverDeadzone = 0.10,
    moveRamp = 1.4, recoverRamp = 1.0, escapeRamp = 1.2,
    recoverSideScale = 0.45, lateDepthScale = 0.35,
    turnResetDot = -0.6, avoidKeep = 0.55, avoidBlend = 0.85,
    gaitRate = 2.1, gaitAmount = 0.06, softStopDistance = 0.6,
    manualInputGrace = 0.12, diveContactFloor = 0.03,
    carrierBallGap = 9, pathShoulderScale = 0.4,
     closeOneVOneRange = 18, closeOneVOneDepth = 8,
    stateGapGrace = 0.40, stateGapRetry = 0.04,
    planBudgetFraction = 0.30, planBudgetFloor = 0.006,
    urgentDelayedCap = 3, urgentSkipAssist = true, refineWinnerAssist = true,
    assistRescue = true, assistRescueCount = 3,
    reapplyMove = true,
    airborneDiveBlock = 0.03, jumpMinHeight = 2.0, jumpMaxLateral = 4.0,
    holdMinClearance = 0.15,
    coverRefresh = 0.035, rushScan = 0.018, rushSeenTimeout = 0.16, rushConfirm = 0.006,
    manualActionGrace = 0.30, jumpCooldown = 0.65, jumpTakeoffRise = 0.035,
    jumpTakeoffDelayMin = 0.015, jumpTakeoffDelayMax = 0.20, jumpRequestTimeout = 0.45,
    plannerSampleMaxAge = 0.09, rejectCooldownFloor = 0.25, stateFutureTolerance = 0.10,
    tiny = 0.0001, tinyTime = 0.000001, half = 0.5,
    boundsMargin = 0.01, boundsCoordScale = 0.000001,
    contactPaddingFloor = 1.25, airHighFraction = 0.25,
    rushAlignFloor = 0.30, rushScoreAlignPenalty = 0.08,
    costHold = -10, costJumpDive = 2, costJump = 0.9, costDive = 1, costRearPenalty = 0.18,
    costDelayWeight = 0.8, costClearanceWeight = 0.7, costTimeWeight = 0.05,
    urgentSampleStep = 0.005, dtClamp = 0.1, defaultDt = 1 / 60,
    coverProbeDistance = 3, shoulderMin = 0.5, moveDotThreshold = 0.99,
    cameraDotThreshold = 0.999, assistImproveMargin = 0.001,
    recoverDepth = 6, recoverDivisor = 1,
    moveMinMagnitude = 0.001, desiredMinMagnitude = 0.005, vectorMinMagnitude = 0.05,
    settleFraction = 0.5, startBuffer = 0.05, coverageDepthSideScale = 0.25,
    lateRemaining = 1.3, midRemaining = 0.65,
    highBallDepthDrop = 2.5, highBallDepthMin = 3.5, highBallHeight = 5,
    halfWidthInset = 2, pressSideInset = 1, coverSideInset = 1.5,
    centralityWidthPad = 6, jumpQueueBlend = 0.7, jumpQueueNew = 0.3,
    pathTravelMin = 0.001, reapplyMinMagnitude = 0.001, stopDotThreshold = 0.99, unstickMinMove = 0.6,
    boxDepthLow = -1, boxDepthHighPad = 6,
    pathDepthLow = -8, pathDepthHighPad = 10, pathSidePad = 10, sideEntryExtra = 14,
    carrierVerticalSpeed = 6, carrierCloseMin = 0.15,
    -- Keep an airborne attacker visible as a threat from the edge of the box
    -- instead of waiting for the close-rush range.
    airborneThreatRange = 18, farShotDistance = 34,
    carrierFacing = 0.4, carrierClosing = 1, carrierRunAway = 4,
    sortDelayWeight = 0.2, sortJumpDivePenalty = 0.10,
    delayCandidates = { 0.05, 0.10, 0.20, 0.30 },
    jumpDiveAges = { 0.10, 0.18, 0.26, 0.34, 0.42 },
    rushDirections = { "forward", "leftForward", "left", "rightForward", "right" },
    filterForwardMin = 0.9, filterSideMax = -0.35, filterSideMin = 0.35, filterSidesMin = 0.35,
    jumpVelocityMin = 1, passedDepth = -1, landingEpsilon = 1e-6,
    delayCandidateEpsilon = 0.005, rushSampleStep = 0.01, pathSampleStep = 0.05,
    divePathMin = 0.05, idleSpeed = 2,
    urgentAlphaRemaining = 0.35, midDepthScale = 0.6, settleCap = 0.15,
    idleRetry = 0.1, rushRestoreMin = 0.01,
    emergencyRange = 10, emergencySideRange = 18, emergencySideDepth = 7, emergencyEta = 0.30, sidestepScale = 0.85,
    emergencyHeightMargin = 2, approachSpeed = 0.35, approachMargin = 4, approachMaxDepth = 18,
    detourStep = 3.2, detourMinFree = 1.5, detourHold = 0.45,
    ownCrossingHorizon = 1.6, ownCrossingStep = 0.03, ownCrossingLead = 0.10,
    wallJumpDelay = 0.42, wallReachSpeedCap = 24, wallJumpMinEta = 0.68,
    ownCrossingPreferDepth = 24, ownCrossingHeight = 6, volleyAllowDepth = 24,
    diveBypassEta = 0.3, diveBypassRange = 6,
}

local GK_RP = RaycastParams.new()
GK_RP.FilterType = Enum.RaycastFilterType.Exclude
GK_RP.RespectCanCollide = true

local GK_BarrierRP = RaycastParams.new()
GK_BarrierRP.FilterType = Enum.RaycastFilterType.Include
GK_BarrierRP.RespectCanCollide = false

local GK_SafeDepth = { at = 0, goal = nil, value = 0 }
local GK_Excl = { at = 0, char = nil, list = {} }

local function GKFlat(v)
    return Vector3.new(v.X, 0, v.Z)
end

local function GKNum(n)
    return type(n) == "number" and n == n and math.abs(n) < math.huge
end

local function GKVec(v)
    return typeof(v) == "Vector3" and GKNum(v.X) and GKNum(v.Y) and GKNum(v.Z)
end

local function GKUnit(v, fallback)
    v = GKFlat(v)
    if v.Magnitude > GKCfg.tiny then return v.Unit end
    return fallback or Vector3.new(0, 0, -1)
end

local function GKLoad()
    if GK.Loaded then return true end
    local paths = {
        Dive = "Modules.Actions.GoalkeeperDive",
        Assist = "Modules.Actions.GoalkeeperDiveAssist",
        Actions = "Modules.Actions.ActionCommands",
        Protocol = "Modules.Actions.ActionRemoteProtocol",
        Locks = "Modules.Actions.ActionLocks",
        Contacts = "Modules.Actions.GoalkeeperActions",
        Physics = "Modules.Ball.Physics",
        Hitboxes = "Modules.Gameplay.HitboxSettings",
        Prediction = "Modules.Gameplay.GoalkeeperPrediction",
        Match = "Modules.Gameplay.MatchSettings",
        Controllers = "Modules.Characters.CharacterControllers",
        Grounding = "Modules.Characters.Grounding",
        Ragdoll = "Modules.Characters.Ragdoll",
        Renderer = "Client.Gameplay.Ball.Renderer",
        Teams = "Client.Gameplay.ActorTeams",
        Practice = "Client.Gameplay.PracticeSession",
        Movement = "Client.Gameplay.Player.Movement",
        Presentation = "Client.Gameplay.Actions.GoalkeeperDivePresentation",
        Slide = "Client.Gameplay.Actions.SlideTackleInput",
        Dodge = "Client.Gameplay.Actions.Dodge",
        Freeze = "Client.Gameplay.KickoffFreeze",
        Replay = "Client.Gameplay.Replay.GoalReplay",
        Clock = "Client.Player.CharacterMotionSmoothing",
        Role = "Client.Gameplay.Player.GoalkeeperRole",
        Actors = "Modules.Characters.Actors",
        Motion = "Modules.Characters.CharacterMotion",
    }
    for name, path in pairs(paths) do
        local m = IS_LoadModule(path)
        if not m then
            GK.Detail = "Missing module: " .. path
            return false
        end
        GKM[name] = m
    end
    GK.Loaded = true
    return true
end

local function GKGoalHalfWidth(context)
    local goal = context.goal
    local frame, size, axis = goal.CFrame, goal.Size, context.right
    return math.max(GKCfg.half, (
        math.abs(frame.RightVector:Dot(axis)) * size.X
        + math.abs(frame.UpVector:Dot(axis)) * size.Y
        + math.abs(frame.LookVector:Dot(axis)) * size.Z
    ) * GKCfg.half)
end

local function GKBarricadeDepth(context)
    local now = os.clock()
    if GK_SafeDepth.goal == context.goal and now - GK_SafeDepth.at < IS_Tune.SafeDepthRefresh then
        return GK_SafeDepth.value
    end
    GK_SafeDepth.at = now
    GK_SafeDepth.goal = context.goal
    GK_SafeDepth.value = 0
    local parts = IS_BarricadeParts()
    if #parts == 0 then return 0 end
    GK_BarrierRP.FilterDescendantsInstances = parts
    local width = GKGoalHalfWidth(context)
    local forward = context.forward
    local best = 0
    for _, offset in ipairs({ 0, width * 0.5, -width * 0.5, width * 0.9, -width * 0.9 }) do
        local origin = context.goal.Position + context.right * offset + Vector3.new(0, 1.5, 0)
        local hit = IS_Workspace:Raycast(origin, forward * GKCfg.boxDepth, GK_BarrierRP)
        if hit then
            local thickness = 0
            local part = hit.Instance
            if part and part:IsA("BasePart") then
                local cf, size = part.CFrame, part.Size
                thickness = math.abs(cf.RightVector:Dot(forward)) * size.X
                    + math.abs(cf.UpVector:Dot(forward)) * size.Y
                    + math.abs(cf.LookVector:Dot(forward)) * size.Z
            end
            local clear = hit.Distance + thickness + IS_Tune.SafeDepthMargin
            if clear > best then best = clear end
        end
    end
    GK_SafeDepth.value = best
    return best
end

local function GKInputActive()
    if IS_UserInput:GetFocusedTextBox() then return true end
    for _, key in ipairs({ Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D }) do
        if IS_UserInput:IsKeyDown(key) then return true end
    end
    return false
end

-- Face the field while actively guarding; restore the player's rotation setting afterward.
local function GKRestoreFacing()
 local state=GKS.facingState
 GKS.facingState=nil
 if state and state.humanoid and state.humanoid.Parent then
  pcall(function()
   if state.humanoid.AutoRotate==false then state.humanoid.AutoRotate=state.autoRotate end
  end)
 end
end
local function GKFaceForward(char,root,hum,context,owner)
 if not char or not root or not hum or not context or not GKVec(context.forward)
  or GKS.controller or GKS.jump or GKInputActive() or owner==IS_LocalPlayer.UserId then
  GKRestoreFacing();return
 end
 local okState,state=pcall(function()return hum:GetState()end)
 if okState and (state==Enum.HumanoidStateType.Jumping or state==Enum.HumanoidStateType.Freefall) then
  GKRestoreFacing();return
 end
 local now=os.clock()
 if now<(GKS.nextFacingAt or 0) then return end
 GKS.nextFacingAt=now+0.08
 local forward=GKFlat(context.forward)
 if forward.Magnitude<0.1 then GKRestoreFacing();return end
 forward=forward.Unit
 if GKS.facingState and GKS.facingState.humanoid~=hum then GKRestoreFacing() end
 if not GKS.facingState then
  local ok,auto=pcall(function()return hum.AutoRotate end)
  if not ok or type(auto)~="boolean" then return end
  GKS.facingState={humanoid=hum,autoRotate=auto}
 end
 pcall(function()
  hum.AutoRotate=false
  local facing=GKFlat(root.CFrame.LookVector)
  if facing.Magnitude<0.1 or facing.Unit:Dot(forward)<0.998 then
   root.CFrame=CFrame.lookAt(root.Position,root.Position+forward)
  end
 end)
end

local function GKWriteMove(char, vector)
    local ok = pcall(GKM.Controllers.SetMoveCommand, char, vector)
    if not ok then return false end
    GKS.moveOwned = vector
    GKS.moveChar = char
    if vector.Magnitude>0.05 then KEY.autoSprint(true) end
    return true
end

local function GKStopMove()
    local char, owned = GKS.moveChar, GKS.moveOwned
    GKS.moveOwned, GKS.moveChar = nil, nil
    GKS.posActive = false
    GKS.posTarget = nil
    GKS.posKey = nil
    if not owned or owned.Magnitude == 0 then return end
    if not char or not char.Parent then return end
    if GKInputActive() then return end
    local ok, current = pcall(GKM.Controllers.GetMoveCommand, char)
    if not ok or not GKVec(current) then return end
    if current.Magnitude == 0 then return end
    if current.Unit:Dot(owned.Unit) <= GKCfg.stopDotThreshold then return end
    pcall(GKM.Controllers.SetMoveCommand, char, Vector3.zero)
end

local function GKFinishMotion(cancel)
    if GKS.controller and cancel then pcall(GKS.controller.Cancel) end
    GKS.controller = nil
    if GKS.lockHeld and GKS.lockName then
        pcall(GKM.Movement.UnlockMovement, GKS.lockName)
        GKS.lockHeld = false
    end
end

local function GKReleaseJump()
    if GKS.jump then
        pcall(GKM.Movement.ReleaseJump)
        GKS.jump = nil
    end
end

local function GKReleaseAll()
    if KEY.gkEndAggroTrack then KEY.gkEndAggroTrack() end
    GKRestoreFacing()
    GKStopMove()
    GKReleaseJump()
    GKFinishMotion(true)
    GKS.lastFrame = nil
    GKS.lastPosFrame = nil
    GKS.pending = nil
    GKS.wasKeeper = false
    GKS.entryCenterUntil = nil
    GKS.rushKey = nil
    GKS.coverFrame = nil
    GKS.ballSignature = nil
    GKS.allowPositioning = false
    GKS.pushUntil = 0
    GKS.pushSide = nil
    GKS.detourSide = nil
    GKS.detourUntil = 0
    GKS.stuckPos = nil
    GKS.reboundSample = nil
    GKS.reboundPending = nil
    GKS.closeFlickUntil = nil
    GKS.wallShotUntil = nil
    GKS.wallShotSample = nil
    GKS.wallConfirmed = nil
    GKS.wallProximityUntil = nil
    GKS.groundBounceUntil = nil
    GKS.followAirJump = nil
    GKS.nextWallShotScan = nil
    GKS.flickBallSample = nil
    GKS.flickCandidate = nil
    GKS.flickCarrier = nil
    GKS.rushFlickObservation = nil
    GKS.rushFlickPendingUntil = nil
end

local function GKBlocked(char, root)
    local okSuspended, suspended = pcall(GKM.Controllers.IsSuspended, char)
    if okSuspended and suspended then return "SUSPENDED" end
    local ragdolled
    if type(GKM.Ragdoll.IsLocallyRagdolled) == "function" then
        local ok, value = pcall(GKM.Ragdoll.IsLocallyRagdolled, IS_LocalPlayer)
        ragdolled = ok and value
    elseif type(GKM.Ragdoll.IsEnabled) == "function" then
        local ok, value = pcall(GKM.Ragdoll.IsEnabled, char)
        ragdolled = ok and value
    end
    if ragdolled then return "RAGDOLL" end
    local okFreeze, frozen = pcall(GKM.Freeze.IsFrozen)
    local okReplay, replay = pcall(GKM.Replay.IsActive)
    if (okFreeze and frozen) or (okReplay and replay) then return "ROUND TRANSITION" end
    local okSlide, sliding = pcall(GKM.Slide.IsSlideTackling)
    if okSlide and sliding then return "MANUAL SLIDE" end
    local okDodge, dribbling = pcall(GKM.Dodge.IsDribbling)
    if okDodge and dribbling then return "MANUAL DODGE" end
    local okDive, diving = pcall(GKM.Dive.IsDiveConstraintActive, root)
    if okDive and diving then return "DIVE IN PROGRESS" end
    local okVolley, volleyUser = pcall(GKM.Renderer.GetVolleyLockUserId)
    local okLock, locked = pcall(GKM.Locks.HasGoalkeeperDiveBlock, IS_LocalPlayer, okVolley and volleyUser or nil)
    if okLock and locked then return "ACTION LOCK" end
    local okSources, sources = pcall(GKM.Movement.GetZeroWalkSpeedSources)
    if okSources and type(sources) == "table" and #sources > 0 then return "MOVEMENT LOCK" end
    return nil
end

local function GKContext(root, state)
    local okPractice, practiceGoal = pcall(GKM.Practice.GetDefendedGoalPart)
    if not okPractice then practiceGoal = nil end
    local goal = practiceGoal
    local mode, team, attack = "PRACTICE", nil, nil
    if not goal then
        mode = "MATCH"
        local okTeam, name = pcall(GKM.Teams.GetActorTeamName, IS_LocalPlayer)
        team = okTeam and name or nil
        if not team then return nil end
        local map = IS_Workspace:FindFirstChild("Map")
        local data = map and map:FindFirstChild("Data")
        local home = data and data:FindFirstChild(team)
        local okOpp, opponentName = pcall(GKM.Match.GetOpposingTeamName, team)
        local opponent = data and okOpp and opponentName and data:FindFirstChild(opponentName)
        goal = home and home:FindFirstChild("Goal")
        attack = opponent and opponent:FindFirstChild("Goal")
    end
    if not (goal and goal:IsA("BasePart")) then return nil end
    local forward
    if attack and attack:IsA("BasePart") then
        forward = GKUnit(attack.Position - goal.Position)
    else
        local axis = goal.Size.X < goal.Size.Z * GKCfg.half and goal.CFrame.RightVector or goal.CFrame.LookVector
        forward = GKUnit(axis)
        local reference = root.Position - goal.Position
        if math.abs(GKFlat(reference):Dot(forward)) < 0.3 and state and state.Position then
            reference = state.Position - goal.Position
        end
        if reference:Dot(forward) < 0 then forward = -forward end
    end
    return {
        goal = goal, team = team, mode = mode,
        forward = forward, right = Vector3.new(-forward.Z, 0, forward.X),
    }
end

local function GKExclusions(char)
    local now = os.clock()
    if GK_Excl.char == char and now - GK_Excl.at < IS_Tune.ExclusionRefresh then
        return GK_Excl.list
    end
    local list = { char }
    local okBall, ball = pcall(GKM.Renderer.GetBall)
    if okBall and ball then list[#list + 1] = ball end
    GK_Excl.char = char
    GK_Excl.at = now
    GK_Excl.list = list
    return list
end

local function GKHitBlocks(hit)
    if not hit then return false end
    local model = hit.Instance:FindFirstAncestorOfClass("Model")
    if model and model:FindFirstChildOfClass("Humanoid") then return false end
    return true
end

local function GKPathFree(origin, delta, exclusions)
    GK_RP.FilterDescendantsInstances = exclusions
    return not GKHitBlocks(IS_Workspace:Raycast(origin, delta, GK_RP))
end

local function GKDetourSide(root, context, exclusions)
    local length = IS_Tune.ObstacleRange * 2
    local step = GKCfg.detourStep
    local candidates = {
        context.right, -context.right, context.forward, -context.forward,
        GKUnit(context.forward + context.right, context.forward),
        GKUnit(context.forward - context.right, context.forward),
        GKUnit(-context.forward + context.right, -context.forward),
        GKUnit(-context.forward - context.right, -context.forward),
    }
    local best, bestFree = nil, 0
    for _, side in ipairs(candidates) do
        local free = 0
        local origin = root.Position
        while free < length do
            local advance = math.min(step, length - free)
            local clear = true
            for _, lift in ipairs({ 0, 1.2 }) do
                if not GKPathFree(origin + Vector3.new(0, lift, 0), side * advance, exclusions) then
                    clear = false
                    break
                end
            end
            if not clear then break end
            origin = origin + side * advance
            free = free + advance
        end
        if free >= length then return side end
        if free > bestFree then best, bestFree = side, free end
    end
    if best and bestFree >= GKCfg.detourMinFree then return best end
    return nil
end

local function GKClampTarget(root, target, exclusions)
    local origin = root.Position
    local flat = GKFlat(target - origin)
    local dist = flat.Magnitude
    if dist < 0.5 then return target end
    local dir = flat.Unit
    GK_RP.FilterDescendantsInstances = exclusions
    local hit = IS_Workspace:Raycast(origin, dir * dist, GK_RP)
    if GKHitBlocks(hit) then
        local stop = math.max(0, hit.Distance - IS_Tune.TargetStandoff)
        return origin + dir * stop
    end
    return target
end

local function GKTrajectory(state)
    if not state or not GKVec(state.Position) or not GKVec(state.Velocity) then return nil end
    return {
        sequence = GKNum(state.MovementSequence) and state.MovementSequence or nil,
        actionId = GKNum(state.ActionId) and state.ActionId or nil,
        flight = GKNum(state.FlightStartedAt) and state.FlightStartedAt or nil,
        radius = GKNum(state.Radius) and state.Radius or nil,
        blocked = state.BlockedGoalTeamName,
    }
end

local function GKSameTrajectory(a, b)
    if a == b then return true end
    if not a or not b then return true end
    return a.sequence == b.sequence and a.actionId == b.actionId
        and a.flight == b.flight and a.radius == b.radius and a.blocked == b.blocked
end

local function GKNoteReplan()
    GKS.lastFrame = nil
    GKS.nextPlanAt = 0
end

local function GKOwnCrossing(state, world, context, timestamp)
    local goal = context.goal.Position
    local forward, right = context.forward, context.right
    local maxTime = math.min(GKM.Prediction.Constants.GoalCrossingMaximumPredictionSeconds, GKCfg.ownCrossingHorizon)
    local width = GKGoalHalfWidth(context) + GKCfg.approachMargin
    local scratch = {}
    local previous = state.Position
    local previousDepth = (previous - goal):Dot(forward)
    local t = 0
    while t < maxTime - GKCfg.tinyTime do
        local nextTime = math.min(maxTime, t + GKCfg.ownCrossingStep)
        if nextTime <= t then break end
        local ok, nxt = pcall(GKM.Physics.GetStateAtTime, state, timestamp + nextTime, world, scratch)
        if not ok or type(nxt) ~= "table" or not GKVec(nxt.Position) then break end
        local point = nxt.Position
        local depth = (point - goal):Dot(forward)
        if previousDepth > 0 and depth <= 0 then
            local span = previousDepth - depth
            local alpha = span > GKCfg.tiny and previousDepth / span or 0
            local crossing = previous:Lerp(point, alpha)
            local lateral = (crossing - goal):Dot(right)
            local height = crossing.Y - goal.Y
            if math.abs(lateral) <= width and height <= GKCfg.ownCrossingHeight then
                return crossing, timestamp + nextTime - (nextTime - t) * (1 - alpha)
            end
            return nil
        end
        if nxt.Mode == "Resting" then break end
        previous = point
        previousDepth = depth
        t = nextTime
    end
    return nil
end

local function GKMatchOwner()
    local ok, owner = pcall(GKM.Renderer.GetOwnedUserId)
    if not ok then return false, nil end
    if type(GKM.Renderer.GetMatchBallId)=="function" and type(GKM.Renderer.GetMainMatchOwnerUserId)=="function" then
        local gotId,id=pcall(GKM.Renderer.GetMatchBallId)
        if gotId and id~=nil and id~=0 then
            local gotMain,main=pcall(GKM.Renderer.GetMainMatchOwnerUserId)
            if gotMain and (main==nil or type(main)=="number") then owner=main end
        end
    end
    if owner==0 then owner=nil end
    return true,owner
end

-- Resolve human and match-bot owners consistently. Some bot IDs are not
-- returned by Actors.GetByUserId even though their model is present.
KEY.gkResolveActorCharacter=function(owner)
 if type(owner)~="number" or owner==0 then return nil,nil end
 local actors=GKM.Actors
 if type(actors)=="table" and type(actors.GetByUserId)=="function" and type(actors.GetCharacter)=="function" then
  local ok,actor=pcall(actors.GetByUserId,owner)
  if ok and actor then
   local got,character=pcall(actors.GetCharacter,actor)
   if got and character and character.Parent then return character,actor end
  end
 end
 if owner>0 then
  local ok,actor=pcall(Players.GetPlayerByUserId,Players,owner)
  if ok and actor and actor.Character and actor.Character.Parent then return actor.Character,actor end
 elseif KEY.matchNPCs then
  local ok,models=pcall(KEY.matchNPCs)
  if ok and type(models)=="table" then
   for _,model in ipairs(models) do
    local found,id=pcall(model.GetAttribute,model,"UserId")
    if found and id==owner and model.Parent then return model,model end
   end
  end
 end
 return nil,nil
end

local function GKMatchBallPosition()
    local hasMatch=false
    if type(GKM.Renderer.GetMatchBallId)=="function" then
        local ok,id=pcall(GKM.Renderer.GetMatchBallId)
        hasMatch=ok and id~=nil and id~=0
    end
    if hasMatch and type(GKM.Renderer.GetMainMatchPosition)=="function" then
        local ok,position=pcall(GKM.Renderer.GetMainMatchPosition)
        if ok and GKVec(position) then return true,position end
    end
    local ok,position=pcall(GKM.Renderer.GetPosition)
    return ok and GKVec(position),position
end

local function GKMatchMovementState()
    if type(GKM.Renderer.GetMatchBallId)=="function" and type(GKM.Renderer.GetAuthoritativeMovementStateById)=="function" then
        local ok,id=pcall(GKM.Renderer.GetMatchBallId)
        if ok and id~=nil and id~=0 then
            local got,state,world=pcall(GKM.Renderer.GetAuthoritativeMovementStateById,id)
            if got and type(state)=="table" and not world and type(GKM.Renderer.GetMatchBoundaryWorld)=="function" then
                local gotWorld,matchWorld=pcall(GKM.Renderer.GetMatchBoundaryWorld)
                if gotWorld then world=matchWorld end
            end
            if got and type(state)=="table" and GKVec(state.Position) and GKVec(state.Velocity) and world then
                return true,state,world
            end
        end
    end
    return pcall(GKM.Renderer.GetAuthoritativeMovementState)
end

-- A projected crossing must be inside the opening, not the surrounding wall.
local function GKInsideGoalOpening(context,position)
 if not context or not context.goal or not GKVec(position) then return false end
 local relative=position-context.goal.Position
 if math.abs(relative:Dot(context.right))>GKGoalHalfWidth(context)+0.5 then return false end
 local size=context.goal.Size
 if GKVec(size) then
  local halfHeight=math.max(1,size.Y*0.5)
  if position.Y>context.goal.Position.Y+halfHeight+0.5
   or position.Y<context.goal.Position.Y-halfHeight-1 then return false end
 end
 return true
end

-- A wall fake is not a save target.  The goal itself is allowed to be hit,
-- but any other collidable part between the ball and the projected crossing
-- invalidates that crossing until a fresh physics sample confirms it.
local function GKWallOnlyPath(context,from,to,char)
 if not context or not GKVec(from) or not GKVec(to) then return false end
 local delta=to-from
 if delta.Magnitude<1 then return false end
 local exclusions=table.clone(GKExclusions(char or IS_LocalPlayer.Character))
 local hit=nil
 -- A floor contact is part of a bouncing shot, not a wall obstruction. Cast
 -- again without that floor so a real wall behind it can still be detected.
 for _=1,4 do
  GK_RP.FilterDescendantsInstances=exclusions
  hit=IS_Workspace:Raycast(from,delta,GK_RP)
  if not hit or not GKHitBlocks(hit) then return false end
  if not GKVec(hit.Normal) or hit.Normal.Y<0.6 then break end
  table.insert(exclusions,hit.Instance)
  hit=nil
 end
 if not hit then return false end
 local goal=context.goal
 if goal then
  local isGoal=hit.Instance==goal
  if not isGoal then
   local ok,result=pcall(hit.Instance.IsDescendantOf,hit.Instance,goal)
   isGoal=ok and result==true
  end
  if isGoal then return false end
 end
 return true
end

-- Mark a side-wall shot across the bounce; the keeper may continue normal
-- positioning but its save paths should not commit a dive for this flight.
KEY.gkUpdateWallShot=function(context,owner,ownerKnown,char)
 if not context or not context.goal or not ownerKnown then return end
 if owner~=nil and owner~=0 then
  GKS.wallShotUntil=nil;GKS.wallShotSample=nil;GKS.wallConfirmed=nil;GKS.wallProximityUntil=nil;GKS.groundBounceUntil=nil
  return
 end
 local now=os.clock()
 if now>=(GKS.wallShotUntil or 0) then GKS.wallConfirmed=nil end
 local ok,state,world=GKMatchMovementState()
 if not ok or type(state)~="table" or not GKVec(state.Position) or not GKVec(state.Velocity) then return end
 local pos,velocity=state.Position,GKFlat(state.Velocity)
 local fullVelocity=state.Velocity
 local liveOk,livePos=GKMatchBallPosition()
 if liveOk and GKVec(livePos) then pos=livePos end
 local function nearSide(point)
  local offset=GKFlat(point-context.goal.Position)
  return offset.Magnitude<=50 and math.abs(offset:Dot(context.right))>=GKGoalHalfWidth(context)*0.65
 end
 local function groundBounce(a,b)
  return GKVec(a) and GKVec(b) and a.Y < -1 and b.Y > 0.5
 end
 local function changed(a,b,point)
  return GKVec(a) and GKVec(b) and not groundBounce(a,b)
   and GKFlat(a).Magnitude>=4 and GKFlat(b).Magnitude>=4
   and GKFlat(a).Unit:Dot(GKFlat(b).Unit)<0.5 and nearSide(point)
 end
 local previous=GKS.wallShotSample
 GKS.wallShotSample={position=pos,velocity=fullVelocity,time=now}
 if previous and now-previous.time<=0.35 and groundBounce(previous.velocity,fullVelocity) then
  -- Release a provisional wall classification when the ball actually hits
  -- the ground; a bouncing shot remains eligible for the normal save paths.
  -- A floor bounce clears only provisional predictions. If an actual wall
  -- was observed, a later floor bounce is still the same wall-shot flight.
  if not GKS.wallConfirmed then GKS.wallShotUntil=nil end
  GKS.groundBounceUntil=now+0.18
 end
 if previous and now-previous.time<=0.35 and now<(GKS.wallProximityUntil or 0)
  and (changed(previous.velocity,fullVelocity,pos) or changed(previous.velocity,fullVelocity,previous.position)) then
  -- A reversal is only a wall rebound when a real wall was just observed.
  -- Crosses, player contacts and curved shots can also change direction.
  GKS.wallConfirmed=true
  GKS.wallShotUntil=now+1.0
 end
 if now<(GKS.groundBounceUntil or 0) or GKS.wallConfirmed
  or now<(GKS.nextWallShotScan or 0) then return end
 GKS.nextWallShotScan=now+0.04
 if nearSide(pos) and velocity.Magnitude>5 then
  GK_RP.FilterDescendantsInstances=GKExclusions(char)
  local hit=IS_Workspace:Raycast(pos,velocity*0.35,GK_RP)
  local goalPart=hit and hit.Instance==context.goal
  if hit and not goalPart then
   local belongs,result=pcall(hit.Instance.IsDescendantOf,hit.Instance,context.goal)
   goalPart=belongs and result==true
  end
  if hit and GKHitBlocks(hit) and GKVec(hit.Normal) and math.abs(hit.Normal.Y)<0.5
   and not goalPart then
   -- Raycasting ahead is a prediction, not proof of contact. Hold only
   -- briefly and resample; a fresh shot or ground bounce can clear it.
   GKS.wallProximityUntil=now+0.35
   GKS.wallShotUntil=now+0.12
   return
  end
 end
 -- No wall on the current path: discard a stale prediction immediately.
 GKS.wallShotUntil=nil
end

-- Keep long shots in the positioning phase until they enter our half.
KEY.gkShotTooFar=function(char,root,context,position)
 if not root or not context or not context.goal or not GKVec(position) then return true end
  if GKFlat(position-root.Position).Magnitude>(GKCfg.farShotDistance or 34) then return true end
 local ok,other=pcall(opposingGoal,char)
 if ok and GKVec(other) then
  local axis=GKFlat(other-context.goal.Position)
  if axis.Magnitude>10 and GKFlat(position-context.goal.Position):Dot(axis.Unit)>axis.Magnitude*0.5 then return true end
 end
 return false
end

-- Re-read the actual ball immediately before a shot dive. A stale flight
-- prediction can survive a player contact, a stop, or a sharp deflection.
KEY.gkShotStillLive=function(frame)
 if os.clock()<(GKS.wallShotUntil or 0) then return false end
 local okOwner,owner=GKMatchOwner()
 if not okOwner or (owner~=nil and owner~=0) then return false end
 local ok,state=GKMatchMovementState()
 if ok and type(state)=="table" then
  if state.Mode=="Resting" then return false end
  if GKVec(state.Velocity) then
   local v=GKFlat(state.Velocity)
   if v.Magnitude<0.35 then return false end
   local old=frame and frame.state and frame.state.Velocity
   if GKVec(old) then
    local bouncedOnGround=old.Y < -1 and state.Velocity.Y > 0.5
    old=GKFlat(old)
    if not bouncedOnGround and old.Magnitude>5 and v.Unit:Dot(old.Unit)<0.35 then return false end
   end
  end
 end
 return true
end

-- A potential blocker matters only between the live ball and the keeper.
KEY.gkBlockerInFront=function(ahead,keeperAhead)
 return keeperAhead>0 and ahead>2.5 and ahead<keeperAhead-0.5
end
-- Briefly wait when a player is about to intercept; resample before diving.
KEY.gkWaitForBlock=function(frame,urgent)
 if not frame or not frame.state or not GKVec(frame.state.Position) or not GKVec(frame.state.Velocity)
  or type(GKS.blockerProvider)~="function" then return false end
 local ok,actors=pcall(GKS.blockerProvider,frame.character,frame.root)
 if not ok or type(actors)~="table" then return false end
 local position,velocity=frame.state.Position,frame.state.Velocity
 local live,latest=GKMatchMovementState()
 if live and type(latest)=="table" and GKVec(latest.Position) and GKVec(latest.Velocity) then
  position,velocity=latest.Position,latest.Velocity
 end
 local earliest=nil
 local flatVelocity=GKFlat(velocity)
 if flatVelocity.Magnitude<1 then return false end
 local direction=flatVelocity.Unit
 if not frame.root or not GKVec(frame.root.Position) then return false end
 local keeperAhead=GKFlat(frame.root.Position-position):Dot(direction)
 local shotOwner=(os.clock()-(GKS.lastShotAt or 0)<2) and GKS.lastShotOwner or nil
 local shooterCharacter=nil
 if shotOwner then
  shooterCharacter=KEY.gkResolveActorCharacter(shotOwner)
 end
 for _,actor in ipairs(actors) do
  local ahead=GKVec(actor.pos) and GKFlat(actor.pos-position):Dot(direction) or -1
  if actor.opponent and actor.character~=frame.character and actor.character~=shooterCharacter
   and GKVec(actor.pos) and KEY.gkBlockerInFront(ahead,keeperAhead) then
   local personVelocity=GKVec(actor.flatVel) and GKFlat(actor.flatVel) or Vector3.zero
   local offset=GKFlat(position-actor.pos)
   local relative=GKFlat(velocity)-personVelocity
   local speed2=relative:Dot(relative)
   local t=speed2>0.01 and -offset:Dot(relative)/speed2 or -1
   if t>=0 and t<=0.42 and (offset+relative*t).Magnitude<2.8
    and math.abs(position.Y+velocity.Y*t-actor.pos.Y)<4.0 then
    earliest=not earliest and t or math.min(earliest,t)
   end
  end
 end
 if not earliest then GKS.liveBlockKey=nil;GKS.liveBlockAt=nil;return false end
 local key=frame.flightKey or "loose"
 local now=os.clock()
 if GKS.liveBlockKey~=key or not GKS.liveBlockAt then GKS.liveBlockKey=key;GKS.liveBlockAt=now end
 local wait=math.min(urgent and 0.05 or 0.12,math.max(0.025,earliest+0.02))
 return now-GKS.liveBlockAt<wait
end

local function GKSnapshot(char, root, hum)
    local readClock = os.clock()
    local okOwner, owner = GKMatchOwner()
    if not okOwner or owner ~= nil then return nil end
    local okState, state, world = GKMatchMovementState()
    if not okState or not state or not world then return nil end
    if not GKVec(state.Position) or not GKVec(state.Velocity) then return nil end
    local sourceTrajectory = GKTrajectory(state)
    local context = GKContext(root, state)
    if not context then return nil end
    if state.VolleyUserId then
        local depth = (state.Position - context.goal.Position):Dot(context.forward)
        -- A distant volley travelling toward goal still needs live prediction.
        -- Away-moving volleys retain the old distance guard.
        local towardGoal=GKFlat(state.Velocity):Dot(context.forward)<-2
        if depth > GKCfg.volleyAllowDepth and not towardGoal then return nil end
    end
    local okClock, timestamp = pcall(GKM.Clock.GetSmoothedServerTime)
    if not okClock or not GKNum(timestamp) then return nil end
    if GKNum(state.UpdatedAt) then
        if state.UpdatedAt > timestamp + GKCfg.stateFutureTolerance then return nil end
        timestamp = math.max(timestamp, state.UpdatedAt)
    end
    local okCurrent, current = pcall(GKM.Physics.GetStateAtTime, state, timestamp, world, {})
    if not okCurrent or type(current) ~= "table" or not GKVec(current.Position) then return nil end
    local radius = current.Radius or GKM.Physics.BallRadius
    if not GKNum(radius) or radius <= 0 then return nil end

    local position, crossingTime
    local ownGoalsOff = false
    if context.team and state.BlockedGoalTeamName == context.team
        and type(GKM.Match.AreOwnGoalsEnabled) == "function" then
        local okOwn, enabled = pcall(GKM.Match.AreOwnGoalsEnabled)
        ownGoalsOff = okOwn and enabled == false
    end
    if not ownGoalsOff then
        local okCross, p, t = pcall(GKM.Prediction.GetGoalCrossing, current, world, context.goal,
            timestamp, GKM.Prediction.Constants.GoalCrossingMaximumPredictionSeconds)
        if okCross then
            position, crossingTime = p, t
        end
    end
    if position ~= nil and (not GKVec(position) or not GKNum(crossingTime)) then return nil end

    local ballDepth = (current.Position - context.goal.Position):Dot(context.forward)
    if ballDepth > 0 and ballDepth <= GKCfg.ownCrossingPreferDepth then
        local ownPosition, ownTime = GKOwnCrossing(current, world, context, timestamp)
        if ownPosition then
            local ownEta = ownTime - timestamp
            local gameEta = (position and GKNum(crossingTime)) and (crossingTime - timestamp) or nil
            if not position
                or (gameEta and ownEta <= GKCfg.diveWindow and ownEta < gameEta - GKCfg.ownCrossingLead) then
                position, crossingTime = ownPosition, ownTime
            end
        end
    end

    if position == nil then
        local depth = (current.Position - context.goal.Position):Dot(context.forward)
        local approach = current.Velocity:Dot(context.forward)
        if depth > GKCfg.half and depth <= GKCfg.approachMaxDepth and approach < -GKCfg.approachSpeed then
            local eta = depth / -approach
            local lateral = (current.Position - context.goal.Position):Dot(context.right)
                + (current.Velocity - context.forward * approach):Dot(context.right) * eta
            local width = GKGoalHalfWidth(context) + GKCfg.approachMargin
            if eta <= GKCfg.diveWindow and math.abs(lateral) <= width then
                local okFuture,future=pcall(GKM.Physics.GetStateAtTime,current,timestamp+eta,world,{})
                if okFuture and type(future)=="table" and GKVec(future.Position) then
                    position=future.Position
                else
                    position=current.Position+current.Velocity*eta
                        -Vector3.new(0,0.5*IS_Workspace.Gravity*eta*eta,0)
                end
                crossingTime = timestamp + eta
            end
        end
    end

    -- Do not send wall- or crossbar-bound balls into the save planner.
    if position and (not GKInsideGoalOpening(context,position)
        or GKWallOnlyPath(context,current.Position,position,char)) then
        position,crossingTime=nil,nil
    end

    local okFloor, floorY = pcall(GKM.Grounding.GetStandingY, hum, root)
    if not okFloor or not GKNum(floorY) then floorY = root.Position.Y end
    local jumpSpeed = hum.UseJumpPower and hum.JumpPower
        or math.sqrt(math.max(0, 2 * IS_Workspace.Gravity * hum.JumpHeight))
    if not GKNum(jumpSpeed) then jumpSpeed = 0 end
    local okStateH, humState = pcall(GKM.Controllers.GetHumanoidState, char, hum)
    local okLanded, landed = pcall(GKM.Controllers.IsLanded, char, hum)
    local okVel, locomotion = pcall(GKM.Controllers.GetLocomotionVelocity, char, hum)
    local movementVelocity = okVel and GKVec(locomotion) and GKFlat(locomotion) or Vector3.zero
    local okBall, ballId = pcall(GKM.Renderer.GetMatchBallId)

    return {
        character = char, root = root, humanoid = hum,
        rootCF = root.CFrame, velocity = root.AssemblyLinearVelocity,
        movementVelocity = movementVelocity,
        floorY = floorY, landed = okLanded and landed == true,
        airborne = okStateH and (humState == Enum.HumanoidStateType.Jumping or humState == Enum.HumanoidStateType.Freefall),
        jumpSpeed = jumpSpeed, gravity = IS_Workspace.Gravity,
        state = current, world = world, at = timestamp, readClock = readClock,
        sourceTrajectory = sourceTrajectory,
        context = context, radius = radius,
        ballId = okBall and ballId or nil,
        flightKey = tostring(okBall and ballId) .. ":" .. tostring(state.ActionId or state.StartedAt),
        goalPosition = position, goalTime = crossingTime,
        eta = position and GKNum(crossingTime) and (crossingTime - timestamp) or nil,
    }
end

local function GKPlannerDeadline(f, plan)
    local anchor = f.plannerAnchor or f.readClock
    local hz = GKNum(f.eta) and f.eta <= GKCfg.urgentWindow and GKCfg.urgentRate or GKCfg.planRate
    local deadline = anchor + 1 / hz
    if plan and plan.kind == "DIVE" and GKNum(plan.delay) and plan.delay > 0 then
        deadline = math.min(deadline, f.readClock + plan.delay)
    end
    return deadline
end

local function GKSampleFlight(f, horizon)
    local points = { { t = 0, p = f.state.Position } }
    if not GKNum(horizon) or horizon <= 0 then return points end
    local step = GKCfg.sampleStep
    if f.eta and f.eta <= GKCfg.urgentWindow then step = math.min(step, GKCfg.urgentSampleStep) end
    local a, b, state = {}, {}, f.state
    local settled = false
    local t = 0
    while t < horizon - GKCfg.tinyTime do
        t = math.min(horizon, t + step)
        if not settled then
            local out = state == a and b or a
            local ok, next = pcall(GKM.Physics.GetStateAtTime, state, f.at + t, f.world, out)
            if not ok or type(next) ~= "table" or not GKVec(next.Position) then break end
            state = next
            if state.Mode == "Resting" and type(GKM.Physics.IsStateSettled) == "function" then
                local okSettled, value = pcall(GKM.Physics.IsStateSettled, state, f.world)
                settled = okSettled and value == true
            end
        end
        points[#points + 1] = { t = t, p = state.Position }
    end
    return points
end

-- Off-wall shots can change direction before the normal goal-crossing
-- snapshot sees them.  Sample the authoritative flight ahead of time and
-- treat a sharp horizontal velocity reversal as a wall rebound, then aim at
-- the new crossing instead of waiting for the ball to arrive there.
local function GKWallReboundDive(char,root,hum,context)
 if not context or not context.goal or GKS.controller or GKInputActive()
  or GKBlocked(char,root) or os.clock()<(GKS.nextActionAt or 0) then return false end
 local okOwner,owner=GKMatchOwner()
 if not okOwner or owner~=nil then return false end
 local ok,state,world=GKMatchMovementState()
 if not ok or type(state)~="table" or not world or not GKVec(state.Position) or not GKVec(state.Velocity) then return false end
 local okClock,at=pcall(GKM.Clock.GetSmoothedServerTime)
 if not okClock or not GKNum(at) then at=os.clock() end
 local previous=state
 local previousVelocity=GKFlat(state.Velocity)
 local bounceState,bounceTime=nil,nil
 local step=0.035
 local t=step
 while t<=1.05 do
  local okNext,nextState=pcall(GKM.Physics.GetStateAtTime,state,at+t,world,{})
  if not okNext or type(nextState)~="table" or not GKVec(nextState.Position) or not GKVec(nextState.Velocity) then break end
  local currentVelocity=GKFlat(nextState.Velocity)
  if previousVelocity.Magnitude>5 and currentVelocity.Magnitude>5 then
   local reversal=previousVelocity.Unit:Dot(currentVelocity.Unit)<0.35
   local sideBefore=previousVelocity:Dot(context.right)
   local sideAfter=currentVelocity:Dot(context.right)
   local wallSide=math.abs(sideBefore)>3 and sideBefore*sideAfter<0
   if reversal and wallSide then bounceState,bounceTime=nextState,t;break end
  end
  previous=nextState
  previousVelocity=currentVelocity
  t=t+step
 end
 if not bounceState then return false end
 local okCross,crossing,crossTime=pcall(GKM.Prediction.GetGoalCrossing,bounceState,world,context.goal,
  at+bounceTime,GKM.Prediction.Constants.GoalCrossingMaximumPredictionSeconds)
 if not okCross or not GKVec(crossing) or not GKNum(crossTime) then return false end
 if not GKInsideGoalOpening(context,crossing) then return false end
 if GKWallOnlyPath(context,bounceState.Position,crossing,char) then return false end
 local eta=(crossTime-at)
 local distance=GKFlat(bounceState.Position-root.Position).Magnitude
 if bounceTime<GKCfg.wallJumpDelay then return false end
 if eta<=0 or eta>1.20 or distance>42 then return false end
 local relative=crossing-root.Position
 if math.abs(relative:Dot(context.right))>GKGoalHalfWidth(context)+5 then return false end
 -- A rebound above the keeper is a jump cue, not a reason to side-dive.
 -- Leave low or ordinary off-wall shots to the normal save planner so its
 -- usual facing and dive choice remain in control.
 local height=bounceState.Position.Y-root.Position.Y
 local lateralNow=math.abs(GKFlat(bounceState.Position-root.Position):Dot(context.right))
 if height<1.35 or height>11 or lateralNow>7.5 then return false end
 local flatToCross=GKFlat(crossing-root.Position).Magnitude
 local usableSpeed=math.clamp(GKMoveSpeedEstimate(char,root),8,GKCfg.wallReachSpeedCap)
 if flatToCross>8+usableSpeed*eta then return false end
 if eta<GKCfg.wallJumpMinEta and flatToCross>8 then return false end
 if GKS.jump and GKS.jump.airborne then
  GKS.reboundPending={time=os.clock(),position=bounceState.Position,velocity=bounceState.Velocity}
  return false
 end
 return GKJumpNow(char,root,hum,"WALL_HIGH:"..tostring(state.ActionId or at))
end

local function GKLandingTime(f)
    if not f.airborne then return 0 end
    local height = math.max(0, f.rootCF.Position.Y - f.floorY)
    local velocity = f.velocity.Y
    if f.gravity > 0 then
        local speed = math.sqrt(velocity * velocity + 2 * f.gravity * height)
        if velocity < 0 then
            return 2 * height / math.max(speed - velocity, GKCfg.landingEpsilon)
        end
        return (velocity + speed) / f.gravity
    end
    return velocity < 0 and height / -velocity or math.huge
end

local function GKNaturalRoot(f, t)
    local dy = 0
    if not f.landed then
        dy = math.max(f.floorY - f.rootCF.Position.Y, f.velocity.Y * t - GKCfg.half * f.gravity * t * t)
    end
    return f.rootCF + f.movementVelocity * t + Vector3.new(0, dy, 0)
end

local function GKJumpedRoot(f, t, queueDelay)
    local elapsed = math.max(0, t - queueDelay)
    local rise = math.max(0, f.jumpSpeed * elapsed - GKCfg.half * f.gravity * elapsed * elapsed)
    return f.rootCF + f.movementVelocity * t + Vector3.new(0, rise, 0)
end

local function GKDiveRoot(f, plan, t)
    local elapsed = math.max(0, t - plan.delay)
    local assist = plan.assist
    local distance = GKM.Dive.Constants.Distance + (assist and assist.ExtraDistance or 0)
    local scale = assist and assist.TravelScale or 1
    local vertical = assist and assist.InitialVerticalVelocity or GKM.Dive.Constants.InitialVerticalVelocity
    local gravity = assist and assist.Gravity or GKM.Dive.Constants.GravityStudsPerSecondSquared
    local direction = plan.direction
    if assist and assist.YawRadians ~= 0 then
        direction = GKM.Dive.RotateFlatDirection(direction, assist.YawRadians)
    end
    local okTravel, travel = pcall(GKM.Dive.GetTravel, elapsed * scale, distance)
    if not okTravel or not GKNum(travel) then travel = 0 end
    local rise = math.max(f.floorY - plan.origin.Position.Y, vertical * elapsed + GKCfg.half * gravity * elapsed * elapsed)
    return plan.origin + direction * travel + Vector3.new(0, rise, 0)
end

local function GKRootAt(f, plan, t)
    if plan.kind == "HOLD" then return GKNaturalRoot(f, t) end
    if plan.kind == "JUMP" then return GKJumpedRoot(f, t, plan.queueDelay) end
    return GKDiveRoot(f, plan, t)
end

local function GKPaddedBox(source, amount)
    return {
        Size = source.Size + Vector3.new(amount, amount, amount),
        CFrameOffset = source.CFrameOffset,
        Shape = source.Shape,
    }
end

local function GKReceiveBox(f, plan, airborne)
    if plan.kind == "HOLD" then
        local source = airborne and GKM.Hitboxes.AirReceive or GKM.Hitboxes.Receive
        local ok, box = pcall(GKM.Hitboxes.ExtendToFeet, source, f.humanoid, f.root)
        if ok and type(box) == "table" then return box end
        return source
    end
    if plan.kind == "JUMP" then
        return GKPaddedBox(GKM.Hitboxes.AirReceive, f.radius * 2)
    end
    local padding = math.max(GKM.Contacts.Constants.ContactPadding or GKCfg.contactPaddingFloor, f.radius * 2)
    return GKPaddedBox(GKM.Hitboxes.AirReceive, padding)
end

local function GKDiveBounds(f, plan)
    local box = GKM.Hitboxes.AirReceive
    local padding = GKM.Contacts.Constants.ContactPadding or GKCfg.contactPaddingFloor
    if not box or not GKVec(box.Size) or box.Size.X <= 0 or box.Size.Y <= 0 or box.Size.Z <= 0
        or typeof(box.CFrameOffset) ~= "CFrame" or not GKVec(box.CFrameOffset.Position)
        or typeof(plan.origin) ~= "CFrame" or not GKVec(plan.origin.Position)
        or not GKNum(f.radius) or f.radius <= 0 then
        return nil, nil
    end
    padding = math.max(GKCfg.contactPaddingFloor, padding, f.radius * 2)
    local half = (box.Size + Vector3.new(padding, padding, padding)) * GKCfg.half
    local basis = plan.origin * box.CFrameOffset
    local right, up, look = basis.RightVector, basis.UpVector, basis.LookVector
    local offset = plan.origin:VectorToWorldSpace(box.CFrameOffset.Position)
    if not GKVec(right) or not GKVec(up) or not GKVec(look) or not GKVec(offset) then
        return nil, nil
    end
    local p = plan.origin.Position
    local margin = GKCfg.boundsMargin + math.max(math.abs(p.X), math.abs(p.Y), math.abs(p.Z)) * GKCfg.boundsCoordScale
    local extent = Vector3.new(
        math.abs(right.X) * half.X + math.abs(up.X) * half.Y + math.abs(look.X) * half.Z + margin,
        math.abs(right.Y) * half.X + math.abs(up.Y) * half.Y + math.abs(look.Y) * half.Z + margin,
        math.abs(right.Z) * half.X + math.abs(up.Z) * half.Y + math.abs(look.Z) * half.Z + margin)
    if not GKVec(extent) then return nil, nil end
    return offset, extent
end

local function GKInspect(f, plan, points, requireContact)
    local isDive = plan.kind == "DIVE" or plan.kind == "JUMP_DIVE"
    local first = isDive and plan.delay or (plan.kind == "JUMP" and plan.queueDelay + GKCfg.sampleStep or 0)
    local last = math.min(f.eta - GKCfg.goalBuffer,
        isDive and (plan.delay + GKM.Dive.Constants.HitboxCurveSeconds) or GKCfg.diveWindow)
    if plan.kind == "JUMP" and f.gravity > 0 and f.jumpSpeed > 0 then
        last = math.min(last, plan.queueDelay + 2 * f.jumpSpeed / f.gravity)
    end
    if last <= first then return nil end

    local landingAt = plan.kind == "HOLD" and GKLandingTime(f) or 0
    local airBox = landingAt > 0 and GKReceiveBox(f, plan, true) or nil
    local groundBox = GKReceiveBox(f, plan, false)
    local contact, nearest, deepest = nil, math.huge, 0
    local prevRoot, prevTime
    local options = isDive and { BallRadius = f.radius } or nil
    local boundOffset, boundExtent
    if isDive then
        boundOffset, boundExtent = GKDiveBounds(f, plan)
    end

    for i = 2, #points do
        local left, right = points[i - 1], points[i]
        if right.t > first and left.t < last then
            local t0 = math.max(first, left.t)
            local stop = math.min(last, right.t)
            while t0 < stop do
                local airborne = airBox ~= nil and t0 < landingAt
                local t1 = airborne and math.min(stop, landingAt) or stop
                local box = airborne and airBox or groundBox
                local width = right.t - left.t
                local p0 = left.p:Lerp(right.p, (t0 - left.t) / width)
                local p1 = left.p:Lerp(right.p, (t1 - left.t) / width)
                local r0 = prevTime == t0 and prevRoot or GKRootAt(f, plan, t0)
                local r1 = GKRootAt(f, plan, t1)
                prevRoot, prevTime = r1, t1

                local relativeHeight = p1.Y - r1.Position.Y
                local relativeEnd
                local measureMiss = true
                if boundExtent and boundOffset then
                    relativeEnd = p1 - r1.Position - boundOffset
                    local dx = math.max(math.abs(relativeEnd.X) - boundExtent.X, 0)
                    local dy = math.max(math.abs(relativeEnd.Y) - boundExtent.Y, 0)
                    local dz = math.max(math.abs(relativeEnd.Z) - boundExtent.Z, 0)
                    local threshold = math.max(nearest, GKCfg.tiny)
                    measureMiss = not (dx * dx + dy * dy + dz * dz > threshold * threshold)
                end

                if measureMiss and (not isDive or relativeHeight <= GKM.Dive.Constants.MaximumSaveHeight) then
                    local okMiss, miss, localPoint = pcall(GKM.Hitboxes.GetMissVector, r1 * box.CFrameOffset, box, p1)
                    if okMiss and GKVec(miss) then
                        nearest = math.min(nearest, miss.Magnitude)
                        if miss.Magnitude < GKCfg.tiny and GKVec(localPoint) then
                            local h = box.Size * GKCfg.half
                            local radial = math.sqrt((localPoint.X / h.X) ^ 2 + (localPoint.Z / h.Z) ^ 2)
                            deepest = math.max(deepest, 1 - math.max(radial, math.abs(localPoint.Y / h.Y)))
                        end
                    end
                end

                local alpha
                if isDive then
                    local possible = not contact or t0 < contact
                    if possible and boundExtent and boundOffset and relativeEnd then
                        local a = p0 - r0.Position - boundOffset
                        local b, h = relativeEnd, boundExtent
                        possible = not (
                            (a.X > h.X and b.X > h.X) or (a.X < -h.X and b.X < -h.X)
                            or (a.Y > h.Y and b.Y > h.Y) or (a.Y < -h.Y and b.Y < -h.Y)
                            or (a.Z > h.Z and b.Z > h.Z) or (a.Z < -h.Z and b.Z < -h.Z))
                    end
                    if possible and options then
                        options.StartRootCFrame = r0
                        options.EndRootCFrame = r1
                        local okHit, hit = pcall(GKM.Contacts.FindDiveSaveContact, IS_LocalPlayer, p0, p1, options)
                        if okHit and type(hit) == "table" then alpha = hit.Alpha end
                    end
                else
                    local okAlpha, value = pcall(GKM.Hitboxes.GetSegmentEnterAlpha,
                        { CFrame = r1 }, box, p0 + r1.Position - r0.Position, p1)
                    if okAlpha then alpha = value end
                end
                if GKNum(alpha) and alpha >= 0 and alpha <= 1 then
                    local time = t0 + (t1 - t0) * alpha
                    if (not airborne or time < landingAt)
                        and time < f.eta - GKCfg.goalBuffer - GKCfg.tinyTime then
                        contact = contact and math.min(contact, time) or time
                        nearest = 0
                    end
                end
                t0 = t1
            end
        end
        if right.t >= last then break end
    end
    if requireContact and not contact then return nil end
    if nearest == math.huge then return nil end
    return { time = contact, miss = nearest, clearance = math.max(0, deepest) }
end

-- A save may go sideways or toward the field, but never back into the net.
local function GKSafeDiveDirection(direction,context)
 local flat=GKFlat(direction)
 if flat.Magnitude<0.01 then return context.forward end
 flat=flat.Unit
 if flat:Dot(context.forward)>=-0.05 then return flat end
 local side=flat:Dot(context.right)
 if math.abs(side)>0.05 then
  -- Preserve a small fieldward component on diagonal/far saves. A pure
  -- lateral command is what makes slow side shots miss by diving past them.
  return GKUnit(context.forward*0.22 + context.right*side, context.forward)
 end
 return context.forward
end

local function GKDirections(f)
    local filter = GKCfg.diveFilter
    local result
    if filter == "front" then
        result = { "forward" }
    elseif filter == "leftOnly" then
        result = { "left", "leftForward" }
    elseif filter == "rightOnly" then
        result = { "right", "rightForward" }
    elseif filter == "sides" then
        result = { "left", "right", "leftForward", "rightForward" }
    else
        result = { "forward", "left", "right", "leftForward", "rightForward" }
    end
    return result
end

local function GKMakeDive(f, kind, delay, name)
    local token = GK_DirectionToken[name] or name
    local basis = CFrame.lookAt(f.rootCF.Position, f.rootCF.Position + f.context.forward)
    local choice = GKM.Dive.GetDirectionChoiceByName(token)
    local origin = kind == "JUMP_DIVE" and GKJumpedRoot(f, delay, GKS.queueEstimate)
        or GKNaturalRoot(f, delay)
    return {
        kind = kind, delay = delay, name = name, token = token, choice = choice,
        direction = GKM.Dive.GetWorldDirection(choice, basis, f.context.forward),
        origin = origin, basis = basis, queueDelay = GKS.queueEstimate,
    }
end

local function GKPrepareAssist(f, plan)
    local ok, assist = pcall(GKM.Assist.GetAssist, f.state, f.world,
        { CFrame = plan.origin, Position = plan.origin.Position },
        plan.direction, f.at + plan.delay)
    if not ok or type(assist) ~= "table" then return nil end
    assist = table.clone(assist)
    if plan.kind == "DIVE" and plan.delay == 0 then
        pcall(GKM.Assist.DropBlockedLaunchYaw, f.root, plan.direction, assist)
    end
    return assist
end

local function GKCost(plan, hit)
    if plan.kind == "HOLD" then return GKCfg.costHold end
    local cost = plan.kind == "JUMP_DIVE" and GKCfg.costJumpDive
        or (plan.kind == "JUMP" and GKCfg.costJump or GKCfg.costDive)
    if plan.name == "back" or plan.name == "leftBack" or plan.name == "rightBack" then
        cost = cost + GKCfg.costRearPenalty
    end
    return cost + plan.delay * GKCfg.costDelayWeight
        - (hit.clearance or 0) * GKCfg.costClearanceWeight
        + hit.time * GKCfg.costTimeWeight
end

local function GKEvaluateDive(f, kind, delay, name, points, prepared, allowAssist)
    local base = prepared or GKMakeDive(f, kind, delay, name)
    base.useAssist = false
    local hit
    if prepared then
        hit = base.rawContact
        base.rawContact = nil
        if hit and not hit.time then hit = nil end
    else
        hit = GKInspect(f, base, points, true)
    end
    local best
    if hit then
        base.contact = hit
        base.score = GKCost(base, hit)
        best = base
    end
    if allowAssist == false then return best end
    local assist = GKPrepareAssist(f, base)
    if assist then
        local corrected = table.clone(base)
        corrected.assist = assist
        corrected.useAssist = true
        local correctedHit = GKInspect(f, corrected, points, true)
        if correctedHit then
            corrected.contact = correctedHit
            corrected.score = GKCost(corrected, correctedHit)
            if not best or corrected.score < best.score - GKCfg.assistImproveMargin then best = corrected end
        end
    end
    return best
end

local function GKChoose(candidates)
    table.sort(candidates, function(a, b)
        if a.score ~= b.score then return a.score < b.score end
        if a.contact.time ~= b.contact.time then return a.contact.time < b.contact.time end
        return tostring(a.name or a.kind) < tostring(b.name or b.kind)
    end)
    return candidates[1]
end

local function GKPlan(f)
    local began = os.clock()
    GKS.lastBallHeight = f.state.Position.Y - f.rootCF.Position.Y
    GKS.lastLateralGap = math.abs((f.state.Position - f.rootCF.Position):Dot(f.context.right))

    local urgent = GKNum(f.eta) and f.eta <= GKCfg.urgentWindow
    local budget = math.max(GKCfg.planBudgetFloor, f.eta * GKCfg.planBudgetFraction)
    local allowAssist = not (urgent and GKCfg.urgentSkipAssist)
    local delayedCap = urgent and math.min(GKCfg.delayedCap, GKCfg.urgentDelayedCap) or GKCfg.delayedCap
    local function spent() return os.clock() - began end

    local horizon = math.min(GKCfg.diveWindow, f.eta - GKCfg.goalBuffer)
    if horizon <= GKCfg.tiny then return nil end
    local points = GKSampleFlight(f, horizon)

    local function refine(plan)
        if not GKCfg.refineWinnerAssist or allowAssist then return plan end
        if not plan or plan.kind ~= "DIVE" or plan.useAssist then return plan end
        local assist = GKPrepareAssist(f, plan)
        if not assist then return plan end
        local corrected = table.clone(plan)
        corrected.assist = assist
        corrected.useAssist = true
        local hit = GKInspect(f, corrected, points, true)
        if hit and (hit.clearance or 0) > (plan.contact.clearance or 0) then
            corrected.contact = hit
            corrected.score = GKCost(corrected, hit)
            return corrected
        end
        return plan
    end

    local hold = { kind = "HOLD", delay = 0 }
    local holdFrame = f
    if GKS.moveOwned then
        holdFrame = table.clone(f)
        holdFrame.movementVelocity = Vector3.zero
    end
    local holdRaw = GKInspect(holdFrame, hold, points, false)
    if holdRaw and holdRaw.time and (holdRaw.clearance or 0) >= GKCfg.holdMinClearance then
        hold.contact = holdRaw
        hold.score = GKCost(hold, holdRaw)
        return hold
    end

    if GKS.jump and not GKCfg.jumpDive then return nil end

    local candidates = {}
    local function chooseShotPlan(list)
        local target = GKVec(f.goalPosition) and f.goalPosition or f.state.Position
        local sideGap = (target - f.root.Position):Dot(f.context.right)
        if math.abs(sideGap) >= 2.5 then
            local sidePlans = {}
            for _,candidate in ipairs(list) do
                if candidate.direction and candidate.contact and candidate.contact.time
                    and math.abs(candidate.direction:Dot(f.context.forward)) <= 0.35
                    and candidate.direction:Dot(f.context.right)*sideGap > 0 then
                    sidePlans[#sidePlans+1]=candidate
                end
            end
            if #sidePlans>0 then return GKChoose(sidePlans) end
        end
        return GKChoose(list)
    end
    local jumpAvailable = GKCfg.highJumps and not GKS.jump and f.landed
        and os.clock() >= GKS.nextJumpAt and f.jumpSpeed > 0
        and GKS.lastBallHeight >= GKCfg.jumpMinHeight
        and GKS.lastLateralGap <= GKCfg.jumpMaxLateral
    if jumpAvailable then
        local jump = { kind = "JUMP", delay = 0, queueDelay = GKS.queueEstimate }
        local raw = GKInspect(f, jump, points, false)
        if raw and raw.time then
            jump.contact = raw
            jump.score = GKCost(jump, raw)
            candidates[#candidates + 1] = jump
        end
    end

    local directions = GKDirections(f)
    local rescue = {}
    for _, name in ipairs(directions) do
        local probe = GKMakeDive(f, "DIVE", 0, name)
        local raw = GKInspect(f, probe, points, false)
        if raw then rescue[#rescue + 1] = { name = name, miss = raw.miss } end
        probe.rawContact = raw
        local plan = GKEvaluateDive(f, "DIVE", 0, name, points, probe, allowAssist)
        if plan then candidates[#candidates + 1] = plan end
    end
    if #candidates > 0 then return refine(chooseShotPlan(candidates)) end

    if GKCfg.assistRescue and not allowAssist and #rescue > 0 then
        table.sort(rescue, function(a, b) return a.miss < b.miss end)
        local limit = math.min(GKCfg.assistRescueCount, #rescue)
        for index = 1, limit do
            if spent() > budget then break end
            local plan = GKEvaluateDive(f, "DIVE", 0, rescue[index].name, points, nil, true)
            if plan then candidates[#candidates + 1] = plan end
        end
        if #candidates > 0 then return chooseShotPlan(candidates) end
    end

    if spent() > budget then return nil end

    local possible = {}
    local function consider(kind, delay, name)
        if delay >= horizon - GKCfg.delayCandidateEpsilon then return end
        local plan = GKMakeDive(f, kind, delay, name)
        local raw = GKInspect(f, plan, points, false)
        if raw then
            plan.rawMiss = raw.miss
            plan.rawContact = raw
            possible[#possible + 1] = plan
        end
    end
    for _, name in ipairs(directions) do
        for _, delay in ipairs(GKCfg.delayCandidates) do
            consider("DIVE", delay, name)
        end
        if jumpAvailable and GKCfg.jumpDive then
            for _, age in ipairs(GKCfg.jumpDiveAges) do
                consider("JUMP_DIVE", GKS.queueEstimate + age, name)
            end
        end
    end
    table.sort(possible, function(a, b)
        local av = a.rawMiss + (a.kind == "JUMP_DIVE" and GKCfg.sortJumpDivePenalty or 0) + a.delay * GKCfg.sortDelayWeight
        local bv = b.rawMiss + (b.kind == "JUMP_DIVE" and GKCfg.sortJumpDivePenalty or 0) + b.delay * GKCfg.sortDelayWeight
        if av ~= bv then return av < bv end
        return a.name < b.name
    end)

    local checked = 0
    for _, candidate in ipairs(possible) do
        if checked >= delayedCap or spent() > budget then break end
        checked += 1
        local plan = GKEvaluateDive(f, candidate.kind, candidate.delay, candidate.name, points, candidate, allowAssist)
        if plan then candidates[#candidates + 1] = plan end
    end

    if #candidates > 0 then return refine(chooseShotPlan(candidates)) end
    return nil
end

local function GKConfirmHold(f)
    local fresh = GKSnapshot(f.character, f.root, f.humanoid)
    if not fresh or not fresh.eta or fresh.eta <= 0
        or fresh.flightKey ~= f.flightKey
        or fresh.context.goal ~= f.context.goal then
        GKS.lastFrame = nil
        GKS.nextPlanAt = 0
        return false
    end
    if GKBlocked(fresh.character, fresh.root) then return false end
    local horizon = math.min(GKCfg.diveWindow, fresh.eta - GKCfg.goalBuffer)
    local hit
    if horizon > GKCfg.tiny then
        hit = GKInspect(fresh, { kind = "HOLD", delay = 0 }, GKSampleFlight(fresh, horizon), true)
    end
    if not hit or (hit.clearance or 0) < GKCfg.holdMinClearance then
        GKS.lastFrame = nil
        GKS.nextPlanAt = 0
        return false
    end
    fresh.plannerAnchor = os.clock()
    GKS.lastFrame = fresh
    GKS.nextPlanAt = math.min(GKS.nextPlanAt, GKPlannerDeadline(fresh, { kind = "HOLD" }))
    return true
end

local function GKPathBlocked(from, delta, exclusions)
    if delta.Magnitude <= GKCfg.divePathMin then return false end
    return not GKPathFree(from, delta, exclusions)
end

-- Select the side the ball crosses next to the keeper, rather than the
-- ball's current forward-biased position. Leave central and high shots alone.
KEY.gkClosePassSide=function(root,context,position,velocity)
 if not root or not context or not GKVec(position) or not GKVec(velocity) then return nil end
 if position.Y>root.Position.Y+4 or position.Y<root.Position.Y-5 then return nil end
 local offset=GKFlat(position-root.Position)
 local depth=offset:Dot(context.forward)
 if depth< -0.5 or depth>22 then return nil end
 local motion=GKFlat(velocity)
 local closing=-motion:Dot(context.forward)
 local t=closing>0.35 and math.clamp(depth/closing,0,0.8) or 0
 local lateral=offset:Dot(context.right)+motion:Dot(context.right)*t
 if math.abs(lateral)<1.2 or math.abs(lateral)>math.max(8,GKGoalHalfWidth(context)) then return nil end
 return lateral>0 and 1 or -1
end

local function GKRequestDive(f, plan, force)
    if plan.kind ~= "DIVE" or plan.delay ~= 0 then return false end
    if os.clock() - f.readClock > GKCfg.plannerSampleMaxAge then return false end
    if os.clock() < GKS.nextActionAt then return false end
    if GKBlocked(f.character, f.root) then return false end
    if GKS.controller then return false end
    if GKS.jump then
        if GKS.jump.airborne then
            if os.clock() - (GKS.jump.launched or 0) < GKCfg.airborneDiveBlock then return false end
        else
            GKReleaseJump()
        end
    end
    if GKS.moveOwned then GKStopMove() end

    local fresh = GKSnapshot(f.character, f.root, f.humanoid)
    if fresh and not GKSameTrajectory(f.sourceTrajectory, fresh.sourceTrajectory) then
        GKNoteReplan()
        return false
    end
    if not fresh or not fresh.eta then return false end
    if not fresh.state or not GKVec(fresh.state.Position)
        or KEY.gkShotTooFar(fresh.character,fresh.root,fresh.context,fresh.state.Position)
        or not KEY.gkShotStillLive(fresh) or KEY.gkWaitForBlock(fresh) then return false end
    if fresh.flightKey ~= f.flightKey or fresh.context.goal ~= f.context.goal then return false end

    local originalDiveName=plan.name
    local diveName=originalDiveName
    if diveName=="forward" and fresh.state then
        local side=KEY.gkClosePassSide(fresh.root,fresh.context,fresh.state.Position,fresh.state.Velocity)
        if side then diveName=side>0 and "right" or "left" end
    end
    if diveName=="leftForward" then diveName="left"
    elseif diveName=="rightForward" then diveName="right" end
    local commit = GKMakeDive(fresh, "DIVE", 0, diveName)
    if commit.direction:Dot(fresh.context.forward)<-0.05 then return false end
    if plan.useAssist then commit.assist = GKPrepareAssist(fresh, commit) end

    local hit
    -- Even emergency forward dives need a live predicted ball contact;
    -- otherwise let the keeper keep positioning instead of committing early.
    if not force or diveName == "forward" then
        local horizon = math.min(GKM.Dive.Constants.HitboxCurveSeconds, fresh.eta - GKCfg.goalBuffer)
        if horizon <= GKCfg.tiny then return false end
        local flight = GKSampleFlight(fresh, horizon)
        hit = GKInspect(fresh, commit, flight, true)
        if not hit and commit.assist then
            commit.assist = nil
            hit = GKInspect(fresh, commit, flight, true)
        end
        if not hit and diveName~=originalDiveName then
            -- Keep a validated original save available when the preferred
            -- side dive cannot actually reach this particular trajectory.
            local fallbackName=originalDiveName
            if fallbackName=="leftForward" then fallbackName="left"
            elseif fallbackName=="rightForward" then fallbackName="right" end
            local fallback=GKMakeDive(fresh,"DIVE",0,fallbackName)
            if fallback.direction:Dot(fresh.context.forward)>=-0.05 then
                local fallbackHit=GKInspect(fresh,fallback,flight,true)
                if fallbackHit then commit,hit=fallback,fallbackHit end
            end
        end
        if not hit then return false end
    end

    local exclusions = GKExclusions(fresh.character)
    local contactTime = hit and hit.time or GKCfg.diveContactFloor
    local targetCF = GKDiveRoot(fresh, commit, contactTime)
    if not force and fresh.eta > GKCfg.diveBypassEta
        and GKFlat(fresh.state.Position - fresh.root.Position).Magnitude > GKCfg.diveBypassRange
        and GKPathBlocked(fresh.root.Position, targetCF.Position - fresh.root.Position, exclusions) then
        local side = GKDetourSide(fresh.root, fresh.context, exclusions)
        if side then
            GKS.pushSide = side
            GKS.pushUntil = os.clock() + IS_Tune.ObstaclePush
        end
        return false
    end

    GKS.leaseId = GKS.leaseId + 1
    local lockName = "IS_AutoGK." .. tostring(GKS.leaseId)
    GKS.nextActionAt = os.clock() + GKM.Dive.Constants.RepeatDelaySeconds

    local sentAttempted = false
    local ok = pcall(function()
        GKS.lockName = lockName
        GKS.lockHeld = true
        GKM.Movement.LockMovement(lockName)
        local controller = GKM.Dive.Run(fresh.root, fresh.humanoid, commit.choice,
            function() return commit.basis end,
            {
                Assist = commit.assist,
                StartedAt = fresh.at,
                Finish = function() GKFinishMotion(false) end,
            })
        assert(controller, "Dive controller refused")
        GKS.controller = controller
        local motion = GKM.Dive.GetMotionSample(fresh.root)
        assert(motion, "No motion sample")
        local command = GKM.Actions.GoalkeeperDive({
            AimDirection = commit.direction,
            DirectionName = commit.token,
            DiveMotion = motion,
            ShotTime = fresh.at,
        })
        sentAttempted = true
        local sent = GKM.Protocol.Send(command)
        assert(GKNum(sent) and command.ActionId == sent, "Sender returned unexpected id")
        GKS.pending = { id = sent, ballId = fresh.ballId }
        pcall(GKM.Presentation.Play, fresh.character, commit.token, fresh.at)
    end)

    if not ok then
        GKFinishMotion(true)
        GKS.pending = nil
        -- Only a local setup failure is safe to retry immediately. A send
        -- attempt may have reached the server even when its reply failed.
        if not sentAttempted then GKS.nextActionAt = os.clock() + 0.06 end
        return false
    end
    GKReleaseJump()
    return true
end

local function GKEmergencyDive(f)
    if not f.eta or f.eta > GKCfg.emergencyEta then return false end
    local offset = GKFlat(f.state.Position - f.root.Position)
    local forwardGap = offset:Dot(f.context.forward)
    local sideGap = offset:Dot(f.context.right)
    local sideThreat = math.abs(sideGap) > math.max(1.0,math.abs(forwardGap)*0.75)
    local maxRange = sideThreat and (GKCfg.emergencySideRange or GKCfg.emergencyRange) or GKCfg.emergencyRange
    if offset.Magnitude > maxRange or offset.Magnitude <= GKCfg.tiny then return false end
    -- A carrier pinned to the exact side of the goal is still a live threat;
    -- allow the side dive only while they are at the mouth, never from depth.
    if sideThreat and math.abs(forwardGap) > (GKCfg.emergencySideDepth or 5) then return false end
    if forwardGap < -0.75 then return false end
    local box = GKM.Hitboxes.AirReceive
    if box and GKVec(box.Size) then
        local height = f.state.Position.Y - f.root.Position.Y
        if height > box.Size.Y + GKCfg.emergencyHeightMargin then return false end
    end
    local forward = forwardGap
    local side = sideGap
    local name
    if math.abs(side) > 1.0 or math.abs(side) > math.abs(forward) then
        name = side > 0 and "right" or "left"
    else
        name = forward > 0 and "forward" or (side >= 0 and "right" or "left")
    end
    return GKRequestDive(f, GKMakeDive(f, "DIVE", 0, name), true)
end

local function GKRequestJump(f, plan)
    if not GKCfg.highJumps or f.jumpSpeed <= 0 then return false end
    if plan.kind == "JUMP_DIVE" and not GKCfg.jumpDive then return false end
    if GKS.jump or os.clock() < GKS.nextJumpAt or not f.landed then return false end
    if GKBlocked(f.character, f.root) then return false end
    if GKS.moveOwned then
        GKStopMove()
        GKS.nextPlanAt = 0
    end
    local fresh = GKSnapshot(f.character, f.root, f.humanoid)
    if fresh and not GKSameTrajectory(f.sourceTrajectory, fresh.sourceTrajectory) then
        GKNoteReplan()
        return false
    end
    if fresh then
        if not fresh.eta or fresh.eta <= 0 or fresh.flightKey ~= f.flightKey
            or fresh.context.goal ~= f.context.goal
            or not fresh.landed or fresh.jumpSpeed <= 0 then
            return false
        end
        local recheck
        if plan.kind == "JUMP_DIVE" then
            recheck = GKMakeDive(fresh, "JUMP_DIVE", plan.delay, plan.name)
            if plan.useAssist then recheck.assist = GKPrepareAssist(fresh, recheck) end
        else
            recheck = { kind = "JUMP", delay = 0, queueDelay = GKS.queueEstimate }
        end
        local horizon = math.min(GKCfg.diveWindow, fresh.eta - GKCfg.goalBuffer)
        if horizon <= GKCfg.tiny then return false end
        if not GKInspect(fresh, recheck, GKSampleFlight(fresh, horizon), true) then return false end
        f = fresh
        f.plannerAnchor = os.clock()
    end
    local ok, requested = pcall(GKM.Movement.Jump)
    if not ok or not requested then
        GKS.nextJumpAt = os.clock() + 0.06
        pcall(GKM.Movement.ReleaseJump)
        return false
    end
    GKS.nextJumpAt = os.clock() + GKCfg.jumpCooldown
    GKS.jump = {
        requested = os.clock(), initialY = f.root.Position.Y,
        character = f.character, root = f.root, flightKey = f.flightKey,
    }
    return true
end

local function GKUpdateJump(char, root, hum)
    local j = GKS.jump
    if not j then return end
    if j.character ~= char or not root.Parent then
        GKReleaseJump()
        return
    end
    local okLanded, landed = pcall(GKM.Controllers.IsLanded, char, hum)
    if root.AssemblyLinearVelocity.Y > GKCfg.jumpVelocityMin
        and root.Position.Y > j.initialY + GKCfg.jumpTakeoffRise
        and not (okLanded and landed) then
        if not j.airborne then
            local delay = math.clamp(os.clock() - j.requested, GKCfg.jumpTakeoffDelayMin, GKCfg.jumpTakeoffDelayMax)
            GKS.queueEstimate = GKS.queueEstimate * GKCfg.jumpQueueBlend + delay * GKCfg.jumpQueueNew
            j.launched = os.clock()
            j.airborne = true
            -- Re-open the planner immediately after takeoff.  Without this
            -- reset a jump could consume the old plan and leave the keeper
            -- airborne without handing the save back to the dive planner.
            GKS.lastFrame = nil
            GKS.nextPlanAt = 0
        end
        pcall(GKM.Movement.ReleaseJump)
    elseif not j.airborne and os.clock() - j.requested > GKCfg.jumpRequestTimeout then
        GKReleaseJump()
        GKS.nextJumpAt = os.clock() + 0.06
    elseif j.airborne and okLanded and landed then
        GKS.jump = nil
        GKS.lastFrame = nil
        GKS.nextPlanAt = 0
    end
end

local function GKCarrier(root, context)
    local okOwner, owner = GKMatchOwner()
    if not okOwner or not GKNum(owner) or owner == IS_LocalPlayer.UserId then return nil end
    local target,actor=KEY.gkResolveActorCharacter(owner)
    if not target or not actor or not target.Parent then return nil end
    local hum = IS_Humanoid(target)
    local targetRoot = IS_Root(target)
    if not hum or not targetRoot or hum.Health <= 0 then return nil end
    local okKeeper, keeper = pcall(GKM.Match.IsGoalkeeperCharacter, target)
    if okKeeper and keeper then return nil end
    if context.mode ~= "PRACTICE" then
        local okMine, mine = pcall(GKM.Teams.GetActorTeamName, IS_LocalPlayer)
        local okTheirs, theirs = pcall(GKM.Teams.GetActorTeamName, actor)
        if (not okMine or mine==nil) and IS_LocalPlayer.Character then mine=teamName(IS_LocalPlayer.Character) end
        if (not okTheirs or theirs==nil) and KEY.npcTeam then theirs=KEY.npcTeam(target) end
        if mine==nil or theirs==nil or mine==theirs then return nil end
    end
    local okPos, position = pcall(GKM.Motion.GetPosition, target)
    local okVel, velocity = pcall(GKM.Motion.GetVelocity, target)
    local okBall, ballPosition = GKMatchBallPosition()
    if not okPos or not GKVec(position) then return nil end
    if not okVel or not GKVec(velocity) then velocity = Vector3.zero end
    if not okBall or not GKVec(ballPosition) then return nil end
    if (ballPosition - position).Magnitude > GKCfg.carrierBallGap then return nil end
    local okLanded, landed = pcall(GKM.Controllers.IsLanded, target, hum)
    local okFloor, floorY = pcall(GKM.Grounding.GetStandingY, hum, targetRoot)
    if not okFloor or not GKNum(floorY) then floorY = targetRoot.Position.Y end
    return {
        owner = owner, target = target, root = targetRoot, humanoid = hum,
        position = position, velocity = velocity, ball = ballPosition,
        landed = okLanded and landed == true,
        floorY = floorY, halfWidth = GKGoalHalfWidth(context),
    }
end

local function GKCarrierBallAt(carrier, t)
    local linear = carrier.ball + carrier.velocity * t
    local y = linear.Y - GKCfg.half * IS_Workspace.Gravity * t * t
    if GKNum(carrier.floorY) and y < carrier.floorY then y = carrier.floorY end
    return Vector3.new(linear.X, y, linear.Z)
end

-- Only supporting attackers near both our goal and the ball affect multi-player cover.
KEY.gkSupportThreatRange=KEY.gkSupportThreatRange or 30
local function GKSupportThreat(context,carrier,enemy)
 if not context or not context.goal or not carrier or not GKVec(carrier.ball)
  or not enemy or enemy.opponent==false or enemy.keeper or enemy.character==carrier.target or not GKVec(enemy.pos) then return false end
 local rel=enemy.pos-context.goal.Position
 local depth=rel:Dot(context.forward)
 -- Only count a nearby teammate of the carrier as a second immediate threat.
 -- The separate ball-cover distance remains unchanged.
 local supportRange=math.min(KEY.gkSupportThreatRange or 30,8)
 return depth>=0 and GKFlat(rel).Magnitude<=supportRange
  and GKFlat(enemy.pos-carrier.ball).Magnitude<=9
end
-- Balance coverage with a second attacking option instead of hugging a post.
local function GKSecondThreat(context,carrier,root)
 if type(GKS.threatProvider)~="function" then return nil end
 local ok,threats=pcall(GKS.threatProvider,IS_LocalPlayer.Character,root)
 if not ok or type(threats)~="table" then return nil end
 local best,bestGap=nil,math.huge
 for _,enemy in ipairs(threats) do
  if GKSupportThreat(context,carrier,enemy) then
   local gap=GKFlat(enemy.pos-carrier.ball).Magnitude
   if gap<bestGap then best,bestGap=enemy,gap end
  end
 end
 return best,threats
end
-- Stay in front of the goal model instead of backing into its depth.
local function GKFrontDepth(context)
 local size=context and context.goal and context.goal.Size
 local thickness=10
 if GKVec(size) then thickness=math.min(size.X,size.Z) end
 return math.clamp(thickness*0.5+2.5,6,12)
end
-- Use observed horizontal running speed when available; never assume the server accepted a boost.
local function GKMoveSpeedEstimate(character,root)
 local now=os.clock()
 local hum=character and IS_Humanoid(character)
 local fallback=math.clamp(hum and tonumber(hum.WalkSpeed) or 16,8,64)
 if root and GKVec(root.AssemblyLinearVelocity) and not GKS.controller then
  local speed=GKFlat(root.AssemblyLinearVelocity).Magnitude
  if speed>=8 and speed<=64 then GKS.speedSample={character=character,speed=speed,time=now} end
 end
 local sample=GKS.speedSample
 if sample and sample.character==character and now-sample.time<=1.5 then return sample.speed end
 return fallback
end
-- Find a plausible pass lane the keeper could reach, without leaving the box.
-- This is only a pre-positioning estimate; an actual shot still uses saves.
local function GKPassLaneCover(context,carrier,root,threats)
 if type(threats)~="table" or not GKVec(carrier.ball) then return nil end
 local origin=carrier.ball
 local width=GKGoalHalfWidth(context)
 local minDepth=GKFrontDepth(context)
 local ballDepth=(origin-context.goal.Position):Dot(context.forward)
 local maxDepth=math.min(GKCfg.boxDepth-3,GKCfg.homeDepth+4,math.max(minDepth,ballDepth-2))
 local walkSpeed=GKMoveSpeedEstimate(IS_LocalPlayer.Character,root)
 local best,bestScore=nil,math.huge
 for _,enemy in ipairs(threats) do
  if GKSupportThreat(context,carrier,enemy) then
   local velocity=GKVec(enemy.flatVel) and GKFlat(enemy.flatVel) or Vector3.zero
   if velocity.Magnitude>24 then velocity=velocity.Unit*24 end
   local destination=enemy.pos+velocity*0.2
   local lane=GKFlat(destination-origin)
   local length=lane.Magnitude
   if length>=6 and length<=55 then
    local along=math.clamp(GKFlat(root.Position-origin):Dot(lane.Unit),length*0.12,length*0.88)
    local point=origin+lane.Unit*along
    local rel=point-context.goal.Position
    local depth=rel:Dot(context.forward)
    local side=rel:Dot(context.right)
    if depth>=minDepth-2 and depth<=GKCfg.boxDepth and math.abs(side)<=width+4 then
     local gap=GKFlat(point-root.Position).Magnitude
     local passTime=along/55
     local reachable=8.5+math.min(walkSpeed*(passTime+0.12),24)
     if gap<=reachable then
      local nextDepth=math.clamp(depth,minDepth,maxDepth)
      local nextSide=math.clamp(side*0.65,-width*0.25,width*0.25)
      local candidate=context.goal.Position+context.forward*nextDepth+context.right*nextSide
      local score=gap-reachable*0.25+math.abs(nextSide)*0.12
      if score<bestScore then best,bestScore=candidate,score end
     end
    end
   end
  end
 end
 return best
end

-- Ball-only cover: do not shift based on other attackers or predicted pass lanes.
local function GKBalancedCover(context,carrier,root,target)
 if not target then return nil end
 local rel=target-context.goal.Position
 local width=GKGoalHalfWidth(context)
 -- Cover stays near the goal instead of creeping forward as the attacker
 -- approaches. Actual rushes and loose-ball chases use their own logic.
 local front=GKFrontDepth(context)
 local depth=math.clamp(rel:Dot(context.forward),front,math.max(front,(GKCfg.homeDepth or 8)+1))
 local ballSide=(carrier.ball-context.goal.Position):Dot(context.right)
 -- Small deviations remain central; a genuinely wide ball earns a measured
 -- lean toward its side, bounded well inside the posts.
 local lateral=0
 local ballGap=GKFlat(carrier.ball-root.Position).Magnitude
 local second=type(GKS.threatProvider)=="function" and GKSecondThreat(context,carrier,root)
 -- In a nearby two-on-one, give the ball carrier more weight. Keep the
 -- existing one-on-one cover and its threat range unchanged.
 local threshold=second and 0.20 or 0.30
 local weight=second and 0.75 or 0.45
 local limit=second and 0.50 or 0.48
 if math.abs(ballSide)>width*threshold and ballGap<=(KEY.gkSupportThreatRange or 30) then
  lateral=math.clamp(ballSide*weight,-width*limit,width*limit)
 end
 return context.goal.Position+context.forward*depth+context.right*lateral
end
local function GKCoverTarget(context, carrier, root)
    local lead = GKFlat(carrier.velocity) * GKCfg.coverLead
    if lead.Magnitude > GKCfg.coverLeadCap then lead = lead.Unit * GKCfg.coverLeadCap end
    local aimBall = carrier.ball + lead
    local offset = aimBall - context.goal.Position
    local depthAhead = offset:Dot(context.forward)
    local lateral = offset:Dot(context.right)
    local width = GKGoalHalfWidth(context)
    GKS.coverPressing = false
    local wideness = math.clamp(math.abs(lateral) / math.max(width, 1), 0, 1)
    local lean = math.clamp((wideness - GKCfg.wideThreshold) / math.max(GKCfg.wideRamp, 0.01), 0, 1) * GKCfg.wideLean
    local keeperGap = GKFlat(aimBall - root.Position).Magnitude
    local safe = GKBarricadeDepth(context)
    -- Keep a close one-on-one anchored to the goal center unless a second
    -- real attacker requires normal two-player coverage.
    if keeperGap <= GKCfg.closeOneVOneRange then
        local hasSecond = type(GKS.threatProvider) == "function" and GKSecondThreat(context, carrier, root)
        if not hasSecond then
            GKS.coverPressing = false
            local centerDepth = math.clamp(GKCfg.closeOneVOneDepth, GKCfg.coverMinGap, GKCfg.boxDepth - 1)
            local side=0
            if math.abs(lateral)>width*0.30 then
                side=math.clamp(lateral*0.45,-width*0.48,width*0.48)
            end
            return context.goal.Position + context.forward * centerDepth + context.right * side
        end
    end
    if depthAhead <= GKCfg.coverMinGap then return nil end
    if depthAhead > GKCfg.coverRange or math.abs(lateral) > width + GKCfg.coverWideMargin then
        return context.goal.Position+context.forward*math.max(GKFrontDepth(context),GKCfg.homeDepth)
    end
    if keeperGap <= GKCfg.pressRange then
        local idle = GKFlat(carrier.velocity).Magnitude < GKCfg.idleSpeed
        local gap = idle and GKCfg.idlePressGap or GKCfg.pressGap
        local press = aimBall - context.forward * gap
        local rel = press - context.goal.Position
        local limit = math.max(GKCfg.half, width - GKCfg.pressSideInset)
        local d = math.clamp(rel:Dot(context.forward), 1, GKCfg.pressDepthCap)
        d = math.max(d, math.min(safe, d + GKCfg.safeDepthPushCap))
        local s = math.clamp(rel:Dot(context.right), -limit, limit)
        GKS.coverPressing = true
        local target=context.goal.Position + context.forward * d + context.right * s
        return GKBalancedCover(context,carrier,root,target)
    end
    local near = depthAhead <= GKCfg.closeDepth
    local reach = math.min(GKCfg.comeOutMax, depthAhead - GKCfg.coverMinGap)
    local stand
    if near then
        stand = reach
    else
        local centrality = math.clamp(1 - math.abs(lateral) / (width + GKCfg.centralityWidthPad), 0, 1)
        stand = GKCfg.comeOutMin + (reach - GKCfg.comeOutMin) * centrality
    end
    stand = math.clamp(stand, GKCfg.comeOutMin, reach)
    if lean > 0 then
        stand = math.max(GKCfg.half, stand + (GKCfg.wideDepthCap - stand) * lean)
    end
    stand = math.max(stand, math.min(safe, stand + GKCfg.safeDepthPushCap))
    if stand <= 1 then return nil end
    local toLeft = Vector3.new(-width - lateral, 0, -depthAhead)
    local toRight = Vector3.new(width - lateral, 0, -depthAhead)
    local bisector = toLeft.Unit + toRight.Unit
    if math.abs(bisector.Z) < GKCfg.tiny then return nil end
    local shift = lateral + (stand - depthAhead) * bisector.X / bisector.Z
    local distanceFactor = math.clamp(GKCfg.rushRange / math.max(depthAhead, 1), GKCfg.farLateralFloor, 1)
    shift = shift * GKCfg.lateralCommit * distanceFactor
    local limit = math.max(GKCfg.half, width - GKCfg.coverSideInset)
    if lean > 0 then
        local nearPost = math.clamp(lateral, -limit, limit)
        shift = shift + (nearPost - shift) * lean
    end
    local currentSide = (root.Position - context.goal.Position):Dot(context.right)
    local drift = near and GKCfg.closeDrift or GKCfg.idleDrift
    shift = math.clamp(math.clamp(shift, currentSide - drift, currentSide + drift), -limit, limit)
    return GKBalancedCover(context,carrier,root,context.goal.Position + context.forward * stand + context.right * shift)
end

local function GKPositionSpeedFactor(f,requested,threat,escaping)
 if threat or escaping then return requested end
 local observed=GKMoveSpeedEstimate(f.character,f.root)
 local limit=math.clamp(16/math.max(observed,16),0.25,0.55)
 return math.min(requested,limit)
end
local function GKPositionBrakeDistance(root,errorVector,threat,escaping)
 if threat or escaping or not root or not GKVec(root.AssemblyLinearVelocity)
  or not GKVec(errorVector) or errorVector.Magnitude<0.01 then return 0 end
 local approach=GKFlat(root.AssemblyLinearVelocity):Dot(errorVector.Unit)
 return math.clamp(approach*0.13,0,4)
end
local function GKPosition(f, dt)
    if not GKS.allowPositioning or not GKCfg.positionAssist then
        GKStopMove()
        return
    end
    if GKS.jump or GKS.controller then return end
    if GKCfg.manualFirst and GKInputActive() then
        GKS.manualMoveUntil = os.clock() + GKCfg.manualGrace
        GKS.posActive = false
        GKStopMove()
        return
    end
    if os.clock() < GKS.manualMoveUntil then
        GKStopMove()
        return
    end
    local frameAge = os.clock() - f.readClock
    if not f.gapHold and frameAge >= GKCfg.stateGapGrace then
        GKStopMove()
        return
    end
    if not f.gapHold and frameAge >= GKCfg.frameAge then return end
    if GKBlocked(f.character, f.root) then return end
    local okLanded, landed = pcall(GKM.Controllers.IsLanded, f.character, f.humanoid)
    if not okLanded or not landed then return end

    local context = f.context
    local exclusions = GKExclusions(f.character)

    local goal = context.goal.Position
    local halfWidth = math.max(GKCfg.half, GKGoalHalfWidth(context) - GKCfg.halfWidthInset)
    local remaining = f.eta and (f.eta - math.max(0, os.clock() - f.readClock)) or nil
    local threat = remaining ~= nil and remaining > 0 and f.goalPosition ~= nil
    local coverage = f.coverTarget ~= nil
    local urgent = threat and remaining <= GKCfg.lateRemaining
    if not urgent then halfWidth = math.max(GKCfg.half, math.min(halfWidth - 2, GKGoalHalfWidth(context)*0.50)) end

    local safe = 0
    if not urgent then
        -- A distant barricade should not make routine cover run far out.
        local coverLimit=math.max(GKFrontDepth(context),(GKCfg.homeDepth or 8)+1)
        safe = math.min(GKBarricadeDepth(context),coverLimit)
    end

    if coverage and not GKCfg.preShotCover then
        GKStopMove()
        return
    end
    if f.eta and not threat and not coverage then
        GKStopMove()
        return
    end

    local keeperDepth = (f.root.Position - goal):Dot(context.forward)
    local escaping = safe > 0 and keeperDepth < safe - 0.4

    local target, key
    if escaping then
        local lateral = math.clamp((f.root.Position - goal):Dot(context.right), -halfWidth, halfWidth)
        target = goal + context.forward * safe + context.right * lateral
        key = "ESCAPE:" .. tostring(context.goal)
    elseif coverage then
        target = f.coverTarget
        key = "COVER:" .. tostring(context.goal) .. ":" .. tostring(f.coverOwner)
    else
        local depth = GKCfg.homeDepth
        local lateral
        if threat then
            local crossing = (f.goalPosition - goal):Dot(context.right)
            local current = (f.root.Position - goal):Dot(context.right)
            lateral = math.clamp(crossing, current - GKCfg.lateralStep, current + GKCfg.lateralStep)
            if f.state.Position.Y - f.root.Position.Y > GKCfg.highBallHeight then
                depth = math.max(GKCfg.highBallDepthMin, depth - GKCfg.highBallDepthDrop)
            end
        else
            local ballOffset = f.state.Position - goal
            local ballDepth = ballOffset:Dot(context.forward)
            if ballDepth > 0 then
                depth = math.clamp(GKCfg.closeDepthFloor + ballDepth * GKCfg.closeDepthScale,
                    GKCfg.closeDepthFloor, GKCfg.homeDepth)
            end
            lateral = ballOffset:Dot(context.right) * depth / math.max(depth, ballDepth)
            if math.abs(ballOffset:Dot(context.right))<=GKGoalHalfWidth(context)*0.40 then lateral=0 end
        end
        if safe > 0 then
            depth = math.max(depth, math.min(safe, depth + GKCfg.safeDepthPushCap))
        end
        lateral = math.clamp(lateral, -halfWidth, halfWidth)
        target = goal + context.forward * depth + context.right * lateral
        key = "SHOT:" .. tostring(context.goal) .. ":" .. f.flightKey
    end

    -- Correct normal positioning toward the field side of the goal frame.
    local targetDepth=(target-goal):Dot(context.forward)
    local frontDepth=GKFrontDepth(context)
    if targetDepth<frontDepth then target=target+context.forward*(frontDepth-targetDepth) end
    if not urgent and not escaping then
        target = GKClampTarget(f.root, target, exclusions)
    end

    if GKS.posKey ~= key then
        GKS.posKey = key
        GKS.posTarget = target
    elseif GKFlat(target - GKS.posTarget).Magnitude > GKCfg.targetDeadzone then
        local response = coverage and GKCfg.coverTargetResponse or GKCfg.targetResponse
        local alpha = threat and remaining < GKCfg.urgentAlphaRemaining and 1
            or (1 - math.exp(-math.clamp(dt, 0, GKCfg.dtClamp) / response))
        GKS.posTarget = GKS.posTarget:Lerp(target, alpha)
    end

    local errorVector = GKFlat(GKS.posTarget - f.root.Position)
    local distance = errorVector.Magnitude
    local deadzone = coverage and GKCfg.coverDeadzone
        or (threat and GKCfg.threatDeadzone or GKCfg.moveDeadzone)
    local braking=GKPositionBrakeDistance(f.root,errorVector,threat,escaping)
    if distance <= deadzone+braking then
        if GKS.moveOwned then GKStopMove() end
        GKS.posActive = false
        GKS.lastPosFrame = f
        return
    end
    GKS.posActive = true

    local depthError = errorVector:Dot(context.forward)
    local sideError = errorVector:Dot(context.right)

    local vector = errorVector
    local recovering = false
    if not escaping and not threat and depthError < -GKCfg.recoverDepth then
        vector = context.forward * depthError + context.right * sideError * GKCfg.recoverSideScale
        recovering = true
    elseif threat and remaining and remaining <= GKCfg.lateRemaining then
        vector = context.right * sideError + context.forward * depthError * GKCfg.lateDepthScale
    end
    if vector.Magnitude < GKCfg.vectorMinMagnitude then
        vector = errorVector
    end

    local ramp = escaping and GKCfg.escapeRamp or (recovering and GKCfg.recoverRamp or GKCfg.moveRamp)
    local speedFactor = math.clamp((distance - deadzone) / ramp, 0, 1)
    speedFactor = GKCfg.minMoveFactor + (1 - GKCfg.minMoveFactor) * speedFactor
    if distance < GKCfg.softStopDistance then
        speedFactor = speedFactor * (distance / GKCfg.softStopDistance)
    end
    speedFactor = math.clamp(speedFactor * (1 + math.sin(os.clock() * GKCfg.gaitRate) * GKCfg.gaitAmount), 0, 1)
    speedFactor = GKPositionSpeedFactor(f,speedFactor,threat,escaping)

    local direction = vector.Unit
    local previous = GKS.moveOwned
    if previous and previous.Magnitude > GKCfg.moveMinMagnitude then
        local oldDirection = previous.Unit
        if oldDirection:Dot(direction) >= GKCfg.turnResetDot then
            local alpha = 1 - math.exp(-math.clamp(dt, 0, GKCfg.dtClamp) / GKCfg.moveResponse)
            local turned = oldDirection:Lerp(direction, alpha)
            if turned.Magnitude > GKCfg.tiny then direction = turned.Unit end
        end
    end

    if not urgent and not escaping then
        local probeLength = math.min(distance, GKCfg.coverProbeDistance)
        local probeOrigin = f.root.Position
        local blocked = not GKPathFree(probeOrigin, direction * probeLength, exclusions)
        if blocked then
            local now = os.clock()
            local detour = GKS.detourSide
            if not detour or now >= GKS.detourUntil
                or not GKPathFree(probeOrigin, GKFlat(detour) * probeLength, exclusions) then
                detour = GKDetourSide(f.root, context, exclusions)
                GKS.detourSide = detour
                GKS.detourUntil = now + GKCfg.detourHold
            end
            if detour then
                local blended = direction * GKCfg.avoidKeep + detour * GKCfg.avoidBlend
                if blended.Magnitude > GKCfg.tiny then direction = blended.Unit end
            end
        else
            GKS.detourSide = nil
        end
    end

    -- A detour or smoothed turn must not walk the keeper back into the goal.
    if keeperDepth<GKFrontDepth(context)-0.5 then
        direction=GKUnit(context.forward+context.right*math.clamp(sideError*0.08,-0.35,0.35),context.forward)
    elseif keeperDepth<=GKFrontDepth(context)+0.5 and direction:Dot(context.forward)<0 then
        local sideways=direction-context.forward*direction:Dot(context.forward)
        direction=GKUnit(sideways,context.forward)
    end
    GKS.lastPosFrame = f
    GKWriteMove(f.character, direction * speedFactor)
end

local function GKRushContact(carrier, plan, rootCF)
    local window = carrier.boxWindow and GKCfg.rushBoxContactWindow or GKCfg.rushContactWindow
    local horizon = math.min(window, GKM.Dive.Constants.HitboxCurveSeconds)
    local previousBall, previousRoot, previousTime = carrier.ball, rootCF, 0
    local time = 0
    local fake = { floorY = rootCF.Position.Y, radius = GKM.Physics.BallRadius }
    local box = GKM.Hitboxes.AirReceive
    local floorTime = carrier.close and 0 or GKCfg.diveContactFloor
    while time < horizon - GKCfg.tiny do
        time = math.min(horizon, time + GKCfg.rushSampleStep)
        local ballNow = GKCarrierBallAt(carrier, time)
        local rootNow = GKDiveRoot(fake, plan, time)
        local okHit, hit = pcall(GKM.Contacts.FindDiveSaveContact, IS_LocalPlayer, previousBall, ballNow, {
            StartRootCFrame = previousRoot,
            EndRootCFrame = rootNow,
            BallRadius = GKM.Physics.BallRadius,
        })
        local okCore, coreAlpha = pcall(GKM.Hitboxes.GetSegmentEnterAlpha, { CFrame = rootNow }, box,
            previousBall + rootNow.Position - previousRoot.Position, ballNow)
        if okHit and type(hit) == "table" and GKNum(hit.Alpha) and okCore and GKNum(coreAlpha) then
            local contact = previousTime + (time - previousTime) * math.max(hit.Alpha, coreAlpha)
            if contact >= floorTime then return contact end
        end
        previousBall, previousRoot, previousTime = ballNow, rootNow, time
    end
    return nil
end

local function GKRushPathClear(carrier, plan, context, char)
    local exclusions = { char, carrier.target }
    local okBall, ball = pcall(GKM.Renderer.GetBall)
    if okBall and ball then table.insert(exclusions, ball) end
    local fake = { floorY = carrier.myRoot.Position.Y, radius = GKM.Physics.BallRadius }
    local previous = carrier.myRoot.Position
    local duration = math.min(GKM.Dive.Constants.DurationSeconds, GKCfg.rushPathHorizon)
    local time = 0
    while time < duration - GKCfg.tiny do
        time = math.min(duration, time + GKCfg.pathSampleStep)
        local position = GKDiveRoot(fake, plan, time).Position
        local rel = position - context.goal.Position
        local depth = rel:Dot(context.forward)
        if depth < GKCfg.pathDepthLow or depth > GKCfg.boxDepth + GKCfg.pathDepthHighPad then return false end
        if math.abs(rel:Dot(context.right)) > carrier.halfWidth + GKCfg.pathSidePad then return false end
        local travel = position - previous
        if travel.Magnitude > GKCfg.pathTravelMin then
            if not GKPathFree(previous, travel, exclusions) then return false end
        end
        previous = position
    end
    return true
end

-- Keep the rush on the ball's contact lane. The short body blend helps
-- moving attackers without pulling a close side save past the ball.
KEY.gkRushAimPoint=function(carrier)
    local flatVelocity=GKFlat(carrier.velocity)
    local ballLead=math.clamp(GKCfg.rushLeadTime or 0.18,0.06,0.14)
    local bodyLead=math.clamp(GKCfg.rushBodyLead or 0.10,0,0.10)
    local predictedBall=carrier.ball+flatVelocity*ballLead
    local predictedBody=carrier.position+flatVelocity*bodyLead
    return predictedBall:Lerp(predictedBody,math.clamp(GKCfg.rushBodyBlend or 0.45,0,0.15))
end
local function GKRushPlan(carrier, rootCF, context, cameraCF, char)
    local aimPoint = KEY.gkRushAimPoint(carrier)
    carrier.rushTarget = aimPoint
    local flatTo = GKFlat(aimPoint - rootCF.Position)
    local toward = GKUnit(flatTo, context.forward)
    local best, fallback, aligned
    local keeperDepth = (rootCF.Position - context.goal.Position):Dot(context.forward)
    local carrierDepth = (carrier.position - context.goal.Position):Dot(context.forward)
    local depthDelta = carrierDepth - keeperDepth
    local straight = carrier.close == true or carrier.boxWindow == true
    for _, name in ipairs(GKCfg.rushDirections) do
        local token = GK_DirectionToken[name] or name
        local choice = GKM.Dive.GetDirectionChoiceByName(token)
        local direction = GKM.Dive.GetWorldDirection(choice, cameraCF, GKUnit(rootCF.LookVector))
        -- Keep a side-mouth rush in the playable lane. A small forward bias
        -- prevents the keeper from routing behind the carrier into the net.
        local targetDepth = (aimPoint - context.goal.Position):Dot(context.forward)
        if targetDepth < -0.5 then
            direction = GKUnit(direction + context.forward * (GKCfg.rushFrontBias or 0.16), direction)
        end
        local forward = direction:Dot(context.forward)
        local side = direction:Dot(context.right)
        local filter = GKCfg.diveFilter
        local allowed = forward >= -0.05
        if filter == "front" and forward < GKCfg.filterForwardMin then allowed = false end
        if filter == "leftOnly" and side > GKCfg.filterSideMax then allowed = false end
        if filter == "rightOnly" and side < GKCfg.filterSideMin then allowed = false end
        if filter == "sides" and math.abs(side) < GKCfg.filterSidesMin then allowed = false end

        local alignment = direction:Dot(toward)
        if allowed and flatTo.Magnitude > GKCfg.tiny then
            local along = flatTo:Dot(direction)
            local perp = (flatTo - direction * along).Magnitude
            local maxLateral = carrier.sideEntry and math.max(GKCfg.rushMaxLateral,5.25) or GKCfg.rushMaxLateral
            if perp > maxLateral then allowed = false end
        end
        if allowed and straight then
            local minimumAlignment = carrier.sideEntry and 0.60 or GKCfg.rushAlignMin
            if alignment < minimumAlignment then allowed = false end
            if depthDelta < -GKCfg.rushDepthGuard and forward > GKCfg.rushDepthAlign then allowed = false end
            if depthDelta > GKCfg.rushDepthGuard and forward < -GKCfg.rushDepthAlign then allowed = false end
        end
        if allowed and alignment > GKCfg.rushAlignFloor then
            local plan = {
                kind = "DIVE", name = name, token = token, choice = choice, direction = direction,
                origin = rootCF, delay = 0, assist = nil,
            }
            local contact = GKRushContact(carrier, plan, rootCF)
            local score
            if contact then
                if straight then
                    score = (1 - alignment) * GKCfg.rushAlignWeight + contact * GKCfg.rushContactWeight
                else
                    score = contact + GKCfg.rushScoreAlignPenalty * (1 - alignment)
                end
            else
                score = (1 - alignment) * GKCfg.rushAlignWeight + 0.6
            end
            plan.contact = contact
            plan.score = score
            if not aligned or alignment > aligned.align then
                aligned = { plan = plan, align = alignment }
            end
            if GKRushPathClear(carrier, plan, context, char) then
                if contact then
                    if not best or score < best.score then best = plan end
                elseif not fallback or score < fallback.score then
                    fallback = plan
                end
            end
        end
    end
    return best or fallback, aligned
end

-- Recheck the current carrier before committing a keeper rush. Predicted
-- contact is preferred; a no-contact fallback is permitted only very close,
-- aligned, and with a clear path. Never chase a carrier pulling away at range.
KEY.gkAggroCommitAllowed=function(carrier,root,plan,context,char)
 if not carrier or not root or not plan or not context or not GKVec(carrier.ball)
  or not GKVec(root.Position) or not GKVec(plan.direction) or plan.direction.Magnitude<0.1 then return false end
 local offset=GKFlat(carrier.ball-root.Position)
 local distance=offset.Magnitude
 local diveDirection=GKFlat(plan.direction)
 if diveDirection.Magnitude<0.1 then return false end
 local v=GKVec(carrier.velocity) and GKFlat(carrier.velocity) or Vector3.zero
 if v.Magnitude>30 then v=v.Unit*30 end
 local rootV=GKVec(root.AssemblyLinearVelocity) and GKFlat(root.AssemblyLinearVelocity) or Vector3.zero
 local retreat=distance>0.05 and (v-rootV):Dot(offset.Unit) or 0
 if distance>7 and retreat>5 then return false end
 local okPath,clear=pcall(GKRushPathClear,carrier,plan,context,char)
 if not okPath or not clear then return false end
 local okContact,contact=pcall(GKRushContact,carrier,plan,root.CFrame)
 if not okContact then return false end
 if GKNum(contact) then return true end
 -- Do not use the speculative no-contact fallback for a forward rush.
 if plan.name=="forward" or plan.token=="forward" then return false end
 local diveDistance=tonumber(GKM.Dive.Constants.Distance) or 10
 local fallbackRange=math.clamp(diveDistance*0.65,4,7)
 if distance>fallbackRange or (distance>4 and retreat>3) then return false end
 return distance<=0.05 or diveDirection.Unit:Dot(offset.Unit)>=0.80
end

-- Recognize an attacker carrying in from either side near the mouth of goal.
local function GKSideEntry(carrier,root,context)
 if not carrier or not root or not context or not context.goal or not GKVec(carrier.position)
  or not GKVec(carrier.velocity) or not GKNum(carrier.halfWidth) then return false end
 local rel=carrier.position-context.goal.Position
 local depth=rel:Dot(context.forward)
 local side=rel:Dot(context.right)
 local gap=GKFlat(carrier.position-root.Position).Magnitude
 -- The wall line is still a valid side-mouth threat; keep this wider than
 -- the normal lane without allowing a deep-field rush.
 local sideLimit=carrier.halfWidth+GKCfg.pathSidePad+(GKCfg.sideEntryExtra or 10)
 if depth< -4 or depth>24 or gap>28 or math.abs(side)<math.max(3,carrier.halfWidth*0.25)
  or math.abs(side)>sideLimit then return false end
 local sideways=carrier.velocity:Dot(context.right)
 local movingIn=side*sideways < -0.5
 local movingGoalward=carrier.velocity:Dot(context.forward)<-1
 local facingGoal=GKUnit(carrier.root.CFrame.LookVector,context.forward):Dot(GKUnit(context.goal.Position-carrier.position,context.forward))>0.20
 local wallApproach=math.abs(side)>=carrier.halfWidth+GKCfg.pathSidePad*0.55 and (facingGoal or GKFlat(carrier.velocity).Magnitude<1.25)
 return movingIn or (movingGoalward and gap<=20) or (gap<=18 and depth<=16)
  or (wallApproach and gap<=28 and depth<=22)
end

-- Do not mirror a distant airborne attacker who is moving away. A genuinely
-- close attacker can still require a jump even while moving backwards.
KEY.gkMirrorAirThreat=function(root,position,enemyVelocity)
 if not root or not GKVec(root.Position) or not GKVec(position) then return false end
 local offset=GKFlat(position-root.Position)
 local distance=offset.Magnitude
 if distance>(GKCfg.airborneThreatRange or 18) then return false end
 if distance>10 and GKVec(enemyVelocity) then
  local keeperVelocity=GKVec(root.AssemblyLinearVelocity) and GKFlat(root.AssemblyLinearVelocity) or Vector3.zero
  local retreat=(GKFlat(enemyVelocity)-keeperVelocity):Dot(offset.Unit)
  if retreat>2.5 then return false end
 end
 return true
end

-- A flick can begin between rush planning and the dive input. Sample the
-- actual ball height again at both points before committing to a ground dive.
KEY.gkRushFlickThreat=function(root,context,carrier)
 if not root or not context or not carrier or not GKVec(carrier.position)
  or not KEY.gkMirrorAirThreat(root,carrier.position,carrier.velocity) then return false end
 local now=os.clock()
 local ok,position=GKMatchBallPosition()
 if not ok or not GKVec(position) then return false end
 if GKFlat(position-carrier.position).Magnitude>12
  or position.Y>carrier.position.Y+12 or position.Y<carrier.position.Y-2 then return false end
 local rise=0
 local got,state=GKMatchMovementState()
 if got and type(state)=="table" and GKVec(state.Velocity) then rise=state.Velocity.Y end
 local sample=GKS.rushFlickObservation
 GKS.rushFlickObservation={position=position,time=now,owner=carrier.owner}
 if sample and sample.owner==carrier.owner and now>sample.time and now-sample.time<=0.2 then
  local observed=(position.Y-sample.position.Y)/(now-sample.time)
  if observed<80 then rise=math.max(rise,observed) end
 end
 if rise>2.5 and position.Y>=carrier.position.Y-1.0 then
  GKS.rushFlickPendingUntil=now+0.15
 end
 return now<(GKS.rushFlickPendingUntil or 0)
end

-- Follow an aggro target with ordinary movement commands while the game's
-- dive remains active. The game may still lock the dive's direction server-side.
KEY.gkEndAggroTrack=function()
 local track=GKS.aggroTrack
 GKS.aggroTrack=nil
 if not track or not track.last or not track.character or not track.character.Parent or GKInputActive() then return end
 local ok,current=pcall(GKM.Controllers.GetMoveCommand,track.character)
 if ok and GKVec(current) and current.Magnitude>0.05
  and current.Unit:Dot(track.last)>0.98 then
  pcall(GKM.Controllers.SetMoveCommand,track.character,track.previous or Vector3.zero)
 end
end
KEY.gkStartAggroTrack=function(char,root,owner,previous)
 if not char or not root or type(owner)~="number" or owner==0 then return end
 local constants=GKM.Dive and GKM.Dive.Constants or {}
 local duration=math.clamp(tonumber(constants.DurationSeconds) or 0.55,0.15,1.0)
 local now=os.clock()
 GKS.aggroTrack={character=char,root=root,owner=owner,started=now,expires=now+duration,previous=previous}
end
KEY.gkTrackAggroDive=function(char,root)
 local track=GKS.aggroTrack
 if not track then return false end
 local now=os.clock()
 if track.character~=char or track.root~=root or not char.Parent or now>=track.expires
  or GKInputActive() or now<(GKS.manualUntil or 0) then KEY.gkEndAggroTrack();return false end
 local okOwner,owner=GKMatchOwner()
 if not okOwner or owner~=track.owner then KEY.gkEndAggroTrack();return false end
 local active=nil
 if GKM.Dive and type(GKM.Dive.IsDiveConstraintActive)=="function" then
  local ok,value=pcall(GKM.Dive.IsDiveConstraintActive,root)
  if ok and type(value)=="boolean" then active=value end
 end
 if active==false and now-track.started>0.12 then KEY.gkEndAggroTrack();return false end
 if active==nil and now-track.started>0.15 then KEY.gkEndAggroTrack();return false end
 local context=GKContext(root,nil)
 local carrier=context and GKCarrier(root,context)
 if not carrier or carrier.owner~=track.owner or not GKVec(carrier.ball) then KEY.gkEndAggroTrack();return false end
 local target=carrier.ball
 local v=GKVec(carrier.velocity) and GKFlat(carrier.velocity) or Vector3.zero
 if v.Magnitude>24 then v=v.Unit*24 end
 target=target+v*0.10
 local delta=GKFlat(target-root.Position)
 if delta.Magnitude<0.25 then return false end
 local direction=delta.Unit
 local ok=pcall(GKM.Controllers.SetMoveCommand,char,direction)
 if not ok then KEY.gkEndAggroTrack();return false end
 track.last=direction
 return true
end

local function GKTryRush(char, root, hum)
    if not GKCfg.closeRush or GKS.jump or GKS.controller then return false end
    if os.clock() < GKS.rushScan then return false end
    GKS.rushScan = os.clock() + GKCfg.rushScan
    if os.clock() - GKS.rushSeen > GKCfg.rushSeenTimeout then GKS.rushKey = nil end
    if os.clock() < GKS.nextActionAt or os.clock() < GKS.manualMoveUntil or GKInputActive() then return false end
    if GKBlocked(char, root) then return false end

    local isKeeper = false
    local okKeeper, keeperFlag = pcall(GKM.Match.IsGoalkeeperCharacter, char)
    if okKeeper and keeperFlag == true then
        isKeeper = true
    elseif GKM.Role and type(GKM.Role.IsGoalkeeper) == "function" then
        local okRole, roleFlag = pcall(GKM.Role.IsGoalkeeper)
        isKeeper = okRole and roleFlag == true
    end
    if not isKeeper then return false end

    local okLanded, landed = pcall(GKM.Controllers.IsLanded, char, hum)
    if not okLanded or not landed then return false end

    local context = GKContext(root, nil)
    if not context then return false end
    local carrier = GKCarrier(root, context)
    if not carrier then return false end
    carrier.myRoot = root
    if KEY.gkRushFlickThreat(root,context,carrier) then
        -- If the jump is on cooldown, keep positioning instead of consuming
        -- every keeper update while repeatedly requesting an unavailable jump.
        if type(KEY.gkRushFlickJump)=="function" then return KEY.gkRushFlickJump(char,root,hum)==true end
        return false
    end
    -- Do not replace an unavailable mirror jump with a ground rush under
    -- an airborne carrier; keep repositioning until a save is possible.
    local stateOk,carrierState=pcall(carrier.humanoid.GetState,carrier.humanoid)
    local carrierAirborne=stateOk and (carrierState==Enum.HumanoidStateType.Jumping
        or carrierState==Enum.HumanoidStateType.Freefall)
    if carrierAirborne or (GKVec(carrier.velocity) and math.abs(carrier.velocity.Y)>GKCfg.carrierVerticalSpeed) then
        return false
    end
    if not GKCfg.airCarrier then
        if not carrier.landed or math.abs(carrier.velocity.Y) > GKCfg.carrierVerticalSpeed then return false end
    end

    local offset = GKFlat(carrier.position - root.Position)
    local distance = offset.Magnitude
    if distance < GKCfg.carrierCloseMin then return false end
    local goal = context.goal.Position
    local theirDepth = (carrier.position - goal):Dot(context.forward)
    local theirSide = (carrier.position - goal):Dot(context.right)
    local insideBox = theirDepth >= GKCfg.boxDepthLow
        and theirDepth <= GKCfg.boxDepth + GKCfg.boxDepthMargin
        and math.abs(theirSide) <= carrier.halfWidth + GKCfg.pathSidePad
    carrier.sideEntry = GKSideEntry(carrier,root,context)
    carrier.boxWindow = insideBox or carrier.sideEntry
    local effectiveRange = carrier.sideEntry and math.max(GKCfg.rushBoxRange,28)
        or (insideBox and GKCfg.rushBoxRange or GKCfg.rushRange)
    if distance > effectiveRange then return false end

    local close = distance <= GKCfg.rushCloseRange
    carrier.close = close
    if not close and not insideBox and not carrier.sideEntry then
        if theirDepth < GKCfg.boxDepthLow or theirDepth > GKCfg.boxDepth + GKCfg.boxDepthHighPad then return false end
        if math.abs(theirSide) > carrier.halfWidth + GKCfg.pathSidePad then return false end
        local flatVelocity = GKFlat(carrier.velocity)
        if flatVelocity:Dot(context.forward) > GKCfg.carrierRunAway then return false end
        local closing = distance > 0.01 and -flatVelocity:Dot(offset.Unit) or 0
        local towardGoal = GKUnit(goal - carrier.position)
        local facing = GKUnit(carrier.root.CFrame.LookVector):Dot(towardGoal) > GKCfg.carrierFacing
        if closing < GKCfg.carrierClosing and not facing and carrier.landed then return false end
    end

    GKS.rushSeen = os.clock()
    local key = tostring(carrier.owner) .. ":" .. tostring(context.goal)
    if GKS.rushKey ~= key then
        GKS.rushKey = key
        GKS.rushSince = os.clock()
        return false
    end
    local confirmWindow = carrier.sideEntry and 0.002 or GKCfg.rushConfirm
    if os.clock() - GKS.rushSince < confirmWindow then return false end

    local cam = IS_Workspace.CurrentCamera
    local cameraCF = cam and cam.CFrame or root.CFrame
    local plan, aligned = GKRushPlan(carrier, root.CFrame, context, cameraCF, char)

    if not plan and (close or (carrier.sideEntry and distance<=14)) and aligned then
        local exclusions = GKExclusions(char)
        local probeLength = math.min(distance, GKCfg.rushProbeDistance)
        local probe = aligned.plan.direction * probeLength
        if probe.Magnitude > GKCfg.tiny
            and GKPathFree(root.Position + Vector3.new(0, 1, 0), probe, exclusions) then
            plan = aligned.plan
        end
    end
    -- At the exact side mouth, a short carrier rush is more important than
    -- waiting for a perfect path/contact sample. This is still range-limited.
    if not plan and carrier.sideEntry and distance<=16 and aligned then
        plan = aligned.plan
    end
    if not plan then return false end

    local current = GKCarrier(root, context)
    if not current or current.owner ~= carrier.owner then return false end
    current.myRoot=root;current.sideEntry=carrier.sideEntry;current.boxWindow=carrier.boxWindow
    current.close=GKFlat(current.position-root.Position).Magnitude<=GKCfg.rushCloseRange
    if not KEY.gkAggroCommitAllowed(current,root,plan,context,char) then return false end
    if GKInputActive() or GKBlocked(char, root) then return false end
    local camNow = IS_Workspace.CurrentCamera
    local camNowCF = camNow and camNow.CFrame or root.CFrame
    if not carrier.sideEntry and GKUnit(camNowCF.LookVector):Dot(GKUnit(cameraCF.LookVector)) < GKCfg.cameraDotThreshold then return false end
    local choiceOk,actualChoice=pcall(GKM.Dive.GetDirectionChoice,plan.direction,camNowCF,GKUnit(root.CFrame.LookVector))
    if not choiceOk or not actualChoice or not plan.choice or actualChoice.Name~=plan.choice.Name then return false end

    if GKS.moveOwned then GKStopMove() end
    GKS.allowPositioning = false
    local okBefore, previousMove = pcall(GKM.Controllers.GetMoveCommand, char)
    if not okBefore or not GKVec(previousMove) then return false end

    local wrote = false
    local ok, started = pcall(function()
        wrote = true
        GKM.Controllers.SetMoveCommand(char, plan.direction)
        local okRead, readBack = pcall(GKM.Controllers.GetMoveCommand, char)
        if not okRead or not GKVec(readBack) then return false end
        local choiceOk,selected=pcall(GKM.Dive.GetDirectionChoice,readBack,camNowCF,GKUnit(root.CFrame.LookVector))
        if not choiceOk or not selected or not plan.choice or selected.Name~=plan.choice.Name then return false end
        local final = GKCarrier(root, context)
        if not final or final.owner ~= carrier.owner then return false end
        final.myRoot=root;final.sideEntry=carrier.sideEntry;final.boxWindow=carrier.boxWindow
        final.close=GKFlat(final.position-root.Position).Magnitude<=GKCfg.rushCloseRange
        if not KEY.gkAggroCommitAllowed(final,root,plan,context,char) then return false end
        if KEY.gkRushFlickThreat(root,context,final) then
            if type(KEY.gkRushFlickJump)=="function" then KEY.gkRushFlickJump(char,root,hum) end
            return false
        end
        return GKM.Role.Dive()
    end)

    if wrote and char.Parent then
        local okRead, nowMove = pcall(GKM.Controllers.GetMoveCommand, char)
        if okRead and GKVec(nowMove) and nowMove.Magnitude > GKCfg.rushRestoreMin
            and nowMove.Unit:Dot(plan.direction) > GKCfg.moveDotThreshold then
            pcall(GKM.Controllers.SetMoveCommand, char, previousMove)
        end
    end
    GKS.moveOwned, GKS.moveChar = nil, nil
    GKS.rushKey = nil

    if not ok then
        GKS.rushScan = os.clock()+0.25
        return false
    end
    if started ~= true then return false end
    KEY.gkStartAggroTrack(char,root,carrier.owner,previousMove)

    GKS.nextActionAt = os.clock() + GKM.Dive.Constants.RepeatDelaySeconds
    GKS.nextPlanAt = 0
    return true
end

local function GKConnectObservers()
    local remotes = IS_ReplicatedStorage:FindFirstChild("Remotes")
    local ball = remotes and remotes:FindFirstChild("Ball")
    if not ball then return end

    local state = ball:FindFirstChild("State")
    if state and (state:IsA("RemoteEvent") or state:IsA("UnreliableRemoteEvent")) then
        local ok, connection = pcall(function()
            return state.OnClientEvent:Connect(function(payload)
                if not GK.Enabled or type(payload) ~= "table" then return end
                if payload.Kind == "Movement" or payload.Kind == "Removed" then
                    GKS.nextPlanAt = 0
                    return
                end
                if payload.Kind == "Owned" and payload.OwnerUserId == IS_LocalPlayer.UserId
                    and (payload.IsDiveCatch or payload.IsGoalkeeperJumpCatch) then
                    if GKS.pending and payload.BallId == GKS.pending.ballId then
                        GKS.pending = nil
                    end
                end
            end)
        end)
        if ok and connection then IS_Track(connection) end
    end

    local tackle = ball:FindFirstChild("Tackle")
    if tackle and (tackle:IsA("RemoteEvent") or tackle:IsA("UnreliableRemoteEvent")) then
        local ok, connection = pcall(function()
            return tackle.OnClientEvent:Connect(function(packet)
                if not GK.Enabled or type(packet) ~= "table" or type(packet.Command) ~= "table" then return end
                if packet.Protocol ~= "ActionCommand" or packet.Phase ~= "ExecuteRejected" then return end
                local expected = GKS.pending and GKS.pending.id
                if expected == nil or packet.Command.ActionId ~= expected then return end
                local delay = math.max(GKCfg.rejectCooldownFloor, tonumber(packet.CooldownRemainingSeconds) or GKCfg.rejectCooldownFloor)
                if GKNum(packet.CooldownEndsAt) then
                    delay = math.max(delay, packet.CooldownEndsAt - IS_Workspace:GetServerTimeNow())
                end
                GKS.nextActionAt = math.max(GKS.nextActionAt, os.clock() + delay)
                GKFinishMotion(true)
                if IS_LocalPlayer.Character then
                    pcall(GKM.Presentation.Stop, IS_LocalPlayer.Character)
                end
                GKS.pending = nil
            end)
        end)
        if ok and connection then IS_Track(connection) end
    end
end

local function GKReapplyMove()
    if not IS_Running or not GK.Enabled or not GK.Loaded or not GKCfg.reapplyMove then return end
    local owned, char = GKS.moveOwned, GKS.moveChar
    if not owned or owned.Magnitude <= GKCfg.reapplyMinMagnitude then return end
    if not char or not char.Parent then return end
    if GKS.controller or GKS.jump then return end
    if GKCfg.manualFirst and GKInputActive() then return end
    local root = IS_Root(char)
    if root then
        local okDive, diving = pcall(GKM.Dive.IsDiveConstraintActive, root)
        if okDive and diving then
            GKS.moveOwned, GKS.moveChar = nil, nil
            return
        end
    end
    pcall(GKM.Controllers.SetMoveCommand, char, owned)
end

local function GKUnstick(char, root, context)
    local now = os.clock()
    if not GKS.posActive or not GKS.moveOwned or GKS.moveOwned.Magnitude < GKCfg.unstickMinMove then
        GKS.stuckPos = nil
        return
    end
    if not GKS.stuckPos then
        GKS.stuckPos = root.Position
        GKS.stuckAt = now
        return
    end
    if now - GKS.stuckAt < IS_Tune.StuckSample then return end
    local moved = GKFlat(root.Position - GKS.stuckPos).Magnitude
    GKS.stuckPos = root.Position
    GKS.stuckAt = now
    if moved >= IS_Tune.StuckMove then return end
    local exclusions = GKExclusions(char)
    local right, forward = context.right, context.forward
    local candidates = {
        right, -right, forward,
        GKUnit(forward + right, forward),
        GKUnit(forward - right, forward),
        -forward,
        GKUnit(-forward + right, -forward),
        GKUnit(-forward - right, -forward),
    }
    local origin = root.Position + Vector3.new(0, 1, 0)
    for _, side in ipairs(candidates) do
        if GKPathFree(origin, side * IS_Tune.StuckProbe, exclusions) then
            GKS.pushSide = side
            GKS.pushUntil = now + IS_Tune.StuckPush
            GKS.posKey = nil
            GKS.posActive = false
            return
        end
    end
end

-- Use the normal keeper jump lifecycle so holds and cooldowns are released.
local function GKJumpNow(char,root,hum,flightKey)
 if GKS.jump or GKS.controller or os.clock()<GKS.nextJumpAt
  or GKInputActive() or GKBlocked(char,root) then return false end
 local okLanded,landed=pcall(GKM.Controllers.IsLanded,char,hum)
 if not okLanded or not landed then
  -- Replicated landed state may lag a visible landing by a frame.
  local okFloor,floor=pcall(function() return hum.FloorMaterial end)
  local velocity=root.AssemblyLinearVelocity
  if not okFloor or not floor or floor==Enum.Material.Air
   or not GKVec(velocity) or math.abs(velocity.Y)>2 then return false end
 end
 if GKS.moveOwned then GKStopMove() end
 local ok,requested=pcall(GKM.Movement.Jump)
 if not ok or not requested then
  GKS.nextJumpAt=os.clock()+0.06
  pcall(GKM.Movement.ReleaseJump);return false
 end
 GKS.nextJumpAt=os.clock()+GKCfg.jumpCooldown
 GKS.jump={requested=os.clock(),initialY=root.Position.Y,character=char,root=root,flightKey=flightKey}
 GKS.allowPositioning=false
 return true
end

KEY.gkRushFlickJump=function(char,root,hum)
 return GKJumpNow(char,root,hum,"RUSH_FLICK")
end

-- Race decisions need the entire match snapshot, including teammates and
-- opponents. If it is unavailable, do not assume the keeper is first.
KEY.gkAllRacePlayers=function(char,root)
 if type(GKS.blockerProvider)~="function" then return nil end
 local ok,players=pcall(GKS.blockerProvider,char,root)
 if not ok or type(players)~="table" then return nil end
 return players
end
-- A low, loose ball that the keeper can reach first takes priority over
-- mirroring an attacker who is still airborne.
KEY.gkPreferGroundContest=function(char,root,ball,owner,ownerKnown)
 if not ownerKnown or (owner~=nil and owner~=0) or not GKVec(ball) or not root
  or ball.Y>root.Position.Y+3 or ball.Y<root.Position.Y-5 then return false end
 local distance=GKFlat(ball-root.Position).Magnitude
 local players=KEY.gkAllRacePlayers(char,root)
 if not players then return false end
 for _,other in ipairs(players) do
  if other.character~=char and other.root and other.root~=root and other.root.Parent and GKVec(other.root.Position)
   and GKFlat(ball-other.root.Position).Magnitude<=distance+0.5 then return false end
 end
 return true
end
-- Track the last opponent carrier briefly, since a flick can release possession
-- just before the player jumps and the ownership field becomes empty.
local function GKFollowFlickJump(char,root,hum,context,owner,ownerKnown)
 if not context or not ownerKnown then return false end
 local now=os.clock()
 -- Keep ignoring ground handoffs, but allow a genuinely rising flick through.
 if now < (GKS.passSuppressUntil or 0) then
  local got,flight=GKMatchMovementState()
  if not got or type(flight)~="table" or not GKVec(flight.Velocity) or flight.Velocity.Y<=2.5 then
   local recent=GKS.flickCandidate
   local rival=recent and recent.carrier
   local stateOk,humState=false,nil
   if rival and rival.humanoid then stateOk,humState=pcall(rival.humanoid.GetState,rival.humanoid) end
   local rising=rival and rival.root and GKVec(rival.root.AssemblyLinearVelocity)
    and rival.root.AssemblyLinearVelocity.Y>1.2
   local airborne=stateOk and (humState==Enum.HumanoidStateType.Jumping or humState==Enum.HumanoidStateType.Freefall)
   if not recent or now-(recent.seen or 0)>1.2 or not (airborne or rising) then return false end
  end
 end
 if owner~=nil then
  if owner==IS_LocalPlayer.UserId then GKS.flickCarrier=nil;return false end
  local carrier=GKCarrier(root,context)
  if carrier then
   local previous=GKS.flickCarrier
   local airStarted=previous and previous.carrier and previous.carrier.owner==carrier.owner and previous.airStarted or nil
   GKS.flickCarrier={carrier=carrier,seen=now,airStarted=airStarted}
  end
 end
 -- Aggro may have returned before the follower ran; reuse the separately
 -- tracked carrier when possession drops during a jump or shot.
 local remembered=GKS.flickCarrier
 local candidate=GKS.flickCandidate
 if candidate and candidate.carrier and (not remembered or (candidate.seen or 0)>(remembered.seen or 0)) then
  if remembered and remembered.carrier and remembered.carrier.owner==candidate.carrier.owner then
   candidate.airStarted=remembered.airStarted
  end
  remembered=candidate
  GKS.flickCarrier=remembered
 end
 if not remembered or now-remembered.seen>1.2 then GKS.flickCarrier=nil;return false end
 if owner~=nil and owner~=0 and remembered.carrier.owner~=owner then return false end
 local carrier=remembered.carrier
 if not carrier.target or not carrier.target.Parent or not carrier.root or not carrier.root.Parent
  or not carrier.humanoid then return false end
 local position=carrier.root.Position
 local distance=GKFlat(position-root.Position).Magnitude
 if not KEY.gkMirrorAirThreat(root,position,carrier.root.AssemblyLinearVelocity) then remembered.airStarted=nil;return false end
 local okBall,ball=GKMatchBallPosition()
 local stillCarrying=ownerKnown and owner~=nil and owner==carrier.owner
 if not okBall or not GKVec(ball) or (ball-position).Magnitude>(stillCarrying and 13 or 18) then
  remembered.airStarted=nil;return false
 end
 if KEY.gkPreferGroundContest(char,root,ball,owner,ownerKnown) then
  remembered.airStarted=nil;return false
 end
 local okLanded,landed=pcall(GKM.Controllers.IsLanded,carrier.target,carrier.humanoid)
 local okState,state=pcall(function()return carrier.humanoid:GetState()end)
 local velocity=carrier.root.AssemblyLinearVelocity
 local jumping=okState and state==Enum.HumanoidStateType.Jumping
 local falling=okState and state==Enum.HumanoidStateType.Freefall
 local rising=GKVec(velocity) and velocity.Y>1.2
 local airborne=(okLanded and not landed) or jumping or falling or rising
 if not airborne then remembered.airStarted=nil;return false end
 if not remembered.airStarted then remembered.airStarted=now;return false end
 if now-remembered.airStarted<0.12 then return false end
 -- A flick only deserves a keeper jump when the released ball is actually
 -- moving toward the keeper's goal. Do not react to a nearby flick that is
 -- travelling sideways or back upfield.
 local stateOk,ballState=GKMatchMovementState()
 if not stillCarrying and stateOk and type(ballState)=="table" and GKVec(ballState.Velocity) then
  local ballVelocity=GKFlat(ballState.Velocity)
  if ballVelocity.Magnitude>0.35 and ballVelocity:Dot(context.forward)>-0.35
   and not (distance<=30 and ballState.Velocity.Y>2.5 and ballVelocity:Dot(context.forward)<=1.5) then return false end
 end
 return GKJumpNow(char,root,hum,"CARRIER:"..tostring(carrier.owner))
end

-- Delay the mirror jump briefly, while keeping ground rushes from overriding it.
KEY.gkFollowAirReady=function(target)
 local now=os.clock()
 local state=GKS.followAirJump
 if not state or state.target~=target or now-(state.lastSeen or 0)>0.25 then
  state={target=target,since=now}
  GKS.followAirJump=state
 end
 state.lastSeen=now
 return now-state.since>=0.12
end

-- A flick can briefly clear possession before the keeper ever sees a carrier.
-- Only follow an airborne opponent who is actually close to the match ball.
KEY.gkNearbyAirFlick=function(char,root,hum,ball)
 if not GKVec(ball) or type(GKS.threatProvider)~="function"
  or KEY.gkPreferGroundContest(char,root,ball,nil,true) then return false end
 local ok,enemies=pcall(GKS.threatProvider,char,root)
 if not ok or type(enemies)~="table" then return false end
 for _,enemy in ipairs(enemies) do
  if enemy.opponent~=false and not enemy.keeper and enemy.root and enemy.root.Parent
   and GKVec(enemy.root.Position) and KEY.gkMirrorAirThreat(root,enemy.root.Position,enemy.root.AssemblyLinearVelocity)
   and (ball-enemy.root.Position).Magnitude<=16 then
   local target=enemy.character
   local rivalHum=target and IS_Humanoid(target)
   if target and target.Parent and rivalHum then
    local stateOk,state=pcall(rivalHum.GetState,rivalHum)
    local groundedOk,grounded=pcall(GKM.Controllers.IsLanded,target,rivalHum)
    local velocity=enemy.root.AssemblyLinearVelocity
    local air=(groundedOk and not grounded) or (stateOk and (state==Enum.HumanoidStateType.Jumping or state==Enum.HumanoidStateType.Freefall))
     or (GKVec(velocity) and velocity.Y>1.2)
    if air and KEY.gkFollowAirReady(target) then
     return GKJumpNow(char,root,hum,"NEAR_AIR:"..tostring(enemy.root))
    end
   end
  end
 end
 return false
end

-- A nearby airborne carrier is still an active keeper threat.  Do not wait for
-- a clean shot trajectory: jump when the attacker enters the close box,
-- then let the normal jump/dive lifecycle choose the save direction.
local function GKAirborneCloseAggro(char,root,hum,context,owner,ownerKnown)
 if not context or not ownerKnown or owner==IS_LocalPlayer.UserId then return false end
 if owner==nil or owner==0 then
  -- After a flick the ownership field can drop while the same attacker is
  -- still in the air. Follow only that recently observed attacker near the ball.
  local recent=GKS.flickCandidate
  if GKS.flickCarrier and (not recent or (GKS.flickCarrier.seen or 0)>(recent.seen or 0)) then recent=GKS.flickCarrier end
  local rival=recent and recent.carrier
  local enemyRoot=rival and rival.root
  local enemyHum=rival and rival.humanoid
  local okBall,ball=GKMatchBallPosition()
  if not recent or os.clock()-(recent.seen or 0)>1.2 or not enemyRoot or not enemyRoot.Parent
   or not enemyHum or not rival.target or not rival.target.Parent or not okBall or not GKVec(ball)
   or not KEY.gkMirrorAirThreat(root,enemyRoot.Position,enemyRoot.AssemblyLinearVelocity)
   or (ball-enemyRoot.Position).Magnitude>18
   or KEY.gkPreferGroundContest(char,root,ball,owner,ownerKnown) then
   return KEY.gkNearbyAirFlick(char,root,hum,ball)
  end
  local stateOk,state=pcall(enemyHum.GetState,enemyHum)
  local landedOk,landed=pcall(GKM.Controllers.IsLanded,rival.target,enemyHum)
  local velocity=enemyRoot.AssemblyLinearVelocity
  local airborne=(landedOk and not landed) or (stateOk and (state==Enum.HumanoidStateType.Jumping or state==Enum.HumanoidStateType.Freefall))
   or (GKVec(velocity) and math.abs(velocity.Y)>1.2)
  if not airborne or not KEY.gkFollowAirReady(rival.target) then return false end
  return GKJumpNow(char,root,hum,"RECENT_AIR:"..tostring(rival.owner))
 end
 local carrier=GKCarrier(root,context)
 if carrier and carrier.root and carrier.target then
  local offset=GKFlat(carrier.position-root.Position)
  local distance=offset.Magnitude
   if KEY.gkMirrorAirThreat(root,carrier.position,carrier.root.AssemblyLinearVelocity) then
   local velocity=carrier.root.AssemblyLinearVelocity
   local okState,state=pcall(carrier.humanoid.GetState,carrier.humanoid)
   local airborne=carrier.landed==false
    or (okState and (state==Enum.HumanoidStateType.Jumping or state==Enum.HumanoidStateType.Freefall))
    or (GKVec(velocity) and math.abs(velocity.Y)>GKCfg.carrierVerticalSpeed)
   if airborne then
    -- Keep the keeper available to position when a jump is not ready. A
    -- successful jump alone consumes this tick.
    if KEY.gkFollowAirReady(carrier.target) then
     return GKJumpNow(char,root,hum,"CLOSE_AIR:"..tostring(carrier.owner))
    end
    return false
   end
  end
 end
 -- Keep the jump trigger alive for an airborne attacker whose possession
 -- flag is one frame late; the player itself is still a valid close threat.
 if type(GKS.threatProvider)=="function" then
  local ok,threats=pcall(GKS.threatProvider,char,root)
  local okBall,ball=GKMatchBallPosition()
  if ok and type(threats)=="table" and okBall and GKVec(ball) then
   for _,enemy in ipairs(threats) do
    -- A support player's unrelated jump must not hold the keeper in place.
    if enemy.opponent~=false and not enemy.keeper and GKVec(enemy.pos)
     and (enemy.pos-ball).Magnitude<=12 then
     local delta=GKFlat(enemy.pos-root.Position)
      if KEY.gkMirrorAirThreat(root,enemy.pos,enemy.root and enemy.root.AssemblyLinearVelocity or enemy.flatVel) then
      local target=enemy.character or enemy.root
      local enemyHum=target and IS_Humanoid(target)
      local enemyRoot=target and IS_Root(target)
      local velocity=enemyRoot and enemyRoot.AssemblyLinearVelocity or enemy.flatVel
      local airborne=false
      if enemyHum then
       local okLanded,landed=pcall(GKM.Controllers.IsLanded,target,enemyHum)
       local okState,state=pcall(enemyHum.GetState,enemyHum)
       airborne=(okLanded and not landed) or state==Enum.HumanoidStateType.Jumping
        or state==Enum.HumanoidStateType.Freefall
      end
      airborne=airborne or (GKVec(velocity) and math.abs(velocity.Y)>GKCfg.carrierVerticalSpeed)
      if airborne then
       if not KEY.gkFollowAirReady(target) then return false end
       return GKJumpNow(char,root,hum,"CLOSE_AIR_PLAYER")
      end
     end
    end
   end
  end
 end
 return false
end

local function GKAirborneCloseDive(char,root,context,owner,ownerKnown)
 if not GKS.jump or not GKS.jump.airborne or not context or not ownerKnown
  or owner==nil or owner==IS_LocalPlayer.UserId or GKS.controller
  or GKInputActive() or os.clock()<(GKS.nextActionAt or 0) then return false end
 local carrier=GKCarrier(root,context)
 if not carrier or not carrier.root or carrier.owner~=owner or not GKVec(carrier.ball) then return false end
 local delta=GKFlat(carrier.ball-root.Position)
 local distance=delta.Magnitude
 if distance<0.5 or distance>math.max(GKCfg.rushCloseRange+8,GKCfg.airborneThreatRange or 35)+4 then return false end

 -- Lead the carrier by only a short contact interval. Aim at the observed
 -- ball, using relative motion to avoid diving where it used to be.
 local carrierVelocity=GKVec(carrier.root.AssemblyLinearVelocity)
  and GKFlat(carrier.root.AssemblyLinearVelocity) or GKFlat(carrier.velocity)
 if carrierVelocity.Magnitude>32 then carrierVelocity=carrierVelocity.Unit*32 end
 local keeperVelocity=GKFlat(root.AssemblyLinearVelocity)
 local relativeVelocity=carrierVelocity-keeperVelocity
 local lead=math.clamp(distance/80,0.06,0.18)
 local closingDelta=delta+relativeVelocity*lead
 local aimDelta=delta+carrierVelocity*lead
 if aimDelta.Magnitude<0.3 then aimDelta=delta end
 local desired=GKSafeDiveDirection(aimDelta,context)
 local direction=type(KEY.gkSideDiveInput)=="function" and KEY.gkSideDiveInput(root,context,desired) or desired

 -- The old path dove immediately at up to 39 studs. Move toward the target
 -- in the air and commit only inside a conservative reachable dive distance.
 local diveDistance=tonumber(GKM.Dive.Constants.Distance) or 10
 local reachable=math.clamp(diveDistance+3,8,16)
 if closingDelta.Magnitude>reachable or distance>reachable+2 then
  if delta:Dot(context.forward)<-0.75 then return false end
  GKS.allowPositioning=false
  return GKWriteMove(char,desired)
 end
 if delta:Dot(context.forward)<-0.75 then return false end
 local beforeOk,previous=pcall(GKM.Controllers.GetMoveCommand,char)
 if not beforeOk or not GKVec(previous) then return false end
 if GKS.moveOwned then GKStopMove() end
 local ok,started=pcall(function()
  GKM.Controllers.SetMoveCommand(char,direction)
  return GKM.Role.Dive()
 end)
 if char.Parent then pcall(GKM.Controllers.SetMoveCommand,char,Vector3.zero) end
 GKS.moveOwned,GKS.moveChar=nil,nil
 if not ok or started~=true then return false end
 KEY.gkStartAggroTrack(char,root,owner,previous)
 GKS.nextActionAt=os.clock()+GKM.Dive.Constants.RepeatDelaySeconds
 GKS.nextPlanAt=0
 return true
end

-- React to a reachable ball above head height, including its near-future path.
KEY.gkEarlyHighCandidate=function(state,root,context)
 if type(state)~="table" or not root or not context or not GKVec(state.Position) or not GKVec(state.Velocity) then return false end
 return GKFlat(state.Position-root.Position).Magnitude<=34
  and (state.Position.Y>=root.Position.Y+1.35 or state.Velocity.Y>2.5)
  and GKFlat(state.Velocity):Dot(context.forward)<-0.35
end

local function GKTryHighBallJump(f)
 if not f or not f.state or not GKVec(f.state.Position) or not f.root
  or not f.character or not f.humanoid or not f.context then return false end
 if not KEY.gkShotStillLive(f) then return false end
 local rootPos=f.root.Position
 local function reachable(point)
  if not GKVec(point) then return false end
  local height=point.Y-rootPos.Y
  local lateral=math.abs(GKFlat(point-rootPos):Dot(f.context.right))
  return height>=1.35 and height<=11 and GKFlat(point-rootPos).Magnitude<=9 and lateral<=9
 end
 local predicted=reachable(f.state.Position)
 if not predicted and f.world and GKNum(f.at) and GKM.Physics
  and type(GKM.Physics.GetStateAtTime)=="function"
  and GKFlat(f.state.Position-rootPos).Magnitude<=34 then
  local limit=(GKNum(f.eta) and f.eta>0) and math.min(0.75,f.eta) or 0.75
  local t=0.075
  while t<=limit+0.001 do
   local ok,nextState=pcall(GKM.Physics.GetStateAtTime,f.state,f.at+t,f.world,{})
   if not ok or type(nextState)~="table" or not GKVec(nextState.Position) then break end
   if reachable(nextState.Position) then predicted=true;break end
   t=t+0.075
  end
 end
 if not predicted and GKVec(f.state.Velocity)
  and GKFlat(f.state.Position-rootPos).Magnitude<=30 then
  -- Fallback for a visible airborne pass when no physics world snapshot is
  -- ready. Only jump if a short ballistic path reaches the keeper.
  for t=0.075,0.75,0.075 do
   local point=f.state.Position+f.state.Velocity*t-Vector3.new(0,0.5*IS_Workspace.Gravity*t*t,0)
   if reachable(point) then predicted=true;break end
  end
 end
 if not predicted then return false end
 return GKJumpNow(f.character,f.root,f.humanoid,"HIGH:"..tostring(f.flightKey or "ball"))
end

-- Detect the second phase of a crossbar/backboard shot.  A keeper that only
-- reacts to the first upward flight gets beaten when the ball drops behind
-- the jump; retain a short sample and re-plan from the rebound position.
local function GKCrossbarRebound(char,root,hum,context)
 local okOwner,owner=GKMatchOwner()
 if not okOwner or owner~=nil or not context or not context.goal then
  GKS.reboundSample=nil
  return false
 end
 local ok,state=GKMatchMovementState()
 if not ok or type(state)~="table" or not GKVec(state.Position) or not GKVec(state.Velocity) then return false end
 local now=os.clock()
 local pos,vel=state.Position,state.Velocity
 local prev=GKS.reboundSample
 local size=context.goal.Size
 local barY=context.goal.Position.Y+(GKVec(size) and size.Y*0.5 or 4)
 local rel=pos-root.Position
 local lateral=math.abs(rel:Dot(context.right))
 local depth=rel:Dot(context.forward)
 local nearKeeper=GKFlat(rel).Magnitude<=18 and depth>=-6 and depth<=30
 local descending=vel.Y<-0.6
 local crossedTop=prev and prev.pos.Y>=barY-1.6 and pos.Y<prev.pos.Y and descending
 local nearBar=math.abs(pos.Y-barY)<=2.8 or (prev and prev.pos.Y>=barY-1.6)
 if not nearKeeper or lateral>GKGoalHalfWidth(context)+6 or not nearBar or not descending then
  GKS.reboundSample={pos=pos,vel=vel,time=now}
  return false
 end
 local hitActor=false
 if type(GKS.blockerProvider)=="function" then
  local got,actors=pcall(GKS.blockerProvider,char,root)
  if got and type(actors)=="table" then
   for _,actor in ipairs(actors) do
    if actor.character~=char and GKVec(actor.pos) then
     local av=GKVec(actor.flatVel) and GKFlat(actor.flatVel) or Vector3.zero
     local offset=GKFlat(pos-actor.pos)
     local relative=GKFlat(vel)-av
     local speed2=relative:Dot(relative)
     local t=speed2>0.01 and math.clamp(-offset:Dot(relative)/speed2,0,0.45) or 0
     local future=pos+vel*t
     local actorFuture=actor.pos+av*t
     if GKFlat(future-actorFuture).Magnitude<3.2
      and math.abs(future.Y-actorFuture.Y)<4.5 then hitActor=true;break end
    end
   end
  end
 end
 GKS.reboundSample={pos=pos,vel=vel,time=now}
 if not crossedTop and not hitActor then return false end
 if GKS.jump and GKS.jump.airborne then
  GKS.reboundPending={time=now,position=pos,velocity=vel}
 elseif not GKS.jump then
  return GKJumpNow(char,root,hum,"CROSSBAR:"..tostring(state.ActionId or now))
 end
 return false
end

-- If the first jump is already airborne when the ball rebounds, hold the new
-- target briefly and take a second jump as soon as the keeper lands.
local function GKPendingReboundJump(char,root,hum,context)
 local pending=GKS.reboundPending
 if not pending or not context or GKS.jump or os.clock()-pending.time>0.85 then
  if pending and os.clock()-pending.time>0.85 then GKS.reboundPending=nil end
  return false
 end
 local okOwner,owner=GKMatchOwner()
 if not okOwner or owner~=nil then GKS.reboundPending=nil;return false end
 local ok,state=GKMatchMovementState()
 if not ok or type(state)~="table" or not GKVec(state.Position) or not GKVec(state.Velocity) then return false end
 local relative=state.Position-root.Position
 local height=relative.Y
 local lateral=math.abs(GKFlat(relative):Dot(context.right))
 if height<1.25 or height>11 or lateral>8.5 or GKFlat(relative).Magnitude>15 then return false end
 if state.Velocity.Y>2.5 then return false end
 local jumped=GKJumpNow(char,root,hum,"REBOUND_2:"..tostring(state.ActionId or pending.time))
 if jumped then GKS.reboundPending=nil end
 return jumped
end

-- Estimate whether a loose ball is about to cross the goal line.
local function GKLooseShotImminent(context,position,velocity)
 local rel=position-context.goal.Position
 local depth=rel:Dot(context.forward)
 local flatVelocity=GKFlat(velocity)
 local speed=flatVelocity.Magnitude
 local approach=flatVelocity:Dot(context.forward)
 local requiredApproach=-math.max(0.35, math.min(5, speed*0.22))
 if depth<=0 or speed<0.35 or approach>=requiredApproach then return false end
 local eta=depth / -approach
 if eta<=0 or eta>1.6 then return false end
 local side=rel:Dot(context.right)+GKFlat(velocity):Dot(context.right)*eta
 return math.abs(side)<=GKGoalHalfWidth(context)+2
end

-- Position fallback when the full physics snapshot is temporarily unavailable.
local function GKLooseFallback(char,root,hum,context)
 if not context or type(GKS.ballProvider)~="function" then return nil end
 local ok,owner,position,known,velocity=pcall(GKS.ballProvider)
 if not ok or not known or (owner~=nil and owner~=0) or not GKVec(position) then return nil end
 local now=os.clock()
 if not GKVec(velocity) then
  local last=GKS.looseSample
  if not last or now-last.time<0.04 or now-last.time>0.5 then
   if not last or now-last.time>=0.04 then GKS.looseSample={position=position,time=now} end
   return nil
  end
  velocity=(position-last.position)*(1/(now-last.time))
 end
 GKS.looseSample={position=position,time=now}
 local landedOk,landed=pcall(GKM.Controllers.IsLanded,char,hum)
 if not landedOk or not landed then return nil end
 return {character=char,root=root,humanoid=hum,context=context,landed=true,
  state={Position=position,Velocity=velocity},eta=nil}
end

-- Compare both distance and approximate arrival time before leaving the line.
local function GKCanWinLooseBall(position,char,root,players)
 if type(players)~="table" or not GKVec(position) or not root or not GKVec(root.Position) then return false end
 local distance=GKFlat(position-root.Position).Magnitude
 for _,other in ipairs(players) do
  if other.character~=char and other.root and other.root~=root and other.root.Parent and GKVec(other.root.Position) then
   local otherDistance=GKFlat(other.root.Position-position).Magnitude
   -- A tie or closer player, teammate or opponent, means do not chase.
   if otherDistance<=distance+0.5 then return false end
  end
 end
 return true
end
KEY.gkCancelLooseChase=function()
 if GKS.looseActive or GKS.stationaryActive or GKS.expandedChase then GKStopMove() end
 GKS.looseActive=false;GKS.stationaryActive=false;GKS.expandedChase=nil
end
-- Loose-ball chase area measured from our goal, in field-relative coordinates.
local function GKLooseChaseBounds(context,position)
 local relative=position-context.goal.Position
 local depth=relative:Dot(context.forward)
 return depth>=0 and depth<=60 and math.abs(relative:Dot(context.right))<=35
end
-- Estimate a moving loose-ball race before committing any movement. Recent
-- releases are treated as passes and left to the save logic instead.
KEY.gkMovingRaceTarget=function(char,root,context,position,velocity,players)
 if not char or not root or not context or not GKVec(position) or not GKVec(velocity)
  or type(players)~="table" then return nil end
 local speed=GKFlat(velocity).Magnitude
 if speed<=3 or speed>32 or (GKS.lastShotAt and os.clock()-GKS.lastShotAt<2)
  or os.clock()<(GKS.passSuppressUntil or 0) then return nil end
 local keeperSpeed=math.clamp(GKMoveSpeedEstimate(char,root),8,30)
 for t=0.15,2.01,0.15 do
  local point=position+GKFlat(velocity)*t
  if not GKLooseChaseBounds(context,point) then break end
  local ourTime=GKFlat(point-root.Position).Magnitude/keeperSpeed
  if ourTime<=t then
   local first=true
   for _,other in ipairs(players) do
    local rival=other.root
    if other.character~=char and rival and rival~=root and rival.Parent and GKVec(rival.Position) then
     local rivalSpeed=16
     if GKVec(rival.AssemblyLinearVelocity) then
      rivalSpeed=math.max(rivalSpeed,math.min(30,GKFlat(rival.AssemblyLinearVelocity).Magnitude))
     end
     local human=other.character and other.character.FindFirstChildOfClass and other.character:FindFirstChildOfClass("Humanoid")
     if human and type(human.WalkSpeed)=="number" then rivalSpeed=math.max(rivalSpeed,math.min(30,human.WalkSpeed)) end
     -- The rival might reach the ball earlier along its path, not only at
     -- our chosen destination. Include a small safety margin.
     for earlier=0,t,0.15 do
      local rivalPoint=position+GKFlat(velocity)*earlier
      if GKFlat(rivalPoint-rival.Position).Magnitude/rivalSpeed<=earlier+0.15 then
       first=false;break
      end
     end
     if not first then break end
    end
   end
   if first then return point end
  end
 end
 return nil
end
-- A receiver who can touch a cross before it reaches the keeper can change
-- its direction immediately. Keep the keeper available for the next shot.
KEY.gkReceiverCutsCross=function(ball,velocity,enemy,keeperTime)
 if not GKVec(ball) or not GKVec(velocity) or not enemy or enemy.opponent==false
  or not GKVec(enemy.pos) or not GKNum(keeperTime) or keeperTime<=0.08 then return false end
 local enemyVelocity=GKVec(enemy.flatVel) and GKFlat(enemy.flatVel) or Vector3.zero
 if enemyVelocity.Magnitude>24 then enemyVelocity=enemyVelocity.Unit*24 end
 local relative=GKFlat(velocity)-enemyVelocity
 local speed2=relative:Dot(relative)
 if speed2<1 then return false end
 local offset=GKFlat(enemy.pos-ball)
 local t=offset:Dot(relative)/speed2
 if t<0 or t>=keeperTime-0.08 then return false end
 local separation=GKFlat(ball+velocity*t-(enemy.pos+enemyVelocity*t)).Magnitude
 return separation<=3.5 and math.abs(ball.Y+velocity.Y*t-enemy.pos.Y)<=5.5
end
-- Intercept a moving cross or pass that will arrive near the keeper.
local function GKTryPassIntercept(f)
 if not f or not f.context or not f.state or not GKVec(f.state.Position) or not GKVec(f.state.Velocity)
  or not f.landed or GKS.jump or GKS.controller or GKInputActive() or GKBlocked(f.character,f.root)
  or os.clock()<GKS.nextActionAt then return false end
 local ball=f.state.Position
 -- This path intercepts non-shot crosses; saves on goal are handled separately.
 local racePlayers=KEY.gkAllRacePlayers(f.character,f.root)
 if not racePlayers or not GKCanWinLooseBall(ball,f.character,f.root,racePlayers) then return false end
 local velocity=GKFlat(f.state.Velocity)
 local speed=velocity.Magnitude
 if speed<5 or GKLooseShotImminent(f.context,ball,velocity)
  or (GKNum(f.eta) and f.eta>0 and f.eta<=1.6) then return false end
 local delta=GKFlat(ball-f.root.Position)
 local closestTime=-delta:Dot(velocity)/(speed*speed)
 if closestTime< -0.05 then return false end
 local time=math.clamp(closestTime,0,1.10)
 local projectedY=ball.Y+f.state.Velocity.Y*time-0.5*IS_Workspace.Gravity*time*time
 local horizontal=ball+velocity*time
 local point=Vector3.new(horizontal.X,math.max(f.root.Position.Y-3,projectedY),horizontal.Z)
 if f.world and GKNum(f.at) and GKM.Physics and type(GKM.Physics.GetStateAtTime)=="function" then
  local ok,state=pcall(GKM.Physics.GetStateAtTime,f.state,f.at+time,f.world,{})
  if ok and type(state)=="table" and GKVec(state.Position) then point=state.Position end
 end
 if point.Y>f.root.Position.Y+6 then
  if point.Y<=f.root.Position.Y+11 and time<=0.75
   and GKFlat(point-f.root.Position).Magnitude<=7.5 then
   return GKJumpNow(f.character,f.root,f.humanoid,"AIR_PASS")
  end
  return false
 end
 local rel=point-f.context.goal.Position
 local depth=rel:Dot(f.context.forward)
 if depth<GKFrontDepth(f.context) or depth>GKCfg.boxDepth-1
  or math.abs(rel:Dot(f.context.right))>GKGoalHalfWidth(f.context) then return false end
 local toPoint=GKFlat(point-f.root.Position)
 local distance=toPoint.Magnitude
 local walkSpeed=GKMoveSpeedEstimate(f.character,f.root)
 if distance>math.max(18,math.min(38,walkSpeed*1.1)) then return false end
 -- A pass can cross exactly through the keeper: choose the ball's current
 -- side instead of rejecting the save because the predicted offset is zero.
 local direction
 if distance<0.4 then direction=GKSafeDiveDirection(delta,f.context)
 else direction=toPoint.Unit end
 local closeSide=KEY.gkClosePassSide(f.root,f.context,ball,f.state.Velocity)
 if closeSide and delta.Magnitude<=16 then
  direction=f.context.right*closeSide
  if type(KEY.gkSideDiveInput)=="function" then direction=KEY.gkSideDiveInput(f.root,f.context,direction) end
 end
 if direction:Dot(f.context.forward)<-0.05 then return false end
 if type(GKS.threatProvider)~="function" then return false end
 local ok,enemies=pcall(GKS.threatProvider,f.character,f.root)
 if not ok or type(enemies)~="table" then return false end
 for _,enemy in ipairs(enemies) do
  if KEY.gkReceiverCutsCross(ball,f.state.Velocity,enemy,time) then return false end
  if GKVec(enemy.pos) then
   local v=GKVec(enemy.flatVel) and GKFlat(enemy.flatVel) or Vector3.zero
   if v.Magnitude>24 then v=v.Unit*24 end
   if GKFlat(enemy.pos+v*time-point).Magnitude<4 then return false end
  end
 end
 if not GKPathFree(f.root.Position+Vector3.new(0,1,0),direction*math.min(math.max(distance,1),3),GKExclusions(f.character)) then return false end
 -- Start walking into longer lanes, then dive when the ball is closer.
 if time>0.78 or distance>13 or delta.Magnitude>45 then
  if distance>1 and distance/walkSpeed<=time+0.15 then
   GKS.allowPositioning=false
   return GKWriteMove(f.character,direction)
  end
  return false
 end
 if KEY.gkShotTooFar(f.character,f.root,f.context,ball)
  or not KEY.gkShotStillLive(f) or KEY.gkWaitForBlock(f) then return false end
 if GKS.moveOwned then GKStopMove() end
 local beforeOk,previous=pcall(GKM.Controllers.GetMoveCommand,f.character)
 if not beforeOk or not GKVec(previous) then return false end
 local diveOk,started=pcall(function()
  GKM.Controllers.SetMoveCommand(f.character,direction)
  return GKM.Role.Dive()
 end)
 if f.character.Parent then pcall(GKM.Controllers.SetMoveCommand,f.character,previous) end
 GKS.moveOwned,GKS.moveChar=nil,nil
 if not diveOk or started~=true then return false end
 GKS.nextActionAt=os.clock()+GKM.Dive.Constants.RepeatDelaySeconds
 GKS.nextPlanAt=0
 return true
end

-- Chase a loose ball inside the keeper area when the keeper is closer.
local function GKTryLooseBall(f)
 if not f or not f.context or not f.state or not GKVec(f.state.Position) or not GKVec(f.state.Velocity)
  or not f.landed or GKS.jump or GKS.controller
  or GKInputActive() or GKBlocked(f.character,f.root) then return false end
 if f.eta and f.eta>0 and f.eta<=1.6 then return false end
 local position=f.state.Position
 local velocity=GKFlat(f.state.Velocity)
 if velocity.Magnitude>32 or position.Y>f.root.Position.Y+6
  or GKLooseShotImminent(f.context,position,velocity) then return false end
 local players=KEY.gkAllRacePlayers(f.character,f.root)
 if not players then KEY.gkCancelLooseChase();return false end
 local future
 if velocity.Magnitude>3 then
  future=KEY.gkMovingRaceTarget(f.character,f.root,f.context,position,velocity,players)
 else
  future=position+velocity*0.12
  if not GKCanWinLooseBall(position,f.character,f.root,players)
   or not GKCanWinLooseBall(future,f.character,f.root,players) then future=nil end
 end
 if not future or not GKLooseChaseBounds(f.context,future) then
  KEY.gkCancelLooseChase();return false
 end
 local offset=GKFlat(future-f.root.Position)
 local distance=offset.Magnitude
 if distance<0.5 then return false end
 local direction=offset.Unit
 local exclusions=GKExclusions(f.character)
 if not GKPathFree(f.root.Position+Vector3.new(0,1,0),direction*math.min(distance,4),exclusions) then
  local detour=GKDetourSide(f.root,f.context,exclusions)
  if not GKVec(detour) or detour.Magnitude<0.1 then return false end
  direction=detour.Unit
 end
 local function approach()
  GKS.allowPositioning=false
  local moving=GKWriteMove(f.character,direction)
  if moving then GKS.expandedChase={character=f.character,context=f.context,expires=os.clock()+2} end
  return moving
 end
 if distance>6.5 or direction:Dot(f.context.forward)<-0.05 then return approach() end
 if os.clock()<GKS.nextActionAt or os.clock()<(GKS.wallShotUntil or 0) then return approach() end
 if GKS.moveOwned then GKStopMove() end
 local okBefore,previous=pcall(GKM.Controllers.GetMoveCommand,f.character)
 if not okBefore or not GKVec(previous) then return approach() end
 local okDive,started=pcall(function()
  GKM.Controllers.SetMoveCommand(f.character,direction)
  return GKM.Role.Dive()
 end)
 if f.character.Parent then pcall(GKM.Controllers.SetMoveCommand,f.character,previous) end
 GKS.moveOwned,GKS.moveChar=nil,nil
 if not okDive or started~=true then return approach() end
 GKS.nextActionAt=os.clock()+GKM.Dive.Constants.RepeatDelaySeconds
 GKS.nextPlanAt=0
 return true
end

-- Stationary loose balls do not need the shot-trajectory planner.
local function GKStationaryBall(char,root,hum,context)
 if not context or type(GKS.ballProvider)~="function"
  or GKS.jump or GKS.controller or GKInputActive() or GKBlocked(char,root) then return false end
 local ok,owner,position,known,velocity=pcall(GKS.ballProvider)
 if not ok or not known or (owner~=nil and owner~=0) or not GKVec(position) then
  GKS.stationaryBall=nil
  return false
 end
 local now=os.clock()
 -- A renderer can briefly retain the old target velocity after the ball stops.
 local requiredStill=GKVec(velocity) and GKFlat(velocity).Magnitude>3 and 0.35 or 0.06
 local sample=GKS.stationaryBall
 if not sample or sample.character~=char or GKFlat(position-sample.position).Magnitude>0.45
  or math.abs(position.Y-sample.position.Y)>0.45 then
  GKS.stationaryBall={character=char,position=position,since=now}
  return false
 end
 if now-sample.since<requiredStill then return false end
 local landedOk,landed=pcall(GKM.Controllers.IsLanded,char,hum)
 if not landedOk or not landed or position.Y>root.Position.Y+5 then return false end
 if not GKLooseChaseBounds(context,position) then return false end
 local offset=GKFlat(position-root.Position)
 local distance=offset.Magnitude
 local players=KEY.gkAllRacePlayers(char,root)
 if not players or not GKCanWinLooseBall(position,char,root,players) then
  KEY.gkCancelLooseChase()
  return false
 end
 local direction=distance>0.1 and offset.Unit or context.forward
 local function approach()
  if distance<1.2 then return false end
  local exclusions=GKExclusions(char)
  local pathOk,free=pcall(GKPathFree,root.Position+Vector3.new(0,1,0),direction*math.min(distance,3),exclusions)
  if pathOk and not free then
   local detourOk,detour=pcall(GKDetourSide,root,context,exclusions)
   if detourOk and GKVec(detour) and detour.Magnitude>0.1 then direction=detour.Unit
   else return false end
  elseif not pathOk then return false end
  GKS.allowPositioning=false
  local moving=GKWriteMove(char,direction)
  if moving then GKS.expandedChase={character=char,context=context,expires=os.clock()+2} end
  return moving
 end
 if distance>6.5 or direction:Dot(context.forward)<-0.05 then return approach() end
 if now<GKS.nextActionAt or now<(GKS.nextStationaryDive or 0)
  or now<(GKS.wallShotUntil or 0) then return approach() end
 GKS.nextStationaryDive=now+0.25
 if GKS.moveOwned then GKStopMove() end
 local beforeOk,previous=pcall(GKM.Controllers.GetMoveCommand,char)
 if not beforeOk or not GKVec(previous) then return approach() end
 local diveOk,started=pcall(function()
  GKM.Controllers.SetMoveCommand(char,direction)
  return GKM.Role.Dive()
 end)
 if char.Parent then pcall(GKM.Controllers.SetMoveCommand,char,previous) end
 GKS.moveOwned,GKS.moveChar=nil,nil
 if not diveOk or started~=true then return approach() end
 GKS.nextActionAt=now+GKM.Dive.Constants.RepeatDelaySeconds
 GKS.nextPlanAt=0
 return true
end

-- Return on-target shots only; ignore trajectories heading outside the frame.
local function GKIncomingGoalThreat(context,root,frame)
 if not context or not context.goal or not GKVec(context.goal.Position) then return nil end
 local position,velocity,crossing,eta
 if frame and frame.state and GKVec(frame.state.Position) and GKVec(frame.state.Velocity)
  and GKNum(frame.eta) and frame.eta>0 and GKVec(frame.goalPosition) then
  position,velocity,crossing,eta=frame.state.Position,frame.state.Velocity,frame.goalPosition,frame.eta
 else
  if type(GKS.ballProvider)~="function" then return nil end
  local ok,owner,pos,known,vel=pcall(GKS.ballProvider)
  if not ok or not known or (owner~=nil and owner~=0) or not GKVec(pos) or not GKVec(vel) then return nil end
  local flatVelocity=GKFlat(vel)
  local speed=flatVelocity.Magnitude
  local depth=GKFlat(pos-context.goal.Position):Dot(context.forward)
  local toward=flatVelocity:Dot(context.forward)
  local requiredApproach=-math.max(0.35, math.min(5, speed*0.22))
  if depth<=0 or speed<0.35 or toward>=requiredApproach then return nil end
  eta=depth / -toward
  if eta<=0 or eta>1.6 then return nil end
  position,velocity=pos,vel
  local y=pos.Y+vel.Y*eta-0.5*IS_Workspace.Gravity*eta*eta
  crossing=Vector3.new(pos.X+vel.X*eta,math.max(root.Position.Y-3,y),pos.Z+vel.Z*eta)
 end
 local flatVelocity=GKFlat(velocity)
 local speed=flatVelocity.Magnitude
 local requiredApproach=-math.max(0.35, math.min(5, speed*0.22))
 if eta>1.6 or speed<0.35 then return nil end
 -- A ball can initially travel sideways and still curve into goal. Only
 -- override the straight-line approach gate if physics confirms the crossing.
 local physicsCrossing=false
 if frame and frame.state and frame.world and GKNum(frame.at) and GKM.Physics
  and type(GKM.Physics.GetStateAtTime)=="function" then
  local ok,future=pcall(GKM.Physics.GetStateAtTime,frame.state,frame.at+eta,frame.world,{})
  if ok and type(future)=="table" and GKVec(future.Position) then
   local initialDepth=(position-context.goal.Position):Dot(context.forward)
   local finalDepth=(future.Position-context.goal.Position):Dot(context.forward)
   if math.abs(finalDepth)<=2 and initialDepth>finalDepth+0.5 then
    crossing=future.Position;physicsCrossing=true
   end
  end
 end
 if flatVelocity:Dot(context.forward)>=requiredApproach and not physicsCrossing then return nil end
 local rel=crossing-context.goal.Position
 if math.abs(rel:Dot(context.right))>GKGoalHalfWidth(context)+0.5 then return nil end
 local size=context.goal.Size
 if GKVec(size) then
  local halfHeight=math.max(1,size.Y*0.5)
  if crossing.Y>context.goal.Position.Y+halfHeight+0.5
   or crossing.Y<context.goal.Position.Y-halfHeight-1 then return nil end
 end
 if GKWallOnlyPath(context,position,crossing,root.Parent) then return nil end
 local lead=math.min(0.18,eta*0.5)
 local target=position+velocity*lead
 if frame and frame.state and frame.world and GKNum(frame.at) and GKM.Physics
  and type(GKM.Physics.GetStateAtTime)=="function" then
  local ok,predicted=pcall(GKM.Physics.GetStateAtTime,frame.state,frame.at+lead,frame.world,{})
  if ok and type(predicted)=="table" and GKVec(predicted.Position) then target=predicted.Position end
 end
 return target,eta,position
end

KEY.gkSideDiveInput=function(root,context,desired,allowBack)
 local camera=IS_Workspace.CurrentCamera
   if not camera or not root.CFrame or not GKM.Dive
  or type(GKM.Dive.GetDirectionChoiceByName)~="function"
  or type(GKM.Dive.GetWorldDirection)~="function"
  or type(GKM.Dive.GetDirectionChoice)~="function" then return desired end
 local basis=camera.CFrame
 local facing=GKUnit(root.CFrame.LookVector,context.forward)
 desired=allowBack and GKUnit(desired,context.forward) or GKSafeDiveDirection(desired,context)
 local best,score=nil,-math.huge
 local side=desired:Dot(context.right)
 local tokens=not allowBack and math.abs(side)>=0.55 and {"L","R"}
  or {"F","L","R","LF","RF","B","LB","RB"}
 for _,token in ipairs(tokens) do
  local ok,choice=pcall(GKM.Dive.GetDirectionChoiceByName,token)
  if ok and choice then
   local got,world=pcall(GKM.Dive.GetWorldDirection,choice,basis,facing)
   if got and GKVec(world) and GKFlat(world).Magnitude>0.01 then
    world=GKFlat(world).Unit
    local verified,selected=pcall(GKM.Dive.GetDirectionChoice,world,basis,facing)
    local alignment=world:Dot(desired)
    if verified and selected and selected.Name==choice.Name
     and (allowBack or world:Dot(context.forward)>=-0.05) and alignment>score then best,score=world,alignment end
   end
  end
 end
 return best or (allowBack and desired or GKSafeDiveDirection(desired,context))
end

-- Slow central passes must enter a reachable window before the emergency
-- dive; ordinary planning and positioning can continue in the meantime.
KEY.gkFrontPassDiveReady=function(root,context,position,velocity)
 if not root or not context or not GKVec(position) or not GKVec(velocity) then return true end
 local offset=GKFlat(position-root.Position)
 local v=GKFlat(velocity)
 local depth=offset:Dot(context.forward)
 local side=math.abs(offset:Dot(context.right))
 local toward=-v:Dot(context.forward)
 if v.Magnitude>42 or depth<=0 or toward<=0.35
  or side>GKGoalHalfWidth(context)*0.65 then return true end
 local arrival=depth/toward
 local crossingSide=offset:Dot(context.right)+v:Dot(context.right)*arrival
 if math.abs(crossingSide)>=1.2 and math.abs(crossingSide)<=GKGoalHalfWidth(context) then
  return depth<=14 or arrival<=0.65
 end
 return depth<=11 or arrival<=0.50
end

-- Match bots use negative owner IDs. Only use the shorter reaction window
-- briefly after that bot releases the ball; all goal and wall checks remain.
KEY.gkRecentBotShot=function()
 local owner,at=GKS.lastShotOwner,GKS.lastShotAt
 local age=type(at)=="number" and os.clock()-at or math.huge
 return type(owner)=="number" and owner<0 and age>=0 and age<2
end

-- Use a short authoritative velocity sample to recognize actual bending;
-- changing direction in a single unverified frame is not enough.
KEY.gkConfirmedCurve=function(frame)
 if not frame or not frame.state or not GKVec(frame.state.Velocity) or not frame.world
  or not GKNum(frame.at) or not GKNum(frame.eta) or frame.eta<=0
  or not GKM.Physics or type(GKM.Physics.GetStateAtTime)~="function" then return false end
 local initial=GKFlat(frame.state.Velocity)
 if initial.Magnitude<8 then return false end
 local lead=math.min(0.30,frame.eta*0.5)
 if lead<0.05 then return false end
 local ok,future=pcall(GKM.Physics.GetStateAtTime,frame.state,frame.at+lead,frame.world,{})
 if not ok or type(future)~="table" or not GKVec(future.Velocity) then return false end
 local later=GKFlat(future.Velocity)
 return later.Magnitude>=4 and initial.Unit:Dot(later.Unit)<0.995
end

local function GKLastChanceDive(char,root,context,frame,quickTwoAttacker)
 if not context or GKS.controller or os.clock()<GKS.nextActionAt
  or os.clock()<(GKS.lastRescueAt or 0) or GKInputActive() or GKBlocked(char,root) then return false end
 local ownerOk,owner=GKMatchOwner()
 if not ownerOk or (owner~=nil and owner~=0) then return false end
 local target,eta,currentBall=GKIncomingGoalThreat(context,root,frame)
 if not target or not eta then return false end
 if not GKVec(currentBall) or KEY.gkShotTooFar(char,root,context,currentBall)
  or not KEY.gkShotStillLive(frame)
  or (frame and not quickTwoAttacker and KEY.gkWaitForBlock(frame,eta<=0.25)) then return false end
 -- Long shots need positioning, not a backwards panic dive. Wait until the
 -- projected contact is close enough to be reachable.
 local shotDistance=GKFlat(currentBall-root.Position).Magnitude
 if shotDistance>38 and eta>0.78 then return false end
 local liveOffset=GKFlat(currentBall-root.Position)
 if liveOffset:Dot(context.forward)<-0.75 then return false end
 local passVelocity=frame and frame.state and frame.state.Velocity
 if not GKVec(passVelocity) and type(GKS.ballProvider)=="function" then
  local read,_,_,known,v=pcall(GKS.ballProvider)
  if read and known and GKVec(v) then passVelocity=v end
 end
 local botShot=KEY.gkRecentBotShot() and GKVec(passVelocity) and GKFlat(passVelocity).Magnitude>=18
 local curveShot=frame and KEY.gkConfirmedCurve(frame)
 if GKVec(passVelocity) and not (quickTwoAttacker and eta<=0.65)
  and not (botShot and eta<=0.85) and not (curveShot and eta<=0.90)
  and not KEY.gkFrontPassDiveReady(root,context,currentBall,passVelocity) then return false end
 local delta=GKFlat(target-root.Position)
 if delta.Magnitude<0.1 then delta=GKFlat(context.goal.Position-root.Position) end
 if delta.Magnitude<0.1 then delta=context.forward end
 if GKS.moveOwned then GKStopMove() end
 local okBefore,previous=pcall(GKM.Controllers.GetMoveCommand,char)
 if not okBefore or not GKVec(previous) then return false end
 local direction=GKSafeDiveDirection(delta,context)
 -- Close shots are easier to block by diving across the goal toward the
 -- predicted crossing, even when the ball is almost directly in front.
 if frame and GKVec(frame.goalPosition) and liveOffset.Magnitude<=16 then
  local side=delta:Dot(context.right)
  if math.abs(side)<=1.2 then side=(frame.goalPosition-root.Position):Dot(context.right) end
  if math.abs(side)>1.2 then
   local forward=delta:Dot(context.forward)
   local lateral=context.right*(side>0 and 1 or -1)
   -- Keep a slow half-side shot in front of the keeper instead of diving
   -- around it.  The lateral component still wins, but never erases the
   -- predicted forward crossing.
   local direct=GKUnit(delta,context.forward)
   local lateralWeight=math.clamp(math.abs(side)/(math.abs(side)+math.abs(forward)+0.001),0.35,0.68)
   direction=GKUnit(direct*(1-lateralWeight)+lateral*lateralWeight,direct)
  end
 end
 local lateralGap=delta:Dot(context.right)
 local forwardGap=math.abs(delta:Dot(context.forward))
 local topSideSave=false
 local topPoint=frame and frame.goalPosition
 if frame and frame.state and GKVec(topPoint) and GKVec(frame.state.Position) then
  local size=context.goal.Size
  local halfHeight=GKVec(size) and math.max(1,size.Y*0.5) or 5
  local goalSide=(topPoint-context.goal.Position):Dot(context.right)
  local keeperSide=(topPoint-root.Position):Dot(context.right)
  if topPoint.Y>=context.goal.Position.Y+halfHeight*0.20
   and math.abs(goalSide)>=GKGoalHalfWidth(context)*0.45 and math.abs(keeperSide)>=1 then
   direction=context.right*(keeperSide>0 and 1 or -1)
   topSideSave=true
  end
 end
 local closeSide=GKVec(passVelocity) and KEY.gkClosePassSide(root,context,currentBall,passVelocity)
 if not topSideSave and closeSide then
  direction=context.right*closeSide
 elseif not topSideSave and liveOffset.Magnitude<=20 and math.abs(lateralGap)>=2.5
  and math.abs(lateralGap)>=forwardGap*0.50 then
  direction=context.right*(lateralGap>0 and 1 or -1)
 elseif not topSideSave and math.abs(lateralGap)<1.75 and liveOffset:Dot(context.forward)>0 then
  direction=context.forward
 end
 direction=KEY.gkSideDiveInput(root,context,direction)
 GKS.lastRescueAt=os.clock()+0.15
 local ok,started=pcall(function()
  GKM.Controllers.SetMoveCommand(char,direction)
  return GKM.Role.Dive()
 end)
 if char.Parent then pcall(GKM.Controllers.SetMoveCommand,char,previous) end
 GKS.moveOwned,GKS.moveChar=nil,nil
 if not ok or started~=true then
  if quickTwoAttacker then GKS.lastRescueAt=os.clock()+0.03 end
  return false
 end
 GKS.nextActionAt=os.clock()+GKM.Dive.Constants.RepeatDelaySeconds
 GKS.nextPlanAt=0
 return true
end

-- Handle live on-target shots grazing the keeper before the planner can
-- discard a near-zero contact time or wait for a more distant interception.
local function GKCloseShotApproach(root,position,velocity)
 local offset=GKFlat(position-root.Position)
 local v=GKFlat(velocity)
 local speed2=v:Dot(v)
 if offset.Magnitude>6 or speed2<4 then return false end
 local t=math.clamp(-offset:Dot(v)/speed2,0,0.3)
 return (offset+v*t).Magnitude<=4.25
end
local function GKCloseShotDive(char,root,context,owner,ownerKnown)
 if not context or not ownerKnown or owner~=nil or GKS.controller or GKInputActive()
  or GKBlocked(char,root) or os.clock()<GKS.nextActionAt
  or os.clock()<(GKS.lastRescueAt or 0) or type(GKS.ballProvider)~="function" then return false end
 local ok,ballOwner,position,known,velocity=pcall(GKS.ballProvider)
 if not ok or not known or (ballOwner~=nil and ballOwner~=0)
  or not GKVec(position) or not GKVec(velocity)
  or position.Y>root.Position.Y+5 or position.Y<root.Position.Y-3
  or not GKCloseShotApproach(root,position,velocity) then return false end
 -- Reuse the goal-opening and wall checks; ground bounces are not walls.
 if not GKIncomingGoalThreat(context,root,nil) or not KEY.gkShotStillLive(nil) then return false end
 local offset=GKFlat(position-root.Position)
 local side=offset:Dot(context.right)
 local desired=math.abs(side)>0.8 and context.right*(side>0 and 1 or -1) or context.forward
 local direction=KEY.gkSideDiveInput(root,context,desired)
 local beforeOk,previous=pcall(GKM.Controllers.GetMoveCommand,char)
 if not beforeOk or not GKVec(previous) then return false end
 if GKS.moveOwned then GKStopMove() end
 GKS.lastRescueAt=os.clock()+0.15
 local okDive,started=pcall(function()
  GKM.Controllers.SetMoveCommand(char,direction)
  return GKM.Role.Dive()
 end)
 if char.Parent then pcall(GKM.Controllers.SetMoveCommand,char,previous) end
 GKS.moveOwned,GKS.moveChar=nil,nil
 if not okDive or started~=true then
  GKS.lastRescueAt=os.clock()+0.03
  return false
 end
 GKS.nextActionAt=os.clock()+GKM.Dive.Constants.RepeatDelaySeconds
 GKS.nextPlanAt=0
 return true
end

-- Fast return shots after a pass can arrive before the next positioning plan.
-- Only use an actual live goal-crossing prediction and two nearby opponents;
-- the existing emergency save still validates walls, direction and cooldown.
local function GKQuickTwoAttackerSave(char,root,hum,context,owner,ownerKnown)
 if not ownerKnown or (owner~=nil and owner~=0) or not context or type(GKS.threatProvider)~="function" then return false end
 local ok,enemies=pcall(GKS.threatProvider,char,root)
 if not ok or type(enemies)~="table" then return false end
 local gotBall,ball=GKMatchBallPosition()
 if not gotBall or not GKVec(ball) then return false end
 local count=0
 for _,enemy in ipairs(enemies) do
  if enemy.opponent~=false and not enemy.keeper and GKVec(enemy.pos)
   and GKFlat(enemy.pos-context.goal.Position).Magnitude<=16
   and GKFlat(enemy.pos-ball).Magnitude<=18 then
   count=count+1
   if count>=2 then break end
  end
 end
 if count<2 then return false end
 local got,frame=pcall(GKSnapshot,char,root,hum)
 if not got or not frame then
  -- The ball can be struck again between snapshot reads after a cross.
  -- Use the live ball provider only when the snapshot is unavailable;
  -- GKLastChanceDive still checks the goal, walls, direction and cooldown.
  local _,eta,position=GKIncomingGoalThreat(context,root,nil)
  if GKNum(eta) and eta>0 and eta<=0.65 and GKVec(position)
   and GKFlat(position-root.Position).Magnitude<=30 then
   return GKLastChanceDive(char,root,context,nil,true)
  end
  return false
 end
 if not GKNum(frame.eta) or frame.eta<=0 or frame.eta>0.65
  or not frame.state or not GKVec(frame.state.Position) or not GKVec(frame.state.Velocity)
  or GKFlat(frame.state.Position-root.Position).Magnitude>30
  or not GKVec(frame.goalPosition) or not GKInsideGoalOpening(context,frame.goalPosition) then return false end
 return GKLastChanceDive(char,root,context,frame,true)
end

-- Immediate on-target shots should not wait for a second nearby player to
-- qualify as a 2v1. Keep the ordinary live-ball, wall and blocker checks.
KEY.gkQuickLiveShot=function(char,root,hum,context,owner,ownerKnown)
 if not ownerKnown or (owner~=nil and owner~=0) or not context then return false end
 local ok,frame=pcall(GKSnapshot,char,root,hum)
 if ok and frame and GKNum(frame.eta) then
  if not frame.state or not GKVec(frame.state.Position) or not GKVec(frame.state.Velocity) then return false end
  -- Fast shots from either bots or players need more lead time. Slower
  -- passes retain the previous window so the keeper does not dive early.
  local speed=GKFlat(frame.state.Velocity).Magnitude
  local fast=speed>=35
  local botShot=KEY.gkRecentBotShot() and speed>=18
  local curveShot=KEY.gkConfirmedCurve(frame)
  local maxEta=fast and 1.00 or (curveShot and 0.90 or (botShot and 0.82 or 0.65))
  local maxDistance=fast and 34 or ((curveShot or botShot) and 32 or 26)
  if frame.eta<=0 or frame.eta>maxEta
   or GKFlat(frame.state.Position-root.Position).Magnitude>maxDistance
   or not GKVec(frame.goalPosition) or not GKInsideGoalOpening(context,frame.goalPosition)
   or KEY.gkWaitForBlock(frame,true) then return false end
  return GKLastChanceDive(char,root,context,frame,true)
 end
 local _,eta,position=GKIncomingGoalThreat(context,root,nil)
 local botShot=KEY.gkRecentBotShot()
 local fallbackLimit=botShot and 0.65 or (frame and 0.35 or 0.50)
 local fallbackDistance=botShot and 26 or 22
 if not GKNum(eta) or eta<=0 or eta>fallbackLimit or not GKVec(position)
  or GKFlat(position-root.Position).Magnitude>fallbackDistance then return false end
 -- If authoritative motion is available, check players in its path even
 -- while the full prediction snapshot is temporarily unavailable.
 local stateOk,state=GKMatchMovementState()
 if stateOk and type(state)=="table" and GKVec(state.Position) and GKVec(state.Velocity)
  and KEY.gkWaitForBlock({character=char,root=root,state=state,flightKey="QUICK_LIVE"},true) then return false end
 return GKLastChanceDive(char,root,context,nil,true)
end

-- A close shot travelling almost parallel to the goal line may never cross
-- the prediction plane. Cover it when its actual path passes the keeper.
local function GKCurvedSideIntercept(f)
 local step=GKCfg.rushCurvedSampleStep or 0.025
 local horizon=GKCfg.rushCurvedHorizon or 0.80
 if not f.at or not f.world then return nil end
 local state=f.state
 local a,b={},{}
 local best=nil
 local t=0
 while t<horizon-GKCfg.tiny do
  t=math.min(horizon,t+step)
  local out=state==a and b or a
  local ok,nextState=pcall(GKM.Physics.GetStateAtTime,state,f.at+t,f.world,out)
  if not ok or type(nextState)~="table" or not GKVec(nextState.Position) then break end
  state=nextState
  local position=state.Position
  local delta=GKFlat(position-f.root.Position)
  local distance=delta.Magnitude
  local front=delta:Dot(f.context.forward)
  local side=delta:Dot(f.context.right)
  local rel=position-f.context.goal.Position
  local inMouth=math.abs(rel:Dot(f.context.right))<=GKGoalHalfWidth(f.context)+3
   and rel:Dot(f.context.forward)>=-2 and rel:Dot(f.context.forward)<=16
  local yOK=position.Y<=f.root.Position.Y+6 and position.Y>=f.root.Position.Y-3
  if inMouth and yOK and front>=-0.75 and distance>=0.5 and distance<=18
   and math.abs(side)>=3 and math.abs(side)>=math.abs(front) then
   local speed=GKVec(state.Velocity) and GKFlat(state.Velocity).Magnitude or 0
   if speed>=1.0 then
    local score=distance+math.abs(front)*0.04
    if not best or score<best.score then
     best={position=position,delta=delta,side=side,t=t,speed=speed,score=score}
    end
   end
  end
 end
 return best
end

KEY.gkTrySideShot=function(f)
 if not f or not f.context or not f.state or not GKVec(f.state.Position) or not GKVec(f.state.Velocity)
  or not f.landed or GKS.jump or GKS.controller or GKInputActive() or GKBlocked(f.character,f.root)
  or os.clock()<GKS.nextActionAt then return false end
 -- Do not start a side save from midfield. Once the shot is in the keeper
 -- lane, sample the authoritative physics state so curves and wall deflections
 -- are followed instead of extrapolating one straight velocity.
 local currentDelta=GKFlat(f.state.Position-f.root.Position)
 local currentFront=currentDelta:Dot(f.context.forward)
 local currentSide=currentDelta:Dot(f.context.right)
 local currentRel=f.state.Position-f.context.goal.Position
 if currentFront< -0.75 or currentDelta.Magnitude>20 or currentDelta.Magnitude<0.5
  or math.abs(currentSide)<3 or math.abs(currentSide)<math.abs(currentFront)*0.75
  or f.state.Position.Y>f.root.Position.Y+6 or f.state.Position.Y<f.root.Position.Y-3
  or math.abs(currentRel:Dot(f.context.right))>GKGoalHalfWidth(f.context)+3
  or currentRel:Dot(f.context.forward)<-2 or currentRel:Dot(f.context.forward)>16 then return false end
 local predicted=GKCurvedSideIntercept(f)
 if predicted and GKWallOnlyPath(f.context,f.state.Position,predicted.position,f.character) then return false end
 local position=predicted and predicted.position or f.state.Position
 local delta=predicted and predicted.delta or currentDelta
 local side=predicted and predicted.side or currentSide
 local t=predicted and predicted.t or 0
 local velocity=GKFlat(f.state.Velocity)
 local speed=predicted and math.max(predicted.speed,8) or velocity.Magnitude
 if not predicted then
  if speed<8 then return false end
  t=-delta:Dot(velocity)/(speed*speed)
  if t<0 or t>0.65 or (delta+velocity*t).Magnitude>5.5 then return false end
 end
 if KEY.gkShotTooFar(f.character,f.root,f.context,position)
  or not KEY.gkShotStillLive(f) or KEY.gkWaitForBlock(f,t<=0.25) then return false end
 -- Side shots arrive diagonally.  A pure left/right command lets the keeper
 -- travel past the ball, so blend the lateral dive with the actual predicted
 -- intercept vector and then quantize it to the nearest legal dive choice.
 local direct=GKUnit(GKFlat(position-f.root.Position),f.context.forward)
 local lateral=f.context.right*(side>0 and 1 or -1)
 local forwardAmount=math.clamp(math.abs(delta:Dot(f.context.forward))/10,0.25,0.70)
 local desired=GKUnit(lateral*(1-forwardAmount)+direct*forwardAmount,direct)
 if math.abs(side)>=2.5 and math.abs(side)>=math.abs(delta:Dot(f.context.forward))*0.50 then
  desired=lateral
 end
 local direction=KEY.gkSideDiveInput(f.root,f.context,desired)
 if GKS.moveOwned then GKStopMove() end
 local okBefore,previous=pcall(GKM.Controllers.GetMoveCommand,f.character)
 if not okBefore or not GKVec(previous) then return false end
 local ok,started=pcall(function()
  GKM.Controllers.SetMoveCommand(f.character,direction)
  return GKM.Role.Dive()
 end)
 if f.character.Parent then pcall(GKM.Controllers.SetMoveCommand,f.character,previous) end
 GKS.moveOwned,GKS.moveChar=nil,nil
 if not ok or started~=true then return false end
 GKS.nextActionAt=os.clock()+GKM.Dive.Constants.RepeatDelaySeconds
 GKS.nextPlanAt=0
 return true
end

-- Attempt a side-wall save only when a sampled dive intersects the ball.
KEY.gkValidatedWallDive=function(char,root,hum,minContact)
 local frame=GKSnapshot(char,root,hum)
 if not frame or not frame.eta or frame.eta<=GKCfg.goalBuffer
  or not frame.state or not GKVec(frame.state.Position)
  or KEY.gkShotTooFar(char,root,frame.context,frame.state.Position)
  or not KEY.gkShotStillLive(frame) or KEY.gkWaitForBlock(frame,false) then return false end
 local horizon=math.min(GKM.Dive.Constants.HitboxCurveSeconds,frame.eta-GKCfg.goalBuffer)
 if horizon<=0 then return false end
 local points=GKSampleFlight(frame,horizon)
 local best,bestTime=nil,math.huge
 for _,name in ipairs({"left","right","forward"}) do
  local plan=GKMakeDive(frame,"DIVE",0,name)
  local hit=GKInspect(frame,plan,points,true)
  -- Leave a small execution margin; a contact that is effectively already
  -- past should not trigger a desperate rebound dive.
  if hit and hit.time and hit.time>=math.max(0.10,(minContact or 0)-0.025)
   and hit.time<bestTime then best,bestTime=plan,hit.time end
 end
 if not best then return false end
 return GKRequestDive(frame,best,false)
end

-- Read the predicted lateral reversal before it reaches a side wall.
KEY.gkEarlySideWallDive=function(char,root,hum,context,owner,ownerKnown)
 if not context or not context.goal or not ownerKnown or (owner~=nil and owner~=0)
  or GKS.controller or GKInputActive() or GKBlocked(char,root)
  or os.clock()<(GKS.nextActionAt or 0) then return false end
 local ok,state,world=GKMatchMovementState()
 if not ok or not world or type(state)~="table" or not GKVec(state.Position)
  or not GKVec(state.Velocity) or GKFlat(state.Velocity).Magnitude<4 then return false end
 local clockOk,at=pcall(GKM.Clock.GetSmoothedServerTime)
 if not clockOk or not GKNum(at) then return false end
 local previous=state
 for t=0.025,0.35,0.025 do
  local valid,nextState=pcall(GKM.Physics.GetStateAtTime,state,at+t,world,{})
  if not valid or type(nextState)~="table" or not GKVec(nextState.Position)
   or not GKVec(nextState.Velocity) then break end
  local before=previous.Velocity:Dot(context.right)
  local after=nextState.Velocity:Dot(context.right)
  local offset=GKFlat(nextState.Position-context.goal.Position)
  local side=math.abs(offset:Dot(context.right))
  if math.abs(before)>3 and before*after<0 and side>=GKGoalHalfWidth(context)*0.70
   and offset.Magnitude<=45 then
   return KEY.gkValidatedWallDive(char,root,hum,t)
  end
  previous=nextState
 end
 return false
end

-- An observed post rebound gets its own short-lived intercept. The normal
-- wall guard remains in place for trajectories that have not hit a post.
local function GKPostRebound(char,root,context,owner,ownerKnown)
 if not context or not context.goal or not ownerKnown or (owner~=nil and owner~=0) then
  GKS.postSample=nil;GKS.postReboundUntil=nil;GKS.postPredicted=nil;return false
 end
 local ok,state,world=GKMatchMovementState()
 if not ok or type(state)~="table" or not GKVec(state.Position) or not GKVec(state.Velocity) then return false end
 local now=os.clock()
 local p,v=state.Position,state.Velocity
 local rel=p-context.goal.Position
 local side=rel:Dot(context.right)
 local depth=rel:Dot(context.forward)
 local half=GKGoalHalfWidth(context)
 local size=context.goal.Size
 local halfHeight=GKVec(size) and math.max(1,size.Y*0.5) or 5
 local prev=GKS.postSample
 GKS.postSample={position=p,velocity=v,time=now}
 local nearPost=math.abs(math.abs(side)-half)<=4 and depth>=-3 and depth<=5
  and math.abs(rel.Y)<=halfHeight+2
 local wasNear=false
 if prev and now-prev.time<=0.25 then
  local old=prev.position-context.goal.Position
  wasNear=math.abs(math.abs(old:Dot(context.right))-half)<=4
   and old:Dot(context.forward)>=-3 and old:Dot(context.forward)<=5
   and math.abs(old.Y)<=halfHeight+2
 end
 local inward=v:Dot(context.right)*side < -0.5
 local oldSideVelocity=prev and prev.velocity:Dot(context.right) or 0
 local sideVelocity=v:Dot(context.right)
 local reversed=prev and math.abs(oldSideVelocity)>0.8 and oldSideVelocity*sideVelocity<0
 if (nearPost or wasNear) and inward and reversed then
  GKS.postReboundUntil=now+0.55;GKS.postPredicted=nil
 end
 if now>=(GKS.postReboundUntil or 0) and world and GKFlat(p-context.goal.Position).Magnitude<38
  and GKFlat(v).Magnitude>3 and now>=(GKS.nextPostPredict or 0)
  and GKM.Physics and type(GKM.Physics.GetStateAtTime)=="function" then
  GKS.nextPostPredict=now+0.05;GKS.postPredicted=nil
  local clockOk,at=pcall(GKM.Clock.GetSmoothedServerTime)
  if clockOk and GKNum(at) then
   local old=state
   for t=0.05,0.50,0.05 do
    local futureOk,future=pcall(GKM.Physics.GetStateAtTime,state,at+t,world,{})
    if not futureOk or type(future)~="table" or not GKVec(future.Position) or not GKVec(future.Velocity) then break end
    local b=future.Position-context.goal.Position
    local bs=b:Dot(context.right)
    local bd=b:Dot(context.forward)
    local va=old.Velocity:Dot(context.right)
    local vb=future.Velocity:Dot(context.right)
    if math.abs(math.abs(bs)-half)<=3 and bd>=-3 and bd<=5
     and math.abs(b.Y)<=halfHeight+2 and math.abs(va)>0.8 and va*vb<0 and bs*vb < -0.5 then
     GKS.postPredicted={state=future,at=at+t,impactAt=now+t,expires=now+0.55}
     break
    end
    old=future
   end
  end
 end
 local predictedPost=GKS.postPredicted
 if predictedPost and now>predictedPost.expires then GKS.postPredicted=nil;predictedPost=nil end
 -- Only commit shortly before a predicted impact; a stale prediction should
 -- not trigger a dive when a different object blocks the incoming ball.
 local imminent=predictedPost and predictedPost.impactAt-now<=0.25
 if (now>=(GKS.postReboundUntil or 0) and not imminent) or GKS.controller or GKInputActive()
  or GKBlocked(char,root) or now<(GKS.nextActionAt or 0) then return false end
 local distance=GKFlat(p-root.Position).Magnitude
 if distance>30 or not KEY.gkShotStillLive(nil) then return false end
 -- Only attempt this post/wall rebound when already near that side of goal.
 local reboundSide=side
 if imminent and predictedPost and predictedPost.state and GKVec(predictedPost.state.Position) then
  reboundSide=(predictedPost.state.Position-context.goal.Position):Dot(context.right)
 end
 local keeperSide=(root.Position-context.goal.Position):Dot(context.right)
 local postSide=(reboundSide>=0 and 1 or -1)*half
 if math.abs(keeperSide-postSide)>6.5 then return false end
 local minContact=imminent and math.max(0,predictedPost.impactAt-now) or 0
 if KEY.gkValidatedWallDive(char,root,IS_Humanoid(char),minContact) then
  GKS.postReboundUntil=nil;GKS.postPredicted=nil
  return true
 end
 return false
end

-- Stop holding flick recovery when the released ball is falling or can be
-- safely contested on the ground; a carried ball keeps the normal response.
KEY.gkReleaseFlickRecovery=function(owner,velocityY,nearOpponent,preferContest)
 if owner~=nil and owner~=0 then return false end
 return velocityY< -0.75 or (not nearOpponent and velocityY<=0.5) or preferContest
end
-- Close flick recovery is deliberately separate from ordinary wall shots.
-- Require a rising ball near a current/recent opponent and the keeper.
local function GKCloseFlickRecovery(char,root,hum,context,owner,ownerKnown)
 if not ownerKnown or not context or GKS.controller or GKInputActive() then return false end
 local now=os.clock()
 if (owner==nil or owner==0) and now<(GKS.wallShotUntil or 0) then return false end
 local ok,state=GKMatchMovementState()
 if not ok or type(state)~="table" or not GKVec(state.Position) or not GKVec(state.Velocity) then return false end
 local ball,velocity=state.Position,state.Velocity
 -- Rendered position can move ahead of the last authoritative state. Use a
 -- short position sample to catch a rising flick between state updates.
 local renderedOk,rendered=GKMatchBallPosition()
 if renderedOk and GKVec(rendered) then ball=rendered end
 local sample=GKS.flickBallSample
 GKS.flickBallSample={position=ball,time=now}
 if sample and now>sample.time and now-sample.time<=0.20 then
  local rise=(ball.Y-sample.position.Y)/(now-sample.time)
  if rise>velocity.Y and rise<80 then velocity=Vector3.new(velocity.X,rise,velocity.Z) end
 end
 local candidate,followed=GKS.flickCandidate,GKS.flickCarrier
 local remembered=candidate
 if followed and (not remembered or (followed.seen or 0)>(remembered.seen or 0)) then remembered=followed end
 local nearOpponent=false
 if owner~=nil and owner~=IS_LocalPlayer.UserId then
  local carrier=GKCarrier(root,context)
  nearOpponent=carrier~=nil and GKFlat(carrier.position-ball).Magnitude<=12
   and KEY.gkMirrorAirThreat(root,carrier.position,carrier.velocity)
 elseif owner==nil and remembered and now-(remembered.seen or 0)<1.2 and remembered.carrier then
  local enemyRoot=remembered.carrier.root
  nearOpponent=enemyRoot and enemyRoot.Parent and GKFlat(enemyRoot.Position-ball).Magnitude<=12
   and KEY.gkMirrorAirThreat(root,enemyRoot.Position,enemyRoot.AssemblyLinearVelocity) or false
 end
 -- Drop the hold promptly once a released ball falls, leaves the attacker,
 -- or becomes a low loose ball the keeper can reach first.
 if KEY.gkReleaseFlickRecovery(owner,velocity.Y,nearOpponent,
  KEY.gkPreferGroundContest(char,root,ball,owner,ownerKnown)) then
  GKS.closeFlickUntil=nil
  GKS.nextPlanAt=0
  return false
 end
 if not nearOpponent then
  GKS.closeFlickUntil=nil
  return false
 end
 local ballOffset=GKFlat(ball-root.Position)
 -- A close, rising pop may be nearly vertical before it becomes a shot.
 local plausible=GKFlat(velocity):Dot(context.forward)<=1.5
 if nearOpponent and ballOffset.Magnitude<=28 and velocity.Y>2.5 and plausible
  and ball.Y>=root.Position.Y-0.5 and ball.Y<=root.Position.Y+12 then
  GKS.closeFlickUntil=now+0.85
 end
 if now>=(GKS.closeFlickUntil or 0) then return false end
 if owner==IS_LocalPlayer.UserId then GKS.closeFlickUntil=nil;return false end
 if not GKS.jump then
  if GKJumpNow(char,root,hum,"CLOSE_FLICK") then return true end
  return false
 end
 if not GKS.jump.airborne then return true end
 -- Once the airborne flick becomes an on-target shot, hand control back to
 -- the normal save planner immediately instead of waiting on the flick.
 if owner==nil and GKFlat(velocity).Magnitude>12 and GKIncomingGoalThreat(context,root,nil) then
  GKS.closeFlickUntil=nil
  GKS.nextPlanAt=0
  return false
 end
 local lead=math.clamp(ballOffset.Magnitude/80,0.05,0.16)
 local target=ball+velocity*lead
 local delta=GKFlat(target-root.Position)
 local behind=delta:Dot(context.forward)<-0.35
 if not behind then
  -- Let a fast released shot use the normal save planner immediately.
  if owner==nil and GKFlat(velocity).Magnitude>30 then GKS.closeFlickUntil=nil;return false end
  return true
 end
 if delta.Magnitude<0.3 or delta.Magnitude>13
  or math.abs(target.Y-root.Position.Y)>7 or GKBlocked(char,root)
  or now<(GKS.nextActionAt or 0) then return false end
 local direction=KEY.gkSideDiveInput(root,context,delta.Unit,true)
 if GKS.moveOwned then GKStopMove() end
 local okBefore,previous=pcall(GKM.Controllers.GetMoveCommand,char)
 if not okBefore or not GKVec(previous) then return false end
 local success,started=pcall(function()
  GKM.Controllers.SetMoveCommand(char,direction)
  return GKM.Role.Dive()
 end)
 if char.Parent then pcall(GKM.Controllers.SetMoveCommand,char,previous) end
 GKS.moveOwned,GKS.moveChar=nil,nil
 if not success or started~=true then return false end
 GKS.closeFlickUntil=nil
 GKS.nextActionAt=now+GKM.Dive.Constants.RepeatDelaySeconds
 GKS.nextPlanAt=0
 return true
end

-- On entering GK mode, promptly return to a centered home position.
local function GKCenterOnEntry(char,root,hum,context,owner)
 if not GKS.entryCenterUntil or os.clock()>GKS.entryCenterUntil then GKS.entryCenterUntil=nil;return false end
 if not context or GKS.controller or GKS.jump or GKInputActive() or GKBlocked(char,root) then return false end
 if owner==IS_LocalPlayer.UserId then GKS.entryCenterUntil=nil;return false end
 if owner~=nil then
  local carrier=GKCarrier(root,context)
  if carrier and GKFlat(carrier.position-root.Position).Magnitude<15 then return false end
 else
  if GKIncomingGoalThreat(context,root,nil) then return false end
  if type(GKS.ballProvider)=="function" then
   local ok,reportedOwner,pos,known,velocity=pcall(GKS.ballProvider)
   if ok and known and reportedOwner==IS_LocalPlayer.UserId then GKS.entryCenterUntil=nil;return false end
   if ok and known and GKVec(pos) then
    local offset=GKFlat(pos-root.Position)
    if offset.Magnitude<8 then return false end
    if GKVec(velocity) and offset.Magnitude<=45 and GKFlat(velocity).Magnitude>=8
     and GKFlat(velocity):Dot(offset)<-2 then return false end
   end
  end
 end
 local target=context.goal.Position+context.forward*GKCfg.homeDepth
 local delta=GKFlat(target-root.Position)
 if delta.Magnitude<=1.5 then
  GKS.entryCenterUntil=nil
  if GKS.moveOwned then GKStopMove() end
  return false
 end
 local direction=delta.Unit
 local exclusions=GKExclusions(char)
 if not GKPathFree(root.Position+Vector3.new(0,1,0),direction*math.min(delta.Magnitude,4),exclusions) then
  local detour=GKDetourSide(root,context,exclusions)
  if not detour then return false end
  direction=detour
 end
 GKS.allowPositioning=false
 return GKWriteMove(char,direction)
end

-- Wall shots remain ineligible for dives, but the keeper can still adjust
-- along the goal line instead of freezing while a second attacker moves.
KEY.gkPositionDuringWallHold=function(char,root,hum,context,dt)
 if not context or not context.goal or not GKVec(context.goal.Position) then return false end
 local ok,ball=GKMatchBallPosition()
 if not ok or not GKVec(ball) then return false end
 local width=GKGoalHalfWidth(context)
 local side=math.clamp((ball-context.goal.Position):Dot(context.right)*0.4,-width*0.45,width*0.45)
 local target=context.goal.Position+context.forward*math.max(GKFrontDepth(context),GKCfg.homeDepth)+context.right*side
 local frame={character=char,root=root,humanoid=hum,context=context,coverTarget=target,
  coverOwner="wall-hold",state={Position=ball},flightKey="WALL_HOLD",readClock=os.clock()}
 GKS.allowPositioning=true
 GKPosition(frame,dt)
 return true
end

local function GKTick(dt)
    if not GK.Enabled or not GK.Loaded then return end
    dt = GKNum(dt) and math.clamp(dt, 0, GKCfg.dtClamp) or GKCfg.defaultDt
    local char = IS_LocalPlayer.Character
    local hum = IS_Humanoid(char)
    local root = IS_Root(char)
    if not (char and hum and root) or hum.Health <= 0 then
        GKReleaseAll()
        return
    end
    local okKeeper, keeper = pcall(GKM.Match.IsGoalkeeperCharacter, char)
    if not (okKeeper and keeper) then
        if GKS.wasKeeper then GKReleaseAll() end
        return
    end
    if not GKS.wasKeeper or GKS.entryCharacter~=char then
        GKS.entryCharacter=char
        GKS.entryCenterUntil=os.clock()+5
    end
    GKS.wasKeeper = true
    GKUpdateJump(char, root, hum)
    if KEY.gkTrackAggroDive(char,root) then return end
    if GKS.controller then
        GKRestoreFacing()
        GKS.allowPositioning = false
        GKStopMove()
        return
    end
    if os.clock() < GKS.manualUntil then
        GKRestoreFacing()
        GKS.allowPositioning = false
        return
    end
    if GKBlocked(char, root) then
        GKRestoreFacing()
        GKS.allowPositioning = false
        return
    end
    if GKS.jump and not GKS.jump.airborne then GKRestoreFacing(); return end

    local context = GKContext(root, nil)
    local okOwner, owner = GKMatchOwner()
    -- Suppress the post-pass flick watcher for a short ground handoff.
    local ownerNow = okOwner and owner or nil
    if GKS.lastOwner ~= nil and ownerNow == nil and GKS.lastOwner ~= IS_LocalPlayer.UserId then
        local gotState,passState = GKMatchMovementState()
        if gotState and type(passState) == "table" and GKVec(passState.Position) and GKVec(passState.Velocity)
            and not passState.VolleyUserId then
            local passVelocity = GKFlat(passState.Velocity)
            if passVelocity.Magnitude >= 2 and math.abs(passState.Velocity.Y) < 3.5 then
                GKS.passSuppressUntil = os.clock() + 0.38
            end
        end
    end
    if GKS.lastOwner ~= nil and GKS.lastOwner ~= IS_LocalPlayer.UserId and ownerNow ~= GKS.lastOwner then
        GKS.lastShotOwner=GKS.lastOwner
        GKS.lastShotAt=os.clock()
    end
    if context and ownerNow ~= nil and ownerNow ~= IS_LocalPlayer.UserId then
        local flickCarrier=GKCarrier(root,context)
        if flickCarrier and GKFlat(flickCarrier.position-root.Position).Magnitude<=35 then
            GKS.flickCandidate={carrier=flickCarrier,seen=os.clock()}
        end
    end
    GKS.lastOwner = ownerNow
    GKFaceForward(char,root,hum,context,ownerNow)
    local okBallId, ballId = pcall(GKM.Renderer.GetMatchBallId)
    local signature = tostring(okBallId and ballId) .. ":" .. tostring(okOwner and owner)
    if signature ~= GKS.ballSignature then
        GKS.ballSignature = signature
        GKS.lastFrame = nil
        GKS.coverFrame = nil
        GKS.nextPlanAt = 0
        GKStopMove()
    end

    KEY.gkUpdateWallShot(context,owner,okOwner,char)
    -- Suppress every save path for the same side-wall flight, including the
    -- rebound and jump shortcuts. Recheck every tick so fresh possession or
    -- a genuine floor bounce can immediately restore normal reactions.
    if okOwner and (owner==nil or owner==0) and os.clock()<(GKS.wallShotUntil or 0) then
        GKS.reboundPending=nil
        GKS.closeFlickUntil=nil
        if not KEY.gkPositionDuringWallHold(char,root,hum,context,dt) then
            GKS.allowPositioning=false
            GKStopMove()
        end
        return
    end
    -- A reachable high shot deserves a jump before a ground dive is selected.
    if okOwner and owner==nil and context and not GKS.jump then
        local gotHigh,state=GKMatchMovementState()
        if gotHigh and KEY.gkEarlyHighCandidate(state,root,context) then
            local okFrame,high=pcall(GKSnapshot,char,root,hum)
            if okFrame and high and GKNum(high.eta) and high.eta>0 and high.eta<=0.75
                and GKVec(high.goalPosition) and GKInsideGoalOpening(context,high.goalPosition)
                and GKTryHighBallJump(high) then return end
        end
    end
    if GKCloseShotDive(char,root,context,owner,okOwner) then return end
    -- Check a nearby moving side shot before centering, flick recovery, or
    -- carrier positioning can consume the tick. The side-save routine still
    -- validates the live ball, wall path, blockers and input cooldown.
    if okOwner and owner==nil and context and not GKS.jump then
        local gotSide,sideState=GKMatchMovementState()
        if gotSide and type(sideState)=="table" and GKVec(sideState.Position) and GKVec(sideState.Velocity) then
            local sideDelta=GKFlat(sideState.Position-root.Position)
            if sideDelta.Magnitude<=24 and GKFlat(sideState.Velocity).Magnitude>=5
                and math.abs(sideDelta:Dot(context.right))>=2 then
                local okSide,sideFrame=pcall(GKSnapshot,char,root,hum)
                if okSide and sideFrame then
                    -- Give a verified on-target side shot first choice of a
                    -- lateral save, ahead of generic emergency-dive selection.
                    local valid,target=pcall(GKIncomingGoalThreat,context,root,sideFrame)
                    if valid and target and KEY.gkTrySideShot(sideFrame) then return end
                end
            end
        end
    end
    if KEY.gkQuickLiveShot(char,root,hum,context,owner,okOwner) then return end
    if GKQuickTwoAttackerSave(char,root,hum,context,owner,okOwner) then return end
    -- React to a live, imminent shot before centering or resuming a rebound jump.
    -- The ordinary emergency routine still applies wall, distance, and cooldown checks.
    if okOwner and owner==nil and context then
        local _,urgentEta,urgentBall=GKIncomingGoalThreat(context,root,nil)
        if GKNum(urgentEta) and urgentEta<=0.45 and GKVec(urgentBall)
            and GKFlat(urgentBall-root.Position).Magnitude<=20
            and GKLastChanceDive(char,root,context,nil) then return end
    end
    if GKPendingReboundJump(char,root,hum,context) then return end
    if GKCloseFlickRecovery(char,root,hum,context,owner,okOwner) then return end
    if GKWallReboundDive(char,root,hum,context) then return end
    if GKCrossbarRebound(char,root,hum,context) then return end
    if GKAirborneCloseDive(char,root,context,okOwner and owner or nil,okOwner) then return end
    if GKAirborneCloseAggro(char,root,hum,context,okOwner and owner or nil,okOwner) then return end
    if GKFollowFlickJump(char,root,hum,context,owner,okOwner) then return end
    -- Let a confirmed side carrier reach the rush logic before centering.
    local entryCarrier=okOwner and owner~=nil and owner~=IS_LocalPlayer.UserId
        and context and GKCarrier(root,context) or nil
    local sideThreat=entryCarrier and GKSideEntry(entryCarrier,root,context)
    -- A safe loose-ball race takes priority over the entry centering routine.
    if okOwner and owner==nil and context and GKStationaryBall(char,root,hum,context) then
        GKS.stationaryActive=GKS.moveOwned~=nil
        GKS.looseActive=GKS.stationaryActive
        return
    end
    if not sideThreat and GKCenterOnEntry(char,root,hum,context,okOwner and owner or nil) then return end
    if not okOwner or owner ~= nil then GKS.stationaryBall=nil;GKS.stationaryActive=false end
    if GKS.looseActive and (not okOwner or owner ~= nil) then
        GKStopMove()
        GKS.looseActive=false
    end
    if okOwner and owner ~= nil then
        GKS.lastFrame = nil
        local okRush, rushed = pcall(GKTryRush, char, root, hum)
        if not okRush then
            GKS.rushScan = os.clock()+0.25
            GKS.rushKey = nil
        elseif rushed then
            GKS.coverFrame = nil
            GKS.pushSide = nil
            GKS.pushUntil = 0
            return
        end

        if GKS.pushSide and os.clock() < GKS.pushUntil then
            GKWriteMove(char, GKS.pushSide)
            return
        end
        GKS.pushSide = nil

        if owner == IS_LocalPlayer.UserId then
            GKS.allowPositioning = false
            GKStopMove()
            return
        end

        if GKCfg.positionAssist and GKCfg.preShotCover and context and not GKS.jump and not GKS.controller then
            local now = os.clock()
            local frame = GKS.coverFrame
            if not frame or now >= GKS.coverNext
                or frame.owner ~= owner or frame.root ~= root
                or frame.context.goal ~= context.goal then
                GKS.coverNext = now + GKCfg.coverRefresh
                local carrier = GKCarrier(root, context)
                local target = carrier and GKCoverTarget(context, carrier, root)
                frame = target and {
                    character = char, root = root, humanoid = hum, context = context,
                    coverTarget = target, coverOwner = carrier.owner, owner = carrier.owner,
                    state = { Position = carrier.ball },
                    flightKey = "OWNER:" .. tostring(carrier.owner),
                    readClock = now, eta = nil, goalPosition = nil,
                } or nil
                GKS.coverFrame = frame
            end
            if frame and frame.root == root and os.clock() - frame.readClock < GKCfg.frameAge then
                GKS.allowPositioning = true
                GKPosition(frame, dt)
                if GKS.allowPositioning then
                    GKUnstick(char, root, context)
                    return
                end
            end
        end
        GKS.allowPositioning = false
        GKStopMove()
        return
    end

    GKS.coverFrame = nil
    GKS.rushKey = nil

    -- Check loose balls before normal positioning, even without physics data.
    local earlySnapshot=nil
    local now=os.clock()
    if okOwner and owner==nil and context then
        -- Check moving passes first; a previous stationary-ball chase must not
        -- hold this branch for another stationary scan after the pass begins.
        if now>=(GKS.nextLooseAt or 0) then
            GKS.nextLooseAt=now+0.008
            local okFrame,candidate=pcall(GKSnapshot,char,root,hum)
            if okFrame then earlySnapshot=candidate end
            local loose=earlySnapshot or GKLooseFallback(char,root,hum,context)
            if loose and loose.state and GKVec(loose.state.Position)
                and loose.state.Position.Y<=root.Position.Y+5.5
                and GKFlat(loose.state.Position-root.Position).Magnitude<=35
                and GKLastChanceDive(char,root,context,loose) then return end
            if KEY.gkTrySideShot(loose) then return end
            if GKTryHighBallJump(loose) then return end
            if earlySnapshot and GKNum(earlySnapshot.eta) and earlySnapshot.eta>0 and earlySnapshot.eta<=0.70
                and GKVec(earlySnapshot.goalPosition) and GKVec(earlySnapshot.state.Position)
                and GKFlat(earlySnapshot.state.Position-root.Position).Magnitude<=30
                and math.abs((earlySnapshot.goalPosition-context.goal.Position):Dot(context.right))>=GKGoalHalfWidth(context)*0.55
                and GKLastChanceDive(char,root,context,earlySnapshot) then return end
            if GKTryLooseBall(loose) then
                GKS.stationaryActive=false
                GKS.looseActive=GKS.moveOwned~=nil
                return
            end
            if GKS.looseActive and not GKS.stationaryActive then GKStopMove();GKS.looseActive=false end
        end
        if now>=(GKS.nextStationaryAt or 0) then
            GKS.nextStationaryAt=now+0.1
            if GKStationaryBall(char,root,hum,context) then
                GKS.stationaryActive=GKS.moveOwned~=nil
                GKS.looseActive=GKS.stationaryActive
                return
            end
            GKS.stationaryActive=false
        elseif GKS.stationaryActive and GKS.looseActive then
            return
        end
        if now<(GKS.nextLooseAt or 0) and GKS.looseActive then return end
    elseif GKS.looseActive then
        GKStopMove();GKS.looseActive=false
    end

    if GKS.pushSide and os.clock() < GKS.pushUntil then
        GKWriteMove(char, GKS.pushSide)
        return
    end
    GKS.pushSide = nil

    if os.clock() < GKS.nextPlanAt then
        if GKS.allowPositioning and GKS.lastFrame then GKPosition(GKS.lastFrame, dt) end
        return
    end

    local previousPos = GKS.lastPosFrame
    local f = earlySnapshot or GKSnapshot(char, root, hum)
    if not f then
        if GKLastChanceDive(char,root,context,nil) then return end
        local held = previousPos
        if held and held.root == root and held.context
            and os.clock() - held.readClock < GKCfg.stateGapGrace then
            local bridge = table.clone(held)
            bridge.gapHold = true
            bridge.readClock = os.clock()
            GKS.allowPositioning = true
            GKPosition(bridge, dt)
            GKS.nextPlanAt = os.clock() + GKCfg.stateGapRetry
            return
        end
        GKS.lastFrame = nil
        GKS.allowPositioning = false
        GKStopMove()
        GKS.nextPlanAt = os.clock() + GKCfg.idleRetry
        return
    end
    GKS.lastFrame = f
    f.plannerAnchor = os.clock()
    if f.state and GKVec(f.state.Position)
        and KEY.gkShotTooFar(char,root,f.context,f.state.Position) then
        GKS.allowPositioning=true; GKPosition(f,dt)
        GKS.nextPlanAt=os.clock()+0.035
        return
    end
    if f.eta and f.eta>0.45 and KEY.gkWaitForBlock(f,false) then
        GKS.allowPositioning=true
        GKPosition(f,dt)
        GKS.nextPlanAt=os.clock()+0.025
        return
    end
    if GKTryHighBallJump(f) then return end

    if not f.eta or f.eta <= GKCfg.goalBuffer then
        if f.eta and GKEmergencyDive(f) then return end
        if GKLastChanceDive(char,root,context,f) then return end
        GKS.allowPositioning = true
        GKPosition(f, dt)
        GKS.nextPlanAt = GKPlannerDeadline(f, nil)
        if context then GKUnstick(char, root, context) end
        return
    end
    if f.eta > GKCfg.diveWindow then
        GKS.allowPositioning = true
        GKPosition(f, dt)
        GKS.nextPlanAt = GKPlannerDeadline(f, nil)
        if context then GKUnstick(char, root, context) end
        return
    end

    -- For a very close on-target shot, react before spending time planning.
    if f.eta<=0.22 and GKFlat(f.state.Position-root.Position).Magnitude<=16
        and GKLastChanceDive(char,root,context,f) then return end
    -- Prioritize urgent shots aimed near the posts before a full plan.
    if f.eta<=0.50 and GKVec(f.goalPosition) and GKVec(f.state.Position)
        and GKFlat(f.state.Position-root.Position).Magnitude<=24
        and math.abs((f.goalPosition-context.goal.Position):Dot(context.right))>=GKGoalHalfWidth(context)*0.55
        and GKLastChanceDive(char,root,context,f) then return end
    local plan = GKPlan(f)
    GKS.nextPlanAt = GKPlannerDeadline(f, plan)
    if not plan or plan.kind == "HOLD" or os.clock() < GKS.nextActionAt then
        if not plan and (GKEmergencyDive(f) or GKLastChanceDive(char,root,context,f)) then return end
        GKS.allowPositioning = true
        GKPosition(f, dt)
        if plan and not GKConfirmHold(f) then
            if GKLastChanceDive(char,root,context,f) then return end
        end
        return
    end

    GKS.allowPositioning = false
    if GKS.moveOwned then GKStopMove() end

    if plan.kind == "JUMP" or plan.kind == "JUMP_DIVE" then
        if not GKRequestJump(f, plan) and not GKLastChanceDive(char,root,context,f) then
            GKS.allowPositioning=true
            GKS.nextPlanAt=os.clock()+0.025
            GKPosition(f,dt)
        end
    elseif plan.delay > 0 then
        if f.eta and f.eta<=0.30 and GKLastChanceDive(char,root,context,f) then return end
        GKS.nextPlanAt = math.min(GKS.nextPlanAt, f.readClock + plan.delay)
        GKS.allowPositioning = true
        GKPosition(f, dt)
    else
        if not GKRequestDive(f, plan, false) and not GKLastChanceDive(char,root,context,f) then
            GKS.allowPositioning=true
            GKS.nextPlanAt=os.clock()+0.025
            GKPosition(f,dt)
        end
    end
end

local function GKSetEnabled(state)
    GK.Enabled = state == true
    if GK.Enabled then
        if not GKLoad() then
            GK.Enabled = false
            IS_Notify("Auto GK", GK.Detail, "Error", 6)
            return false
        end
        GKS.nextPlanAt = 0
    else
        GKReleaseAll()
    end
    return true
end


-- Lifecycle adapter: the goalkeeper logic above is unchanged from AkiraDev.
local API={requested=false,lastError=nil}
-- Numeric keeper tuning is made available to the existing authorized chat.
API.tuning=GKCfg
local keeperDefaults={}
for name,value in pairs(GKCfg) do if type(value)=="number" then keeperDefaults[name]=value end end
API.tuningDefaults=keeperDefaults
function API.resetTuning()
 for name,value in pairs(keeperDefaults) do GKCfg[name]=value end
 GKS.nextPlanAt=0
end
function API.applyAggroRange(value)
 GKCfg.rushRange=value;GKCfg.rushBoxRange=value
 GKCfg.rushCloseRange=math.min(GKCfg.rushCloseRange,value)
 GKS.rushKey=nil;GKS.nextPlanAt=0
end
local eligible=false
IS_RunService:UnbindFromRenderStep("IllegalAkiraGKBallCamera")
function API.setEnabled(enabled)
 if not IS_Running then return false end
 API.requested=enabled==true
 if API.requested and not IS_M.BarricadeStrikes then
  IS_M.BarricadeStrikes=IS_LoadModule("Modules.Items.BarricadeStrikes")
 end
 local ok,result=pcall(GKSetEnabled,API.requested)
 if not ok then API.lastError=tostring(result);GK.Enabled=false;return false end
 if API.requested and not result then API.lastError=GK.Detail;return false end
 API.lastError=nil
 return result==true
end
function API.isEnabled() return IS_Running and GK.Enabled and GK.Loaded end
function API.setThreatProvider(provider)
 GKS.threatProvider=type(provider)=="function" and provider or nil
end
function API.setBallProvider(provider)
 GKS.ballProvider=type(provider)=="function" and provider or nil
end
function API.setBlockerProvider(provider)
 GKS.blockerProvider=type(provider)=="function" and provider or nil
end
function API.setEligible(value)
 local allowed=value==true
 if eligible==allowed then return end
 eligible=allowed
 if not eligible then GKS.expandedChase=nil; if GK.Loaded then pcall(GKReleaseAll) end end
end
-- Yield keeper-owned movement while the ball carrier searches for a pass.
function API.releaseForDistribution()
 GKS.expandedChase=nil
 GKS.stationaryActive=false
 GKS.looseActive=false
 if GKS.moveOwned then GKStopMove() end
end
-- Return a goalkeeper who has temporarily left the role area to their goal.
function API.recover()
 if not API.isEnabled() or not eligible or GKS.controller or GKS.jump or GKInputActive() then return false end
 local character=IS_LocalPlayer.Character
 local root=IS_Root(character)
 local humanoid=IS_Humanoid(character)
 if not root or not humanoid or humanoid.Health<=0 then return false end
 local chase=GKS.expandedChase
 if chase and chase.character==character and os.clock()<chase.expires
  and type(GKS.ballProvider)=="function" then
  local ok,owner,position,known,velocity=pcall(GKS.ballProvider)
  local players=KEY.gkAllRacePlayers(character,root)
  if GKVec(velocity) then chase.lastVelocity=velocity;chase.velocityAt=os.clock()
  elseif chase.lastVelocity and os.clock()-(chase.velocityAt or 0)<=0.2 then velocity=chase.lastVelocity end
  local raceTarget=nil
  if GKVec(position) and GKVec(velocity) and players then
   if GKFlat(velocity).Magnitude>3 then
    raceTarget=KEY.gkMovingRaceTarget(character,root,chase.context,position,velocity,players)
   elseif GKCanWinLooseBall(position,character,root,players) then raceTarget=position end
  end
  if ok and known and (owner==nil or owner==0) and GKVec(position)
   and GKVec(velocity) and GKFlat(velocity).Magnitude<=32
   and position.Y<=root.Position.Y+6 and GKLooseChaseBounds(chase.context,position)
   and not GKLooseShotImminent(chase.context,position,velocity)
   and GKVec(raceTarget) and not GKBlocked(character,root) then
   local delta=GKFlat(raceTarget-root.Position)
   if delta.Magnitude>1.2 then
    local direction=delta.Unit
    local free=GKPathFree(root.Position+Vector3.new(0,1,0),direction*math.min(delta.Magnitude,4),GKExclusions(character))
    if not free then
     local detour=GKDetourSide(root,chase.context,GKExclusions(character))
     if GKVec(detour) and detour.Magnitude>0.1 then direction=detour.Unit;free=true end
    end
    if free then
     chase.expires=os.clock()+2
     GKS.allowPositioning=false
     if GKWriteMove(character,direction) then return true end
    end
   end
  end
 end
 GKS.expandedChase=nil
 local context=GKContext(root,nil)
 if not context then return false end
 local destination=context.goal.Position+context.forward*GKCfg.homeDepth
 local direction=GKFlat(destination-root.Position)
 if direction.Magnitude<=0.8 then GKStopMove();return true end
 return GKWriteMove(character,direction.Unit)
end
function API.shutdown()
 API.requested=false
 eligible=false
 IS_Running=false
 GK.Enabled=false
 if GK.Loaded then pcall(GKReleaseAll) end
 for _,connection in ipairs(IS_Connections) do pcall(function() connection:Disconnect() end) end
 table.clear(IS_Connections)
end
GKConnectObservers()
IS_Track(IS_UserInput.InputBegan:Connect(function(input,processed)
 if not IS_Running or not eligible or processed or not GK.Enabled then return end
 for _,key in ipairs({BINDS.tackle,BINDS.dribble,BINDS.flick}) do
  if input.KeyCode==key then
   GKS.manualUntil=os.clock()+GKCfg.manualActionGrace
   GKS.allowPositioning=false
   GKStopMove()
   return
  end
 end
end))
IS_Track(IS_RunService.RenderStepped:Connect(function()
 if IS_Running and eligible then pcall(GKReapplyMove) end
end))
if IS_RunService.PreSimulation then
 IS_Track(IS_RunService.PreSimulation:Connect(function()
  if IS_Running and eligible then pcall(GKReapplyMove) end
 end))
end
IS_Track(IS_RunService.Heartbeat:Connect(function(dt)
 if not IS_Running or not eligible then return end
 local ok,err=pcall(GKTick,dt)
 if not ok then API.lastError=tostring(err) end
end))
return API

  end
  return buildKeeperAdapter()
 end)
 if not ok or type(adapter)~="table" then
  warn("[Auto GK] Could not load goalkeeper adapter: "..tostring(adapter))
  return
 end
 if not alive then if type(adapter.shutdown)=="function" then pcall(adapter.shutdown) end return end
 if type(adapter.setEnabled)~="function" or type(adapter.setEligible)~="function" or type(adapter.isEnabled)~="function" or type(adapter.shutdown)~="function" then
  warn("[Auto GK] Goalkeeper adapter has an invalid interface")
  if type(adapter.shutdown)=="function" then pcall(adapter.shutdown) end
  return
 end
 KEY.externalGK=adapter
 if type(adapter.setThreatProvider)=="function" then
  adapter.setThreatProvider(function(character,root)
   return buildSnapshot(character,root).opponents
  end)
 end
 if type(adapter.setBallProvider)=="function" then adapter.setBallProvider(ballInfo) end
 if type(adapter.setBlockerProvider)=="function" then
  adapter.setBlockerProvider(function(character,root) return buildSnapshot(character,root).players end)
 end
 adapter.setEligible(KEY.inKeeperMode() and UI.autoGK)
 if playing then
  local started=adapter.setEnabled(true)
  if not started and alive and playing then
   warn("[Auto GK] Could not start: "..tostring(adapter.lastError))
  end
 end
end)
task.spawn(function()while alive do if playing then local available=setStamina(true)enabled=available end if alive then refreshCoreModules(false)end task.wait(1)end end)

;(function()
 -- Commands are accepted only from this authenticated Roblox account.
 local CONTROL_NAME="tradeblair"
 local commands,groups,connections,playerConnections,lastMessage={},{},{},{},{}
 local chat={active=true,guardInput=true,spinning=false,allowed={},freedom={},iyQueue={},iyActive={},pendingListen=nil,pendingAction=nil,pendingPass=nil,ballLock=false,questionMode=false}
 chat.tuningDefaults={}
 function chat.captureTuning(tbl)
  if type(tbl)~="table" then return end
  local snapshot={}
  for key,value in pairs(tbl) do
   if type(value)=="number" then snapshot[key]=value
   elseif type(value)=="table" then chat.captureTuning(value) end
  end
  chat.tuningDefaults[tbl]=snapshot
 end
 chat.captureTuning(TUNE);chat.captureTuning(IS_Tune)
 function chat.settingName(value) return value:lower():gsub("[%s%._%-]","") end
 function chat.tuningEntries()
  local entries={}
  local function collect(prefix,tbl,depth)
   if type(tbl)~="table" or depth>2 then return end
   for key,value in pairs(tbl) do
    if type(key)=="string" then
     local name=prefix..key
     if type(value)=="number" then entries[#entries+1]={name=name,leaf=key,tbl=tbl,key=key}
     elseif type(value)=="table" then collect(name..".",value,depth+1) end
    end
   end
  end
  collect("field.",TUNE,0);collect("dodge.",IS_Tune,0)
  local keeper=KEY.externalGK
  if keeper then collect("gk.",keeper.tuning,0) end
  return entries
 end
 function chat.findTuning(name)
  local wanted=chat.settingName(name)
  local exact,leaf=nil,nil
  local leafCount=0
  for _,entry in ipairs(chat.tuningEntries()) do
   if chat.settingName(entry.name)==wanted then exact=entry;break end
   if chat.settingName(entry.leaf)==wanted then
    leaf=entry;leafCount=leafCount+1
   end
  end
  return exact or (leafCount==1 and leaf or nil)
 end
 chat.delegateIY={}
 for name in ("age fly unfly flyspeed vfly togglevfly vflyspeed qefly togglefly cframefly uncframefly cframeflyspeed float unfloat togglefloat swim unswim toggleswim noclip unnoclip togglenoclip esp espteam noesp esptransparency chams nochams locate nolocate view unview freecam unfreecam freecamspeed fov fixcam enableshiftlock firstp thirdp maxzoom minzoom camdistance antilag unantilag setfpscap removefpscap antiafk fullbright loopfullbright unloopfullbright ambient unambient day night time nofog brightness dncycle undncycle globalshadows unglobalshadows restorelighting jump infjump uninfjump flyjump unflyjump autojump unautojump bunnyhop unbunnyhop dance undance emote animation stopanimations refreshanimations spin unspin xray unxray togglexray unloopxray antivoid unantivoid antifling unantifling"):gmatch("%S+") do
  chat.delegateIY[name]=true
 end
 KEY.chatControl=chat
 local function isOwnerSpeaker(speaker)
  return speaker and type(speaker.Name)=="string" and speaker.Name:lower()==CONTROL_NAME
 end
 local function isFreedSpeaker(speaker)
  return speaker and chat.freedom[speaker.UserId]==true
 end
 local function isTurnOffAction(action)
  return action=="stop" or action:match("_off$") or action=="field" or action=="mid_off"
   or action=="ungrab" or action=="follow_off" or action=="spamjump_off" or action=="target_off"
 end
 local ownerOnlyActions={reset=true,chat_allow=true,chat_guard=true}
 local function canUseAction(action,speaker,isOwner)
  if isOwner then return true end
  if ownerOnlyActions[action] then return false end
  if isTurnOffAction(action) and not isFreedSpeaker(speaker) then return false end
  return true
 end
 local function track(c) if c then connections[#connections+1]=c end return c end
 local function add(action,aliases)
  groups[#groups+1]={action=action,aliases=aliases}
  for _,alias in ipairs(aliases) do
   assert(commands[alias]==nil,"Duplicate core command: "..alias)
   commands[alias]=action
  end
 end
 add("start",{"start","play","resume","autoplay","start bot","startbot"})
 add("stop",{"stop","pause","pause bot","pausebot","stopbot","unautoplay"})
 add("gk",{"gk","goalkeeper","keeper","go gk","go keeper","go goalkeeper"})
 add("field",{"ungk","leave gk","leave keeper","field","go field","outfield"})
 add("mid_on",{"mid","midfield","go mid","go midfield","middle"})
 add("mid_off",{"unmid","unmidfield","stop midfield"})
 add("gk_on",{"autogk","auto gk","keeper on","gk on"})
 add("gk_off",{"unautogk","no auto gk","keeper off","gk off"})
 add("dodge_on",{"autodribble","auto dribble","autododge","auto dodge","dodge on"})
 add("dodge_off",{"unautodribble","no auto dribble","unautododge","no auto dodge","dodge off"})
 add("ego_on",{"ego","ego on","no pass","no passing"})
 add("ego_off",{"unego","ego off","allow passes","allow passing"})
 add("evade_on",{"evade","evade on","evasion on"})
 add("evade_off",{"unevade","evade off","evasion off"})
 add("flick_on",{"flick","flick on","flicks on"})
 add("flick_off",{"unflick","flick off","flicks off"})
 add("makeway_on",{"makeway","make way","make space"})
 add("makeway_off",{"unmakeway","stop making way","stop making space"})
 add("hacks_on",{"hacks","boosts","boosts on"})
 add("hacks_off",{"unhacks","no boosts","boosts off"})
 add("spin_on",{"spinbot","spin bot","start spinning"})
 add("spin_off",{"unspinbot","stop spinning","spin off"})
 add("balllock",{"balllock","ball lock","watch ball","lock ball"})
 add("unballlock",{"unballlock","unball lock","ball lock off","stop watching ball"})
 add("passme_on",{"passme","pass me","pass to me","give me the ball","give me ball"})
 add("passme_off",{"unpassme","unpass me","unpass","stop passing to me","stop passes"})
 add("aggressive",{"aggressive","attackstyle","attack style","play aggressive","play aggressively"})
 add("cautious",{"cautious","defensivestyle","defensive style","play safe","play cautious"})
 add("normal",{"normal","balanced","play normal","play balanced"})
 add("role_info",{"role"})
 add("speed_info",{"speedstatus"})
 add("spin_info",{"spinstatus"})
 add("gk_info",{"gkstatus"})
 add("dodge_info",{"dodgestatus"})
 add("pass_info",{"passstatus"})
 add("grab",{"grab","grab ball","get ball","get the ball","chase","chase ball","chase the ball","go to ball"})
 add("ungrab",{"ungrab","stop chasing","stop chase","cancel chase"})
 add("shoot_now",{"shoot","shoot now","take shot","take a shot","shoot ball"})
 add("tackle_now",{"slide","tackle","slide now","tackle now"})
 add("hop_once",{"jump","jump now","hop"})
 add("target_off",{"untarget","unmark","stop marking","stop targeting"})
 add("follow_me",{"follow","follow me","come","come here","comehere","come to me","followme"})
 add("follow_off",{"unfollow","stop following","stop following me","dont follow","don't follow","nofollow"})
 add("spamjump_on",{"spamjump","spam jump","jump repeatedly","jumping on"})
 add("spamjump_off",{"unspamjump","stop jumping","spamjump off","jumping off"})
 add("parrot_on",{"parrot","parrot on","repeat chat"})
 add("parrot_off",{"unparrot","parrot off","stop repeating"})
 add("emote_wave",{"wave","wave hello"})
 add("emote_cheer",{"cheer","celebrate"})
 add("emote_laugh",{"laugh","giggle"})
 add("emote_point",{"point"})
 add("sit_down",{"sit","sit down"})
 add("stand_up",{"stand","stand up"})
 add("status",{"status","bot status"})
 add("help",{"commands","commandlist","command list","help"})
 add("reset",{"reset","reset all","resetall"})
 add("owner_info",{"owner","who is owner","who owns you"})
 add("listeners_info",{"everybody","listeners","who is listening","who are listeners"})
 local aliasCount=0
 for _ in pairs(commands) do aliasCount=aliasCount+1 end
 local function notify(message)
  print("[Core] "..tostring(message))
  pcall(function() game:GetService("StarterGui"):SetCore("SendNotification",{Title="Core",Text=tostring(message):sub(1,180),Duration=5}) end)
 end
 local function setPlaying(value)
  if playing~=value then UI.toggleAutoplay() end
  return playing==value
 end
 pcall(function() chat.chatService=game:GetService("TextChatService") end)
 function chat.restoreInput()
  if chat.savedConfig then
   pcall(function() if chat.savedConfig.Enabled==false then chat.savedConfig.Enabled=chat.savedEnabled end end)
  end
  chat.savedConfig,chat.savedEnabled=nil,nil
 end
 function chat.chatInputConfig()
  if not chat.chatService then return nil end
  local ok,config=pcall(function() return chat.chatService:FindFirstChildOfClass("ChatInputBarConfiguration") end)
  if ok and config then return config end
  ok,config=pcall(function() return chat.chatService.ChatInputBarConfiguration end)
  return ok and config or nil
 end
 function chat.releaseChatFocus(box)
  if not chat.active or not chat.guardInput or not alive or not playing or not box then return end
  local config=chat.chatInputConfig()
  local isChat=false
  if config then pcall(function() if config.TextBox==box or config.IsFocused then isChat=true end end) end
  if not isChat then
   local ok,name=pcall(function() return box:GetFullName() end)
   if ok and type(name)=="string" and name:lower():find("chat",1,true) then isChat=true end
  end
  if isChat then pcall(function() box:ReleaseFocus(false) end) end
 end
 function chat.guardStep()
  if not chat.active or not chat.guardInput or not alive or not playing then chat.restoreInput();return end
  local config=chat.chatInputConfig()
  if config~=chat.savedConfig then
   chat.restoreInput()
   if config then
    local ok,value=pcall(function() return config.Enabled end)
    if ok and type(value)=="boolean" then chat.savedConfig,chat.savedEnabled=config,value end
   end
  end
  if chat.savedConfig then pcall(function() if chat.savedConfig.Enabled then chat.savedConfig.Enabled=false end end) end
  local ok,box=pcall(function() return UIS:GetFocusedTextBox() end)
  if ok and box then chat.releaseChatFocus(box) end
 end
 local function execute(action,speaker,isOwner)
  local value=tonumber(action:match("^preset_speed_(%d+)$"))
  if value then Subtle.speedPercent=value;notify("Movement speed bonus: "..value.."%"..(Subtle.on and "" or " (boosts off)"));return end
  value=tonumber(action:match("^preset_spin_(%d+)$"))
  if value then chat.spinRate=value;chat.spinning=true;notify("Spinbot: "..value.." turns per second");return end
  value=tonumber(action:match("^preset_gkrange_(%d+)$"))
  if value then KEY.gkSupportThreatRange=value;notify("Keeper ball-cover range: "..value.." studs");return end
  if action=="spin_left" then chat.spinDirection=-1;notify("Spin direction: left")
  elseif action=="spin_right" then chat.spinDirection=1;notify("Spin direction: right")
  elseif action=="spin_reverse" then chat.spinDirection=-(chat.spinDirection or 1);notify("Spin direction reversed")
  elseif action=="spin_slow" then chat.spinRate=2;notify("Spin speed: 2 turns per second")
  elseif action=="spin_fast" then chat.spinRate=20;notify("Spin speed: 20 turns per second")
  elseif action=="spin_reset" then chat.spinRate=10;chat.spinDirection=1;notify("Spin speed and direction reset")
  elseif action=="speed_reset" then Subtle.speedPercent=0;notify("Movement speed bonus reset to 0%"..(Subtle.on and "" or " (boosts off)"))
  elseif action=="threat_reset" then KEY.gkSupportThreatRange=30;notify("Keeper ball-cover range reset to 30 studs")
  elseif action=="hop_once" then
   local character=player.Character
   local humanoid=character and character:FindFirstChildOfClass("Humanoid")
   if humanoid and humanoid.Health>0 and type(KEY.contestJump)=="function" then KEY.contestJump(humanoid,true);notify("Trying to jump") else notify("Jump unavailable") end
  elseif action=="tactics_reset" then
   cfg.aggression=1;cfg.autoEvade=true;cfg.flick=false;UI.ego=false;UI.makeWay=false;UI.autoDribble=true
   KEY.corePassMe=false;KEY.corePassMeUserId=nil;if KEY.corePassMeActive then KEY.cancelTeamPass() end
   KEY.coreMidfield=false;UI.roleOverride="AUTO";KEY.inKeeperMode();notify("Default tactics restored")
  elseif action=="reset" then
   chat.resetCommands()
  elseif action=="owner_info" then
   chat.actionReply="Owner: tradeblair."
  elseif action=="listeners_info" then
   local names={};for _,other in ipairs(Players:GetPlayers()) do if chat.allowed[other.UserId]==true then names[#names+1]=other.Name end end
   table.sort(names,function(a,b)return a:lower()<b:lower()end);chat.actionReply=#names>0 and ("Listening to: "..table.concat(names,", ")..".") or "Listening to nobody."
  elseif action=="role_info" or action=="speed_info" or action=="spin_info" or action=="gk_info" or action=="dodge_info" or action=="pass_info" then
   notify(chat.infoFor(action))
  elseif action=="start" then
   chat.flightPaused=false
   notify(setPlaying(true) and "Autoplay on" or "Autoplay could not start")
  elseif action=="stop" then
   chat.flightPaused=false
   notify(setPlaying(false) and "Autoplay paused" or "Autoplay could not pause")
  elseif action=="gk" or action=="field" or action=="auto" then
   local leavingKeeper=action=="field" and KEY.inKeeperMode()
   if leavingKeeper then
    -- Cancel keeper distribution and stale queued shots before field control.
    if KEY.teamPassPending then KEY.cancelTeamPass() end
    if KEY.cancelGoalPass then KEY.cancelGoalPass() end
    KEY.keeperDistributionState=nil;KEY.keeperDiveLobPending=nil
    KEY.coreShootUntil=nil;KEY.postShotUntil=0;KEY.postShotDirection=nil
    if SHOT.chargingShot or KEY.shotHeld then
     local client=getShootClient()
     if client and type(client.CancelCharge)=="function" then pcall(client.CancelCharge) end
     SHOT.shotToken+=1
     finishShotVisual()
    end
    stopMoving()
    KEY.leaveKeeperPending=player.Character
    currentState="IDLE";stateReason="";stateSince=0;stateLockUntil=0
   elseif action~="field" then
    KEY.leaveKeeperPending=nil
   end
   KEY.coreMidfield=false;KEY.midfieldExit=nil
   UI.roleOverride=action=="gk" and "GK" or (action=="field" and "FIELD" or "AUTO")
   if action=="gk" then UI.autoGK=true;if not playing then setPlaying(true) end end
   KEY.inKeeperMode()
   lastMove=0
   notify("Role: "..UI.roleOverride)
  elseif action=="mid_on" or action=="mid_off" then
   local wasKeeper=KEY.inKeeperMode()
   KEY.coreMidfield=action=="mid_on"
   UI.roleOverride=KEY.coreMidfield and "FIELD" or "AUTO"
   KEY.inKeeperMode()
   if KEY.coreMidfield and wasKeeper then
    stopMoving()
    KEY.cancelBallSlide()
    KEY.pickupAirUntil=0;KEY.pickupAirCharacter=nil;KEY.pickupAirMove=nil
    KEY.flickChaseUntil=0;KEY.flickChaseCharacter=nil
    KEY.postShotUntil=0;KEY.postShotDirection=nil
    KEY.keeperDistributionState=nil;KEY.angleRecoveryState=nil
    KEY.keeperResetHoldUntil=0
    KEY.coreFollowUserId=nil;KEY.coreGrabUntil=nil;KEY.coreShootUntil=nil
    if KEY.teamPassPending and KEY.cancelTeamPass then KEY.cancelTeamPass() end
    IS_Slide.evadeDirection=nil;IS_Slide.evadeUntil=0
    currentState="IDLE";stateReason="";stateSince=0;stateLockUntil=0
    KEY.midfieldExit={character=player.Character,untilTime=os.clock()+10}
   else KEY.midfieldExit=nil end
   if KEY.coreMidfield and not playing then setPlaying(true) end
   lastMove=0
   notify(KEY.coreMidfield and "Midfield on" or "Midfield off")
  elseif action=="gk_on" or action=="gk_off" then
   UI.autoGK=action=="gk_on";KEY.inKeeperMode();notify("Auto GK "..(UI.autoGK and "on" or "off"))
  elseif action=="dodge_on" or action=="dodge_off" then
   UI.autoDribble=action=="dodge_on";notify("Auto dodge "..(UI.autoDribble and "on" or "off"))
  elseif action=="ego_on" or action=="ego_off" then
   UI.ego=action=="ego_on";if UI.ego then KEY.cancelTeamPass() end;notify("Ego "..(UI.ego and "on" or "off"))
  elseif action=="evade_on" or action=="evade_off" then
   cfg.autoEvade=action=="evade_on";notify("Movement evasion "..(cfg.autoEvade and "on" or "off"))
  elseif action=="flick_on" or action=="flick_off" then
   cfg.flick=action=="flick_on";notify("Flick setting "..(cfg.flick and "on" or "off"))
  elseif action=="aggressive" or action=="cautious" or action=="normal" then
   cfg.aggression=action=="aggressive" and 2 or (action=="cautious" and 3 or 1);notify("Style: "..action)
  elseif action=="makeway_on" or action=="makeway_off" then
   UI.makeWay=action=="makeway_on";notify("Make way "..(UI.makeWay and "on" or "off"))
  elseif action=="hacks_on" or action=="hacks_off" then
   local want=action=="hacks_on";if Subtle.on~=want then Subtle.toggle() end;notify("Boosts "..(Subtle.on and "on" or "off"))
  elseif action=="speed_set" then
   Subtle.speedPercent=chat.commandNumber
   notify("Movement speed bonus: "..tostring(Subtle.speedPercent).."%"..(Subtle.on and "" or " (boosts off)"))
  elseif action=="spin_speed" then
   chat.spinRate=chat.commandNumber
   notify("Spin speed: "..tostring(chat.spinRate).." turns per second")
  elseif action=="balllock" or action=="unballlock" then
   local on=action=="balllock"
   UI.ballLock=on;chat.ballLock=on
   if not on then KEY.gkCameraTarget=nil end
   notify(on and "Ball lock on" or "Ball lock off")
  elseif action=="spin_on" or action=="spin_off" then
   if action=="spin_on" then
    if not chat.spinning then chat.spinPhase=0 end
    chat.spinning=true
    notify("Spinbot on: "..tostring(chat.spinRate or 10).." turns per second")
   else
    chat.spinning=false
    chat.restoreSpin()
    notify("Spinbot off")
   end
  elseif action=="chat_allow" or action=="chat_guard" then
   chat.guardInput=action=="chat_guard"
   chat.guardStep()
   notify(chat.guardInput and "Bot chat input guarded while playing" or "Bot chat input available")
  elseif action=="passme_on" or action=="passme_off" then
   chat.passReply=nil
   if action=="passme_on" then
    if KEY.teamPassPending and (not KEY.corePassMeActive or KEY.corePassMeUserId~=speaker.UserId) then KEY.cancelTeamPass() end
    KEY.corePassMe=true;KEY.corePassMeUserId=speaker.UserId;KEY.corePassByUserId=speaker.UserId
    notify("Prioritizing passes to "..speaker.Name)
   elseif KEY.corePassMe and (KEY.corePassMeUserId==speaker.UserId or KEY.corePassByUserId==speaker.UserId or isOwner) then
    KEY.corePassMe=false;KEY.corePassMeUserId=nil;KEY.corePassByUserId=nil
    if KEY.corePassMeActive then KEY.cancelTeamPass() end
    notify("Pass priority cleared")
   else
    chat.passReply="I wasn't prioritizing you."
   end
  elseif action=="grab" then
   if not playing then setPlaying(true) end
   if KEY.inKeeperMode() then chat.actionReply="Switch to field with /mid first."
   else KEY.coreGrabUntil=os.clock()+5;lastMove=0;chat.actionReply="Going for the ball." end
  elseif action=="ungrab" then KEY.coreGrabUntil=nil;chat.actionReply="Stopping the forced chase."
  elseif action=="shoot_now" then
   local owner,_,known=ballInfo()
   if not known or owner~=player.UserId then chat.actionReply="I need the ball before I can shoot."
   elseif KEY.inKeeperMode() then chat.actionReply="Switch to field with /mid first."
   else if not playing then setPlaying(true) end;KEY.coreShootUntil=os.clock()+4;lastMove=0;chat.actionReply="Shooting." end
  elseif action=="tackle_now" then
   chat.actionReply=tryTackle() and "Sliding." or "Slide input unavailable."
  elseif action=="target_off" then KEY.coreTargetUserId=nil;chat.actionReply="Stopping the mark."
  elseif action=="follow_me" then
   KEY.coreFollowUserId=speaker.UserId;KEY.coreTargetUserId=nil
   UI.roleOverride="FIELD";KEY.coreMidfield=false;KEY.inKeeperMode()
   if not playing then setPlaying(true) end
   chat.actionReply="Following "..speaker.Name.."."
  elseif action=="follow_off" then KEY.coreFollowUserId=nil;chat.actionReply="Stopping the follow."
  elseif action=="spamjump_on" then
   chat.spamJump=true;chat.nextSpamJump=0;chat.actionReply="Jumping repeatedly."
  elseif action=="spamjump_off" then
   chat.spamJump=false;chat.actionReply="Stopping repeated jumps."
  elseif action=="parrot_on" then
   chat.parrotEnabled=true;chat.actionReply="Repeating chat."
  elseif action=="parrot_off" then
   chat.parrotEnabled=false;chat.parrotQueue={};chat.actionReply="Stopping chat repeats."
  elseif action=="sit_down" or action=="stand_up" then
   local character=player.Character
   local hum=character and character:FindFirstChildOfClass("Humanoid")
   if hum then hum.Sit=action=="sit_down";chat.actionReply=hum.Sit and "Sitting down." or "Standing up."
   else chat.actionReply="My character isn't ready." end
  elseif action=="emote_wave" or action=="emote_cheer" or action=="emote_laugh" or action=="emote_point" then
   local character=player.Character
   local hum=character and character:FindFirstChildOfClass("Humanoid")
   local name=action:sub(7)
   local ok,result=false,nil
   if hum and type(hum.PlayEmote)=="function" then ok,result=pcall(hum.PlayEmote,hum,name) end
   chat.actionReply=ok and result~=false and ("Playing "..name..".") or ("The "..name.." emote isn't available.")
  elseif action=="status" then
   notify((playing and "Playing" or "Paused").." | role "..UI.roleOverride.." | "..tostring(UI.playButton.Text))
  elseif action=="help" then
   local listed={};for alias,target in pairs(commands) do listed[#listed+1]={alias=alias,action=target} end
   table.sort(listed,function(a,b)return a.alias<b.alias end)
   print("[Core] "..#listed.." accepted phrases (A-Z):")
   for _,item in ipairs(listed) do print("[Core] /"..item.alias.." -> "..item.action) end
   print("[Core] /speed N, /spinbot N, /listen username, /unlisten username, /pass username, /unpass")
   print("[Core] /agro range N changes keeper aggression range.")
   print("[Core] /pass random, /pass nearest, /target username, /untarget, /follow username, /unfollow, /grab ball, /shoot, /slide, /jump")
   print("[Core] Infinite Yield: /iy command, or /command (if it does not conflict with a bot command).")
   notify("Commands printed to developer console (F9).")
  end
 end
 function chat.infoFor(action)
  if action=="role_info" then return "Role: "..tostring(UI.roleOverride) end
  if action=="speed_info" then return "Movement bonus: "..tostring(Subtle.speedPercent).."% (boosts "..(Subtle.on and "on" or "off")..")" end
  if action=="spin_info" then return "Spin "..(chat.spinning and "on" or "off")..", "..tostring(chat.spinRate or 10).." turns/s, "..((chat.spinDirection or 1)<0 and "left" or "right") end
  if action=="gk_info" then return "Auto GK "..(UI.autoGK and "on" or "off")..", ball-cover range "..tostring(KEY.gkSupportThreatRange or 30).." studs" end
  if action=="dodge_info" then
   local recent=IS_Slide.decisionAt and os.clock()-IS_Slide.decisionAt<20 and IS_Slide.lastDecision
   local audit=IS_Slide.lastSlideAuditAt and os.clock()-IS_Slide.lastSlideAuditAt<20 and IS_Slide.lastSlideAudit
   local threatTime=IS_Slide.lastThreatReadinessAt
   local readiness=threatTime and os.clock()-threatTime<20 and IS_Slide.lastThreatReadiness
   local firstTime=IS_Slide.firstSlideAuditAt
   local first=firstTime and os.clock()-firstTime<20 and IS_Slide.firstSlideAudit
   return "Auto dribble "..(UI.autoDribble and "on" or "off")..(first and ("; "..string.format("%.1fs ago ",os.clock()-firstTime)..first) or "; no recent slide start")..(readiness and ("; threat "..string.format("%.1fs ago",os.clock()-threatTime)..": "..readiness) or "")..(recent and ("; last: "..recent) or "")
  end
  if action=="pass_info" then return "Ego "..(UI.ego and "on" or "off")..", pass to you "..(KEY.corePassMe and "on" or "off") end
  return "Status unavailable"
 end
 function chat.replyFor(action)
  if chat.actionReply then local answer=chat.actionReply;chat.actionReply=nil;return answer end
  local value=tonumber(action:match("^preset_speed_(%d+)$"))
  if value then return "Setting speed bonus to +"..value.."%."..(Subtle.on and "" or " Boosts are off.") end
  value=tonumber(action:match("^preset_spin_(%d+)$"))
  if value then return "Spinning at "..value.." turns per second." end
  value=tonumber(action:match("^preset_gkrange_(%d+)$"))
  if value then return "Setting keeper ball-cover range to "..value.." studs." end
  if action:match("_info$") then return chat.infoFor(action) end
  local replies={
   gk="Going GK.", field="Leaving GK.", auto="Using automatic role.",
   mid_on="Going midfield.", mid_off="Leaving midfield.",
   gk_on="Turning on auto GK.", gk_off="Turning off auto GK.",
   dodge_on="Turning on auto dribble.", dodge_off="Turning off auto dribble.",
   ego_on="Turning on ego.", ego_off="Turning off ego.",
   evade_on="Turning on evasion.", evade_off="Turning off evasion.",
   flick_on="Turning on flicks.", flick_off="Turning off flicks.",
   aggressive="Playing aggressively.", cautious="Playing cautiously.", normal="Playing balanced.",
   makeway_on="Turning on make way.", makeway_off="Turning off make way.",
   hacks_on="Turning on boosts.", hacks_off="Turning off boosts.",
   spin_on="Turning on spinbot.", spin_off="Turning off spinbot.",
   spin_left="Setting spin left.", spin_right="Setting spin right.", spin_reverse="Reversing spin.",
   spin_slow="Setting spin to 2 turns per second.", spin_fast="Setting spin to 20 turns per second.",
   spin_reset="Resetting spin speed and direction.", speed_reset="Resetting field speed bonus to 0%.",
   threat_reset="Resetting keeper ball-cover range to 30 studs.", hop_once="Jumping.", tactics_reset="Restoring default tactics.",
   chat_allow="Allowing chat input.", chat_guard="Guarding chat input.",
   passme_on="I'll pass to you.", passme_off="I'll stop prioritizing passes to you.",
   help="Commands are in the console.", reset="Resetting command settings.",
   owner_info="Owner: tradeblair.",listeners_info="Listeners are shown in the console."
  }
  if action=="passme_off" and chat.passReply then return chat.passReply end
  if action=="speed_set" then return "Setting movement speed to +"..tostring(Subtle.speedPercent).."%."..(Subtle.on and "" or " Boosts are off.") end
  if action=="spin_speed" then return "Setting spin speed to "..tostring(chat.spinRate).." turns per second." end
  if action=="start" then return playing and "Turning on autoplay." or "Autoplay could not start." end
  if action=="stop" then return not playing and "Turning off autoplay." or "Autoplay could not stop." end
  if action=="gk" and not playing then return "GK selected; autoplay is paused." end
  if action=="mid_on" and not playing then return "Midfield selected; autoplay is paused." end
  if action=="hacks_on" and not Subtle.on then return "Boosts could not turn on." end
  if action=="hacks_off" and Subtle.on then return "Boosts could not turn off." end
  if action=="speed_reset" and not Subtle.on then return "Movement speed bonus reset to 0%, but boosts are off." end
  if action=="status" then return (playing and "Playing" or "Paused").." | Role: "..tostring(UI.roleOverride) end
  return replies[action] or "Command complete."
 end
 function chat.sayReply(channel,message)
  task.spawn(function()
   if not chat.active or not alive then return end
   local target=channel
   if not target then
    local config=chat.chatInputConfig()
    if config then pcall(function() target=config.TargetTextChannel end) end
    if not target and chat.chatService then
     pcall(function()
      local channels=chat.chatService:FindFirstChild("TextChannels")
      target=channels and channels:FindFirstChild("RBXGeneral")
     end)
    end
   end
   if target then
    local ok,err=pcall(function() target:SendAsync(message) end)
    if not ok then warn("[Core] Chat reply unavailable: "..tostring(err)) end
    return
   end
   -- Legacy chat only; it cannot preserve a channel not supplied by Chatted.
   local ok,err=pcall(function()
    local folder=RS:FindFirstChild("DefaultChatSystemChatEvents")
    local remote=folder and folder:FindFirstChild("SayMessageRequest")
    assert(remote,"chat send unavailable")
    remote:FireServer(message,"All")
   end)
   if not ok then warn("[Core] Chat reply unavailable: "..tostring(err)) end
  end)
 end
 function chat.pickReceiver(kind)
  local candidates={}
  local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
  for _,other in ipairs(Players:GetPlayers()) do
   local r=other.Character and other.Character:FindFirstChild("HumanoidRootPart")
   local h=other.Character and other.Character:FindFirstChildOfClass("Humanoid")
   local ok,teammate=pcall(sameTeam,other)
   if other~=player and r and h and h.Health>0 and ok and teammate then candidates[#candidates+1]=other end
  end
  if #candidates==0 then return nil end
  if kind=="random" or not root then return candidates[math.random(1,#candidates)] end
  table.sort(candidates,function(a,b)
   return flat(a.Character.HumanoidRootPart.Position-root.Position).Magnitude
    <flat(b.Character.HumanoidRootPart.Position-root.Position).Magnitude
  end)
  return candidates[1]
 end
 function chat.resolveName(name)
  name=name:lower():gsub("^@","")
  for _,other in ipairs(Players:GetPlayers()) do
   if other.Name:lower()==name or (other.DisplayName and other.DisplayName:lower()==name) then return other end
  end
  return nil
 end
 function chat.findListenerMatches(query)
  local wanted=tostring(query or ""):lower():gsub("^@","")
  local matches={}
  if wanted=="" then return matches end
  for _,other in ipairs(Players:GetPlayers()) do
   local username=type(other.Name)=="string" and other.Name:lower() or ""
   local display=type(other.DisplayName)=="string" and other.DisplayName:lower() or ""
   if username:find(wanted,1,true) or display:find(wanted,1,true) then
    matches[#matches+1]=other
   end
  end
  table.sort(matches,function(a,b) return a.Name:lower()<b.Name:lower() end)
  return matches
 end
function chat.resolveQuery(query)
 local matches=chat.findListenerMatches(query)
 if #matches==1 then return matches[1] end
 return nil,matches
end
function chat.answerQuestion(phrase,channel,speaker)
 local q=tostring(phrase or ""):lower():gsub("%?+$",""):gsub("^%s+",""):gsub("%s+$","")
 if q=="owner" or q=="who is owner" then chat.sayReply(channel,"tradeblair") return true end
 if q=="everybody" or q=="listeners" or q=="who is listening" or q=="who are listeners" then
  local names={}
  for _,other in ipairs(Players:GetPlayers()) do if chat.allowed[other.UserId]==true then names[#names+1]=other.Name end end
  table.sort(names,function(a,b)return a:lower()<b:lower()end)
  chat.sayReply(channel,#names>0 and table.concat(names,", ") or "nobody")
  return true
 end
 if q=="speed" or q=="speedstatus" then chat.sayReply(channel,tostring(Subtle.speedPercent).." percent") return true end
 if q=="spinbot" or q=="spinstatus" then chat.sayReply(channel,tostring(chat.spinRate or 10).." turns per second") return true end
 local checks={gk=UI.autoGK,autogk=UI.autoGK,autodribble=UI.autoDribble,autododge=UI.autoDribble,balllock=chat.ballLock,spinbot=chat.spinning,ego=UI.ego,mid=KEY.coreMidfield}
 if checks[q]~=nil then chat.sayReply(channel,checks[q] and "yes" or "no") return true end
 if q=="role" then chat.sayReply(channel,tostring(UI.roleOverride)) return true end
 return false
end
 -- IY executes commands asynchronously, so replies acknowledge attempts, not
 -- success. Its executor may use a different global environment from the bot.
 chat.iyUndo={fly="unfly",vfly="unfly",cframefly="uncframefly",noclip="unnoclip",
  esp="noesp",espteam="noesp",chams="nochams",locate="nolocate",freecam="unfreecam",
  float="unfloat",swim="unswim",infjump="uninfjump",flyjump="unflyjump",
  autojump="unautojump",bunnyhop="unbunnyhop",xray="unxray",loopxray="unloopxray",
  spin="unspin",antivoid="unantivoid",antifling="unantifling",loopfullbright="unloopfullbright"}
 function chat.recordIY(command)
  local name=command:match("^%s*([%a][%w_]*)")
  name=name and name:lower()
  if not name then return end
  local undo=chat.iyUndo[name]
  if undo then chat.iyActive[undo]=true end
  if chat.iyActive[name] then chat.iyActive[name]=nil end
 end
 function chat.resetCommands()
 chat.pendingListen=nil;chat.pendingAction=nil;chat.pendingPass=nil
  chat.parrotEnabled=false;chat.parrotQueue={}
  chat.spinning=false;chat.spamJump=false;chat.spamJumpInterval=0.65;chat.nextSpamJump=0;chat.restoreSpin();chat.spinRate=10;chat.spinDirection=1;chat.spinPhase=0
  Subtle.speedPercent=0
  for tbl,defaults in pairs(chat.tuningDefaults) do
   for key,value in pairs(defaults) do tbl[key]=value end
  end
  if KEY.externalGK and type(KEY.externalGK.resetTuning)=="function" then KEY.externalGK.resetTuning() end
  if not Subtle.on then Subtle.toggle() end
  cfg.aggression=1;cfg.autoEvade=true;cfg.flick=false
  UI.ego=false;UI.makeWay=false;UI.ballLock=false;chat.ballLock=false;UI.autoDribble=true;UI.autoGK=true;UI.roleOverride="AUTO"
  KEY.coreMidfield=false;KEY.midfieldExit=nil;KEY.gkSupportThreatRange=30
  KEY.coreGrabUntil=nil;KEY.coreShootUntil=nil;KEY.coreTargetUserId=nil;KEY.coreFollowUserId=nil
  KEY.corePassMe=false;KEY.corePassMeUserId=nil;KEY.corePassByUserId=nil
  if KEY.corePassMeActive or KEY.teamPassPending then KEY.cancelTeamPass() end
  chat.allowed={};chat.iyQueue={}
  if type(chat.iyDispatcher)=="function" then
   for undo in pairs(chat.iyActive) do pcall(chat.iyDispatcher,undo,player,false) end
  end
  chat.iyActive={};chat.flightPaused=false;chat.guardInput=true
  KEY.inKeeperMode();lastMove=0
  setPlaying(true);chat.guardStep()
  notify("Command settings reset")
 end
 function chat.replyForIY(command)
  local name=command:match("^%s*(%S+)") or command
  name=name:lower()
  local messages={fly="flying",unfly="stopping flight",noclip="using noclip",
   unnoclip="turning off noclip",esp="using ESP",noesp="turning off ESP",
   freecam="using freecam",unfreecam="turning off freecam",xray="using xray",unxray="turning off xray"}
  return "Okay, "..(messages[name] or ("using "..command)).."."
 end
 function chat.dispatchIY(item)
  if not chat.active or not alive or (not item.owner and not chat.allowed[item.userId]) then return end
  local command=item.command
  if chat.iyFallback and not chat.iyFallbackNotified then
   chat.iyFallbackNotified=true
   chat.sayReply(item.channel,"Using existing Infinite Yield; automatic result reporting is unavailable.")
  end
  local name=command:match("^%s*([%a][%w_]*)")
  if name and not command:find("\\",1,true) and not command:find("^",1,true)
   and not command:find("!",1,true) and type(chat.iyFind)=="function" then
   local ok,found=pcall(chat.iyFind,name:lower())
   if ok and not found then chat.sayReply(item.channel,"I don't know the Infinite Yield command "..name..".");return end
  end
  local lower=name and name:lower() or ""
  local startFlight=lower=="fly" or lower=="vfly" or lower=="vehiclefly" or lower=="cframefly" or lower=="cfly"
  local stopFlight=lower=="unfly" or lower=="nofly" or lower=="unvehiclefly" or lower=="uncframefly" or lower=="uncfly"
  if startFlight and playing then
   chat.flightPaused=setPlaying(false)
  end
  local count=0
  local function report(title,body)
   if not chat.active or not alive or (not item.owner and not chat.allowed[item.userId]) or count>=12 then return end
   local label=type(title)=="string" and title or "Result"
   local value=(type(body)=="string" or type(body)=="number" or type(body)=="boolean") and tostring(body)
    or (type(title)=="string" and title or nil)
   if not value or value=="" then return end
   count=count+1
   local output=(body and (label..": "..value) or value):gsub("[\r\n]+"," ")
   chat.sayReply(item.channel,output:sub(1,180))
  end
  local ok,err=pcall(chat.iyDispatcher,command,player,false,chat.iyCanReport and report or nil)
  if not ok then
   if startFlight and chat.flightPaused then chat.flightPaused=false;setPlaying(true) end
   warn("[Core] Infinite Yield: "..tostring(err))
   chat.sayReply(item.channel,"I couldn't start that Infinite Yield command.")
   return
  end
  chat.recordIY(command)
  chat.sayReply(item.channel,chat.replyForIY(command))
  if stopFlight and chat.flightPaused then chat.flightPaused=false;setPlaying(true) end
 end
 function chat.startInfiniteYield()
  if chat.iyBusy then return end
  chat.iyBusy=true
  task.spawn(function()
   local stage="linking"
   local priorFlag=env.IY_LOADED
   local priorBridge=env.CoreInfiniteYieldBridge
   local fallbackDispatcher=(type(priorBridge)=="table" and priorBridge.exec) or env.execCmd
   local fallbackFinder=(type(priorBridge)=="table" and priorBridge.find) or env.findCmd
   local startedHere=false
   local ok,err=pcall(function()
    local bridge=env.CoreInfiniteYieldBridge
    local dispatcher=type(bridge)=="table" and bridge.exec or nil
    local finder=type(bridge)=="table" and bridge.find or nil
    local canReport=type(bridge)=="table" and bridge.canReport==true and bridge.reportingVersion==2
    local holder=type(bridge)=="table" and bridge.holder or nil
    local sourceEnv=nil
    -- Existing copies without result reporting cannot be safely instrumented
    -- from the outside. Initialize our own copy, retaining the old dispatcher
    -- as a fallback if initialization fails.
    if not canReport then dispatcher=nil end
    if type(dispatcher)~="function" then
     local url="https://raw.githubusercontent.com/EdgeIY/infiniteyield/cfa1a893920f7d55b920a21c33a87a823de996f7/source"
     stage="download"
     local source=game:HttpGet(url)
     if type(source)~="string" or #source<1000 then error("empty or invalid response") end
     -- Return from the loaded chunk itself, since some executors do not share
     -- its globals with getgenv() or expose getfenv() to the caller.
     stage="compile"
     local signature="function execCmd(cmdStr,speaker,store)"
     local at=source:find(signature,1,true)
     if not at then error("IY dispatcher signature changed") end
     source=source:sub(1,at-1).."function execCmd(cmdStr,speaker,store,coreResult)"..source:sub(at+#signature)
     local anchor="\ttask.spawn(function()\n\t\tlocal rawCmdStr = cmdStr"
     local spawnAt=source:find(anchor,at,true)
     if not spawnAt then error("IY dispatcher body changed") end
     local instrumented="\ttask.spawn(function()\n\t\tlocal tid=coroutine.running()\n\t\tif tid and coreResult then __coreResultCallbacks[tid]=coreResult end\n\t\tlocal rawCmdStr = cmdStr"
     source=source:sub(1,spawnAt-1)..instrumented..source:sub(spawnAt+#anchor)
     local ending="\n\tend)\nend\n\nfunction addcmd"
     local endAt=source:find(ending,spawnAt,true)
     if not endAt then error("IY dispatcher ending changed") end
     local body=source:sub(at,endAt-1)
     local needle="local success, err = pcall%(cmd%.FUNC, args, speaker%)"
     local replacement="local success, err = pcall(cmd.FUNC, args, speaker)\n"..
      "if coreResult and not success then pcall(coreResult,'Command failed',tostring(err)) "..
      "elseif coreResult and success and (type(err)=='number' or type(err)=='boolean') then pcall(coreResult,'Result',tostring(err)) end"
     local instrumentedBody,n=body:gsub(needle,replacement)
     if n~=2 then error("IY command execution changed") end
     source=source:sub(1,at-1)..instrumentedBody.."\n\t\tif tid then __coreResultCallbacks[tid]=nil end"..source:sub(endAt)
     -- IY can be preloaded by Delta in an inaccessible environment. Shadow
     -- only this copy's guard so that our own dispatcher can be exported.
     source="local IY_LOADED=false\nlocal __coreResultCallbacks=setmetatable({}, {__mode='k'})\n"..source
     local exports=[=[
local __coreOriginalPrint=print
local __coreOriginalWarn=warn
local function __coreOutput(label,...)
 local callback=__coreResultCallbacks[coroutine.running()]
 if not callback then return end
 local parts={}
 for index=1,select("#",...) do
  local value=select(index,...)
  if type(value)=="string" or type(value)=="number" or type(value)=="boolean" then parts[#parts+1]=tostring(value) end
 end
 if #parts>0 then pcall(callback,label,table.concat(parts," ")) end
end
if type(__coreOriginalPrint)=="function" then print=function(...) __coreOutput("Output",...);return __coreOriginalPrint(...) end end
if type(__coreOriginalWarn)=="function" then warn=function(...) __coreOutput("Warning",...);return __coreOriginalWarn(...) end end
local __coreOriginalNotify=notify
if type(__coreOriginalNotify)=="function" then
 notify=function(title,body,duration)
  local callback=__coreResultCallbacks[coroutine.running()]
  if callback then pcall(callback,title,body) end
  return __coreOriginalNotify(title,body,duration)
 end
end
return execCmd, findCmd, ScaledHolder, true
]=]
     local compiled,compileErr=loadstring(source..exports)
     if not compiled then error(compileErr or "compile failed") end
     if type(getfenv)=="function" then
      local okEnv,value=pcall(getfenv,compiled)
      if okEnv and type(value)=="table" then sourceEnv=value end
     end
     -- Keep our IY globals separate from an executor's preloaded copy when
     -- the executor supports isolated function environments.
     if type(setfenv)=="function" then
      local parent=sourceEnv or env
      local isolated=setmetatable({}, {__index=parent})
      local okSet=pcall(setfenv,compiled,isolated)
      if okSet then sourceEnv=isolated end
     end
     stage="startup"
     startedHere=not priorFlag
     local returnedExec,returnedFind,returnedHolder,returnedReporting=compiled()
     canReport=returnedReporting==true
     stage="linking"
     dispatcher=returnedExec or env.execCmd or (sourceEnv and sourceEnv.execCmd)
     finder=returnedFind or env.findCmd or (sourceEnv and sourceEnv.findCmd)
     holder=returnedHolder or env.ScaledHolder or (sourceEnv and sourceEnv.ScaledHolder)
    end
    if type(dispatcher)~="function" then
     if priorFlag then error("already marked loaded but commands are unavailable; rejoin the game") end
     error("command dispatcher unavailable")
    end
    chat.iyDispatcher=dispatcher
    chat.iyCanReport=canReport
    chat.iyFind=finder or env.findCmd or (sourceEnv and sourceEnv.findCmd)
    holder=holder or env.ScaledHolder or (sourceEnv and sourceEnv.ScaledHolder)
    env.CoreInfiniteYieldBridge={exec=dispatcher,find=chat.iyFind,holder=holder,canReport=chat.iyCanReport,reportingVersion=chat.iyCanReport and 2 or nil}
    if holder then pcall(function() holder.Visible=not priorFlag end) end
   end)
   chat.iyBusy=false
   local queued=chat.iyQueue;chat.iyQueue={}
   if not ok then
    -- Only undo a flag created by this failed attempt, never one that existed
    -- before it; the latter might belong to a separate running instance.
    if startedHere and not priorFlag and env.IY_LOADED==true and type(env.execCmd)~="function" then
     env.IY_LOADED=priorFlag
    end
    warn("[Core] Infinite Yield "..stage..": "..tostring(err))
    notify("Infinite Yield "..stage.." failed; check console.")
    if type(fallbackDispatcher)=="function" then
     chat.iyDispatcher=fallbackDispatcher;chat.iyFind=fallbackFinder;chat.iyCanReport=false
     chat.iyFallback=true
     for _,item in ipairs(queued) do
      if chat.active and alive and (item.owner or chat.allowed[item.userId]) then
       chat.sayReply(item.channel,"Using existing Infinite Yield; automatic result reporting is unavailable.")
       chat.iyFallbackNotified=true
       chat.dispatchIY(item)
      end
     end
     return
    end
    local reply=priorFlag and stage=="linking"
     and "Infinite Yield is already marked loaded but unavailable. Rejoin the game and try again."
     or ("Infinite Yield failed during "..stage..". Check the bot's console.")
    for _,item in ipairs(queued) do
     if chat.active and alive and (item.owner or chat.allowed[item.userId]) then chat.sayReply(item.channel,reply) end
    end
    return
   end
   for _,item in ipairs(queued) do chat.dispatchIY(item) end
  end)
 end
 function chat.runInfiniteYield(command,channel,speaker,isOwner)
  local commandName,argument=command:match("^%s*([%a][%w_]*)%s*(.-)%s*$")
  if commandName and commandName:lower()=="age" then
   local target
   if argument=="" or argument:lower()=="me" then target=speaker else target=chat.resolveName(argument) end
   if target and type(target.AccountAge)=="number" then
    chat.sayReply(channel,target.Name.."'s account age: "..tostring(target.AccountAge).." days.")
   else chat.sayReply(channel,"I couldn't find that player's account age in this server.") end
   return
  end
  local item={command=command,channel=channel,userId=speaker.UserId,owner=isOwner}
  if type(chat.iyDispatcher)=="function" then chat.dispatchIY(item)
  else
   if #chat.iyQueue>=16 then chat.sayReply(channel,"Infinite Yield is busy; try again.");return end
   chat.iyQueue[#chat.iyQueue+1]=item
   chat.startInfiniteYield()
  end
 end
 function chat.delegateCanUseIY(command)
  if command:find("\\",1,true) or command:find("^",1,true) or command:find("!",1,true)
   or command:find("[\r\n]") then return false end
  local name=command:match("^%s*([%a][%w_]*)")
  return name~=nil and chat.delegateIY[name:lower()]==true
 end
 chat.parrotQueue={};chat.parrotRecent={};chat.parrotWorker=false
 function chat.queueParrot(text,channel)
  if not chat.parrotEnabled or text=="" or #chat.parrotQueue>=20 then return end
  local now=os.clock()
  for message,time in pairs(chat.parrotRecent) do
   if now-time>=3 then chat.parrotRecent[message]=nil end
  end
  local recent=chat.parrotRecent[text]
  if recent and now-recent<3 then return end
  chat.parrotQueue[#chat.parrotQueue+1]={text=text:sub(1,180),channel=channel}
  if chat.parrotWorker then return end
  chat.parrotWorker=true
  task.spawn(function()
   while chat.active and alive and chat.parrotEnabled and #chat.parrotQueue>0 do
    local item=table.remove(chat.parrotQueue,1)
    chat.parrotRecent[item.text]=os.clock()
    chat.sayReply(item.channel,item.text)
    task.wait(1.25)
   end
   chat.parrotWorker=false
  end)
 end
 local function receive(speaker,text,channel)
  if not chat.active or not alive or not speaker or type(text)~="string" or #text>1000 then return end
  if speaker==player or speaker.UserId==player.UserId then return end
  local now=os.clock()
  local previous=lastMessage[speaker.UserId]
  if previous and previous.text==text and now-previous.time<0.75 then return end
  lastMessage[speaker.UserId]={text=text,time=now}
  if chat.parrotEnabled and (not chat.modern or channel) and not text:match("^%s*[/!]") then
   chat.queueParrot(text,channel)
  end
  local isOwner=type(speaker.Name)=="string" and speaker.Name:lower()==CONTROL_NAME
  if not isOwner and chat.allowed[speaker.UserId]~=true then
   if speaker~=player and text:match("^%s*[/!]") then chat.sayReply(channel,"You are not allowed to give me commands.") end
   return
  end
  if isOwner or chat.allowed[speaker.UserId]==true then
   -- Speech preserves the sender's text, including capitalization and punctuation.
   local speechName,speech=text:match("^%s*[/!]%s*(%a+)%s+(.+)%s*$")
   if speechName and (speechName:lower()=="speak" or speechName:lower()=="say") then
    speech=speech:gsub("%s+$","")
    if speech~="" then chat.sayReply(channel,speech:sub(1,180)) end
    return
   end
   local raw=text:gsub("^%s+","")
   local hadQuestion=raw:match("%?%s*$")~=nil
   raw=raw:gsub("[%s%.%,%!]+$","")
   chat.questionMode=hadQuestion
   -- Some experiences consume slash commands before other clients see them.
   -- A leading ! is an alternate transport for the exact same command.
   if raw:sub(1,1)=="!" then raw="/"..raw:sub(2);text=raw end
   local inviteAction,inviteName=raw:match("^/%s*(%a+)%s+(@?[%w_]+)%s*$")
   if inviteAction then inviteAction=inviteAction:lower() end
   if inviteAction=="freedom" or inviteAction=="free" or inviteAction=="unfreedom" then
    if not isOwner then chat.sayReply(channel,"You are not allowed to give me commands.");return end
    local target=chat.resolveQuery(inviteName)
    if not target then chat.sayReply(channel,"I couldn't find one unique player named "..tostring(inviteName)..".");return end
    if inviteAction=="unfreedom" then chat.freedom[target.UserId]=nil;chat.sayReply(channel,"Okay, freedom removed from "..target.Name..".")
    else chat.freedom[target.UserId]=true;chat.sayReply(channel,"Okay, "..target.Name.." can turn settings off, but cannot manage listeners or reset the bot.") end
    return
   end
   if inviteAction=="owner" or inviteAction=="listeners" or inviteAction=="everybody" then
    if hadQuestion and chat.answerQuestion(inviteAction,channel,speaker) then return end
   end
   if inviteAction=="listen" or inviteAction=="unlisten" then
    if not isOwner then chat.sayReply(channel,"You are not allowed to give me commands.");return end
    if inviteAction=="listen" then
     local matches=chat.findListenerMatches(inviteName)
     if #matches==0 then chat.sayReply(channel,"I couldn't find "..inviteName.." in this server.");return end
     if #matches>1 then
      local names={}
      for i=1,math.min(#matches,5) do names[#names+1]=matches[i].Name end
      chat.sayReply(channel,"Multiple matches: "..table.concat(names,", ")..". Use a longer name.");return
     end
     local invited=matches[1]
     chat.pendingListen={userId=invited.UserId,name=invited.Name,channel=channel,requestedBy=speaker.UserId}
     chat.sayReply(channel,"Listen to "..invited.Name.."? Say /yes to confirm.")
     return
    end
    local invited=chat.resolveName(inviteName)
    if not invited then chat.sayReply(channel,"I couldn't find "..inviteName.." in this server.");return end
    chat.allowed[invited.UserId]=nil
    if KEY.corePassMeUserId==invited.UserId or KEY.corePassByUserId==invited.UserId then
     KEY.corePassMe=false;KEY.corePassMeUserId=nil;KEY.corePassByUserId=nil
     if KEY.corePassMeActive then KEY.cancelTeamPass() end
    end
    chat.sayReply(channel,"Okay, no longer listening to "..invited.Name)
    return
   end
   if raw:lower()=="/yes" and isOwner then
    if chat.pendingListen then
     local pending=chat.pendingListen
     local invited=Players:GetPlayerByUserId(pending.userId)
     if invited then chat.allowed[invited.UserId]=true;chat.sayReply(channel,"Okay, listening to "..invited.Name)
     else chat.sayReply(channel,"That player left before confirmation.") end
     chat.pendingListen=nil
     return
    elseif chat.pendingPass then
     local pending=chat.pendingPass;chat.pendingPass=nil
     local target=Players:GetPlayerByUserId(pending.userId)
     if target and target~=player then
      if KEY.teamPassPending and (not KEY.corePassMeActive or KEY.corePassMeUserId~=target.UserId) then KEY.cancelTeamPass() end
      KEY.corePassMe=true;KEY.corePassMeUserId=target.UserId;KEY.corePassByUserId=speaker.UserId
      chat.sayReply(channel,"Okay, I'll prioritize passes to "..target.Name..".")
     else chat.sayReply(channel,"That player left before confirmation.") end
     return
    elseif chat.pendingAction then
     local pending=chat.pendingAction
     chat.pendingAction=nil
     local target=Players:GetPlayerByUserId(pending.userId)
     if target then
      local ok,err=pcall(execute,pending.action,target,true)
      chat.sayReply(channel,ok and ("Okay, "..chat.replyFor(pending.action)) or ("I couldn't do that: "..tostring(err)))
     else chat.sayReply(channel,"That player left before confirmation.") end
     return
    end
   end
   -- /pass USER uses the same pass priority as /pass me.
   if inviteAction=="pass" and inviteName then
    local spec=inviteName:lower()
    local target
    if spec=="me" then target=speaker
    elseif spec=="random" or spec=="nearest" then target=chat.pickReceiver(spec)
    else target=chat.resolveQuery(inviteName) end
    if not target or target==player then
     chat.sayReply(channel,"I couldn't find that player in this server.");return
    end
    if spec~="me" and spec~="random" and spec~="nearest" then
     chat.pendingPass={userId=target.UserId,channel=channel,requestedBy=speaker.UserId}
     chat.sayReply(channel,"Pass to "..target.Name.."? Say /yes to confirm.")
     return
    end
    if KEY.teamPassPending and (not KEY.corePassMeActive or KEY.corePassMeUserId~=target.UserId) then KEY.cancelTeamPass() end
    KEY.corePassMe=true;KEY.corePassMeUserId=target.UserId;KEY.corePassByUserId=speaker.UserId
    chat.sayReply(channel,"Okay, I'll prioritize passes to "..target.Name..".")
    return
   end
   if (inviteAction=="follow" or inviteAction=="come") and inviteName then
    local followed=inviteName:lower()=="me" and speaker or chat.resolveQuery(inviteName)
    if not followed or followed==player then chat.sayReply(channel,"I couldn't find that player in this server.");return end
    KEY.coreFollowUserId=followed.UserId;KEY.coreTargetUserId=nil
    UI.roleOverride="FIELD";KEY.coreMidfield=false;KEY.inKeeperMode()
    if not playing then setPlaying(true) end
    chat.sayReply(channel,"Okay, following "..followed.Name..".");return
   end
   if inviteAction=="target" or inviteAction=="mark" then
    local marked=chat.resolveQuery(inviteName)
    if not marked or not isOpponent(marked) then chat.sayReply(channel,"I couldn't find that opponent in this server.");return end
    KEY.coreTargetUserId=marked.UserId;KEY.coreFollowUserId=nil
    chat.sayReply(channel,"Okay, marking "..marked.Name.." when off the ball.")
    return
   end
   local iyCommand=raw:match("^/%s*[iI][yY]%s+(.+)$")
   if iyCommand then
    if isOwner or chat.delegateCanUseIY(iyCommand) then chat.runInfiniteYield(iyCommand,channel,speaker,isOwner)
    elseif chat.allowed[speaker.UserId]==true then chat.sayReply(channel,"huh")
    else chat.sayReply(channel,"You are not allowed to give me commands.") end
    return
   end
   local normalized=raw:lower():gsub("^%s+",""):gsub("%s+$",""):gsub("%s+"," ")
   local phrase=normalized:match("^/%s*(.+)$")
   if hadQuestion and phrase and chat.answerQuestion(phrase,channel,speaker) then return end
   local action=phrase and commands[phrase]
   local removedName=phrase and (phrase:match("^get%s+(.+)$")
    or phrase:match("^resetsetting%s+(.+)$") or phrase:match("^reset%s+(.+)$")
    or phrase:match("^set%s+(.+)$"))
   if removedName and not action then
    chat.sayReply(channel,"Those settings commands were removed.");return
   end
   if phrase=="settings" then chat.sayReply(channel,"The settings list was removed. Use /commands.");return end
   local agro=phrase and (phrase:match("^agro%s+range%s+(.+)$") or phrase:match("^aggro%s+range%s+(.+)$"))
   if agro and not action then
    local n=tonumber((agro:gsub("[%(%)]","")))
    local adapter=KEY.externalGK
    if not n or n~=n or n<1 or n>100 then chat.sayReply(channel,"Use /agro range 1 to 100 studs.");return end
    if not adapter or type(adapter.applyAggroRange)~="function" then chat.sayReply(channel,"Keeper is not ready yet.");return end
    adapter.applyAggroRange(n);TUNE.GK.rushRange=n
    chat.sayReply(channel,"Okay, setting GK aggro range to "..tostring(n).." studs.");return
   end
   local removedShort=phrase and phrase:gsub("%s+[%+%-]?[%d%.]+%s*$","")
   if removedShort and not action and chat.findTuning(removedShort) then
    chat.sayReply(channel,"Those settings commands were removed.");return
   end
   if phrase=="speak" or phrase=="say" then chat.sayReply(channel,"Use /speak followed by a message.");return end
   local replies={
    taunt={"You suck 😂"},
    hello={"Hello!"},hi={"Hi!"},gg={"Good game!"},nice={"Nice shot!"},thanks={"Thank you!"},
    sorry={"Sorry!"},wow={"Wow!"},yes={"Yes!"},no={"No!"}
   }
   if phrase and replies[phrase] then
    local choices=replies[phrase]
    chat.sayReply(channel,choices[math.random(1,#choices)]);return
   end
   if phrase and not action then
    local jumpRate=phrase:match("^spamjump%s+([%d%.]+)$")
    if jumpRate then
     local n=tonumber(jumpRate)
     if not n or n<0.25 or n>5 then chat.sayReply(channel,"Use /spamjump 0.25 to 5 seconds.");return end
     chat.spamJumpInterval=n;chat.spamJump=true;chat.nextSpamJump=0
     chat.sayReply(channel,"Okay, jumping every "..tostring(n).." seconds.");return
    end
   end
   if phrase and not action then
    local name,value=phrase:match("^(%a+)%s+(.+)$")
    if name and (name=="speed" or name=="spinbot") then
     value=value:gsub("^%(%s*",""):gsub("%s*%)$",""):gsub("%%$","")
     local n=tonumber(value)
     if n and n==n and n>=0 and n<=(name=="speed" and 500 or 100) then
      chat.commandNumber=n
      if name=="speed" then action="speed_set"
      else chat.spinRate=n;action="spin_on" end
     else chat.sayReply(channel,name=="speed" and "Use /speed 0 to 500 (percent bonus)." or "Use /spinbot 0 to 100 (turns per second).");return end
    end
   end
   if not action and phrase then
    local direct=raw:match("^/%s*(.+)$")
    if direct and chat.delegateCanUseIY(direct) then
     chat.runInfiniteYield(direct,channel,speaker,isOwner)
    elseif direct and isOwner then chat.sayReply(channel,"huh")
    elseif direct and chat.allowed[speaker.UserId]==true then chat.sayReply(channel,"huh")
    elseif direct then chat.sayReply(channel,"You are not allowed to give me commands.") end
    return
   end
   if action then
    if not canUseAction(action,speaker,isOwner) then
     chat.pendingAction={userId=speaker.UserId,action=action,channel=channel}
     chat.sayReply(channel,"Asking owner. Say /yes to confirm.")
     return
    end
    local ok,err=pcall(execute,action,speaker,isOwner)
    if ok then
     local response=chat.replyFor(action)
     if response:sub(1,2)~="I'" and response:sub(1,2)~="GK" then
      response=response:sub(1,1):lower()..response:sub(2)
     end
     chat.sayReply(channel,"Okay, "..response)
    else warn("[Core] command error: "..tostring(err)) end
   end
  end
 end
 local function connectPlayer(other)
  if playerConnections[other] then return end
  local ok,c=pcall(function() return other.Chatted:Connect(function(message)
   if chat.modern then
    task.delay(0.2,function() if chat.active then receive(other,message,nil) end end)
   else receive(other,message,nil) end
  end) end)
  if ok then playerConnections[other]=c end
 end
 for _,other in ipairs(Players:GetPlayers()) do connectPlayer(other) end
 track(Players.PlayerAdded:Connect(connectPlayer))
 track(Players.PlayerRemoving:Connect(function(other)
  local c=playerConnections[other];if c then c:Disconnect();playerConnections[other]=nil end
  lastMessage[other.UserId]=nil
  if KEY.corePassMeUserId==other.UserId then
   KEY.corePassMe=false;KEY.corePassMeUserId=nil
   if KEY.corePassMeActive then KEY.cancelTeamPass() end
  end
 end))
 local ok,service=pcall(game.GetService,game,"TextChatService")
 if ok and service then
  local connected,c=pcall(function()
   return service.MessageReceived:Connect(function(message)
    local source=message.TextSource
    if not source or type(source.UserId)~="number" then return end
    local speaker=Players:GetPlayerByUserId(source.UserId)
    if speaker then receive(speaker,message.Text,message.TextChannel) end
   end)
  end)
  if connected then chat.modern=true;track(c) end
 end
 -- Rotate the existing avatar; restore its prior auto-rotation on stop or respawn.
 function chat.restoreSpin()
  if chat.spinHum and chat.spinHum.Parent and chat.spinAutoRotate~=nil then
   pcall(function() chat.spinHum.AutoRotate=chat.spinAutoRotate end)
  end
  chat.spinHum=nil;chat.spinAutoRotate=nil
 end
 function chat.spinStep(dt)
  if not chat.active or not alive or not chat.spinning then return end
  local character=player.Character
  local humanoid=character and character:FindFirstChildOfClass("Humanoid")
  local root=character and character:FindFirstChild("HumanoidRootPart")
  if chat.spinHum and chat.spinHum~=humanoid then chat.restoreSpin() end
  if not humanoid or not root or humanoid.Health<=0 then return end
  if not chat.spinHum then chat.spinHum=humanoid;chat.spinAutoRotate=humanoid.AutoRotate end
  humanoid.AutoRotate=false
  chat.spinPhase=((chat.spinPhase or 0)+math.max(0,dt or 0)*math.pi*2*(chat.spinRate or 10)*(chat.spinDirection or 1))%(math.pi*2)
  root.CFrame=CFrame.new(root.Position)*CFrame.Angles(0,chat.spinPhase,0)
  -- Reassert the keeper camera after the body rotation. The dedicated
  -- RenderStep also runs this, but this watchdog removes a one-frame gap.
  if UI.ballLock~=false and KEY.inKeeperMode and KEY.updateKeeperBallCamera then
   pcall(KEY.updateKeeperBallCamera)
  end
 end
 track(RunService.RenderStepped:Connect(chat.spinStep))
 chat.lastGuard=0
 track(RunService.Heartbeat:Connect(function()
  local now=os.clock()
  if chat.spamJump and now>=(chat.nextSpamJump or 0) then
   chat.nextSpamJump=now+math.clamp(chat.spamJumpInterval or 0.65,0.25,5)
   local character=player.Character
   local hum=character and character:FindFirstChildOfClass("Humanoid")
   if hum and hum.Health>0 and type(KEY.contestJump)=="function" then pcall(KEY.contestJump,hum,true,0.08) end
  end
  if now-chat.lastGuard>=0.10 then chat.lastGuard=now;chat.guardStep() end
 end))
 pcall(function()
  track(UIS.TextBoxFocused:Connect(function(box) chat.releaseChatFocus(box) end))
 end)
 chat.guardStep()
 function chat.stop()
  if not chat.active then return end
  chat.spinning=false;chat.spamJump=false;chat.parrotEnabled=false;chat.parrotQueue={}
  chat.restoreSpin()
  chat.restoreInput()
  chat.active=false
  for _,c in ipairs(connections) do pcall(function()c:Disconnect()end) end
  for _,c in pairs(playerConnections) do pcall(function()c:Disconnect()end) end
  table.clear(connections);table.clear(playerConnections);table.clear(lastMessage)
 end
 chat.startInfiniteYield()
 notify("Chat controls ready. Say /commands.")
end)()




