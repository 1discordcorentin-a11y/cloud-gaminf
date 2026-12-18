-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/pets/cl_perks.lua
local P = MUTINY_HALLOWEEN_PET_PERKS

local CHIP = 'halloweenpetperk'
local ICONS = {werewolfpup = 'icon16/heart.png', candygolem = 'icon16/cake.png', nightmarepony = 'icon16/lightning.png',
    gargoyle = 'icon16/shield.png', bonebowl = 'icon16/heart_add.png', bansheekitten = 'icon16/weather_clouds.png'}
P.Perk = P.Perk or {readyAt = 0, activeUntil = 0, shield = -1, rechargeAt = 0}
local perk = P.Perk

local function Clock(left)
    left = math.ceil(left)
    return string.format('%d:%02d', math.floor(left / 60), left % 60)
end

net.Receive('MTY.PetPerk', function()
    local now = CurTime()
    perk.species = net.ReadString()
    perk.rarity = net.ReadString()
    perk.readyAt = now + net.ReadFloat()
    perk.activeUntil = now + net.ReadFloat()
    perk.shield = net.ReadInt(8)
    perk.rechargeAt = now + net.ReadFloat()
end)

hook.Add('InitPostEntity', 'MutinyHalloweenPets.PerkSync', function()
    net.Start('MTY.PetPerk')
    net.SendToServer()
end)
if IsValid(LocalPlayer()) then
    net.Start('MTY.PetPerk')
    net.SendToServer()
end

local labelDef, activeText, readyText, clockLeft, clockText, shieldHave, shieldMax, shieldText
hook.Add('PreDrawHUD', 'MutinyHalloweenPets.PerkChip', function()
    if not MutinyEvent or not MutinyEvent.SetChip then return end
    local species = perk.species
    local def = P.Definitions[species or '']
    local chip = MutinyEvent.CustomChips[CHIP]
    if not def then
        if chip then MutinyEvent.RemoveChip(CHIP) end
        return
    end
    if not chip or chip.species ~= species then
        chip = {species = species, color = def.color, icon = ICONS[species] or def.icon, measure = def.name .. ' 88:88'}
        MutinyEvent.SetChip(CHIP, chip)
    end
    if labelDef ~= def then
        labelDef, activeText, readyText, clockLeft, shieldHave = def, def.name .. ' active', def.name .. ' ready', nil, nil
    end
    local now = CurTime()
    local stats = P.Stats(species, perk.rarity)
    local text, frac = def.name, nil
    if stats.shield then
        if perk.shield >= 0 and perk.shield < stats.shield then
            if shieldHave ~= perk.shield or shieldMax ~= stats.shield then
                shieldHave, shieldMax = perk.shield, stats.shield
                shieldText = def.name .. ' ' .. shieldHave .. '/' .. shieldMax
            end
            text = shieldText
            frac = 1 - math.Clamp((perk.rechargeAt - now) / stats.recharge, 0, 1)
        end
    elseif stats.active and now < perk.activeUntil then
        text = activeText
        frac = (perk.activeUntil - now) / stats.active
    elseif stats.cooldown and now < perk.readyAt then
        local left = math.ceil(perk.readyAt - now)
        if left ~= clockLeft then
            clockLeft = left
            clockText = def.name .. ' ' .. Clock(left)
        end
        text = clockText
        frac = 1 - math.Clamp((perk.readyAt - now) / stats.cooldown, 0, 1)
    elseif stats.cooldown then
        text = readyText
    end
    chip.text, chip.frac = text, frac
end)

local Rand, cos, sin, pi = math.Rand, math.cos, math.sin, math.pi
local FX_RANGE, FX_MAX = 1800, 260
local fxParts, fxEmitters = {}, {}
local fxRay = CreateMaterial('mty_petperk_beam', 'UnlitGeneric', {['$basetexture'] = 'sprites/laserbeam', ['$additive'] = '1', ['$vertexcolor'] = '1', ['$vertexalpha'] = '1'})
local fxCandy = Material('sprites/sent_ball')
local fxBubble = Material('effects/bubble')
local fxFleck = {Material('effects/fleck_cement1'), Material('effects/fleck_cement2')}
local fxSmoke, fxFlame = {}, {}
for i = 1, 16 do fxSmoke[i] = Material(string.format('particle/smokesprites_%04d', i)) end
for i = 1, 5 do fxFlame[i] = Material('particles/flamelet' .. i) end
local WHITE = Color(255, 255, 255)
local BLOOD, BLOOD_HOT = Color(206, 34, 40), Color(255, 120, 104)
local GOLD, GOLD_HOT = Color(255, 182, 108), Color(255, 228, 170)
local CANDY = {Color(255, 92, 160), Color(120, 232, 120), Color(255, 214, 74), Color(110, 180, 255), Color(255, 140, 60)}
local FIRE, FIRE_HOT = Color(255, 120, 50), Color(255, 211, 128)
local WARD, STONE, DUST = Color(178, 180, 205), Color(160, 158, 154), Color(150, 150, 158)
local WELL, WELL_HOT = Color(121, 220, 245), Color(214, 246, 255)
local VEIL, VEIL_MIST = Color(186, 201, 255), Color(196, 214, 240)
local eye, right, up = Vector(), Vector(0, 1, 0), Vector(0, 0, 1)

local function RandVec(r) return Vector(Rand(-r, r), Rand(-r, r), Rand(-r, r)) end
local function RandDir()
    local v = VectorRand()
    v:Normalize()
    return v
end
local function Body(ent)
    return ent:GetPos(), math.max(ent:OBBMaxs().z, 30)
end

local function Part(t)
    if #fxParts >= FX_MAX then return end
    t.born = RealTime() + (t.delay or 0)
    t.v, t.g, t.a, t.roll, t.spin = t.v or vector_origin, t.g or 0, t.a or 255, t.roll or Rand(0, 360), t.spin or 0
    fxParts[#fxParts + 1] = t
end

local function Emit(ent, key, duration, gap, fn)
    fxEmitters[key .. ent:EntIndex()] = {ent = ent, untilAt = RealTime() + duration, gap = gap, next = 0, fn = fn}
end

local function At(p, age)
    local pos = p.p + p.v * age
    pos.z = pos.z + p.g * age * age * .5
    return pos
end

local function Fade(p, f)
    local hold = p.hold or 0
    return p.a * math.min(1, f * (p.fin or 8)) * (f > hold and (1 - f) / (1 - hold) or 1)
end

local function Beam(a, b, w, c, alpha)
    render.SetMaterial(fxRay)
    render.StartBeam(2)
    render.AddBeam(a, 0, 0, Color(c.r, c.g, c.b, 0))
    render.AddBeam(b, w, 1, Color(c.r, c.g, c.b, alpha))
    render.EndBeam()
end

local function Ring(center, r, w, c, alpha, flat)
    local n = r > 60 and 40 or 24
    local col = Color(c.r, c.g, c.b, alpha)
    render.SetMaterial(fxRay)
    render.StartBeam(n + 1)
    for i = 0, n do
        local a = pi * 2 * i / n
        local x, y = cos(a) * r, sin(a) * r
        render.AddBeam(center + (flat and Vector(x, y, 0) or right * x + up * y), w, i / n, col)
    end
    render.EndBeam()
end

local function Bez(a, ctrl, b, t)
    local u = 1 - t
    return a * (u * u) + ctrl * (2 * u * t) + b * (t * t)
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
    streak = function(p, age, f)
        Beam(At(p, math.max(0, age - p.tail)), At(p, age), p.w, p.c, Fade(p, f))
    end,
    ray = function(p, age, f)
        local col = Color(p.c.r, p.c.g, p.c.b, Fade(p, f))
        render.SetMaterial(fxRay)
        render.StartBeam(3)
        render.AddBeam(p.p, 0, 0, col)
        render.AddBeam((p.p + p.p2) * .5, p.w, .5, col)
        render.AddBeam(p.p2, 0, 1, col)
        render.EndBeam()
    end,
    ring = function(p, age, f)
        if p.follow and IsValid(p.follow) then p.p = p.follow:GetPos() + p.off end
        local e = 1 - (1 - f) * (1 - f)
        Ring(p.p, p.r0 + (p.r1 - p.r0) * e, p.w, p.c, Fade(p, f), p.flat)
    end,
    siphon = function(p, age, f)
        if IsValid(p.to) then p.toPos = p.to:WorldSpaceCenter() end
        local ctrl = (p.p + p.toPos) * .5 + p.lift
        local t = f * f * (3 - 2 * f)
        Beam(Bez(p.p, ctrl, p.toPos, math.max(0, t - .2)), Bez(p.p, ctrl, p.toPos, t), p.w, p.c, Fade(p, f))
    end,
}

local function Hoof(ent)
    Part({k = 'quad', mat = fxFlame[math.random(5)], p = ent:GetPos() + RandVec(5) + Vector(0, 0, 3), v = Vector(Rand(-12, 12), Rand(-12, 12), Rand(-40, -10)), life = Rand(.28, .38), s0 = Rand(12, 16), s1 = 3, c = WHITE, a = 230, spin = Rand(-120, 120), fin = 12})
end

local function Veil(ent, e)
    local pos, h = Body(ent)
    e.n = (e.n or 0) + 1
    Part({k = 'quad', mat = fxSmoke[math.random(16)], p = pos + Vector(Rand(-10, 10), Rand(-10, 10), Rand(6, h - 4)), v = Vector(Rand(-6, 6), Rand(-6, 6), Rand(12, 24)), life = Rand(.6, .8), s0 = Rand(7, 10), s1 = Rand(16, 22), c = VEIL_MIST, a = 60, spin = Rand(-40, 40)})
    if e.n % 2 == 1 then
        local side = right * 12
        Part({k = 'ray', p = pos - side + Vector(0, 0, 4), p2 = pos - side + Vector(0, 0, h + 2), life = .3, w = 2.4, c = VEIL, a = 150, fin = 12})
        Part({k = 'ray', p = pos + side + Vector(0, 0, 4), p2 = pos + side + Vector(0, 0, h + 2), life = .3, w = 2.4, c = VEIL, a = 150, fin = 12})
    end
end

local FX = {}
FX[1] = function(ent, fp, victim)
    local c = ent:WorldSpaceCenter()
    if IsValid(victim) and not victim:IsDormant() and victim:GetPos():DistToSqr(ent:GetPos()) < 900 * 900 then
        local from = victim:WorldSpaceCenter()
        local life = math.Clamp(.35 + from:Distance(c) / 1600, .4, .9)
        for i = 1, 5 do
            Part({k = 'siphon', p = from + RandVec(5), to = ent, toPos = c, lift = Vector(Rand(-18, 18), Rand(-18, 18), Rand(12, 34)), life = life * Rand(.9, 1.1), delay = i * .04, w = Rand(3, 4.5), c = i % 2 == 0 and BLOOD_HOT or BLOOD, fin = 6, hold = .75})
        end
        for _ = 1, 4 do
            local d = RandDir()
            Part({k = 'streak', p = from + d * 4, v = d * Rand(70, 120), g = -260, life = .32, tail = .07, w = 2.2, c = BLOOD})
        end
        Part({k = 'quad', mat = fxSmoke[math.random(16)], p = from, v = Vector(0, 0, 8), life = .6, s0 = 8, s1 = 20, c = BLOOD, a = 90, spin = Rand(-30, 30)})
        if not fp then
            Part({k = 'ring', p = c, follow = ent, off = c - ent:GetPos(), r0 = 6, r1 = 20, life = .3, delay = life * .9, w = 3, c = BLOOD_HOT, fin = 20})
        end
    end
    if fp then return end
    for i = 1, 4 do
        local d = Vector(cos(i * pi * .5), sin(i * pi * .5), Rand(-.3, .5))
        Part({k = 'streak', p = c + d * 26, v = d * -70, life = .34, delay = .35, tail = .1, w = 2.6, c = BLOOD_HOT, hold = .6})
    end
end
FX[2] = function(ent, fp)
    local pos, h = Body(ent)
    Part({k = 'ring', p = pos, follow = ent, off = Vector(0, 0, h * .45), r0 = 6, r1 = 40, life = .55, w = 3.5, c = GOLD, flat = true})
    Part({k = 'ring', p = pos, follow = ent, off = Vector(0, 0, h * .45), r0 = 4, r1 = 26, life = .45, delay = .08, w = 2.2, c = GOLD_HOT, flat = true})
    ent:EmitSound('items/smallmedkit1.wav', 62, 112, .45)
    if fp then return end
    local c = pos + Vector(0, 0, h * .6)
    for _ = 1, 14 do
        Part({k = 'quad', mat = fxCandy, p = c + RandVec(4), v = Vector(Rand(-90, 90), Rand(-90, 90), Rand(150, 230)), g = -560, life = Rand(.75, .95), s0 = Rand(2.6, 3.6), c = CANDY[math.random(#CANDY)], spin = Rand(-300, 300), hold = .7, fin = 20})
    end
    for _ = 1, 6 do
        Part({k = 'streak', p = pos + Vector(Rand(-13, 13), Rand(-13, 13), Rand(4, h * .7)), v = Vector(0, 0, Rand(60, 95)), life = Rand(.45, .6), tail = .14, w = 2.4, c = GOLD_HOT, hold = .4})
    end
end
FX[3] = function(ent)
    local pos = ent:GetPos()
    Part({k = 'ring', p = pos + Vector(0, 0, 2), r0 = 4, r1 = 40, life = .4, w = 3.5, c = FIRE, flat = true})
    for i = 1, 12 do
        local a = i / 12 * pi * 2
        local d = Vector(cos(a), sin(a), 0)
        Part({k = 'quad', mat = fxFlame[math.random(5)], p = pos + d * 6 + Vector(0, 0, 4), v = d * Rand(60, 100) + Vector(0, 0, Rand(-10, 25)), life = Rand(.32, .48), s0 = Rand(14, 19), s1 = 4, c = WHITE, a = 235, spin = Rand(-120, 120), fin = 12})
    end
    for _ = 1, 10 do
        local a = Rand(0, pi * 2)
        Part({k = 'streak', p = pos + Vector(0, 0, 4), v = Vector(cos(a), sin(a), 0) * Rand(90, 170) + Vector(0, 0, Rand(-50, 50)), g = -300, life = Rand(.35, .5), tail = .07, w = 2, c = FIRE_HOT})
    end
    Emit(ent, 'stride', .55, .03, Hoof)
    ent:EmitSound('ambient/fire/mtov_flame2.wav', 66, 125, .5)
end
FX[4] = function(ent, fp, hit)
    if fp then return end
    local c = ent:WorldSpaceCenter()
    if hit:IsZero() or hit:DistToSqr(c) > 80 * 80 then hit = c end
    local toward = EyePos() - hit
    toward:Normalize()
    local at = hit + toward * 6
    Part({k = 'ring', p = at, r0 = 3, r1 = 14, life = .24, w = 2.6, c = WARD, fin = 20})
    for _ = 1, 5 do
        Part({k = 'quad', mat = fxFleck[math.random(2)], p = at, v = (toward + RandVec(.7)) * Rand(70, 130) + Vector(0, 0, Rand(10, 50)), g = -520, life = Rand(.4, .6), s0 = Rand(2.6, 4), c = STONE, spin = Rand(-400, 400), hold = .6, fin = 30})
    end
    Part({k = 'quad', mat = fxSmoke[math.random(16)], p = at, v = toward * 14 + Vector(0, 0, 6), life = .6, s0 = 6, s1 = 16, c = DUST, a = 110, spin = Rand(-30, 30)})
end
FX[5] = function(ent, fp)
    ent:EmitSound('physics/concrete/concrete_break2.wav', 70, 110, .6)
    if fp then return end
    local pos, h = Body(ent)
    local c = pos + Vector(0, 0, h * .55)
    Part({k = 'ring', p = c, follow = ent, off = Vector(0, 0, h * .55), r0 = 14, r1 = 42, life = .45, w = 4, c = WARD})
    for _ = 1, 18 do
        local d = RandDir()
        Part({k = 'quad', mat = fxFleck[math.random(2)], p = c + d * Rand(6, 14) + Vector(0, 0, Rand(-h * .3, h * .3)), v = d * Rand(90, 170) + Vector(0, 0, Rand(20, 80)), g = -560, life = Rand(.55, .8), s0 = Rand(3, 5), c = STONE, spin = Rand(-400, 400), hold = .6, fin = 30})
    end
    for _ = 1, 5 do
        Part({k = 'quad', mat = fxSmoke[math.random(16)], p = c + RandVec(10), v = RandVec(18), life = Rand(.8, 1), s0 = 12, s1 = 30, c = DUST, a = 130, spin = Rand(-30, 30)})
    end
end
FX[6] = function(ent, fp, targets)
    local pos = ent:GetPos()
    Part({k = 'ring', p = pos, follow = ent, off = Vector(0, 0, 3), r0 = 10, r1 = 180, life = .8, w = 4, c = WELL, flat = true, fin = 10})
    Part({k = 'ring', p = pos, follow = ent, off = Vector(0, 0, 3), r0 = 6, r1 = 110, life = .6, delay = .1, w = 2.5, c = WELL_HOT, flat = true, fin = 10})
    ent:EmitSound('ambient/water/drip2.wav', 62, 90, .5)
    local lp = LocalPlayer()
    for _, target in ipairs(targets) do
        if IsValid(target) and not target:IsDormant() and not (target == lp and not target:ShouldDrawLocalPlayer()) then
            local tpos, h = Body(target)
            for i = 1, 3 do
                local a = i / 3 * pi * 2 + Rand(-.3, .3)
                Part({k = 'streak', p = tpos + Vector(cos(a) * 14, sin(a) * 14, Rand(2, 10)), v = Vector(0, 0, Rand(70, 95)), life = Rand(.5, .65), delay = Rand(0, .12), tail = .18, w = 3, c = WELL, hold = .4})
            end
            for _ = 1, 6 do
                Part({k = 'quad', mat = fxBubble, p = tpos + Vector(Rand(-12, 12), Rand(-12, 12), Rand(6, h * .8)), v = Vector(0, 0, Rand(24, 40)), life = Rand(.7, 1), s0 = Rand(3.5, 5), c = WHITE, a = 230, hold = .8})
            end
        end
    end
end
FX[7] = function(ent, fp, duration)
    ent:EmitSound('ambient/creatures/town_moan1.wav', 64, 150, .3)
    if fp then return end
    local _, h = Body(ent)
    Part({k = 'ring', p = ent:GetPos(), follow = ent, off = Vector(0, 0, h * .55), r0 = 10, r1 = 34, life = .35, w = 3.5, c = VEIL})
    Emit(ent, 'veil', math.Clamp(duration, 0, 4), .05, Veil)
end
FX[8] = function(ent)
    fxEmitters['veil' .. ent:EntIndex()] = nil
end
P.FX = FX

net.Receive('MTY.PetPerkFX', function()
    local kind, ent = net.ReadUInt(4), net.ReadEntity()
    local extra
    if kind == 1 then extra = net.ReadEntity()
    elseif kind == 4 then extra = net.ReadVector()
    elseif kind == 6 then
        extra = {}
        for i = 1, net.ReadUInt(4) do extra[i] = net.ReadEntity() end
    elseif kind == 7 then extra = net.ReadFloat()
    elseif P.FXRead and P.FXRead[kind] then extra = P.FXRead[kind]() end
    local fx = FX[kind] or (P.ExtraFX and P.ExtraFX[kind])
    if not fx or not IsValid(ent) or ent:IsDormant() or ent:GetNoDraw() then return end
    if ent:GetPos():DistToSqr(EyePos()) > FX_RANGE * FX_RANGE then return end
    fx(ent, ent == LocalPlayer() and not ent:ShouldDrawLocalPlayer(), extra)
end)

hook.Add('Think', 'MutinyHalloweenPets.PerkFX', function()
    local now = RealTime()
    for key, e in pairs(fxEmitters) do
        if now >= e.untilAt or not IsValid(e.ent) or e.ent:IsDormant() or (e.ent:IsPlayer() and not e.ent:Alive()) then
            fxEmitters[key] = nil
        elseif now >= e.next then
            e.next = now + e.gap
            e.fn(e.ent, e)
        end
    end
    for i = #fxParts, 1, -1 do
        local p = fxParts[i]
        if now >= p.born + p.life then
            fxParts[i] = fxParts[#fxParts]
            fxParts[#fxParts] = nil
        end
    end
end)

hook.Add('PostDrawTranslucentRenderables', 'MutinyHalloweenPets.PerkFX', function(depth, sky, sky3d)
    if depth or sky or sky3d or #fxParts == 0 then return end
    if render.GetRenderTarget() ~= nil then return end
    local now = RealTime()
    local ang = EyeAngles()
    eye, right, up = EyePos(), ang:Right(), ang:Up()
    for i = 1, #fxParts do
        local p = fxParts[i]
        local age = now - p.born
        if age > 0 and age < p.life then DRAW[p.k](p, age, age / p.life) end
    end
end)

