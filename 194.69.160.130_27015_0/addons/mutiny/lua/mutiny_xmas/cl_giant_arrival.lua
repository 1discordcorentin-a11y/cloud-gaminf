-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/cl_giant_arrival.lua
local X = MutinyXmas
local G = X.Giant
local ID = "MutinyXmas.Breach"
local up = Vector(0,0,1)
local beam = Material("sprites/physbeam")
local snow = Material("particle/snow")
local powder = Material("particle/particle_smokegrenade")
local crystal = "zerochain/props_christmas/snowboss/zpn_snowboss_ice_diff"
local ice = CreateMaterial("mutiny_winter_broken_floe","UnlitGeneric",{
    ["$basetexture"]=file.Exists("materials/"..crystal..".vtf","GAME") and crystal or "color/white",
    ["$vertexcolor"]="1", ["$vertexalpha"]="1", ["$translucent"]="1", ["$nocull"]="1"
})
local aurora = CreateMaterial("mutiny_winter_aurora","UnlitGeneric",{
    ["$basetexture"]="color/white", ["$vertexcolor"]="1", ["$vertexalpha"]="1", ["$additive"]="1", ["$nocull"]="1"
})
local white = Color(218,246,255)
local scene, announced, retired, retiredID = nil, nil, -1, 0

local function ramp(t, from, to)
    local v = math.Clamp((t-from)/(to-from),0,1)
    return v*v*(3-2*v)
end

local function envelope(t, from, high, fall, to)
    return ramp(t,from,high)*(1-ramp(t,fall,to))
end

local function horizontal(delta)
    local d=Vector(delta.x,delta.y,0)
    if d:LengthSqr()<1 then return Vector(1,0,0) end
    d:Normalize()
    return d
end

local wind = "ambient/ambience/wind_light02_loop.wav"
local bed = "ambient/atmosphere/city_rumble_loop1.wav"
local glass = "physics/glass/glass_sheet_impact_soft2.wav"
local creak = "ambient/materials/icegrind1.wav"
local chime = "ambient/levels/canals/windchime2.wav"
local fall = "ambient/atmosphere/terrain_rumble1.wav"
local master = .89
local leads = {47,42,36.5,31,26,21,16.5,12.5,9,6}
G.ArrivalStrikes = leads

local function score(a)
    local cues={}
    local function at(time,path,pitch,volume,direction,shake,instant)
        cues[#cues+1]={time=time,path=path,pitch=pitch,volume=volume,direction=direction,shake=shake,travels=not instant and time>=a.Breach and time<a.Combat+1}
    end
    at(.1,"ambient/wind/wind_moan2.wav",76,.54,true)
    at(a.Aurora+1.5,"ambient/levels/canals/windchime4.wav",119,.32)
    at(a.Aurora+6.8,"ambient/wind/smallgust.wav",78,.58)
    at(a.Fracture-.8,creak,85,.68,true)
    at(a.Fracture+.22,glass,116,.48)
    at(a.Fracture+7.7,"physics/glass/glass_sheet_break3.wav",78,.53,true)
    at(a.Fracture+13.1,chime,69,.54)
    at(a.Procession,"ambient/wind/wind_moan4.wav",81,.76,true)
    at(a.Procession+5.6,"ambient/levels/caves/rumble2.wav",85,.48,true,.52)
    at(a.Procession+12.3,"ambient/machines/wall_move4.wav",63,.68,true)
    at(a.Procession+18.5,"physics/metal/metal_large_debris1.wav",73,.55,true)
    at(a.Convergence-.3,creak,73,.79,true)
    at(a.Convergence+2.3,"ambient/atmosphere/cave_hit3.wav",71,.6,true,.65)
    at(a.Breach,"physics/glass/glass_largesheet_break2.wav",76,.88,false,1.5,true)
    at(a.Breach+.12,"ambient/atmosphere/thunder1.wav",67,.94)
    at(a.Breach+.37,"npc/antlion_guard/angry2.wav",61,.84,true)
    at(a.Plant+.48,"physics/glass/glass_sheet_break3.wav",119,.44)
    at(a.Plant+1.15,"npc/antlion_guard/angry3.wav",75,.86,true)
    at(a.Combat+4.1,chime,92,.29)
    table.sort(cues,function(x,y) return x.time<y.time end)
    return cues
end

if G.StopArrival then G.StopArrival() end

local function hush(s)
    for key,p in pairs(s.voices) do p:Stop() s.voices[key]=nil end
end

function G.StopArrival()
    local s=scene
    if not s then return end
    hush(s)
    for _,p in pairs(s.loops) do p:Stop() end
    if IsValid(s.source) then s.source:Remove() end
    scene=nil
end

local function newer(start,id,other,otherID)
    if id>0 and otherID>0 then return id>otherID end
    return start>other
end

local function retire(start,id)
    if newer(start,id,retired,retiredID) then retired,retiredID=start,id end
    if announced and not newer(announced.start,announced.id,start,id) then announced=nil end
    if scene and not newer(scene.start,scene.id,start,id) then G.StopArrival() end
end

net.Receive(G.NetArrival,function()
    local start=net.ReadFloat()
    if start<0 then
        local current=announced or scene
        local ended=net.BytesLeft()>=4 and net.ReadFloat() or (current and current.start)
        local id=net.BytesLeft()>=4 and net.ReadUInt(32) or (current and current.start==ended and current.id or 0)
        if ended then retire(ended,id) end
        return
    end
    local site=net.ReadVector()
    local id=net.BytesLeft()>=4 and net.ReadUInt(32) or 0
    if newer(start,id,retired,retiredID) and (not announced or not newer(announced.start,announced.id,start,id)) then
        announced={start=start,site=site,id=id}
    end
end)

local function event()
    if announced then return announced.start,announced.site,announced.id end
    local start=GetGlobal2Float("MutinyXmas.GiantRise",-1)
    local id=GetGlobal2Int("MutinyXmas.GiantArrivalID",0)
    if start<0 or not newer(start,id,retired,retiredID) then return end
    local ev=X.Events and X.Events.giant
    if ev and ev.pos and math.abs(ev.start-start)<.04 then return start,ev.pos,id end
    return start,GetGlobal2Vector("MutinyXmas.GiantBreach",vector_origin),id
end

local function voice(s,cue)
    local owner=cue.direction and IsValid(s.source) and s.source or s.viewer
    local key=cue.path..(cue.direction and ".street" or ".room")
    if s.voices[key] then s.voices[key]:Stop() end
    local patch=CreateSound(owner,cue.path)
    if patch then
        patch:SetSoundLevel(owner==s.viewer and 0 or 108)
        local shelter=cue.direction and not s.outside and .78 or 1
        patch:PlayEx(cue.volume*master*shelter,cue.pitch)
        s.voices[key]=patch
        if owner~=s.viewer then
            local distance=EyePos():Distance(s.site)
            local echo=.15+.63*ramp(distance,500,4400)
            local room=key..".echo"
            if s.voices[room] then s.voices[room]:Stop() end
            local carry=CreateSound(s.viewer,cue.path)
            if carry then
                carry:SetSoundLevel(0)
                carry:PlayEx(echo*cue.volume*master*shelter,math.max(55,cue.pitch-4))
                s.voices[room]=carry
            end
        end
    end
    if cue.shake then util.ScreenShake(EyePos(),cue.shake,6,.75,180) end
end

local function loop(s,path,vol,pitch)
    vol=vol*master
    local patch=s.loops[path]
    if vol<.009 then
        if patch then patch:Stop() s.loops[path]=nil end
        return
    end
    if not patch then
        patch=CreateSound(s.viewer,path)
        if not patch then return end
        patch:SetSoundLevel(0)
        patch:PlayEx(vol,pitch)
        s.loops[path]=patch
    else
        patch:ChangeVolume(vol,.22)
        patch:ChangePitch(pitch,.22)
    end
end

local function iceVeins(base,toward,scale,branches)
    local tips,links={},{}
    local function vertex(offset,parent,head,weight)
        tips[#tips+1]={at=base+offset,parent=parent,head=head,weight=weight}
        return #tips
    end
    for arm=1,branches or 4 do
        local phi=(arm-1)*math.pi*2/(branches or 4)+math.atan2(toward.y,toward.x)+.09
        local dir=Vector(math.cos(phi),math.sin(phi),0)
        local side=Vector(-dir.y,dir.x,0)
        local prev=vertex(vector_origin,nil,0,1)
        for step=1,6 do
            local pos=(dir*(step*42)+side*(math.sin(step*1.8+arm)*11))*scale
            local nextPoint=vertex(pos,prev,step/8,1)
            if step>1 and step<6 then
                for sign=-1,1,2 do
                    local twig=pos+(dir*(34-step*2)+side*(sign*(41-step*3)))*scale
                    local branch=vertex(twig,nextPoint,(step+.45)/8,.58)
                    vertex(twig+(dir*20+side*(sign*9))*scale,branch,(step+.85)/8,.3)
                end
            end
            prev=nextPoint
        end
    end
    return {origin=base,points=tips,links=links,cursor=1}
end

local function survey(patch,n,t)
    local pts=patch.points
    for i=patch.cursor,math.min(patch.cursor+n-1,#pts) do
        local point=pts[i]
        local tr=util.TraceLine({start=point.at+up*44,endpos=point.at-up*85,mask=MASK_SOLID_BRUSHONLY})
        if tr.Hit and not tr.StartSolid and not tr.HitSky and tr.HitNormal.z>.62 then
            point.pos=tr.HitPos+tr.HitNormal*1.5
            local parent=pts[point.parent]
            if parent and parent.pos and math.abs(parent.pos.z-point.pos.z)<38 then
                local delta=point.pos-parent.pos
                local side=horizontal(Vector(-delta.y,delta.x,0))
                local wide=side*(.8+2.6*point.weight)
                local thin=side*(.55+1.3*point.weight)
                local p,q=parent.pos,point.pos
                patch.links[#patch.links+1]={from=p,to=q,head=point.head,weight=point.weight,revealed=t,
                    along=horizontal(delta),side=side,seed=i,bed={p-wide,p+wide,q+thin,q-thin},
                    rim={p+up*.19,p+thin+up*.19,q+thin*.7+up*.19,q+up*.19}}
            end
        end
        patch.cursor=i+1
    end
end

local gridSize=480
local streetViewDistance=850
local function streetFloor(at)
    local tr=util.TraceLine({start=at+up*42,endpos=at-up*180,mask=MASK_SOLID_BRUSHONLY})
    if tr.StartSolid then tr=util.TraceLine({start=at+up*8,endpos=at-up*180,mask=MASK_SOLID_BRUSHONLY}) end
    if not tr.Hit or tr.HitSky or tr.StartSolid or tr.HitNormal.z<=.68 then return end
    if tr.HitPos.z<at.z-70 then
        local sky=util.TraceLine({start=tr.HitPos+up*5,endpos=tr.HitPos+up*18000,mask=MASK_SOLID_BRUSHONLY})
        if sky.StartSolid or (sky.Hit and not sky.HitSky) then return end
    end
    return tr.HitPos
end

local function streetPatches(s,floor)
    local gx,gy=math.floor(floor.x/gridSize),math.floor(floor.y/gridSize)
    local layerChanged=not s.floorZ or math.abs(floor.z-s.floorZ)>=70
    if s.gx==gx and s.gy==gy and not layerChanged then return end
    s.gx,s.gy=gx,gy
    if layerChanged then s.floorZ=floor.z end
    local previous=s.cells or {}
    s.cells,s.streets,s.pending,s.surveys={},{},{},{}
    for x=gx-2,gx+2 do
        for y=gy-2,gy+2 do
            local key=x.."/"..y
            local cell=previous[key]
            if cell and layerChanged then
                local patch=cell.patch
                local at=patch and patch.origin
                local foot=at and math.abs(at.z-floor.z)<181 and streetFloor(Vector(at.x,at.y,floor.z))
                if not foot or math.abs(foot.z-at.z)>2 then cell=nil end
            end
            if not cell then
                local seed=math.sin(x*18.3+y*47.2)
                local at=Vector((x+.5)*gridSize+seed*82,(y+.5)*gridSize+math.cos(x*27.4-y*13.9)*76,floor.z)
                cell={seed=seed,at=at}
            end
            s.cells[key]=cell
            if cell.patch then
                local patch=cell.patch
                s.streets[#s.streets+1]=patch
                if patch.cursor<=#patch.points then s.surveys[#s.surveys+1]=patch end
            elseif not cell.sampled then s.pending[#s.pending+1]=cell end
        end
    end
    table.sort(s.pending,function(a,b)return floor:DistToSqr(a.at)>floor:DistToSqr(b.at) end)
end

local function prepareStreet(s,t)
    local cell=table.remove(s.pending)
    if not cell then return end
    cell.sampled=true
    local at,seed=cell.at,cell.seed
    local foot=streetFloor(at)
    if not foot then return end
    local dir=horizontal(s.site-foot)
    local patch=iceVeins(foot,dir,.69+.18*seed,3)
    patch.seed,patch.forward,patch.born=seed,dir,t
    local roof=util.TraceLine({start=foot+up*6,endpos=foot+up*18000,mask=MASK_SOLID_BRUSHONLY})
    patch.outside=roof.HitSky or not roof.Hit
    patch.height=patch.outside and 460 or math.Clamp(roof.HitPos.z-foot.z-4,12,260)
    cell.patch=patch
    s.streets[#s.streets+1]=patch
    s.surveys[#s.surveys+1]=patch
end

local function surveyStreets(s,eye,t)
    local credit=math.min(44,(s.surveyCredit or 0)+math.max(0,t-(s.surveyAt or t))*560)
    s.surveyAt=t
    local budget=math.floor(credit)
    s.surveyCredit=credit-budget
    local jobs=s.surveys
    while jobs and #jobs>0 and budget>0 do
        local nearest,distance=1,eye:DistToSqr(jobs[1].origin)
        for i=2,#jobs do
            local d=eye:DistToSqr(jobs[i].origin)
            if d<distance then nearest,distance=i,d end
        end
        local patch=jobs[nearest]
        local count=math.min(budget,#patch.points-patch.cursor+1)
        local revealed=t
        if distance>=streetViewDistance^2 then
            revealed=s.entered
            patch.born=s.entered
        end
        survey(patch,count,revealed)
        budget=budget-count
        if patch.cursor>#patch.points then table.remove(jobs,nearest) end
    end
end

local function observe(s,eye)
    local tr=util.TraceLine({start=eye,endpos=eye+up*18000,mask=MASK_SOLID_BRUSHONLY})
    s.outside=tr.HitSky or not tr.Hit
    local ground=util.TraceLine({start=eye,endpos=eye-up*1800,mask=MASK_SOLID_BRUSHONLY})
    if not ground.Hit or ground.StartSolid or ground.HitSky or ground.HitNormal.z<.62 then return end
    streetPatches(s,ground.HitPos)
end

local function levels(s,t,a)
    local hushLevel=envelope(t,a.Hush-3,a.Hush,a.Breach-.5,a.Breach)
    local settling=ramp(t-s.entered,0,1.65)
    s.reveal=settling
    s.skyIn=ramp(t-s.entered,0,8)
    local left=a.Breach-t
    s.preludeBeat=0
    for i=#leads,1,-1 do
        if left<=leads[i] then
            s.preludeBeat=(.23+.055*i)*envelope(leads[i]-left,-.02,.10,.17,.81)*settling
            break
        end
    end
    s.charge=(.22*ramp(t,a.Fracture+5,a.Procession+8)+.78*ramp(t,a.Procession+4,a.Hush-6))*
        (1-ramp(t,a.Hush-1,a.Plant+4))*s.skyIn
    s.light=(.25*ramp(t,0,6)+.38*ramp(t,4,a.Procession)+.37*ramp(t,a.Procession,a.Hush-6))*(1-ramp(t,a.Breach+3,a.Ends))*settling
    s.ribbon=envelope(t,a.Aurora-1,a.Fracture+1,a.Hush-1,a.Hush+4)*(1-.85*ramp(t,a.Convergence,a.Hush))*settling
    s.fold=envelope(t,a.Convergence-8,a.Hush-2,a.Breach-.5,a.Breach+2)*settling
    s.frost=envelope(t,4,a.Fracture+2,a.Breach+.6,a.Combat+4)*settling
    s.reverse=envelope(t,a.Fracture,a.Procession,a.Hush-1,a.Hush+2)*settling
    s.after=envelope(t,a.Breach,a.Breach+.7,a.Combat+1,a.Ends)*settling
    s.hush=hushLevel*settling
    local thaw=ramp(t,a.Breach+.8,a.Breach+8)
    local falling=(1-.92*ramp(t,a.Fracture-7,a.Fracture+5))*(1-ramp(t,a.Hush-14,a.Hush-7))
    local gust=(1-.4*ramp(t,0,a.Aurora))*(1-ramp(t,a.Hush-9,a.Hush))
    s.snowScale=Lerp(settling,1,Lerp(thaw,falling,1))
    s.windScale=Lerp(settling,1,Lerp(thaw,gust,1))
    s.pulse,s.pulseAge,s.pulseIndex=0,100,0
    for i,at in ipairs(a.Pulses) do
        if t>=at then
            s.pulseAge=t-at
            s.pulseIndex=i
            s.pulse=envelope(t,at-.01,at+.28,at+.45,at+2.8)
        end
    end
end

function G.ArrivalScene()
    return scene
end

function G.ArrivalWeather()
    if not scene then return 1,1 end
    return scene.snowScale or 1,scene.windScale or 1
end

function G.ArrivalFogScale()
    if not scene or not scene.t then return 1 end
    local a=G.Cfg().Arrival
    return 1-.75*scene.reveal*envelope(scene.t,a.Breach-6,a.Breach-.8,a.Combat+1,a.Breach+10)
end

local prepareSky
local function begin(start,site,id,viewer,t,a)
    G.StopArrival()
    local bearing=math.rad(58+46*math.sin(site.x*.00037+site.y*.00049))
    local heading=Vector(math.cos(bearing),math.sin(bearing),0)
    local s={start=start,site=site,id=id,viewer=viewer,cues=score(a),cursor=1,echoes={},loops={},voices={},tick=0,sample=0,outside=true,
        heading=heading,skyOrigin=site-heading*5260,streets={},pending={},entered=t,
        shifts={a.Fracture,a.Procession,unpack(a.Pulses)}}
    s.sky=prepareSky(s)
    while s.cues[s.cursor] and s.cues[s.cursor].time<t-.34 do s.cursor=s.cursor+1 end
    s.source=ClientsideModel("models/props_junk/PopCan01a.mdl",RENDERGROUP_OTHER)
    if IsValid(s.source) then s.source:SetNoDraw(true) s.source:DrawShadow(false) s.source:SetPos(site+up*118) end
    scene=s
    return s
end

local surveyIce,fingertips
local function update()
    local now=CurTime()
    local a=G.Cfg().Arrival
    local start,site,id=event()
    local viewer=LocalPlayer()
    if start and now>=start+a.Ends then retire(start,id) return end
    if not start or now<start or not IsValid(viewer) or (G.Sidelined and G.Sidelined()) or (MutinyBackrooms and MutinyBackrooms.Client and MutinyBackrooms.Client.inside) then
        if scene then G.StopArrival() end
        return
    end
    local t=now-start
    local s=scene
    if not s or s.start~=start or (id>0 and s.id>0 and s.id~=id) or s.viewer~=viewer then s=begin(start,site,id,viewer,t,a) end
    s.id=id
    if s.site~=site then s=begin(start,site,id,viewer,t,a) end
    s.t=t
    levels(s,t,a)
    local eye=EyePos()
    local arrival=t-math.min(3.6,eye:Distance(site)/1850)
    for i,at in ipairs(s.shifts) do
        if i>(s.shiftHeard or 0) and arrival>=at then
            s.shiftHeard=i
            if arrival-at<.32 and t-s.entered>.4 then
                voice(s,{path=i%2==0 and "physics/glass/glass_sheet_impact_hard2.wav" or glass,
                    volume=.24+.034*i,pitch=106-4*i})
            end
        end
    end
    if t>=a.Breach and not s.delay then s.delay=math.min(5,eye:Distance(site)/1750) end
    if t>=a.Plant then
        local distance=eye:Distance(site)
        s.frontAt=s.frontAt or a.Plant+s.delay
        s.frontAge=t-s.frontAt
        if s.frontAge>=0 and not s.struck then
            s.struck=true
            if s.frontAge<.65 then
                local force=1-ramp(distance,250,3900)
                util.ScreenShake(eye,3+12*force,5,1.1+force,180)
                voice(s,{path=fall,volume=.75+.25*force,pitch=78-12*force,direction=true})
                voice(s,{path="zpn/sfx/zpn_ice_explo.wav",volume=.71+.29*force,pitch=84+9*force,direction=true})
            end
        end
    end
    if now>=s.sample then s.sample=now+.20 observe(s,eye) end
    if #s.pending>0 then prepareStreet(s,t) end
    surveyStreets(s,eye,t)
    if now>=s.tick then
        s.tick=now+.1
        if eye:DistToSqr(site)<4800^2 then
            s.arena=s.arena or iceVeins(site,Vector(1,0,0),2.3)
            survey(s.arena,8,t)
            if not s.plates and t>=a.Breach-4 then s.plates=surveyIce(s.site) end
            if not s.contacts and t>=a.Plant and t<=a.Plant+4.6 then
                s.contacts={}
                local tips=fingertips(s,t-a.Plant<=.37 and t-a.Breach or -1)
                for _,p in ipairs(tips) do
                    local floor=util.TraceLine({start=p+up*90,endpos=p-up*470,mask=MASK_SOLID_BRUSHONLY})
                    if floor.Hit and not floor.StartSolid and not floor.HitSky and floor.HitNormal.z>.5 then
                        s.contacts[#s.contacts+1]=floor.HitPos
                    end
                end
            end
        end
        local quiet=1-.77*ramp(t,a.Breach-34,a.Breach-10)*(1-ramp(t,a.Breach,a.Breach+2))
        local air=(.28+.20*s.ribbon+.33*s.reverse)*(1-s.hush)*s.light*quiet
        loop(s,wind,air*(s.outside and 1 or .42),82+19*s.reverse)
        loop(s,bed,(.18*s.reverse+.45*s.fold+.16*s.after)*(1-s.hush)*quiet,68+14*s.fold)
    end
    if t>=a.Hush and t<a.Breach and not s.hushed then hush(s) s.hushed=true end
    while s.cues[s.cursor] and s.cues[s.cursor].time<=t do
        local cue=s.cues[s.cursor]
        if t-cue.time<.65 then
            if cue.travels then s.echoes[#s.echoes+1]=cue else voice(s,cue) end
        end
        s.cursor=s.cursor+1
    end
    while s.echoes[1] and s.echoes[1].time+s.delay<=t do
        local cue=table.remove(s.echoes,1)
        if t-cue.time-s.delay<.65 then voice(s,cue) end
    end
end

hook.Add("Think",ID,update)
hook.Add("ShutDown",ID,G.StopArrival)
hook.Add("PreCleanupMap",ID,G.StopArrival)

local pen=Color(255,255,255)
local function tint(c,alpha)
    pen.r,pen.g,pen.b,pen.a=c.r,c.g,c.b,math.Clamp(alpha,0,255)
    return pen
end

local vertex=Vector()
local ribbonRows={}
for i=0,48 do ribbonRows[i]={} end
local function ribbonPoint(x,y,z,fringe,band,alpha)
    vertex:SetUnpacked(x,y,z)
    mesh.Position(vertex)
    mesh.Color(fringe and 145+band*12 or 76,fringe and 115 or 229,fringe and 248 or 178+band*18,math.Clamp(alpha,0,255))
    mesh.AdvanceVertex()
end

local function curtain(t,yaw,band,strength,fold,auroraAt)
    local steps=48
    local radius=6500+band*480
    local twist=t*.081+band*2.04
    local extent=math.pi*(1.06-fold*.91)
    for i=0,steps do
        local k=i/steps
        local arc=yaw+(k-.5)*2*extent+band*.18*(1-fold)
        local wave=math.sin(k*21+twist)+.42*math.sin(k*47-twist)
        local r=radius+wave*390
        local z=800+band*655+math.sin(k*14+twist)*620+wave*226
        local arrival=auroraAt+(band-1)*4.3+14*math.abs(math.sin(k*math.pi*1.28-band*.82))
        local b=math.sin(math.pi*k)^.4*strength*(.52+.48*math.sin(k*66+wave*3-twist)^2)*ramp(t,arrival,arrival+11)
        local row=ribbonRows[i]
        row.x,row.y,row.z=math.cos(arc)*r,math.sin(arc)*r,z
        row.top,row.alpha=z+1500+wave*450,b
    end
    for strip=1,3 do
        mesh.Begin(MATERIAL_TRIANGLE_STRIP,steps*2)
        for i=0,steps do
            local r=ribbonRows[i]
            if strip==1 then
                ribbonPoint(r.x*1.02,r.y*1.02,r.z-260,false,band,0)
                ribbonPoint(r.x,r.y,r.z,false,band,210*r.alpha)
            elseif strip==2 then
                ribbonPoint(r.x,r.y,r.z,false,band,210*r.alpha)
                ribbonPoint(r.x*.98,r.y*.98,r.z+230,true,band,148*r.alpha)
            else
                ribbonPoint(r.x*.98,r.y*.98,r.z+230,true,band,148*r.alpha)
                ribbonPoint(r.x*.86,r.y*.86,r.top,true,band,0)
            end
        end
        mesh.End()
    end
end

local shelf = CreateMaterial("mutiny_winter_shelf","UnlitGeneric",{
    ["$basetexture"]="color/white", ["$vertexcolor"]="1", ["$vertexalpha"]="1", ["$translucent"]="1", ["$nocull"]="1"
})
local clouds={}
for i,texture in ipairs({"particle/smokesprites0199","particle/smokesprites0661","particle/smokesprites0463"}) do
    clouds[i]=CreateMaterial("mutiny_winter_cloudbank"..i,"UnlitGeneric",{
        ["$basetexture"]=texture,["$vertexcolor"]="1",["$vertexalpha"]="1",["$translucent"]="1",["$nocull"]="1"
    })
end
local shadowBank, snowBank, sunlitBank=Color(70,91,115),Color(151,174,190),Color(209,221,226)
local cloudFace = {
    {-.095,32,53,75,0}, {-.041,109,137,155,93}, {0,136,160,176,180},
    {.035,101,129,149,218},{.10,53,83,111,249},{.22,26,44,65,250},
    {.38,36,54,78,220},{.57,67,86,112,157},{.80,75,94,123,0}
}
local cloudSamples=52
local cloudRows={}
for i=0,cloudSamples do cloudRows[i]={} end

local skySteps={-.35,.08,.17,.27,.37,.47,1.05,1.57}
local shades={{43,65,91,170},{68,88,114,175},{62,82,109,177},{56,76,103,179},
    {50,69,97,182},{44,63,91,184},{20,36,58,210},{17,29,50,223}}
local dome={}
for i=0,24 do
    local theta=i*math.pi/12
    dome[i]={theta=theta,colour={}}
    for j,e in ipairs(skySteps) do
        local r=42000*math.cos(e)
        dome[i][j]=Vector(r*math.cos(theta),r*math.sin(theta),42000*math.sin(e))
        dome[i].colour[j]={}
    end
end
local function overcast(s,a)
    render.SetMaterial(shelf)
    local storm=(.3*ramp(s.t,9,a.Procession+2)+.7*ramp(s.t,a.Procession-9,a.Hush-9))*
        (1-ramp(s.t,a.Breach-1,a.Plant+4))
    local echo=envelope(s.t,a.Breach-.75,a.Plant+1.4,a.Breach+7,a.Ends)
    local spread=ramp(s.t,a.Breach,a.Ends)
    for i=0,24 do
        local row=dome[i]
        local angle=row.theta
        local swell=math.sin(angle*3-s.t*.041)+.45*math.cos(angle*5+s.t*.053)
        local latitude=.207+.057*swell+.037*math.sin(s.t*.067-angle)
        local light=.62+.38*math.cos(angle*2+s.t*.048)^2
        for j,e in ipairs(skySteps) do
            local band=1-ramp(math.abs(e-latitude),.022,.20)
            local core=band^3
            local trail=echo*(1-ramp(math.abs(e-.105-.31*spread-.033*swell),.025,.2))
            local c,v=shades[j],row.colour[j]
            local stroke=.18*s.preludeBeat*light*(.27+.73*band)
            v[1]=c[1]+storm*light*(42*band+21*core)+57*trail+37*stroke
            v[2]=c[2]+storm*light*(75*band+31*core)+73*trail+46*stroke
            v[3]=c[3]+storm*light*(62*band+28*core)+59*trail+45*stroke
        end
    end
    for j=1,#skySteps-1 do
        mesh.Begin(MATERIAL_TRIANGLE_STRIP,48)
        for i=0,24 do
            for row=j,j+1 do
                local c=dome[i].colour[row]
                mesh.Position(dome[i][row])
                mesh.Color(c[1],c[2],c[3],shades[row][4]*s.light*s.skyIn)
                mesh.AdvanceVertex()
            end
        end
        mesh.End()
    end
end

local function underlight(s,p)
    if s.charge<=0 then return 0 end
    local x=(p.x*s.heading.x+p.y*s.heading.y)*.00047
    local y=(p.y*s.heading.x-p.x*s.heading.y)*.00065
    local wave=y+.48*x+.00061*p.z+.74*math.sin(x*1.67+y*.84)-s.t*.091
    local lit=math.max(0,1-1.48*math.abs(math.sin(wave)))
    return lit*lit*s.charge
end

local function litCloud(s,p,col,alpha)
    local light=underlight(s,p)
    local core=light*light
    pen.r=math.min(255,col.r*(1-.36*s.charge)+44*light+47*core)
    pen.g=math.min(255,col.g*(1-.23*s.charge)+90*light+17*core)
    pen.b=math.min(255,col.b*(1-.08*s.charge)+51*light+8*core)
    pen.a=math.Clamp(alpha,0,255)
    return pen
end

local function snowShelf(s,dir,a,viewDir,eye)
    local draw=(.20*ramp(s.t,.5,7)+.36*ramp(s.t,5,a.Fracture+3)+.44*ramp(s.t,a.Fracture,a.Convergence))*
        (1-ramp(s.t,a.Plant+2,a.Ends))*s.reveal*s.skyIn
    if draw<1/1024 then return end
    local lift=ramp(s.t,0,a.Procession)
    local pull=ramp(s.t,a.Procession,a.Hush)
    local burst=ramp(s.t,a.Plant,a.Plant+4.6)
    local heading=math.atan2(dir.y,dir.x)
    local bearing=heading-.63*(1-lift)+.15*math.sin(s.t*.15)*(1-pull)
    local elevation=math.rad(30+15*lift-21*pull+14*burst)
    local axis=Vector(math.cos(bearing)*math.cos(elevation),math.sin(bearing)*math.cos(elevation),math.sin(elevation))
    local side=Vector(-math.sin(bearing),math.cos(bearing),0)
    local vert=axis:Cross(side)
    local cut=eye:Dot(viewDir)
    local function facing(p,width)
        return ramp(p:Dot(viewDir)-cut,-width*.93,-width*.42)
    end
    local aperture=.53+.07*lift-.46*pull-.035*s.hush+1.27*burst
    local time=s.t-math.max(0,s.t-a.Hush)*.94+math.max(0,s.t-a.Breach)*.94
    for i=0,cloudSamples do
        local q=i*2*math.pi/cloudSamples
        local knot=q-time*.043
        local swell=.042*math.sin(knot*3+.9)+.026*math.sin(knot*7-.4)+.014*math.cos(knot*13+.7)
        local row=cloudRows[i]
        row.theta=q
        row.r=aperture+swell*(1-.56*pull)
        row.billow=.5+.5*math.cos(knot*7-.4)
        row.sun=.45+.55*(.5+.5*math.cos(q+1.1))^2
    end
    local force=.6+.4*lift
    for index=0,cloudSamples do
        local row=cloudRows[index]
        for j,layer in ipairs(cloudFace) do
            local roll=layer[1]
            local span=row.r+roll*(.8+row.billow*.33)
            local tilt=row.theta+.44*roll-.11*row.billow
            local along=math.cos(span)
            local across=math.sin(span)*math.cos(tilt)
            local high=math.sin(span)*math.sin(tilt)
            local p=row[j] or Vector()
            row[j]=p
            p:SetUnpacked(6900*(axis.x*along+side.x*across+vert.x*high),
                6900*(axis.y*along+side.y*across+vert.y*high),6900*(axis.z*along+vert.z*high))
        end
        row.glow=underlight(s,row[4])
    end
    local function vertexAt(row,j)
        local layer=cloudFace[j]
        local light=(.79+.21*row.billow)*(.76+.24*row.sun)+.18*math.max(0,1-math.abs(layer[1])*9)*burst
        mesh.Position(row[j])
        mesh.Color(layer[2]*light*(1-.32*s.charge)+65*row.glow,layer[3]*light*(1-.2*s.charge)+95*row.glow,
            layer[4]*light*(1-.06*s.charge)+60*row.glow,layer[5]*force*draw)
        mesh.AdvanceVertex()
    end
    render.SetMaterial(shelf)
    for j=1,#cloudFace-1 do
        mesh.Begin(MATERIAL_TRIANGLE_STRIP,cloudSamples*2)
        for i=0,cloudSamples do
            vertexAt(cloudRows[i],j)
            vertexAt(cloudRows[i],j+1)
        end
        mesh.End()
    end
    for j=1,3 do
        render.SetMaterial(clouds[j])
        for i=1,22 do
            local row=cloudRows[(math.floor(i*cloudSamples/22)+j)%cloudSamples]
            local angle=row.theta+.08*j
            local span=row.r+(3-j)*.15+.055*math.sin(i*3.12+j+time*.08)
            local p=(axis*math.cos(span)+(side*math.cos(angle)+vert*math.sin(angle))*math.sin(span))*6820
            local width=(1590+row.billow*1070)*(1.3-j*.13)
            local col=j==1 and shadowBank or (j==2 and snowBank or sunlitBank)
            local alpha=draw*(j==3 and (78+62*row.sun) or 223)
            local vis=facing(p,width)
            if vis>.002 then
                render.DrawQuadEasy(p,-p:GetNormalized(),width,width*(.72+.18*row.billow),litCloud(s,p,col,alpha*vis),i*83+j*47-time*(.7+j*.17))
            end
        end
    end
    render.SetMaterial(clouds[1])
    for arm=1,3 do
        for i=0,22 do
            local u=i/22
            local curl=(1-u)^2
            local angle=arm*2.0944+.29*time*.12+3.45*u+.13*math.sin(arm*8+u*11+time*.07)
            local span=aperture*(.96+.15*curl)+.91*u+.07*math.sin(angle*4+arm)
            local c=(axis*math.cos(span)+(side*math.cos(angle)+vert*math.sin(angle))*math.sin(span))*6770
            local width=(560+870*u)*(1+.24*math.sin(u*21+arm*2.2))
            local opacity=(.38+.62*math.sin(math.pi*u))*(1-.7*burst)*draw
            local vis=facing(c,width*1.4)
            if vis>.002 then
                render.DrawQuadEasy(c,-c:GetNormalized(),width*1.4,width*.85,litCloud(s,c,snowBank,158*opacity*vis),arm*110+i*17-time)
            end
        end
    end
    render.SetMaterial(clouds[3])
    for i=1,32 do
        local theta=i*math.pi/16+.21*math.sin(time*.065+i*.48)
        local x,y=math.cos(theta),math.sin(theta)
        local back=math.Clamp(.77-(x*dir.x+y*dir.y),0,1)
        if back>.01 then
            local altitude=.29+.14*math.sin(i*1.08-time*.075)+.19*lift-.11*pull+.15*burst
            local center=Vector(x*6200,y*6200,altitude*6200)
            local width=1860+450*math.sin(i*13.7)
            local vis=facing(center,width)
            if vis>.002 then
                render.DrawQuadEasy(center,-center:GetNormalized(),width,width*.55,litCloud(s,center,snowBank,185*draw*back*vis),math.sin(theta*5+time*.12)*23)
            end
        end
    end
end

local corniceRows={}
local splinters={
    {-.43,.89,.32,-.21}, {.22,.62,.22,.19}, {-.91,.20,.11,.08},
    {-.75,.13,.07,.12}, {-.13,.12,.09,-.05}, {.46,.16,.10,.11}
}
for i=0,42 do
    local x=i/8-3.85
    corniceRows[i]={x=x,cliff=355+145*math.sin(x*3.1)+81*math.sin(x*11+.5),
        fade=(1-ramp(x,.64,1.4))*ramp(x,-3.85,-3.15),
        edge=Vector(),brow=Vector(),crown=Vector(),sky=Vector(),under=Vector()}
end
local shardShape={
    {-.88,.19,.04},{-.22,-.69,.06},{.74,-.37,.025},{.98,.40,.11},
    {-.75,.16,-.35},{-.39,-.63,-.42},{.56,-.33,-.30},{.80,.37,-.27},
    {-.42,-.02,-.55},{-.10,-.41,-.72},{.34,-.12,-.59},{-.22,-.16,-1},
}
local shardLight={{207,229,231},{99,154,178},{42,76,103}}
local shardFaces={
    {1,5,2,2},{5,6,2,2},{2,6,3,1},{6,7,3,1},{3,7,4,3},{7,8,4,3},
    {5,9,6,2},{9,10,6,3},{6,10,7,1},{7,10,11,2},{7,11,8,3},
    {9,12,10,2},{10,12,11,1}
}
local shardPoints={}
for j=1,#shardShape do shardPoints[j]=Vector() end
local function glassVertex(p,u,v,r,g,b,alpha)
    mesh.Position(p)
    mesh.TexCoord(0,u,v)
    mesh.Color(r,g,b,alpha)
    mesh.AdvanceVertex()
end

local faultPaths={}
for i,span in ipairs({{-3.2,-1.1},{-1.45,.31},{.4,-.96}}) do
    local path={}
    for n=0,16 do
        local u=n/16
        local jolt=math.sin(n*8.83+i)*.019+math.sin(n*2.42+i)*.011
        path[#path+1]={x=Lerp(u,span[1],span[2])+jolt,z=.43+.26*math.sin(u*4+i)+.10*math.sin(n*4.17+i),u=u}
    end
    faultPaths[i]=path
end

local function shelfFaults(s,a,lip,along,side,opacity)
    local times={a.Fracture-3,a.Procession+2,a.Convergence-7}
    render.SetMaterial(shelf)
    for i,path in ipairs(faultPaths) do
        local age=s.t-times[i]
        local head=ramp(age,0,13-i)
        if head<=0 then continue end
        local brow={}
        for j,node in ipairs(path) do
            local toe=lip(node.x)
            local depth=355+145*math.sin(node.x*3.1)+81*math.sin(node.x*11+.5)
            brow[j]=toe+along*(160*node.z-54)+up*(depth*node.z)
        end
        mesh.Begin(MATERIAL_TRIANGLES,(#path-1)*6)
        for j=1,#path-1 do
            local n=path[j]
            local k=math.Clamp((head-n.u)*16,0,1)
            local p=brow[j]
            local q=LerpVector(k,p,brow[j+1])
            local branch=math.sin(j*12.24+i*6)
            local open=opacity*k
            local pulse=(1-ramp(head-n.u,0,.28))*(1-ramp(age,10,16))
            local edge=up*(13+9*math.abs(branch)+8*s.fold)
            local mid=LerpVector(.51,p,q)
            local fork=mid+side*(44*branch)+up*(39+34*math.abs(branch))*(branch<0 and -1 or 1)
            local shade=233*open
            local glow=(128+115*pulse)*open
            glassVertex(p-edge,0,0,20,45,61,shade) glassVertex(q-edge,0,0,20,45,61,shade) glassVertex(q+edge,0,0,25,49,64,shade)
            glassVertex(q+edge,0,0,25,49,64,shade) glassVertex(p+edge,0,0,25,49,64,shade) glassVertex(p-edge,0,0,20,45,61,shade)
            glassVertex(p,0,0,141,205,219,glow) glassVertex(q,0,0,171,230,236,glow) glassVertex(q+edge*.38,0,0,198,241,240,glow)
            glassVertex(q+edge*.38,0,0,198,241,240,glow) glassVertex(p+edge*.44,0,0,185,234,240,glow) glassVertex(p,0,0,141,205,219,glow)
            glassVertex(mid+side*10,0,0,27,53,67,shade) glassVertex(fork,0,0,36,73,86,shade) glassVertex(mid-side*8,0,0,27,53,67,shade)
            glassVertex(mid,0,0,166,223,232,glow) glassVertex(fork,0,0,136,195,204,glow*.4) glassVertex(mid+side*3,0,0,166,223,232,glow)
        end
        mesh.End()
        local shedding=envelope(age,0,1,12-i,17-i)*opacity
        if shedding>.005 then
            render.SetMaterial(clouds[2])
            for j=1,6 do
                local u=math.max(0,head-j*.025)
                local index=math.min(16,1+math.floor(u*16))
                local point=LerpVector(u*16-index+1,brow[index],brow[index+1])
                local fall=(age*.34+j*.62)%1
                local drift=math.sin(fall*math.pi)*shedding
                point=point-along*(30+57*fall)+side*(math.sin(j*6+i)*46*fall)-up*(25+345*fall*fall)
                render.DrawQuadEasy(point,-along,121+340*fall,112+270*fall,tint(white,152*drift),j*57+fall*14)
            end
            render.SetMaterial(shelf)
        end
    end
end

local function iceCornice(s,dir,a)
    local age=s.t
    local opacity=envelope(age,a.Aurora+1,a.Fracture+7,a.Breach-9,a.Breach+.5)*s.reveal*s.skyIn
    if opacity<1/1024 then return end
    local pull=ramp(age,a.Fracture-2,a.Hush-3)
    local heading=math.atan2(dir.y,dir.x)-.32*(1-pull)
    local along=Vector(math.cos(heading),math.sin(heading),0)
    local side=Vector(-along.y,along.x,0)
    local centre=along*5740+up*(3560-640*pull)
    local width=1990-410*pull
    local function lip(x,target)
        local arc=190*x*x+160*math.sin(x*3)
        target=target or Vector()
        target:SetUnpacked(centre.x+side.x*width*x+along.x*arc,centre.y+side.y*width*x+along.y*arc,
            centre.z+166*x*x+180*x+175*math.sin(x*3.8+age*.048)+37*math.sin(x*21))
        return target
    end
    local function offset(p,forward,height,target)
        target:SetUnpacked(p.x+along.x*forward,p.y+along.y*forward,p.z+height)
    end
    for i=0,42 do
        local row=corniceRows[i]
        local toe=lip(row.x,row.edge)
        offset(toe,160,row.cliff,row.brow)
        offset(toe,730,row.cliff+610+220*math.sin(row.x*2),row.crown)
        offset(toe,1300,row.cliff+1430,row.sky)
        offset(toe,325,-80-52*math.sin(row.x*9),row.under)
        row.alpha=opacity*row.fade
    end
    render.SetMaterial(shelf)
    for layer=1,3 do
        mesh.Begin(MATERIAL_TRIANGLE_STRIP,84)
        for i=0,42 do
            local r=corniceRows[i]
            if layer==1 then
                glassVertex(r.sky,0,0,47,68,88,0)
                glassVertex(r.crown,0,0,55,77,96,225*r.alpha)
            elseif layer==2 then
                glassVertex(r.crown,0,0,55,77,96,225*r.alpha)
                glassVertex(r.brow,0,0,112,141,153,248*r.alpha)
            else
                glassVertex(r.under,0,0,45,68,86,0)
                glassVertex(r.edge,0,0,54,99,124,235*r.alpha)
            end
        end
        mesh.End()
    end
    render.SetMaterial(ice)
    mesh.Begin(MATERIAL_TRIANGLE_STRIP,84)
    for i=0,42 do
        local r=corniceRows[i]
        glassVertex(r.brow,i/11,.13,194,214,218,222*r.alpha)
        glassVertex(r.edge,i/11,.65,53,96,124,245*r.alpha)
    end
    mesh.End()

    mesh.Begin(MATERIAL_TRIANGLES,#splinters*#shardFaces)
    for i,shard in ipairs(splinters) do
        local x,depth,span,lean=shard[1],shard[2],shard[3],shard[4]
        local grow=ramp(age,a.Aurora+2+i*.17,a.Fracture+7+i*.24)
        local base=lip(x)+up*135-along*45
        local wide=width*span
        local h=(75+1650*depth*grow)*(1-.25*pull)
        local weight=245*opacity
        for j,node in ipairs(shardShape) do
            local across,forward=wide*(node[1]-lean*node[3]),wide*node[2]
            shardPoints[j]:SetUnpacked(base.x+side.x*across+along.x*forward,
                base.y+side.y*across+along.y*forward,base.z+h*node[3])
        end
        local slide=(i*.17)%.33
        for _,face in ipairs(shardFaces) do
            local shade=shardLight[face[4]]
            for k=1,3 do
                local j=face[k]
                local node=shardShape[j]
                glassVertex(shardPoints[j],.25+slide+node[1]*.12+node[2]*.045,.26-node[3]*.25,
                    shade[1],shade[2],shade[3],weight)
            end
        end
    end
    mesh.End()
    shelfFaults(s,a,lip,along,side,opacity)
    render.SetMaterial(clouds[2])
    for i=1,18 do
        local phase=(age*.041+i*.618)%1
        local x=i*.253-3.78+phase*.08
        local p=lip(x)+along*260+up*(480+phase*135+115*math.sin(i*7))
        local blend=opacity*(1-ramp(x,.5,1.1))*envelope(phase,0,.12,.88,1)
        render.DrawQuadEasy(p,-p:GetNormalized(),1420,840,tint(shadowBank,178*blend),i*59+phase*8)
    end
    render.SetMaterial(snow)
    for i=1,18 do
        local tooth=splinters[1+i%2]
        local phase=(age*.31+i*.618)%1
        local spread=(1-phase)^2
        local p=lip(tooth[1])+side*(math.sin(i*13.7+phase*3)*(55+290*spread))
            -up*(350+tooth[2]*990+spread*700)-along*100
        local size=15+13*math.sin(math.pi*phase)
        render.DrawSprite(p,size,size,tint(white,204*opacity*math.sin(math.pi*phase)))
    end
end

local function prism(base,along,side,width,height,slant,alpha)
    local bottom=base-along*(width*.28)
    local left=base-side*width
    local right=base+side*width*.71
    local back=base+along*(width*.72)
    local ridge=base+side*(slant*.51)+up*(height*.61)-along*(width*.32)
    local tip=base+side*slant+up*height
    local function face(p,q,r,shade)
        local c=shardLight[shade]
        glassVertex(p,0,0,c[1],c[2],c[3],alpha)
        glassVertex(q,1,0,c[1],c[2],c[3],alpha)
        glassVertex(r,.58,1,c[1],c[2],c[3],alpha)
    end
    face(left,bottom,ridge,2)
    face(left,ridge,tip,1)
    face(bottom,right,ridge,3)
    face(ridge,right,tip,2)
    face(right,back,tip,3)
    face(back,left,tip,1)
end

local function calvingCrown(s,a)
    local age=s.t
    if age<a.Convergence or age>=a.Breach+1.075 then return end
    local site=s.site-s.skyOrigin
    local yaw=math.atan2(s.heading.y,s.heading.x)
    render.SetMaterial(ice)
    mesh.Begin(MATERIAL_TRIANGLES,60)
    for i=1,10 do
        local angle=yaw+i*math.pi*.2
        local outward=Vector(math.cos(angle),math.sin(angle),0)
        local sideways=Vector(-outward.y,outward.x,0)
        local strike=age-(a.Breach-11+i)
        local drop=ramp(strike,0,.86)
        local grow=ramp(age,a.Convergence+i*.58,a.Breach-15)
        local radius=(1350+190*math.cos(i*17.41))*(1-.79*drop)
        local altitude=(2510+200*math.sin(i*9.7))*(1-drop)+380*drop
        local base=site+outward*radius+up*altitude
        local lit=1-ramp(strike,.45,.83)
        prism(base,outward,sideways,111+23*math.cos(i*1.7),-(325+310*grow+120*math.sin(i*5.1)),80*math.sin(i*2.4),
            245*grow*lit*s.reveal*s.skyIn)
    end
    mesh.End()
    render.SetMaterial(clouds[2])
    for i=1,10 do
        local since=age-(a.Breach-11+i)
        if since>0 and since<2.075 then
            local angle=yaw+i*math.pi*.2
            local dir=Vector(math.cos(angle),math.sin(angle),0)
            local side=Vector(-dir.y,dir.x,0)
            for n=0,5 do
                local drift=ramp(since-n*.095,0,.98)
                local pos=site+dir*((1350+190*math.cos(i*17.41))*(1-.79*drift))
                    +side*(n*21*math.sin(n*4+i))+up*((2510+200*math.sin(i*9.7))*(1-drift)+400*drift)
                local w=115+360*drift+n*25
                local wake=envelope(since-n*.095,0,.20,.50,1.6)
                render.DrawQuadEasy(pos,-dir,w,w*.67,tint(white,155*wake*(1-n*.085)*s.reveal*s.skyIn),n*77)
            end
        end
    end
end

local halo=CreateMaterial("mutiny_winter_halo","UnlitGeneric",{
    ["$basetexture"]="color/white",["$vertexcolor"]="1",["$vertexalpha"]="1",["$additive"]="1",["$nocull"]="1"
})
local virga=CreateMaterial("mutiny_winter_virga","UnlitGeneric",{
    ["$basetexture"]="color/white",["$vertexcolor"]="1",["$vertexalpha"]="1",["$translucent"]="1",["$nocull"]="1"
})
local haloBands={
    {-.10,225,164,126,0},{-.028,242,200,162,50},{0,245,223,193,140},
    {.032,178,211,236,98},{.087,132,166,222,35},{.19,125,164,199,0}
}
local rainRows={{0,.52,0},{.22,1,.94},{.56,.77,.67},{.83,.45,.28},{1,.19,0}}
local skySamples=72

local function skyVertex(p,r,g,b,a)
    mesh.Position(p)
    mesh.Color(r,g,b,a)
    mesh.AdvanceVertex()
end

local function cloudSeams(centre,dir,side)
    local paths={}
    local function pathAt(points,born,duration,width)
        local path={born=born,duration=duration,mid=points[math.ceil(#points*.5)],radius=0}
        for i,p in ipairs(points) do
            local k=(i-1)/(#points-1)
            local w=width*(.6+.4*math.cos(k*13)^2)
            path[i]={p-up*w,p-up*(w*.12),p+up*(w*.045),p+up*(w*1.6),
                weight=math.sin(k*math.pi)^.6*(.45+.55*math.sin(k*8.9+.4)^2)}
            path.radius=math.max(path.radius,path.mid:Distance(p)+w*2)
        end
        paths[#paths+1]=path
    end
    for i=1,6 do
        local offset=.36+(i-1)*math.pi/3+.10*math.sin(i*1.7)
        local born=42+(i*6.2)%22
        local points={}
        for j=0,19 do
            local k=j/19
            local angle=offset+(k-.5)*1.17
            local radial=dir*math.cos(angle)+side*math.sin(angle)
            local height=7000+1250*math.sin(k*5.3+i*2.1)+620*math.sin(k*12.7+i)+210*math.sin(j*3.91+i)
            points[#points+1]=centre+radial*(15750+950*math.cos(k*6+i))+up*height
        end
        pathAt(points,born,22,300)
        for n,index in ipairs({7,13}) do
            local root=points[index]
            local tangent=(points[index+1]-root):GetNormalized()
            local branch={}
            for j=0,6 do
                local k=j/6
                branch[#branch+1]=root+tangent*(k*(2150+360*n))+up*((n==1 and 1 or -1)*
                    (k*(1450+240*math.sin(i+k*5))+170*math.sin(j*2.7)*k))
            end
            pathAt(branch,born+(index-1)/19*22,7+n,134)
        end
    end
    return paths
end

prepareSky=function(s)
    local centre=s.site-s.skyOrigin
    local side=Vector(-s.heading.y,s.heading.x,0)
    local axis=s.heading*.88+up*.475
    local upright=axis:Cross(side)
    local light=centre+axis*28600
    local sky={halo={},banks={},visible={},wake={},centre=centre,seams=cloudSeams(centre,s.heading,side)}
    for i=0,skySamples do
        local theta=(i%skySamples)*math.pi*2/skySamples
        local x,z=math.cos(theta),math.sin(theta)
        local spread=side*x+upright*z
        local dog=math.max(0,1-math.abs(z)*3.2)^3
        local gaps=.70+.18*math.sin(theta*3+.6)+.12*math.cos(theta*6-1.2)
        local row={delay=2.5+(1-math.abs(x))*13+(x<0 and 4.2 or 0),dog=dog,
            weight=gaps*(.37+.63*ramp(z,-.7,.39))+.40*dog}
        for j,band in ipairs(haloBands) do row[j]=light+spread*(11560*(1+band[1]*(1+.85*dog))) end
        sky.halo[i]=row
        local outward=s.heading*x+side*z
        sky.wake[i]={dir=outward,radius=1+.056*math.sin(theta*3+.4)+.04*math.sin(theta*7),
            top=290*math.sin(theta*3-.8)+165*math.cos(theta*6),light=.55+.45*math.sin(theta*3+.7)^2,
            lower=Vector(),rim=Vector(),upper=Vector()}
    end
    local bearings={-2.84,-2.04,-1.25,-.58,.14,.95,1.82,2.56}
    for i,angle in ipairs(bearings) do
        local normal=s.heading*math.cos(angle)+side*math.sin(angle)
        local across=Vector(-normal.y,normal.x,0)
        local bank=centre+normal*(19600+1400*math.sin(i*3.4))+up*(11800+1950*math.sin(i*1.89))
        for k=1,5 do
            local sweep=(k-3)*1450+290*math.sin(i+k*5)
            local top=bank+across*sweep+up*(310*math.sin(k+i*3)+360*math.cos(k*.94))
            local phase=i*5.67+k*1.49
            local strand={top=top,across=across,normal=normal,phase=phase,born=10+((i*5.2)%24)+k*1.8,
                width=890+405*math.sin(phase),length=6500+1800*math.sin(k*.9+i),bend=2400+1180*math.cos(i*3+k*.5),
                shade=math.sin(i*1.2+k*.83),brightness=.61+.39*math.cos(k*.65+i)^2}
            strand.centre=top-up*(strand.length*.5)-normal*2100+across*(strand.bend*.5)
            strand.radius=strand.length*.5+3730
            for j=1,#rainRows do strand[j]={Vector(),Vector(),Vector()} end
            sky.banks[#sky.banks+1]=strand
        end
    end
    return sky
end

local function iceHalo(s,a)
    local fade=s.skyIn*(1-ramp(s.t,a.Convergence-11,a.Hush-4))
    if fade<=0 or s.t<=2.5 then return end
    local rows=s.sky.halo
    for i=0,skySamples do
        local r=rows[i]
        local wide=ramp(s.t,r.delay,r.delay+20)
        r.alpha=fade*(wide*r.weight+.35*r.dog*ramp(s.t,r.delay+8,r.delay+30))
    end
    render.SetMaterial(halo)
    for j=1,#haloBands-1 do
        mesh.Begin(MATERIAL_TRIANGLE_STRIP,skySamples*2)
        for i=0,skySamples do
            local r=rows[i]
            for k=j,j+1 do
                local band=haloBands[k]
                skyVertex(r[k],band[2],band[3],band[4],band[5]*r.alpha)
            end
        end
        mesh.End()
    end
end

local function snowVirga(s,a,viewDir,eye)
    local fade=s.skyIn*(1-ramp(s.t,a.Hush-10,a.Plant+3))
    local pull=ramp(s.t,a.Procession,a.Hush-6)
    if fade<=0 or s.t<11.8 then return end
    local count=0
    local visible=s.sky.visible
    local nearPlane=eye:Dot(viewDir)
    for _,strand in ipairs(s.sky.banks) do
        if s.t>strand.born and strand.centre:Dot(viewDir)+strand.radius>=nearPlane then
            count=count+1
            visible[count]=strand
        end
    end
    if count==0 then return end
    render.SetMaterial(virga)
    mesh.Begin(MATERIAL_QUADS,count*8)
    for i=1,count do
        local strand=visible[i]
        local top,side,normal=strand.top,strand.across,strand.normal
        local age=s.t-strand.born
        local growth=ramp(age,0,24)
        local wave=math.sin(s.t*.047+strand.phase)
        local opacity=fade*strand.brightness*growth
        local r,g,b=143+strand.shade*33,174+strand.shade*21,192+strand.shade*11
        for j,row in ipairs(rainRows) do
            local u=row[1]
            local width=strand.width*row[2]*(.38+.62*growth)
            local shear=strand.bend*u*u+wave*(180+410*u)+math.sin(strand.phase+u*6+s.t*.069)*420*u
            local inward=(290+4300*pull)*u*u
            local x,y=top.x+side.x*shear-normal.x*inward,top.y+side.y*shear-normal.y*inward
            local z=top.z-u*strand.length*(.12+.88*growth)+500*wave*u
            local points=strand[j]
            points[1]:SetUnpacked(x-side.x*width,y-side.y*width,z+width*.12)
            points[2]:SetUnpacked(x,y,z)
            points[3]:SetUnpacked(x+side.x*width,y+side.y*width,z-width*.12)
            points.alpha=143*opacity*row[3]
        end
        for j=1,4 do
            local above,below=strand[j],strand[j+1]
            for k=1,2 do
                skyVertex(above[k],r,g,b,k==2 and above.alpha or 0)
                skyVertex(above[k+1],r,g,b,k==1 and above.alpha or 0)
                skyVertex(below[k+1],r,g,b,k==1 and below.alpha or 0)
                skyVertex(below[k],r,g,b,k==2 and below.alpha or 0)
            end
        end
    end
    mesh.End()
end

local seamColours={{36,59,86,0},{36,63,89,159},{223,241,230,216},{119,193,221,0}}
local function cloudBreaks(s,eye,viewDir)
    if s.charge<=0 then return end
    local plane=eye:Dot(viewDir)
    render.SetMaterial(shelf)
    for _,path in ipairs(s.sky.seams) do
        if s.t>path.born and path.mid:Dot(viewDir)+path.radius>=plane then
            local head=(s.t-path.born)/path.duration
            for i,row in ipairs(path) do
                local distance=head-(i-1)/(#path-1)
                local open=ramp(distance,0,.24)
                local hot=(1-ramp(distance,.13,.65))*.48+.52
                local roll=.81+.19*math.cos((i-1)*.54-s.t*.16)
                row.alpha=s.charge*row.weight*open*hot*roll
            end
            for j=1,3 do
                mesh.Begin(MATERIAL_TRIANGLE_STRIP,(#path-1)*2)
                for _,row in ipairs(path) do
                    for k=j,j+1 do
                        local c=seamColours[k]
                        skyVertex(row[k],c[1],c[2],c[3],c[4]*row.alpha)
                    end
                end
                mesh.End()
            end
        end
    end
end

local function breachWake(s,a)
    local strength=envelope(s.t,a.Breach-7,a.Breach+.9,a.Plant+2,a.Ends-.15)*s.skyIn
    if strength<=0 then return end
    local age=s.t-a.Breach
    local spread=ramp(age,-.7,a.Ends-a.Breach)
    local radius=1040+27000*spread
    local height=4000+650*ramp(age,-7,0)+2900*spread
    local width=140+1460*spread
    local rows=s.sky.wake
    local centre=s.sky.centre
    for i=0,skySamples do
        local row=rows[i]
        local h=centre.z+height+row.top*(.65+1.9*spread)
        local d=radius*row.radius
        local x,y=row.dir.x,row.dir.y
        row.lower:SetUnpacked(centre.x+x*(d-width*.8),centre.y+y*(d-width*.8),h-width*.28)
        row.rim:SetUnpacked(centre.x+x*d,centre.y+y*d,h)
        row.upper:SetUnpacked(centre.x+x*(d+width),centre.y+y*(d+width),h+width*.78)
    end
    render.SetMaterial(halo)
    for layer=1,2 do
        mesh.Begin(MATERIAL_TRIANGLE_STRIP,skySamples*2)
        for i=0,skySamples do
            local row=rows[i]
            if layer==1 then skyVertex(row.lower,110,189,216,0) end
            skyVertex(row.rim,171,221,232,152*row.light*strength)
            if layer==2 then skyVertex(row.upper,137,177,214,0) end
        end
        mesh.End()
    end
end

local function drawSky(afterSnow)
    local s=scene
    if not s or not s.t or s.light<=0 then return end
    if not afterSnow and MutinySnow and MutinySnow.DrawsSky and MutinySnow.DrawsSky() then return end
    local view=render.GetViewSetup(true)
    local dir=s.heading
    local yaw=math.atan2(dir.y,dir.x)
    render.OverrideDepthEnable(true,false)
    cam.Start2D()
    surface.SetDrawColor(11,23,51,math.min(212,124*s.light+44*s.fold+44*s.hush)*s.skyIn)
    surface.DrawRect(0,0,ScrW(),ScrH())
    cam.End2D()
    local eye=view.origin-s.skyOrigin
    cam.Start3D(eye,view.angles,view.fov,nil,nil,nil,nil,1,65500)
    local fog=render.GetFogMode()
    render.FogMode(MATERIAL_FOG_NONE)
    local arrival=G.Cfg().Arrival
    overcast(s,arrival)
    iceHalo(s,arrival)
    local ribbon=(.52*s.ribbon+.19*s.after)*s.skyIn
    if ribbon>1/1024 then
        render.SetMaterial(aurora)
        for i=1,3 do curtain(s.t,yaw,i,ribbon,s.fold,arrival.Aurora) end
    end
    local viewDir=view.angles:Forward()
    snowVirga(s,arrival,viewDir,eye)
    snowShelf(s,dir,arrival,viewDir,eye)
    cloudBreaks(s,eye,viewDir)
    iceCornice(s,dir,arrival)
    calvingCrown(s,arrival)
    breachWake(s,arrival)
    render.FogMode(fog)
    cam.End3D()
    render.OverrideDepthEnable(false,false)
end

hook.Add("PostDraw2DSkyBox",ID,drawSky)
hook.Add("MutinySnow.PostDrawSky",ID,drawSky)

local veins=CreateMaterial("mutiny_winter_vein_bed","UnlitGeneric",{
    ["$basetexture"]="color/white",["$vertexcolor"]="1",["$vertexalpha"]="1",["$translucent"]="1",["$nocull"]="1"
})
local function markQuad(quad,expose,r,g,b,alpha)
    for i=1,4 do
        local p=quad[i]
        if i>2 and expose<1 then p=LerpVector(expose,quad[5-i],p) end
        mesh.Position(p)
        mesh.Color(r,g,b,alpha)
        mesh.AdvanceVertex()
    end
end
local function drawVeins(s,patch,arena,visibility)
    if not patch or s.frost<=.01 or #patch.links==0 then return end
    local a=G.Cfg().Arrival
    local drift=(patch.seed or 0)*2.8
    local growth=ramp(s.t,arena and a.Fracture-6 or 2+drift,arena and a.Convergence or a.Fracture+6+drift)
    local sweep=s.pulseAge*.46
    local left=a.Breach-s.t
    local struck=left<=10 and left>0 and (1-(10-left)%1)^3 or 0
    render.SetMaterial(veins)
    mesh.Begin(MATERIAL_QUADS,#patch.links*2)
    for _,line in ipairs(patch.links) do
        local expose=math.min(math.Clamp((growth-line.head)*7,0,1),ramp(s.t-line.revealed,0,.85))
        local pulse=math.Clamp(1-math.abs(sweep-(1-line.head))*3,0,1)
        local strength=s.frost*(.28+.72*line.weight)*(1-.55*s.hush)*visibility*expose
        local shine=ramp(pulse+struck,.14,.75)
        markQuad(line.bed,expose,44,68,81,177*strength)
        markQuad(line.rim,expose,117+120*shine,174+71*shine,186+66*shine,(200+50*shine)*strength)
    end
    mesh.End()
end

local function streetIce(s,patch,a,visibility)
    local links=patch.links
    if #links==0 then return end
    local growth=ramp(s.t,a.Fracture+patch.seed*4,a.Convergence+3)
    local thaw=1-ramp(s.t,a.Plant+2,a.Ends-1)
    if growth*thaw<.01 then return end
    render.SetMaterial(shelf)
    local count=math.floor((#links-1)/7)+1
    mesh.Begin(MATERIAL_TRIANGLES,count*12)
    for i=1,#links,7 do
        local line=links[i]
        local seed=line.seed
        local base=line.from
        local rise=growth*thaw*ramp(s.t-line.revealed,0,1.15)
        local h=(9+(seed*17)%23)*rise
        prism(base,line.along,line.side,5+seed%5,h,-h*.37,229*visibility*rise)
        prism(base+line.side*4,line.along,line.side,3.3,h*.7,h*.46,227*visibility*rise)
    end
    mesh.End()
end

local function diamondDust(s,patch,visibility)
    local a=G.Cfg().Arrival
    local anchor=patch.origin
    local dir=patch.forward
    local side=Vector(-dir.y,dir.x,0)
    local floor=anchor.z
    local height=patch.height
    local fx=s.light*(1-s.hush)*visibility
    if fx<=.02 then return end
    local count=patch.outside and 23 or 13
    local width=gridSize
    local age=s.t
    local start=(math.floor(anchor.x/width)*3+math.floor(anchor.y/width)*5)%31
    local turn=ramp(age,a.Fracture-6,a.Fracture+6)
    local hushTime=math.max(0,age-a.Hush)
    local thawTime=math.max(0,age-a.Breach)
    local fallTime=age-math.max(0,age-a.Fracture)*2+hushTime+thawTime
    local burst=age>=a.Breach and math.exp(-(age-a.Breach)*.6) or 0
    local drift=age*9+math.max(0,age-a.Fracture)*22+math.max(0,age-a.Convergence)*48-hushTime*79-thawTime*65
    render.SetMaterial(snow)
    for i=1,count do
        local k=i+start*11
        local x=(k*223.71+drift+32*math.sin(k+age*.31)+width*.5)%width-width*.5
        local y=(k*176.33+25*math.sin(k*2.7+age*.21)+width*.5)%width-width*.5
        local h=(k*19.79-fallTime*(14+k%17))%height
        local pos=anchor+dir*x+side*y
        pos.z=floor+h
        local edge=math.Clamp((1-math.max(math.abs(x),math.abs(y))*2/width)*5,0,1)*math.min(h/8,(height-h)/8,1)
        local size=(1.7+(k%7==0 and 2.2 or 0)+turn*1.5+burst*3)*fx
        render.DrawSprite(pos,size,size,tint(white,220*edge*fx))
    end
end

surveyIce=function(site)
    local plates={}
    for i=1,13 do
        local theta=i*math.pi*2/13+.08*math.sin(i*21+site.x*.01)
        local dir=Vector(math.cos(theta),math.sin(theta),0)
        local side=Vector(-dir.y,dir.x,0)
        local reach=265+54*math.sin(i*3.9)
        local start=site+up*26
        local wall=util.TraceLine({start=start,endpos=start+dir*reach,mask=MASK_SOLID_BRUSHONLY})
        if wall.Hit then reach=math.min(reach,start:Distance(wall.HitPos)-14) end
        if reach>100 and not wall.StartSolid then
            local at=site+dir*(reach*.72)
            local floor=util.TraceLine({start=at+up*44,endpos=at-up*88,mask=MASK_SOLID_BRUSHONLY})
            if floor.Hit and not floor.StartSolid and not floor.HitSky and floor.HitNormal.z>.62 then
                local ground=site+up*(floor.HitPos.z-site.z+2)
                local n=5+i%4
                local outline={}
                for j=1,n do
                    local angle=(j-1+.17*math.sin(i*4+j*7.1))*math.pi*2/n
                    local shape=.78+.2*math.sin(j*17+i*3)
                    outline[j]={along=-.50+math.cos(angle)*.50*shape,across=math.sin(angle)*shape,
                        grit=math.sin(i*11+j*3.8),top=Vector(),base=Vector(),rind=Vector(),snow=Vector()}
                end
                plates[#plates+1]={dir=dir,side=side,ground=ground,reach=reach,seed=i,outline=outline,
                    hinge=ground+dir*(reach*(.75+.12*math.sin(i*1.7))),width=reach*(.082+.064*(.5+.5*math.sin(i*6.1))),
                    length=reach*(.29+.19*(.5+.5*math.cos(i*3.7))),height=29+18*math.sin(i*4.1),
                    lag=(1+math.sin(i*2.5))*.21,centre=Vector(),cap=Vector()}
            end
        end
    end
    return plates
end

local frostTop, glaze, deepIce, blueIce, litIce =
    Color(223,229,227),Color(179,193,191),Color(84,99,99),Color(132,151,150),Color(231,239,234)
local function streetMaterial(name,texture)
    return CreateMaterial("mutiny_winter_"..name,"UnlitGeneric",{
        ["$basetexture"]=texture,["$vertexcolor"]="1",["$vertexalpha"]="1",["$translucent"]="1",["$nocull"]="1"
    })
end
local gritFace=streetMaterial("breach_aggregate","nature/gravelfloor003a")
local saltFace=streetMaterial("breach_salt","nature/snowfloor002a")
local shale,basalt,stone,salt=Color(72,78,78),Color(119,126,124),Color(159,162,155),Color(215,219,210)

local function crystalVertex(p,col,alpha)
    mesh.Position(p)
    mesh.TexCoord(0,p.x*.004+p.z*.003,p.y*.003-p.z*.002)
    mesh.Color(col.r,col.g,col.b,alpha)
    mesh.AdvanceVertex()
end

local function triangle(a,b,c,col,alpha)
    crystalVertex(a,col,alpha)
    crystalVertex(b,col,alpha)
    crystalVertex(c,col,alpha)
end

local function groundIce(plates,age,visibility)
    if #plates==0 then return end
    local faces=0
    render.SetMaterial(gritFace)
    for _,p in ipairs(plates) do
        local t=age-p.lag
        local heave=ramp(t,-2.5,-.03)
        local span=.85+.12*(p.seed%5)
        local hop=math.max(0,t*(span-t))
        local drift=ramp(t,0,span)
        local height=heave*p.height*(1-.86*drift)+hop*(39+3*p.seed)
        local root=p.hinge+p.dir*(drift*(13+p.seed*1.7))+up*(hop*(20+p.seed%4*5))
        local length=p.length*(1-.16*heave+.15*drift)
        local centre=root-p.dir*(length*.50)+up*(height*.51+2)
        p.centre:SetUnpacked(centre.x,centre.y,centre.z)
        p.cap:SetUnpacked(centre.x,centre.y,centre.z+.48)
        p.opacity=248*envelope(t,-2.5,-.96,2.55+.08*p.seed,6.2)*visibility
        for _,k in ipairs(p.outline) do
            local x=root.x+p.dir.x*(length*k.along)+p.side.x*(p.width*k.across)
            local y=root.y+p.dir.y*(length*k.along)+p.side.y*(p.width*k.across)
            local z=root.z-height*k.along+(.8+1.6*k.grit)*heave
            local depth=(2.5+(1-k.along)*6+2.7*k.grit)*heave
            k.top:SetUnpacked(x,y,z)
            k.base:SetUnpacked(x-p.dir.x*1.8,y-p.dir.y*1.8,z-depth)
            k.rind:SetUnpacked(x,y,z-depth*(.16+.065*k.grit))
            local cover=.64+.21*k.grit+.11*math.sin(p.seed*3)
            k.snow:SetUnpacked(Lerp(cover,centre.x,x),Lerp(cover,centre.y,y),Lerp(cover,centre.z,z)+.46)
        end
        faces=faces+#p.outline
    end
    mesh.Begin(MATERIAL_TRIANGLES,faces*5)
    for _,p in ipairs(plates) do
        for i,k in ipairs(p.outline) do
            local other=p.outline[i%#p.outline+1]
            local alpha=p.opacity
            triangle(p.centre,k.top,other.top,k.grit>0 and stone or basalt,alpha)
            triangle(k.top,k.rind,other.top,glaze,alpha)
            triangle(k.rind,other.rind,other.top,glaze,alpha)
            triangle(k.rind,k.base,other.base,shale,alpha)
            triangle(k.rind,other.base,other.rind,basalt,alpha)
        end
    end
    mesh.End()
    render.SetMaterial(saltFace)
    mesh.Begin(MATERIAL_TRIANGLES,faces)
    for _,p in ipairs(plates) do
        for i,k in ipairs(p.outline) do
            local other=p.outline[i%#p.outline+1]
            triangle(p.cap,k.snow,other.snow,salt,p.opacity*(.77+.16*k.grit))
        end
    end
    mesh.End()
end

local function iceSplinters(plates,age,visibility)
    if age<0 or age>2.8 or #plates==0 then return end
    render.SetMaterial(saltFace)
    mesh.Begin(MATERIAL_TRIANGLES,#plates*12)
    for _,p in ipairs(plates) do
        for j=1,3 do
            local k=p.seed*3+j
            local t=math.max(0,age-p.lag-j*.045)
            local flight=1.25+.9*(.5+.5*math.sin(k*4.86))
            local height=t*(flight-t)*345
            local alpha=math.floor(245*envelope(t,0,.05,flight-.18,flight)*visibility)
            local center=p.ground+p.dir*(55+(64+k%11*12)*t)+p.side*(math.sin(k*5.2)*(24+30*t))+up*(27+height)
            local spin=k*3.2+t*(2.4+k%5)
            local axis=up*math.cos(spin)+p.dir*math.sin(spin)
            local face=up*math.sin(spin)-p.dir*math.cos(spin)
            local width=4+k%9
            local endA=center+axis*(10+width*2)
            local endB=center-axis*(12+width)
            local left=center+p.side*(width*1.2)
            local right=center-p.side*width
            local ridge=center+face*(width*.72)
            triangle(endA,left,ridge,litIce,alpha)
            triangle(endA,ridge,right,blueIce,alpha)
            triangle(endB,left,ridge,glaze,alpha)
            triangle(endB,ridge,right,deepIce,alpha)
        end
    end
    mesh.End()
end

local driftMaterial=CreateMaterial("mutiny_winter_windrow","UnlitGeneric",{
    ["$basetexture"]="particle/particle_smokegrenade",["$vertexcolor"]="1",["$vertexalpha"]="1",["$translucent"]="1",["$nocull"]="1"
})
local hands={"l_fingerend_jnt","r_fingerend_jnt"}

fingertips=function(s,age)
    if not IsValid(s.actor) and CurTime()>=(s.actorSearch or 0) then
        s.actorSearch=CurTime()+.4
        for _,ent in ipairs(ents.FindByClass(G.Cfg().Class)) do
            if ent:GetPos():DistToSqr(s.site)<700^2 then s.actor=ent break end
        end
    end
    local actor=s.actor
    local forward=IsValid(actor) and -actor:GetForward() or Vector(1,0,0)
    local side=Vector(-forward.y,forward.x,0)
    local points={}
    for i,name in ipairs(hands) do
        local point=s.site+forward*202+side*(i==1 and -139 or 139)+up*7
        if IsValid(actor) and age>=0 then
            local bone=actor:LookupBone(name)
            local matrix=bone and actor:GetBoneMatrix(bone)
            local actual=matrix and matrix:GetTranslation()
            if actual and actual:DistToSqr(s.site)<660^2 then point=actual end
        end
        points[i]=point
    end
    return points
end

local function ribbonVertex(p,u,v,strength)
    mesh.Position(p)
    mesh.TexCoord(0,u,v)
    mesh.Color(211,232,239,math.Clamp(strength,0,255))
    mesh.AdvanceVertex()
end

local function fallingSnow(s,points,a,visibility)
    local age=s.t-a.Breach
    local curl=ramp(s.t,a.Procession,a.Hush)
    local hold=envelope(s.t,a.Hush-1,a.Hush+.4,a.Breach-.3,a.Breach+.3)
    local fall=ramp(age,-.12,1.4)
    local tear=ramp(s.t,a.Plant-.35,a.Plant+.75)
    local power=envelope(s.t,a.Fracture+1,a.Convergence,a.Plant-.18,a.Plant+.95)*visibility
    if power<.01 then return end
    local t=s.t-math.max(0,s.t-a.Hush)*.98+math.max(0,s.t-a.Breach)*.98
    render.SetMaterial(driftMaterial)
    for i=1,2 do
        local sign=i==1 and -1 or 1
        local foot=LerpVector(curl,s.site+Vector(0,sign*325,0),points[i])
        for layer=1,2 do
            mesh.Begin(MATERIAL_TRIANGLE_STRIP,36)
            for k=0,18 do
                local h=k/18
                local join=ramp(h,0,.55)
                local phase=sign*(h*3.25+.24*layer)+t*(.091+.03*curl)+.46*math.sin(t*.16+h*2.4)
                local radius=51+610*h^1.55+145*(1-curl)+72*math.sin(h*2.2+layer*.4)-102*hold*h
                local lift=1120*h+200*h^2
                local center=LerpVector(join,foot,s.site)+Vector(math.cos(phase)*radius,math.sin(phase)*radius,lift)
                center=center+Vector(sign*tear*325*(1-h)^2,0,tear*130*(1-h))
                local side=Vector(-math.sin(phase),math.cos(phase),.12)
                local width=(42+245*h)*(1+.19*math.sin(h*11-t*.21))*(layer==1 and 1 or .65)
                local fade=(.36+.64*math.sin(math.pi*h))*(1-ramp(h,.82,1))
                local strength=power*fade*(layer==1 and 207 or 122)*(1-.42*hold)*(1-.18*fall)
                local v=.18+.64*h+.13*math.sin(h*8-t*.48)
                ribbonVertex(center-side*width,0,v,strength)
                ribbonVertex(center+side*width,1,v,strength)
            end
            mesh.End()
        end
    end
end

local function windrows(s,patch,a,visibility)
    if not patch.outside then return end
    local strength=envelope(s.t,1,5,a.Hush-3,a.Hush-.15)*visibility
    if strength<=.01 then return end
    local base=patch.origin
    local forward=patch.forward
    local side=Vector(-forward.y,forward.x,0)
    local sweep=s.t*(42+37*s.reverse)
    render.SetMaterial(driftMaterial)
    for i=1,2 do
        local seed=i*137.29+base.x*.03+base.y*.05
        local d=(seed+sweep)%860-430
        local cross=(seed*1.41)%490-245
        mesh.Begin(MATERIAL_TRIANGLE_STRIP,22)
        for k=0,11 do
            local u=k/11
            local f=math.sin(u*math.pi)
            local point=base+forward*(d+(u-.5)*245)+side*(cross+25*math.sin(u*5+seed))
            local height=4+f*(8+7*math.sin(u*3+seed*.8))
            local width=f*(14+15*s.reverse)
            local alpha=170*f*strength*(1-ramp(math.abs(d),286,430))
            ribbonVertex(point-side*width+up*2,u,.19,alpha*.34)
            ribbonVertex(point+side*width+up*height,u,.69,alpha)
        end
        mesh.End()
    end
    render.SetMaterial(powder)
    for i=1,3 do
        local seed=i*397.3+base.x*.039-base.y*.051
        local u=(seed+sweep*1.29)%910/910
        local trail=base+forward*((u-.5)*910)+side*(math.sin(seed)*280+u*56)
        trail.z=trail.z+8+u*(29+22*s.reverse)+20*math.sin(u*4+seed)
        local fade=math.sin(math.pi*u)*strength
        for j=1,3 do
            local p=trail-forward*((j-1)*39)+side*(math.sin(seed+u*5+j*.65)*12)
            local width=53+j*15+29*s.reverse
            render.DrawSprite(p,width,width*(.3+.10*j),tint(white,(125-j*17)*fade))
        end
    end
end

local function palmImpact(s,a,visibility)
    local elapsed=s.t-a.Plant
    if elapsed<0 or elapsed>4.6 or not s.contacts then return end
    local f=1-math.exp(-elapsed*3.1)
    render.SetMaterial(clouds[1])
    for _,p in ipairs(s.contacts) do
        local dir=horizontal(p-s.site)
        local side=Vector(-dir.y,dir.x,0)
        for i=-3,3 do
            local t=math.max(0,elapsed-.036*math.abs(i))
            local push=1-math.exp(-t*2.5)
            local core=1-math.abs(i)/4
            local at=p+dir*(21+push*(72+core*93)+t*36)+side*(i*(13+46*push))
            at.z=at.z+18+push*core*(190+160*core)+t*20
            local w=(54+131*f+t*15)*(.67+.33*core)
            local opacity=envelope(t,-.01,.13,.48,2.6+core*.85)*visibility
            render.DrawSprite(at,w,w*(1.15+.74*core),tint(frostTop,228*opacity))
            at.z=p.z+13+17*push
            render.DrawSprite(at+dir*(push*56),w*1.8,w*.51,tint(white,159*opacity))
        end
    end
end

local function blowout(s,eye,age)
    if age< -2.5 or age>=7.1 or not s.plates then return end
    local visibility=(1-ramp(eye:Distance(s.site),2600,3950))*s.reveal
    if visibility<=.002 then return end
    groundIce(s.plates,age,visibility)
    iceSplinters(s.plates,s.t-G.Cfg().Arrival.Plant,visibility)
    if age<0 or age>4.8 then return end
    render.SetMaterial(powder)
    for _,p in ipairs(s.plates) do
        local t=math.max(0,age-p.lag)
        local rise=1-math.exp(-t*2.3)
        for j=1,2 do
            local plume=j==2
            local radius=(plume and 85 or 125)+rise*(plume and 112 or p.reach*.7)+t*(plume and 9 or 43)
            local pos=p.ground+p.dir*radius+p.side*(math.sin(p.seed*3.3+t)*t*11)
            pos.z=pos.z+14+rise*(plume and (105+p.height*1.45) or 24)+t*(plume and 19 or 0)
            local w=(plume and 55 or 70)+rise*(plume and 45 or 90)+t*13
            local opacity=envelope(t,0,.16,.32,plume and 2.4 or 4.4)*visibility
            render.DrawSprite(pos,w,w*(plume and 1.6 or .56),tint(frostTop,(plume and 92 or 149)*opacity))
        end
    end
    local light=DynamicLight(733097)
    if light then
        local strength=envelope(age,0,.09,.28,1.95)
        light.pos=s.site+up*(100+100*ramp(age,0,1))
        light.r,light.g,light.b=149,219,255
        light.brightness=3.8*strength*visibility
        light.size=340+850*strength
        light.decay=1700
        light.dietime=CurTime()+.12
    end
end

local function wave(s,eye,elapsed)
    if elapsed<0 or elapsed>=6.2 then return end
    local radius=40+elapsed*1750
    local strength=1-ramp(math.abs(eye:Distance(s.site)-radius),2320,3100)
    if strength<=.002 then return end
    local f=(1-ramp(elapsed,.12,6.2))*strength*s.reveal
    local base=s.site+up*10
    local step=110/radius
    local mid=math.atan2(eye.y-s.site.y,eye.x-s.site.x)
    local span=math.min(math.pi,2600/radius)
    render.SetMaterial(powder)
    for j=math.floor((mid-span)/step),math.ceil((mid+span)/step) do
        local angle=j*step
        local lump=.5+.5*math.sin(j*2.71)*math.sin(j*1.37+1)
        local edge=1-ramp(math.abs(angle-mid),span*.75,span)
        if lump>.1 and edge>0 then
            local reach=radius+28*math.sin(j*4.1)
            local p=base+Vector(reach*math.cos(angle),reach*math.sin(angle),0)
            local h=(26+70*lump)*(.4+.6*f)
            p.z=p.z+h*.42
            render.DrawSprite(p,(120+60*lump)*(.6+.4*f),h,tint(white,(120+70*lump)*f*edge))
        end
    end
end

local function driftCrest(s,patch,visibility)
    if not patch.outside then return end
    local origin=patch.origin
    local localAge=s.t-math.min(3.6,origin:Distance(s.site)/1850)
    local age,ordinal
    for i,a in ipairs(s.shifts) do
        if localAge<a-1.8 then break end
        if localAge<a+2.6 then age,ordinal=localAge-a,i end
    end
    if not age then return end
    local forward=patch.forward
    local side=Vector(-forward.y,forward.x,0)
    local power=envelope(age,-1.8,-.5,.78,2.6)*visibility
    local travel=-age*131
    local height=16+ordinal*7
    local width=145+ordinal*11
    local centre=origin+forward*travel
    render.SetMaterial(driftMaterial)
    for bank=1,2 do
        mesh.Begin(MATERIAL_TRIANGLE_STRIP,20)
        for j=0,10 do
            local u=j/10
            local arch=math.sin(math.pi*u)
            local ripple=math.sin(u*5.9+patch.seed*4.1+ordinal)
            local foot=centre+side*((u-.5)*width*2)+forward*(arch*44+ripple*13+(bank-1)*24)
            local top=foot+forward*(24+arch*28)+up*((.22+.78*arch)*(height+14*ripple)/(bank*.8))
            local v=.12+u*.75
            local alpha=power*(166+ordinal*7)*arch
            ribbonVertex(foot+up*2,v,.12,alpha*.63)
            ribbonVertex(top,v,.57,alpha)
        end
        mesh.End()
    end
    render.SetMaterial(snow)
    for j=1,7 do
        local progress=(age*.76+j*.388+patch.seed)%1
        local lateral=math.sin(j*8.04+patch.seed)*width*.87
        local point=centre+side*lateral+forward*(progress*61)+up*(9+math.sin(math.pi*progress)*height*(.85+j*.057))
        local size=3+j%3
        render.DrawSprite(point,size,size*1.65,tint(white,242*power*math.sin(progress*math.pi)))
    end
end

local function passingSnow(s,patch,a,visibility)
    local t=s.t-a.Plant-math.min(5,patch.origin:Distance(s.site)/1750)
    if t<-.28 or t>1.3 then return end
    local dir=patch.forward
    local side=Vector(-dir.y,dir.x,0)
    local anchor=patch.origin
    local base=anchor+dir*(-t*580)
    base.z=anchor.z+12
    local alpha=envelope(t,-.28,-.05,.25,1.3)*(patch.outside and 135 or 64)*visibility
    render.SetMaterial(powder)
    for i=-3,3 do
        local pos=base+side*(i*77)+dir*(29*math.sin(i*11))
        render.DrawSprite(pos,178,48+t*22,tint(frostTop,alpha))
    end
end

hook.Add("PostDrawTranslucentRenderables",ID,function(depth,sky,sky3d)
    local s=scene
    if not s or not s.t or depth or sky or sky3d then return end
    local view=render.GetViewSetup(true)
    local eye=view.origin
    local facing=view.angles:Forward()
    if G.DrawArrivalLights then G.DrawArrivalLights(s,eye) end
    local a=G.Cfg().Arrival
    for _,patch in ipairs(s.streets) do
        local distance=eye:Distance(patch.origin)
        local visibility=(1-ramp(distance,470,streetViewDistance))*ramp(s.t-patch.born,0,1)*s.reveal
        if visibility>.002 then
            drawVeins(s,patch,false,visibility)
            streetIce(s,patch,a,visibility)
            local depth=(patch.origin-eye):Dot(facing)
            if depth> -600 then
                diamondDust(s,patch,visibility)
                driftCrest(s,patch,visibility)
            end
            if depth> -720 then windrows(s,patch,a,visibility) end
            passingSnow(s,patch,a,visibility)
        end
    end
    local distance=eye:Distance(s.site)
    local arena=(1-ramp(distance,2800,4400))*s.reveal
    if arena>.002 then drawVeins(s,s.arena,true,arena) end
    local age=s.t-a.Breach
    if s.t>a.Fracture and s.t<a.Plant+4.6 and arena>.002 then
        local tips=fingertips(s,age)
        fallingSnow(s,tips,a,arena)
        palmImpact(s,a,arena)
    end
    blowout(s,eye,age)
    wave(s,eye,s.t-a.Plant)
end)

local grade={["$pp_colour_mulr"]=0,["$pp_colour_mulg"]=0,["$pp_colour_mulb"]=0}
hook.Add("RenderScreenspaceEffects",ID,function()
    local s=scene
    if not s or not s.t then return end
    local cold=s.light
    local impact=s.frontAge and envelope(s.frontAge,-.04,.09,.16,1.05) or 0
    grade["$pp_colour_addr"]=-.017*cold
    grade["$pp_colour_addg"]=.011*cold
    grade["$pp_colour_addb"]=.029*cold
    grade["$pp_colour_brightness"]=-.045*cold-.035*s.hush+.011*s.pulse+.038*s.after+.085*impact
    grade["$pp_colour_contrast"]=1+.10*cold
    grade["$pp_colour_colour"]=1-.22*cold-.13*s.hush-.29*impact
    DrawColorModify(grade)
end)


