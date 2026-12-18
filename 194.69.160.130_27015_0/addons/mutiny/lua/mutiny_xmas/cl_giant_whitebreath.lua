-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/cl_giant_whitebreath.lua
local G = MutinyXmas.Giant
local mist = Material("particle/particle_smokegrenade")
local vapour = CreateMaterial("mutiny_xmas_whitebreath_vapour", "UnlitGeneric", {
    ["$basetexture"]="particle/smokesprites0199", ["$vertexcolor"]="1", ["$vertexalpha"]="1",
    ["$translucent"]="1", ["$nocull"]="1"
})
local core = CreateMaterial("mutiny_xmas_breath_core", "UnlitGeneric", {
    ["$basetexture"]="color/white", ["$vertexcolor"]="1", ["$vertexalpha"]="1",
    ["$translucent"]="1", ["$nocull"]="1"
})
local up = Vector(0,0,1)
local snow, shadow, amber = Color(217,235,235), Color(104,145,163), Color(255,190,111)

local function smooth(t)
    t = math.Clamp(t,0,1)
    return t*t*(3-2*t)
end

hook.Add("Think","MutinyXmas.Whitebreath",function()
    local now = CurTime()
    for ent, cast in pairs(G.ClientCasts or {}) do
        if cast.name ~= "Whitebreath" or not IsValid(ent) or not cast.tracks[1] then continue end
        local age = now-cast.start
        local ac = G.Cfg().Whitebreath
        if age < 0 or age > ac.Duration or EyePos():DistToSqr(cast.origin)>5700^2 then continue end
        local ft = math.min(FrameTime(), .1)
        local aim = cast.tracks[1][2]
        cast.viewYaw = math.ApproachAngle(cast.viewYaw or cast.yaw, cast.yaw, 36 * ft)
        cast.viewAim = cast.viewAim and LerpVector(1 - math.exp(-ft * 9), cast.viewAim, aim) or aim
        local view = cast.view or {tracks = {{}}}
        cast.view = view
        view.yaw, view.origin, view.tracks[1][1], view.tracks[1][2] = cast.viewYaw, cast.origin, cast.tracks[1][1], cast.viewAim
        view.dir = Angle(0, cast.viewYaw, 0):Forward()
        view.side = Vector(-view.dir.y, view.dir.x, 0)
        local name, poseAge = G.Pose.Performance(ent)
        cast.jaw = G.BreathMouth(ent,name=="Whitebreath" and poseAge or age)
        if cast.jaw and age < ac.Windup and now >= (cast.emberAt or 0) then
            cast.emberAt = now + .09
            local charge = smooth(age/ac.Windup)
            local cracks = ent:GetNW2Float("MutinyXmas.BreathCracks",0)
            local em = ParticleEmitter(cast.jaw)
            if em then
                for _ = 1, 1 + math.floor(charge*2 + cracks) do
                    local p = em:Add("effects/fleck_glass"..math.random(1,3), cast.jaw + cast.dir*math.Rand(4,22) + VectorRand()*(10+14*charge))
                    if p then
                        p:SetVelocity(VectorRand()*18 - cast.dir*math.Rand(10,30))
                        p:SetDieTime(math.Rand(.35,.6))
                        p:SetStartAlpha(255)
                        p:SetEndAlpha(0)
                        p:SetStartSize(math.Rand(1.6,3.4))
                        p:SetEndSize(.6)
                        p:SetRoll(math.Rand(0,360))
                        p:SetRollDelta(math.Rand(-6,6))
                        p:SetColor(255, 196 + 30*(1-charge), 120 + 60*(1-charge))
                        p:SetGravity(Vector(0,0,-30))
                    end
                end
                em:Finish()
            end
        end
        local stop = ent:GetNW2Float("MutinyXmas.BreathCrackAt",0)
        cast.breathStop = stop>cast.start and stop or nil
        if cast.breathStop or now < (cast.nextBreathRay or 0) then continue end
        cast.nextBreathRay = now + .015
        local axis,length,tr = G.BreathRay(view,ac,age,cast.jaw)
        cast.axis,cast.distance,cast.contact = axis,length,tr.Hit and not tr.StartSolid
    end
end)

local function inhale(cast, ac, age, strength)
    local view = cast.view or cast
    local jaw, dir, side = cast.jaw, view.dir, view.side
    local charge = smooth(age/ac.Windup)
    render.SetMaterial(mist)
    for i=1,17 do
        local t = (i*.417-age*(.75+.15*charge))%1
        local spin = i*2.4+t*2.1+age*.7
        local radius = (130 + i%3*24) * t
        local p = jaw + dir*(t*147) + (side*math.cos(spin)+up*math.sin(spin))*radius
        shadow.a = 135*strength*math.sin(t*math.pi)
        render.DrawSprite(p,18+t*38,13+t*28,shadow)
    end
end

local function jet(cast, age, strength, length)
    local mouth, axis = cast.jaw, cast.axis
    local side = axis:Cross(up):GetNormalized()
    local vertical = side:Cross(axis)
    render.SetMaterial(core)
    for ribbon=0,2 do
        local angle = ribbon*2.0944 + age*.44
        local edge = side*math.cos(angle) + vertical*math.sin(angle)
        for band=-1,1,2 do
            mesh.Begin(MATERIAL_TRIANGLE_STRIP,26)
            for i=0,12 do
                local t=i/12
                local radius=G.BreathWidth(length*t)
                local scroll=t*7.3-age*5.4+ribbon
                local roll=(side*math.sin(scroll)+vertical*math.cos(scroll))*(radius*.17*t)
                local p=mouth+axis*(length*t)+roll
                local fade=smooth(t*18+.4)*smooth((1-t)*6+.1)
                mesh.Position(p)
                mesh.Color(192,222,226,140*strength*fade)
                mesh.AdvanceVertex()
                mesh.Position(p+edge*band*radius*(.71+.17*math.sin(scroll)))
                mesh.Color(66,105,126,0)
                mesh.AdvanceVertex()
            end
            mesh.End()
        end
    end
    render.SetMaterial(vapour)
    for ribbon=1,4 do
        mesh.Begin(MATERIAL_TRIANGLE_STRIP,26)
        for i=0,12 do
            local t = i/12
            local wave = age*4.1 - t*4.4 + ribbon*math.pi*.5
            local rad = G.BreathWidth(t*length)
            local center = mouth + axis*(length*t)
            local across = side*math.cos(wave)+vertical*math.sin(wave)
            local edge = side*(-math.sin(wave))+vertical*math.cos(wave)
            center = center + across*(rad*(.17+.14*t))
            local width = (6+.67*rad)*(.91+.09*math.sin(wave*2))
            local alpha = 170*strength*smooth(t*14+.3)*smooth((1-t)*7+.10)
            for sign=-1,1,2 do
                mesh.Position(center+edge*(width*sign))
                mesh.TexCoord(0,(t*1.64-age*.76+ribbon*.23)%1,.5+sign*.44)
                mesh.Color(171+12*ribbon,197+8*ribbon,207+6*ribbon,alpha)
                mesh.AdvanceVertex()
            end
        end
        mesh.End()
    end
    render.SetMaterial(mist)
    for i=1,24 do
        local t = (age*1.35+i*.38197)%1
        local spin = i*2.399-t*3.2
        local radius = G.BreathWidth(length*t)
        local p = mouth+axis*(length*t)+(side*math.cos(spin)+vertical*math.sin(spin))*(radius*.6)
        snow.a = 175*strength*math.sin(t*math.pi)^.55
        render.DrawSprite(p,radius*1.7,radius*1.05,snow)
    end
    if not cast.contact or length < cast.distance-1 then return end
    render.SetMaterial(mist)
    local at = mouth+axis*length
    for i=1,10 do
        local t = (age*.97+i*.382)%1
        local sign = i%2==0 and 1 or -1
        local p = at+side*(sign*t*(60+i*7))-axis*(t*t*32)+up*(9+53*math.sin(t*math.pi))
        shadow.a = 152*strength*math.sin(t*math.pi)
        render.DrawSprite(p,23+97*t,17+53*t,shadow)
    end
end

function G.DrawWhitebreath(cast, ac, age)
    if not cast.jaw then return end
    local stop = cast.breathStop
    if stop then
        local t = (CurTime()-stop)/.82
        if t<0 or t>=1 then return end
        render.SetMaterial(mist)
        for i=1,14 do
            local a = i*2.39996
            local p = cast.jaw+cast.dir*(20+t*(46+i*3))+
                cast.side*(math.cos(a)*t*135)+up*(math.sin(a)*t*100-t*t*85)
            snow.a = 196*(1-t)*smooth(t*12)
            render.DrawSprite(p,14+48*t,10+32*t,snow)
        end
        return
    end
    local drawIn = smooth(age/.45)*(1-smooth((age-ac.Windup+.06)/.31))
    if drawIn>.002 then inhale(cast,ac,age,drawIn) end
    local t = age-ac.Windup
    local strength = smooth(t/.22)*(1-smooth((age-ac.Release)/.47))
    if strength>.002 and cast.axis and cast.distance>2 then
        jet(cast,age,strength,math.min(cast.distance,math.max(0,t)*ac.JetSpeed))
    end
end

