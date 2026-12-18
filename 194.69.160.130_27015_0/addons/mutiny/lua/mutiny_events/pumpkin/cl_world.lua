-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/pumpkin/cl_world.lua
local MP = MutinyPumpkin
local C = MP.Config
local COL = C.Colors

MP.World = MP.World or {}

local W = MP.World

if W.emitter and W.emitter.Finish then
    W.emitter:Finish()
end

if IsValid(MP.PreviewBoss) then MP.PreviewBoss:Remove() end
if IsValid(MP.PreviewGround) then MP.PreviewGround:Remove() end

MP.PreviewBoss = nil
MP.PreviewGround = nil
MP.PreviewState = nil

W.emitter = nil
W.wisps = {}
W.waves = {}
W.spawnDebt = 0
W.tollAt = -100
W.eruptAt = nil
W.eruptSite = nil
W.outdoors = true
W.nextSky = 0

local ADD, GLOW = MP.ADD, MP.GLOW

local LEAVES = {
    "zerochain/zpn/particles/leafstorm/zpn_leaf01",
    "zerochain/zpn/particles/leafstorm/zpn_leaf02",
    "zerochain/zpn/particles/leafstorm/zpn_leaf03",
    "zerochain/zpn/particles/leafstorm/zpn_leaf04",
    "zerochain/zpn/particles/leafstorm/zpn_leaf05",
}
local EMBER = "sprites/light_glow02_add"
local DUST = "particle/particle_smokegrenade"
local CHIPS = { "effects/fleck_cement1", "effects/fleck_cement2" }
local TAU = math.pi * 2
local UP = Vector(0, 0, 1)
local MOTES = 44
local CRACKS = 7

local fog = { r = 0, g = 0, b = 0, start = 1000, stop = 2000, density = 0.75 }
local grade = {}
local spriteCol, scratch = MP.SpriteCol, MP.Scratch
local V, Flush = MP.V3, MP.Flush


function MP.Gust(power)
    local S = MP.S
    if not S or MP.Suppressed() or not MP.Outdoors(W, CurTime()) then return end

    local em = MP.Emitter(W)
    if not em then return end

    local wind = MP.SiteDir() or Vector(1, 0, 0)
    local side = Vector(-wind.y, wind.x, 0)
    local eye = EyePos()

    for i = 1, math.floor(24 + 26 * (power or 0.5)) do
        local pos = eye - wind * math.Rand(250, 750) + side * math.Rand(-650, 650) + UP * math.Rand(-40, 240)
        local p = em:Add(LEAVES[math.random(#LEAVES)], pos)

        if p then
            p:SetVelocity(wind * math.Rand(380, 640) + side * math.Rand(-70, 70) + UP * math.Rand(-20, 110))
            p:SetGravity(Vector(0, 0, -70))
            p:SetAirResistance(28)
            p:SetDieTime(math.Rand(3.5, 5.5))
            p:SetStartAlpha(255)
            p:SetEndAlpha(0)

            local size = math.Rand(3, 6)
            p:SetStartSize(size)
            p:SetEndSize(size)
            p:SetRoll(math.Rand(0, 360))
            p:SetRollDelta(math.Rand(-6, 6))
            p:SetColor(math.random(150, 185), math.random(122, 152), math.random(100, 128))
            p:SetCollide(true)
            p:SetBounce(0.3)
        end
    end
end

function MP.Stir()
    local S = MP.S
    if not S then return end

    W.tollAt = CurTime()

    local d = EyePos():Distance(S.site)
    local near = 1 - math.Clamp(d / 7000, 0, 1)
    util.ScreenShake(EyePos(), 2 + 5 * near, 3, 2.5, 400)

    if MP.MoonFlare then MP.MoonFlare(0.6) end
end

function MP.Toll(i)
    local S = MP.S
    if not S then return end

    W.tollAt = CurTime()
    W.toll = i

    if i >= 8 then
        local d = EyePos():Distance(S.site)
        local near = 1 - math.Clamp(d / 7000, 0, 1)
        util.ScreenShake(EyePos(), 1.5 + (i - 7) * (1 + 3 * near), 4, 1.6, 400)
    end
end

local function Burst(site)
    local em = ParticleEmitter(site, false)
    if not em then return end

    for i = 1, 60 do
        local ang = math.Rand(0, TAU)
        local dir = Vector(math.cos(ang), math.sin(ang), 0)
        local p = em:Add(EMBER, site + dir * math.Rand(10, 120) + UP * math.Rand(10, 60))

        if p then
            p:SetVelocity(dir * math.Rand(120, 520) + UP * math.Rand(300, 900))
            p:SetGravity(Vector(0, 0, -320))
            p:SetAirResistance(20)
            p:SetDieTime(math.Rand(1.8, 3.6))
            p:SetStartAlpha(255)
            p:SetEndAlpha(0)
            p:SetStartSize(math.Rand(6, 14))
            p:SetEndSize(1)
            p:SetColor(255, math.random(110, 190), 40)
        end
    end

    for i = 1, 36 do
        local ang = i / 36 * TAU
        local dir = Vector(math.cos(ang), math.sin(ang), 0)
        local p = em:Add(DUST, site + dir * 60 + UP * 14)

        if p then
            p:SetVelocity(dir * math.Rand(600, 950) + UP * math.Rand(10, 70))
            p:SetAirResistance(170)
            p:SetDieTime(math.Rand(2.5, 4))
            p:SetStartAlpha(160)
            p:SetEndAlpha(0)
            p:SetStartSize(math.Rand(50, 80))
            p:SetEndSize(math.Rand(160, 230))
            p:SetRoll(math.Rand(0, 360))
            p:SetRollDelta(math.Rand(-0.6, 0.6))
            p:SetColor(96, 70, 64)
        end
    end

    for i = 1, 26 do
        local p = em:Add(CHIPS[math.random(#CHIPS)], site + VectorRand() * 60 + UP * 20)

        if p then
            p:SetVelocity(Vector(math.Rand(-260, 260), math.Rand(-260, 260), math.Rand(380, 760)))
            p:SetGravity(Vector(0, 0, -600))
            p:SetDieTime(math.Rand(1.6, 2.6))
            p:SetStartAlpha(255)
            p:SetEndAlpha(255)
            p:SetStartSize(math.Rand(1.5, 3.5))
            p:SetEndSize(1)
            p:SetRoll(math.Rand(0, 360))
            p:SetRollDelta(math.Rand(-8, 8))
            p:SetColor(80, 64, 50)
            p:SetCollide(true)
            p:SetBounce(0.25)
        end
    end

    for i = 1, 30 do
        local ang = math.Rand(0, TAU)
        local dir = Vector(math.cos(ang), math.sin(ang), 0)
        local p = em:Add(LEAVES[math.random(#LEAVES)], site + dir * math.Rand(20, 160) + UP * math.Rand(20, 80))

        if p then
            p:SetVelocity(dir * math.Rand(250, 650) + UP * math.Rand(200, 500))
            p:SetGravity(Vector(0, 0, -150))
            p:SetAirResistance(30)
            p:SetDieTime(math.Rand(3, 5))
            p:SetStartAlpha(255)
            p:SetEndAlpha(0)
            p:SetStartSize(math.Rand(4, 7))
            p:SetEndSize(4)
            p:SetRoll(math.Rand(0, 360))
            p:SetRollDelta(math.Rand(-7, 7))
            p:SetColor(215, 170, 140)
            p:SetCollide(true)
        end
    end

    em:Finish()
end

local function SpawnPreviewBoss(S)
    local theme = zpn and zpn.Theme and zpn.Theme.Boss
    local main = theme and theme.model_main or "models/zerochain/props_pumpkinnight/zpn_pumpkinboss.mdl"
    local groundModel = theme and theme.model_ground or "models/zerochain/props_pumpkinnight/zpn_pumpkinboss_ground.mdl"
    local anim = theme and theme.anim or {}
    local ang = Angle(0, S.yaw or 0, 0)

    local ground = ClientsideModel(groundModel, RENDERGROUP_OPAQUE)
    if IsValid(ground) then
        ground:SetPos(S.site)
        ground:SetAngles(ang)
        MP.PreviewGround = ground
    end

    local boss = ClientsideModel(main, RENDERGROUP_OPAQUE)
    if not IsValid(boss) then return end

    boss:SetPos(S.site)
    boss:SetAngles(ang)

    local spawnSeq = boss:LookupSequence(anim.action_spawn or "action_spawn")
    local idleSeq = boss:LookupSequence(anim.action_idle or "action_idle")
    local P = { born = CurTime(), dies = CurTime() + 16, idleSeq = idleSeq, spawnDur = 1, idleDur = 1, idling = false }

    if isnumber(spawnSeq) and spawnSeq >= 0 then
        boss:ResetSequence(spawnSeq)
        boss:SetCycle(0)
        P.spawnDur = math.max(tonumber(boss:SequenceDuration(spawnSeq)) or 1, 0.1)
    end

    MP.PreviewBoss = boss
    MP.PreviewState = P
    sound.Play("zpn/sfx/zpn_boss_spawn.wav", S.site, 90, 100, 0.7)
end

local function ClearPreview()
    if IsValid(MP.PreviewBoss) then MP.PreviewBoss:Remove() end
    if IsValid(MP.PreviewGround) then MP.PreviewGround:Remove() end

    MP.PreviewBoss = nil
    MP.PreviewGround = nil
    MP.PreviewState = nil
end

local function AnimatePreview(now)
    local boss = MP.PreviewBoss
    local P = MP.PreviewState
    if not IsValid(boss) or not P then return end

    if now > P.dies then
        ClearPreview()
        return
    end

    local age = now - P.born

    if age < P.spawnDur then
        boss:SetCycle(age / P.spawnDur)
    elseif isnumber(P.idleSeq) and P.idleSeq >= 0 then
        if not P.idling then
            P.idling = true
            boss:ResetSequence(P.idleSeq)
            P.idleDur = math.max(tonumber(boss:SequenceDuration(P.idleSeq)) or 1, 0.1)
        end

        boss:SetCycle(((age - P.spawnDur) / P.idleDur) % 1)
    end
end

function MP.EruptFX()
    local S = MP.S
    if not S then return end

    W.eruptAt = CurTime()
    W.eruptSite = S.site

    local d = EyePos():Distance(S.site)
    local near = 1 - math.Clamp(d / 7000, 0, 1)

    util.ScreenShake(EyePos(), 3 + 22 * near, 5, 2.6, 600)

    if MP.MoonFlare then MP.MoonFlare(1.4) end

    if S.preview then
        ClearPreview()
        SpawnPreviewBoss(S)
    end

    if d > 9000 or MP.Suppressed() then return end

    local fx = EffectData()
    fx:SetOrigin(S.site)
    fx:SetScale(700)
    util.Effect("ThumperDust", fx)

    Burst(S.site)
end

local function WispRate(T)
    local from = (C.Stir or C.TollAt[3]) + 6
    if T < from then return 0 end

    local rate = Lerp(MP.Ramp(from, C.TollAt[7], T), 1, 4.6)

    if T >= C.Inhale then
        rate = 7
    end

    return rate * (1 - MP.Ramp(C.Erupt - 1.2, C.Erupt, T))
end

local function SpawnWisp(eye, now)
    local ang = math.Rand(0, TAU)
    local dist = math.Rand(260, 950)
    local target = eye + Vector(math.cos(ang) * dist, math.sin(ang) * dist, math.Rand(-50, 120))
    local tr = util.TraceLine({ start = eye, endpos = target, mask = MASK_SOLID_BRUSHONLY })
    local p = tr.Hit and (eye + (target - eye) * math.max(tr.Fraction - 0.08, 0)) or target

    W.wisps[#W.wisps + 1] = {
        x = p.x, y = p.y, z = p.z,
        born = now,
        life = math.Rand(5, 8),
        speed = math.Rand(140, 230),
        ph = math.Rand(0, TAU),
        lantern = math.random() < 0.24,
        size = math.Rand(14, 22),
        trail = {},
        nextTrail = 0,
    }
end

local function UpdateWisps(S, T, now, dt)
    local eye = EyePos()

    if not MP.Suppressed() then
        W.spawnDebt = W.spawnDebt + WispRate(T) * dt

        while W.spawnDebt >= 1 do
            W.spawnDebt = W.spawnDebt - 1

            if #W.wisps < 34 then
                SpawnWisp(eye, now)
            end
        end
    end

    local site = S.site
    local hurry = 1 + 0.6 * MP.Ramp(C.TollAt[9], C.TollAt[11], T) + 1.8 * MP.Ramp(C.Inhale, C.Inhale + 1.5, T)

    for i = #W.wisps, 1, -1 do
        local w = W.wisps[i]
        local age = now - w.born
        local dx, dy = site.x - w.x, site.y - w.y
        local d = math.sqrt(dx * dx + dy * dy)

        if age > w.life or (w.x - eye.x) ^ 2 + (w.y - eye.y) ^ 2 > 3200 * 3200 then
            table.remove(W.wisps, i)
        else
            local nx, ny = dx / math.max(d, 1), dy / math.max(d, 1)
            local speed = w.speed * hurry
            local vx, vy, vz

            if d < 650 then
                vx = -ny * speed + nx * speed * 0.25
                vy = nx * speed + ny * speed * 0.25
                vz = 90
            else
                local sway = math.sin(age * 1.7 + w.ph) * 70
                vx = nx * speed - ny * sway
                vy = ny * speed + nx * sway
                vz = math.sin(age * 1.1 + w.ph) * 28
            end

            w.x = w.x + vx * dt
            w.y = w.y + vy * dt
            w.z = w.z + vz * dt

            if now >= w.nextTrail then
                w.nextTrail = now + 0.05
                table.insert(w.trail, 1, { w.x, w.y, w.z })
                if #w.trail > 5 then w.trail[6] = nil end
            end
        end
    end
end

local function WispLights(now)
    local eye = EyePos()
    local picked = 0

    for i, w in ipairs(W.wisps) do
        if picked >= 2 then break end

        local dx, dy, dz = w.x - eye.x, w.y - eye.y, w.z - eye.z

        if dx * dx + dy * dy + dz * dz < 700 * 700 then
            picked = picked + 1

            local dl = DynamicLight(52710 + picked)
            if dl then
                local col = w.lantern and COL.ember or COL.wisp
                dl.pos = Vector(w.x, w.y, w.z)
                dl.r, dl.g, dl.b = col.r, col.g, col.b
                dl.brightness = 0.9
                dl.decay = 1000
                dl.size = 220
                dl.dietime = now + 0.1
            end
        end
    end
end

local function Think()
    local now = CurTime()
    local dt = math.min(FrameTime(), 0.1)
    local S = MP.S

    AnimatePreview(now)

    if not S then
        if #W.wisps > 0 then W.wisps = {} end
        return
    end

    local T = now - S.t0

    UpdateWisps(S, T, now, dt)

    if MP.Suppressed() then return end

    WispLights(now)

    local site = S.site
    if not MP.Near(site, 6000) then return end

    local pulse = math.exp(-(now - W.tollAt) * 2.2)
    local sigil = MP.Smooth(C.TollAt[1], C.TollAt[1] + 2, T) * (1 - MP.Smooth(C.Erupt, C.Erupt + 1.5, T))
    local erupt = W.eruptAt and math.exp(-(now - W.eruptAt) * 1.6) or 0
    local power = sigil * (0.6 + 1.6 * pulse + 1.2 * MP.Ramp(C.TollAt[9], C.Erupt, T)) + erupt * 6

    if power > 0.02 then
        local dl = DynamicLight(52709)
        if dl then
            dl.pos = site + UP * 40
            dl.r, dl.g, dl.b = COL.ember.r, COL.ember.g, COL.ember.b
            dl.brightness = math.min(power, 7)
            dl.decay = 1500
            dl.size = 520 + 500 * sigil + 1400 * erupt
            dl.dietime = now + 0.1
        end
    end
end

local function RingStrip(site, radius, thick, a0, a1, segs, r, g, b, a, z)
    if a <= 0.5 then return end

    local inner = radius - thick
    local ox, oy, oz = site.x, site.y, site.z + (z or 3)

    for k = 0, segs - 1 do
        local t0 = a0 + (a1 - a0) * k / segs
        local t1 = a0 + (a1 - a0) * (k + 1) / segs
        local c0, s0, c1, s1 = math.cos(t0), math.sin(t0), math.cos(t1), math.sin(t1)

        V(ox + c0 * radius, oy + s0 * radius, oz, r, g, b, a)
        V(ox + c1 * radius, oy + s1 * radius, oz, r, g, b, a)
        V(ox + c1 * inner, oy + s1 * inner, oz, r, g, b, a)

        V(ox + c0 * radius, oy + s0 * radius, oz, r, g, b, a)
        V(ox + c1 * inner, oy + s1 * inner, oz, r, g, b, a)
        V(ox + c0 * inner, oy + s0 * inner, oz, r, g, b, a)
    end
end

local function Cracks(site, S, grow, heat, now)
    if grow <= 0 then return end

    local ox, oy, oz = site.x, site.y, site.z + 3.5
    local seed = math.floor(S.t0 * 10) % 97

    for c = 1, CRACKS do
        local ang = (c / CRACKS + MP.Hash(c, seed) * 0.08) * TAU
        local len = C.Radius * (0.55 + 0.4 * MP.Hash(c + 3, seed)) * grow
        local steps = 6
        local px, py = ox, oy
        local flick = 0.7 + 0.3 * MP.Noise(c, now * 7)

        for k = 1, steps do
            local u = k / steps
            local jitter = (MP.Hash(c * 11 + k, seed) - 0.5) * 0.5
            local a = ang + jitter
            local nx, ny = ox + math.cos(a) * len * u, oy + math.sin(a) * len * u
            local dx, dy = nx - px, ny - py
            local l = math.max(math.sqrt(dx * dx + dy * dy), 1)
            local w = 7 * (1 - u * 0.7)
            local sx, sy = -dy / l * w, dx / l * w
            local alpha = 255 * heat * flick * (1 - u * 0.5)

            V(px + sx, py + sy, oz, 255, 170, 70, alpha)
            V(nx + sx * 0.6, ny + sy * 0.6, oz, 255, 120, 30, alpha)
            V(nx - sx * 0.6, ny - sy * 0.6, oz, 255, 120, 30, alpha)

            V(px + sx, py + sy, oz, 255, 170, 70, alpha)
            V(nx - sx * 0.6, ny - sy * 0.6, oz, 255, 120, 30, alpha)
            V(px - sx, py - sy, oz, 255, 170, 70, alpha)

            px, py = nx, ny
        end
    end
end

local function Vine(site, radius, a, now)
    if a <= 0.5 then return end

    local segs = 96
    local ox, oy, oz = site.x, site.y, site.z + 3

    for k = 0, segs - 1 do
        local t0, t1 = k / segs * TAU, (k + 1) / segs * TAU
        local r0 = radius + 16 * math.sin(7 * t0 + now * 0.8)
        local r1 = radius + 16 * math.sin(7 * t1 + now * 0.8)
        local c0, s0, c1, s1 = math.cos(t0), math.sin(t0), math.cos(t1), math.sin(t1)

        V(ox + c0 * (r0 + 3), oy + s0 * (r0 + 3), oz, 255, 110, 30, a)
        V(ox + c1 * (r1 + 3), oy + s1 * (r1 + 3), oz, 255, 110, 30, a)
        V(ox + c1 * (r1 - 3), oy + s1 * (r1 - 3), oz, 255, 110, 30, a)

        V(ox + c0 * (r0 + 3), oy + s0 * (r0 + 3), oz, 255, 110, 30, a)
        V(ox + c1 * (r1 - 3), oy + s1 * (r1 - 3), oz, 255, 110, 30, a)
        V(ox + c0 * (r0 - 3), oy + s0 * (r0 - 3), oz, 255, 110, 30, a)
    end
end

local function Numerals(site, S, T, sigil, now)
    local struck = MP.Struck(T)
    local font = MP.Face3D("Jolly Lodger", 128)
    local soft = MP.Face3D("Jolly Lodger", 128, 18)
    local base = S.yaw or 0
    local rr = C.Radius * 0.86 * 2

    for i = 1, C.Tolls do
        local lit = i <= struck
        local since = lit and T - C.TollAt[i] or 0
        local hot = lit and math.exp(-since * 1.5) or 0
        local flick = 0.85 + 0.15 * MP.Noise(i * 5, now * 6)
        local a = sigil * (lit and 255 or 70)
        local r, g, b

        if lit then
            r, g, b = 255, 120 + 110 * hot, 30 + 170 * hot
        else
            r, g, b = 130, 44, 14
        end

        cam.Start3D2D(site + UP * 3.5, Angle(0, base - (i - 1) * 30, 0), 0.5)
            if lit then
                draw.SimpleText(C.Numerals[i], soft, 0, -rr, MP.Tint(COL.ember, a * 0.8 * flick), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end

            spriteCol.r, spriteCol.g, spriteCol.b, spriteCol.a = r * flick, g * flick, b * flick, a
            draw.SimpleText(C.Numerals[i], font, 0, -rr, spriteCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        cam.End3D2D()
    end
end

local function DrawSigil(S, T, now)
    local site = S.site
    local sigil = MP.Smooth(C.TollAt[1], C.TollAt[1] + 2, T) * (1 - MP.Smooth(C.Erupt, C.Erupt + 1.5, T))
    if sigil <= 0.004 then return end

    local pulse = math.exp(-(now - W.tollAt) * 2.4)
    local arc = MP.Smooth(C.TollAt[1], C.TollAt[2], T) * TAU
    local base = math.rad(S.yaw or 0) + now * 0.03
    local heat = 0.55 + 0.45 * pulse
    local R = C.Radius

    render.OverrideBlend(true, BLEND_SRC_ALPHA, BLEND_ONE, BLENDFUNC_ADD)

    RingStrip(site, R, 12, base, base + arc, 96, 255, 120, 30, 230 * sigil * heat)
    RingStrip(site, R + 26, 3, base, base + arc, 96, 255, 150, 60, 150 * sigil * heat)
    RingStrip(site, R * 0.7, 5, base, base + arc, 72, 255, 110, 30, 190 * sigil * heat)

    local struck = MP.Struck(T)

    for i = 1, C.Tolls do
        local a = math.rad(S.yaw or 0) + math.rad(90) - (i - 0.5) * TAU / C.Tolls
        local lit = i <= struck
        local k = lit and 1 or 0.3
        RingStrip(site, R - 14, R * 0.3 - 20, a - 0.01, a + 0.01, 1, 255, 140, 50, 170 * sigil * k * heat)
    end

    Vine(site, R * 0.42, 150 * sigil * heat, now)
    Cracks(site, S, MP.Smooth(C.TollAt[9], C.TollAt[11] + 1, T), sigil * (0.6 + 0.4 * pulse), now)
    Flush(ADD)

    Numerals(site, S, T, sigil, now)

    render.OverrideBlend(false)

    render.SetMaterial(GLOW)
    local core = sigil * (0.5 + 1.2 * pulse + MP.Ramp(C.TollAt[9], C.Erupt, T))
    spriteCol.r, spriteCol.g, spriteCol.b, spriteCol.a = math.min(255 * core, 255), math.min(120 * core, 255), math.min(30 * core, 255), 255
    render.DrawSprite(site + UP * 24, 260 + 240 * core, 140 + 120 * core, spriteCol)
end

local function DrawVortex(S, T, now)
    local v = MP.Ramp(C.TollAt[9], C.TollAt[9] + 2, T) * (1 - MP.Ramp(C.Erupt, C.Erupt + 0.3, T))
    if v <= 0.004 then return end

    local site = S.site
    local gather = 1 - 0.55 * MP.Ramp(C.TollAt[11], C.Erupt, T)
    local spin = 1 + MP.Ramp(C.TollAt[10], C.Erupt, T) * 1.5

    render.SetMaterial(GLOW)

    for m = 1, MOTES do
        local h = (now * 0.2 + m / MOTES) % 1
        local ang = m * 2.39996 + now * (1.4 + 1.4 * (1 - h)) * spin
        local radius = Lerp(h ^ 0.7, C.Radius * 0.9, 70) * gather
        local fade = MP.Smooth(0, 0.1, h) * (1 - MP.Smooth(0.75, 1, h)) * v
        local green = m % 3 == 0
        local col = green and COL.wisp or COL.ember
        local size = 30 * (1 - h * 0.5)

        scratch:SetUnpacked(site.x + math.cos(ang) * radius, site.y + math.sin(ang) * radius, site.z + 20 + h * 1300)
        spriteCol.r, spriteCol.g, spriteCol.b, spriteCol.a = col.r * fade, col.g * fade, col.b * fade, 255
        render.DrawSprite(scratch, size, size, spriteCol)
    end
end

local function DrawWisps(now)
    if #W.wisps == 0 then return end

    render.SetMaterial(GLOW)

    for _, w in ipairs(W.wisps) do
        local age = now - w.born
        local fade = MP.Smooth(0, 0.6, age) * (1 - MP.Smooth(w.life - 1, w.life, age))

        if fade > 0.01 then
            local col = w.lantern and COL.ember or COL.wisp
            local flick = 0.8 + 0.2 * math.sin(now * 9 + w.ph)
            local k = fade * flick

            scratch:SetUnpacked(w.x, w.y, w.z)
            spriteCol.r, spriteCol.g, spriteCol.b, spriteCol.a = col.r * k * 0.7, col.g * k * 0.7, col.b * k * 0.7, 255
            render.DrawSprite(scratch, w.size * 2.6, w.size * 2.6, spriteCol)
            spriteCol.r, spriteCol.g, spriteCol.b = 255 * k, 255 * k, 235 * k
            render.DrawSprite(scratch, w.size * 0.55, w.size * 0.55, spriteCol)

            for t, p in ipairs(w.trail) do
                local tk = k * (1 - t / 6) * 0.5
                scratch:SetUnpacked(p[1], p[2], p[3])
                spriteCol.r, spriteCol.g, spriteCol.b = col.r * tk, col.g * tk, col.b * tk
                render.DrawSprite(scratch, w.size * (1.4 - t * 0.18), w.size * (1.4 - t * 0.18), spriteCol)
            end
        end
    end
end

local function DrawShock(now)
    if not W.eruptAt then return end

    local age = now - W.eruptAt
    if age > 1.6 then
        W.eruptAt = nil
        return
    end

    local site = W.eruptSite
    if not site or not MP.Near(site, 9000) then return end

    local u = age / 1.6
    local e = 1 - (1 - u) ^ 3
    local radius = 60 + 2200 * e
    local a = 190 * (1 - u) ^ 2

    render.OverrideBlend(true, BLEND_SRC_ALPHA, BLEND_ONE, BLENDFUNC_ADD)
    RingStrip(site, radius, 24 + 46 * (1 - u), 0, TAU, 72, 255, 140, 50, a, 8)
    RingStrip(site, radius * 0.8, 8, 0, TAU, 64, 255, 210, 140, a * 0.6, 8)
    Flush(ADD)
    render.OverrideBlend(false)
end

local function DrawWorld(depth, sky)
    if depth or sky then return end
    if MP.Suppressed() then return end

    local now = CurTime()

    DrawShock(now)

    local S = MP.S
    if not S then return end

    local T = now - S.t0

    DrawWisps(now)

    if MP.Near(S.site, 6500) then
        DrawSigil(S, T, now)
    end

    if MP.Near(S.site, 12000) then
        DrawVortex(S, T, now)
    end
end

local function Atmos()
    local S = MP.S
    if not S or MP.Suppressed() then return 0, 0 end

    local T = CurTime() - S.t0

    return MP.Level(T), MP.Ramp(C.TollAt[8], C.Erupt, T)
end

local function ApplyFog(scale)
    render.FogMode(MATERIAL_FOG_LINEAR)
    render.FogStart(fog.start * scale)
    render.FogEnd(fog.stop * scale)
    render.FogMaxDensity(fog.density)
    render.FogColor(fog.r, fog.g, fog.b)
end

local function FogBlocked()
    local hooks = hook.GetTable().SetupWorldFog
    if hooks == nil then return false end

    return hooks["NUKEDEFUSAL.Atmos"] ~= nil and istable(NUKEDEFUSAL) and NUKEDEFUSAL.Atmos and (NUKEDEFUSAL.Atmos.level or 0) > 0.001
end

local function WorldFog()
    local L, late = Atmos()
    if L <= 0.001 or FogBlocked() then return end

    fog.r = (38 + 14 * late) * L
    fog.g = (14 + 4 * late) * L
    fog.b = (46 - 10 * late) * L
    fog.start = Lerp(L, 1000, 380 - 160 * late)
    fog.stop = Lerp(L, 2000, 2700 - 700 * late)
    fog.density = Lerp(L, 0.75, 0.62 + 0.2 * late)

    ApplyFog(1)

    return true
end

local function SkyboxFog(scale)
    local L = Atmos()
    if L <= 0.001 or FogBlocked() then return end

    ApplyFog(tonumber(scale) or 1 / 16)

    return true
end

local function Grade()
    local L = Atmos()
    local flash = 0

    if W.eruptAt and MP.Flashy() then
        flash = math.exp(-(CurTime() - W.eruptAt) * 3)
    end

    if L <= 0.001 and flash <= 0.001 then return end

    if MP.S and MP.Flashy() then
        flash = flash + 0.22 * math.exp(-(CurTime() - W.tollAt) * 4)
    end

    grade["$pp_colour_addr"] = 0.012 * L + 0.16 * flash
    grade["$pp_colour_addg"] = 0.06 * flash
    grade["$pp_colour_addb"] = 0.022 * L
    grade["$pp_colour_brightness"] = -0.025 * L + 0.04 * flash
    grade["$pp_colour_contrast"] = 1 + 0.08 * L
    grade["$pp_colour_colour"] = 1 - 0.2 * L
    grade["$pp_colour_mulr"] = 0.04 * L
    grade["$pp_colour_mulg"] = 0
    grade["$pp_colour_mulb"] = 0.03 * L

    DrawColorModify(grade)
end

hook.Add("MutinyPumpkin.End", "MutinyPumpkin.World", function(S, quiet)
    W.wisps = {}
    W.spawnDebt = 0

    if quiet then
        ClearPreview()
    elseif MP.PreviewState then
        MP.PreviewState.dies = math.min(MP.PreviewState.dies, CurTime() + 12)
    end
end)

hook.Add("MutinyPumpkin.Abort", "MutinyPumpkin.World", function()
    ClearPreview()
    W.eruptAt = nil
end)

hook.Add("Think", "MutinyPumpkin.World", MP.Guard("world", Think))
hook.Add("PostDrawTranslucentRenderables", "MutinyPumpkin.World", MP.Guard("draw", DrawWorld))
hook.Add("SetupWorldFog", "MutinyPumpkin.World", MP.Guard("fog", WorldFog))
hook.Add("SetupSkyboxFog", "MutinyPumpkin.World", MP.Guard("skyfog", SkyboxFog))
hook.Add("RenderScreenspaceEffects", "MutinyPumpkin.World", MP.Guard("grade", Grade))

