"""Runs the mod in build/ in a simple model (needs lupa). Shows only part of it. Check looks and real behavior in the game."""
import sys
from pathlib import Path
from lupa.lua54 import LuaRuntime
sys.stdout.reconfigure(encoding="utf-8", errors="replace")
MOD = Path(__file__).resolve().parent.parent / "build" / "demon-followers"
L = LuaRuntime()
g = L.globals()
g.R = lambda n: (MOD / (n + ".lua")).read_text(encoding="utf-8")
L.execute(r'''
LANGUAGE='ja' FAULTY=false TEXTS={}
LOG={} KEY=nil MAP=62 BATTLE=false PARTY={5,255,255} CAMP=false VIEW=nil QUALITY=5 BREAK=false
P={X=0,Y=0,Z=41} ACT={} N=0 MADE=0 HOOK={} WAIT={} UI={} EYE={X=-5000,Y=0,Z=0} WALL=false
local function V(v) return {X=v.X,Y=v.Y,Z=v.Z} end
local function hook(n) return {on=function(w,f) HOOK[n]=f end} end
-- In place of yayoi-mcm. Tells ON, LOOKING, PICK and SHAPE as if they were changed on the screen
local TOLD ME="makiyayoi.demon-followers"
local function MCM(id) assert(id=="makiyayoi.yayoi-mcm") return {send=function(c,m) assert(m.from==ME) if c=="makiyayoi.demon-nicknames" then ASKED[#ASKED+1]=m return end assert(c=="makiyayoi.field-free-camera") MAIL[#MAIL+1]=m end,message={on=function(_,f) HEAR[#HEAR+1]=f end},changed={on=function(_,f) CHANGED=f end},viewing={on=function(_,f) VIEWING=f end},
 register=function(i,t) assert(i==ME) REG=t local o={enabled=ON,formation=SHAPE,talk=TALK,distance=SPREAD,resume=RESUME,effects=EFFECTS} for _,x in ipairs(t.items) do if x.page then assert(x.default==100 and not x.value and not x.store) o[x.name]=KEPT[x.name] or 100 end end return o end} end
HEAR={} ASKED={} function MESSAGE(e) for _,f in ipairs(HEAR) do f(e) end end
MAIL={} function tell_us(event,action,to) MESSAGE({arguments={"makiyayoi.field-free-camera",{event=event,to=to or ME,action=action}}}) end      -- the messages of the free camera
KEPT={}                             -- the sizes that yayoi-mcm remembers for each save
function set(k,v) if k:find("^size_") then KEPT[k]=v~=100 and v or nil end CHANGED({arguments={ME,k,v}}) end
local function tell() if not REG then return end
 if TOLD[1]~=ON then set("enabled",ON) end if TOLD[2]~=SHAPE then set("formation",SHAPE) end
 if TOLD[3]~=LOOKING or TOLD[4]~=PICK then VIEWING({arguments=LOOKING and {ME,PICK~=0 and "size_"..PICK or "",'sizes'} or {"","",""}}) end
 TOLD={ON,SHAPE,LOOKING,PICK} end
infinifusion={null="NULL",log=function(...) local t={...} for i=1,#t do t[i]=tostring(t[i]) end LOG[#LOG+1]=table.concat(t," ") end,
 tick={on=function(f) TICK=f end},every=function(_,f) EVERY=f end,mod=MCM,
 save={get=function(k) return S[k] end,set=function(k,v) S[k]=v end,loaded={on=function(f) LOADED=f end}}}
EFFECTS=true TALK=false SPREAD=100 RESUME=4.8 S={} ON=true LOOKING=false PICK=0 SHAPE='column' IGNORE=false
smtvv={devil_data={GetDevilName=function(i) return 'N'..i end},map_data={GetMapID=function() return MAP end},external_reference={BPL_IsBattleExcuting=function() return BATTLE end},camp={IsCampOpen=function() return CAMP end},
 event_script=function(d) SCRIPT=d end,battle={finish={on=function(_,f) FINISH=f end}},common={GetMapCommon=function() return "common" end},
 game_data={GetMoonAge=function() return MOON end},
 party_data={GetPlayerHP=function() return HP end,GetPlayerAbilityDataByAbilityName=function() return 100 end,GetNkmBattleUnitList=function() return PARTY end,GetNkmData=function(i) return {m_Id=IDS[i]} end},
 devil_asset_table={GetDevilAssetClassData=function(i) return "/Game/Dev"..i.."_C" end},
 save_load={Save=hook("Save"),SaveAsync=hook("SaveAsync")},navi_devil={SetVisibilityNaviDevil=hook("Vis"),}}
MOON="E_MOON_AGE_3_8" HP=100 LOCK=false WINDOW=nil BASE=nil PROPS={} BEGUN=0 FACE=0
SLOPE=0 MESHZ=-40 IDS={[5]=58,[6]=44,[7]=1042,[8]=75}
local C={}
function C.K2_GetPawn() return "pawn" end
function C.GetViewTarget() return VIEW or "pawn" end
function C.ActorHasTag(o,t) return o=="free camera" and t=="FieldFreeCamera" end      -- the camera of the mod Field Free Camera
function C.WasInputKeyJustPressed(_,k) return k==KEY end
function C.IsProjectActionInputIgnored() return IGNORE end C.IsProjectMoveInputIgnored=C.IsProjectActionInputIgnored
LEYLINES={} LEY={} FADE="E_UI_FADE_STATE::0" function C.GetFadeState(o) assert(o=="/Script/Project.Default__UIFade") return assert(FADE,"no fade") end
function leyline(x) LEYLINES[#LEYLINES+1]="ley"..x LEY["ley"..x]={X=x,Y=0,Z=0} end
function C.K2_GetActorLocation(o) if LEY[o] then return LEY[o] end if o=="pawn" then return V(P) end return V(assert(ACT[o],"no such object").at) end
function C.K2_GetActorRotation() return {Yaw=0,Pitch=0,Roll=0} end
function C.GetActorForwardVector(o) local a=o=="pawn" and math.rad(FACE) or 0 return {X=math.cos(a),Y=math.sin(a),Z=0} end
-- The game's parts for a talk. The script begins with the row in Step, right after Update was called
function C.BPI_GetCommonWindowCtrl() return "window",true end function C.IActionWindowIsActive() return WINDOW~=nil end
function C.IActionWindowOpenByLabel(_,p,a,l) WINDOW=l end function C.IActionWindowClose() WINDOW=nil end function C.PlaySystemSE() end
function C.BPI_CheckAActionLock() return LOCK end
function C.SetDataTable(o,t) PROPS.table=t end function C.SetMessage(o,t) PROPS.texts=t end
function C.GetMessageIdByLabel(o,l) assert(o==MESSAGES) for _,m in ipairs(TEXTS) do if m.MessageLabel==l then return m.MessageID end end return -1 end
function C.StartScript(o) assert(PROPS.texts==MESSAGES and #TEXTS>0 and o==BASE and PROPS.table and PROPS.texts and PROPS.UseFacingAngle==false) BEGUN=BEGUN+1 IGNORE=true VIEW="focus" PROPS.EventScript="runner" PROPS.Step=0 HOOKS.Update({self="runner"}) end
function over() PROPS.EventScript=nil IGNORE=false VIEW=nil end
function C.EndScript() over() end
function C.BI_LookAt(o,m,n) assert((m=="mesh:pawn" and n=="Gaze_Target") or (m==nil and n=="None")) ACT[o].gaze=m end function C.BI_SetLimitLookAtRange() end
HOOKS={} function C.GetActorRightVector() return {X=0,Y=1,Z=0} end
-- Bones { name, front, right, up } (at size 1.0). SKEL has the bones of each demon
local MAN={{"root",0,0,0},{"b_pelvis",0,0,90},{"b_spine",0,0,120},{"b_head",0,0,150},{"b_l_hand",0,-60,100},{"b_r_hand",0,60,100},{"b_l_foot",0,-10,0},{"lookat_position",900,0,900}}
SKEL={}
local function bones(o) return SKEL[tonumber(ACT[o:match("^mesh:(.*)")].class:match("%d+"))] or MAN end
function C.GetNumBones(o) return #bones(o) end function C.GetBoneName(o,i) return bones(o)[i+1][1] end
function C.GetSocketLocation(o,n) if n=="EFF_Null" then return C.K2_GetComponentLocation(o) end local s=ACT[o:match("^mesh:(.*)")].scale local b=C.K2_GetComponentLocation(o) for _,x in ipairs(bones(o)) do if x[1]==n then return {X=b.X+x[2]*s,Y=b.Y+x[3]*s,Z=b.Z+x[4]*s} end end error(n) end
function C.GetImportedBounds(o) return {Origin={X=0,Y=0,Z=250},BoxExtent={X=70,Y=70,Z=270}} end
function C.K2_GetComponentLocation(o) local m=o:match("^mesh:(.*)") if m then local v=V(ACT[m] and ACT[m].at or P) v.Z=v.Z+MESHZ*(ACT[m] and ACT[m].scale or 1) return v end return C.K2_GetActorLocation(o:match("^cap:(.*)")) end
function C.GetScaledCapsuleHalfHeight(o) return o=="cap:pawn" and 100 or 60 end
function C.GetScaledCapsuleRadius() return 40 end
function C.K2_GetComponentsByClass(o,c) return {"/x:"..o..".Move"} end
function C.SetComponentTickEnabled(o,v) assert(v==false) STOPPED=true end
function C.GetController() return nil end
function C.GetComponentByClass(o) return "player:"..o end
function C.SetActorEnableCollision(o,v) if o==BASE then return end ACT[o].collide=v end
function C.SetActorScale3D(o,v) ACT[o].scale=v.X end
function C.GetActorScale3D(o) if o=="pawn" then return {X=1} end return {X=ACT[o].scale,Y=1,Z=1} end
function C.SetRelativeScale3D(o,v) ACT[o:match("^mesh:(.*)")].mesh=v.X end
function C.GetActorBounds(o) if o=="pawn" then return V(P),{X=1,Y=1,Z=90} end return {X=0,Y=0,Z=0},{X=50,Y=50,Z=100*ACT[o].scale} end
-- The motions of a demon { [motion] = { first, loop } }. QUEUED: a motion that ends by itself lets the next one wait
TABLES={} local PLAIN={IDLE01={nil,"idle"},RUN={nil,"run"}}
local function table_of(o) return TABLES[tonumber(ACT[o:gsub("^player:","")].class:match("%d+"))] or PLAIN end
function C.HasValidMotion(o,m) return table_of(o)[m]~=nil end
function C.GetPlayLength(a) return assert(({attack=2,skill=3,hit=1,idle2=2.5,yes=1.5})[a],a) end
function C.InitMotionQueue(o) ACT[o:gsub("^player:","")].queue=nil end
function C.ForceProgressCurrentAnim(o) local a=ACT[o:gsub("^player:","")] if a.queue then a.playing,a.queue,a.age=a.queue,nil,0 end end
function C.GetCurrentMotionID(o) return "E_CHARA_MOTION_ID::"..ACT[o:gsub("^player:","")].playing end
function C.StopMotion(o) ACT[o].playing,ACT[o].queue,ACT[o].motion="NONE",nil,"NONE" HALTED=(HALTED or 0)+1 end
function animate() for k,a in pairs(ACT) do local t=a.playing and table_of(k)[a.playing] a.age=(a.age or 0)+1/60
 if t and t[1] and a.age>=C.GetPlayLength(t[1]) then if a.queue then a.playing,a.queue,a.age=a.queue,nil,0 else a.stuck=true end end end end
function C.IsSameMotion(o,m) return ACT[o].motion==m end
function C.PlayMotion(o,m) if BREAK then error("boom") end local a=ACT[o] a.motion=m a.walk=nil PLAYED=(PLAYED or 0)+1
 local t=a.playing and table_of(o)[a.playing] if t and t[1] and a.age<C.GetPlayLength(t[1]) then a.queue=m else a.playing,a.age,a.queue=m,0,nil end end
function C.SetPlayRate(o,r) RATE=r end
-- The guests of the story: their walk is played by its path and is not the motion that the game knows of
GUESTS={[1157]="npc607_chaoko",[1151]="npc609_tomoo",[1161]="npc651_demi_fiend"} WALKED=0
function skin(o) local g=GUESTS[tonumber(ACT[o:match("^mesh:(.*)")].class:match("%d+"))] if not g then return "/Game/Design/Character/Devil/dev058/Mesh/SK_dev058.SK_dev058" end
 local n=g:match("^npc%d+") return "/Game/Design/Character/NPC/"..g.."/Mesh/SK_"..n..".SK_"..n end
function C.EventPlayMotion(o,path,loop,blend,from) assert(loop==true and from==0) WALKED=WALKED+1 RATE=1 ACT[o].walk=path ACT[o].playing=nil ACT[o].queue=nil end
-- The fading (gone: 0 = there, 1 = not to be seen) and the effects: SHOWN has { name, place, size, speed, when }
SHOWN={} SOUNDS={} KIND={} NOFADE=false
function C.SetScalarParam(o,names,v) if NOFADE then error("no such function") end assert(names[1]=="[S] State_Dead" and v>=0 and v<=1) assert(ACT[o],"no such object").gone=v end
function effect(n) local c,x=0 for _,e in ipairs(SHOWN) do if e.name:find(n) then c=c+1 x=x or e end end return c,x end
function seen_well() for _,a in pairs(ACT) do if a.hidden or (a.gone or 0)~=0 then return false end end return true end
function C.SetActorHiddenInGame(o,v) ACT[o].hidden=v end
function C.K2_SetActorLocationAndRotation(o,at,rot) assert(at.X==at.X) ACT[o].at=V(at) ACT[o].yaw=rot.Yaw end
function C.K2_DestroyActor(o) if o==BASE then BASE=nil return end assert(ACT[o],"no such object") ACT[o]=nil end
function C.GetCameraLocation() return EYE end function C.GetCameraRotation() return {Yaw=0} end
function C.GetScreenResolution() return {X=1920,Y=1080} end
unreal={atom_statics={SpawnSound2D=function(p) SOUNDS[#SOUNDS+1]=p end},internationalization={GetCurrentLanguage=function() return LANGUAGE end},gameplay_statics={GetPlayerController=function() return "pc" end,IsGamePaused=function() return false end,GetPlayerCameraManager=function() return "cam" end,
  SpawnObject=function(c,o) assert(c=="/Script/Project.ScriptMessageAsset" and o==BASE) SPAWNED=(SPAWNED or 0)+1 MESSAGES="texts"..SPAWNED TEXTS={} return MESSAGES end,
  SpawnEmitterAtLocation=function(p,at,_,size) SHOWN[#SHOWN+1]={name=p,at=at,size=size.X,when=T} return SHOWN[#SHOWN] end,
  GetAllActorsOfClass=function(c) if c:find("Ryuketsu") then return LEYLINES end local o={} for k in pairs(ACT) do o[#o+1]=k end return o end,
  GetAllActorsWithTag=function(t) local o={} for k,a in pairs(ACT) do if a.tag==t then o[#o+1]=k end end return o end,
  BeginDeferredActorSpawnFromClass=function(c,t,h) assert(h=="AlwaysSpawn") for k in pairs(t.Translation) do assert(k=='X' or k=='Y' or k=='Z',"there is no "..k) end if c:find("EventScriptBase") then assert(not BASE) BASE="base" PROPS={} return BASE end N=N+1 local k="a"..N ACT[k]={mesh=1,scale=t.Scale3D.X,at=V(t.Translation),collide=true,class=c} return k end,
  FinishSpawningActor=function(k) if k==BASE then return k end MADE=MADE+1 return k end},
 class=function(p) return setmetatable({},{__index=function(_,k) if k=="Get" then return function() return p end end return {on=function(_,f) HOOKS[k]=f end} end}) end,
 data_table_library={GetDataTableRowNames=function() local o={"NewRow","NewRow_8"} for i,c in ipairs(SCRIPT.commands) do o[#o+1]="me_1a2b_"..(c.label or "#"..i) end return o end},
 system={SetFloatPropertyByName=function(o,k,v) assert(k=="CustomTimeDilation") o.speed=v end,SetBoolPropertyByName=function(o,k,v) PROPS[k]=v end,SetIntPropertyByName=function(o,k,v) assert(o=="runner") PROPS[k]=v end,LoadAsset_Blocking=function(p) return p~=ABSENT and p or nil end,LoadClassAsset_Blocking=function(c) return c end,LineTraceSingle=function(a,b) if a.Z==b.Z then return WALL or (AISLE and math.abs(b.Y)>AISLE) or (AHEAD and b.X>AHEAD) or false,{Location=b} end local g=b.X*SLOPE return not (CLIFF and b.Y>CLIFF) and a.Z>=g and b.Z<=g,{Location={X=b.X,Y=b.Y,Z=g}} end},
 widget=function(d) local w={d=d} UI[#UI+1]=w function w:replace(x) self.d=x end return w end,
 object=setmetatable({get=function(o,n) if n=="SkeletalMesh" then return skin(o) end if n=="MotionTable" then return o end if n:find("^Map%[") then local m,w=n:match("%[(.-)%]%.Animation(%a+)") return table_of(o)[m][w=="Default" and 1 or 2] or "NULL" end if o==MESSAGES then assert(n=="Messages" and BASE,"no such object") return TEXTS end if o=="runner" then return "base" elseif o=="base" then assert(BASE,"no such object") return PROPS[n] end if n=="Mesh" and o=="pawn" then return "mesh:pawn" end if n=="SkeletalMesh" then return "asset" end if n=="Mesh" then return "mesh:"..o elseif n=="m_SpawnPerformance" then return KIND[tonumber((ACT[o] and ACT[o].class or o):match("%d+"))] or error("none") elseif n=="CharaParam" then return "param:"..o elseif n=="RelativeScale3D" then return {X=(ACT[o:match("^mesh:(.*)")] or {mesh=1}).mesh} elseif n:find("^m_") then return 1 end assert(n=="CapsuleComponent") return "cap:"..o end,
  call=function(o,f,...) if f:find("Quality$") or f:find("Level$") then return QUALITY end if f:find("^Is.*Enabled$") or f=="GetFullscreenMode" or f=="GetFrameRateLimit" then return 1 end return assert(C[f],f)(o,...) end},
 {__call=function(_,d) assert(d.persistent and d.restore==false)
  WAIT[#WAIT+1]=function() if d.object:find("^texts") then if FAULTY or d.object~=MESSAGES then return end TEXTS=d.set.Messages return end if d.set.ActorList and d.object==BASE then PROPS.ActorList=d.set.ActorList elseif d.set.Tags then if ACT[d.object] then ACT[d.object].tag=d.set.Tags[1] end end end
  return {remove=function() end,state=function() return "Waiting" end} end})}
function frame() tell() TICK({seconds=1/60}) local w=WAIT WAIT={} for _,f in ipairs(w) do f() end animate() T=(T or 0)+1 if T%60==0 then EVERY() end end
function frames(n) for _=1,n do frame() end end
function walk(n,dx,dy,dz) for _=1,n do P.X=P.X+dx P.Y=P.Y+(dy or 0) P.Z=P.Z+(dz or 0) frame() end end
function one() local k,n=nil,0 for a in pairs(ACT) do k=a n=n+1 end return n==1 and ACT[k] or nil,n end
function nth(id) for _,a in pairs(ACT) do if a.class=="/Game/Dev"..id.."_C" then return a end end end
function sole(a) return a.at.Z+MESHZ*a.scale end      -- height of the feet of the figure
function has(s) for _,l in ipairs(LOG) do if l:find(s,1,true) then return true end end return false end
function sizes() local o={} for _,x in pairs(REG.items) do if x.page then o[#o+1]=x end end return o end
function boot() REG=nil TOLD={} LOADEDMOD={} LOG={} UI={} T=0
 function require(n) if LOADEDMOD[n]==nil then LOADEDMOD[n]=assert(load(R(n),n))() end return LOADEDMOD[n] end
 assert(load(R("main"),"main"))() end
''')
bad = 0
def ok(name, code):
    global bad
    good = bool(L.eval(code))
    bad += not good
    print("OK  " if good else "NG  ", name)
run = L.execute
run("ON=false boot() frames(90)")
ok("While Enabled is off, nothing appears and nothing is written", "MADE==0 and next(S)==nil and next(KEPT)==nil")
run("ON=true frames(120)")
ok("On: the first demon appears. Its collision and movement are off", "one() and one().class=='/Game/Dev58_C' and one().collide==false and STOPPED and one().tag=='DemonFollowers'")
ok("It stands behind the hero with its feet on the ground", "one().at.X< -100 and math.abs(sole(one()))<0.1")
run("walk(120,10)")
ok("Straight ahead: it follows, runs and looks forward", "P.X-one().at.X>150 and P.X-one().at.X<350 and one().motion=='RUN' and math.abs(one().yaw)<1")
run("walk(20,0,10)")
ok("Around a corner: it takes no short cut and stays on the path of the hero", "math.abs(one().at.X-P.X)<1 or math.abs(one().at.Y)<1")
run("walk(100,0,10) frames(120)")
ok("When you stop, it stops at a distance and idles", "math.abs(P.Y-one().at.Y-170)<5 and one().motion=='IDLE01' and math.abs(one().yaw-90)<2")
run("walk(60,0,10) walk(20,0,10,15) walk(20,0,10,-15) hi=0 for _=1,60 do P.Y=P.Y+10 frame() hi=math.max(hi,one().at.Z) end")
ok("It follows the path of a jump too", "hi>120")
run("P.X=P.X+50000 frame()")
ok("Traporter: it appears close to you again, still only one", "one() and math.abs(P.X-one().at.X)<250")
for name, a, b in (("Menu", "CAMP=true", "CAMP=false"), ("View of a talk", "VIEW='talk'", "VIEW=nil"), ("Another screen", "IGNORE=true", "IGNORE=false")):
    run(a + " frames(3)")
    ok(name + ": hidden meanwhile", "one().hidden")
    run(b + " frames(3)")
    ok(name + ": back afterwards", "one().hidden==false")
run("BATTLE=true frames(3)")
ok("It disappears in battle", "select(2,one())==0")
run("BATTLE=false frames(90)")
ok("It comes back after the battle", "one()")
run("PARTY={255,6,255} frames(120)")
ok("When the party changes, the first demon takes over (empty places are skipped)", "one() and one().class=='/Game/Dev44_C'")
run("PARTY={255,255,255} frames(120)")
ok("Without demons nothing appears", "select(2,one())==0 and #sizes()==0")
run("PARTY={7,255,255} frames(120)")
ok("Added demons (numbers not in the table) appear too", "one() and one().class=='/Game/Dev1042_C'")
run("EYE=one().at frames(2)")
ok("It hides when too close to the camera", "one().hidden")
run("EYE={X=-5000,Y=0,Z=0} frames(2) LOADED({start='load'})")
ok("It disappears on loading", "select(2,one())==0")
run("frames(120) boot() ON=false frames(2)")
ok("No old demon stays when the mod is reloaded", "select(2,one())==0 and has('left from before: 1')")
run("WALL=true ON=true frames(120)")
ok("It appears next to a wall too", "one()")
run("WALL=false ON=false frames(2) BREAK=true made=MADE ON=true frames(150) BREAK=false")
ok("A demon that fails while appearing is removed and not tried again", "select(2,one())==0 and has('cannot show demon 1042') and MADE-made==1")
# size
run("PARTY={8,6,5} ACT={} P={X=0,Y=0,Z=41} boot() frames(150)")
ok("The rows for the menu: names and 100% in the order of the party. ", "#sizes()==3 and sizes()[1].title=='N75' and sizes()[2].name=='size_44' and sizes()[3].default==100")
for percent in (150, 70, 10, 500):
    run(f"set('size_44',{percent}) frames(5)")
    ok(f"Only one at {percent}%: the others stay the same, the feet stay on the ground", f"math.abs(nth(44).scale-{percent / 100})<1e-6 and nth(75).scale==1 and nth(58).scale==1 and math.abs(sole(nth(44)))<0.1")
run("nth(44).scale=0.3 MESHZ=-60 frames(70)")
ok("When the game changes size or position later, it is corrected within about a second", "nth(44).scale==5 and math.abs(sole(nth(44)))<0.1")
run("MESHZ=-40 frames(150)")
run("S={} ACT={} boot() LOADED({start='load'}) frames(150)")
ok("After a restart it has the size that yayoi-mcm remembers", "nth(44).scale==5 and nth(75).scale==1 and next(S)==nil")
run("set('size_44',100) frames(5)")
ok("It can go back to 100%", "nth(44).scale==1")
run("made=MADE small=nil PARTY={8,7,5} for _=1,70 do frame() local a=nth(1042) if a and a.scale==1 then small=true end end")
ok("A demon that joins later has its size from the start", "nth(1042).scale==1 and MADE==made+1")
# the limit at 100%
run(r"""
local function giant(high,half,extra) local t={{"root",0,0,0},{"b_pelvis",0,0,high/2},{"b_spine",0,0,high/2},{"b_l_foot",0,0,0},{"b_r_foot",0,0,0},{"b_l_wing",0,-half,high/2},{"b_r_wing",0,half,high/2},{"b_head",0,0,high}} for _,x in ipairs(extra or {}) do t[#t+1]=x end return t end
SKEL={[75]=giant(520,100),[44]=giant(200,350),[58]=giant(200,80,{{"ground_f",5000,0,0},{"lookat_direction01",0,0,3000},{"move",0,0,2000}})}
KEPT={} S={} ACT={} PARTY={8,6,5} P={X=0,Y=0,Z=41} boot() frames(150)""")
ok("Limit: 100% is the size at which tall demons fit 260 cm and wide ones 350 cm", "math.abs(nth(75).scale-0.5)<1e-6 and math.abs(nth(44).scale-0.5)<1e-6")
ok("Limit: marker bones do not count. Demons below the limit stay as they are", "nth(58).scale==1")
ok("Limit: the feet stay on the ground", "math.abs(sole(nth(75)))<0.1 and math.abs(sole(nth(44)))<0.1")
run("set('size_75',200) frames(5)")
ok("Limit: a higher % gives the original size and more", "math.abs(nth(75).scale-1)<1e-6 and math.abs(sole(nth(75)))<0.1")
run("nth(75).scale=0.3 frames(70)")
ok("Limit: it is corrected when the game changes the size", "math.abs(nth(75).scale-1)<1e-6")
run("KEPT={size_75=150} ACT={} boot() frames(150)")
ok("Limit: the % still counts after appearing again", "math.abs(nth(75).scale-0.75)<1e-6")
run("SKEL={[75]={{'root',0,0,0},{'b_body',0,0,50}}} KEPT={} ACT={} boot() frames(150)")
ok("Limit: a demon with almost no bones is measured by its model", "math.abs(nth(75).scale-0.5)<1e-6")
run("SKEL={}")
# while looking at the settings screen
run("KEPT={} S={} ACT={} P={X=0,Y=0,Z=41} boot() frames(150) IGNORE=true LOOKING=true frames(10)")
ok("It does not hide while the menu shows this mod", "not nth(75).hidden and not nth(44).hidden")
run("PICK=44 frames(10)")
ok("Only the selected demon stands to the right of the hero, facing the camera", "not nth(44).hidden and nth(75).hidden and nth(58).hidden and nth(44).at.Y>80 and math.abs(math.abs(nth(44).yaw)-180)<1 and math.abs(sole(nth(44)))<0.1")
run("set('size_44',200) frames(5)")
ok("Its size changes on the spot", "nth(44).scale==2 and math.abs(sole(nth(44)))<0.1")
run("PICK=0 LOOKING=false frames(3)")
ok("It hides when the menu shows another mod", "nth(44).hidden and nth(75).hidden")
run("LOOKING=false IGNORE=false frames(120)")
ok("After closing, the usual order comes back", "not nth(44).hidden and nth(75).at.X>nth(44).at.X and math.abs(nth(44).at.Y)<1")
# slopes and jumps
run("KEPT={} S={} PARTY={5,255,255} ACT={} boot() SLOPE=0.5 P={X=0,Y=0,Z=41} frames(120) walk(200,6,0,3) frames(60)")
ok("Slope: the feet are on the slope", "math.abs(sole(one())-one().at.X*0.5)<1")
run("SLOPE=0 P={X=0,Y=0,Z=41} ON=false ACT={} boot() frames(70) n0=MADE ON=true for i=1,26 do P.Z=P.Z+8 frame() end up=MADE-n0 P.Z=41 frames(40)")
ok("Turned on during a jump, it appears at the right height after landing", "up==0 and one() and math.abs(sole(one()))<0.1")
# three demons
run("PARTY={8,6,5} ACT={} boot() frames(150)")
ok("3 demons: they line up behind in order, with space between them", "select(2,one())==3 and P.X-nth(75).at.X>100 and nth(75).at.X-nth(44).at.X>100 and nth(44).at.X-nth(58).at.X>100")
run("walk(200,10) frames(120)")
ok("3 demons: the order stays after walking", "nth(75).at.X-nth(44).at.X>100 and nth(44).at.X-nth(58).at.X>100 and not nth(58).hidden")
run("made=MADE PARTY={5,6,8} frames(70) walk(200,10) frames(120)")
ok("New order: they change places without appearing again", "MADE==made and select(2,one())==3 and nth(58).at.X-nth(44).at.X>100 and nth(44).at.X-nth(75).at.X>100")
run("PARTY={5,7,8} frames(120)")
ok("Replacing one: only that demon appears again", "MADE==made+1 and select(2,one())==3 and nth(1042) and not nth(44)")
run("PARTY={5,255,8} frames(120)")
ok("With one gone there are 2", "select(2,one())==2 and not nth(1042)")
run("BATTLE=true frames(5) BATTLE=false PARTY={8,6,5} frames(150) CAMP=true frames(3) PARTY={5,6,8} frames(70) CAMP=false frames(3)")
ok("After a battle all 3 come back, and a new order from the menu works at once", "select(2,one())==3 and has('party: 58 44 75')")
run("ON=false frames(3)")
ok("Off: all 3 disappear", "select(2,one())==0")
run("WALL=true ON=true frames(150)")
ok("Next to a wall: demons without a place are hidden (they do not overlap)", "select(2,one())==3 and nth(58).hidden and nth(44).hidden and nth(75).hidden")
run("WALL=false walk(120,10) frames(60)")
ok("All 3 appear once you walk", "not nth(58).hidden and not nth(44).hidden and not nth(75).hidden")
# Formations. First = 75, second = 44, third = 58. x is the distance in front of the hero, y to the right
run(r"""
function rel(id) local a=nth(id) return a.at.X-P.X,a.at.Y-P.Y end
function apart(k) local ids={75,44,58} for i=1,3 do for j=i+1,3 do local a,b=nth(ids[i]),nth(ids[j]) if a and b and math.sqrt((a.at.X-b.at.X)^2+(a.at.Y-b.at.Y)^2)<k then return false end end end return true end
function feet_ok() for _,a in pairs(ACT) do if math.abs(sole(a)-a.at.X*SLOPE)>1 then return false end end return true end
function form(n,party) SHAPE=n PARTY=party or {8,6,5} KEPT={} S={} ACT={} P={X=0,Y=0,Z=41} boot() frames(180) end
function fast(n,f) local m=0 for _=1,n do local b={} for k,a in pairs(ACT) do b[k]=a.at end f() for k,a in pairs(ACT) do m=math.max(m,60*math.sqrt((a.at.X-b[k].X)^2+(a.at.Y-b[k].Y)^2)) end end return m end
SHAPES={
 column=function() local a,ay=rel(75) local b,by=rel(44) local c,cy=rel(58) return a<-100 and b<a-80 and c<b-80 and math.abs(ay)+math.abs(by)+math.abs(cy)<3 end,
 fan=function() local a,ay=rel(75) local b,by=rel(44) local c,cy=rel(58) return a<-100 and ay<-50 and b<a and math.abs(by)<3 and c<-100 and cy>50 end,
 flank=function() local a,ay=rel(75) local b,by=rel(44) local c,cy=rel(58) return math.abs(a)<60 and ay<-80 and math.abs(b)<60 and by>80 and c<-120 and math.abs(cy)<3 end,
 vanguard=function() local a,ay=rel(75) local b,by=rel(44) local c,cy=rel(58) return a>80 and ay<-80 and b>80 and by>80 and c<-120 and math.abs(cy)<3 end}
""")
for shape in ("column", "fan", "flank", "vanguard"):
    run(f"form('{shape}')")
    ok(f"{shape}: they stand in their places without overlapping", f"SHAPES.{shape}() and apart(95) and feet_ok()")
    run("walk(200,10)")
    ok(f"{shape}: the shape stays while running", f"SHAPES.{shape}() and apart(95)")
    run("frames(120)")
    ok(f"{shape}: the same shape after stopping", f"SHAPES.{shape}() and nth(75).motion=='IDLE01'")
    run("m=fast(60,function() frame() end) SPIN=true")
    ok(f"{shape}: they do not move while you stand still", "m<5")
    run("m=fast(120,function() P.X=P.X-6 frame() end) frames(120)")
    ok(f"{shape}: turning back does not swing them around ({L.eval('math.floor(m)')} cm/s)", "m<1700 and apart(80)")
    run("SLOPE=0.4 P.X=0 P.Z=41 frames(90) walk(200,6,0,2.4) frames(90)")
    ok(f"{shape}: the feet are on the ground on a slope too", f"SHAPES.{shape}() and feet_ok()")
    run("SLOPE=0")
    run(f"form('{shape}') AISLE=70 walk(150,8) n=SHAPES.column() AISLE=nil walk(150,8) frames(60)")
    ok(f"{shape}: one line on a narrow path, the shape again where there is room", f"n and SHAPES.{shape}()")
    run(f"form('{shape}') CLIFF=60 walk(100,8) n=true for _=1,60 do frame() for _,a in pairs(ACT) do n=n and a.at.Y<60 end end walk(100,8) for _,a in pairs(ACT) do n=n and a.at.Y<60 end CLIFF=nil")
    ok(f"{shape}: they do not stand beyond a cliff", "n")
    run(f"KEPT={{}} form('{shape}') for _,i in ipairs{{75,44,58}} do set('size_'..i,400) end frames(200) walk(200,10) frames(150)")
    ok(f"{shape}: big demons do not overlap either", "apart(390) and feet_ok()")
run("form('fan',{5,6,255})")
ok("fan with 2: behind to the left and right, symmetric", "(function() local a,ay=rel(58) local b,by=rel(44) return a<-100 and math.abs(a-b)<1 and ay<-50 and math.abs(ay+by)<1 end)()")
run("form('fan',{5,255,255})")
ok("fan with 1: straight behind", "(function() local a,ay=rel(58) return a<-100 and math.abs(ay)<1 end)()")
run("form('vanguard') P.X=-700 frames(120) AHEAD=300 low=1e9 m=-1e9 for _=1,160 do P.X=math.min(250,P.X+6) frame() for _,a in pairs(ACT) do m=math.max(m,a.at.X) end end frames(60)")
ok("vanguard: before a wall ahead they form one line and do not enter it", "m<300 and SHAPES.column()")
run("AHEAD=nil form('column') SHAPE='vanguard' near=1e9 for _=1,180 do frame() for _,i in ipairs{75,44} do local x,y=rel(i) near=math.min(near,math.sqrt(x*x+y*y)) end end")
ok("column to vanguard: they go ahead without passing through the hero", "SHAPES.vanguard() and near>70")
run("SHAPE='column' near=1e9 for _=1,240 do frame() for _,i in ipairs{75,44} do local x,y=rel(i) near=math.min(near,math.sqrt(x*x+y*y)) end end")
ok("They do not pass through on the way back either", "SHAPES.column() and near>70")
run("SHAPE='nothing' frames(5)")
ok("An unknown formation is ignored", "SHAPES.column()")
# waiting: after the hero stopped, a few steps do not set them off
run(r"""
function spots() local o={} for k,a in pairs(ACT) do o[k]={X=a.at.X,Y=a.at.Y} end return o end
function moved(o) local m=0 for k,a in pairs(ACT) do m=math.max(m,math.sqrt((a.at.X-o[k].X)^2+(a.at.Y-o[k].Y)^2)) end return m end
function turned(id) local a=nth(id) return math.abs((math.deg(math.atan(P.Y-a.at.Y,P.X-a.at.X))-a.yaw+180)%360-180) end
function stride(n,dx,dy) local m=0 for _=1,n do local o=spots() walk(1,dx,dy) m=math.max(m,moved(o)*60) end return m end
""")
for shape in ("column", "fan", "flank", "vanguard"):
    run(f"form('{shape}') walk(150,10) frames(120) o=spots() walk(20,8) walk(20,0,8) walk(40,-8) walk(10,0,-8)")
    ok(f"{shape}: after stopping, they stay when you walk around nearby", "moved(o)<0.1 and nth(75).motion=='IDLE01' and nth(58).motion=='IDLE01'")
    run("frames(40)")
    ok(f"{shape}: while waiting, their eyes and bodies follow the hero", "nth(75).gaze=='mesh:pawn' and nth(44).gaze=='mesh:pawn' and turned(75)<22 and turned(44)<22 and turned(58)<22")
    for name, x, y in (("ahead", 10, 0), ("to the side", 0, 10), ("back", -10, 0)):
        run(f"form('{shape}') walk(150,10) frames(120) m=stride(45,{x},{y}) gone=nth(75).gaze==nil m=math.max(m,stride(150,{x},{y})) q=P frames(120) v={{}} for i,id in ipairs{{75,44,58}} do local a,b=rel(id) v[i]={{a,b}} end")
        d = "local fx,fy=%d,%d" % (x / 10, y / 10)
        ok(f"{shape}: {name}, going away makes them follow again in the same formation (at most {L.eval('math.floor(m)')} cm/s)",
           f"(function() {d} local function r(p) return p[1]*fx+p[2]*fy,-p[1]*fy+p[2]*fx end local a,ay=r(v[1]) local b,by=r(v[2]) local c,cy=r(v[3]) P={{X=0,Y=0,Z=41}} local keep=rel rel=function(i) if i==75 then return a,ay elseif i==44 then return b,by end return c,cy end local yes=SHAPES.{shape}() rel=keep P=q return yes and m<1500 and nth(75).gaze=='mesh:pawn' end)()")
run("form('column') walk(150,10) frames(120) X0=P.X m=0 for _=1,200 do local o=spots() walk(1,10) local v=moved(o)*60 last=last or 0 m=math.max(m,v-last) last=v end")
ok("After waiting, the speed does not jump (at most 200 cm/s more in each frame)", "m<200")
run("form('column') walk(150,10) frames(120) o=spots() walk(46,10) a=moved(o) walk(10,10) b=moved(o)")
ok("They wait until you are about 480 cm away", "a<0.1 and b>0.1")
run("form('column') walk(150,10) frames(120) o=spots() x=nth(75).at.X walk(60,-10) near=moved(o)")
ok("column: they wait when you walk back beside or through the line, even next to the last one", "near<0.1")
run("form('column') walk(150,10) frames(120) WALL=true walk(60,10) walk(100,10) WALL=false frames(120)")
ok("If the straight way back is blocked, they follow the path of the hero", "SHAPES.column()")
run("form('fan') walk(150,10) frames(100) o=spots() for i=1,40 do P.Z=41+80*math.sin(i/40*math.pi) frame() end frames(5)")
ok("A jump on the spot does not move the waiting demons", "moved(o)<0.1")
run("form('fan') walk(150,10) frames(100) SHAPE='flank' frames(150)")
ok("Another formation while they wait makes them line up again on the spot", "SHAPES.flank()")
run("SHAPE='flank' set('size_75',300) frames(150)")
ok("Another size while they wait makes nobody overlap", "apart(95)")
run("form('fan') walk(150,10) frames(100) VIEW='x' frames(20) VIEW=nil walk(10,8) o=spots() frames(30)")
ok("They still wait after another screen", "moved(o)<0.1 and not nth(75).hidden")
run("P.X=P.X+50000 frame()")
ok("Traporter while they wait: they appear close to you again", "math.abs(P.X-nth(75).at.X)<300")
# the two distances of the settings screen
ok("Settings: there are two distances, starting at 100% and 4.8 m", "REG.items[3].name=='distance' and REG.items[3].default==100 and REG.items[4].name=='resume' and REG.items[4].default==4.8")
run(r"""
function put_down() local o={} for _,i in ipairs{75,44,58} do local x,y=rel(i) o[i]={x,y} end return o end
function far(o) local m=0 for _,v in pairs(o) do m=m+math.sqrt(v[1]^2+v[2]^2) end return m end
function off_hero() local m=1e9 for _,i in ipairs{75,44,58} do local x,y=rel(i) m=math.min(m,math.sqrt(x*x+y*y)) end return m end
""")
for shape in ("column", "fan", "flank", "vanguard"):
    run(f"SPREAD=100 RESUME=4.8 form('{shape}') walk(150,10) frames(120) base=far(put_down())")
    for spread, resume in ((60, 2), (60, 10), (200, 2), (200, 10)):
        run(f"SPREAD={spread} RESUME={resume} form('{shape}') walk(200,10) going=SHAPES.{shape}==SHAPES.vanguard or apart(85) frames(150)")
        # 60%: the numbers in SHAPES are for 100%, so only order and distances are checked there
        ok(f"{shape} spacing {spread}% resume {resume} m: the shape stays, nobody overlaps, and it is {'narrower' if spread < 100 else 'wider'}",
           f"apart(100) and off_hero()>85 and far(put_down()){'<' if spread < 100 else '>'}base*{0.95 if spread < 100 else 1.5}" + (f" and SHAPES.{shape}()" if spread > 100 else ""))
        run(f"o=spots() walk({resume * 10 - 3},10) a=moved(o) walk(8,10) m=stride(120,10,0) b=moved(o) frames(200) o=spots() frames(60) c=moved(o)")
        ok(f"{shape} spacing {spread}% resume {resume} m: they wait up to that distance, follow beyond it, and wait again when you stop", "a<0.1 and b>300 and c<0.1 and m<2200 and nth(75).gaze=='mesh:pawn'")
        run(f"walk(3,0,10) o=spots() for _=1,6 do walk({resume * 10 + 8},10) frames(25) end walk({resume * 10 + 5},-10) frames(300) o=spots() frames(30)")
        ok(f"{shape} spacing {spread}% resume {resume} m: they settle in the end, even after many short stops and turns", "moved(o)<0.1 and apart(80)")
    run(f"SPREAD=60 RESUME=4.8 form('{shape}') for _,i in ipairs{{75,44,58}} do set('size_'..i,400) end frames(200) walk(200,10) frames(150)")
    ok(f"{shape} spacing 60%: big demons overlap neither each other nor the hero", "apart(390) and off_hero()>200")
for spread in (60, 100, 200):
    for steps in (12, 25, 35, 50, 80):
        run(f"SPREAD={spread} form('column') walk(200,10) walk({steps},-10) frames(250) l=put_down()")
        ok(f"spacing {spread}%: going back {steps * 10} cm and stopping, they line up without overlapping", "apart(90) and off_hero()>85")
run("SPREAD=200 form('column') for _,i in ipairs{75,44,58} do set('size_'..i,500) end frames(200)")
ok("At 200% spacing, 3 big demons line up completely from the start", "not nth(75).hidden and not nth(44).hidden and not nth(58).hidden and apart(490)")
run("SPREAD=100 RESUME=4.8 form('fan') walk(150,10) frames(120) a=far(put_down()) set('distance',200) frames(200) b=far(put_down()) o=spots() set('resume',2) walk(26,10) c=moved(o)")
ok("A changed setting works at once, even while they wait", "b>a*1.5 and c>0.1")
# the first start, and unexpected failures
run("ON=false SHAPE='fan' ACT={} boot() frames(700)")
ok("They never appear before Enabled is on", "select(2,one())==0 and REG.items[1].name=='enabled' and REG.items[1].default==false and REG.items[2].default=='fan'")
run("ON=true frames(400)")
ok("Turning it on lines up 3 demons in the fan", "select(2,one())==3 and SHAPES.fan()")
run("P=nil frames(2000) P={X=0,Y=0,Z=41}")
ok("After repeated unexpected errors it stops at the third", "has('error 3') and not has('error 4')")
# another party after a long walk, when the beginning of the trail is gone
run("SPREAD=100 RESUME=4.8 form('fan') walk(600,10) kept=nth(75) PARTY={8,7,5} stayed=true for _=1,120 do frame() stayed=stayed and nth(75)==kept end")
ok("After a long walk, a new demon appears at once and the others stay", "nth(1042) and not nth(1042).hidden and not nth(44) and stayed and not has('error')")
run("form('fan') for _=1,4 do local p=P P=nil frame() P=p frames(4500) end")
ok("Unexpected errors far apart do not add up", "has('error 1') and not has('error 2') and select(2,one())==3")
# talking
run(r"""
function command(n) return SCRIPT.commands[n-2] end      -- the row numbers of the table include the game's own two rows
function form2(p) TALK=true FACE=0 HP=100 P={X=0,Y=0,Z=41} BASE=nil WINDOW=nil IGNORE=false VIEW=nil form('fan',p) end
function press() HOOKS.ActPadEvt_Map_Action_K2Node_ActionPadEvent_9({}) end
function to(id) local a=nth(id) FACE=math.deg(math.atan(a.at.Y-P.Y,a.at.X-P.X)) end
function last() for i=#LOG,1,-1 do local id,n=LOG[i]:match("^talk: (%d+) (%l+)$") if id then return "talk_"..id.."_"..n end end end
function talk_now() press() frames(4) assert(PROPS.EventScript and command(PROPS.Step+1).command=="AUTO_FOCUS") over() frames(90) return last() end
""")
# every text: length, languages, voices
T = "LOADEDMOD.talk"
L.execute("LINES=LOADEDMOD.talk_lines")
lines = L.eval("(function() local o={} local function add(w) for _,x in ipairs(w[1] and w or {w}) do o[#o+1]=x end end local function part(p) add(p.open) add(p.ask) for _,a in ipairs(p.answers) do add(a.text) add(a.reply) end if p.more then part(p.more) end end for _,w in ipairs(LINES.demons) do for _,t in ipairs(LOADEDMOD.talk.talks(w.id)) do part(t) end end return o end)()")
def width(text): return sum(1 if ord(c) < 0x2000 else 2 for c in text)
LANGS = ("ja", "en", "ko", "zh-Hans", "zh-Hant")
long = [t[k] for t in lines.values() for k in LANGS if not t[k] or t[k].count("\n") > 1 or any(width(x) > 48 for x in t[k].split("\n"))]
print(*long, sep="\n")
ok("Talk: every line is in 5 languages, with up to 2 rows of 24 wide characters. Other languages get English", "true" if not long and len(lines) > 500 else "false")
run("TALK=false BASE=nil form('fan') to(75) frames(200)")
ok("Talk: nothing appears while the setting is off", "BASE==nil and WINDOW==nil and REG.items[7].type=='header' and REG.items[8].name=='talk' and REG.items[8].default==false")
# the two others in the party are demons of mods here, as nearly every demon of the game can talk
run("IDS[5]=1058 IDS[6]=1044")
run("form2({5,6,255}) to(1058) frames(200)")
ok("Talk: nothing appears without Nuwa", "BASE==nil and WINDOW==nil")
# a demon added by a mod (1042, and 1075 whose number ends like Joka's): no texts for it, so no "Talk"
run("form2({7,255,255}) shown=false to(1042) for _=1,300 do frame() shown=shown or WINDOW~=nil end press() frames(5)")
ok("Talk: with added demons only, there is no Talk prompt and the button starts nothing", "nth(1042) and BASE==nil and not shown and BEGUN==0")
run("old,IDS[7]=IDS[7],1075 form2({7,255,255}) shown=false to(1075) for _=1,300 do frame() shown=shown or WINDOW~=nil end press() frames(5)")
ok("Talk: an added demon whose number ends like Nuwa's is not mistaken for her", "nth(1075) and BASE==nil and not shown and BEGUN==0")
run("IDS[7]=old form2({8,7,255}) frames(200) to(1042) shown=false for _=1,200 do frame() shown=shown or WINDOW~=nil end to(75) frames(60)")
ok("Talk: with an added demon and Nuwa, the prompt appears only when you face Nuwa", "nth(1042) and not shown and WINDOW=='SYS_MESS_AWINDOW_TALK'")
run("form2({8,6,5}) frames(200)")
ok("Talk: no prompt while your back is turned", "BASE and WINDOW==nil")
run("to(1044) frames(100) other=WINDOW to(75) frames(60)")
ok("Talk: the prompt appears when you face Nuwa, not another demon", "other==nil and WINDOW=='SYS_MESS_AWINDOW_TALK'")
ok("Talk: Nuwa turns to the hero", "(function() local a=nth(75) return math.abs(((a.yaw-math.deg(math.atan(P.Y-a.at.Y,P.X-a.at.X))+180)%360)-180)<2 end)()")
run("LOCK=true WINDOW='npc' frames(5) a=WINDOW press() frames(3)")
ok("Talk: an NPC or a chest nearby comes first, and its prompt is left alone", "a=='npc' and WINDOW=='npc' and BEGUN==0")
run("LOCK=false WINDOW=nil frames(30) shown=WINDOW press() frames(5)")
ok("Talk: the button starts the chosen talk at its first row", "BEGUN==1 and WINDOW==nil and command(PROPS.Step+1).command=='AUTO_FOCUS' and command(PROPS.Step+1).Text_1=='DemonFollowers_speaker' and has('talk: 75 ')")
ok("Talk: the demon does not hide while it talks", "not nth(75).hidden and VIEW=='focus' and PROPS.ActorList[1] and #PROPS.ActorList==1")
run("frames(300) over() frames(5)")
ok("Talk: afterwards everything is as before and you can talk again", "not nth(75).hidden and not nth(1044).hidden and not nth(1058).hidden and has('talk ended')")
run("frames(60) again=WINDOW FACE=0 frames(5) walk(120,10)")
ok("Talk: walking away removes the prompt, and they follow again", "again and WINDOW==nil and P.X-nth(75).at.X<350 and nth(75).motion=='RUN'")
run("form2({8,6,5}) to(75) frames(200) CAMP=true frames(3)")
ok("Talk: opening the menu removes the prompt", "WINDOW==nil")
run("CAMP=false form2({8,255,255}) to(75) frames(200) math.randomseed(1) L1={} for _=1,40 do L1[#L1+1]=talk_now() end n=true for i=2,40 do n=n and L1[i]~=L1[i-1] and not L1[i]:find('crowd') and not L1[i]:find('hurt') end")
ok("Talk: no talk comes twice in a row, or at the wrong time", "n and #L1==40")
run("form2({8,255,255}) to(75) MAP=60 HP=10 frames(200)")
ok("Talk: with low HP, the talk for it comes within 2 tries", "(talk_now()..talk_now()):find('hurt')")
run("form2({8,255,255}) to(75) MOON='E_MOON_AGE_FULL' MAP=60 frames(200)")
ok("Talk: at full moon, the talk for it comes within 2 tries", "(talk_now()..talk_now()):find('full')")
run("MOON='E_MOON_AGE_3_8' MAP=62 form2({8,255,255}) P.X=-20 to(75) frames(60) FACE=180 x=nth(75).at.X frames(30) walk(12,-6) y=nth(75).at.X")
ok("Talk: Nuwa waits when you stop and then walk up to her", "math.abs(x-y)<3")
run("frames(200) StartScript=nil press() frames(2) BASE=nil over() frames(5) form2({8,255,255})")
ok("Talk: nothing stays stopped if the whole place disappears during a talk", "has('error')==false")
run("""TALK=true P={X=0,Y=0,Z=41} BASE=nil WINDOW=nil form('column',{8,6,5}) walk(150,10) frames(60) FACE=180 frames(30) a=WINDOW x=nth(75).at.X walk(10,-6) frames(20) b=WINDOW""")
ok("Talk: in a column, you can stop, turn and talk to the first one too. It does not back away", "a and b and nth(75).at.X==x")
run("FACE=0 frames(30) c=WINDOW FACE=180 walk(1,0,120) frames(30) d=WINDOW")
ok("Talk: turning away or stepping aside removes the prompt", "c==nil and d==nil")
run("""P={X=0,Y=0,Z=41} BASE=nil WINDOW=nil form('column',{6,5,8}) walk(150,10) frames(60) FACE=180 walk(40,-7,3) FACE=180 frames(40)""")
run("to(75) frames(30)")
ok("Talk: you can walk up to the last one of a column and talk", "WINDOW~=nil")
run("""P={X=0,Y=0,Z=41} BASE=nil WINDOW=nil form('vanguard',{8,6,5}) walk(150,10) frames(90)""")
ok("Talk: in vanguard too, just stopping does not show the prompt", "WINDOW==nil")
run("""IDS[8]=31 IDS[6]=240 IDS[5]=264 form2({8,6,5}) seen={} for _,i in ipairs{31,240,264} do to(i) frames(120) seen[i]=talk_now() to(i) frames(60) seen[i..'b']=talk_now() end IDS[8]=75 IDS[6]=1044 IDS[5]=1058""")
ok("Talk: Artemis, Abdiel and the fallen Abdiel have talks of their own", "seen[31]:find('^talk_31_') and seen[240]:find('^talk_240_') and seen[264]:find('^talk_264_') and seen[31]~=seen['31b'] and seen[240]~=seen['240b']")
# every way through every talk: ends, with the camera given back, and shows exactly the lines of the talk
run(r"""
LABELS={} for i,c in ipairs(SCRIPT.commands) do if c.label then assert(not LABELS[c.label],"twice "..c.label) LABELS[c.label]=i end end
form2({8,255,255}) to(75) frames(200) SLOT={}
for _=1,60 do talk_now() for _,x in ipairs(TEXTS) do SLOT[x.MessageID]=x.MessageLabel end end
SLOTS=0 for _ in pairs(SLOT) do SLOTS=SLOTS+1 end
function ways(i,n,boxes,asks,focus,out,seen) assert(n<60) local c=SCRIPT.commands[i]
 local function see(id) assert(SLOT[id]) seen[SLOT[id]]=true end
 if c.command=="AUTO_FOCUS" then return ways(i+1,n+1,boxes,asks,true,out,seen)
 elseif c.command=="MESSAGE" then see(c.message) assert(focus and c.actor=="DemonFollowers_speaker") return ways(i+1,n+1,boxes+1,asks,focus,out,seen)
 elseif c.command=="SEL_MESSAGE" then see(c.message) assert(SCRIPT.commands[i+1].command=="SELECT") return ways(i+1,n+1,boxes,asks+1,focus,out,seen)
 elseif c.command=="SELECT" then assert(#c.choices==2) for _,x in ipairs(c.choices) do see(x.message) ways(assert(LABELS[x.to]),n+1,boxes,asks,focus,out,seen) end
 elseif c.command=="GOTO_LABEL" then return ways(assert(LABELS[c.to]),n+1,boxes,asks,focus,out,seen)
 elseif c.command=="RETURN_FOCUS" then assert(focus and SCRIPT.commands[i+1].command=="END") out[#out+1]={boxes,asks}
 else error(c.command) end end
KINDS={} VOICED=true WRONG={} for _,who in ipairs(LINES.demons) do local id=tostring(who.id) for _,t in ipairs(LOADEDMOD.talk.talks(who.id)) do
  local out,seen={},{} local texts=LOADEDMOD.talk.filled(who.id,t)
  ways(assert(LABELS["talk_"..LOADEDMOD.talk.form(t)],"no form "..id.." "..t.name),0,0,0,false,out,seen)
  for k in pairs(seen) do if not texts[k] then WRONG[#WRONG+1]=id..t.name..k end end for k,x in pairs(texts) do if not seen[k] then WRONG[#WRONG+1]=id..t.name..k end
   if x.data and x.data.Voice and not x.data.Voice:find("_vo_7[1-9]$") and not x.data.Voice:find("_vo_80$") then VOICED=false end end
  local kind=out[1][2]==2 and "long" or out[1][1]==2 and "short" or "middle"
  for _,w in ipairs(out) do assert(w[2]==out[1][2]) if kind=="middle" then assert(w[1]==4) elseif kind=="long" then assert(w[1]>=6) end end
  assert(#out==(kind=="long" and 4 or 2))
  KINDS[id]=KINDS[id] or {} KINDS[id][kind]=(KINDS[id][kind] or 0)+1 end end
""")
ok("Talk: the rows read and the rows written are exactly the same for every talk", "#WRONG==0")
ok("Talk: the amount given to the game is small, whatever the number of demons", "#SCRIPT.commands<70 and SCRIPT.messages==nil and SLOTS==18")
run("IDS[8]=75 MAP=62 form2({8,255,255}) to(75) frames(200) press() frames(4) N1=last():match('_(%l+)$') for _,t in ipairs(LOADEDMOD.talk.talks(75)) do if t.name==N1 then T1=t end end")
ok("Talk: the lines of the chosen talk are there with name and voice before it starts", "PROPS.EventScript and TEXTS[1].MessageTextPages[1]:find((T1.open[1] or T1.open).ja,1,true) and TEXTS[1].MessageTextPages[1]:find('^<chara 75>\\n<voice dev') and TEXTS[1].MessagePageData[1].Name=='75' and TEXTS[1].MessagePageData[1].Cue:find('^/Game/Sound/.*%.dev')")
run("PLATE=function(t) local c={self='/T.Talk',ReturnValue=t} HOOKS.GetText_0(c) return c.ReturnValue end CALLED=function(m,c) m.answer=m.answer or 'name' m.to=m.to or ME MESSAGE({arguments={c or 'makiyayoi.demon-nicknames',m}}) end")
ok("Nickname: asked for at the start of a talk. Without an answer the name stays", "#ASKED>0 and ASKED[#ASKED].ask=='name' and ASKED[#ASKED].demon==75 and PLATE('N75')=='N75'")
run("CALLED{demon=75,name='X',to='author.other'} CALLED({demon=75,name='X'},'author.other') CALLED{demon=58,name='X'} CALLED{demon=75,name='X',answer='level'} CALLED{demon=75} CALLED{demon=75,name=''} A=PLATE('N75') CALLED{demon=75,name='Pochi',more=1} B=PLATE('N75') C=PLATE('N58') D=PLATE('')")
ok("Nickname: only the answer for this demon counts, and only its own name is replaced", "A=='N75' and B=='Pochi' and C=='N58' and D==''")
run("over() frames(2) A=PLATE('N75') frames(60) B=PLATE('N75') CALLED{demon=75,name='Late'} C=PLATE('N75')")
ok("Nickname: it stays until the window is gone, and not in the talks of others after that", "A=='Pochi' and B=='N75' and C=='N75' and has('error')==false")
run("frames(90) CHECK={} for _,x in ipairs{{'zh-Hant-TW','zh-Hant'},{'ko','ko'},{'de','en'},{'en-US','en'}} do LANGUAGE=x[1] local t=LOADEDMOD.talk.filled(75,T1) CHECK[#CHECK+1]=t.text1.text==T1.answers[1].text[x[2]] end LANGUAGE='ja'")
ok("Talk: lines are in the language of the game, or English if there are none", "CHECK[1] and CHECK[2] and CHECK[3] and CHECK[4]")
run("FAULTY=true B=BEGUN press() frames(60) W1=BEGUN frames(120) FAULTY=false")
ok("Talk: if the lines do not arrive, it does not start, gives up after 2 seconds and leaves the controls alone", "B==BEGUN and not IGNORE and has('the texts did not arrive')")
run("frames(120) press() frames(1) BASE=nil form2({8,255,255}) frames(200) to(75) frames(60) press() frames(4)")
ok("Talk: if the place disappears just before the start, you can talk the next time", "PROPS.EventScript=='runner'")
run("over() frames(90)")
for id in (75, 197, 31, 240, 264):
    ok(f"Talk {id}: of the 10 for any time 3 are short, 4 longer and 3 long, with 5 short ones for a condition and 5 for places. Every path ends", f"KINDS['{id}'].short==3+5 and KINDS['{id}'].middle==4+5 and KINDS['{id}'].long==3")
for id in L.eval("(function() local t={} for _,d in ipairs(LOADEDMOD.talk_lines.demons) do if d.set:find('^d%d+$') then t[#t+1]=d.id end end return t end)()").values():
    n = L.eval(f"#LOADEDMOD.talk.talks({id})")
    short, middle, long = (8, 9, 3) if n == 20 else (2, 8, 2)
    ok(f"Talk {id}: there are 20 or 12, and the lengths are as planned", f"{n}=={short + middle + long} and KINDS['{id}'].short=={short} and KINDS['{id}'].middle=={middle} and KINDS['{id}'].long=={long}")
    run(f"old,IDS[8]=IDS[8],{id} form2({{8,255,255}}) to({id}) frames(200) W=WINDOW WRONGONE=0 for _=1,12 do if not talk_now():find('^talk_{id}_') then WRONGONE=WRONGONE+1 end end IDS[8]=old")
    ok(f"Talk {id}: it can be talked to, and every talk is its own", "W=='SYS_MESS_AWINDOW_TALK' and WRONGONE==0")
run("MAP=62")
for place, name in ((60, "craft"), (61, "tower"), (62, "sea"), (63, "moat"), (64, "maze")):
    run(f"MOON='E_MOON_AGE_3_8' MAP={place} form2({{8,255,255}}) to(75) frames(200) FIRST=talk_now()")
    ok(f"Talk: on map {place}, the talk about that place comes first", f"FIRST=='talk_75_{name}'")
run("MAP=62")
ok("Talk: only voice numbers that every demon has are used", "VOICED")
# seen through the camera of the mod Field Free Camera
run("IDS[5]=58 IDS[6]=44")
run("""form2({8,6,5}) to(75) frames(200) W=WINDOW X={} for i,id in ipairs{75,44,58} do X[i]=nth(id).at.X end
function stay() for i,id in ipairs{75,44,58} do local a=nth(id) if a.hidden or math.abs(a.at.X-X[i])>1 then return false end end return true end
VIEW='free camera' IGNORE=true frames(3)""")
ok("Free camera: the demons do not hide, wait on the spot, and the prompt disappears", "W and stay() and WINDOW==nil")
run("old=EYE EYE=nth(75).at press() frames(300)")
ok("Free camera: they stay even when the camera touches them, and no talk starts", "stay() and WINDOW==nil and PROPS.EventScript==nil")
run("CAMP=true frames(3) a=nth(75).hidden CAMP=false frames(3)")
ok("Free camera: they hide during menus as usual", "a and stay()")
run("EYE=old VIEW=nil IGNORE=false frames(90)")
ok("Free camera: the prompt comes back afterwards", "stay() and WINDOW=='SYS_MESS_AWINDOW_TALK'")
run("talked=talk_now() FACE=0 walk(120,10)")
ok("Free camera: talking and following work afterwards", "talked and P.X-nth(75).at.X<350 and nth(75).motion=='RUN' and not nth(75).hidden")
run("walk(30,10) VIEW='free camera' IGNORE=true frames(1) a=nth(75).hidden frames(200)")
ok("Free camera: started while running, they do not hide, reach their places and wait", "not a and not nth(75).hidden and nth(75).motion=='IDLE01'")
run("VIEW='another camera' frames(3)")
ok("Free camera: with other cameras they hide as before", "nth(75).hidden")
run("VIEW=nil IGNORE=false frames(3) TALK=false")
# the motions, from the free camera
run("""TABLES[75]={IDLE01={nil,"idle"},IDLE02={"idle2"},DYING={nil,"weak"},RUN={nil,"run"},ATTACK={"attack"},SKILL_INITIAL={"skill"},TALK_YES={"yes"},TALK_NO={"attack"},HEAVY_DAMAGE={"hit"},GARDEN_WAIT_1={nil,"idle"}}
form2({8,6,5}) to(75) frames(300) MAIL={} tell_us("pressed","next") frames(30) A=#MAIL==0 and nth(75).motion=="IDLE01"
VIEW="free camera" IGNORE=true frames(30) B=#MAIL==0
function said() for i=#MAIL,1,-1 do if MAIL[i].event=="text" then return MAIL[i].text end end end
function aim(id) local a=nth(id).at EYE={X=a.X-500,Y=a.Y,Z=a.Z+60} end
aim(75) tell_us("opened") frames(2)""")
ok("Motions: without a message from Field Free Camera, nothing is sent and nothing changes", "A and B")
ok("Motions: at the start the buttons are registered, and the name, motion and number of the demon in view are shown", "MAIL[1].event=='actions' and #MAIL[1].lines==3 and MAIL[2].event=='text' and said()=='N75   Idle 1   1 / 8' and #MAIL==2")
run("at=nth(75).at.X tell_us('pressed','next') frame() a=nth(75).playing b=said() tell_us('pressed','next') frames(20) c=nth(75).playing d=said()")
ok("Motions: the next one moves only that demon. The same motion is in the list once", "a=='IDLE02' and b=='N75   Idle 2   2 / 8' and c=='DYING' and d=='N75   Weakened   3 / 8' and nth(44).motion=='IDLE01' and nth(58).motion=='IDLE01'")
run("n=PLAYED frames(600)")
ok("Motions: one that repeats goes on until you go back to idle", "nth(75).playing=='DYING' and PLAYED==n")
run("tell_us('pressed','idle') frame() a=nth(75).playing tell_us('pressed','again') frame()")
ok("Motions: after going back to idle, the same one can be played again", "a=='IDLE01' and nth(75).playing=='DYING' and said()=='N75   Weakened   3 / 8'")
run("tell_us('pressed','next') tell_us('pressed','next') frames(60) a=nth(75).playing frames(200)")
ok("Motions: one that plays once ends and goes back to idle", "a=='ATTACK' and nth(75).playing=='IDLE01' and not nth(75).stuck and said()=='N75   Attack   5 / 8' and nth(75).at.X==at")
run("tell_us('pressed','again') frames(30) tell_us('pressed','next') frame() a=nth(75).playing frames(30) b=nth(75).playing tell_us('pressed','again') frame() c=nth(75).age frames(260) d=nth(75).playing")
ok("Motions: during one that plays once, you can go on or start it again at once", "a=='SKILL_INITIAL' and b=='SKILL_INITIAL' and c<0.1 and d=='IDLE01' and not nth(75).stuck and HALTED==nil")
run("tell_us('pressed','next') tell_us('pressed','next') tell_us('pressed','next') frame() a=said() tell_us('pressed','previous') frame()")
ok("Motions: the ends of the list are connected", "a=='N75   Idle 1   1 / 8' and said()=='N75   Talk   8 / 8'")
run("tell_us('pressed','next') frames(200) aim(44) frames(20) a=said() tell_us('pressed','next') frame() b=nth(44).playing..nth(75).playing EYE={X=nth(75).at.X-500,Y=99999,Z=0} frames(20) n=PLAYED tell_us('pressed','next') frame()")
ok("Motions: the demon in the middle of the screen is used. With nobody in view, nothing happens", "a=='N44   Idle   1 / 2' and b=='RUNIDLE01' and said()=='Point the camera at a demon' and PLAYED==n")
run("nn=#MAIL frames(300)")
ok("Motions: nothing is sent while nothing changes", "#MAIL==nn")
run("aim(75) tell_us('pressed','next','someone') frames(20) a=nth(75).playing LANGUAGE='ko' tell_us('pressed','next') frame() b=said() LANGUAGE='ja'")
ok("Motions: buttons for other mods do nothing. The names of motions are in English in every language", "a=='IDLE01' and b=='N75   Idle 2   2 / 8'")
for title, how, back in (("ending the free camera", "tell_us('closed') VIEW=nil IGNORE=false", ""), ("when the view goes back without a message", "VIEW=nil IGNORE=false", ""),
                         ("Menu", "CAMP=true", "CAMP=false VIEW=nil IGNORE=false"), ("a scene of the game", "VIEW='scene'", "VIEW=nil IGNORE=false")):
    for motion in ("DYING", "ATTACK"):
        run(f"""VIEW='free camera' IGNORE=true tell_us('opened') frames(5) aim(75) for _=1,8 do if nth(75).playing~='{motion}' then tell_us('pressed','next') frame() end end A=nth(75).playing
{how} frames(2) B=nth(75).playing {back} frames(5) P.X=P.X+0""")
        ok(f"Motions: {title}, in the middle of {motion} too, they go back to idle", f"A=='{motion}' and B=='IDLE01' and nth(75).motion=='IDLE01' and not nth(75).hidden")
run("FACE=0 walk(120,10)")
ok("Motions: afterwards they follow as usual", "P.X-nth(75).at.X<350 and nth(75).motion=='RUN'")
run("VIEW='free camera' IGNORE=true tell_us('opened') frames(200) aim(75) tell_us('pressed','next') tell_us('pressed','next') frames(3) BATTLE=true frames(3) a=nth(75) BATTLE=false VIEW=nil IGNORE=false frames(300)")
ok("Motions: a battle in between makes them disappear, and they idle after it", "a==nil and nth(75).playing=='IDLE01' and not has('error')")
run("""TABLES={[1151]={IDLE01={nil,"idle"},RUN={nil,"idle"}},[1157]={IDLE01={nil,"idle"}}} IDS[21]=1157 IDS[22]=1151 IDS[23]=1161
ON=true LOOKING=false VIEW=nil IGNORE=false BATTLE=false PARTY={21,255,255} ACT={} P={X=0,Y=0,Z=41} boot() frames(150) stood=one().walk==nil and one().motion=="IDLE01" walk(400,10)""")
ok("Guests: one without a motion for running walks, and it stays one walk", "stood and one().walk=='/Game/Design/Character/NPC/npc607_chaoko/Anim/Event/AN_npc607_EVT_v_walk_loop.AN_npc607_EVT_v_walk_loop' and WALKED==1 and RATE==2.2 and P.X-one().at.X<400")
run("frames(120)")
ok("Guests: stands when the hero stands, at the usual speed", "one().walk==nil and one().motion=='IDLE01' and RATE==1")
run("walk(200,10) again=one().walk~=nil and WALKED==2 and RATE==2.2 PARTY={22,255,255} ACT={} boot() frames(150) walk(100,10)")
ok("Guests: walks again. One with standing in place of running walks too", "again and one().walk:find('npc609_tomoo') and not has('motion of')")
run("PARTY={23,255,255} ACT={} boot() frames(150) walk(100,10)")
ok("Guests: one with a motion for running runs", "one().walk==nil and one().motion=='RUN'")
run("ABSENT='/Game/Design/Character/NPC/npc607_chaoko/Anim/Event/AN_npc607_EVT_v_walk_loop.AN_npc607_EVT_v_walk_loop' PARTY={21,255,255} ACT={} boot() frames(150) walk(100,10)")
ok("Guests: without the walk it follows as before", "one().walk==nil and one().motion=='IDLE01' and has('no motion for walking') and P.X-one().at.X<450")

# coming and going
run(r"""KIND={[75]="DEVIL_PERFORMANCE_GODDESS_SPAWN",[44]="DEVIL_PERFORMANCE_FLIGHT_SPAWN",[58]="DEVIL_PERFORMANCE_ARORPHOUS_SPAWN"}
TABLES={} IDS[21]=nil ABSENT=nil SHAPE='fan' FACE=0 TALK=false BASE=nil WINDOW=nil VIEW=nil IGNORE=false
function clean() SHOWN={} SOUNDS={} end
function begin(on,party) KEPT={} S={} ACT={} clean() PARTY=party or {8,6,5} P={X=0,Y=0,Z=41} EYE={X=-5000,Y=0,Z=0} ON=on boot() frames(200) end
function swap(party,between) CAMP=true frames(70) PARTY=party frames(70) clean() if between then between() end CAMP=false end
begin(false) IGNORE=true frames(20) ON=true frames(20) a=MADE IGNORE=false for _=1,60 do if MADE>a then break end frame() end""")
ok("Effects: after Enabled is switched on, nothing is seen of a demon before its turn", "#SHOWN==0 and select(2,one())==1 and one().hidden and one().gone==1")
run("""places={} moved=0 for i=1,150 do frame() for k,a in pairs(ACT) do if not a.hidden then
 if places[k] then moved=math.max(moved,math.abs(a.at.X-places[k].X)+math.abs(a.at.Y-places[k].Y)) else places[k]={X=a.at.X,Y=a.at.Y} if math.abs(sole(a))>0.1 then moved=999 end end end end end""")
ok("Effects: all 3 come with that of their kind, one after the other", "#SHOWN==3 and #SOUNDS==3 and SHOWN[1].name:find('cm_208_000') and SHOWN[2].name:find('cm_203_000') and SHOWN[3].name:find('cm_201_000') and SHOWN[2].when-SHOWN[1].when>=14 and SHOWN[2].when-SHOWN[1].when<=17 and SHOWN[3].when-SHOWN[2].when>=14")
ok("Effects: they appear at the place where they stay, with the feet on the ground", "moved<3 and SHAPES.fan()")
ok("Effects: at the end they are all there", "seen_well() and select(2,one())==3")
run("clean() swap({8,7,5}) old=nth(44) at=nth(75).at frames(2) still=true for _=1,3 do frame() still=still and nth(75).at.Y==at.Y and nth(75).motion=='IDLE01' end")
ok("Swap: the old one goes where it stood, with the effect of returning", "select(1,effect('cm_200_002'))==1 and nth(44) and not nth(44).hidden and nth(1042).hidden and still")
run("frames(10) a=nth(44) and nth(44).gone b=nth(75).hidden frames(180)")
ok("Swap: it fades and is removed, and only the new one comes with an effect. Unknown kinds have the plain one", "a>0 and a<1 and not b and not nth(44) and #SHOWN==2 and SHOWN[2].name:find('cm_214_000') and SHOWN[2].when-SHOWN[1].when>=16 and seen_well()")
run("swap({6,255,255}) frames(200)")
ok("Swap of all: three go and one comes", "select(1,effect('cm_200_002'))==3 and select(1,effect('cm_203_000'))==1 and #SHOWN==4 and select(2,one())==1 and seen_well()")
run("swap({8,6,5}) frames(200) swap({5,6,8}) frames(200)")
ok("New order: no effect", "#SHOWN==0 and seen_well()")
for name, a, b in (("battle", "BATTLE=true frames(5)", "BATTLE=false"), ("map", "MAP=10 frames(5)", "MAP=62"), ("menu", "CAMP=true frames(5)", "CAMP=false"), ("jump", "P.X=P.X+50000", "")):
    run(f"clean() {a} {b} half=false for i=1,240 do frame() for _,x in pairs(ACT) do if x.gone and x.gone>0 and x.gone<1 then half=true end end end")
    ok(f"After a {name}: they fade in without an effect", "#SHOWN==0 and #SOUNDS==0 and half and select(2,one())==3 and seen_well()")
run("""function until_seen() for i=1,300 do frame() local _,n=one() if n==3 and seen_well() then return i end end return 999 end
begin(true) BATTLE=true frames(90) IGNORE=true BATTLE=false frames(20) IGNORE=false a=until_seen()""")
ok("After a battle all 3 are there within a quarter of a second", "a<=15 and SHAPES.fan() and math.abs(sole(nth(75)))<0.1")
run("walk(50,10) BATTLE=true frames(90) P.Z=P.Z+20 BATTLE=false walk(30,0,0,4) walk(30,0,0,-4) a=select(2,one()) P.Z=P.Z-20 b=until_seen()")
ok("After a battle with the hero in the air, they wait for the ground", "a==0 and b<=40 and math.abs(sole(nth(75)))<0.1")
run("BATTLE=true frames(90) MAP=61 BATTLE=false a=until_seen() MAP=62")
ok("After a battle that ends on another map, the usual wait", "a>60 and a<120")
run("BATTLE=true frames(90) LOADED({start='load'}) BATTLE=false a=until_seen()")
ok("Loading during a battle: they come when it is over", "a>40 and a<180")
run("CAMP=true frames(60) CAMP=false a=until_seen()")
ok("After a menu they are there within a sixth of a second", "a<=11")
run("PARTY={8,6,5} frames(240) BATTLE=true frames(5) PARTY={8,7,5} BATTLE=false clean() frames(240)")
ok("A swap during a battle: no effect", "#SHOWN==0 and nth(1042) and seen_well()")
run("begin(true)")
ok("With Enabled on in the save, they come back without an effect", "#SHOWN==0 and select(2,one())==3 and seen_well()")
run("begin(false) LOADED({start='load'}) ON=true frames(240)")
ok("Loading a save with Enabled on: all 3 come with an effect", "#SHOWN==3 and select(2,one())==3 and seen_well()")
run("begin(true) clean() swap({6,7,5}) frames(50) n=#SHOWN walk(120,10) frames(240)")
ok("Running off in the middle: back in formation", "#SHOWN==2 and seen_well() and P.X-nth(1042).at.X<400 and nth(1042).motion=='IDLE01'")
run("swap({8,6,5}) frames(33) CAMP=true frames(3) a=select(2,one()) CAMP=false frames(240)")
ok("Menu in the middle of a swap: nothing is left behind", "select(2,one())==3 and seen_well()")
run("swap({8,7,5}) frames(5) BATTLE=true frames(2) a=select(2,one()) BATTLE=false frames(240)")
ok("Battle in the middle of a swap: the leaving one is gone at once", "a==0 and select(2,one())==3 and seen_well()")
run("EFFECTS=false set('effects',false) swap({8,6,5}) frames(1) a=nth(1042) frames(200)")
ok("Summon Effects off: no light and no sound, they still fade in", "#SHOWN==0 and #SOUNDS==0 and a==nil and seen_well() and select(2,one())==3")
run("EFFECTS=true set('effects',true) NOFADE=true swap({8,7,5}) frames(240) NOFADE=false")
ok("A demon that cannot fade comes and goes all the same", "select(2,one())==3 and nth(1042) and not nth(1042).hidden and not has('error')")
run("begin(true) set('size_44',200) CAMP=true frames(30) CAMP=false frames(60) swap({8,255,5}) frames(200) swap({8,6,5}) frames(200)")
ok("The effect is as large as the demon", "select(2,effect('cm_203_000')).size==2")
run("WALL=true begin(false) ON=true frames(200) a=#SHOWN WALL=false walk(120,10) frames(200)")
ok("Beside a wall: no light where nobody is seen, and they are there later", "a==0 and seen_well()")
# by leyline and after loading. The hero comes 4 m beside it
run("""leyline(0) leyline(90000) leyline(200000) LIGHT=0
NONE,IN,DARK='E_UI_FADE_STATE::E_UI_FADE_STATE_NONE','E_UI_FADE_STATE::E_UI_FADE_STATE_IN','E_UI_FADE_STATE::E_UI_FADE_STATE_FADE' FADE=NONE
function leave() IGNORE=true frames(30) end
function come(n) IGNORE=false clean() frames(n or 240) end
function fly(x,n) leave() P.X=x+400 frames(30) come(n) end
begin(true) fly(90000)""")
ok("Leyline on the same map: all 3 come with an effect, one after the other, in formation", "#SHOWN==3 and #SOUNDS==3 and SHOWN[2].when-SHOWN[1].when>=14 and select(2,one())==3 and seen_well() and SHAPES.fan() and math.abs(SHOWN[1].at.X-P.X)<1000")
run("FADE=DARK fly(200000,90) a=#SHOWN n=0 for _,x in pairs(ACT) do if not x.hidden then n=n+1 end end FADE=NONE frames(150)")
ok("They wait until the picture is bright", "a==0 and n==0 and #SHOWN==3 and seen_well()")
run("FADE=DARK fly(0,300) FADE=NONE frames(61)")
ok("But not for more than 3 seconds", "#SHOWN==3 and seen_well()")
run("a=FADE FADE=nil fly(90000) FADE=a")
ok("Without an answer about the picture they come after a second", "#SHOWN==3 and seen_well() and not has('error 1')")
run("fly(150000) a=#SHOWN walk(20,10) fly(90000) b=#SHOWN fly(0)")
ok("Into the Demon Haunt and back to the same leyline: no effect. The next journey has one", "a==0 and b==0 and #SHOWN==3 and seen_well()")
run("fly(0)")
ok("Put back to the same place: no effect", "#SHOWN==0 and seen_well()")
run("leave() P.X=90400 MAP=10 frames(20) MAP=63 frames(20) come()")
ok("Leyline to another map: all 3 with an effect", "#SHOWN==3 and #SOUNDS==3 and select(2,one())==3 and seen_well() and SHAPES.fan()")
run("leave() MAP=10 frames(20) MAP=62 frames(20) come(5) walk(50,20) frames(200)")
ok("Running off at once after a journey: still with an effect", "#SHOWN==3 and seen_well()")
run("leave() MAP=10 frames(20) P.X=50000 MAP=63 frames(20) come()")
ok("Another map, not by leyline: no effect", "#SHOWN==0 and select(2,one())==3 and seen_well()")
run("fly(0) leave() MAP=10 frames(20) MAP=63 come()")
ok("Away for a scene and back at the same place: no effect", "#SHOWN==0 and select(2,one())==3 and seen_well()")
run("BATTLE=true frames(60) BATTLE=false come()")
ok("After a battle beside a leyline: no effect", "#SHOWN==0 and seen_well()")
run("leave() MAP=10 frames(10) BATTLE=true frames(60) BATTLE=false MAP=63 P.X=200400 come()")
ok("After a battle that puts the hero to another leyline: no effect", "#SHOWN==0 and seen_well()")
run("CAMP=true frames(60) CAMP=false come()")
ok("After a menu beside a leyline: no effect", "#SHOWN==0 and seen_well()")
run("MAP=10 frames(10) LOADED({start='load'}) MAP=62 P.X=400 come()")
ok("After loading: all 3 with an effect", "#SHOWN==3 and select(2,one())==3 and seen_well()")
# as in the game: dark, a second of getting bright, and then the controls
run("""function bright(move) clean() leave() FADE=DARK frames(20) move() frames(40) FADE=IN t=T frames(60) FADE=NONE frames(3) IGNORE=false u=T frames(200) end
function fine() return #SHOWN==3 and SHOWN[1].when-t>=38 and SHOWN[1].when-t<=48 and SHOWN[1].when<u and select(2,one())==3 and seen_well() and SHAPES.fan() end
MAP=62 P.X=400 frames(200) bright(function() P.X=90400 end)""")
ok("Same map: they begin while the picture gets bright, before the controls are back", "fine()")
run("""function menu(move) clean() leave() FADE=IN frames(20) FADE=NONE frames(60) FADE=DARK frames(20) FADE=IN frames(20) FADE=NONE frames(30) bright(move) end
menu(function() P.X=400 end)""")
ok("Same map, after the menu of the leyline got bright: the same", "fine()")
run("menu(function() P.X=150000 end) a=#SHOWN menu(function() P.X=400 end)")
ok("The same menu into the Demon Haunt and back: no effect", "a==0 and #SHOWN==0 and seen_well()")
run("menu(function() end)")
ok("The menu of the leyline without a journey: no effect", "#SHOWN==0 and seen_well()")
run("P.X=90400 frames(200) bright(function() MAP=10 frames(20) P.X=200400 MAP=63 end)")
ok("Another map: the same", "fine()")
run("bright(function() LOADED({start='load'}) MAP=10 frames(20) P.X=5000 MAP=62 end)")
ok("Loading, away from any leyline: the same", "fine()")
run("bright(function() P.X=150000 end) a=#SHOWN bright(function() P.X=5000 end)")
ok("Put to a place without a leyline: no effect, and nobody before the controls are back", "a==0 and #SHOWN==0 and seen_well()")
run("LOADED({start='load'}) MAP=10 frames(100) MAP=62 clean() frames(240)")
ok("Loaded elsewhere, going to the field later: no effect", "#SHOWN==0 and select(2,one())==3 and seen_well()")
run("IGNORE=true LOADED({start='load'}) frames(70) BATTLE=true frames(30) IGNORE=false BATTLE=false clean() frames(240)")
ok("A battle right after loading: no effect", "#SHOWN==0 and select(2,one())==3 and seen_well()")
run("LOADED({start='load'}) IGNORE=true CAMP=true FADE=IN frames(100) a=select(2,one()) FADE=NONE CAMP=false IGNORE=false frames(240)")
ok("A menu that gets bright: nobody comes while it is open", "a==0 and seen_well()")
run("EFFECTS=false set('effects',false) bright(function() LOADED({start='load'}) end) a=#SHOWN EFFECTS=true set('effects',true)")
ok("Summon Effects off: nothing after loading", "a==0 and select(2,one())==3 and seen_well()")
run("P.X=90400 leave() MAP=10 frames(10) MAP=63 IGNORE=false frames(70) CAMP=true frames(10) CAMP=false clean() frames(240) a=seen_well() swap({8,6,5}) frames(200)")
ok("A menu just after a journey: nothing is left hidden", "a and seen_well() and select(2,one())==3")
run("leave() P.X=90400 IGNORE=false frames(5) BATTLE=true frames(30) BATTLE=false come()")
ok("A battle just after a journey: no effect", "#SHOWN==0 and seen_well() and select(2,one())==3")
run("EFFECTS=false set('effects',false) fly(0) a=#SHOWN leave() MAP=62 P.X=90400 MAP=10 frames(9) MAP=62 come() b=#SHOWN EFFECTS=true set('effects',true)")
ok("Summon Effects off: journeys have none", "a==0 and b==0 and seen_well() and select(2,one())==3")
run("LEYLINES=nil fly(0)")
ok("Leylines that cannot be read: no effect, no error", "#SHOWN==0 and seen_well() and not has('error 1')")
ok("Effects: no errors", "not has('error 1')")

print("Failed", bad)
sys.exit(bad > 0)
