local Players=game:GetService("Players")local UIS=game:GetService("UserInputService")local RS=game:GetService("ReplicatedStorage")local RunService=game:GetService("RunService")local player=Players.LocalPlayer local voidCleanup=function()end local env=getgenv and getgenv()or _G if type(env.IllegalPanelStop)=="function"then pcall(env.IllegalPanelStop)end if type(env.IllegalDodgeStop)=="function"then pcall(env.IllegalDodgeStop)end pcall(function()local character=player.Character local humanoid=character and character:FindFirstChildOfClass("Humanoid") if humanoid then humanoid.AutoRotate=true end end) local VERSION="182"local TUNE={TickRate=20,FastTickRate=32,ShotRange=65,DirectRange=55,OpenGoalClearance=5,FlickMinDistance=38,OwnKeeperLaneRadius=12,OwnKeeperHardRadius=5,FlickReach=14,ShotCandidateX={-0.42,0.42},ShotCandidateY={-0.38,-0.32},Gravity=196.2,Power={s0=35,s1=85,base=0.40,perStud=0.008,min=0.30,max=0.80},CurvePower={base=0.32,perStud=0.0045,min=0.35,max=0.85},LobPower={base=0.18,perStud=0.0055,min=0.22,max=1.0},Clearance={pressured=4,normal=5.5,open=7},HoldTime={pressured=0.20,normal=0.42,urgent=2.5},PressuredRange=25,KeeperCloseRange=27.3,FlickSafetyRange=20,FlickKeeperSafety=27.3,FlickThreatLead=0.8,ContestRange=8,TackleRange=4.0,TeammateYieldMargin=4,MarkCoverDistance=8,MarkGoalRadius=22,GK={lineOffset=3,maxOffset=10,nearPost=0.30,rushRange=24},KeeperReach=3.2,KeeperDiveReach=5.5,FieldReach=2.6,}local CONFIG_FILE="illegal-panel-v28-config.json"local AGGRESSION={"NORMAL","AGGRESSIVE","CAUTIOUS"}local cfg={debug=false,dryRun=false,flick=true,aggression=1,gkRush=true,autoEvade=true,}local function saveConfig()if type(writefile)~="function"then return end pcall(function()local lines={}for _,k in ipairs({"debug","dryRun","flick","gkRush","autoEvade"})do table.insert(lines,k.."="..tostring(cfg[k]))end table.insert(lines,"aggression="..tostring(cfg.aggression))writefile(CONFIG_FILE,table.concat(lines,"\n"))end)end local function loadConfig()if type(isfile)~="function"or type(readfile)~="function"then return end pcall(function()if not isfile(CONFIG_FILE)then return end for line in string.gmatch(readfile(CONFIG_FILE),"[^\n]+")do local key,value=string.match(line,"^([%w_]+)=(.+)$")if key and value then if value=="true"then value=true elseif value=="false"then value=false elseif tonumber(value)then value=tonumber(value)end if cfg[key]~=nil and type(cfg[key])==type(value)then cfg[key]=value end end end end)end loadConfig() cfg.debug=false cfg.dryRun=false cfg.flick=false cfg.gkRush=true cfg.autoEvade=true cfg.aggression=1 -- Headless state; no interface is created.
local UI={invertGoal=false,ego=false,makeWay=false,roleOverride="AUTO",autoGK=true,autoDribble=true,playButton={Text=""},curveStatus={Text=""},debugLabel={Text=""}}
local keyConnection local alive,enabled,sprint=true,false,nil local sourceName="FrostPanel_Stamina"local sprintModule local function getSprint()local client=RS:FindFirstChild("Client")local gameplay=client and client:FindFirstChild("Gameplay")local plr=gameplay and gameplay:FindFirstChild("Player")local module=plr and plr:FindFirstChild("Sprint")if not module or not module:IsA("ModuleScript")then return nil end local ok,result=pcall(require,module)if ok and type(result)=="table"and type(result.SetUnlimitedStamina)=="function"then return result end return nil end local function setStamina(on)if not sprint or type(sprint.SetUnlimitedStamina)~="function"then sprint=getSprint()end if not sprint then return false end local ok,result=pcall(sprint.SetUnlimitedStamina,sourceName,on)return ok and result~=false end local moduleCache={}local function requirePath(path)local node=RS for part in string.gmatch(path,"[^.]+")do node=node and node:FindFirstChild(part)end if not node or not node:IsA("ModuleScript")then return nil end local ok,result=pcall(require,node)return ok and type(result)=="table"and result or nil end local function getModule(path,need)local cached=moduleCache[path]if cached and(not need or type(cached[need])=="function")then return cached end local fresh=requirePath(path)if fresh then moduleCache[path]=fresh end return fresh end local function moduleUsable(mod,need)return type(mod)=="table"and(not need or type(mod[need])=="function")end local function flat(v)return Vector3.new(v.X,0,v.Z)end local playing=false local dodgeEnabled=false local dodge,controls,slide,teams,hitboxes local attackConnection local attackEvents,attacks,passCharges={},{},{}local lastDodge=0 local pickupGuardUntil,lastPickupServerTime,previousBallOwner=0,0,nil local possessionSince=0 local prepareForSlideDodge local MODULE_PATHS={dodge={path="Client.Gameplay.Actions.Dodge",need="HandleInputBegan"},controls={path="Modules.Gameplay.Controls",need="CreateInput"},slide={path="Modules.Actions.SlideTackle",need="GetSlidingUntil"},teams={path="Client.Gameplay.ActorTeams",need="GetActorTeamName"},hitboxes={path="Modules.Gameplay.HitboxSettings"},}local function refreshCoreModules(force)if force or not moduleUsable(dodge,"HandleInputBegan")then dodge=getModule(MODULE_PATHS.dodge.path,"HandleInputBegan")end if force or not moduleUsable(controls,"CreateInput")then controls=getModule(MODULE_PATHS.controls.path,"CreateInput")end if force or not moduleUsable(slide,"GetSlidingUntil")then slide=getModule(MODULE_PATHS.slide.path,"GetSlidingUntil")end if force or not moduleUsable(teams,"GetActorTeamName")then teams=getModule(MODULE_PATHS.teams.path,"GetActorTeamName")end if force or not moduleUsable(hitboxes)then hitboxes=getModule(MODULE_PATHS.hitboxes.path)end end local function isOpponent(other)if not other or other==player then return false end
 if typeof(other)=="Instance" and other:IsA("Model") then
  local own=player.Character
  if not own or not moduleUsable(teams,"GetCharacterTeamName") then return false end
  local ok1,mine=pcall(teams.GetCharacterTeamName,own)
  local ok2,theirs=pcall(teams.GetCharacterTeamName,other)
  if ok1 and ok2 and mine and theirs then return mine~=theirs end
  return false
 end if not moduleUsable(teams,"GetActorTeamName")then teams=getModule(MODULE_PATHS.teams.path,"GetActorTeamName")end if teams and type(teams.GetActorTeamName)=="function"then local ok1,mine=pcall(teams.GetActorTeamName,player)local ok2,theirs=pcall(teams.GetActorTeamName,other)if ok1 and ok2 and mine and theirs then return mine~=theirs end end if player.Team and other.Team then return player.Team~=other.Team end return false end local function sameTeam(other)if not other or other==player then return false end
 if typeof(other)=="Instance" and other:IsA("Model") then
  local own=player.Character
  if not own or not moduleUsable(teams,"GetCharacterTeamName") then return false end
  local ok1,mine=pcall(teams.GetCharacterTeamName,own)
  local ok2,theirs=pcall(teams.GetCharacterTeamName,other)
  if ok1 and ok2 and mine and theirs then return mine==theirs end
  return false
 end if not moduleUsable(teams,"GetActorTeamName")then teams=getModule(MODULE_PATHS.teams.path,"GetActorTeamName")end if teams and type(teams.GetActorTeamName)=="function"then local ok1,mine=pcall(teams.GetActorTeamName,player)local ok2,theirs=pcall(teams.GetActorTeamName,other)if ok1 and ok2 and mine and theirs then return mine==theirs end end if player.Team and other.Team then return player.Team==other.Team end return false end local function connectAttacks()for _,c in ipairs(attackEvents)do pcall(c.Disconnect,c)end table.clear(attackEvents)local remotes=RS:FindFirstChild("Remotes")local folder=remotes and remotes:FindFirstChild("Ball")if not folder then return false end for _,remote in ipairs(folder:GetChildren())do if remote.Name~="State"and(remote:IsA("RemoteEvent")or remote:IsA("UnreliableRemoteEvent"))then local connection=remote.OnClientEvent:Connect(function(kind,userId,...)if not(dodgeEnabled or playing)or type(userId)~="number"then return end local lookupOk,other=pcall(Players.GetPlayerByUserId,Players,userId)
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
 if not isOpponent(other)or type(kind)~="string"then return end if kind=="KickChargeCanceled"or kind=="KickReleased"then passCharges[other]=nil end if kind=="KickChargeStarted"then passCharges[other]=nil end local passing=false local passDirection for i=1,select("#",...)do local value=select(i,...)if type(value)=="string"then local label=value:lower()if label:find("pass",1,true)or label:find("lob",1,true)then passing=true end elseif typeof(value)=="Vector3"and value.Magnitude>0.95 and value.Magnitude<1.05 then local direction=flat(value)if direction.Magnitude>0.1 then passDirection=direction.Unit end end end local kindLower=kind:lower()local passStart=(kind=="KickChargeStarted"or kind=="KickChargeUpdated")or((kindLower:find("pass",1,true)or kindLower:find("lob",1,true))and(kindLower:find("start",1,true)or kindLower:find("charg",1,true)))if passStart and(passing or passCharges[other]~=nil or kindLower:find("pass",1,true)or kindLower:find("lob",1,true))then local signal=passCharges[other]or{}signal.seen=workspace:GetServerTimeNow()signal.direction=passDirection or signal.direction passCharges[other]=signal attacks[other]=nil return end if kind=="KickChargeCanceled"then attacks[other]=nil return end if kind~="TackleStarted"and kind~="KickChargeStarted"and kind~="KickChargeUpdated"and kind~="KickReleased"then return end local now=workspace:GetServerTimeNow()local entry=attacks[other]or{}if kind=="TackleStarted"or kind=="KickChargeStarted"then entry={}end entry.kind=kind=="TackleStarted"and"slide"or"kick"entry.seen=now entry.started=entry.started or now if kind=="KickChargeStarted"then entry.chargeStarted=now end if kind=="KickChargeUpdated"and not entry.chargeStarted then entry.chargeStarted=now end if kind=="KickReleased"then entry.releasedAt=now entry.chargeDuration=entry.chargeStarted and(now-entry.chargeStarted)or nil end if kind=="TackleStarted"then entry.direction=nil end for i=1,select("#",...)do local value=select(i,...)if typeof(value)=="Vector3"and value.Magnitude>0.95 and value.Magnitude<1.05 then local direction=flat(value)if direction.Magnitude>0.01 then entry.direction=direction.Unit end elseif kind=="TackleStarted"and type(value)=="number"and math.abs(value-now)<3 then entry.started=value end end attacks[other]=entry end)table.insert(attackEvents,connection)end end return#attackEvents>0 end local function getDodgeModules()refreshCoreModules(false)if not(dodge and controls and slide and teams)then return false end if type(dodge.HandleInputBegan)~="function"or type(controls.CreateInput)~="function"or type(controls.IsAvailable)~="function"then return false end if#attackEvents==0 then connectAttacks()end return true end local vimOk,vim=pcall(game.GetService,game,"VirtualInputManager")local INPUT_ACTIONS={shot={"Shoot","Kick","KickCharge","ShootCharge"},lob={"Lob","LobKick","LobShot"},flick={"Flick","FlickShot","DribblePast"},curve={"Curve","CurveShot","Swerve"},slide={"Slide","Tackle","SlideTackle"},jump={"Jump"},sprint={"Sprint"},}local function defaultVirtualKey(enumName)local ok,key=pcall(function()return Enum.KeyCode[enumName]end)return ok and key or nil end local function resolveBoundKey(actions,fallbackEnum)if moduleUsable(controls)then for _,fnName in ipairs({"GetKeyCodeForAction","GetBoundKey","GetKey","GetKeybind","GetKeyForAction"})do if type(controls[fnName])=="function"then for _,action in ipairs(actions)do local ok,res=pcall(controls[fnName],action)if ok and typeof(res)=="EnumItem"and res.EnumType==Enum.KeyCode then return res end if ok and type(res)=="table"and typeof(res.KeyCode)=="EnumItem"and res.KeyCode.EnumType==Enum.KeyCode then return res.KeyCode end end end end end return fallbackEnum or defaultVirtualKey("O")end local function tryControlsAction(module,actions,down,storedInput)local fn=down and"HandleInputBegan"or"HandleInputEnded"if not(module and moduleUsable(controls,"CreateInput")and type(module[fn])=="function")then return false end if not down then if storedInput and storedInput~=true then if type(storedInput)=="table" then pcall(function()storedInput.UserInputState=Enum.UserInputState.End end)end local ok=pcall(module[fn],storedInput,false)return ok end return false end for _,action in ipairs(actions)do local available=true if type(controls.IsAvailable)=="function"then local okAvail,avail=pcall(controls.IsAvailable,action)available=okAvail and avail end if available then local ok,input=pcall(controls.CreateInput,action)if ok and input then if type(input)=="table"and input.UserInputState==nil then pcall(function()input.UserInputState=Enum.UserInputState.Begin end)end local fired=pcall(module[fn],input,false)if fired then return input end end end end return false end local function keyDownViaVim(keyEnum)if not(vimOk and vim and keyEnum)then return false end return pcall(function()vim:SendKeyEvent(true,keyEnum,false,game)end)end local function keyUpViaVim(keyEnum)if not(vimOk and vim and keyEnum)then return false end return pcall(function()vim:SendKeyEvent(false,keyEnum,false,game)end)end local function keyDownRaw(keyEnum)if not keyEnum then return nil end if type(keypress)=="function"and type(keyrelease)=="function"then local ok=pcall(keypress,keyEnum.Value)if ok then return"executor"end end if keyDownViaVim(keyEnum)then return"virtual"end return nil end local function keyUpMethod(method,keyEnum)if method=="executor"and keyEnum then pcall(keyrelease,keyEnum.Value)elseif method=="virtual"and keyEnum then keyUpViaVim(keyEnum)end end local currentState,stateReason,stateSince="IDLE","",0 local stateLockUntil=0 local STATE_HOLD={CARRY=0.25,DEFEND=0.25,OPEN=0.30,MARK=0.35,CHASE=0.15}local passSeen={}local jukeUntil,jukeDirection=0,nil local function enterState(name,reason)if name==currentState then stateReason=reason or name return end local now=os.clock()if now<stateLockUntil and name~="SHOOT"and name~="DEADBALL"and name~="KEEPER"then stateReason=reason or name return end currentState,stateReason,stateSince=name,reason or name,now stateLockUntil=now+(STATE_HOLD[name]or 0.2)if name~="CARRY"then table.clear(passSeen)jukeUntil,jukeDirection=0,nil end end local IS_M={}local IS_Slide={delay=0,active=0,total=0,travel=0,dashDistance=0,dashSeconds=0,reachMax=0,ready=false}local IS_BoxHalf=0 local IS_Slides=setmetatable({},{__mode="k"})local IS_Flat=flat local IS_Tune={QualifyPadding=5,ContactPadding=1.2,CloseNow=2,ScanRange=44,InterceptSteps=12,FireLead=0.10,FireGrace=0.06,RearAim=0.55,RearBehind=0.20}local function IS_Finite(n)return type(n)=="number"and n==n and math.abs(n)<math.huge end local function IS_LoadSlide()IS_M.SlideTackle,IS_M.Hitboxes=slide,hitboxes local tackle=IS_M.SlideTackle if type(tackle)~="table"then return false end if type(tackle.GetSlidingUntil)~="function"then return false end if type(tackle.GetTravel)~="function"then return false end local constants=tackle.Constants if type(constants)~="table"then return false end local delay,active,total=constants.HitboxDelaySeconds,constants.HitboxSeconds,constants.TotalMotionSeconds local travel,dashDistance,dashSeconds=constants.Distance,constants.StartupDashDistance,constants.StartupDashSeconds if not(IS_Finite(delay)and IS_Finite(active)and IS_Finite(total)and IS_Finite(travel)and IS_Finite(dashDistance)and IS_Finite(dashSeconds))then return false end if dashSeconds<=0 or total<=dashSeconds or dashDistance<=0 then return false end local box=IS_M.Hitboxes and IS_M.Hitboxes.SlideTackle if type(box)~="table"or typeof(box.Size)~="Vector3"then return false end IS_Slide.delay=delay IS_Slide.active=active IS_Slide.total=total IS_Slide.travel=travel IS_Slide.dashDistance=dashDistance IS_Slide.dashSeconds=dashSeconds local reachMax=constants.TargetReachMaximumStuds if IS_Finite(reachMax)and reachMax>0 then IS_Slide.reachMax=reachMax end IS_BoxHalf=math.max(box.Size.X,box.Size.Z)*0.5 IS_Slide.ready=true return true end local function IS_SlideAge(character,now)local ok,untilTime=pcall(IS_M.SlideTackle.GetSlidingUntil,character)if not(ok and IS_Finite(untilTime))then return nil end return now-(untilTime-IS_Slide.total)end local function IS_TravelAt(age)if age<=0 then return 0 end local ok,value=pcall(IS_M.SlideTackle.GetTravel,age)if ok and IS_Finite(value)then return value end local dashSpeed=IS_Slide.dashDistance/IS_Slide.dashSeconds if age<=IS_Slide.dashSeconds then return dashSpeed*age end local rest=math.max(0,IS_Slide.travel-IS_Slide.dashDistance)local restTime=IS_Slide.total-IS_Slide.dashSeconds return IS_Slide.dashDistance+rest*math.clamp((age-IS_Slide.dashSeconds)/restTime,0,1)end local function IS_SlideThreat(hrp, entry, now, lead)
    local root, character = entry.root, entry.character
    local qualify = IS_BoxHalf + IS_Tune.QualifyPadding
    local contact = IS_BoxHalf + IS_Tune.ContactPadding
    local windowStart = IS_Slide.delay
    local windowEnd = IS_Slide.delay + IS_Slide.active
    local offset = IS_Flat(hrp.Position - root.Position)
    local distance = offset.Magnitude
    if distance > IS_Tune.ScanRange then return nil end

    local age = IS_SlideAge(character, now)
    local direction
    local record = IS_Slides[character]
    if record and now - record.seen < 2.5 then
        local packetAge = now - record.started
        if not age or packetAge < age then age = packetAge end
        direction = record.direction
    end
    if not age or age < -0.06 or age > windowEnd + IS_Tune.FireGrace then return nil end
    if distance < 0.05 then
        local overlapDirection = IS_Flat(root.CFrame.LookVector)
        if overlapDirection.Magnitude < 0.01 then overlapDirection = Vector3.new(0,0,-1) end
        return { root = root, kind = "SLIDE", fireAt = 0, score = 0, age = age, direction = overlapDirection.Unit }
    end
    if not direction then
        local look = IS_Flat(root.CFrame.LookVector)
        if look.Magnitude > 0.01 then direction = look.Unit end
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

    return { root = root, kind = "SLIDE", fireAt = fireAt, score = target, age = age, direction = direction }
end

local function dodgeTick()if not UI.autoDribble then return end if not(dodgeEnabled or playing)or os.clock()-lastDodge<0.22 then return end local character=player.Character local root=character and character:FindFirstChild("HumanoidRootPart")local humanoid=character and character:FindFirstChildOfClass("Humanoid")if not root or not humanoid or humanoid.Health<=0 then return end if not moduleUsable(dodge,"IsDribbling")then dodge=getModule(MODULE_PATHS.dodge.path,"HandleInputBegan")end if dodge and type(dodge.IsDribbling)=="function"then local ok,active=pcall(dodge.IsDribbling)if ok and active then return end end local now=workspace:GetServerTimeNow()if not moduleUsable(slide,"GetSlidingUntil")then slide=getModule(MODULE_PATHS.slide.path,"GetSlidingUntil")end if not IS_Slide.ready then pcall(IS_LoadSlide)end local slideConstants=slide and slide.Constants if slideConstants and type(slide.GetSlidingUntil)=="function"and type(slideConstants)=="table"and type(slideConstants.TotalMotionSeconds)=="number"then for _,other in ipairs(Players:GetPlayers())do local r=other.Character and other.Character:FindFirstChild("HumanoidRootPart")if r and isOpponent(other)and(r.Position-root.Position).Magnitude<=44 then local ok,untilTime=pcall(slide.GetSlidingUntil,other.Character)if ok and type(untilTime)=="number"then local started=untilTime-slideConstants.TotalMotionSeconds local age=now-started if age>=-0.06 and age<=slideConstants.TotalMotionSeconds+0.06 then local entry=attacks[other]if not entry or entry.kind~="slide"or math.abs(entry.started-started)>0.15 then entry={kind="slide",started=started}attacks[other]=entry end entry.seen=now end end end end end if IS_Slide.scanKeeperPunch then pcall(IS_Slide.scanKeeperPunch,root,now) end if IS_Slide.scanNPCAttacks then pcall(IS_Slide.scanNPCAttacks,root,now) end
local bestAttack,bestScore,bestKind
local dangerCount=0
for other,attack in pairs(attacks) do
 local model=other:IsA("Player") and other.Character or (other:IsA("Model") and other or nil)
 local otherRoot=model and model:FindFirstChild("HumanoidRootPart")
 local opponent=other:IsA("Player") and isOpponent(other) or (IS_Slide.isNPCOpponent and IS_Slide.isNPCOpponent(model))
 if not otherRoot or not opponent or now-attack.seen>1.0 then
  attacks[other]=nil
 else
  local offset=flat(root.Position-otherRoot.Position)
  local distance=offset.Magnitude
  local direction=attack.direction or flat(otherRoot.CFrame.LookVector)
  if direction.Magnitude>0.01 then direction=direction.Unit end
  local facing=distance>0.01 and direction:Dot(offset.Unit) or 1
  local danger,score=false,math.huge
  if attack.kind=="kick" then
   local charge=attack.chargeDuration or (attack.chargeStarted and now-attack.chargeStarted)
   local fresh=not attack.releasedAt or now-attack.releasedAt<=0.45
   local keeperAttack=attack.goalkeeperPunch or (other:IsA("Player") and IS_Slide.isKeeper and IS_Slide.isKeeper(other)) local charged=keeperAttack or (charge and charge>=(distance<=3 and 0.18 or (distance<=4 and 0.20 or 0.225))) or (charge==nil and attack.releasedAt~=nil)
   danger=fresh and charged and distance<=(keeperAttack and 8 or 7.75) and (facing>=0.55 or distance<=3 or (keeperAttack and distance<=4))
   if danger then score=0 end
  elseif attack.kind=="slide" and IS_Slide.ready and distance<=12 then
   IS_Slides[model]=attack
   local threat=IS_SlideThreat(root,{root=otherRoot,character=model},now,IS_Tune.FireLead)
   if threat then
    danger=threat.age>=threat.fireAt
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
end
if bestAttack then
 if cfg.dryRun then bestAttack.fired=true;return end
 if bestKind=="slide" and dangerCount==1 and playing and previousBallOwner==player.UserId and IS_Slide.tryEvade
  and IS_Slide.tryEvade(character,root,humanoid,bestAttack,bestAttack.slideThreat) then return end
 IS_Slide.evadeUntil=0
 if type(controls.GetCooldownRemaining)=="function" then
  local valid,remaining=pcall(controls.GetCooldownRemaining,"Dribble")
  if valid and type(remaining)=="number" and remaining>0.05 then return end
 end
 if prepareForSlideDodge and not prepareForSlideDodge() then return end
 local ok,available=pcall(controls.IsAvailable,"Dribble")
 if ok and available then
  local made,input=pcall(controls.CreateInput,"Dribble")
  if made and input then
   if type(input)=="table" and input.UserInputState==nil then
    pcall(function() input.UserInputState=Enum.UserInputState.Begin end)
   end
   local fired,result=pcall(dodge.HandleInputBegan,input,false)
   if fired and result~=false then lastDodge=os.clock();bestAttack.fired=true;IS_Slide.recentOpponent=bestAttack.opponent;IS_Slide.recentDodgeUntil=lastDodge+1.2 end
  end
 end
end
end
local controllers,moveChar=nil,nil local lastMove=0 local lastContestJump=0 local autoJumpEnabled=false local nextFreeJump=os.clock()+math.random(6,11)local recovering={}local feintStart,nextFeint,feintSide=0,0,1 local KEY={}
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
KEY.jumpHeld,KEY.jumpMethod=false,nil KEY.releaseJump=function()if not KEY.jumpHeld then return end keyUpMethod(KEY.jumpMethod,Enum.KeyCode.Space)KEY.jumpHeld,KEY.jumpMethod=false,nil end KEY.contestJump=function(humanoid,deliberate,holdTime)if cfg.dryRun or((not autoJumpEnabled and not deliberate)or KEY.jumpHeld)then return end local key=resolveBoundKey(INPUT_ACTIONS.jump,Enum.KeyCode.Space)local method=keyDownRaw(key)if method then KEY.jumpMethod=method KEY.jumpHeld=true task.delay(holdTime or 0.08,KEY.releaseJump)else humanoid.Jump=true end end local renderMoveConnection,simulationMoveConnection KEY.ownedMove=nil KEY.sprintHeld,KEY.sprintMethod,KEY.lastSprintRefresh=false,nil,0 KEY.autoSprint=function(on)
 local now=os.clock()
 if on then
  -- Re-arm Shift if the game lost its held state during kickoff or respawn.
  if KEY.sprintHeld and now-(KEY.lastSprintCheck or 0)>=0.6 then
   KEY.lastSprintCheck=now
   local sprintClient=sprint or getSprint()
   if sprintClient and type(sprintClient.IsKeyHeld)=="function" then
    local checked,held=pcall(sprintClient.IsKeyHeld)
    if checked and held==false then
     if KEY.sprintMethod=="executor" then pcall(keyrelease,0x10)
     elseif KEY.sprintMethod=="virtual" and vimOk and vim then
      pcall(function() vim:SendKeyEvent(false,Enum.KeyCode.LeftShift,false,game) end)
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
   ok=pcall(function() vim:SendKeyEvent(true,Enum.KeyCode.LeftShift,false,game) end)
   if ok then KEY.sprintMethod="virtual" end
  end
  if ok then KEY.sprintHeld=true KEY.lastSprintRefresh=now end
 elseif KEY.sprintHeld then
  if KEY.sprintMethod=="executor" then pcall(keyrelease,0x10)
  elseif KEY.sprintMethod=="virtual" and vimOk and vim then
   pcall(function() vim:SendKeyEvent(false,Enum.KeyCode.LeftShift,false,game) end)
  end
  KEY.sprintHeld,KEY.sprintMethod,KEY.lastSprintRefresh=false,nil,0
 end
end
local function stopMoving()KEY.autoSprint(false)if moveChar and KEY.ownedMove and moduleUsable(controllers,"GetMoveCommand")and type(controllers.GetMoveCommand)=="function"then local ok,current=pcall(controllers.GetMoveCommand,moveChar)if ok and typeof(current)=="Vector3"and(current-KEY.ownedMove).Magnitude<0.05 then pcall(controllers.SetMoveCommand,moveChar,Vector3.zero)end end moveChar,KEY.ownedMove=nil,nil end local function setMove(character,direction)if cfg.dryRun then return true end if not moduleUsable(controllers,"SetMoveCommand")then controllers=getModule("Modules.Characters.CharacterControllers","SetMoveCommand")end if not controllers then return false end local ok=pcall(controllers.SetMoveCommand,character,direction)if ok then moveChar,KEY.ownedMove=character,direction;KEY.autoSprint(true)end return ok end local function teamName(character)if not moduleUsable(teams,"GetCharacterTeamName")then local fresh=getModule(MODULE_PATHS.teams.path)if fresh and type(fresh.GetCharacterTeamName)=="function"then teams=fresh end end if teams and type(teams.GetCharacterTeamName)=="function"then local ok,name=pcall(teams.GetCharacterTeamName,character)if ok and type(name)=="string"then local low=name:lower():gsub("%s+","")if low=="team1"then return"Team1"end if low=="team2"then return"Team2"end end end if teams and type(teams.GetActorTeamName)=="function"then local ok,name=pcall(teams.GetActorTeamName,player)if ok and type(name)=="string"then local low=name:lower():gsub("%s+","")if low=="team1"then return"Team1"end if low=="team2"then return"Team2"end end end return nil end local function goalPart(side)local map=workspace:FindFirstChild("Map")local data=map and map:FindFirstChild("Data")local holder=data and data:FindFirstChild(side)return holder and holder:FindFirstChild("Goal")end local function goalCenterOf(goal)if not goal then return nil end if goal:IsA("BasePart")then return goal.Position end if goal:IsA("Model")then return goal:GetPivot().Position end return nil end local function opposingGoal(character,lowAim)local mine=teamName(character)if not mine then return nil end local targetSide=mine=="Team1"and"Team2"or"Team1"if UI.invertGoal then targetSide=targetSide=="Team1"and"Team2"or"Team1"end local goal=goalPart(targetSide)if not goal then return nil end if goal:IsA("BasePart")then return lowAim and(goal.CFrame*CFrame.new(0,-goal.Size.Y*0.22,0)).Position or goal.Position,goal.CFrame,goal.Size end if goal:IsA("Model")then local cf,size=goal:GetBoundingBox()return lowAim and(cf*CFrame.new(0,-size.Y*0.22,0)).Position or cf.Position,cf,size end return nil end local function ownGoalPoint(character)local mine=teamName(character)if not mine then return nil end local ownSide=mine if UI.invertGoal then ownSide=ownSide=="Team1"and"Team2"or"Team1"end return goalCenterOf(goalPart(ownSide))end local isGoalkeeper 
local function buildSnapshot(character,root)
 local snap={players={},opponents={},teammates={},byPlayer={}}
 local myPos=root.Position
 local function add(actor,c,opponent,teammate)
  local r=c and c:FindFirstChild("HumanoidRootPart")
  local h=c and c:FindFirstChildOfClass("Humanoid")
  if not r or not h or h.Health<=0 then return end
  local keeper=isGoalkeeper(actor)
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
 return best end local function laneClearance(a,b,point)local ab=flat(b-a)local len2=ab:Dot(ab)if len2<1e-3 then return math.huge end local p=flat(point)local t=math.clamp((p-a):Dot(ab)/len2,0,1)return(p-(a+ab*t)).Magnitude end local function ownKeeperLaneSafe(character,root,point,gk)if gk==nil then gk=ownKeeperRoot(character)end if not gk then return true end if point then return laneClearance(root.Position,point,gk.Position)>TUNE.OwnKeeperLaneRadius end return flat(gk.Position-root.Position).Magnitude>TUNE.OwnKeeperLaneRadius-2 end local function ownKeeperLaneClearance(root,point,gk)if not gk then return math.huge end return laneClearance(root.Position,point,gk.Position)end local renderer,shootClient local SHOT={} SHOT.lastTackle,SHOT.nextShot,SHOT.shotToken=0,0,0 SHOT.chargingShot,SHOT.shotInput,SHOT.shotCameraFov=false,nil,nil SHOT.shotStarted,SHOT.shotSnapUntil=0,0 SHOT.shotSpinTime=0.35 SHOT.shotAimTarget=nil SHOT.flickBackDirection=nil SHOT.shotRunDirection=nil SHOT.shotFinalizing=false SHOT.shotIsLob=false SHOT.shotIsCurve=false KEY.curveHeld,KEY.curveMethod,KEY.curveKey=false,nil,Enum.KeyCode.L SHOT.curveDirection,SHOT.curveSweepUntil=1,0 SHOT.curveLogging,SHOT.curveSawL,SHOT.curveSawO,SHOT.curveMoves=false,false,false,0 KEY.curveSnapRestore=nil KEY.curveInputBegan=UIS.InputBegan:Connect(function(input)if not SHOT.curveLogging then return end if input.KeyCode==Enum.KeyCode.L then SHOT.curveSawL=true end if input.KeyCode==Enum.KeyCode.O then SHOT.curveSawO=true end end)KEY.curveInputChanged=UIS.InputChanged:Connect(function(input)if SHOT.curveLogging and input.UserInputType==Enum.UserInputType.MouseMovement then SHOT.curveMoves+=1 end end)SHOT.shotPhase="idle"SHOT.shotProtocolUntil=0 SHOT.lastPickupJump=-100 SHOT.pickupRunUntil,SHOT.pickupRunDirection=0,nil KEY.shotHeld,KEY.shotMethod,KEY.shotInputRef,KEY.shotKeyEnum=false,nil,nil,Enum.KeyCode.O KEY.lobPowerRestore=nil SHOT.ignoreAutoOUntil=0 KEY.flickHeld,KEY.flickMethod,KEY.flickInputRef,KEY.flickKeyEnum=false,nil,nil,Enum.KeyCode.Q KEY.tackleHeld,KEY.tackleMethod,KEY.tackleInputRef,KEY.tackleKeyEnum=false,nil,nil,Enum.KeyCode.E KEY.curveInputRef=nil local function getShootClient()if moduleUsable(shootClient,"HandleInputBegan")then return shootClient end for _,path in ipairs({"Client.Gameplay.Actions.Shoot","Client.Gameplay.Actions.Kick","Modules.Actions.Kick"})do local m=getModule(path)if moduleUsable(m,"HandleInputBegan")then shootClient=m;return m end end return nil end local function pressShootHold(handler)
 -- O is configured as a shoot key; hold it down until the planned release.
 local method=keyDownRaw(Enum.KeyCode.O)
 if method then return method,Enum.KeyCode.O end
 local input=tryControlsAction(handler,INPUT_ACTIONS.shot,true)
 if input then return "controls",input end
 return nil,nil
end
local function pressHold(actions,fallbackEnum,handler)local input=tryControlsAction(handler,actions,true)if input then return"controls",input,fallbackEnum end local key=resolveBoundKey(actions,fallbackEnum)local method=keyDownRaw(key)if method then return method,key,key end return nil,nil,key end local function releaseHold(method,ref,handler,actions)if method=="controls"then tryControlsAction(handler,actions or{},false,ref)elseif method=="executor"or method=="virtual"then keyUpMethod(method,ref)end end local function releaseMouse()if not KEY.shotHeld then return end releaseHold(KEY.shotMethod,KEY.shotInputRef or KEY.shotKeyEnum,shootClient,SHOT.shotIsLob and INPUT_ACTIONS.lob or INPUT_ACTIONS.shot)KEY.shotHeld,KEY.shotMethod,KEY.shotInputRef=false,nil,nil end local function releaseFlick()if not KEY.flickHeld then return end if KEY.flickMethod=="flick-q-executor" then pcall(keyrelease,0x51) else releaseHold(KEY.flickMethod,KEY.flickInputRef or KEY.flickKeyEnum,nil,INPUT_ACTIONS.flick) end KEY.flickHeld,KEY.flickMethod,KEY.flickInputRef=false,nil,nil end local function releaseCurve()if not KEY.curveHeld then return end releaseHold(KEY.curveMethod,KEY.curveInputRef or KEY.curveKey,nil,INPUT_ACTIONS.curve)KEY.curveHeld,KEY.curveMethod,KEY.curveInputRef,SHOT.curveSweepUntil=false,nil,nil,0 end local function releaseTackle()
 if not KEY.tackleHeld then return end
 if KEY.tackleMethod=="executor" then pcall(keyrelease,0x45)
 elseif KEY.tackleMethod=="virtual" and vimOk and vim then
  pcall(function() vim:SendKeyEvent(false,Enum.KeyCode.E,false,game) end)
 end
 KEY.tackleHeld,KEY.tackleMethod,KEY.tackleInputRef=false,nil,nil
end local function finishShotVisual()local abandonedTarget=env.FrostShotTarget env.FrostSweepAim=nil SHOT.oppositeAimTarget=nil SHOT.previewCenter=nil SHOT.shotCameraOffset=nil if SHOT.curveLogging then SHOT.curveLogging=false UI.curveStatus.Text="Curve seen: L "..tostring(SHOT.curveSawL).." | O "..tostring(SHOT.curveSawO).." | mouse "..tostring(SHOT.curveMoves)end if KEY.curveSnapRestore then if env.GoalSnipe==KEY.curveSnapRestore.instance then KEY.curveSnapRestore.instance.snapOn=KEY.curveSnapRestore.value end KEY.curveSnapRestore=nil end if KEY.lobPowerRestore then if env.GoalSnipe==KEY.lobPowerRestore.instance then KEY.lobPowerRestore.instance.powerOn=KEY.lobPowerRestore.value end KEY.lobPowerRestore=nil end releaseFlick()releaseMouse()releaseCurve()SHOT.chargingShot=false if os.clock()>=SHOT.shotProtocolUntil then task.delay(0.3,function()if env.FrostShotTarget==abandonedTarget and not SHOT.chargingShot then env.FrostShotTarget=nil end end)end SHOT.shotPhase="idle"SHOT.missedKeeperShot=false SHOT.shotIsLob=false SHOT.shotIsCurve=false SHOT.outsideKeeperCurve=false SHOT.shotRunDirection=nil SHOT.flickBackDirection=nil local cam=workspace.CurrentCamera if cam and SHOT.shotCameraFov then cam.FieldOfView=SHOT.shotCameraFov end SHOT.shotCameraFov=nil end 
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
local matchSettings isGoalkeeper=function(actor)
 if not actor then return false end
 local character=actor:IsA("Player") and actor.Character or (actor:IsA("Model") and actor or nil)
 if not character then return false end if not moduleUsable(matchSettings,"IsGoalkeeperCharacter")then matchSettings=getModule("Modules.Gameplay.MatchSettings","IsGoalkeeperCharacter")or getModule("Modules.Gameplay.MatchSettings")end if not moduleUsable(matchSettings,"IsGoalkeeperCharacter")then return false end local ok,result=pcall(matchSettings.IsGoalkeeperCharacter,character)return ok and result==true end IS_Slide.isKeeper=function(target) if not target then return false end local ok,result=pcall(isGoalkeeper,target) if ok and result then return true end if target:GetAttribute("ActiveGoalkeeper")==true then return true end local c=target:IsA("Player") and target.Character or (target:IsA("Model") and target or nil) return c and c:GetAttribute("ActiveGoalkeeper")==true or false end

-- Include match NPCs: Players:GetPlayers() does not contain AI-controlled characters.
-- Scans are cached so the match loop does not traverse the map every frame.
KEY.matchNPCs=function()
 local now=os.clock()
 if KEY.npcScanAt and now-KEY.npcScanAt<2 then return KEY.npcCharacters or {} end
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
IS_Slide.scanNPCAttacks=function(root,now)
 if os.clock()<(IS_Slide.nextNPCScan or 0) then return end
 IS_Slide.nextNPCScan=os.clock()+0.06
 if not moduleUsable(slide,"GetSlidingUntil") then return end
 local constants=slide.Constants
 local total=type(constants)=="table" and tonumber(constants.TotalMotionSeconds)
 if not total then return end
 for _,model in ipairs(KEY.matchNPCs()) do
  if IS_Slide.isNPCOpponent(model) then
   local r=model:FindFirstChild("HumanoidRootPart")
   local hum=model:FindFirstChildOfClass("Humanoid")
   if r and hum and hum.Health>0 and flat(r.Position-root.Position).Magnitude<=44 then
    local ok,untilTime=pcall(slide.GetSlidingUntil,model)
    local started=ok and type(untilTime)=="number" and untilTime-total or nil
    if started and now-started>=-0.06 and now-started<=total+0.06 then
     local entry=attacks[model]
     if not entry or entry.kind~="slide" or math.abs(entry.started-started)>0.15 then
      entry={kind="slide",started=started};attacks[model]=entry
     end
     entry.seen=now
    else
     local animator=hum:FindFirstChildOfClass("Animator")
     if animator and flat(r.Position-root.Position).Magnitude<=9 then
      local got,tracks=pcall(animator.GetPlayingAnimationTracks,animator)
      if got then
       for _,track in ipairs(tracks) do
        local animation=track.Animation
        local label=string.lower((animation and animation.Name or "").." "..(track.Name or ""))
        if not track.Looped and label:find("kick",1,true) and not label:find("pass",1,true) then
         local entry=attacks[model]
         if not entry or entry.kind~="kick" or entry.track~=track then
          entry={kind="kick",started=now-track.TimePosition,chargeStarted=now-track.TimePosition,track=track}
          attacks[model]=entry
         end
         entry.seen=now
         break
        end
       end
      end
     end
    end
   end
  end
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
 if KEY.tackleHeld then releaseTackle() end
 return true
end KEY.opponentDodgeUntil=setmetatable({},{__mode="k"})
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
  ok=pcall(function() vim:SendKeyEvent(true,Enum.KeyCode.E,false,game) end)
  if ok then KEY.tackleMethod="virtual" end
 end
 if not ok then return false end
 KEY.tackleHeld=true
 SHOT.lastTackle=os.clock()
 task.delay(0.12,releaseTackle)
 return true
end
local lastDefensiveKick,nextDefensiveChoice=0,0 local function tryDefensiveKick()if SHOT.chargingShot or KEY.shotHeld or os.clock()-lastDefensiveKick<1.4 or os.clock()-lastDodge<0.65 then return false end if dodge and type(dodge.IsDribbling)=="function"then local ok,active=pcall(dodge.IsDribbling)if ok and active then return false end end if cfg.dryRun then lastDefensiveKick=os.clock();return true end SHOT.shotIsLob=false SHOT.ignoreAutoOUntil=os.clock()+0.25 local method,ref=pressHold(INPUT_ACTIONS.shot,Enum.KeyCode.O,getShootClient())if not method then return false end KEY.shotMethod,KEY.shotInputRef,KEY.shotKeyEnum=method,ref,ref KEY.shotHeld=true lastDefensiveKick=os.clock()task.delay(0.8,function()if not SHOT.chargingShot then releaseMouse()end end)return true end local POWER_FILE="illegal-panel-v28-power.json"local powerModel={s0=TUNE.Power.s0,s1=TUNE.Power.s1,calibrated=false}local function loadPowerModel()if type(isfile)~="function"or type(readfile)~="function"then return end pcall(function()if not isfile(POWER_FILE)then return end local s0,s1=string.match(readfile(POWER_FILE),"([%-%d%.]+),([%-%d%.]+)")s0,s1=tonumber(s0),tonumber(s1)if s0 and s1 and s1>10 then powerModel.s0,powerModel.s1,powerModel.calibrated=s0,s1,true end end)end local function savePowerModel()if type(writefile)~="function"then return end pcall(function()writefile(POWER_FILE,string.format("%.3f,%.3f",powerModel.s0,powerModel.s1))end)end loadPowerModel()local function shotSpeedForHold(hold)return powerModel.s0+powerModel.s1*hold end local function holdForDistance(distance,kind)if kind=="lob"then local P=TUNE.LobPower return math.clamp(P.base+P.perStud*distance,P.min,P.max)elseif kind=="curve"then local P=TUNE.CurvePower return math.clamp(P.base+P.perStud*distance,P.min,P.max)end local P=TUNE.Power return math.clamp(P.base+P.perStud*distance,P.min,P.max)end local calibration={active=false,index=0,holds={0.35,0.5,0.65,0.8,0.95},samples={},waitUntil=0,shotAt=0,measuring=false,measureStart=0,startPos=nil,nextAt=0}local function fitPowerModel(samples)local n,sx,sy,sxx,sxy=0,0,0,0,0 for _,sample in ipairs(samples)do n+=1;sx+=sample.hold;sy+=sample.speed;sxx+=sample.hold*sample.hold;sxy+=sample.hold*sample.speed end local denom=n*sxx-sx*sx if n>=2 and math.abs(denom)>1e-6 then local s1=(n*sxy-sx*sy)/denom local s0=(sy-s1*sx)/n if s1>10 and s0>=0 then powerModel.s0,powerModel.s1,powerModel.calibrated=s0,s1,true savePowerModel()return true end end return false end local function calibrationTick(owner,ball,known,velocity)if not calibration.active then return end local now=os.clock()if calibration.measuring then if now-calibration.measureStart<0.28 then return end calibration.measuring=false if known and ball and calibration.startPos then local moved=flat(ball-calibration.startPos).Magnitude local speed=moved/math.max(now-calibration.measureStart-0.05,0.05)table.insert(calibration.samples,{hold=calibration.holds[calibration.index],speed=speed})end calibration.index+=1 calibration.nextAt=now+1.4 if calibration.index>#calibration.holds then calibration.active=false local okFit=fitPowerModel(calibration.samples)UI.curveStatus.Text=okFit and("Power calibrated: s0="..string.format("%.1f",powerModel.s0).." s1="..string.format("%.1f",powerModel.s1))or"Calibration failed (no ball readings)"UI.playButton.Text="Auto Play: ON"else UI.curveStatus.Text="Calibrating "..calibration.index.."/"..#calibration.holds.." (hold "..calibration.holds[calibration.index].."s)"end return end if now<calibration.nextAt then return end if owner==player.UserId then calibration.shotAt=now calibration.startPos=ball calibration.measuring=true calibration.measureStart=now+calibration.holds[calibration.index]SHOT.nextShot=0 calibration.shot=true end end local lastShot={point=nil,time=-100,mode="straight",cornerIndex=0}local function simulateShotArc(from,target,speed,flight,snap,aimSide)local d=flat(target-from)local dist=d.Magnitude if dist<0.5 or flight<=0.02 then return nil end local g=TUNE.Gravity local h=target.Y-from.Y local vy=(h+0.5*g*flight*flight)/flight local dir=d.Unit local minClearance,blocker=math.huge,nil local steps=10 for i=1,steps do local t=flight*(i/steps)local p=Vector3.new(from.X+dir.X*speed*t,from.Y+vy*t-0.5*g*t*t,from.Z+dir.Z*speed*t)for _,item in ipairs(snap.opponents)do local predicted=item.pos+Vector3.new(item.flatVel.X*t,0,item.flatVel.Z*t)local gap=(p-predicted).Magnitude local reach=TUNE.FieldReach if item.keeper then reach=keeperReachAgainst(item,aimSide)end local clear=gap-reach if clear<minClearance then minClearance,blocker=clear,item end end end return{clearance=minClearance,flight=flight,blocker=blocker}end local function planShot(character,root,snap,goalFrame,goalSize,goal,gkItem,preferStraight)local from=root.Position local dist=flat(goal-from).Magnitude local best=nil local modes={"straight"}local gate=cfg.aggression==2 and 1.15 or(cfg.aggression==3 and 0.85 or 1.0) local nearFieldDefenders=0 for _,opponent in ipairs(snap.opponents) do if not opponent.keeper and opponent.dist<=30 then nearFieldDefenders+=1 end end local allowCentral=false local shotXs={TUNE.ShotCandidateX[1],TUNE.ShotCandidateX[2]} if allowCentral then table.insert(shotXs,-0.14);table.insert(shotXs,0.14);table.insert(shotXs,0) end for xi,fx in ipairs(shotXs)do for yi,fy in ipairs(TUNE.ShotCandidateY)do local point=(goalFrame*CFrame.new(goalSize.X*fx,goalSize.Y*fy,0)).Position if flat(point-from).Magnitude>0.5 then local localX=goalFrame:PointToObjectSpace(point).X local aimSide=localX>=0 and 1 or-1 for _,mode in ipairs(modes)do local keeperX=gkItem and goalFrame:PointToObjectSpace(gkItem.pos).X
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
-- Keep the open-goal range 40% below the former 68.75%-field limit.
KEY.emptyGoalShotRange=function(character)
 local own=ownGoalPoint(character)
 local enemy=opposingGoal(character)
 if not own or not enemy then return TUNE.ShotRange*0.6 end
 return flat(enemy-own).Magnitude*0.4125
end
local centerRecovery=false local function centerLaneTarget(character,root,goal)local ownPos=ownGoalPoint(character)if not ownPos then centerRecovery=false;return nil end local field=flat(goal-ownPos)local length=field.Magnitude if length<50 or flat(goal-root.Position).Magnitude>70 then centerRecovery=false;return nil end local axis=field.Unit local lateral=Vector3.new(-axis.Z,0,axis.X)local relative=flat(root.Position-ownPos)local offset=relative:Dot(lateral)if centerRecovery then if math.abs(offset)<10 then centerRecovery=false end elseif math.abs(offset)>18 then centerRecovery=true end if not centerRecovery then return nil end local progress=math.clamp(relative:Dot(axis)+8,0,math.max(0,length-32))local destination=ownPos+axis*progress+lateral*math.clamp(offset,-8,8) return Vector3.new(destination.X,root.Position.Y,destination.Z)end local lastDryShot=0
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
local function tryShot(plan,directShot)
if not cfg.flick then directShot=true end
if SHOT.chargingShot or KEY.shotHeld or os.clock()<SHOT.nextShot or (not plan.followFake and plan.mode~="lob" and os.clock()-lastDodge<0.6) then return false end
if dodge and type(dodge.IsDribbling)=="function" then
 local ok,active=pcall(dodge.IsDribbling)
 if ok and active and plan.followFake and type(dodge.EndDribbleForStrike)=="function" then
  pcall(dodge.EndDribbleForStrike)
  ok,active=pcall(dodge.IsDribbling)
 end
 if ok and active then return false end
end local character=player.Character local humanoid=character and character:FindFirstChildOfClass("Humanoid")local root=character and character:FindFirstChild("HumanoidRootPart")if not humanoid or not root or not KEY.frontShotZone(character,root,plan.openTop) then return false end local useLob=plan.mode=="lob"local useCurve=plan.mode=="curve"
local fakeEligible=false
local didFlick=false
if not plan.noFake and not plan.openTop and not plan.followFake and not useLob and not useCurve and (KEY.matchShots.count or 0)>=2 and (KEY.fakeStreak or 0)<2 then
 local fakeClient=getShootClient()
 fakeEligible=fakeClient~=nil and type(fakeClient.CancelCharge)=="function"
end
if not directShot then local shotSnap=buildSnapshot(character,root) SHOT.flickBackDirection=plan.flickDirection or chooseFlickDirection(character,root,plan.point,shotSnap,ownKeeperRoot(character),ownGoalPoint(character)) if not SHOT.flickBackDirection then return false end end if cfg.dryRun then lastDryShot=os.clock()lastShot={point=plan.point,time=os.clock(),mode=plan.mode,cornerIndex=plan.cornerIndex or 0}return true end local _,goalFrame,goalSize=opposingGoal(character)
if not goalFrame or not goalSize or typeof(plan.point)~="Vector3" then return false end
SHOT.shotToken+=1 local token=SHOT.shotToken
SHOT.shotAimTarget=(plan.outsideKeeperCurve or plan.keeperMiss) and plan.point or (KEY.aimAwayFromKeeper(character,plan.point,plan.openTop) or plan.point)
plan.point=SHOT.shotAimTarget
local finalLocal=goalFrame:PointToObjectSpace(SHOT.shotAimTarget)
-- Keep the final target and charge timing unchanged; expand only the preview.
SHOT.previewCenter=goalFrame.Position
local oppositeX=finalLocal.X>=0 and -1 or 1
local oppositeY=finalLocal.Y>=0 and -1 or 1
SHOT.oppositeAimTarget=(goalFrame*CFrame.new(goalSize.X*0.42*oppositeX,goalSize.Y*0.38*oppositeY,0)).Position
env.FrostShotTarget=SHOT.shotAimTarget
env.FrostSweepAim=SHOT.previewCenter
SHOT.chargingShot=true SHOT.missedKeeperShot=plan.keeperMiss==true SHOT.shotFinalizing=false SHOT.shotIsLob=useLob SHOT.shotIsCurve=useCurve SHOT.outsideKeeperCurve=plan.outsideKeeperCurve==true if type(env.GoalSnipe)=="table"then env.GoalSnipe.chaos=false end SHOT.shotPhase="preaim" SHOT.shotStarted=os.clock()local cam=workspace.CurrentCamera if cam then SHOT.shotCameraFov=cam.FieldOfView end task.spawn(function()local function valid()return alive and playing and SHOT.chargingShot and token==SHOT.shotToken and player.Character==character end
-- Use a shorter setup when the goalkeeper is not pressing.
task.wait(plan.forcePressureShot and 0.10 or (plan.quickShot and 0.25 or 0.75))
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
 if type(keypress)=="function" and type(keyrelease)=="function" and pcall(keypress,0x51) then
  method="flick-q-executor"
 elseif keyDownViaVim(Enum.KeyCode.Q) then
  method="virtual"
 end
 local ref=Enum.KeyCode.Q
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
if directShot and KEY.keeperAggressive(root,buildSnapshot(character,root)) then
 local deadline=os.clock()+0.8
 while valid() and humanoid.FloorMaterial==Enum.Material.Air and os.clock()<deadline do task.wait() end
 if not valid() then return end
 local owner,_,known=ballInfo()
 if humanoid.FloorMaterial==Enum.Material.Air or (known and owner~=player.UserId) then
  finishShotVisual();SHOT.nextShot=os.clock()+0.15;return
 end
end
if not KEY.frontShotZone(character,root,plan.openTop) then finishShotVisual();SHOT.nextShot=os.clock()+0.15;return end
-- Recheck goal coverage for every shot, not just plans labeled open-goal.
do
 local liveGoal=opposingGoal(character)
 if not liveGoal then finishShotVisual();SHOT.nextShot=os.clock()+0.15;return end
 local covered=KEY.enemyGoalOccupied(character,liveGoal)
 local shotDistance=flat(liveGoal-root.Position).Magnitude
 if (plan.openTop and (covered or shotDistance>KEY.emptyGoalShotRange(character)))
  or (covered and shotDistance>KEY.coveredGoalShotRange(character)) then
  finishShotVisual();SHOT.nextShot=os.clock()+0.15;return
 end
end
if useLob and type(env.GoalSnipe)=="table"then KEY.lobPowerRestore={instance=env.GoalSnipe,value=env.GoalSnipe.powerOn}env.GoalSnipe.powerOn=false end if useCurve and not plan.outsideKeeperCurve then SHOT.curveSawL,SHOT.curveSawO,SHOT.curveMoves,SHOT.curveLogging=false,false,0,true if type(env.GoalSnipe)=="table"then KEY.curveSnapRestore={instance=env.GoalSnipe,value=env.GoalSnipe.snapOn}env.GoalSnipe.snapOn=false end local camera=workspace.CurrentCamera local goalCenter=character and opposingGoal(character)if camera and goalCenter and SHOT.shotAimTarget then local targetScreen=camera:WorldToViewportPoint(SHOT.shotAimTarget)local centerScreen=camera:WorldToViewportPoint(goalCenter)SHOT.curveDirection=targetScreen.X>=centerScreen.X and 1 or-1 end local cMethod,cRef if plan.outsideKeeperCurve then cMethod=keyDownRaw(Enum.KeyCode.L);cRef=Enum.KeyCode.L else cMethod,cRef=pressHold(INPUT_ACTIONS.curve,Enum.KeyCode.L,nil) end KEY.curveMethod,KEY.curveInputRef,KEY.curveKey=cMethod,cRef,cRef if not cMethod then finishShotVisual()UI.playButton.Text="Auto: curve key unavailable"SHOT.nextShot=os.clock()+1 return end KEY.curveHeld=true task.wait(0.05)if not valid()then return end end SHOT.shotIsLob=useLob SHOT.ignoreAutoOUntil=os.clock()+1 local shotActions=useLob and INPUT_ACTIONS.lob or INPUT_ACTIONS.shot
if plan.keeperMiss then
 local liveSnap=buildSnapshot(character,root)
 updateKeeperMemory(liveSnap,goalFrame)
 local stillDiving=false
 for _,enemy in ipairs(liveSnap.opponents) do
  if enemy.player==plan.keeperActor and enemy.keeper and (enemy.diving or (enemy.recentDive and enemy.diveAge<0.85)) then stillDiving=true;break end
 end
 if not stillDiving or not KEY.fakeTapLaneClear(character,root,plan.point,liveSnap,plan.keeperActor,true) then
  finishShotVisual();SHOT.nextShot=os.clock()+0.15;return
 end
end
local fallbackKey=useLob and Enum.KeyCode.F or Enum.KeyCode.O
local client=getShootClient()
local method,ref
if useLob then method,ref=pressHold(shotActions,fallbackKey,client)
else method,ref=pressShootHold(client) end
KEY.shotMethod,KEY.shotInputRef,KEY.shotKeyEnum=method,ref,ref
if not method then finishShotVisual();SHOT.nextShot=os.clock()+1;return end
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
 local method=keyDownRaw(Enum.KeyCode.L)
 if method then
  KEY.curveMethod=method;KEY.curveInputRef=Enum.KeyCode.L;KEY.curveKey=Enum.KeyCode.L;KEY.curveHeld=true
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
local holdTime=math.clamp(plan.hold or holdForDistance(flat(SHOT.shotAimTarget-root.Position).Magnitude,plan.mode),math.min(0.26,upper),upper)
-- Regular shots charge fully; the calibration routine still measures its requested sample holds.
if not calibration.active then holdTime=math.max(0.05,maxCharge) end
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
local confirmed=confirmCharge(0.10)
if not valid() then return end
if confirmed==false and method~="controls" and not useLob then
 -- If key injection did not begin a charge, try the game's own input once.
 env.FrostSweepAim=nil
 releaseMouse()
 local controlInput=tryControlsAction(client,INPUT_ACTIONS.shot,true)
 if controlInput then
  method,ref="controls",controlInput
  KEY.shotMethod,KEY.shotInputRef,KEY.shotKeyEnum=method,ref,Enum.KeyCode.O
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
 UI.playButton.Text="Auto: shot did not charge"
 warn("[Autoplay] Shoot input did not begin charging.")
 return
end
-- The preview moves center -> opposite side, then remains on the final side.
task.wait(math.max(0,SHOT.shotStarted+SHOT.shotSpinTime-os.clock()))
if not valid() then return end
-- If the net became covered while charging, cancel the open-goal attempt when
-- the game's charge-cancel method is available. Do not fire a stale open shot.
if plan.openTop and client and type(client.CancelCharge)=="function" then
 local liveGoal=opposingGoal(character)
 if not liveGoal or KEY.enemyGoalOccupied(character,liveGoal) then
  local canceled,result=pcall(client.CancelCharge)
  if canceled and result~=false then
   finishShotVisual();SHOT.nextShot=os.clock()+0.15;return
  end
 end
end
SHOT.shotFinalizing=true
SHOT.shotPhase="snap"
-- Re-evaluate the corner just before the final snap if the keeper moved.
if not plan.outsideKeeperCurve and not plan.keeperMiss then SHOT.shotAimTarget=KEY.aimAwayFromKeeper(character,SHOT.shotAimTarget,plan.openTop) or SHOT.shotAimTarget end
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
     KEY.fakeFollowUntil=fakeTime+3
     SHOT.nextShot=fakeTime+0.08
     finishShotVisual()
     UI.playButton.Text="Auto: SHOT FAKE"
     return
   end
  end
 end
end
local cMethod=keyDownRaw(Enum.KeyCode.C)
if cMethod then task.delay(cLead+0.05,function() keyUpMethod(cMethod,Enum.KeyCode.C) end) end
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
KEY.matchShots.count=(KEY.matchShots.count or 0)+1 KEY.fakeStreak=0 KEY.realShotStreak=(KEY.realShotStreak or 0)+1 KEY.fakeFollowUntil=nil KEY.fakeKeeper=nil KEY.fakeAimSide=nil KEY.fakeKeeperOrigin=nil SHOT.shotProtocolUntil=os.clock()+0.4 releaseMouse()local finishedTarget=SHOT.shotAimTarget lastShot={point=plan.point,time=os.clock(),mode=plan.mode,cornerIndex=plan.cornerIndex or 0}task.delay(0.6,function()if env.FrostShotTarget==finishedTarget then env.FrostShotTarget=nil end end)SHOT.nextShot=os.clock()+1.15 finishShotVisual() if not useLob and KEY.afterShotRetreat then KEY.afterShotRetreat(character,root) end end)return true end local cameraBindName="IllegalPanelShotCamera"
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
-- Outside the permanent keeper role, follow the ball only while currently GK.
KEY.fieldCameraBind="IllegalPanelFieldGoalCamera"
RunService:UnbindFromRenderStep(KEY.fieldCameraBind)
RunService:BindToRenderStep(KEY.fieldCameraBind,Enum.RenderPriority.Camera.Value+3,function()
 if KEY.externalGK and KEY.externalGK.setShotActive then KEY.externalGK.setShotActive(SHOT.chargingShot) end
 if not alive or not playing or SHOT.chargingShot or UIS:GetFocusedTextBox() then return end
 local character=player.Character
 local root=character and character:FindFirstChild("HumanoidRootPart")
 if not root or KEY.inKeeperMode() then return end
 local camera=workspace.CurrentCamera
 if not camera then return end
 local target=nil
 if IS_Slide.isKeeper and IS_Slide.isKeeper(player) then
  if moduleUsable(renderer,"GetPosition") then
   local ok,position=pcall(renderer.GetPosition)
   if ok and typeof(position)=="Vector3" then target=position end
  end

 end
 if target and (target-camera.CFrame.Position).Magnitude>0.5 then
  camera.CFrame=CFrame.lookAt(camera.CFrame.Position,target)
 end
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
local function keeperTarget(character,root,ball,owner,ballVel,ownPos,snap,goal)local ballPos=ball or root.Position local toBall=flat(ballPos-ownPos)local ballDist=toBall.Magnitude local axis=goal and flat(goal-ownPos)axis=axis and axis.Magnitude>1 and axis.Unit or Vector3.new(0,0,1)local lateral=Vector3.new(-axis.Z,0,axis.X)local myDist=flat(ballPos-root.Position).Magnitude local nearestOpponentToBall=math.huge for _,item in ipairs(snap.opponents)do nearestOpponentToBall=math.min(nearestOpponentToBall,flat(item.pos-ballPos).Magnitude)end local canRush=cfg.gkRush and ballDist<=TUNE.GK.rushRange and(owner==player.UserId or nearestOpponentToBall>=myDist-1.5)if canRush then return Vector3.new(ballPos.X,root.Position.Y,ballPos.Z),"KEEPER: RUSH"end local bv=ballVel and flat(ballVel)or Vector3.zero local approach=bv:Dot(axis)local goalWidth=18 if approach<-4 and owner==nil then local denom=bv:Dot(axis)if denom<-0.01 then local timeToLine=(ownPos-ballPos):Dot(axis)/denom if timeToLine>0 and timeToLine<1.8 then local crossing=ballPos+Vector3.new(bv.X*timeToLine,0,bv.Z*timeToLine)local lateralOffset=(crossing-ownPos):Dot(lateral)lateralOffset=math.clamp(lateralOffset,-goalWidth*0.85,goalWidth*0.85)local spot=ownPos+axis*TUNE.GK.lineOffset+lateral*lateralOffset return Vector3.new(spot.X,root.Position.Y,spot.Z),"KEEPER: TRACK"end end end local ballLateral=(ballPos-ownPos):Dot(lateral)if math.abs(ballLateral)>goalWidth*0.85 then local postOffset=math.clamp(ballLateral,-goalWidth,goalWidth)*TUNE.GK.nearPost local spot=ownPos+axis*TUNE.GK.lineOffset+lateral*postOffset return Vector3.new(spot.X,root.Position.Y,spot.Z),"KEEPER: NEAR POST"end if ballDist>0.5 then local guard=ownPos+toBall.Unit*math.clamp(ballDist*0.14,3,TUNE.GK.maxOffset)return Vector3.new(guard.X,root.Position.Y,guard.Z),"KEEPER"end return nil,"KEEPER"end local debugInfo={mode="",state="",clearance=nil,required=nil,heldFor=0,flickSafe=nil,ownKeeperSafe=nil,plan=nil,note=""}local function updateDebugOverlay()if not cfg.debug then if UI.debugLabel.Text~=""then UI.debugLabel.Text=""end return end local lines={}table.insert(lines,"state: "..tostring(currentState).."  reason: "..tostring(stateReason))table.insert(lines,"mode: "..tostring(debugInfo.mode))table.insert(lines,"clearance: "..(debugInfo.clearance and string.format("%.2f",debugInfo.clearance)or"-").." / req "..(debugInfo.required and string.format("%.2f",debugInfo.required)or"-"))table.insert(lines,"heldFor: "..string.format("%.2f",debugInfo.heldFor or 0).."s  flickSafe: "..tostring(debugInfo.flickSafe))table.insert(lines,"ownKeeperSafe: "..tostring(debugInfo.ownKeeperSafe))if debugInfo.plan then table.insert(lines,"plan: "..debugInfo.plan.mode.." p="..string.format("%.2f",debugInfo.plan.probability).." flight="..string.format("%.2f",debugInfo.plan.flight))end table.insert(lines,"power: "..string.format("%.0f+%.0f*h",powerModel.s0,powerModel.s1)..(powerModel.calibrated and" (cal)"or" (def)"))if debugInfo.note and debugInfo.note~=""then table.insert(lines,debugInfo.note)end UI.debugLabel.Text=table.concat(lines,"\n")end local teamNextPass,teamNextCall,teamNextSave,teamPassUntil,teamDiveUntil=0,0,0,0,0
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
 if teamHeld[name] then return false end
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
-- Slide toward the ball late, then steer toward a hittable opponent or into space.
KEY.cancelBallSlide=function()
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
 for _,other in ipairs(Players:GetPlayers()) do
  if other~=player and sameTeam(other) and other.Character and not isGoalkeeper(other) then
   local r=other.Character:FindFirstChild("HumanoidRootPart")
   local h=other.Character:FindFirstChildOfClass("Humanoid")
   if r and h and h.Health>0 then
    local offset=flat(ball-r.Position)
    local distance=offset.Magnitude
    local approach=distance>0.1 and flat(r.AssemblyLinearVelocity):Dot(offset.Unit) or 0
    if distance+4<mine and nearestEnemy>distance+3 and (distance<4 or approach>1.5) then return true end
   end
  end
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
 if not teamTap("looseContest",0x45,Enum.KeyCode.E,0.12) then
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
  if teamTap("shotRetreat",0x45,Enum.KeyCode.E,0.12) then SHOT.lastTackle=os.clock() end
 end)
end
-- Pass into an open goal only from a reasonable range with a clear lane.
KEY.cancelGoalPass=function()
 KEY.goalPassToken=(KEY.goalPassToken or 0)+1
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
  if not teamTap("goalPass",0x58,Enum.KeyCode.X,0.20) then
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
-- For a committed dive, test actual lanes instead of treating the whole
-- penalty area as blocked. All other opponents remain obstacles.
KEY.fakeTapLaneClear=function(character,root,aim,snap,keeper,keeperMiss)
 local lane=flat(aim-root.Position)
 local distance=lane.Magnitude
 if distance<(keeperMiss and 0.5 or 3) or distance>45 then return false end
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
  local projected=flat(pos+v*math.min(flight,diving and 0.10 or 0.20))
  local t=math.clamp((projected-flat(root.Position)):Dot(lane)/len2,0,1)
  local closest=flat(root.Position)+lane*t
  local reach=diving and 4.5 or 4.5+math.min(6,14*flight)
  return (projected-closest).Magnitude<=reach
 end
 for _,item in ipairs(snap.players) do
  if not item.teammate and item.root and item.character then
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
   and (not mine or not team or team~=mine)
   and blocks(npcRoot.Position,npcRoot.AssemblyLinearVelocity,model==keeper) then return false end
 end
 return true
end
KEY.fakeTapTarget=function(character,root,goal,frame,size,snap,keeper)
 if not KEY.fakeKeeperDiving(keeper) or not KEY.frontShotZone(character,root,true) then return nil end
 local keeperCharacter=KEY.actorCharacter(keeper)
 local keeperRoot=keeperCharacter and keeperCharacter:FindFirstChild("HumanoidRootPart")
 if not keeperRoot then return nil end
 -- Use observed keeper position and actual lateral dive motion, not the fake aim.
 local current=frame:PointToObjectSpace(keeperRoot.Position).X
 local right=flat(frame.RightVector)
 local speed=right.Magnitude>0.1 and flat(keeperRoot.AssemblyLinearVelocity):Dot(right.Unit) or 0
 local side=nil
 -- Prefer the keeper's observed position. If still centered, require actual
 -- displacement or measured lateral motion; do not infer from the fake aim.
 if math.abs(current)>=2 then side=current>0 and 1 or -1
 elseif KEY.fakeKeeperOrigin then
  local movement=current-frame:PointToObjectSpace(KEY.fakeKeeperOrigin).X
  if math.abs(movement)>=1.5 then side=movement>0 and 1 or -1 end
 end
 if not side and math.abs(speed)>=3 then side=speed>0 and 1 or -1 end
 if not side then return nil end
 local opposite=-side
 -- Pass only toward the opposite side, and only if the lane is clear.
 for _,offset in ipairs({opposite*0.32,opposite*0.40,opposite*0.22}) do
  local aim=(frame*CFrame.new(size.X*offset,-size.Y*0.35,0)).Position
  if KEY.fakeTapLaneClear(character,root,aim,snap,keeper) then return aim end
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
 if teamTap("goalPass",0x58,Enum.KeyCode.X,0.10) then return true end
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
  or now<(KEY.fakeStarted or 0)+0.08 or not KEY.fakeShotSettled()
  or not goal or not frame or not size or not workspace.CurrentCamera then return false end
 local aim=KEY.fakeTapTarget(character,root,goal,frame,size,snap,keeper)
 if not aim then return false end
 KEY.cancelGoalPass()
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
KEY.safeTeamPassLane=function(root,target,receiver,snap)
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
  if u>0.04 and u<0.98 and math.min(currentGap,futureGap)<8 then return true end
  if u>=0.80 and math.min(flat(r.Position-target).Magnitude,flat(r.Position+velocity*flight-target).Magnitude)<10 then return true end
  return false
 end
 for _,item in ipairs(snap.players) do if item.player~=receiver and blocked(item.root) then return false end end
 for _,model in ipairs(KEY.matchNPCs()) do
  local hum=model:FindFirstChildOfClass("Humanoid")
  if model~=receiver and hum and hum.Health>0 and blocked(model:FindFirstChild("HumanoidRootPart")) then return false end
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
local function teamPassTarget(root,goal,snap)
 local toGoal=flat(goal-root.Position)
 if toGoal.Magnitude<0.1 then return nil end
 local nearest=math.huge
 for _,enemy in ipairs(snap.opponents) do nearest=math.min(nearest,enemy.dist) end
 local best,bestPlayer,bestScore
 local candidates={}
 for _,mate in ipairs(snap.teammates) do table.insert(candidates,mate) end
 for _,model in ipairs(KEY.matchNPCs()) do
  if KEY.friendlyPassReceiver(model) and not snap.byPlayer[model] then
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
  local predicted=mate.pos+mate.flatVel*0.25
  local lane=flat(predicted-root.Position)
  local distance=lane.Magnitude
  if distance>=10 and distance<=65 then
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
   if clearance>=7 and receiverGap>=10 and progress>0 and KEY.safeTeamPassLane(root,predicted,mate.player,snap)
      and (nearest<20 or progress>=18) and not mate.keeper and not (mate.player:IsA("Player") and IS_Slide.isKeeper and IS_Slide.isKeeper(mate.player)) then
    local score=progress+math.min(clearance,25)*0.4+math.min(receiverGap,25)*0.5-distance*0.08
    if not bestScore or score>bestScore then best,bestPlayer,bestScore=predicted,mate.player,score end
   end
  end
 end
 return best,bestPlayer
end
-- Aim at a safe receiver briefly and re-check the lane before sending the pass.
KEY.cancelTeamPass=function()
 KEY.teamPassToken=(KEY.teamPassToken or 0)+1
 RunService:UnbindFromRenderStep("IllegalTeamPassCamera")
 teamRelease("pass")
 KEY.teamPassPending=false
 teamPassUntil=0
end
local function teamTryPass(root,goal,snap,force)
 if UI.ego or KEY.teamPassPending or os.clock()<teamNextPass or os.clock()<teamPassUntil
  or os.clock()-lastShot.time<0.75
  or SHOT.chargingShot or KEY.shotHeld or os.clock()-lastDodge<0.6 then return false end
 local target,receiver=teamPassTarget(root,goal,snap)
 local character=player.Character
 if not target or not receiver or not character or not workspace.CurrentCamera then return false end
 KEY.cancelTeamPass()
 local token=KEY.teamPassToken
 KEY.teamPassPending=true
 teamPassUntil=os.clock()+0.75
 teamNextPass=os.clock()+0.5
 task.delay(1.2,function()
  if token==KEY.teamPassToken and KEY.teamPassPending then KEY.cancelTeamPass() end
 end)
 RunService:BindToRenderStep("IllegalTeamPassCamera",Enum.RenderPriority.Camera.Value+10,function()
  if not alive or not playing or token~=KEY.teamPassToken or player.Character~=character then return end
  local camera=workspace.CurrentCamera
  if camera and (target-camera.CFrame.Position).Magnitude>0.1 then
   camera.CFrame=CFrame.lookAt(camera.CFrame.Position,target)
  end
 end)
 task.spawn(function()
  local ok,err=pcall(function()
  RunService.RenderStepped:Wait()
  if not alive or not playing or UI.ego or token~=KEY.teamPassToken or player.Character~=character
   or UIS:GetFocusedTextBox() then
   if token==KEY.teamPassToken then KEY.cancelTeamPass() end
   return
  end
  local owner,_,known=ballInfo()
  local liveTarget,liveReceiver=teamPassTarget(root,goal,buildSnapshot(character,root))
  if not known or owner~=player.UserId or liveReceiver~=receiver or not liveTarget or not KEY.friendlyPassReceiver(receiver) then
   KEY.cancelTeamPass();return
  end
  target=liveTarget
  local camera=workspace.CurrentCamera
  if not camera or (target-camera.CFrame.Position).Magnitude<=0.1 then KEY.cancelTeamPass();return end
  camera.CFrame=CFrame.lookAt(camera.CFrame.Position,target)
  RunService.RenderStepped:Wait()
  if not alive or not playing or UI.ego or token~=KEY.teamPassToken or player.Character~=character then
   if token==KEY.teamPassToken then KEY.cancelTeamPass() end
   return
  end
  owner,_,known=ballInfo()
  if not known or owner~=player.UserId or not KEY.friendlyPassReceiver(receiver) then KEY.cancelTeamPass();return end
  local finalSnap=buildSnapshot(character,root)
  local finalTarget,finalReceiver=teamPassTarget(root,goal,finalSnap)
  if not finalTarget or finalReceiver~=receiver or not KEY.safeTeamPassLane(root,finalTarget,receiver,finalSnap) then KEY.cancelTeamPass();return end
  target=finalTarget
  camera.CFrame=CFrame.lookAt(camera.CFrame.Position,target)
  if not teamTap("pass",0x4E,Enum.KeyCode.N,0.18) then KEY.cancelTeamPass();return end
  teamNextPass=os.clock()+3
  task.wait(0.20)
  if token==KEY.teamPassToken then KEY.cancelTeamPass() end
  end)
  if not ok then
   if token==KEY.teamPassToken then KEY.cancelTeamPass() end
   warn("[Autoplay] Team pass failed: "..tostring(err))
  end
 end)
 return true
end
local function teamRequest(root,holder,snap)
 if os.clock()<teamNextCall or not holder then return end
 local carrierCharacter=KEY.actorCharacter(holder)
 local carrier=carrierCharacter and carrierCharacter:FindFirstChild("HumanoidRootPart")
 if not carrier then return end
 local lane=flat(root.Position-carrier.Position)
 local range=lane.Magnitude
 if range<12 or range>55 then return end
 local carrierDanger=math.huge
 local laneSquared=lane:Dot(lane)
 for _,enemy in ipairs(snap.opponents) do
  local velocity=enemy.flatVel or Vector3.zero
  local current=flat(enemy.pos-root.Position).Magnitude
  local predicted=flat(enemy.pos+velocity*0.4-root.Position).Magnitude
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
 if teamTap("request",0x52,Enum.KeyCode.R,0.08) then teamNextCall=os.clock()+6 end
end
local function teamKeeperSave(character,root,goal,ball,owner,ballVel)
 if owner or not ball or not ballVel or not KEY.inKeeperMode() or os.clock()<teamNextSave then return end
 local own=ownGoalPoint(character)
 if not own then return end
 local axis=flat(goal-own)
 local velocity=flat(ballVel)
 if axis.Magnitude<1 or velocity.Magnitude<8 then return end
 axis=axis.Unit
 local approach=velocity:Dot(axis)
 if approach>=-4 then return end
 local eta=flat(own-ball):Dot(axis)/approach
 local gap=flat(ball-root.Position).Magnitude
 if eta>0 and eta<0.55 and gap<24 then
  local crossing=ball+velocity*eta
  local lateral=Vector3.new(-axis.Z,0,axis.X)
  if math.abs(flat(crossing-own):Dot(lateral))<=20 then
   local side=flat(crossing-root.Position)
   if side.Magnitude>0.5 then setMove(character,side.Unit) end
   if KEY.tackleHeld then releaseTackle() end
   if teamTap("dive",0x45,Enum.KeyCode.E,0.08) then
    teamNextSave=os.clock()+1.5
    teamDiveUntil=os.clock()+0.3
    return true
   end
  end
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
 if not threat or SHOT.chargingShot or KEY.shotHeld or humanoid.FloorMaterial==Enum.Material.Air then return false end
 local remaining=threat.score-threat.age
 local now=os.clock()
 if IS_Slide.evadeAttack==attack and now<(IS_Slide.evadeUntil or 0) then
  if remaining<=0.14 then return false end
  if now>=(IS_Slide.verifyAt or 0) then
   local moved=flat(root.Position-IS_Slide.evadeStart):Dot(IS_Slide.evadeDirection)
   if moved<0.5 then return false end
  end
  return true
 end
 if attack.moveTried or remaining<0.40 then return false end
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
-- Predict a loose ball's short path, reflecting off collidable walls.
-- Cache briefly to limit raycasts and abandon the estimate on a sharp trajectory change.
KEY.predictLooseBall=function(character,root,humanoid,ball,ballVelocity,snap,now)
 if typeof(ball)~="Vector3" or typeof(ballVelocity)~="Vector3" then return ball end
 local rawHorizontal=flat(ballVelocity)
 local distance=flat(ball-root.Position).Magnitude
 if ballVelocity.Magnitude<3 or distance<5 then return ball end
 local cached=KEY.looseBallPrediction
 if cached and cached.character==character and now<cached.untilTime and flat(ball-cached.ball).Magnitude<8 then
  local old=cached.horizontal
  local aligned=(rawHorizontal.Magnitude<0.1 and old.Magnitude<0.1)
   or (rawHorizontal.Magnitude>=0.1 and old.Magnitude>=0.1 and rawHorizontal.Unit:Dot(old.Unit)>0.90)
  if aligned and (ballVelocity-cached.velocity).Magnitude<12 then return cached.target end
 end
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
 KEY.looseBallPrediction={character=character,untilTime=now+0.16,ball=ball,velocity=ballVelocity,horizontal=rawHorizontal,target=best}
 return best
end
-- Only ground-level loose balls trigger a slide; airborne passes use interception logic.
KEY.isGroundBall=function(root,ball,velocity,alreadyJumped)
 if not root or typeof(ball)~="Vector3" then return false end
 local height=ball.Y-root.Position.Y
 if height>3 or (not alreadyJumped and height< -7) then return false end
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
 for _,item in ipairs(snap.opponents) do
  if item.root then
   local offset=flat(item.pos-root.Position)
   local distance=offset.Magnitude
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
   if (not behind and distance<(dodgeUnavailable and 21 or 12))
    or (sliding and distance<23 and closest<14)
    or (recentKick and distance<18) then urgent=true end
   if (sliding and distance<16 and closest<10) or (not behind and distance<7)
    or (recentKick and distance<10) then immediate=true end
   table.insert(enemies,{item=item,velocity=velocity,distance=distance,behind=behind,sliding=sliding,attack=attack})
  end
 end
 if not urgent and not reposition then return nil end
 if now>=(state.nextBias or 0) then
  state.bias=math.random(0,1)==0 and -1 or 1
  state.nextBias=now+0.45
 end
 if now<(state.nextChoice or 0) and state.direction and not immediate then return state.direction end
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
  local score=direction:Dot(forward)*(dodgeUnavailable and 2.5 or 4)
  score+=direction:Dot(side)*state.bias*0.25
  if reposition then score+=math.abs(direction:Dot(side))*2 end
  -- Reward a decisive cut only under immediate pressure; do not zigzag
  -- down an empty field. Retain direction briefly when danger is lower.
  if immediate then score+=math.abs(direction:Dot(side))*2.5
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
   if typeof(slideDirection)=="Vector3" and flat(slideDirection).Magnitude>0.1 then slideDirection=flat(slideDirection).Unit else slideDirection=nil end
   for _,t in ipairs({0.20,0.40,0.65}) do
    local predicted=item.pos+enemy.velocity*t
    if slideAge and slideDirection then
     local advance=math.max(0,IS_TravelAt(slideAge+t)-IS_TravelAt(slideAge))
     predicted=item.pos+slideDirection*advance
    end
    local gap=flat(root.Position+direction*speed*t-predicted).Magnitude
    closest=math.min(closest,gap)
    lastGap=gap
   end
   local movingPast=enemy.behind and lastGap>enemy.distance
   if not movingPast then
    local safe=dodgeUnavailable and 16 or 11
    if item.keeper then safe=math.max(safe,KEY.keeperSafetyRange(root,item.root,goal,TUNE.KeeperCloseRange)) end
    if closest<safe then score-=(safe-closest)*(dodgeUnavailable and 3.6 or 2.2) end
    if enemy.sliding and closest<10 then score-=(10-closest)*5 end
   end
  end
  for _,mate in ipairs(snap.teammates) do
   local gap=flat(root.Position+direction*8-(mate.pos+(mate.flatVel or Vector3.zero)*0.4)).Magnitude
   if gap<5 then score-=(5-gap)*0.4 end
  end
  if score>bestScore then best,bestScore=direction,score end
 end
 state.direction=best
 state.nextChoice=now+(immediate and 0.04 or 0.12)
 return best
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
  if distance<=0.1 or distance>=22 then return end
  local ok,untilTime=pcall(slide.GetSlidingUntil,character)
  local enemyVel=flat(enemy.AssemblyLinearVelocity)
  local relative=enemyVel-flat(root.AssemblyLinearVelocity)
  local speed2=relative:Dot(relative)
  if ok and type(untilTime)=="number" and untilTime>serverNow
   and enemyVel:Dot(-offset.Unit)>1 and speed2>1 then
   local contact=math.clamp(-offset:Dot(relative)/speed2,0,0.8)
   local nearest=(offset+relative*contact).Magnitude
   if nearest<=8 and (best==nil or contact<best) then best=contact end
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
-- A recently released ball heading into the player's path is treated as a pass.
KEY.pickupJumpReason=function(root,ball,velocity)
 if not root or not ball then return nil end
 local slideTime=KEY.incomingSlideTime(root)
 if slideTime then return "slide" end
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
 return reason=="pass" and math.abs(ball.Y-root.Position.Y)<=7
end
-- Keep an adaptive run direction during pickup jumps; consider only opposing slides and the keeper.
KEY.pickupAirSteer=function(character,root,owner,ball,goal)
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
  local toBall=flat(ball-root.Position)
  if toBall.Magnitude>2 then base=toBall.Unit end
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
    local me=root.Position+candidate*18*t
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
   if KEY.findRaceOpponent(root,ball) and not KEY.incomingSlideTime(root) then break end
   local offset=flat(ball-root.Position)
   local distance=offset.Magnitude
   if distance>28 then break end
   local relative=flat((typeof(velocity)=="Vector3" and velocity or Vector3.zero)-root.AssemblyLinearVelocity)
   local closing=distance>0.01 and -relative:Dot(offset.Unit) or 0
   local frame=math.clamp(dt,1/240,1/30)
   -- Keep moving-ball timing unchanged; stationary ground pickups get a small lead.
   local speed=typeof(velocity)=="Vector3" and flat(velocity).Magnitude or 0
   local groundPickupLead=speed<3 and 0.075 or 0
   if distance>3.5 and closing>1 and distance-3.5<=closing*(frame*0.8+groundPickupLead)+0.10
    and humanoid.FloorMaterial~=Enum.Material.Air and not KEY.jumpHeld then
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
  if other~=player and other.Character and isOpponent(other) and isGoalkeeper(other) then
   local r=other.Character:FindFirstChild("HumanoidRootPart")
   local h=other.Character:FindFirstChildOfClass("Humanoid")
   if r and h and h.Health>0 then
    local d=flat(r.Position-goal).Magnitude
    if d<chosenDistance then chosen={character=other.Character,player=other,team=myTeam,seen=now};chosenDistance=d end
   end
  end
 end
 if moduleUsable(matchSettings,"IsGoalkeeperCharacter") then
  for _,model in ipairs(KEY.matchNPCs()) do
   local r=model:FindFirstChild("HumanoidRootPart")
   local h=model:FindFirstChildOfClass("Humanoid")
   local otherTeam=KEY.npcTeam(model)
   if r and h and h.Health>0 and otherTeam and otherTeam~=myTeam then
    local ok,keeper=pcall(matchSettings.IsGoalkeeperCharacter,model)
    local d=flat(r.Position-goal).Magnitude
    if ok and keeper and d<chosenDistance then chosen={character=model,team=myTeam,seen=now};chosenDistance=d end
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
    if (marked or (owner~=nil and owner~=0) or movingTogether) and gap<bestGap then best,bestGap=r,gap end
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
 if snap then for _,item in ipairs(snap.opponents) do table.insert(threats,item.root) end end
 local mine=teamName(character)
 for _,model in ipairs(KEY.matchNPCs()) do
  local r=model:FindFirstChild("HumanoidRootPart")
  local hum=model:FindFirstChildOfClass("Humanoid")
  local otherTeam=KEY.npcTeam(model)
  if r and hum and hum.Health>0 and (not snap or not snap.byPlayer[model]) and (not mine or not otherTeam or mine~=otherTeam) then table.insert(threats,r) end
 end
 for _,advance in ipairs({15,25,35}) do
  for _,width in ipairs({-25,-15,15,25}) do
   local candidate=anchor+axis*advance+side*width
   local distanceFromGoal=flat(candidate-goal).Magnitude
   local score=math.min(flat(candidate-anchor).Magnitude,35)*0.25-flat(candidate-root.Position).Magnitude*0.06
   if distanceFromGoal<28 then score-=(28-distanceFromGoal)*3 end
   for _,enemy in ipairs(threats) do
    if enemy and enemy.Parent then
     local predicted=enemy.Position+flat(enemy.AssemblyLinearVelocity)*0.3
     local gap=flat(candidate-predicted).Magnitude
     if gap<20 then score-=(20-gap)*2.5 end
    end
   end
   if score>bestScore then best,bestScore=candidate,score end
  end
 end
 return best and Vector3.new(best.X,root.Position.Y,best.Z) or nil
end
-- Check each physics frame so normal movement states cannot hide a ground-ball opportunity.
KEY.groundBallSlideWatch=function()
 if not alive or not playing or cfg.dryRun or KEY.spawnPending or os.clock()<(KEY.keeperResetHoldUntil or 0) or SHOT.chargingShot or KEY.shotHeld
  or KEY.inKeeperMode() or KEY.jumpHeld or os.clock()<(KEY.nextLooseContest or 0)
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
    or (insideBox and separating and speed2>=1 and item.diveAge>=0.18 and distance>=3 and nearest>=3)) then return item,distance end
  end
 end
 return nil,nil
end
-- After a genuinely missed keeper dive, take one short step and shoot directly.
KEY.tryKeeperMissShot=function(character,root,goal,goalFrame,goalSize,snap,now)
 if not goal or not goalFrame or not goalSize or not root or not snap or SHOT.chargingShot
  or KEY.shotHeld or KEY.inKeeperMode() or KEY.teamPassPending or now<teamPassUntil
  or not KEY.frontShotZone(character,root,false) or flat(goal-root.Position).Magnitude>45 then
  KEY.missedKeeperState=nil
  return false
 end
 local insideBox=KEY.inNoFlickBox(character,root)
 local chosen,chosenDistance=KEY.findMissedKeeper(root,snap,insideBox)
 if not chosen then KEY.missedKeeperState=nil;return false end
 local state=KEY.missedKeeperState
 if not state or state.character~=character or state.keeper~=chosen.player then
  local toward=flat(goal-root.Position)
  if toward.Magnitude<1 then return false end
  local side=Vector3.new(-toward.Unit.Z,0,toward.Unit.X)
  local keeperSide=flat(chosen.pos+flat(chosen.flatVel or Vector3.zero)*0.22-root.Position):Dot(side)
  if math.abs(keeperSide)<0.5 then keeperSide=flat(chosen.flatVel or Vector3.zero):Dot(side) end
  local preferred=keeperSide>=0 and -side or side
  local params=RaycastParams.new()
  params.FilterType=Enum.RaycastFilterType.Exclude
  local ignored={character}
  for _,item in ipairs(snap.players) do if item.character then table.insert(ignored,item.character) end end
  params.FilterDescendantsInstances=ignored
  local direction=nil
  for _,candidate in ipairs({preferred,-preferred}) do
   local hit=workspace:Raycast(root.Position,candidate*4,params)
   local landing=root.Position+candidate*2.5
   local clear=not hit or not hit.Instance or not hit.Instance:IsA("BasePart") or not hit.Instance.CanCollide
   if clear and flat(landing-chosen.pos).Magnitude>=chosenDistance-0.25 then
    for _,other in ipairs(snap.opponents) do
     if other~=chosen and flat(landing-other.pos).Magnitude<6 then clear=false;break end
    end
    if clear then direction=candidate;break end
   end
  end
  if not direction then return false end
  state={character=character,keeper=chosen.player,since=now,start=root.Position,direction=direction}
  KEY.missedKeeperState=state
 end
 if now<state.since+0.15 and flat(root.Position-state.start).Magnitude<2.5 then
  setMove(character,state.direction)
  UI.playButton.Text="Auto: STEP AROUND GK"
  return true
 end
 if now<(state.retryAt or 0) then return false end
 -- Aim at the less occupied half, keeping clear of the frame and opponents.
 local keeperX=goalFrame:PointToObjectSpace(chosen.pos).X
 local farSide=keeperX>=0 and -1 or 1
 local aim=nil
 for _,side in ipairs({farSide,-farSide}) do
  local candidate=(goalFrame*CFrame.new(goalSize.X*0.32*side,-goalSize.Y*0.30,0)).Position
  if KEY.fakeTapLaneClear(character,root,candidate,snap,chosen.player,true) then aim=candidate;break end
 end
 if not aim then
  -- In the box, allow one short extra step to open the shooting lane.
  if insideBox and now-state.since<0.38 and flat(root.Position-state.start).Magnitude<3.8 then
   setMove(character,state.direction)
   UI.playButton.Text="Auto: STEP AROUND GK"
   return true
  end
  state.retryAt=now+0.25
  return false
 end
 local plan={point=aim,mode="straight",hold=holdForDistance(flat(goal-root.Position).Magnitude,"straight"),
  clearance=0,probability=0.5,noFake=true,keeperMiss=true,keeperActor=chosen.player,quickShot=true,forcePressureShot=true}
 SHOT.flickBackDirection=nil
 if tryShot(plan,true) then
  KEY.fakeFollowUntil=0
  stopMoving()
  UI.playButton.Text="Auto: SHOOT AFTER DIVE"
  enterState("SHOOT","KEEPER MISSED")
  return true
 end
 state.retryAt=now+0.05
 -- Do not fall into another shot/pass while waiting briefly for a recent
 -- defensive dribble or the shot cooldown to finish.
 if now-state.since<0.85 and (now-lastDodge<0.6 or now<SHOT.nextShot) then
  stopMoving()
  UI.playButton.Text="Auto: READY AFTER DIVE"
  return true
 end
 return false
end
local function playTick()if not playing then return end local now=os.clock()local fastState=currentState=="CARRY"or currentState=="DEFEND"or currentState=="SHOOT"or currentState=="KEEPER"if now-lastMove<1/(fastState and TUNE.FastTickRate or TUNE.TickRate)then return end lastMove=now local character=player.Character local root=character and character:FindFirstChild("HumanoidRootPart")local humanoid=character and character:FindFirstChildOfClass("Humanoid")if not root or not humanoid or humanoid.Health<=0 then stopMoving();return end if KEY.spawnPending and UI.roleOverride~="GK" then stopMoving();UI.playButton.Text="Auto: checking spawn";return end if KEY.defensiveSlideQueued then UI.playButton.Text="Auto: DEFEND: ALIGN";return end KEY.inKeeperMode() if UI.roleOverride~="GK" and KEY.spawnGoalkeeper~=true and now<(KEY.keeperResetHoldUntil or 0) then stopMoving();UI.playButton.Text="Auto: checking goalkeeper";return end if UIS:GetFocusedTextBox()or UIS:IsKeyDown(Enum.KeyCode.W)or UIS:IsKeyDown(Enum.KeyCode.A)or UIS:IsKeyDown(Enum.KeyCode.S)or UIS:IsKeyDown(Enum.KeyCode.D)then stopMoving()return end if IS_Slide.evadeDirection and now<(IS_Slide.evadeUntil or 0) and not SHOT.chargingShot and not KEY.shotHeld and not KEY.inKeeperMode() then setMove(character,IS_Slide.evadeDirection);UI.playButton.Text="Auto: EVADE SLIDE";return end
local goal,goalFrame,goalSize=opposingGoal(character)if not goal then stopMoving();UI.playButton.Text="Auto: waiting for team";return end
if KEY.inKeeperMode() then
 if KEY.ownedMove then stopMoving() end
 if not UI.autoGK then UI.playButton.Text="Auto: GK MANUAL";return end
 if KEY.externalGK and KEY.externalGK.isEnabled() then
  local activeKeeper=isGoalkeeper(player)
  local role=getModule("Client.Gameplay.Player.GoalkeeperRole","IsGoalkeeper")
  if not activeKeeper and role then
   local ok,value=pcall(role.IsGoalkeeper)
   activeKeeper=ok and value==true
  end
  if not activeKeeper and type(KEY.externalGK.recover)=="function" then
   local moving=KEY.externalGK.recover()
   UI.playButton.Text=moving and "Auto: GK RETURN TO BOX" or "Auto: GK WAITING FOR MOVEMENT"
   return
  end
  local keeperOwner,_,keeperKnown=ballInfo()
  if keeperKnown and keeperOwner==player.UserId then
   local keeperSnap=buildSnapshot(character,root)
   if teamTryPass(root,goal,keeperSnap,true) then UI.playButton.Text="Auto: GK PASS";return end
  end
  UI.playButton.Text=(KEY.externalGK.saveStatus=="failed" and "Auto: GK SAVE LOAD FAILED" or KEY.externalGK.saveStatus=="loading" and "Auto: SMART GK LOADING" or "Auto: SMART GK")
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
  UI.playButton.Text="Auto: GK LOADING"
 end
 return
end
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
-- Reapply and steer movement until landing, without interrupting manual controls or goalkeeper mode.
if KEY.pickupAirCharacter==character and now<(KEY.pickupAirUntil or 0)
 and not SHOT.chargingShot and not KEY.shotHeld and not KEY.inKeeperMode() then
 local airOwner,airBall,airKnown=ballInfo()
 if airKnown and (KEY.pickupAirDefensive or airOwner==nil or airOwner==0 or airOwner==player.UserId)
  and airBall and not detectDeadBall(airBall,airOwner) then
  if humanoid.FloorMaterial==Enum.Material.Air then KEY.pickupAirSawAir=true end
  if not KEY.pickupAirSawAir or humanoid.FloorMaterial==Enum.Material.Air
   or now-(KEY.pickupAirStarted or now)<0.10 then
   local direction=KEY.pickupAirSteer(character,root,airOwner,airBall,goal)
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
if KEY.looseMoveDirection and now<(KEY.looseMoveUntil or 0) and not KEY.inKeeperMode() then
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
if SHOT.chargingShot then local snapCharge=buildSnapshot(character,root)local direction=nil if not SHOT.missedKeeperShot then direction=saferShotRun(character,root,goal,snapCharge) end local flickCommit=SHOT.flickBackDirection and (SHOT.shotPhase=="flick" or SHOT.shotPhase=="jump") if flickCommit then direction=SHOT.flickBackDirection end local owner,ball,known=ballInfo()if not flickCommit and known and not owner and ball then local towardBall=flat(ball-root.Position)if towardBall.Magnitude>1.5 and towardBall.Magnitude<24 then local blended=towardBall.Unit*0.8+(direction or towardBall.Unit)*0.2 if blended.Magnitude>0.01 then direction=blended.Unit end end end if direction then if SHOT.shotRunDirection and not flickCommit then local smooth=SHOT.shotRunDirection:Lerp(direction,0.15)if smooth.Magnitude>0.01 then direction=smooth.Unit end end if not flickCommit then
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
   local extra=KEY.keeperIsPressuring(root,opponent.root) and 4 or 2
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
-- Track the game's kickoff countdown when its client module is available.
local kickoff=getModule("Client.Gameplay.KickoffFreeze")
local frozen=nil
if kickoff and type(kickoff.IsFrozen)=="function" then
 local ok,value=pcall(kickoff.IsFrozen)
 if ok and type(value)=="boolean" then frozen=value end
end
if frozen==true then
 KEY.wingFaceoff=nil
 KEY.faceoffTrial=nil
 KEY.faceoffSawFreeze=true
elseif KEY.faceoffSawFreeze then
 KEY.faceoffSawFreeze=false
 KEY.nextFaceoff=0
 KEY.faceoffReleaseAt=now
 KEY.faceoffActiveUntil=now+7
end
local noOwner=owner==nil or owner==0
local restartSpot=noBallSpawn(character,goal)
local centralBall=known and noOwner and ball and restartSpot
 and flat(ball-restartSpot).Magnitude<=14 and (not ballVel or flat(ballVel).Magnitude<7)
if frozen~=true and now>=(KEY.nextFaceoff or 0) and centralBall and not KEY.faceoffActiveUntil then
 KEY.faceoffActiveUntil=now+4
end
if KEY.faceoffActiveUntil and now>KEY.faceoffActiveUntil then KEY.faceoffActiveUntil=nil;KEY.wingFaceoff=nil end
if not noOwner then KEY.wingFaceoff=nil end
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
   task.spawn(function()
    local deadline=os.clock()+0.30
    repeat
     RunService.Heartbeat:Wait()
     if not alive or not playing or player.Character~=character or KEY.inKeeperMode() then return end
     local state=humanoid:GetState()
     if humanoid.FloorMaterial==Enum.Material.Air or state==Enum.HumanoidStateType.Freefall
      or root.AssemblyLinearVelocity.Y>1 then break end
     if not KEY.jumpHeld then KEY.contestJump(humanoid,true,0.10) end
     humanoid.Jump=true
    until os.clock()>=deadline
    if teamTap("faceoff",0x45,Enum.KeyCode.E,0.12) then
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
if jumpPickup and (jumpReason=="pass" or not groundPickup or jumpReason=="slide")
 and (jumpReason=="pass" or not contestedRace) and flat(ball-root.Position).Magnitude<24 then KEY.watchPickupJump(character,root,humanoid) end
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
local snap=buildSnapshot(character,root)updateKeeperMemory(snap,goalFrame)local holderItem=holder and snap.byPlayer[holder]or nil local enemyHas=holderItem and holderItem.opponent or false local teammateHas=holderItem and holderItem.teammate or false if holder and holder~=player and not enemyHas and not teammateHas then local maybeOpponent=isOpponent(holder)if maybeOpponent then enemyHas=true elseif sameTeam(holder)then teammateHas=true else stopMoving();UI.playButton.Text="Auto: unknown ball owner";return end end if KEY.shotHeld and not SHOT.chargingShot and(not enemyHas or opponentDodging(holder))then releaseMouse()end local goalVector=flat(goal-root.Position)local forward=goalVector.Magnitude>0.01 and goalVector.Unit or Vector3.new(0,0,-1)local dead,deadReason=detectDeadBall(ball,owner)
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
if KEY.teamPassPending or now<teamPassUntil then UI.playButton.Text="Auto: PASS";return end
-- Refresh goalkeeper data even when there are no other characters to trigger it.
if not moduleUsable(matchSettings,"IsGoalkeeperCharacter") then
 matchSettings=getModule("Modules.Gameplay.MatchSettings","IsGoalkeeperCharacter")
end
-- A missed dive takes priority over a fake follow-up, lob, or team pass.
if carrying and KEY.tryKeeperMissShot(character,root,goal,goalFrame,goalSize,snap,now) then return end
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
if carrying and not keeperCurveShot and not (emptyKeeperGoal and goalVector.Magnitude<=KEY.emptyGoalShotRange(character) and KEY.frontShotZone(character,root,true)) and now>=(KEY.fakeFollowUntil or 0) and teamTryPass(root,goal,snap) then UI.playButton.Text="Auto: PASS";return end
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
local target,mode local centerTarget=carrying and centerLaneTarget(character,root,goal)or nil if not carrying then centerRecovery=false end debugInfo.clearance=nil debugInfo.plan=nil debugInfo.flickSafe=nil debugInfo.ownKeeperSafe=nil debugInfo.note=""if carrying then target,mode=goal,"CARRY"enterState("CARRY","CARRY")local sideEscapeTarget=goalSideEscape(character,root,goal,goalSize)local goodAngle=KEY.frontShotZone(character,root,emptyKeeperGoal) if calibration.active then local nowC=os.clock()if calibration.measuring then if nowC-calibration.measureStart>=0.28 then calibration.measuring=false local moved=0 if known and ball and calibration.startPos then moved=flat(ball-calibration.startPos).Magnitude end if moved>1 then table.insert(calibration.samples,{hold=calibration.holds[calibration.index],speed=moved/math.max(nowC-calibration.measureStart-0.03,0.05)})end calibration.index+=1 calibration.nextAt=nowC+1.2 if calibration.index>#calibration.holds then calibration.active=false calibration.holdOverride=nil local okFit=fitPowerModel(calibration.samples)UI.curveStatus.Text=okFit and("Power calibrated: s0="..string.format("%.1f",powerModel.s0).." s1="..string.format("%.1f",powerModel.s1))or"Calibration failed (no ball readings)"else calibration.holdOverride=calibration.holds[calibration.index]UI.curveStatus.Text="Calibrating "..calibration.index.."/"..#calibration.holds end end elseif nowC>=calibration.nextAt and goalFrame then local hold=calibration.holdOverride or calibration.holds[calibration.index]calibration.startPos=ball calibration.measuring=true calibration.measureStart=nowC+hold+0.08 SHOT.nextShot=0 local cplan={point=goal,mode="straight",hold=hold,cornerIndex=0,clearance=99,probability=1}if tryShot(cplan,true)then UI.playButton.Text="Auto: CALIBRATE"return end end end KEY.nearKeeperRoot=nil KEY.nearKeeperDistance=math.huge local keeperItem,keeperClose,opposingNearGoal,uncertainTeamNearGoal=nil,false,false,false for _,item in ipairs(snap.players)do if flat(item.pos-goal).Magnitude<32 then if item.opponent then opposingNearGoal=true elseif not item.teammate then uncertainTeamNearGoal=true end end if item.opponent and item.keeper then if not keeperItem or flat(item.pos-goal).Magnitude<flat(keeperItem.pos-goal).Magnitude then keeperItem=item end if item.dist<KEY.nearKeeperDistance then KEY.nearKeeperRoot=item.root KEY.nearKeeperDistance=item.dist end if item.dist<KEY.keeperSafetyRange(root,item.root,goal,TUNE.KeeperCloseRange) then keeperClose=true end end end local keeperDiving=keeperItem and keeperItem.diving or false local keeperRootPart=keeperItem and keeperItem.root or nil local keeperDistance=keeperItem and keeperItem.dist or math.huge local verifiedGoalkeeperState=moduleUsable(matchSettings,"IsGoalkeeperCharacter")local missedDive=false if keeperDiving and keeperRootPart and keeperDistance>12 then local keeperToPlayer=flat(root.Position-keeperRootPart.Position)local keeperVelocity=flat(keeperRootPart.AssemblyLinearVelocity)local towardPlayer=keeperToPlayer.Magnitude>0.1 and keeperVelocity:Dot(keeperToPlayer.Unit)or 0 missedDive=towardPlayer<1 or math.abs(keeperRootPart.CFrame.UpVector.Y)<0.45 end local vacantGoal=verifiedGoalkeeperState and not keeperRootPart and not opposingNearGoal and not uncertainTeamNearGoal local urgentLob=missedDive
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
if pressureTimeout and not plan and goalFrame and goalSize and goodAngle and (not emptyKeeperGoal or goalVector.Magnitude<=KEY.emptyGoalShotRange(character)) then
 local aim=(goalFrame*CFrame.new(0,-goalSize.Y*0.35,0)).Position
 plan={point=aim,mode="straight",hold=holdForDistance(goalVector.Magnitude,"straight"),clearance=0,probability=0.5}
end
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
local readyToShoot=plan~=nil and ownKeeperSafe and (not awaitCloser or curveWanted or emptyKeeperGoal or freeShot or flickOpportunity or oneOnOneFlick or forcePressureShot or fakeOpening) and(curveWanted or emptyKeeperGoal or fakeOpening or urgentLob or openGoal or clearEarlyShot or freeShot or flickOpportunity or oneOnOneFlick or forcePressureShot or(urgentPressShot and shotClearance>=-1 and goalVector.Magnitude<=TUNE.DirectRange) or(heldFor>=triggerHold and goodAngle and shotClearance>=requiredClearance and probability>=0.4))local flickSafe=plan~=nil and cfg.flick and not keeperDiving and not keeperClose and not flickThreat and ownKeeperSafe and goalVector.Magnitude>=TUNE.FlickMinDistance and shotClearance>=requiredClearance debugInfo.clearance=plan and plan.clearance or nil debugInfo.required=requiredClearance debugInfo.heldFor=heldFor debugInfo.flickSafe=flickSafe debugInfo.ownKeeperSafe=ownKeeperSafe debugInfo.plan=plan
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
   plan.quickShot=emptyKeeperGoal or freeShot or flickOpportunity or fakeOpening or (direct and isPressing)
   plan.followFake=fakeOpening and true or false
   plan.forcePressureShot=emptyKeeperGoal or forcePressureShot or fakeOpening or curveWanted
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
enterState(enemyHas and"DEFEND"or"CHASE",mode)if (owner==nil or owner==0) and not enemyHas then local chasePoint=target or ball local myBallDist=flat(chasePoint-root.Position).Magnitude local closer=nil for _,mate in ipairs(snap.teammates)do local offset=flat(chasePoint)-mate.flat local d=offset.Magnitude local toward=offset.Magnitude>0.1 and mate.flatVel:Dot(offset.Unit)or 0 if d<myBallDist-TUNE.TeammateYieldMargin and(toward>1 or d<myBallDist-8)then closer=mate;break end end if closer then local attackDir=flat(goal-chasePoint).Magnitude>0.1 and flat(goal-chasePoint).Unit or forward local lateral=Vector3.new(-attackDir.Z,0,attackDir.X)local side=lateral:Dot(flat(root.Position-chasePoint))>=0 and lateral or-lateral target=chasePoint+attackDir*10+side*12 mode="CHASE: YIELD"enterState("CHASE",mode)end end if (owner==nil or owner==0) and flat(ball-root.Position).Magnitude<14 then local nearestOpponent,nearestDistance=nil,math.huge for _,item in ipairs(snap.opponents)do local distance=flat(item.pos-ball).Magnitude if distance<nearestDistance then nearestOpponent,nearestDistance=item,distance end end if nearestOpponent and nearestDistance<12 then local rivalRoot=nearestOpponent.root local rivalOffset=flat(rivalRoot.Position-root.Position)local face=flat(root.CFrame.LookVector)local relative=flat(rivalRoot.AssemblyLinearVelocity-root.AssemblyLinearVelocity)local predicted=rivalOffset+relative*0.25 local myDistance=flat(ball-root.Position).Magnitude if rivalOffset.Magnitude<8 and predicted.Magnitude<7 and predicted.Magnitude>0.1 and myDistance<=nearestDistance+5 and face.Magnitude>0.1 and face.Unit:Dot(predicted.Unit)>0.65 and not opponentDodging(nearestOpponent.player)and os.clock()-SHOT.lastTackle>=1.2 then tryTackle(nearestOpponent.player)mode="CONTEST: SLIDE"end end end local interceptPoint local signal=enemyHas and holder and passCharges[holder]if signal and workspace:GetServerTimeNow()-signal.seen<0.8 then local holderRoot=holderItem and holderItem.root or(KEY.actorCharacter(holder) and KEY.actorCharacter(holder):FindFirstChild("HumanoidRootPart"))if holderRoot then local direction=signal.direction or flat(holderRoot.CFrame.LookVector)if direction.Magnitude>0.1 then direction=direction.Unit local bv=ballVel and flat(ballVel)or nil local speed=bv and bv.Magnitude or 0 if speed<8 then local along=flat(root.Position-holderRoot.Position):Dot(direction)local lead=math.clamp(along/42,0,0.7)local point=ball+direction*(42*lead)+flat(root.Position-ball)*0.05 if flat(point-root.Position).Magnitude<=20 and along>=0 then interceptPoint=point end else local myDist=flat(ball-root.Position).Magnitude local lead=math.clamp(myDist/math.max(speed,12),0,0.85)local point=KEY.predictLooseBall(character,root,humanoid,ball,ballVel,snap,now) or ball+Vector3.new(bv.X*lead,0,bv.Z*lead)local along=flat(point-holderRoot.Position):Dot(direction)if flat(point-root.Position).Magnitude<=22 and along>=0 then interceptPoint=point end end end end end if interceptPoint then target,mode=interceptPoint,"INTERCEPT PASS"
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
    if teamTap("looseContest",0x45,Enum.KeyCode.E,0.12) then SHOT.lastTackle=os.clock() end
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
end end end UI.playButton.Text="Auto: "..mode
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
 local openRun=KEY.openRunAfterDodge(character,root,goal,snap,now)
 if openRun then
  local escape=KEY.cornerRecovery(character,root,humanoid,goal,snap,now)
  setMove(character,escape or openRun)
  UI.playButton.Text=escape and "Auto: ESCAPE" or "Auto: OPEN RUN"
  return
 end
end
if carrying and not SHOT.chargingShot and not KEY.shotHeld then
 local tacticalMove=KEY.carryTactics(character,root,goal,snap,now,dodgeUnavailable)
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
   setMove(character,retreat.Unit)
   UI.playButton.Text="Auto: PASSIVE (NO DODGE)"
   enterState("CARRY","PASSIVE NO DODGE")
   updateDebugOverlay()
   return
  end
 end
end
if carrying and not SHOT.chargingShot and not centerTarget then for _,item in ipairs(snap.opponents)do local other=item.player local offset=flat(item.pos-root.Position)local distance=offset.Magnitude local along=offset:Dot(forward)if distance<14 and along>1 then passSeen[other]=true elseif passSeen[other]and distance<12 and along<-0.5 and os.clock()>=jukeUntil then local side=Vector3.new(-forward.Z,0,forward.X)local leftPoint=root.Position+(forward+side)*5 local rightPoint=root.Position+(forward-side)*5 local leftSpace,rightSpace=math.huge,math.huge for _,p in ipairs(snap.opponents)do leftSpace=math.min(leftSpace,flat(p.pos-leftPoint).Magnitude)rightSpace=math.min(rightSpace,flat(p.pos-rightPoint).Magnitude)end local chosen=leftSpace>=rightSpace and side or-side local cut=forward*0.7+chosen if cut.Magnitude>0.01 then jukeDirection,jukeUntil=cut.Unit,os.clock()+0.45 end passSeen[other]=nil elseif distance>=18 then passSeen[other]=nil end end else table.clear(passSeen)end if carrying and not SHOT.chargingShot then local nowC,serverNow=os.clock(),workspace:GetServerTimeNow()if nowC>=jukeUntil then jukeDirection=nil local motion=flat(root.AssemblyLinearVelocity)local forwardDir=motion.Magnitude>2 and motion.Unit or forward for other,attack in pairs(attacks)do local attackCharacter=KEY.actorCharacter(other) local enemyRoot=attackCharacter and attackCharacter:FindFirstChild("HumanoidRootPart")if enemyRoot and isOpponent(other)and attack.kind=="kick"and attack.releasedAt and serverNow-attack.releasedAt<0.35 then local offset=flat(enemyRoot.Position-root.Position)if offset.Magnitude>0.1 and offset.Magnitude<12 and forwardDir:Dot(offset.Unit)<-0.15 then local side=Vector3.new(-forwardDir.Z,0,forwardDir.X)if side:Dot(offset)>0 then side=-side end local combined=(-offset.Unit)+side*0.65 if combined.Magnitude>0.01 then jukeDirection,jukeUntil=combined.Unit,nowC+0.3 end break end end end end if jukeDirection and nowC<jukeUntil then setMove(character,jukeDirection)UI.playButton.Text="Auto: JUKE"enterState("CARRY","JUKE")updateDebugOverlay()return end else jukeUntil,jukeDirection=0,nil end if not SHOT.chargingShot and cfg.autoEvade then local nowServer=workspace:GetServerTimeNow()for other,attack in pairs(attacks)do local attackCharacter=KEY.actorCharacter(other) local threat=attackCharacter and attackCharacter:FindFirstChild("HumanoidRootPart")if attack.kind=="slide"and threat and isOpponent(other)and nowServer-attack.seen<0.65 then local offset=flat(root.Position-threat.Position)local velocity=flat(threat.AssemblyLinearVelocity-root.AssemblyLinearVelocity)if offset.Magnitude<16 and velocity.Magnitude>2 then local t=math.clamp(offset:Dot(velocity)/velocity:Dot(velocity),0,0.45)if t>0 and(offset-velocity*t).Magnitude<6 then local side=Vector3.new(-velocity.Z,0,velocity.X).Unit if side:Dot(offset)<0 then side=-side end setMove(character,side)UI.playButton.Text="Auto: EVADE"updateDebugOverlay()return end end end end end if not SHOT.chargingShot and not carrying and KEY.inKeeperMode()then local ownPos=ownGoalPoint(character)if ownPos then local gkTarget,gkMode=keeperTarget(character,root,ball,owner,ballVel,ownPos,snap,goal)if gkTarget then target,mode=gkTarget,gkMode or"KEEPER"enterState("KEEPER",mode)end end end local delta=flat(target-root.Position) if carrying then local recover=KEY.angleUnstick(character,root,goal,snap,now,mode,target) if recover and setMove(character,recover) then UI.playButton.Text="Auto: RESET ANGLE";return end else KEY.angleRecoveryState=nil end local stopDistance=teammateHas and 4 or(carrying and 2 or(enemyHas and 1.5 or 3))if mode=="KEEPER"or(mode and tostring(mode):sub(1,6)=="KEEPER")then stopDistance=1.2 end if delta.Magnitude<=stopDistance then stopMoving()debugInfo.mode=mode updateDebugOverlay()return end local desired=delta.Unit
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
end end if score>bestScore then bestScore,bestDirection=score,candidate end end if moveChar and moveChar~=character then stopMoving()end setMove(character,bestDirection)debugInfo.mode=mode updateDebugOverlay()end local ballisticInstance local function startAutoplay()if ballisticInstance then ballisticInstance.on=true end controllers=getModule("Modules.Characters.CharacterControllers","SetMoveCommand")teams=getModule(MODULE_PATHS.teams.path,"GetActorTeamName")controls=getModule(MODULE_PATHS.controls.path,"CreateInput")if not moduleUsable(controllers,"SetMoveCommand")or not teams then UI.playButton.Text="Auto Play: unavailable"return end playing=true if KEY.externalGK then task.spawn(function() if alive and playing and KEY.externalGK then KEY.externalGK.setEnabled(true) end end) end enabled=setStamina(true)if not getDodgeModules()then UI.playButton.Text="Auto: dodge unavailable"else UI.playButton.Text="Auto Play: ON"end end local function reapplyMove()if not alive or not playing or cfg.dryRun or not moveChar or not moveChar.Parent or not KEY.ownedMove then return end if UIS:GetFocusedTextBox()or UIS:IsKeyDown(Enum.KeyCode.W)or UIS:IsKeyDown(Enum.KeyCode.A)or UIS:IsKeyDown(Enum.KeyCode.S)or UIS:IsKeyDown(Enum.KeyCode.D)then return end KEY.autoSprint(true) local committedRun=SHOT.chargingShot or(SHOT.pickupRunDirection and os.clock()<SHOT.pickupRunUntil) or (KEY.pickupAirCharacter==moveChar and os.clock()<(KEY.pickupAirUntil or 0))if not committedRun and dodge and type(dodge.IsDribbling)=="function"then local ok,active=pcall(dodge.IsDribbling)if ok and active then return end end if moduleUsable(controllers,"SetMoveCommand")then pcall(controllers.SetMoveCommand,moveChar,KEY.ownedMove)end end refreshCoreModules(false)renderMoveConnection=RunService.RenderStepped:Connect(reapplyMove)if RunService.PreSimulation then simulationMoveConnection=RunService.PreSimulation:Connect(reapplyMove)end attackConnection=RunService.Heartbeat:Connect(function()if alive then KEY.updateMatchShotCount() end if alive and playing and not enabled and os.clock()>=(KEY.nextStaminaRetry or 0) then KEY.nextStaminaRetry=os.clock()+2 enabled=setStamina(true) end if alive and playing then if not moduleUsable(renderer,"GetOwnedUserId")then renderer=getModule("Client.Gameplay.Ball.Renderer","GetOwnedUserId")end if renderer and type(renderer.GetOwnedUserId)=="function"then local ok,owner=pcall(renderer.GetOwnedUserId)
 if ok and type(renderer.GetMatchBallId)=="function" and type(renderer.GetMainMatchOwnerUserId)=="function" then
  local got,id=pcall(renderer.GetMatchBallId)
  if got and id~=nil and id~=0 then
   local valid,mainOwner=pcall(renderer.GetMainMatchOwnerUserId)
   if valid and (mainOwner==nil or type(mainOwner)=="number") then owner=mainOwner end
  end
 end
 if ok then if KEY.faceoffTrial then KEY.finishFaceoffTrial(owner,os.clock()) end if previousBallOwner and previousBallOwner~=0 and owner~=previousBallOwner then KEY.lastBallOwner=previousBallOwner;KEY.lastBallOwnerAt=os.clock() end if owner==player.UserId and previousBallOwner~=player.UserId then pickupGuardUntil=0 possessionSince=os.clock()lastPickupServerTime=workspace:GetServerTimeNow() if os.clock()>=(KEY.ballSlideUntil or 0) then KEY.looseMoveUntil=0 KEY.looseMoveDirection=nil end SHOT.pickupRunUntil=0 SHOT.pickupRunDirection=nil KEY.cancelShotRetreat() lastMove=0 end previousBallOwner=owner end end end if alive and playing then pcall(KEY.trackOpposingKeeper) end if alive and(dodgeEnabled or playing) and not KEY.inKeeperMode() then if not moduleUsable(dodge,"HandleInputBegan")or not moduleUsable(controls,"CreateInput")or not moduleUsable(slide,"GetSlidingUntil")then refreshCoreModules(false)end if dodge and controls and slide and teams then pcall(dodgeTick)end end if alive and playing then local ok,err=pcall(playTick)if not ok then stopMoving()UI.playButton.Text="Auto error: "..tostring(err):sub(1,65)debugInfo.note=tostring(err)end local slideOk,slideErr=pcall(KEY.groundBallSlideWatch) if not slideOk then debugInfo.note="Ground slide: "..tostring(slideErr) end end end)local function stop()if not alive then return end alive=false pcall(voidCleanup) if KEY.externalGK then pcall(KEY.externalGK.shutdown) KEY.externalGK=nil end KEY.cancelGoalPass() KEY.cancelTeamPass() KEY.cancelShotRetreat() KEY.cancelBallSlide() KEY.pickupAirUntil=0 KEY.pickupAirCharacter=nil KEY.pickupAirMove=nil teamRelease("pass") teamRelease("request") teamRelease("dive") teamRelease("faceoff") enabled=false dodgeEnabled=false playing=false calibration.active=false SHOT.shotToken+=1 finishShotVisual()releaseMouse()KEY.releaseJump()releaseTackle()stopMoving()RunService:UnbindFromRenderStep(cameraBindName) if KEY.fieldCameraBind then RunService:UnbindFromRenderStep(KEY.fieldCameraBind) end if KEY.spawnConnection then KEY.spawnConnection:Disconnect();KEY.spawnConnection=nil end env.FrostShotTarget=nil if ballisticInstance and type(ballisticInstance.Destroy)=="function"then pcall(ballisticInstance.Destroy)ballisticInstance=nil end if cameraConnection then cameraConnection:Disconnect()end if renderMoveConnection then renderMoveConnection:Disconnect()end if simulationMoveConnection then simulationMoveConnection:Disconnect()end if attackConnection then attackConnection:Disconnect()end for _,connection in ipairs(attackEvents)do connection:Disconnect()end table.clear(attacks)table.clear(passCharges)if sprint then pcall(sprint.SetUnlimitedStamina,sourceName,false)end if keyConnection then keyConnection:Disconnect()end KEY.curveInputBegan:Disconnect()KEY.curveInputChanged:Disconnect()if UI.gui then UI.gui:Destroy();UI.gui=nil end if env.IllegalPanelStop==stop then env.IllegalPanelStop=nil end end env.IllegalPanelStop=stop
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
  KEY.cancelGoalPass() KEY.cancelTeamPass() KEY.cancelShotRetreat() KEY.cancelBallSlide() teamRelease("pass") teamRelease("request") teamRelease("dive") teamRelease("faceoff")
  SHOT.pickupRunUntil,SHOT.pickupRunDirection=0,nil
  KEY.pickupAirUntil=0 KEY.pickupAirCharacter=nil KEY.pickupAirMove=nil
  if ballisticInstance then ballisticInstance.on=false end
  SHOT.shotToken+=1
  finishShotVisual() KEY.releaseJump() releaseTackle() stopMoving() setStamina(false)
  UI.playButton.Text="Auto Play: OFF [O]"
 else startAutoplay() end
end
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
 frame.Name="Panel";frame.Size=UDim2.fromOffset(292,128)
 frame.Position=UDim2.new(0,16,0.5,-64);frame.BackgroundColor3=panel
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
 UI.playButton=status
 local auto=button("Autoplay","AUTOPLAY",14,72,127,34)
 local more=button("More","MORE",151,72,127,34)
 local details=Instance.new("Frame")
 details.Name="Details";details.BackgroundTransparency=1
 details.Position=UDim2.fromOffset(0,120);details.Size=UDim2.fromOffset(292,240)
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
 more.Activated:Connect(function()
  details.Visible=not details.Visible
  more.Text=details.Visible and "LESS" or "MORE"
  frame.Size=UDim2.fromOffset(292,details.Visible and 321 or 128)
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
    infoLine.Text="Dodge: "..dodgeText.."  •  Shots: "..tostring(KEY.matchShots.count or 0)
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
 elseif input.KeyCode==Enum.KeyCode.O and os.clock()>SHOT.ignoreAutoOUntil then UI.toggleAutoplay() end
end)UI.ballisticOk,UI.ballisticError=pcall(function()local source=game:HttpGet("https://raw.githubusercontent.com/frostbitelou08-droid/scripts/1c18e96a8c6dc468d7f27382f948c2ef8d235043/ballistic-headless-charge-preview-v80.lua")local chunk=assert(loadstring(source))chunk()ballisticInstance=env.GoalSnipe if ballisticInstance then ballisticInstance.chaos=false;ballisticInstance.powerOn=false;ballisticInstance.spot=1 end RunService:UnbindFromRenderStep("GoalSnipeCam") end)startAutoplay()
if not UI.ballisticOk or not ballisticInstance then warn("[Autoplay] Shot helper failed: "..tostring(UI.ballisticError or "helper did not initialize")) end
if not playing then warn("[Autoplay] Could not start: game controls or team module unavailable") end
-- Goalkeeper positioning is separate from the external save script.
do
 local function keeperTarget179(rootPosition,ownGoal,otherGoal,ball,ballVelocity,players,width,depthLimit)
  local direction=flat(otherGoal-ownGoal)
  if direction.Magnitude<1 then return nil end
  local axis=direction.Unit
  local side=Vector3.new(-axis.Z,0,axis.X)
  local maxSide=math.max(5,width-4)
  local maxDepth=math.max(5,depthLimit-4)
  local minDepth=math.min(9,maxDepth)
  local threats,allies,seen={},{},{}
  for _,item in ipairs(players or {}) do
   local key=item.character or item.player or item.root
   if key and not seen[key] and typeof(item.pos)=="Vector3" then
    seen[key]=true
    local future=item.pos
    if typeof(item.flatVel)=="Vector3" then
     local lead=flat(item.flatVel)*0.15
     if lead.Magnitude>3 then lead=lead.Unit*3 end
     future=future+lead
    end
    local rel=flat(future-ownGoal)
    local entry={depth=rel:Dot(axis),side=rel:Dot(side),position=future}
    if item.teammate==true then allies[#allies+1]=entry
    elseif item.opponent==true or item.teammate~=true then
     if entry.depth>=-2 and entry.depth<=90 then
      local nearBall=ball and flat(future-ball).Magnitude or math.huge
      entry.weight=(1+12/(8+math.max(0,entry.depth)))*(nearBall<8 and 3 or 0.7)
      threats[#threats+1]=entry
     end
    end
   end
  end
  local ballDepth,ballSide,shotSide=nil,nil,nil
  if typeof(ball)=="Vector3" then
   local rel=flat(ball-ownGoal)
   ballDepth,ballSide=rel:Dot(axis),rel:Dot(side)
   if typeof(ballVelocity)=="Vector3" and ballDepth>0 then
    local v=flat(ballVelocity)
    local towardGoal=v:Dot(axis)
    if towardGoal< -4 then
     local t= -ballDepth/towardGoal
     if t>0 and t<1.6 then shotSide=ballSide+v:Dot(side)*t end
    end
   end
  end
  local preferredDepth=ballDepth and math.clamp(ballDepth*0.30,minDepth,maxDepth) or minDepth
  if ballDepth and ballDepth>0 then preferredDepth=math.min(preferredDepth,math.max(minDepth,ballDepth-2)) end
  local best,bestScore=nil,-math.huge
  for _,depth in ipairs({minDepth,minDepth+2,minDepth+4,minDepth+6}) do
   depth=math.clamp(depth,minDepth,maxDepth)
   for _,fraction in ipairs({-0.75,-0.4,0,0.4,0.75}) do
    local lateral=fraction*maxSide
    local candidate=ownGoal+axis*depth+side*lateral
    local score=-math.abs(depth-preferredDepth)*0.10-flat(candidate-rootPosition).Magnitude*0.018
    if ballDepth and ballDepth>0 then
     local lane=ballSide*math.clamp(depth/ballDepth,0,1)
     local miss=math.abs(lateral-lane)
     score=score+3.5/(1+(miss/5)^2)
    end
    if shotSide then
     local miss=math.abs(lateral-math.clamp(shotSide,-maxSide,maxSide))
     score=score+15/(1+(miss/4)^2)-math.abs(depth-minDepth)*0.35
    end
    for _,threat in ipairs(threats) do
     local d=math.max(1,threat.depth)
     local lane=threat.side*math.clamp(depth/d,0,1)
     local miss=math.abs(lateral-lane)
     local weight=threat.weight
     for _,ally in ipairs(allies) do
      if ally.depth>depth and ally.depth<threat.depth then
       local allyLane=threat.side*math.clamp(ally.depth/d,0,1)
       if math.abs(ally.side-allyLane)<3 then weight=weight*0.8;break end
      end
     end
     score=score+weight/(1+(miss/5)^2)
    end
    for _,ally in ipairs(allies) do
     if math.abs(ally.side-lateral)<3 and math.abs(ally.depth-depth)<3 then score=score-0.5 end
    end
    if score>bestScore then bestScore,best=score,candidate end
   end
  end
  return best and Vector3.new(best.X,rootPosition.Y,best.Z) or nil
 end

 local API={requested=false,eligible=false,closed=false,lastError=nil,saveStatus="waiting"}
 local controlledCharacter,controlledVector=nil,nil
 local launchAttempted=false
 local nextPlan=0
 local connections={}
 local progressPosition,progressTime,escapeUntil=nil,0,0
 local function movementModule()
  if not moduleUsable(controllers,"SetMoveCommand") then controllers=getModule("Modules.Characters.CharacterControllers","SetMoveCommand") end
  return controllers
 end
 local function releaseMovement()
  local c,v=controlledCharacter,controlledVector
  controlledCharacter,controlledVector=nil,nil
  progressPosition=nil;escapeUntil=0
  local mod=movementModule()
  if not c or not c.Parent or not v or not mod or type(mod.GetMoveCommand)~="function" then return end
  local ok,current=pcall(mod.GetMoveCommand,c)
  if ok and typeof(current)=="Vector3" and (current-v).Magnitude<0.08 then
   pcall(mod.SetMoveCommand,c,Vector3.zero)
  end
 end
 local function manualInput()
  if UIS:GetFocusedTextBox() then return true end
  for _,key in ipairs({Enum.KeyCode.W,Enum.KeyCode.A,Enum.KeyCode.S,Enum.KeyCode.D}) do
   if UIS:IsKeyDown(key) then return true end
  end
  return false
 end
 local function movementBlocked(character,root,humanoid)
  if manualInput() then return true end
  local dive=getModule("Modules.Actions.GoalkeeperDive")
  if dive and type(dive.IsDiveConstraintActive)=="function" then
   local ok,active=pcall(dive.IsDiveConstraintActive,root)
   if ok and active then return true end
  end
  local ok,state=pcall(function() return humanoid:GetState() end)
  if ok and (state==Enum.HumanoidStateType.Jumping or state==Enum.HumanoidStateType.Freefall) then return true end
  local frozen=getModule("Client.Gameplay.KickoffFreeze")
  if frozen and type(frozen.IsFrozen)=="function" then
   local success,value=pcall(frozen.IsFrozen)
   if success and value then return true end
  end
  return false
 end
 local function writeMove(character,vector)
  local mod=movementModule()
  if not mod then return false end
  local ok=pcall(mod.SetMoveCommand,character,vector)
  if ok then controlledCharacter,controlledVector=character,vector end
  return ok
 end
 local function wallAhead(character,root,direction)
  local ok,blocked=pcall(function()
   local ignored={character}
   for _,p in ipairs(Players:GetPlayers()) do if p.Character then ignored[#ignored+1]=p.Character end end
   for _,npc in ipairs(KEY.matchNPCs()) do ignored[#ignored+1]=npc end
   local params=RaycastParams.new()
   params.FilterType=Enum.RaycastFilterType.Exclude
   params.IgnoreWater=true
   for _=1,4 do
    params.FilterDescendantsInstances=ignored
    local hit=workspace:Raycast(root.Position,direction*4,params)
    if not hit then return false end
    if not hit.Instance or hit.Instance.CanCollide then return true end
    ignored[#ignored+1]=hit.Instance
   end
   return false
  end)
  return ok and blocked==true
 end
 local function safeKeeperDirection(character,root,desired,own,other)
  local axis=flat(other-own)
  if axis.Magnitude<1 or desired.Magnitude<0.01 then return nil end
  axis=axis.Unit
  local depth=flat(root.Position-own):Dot(axis)
  local now=os.clock()
  if progressPosition and controlledCharacter==character and controlledVector and now-progressTime>=0.65 then
   if flat(root.Position-progressPosition).Magnitude<0.65 then escapeUntil=now+0.8 end
   progressPosition=nil
  end
  if not progressPosition then progressPosition=root.Position;progressTime=now end
  -- Don't repeatedly push backward into the barrier behind the line.
  if depth<9.5 and desired:Dot(axis)<0 then
   desired=desired-axis*desired:Dot(axis)
   if desired.Magnitude<0.15 then desired=axis else desired=(desired+axis*0.3).Unit end
  end
  local stuck=now<escapeUntil
  if not stuck and not wallAhead(character,root,desired) then return desired end
  local side=Vector3.new(-axis.Z,0,axis.X)
  local preferred=desired:Dot(side)>=0 and side or -side
  for _,candidate in ipairs({axis,(axis+preferred).Unit,(axis-preferred).Unit,preferred,-preferred}) do
   if not wallAhead(character,root,candidate) then return candidate end
  end
  return nil
 end
 local function tryLaunch()
  if launchAttempted or API.closed or not API.requested or not API.eligible then return end
  local character=player.Character
  if not character or not KEY.activeGoalkeeperRole() then return end
  launchAttempted=true
  if env.FrostAlixzarAutoGKLoaded then API.saveStatus="loaded";return end
  API.saveStatus="loading"
  task.spawn(function()
   local ok,result=pcall(function()
    local source=game:HttpGet("https://bolt.wisp.uno/games/illegalsoccer")
    if API.closed or not API.requested or not API.eligible then return false end
    local chunk=assert(loadstring(source))
    chunk()
    env.FrostAlixzarAutoGKLoaded=true
    return true
   end)
   if not ok then
    API.saveStatus="failed";API.lastError=tostring(result)
    warn("[Auto GK] Alixzar loader failed: "..API.lastError)
   elseif result then API.saveStatus="loaded"
   else API.saveStatus="waiting";launchAttempted=false end
  end)
 end
 function API.setEnabled(value)
  if API.closed then return false end
  if value==true and not API.requested and API.saveStatus=="failed" then
   launchAttempted=false;API.saveStatus="waiting";API.lastError=nil
  end
  API.requested=value==true
  if not API.requested then releaseMovement() else tryLaunch() end
  return true
 end
 function API.isEnabled() return not API.closed and API.requested end
 function API.setEligible(value)
  API.eligible=value==true
  if not API.eligible then releaseMovement() else tryLaunch() end
 end
 function API.recover()
  if API.closed or not API.requested or not API.eligible then return false end
  local character=player.Character
  local root=character and character:FindFirstChild("HumanoidRootPart")
  local humanoid=character and character:FindFirstChildOfClass("Humanoid")
  local own=character and ownGoalPoint(character)
  local other=character and opposingGoal(character)
  if not root or not humanoid or humanoid.Health<=0 or not own or not other
   or movementBlocked(character,root,humanoid) then releaseMovement();return false end
  local forward=flat(other-own)
  if forward.Magnitude<1 then releaseMovement();return false end
  local delta=flat(own+forward.Unit*10-root.Position)
  if delta.Magnitude<1 then releaseMovement();return true end
  local direction=safeKeeperDirection(character,root,delta.Unit,own,other)
  if not direction then releaseMovement();return false end
  return writeMove(character,direction)
 end
 function API.shutdown()
  API.closed=true;API.requested=false;API.eligible=false
  releaseMovement()
  for _,connection in ipairs(connections) do pcall(function() connection:Disconnect() end) end
 end
 local function tick()
  if API.closed or not API.requested or not API.eligible then return end
  local character=player.Character
  local root=character and character:FindFirstChild("HumanoidRootPart")
  local humanoid=character and character:FindFirstChildOfClass("Humanoid")
  if not root or not humanoid or humanoid.Health<=0 then releaseMovement();return end
  if movementBlocked(character,root,humanoid) then controlledCharacter,controlledVector=nil,nil;return end
  if not KEY.activeGoalkeeperRole() then API.recover();return end
  tryLaunch()
  local owner,ball,known,velocity=ballInfo()
  if known and owner==player.UserId then releaseMovement();return end
  if os.clock()<nextPlan then
   if controlledCharacter==character and controlledVector then
    local mod=movementModule()
    if mod then pcall(mod.SetMoveCommand,character,controlledVector) end
   end
   return
  end
  nextPlan=os.clock()+0.15
  local own,other=ownGoalPoint(character),opposingGoal(character)
  if not own or not other then releaseMovement();return end
  local snapshot=buildSnapshot(character,root)
  local all=snapshot.players
  local seen={}
  for _,item in ipairs(all) do if item.character then seen[item.character]=true end end
  for _,npc in ipairs(KEY.matchNPCs()) do
   if not seen[npc] then
    local r=npc:FindFirstChild("HumanoidRootPart")
    local h=npc:FindFirstChildOfClass("Humanoid")
    if r and h and h.Health>0 then
     local mine,theirs=teamName(character),KEY.npcTeam(npc)
     all[#all+1]={character=npc,root=r,pos=r.Position,flatVel=flat(r.AssemblyLinearVelocity),
      teammate=mine~=nil and theirs~=nil and mine==theirs,
      opponent=mine~=nil and theirs~=nil and mine~=theirs}
    end
   end
  end
  local settings=getModule("Modules.Gameplay.GoalkeeperPositioning")
  local constants=settings and settings.Constants or {}
  local width=tonumber(constants.GoalHalfWidth) or 21
  local depth=tonumber(constants.GoalkeeperAreaDepth) or 28
  local target=keeperTarget179(root.Position,own,other,known and ball or nil,velocity,all,width,depth)
  if not target then releaseMovement();return end
  local delta=flat(target-root.Position)
  if delta.Magnitude<1.2 then releaseMovement() else
   local direction=safeKeeperDirection(character,root,delta.Unit,own,other)
   if direction then writeMove(character,direction) else releaseMovement() end
  end
 end
 connections[#connections+1]=RunService.Heartbeat:Connect(function()
  local ok,err=pcall(tick)
  if not ok then API.lastError=tostring(err);releaseMovement() end
 end)
 local function reapplyKeeperMove()
  if API.closed or not API.requested or not API.eligible or not controlledCharacter or not controlledVector then return end
  if player.Character~=controlledCharacter then controlledCharacter,controlledVector=nil,nil;return end
  local root=controlledCharacter:FindFirstChild("HumanoidRootPart")
  local human=controlledCharacter:FindFirstChildOfClass("Humanoid")
  if not root or not human or human.Health<=0 or movementBlocked(controlledCharacter,root,human) then return end
  local mod=movementModule()
  if mod then pcall(mod.SetMoveCommand,controlledCharacter,controlledVector) end
 end
 connections[#connections+1]=RunService.RenderStepped:Connect(reapplyKeeperMove)
 if RunService.PreSimulation then connections[#connections+1]=RunService.PreSimulation:Connect(reapplyKeeperMove) end
 KEY.externalGK=API
 API.setEligible(KEY.inKeeperMode() and UI.autoGK)
 if playing then API.setEnabled(true) end
end

task.spawn(function()while alive do if playing then local available=setStamina(true)enabled=available end if alive then refreshCoreModules(false)end task.wait(1)end end)
