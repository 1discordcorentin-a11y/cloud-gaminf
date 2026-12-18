-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/cl_giant_breakwater.lua
local G = MutinyXmas.Giant
local B = G.Breakwater
local up = Vector(0, 0, 1)
local snowFace = "nature/snowwall003a"
local salt = CreateMaterial("mutiny_glacier_breakwater_snow", "UnlitGeneric", {
    ["$basetexture"] = file.Exists("materials/"..snowFace..".vtf","GAME") and snowFace or "color/white",
    ["$vertexcolor"] = "1", ["$vertexalpha"] = "1", ["$translucent"] = "1", ["$nocull"] = "1"
})
local drift = Material("particle/particle_smokegrenade")
local chalk, blue, deep = Color(217, 235, 229), Color(103, 157, 165), Color(40, 73, 91)
local glass, shadow, strata = Color(177, 210, 212), Color(55, 79, 87), Color(104, 149, 160)
local powder = Color(203, 224, 223)
local amber, ochre = Color(250, 215, 146), Color(99, 75, 50)
local active = {}

local function at(t)
    local ac = G.Cfg().Breakwater
    local w = ac.Walls or ac.Warp
    return w and G.Unwarp and G.Unwarp(w, t) or t
end

local function ramp(t, a, b)
    local x = math.Clamp((t - a) / (b - a), 0, 1)
    return x * x * (3 - 2 * x)
end

local surface, surfaceOrigin
local function vertex(p, c, alpha)
    mesh.Position(p)
    local dx,dy = p.x-surfaceOrigin.x,p.y-surfaceOrigin.y
    mesh.TexCoord(0,(dx*surface.mid.side.x+dy*surface.mid.side.y)*.0075 + surface.seed*.067,
        (p.z-surfaceOrigin.z)*.010 + (dx*surface.mid.dir.x+dy*surface.mid.dir.y)*.0037)
    mesh.Color(c.r, c.g, c.b, alpha)
    mesh.AdvanceVertex()
end

local function tri(a, b, c, face, alpha)
    vertex(a, face, alpha)
    vertex(b, face, alpha)
    vertex(c, face, alpha)
end

local function quad(a, b, c, d, face, alpha)
    tri(a, b, c, face, alpha)
    tri(c, d, a, face, alpha)
end

local function edge(cast, left, right, index, frac, ac)
    local yaw = cast.yaw + (index - 1 + frac) * 360 / ac.Sectors
    local dir = Angle(0, yaw, 0):Forward()
    return {dir = dir, side = Vector(-dir.y,dir.x,0), left = left, right = right, frac = frac, length = Lerp(frac,#left,#right) * ac.Step}
end

function G.PrimeBreakwater(cast)
    local ac = G.Cfg().Breakwater
    local profile = cast.profile
    if not profile then return end
    local plates, gates = {}, {}
    for index = 1, ac.Sectors do
        local left, right = B.Sector(profile, ac, index)
        if not left or B.Gap(index,profile.turn) then continue end
        for k = 0, 1 do
            local seed = (index * 31 + k * 13) % 47
            local a = edge(cast,left,right,index,k * .5,ac)
            local b = edge(cast,left,right,index,(k + 1) * .5,ac)
            local p = {a = a, b = b, mid = edge(cast,left,right,index,k * .5 + .25,ac), seed = seed,
                crown = 70 + seed*1.2, split = seed / 80 + .21, gate = false}
            if (k == 0 and B.Gap((index - 2) % ac.Sectors + 1,profile.turn))
                or (k == 1 and B.Gap(index % ac.Sectors + 1,profile.turn)) then
                p.gate = true
                gates[#gates + 1] = {plate = p, edge = k == 0 and a or b, sign = k==0 and -1 or 1}
            end
            plates[#plates + 1] = p
        end
    end
    cast.plates, cast.gates = plates, gates
    cast.lastSound = CurTime() - cast.start - .075
    active[cast.ent] = cast
end

local function point(cast, e, radius, ac)
    local r = math.Clamp(radius, 0, e.length)
    local z = Lerp(e.frac, B.HeightAt(e.left,r,ac.Step),B.HeightAt(e.right,r,ac.Step))
    return cast.origin + e.dir * r + up * (z + 2)
end

local cues = {
    {1.06,"physics/wood/wood_plank_break2.wav",76,.84},
    {2.08,"physics/glass/glass_sheet_impact_soft2.wav",65,.85},
    {3.2,"ambient/machines/thumper_hit.wav",73,.86},
    {6.0,"physics/concrete/boulder_impact_hard3.wav",68,.95},
    {6.18,"physics/glass/glass_largesheet_break2.wav",93,.71},
}

hook.Add("Think", "MutinyXmas.Breakwater", function()
    local eye, now = EyePos(), CurTime()
    local ac = G.Cfg().Breakwater
    for ent, cast in pairs(active) do
        local age = now - cast.start
        if not IsValid(ent) or ent:GetPhase() ~= G.Phase.Fight or age >= ac.Duration then
            active[ent] = nil
        else
            if eye:DistToSqr(cast.origin) <= 2700^2 then
                for _, cue in ipairs(cues) do
                    local t = at(cue[1])
                    if cast.lastSound < t and age >= t and age - t < .24 then
                        sound.Play(cue[2], cast.origin + up * 42, 90, cue[3], cue[4])
                        if cue[1] == 6.0 then util.ScreenShake(cast.origin, 4.8, 7, .55, 980) end
                    end
                end
                if age >= ac.Windup and age < ac.Windup + ac.Sweep and not cast.passed then
                    for _, p in ipairs(cast.plates) do
                        local e = p.mid
                        local near = point(cast,e,B.Front(ac,e.length,age),ac)
                        if near:DistToSqr(eye) < 190^2 then
                            cast.passed = true
                            sound.Play("ambient/materials/icegrind1.wav",near,82,119,.85)
                            util.ScreenShake(near,2.7,11,.3,425)
                            break
                        end
                    end
                end
            end
            cast.lastSound = age
        end
    end
end)

local function wall(cast, p, ac, age, raised, fold, sink, alpha)
    local a, b, m = p.a, p.b, p.mid
    local ra, rb, rm = B.Front(ac,a.length,age), B.Front(ac,b.length,age), B.Front(ac,m.length,age)
    local trim = math.max(0, 1 - (1 - raised) * .45)
    local footA, footB = point(cast,a,ra,ac), point(cast,b,rb,ac)
    local rearA, rearB = footA + a.dir * (19 + 23 * trim), footB + b.dir * (21 + 21 * trim)
    local stagger = .85 + p.seed * .007
    local height = (p.crown + (p.gate and 28 or 0)) * raised * sink
    local lean = 19 * raised - 48 * fold * sink
    local topA = footA + a.dir * lean + up * height
    local topB = footB + b.dir * (lean - 7 * trim) + up * (height * (.65 + .006*p.seed))
    local ridge = point(cast,m,rm,ac) + m.dir * (lean + 4) + m.side*((p.split-.5)*29*raised)
        + up * (height * (.99 + .19 * stagger))
    local backA, backB = topA + a.dir * 17 - up * height * .20, topB + b.dir * 21 - up * height * .14
    local hingeA, hingeB = LerpVector(.43,footA,topA) - a.dir * 4, LerpVector(.55,footB,topB) - b.dir * 4
    tri(footA,footB,hingeB,deep,alpha)
    tri(hingeB,hingeA,footA,shadow,alpha)
    quad(hingeA,hingeB,topB,topA,p.seed % 3 == 0 and blue or glass,alpha)
    tri(topA,topB,ridge,glass,alpha)
    tri(ridge,backA,topA,chalk,alpha)
    tri(ridge,topB,backB,chalk,alpha)
    tri(ridge,backB,backA,glass,alpha)
    quad(backA,backB,rearB,rearA,blue,alpha)
    tri(rearA,footA,topA,deep,alpha)
    tri(topA,backA,rearA,blue,alpha)
    tri(footB,rearB,backB,deep,alpha)
    tri(backB,topB,footB,glass,alpha)
    local diagonal = LerpVector(p.split,topA,topB)
    local mid = LerpVector(p.split*.76,hingeA,hingeB) - m.dir * 1.4
    local split = mid + m.side * 2.7
    tri(diagonal,mid,split,shadow,alpha)
    local root = LerpVector(p.split*.83,footA,footB) - m.dir
    tri(mid,root,split,strata,alpha)
    local branch = LerpVector(.52,mid,diagonal)-m.dir
    local twig = LerpVector(.22,topA,topB)-m.dir
    tri(branch,twig,branch+m.side*1.7,chalk,alpha*.91)
    local bedA = LerpVector(.37,footA,hingeA) - a.dir
    local bedB = LerpVector(.64,footB,hingeB) - b.dir
    quad(bedA,bedB,bedB+up*(3+stagger),bedA+up*(2+stagger),strata,alpha*.8)
    p.tip = ridge
end

local function fault(cast, p, ac, age, strength)
    local ra,rm,rb=B.Front(ac,p.a.length,age),B.Front(ac,p.mid.length,age),B.Front(ac,p.b.length,age)
    local grow=ramp(age,at(.04+p.seed*.005),at(.85+p.seed*.009))
    local press=(.3+.7*ramp(age,at(.62),ac.Windup))*(1-ramp(age,at(5.92),at(6.7)))
    local a=point(cast,p.a,ra-18,ac)
    local mid=point(cast,p.mid,rm-18-(3+p.seed%13)*grow,ac)
    local b=point(cast,p.b,rb-18,ac)
    local lipA=point(cast,p.a,ra-25,ac)+up*(1.5+press*2)
    local lipM=point(cast,p.mid,rm-22-(9+p.seed%17)*grow,ac)+up*(1+press*(4+p.seed%7))
    local lipB=point(cast,p.b,rb-25,ac)+up*(1.5+press*2)
    local soleA=point(cast,p.a,ra-30,ac)
    local soleM=point(cast,p.mid,rm-28-(12+p.seed%18)*grow,ac)
    local soleB=point(cast,p.b,rb-30,ac)
    quad(a,mid,lipM,lipA,shadow,strength*grow)
    quad(mid,b,lipB,lipM,deep,strength*grow)
    quad(lipA,lipM,soleM,soleA,glass,strength*.83*grow)
    quad(lipM,lipB,soleB,soleM,strata,strength*grow)
    local fissure=point(cast,p.mid,rm-31-(29+p.seed%26)*grow,ac)
    local hair=LerpVector(p.split,soleA,soleM)
    tri(hair,fissure,soleM,shadow,strength*.74*grow)
    tri(soleM,fissure,LerpVector(.12,soleM,soleB),chalk,strength*.80*grow)
end

function G.DrawBreakwater(cast, ac, age)
    if not cast.plates or #cast.plates == 0 then return end
    local eye = render.GetViewSetup(true).origin
    local distance = eye:Distance(cast.origin)
    local fade = 1 - ramp(distance,2500,4100)
    local rise = ramp(age,at(.36),at(2.1))
    local fold = ramp(age,ac.Windup,ac.Windup + 1)
    local sink = 1 - ramp(age,at(5.92),at(6.7))
    local alpha = 245 * fade * ramp(age,at(.12),at(1.1)) * (1-ramp(age,at(6.55),ac.Duration))
    if alpha < 1 then return end
    render.SetMaterial(salt)
    mesh.Begin(MATERIAL_TRIANGLES, #cast.plates * 29 + #cast.gates * 7)
    for _,p in ipairs(cast.plates) do
        surface, surfaceOrigin = p, point(cast,p.mid,B.Front(ac,p.mid.length,age),ac)
        fault(cast,p,ac,age,alpha)
        wall(cast,p,ac,age,rise,fold,sink,alpha)
    end
    for _, gate in ipairs(cast.gates) do
        local e = gate.edge
        local r = B.Front(ac,e.length,age)
        local at = point(cast,e,r,ac)
        local solid = e.side*(-gate.sign)
        local w = math.min(24,r*.062)
        local h = (gate.plate.crown+28)*rise*sink
        local drift = e.dir*(19*rise-48*fold*sink)
        local heel = at+solid*(w*.12)
        local back = heel+e.dir*26+solid*(w*.35)
        local top = heel+drift+solid*(w*.21)+up*(h*1.04+1)
        local split = heel+drift*.55+solid*(w*.54)+up*(h*.53+1.8)
        local tip = at+drift+solid*w+up*(h*.72+1.7)
        surface,surfaceOrigin = gate.plate,at
        tri(heel,back,top,deep,alpha)
        tri(top,back,tip,glass,alpha)
        tri(heel,top,split,ochre,alpha)
        tri(split,top,top+solid*(w*.22),amber,alpha)
        tri(heel,split,tip,blue,alpha)
        local spur=point(cast,e,r-31,ac)+solid*(w*.78)
        tri(heel,spur,split,strata,alpha)
        tri(split,spur,tip,chalk,alpha)
    end
    mesh.End()
    local detail = 1-ramp(distance,2400,3200)
    if detail <= 0 then return end
    local mist = ramp(age,at(.57),at(2.1)) * (1-ramp(age,at(6.15),at(7)))
    if mist < .01 then return end
    render.SetMaterial(drift)
    powder.a = (45 + 80 * fold) * mist * detail
    for i=1,#cast.plates,3 do
        local p = cast.plates[i]
        local wake = p.tip + p.mid.dir * (18 + 24 * fold) + up * (12 * math.sin(p.seed + age * 2))
        local size = (42 + p.seed * .8 + 41 * fold) * mist
        render.DrawSprite(wake,size,size * .45,powder)
    end
end

hook.Add("MutinyXmas.EventChanged", "MutinyXmas.Breakwater", function(id, event)
    if id == "giant" and not event then table.Empty(active) end
end)

