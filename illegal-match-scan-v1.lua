-- Read-only match diagnostics. No reports are sent anywhere automatically.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Workspace=game:GetService("Workspace")
local player=Players.LocalPlayer
local output={}
local function emit(s) table.insert(output,tostring(s)) end
local function fmt(value)
 local kind=typeof(value)
 if kind=="Vector3" then return string.format("(%.2f, %.2f, %.2f)",value.X,value.Y,value.Z) end
 if kind=="CFrame" then return "CFrame pos="..fmt(value.Position) end
 if kind=="Instance" then return value.ClassName.." "..value:GetFullName() end
 if kind=="number" then return string.format("%.3f",value) end
 if kind=="string" then return value:sub(1,180) end
 if kind=="nil" or kind=="boolean" then return tostring(value) end
 return "<"..kind..">"
end
local function readModule(path)
 local current=RS
 for part in string.gmatch(path,"[^.]+") do current=current and current:FindFirstChild(part) end
 if not current or not current:IsA("ModuleScript") then return nil end
 local ok,value=pcall(require,current)
 if ok and type(value)=="table" then return value end
 return nil
end
local function call(mod,name,...)
 if not mod or type(mod[name])~="function" then return nil,false end
 local ok,a,b=pcall(mod[name],...)
 if not ok then return nil,false end
 return a,true,b
end
local function attrs(obj)
 if not obj then return "none" end
 local ok,all=pcall(obj.GetAttributes,obj)
 if not ok then return "unavailable" end
 local keys={}
 for k in pairs(all) do table.insert(keys,k) end
 table.sort(keys)
 local parts={}
 for _,k in ipairs(keys) do
  local lower=string.lower(tostring(k))
  if not lower:find("token",1,true) and not lower:find("secret",1,true) and not lower:find("cookie",1,true) then
   table.insert(parts,tostring(k).."="..fmt(all[k]))
  end
 end
 return #parts>0 and table.concat(parts,", ") or "none"
end
local function moduleSummary(path)
 local mod=readModule(path)
 emit("\n[MODULE] "..path.." "..(mod and "available" or "unavailable"))
 if not mod then return end
 local names={}
 for k,v in pairs(mod) do
  if type(k)=="string" and (type(v)=="function" or type(v)=="number" or type(v)=="boolean" or type(v)=="string") then
   table.insert(names,k..":"..type(v))
  end
 end
 table.sort(names)
 emit("  exports "..table.concat(names,", "))
 if type(mod.Constants)=="table" then
  local list={}
  for k,v in pairs(mod.Constants) do
   if type(k)=="string" and (type(v)=="number" or type(v)=="boolean" or type(v)=="string" or typeof(v)=="Vector3") then
    table.insert(list,k.."="..fmt(v))
   end
  end
  table.sort(list)
  emit("  constants "..table.concat(list,", "))
 end
end
local function actorInfo(model,label,teams,settings)
 local root=model and model:FindFirstChild("HumanoidRootPart")
 local hum=model and model:FindFirstChildOfClass("Humanoid")
 if not root or not hum then return end
 local team,teamOk=call(teams,"GetCharacterTeamName",model)
 local keeper,keeperOk=call(settings,"IsGoalkeeperCharacter",model)
 emit(label.." | pos="..fmt(root.Position).." | velocity="..fmt(root.AssemblyLinearVelocity)
  .." | team="..(teamOk and fmt(team) or "unknown").." | gk="..(keeperOk and fmt(keeper) or "unknown")
  .." | health="..fmt(hum.Health).." | state="..fmt(hum:GetState()))
 emit("  attrs "..attrs(model))
end
local function buildReport()
 table.clear(output)
 local character=player.Character
 local root=character and character:FindFirstChild("HumanoidRootPart")
 local renderer=readModule("Client.Gameplay.Ball.Renderer")
 local teams=readModule("Client.Gameplay.ActorTeams")
 local settings=readModule("Modules.Gameplay.MatchSettings")
 local role=readModule("Client.Gameplay.Player.GoalkeeperRole")
 local controls=readModule("Modules.Gameplay.Controls")
 local kickoff=readModule("Client.Gameplay.KickoffFreeze")
 local actors=readModule("Modules.Characters.Actors")
 emit("=== ILLEGAL SOCCER MATCH SCAN v1 ===")
 emit("Run in an active match. Player and bot names/IDs appear below.")
 emit("PlaceId="..tostring(game.PlaceId))
 emit("Input APIs: keypress="..tostring(type(keypress)=="function")..", keyrelease="..tostring(type(keyrelease)=="function")..", clipboard="..tostring(type(setclipboard)=="function"))
 emit("\n[LOCAL PLAYER]")
 emit("name="..player.Name.." | id="..tostring(player.UserId).." | player attrs="..attrs(player))
 if character then actorInfo(character,"character",teams,settings) end
 local localRole,roleOk=call(role,"IsGoalkeeper")
 emit("local goalkeeper role="..(roleOk and fmt(localRole) or "unavailable"))
 local frozen,frozenOk=call(kickoff,"IsFrozen")
 local live,liveOk=call(kickoff,"IsPlayLive")
 emit("kickoff frozen="..(frozenOk and fmt(frozen) or "unavailable").." | live="..(liveOk and fmt(live) or "unavailable"))
 for _,action in ipairs({"Dribble","Tackle","Kick","Pass","RainbowFlick","Sprint","Request"}) do
  local available,aok=call(controls,"IsAvailable",action)
  local remaining,rok=call(controls,"GetCooldownRemaining",action)
  emit("control "..action.." | available="..(aok and fmt(available) or "?").." | cooldown="..(rok and fmt(remaining) or "?"))
 end
 emit("\n[BALL]")
 local id=call(renderer,"GetMatchBallId")
 local owner=call(renderer,"GetOwnedUserId")
 for _,name in ipairs({"GetMatchBallId","GetOwnedUserId","GetMainMatchOwnerUserId","GetMainMatchPosition","GetPosition","GetTargetPosition","GetTargetVelocity","IsMainMatchHidden"}) do
  local result,ok=call(renderer,name)
  emit(name.."="..(ok and fmt(result) or "unavailable"))
 end
 local movement,ok=call(renderer,"GetAuthoritativeMovementState")
 if id~=nil then local byId,byOk=call(renderer,"GetAuthoritativeMovementStateById",id);if byOk then movement,ok=byId,byOk end end
 if ok and type(movement)=="table" then
  local keys={};for k,v in pairs(movement) do if type(k)=="string" and (type(v)~="table") then table.insert(keys,k) end end;table.sort(keys)
  for _,k in ipairs(keys) do emit("state."..k.."="..fmt(movement[k])) end
 end
 if type(owner)=="number" and owner~=0 then
  local actor,found=call(actors,"GetByUserId",owner)
  emit("actor lookup="..(found and fmt(actor) or "unavailable"))
  if found and actor then
   local model,got=call(actors,"GetCharacter",actor)
   if got and typeof(model)=="Instance" then actorInfo(model,"resolved owner",teams,settings) end
   local team,teamOk=call(teams,"GetActorTeamName",actor)
   emit("resolved owner team="..(teamOk and fmt(team) or "unknown"))
  end
 end
 emit("\n[GOALS]")
 local map=Workspace:FindFirstChild("Map")
 local data=map and map:FindFirstChild("Data")
 for _,side in ipairs({"Team1","Team2"}) do
  local parent=data and data:FindFirstChild(side)
  local goal=parent and parent:FindFirstChild("Goal")
  if goal then
   local pos,size
   if goal:IsA("BasePart") then pos,size=goal.Position,goal.Size
   elseif goal:IsA("Model") then local cf,s=goal:GetBoundingBox();pos,size=cf.Position,s end
   emit(side.." goal="..fmt(pos).." size="..fmt(size).." attrs="..attrs(goal))
  else emit(side.." goal unavailable") end
 end
 emit("\n[PLAYERS]")
 for _,other in ipairs(Players:GetPlayers()) do
  emit("player "..other.Name.." id="..tostring(other.UserId).." attrs="..attrs(other))
  if other.Character then actorInfo(other.Character,"  character",teams,settings) end
 end
 emit("\n[AI CHARACTERS: max 40]")
 local count=0
 for _,obj in ipairs(Workspace:GetDescendants()) do
  if obj:IsA("Humanoid") and obj.Health>0 then
   local model=obj.Parent
   if model and model:IsA("Model") and model:FindFirstChild("HumanoidRootPart") and not Players:GetPlayerFromCharacter(model) then
    count+=1
    if count<=40 then actorInfo(model,"AI "..model:GetFullName(),teams,settings) end
   end
  end
 end
 emit("AI count="..tostring(count))
 for _,path in ipairs({"Modules.Characters.Actors","Client.Gameplay.ActorTeams","Client.Gameplay.Ball.Renderer","Client.Gameplay.KickoffFreeze","Client.Gameplay.Player.GoalkeeperRole","Modules.Gameplay.MatchSettings","Modules.Gameplay.GoalkeeperPositioning","Modules.Gameplay.Controls","Client.Gameplay.Actions.SlideTackleInput","Modules.Actions.SlideTackle","Client.Gameplay.Actions.Dodge","Modules.Actions.Dodge","Client.Gameplay.Actions.Shoot","Client.Gameplay.Actions.Pass","Client.Gameplay.Actions.CallForPass"}) do moduleSummary(path) end
 emit("\n=== END SCAN ===")
 return table.concat(output,"\n")
end
local gui=Instance.new("ScreenGui")
gui.Name="IllegalMatchScan"
gui.ResetOnSpawn=false
gui.Parent=player:WaitForChild("PlayerGui")
local frame=Instance.new("Frame")
frame.Size=UDim2.new(0.76,0,0.72,0);frame.Position=UDim2.new(0.12,0,0.14,0)
frame.BackgroundColor3=Color3.fromRGB(23,27,37);frame.BorderSizePixel=0;frame.Parent=gui
local title=Instance.new("TextLabel")
title.Size=UDim2.new(1,-20,0,36);title.Position=UDim2.fromOffset(10,4);title.BackgroundTransparency=1
title.Text="MATCH SCAN • run during an active match";title.TextColor3=Color3.new(1,1,1);title.TextSize=17;title.Font=Enum.Font.GothamBold;title.Parent=frame
local box=Instance.new("TextBox")
box.Size=UDim2.new(1,-20,1,-100);box.Position=UDim2.fromOffset(10,44);box.MultiLine=true;box.ClearTextOnFocus=false
box.TextEditable=false;box.TextXAlignment=Enum.TextXAlignment.Left;box.TextYAlignment=Enum.TextYAlignment.Top
box.TextSize=12;box.Font=Enum.Font.Code;box.TextColor3=Color3.fromRGB(230,236,247);box.BackgroundColor3=Color3.fromRGB(14,18,26);box.Parent=frame
local function button(label,x)
 local b=Instance.new("TextButton");b.Size=UDim2.new(0.31,0,0,36);b.Position=UDim2.new(x,0,1,-46)
 b.Text=label;b.TextSize=14;b.Font=Enum.Font.GothamBold;b.TextColor3=Color3.new(1,1,1);b.BackgroundColor3=Color3.fromRGB(52,65,88);b.Parent=frame;return b
end
local refresh=button("REFRESH",0.02)
local copy=button("COPY REPORT",0.345)
local close=button("CLOSE",0.67)
local function run()
 box.Text="Scanning..."
 task.spawn(function()
  local ok,result=pcall(buildReport)
  box.Text=ok and result or ("Scan failed: "..tostring(result))
 end)
end
refresh.Activated:Connect(run)
copy.Activated:Connect(function()
 if type(setclipboard)=="function" then
  local ok=pcall(setclipboard,box.Text)
  copy.Text=ok and "COPIED" or "COPY FAILED"
 else copy.Text="SELECT TEXT TO COPY";box.TextEditable=true;box:CaptureFocus() end
end)
close.Activated:Connect(function() gui:Destroy() end)
run()

