-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/cl_sleigh.lua
local X = MutinyXmas
local rein = Material("cable/rope")
local gold = Color(241,188,88)
local props = {}

local function clear()
    for _, model in pairs(props) do
        if IsValid(model) then model:Remove() end
    end
    props = {}
end

if X.RemoveSleigh then X.RemoveSleigh() end
X.RemoveSleigh = clear

local function figure(key, path, pos, ang, scale, animation, elapsed)
    local ent = props[key]
    if IsValid(ent) and ent:GetModel()~=path then ent:Remove() ent=nil end
    if not IsValid(ent) then
        if not path or not file.Exists(path, "GAME") then return end
        ent = ClientsideModel(path, RENDERGROUP_OTHER)
        if not IsValid(ent) then return end
        ent:SetNoDraw(true)
        ent:SetModelScale(scale, 0)
        if animation then
            local seq = ent:LookupSequence(animation)
            if seq >= 0 then ent:ResetSequence(seq) end
        end
        props[key] = ent
    end
    ent:SetPos(pos)
    ent:SetAngles(ang)
    if elapsed then ent:SetCycle((elapsed / math.max(.1, ent:SequenceDuration())) % 1) end
    ent:SetupBones()
    ent:DrawModel()
    return ent
end

local rack={Vector(-58,-11,43),Vector(-58,11,43),Vector(-34,1,43)}

local function drawFlight(pos, ang, t)
    local path = X.Config.Presents.GiftDrop.SleighModel
    if not file.Exists(path,"WORKSHOP") then return end
    local coach = Angle(ang.p, ang.y, ang.r)
    coach:RotateAroundAxis(ang:Up(), -90)
    figure("sleigh",path,pos,coach,1)
    local function point(x,y,z) return LocalToWorld(Vector(x,y,z), angle_zero, pos, ang) end
    local red, green, blue = render.GetColorModulation()
    for i,p in ipairs(rack) do
        local tint = X.Config.Presents.Tiers[i].color
        render.SetColorModulation(red*tint.r/255, green*tint.g/255, blue*tint.b/255)
        figure("parcel"..i, X.Config.Presents.Models[i], point(p.x,p.y,p.z), ang, 1.15)
    end
    render.SetColorModulation(red, green, blue)
    local deer=X.PetModel("reindeercalf")
    local harness = {}
    local elapsed = t * X.Config.Presents.GiftDrop.FlightTime
    for i=1,4 do
        local y = i % 2 == 0 and 27 or -27
        local x = i <= 2 and 115 or 200
        local hop = math.sin(elapsed * 6 + i * .7) * 2
        local stag = figure("deer"..i, deer, point(x,y,15+hop), ang, 1.45, "run", elapsed + i*.17)
        local neck = IsValid(stag) and stag:LookupBone("neck")
        local bone = neck and stag:GetBoneMatrix(neck)
        harness[i] = bone and bone:GetTranslation() or point(x+7,y,36+hop)
        render.SetMaterial(rein)
        render.DrawBeam(harness[i-2] or point(26,y*.67,51), harness[i], 1.5, 0, 1, gold)
    end

end

local parcels={}
net.Receive("MutinyXmas.SkyParcel",function()
    local parcel={model=net.ReadString(),base=net.ReadVector(),ang=net.ReadAngle(),land=net.ReadFloat(),
        fall=net.ReadFloat(),height=net.ReadFloat(),entry=net.ReadFloat(),index=net.ReadUInt(16),color=net.ReadColor()}
    parcel.offset = net.BytesLeft() >= 12 and net.ReadVector() or vector_origin
    parcels[#parcels+1]=parcel
end)

local function flight()
    local ev=X.Events and X.Events.giftdrop
    local start=GetGlobalFloat("MutinyXmas.FlightStart",-1)
    if not ev or not ev.pos or math.abs(start-ev.start)>.02 then return end
    local t=(CurTime()-start)/X.Config.Presents.GiftDrop.FlightTime
    if t<0 or t>=1 then return end
    local pos,ang=X.SleighPose(ev.pos,GetGlobalFloat("MutinyXmas.FlightYaw"),t,GetGlobalFloat("MutinyXmas.FlightHeight"),GetGlobalFloat("MutinyXmas.FlightLength"))
    return pos,ang,t
end

local nextBell=0
hook.Add("Think","MutinyXmas.SleighBells",function()
    local now=CurTime()
    for i=#parcels,1,-1 do
        local p=parcels[i]
        if now >= p.land then table.remove(parcels,i) end
    end
    if now<nextBell then return end
    local pos=flight()
    if not pos then
        if next(props) and #parcels==0 then clear() end
        return
    end
    nextBell=now+.58
    local delta=pos-EyePos()
    local vol=math.Clamp(1-delta:Length()/10000,0,.76)
    if vol>0 then sound.Play("ambient/levels/canals/windchime2.wav",EyePos()+delta:GetNormalized()*100,68,math.random(142,152),vol*.55) end
end)

local function drawParcels(sky, origin)
    local now = CurTime()
    for _, p in ipairs(parcels) do
        local left = math.Clamp((p.land - now) / p.fall, 0, 1)
        if (left * p.height > p.entry) ~= sky then continue end
        if not sky then
            local ent = Entity(p.index)
            if IsValid(ent) and not ent:IsDormant() and ent.GetLandAt and math.abs(ent:GetLandAt() - p.land) < .02 then continue end
        end
        local seed = p.index % 97 * .731
        local pos = X.FallingParcel(p.base, p.offset, p.height, left, seed, now)
        local angle = Angle(math.sin(now*2.3+seed)*24*left, p.ang.y+left*p.fall*120, math.cos(now*1.7+seed)*24*left)
        local r,g,b = render.GetColorModulation()
        render.SetColorModulation(p.color.r/255,p.color.g/255,p.color.b/255)
        figure("drop"..p.model,p.model,pos-origin,angle,1)
        render.SetColorModulation(r,g,b)
    end
end

hook.Add("PostDrawTranslucentRenderables","MutinyXmas.SantasSleigh",function(depth, sky)
    if not depth and not sky and #parcels > 0 then drawParcels(false, vector_origin) end
end)
local function drawSky(afterSnow)
    if not afterSnow and MutinySnow and MutinySnow.DrawsSky and MutinySnow.DrawsSky() then return end
    local pos,ang,t=flight()
    if not pos and #parcels==0 then return end
    local view=render.GetViewSetup(true)
    local eye=view.origin
    cam.Start3D(vector_origin,view.angles,nil,nil,nil,nil,nil,1,30000)
    local fog=render.GetFogMode()
    render.FogMode(MATERIAL_FOG_NONE)
    render.SuppressEngineLighting(true)
    render.ResetModelLighting(.74,.78,.88)
    render.SetModelLighting(BOX_TOP,1.3,1.2,1)
    if pos then drawFlight(pos-eye,ang,t) end
    drawParcels(true, eye)
    render.SuppressEngineLighting(false)
    render.FogMode(fog)
    cam.End3D()
end

hook.Add("PostDraw2DSkyBox","MutinyXmas.SantasSleigh",drawSky)
hook.Add("MutinySnow.PostDrawSky","MutinyXmas.SantasSleigh",drawSky)

hook.Add("ShutDown", "MutinyXmas.SantasSleigh", clear)

