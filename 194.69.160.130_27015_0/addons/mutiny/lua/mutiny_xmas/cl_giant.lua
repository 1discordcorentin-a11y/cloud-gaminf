-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/cl_giant.lua
local X = MutinyXmas
local G = X.Giant

language.Add("mutiny_xmas_giant", "Frost Giant")
language.Add("mutiny_xmas_minion", "Snow Minion")

G.ClientGiants = G.ClientGiants or {}
G.ClientModels = G.ClientModels or {}

local Giants = G.ClientGiants

for model in pairs(G.ClientModels) do
    if IsValid(model) then model:Remove() end
    G.ClientModels[model] = nil
end

local FX = G.FX
local UP = Vector(0, 0, 1)

local function Col(name, r, g, b)
    local c = X.Config and X.Config.Colors and X.Config.Colors[name]

    return c or Color(r, g, b)
end

local FROST = Col("Frost", 191, 227, 255)
local SNOW = Col("Snow", 238, 243, 247)
local ICE = Color(225, 242, 255)
local SCRATCH = Color(255, 255, 255, 255)

local vapour = Material("particle/particle_smokegrenade")
local VAPOUR = Color(222, 233, 242, 0)

local SMOKE = {}
for k = 1, 9 do SMOKE[k] = "particle/smokesprites_000" .. k end

local FLECK = { "effects/fleck_glass1", "effects/fleck_glass2", "effects/fleck_glass3" }

local DEBRIS = {}

local function Tint(col, a)
    SCRATCH.r, SCRATCH.g, SCRATCH.b = col.r, col.g, col.b
    SCRATCH.a = math.Clamp(a, 0, 255)

    return SCRATCH
end

local function Near(pos, range)
    return EyePos():DistToSqr(pos) <= range * range
end

function G.Sidelined()
    if MutinyComp and MutinyComp.MatchActive then return true end
    if MutinyBackrooms and MutinyBackrooms.Client and MutinyBackrooms.Client.inside == true then return true end
    local ply = LocalPlayer()
    if not IsValid(ply) then return false end
    if ply.tArenaInArena and ply:tArenaInArena() then return true end
    if MGM and MGM.IsParticipant and MGM.IsParticipant(ply) then return true end
    return false
end

local function Hidden()
    return G.Sidelined()
end

local function Track(model)
    G.ClientModels[model] = true

    return model
end

local function Drop(model)
    G.ClientModels[model] = nil
    if IsValid(model) then model:Remove() end
end

local function IcicleModel()
    local cfg = G.Cfg()
    local model = cfg and cfg.IcicleModel

    if not model or not file.Exists(model, "GAME") then return nil end

    return model
end

local function Smoke(em, pos, vel, life, s0, s1, alpha, col, grav, air)
    local p = em:Add(SMOKE[math.random(#SMOKE)], pos)
    if not p then return end

    p:SetVelocity(vel)
    p:SetDieTime(life)
    p:SetStartAlpha(alpha)
    p:SetEndAlpha(0)
    p:SetStartSize(s0)
    p:SetEndSize(s1)
    p:SetRoll(math.Rand(0, 360))
    p:SetRollDelta(math.Rand(-0.6, 0.6))
    p:SetColor(col.r, col.g, col.b)
    p:SetAirResistance(air or 80)
    p:SetGravity(grav or Vector(0, 0, -40))
end

local function Fleck(em, pos, vel, life, size)
    local p = em:Add(FLECK[math.random(#FLECK)], pos)
    if not p then return end

    p:SetVelocity(vel)
    p:SetDieTime(life)
    p:SetStartAlpha(255)
    p:SetEndAlpha(0)
    p:SetStartSize(size)
    p:SetEndSize(size * 0.6)
    p:SetRoll(math.Rand(0, 360))
    p:SetRollDelta(math.Rand(-8, 8))
    p:SetColor(ICE.r, ICE.g, ICE.b)
    p:SetGravity(Vector(0, 0, -700))
    p:SetCollide(true)
    p:SetBounce(0.25)
    p:SetAirResistance(10)
end

local function Flake(em, pos, vel, life, size)
    local p = em:Add("particle/snow", pos)
    if not p then return end

    p:SetVelocity(vel)
    p:SetDieTime(life)
    p:SetStartAlpha(255)
    p:SetEndAlpha(0)
    p:SetStartSize(size)
    p:SetEndSize(0)
    p:SetRoll(math.Rand(0, 360))
    p:SetColor(255, 255, 255)
    p:SetGravity(Vector(0, 0, -260))
    p:SetAirResistance(40)
end

local function Ring(em, pos, radius, count, up, alpha, s0, s1)
    for k = 1, count do
        local a = math.rad(k * 360 / count + math.Rand(-8, 8))
        local dir = Vector(math.cos(a), math.sin(a), 0)

        Smoke(em, pos + dir * radius + Vector(0, 0, 10), dir * math.Rand(60, 160) + Vector(0, 0, up), math.Rand(1.2, 2), s0, s1, alpha, SNOW)
    end
end

local function SnowBurst(pos, radius)
    local em = ParticleEmitter(pos)
    if not em then return end

    local big = radius > 0
    local count = big and 10 or 6

    for _ = 1, count do
        Smoke(em, pos + VectorRand() * 12, VectorRand() * (big and 180 or 90) + Vector(0, 0, 60), math.Rand(0.9, 1.5), big and 30 or 20, big and 120 or 70, 170, SNOW)
    end

    for _ = 1, count * 2 do
        Flake(em, pos, VectorRand() * (big and 260 or 160) + Vector(0, 0, 140), math.Rand(0.8, 1.4), math.Rand(2, 4))
    end

    if big then Ring(em, pos - Vector(0, 0, 14), radius * 0.7, 10, 30, 110, 20, 70) end

    em:Finish()
end

local function Puff(pos, radius)
    local em = ParticleEmitter(pos)
    if not em then return end

    local n = radius > 100 and 14 or 5

    for _ = 1, n do
        local off = VectorRand() * radius * 0.4
        off.z = math.abs(off.z)

        Smoke(em, pos + off + Vector(0, 0, 10), VectorRand() * 50 + Vector(0, 0, 50), math.Rand(1, 1.8), 20 + radius * 0.2, 60 + radius * 0.5, 150, SNOW)
    end

    em:Finish()
end

local function Shatter(pos)
    local em = ParticleEmitter(pos)

    if em then
        for _ = 1, 28 do
            local off = Vector(math.Rand(-120, 120), math.Rand(-120, 120), math.Rand(20, 320))
            Smoke(em, pos + off, VectorRand() * 140 + Vector(0, 0, 40), math.Rand(1.8, 3), 80, 260, 170, SNOW, Vector(0, 0, -20), 40)
        end

        for _ = 1, 70 do
            local off = Vector(math.Rand(-90, 90), math.Rand(-90, 90), math.Rand(40, 320))
            Fleck(em, pos + off, VectorRand() * 420 + Vector(0, 0, 220), math.Rand(1.6, 2.8), math.Rand(3, 9))
        end

        em:Finish()
    end

    local model = IcicleModel()
    if not model then return end

    for _ = 1, 14 do
        local chunk = ClientsideModel(model, RENDERGROUP_OPAQUE)

        if IsValid(chunk) then
            Track(chunk)
            chunk:SetModelScale(math.Rand(2, 4), 0)

            local a = math.Rand(0, math.pi * 2)

            DEBRIS[#DEBRIS + 1] = {
                model = chunk,
                pos = pos + Vector(math.cos(a) * 60, math.sin(a) * 60, math.Rand(80, 280)),
                vel = Vector(math.cos(a) * math.Rand(220, 520), math.sin(a) * math.Rand(220, 520), math.Rand(200, 520)),
                ang = AngleRand(),
                spin = Angle(math.Rand(-400, 400), math.Rand(-400, 400), math.Rand(-200, 200)),
                floor = pos.z + 6,
                die = CurTime() + math.Rand(2.4, 3.4),
            }
        end
    end
end

local Handlers = {}

G.ClientCasts = G.ClientCasts or {}
local casts = G.ClientCasts
local crust = CreateMaterial("mutiny_giant_packed_snow","UnlitGeneric",{
    ["$basetexture"]="nature/snowfloor001a",["$vertexcolor"]="1",["$vertexalpha"]="1",["$translucent"]="1",["$nocull"]="1"
})
local stratum = CreateMaterial("mutiny_giant_exposed_ice","UnlitGeneric",{
    ["$basetexture"]="nature/snowwall003a",["$vertexcolor"]="1",["$vertexalpha"]="1",["$translucent"]="1",["$nocull"]="1"
})
local ridge = Color(54,77,89,240)
local rim = Color(231,242,239,245)
local glass = Color(122,166,177,228)
local cstrikePrint=file.Exists("materials/decals/ropeladderfootprints.vtf","GAME")
local boot=CreateMaterial("mutiny_giant_bootprint","UnlitGeneric",{
    ["$basetexture"]=cstrikePrint and "decals/ropeladderfootprints" or "overlays/bootprint_01",
    ["$vertexcolor"]="1",["$vertexalpha"]="1",["$translucent"]="1",["$nocull"]="1"
})
local bootFrost=CreateMaterial("mutiny_giant_tread_rime","UnlitGeneric",{
    ["$basetexture"]=cstrikePrint and "decals/ropeladderfootprints" or "overlays/bootprint_01",
    ["$vertexcolor"]="1",["$vertexalpha"]="1",["$additive"]="1",["$color"]="[2.8 2.8 2.8]",["$nocull"]="1"
})
local soles=cstrikePrint and {{62/256,89/512,104/256,137/512},{151/256,71/512,192/256,114/512}}
    or {{2/256,1/256,30/256,61/256},{30/256,14/256,55/256,73/256}}
local castName = {}
for name, id in pairs(G.CastID) do castName[id] = name end
local HELD = {Reel = true, Stage = true}
local LINGER = {Calve = true, Breakwater = true}

local splinters = {}
local handprints = {}
local nextShellSound = 0

local function shellHits()
    local count = net.ReadUInt(3)
    local now, eye = CurTime(), EyePos()
    local emitter, nearest, nearestDistance
    for i = 1, count do
        local pos, normal, power = net.ReadVector(), net.ReadNormal(), net.ReadUInt(5)
        local distance = pos:DistToSqr(eye)
        if distance < 2500^2 then
            if not nearestDistance or distance < nearestDistance then nearest, nearestDistance = pos, distance end
            emitter = emitter or ParticleEmitter(pos)
            if emitter then
                for j = 1, math.min(7, 2 + power) do
                    Fleck(emitter, pos + normal * 2, normal * math.Rand(75, 190) + VectorRand() * 83, math.Rand(.24, .55), math.Rand(2, 5))
                end
            end
            local tangent = normal:Angle():Right()
            local bitangent = normal:Cross(tangent)
            if #splinters >= 12 then table.remove(splinters, 1) end
            splinters[#splinters + 1] = {at = now, pos = pos + normal * 3, a = tangent * (11 + power * .7),
                b = bitangent * (8 + power * .4), normal = normal}
        end
    end
    if emitter then emitter:Finish() end
    if nearestDistance and nearestDistance < 1100^2 and now >= nextShellSound then
        nextShellSound = now + .35
        sound.Play("physics/glass/glass_impact_bullet" .. math.random(1, 3) .. ".wav", nearest, 70, math.random(122, 143), .38)
    end
end

local function drawSplinters(now)
    for i = #splinters, 1, -1 do
        local s = splinters[i]
        local age = now - s.at
        if age >= .24 then
            table.remove(splinters, i)
        else
            local colour = Tint(rim, 240 * (1 - age / .24))
            local pos = s.pos + s.normal * (age * 18)
            render.SetMaterial(crust)
            render.DrawBeam(pos - s.a, pos, 3, 0, .5, colour)
            render.DrawBeam(pos, pos + s.a * .7 + s.b, 2, .5, 1, colour)
            render.DrawBeam(pos, pos - s.b, 2, 0, 1, colour)
        end
    end
end

Handlers[FX.Combat] = function()
    local ent, id = net.ReadEntity(), net.ReadUInt(3)
    local start, origin, yaw = net.ReadFloat(), net.ReadVector(), net.ReadFloat()
    local tracks = {}
    for i = 1, net.ReadUInt(2) do
        local points = {}
        for j = 1, net.ReadUInt(6) do points[j] = net.ReadVector() end
        if #points > 1 then tracks[#tracks+1] = points end
    end
    local name = castName[id]
    local profile = name == "Breakwater" and G.ReadBreakwaterProfile()
    if not IsValid(ent) or not name then return end
    local previous = casts[ent]
    if previous and previous.start >= start then return end
    local dir = Angle(0,yaw,0):Forward()
    local cast = {ent=ent,name=name,start=start,received=CurTime(),origin=origin,yaw=yaw,dir=dir,
        side=Vector(-dir.y,dir.x,0),tracks=tracks,profile=profile}
    if previous and previous.name == name and name == "Whitebreath" and start - previous.start < 1 then
        for _, key in ipairs({"start","received","seen","ended","jaw","emberAt","axis","distance","contact","breathStop","viewYaw","viewAim"}) do
            cast[key] = previous[key]
        end
        cast.viewYaw = cast.viewYaw or previous.yaw
        cast.viewAim = cast.viewAim or previous.tracks[1] and previous.tracks[1][2]
    end
    casts[ent] = cast
    if name == "Breakwater" and G.PrimeBreakwater then G.PrimeBreakwater(cast) end
end

local function ease(fraction)
    local t = math.Clamp(fraction,0,1)
    return t*t*(3-2*t)
end

local function faded(colour, gain)
    if not gain or gain >= 1 then return colour end
    return Tint(colour,colour.a*gain)
end

local cuts,cutCount={},0
local profile={
    {-1.90,83,104,113,0},{-.64,67,90,102,83},{-.10,36,54,68,156},
    {.27,138,161,162,126},{.63,231,242,236,164},{1.76,205,219,216,0}
}
local cutVertex=Vector()
local function cutPoint(p,side,width,shade,gain)
    local offset=width*shade[1]
    local x,y,z=p.x+side.x*offset,p.y+side.y*offset,p.z+side.z*offset
    cutVertex:SetUnpacked(x,y,z)
    mesh.Position(cutVertex) mesh.TexCoord(0,x*.012+z*.006,y*.012)
    mesh.Color(shade[2],shade[3],shade[4],shade[5]*gain) mesh.AdvanceVertex()
end
local function gouge(a,b,side,w0,w1,gain)
    cutCount=cutCount+1
    local stroke=cuts[cutCount]
    if not stroke then stroke={} cuts[cutCount]=stroke end
    stroke[1],stroke[2],stroke[3],stroke[4],stroke[5],stroke[6]=a,b,side,w0,w1,gain
end
local function drawCuts()
    if cutCount==0 then return end
    render.SetMaterial(crust)
    mesh.Begin(MATERIAL_QUADS,cutCount*(#profile-1))
    for i=1,cutCount do
        local v=cuts[i]
        for j=1,#profile-1 do
            local outer,inner=profile[j],profile[j+1]
            cutPoint(v[1],v[3],v[4],outer,v[6]) cutPoint(v[1],v[3],v[4],inner,v[6])
            cutPoint(v[2],v[3],v[5],inner,v[6]) cutPoint(v[2],v[3],v[5],outer,v[6])
        end
    end
    mesh.End()
    cutCount=0
end

local function slab(p,side,dir,w,depth,height,shift,gain)
    local back=p-dir*(depth*.76)
    local a,b=back-side*(w*.76),p-dir*(depth*.41)+side*w
    local c,d=p+dir*(depth*.73)+side*(w*.51),p+dir*depth-side*(w*.91)
    local lean=dir*(depth*.23)+side*shift
    local ra,rb=a+lean+UP*(height*.41),b+lean+UP*(height*.57)
    local rc,rd=c+lean+UP*(height*.84),d+lean+UP*height
    render.SetMaterial(stratum)
    render.DrawQuad(a,b,rb,ra,faded(ridge,gain))
    render.DrawQuad(b,c,rc,rb,faded(glass,gain))
    render.DrawQuad(c,d,rd,rc,faded(ridge,gain))
    render.DrawQuad(d,a,ra,rd,faded(glass,gain))
    render.SetMaterial(crust)
    render.DrawQuad(ra,rb,rc,rd,faded(rim,gain))
end

local function lane(cast, path, width, age, windup, speed, charge, gain)
    local side = cast.side
    local front = (age-windup)*speed
    local progress = math.Clamp(age/windup,0,1)
    local length = (#path-1)*G.TrackStep
    local tail = math.max(0,front-180)
    if tail>=length then return end
    local light = Tint(rim,(130+108*progress)*gain)
    if not path.edges or not path.seams then
        path.edges = {{},{}}
        path.seams = {}
        for edge=1,2 do
            local offset = side*width*(edge==1 and -1 or 1)+UP*5
            local pts = path.edges[edge]
            pts[1] = path[1]+offset
            for i=2,#path do
                local bend = math.sin(i*4.71+edge*.8)*(charge and 3.8 or 12)
                pts[#pts+1] = (path[i-1]+path[i])*.5+offset+side*bend
                pts[#pts+1] = path[i]+offset
            end
        end
        for i=2,#path do
            local p=path[i]
            path.seams[i]=math.sin(p.x*.039+p.y*.027+i*.61)
        end
    end
    if not path.caps then
        path.caps = {}
        for c=1,2 do
            local at = c==1 and path[1] or path[#path]
            local inner = c==1 and path[2] or path[#path-1]
            local out = inner and at-inner or cast.dir*(c==1 and -1 or 1)
            out.z = 0
            if out:LengthSqr()<1 then out = cast.dir*(c==1 and -1 or 1) end
            out:Normalize()
            local across = Vector(-out.y,out.x,0)
            local arc = {}
            for k=0,6 do
                local f = k/3-1
                local jag = (k==0 or k==6) and 0 or 2.5*math.sin(k*2.3+c)
                arc[k+1] = {at+across*(width*f)+out*jag+UP*5, out, 4+1.4*math.sin(k*1.7+c)}
            end
            path.caps[c] = arc
        end
    end
    for c,arc in ipairs(path.caps) do
        if c==2 or tail<=0 then
            for k=1,#arc-1 do
                local p,q = arc[k],arc[k+1]
                gouge(p[1],q[1],p[2],p[3],q[3],gain*(.55+.45*progress))
            end
        end
    end
    render.SetMaterial(crust)
    local edgeStep = G.TrackStep*.5
    local index = math.floor(tail/edgeStep)+1
    local fraction = tail/edgeStep-index+1
    for _,edge in ipairs(path.edges) do
        render.StartBeam(#edge-index+1)
        local tip = fraction>0 and LerpVector(fraction,edge[index],edge[index+1]) or edge[index]
        render.AddBeam(tip,6.2*(1-ease((front-144)/36)),(index+fraction)*.5,light)
        for i=index+1,#edge do
            local taper = ease(((i-1)*edgeStep-front+180)/60)
            render.AddBeam(edge[i],(7+3*math.sin(i*1.54))*taper,i*.5,light)
        end
        render.EndBeam()
    end
    local first = math.floor(tail/G.TrackStep)+2
    for i=first,#path do
        local dist = (i-1)*G.TrackStep
        local behind = front-dist
        local a,b = path[i-1]+UP*5,path[i]+UP*5
        local noise=path.seams[i]
        local previous=path.seams[i-1] or noise*.4
        local mark=gain*ease((dist-G.TrackStep-front+180)/54)
        if mark>0 then
            render.SetMaterial(crust)
            if charge then
                for s=-1,1,2 do
                    local start=a+side*(s*width-s*(10+previous*7))
                    local stop=b+side*(s*width-s*(10+noise*7))
                    local elbow=LerpVector(.38+.13*noise,start,stop)+side*(s*(7+noise*4))
                    gouge(start,elbow,side*s,3+previous*1.1,5+noise*2,mark)
                    gouge(elbow,stop,side*s,5+noise*2,3+noise*1.1,mark)
                    if noise*s>.25 then
                        local lip=elbow-side*s*(14+noise*6)+cast.dir*(9+7*s)
                        gouge(elbow,lip,cast.dir,3.7,1,mark*.76)
                    end
                end
            else
                local start=a+side*(previous*width*.42)
                local stop=b+side*(noise*width*.42)
                local split=LerpVector(.47+.11*noise,start,stop)-side*(noise*16)
                gouge(start,split,side,4+previous*1.8,6.6+noise*2,mark)
                gouge(split,stop,side,6.6+noise*2,4+noise*1.8,mark)
                local chip=split+cast.dir*(9+noise*12)+side*(noise>=0 and -width*.72 or width*.67)
                gouge(split,chip,cast.dir,4.1,.8,mark*.83)
            end
        end
        if not charge and behind > -G.TrackStep and behind < 150 then
            local growth = math.sin(math.Clamp((behind+G.TrackStep)/(150+G.TrackStep),0,1)*math.pi)
            local opacity = gain*ease(growth*3)
            local p=b+side*(noise*width*.32)
            local spread=ease(growth*4)
            slab(p,side,cast.dir,(18+noise*6)*spread,27*spread,growth*(62+noise*25),noise*15*growth,opacity)
            slab(p-side*24+cast.dir*(14+noise*5),side,-cast.dir,12*spread,15*spread,growth*(28-noise*12),-noise*7*growth,opacity)
        end
    end
    if charge and front>0 and front<length then
        local crestGain = gain*ease(front/46)*ease((length-front)/46)
        local p = G.TrackPoint(path,front)+UP*8
        for sign=-1,1,2 do
            for j=0,3 do
                local k=j/3
                local drift=math.sin(front*.019+j*3.3+sign)
                local snow=p+side*sign*(9+k*width*.79)-cast.dir*(k*k*43+9*drift+sign*5)
                slab(snow,side*sign,cast.dir,10+5*k,12+5*drift,12+11*(1-k)+5*drift,sign*7,crestGain)
            end
        end
    end
end

local function rakeFloor(cast, ac, angle, ring)
    local slot = math.Clamp((angle/ac.Arc+1)*12,0,24)
    local index = math.floor(slot)
    cast.floor = cast.floor or {}
    local function sample(i)
        local key = i*8+ring
        local p = cast.floor[key]
        if p then return p end
        local dir = Angle(0,cast.yaw-ac.Arc+i*ac.Arc/12,0):Forward()
        p = cast.origin+dir*(ac.Range*ring/6)
        local tr = util.TraceLine({start=p+UP*98,endpos=p-UP*116,mask=MASK_SOLID_BRUSHONLY})
        if tr.Hit and not tr.StartSolid and not tr.HitSky and tr.HitNormal.z>.7 then p=tr.HitPos end
        cast.floor[key] = p+UP*5
        return cast.floor[key]
    end
    return LerpVector(slot-index,sample(index),sample(math.min(index+1,24)))
end

local function rakeArc(cast, ac, age, gain)
    local origin = cast.origin+UP*9
    local fraction = math.Clamp((age-ac.Begin)/ac.Sweep,0,1)
    local endFade = ease((ac.Begin+ac.Sweep+.18-age)/.18)
    if endFade<=0 then return end
    gain = gain*endFade
    local finish = ac.Arc*(1-2*fraction)
    local previous
    local step = ac.Arc/12
    for i = 0,24 do
        local angle = -ac.Arc + step*i
        if angle>finish+step then break end
        local dir = Angle(0,cast.yaw+angle,0):Forward()
        local p = rakeFloor(cast,ac,angle,6)
        if previous then
            local part = math.Clamp((finish-angle+step)/step,0,1)
            if part>0 then
                local edge=part==1 and p or LerpVector(part,previous,p)
                render.SetMaterial(crust)
                local grain=math.sin(i*2.47+cast.yaw*.065)
                local head=LerpVector(.04+.13*(grain+1),previous,edge)-dir*(1.9+3.2*grain)
                local tip=LerpVector(.95-.045*math.cos(i*3.7),previous,edge)
                local fold=LerpVector(.44+.17*grain,head,tip)-dir*(2.3+grain*3)
                gouge(head,fold,dir,1.5,4.25+grain*1.35,gain)
                gouge(fold,tip,dir,4.25+grain*1.35,.86,gain*.93)
                if grain>.18 then
                    local splinter=LerpVector(.62,head,fold)-dir*(4.5+grain*4)
                    local lip=LerpVector(.71,fold,tip)-dir*(7+grain*5)
                    gouge(splinter,lip,dir,1+grain,2.1+grain,gain*.84)
                    gouge(lip,tip,dir,2.1+grain,.45,gain*.77)
                end
            end
        end
        if i%3==0 then
            local tangent=Vector(-dir.y,dir.x,0)
            local chip=rakeFloor(cast,ac,angle+math.sin(i*5.1)*3,5)
            render.SetMaterial(crust)
            local branch=LerpVector(.33+.10*math.cos(i),p,chip)+tangent*(math.sin(i)*6)
            local endpos=LerpVector(.62+.19*math.cos(i),p,chip)
            local strength=gain*ease((finish-angle+step)/step)
            gouge(p,branch,tangent,4.1,2.2,strength)
            gouge(branch,endpos,tangent,2.2,.54,strength*.9)
        end
        previous = p
    end
    local arm = Angle(0,cast.yaw+finish,0):Forward()
    local rise = ease((age-ac.Begin)/.1)
    local width = Vector(-arm.y,arm.x,0)
    if rise<1 then
        local last = rakeFloor(cast,ac,finish,0)
        for ring=1,6 do
            local p = rakeFloor(cast,ac,finish,ring)
            local chip=math.sin(ring*2.21)
            local start=LerpVector(.13+.06*chip,last,p)+width*(2.4*chip)
            local endpos=LerpVector(.88-.08*chip,last,p)
            gouge(start,endpos,width,2.1+chip,.76,gain*(1-rise))
            last = p
        end
    end
    if rise<=0 then return end
    gain = gain*rise
    local foot = rakeFloor(cast,ac,finish,0)
    for ring=1,6 do
        local p = rakeFloor(cast,ac,finish,ring)
        local slant=math.sin(ring*3.46)
        local bend=math.cos(ring*1.71)
        local split=LerpVector(.37+slant*.11,foot,p)+width*(3.5+bend*6)
        gouge(foot,split,width,2.2,5.3+bend,gain)
        gouge(split,p,width,5.3+bend,1.4,gain)
        local seam=(arm+width*(slant*.62)):GetNormalized()
        local across=Vector(-seam.y,seam.x,0)
        slab(p+width*slant*6,across,seam,6+ring*.64,10+slant*4,ac.Height*(.48+.31*bend)*rise,slant*11*rise,gain)
        slab(split-width*(8+3*bend),-across,seam,3.1+bend,6+slant,ac.Height*(.22+.11*slant)*rise,-4*rise,gain)
        foot=p
    end
    local bone = cast.ent:LookupBone("r_fingerend_jnt")
    local matrix = bone and cast.ent:GetBoneMatrix(bone)
    if matrix then
        local tip = matrix:GetTranslation()
        local distance = math.Clamp((tip-origin):Length2D()/ac.Range,0,1)*6
        local ring = math.floor(distance)
        local contact = LerpVector(distance-ring,rakeFloor(cast,ac,finish,ring),rakeFloor(cast,ac,finish,math.min(6,ring+1)))
        if contact:DistToSqr(tip)<125^2 then
            local lift=ease(1-tip:Distance(contact)/125)*rise
            for i=1,3 do
                local t=i/4
                local chip=LerpVector(t,tip,contact)+width*(i%2==0 and 7 or -5)+UP*(math.sin(t*math.pi)*12*lift)
                slab(chip,width,arm,2.4+t*2,3+t*2,(6+t*5)*lift,3*lift,gain*lift)
            end
        end
    end
    for j=5,0,-1 do
        local past = math.min(ac.Arc,finish+j*5)
        local trail = Angle(0,cast.yaw+past,0):Forward()
        local curl=math.sin(j*2.17+2.2)
        local point=rakeFloor(cast,ac,past,6)-trail*(9+5*j+curl*6)+UP*(4+rise*(18-j*2))
        local weight=gain*(1-j*.13)*ease((ac.Arc-finish+1-j*4)/9)
        if weight>0 then
            local side=Vector(-trail.y,trail.x,0)
            slab(point,side,trail,2.7+curl,5+j*.6,(10-j)*rise,curl*5,weight)
        end
    end
end

local function surveyHush(cast,now)
    if now<(cast.sightAt or 0) then return end
    cast.sightAt=now+.1
    cast.heard,cast.foot=false,nil
    local ply=LocalPlayer()
    if not IsValid(ply) or not ply:Alive() or ply:GetObserverMode()~=OBS_MODE_NONE or ply:InVehicle() or ply:GetNWInt("SH_SZ.Safe",0)>0 then return end
    local pos=ply:GetPos()
    local delta=pos-cast.origin
    if delta:Length2DSqr()>G.Cfg().Hush.Range^2 or math.abs(delta.z)>=1200 then return end
    local trace=util.TraceLine({start=cast.ent:MouthPos(),endpos=ply:WorldSpaceCenter(),mask=MASK_SHOT,
        filter=function(other) return not other:IsPlayer() and not other:IsNPC() and not other:IsNextBot()
            and other:GetClass()~=G.Cfg().MinionClass end})
    if trace.Hit or trace.StartSolid then return end
    cast.heard=true
    local ground=util.TraceLine({start=pos+UP*28,endpos=pos-UP*124,mask=MASK_SOLID_BRUSHONLY})
    if ground.Hit and not ground.HitSky and not ground.StartSolid and ground.HitNormal.z>.55 then
        cast.foot,cast.normal=ground.HitPos,ground.HitNormal
    end
end

local function soleVertex(pos,u,v,r,g,b,a)
    mesh.Position(pos) mesh.TexCoord(0,u,v) mesh.Color(r,g,b,a) mesh.AdvanceVertex()
end
local function sole(center,dir,side,uv,r,g,b,a)
    local toe,heel=center+dir*12.5,center-dir*12.5
    local wide=side*8
    soleVertex(toe-wide,uv[1],uv[2],r,g,b,a) soleVertex(toe+wide,uv[3],uv[2],r,g,b,a)
    soleVertex(heel+wide,uv[3],uv[4],r,g,b,a) soleVertex(heel-wide,uv[1],uv[4],r,g,b,a)
end

local function hushPattern(cast, ac, age)
    local ent = cast.ent
    local mouth = ent:MouthPos()
    local listening = age >= ac.Windup and age <= ac.Release
    local build = math.Clamp(age/ac.Windup,0,1)
    local release = math.Clamp((age-ac.Windup)/(ac.Release-ac.Windup),0,1)
    local right = cast.side
    local draw = (listening and 1 or build)*(1-ease((age-ac.Release)/.4))
    if draw > .01 and Near(mouth, 3200) then
        render.SetMaterial(vapour)
        for j=1,12 do
            local t = (age*(listening and .62 or .4)+j*.0833)%1
            local reach = (1-t)*(1-t)
            local spread = math.sin(j*2.39)
            local p = mouth+cast.dir*(30+300*reach)+right*(spread*170*reach)+UP*(math.cos(j*1.71)*70*reach-12*reach)
            local size = 18+70*reach
            VAPOUR.a = 58*draw*math.sin(t*math.pi)
            render.DrawSprite(p,size,size*.72,VAPOUR)
        end
    end
    local ply=LocalPlayer()
    if not cast.heard or not IsValid(ply) then return end
    local vel = ply:GetVelocity()
    local speed = math.sqrt(vel.x^2+vel.y^2)
    local moving = speed > ac.Speed
    if moving and CurTime() >= (cast.nextChime or 0) then
        cast.nextChime = CurTime()+(listening and .3 or .62)
        sound.Play("ambient/levels/canals/windchime2.wav",ply:GetPos()+UP*45,64,listening and 142 or 113,.55)
    end
    if not cast.foot then return end
    local normal=cast.normal
    local offset=ply:GetPos()-cast.foot
    local pos=cast.foot+Vector(offset.x,offset.y,-(normal.x*offset.x+normal.y*offset.y)/normal.z)+normal*2
    if moving then cast.trackDir=Vector(vel.x/speed,vel.y/speed,0) end
    local heading=cast.trackDir or cast.dir
    local side=normal:Cross(heading):GetNormalized()
    local dir=side:Cross(normal)
    local alert=ease((speed-ac.Speed*.5)/math.max(1,ac.Speed*.9))
    local power=.63+.24*build+(listening and .13 or 0)
    for layer=1,2 do
        render.SetMaterial(layer==1 and bootFrost or boot)
        mesh.Begin(MATERIAL_QUADS,layer==2 and moving and 4 or 2)
        for foot=-1,1,2 do
            local uv=soles[foot<0 and 1 or 2]
            local center=pos+side*foot*9+dir*(foot*(6+5*alert))
            local toeDir=(dir+side*foot*.105):GetNormalized()
            local across=normal:Cross(toeDir)
            if layer==1 then
                sole(center+dir*1.6+across*foot*.76,toeDir,across,uv,226,242-60*alert,244-118*alert,power*136)
            else
                if moving then
                    local previous=center-dir*(33+foot*9)-side*foot*3
                    sole(previous,toeDir,across,uv,150,170,174,power*139)
                end
                sole(center+normal*.22,toeDir,across,uv,120,145,155,power*251)
            end
        end
        mesh.End()
    end
end

hook.Add("PostDrawTranslucentRenderables","MutinyXmas.GiantCombat",function(depth,sky,sky3d)
    if depth or sky or sky3d or Hidden() then return end
    local now = CurTime()
    local eye = EyePos()
    if #splinters > 0 then drawSplinters(now) end
    for ent,cast in pairs(casts) do
        local age = now-cast.start
        local ac = G.Cfg()[cast.name]
        local duration = ac.Duration or 4
        local linger = cast.name=="Calve" and .22 or 0
        local distanceSqr = eye:DistToSqr(cast.origin)
        if not IsValid(ent) or ent:GetPhase()>=G.Phase.Leave or age>duration+linger then
            casts[ent] = nil
        elseif distanceSqr<5200^2 then
            local gain
            if cast.name=="Rake" or cast.name=="Charge" or cast.name=="Calve" then
                local distanceGain = distanceSqr<=4600^2 and 1 or ease((5200-math.sqrt(distanceSqr))/600)
                gain = distanceGain*(.36+.64*ease((now-(cast.received or cast.start))/.14))
                if linger>0 and age>duration then gain = gain*ease((duration+linger-age)/linger) end
            end
            if cast.name=="Rake" then
                rakeArc(cast,ac,age,gain)
            elseif cast.name=="Hush" then
                hushPattern(cast,ac,age)
            elseif cast.name=="Breakwater" then
                if G.DrawBreakwater then G.DrawBreakwater(cast,ac,age) end
            elseif cast.name=="Whitebreath" then
                if G.DrawWhitebreath then G.DrawWhitebreath(cast,ac,age) end
            else
                local charge = cast.name=="Charge"
                local stop = charge and ent:GetNW2Float("MutinyXmas.GiantStopAt",0) or 0
                if stop<cast.start then stop=0 end
                if stop<=0 or now<stop+.22 then
                    local travelAge = math.min(age,duration)
                    if stop>0 and now>=stop then
                        travelAge = stop-cast.start
                        gain = gain*ease((stop+.22-now)/.22)
                    end
                    for i,path in ipairs(cast.tracks) do
                        lane(cast,path,charge and ac.Reach or ac.Width,travelAge,ac.Windup+(i-1)*(ac.Stagger or 0),ac.Speed,charge,gain)
                    end
                end
                if not cast.cracked and age>=ac.Windup then
                    cast.cracked = true
                    sound.Play(charge and "physics/concrete/boulder_impact_hard2.wav" or "physics/glass/glass_largesheet_break1.wav",cast.origin,96,charge and 57 or 84,.82)
                    util.ScreenShake(cast.origin,charge and 3 or 4,7,.45,1250)
                end
            end
        end
    end
    drawCuts()
end)

local function Paper(pos)
    local em = ParticleEmitter(pos)
    if not em then return end
    for n = 1, 16 do
        local p = em:Add("effects/fleck_cement" .. math.random(1, 2), pos + VectorRand() * 10 + UP * 12)
        if p then
            p:SetVelocity(VectorRand() * 160 + UP * math.Rand(80, 230))
            p:SetDieTime(math.Rand(1.4, 2.4))
            p:SetStartAlpha(255)
            p:SetEndAlpha(0)
            p:SetStartSize(math.Rand(2.5, 5))
            p:SetEndSize(2)
            p:SetRoll(math.Rand(0, 360))
            p:SetRollDelta(math.Rand(-6, 6))
            if n % 3 == 0 then p:SetColor(236, 196, 112) else p:SetColor(176, 34, 42) end
            p:SetGravity(Vector(0, 0, -160))
            p:SetAirResistance(120)
            p:SetCollide(true)
        end
    end
    em:Finish()
end

local function Shards(pos)
    if not G.ThrowIcicle then return end
    for k = 1, 5 do
        local a = k * math.pi * 0.4 + math.Rand(-0.3, 0.3)
        local out = Vector(math.cos(a), math.sin(a), 0)
        local bit = G.ThrowIcicle(pos + out * 8 + UP * 10, out * math.Rand(160, 300) + UP * math.Rand(40, 90), math.Rand(0.6, 1.1), pos.z - 30, 3)
        if bit then bit.lift = 4 end
    end
end

Handlers[FX.Burst] = function()
    local pos = net.ReadVector()
    local r = net.ReadUInt(11)

    if Near(pos, 3500) then
        SnowBurst(pos, r)
        if r > 0 and Near(pos, 2200) then
            Shards(pos)
            if r >= 140 then Paper(pos) end
        end
    end

    if r > 0 then
        sound.Play("physics/surfaces/sand_impact_bullet" .. math.random(1, 4) .. ".wav", pos, 85, 60, 1)
        sound.Play("zpn/sfx/zpn_ice_explo.wav", pos, 80, math.random(115, 130), 0.6)
    else
        sound.Play("physics/surfaces/sand_impact_bullet" .. math.random(1, 4) .. ".wav", pos, 80, 85, 0.9)
    end
end

local nextCrystal=0
Handlers[FX.Puff] = function()
    local pos = net.ReadVector()
    local r = net.ReadUInt(11)

    if Near(pos, 3500) then Puff(pos, r) end

    local now=CurTime()
    if now>=nextCrystal and Near(pos,1800) then
        nextCrystal=now+.18
        sound.Play("physics/glass/glass_impact_bullet2.wav",pos,72,math.random(102,124),.38)
    end
end

Handlers[FX.Shatter] = function()
    local pos = net.ReadVector()
    net.ReadUInt(11)

    if Near(pos, 5000) then Shatter(pos) end

    sound.Play("zpn/sfx/zpn_ice_explo.wav", pos, 120, 80, 1)
    sound.Play("physics/glass/glass_sheet_break" .. math.random(1, 3) .. ".wav", pos, 110, 70, 1)
    util.ScreenShake(pos, 10, 12, 1.6, 2200)
end

Handlers[FX.Thaw] = function()
    local ent = net.ReadEntity()
    if not IsValid(ent) then return end

    ent:EmitSound("npc/antlion_guard/antlion_guard_shellcrack2.wav",100,92,.8,CHAN_STATIC)

    local pos = ent:GetPos()
    if not Near(pos, 4000) then return end

    local em = ParticleEmitter(pos)
    if not em then return end

    for _ = 1, 50 do
        local a = math.Rand(0, math.pi * 2)
        local dir = Vector(math.cos(a), math.sin(a), 0)

        Fleck(em, pos + dir * math.Rand(40, 90) + Vector(0, 0, math.Rand(60, 300)), dir * math.Rand(160, 360) + Vector(0, 0, math.Rand(80, 260)), math.Rand(1.4, 2.4), math.Rand(3, 7))
    end

    for _ = 1, 8 do
        Smoke(em, pos + Vector(math.Rand(-80, 80), math.Rand(-80, 80), math.Rand(80, 280)), VectorRand() * 60, math.Rand(1.5, 2.4), 60, 180, 120, FROST)
    end

    em:Finish()
end

net.Receive(G.NetFX, function()
    local kind = net.ReadUInt(4)
    if kind == FX.Frostfall and G.ReadFrostfall then return G.ReadFrostfall() end
    if kind == FX.ShellHit then return shellHits() end
    local fn = Handlers[kind]

    if fn then fn() end
end)

hook.Add("MutinyXmas.EventChanged","MutinyXmas.Giant",function(id, ev)
    if id=="giant" and not ev then
        table.Empty(casts)
        table.Empty(splinters)
        table.Empty(handprints)
    end
end)

function G.TrackGiant(ent)
    Giants[ent] = true
end

function G.ForgetGiant(ent)
    Giants[ent] = nil
    casts[ent] = nil

    if ent.GiantEmitter then
        ent.GiantEmitter:Finish()
        ent.GiantEmitter = nil
    end
end

for _,ent in ipairs(ents.FindByClass(G.Cfg().Class)) do
    G.TrackGiant(ent)
end

local function Emitter(ent)
    local em = ent.GiantEmitter
    if not em then
        em = ParticleEmitter(ent:GetPos())
        ent.GiantEmitter = em
    end

    if em then em:SetPos(ent:GetPos()) end

    return em
end

local fingers={
    {-17,-7,-31,3,-44,9,5.1},{-13,5,-19,29,-24,43,4.4},
    {-3,9,-3,36,-5,53,5.2},{7,7,12,31,16,45,4.6},{16,3,24,20,29,31,3.6}
}

local function palmStrike(ent, hand, cycle, weight, now)
    local pose = G.Pose
    if not pose or not pose.Bones then return end
    local axes = pose.Matrices(ent, "Stride", cycle, weight)
    if not axes then return end
    local tip
    for i, bone in ipairs(pose.Bones) do
        if bone[1] == hand then tip = axes[i]:GetTranslation() break end
    end
    if not tip then return end
    local tr = util.TraceLine({start = tip + UP * 38, endpos = tip - UP * 90, mask = MASK_SOLID_BRUSHONLY})
    if not tr.Hit or tr.StartSolid or tr.HitNormal.z < .5 then return end
    local pos = tr.HitPos + tr.HitNormal * 2
    local side = tr.HitNormal:Cross(ent:FaceDir()):GetNormalized()
    local front = side:Cross(tr.HitNormal)
    local handed=hand=="r_fingerend_jnt" and side or -side
    local grain=math.sin(pos.x*.053+pos.y*.09)
    local mark={at=now,pos=pos,side=handed,front=front,cuts={}}
    for i,f in ipairs(fingers) do
        local root=pos+handed*f[1]+front*f[2]
        local knuckle=pos+handed*f[3]+front*(f[4]+grain*2)
        local scratch=pos+handed*(f[5]+grain*(i-3))+front*(f[6]+grain*5)
        mark.cuts[i]={root,knuckle,scratch,f[7]}
    end
    if #handprints == 14 then table.remove(handprints, 1) end
    handprints[#handprints + 1] = mark
    sound.Play("physics/concrete/boulder_impact_hard" .. math.random(1, 4) .. ".wav", pos, 87, math.random(57, 68), .78)
    sound.Play("physics/glass/glass_impact_bullet" .. math.random(1, 3) .. ".wav", pos, 76, math.random(81, 95), .60)
    util.ScreenShake(pos, 2.4, 6, .34, 820)
    local em = Emitter(ent)
    if em then
        Ring(em, pos, 19, 6, 32, 102, 13, 42)
        for i = 1, 5 do Fleck(em, pos, side * math.Rand(-100, 100) + front * 54 + UP * math.Rand(45, 110), .65, 3) end
    end
end

local function walkingContact(ent, now)
    local pose = G.Pose
    if not pose then return end
    local name, cycle, weight = pose.Performance(ent)
    if name ~= "Stride" or weight < .60 then ent.LastPalmHalf = nil return end
    local half = cycle < .5 and 0 or 1
    if ent.LastPalmHalf ~= nil and half ~= ent.LastPalmHalf then
        palmStrike(ent, half == 0 and "r_fingerend_jnt" or "l_fingerend_jnt", cycle, weight, now)
    end
    ent.LastPalmHalf = half
end

hook.Add("PostDrawTranslucentRenderables", "MutinyXmas.GiantHands", function(depth, sky, sky3d)
    if depth or sky or sky3d or #handprints == 0 then return end
    local now = CurTime()
    render.SetMaterial(crust)
    for i = #handprints, 1, -1 do
        local mark = handprints[i]
        local age = now - mark.at
        if age > 5.5 then
            table.remove(handprints, i)
        elseif Near(mark.pos,2200) then
            local power=math.min(1,(5.5-age)/1.55)*(.82+.18*(1-ease(age/.5)))
            local heel=mark.pos-mark.front*23
            local palm=mark.pos+mark.front*8
            gouge(heel,palm,mark.side,9.2,16.2,power)
            for _, cut in ipairs(mark.cuts) do
                gouge(cut[1],cut[2],mark.side,cut[4]*1.2,cut[4],power)
                gouge(cut[2],cut[3],mark.side,cut[4],.7,power)
            end
        end
    end
    drawCuts()
end)

local function GiantFrame(ent, now, ft)
    local cfg = G.Cfg()
    local pos = ent:GetPos()
    local phase = ent:GetPhase()
    local active=casts[ent]
    local current = ent:GetNW2String("MutinyXmas.GiantAct","")
    if active then
        if current == active.name then active.seen = true
        elseif active.seen and not active.ended then active.ended = now end
    end
    if active and HELD[current] then
        local cut = ent:GetNW2Float("MutinyXmas.GiantActAt",0)
        local ac = cfg[active.name]
        if cut > active.start and cut <= (active.ended or cut) + .1 and not (LINGER[active.name] and ac and cut-active.start >= ac.Windup) then
            casts[ent] = nil
            active = nil
        end
    end
    if active and active.name=="Hush" then surveyHush(active,now) end

    if phase == G.Phase.Fight and now >= (ent.MutinyNextCastCheck or 0) then
        ent.MutinyNextCastCheck = now + .12
        local name = ent:GetNW2String("MutinyXmas.GiantAct","")
        local start = ent:GetNW2Float("MutinyXmas.GiantActAt",0)
        local cast = casts[ent]
        local missed = G.CastID[name] and (not cast or cast.start < start-.002) and now-start <= (cfg[name].Duration or 4)
        if cfg.Frostfall then
            local fallStart = ent:GetNW2Float("MutinyXmas.FrostfallAt",0)
            local fall = G.Frostfalls and G.Frostfalls[ent]
            missed = missed or (fallStart > 0 and now - fallStart < cfg.Frostfall.Windup + cfg.Frostfall.Linger and (not fall or fall.start < fallStart-.002))
        end
        if missed and now >= (ent.MutinyNextCastRequest or 0) then
            ent.MutinyNextCastRequest = now+.5
            net.Start(G.NetFX)
            net.WriteUInt(FX.Combat,4)
            net.SendToServer()
        end
    end

    local rising = GetGlobal2Float("MutinyXmas.GiantRise", -1)
    local out = phase ~= 0 or rising >= 0 and now >= rising + cfg.Arrival.Breach
    if phase ~= 3 and out and Near(pos, 2600) and cfg.Light then
        local dl = DynamicLight(cfg.Light + ent:EntIndex())

        if dl then
            dl.pos = pos + Vector(0, 0, 200)
            dl.r, dl.g, dl.b = 150, 200, 255
            dl.brightness = 0.6
            dl.Decay = 600
            dl.Size = 420
            dl.DieTime = now + 0.25
        end
    end

    if phase == 3 or not ent:GetMoving() or not Near(pos, 4000) then ent.LastPalmHalf = nil return end

    local face = ent:FaceDir()
    walkingContact(ent, now)

    if now >= (ent.NextPlume or 0) then
        ent.NextPlume = now + 0.08

        local em = Emitter(ent)

        if em then
            local side = Vector(-face.y, face.x, 0) * math.Rand(-110, 110)
            local at = pos + face * math.Rand(90, 130) + side + Vector(0, 0, 20)

            Smoke(em, at, face * math.Rand(30, 80) + Vector(0, 0, math.Rand(40, 90)), math.Rand(1.2, 1.8), 24, 90, 110, SNOW, Vector(0, 0, -30), 60)
            Flake(em, at, face * math.Rand(60, 140) + VectorRand() * 40 + Vector(0, 0, 120), math.Rand(0.6, 1.1), math.Rand(2, 3))
        end
    end
end

local function UpdateDebris(now, ft)
    for k = #DEBRIS, 1, -1 do
        local d = DEBRIS[k]

        if not IsValid(d.model) or now > d.die then
            Drop(d.model)
            table.remove(DEBRIS, k)
        else
            d.vel.z = d.vel.z - 900 * ft
            d.pos = d.pos + d.vel * ft

            if d.pos.z < d.floor then
                d.pos.z = d.floor
                d.vel = d.vel * 0.35
                d.vel.z = math.abs(d.vel.z) * 0.4
                d.spin = d.spin * 0.5
            end

            d.ang = d.ang + d.spin * ft
            d.model:SetPos(d.pos)
            d.model:SetAngles(d.ang)
        end
    end
end

hook.Add("Think", "MutinyXmas.Giant", function()
    local now = CurTime()
    local ft = math.min(FrameTime(), 0.1)

    for ent in pairs(Giants) do
        if not IsValid(ent) then
            Giants[ent] = nil
        else
            GiantFrame(ent, now, ft)
        end
    end

    if #DEBRIS > 0 then UpdateDebris(now, ft) end

end)

hook.Remove("HUDPaint", "MutinyXmas.Giant")

local function ChillBreath(ply, own, now)
    local left = ply:GetNW2Float("MutinyXmas.Chill", 0) - now
    if left <= 0 or now < (ply.MutinyChillBreath or 0) then return end
    ply.MutinyChillBreath = now + math.Rand(0.75, 1.05)
    local aim = ply:EyeAngles():Forward()
    local at = ply:EyePos() + aim * (own and 15 or 9) - UP * (own and 7 or 3)
    local em = ParticleEmitter(at)
    if not em then return end
    local strength = math.Clamp(left / 1.2, 0.4, 1)
    for _ = 1, own and 2 or 3 do
        Smoke(em, at, aim * math.Rand(18, 34) + ply:GetVelocity() * 0.8 + Vector(0, 0, math.Rand(4, 12)), math.Rand(0.9, 1.4), own and 3 or 4, own and 14 or 20, (own and 46 or 70) * strength, SNOW, Vector(0, 0, 6), 60)
    end
    em:Finish()
end

local chillAt = 0

hook.Add("Think", "MutinyXmas.GiantChill", function()
    local now = CurTime()
    if now < chillAt then return end
    chillAt = now + 0.15
    if next(Giants) == nil or Hidden() then return end
    local lp = LocalPlayer()
    if not IsValid(lp) then return end
    local eye = EyePos()
    for _, ply in ipairs(player.GetAll()) do
        if ply:Alive() and (ply == lp or ply:GetPos():DistToSqr(eye) < 1400 * 1400 and not ply:IsDormant()) then
            ChillBreath(ply, ply == lp and not lp:ShouldDrawLocalPlayer(), now)
        end
    end
end)

