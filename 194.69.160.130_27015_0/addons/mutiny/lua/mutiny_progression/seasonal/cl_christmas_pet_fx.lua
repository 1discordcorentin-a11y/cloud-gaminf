-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/seasonal/cl_christmas_pet_fx.lua
MUTINY_CHRISTMAS_PET_FX = MUTINY_CHRISTMAS_PET_FX or {}
local XFX = MUTINY_CHRISTMAS_PET_FX
if XFX.Wrapper and DPets and DPets.OnPetDraw == XFX.Wrapper then DPets.OnPetDraw = XFX.Prev end
XFX.Marks = XFX.Marks or {}
XFX.Naughty = XFX.Naughty or {}

local enabled = CreateClientConVar("pet_christmas_effects", "1", true, false, "Show Christmas pet effects", 0, 1)
local lightsOn = CreateClientConVar("pet_christmas_lights", "1", true, false, "Show small Christmas pet lights", 0, 1)
local soundsOn = CreateClientConVar("pet_christmas_sounds", "1", true, false, "Play Christmas pet signature sounds", 0, 1)

local Rand, sin, cos, pi, min, max = math.Rand, math.sin, math.cos, math.pi, math.min, math.max
local FX_RANGE, SOUND_RANGE, LIGHT_RANGE = 900, 700, 520
local MAX_PARTS, MAX_LIGHTS, LIGHT_BASE = 320, 3, 732000

local matFlat = CreateMaterial("mty_xmaspet_flat", "UnlitGeneric", {["$basetexture"] = "vgui/white", ["$vertexcolor"] = "1", ["$vertexalpha"] = "1", ["$translucent"] = "1"})
local matRay = CreateMaterial("mty_xmaspet_ray", "UnlitGeneric", {["$basetexture"] = "sprites/laserbeam", ["$additive"] = "1", ["$vertexcolor"] = "1", ["$vertexalpha"] = "1"})
local matFleck = {Material("effects/fleck_cement1"), Material("effects/fleck_cement2")}
local matSmoke, matFlame = {}, {}
for i = 1, 16 do matSmoke[i] = Material(string.format("particle/smokesprites_%04d", i)) end
for i = 1, 5 do matFlame[i] = Material("particles/flamelet" .. i) end

local SNOW = Color(236, 246, 255)
local ICE = Color(150, 214, 255)
local GOLD = Color(255, 206, 90)
local CRUMB = Color(150, 92, 44)
local SUGAR = Color(255, 252, 240)
local SOOT = Color(40, 34, 36)
local EMBER = Color(255, 128, 48)
local BRANDY = Color(110, 160, 255)
local STEAM = Color(236, 236, 240)
local NOSE = Color(255, 70, 60)
local WHITE = Color(255, 255, 255)

local parts, emitters = {}, {}
local eye, right, up = Vector(), Vector(0, 1, 0), Vector(0, 0, 1)
local lightFrame, lightCount = -1, 0

local function RandVec(r) return Vector(Rand(-r, r), Rand(-r, r), Rand(-r, r)) end

local function Part(t)
    if #parts >= MAX_PARTS then return end
    t.born = RealTime() + (t.delay or 0)
    t.v, t.g, t.a = t.v or vector_origin, t.g or 0, t.a or 255
    t.roll, t.spin = t.roll or Rand(0, 360), t.spin or 0
    parts[#parts + 1] = t
end

local function Emit(ent, key, duration, gap, fn)
    emitters[key .. ent:EntIndex()] = {ent = ent, untilAt = RealTime() + duration, gap = gap, next = 0, fn = fn, n = 0}
end

local function At(p, age)
    local pos = p.p + p.v * age
    pos.z = pos.z + p.g * age * age * .5
    return pos
end

local function Fade(p, f)
    local hold = p.hold or .5
    return p.a * min(1, f * (p.fin or 8)) * (f > hold and (1 - f) / (1 - hold) or 1)
end

local function Beam(a, b, w, c, alpha, mat)
    render.SetMaterial(mat or matRay)
    render.StartBeam(2)
    render.AddBeam(a, w, 0, Color(c.r, c.g, c.b, alpha))
    render.AddBeam(b, w, 1, Color(c.r, c.g, c.b, alpha))
    render.EndBeam()
end

local function Flake(pos, size, roll, c, alpha)
    for k = 0, 2 do
        local a = math.rad(roll + k * 60)
        local d = right * cos(a) + up * sin(a)
        Beam(pos - d * size * .5, pos + d * size * .5, size * .14, c, alpha, matFlat)
    end
end

local function Ring(center, r, w, c, alpha)
    local n = r > 40 and 32 or 20
    render.SetMaterial(matRay)
    render.StartBeam(n + 1)
    local col = Color(c.r, c.g, c.b, alpha)
    for i = 0, n do
        local a = pi * 2 * i / n
        render.AddBeam(center + Vector(cos(a) * r, sin(a) * r, 0), w, i / n, col)
    end
    render.EndBeam()
end

local DRAW = {
    quad = function(p, age, f)
        local pos = At(p, age)
        local size = p.s0 + ((p.s1 or p.s0) - p.s0) * f
        local n = eye - pos
        n:Normalize()
        render.SetMaterial(p.mat)
        render.DrawQuadEasy(pos, n, size, size, Color(p.c.r, p.c.g, p.c.b, Fade(p, f)), p.roll + p.spin * age)
    end,
    flake = function(p, age, f)
        Flake(At(p, age), p.s0, p.roll + p.spin * age, p.c, Fade(p, f))
    end,
    streak = function(p, age, f)
        Beam(At(p, max(0, age - p.tail)), At(p, age), p.w, p.c, Fade(p, f))
    end,
    ring = function(p, age, f)
        if p.follow and IsValid(p.follow) then p.p = p.follow:GetPos() + p.off end
        local e = 1 - (1 - f) * (1 - f)
        Ring(p.p, p.r0 + (p.r1 - p.r0) * e, p.w, p.c, Fade(p, f))
    end,
}

local function Snow(pos, n, spread, speed, life)
    for _ = 1, n do
        Part({k = "flake", p = pos + RandVec(spread), v = RandVec(speed) + Vector(0, 0, speed * .6), g = -60, life = Rand(life * .7, life), s0 = Rand(1.4, 2.6), c = SNOW, a = 235, spin = Rand(-180, 180), fin = 14})
    end
end

local function Crumbs(pos, n)
    for _ = 1, n do
        Part({k = "quad", mat = matFleck[math.random(2)], p = pos + RandVec(4), v = RandVec(30) + Vector(0, 0, 30), g = -420, life = Rand(.5, .8), s0 = Rand(1.2, 2), c = CRUMB, spin = Rand(-300, 300), fin = 20, hold = .7})
    end
end

local function BlueFlame(pos, n, spread)
    for _ = 1, n do
        Part({k = "quad", mat = matFlame[math.random(5)], p = pos + Vector(Rand(-spread, spread), Rand(-spread, spread), Rand(0, 4)), v = Vector(Rand(-6, 6), Rand(-6, 6), Rand(26, 44)), life = Rand(.3, .45), s0 = Rand(5, 8), s1 = 1.5, c = BRANDY, a = 230, spin = Rand(-90, 90), fin = 12})
    end
end

local function Steam(pos, n, size)
    for _ = 1, n do
        Part({k = "quad", mat = matSmoke[math.random(16)], p = pos + RandVec(3), v = Vector(Rand(-4, 4), Rand(-4, 4), Rand(10, 18)), life = Rand(1, 1.4), s0 = size, s1 = size * 2.6, c = STEAM, a = 34, spin = Rand(-30, 30), hold = .3})
    end
end

local function Embers(pos, n)
    for _ = 1, n do
        Part({k = "streak", p = pos + RandVec(5), v = Vector(Rand(-14, 14), Rand(-14, 14), Rand(40, 80)), life = Rand(.5, .8), tail = .06, w = 1.2, c = EMBER, a = 220})
    end
end

local function Soot(pos, n)
    for _ = 1, n do
        Part({k = "quad", mat = matFleck[math.random(2)], p = pos + RandVec(6), v = RandVec(10) + Vector(0, 0, 6), g = -40, life = Rand(.8, 1.2), s0 = Rand(1, 1.8), c = SOOT, a = 220, spin = Rand(-120, 120)})
    end
end

local function Glint(pos, size, c)
    Part({k = "streak", p = pos - right * size, v = right * size * 8, life = .25, tail = .25, w = .8, c = c, a = 230, fin = 20})
    Part({k = "streak", p = pos - up * size, v = up * size * 8, life = .25, tail = .25, w = .8, c = c, a = 230, fin = 20})
end

local function Local(ent, x, y, z)
    local s = ent:GetModelScale() or 1
    return ent:LocalToWorld(Vector(x * s, y * s, z * s))
end

local function Lantern(ent)
    local bone = ent:LookupBone("lamp")
    local matrix = bone and ent:GetBoneMatrix(bone)
    return matrix and matrix:GetTranslation() - matrix:GetUp() * 2 or ent:WorldSpaceCenter()
end

local function LanternGlint(ent, state)
    if state.n % 4 == 0 then Glint(Lantern(ent), 1.15, GOLD) end
end

local SPECIES = {
    lanternfox = {sig = "light_lantern", sigTime = 2.8, sound = "buttons/lightswitch2.wav", pitch = 126,
        light = GOLD, sigLight = GOLD, lightSize = 84, lightAt = Lantern, burst = LanternGlint},
    reindeercalf = {sig = "prance", sigTime = 2.2, sound = "buttons/bell1.wav", pitch = 168, light = NOSE, lightSize = 46,
        lightAt = function(ent) return Local(ent, 15.6, 0, 22) end,
        ambient = function(ent, st, moving)
            if moving then Snow(Local(ent, Rand(-6, 6), 0, 1), 1, 4, 22, .7) end
        end,
        burst = function(ent, e)
            Snow(Local(ent, 4, 0, 2), 3, 6, 30, .9)
            if e.n % 4 == 0 then Glint(Local(ent, 15.6, 0, 22), 1.6, NOSE) end
        end},
    gingerhound = {sig = "beg", sigTime = 2.4, sound = "physics/cardboard/cardboard_box_impact_soft2.wav", pitch = 130,
        ambient = function(ent, st, moving)
            if moving then Crumbs(Local(ent, Rand(-4, 4), 0, 7), 1)
            elseif math.random() < .3 then Part({k = "flake", p = Local(ent, Rand(-5, 6), Rand(-3, 3), Rand(8, 16)), v = Vector(0, 0, Rand(4, 8)), life = .6, s0 = 1.1, c = SUGAR, a = 220, spin = 200, fin = 14}) end
        end,
        burst = function(ent, e)
            Crumbs(Local(ent, 2, 0, 10), 2)
            if e.n % 3 == 0 then Snow(Local(ent, 6, 0, 16), 1, 3, 8, .5) end
        end},
    yulecat = {sig = "pounce", sigTime = 3.2, sound = "npc/headcrab_poison/ph_jump1.wav", pitch = 150,
        ambient = function(ent, st, moving, now)
            if now >= (st.breathAt or 0) then
                st.breathAt = now + Rand(2, 3)
                local mouth = Local(ent, 11.6, 0, 13.4)
                Part({k = "quad", mat = matSmoke[math.random(16)], p = mouth, v = ent:GetForward() * 10 + Vector(0, 0, 3), life = .9, s0 = 2, s1 = 7, c = SNOW, a = 40, spin = Rand(-30, 30), hold = .3})
            end
            if now >= (st.glintAt or 0) then
                st.glintAt = now + Rand(4, 7)
                Glint(Local(ent, 9.8, 1.8, 15.2), 1.2, GOLD)
                Glint(Local(ent, 9.8, -1.8, 15.2), 1.2, GOLD)
            end
        end,
        burst = function(ent, e)
            if e.n == 1 then Glint(Local(ent, 9.8, 1.8, 15.2), 1.6, GOLD) Glint(Local(ent, 9.8, -1.8, 15.2), 1.6, GOLD) end
            if e.n == 20 then Snow(Local(ent, 8, 0, 1), 8, 8, 30, .8) end
        end},
    krampusimp = {sig = "rattle", sigTime = 3.2, sound = "physics/metal/chain_impact_soft2.wav", pitch = 120,
        ambient = function(ent, st, moving)
            if math.random() < (moving and .5 or .2) then Soot(Local(ent, 0, 0, 8), 1) end
            if math.random() < .08 then Embers(Local(ent, 3, -5.6, 14), 1) end
        end,
        burst = function(ent, e)
            Embers(Local(ent, 2, -5, 20), 2)
            Soot(Local(ent, 0, 0, 4), 2)
            if e.n % 6 == 1 then ent:EmitSound("buttons/bell1.wav", 55, 190, .25) end
        end},
    frostsprite = {sig = "flurry", sigTime = 2.8, sound = "physics/glass/glass_impact_soft2.wav", pitch = 140, light = ICE, lightSize = 56,
        lightAt = function(ent) return Local(ent, 1, 0, 14) end,
        ambient = function(ent, st, moving)
            for _, side in ipairs({1, -1}) do
                if math.random() < .6 then
                    Part({k = "flake", p = Local(ent, -4, side * Rand(3, 9), Rand(12, 17)), v = Vector(Rand(-5, 5), Rand(-5, 5), Rand(-16, -9)), life = Rand(1.2, 1.7), s0 = Rand(1.4, 2.4), c = SNOW, a = 235, spin = Rand(-90, 90), fin = 10})
                end
            end
        end,
        burst = function(ent, e)
            local center = Local(ent, 0, 0, 14)
            for i = 1, 3 do
                local a = (e.n * .55 + i * 2.1)
                local d = Vector(cos(a), sin(a), 0)
                Part({k = "flake", p = center + d * 6, v = d * Rand(40, 60) + Vector(0, 0, Rand(-6, 10)), g = -30, life = Rand(.8, 1.1), s0 = Rand(2, 3), c = i == 2 and ICE or SNOW, a = 240, spin = Rand(-200, 200), fin = 12})
            end
        end},
    puddingslime = {sig = "flambe", sigTime = 3, sound = "ambient/fire/ignite.wav", pitch = 115, sigLight = BRANDY, lightSize = 70,
        lightAt = function(ent) return Local(ent, 0, 0, 12) end,
        ambient = function(ent, st, moving, now)
            if now >= (st.steamAt or 0) then
                st.steamAt = now + Rand(.6, 1)
                Steam(Local(ent, Rand(-3, 3), Rand(-3, 3), 13), 1, 4)
            end
            if now >= (st.lickAt or 0) then
                st.lickAt = now + Rand(3, 5)
                BlueFlame(Local(ent, 0, 0, 11), 1, 3)
            end
        end,
        burst = function(ent, e)
            local a = e.n * .8
            BlueFlame(Local(ent, cos(a) * 6, sin(a) * 6, 9), 2, 2)
            BlueFlame(Local(ent, 0, 0, 12), 1, 4)
            if e.n % 4 == 0 then Steam(Local(ent, 0, 0, 14), 1, 5) end
        end},
}
XFX.Species = SPECIES

local entities = setmetatable({}, {__mode = "k"})

local function UseLight(id, pos, c, size, brightness)
    if not lightsOn:GetBool() then return end
    local frame = FrameNumber()
    if frame ~= lightFrame then lightFrame, lightCount = frame, 0 end
    if lightCount >= MAX_LIGHTS then return end
    lightCount = lightCount + 1
    local light = DynamicLight(id)
    if not light then return end
    light.pos = pos
    light.r, light.g, light.b = c.r, c.g, c.b
    light.brightness = brightness
    light.size = size
    light.decay = size * 6
    light.dietime = CurTime() + .1
end

local function Draw(ent)
    local countdown=MutinyAdventCountdown
    if countdown and countdown.DrawPet and IsValid(ent) and (ent.DPetClass==countdown.Calf or ent.DPetClass==countdown.Hound) then
        return countdown.DrawPet(ent)
    end
    if not enabled:GetBool() or not IsValid(ent) then return end
    local species = ent.DPetClass
    local def = SPECIES[species or ""]
    local owner = ent.Owner
    if not def or not IsValid(owner) or owner:IsDormant() then return end
    if render.GetRenderTarget and render.GetRenderTarget() ~= nil then return end
    local frame = FrameNumber()
    local st = entities[ent]
    if not st then
        st = {}
        entities[ent] = st
    end
    if st.frame == frame then return end
    st.frame = frame
    local now = RealTime()
    local pos = ent:GetPos()
    local distance = pos:Distance(EyePos())
    if distance > FX_RANGE or (ent.DPets_ViewFade or 1) < .2 then return end
    if def.light and distance < LIGHT_RANGE then UseLight(LIGHT_BASE + owner:EntIndex(), def.lightAt(ent), def.light, def.lightSize, .7) end
    st.sigSeq = st.sigSeq or ent:LookupSequence(def.sig)
    local inSig = st.sigSeq and st.sigSeq >= 0 and ent:GetSequence() == st.sigSeq
    if inSig and not st.inSig then
        Emit(ent, "sig", def.sigTime, .1, function(e, em) def.burst(e, em) end)
        if soundsOn:GetBool() and distance < SOUND_RANGE then ent:EmitSound(def.sound, 58, def.pitch, .35) end
    end
    st.inSig = inSig
    if inSig and def.sigLight and distance < LIGHT_RANGE then UseLight(LIGHT_BASE + owner:EntIndex(), def.lightAt(ent), def.sigLight, def.lightSize, 1.2) end
    if now < (st.next or 0) then return end
    st.next = now + (distance < 400 and .18 or .35)
    local dt = now - (st.lastAt or now)
    local moving = st.lastPos and dt > 0 and pos:DistToSqr(st.lastPos) > (40 * dt) ^ 2 or false
    st.lastPos, st.lastAt = Vector(pos.x, pos.y, pos.z), now
    if def.ambient then def.ambient(ent, st, moving, now) end
end
XFX.Draw = Draw

function XFX.Preview(ent, species, rarity, camPos, ang)
    local def = SPECIES[species or ""]
    if not enabled:GetBool() or not def or not IsValid(ent) or not ang then return end
    local now = RealTime()
    local r, u = ang:Right(), ang:Up()
    local center = ent:WorldSpaceCenter()
    local c = def.light or (species == "gingerhound" and SUGAR) or (species == "krampusimp" and EMBER) or (species == "puddingslime" and BRANDY) or GOLD
    local oldRight, oldUp = right, up
    right, up = r, u
    for i = 1, 6 do
        local a = now * .6 + i * pi / 3
        local fall = (now * .25 + i / 6) % 1
        local p = center + Vector(cos(a) * 18, sin(a) * 18, 14 - fall * 28)
        Flake(p, 2.4, now * 90 + i * 40, i % 2 == 0 and c or SNOW, 230 * sin(fall * pi))
    end
    right, up = oldRight, oldUp
end

function XFX.Wrapper(ent)
    local prev = XFX.Prev
    if prev and prev ~= XFX.Wrapper then prev(ent) end
    XFX.Draw(ent)
end

local function Attach()
    if DPets and DPets.OnPetDraw ~= XFX.Wrapper then
        XFX.Prev = DPets.OnPetDraw
        DPets.OnPetDraw = XFX.Wrapper
    end
    if not PetFXHauntedV2 then PetFXHauntedV2 = {} end
    local s = PetFXHauntedV2
    if not s.ChristmasWrapped then
        local base = s.DrawPreview
        s.DrawPreview = function(ent, species, rarity, camPos, ang)
            if SPECIES[species or ""] then return XFX.Preview(ent, species, rarity, camPos, ang) end
            if base then return base(ent, species, rarity, camPos, ang) end
        end
        s.ChristmasWrapped = true
    end
end
local function AttachSoon()
    timer.Simple(0, Attach)
    timer.Simple(1, Attach)
end
Attach()
AttachSoon()
hook.Add("InitPostEntity", "MutinyChristmasPetFX.Attach", AttachSoon)
hook.Add("OnReloaded", "MutinyChristmasPetFX.Attach", AttachSoon)

local P = MUTINY_HALLOWEEN_PET_PERKS or {}
MUTINY_HALLOWEEN_PET_PERKS = P
P.FXRead = P.FXRead or {}
P.ExtraFX = P.ExtraFX or {}

local function Body(ent)
    return ent:GetPos(), max(ent:OBBMaxs().z, 30)
end

P.FXRead[10] = function() return net.ReadFloat() end

P.ExtraFX[9] = function(ent, fp)
    ent:EmitSound("items/medshot4.wav", 62, 125, .45)
    local pos, h = Body(ent)
    Part({k = "ring", p = pos, follow = ent, off = Vector(0, 0, h * .5), r0 = 6, r1 = 34, life = .45, w = 3, c = GOLD, fin = 16})
    if fp then return end
    for i = 1, 9 do
        local a = i / 9 * pi * 2
        Part({k = "streak", p = pos + Vector(cos(a) * 14, sin(a) * 14, Rand(4, h * .6)), v = Vector(0, 0, Rand(70, 110)), life = Rand(.45, .6), tail = .14, w = 2, c = GOLD, hold = .4})
    end
end

local function Cloud(ent, e)
    local pos, h = Body(ent)
    local fp = ent == LocalPlayer() and not ent:ShouldDrawLocalPlayer()
    if not fp then
        for _ = 1, 2 do
            Part({k = "quad", mat = matSmoke[math.random(16)], p = pos + Vector(Rand(-26, 26), Rand(-26, 26), Rand(4, h + 8)), v = Vector(Rand(-10, 10), Rand(-10, 10), Rand(-4, 8)), life = Rand(1.2, 1.6), s0 = Rand(34, 46), s1 = Rand(60, 78), c = SNOW, a = 215, spin = Rand(-20, 20), hold = .55, fin = 6})
        end
    end
    Snow(pos + Vector(0, 0, h * .6), fp and 1 or 3, 30, 30, 1.2)
end

P.ExtraFX[10] = function(ent, fp, duration)
    ent:EmitSound("physics/glass/glass_impact_soft3.wav", 66, 80, .5)
    local pos, h = Body(ent)
    Part({k = "ring", p = pos, follow = ent, off = Vector(0, 0, 4), r0 = 8, r1 = 60, life = .5, w = 3.5, c = ICE, fin = 14})
    Snow(pos + Vector(0, 0, h * .5), fp and 4 or 14, 20, 60, 1)
    Emit(ent, "veil", math.Clamp(tonumber(duration) or 0, 0, 4), .06, Cloud)
end

P.ExtraFX[11] = function(ent, fp)
    ent:EmitSound("buttons/bell1.wav", 60, 175, .35)
    local pos = ent:GetPos()
    Part({k = "ring", p = pos + Vector(0, 0, 2), r0 = 4, r1 = 34, life = .35, w = 3, c = SNOW, fin = 16})
    if fp then return end
    local back = -ent:GetVelocity()
    back.z = 0
    back:Normalize()
    for _ = 1, 12 do
        Part({k = "flake", p = pos + RandVec(8) + Vector(0, 0, 4), v = back * Rand(40, 90) + Vector(Rand(-20, 20), Rand(-20, 20), Rand(30, 60)), g = -200, life = Rand(.6, .9), s0 = Rand(1.6, 2.8), c = SNOW, a = 240, spin = Rand(-200, 200), fin = 14})
    end
end

P.ExtraFX[12] = function(ent, fp)
    ent:EmitSound("ambient/fire/ignite.wav", 58, 130, .35)
    local pos, h = Body(ent)
    Part({k = "ring", p = pos, follow = ent, off = Vector(0, 0, h * .45), r0 = 6, r1 = 30, life = .45, w = 3, c = BRANDY, fin = 16})
    if fp then return end
    for i = 1, 8 do
        local a = i / 8 * pi * 2
        BlueFlame(pos + Vector(cos(a) * 12, sin(a) * 12, Rand(4, h * .5)), 1, 1)
    end
    Steam(pos + Vector(0, 0, h * .8), 3, 6)
end

P.ExtraFX[13] = function(ent, fp)
    if fp then return end
    Crumbs(ent:GetPos() + Vector(0, 0, 6), 6)
end

net.Receive("MutinyXmas.PetFX", function()
    local kind = net.ReadUInt(3)
    local now = CurTime()
    if kind == 1 then
        local life = net.ReadFloat()
        local marks = {}
        for i = 1, net.ReadUInt(3) do
            marks[i] = {pos = net.ReadVector(), tag = net.ReadUInt(3), born = now, untilAt = now + life}
        end
        XFX.Marks = marks
        if #marks > 0 and soundsOn:GetBool() then surface.PlaySound("buttons/blip1.wav") end
    elseif kind == 2 then
        local ent = net.ReadEntity()
        local life = net.ReadFloat()
        if IsValid(ent) then
            XFX.Naughty[ent] = now + life
            if soundsOn:GetBool() then LocalPlayer():EmitSound("buttons/bell1.wav", 45, 72, .3) end
        end
    end
end)

surface.CreateFont("MutinyXmasPetMark", {font = "Roboto", size = 15, weight = 700, antialias = true})

local TAGS = {"Present", "Money", "Care package", "Ore", "Trash"}
local HOUND = Color(222, 150, 84)
local NAUGHTY = Color(226, 60, 52)
local SHADE = Color(10, 10, 14)

local function Diamond(x, y, size, c, alpha)
    surface.SetDrawColor(c.r, c.g, c.b, alpha)
    for o = 0, 1 do
        local s = size - o
        surface.DrawLine(x, y - s, x + s, y)
        surface.DrawLine(x + s, y, x, y + s)
        surface.DrawLine(x, y + s, x - s, y)
        surface.DrawLine(x - s, y, x, y - s)
    end
end

local function Label(text, x, y, c, alpha)
    draw.SimpleText(text, "MutinyXmasPetMark", x + 1, y + 1, Color(SHADE.r, SHADE.g, SHADE.b, alpha * .8), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
    draw.SimpleText(text, "MutinyXmasPetMark", x, y, Color(c.r, c.g, c.b, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
end

hook.Add("HUDPaint", "MutinyChristmasPetFX.Marks", function()
    local now = CurTime()
    local lp = LocalPlayer()
    if not IsValid(lp) or not lp:Alive() then return end
    local origin = lp:GetPos()
    for i = #XFX.Marks, 1, -1 do
        local m = XFX.Marks[i]
        if now >= m.untilAt then
            table.remove(XFX.Marks, i)
        else
            local sc = m.pos:ToScreen()
            if sc.visible then
                local alpha = 255 * math.Clamp((m.untilAt - now) / 1.5, 0, 1) * math.Clamp((now - m.born) * 4, 0, 1)
                local pulse = 7 + 2 * math.abs(sin((now - m.born) * 4))
                Diamond(sc.x, sc.y, pulse, HOUND, alpha)
                Label((TAGS[m.tag] or "Loot") .. "  " .. math.Round(m.pos:Distance(origin) * .01905) .. "m", sc.x, sc.y + 12, HOUND, alpha)
            end
        end
    end
    for ent, untilAt in pairs(XFX.Naughty) do
        if now >= untilAt or not IsValid(ent) or (ent.Alive and not ent:Alive()) then
            XFX.Naughty[ent] = nil
        elseif not ent:IsDormant() then
            local top = ent:GetPos() + Vector(0, 0, ent:OBBMaxs().z + 12)
            local sc = top:ToScreen()
            if sc.visible then
                local alpha = 255 * math.Clamp((untilAt - now) / 1, 0, 1)
                Diamond(sc.x, sc.y, 9, NAUGHTY, alpha)
                Diamond(sc.x, sc.y, 4, NAUGHTY, alpha)
                Label("Naughty list", sc.x, sc.y + 13, NAUGHTY, alpha)
            end
        end
    end
end)

hook.Add("Think", "MutinyChristmasPetFX.Tick", function()
    local now = RealTime()
    for key, e in pairs(emitters) do
        if now >= e.untilAt or not IsValid(e.ent) or e.ent:IsDormant() or (e.ent:IsPlayer() and not e.ent:Alive()) then
            emitters[key] = nil
        elseif now >= e.next then
            e.next = now + e.gap
            e.n = e.n + 1
            e.fn(e.ent, e)
        end
    end
    for i = #parts, 1, -1 do
        local p = parts[i]
        if now >= p.born + p.life then
            parts[i] = parts[#parts]
            parts[#parts] = nil
        end
    end
end)

hook.Add("PostDrawTranslucentRenderables", "MutinyChristmasPetFX.Draw", function(depth, sky, sky3d)
    if depth or sky or sky3d or #parts == 0 then return end
    if render.GetRenderTarget() ~= nil then return end
    local now = RealTime()
    local ang = EyeAngles()
    eye, right, up = EyePos(), ang:Right(), ang:Up()
    for i = 1, #parts do
        local p = parts[i]
        local age = now - p.born
        if age > 0 and age < p.life then DRAW[p.k](p, age, age / p.life) end
    end
end)

local function Clear()
    parts, emitters = {}, {}
end
hook.Add("PostCleanupMap", "MutinyChristmasPetFX.Clear", Clear)
cvars.AddChangeCallback("pet_christmas_effects", function(_, _, v) if tonumber(v) == 0 then Clear() end end, "MutinyChristmasPetFX.OptOut")

