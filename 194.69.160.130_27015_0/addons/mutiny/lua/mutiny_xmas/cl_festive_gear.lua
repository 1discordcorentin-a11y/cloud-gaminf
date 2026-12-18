-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/cl_festive_gear.lua
local X=MutinyXmas
local ice=Color(151,218,239)
local gold=Color(241,188,104)
local ribbon=Color(198,67,72)
local steel=Color(142,156,165)
local silver=Color(233,237,238)
local dark=Color(25,28,32,235)
local glow=Material("sprites/light_glow02_add")
local streak=Material("cable/redlaser")
local crystal=CreateMaterial("MutinyWinterGearCrystal","UnlitGeneric",{["$basetexture"]="color/white",["$vertexcolor"]="1",["$vertexalpha"]="1",["$translucent"]="1"})
local states={}
local models={}
local previews=setmetatable({},{__mode="k"})
local hidden=Vector(.001,.001,.001)
local scaleOne=Vector(1,1,1)
local worldUp=Vector(0,0,1)
local fallbackScale={globe=.40,reel=.115,hearth=.70}
local handles={globe=Vector(0,-2.9,-1.25),reel=Vector(-2,0,-1.55),hearth=Vector(0,0,13.85)}
local zero=Vector(0,0,0)

if X.RemoveFestiveProps then X.RemoveFestiveProps() end
function X.RemoveFestiveProps()
    for _,model in pairs(models) do if IsValid(model) then model:Remove() end end
end

local function instance(path)
    if IsValid(models[path]) then return models[path] end
    local model=ClientsideModel(path,RENDERGROUP_OTHER)
    if not IsValid(model) then return end
    model:SetNoDraw(true)
    models[path]=model
    return model
end

function X.GearHand(vm,hide)
    if not IsValid(vm) or vm:GetModel()~="models/weapons/c_grenade.mdl" then return end
    for _,name in ipairs({"ValveBiped.Grenade_body","ValveBiped.Pin"}) do
        local bone=vm:LookupBone(name)
        if bone then vm:ManipulateBoneScale(bone,hide and hidden or scaleOne) end
    end
    vm:InvalidateBoneCache()
end

local function mechanism(model,key,last,ready)
    local bone=model:LookupBone("mechanism")
    if not bone then return end
    local age=CurTime()-last
    if key=="reel" then
        local spin=math.Clamp(age/.58,0,1)
        model:ManipulateBoneAngles(bone,Angle(360*(1-(1-spin)^2),0,0))
    elseif key=="globe" then
        model:ManipulateBoneAngles(bone,Angle(68*math.Clamp((ready-CurTime())/3,0,1),0,0))
    else
        local h=.96+.10*math.sin(CurTime()*8)+.06*math.sin(CurTime()*17)
        model:ManipulateBoneScale(bone,Vector(1/h,1/h,h))
    end
end

local function drawTool(w,key,hand,angle,first)
    local def=X.FestiveGear[key]
    local obj=instance(def.model)
    if not IsValid(obj) then return end
    local scale=def.published and 1 or fallbackScale[key]
    local grip=handles[key]
    if not def.published then
        local lo,hi=obj:GetModelBounds()
        grip=(lo+hi)*.5
        if key=="hearth" then grip.z=hi.z*.88 end
    end
    local action=w:GetNW2Float("ActionTime",-100)
    local recoil=math.Clamp(1-(CurTime()-action)/.30,0,1)^2
    if key=="hearth" then
        angle=Angle(0,angle.y+85,first and math.sin(CurTime()*2.2)*2.5 or 0)
    else
        angle=Angle(angle.p-recoil*(key=="globe" and 9 or 5),angle.y,angle.r)
        if first then hand=hand-angle:Forward()*recoil*1.1 end
        if key=="globe" and def.published then
            -- The compiled launcher points along model +Y, with the globe on +Z.
            angle:RotateAroundAxis(angle:Up(),-90)
        end
    end
    local origin=LocalToWorld(-grip*scale,angle_zero,hand,angle)
    obj:SetModelScale(scale,0)
    obj:SetPos(origin)
    obj:SetAngles(angle)
    if def.published then mechanism(obj,key,action,w:GetNW2Float("ReadyAt")) end
    obj:SetupBones()
    obj:DrawModel()
    if key=="hearth" then
        local wick=obj:LocalToWorld(Vector(0,0,def.published and 5 or 9))
        render.SetMaterial(glow)
        render.DrawSprite(wick,6,6,gold)
    end
end

function X.DrawFestiveView(w,key,vm)
    if not IsValid(vm) then return end
    local bone=vm:LookupBone("ValveBiped.Grenade_body")
    local matrix=bone and vm:GetBoneMatrix(bone)
    local ang=EyeAngles()
    local owner=w:GetOwner()
    -- A viewmodel or auxiliary camera can supply its own render angles.
    if key=="globe" and X.FestiveGear.globe.published and IsValid(owner) then ang=owner:EyeAngles() end
    local hand=matrix and matrix:GetTranslation() or EyePos()+ang:Forward()*20+ang:Right()*7-ang:Up()*6
    drawTool(w,key,hand,ang,true)
end

function X.DrawFestiveWorld(w,key)
    local owner=w:GetOwner()
    if not IsValid(owner) then X.DrawFestivePlaced(w,key) return end
    local attachment=owner:GetAttachment(owner:LookupAttachment("anim_attachment_RH"))
    local bone=owner:LookupBone("ValveBiped.Bip01_R_Hand")
    local hand=attachment and attachment.Pos or bone and owner:GetBonePosition(bone)
    if hand then drawTool(w,key,hand,owner:EyeAngles(),false) end
end

function X.DrawFestivePlaced(ent,key)
    local def=X.FestiveGear[key]
    if ent:GetModel()==def.model then ent:DrawModel() return end
    local model=instance(def.model)
    if not IsValid(model) then return end
    model:SetModelScale(ent:GetModelScale(),0)
    model:SetPos(ent:GetPos())
    model:SetAngles(ent:GetAngles())
    model:SetupBones()
    model:DrawModel()
end

function X.GearPreview(panel,item)
    local def
    for _,d in pairs(X.FestiveGear) do
        if item=="ITEM_"..d.id then def=d break end
    end
    if not def then return end
    if not IsValid(panel:GetEntity()) or panel:GetEntity():GetModel()~=def.model then panel:SetModel(def.model) end
    local ent=panel:GetEntity()
    if not IsValid(ent) then return end
    previews[panel]={item=item,model=def.model}
    local lo,hi=ent:GetModelBounds()
    local focus=(lo+hi)*.5
    local span=hi-lo
    local width,height=math.max(panel:GetWide(),1),math.max(panel:GetTall(),1)
    local distance=math.max(span.x,span.y,span.z*math.Clamp(width/height,1,2.3))*2
    panel:SetFOV(38)
    panel:SetLookAt(focus)
    panel:SetCamPos(focus+Vector(.54,-1.35,.52):GetNormalized()*distance)
    panel:SetAmbientLight(Color(153,157,160))
    panel:SetDirectionalLight(BOX_TOP,Color(227,215,188))
    panel:SetDirectionalLight(BOX_FRONT,Color(195,199,196))
end

hook.Add("MutinyXmas.FestiveModels","MutinyXmas.GearProps",function()
    X.RemoveFestiveProps()
    for panel,preview in pairs(previews) do
        if IsValid(panel) and IsValid(panel:GetEntity()) and panel:GetEntity():GetModel()==preview.model then
            X.GearPreview(panel,preview.item)
        end
    end
end)

local function circle(pos,radius,col,width)
    render.SetMaterial(streak)
    local last=pos+Vector(radius,0,0)
    for i=1,32 do
        local a=math.pi*i/16
        local point=pos+Vector(radius*math.cos(a),radius*math.sin(a),0)
        render.DrawBeam(last,point,width,0,1,col)
        last=point
    end
end

function X.DrawThrownGlobe(ball)
    local pos=ball:GetPos()
    render.SetMaterial(crystal)
    render.DrawSphere(pos,5,18,10,Color(162,227,246,84))
    render.SetMaterial(glow)
    local t=CurTime()*5
    for i=1,9 do
        local a=t+i*2.4
        render.DrawSprite(pos+Vector(math.sin(a)*3,math.cos(a)*3,math.sin(i*2+a*.6)*3),2,2,ice)
    end
    render.DrawSprite(pos,13,13,Color(163,220,255,120))
end

function X.DrawHearthLight(lamp)
    local pos=lamp:LocalToWorld(Vector(0,0,X.FestiveGear.hearth.published and 5 or 11))
    local size=16+math.sin(CurTime()*9)*1.4
    render.SetMaterial(glow)
    render.DrawSprite(pos,size,size,gold)
    local light=DynamicLight(lamp:EntIndex())
    if light then
        light.pos,light.r,light.g,light.b=pos,249,175,85
        light.brightness,light.size,light.decay,light.dietime=1.6,170,400,CurTime()+.15
    end
    local p=LocalPlayer()
    local w=IsValid(p) and p:GetActiveWeapon()
    if IsValid(w) and w:GetClass()==X.FestiveGear.hearth.class and w:GetNW2Entity("Field")==lamp then
        circle(lamp:GetPos()+worldUp*1.6,170,Color(255,196,115,65),1.1)
    end
end

local function flakes(pos)
    local emitter=ParticleEmitter(pos)
    if not emitter then return end
    for i=1,42 do
        local a=i*2.4
        local dir=Vector(math.cos(a),math.sin(a),math.Rand(.12,.9))
        local p=emitter:Add("particle/snow",pos+dir*3)
        if p then
            p:SetVelocity(dir*math.Rand(95,255))
            p:SetDieTime(math.Rand(.7,1.5))
            p:SetStartAlpha(240) p:SetEndAlpha(0)
            p:SetStartSize(math.Rand(2,5)) p:SetEndSize(.4)
            p:SetGravity(Vector(0,0,-130))
            p:SetRollDelta(math.Rand(-3,3)) p:SetAirResistance(40)
        end
    end
    emitter:Finish()
end

net.Receive("MutinyXmas.GearFX",function()
    local kind,a,b=net.ReadUInt(3),net.ReadVector(),net.ReadVector()
    states[#states+1]={kind=kind,a=a,b=b,start=CurTime()}
    if kind==1 then flakes(a) end
end)

local function paintFx(f,t)
    if f.kind==2 then
        local total=f.a:Distance(f.b)
        local tip=LerpVector(math.Clamp(t/.13,0,1),f.a,f.b)
        render.SetMaterial(streak)
        local last=f.a
        for i=1,16 do
            local u=i/16
            local p=LerpVector(u,f.a,tip)-worldUp*(math.sin(u*math.pi)*math.min(total*.075,23)*(1-t))
            render.DrawBeam(last,p,math.max(.28,2.7*(1-t)),0,1,i%3==0 and gold or ribbon)
            last=p
        end
    elseif f.kind==1 then
        render.SetMaterial(glow)
        if t<.2 then render.DrawSprite(f.a,115*(1-t/.2),115*(1-t/.2),ice) end
        for i=1,16 do
            local a=i*2.4+t*(3+i%3)
            local r=math.min(t*7,1)*(65+75*(i%5)/4)
            local p=f.a+Vector(math.sin(a)*r,math.cos(a)*r,6+21*math.sin(t*4+i))
            render.DrawSprite(p,5*(1-t),5*(1-t),ice)
        end
    else
        circle(f.a+worldUp*3,170*(1-(1-t)^2),Color(255,195,93,210*(1-t)),3*(1-t))
        render.SetMaterial(glow)
        render.DrawSprite(f.a+worldUp*(8+18*t),56*(1-t),56*(1-t),gold)
    end
end

local function aim(w,p,key)
    if w.GearAim and w.GearAim.next>CurTime() then return w.GearAim end
    local start=p:GetShootPos()
    local dir=p:GetAimVector()
    local tr=util.TraceLine({start=start,endpos=start+dir*(key=="hearth" and 450 or 650),filter=p,mask=key=="hearth" and MASK_SOLID or MASK_SHOT})
    local result={next=CurTime()+.045,hit=tr.HitPos,normal=tr.HitNormal,world=tr.HitWorld and not tr.HitSky,entity=tr.Entity}
    w.GearAim=result
    return result
end

local function sightGlobe(w,p)
    local now=CurTime()
    local sight=w.GlobeSight
    if sight and sight.next>now then return sight end
    sight={next=now+.08,path={}}
    w.GlobeSight=sight
    local flight=X.GlobeFlight(p:GetShootPos(),p:GetAimVector(),p)
    if not flight then return sight end
    repeat
        X.StepGlobe(flight)
        if flight.bank and not sight.bank then
            sight.bank=flight.bank
            sight.turn=#sight.path
        end
        if flight.steps%2==0 and not flight.done then sight.path[#sight.path+1]=flight.pos end
    until flight.done
    sight.finish=flight.pos
    return sight
end

hook.Add("PostDrawTranslucentRenderables","MutinyXmas.GearFX",function(depth,sky,sky3d)
    if depth or sky or sky3d then return end
    for i=#states,1,-1 do
        local fx=states[i]
        local t=(CurTime()-fx.start)/(fx.kind==1 and 3.4 or fx.kind==2 and .52 or .62)
        if t>=1 then table.remove(states,i) else paintFx(fx,t) end
    end
    local p=LocalPlayer()
    local w=IsValid(p) and p:GetActiveWeapon()
    if not IsValid(w) then return end
    if w:GetClass()==X.FestiveGear.globe.class then
        if not w:GetNW2Bool("Sight") or IsValid(w:GetNW2Entity("Field")) then return end
        local sight=sightGlobe(w,p)
        render.SetMaterial(glow)
        for i,pos in ipairs(sight.path) do
            render.DrawSprite(pos,3,3,sight.turn and i>sight.turn and gold or ice)
        end
        if sight.bank then render.DrawSprite(sight.bank,11,11,gold) end
        if sight.finish then render.DrawSprite(sight.finish,8,8,sight.bank and gold or ice) end
    elseif w:GetClass()==X.FestiveGear.hearth.class and not IsValid(w:GetNW2Entity("Field")) and w:GetNW2Float("ReadyAt")<=CurTime() then
        local hit=aim(w,p,"hearth")
        if hit.world and hit.normal.z>=.7 then circle(hit.hit+worldUp*2,18,Color(245,195,100,148),1) end
    end
end)

local function binding(cmd,default)
    local key=input.LookupBinding(cmd)
    if not key then return default end
    key=key:upper()
    return key=="MOUSE1" and "LMB" or key=="MOUSE2" and "RMB" or key
end

function X.DrawGearHUD(w,key)
    local p=w:GetOwner()
    if not IsValid(p) then return end
    local def=X.FestiveGear[key]
    local field=w:GetNW2Entity("Field")
    local active=IsValid(field)
    local cooldown=math.max(0,w:GetNW2Float("ReadyAt")-CurTime())
    local accent=key=="globe" and ice or key=="reel" and ribbon or gold
    local lmb,rmb=def.primary,def.secondary
    local state=""
    local fill=1-math.Clamp(cooldown/def.recharge,0,1)
    if key=="globe" then
        rmb=active and "Airburst" or w:GetNW2Bool("Sight") and "Hide arc" or "Sight arc"
        if active then state="In flight" fill=math.Clamp((field:GetNW2Float("Expires")-CurTime())/2.4,0,1) end
    elseif key=="reel" then
        local hit=aim(w,p,key)
        lmb=IsValid(hit.entity) and hit.entity:GetClass()=="mutiny_xmas_present" and "Collect present" or "Hook terrain"
        local wait=w:GetNW2Float("TowReadyAt")-CurTime()
        if wait>0 then rmb="Tow in "..math.ceil(wait).."s" end
        if p:GetNW2Float("MutinyXmas.TowEnd")>CurTime() then state="Line taut" end
    elseif active then
        local left=math.max(0,field:GetNW2Float("Expires")-CurTime())
        state=math.ceil(left).."s alight"
        fill=left/10
    elseif p:GetNW2Float("MutinyXmas.HearthWard")>CurTime() then
        state="Ward active"
    end
    if state=="" then state=cooldown>0 and string.format("%.1fs",cooldown) or "Ready" end
    local s=math.Clamp(ScrH()/1080,.75,1.5)
    local function sc(v) return math.Round(v*s) end
    local font=MutinyHUD and MutinyHUD.Font and MutinyHUD.Font(16,s) or "DermaDefaultBold"
    local small=MutinyHUD and MutinyHUD.Font and MutinyHUD.Font(13,s) or "DermaDefault"
    surface.SetFont(small)
    local function width(txt) return surface.GetTextSize(txt) end
    local k1,k2=binding("+attack","LMB"),binding("+attack2","RMB")
    local b1,b2=width(k1)+sc(10),width(k2)+sc(10)
    local body=math.max(sc(243),sc(39)+b1+b2+width(lmb)+width(rmb))
    local x,y=ScrW()-body-sc(30),ScrH()-sc(132)
    draw.RoundedBox(sc(4),x,y,body,sc(53),dark)
    draw.SimpleText(def.name,font,x+sc(10),y+sc(6),silver)
    draw.SimpleText(state,small,x+body-sc(9),y+sc(9),accent,TEXT_ALIGN_RIGHT)
    local function control(keycap,txt,left,keyWidth)
        local top=y+sc(28)
        draw.RoundedBox(sc(2),left,top,keyWidth,sc(16),Color(54,60,65))
        draw.SimpleText(keycap,small,left+keyWidth*.5,top+sc(8),silver,TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
        draw.SimpleText(txt,small,left+keyWidth+sc(5),top+sc(8),steel,TEXT_ALIGN_LEFT,TEXT_ALIGN_CENTER)
    end
    control(k1,lmb,x+sc(10),b1)
    control(k2,rmb,x+sc(22)+b1+width(lmb),b2)
    surface.SetDrawColor(accent)
    surface.DrawRect(x,y+sc(51),body*math.Clamp(fill,0,1),sc(2))
    local cx,cy=math.floor(ScrW()/2),math.floor(ScrH()/2)
    local gap=active and sc(7) or sc(4)
    surface.SetDrawColor(0,0,0,170)
    surface.DrawRect(cx-gap-sc(4)-1,cy-1,sc(4)+2,3)
    surface.DrawRect(cx+gap-1,cy-1,sc(4)+2,3)
    surface.SetDrawColor(accent)
    surface.DrawRect(cx-gap-sc(4),cy,sc(4),1)
    surface.DrawRect(cx+gap,cy,sc(4),1)
end

hook.Add("ShutDown","MutinyXmas.GearProps",X.RemoveFestiveProps)


