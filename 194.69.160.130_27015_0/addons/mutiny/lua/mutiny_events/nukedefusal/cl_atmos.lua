-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/nukedefusal/cl_atmos.lua
local N = NUKEDEFUSAL
local Cfg = N.Config
local P = Cfg.Prelude
local UI = N.UI

N.Atmos = N.Atmos or {}
local A = N.Atmos

for _, crow in ipairs(A.crows or {}) do
    if IsValid(crow.ent) then crow.ent:Remove() end
end

if A.fin then
    for _, key in ipairs({ "siren", "heart", "rumble", "whine" }) do
        if A.fin[key] then A.fin[key]:Stop() end
    end

    A.fin = nil
end

if A.emitter and A.emitter.Finish then
    A.emitter:Finish()
end

A.crows = {}
A.flashes = {}
A.missiles = {}
A.emitter = nil
A.broken = nil

local BEAM = Material("effects/lamp_beam")
local GLOW = Material("sprites/light_glow02_add")
local ASH = { "effects/fleck_ash1", "effects/fleck_ash2", "effects/fleck_ash3" }
local EMBER = "sprites/light_glow02_add"
local DUST = "particle/particle_smokegrenade"
local CHIPS = { "effects/fleck_cement1", "effects/fleck_cement2" }
local THUNDER = { "ambient/atmosphere/thunder1.wav", "ambient/atmosphere/thunder2.wav", "ambient/atmosphere/thunder3.wav", "ambient/atmosphere/thunder4.wav", "ambient/explosions/exp1.wav", "ambient/explosions/exp2.wav" }
local GROANS = { "ambient/materials/metal_stress1.wav", "ambient/materials/metal_stress2.wav", "ambient/materials/metal_stress4.wav", "ambient/materials/shipgroan1.wav", "ambient/materials/shipgroan3.wav", "ambient/materials/wood_creak3.wav" }
local RUBBLE = { "ambient/materials/rock1.wav", "ambient/materials/rock2.wav", "ambient/materials/rock3.wav", "ambient/materials/rock4.wav", "ambient/materials/rock5.wav" }
local CAWS = { "npc/crow/alert1.wav", "npc/crow/alert2.wav", "npc/crow/alert3.wav", "npc/crow/crow2.wav", "npc/crow/crow3.wav" }
local CLUNKS = { "ambient/machines/machine1_hit1.wav", "ambient/machines/machine1_hit2.wav" }
local WHOOSH = { "ambient/machines/aircraft_distant_flyby1.wav", "ambient/machines/aircraft_distant_flyby3.wav" }
local IMPACTS = { "ambient/explosions/explode_4.wav", "ambient/explosions/explode_5.wav", "ambient/explosions/explode_6.wav", "ambient/explosions/explode_7.wav", "ambient/explosions/explode_9.wav" }
local PUFF = Material("particle/particle_smokegrenade")
local PLASMA = Material("trails/plasma")
local TRAIL_LIFE = 7
local PUFF_STEP = 0.09

local E = P.ease or 0
local STRIKES = { 6, 8.5, 11, 14, 17, 20.5, 24, 27.5 }
local STRIKE = { 0.3, 1, 0.05, 0.85, 0.15, 0.6, 1 }
local UP = Vector(0, 0, 1)
local SKY = 1000
local LOCK = 5.5

local fog = { r = 0, g = 0, b = 0, start = 1000, stop = 2000, density = 0.75 }
local tint = { r = 0, g = 0, b = 0, a = 0 }
local beamCol = Color(255, 255, 255, 255)
local glowCol = Color(255, 255, 255, 255)

local function Smooth(a, b, x)
    local t = math.Clamp((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)
end

local function Pick(list)
    return list[math.random(#list)]
end

local function Dir(yaw, pitch)
    local cy, sy = math.cos(math.rad(yaw)), math.sin(math.rad(yaw))
    local cp, sp = math.cos(math.rad(pitch)), math.sin(math.rad(pitch))
    return Vector(cp * cy, cp * sy, sp)
end

local function Blocked()
    if UI.Suppressed() then return true end

    local hooks = hook.GetTable()
    local fogHooks = hooks.SetupWorldFog

    return fogHooks ~= nil and fogHooks["NUKEDEFUSAL.NuclearFog"] ~= nil
end

local function SitePos()
    if N.DefusalLocation and isvector(N.DefusalLocation.pos) then
        return N.DefusalLocation.pos
    end

    local name = N.SiteName
    if not name or name == "" then return nil end

    for _, loc in ipairs(N:GetDefusalLocations()) do
        if loc.name == name then return loc.pos end
    end

    return nil
end

A.SitePos = SitePos

local function Beams()
    if A.beams then return A.beams end

    A.beams = {}
    local seed = math.random(0, 359)

    for i = 1, #STRIKES do
        A.beams[i] = {
            yaw = seed + (i - 1) * 360 / #STRIKES + math.Rand(-14, 14),
            ph1 = math.Rand(0, 6.28),
            ph2 = math.Rand(0, 6.28),
            w1 = math.Rand(0.16, 0.26),
            w2 = math.Rand(0.11, 0.19),
            level = 0,
            aim = Vector(0, 0, 1),
            base = Vector(0, 0, 0),
            len = 1500,
        }
    end

    return A.beams
end

function A.Flash(power, yaw, pitch, hue, sounds)
    if UI.Flashy() then
        A.flashes[#A.flashes + 1] = {
            at = CurTime(),
            power = power,
            dir = Dir(yaw or math.Rand(0, 360), pitch or math.Rand(1, 7)),
            decay = math.Rand(2.2, 4),
            hue = hue or 0,
        }

        if #A.flashes > 12 then
            table.remove(A.flashes, 1)
        end
    end

    local delay = math.Rand(1.2, 4)

    timer.Simple(delay, function()
        if not Blocked() then
            UI.Play(Pick(sounds or THUNDER), math.Clamp(0.18 + 0.45 * power, 0, 0.8), math.random(62, 88))
        end
    end)
end

local function Incoming()
    local yaw = EyeAngles().y + math.Rand(-70, 70)
    return yaw, math.Rand(18, 48) * (math.random() < 0.5 and -1 or 1)
end

function A.Missile(delay, yaw, span, el0)
    if #A.missiles >= 14 then return end

    if not yaw then
        yaw, span = Incoming()
    end

    local wind = Vector(math.Rand(-1, 1), math.Rand(-1, 1), 0)
    wind:Normalize()

    A.missiles[#A.missiles + 1] = {
        born = CurTime() + (delay or 0),
        dur = math.Rand(5.5, 8),
        a = yaw,
        span = span or math.Rand(18, 48) * (math.random() < 0.5 and -1 or 1),
        el0 = el0 or math.Rand(48, 72),
        el1 = math.Rand(-4, -2),
        bend = math.Rand(-0.35, 0.35),
        seed = math.random(1, 9973),
        wind = wind * math.Rand(4, 10) + Vector(0, 0, -1.5),
    }
end

function A.Salvo(count)
    local yaw, span = Incoming()
    local el0 = math.Rand(55, 72)

    for i = 1, count do
        A.Missile((i - 1) * math.Rand(0.35, 0.8), yaw + math.Rand(-5, 5), span + math.Rand(-6, 6), el0 + math.Rand(-5, 5))
    end
end

local function MissileDir(m, t)
    local u = t ^ 1.3
    local yaw = m.a + m.span * (u + m.bend * u * (1 - u))
    return Dir(yaw, m.el0 + (m.el1 - m.el0) * u)
end

local function Hash1(n)
    local x = math.sin(n * 12.9898) * 43758.5453
    return x - math.floor(x)
end

local function UpdateMissiles(now)
    for i = #A.missiles, 1, -1 do
        local m = A.missiles[i]
        local age = now - m.born

        if age >= 0 and not m.launched then
            m.launched = true

            if not Blocked() then
                UI.Play(Pick(WHOOSH), 0.22, math.random(95, 125))
            end
        end

        if age >= m.dur * 0.72 and not m.whistled then
            m.whistled = true

            if math.random() < 0.35 and not Blocked() then
                UI.Play("weapons/mortar/mortar_shell_incomming1.wav", 0.16, math.random(70, 90))
            end
        end

        if age >= m.dur and not m.hit then
            m.hit = true
            A.Flash(math.Rand(0.75, 1.1), m.a + m.span, 1.5, 0, IMPACTS)
        end

        if age > m.dur + TRAIL_LIFE then
            table.remove(A.missiles, i)
        end
    end
end

local function Outdoors(now)
    if now < (A.nextSky or 0) then return A.outdoors, A.ceiling end

    A.nextSky = now + 0.5

    local eye = EyePos()
    local tr = util.TraceLine({ start = eye, endpos = eye + UP * 4000, mask = MASK_SOLID_BRUSHONLY })

    A.outdoors = (not tr.Hit) or tr.HitSky
    A.ceiling = (tr.Hit and not tr.HitSky and tr.HitPos.z - eye.z < 420) and tr.HitPos or nil

    return A.outdoors, A.ceiling
end

local function Emitter()
    if A.emitter and A.emitter:IsValid() then return A.emitter end

    A.emitter = ParticleEmitter(EyePos(), false)

    return A.emitter
end

function A.Thump(power, T)
    if Blocked() or not A.level or A.level <= 0 then return end

    local now = CurTime()
    local _, ceiling = Outdoors(now)
    local em = Emitter()

    if ceiling and em then
        local count = math.floor(4 + 10 * power)

        for i = 1, count do
            local pos = ceiling + Vector(math.Rand(-220, 220), math.Rand(-220, 220), -6)
            local p = em:Add(DUST, pos)

            if p then
                p:SetVelocity(Vector(math.Rand(-8, 8), math.Rand(-8, 8), math.Rand(-70, -25)))
                p:SetGravity(Vector(0, 0, -40))
                p:SetAirResistance(40)
                p:SetDieTime(math.Rand(2.2, 3.8))
                p:SetStartAlpha(math.random(40, 80))
                p:SetEndAlpha(0)
                p:SetStartSize(math.Rand(3, 7))
                p:SetEndSize(math.Rand(18, 34))
                p:SetRoll(math.Rand(0, 360))
                p:SetRollDelta(math.Rand(-0.4, 0.4))
                p:SetColor(120, 112, 100)
            end
        end

        for i = 1, math.floor(2 + 6 * power) do
            local p = em:Add(Pick(CHIPS), ceiling + Vector(math.Rand(-160, 160), math.Rand(-160, 160), -4))

            if p then
                p:SetVelocity(Vector(math.Rand(-20, 20), math.Rand(-20, 20), -math.Rand(10, 60)))
                p:SetGravity(Vector(0, 0, -500))
                p:SetDieTime(math.Rand(1.2, 2))
                p:SetStartAlpha(255)
                p:SetEndAlpha(255)
                p:SetStartSize(math.Rand(0.8, 1.8))
                p:SetEndSize(0.5)
                p:SetRoll(math.Rand(0, 360))
                p:SetRollDelta(math.Rand(-6, 6))
                p:SetColor(90, 85, 80)
                p:SetCollide(true)
                p:SetBounce(0.2)
            end
        end

        UI.Play(Pick(RUBBLE), math.Clamp(0.12 + 0.3 * power, 0, 0.5), math.random(80, 105))
    end

    if T and T > 20 and power > 0.35 and math.random() < 0.35 then
        UI.Play(Pick(GROANS), math.Clamp(0.1 + 0.25 * power, 0, 0.4), math.random(70, 95))
    end
end

local function Crow(origin, dir, speed)
    local ent = ClientsideModel("models/crow.mdl", RENDERGROUP_OPAQUE)
    if not IsValid(ent) then return end

    local seq = ent:LookupSequence("Fly01")
    if seq and seq >= 0 then ent:ResetSequence(seq) end

    ent:SetPos(origin)
    ent:SetAngles(dir:Angle())
    ent:SetModelScale(math.Rand(1, 1.25), 0)

    local vel = dir * speed + Vector(math.Rand(-40, 40), math.Rand(-40, 40), math.Rand(40, 110))
    local tr = util.TraceLine({ start = origin, endpos = origin + vel * 7, mask = MASK_SOLID_BRUSHONLY })
    local life = math.Clamp(7 * tr.Fraction, 0.5, 7)

    A.crows[#A.crows + 1] = { ent = ent, vel = vel, born = CurTime(), dies = CurTime() + life, rate = math.Rand(1.6, 2.4), off = math.random() }
end

function A.Flock(count)
    if Blocked() or #A.crows > 40 then return end

    local eye = EyePos()
    local ang = EyeAngles()
    local fwd = ang:Forward()
    fwd.z = 0
    fwd:Normalize()
    local right = Vector(-fwd.y, fwd.x, 0)

    for attempt = 1, 6 do
        local side = math.Rand(-1, 1)
        local origin = eye - fwd * math.Rand(250, 450) + right * side * 350 + UP * math.Rand(220, 420)
        local tr = util.TraceLine({ start = eye, endpos = origin, mask = MASK_SOLID_BRUSHONLY })

        if not tr.Hit then
            local heading = (fwd + right * (-side * 0.5 + math.Rand(-0.25, 0.25))):GetNormalized()

            for i = 1, count do
                local spread = Vector(math.Rand(-70, 70), math.Rand(-70, 70), math.Rand(-40, 40))
                Crow(origin + spread, heading, math.Rand(360, 480))
            end

            sound.Play(Pick(CAWS), origin, 80, math.random(90, 110), 0.9)

            timer.Simple(0.35, function()
                sound.Play(Pick(CAWS), eye + fwd * 300 + UP * 250, 75, math.random(95, 115), 0.7)
            end)

            local ply = LocalPlayer()

            if IsValid(ply) and not UI.Suppressed() then
                local flap = CreateSound(ply, "npc/crow/flap2.wav")

                if flap then
                    flap:PlayEx(0.55, math.random(90, 110))
                    timer.Simple(1.2, function() flap:FadeOut(0.3) end)
                    timer.Simple(1.6, function() flap:Stop() end)
                end
            end

            return true
        end
    end

    return false
end

local function UpdateCrows(now, dt)
    for i = #A.crows, 1, -1 do
        local c = A.crows[i]

        if not IsValid(c.ent) or now >= c.dies then
            if IsValid(c.ent) then c.ent:Remove() end
            table.remove(A.crows, i)
        else
            c.vel.z = c.vel.z + 25 * dt
            local pos = c.ent:GetPos() + c.vel * dt
            c.ent:SetPos(pos)
            c.ent:SetAngles(c.vel:Angle())
            c.ent:SetCycle((now * c.rate + c.off) % 1)
        end
    end
end

local function ClearCrows()
    for _, c in ipairs(A.crows) do
        if IsValid(c.ent) then c.ent:Remove() end
    end

    A.crows = {}
end

local QUAKES = { "ambient/atmosphere/cave_hit1.wav", "ambient/atmosphere/cave_hit3.wav", "ambient/atmosphere/cave_hit5.wav", "ambient/atmosphere/hole_hit1.wav", "ambient/atmosphere/hole_hit2.wav", "ambient/atmosphere/hole_hit4.wav" }

local function FinaleLoop(path, volume, pitch)
    local ply = LocalPlayer()
    if not IsValid(ply) then return nil end

    local patch = CreateSound(ply, path)
    if patch then patch:PlayEx(volume, pitch) end

    return patch
end

local function FinaleStop()
    local f = A.fin
    if not f then return end

    for _, key in ipairs({ "siren", "heart", "rumble", "whine" }) do
        if f[key] then f[key]:Stop() end
    end

    A.fin = nil
    A.core = 0
end

local function Finale(left, now)
    if left > 61 or left < -3 then
        FinaleStop()
        return
    end

    local f = A.fin

    if not f then
        f = { said = {} }
        A.fin = f
    end

    local function Once(key, at, fn)
        if left <= at and not f.said[key] then
            f.said[key] = true
            if left > at - 2 then fn() end
        end
    end

    Once("60", 60, function() UI.Play("npc/overwatch/cityvoice/fcitadel_1minutetosingularity.wav", 0.5, 100) end)

    if left > 30 then return end

    local k = math.Clamp(1 - left / 30, 0, 1)

    Once("30", 30, function()
        UI.Play("npc/overwatch/cityvoice/fcitadel_30sectosingularity.wav", 0.65, 100)
        surface.PlaySound("nukedefusal/countdown_start.wav")
    end)
    Once("15", 15, function() UI.Play("npc/overwatch/cityvoice/fcitadel_15sectosingularity.wav", 0.75, 100) end)
    Once("10", 10, function() UI.Play("npc/overwatch/cityvoice/fcitadel_10sectosingularity.wav", 0.85, 104) end)
    Once("windup", 8.6, function() UI.Play("ambient/levels/labs/teleport_mechanism_windup5.wav", 0.85, 100) end)

    if not f.siren then f.siren = FinaleLoop("ambient/alarms/city_siren_loop2.wav", 0.12, 100) end
    if not f.heart then f.heart = FinaleLoop("player/heartbeat1.wav", 0.25, 90) end
    if not f.rumble then f.rumble = FinaleLoop("ambient/atmosphere/city_rumble_loop1.wav", 0.2, 95) end
    if left <= 10 and not f.whine then f.whine = FinaleLoop("ambient/energy/force_field_loop1.wav", 0.08, 60) end

    local heartPitch = 90 + 70 * k

    if f.siren then f.siren:ChangeVolume(0.12 + 0.33 * k, 0.3) end
    if f.heart then
        f.heart:ChangeVolume(0.25 + 0.45 * k, 0.3)
        f.heart:ChangePitch(heartPitch, 0.3)
    end
    if f.rumble then
        f.rumble:ChangeVolume(0.2 + 0.5 * k, 0.3)
        f.rumble:ChangePitch(95 + 35 * k, 0.3)
    end
    if f.whine then
        local w = math.Clamp(1 - left / 10, 0, 1)
        f.whine:ChangeVolume(0.08 + 0.42 * w, 0.2)
        f.whine:ChangePitch(60 + 180 * w, 0.2)
    end

    if now >= (f.nextBeat or 0) then
        f.nextBeat = now + 0.72 / (heartPitch / 100)
        f.beatAt = now
    end

    if now >= (f.nextShake or 0) then
        f.nextShake = now + 0.45
        util.ScreenShake(EyePos(), 0.5 + 4.5 * k * k, 14, 0.6, 400)
    end

    if now >= (f.nextThump or 0) then
        f.nextThump = now + Lerp(k, 3.5, 0.9) * math.Rand(0.8, 1.2)
        UI.Play(Pick(QUAKES), 0.35 + 0.45 * k, math.random(65, 90))
        A.Thump(0.5 + 0.5 * k, 60)
    end

    A.core = k * k

    local pos = SitePos()

    if pos then
        local d = pos - EyePos()
        d.z = 0

        if d:LengthSqr() > 1 then
            d:Normalize()
            A.coreDir = d * 0.996 + UP * 0.087
        end
    end
end

local function Envelope(now)
    local S = N.Intro

    if S then
        local T = now - S.start
        local k

        if T < P.buildup - 3 then
            k = 0.12 * Smooth(1, E + 1, T) + 0.2 * Smooth(E * 0.5, E + 12, T) + 0.4 * Smooth(E + 12, E + 40, T) + 0.28 * Smooth(E + 40, E + 55, T)
        elseif T < P.stormAt then
            k = 0.3
        elseif T < P.revealAt then
            k = 1
        elseif T < P.armingAt then
            k = 1 - 0.35 * Smooth(P.revealAt, P.revealAt + 4, T)
        else
            k = 0.55
        end

        return "prelude", T, k
    end

    if N.Active and not N.Detonated then
        local left = (N.EndTime or now) - now
        return "live", left, 0.45 + 0.4 * Smooth(45, 10, left)
    end

    return nil
end

local function BeamPlan(mode, T, now, b, i, site)
    local strike, lit = 0, 0
    local amp, speed, jitter = 26, 1, 0
    local converge, target = 0, nil

    if mode == "prelude" then
        local on = E + STRIKES[i]
        local off = P.buildup - 3 + (i - 1) * 0.09
        local relight = P.revealAt + LOCK + (i - 1) * 0.05

        if T >= on and T < off then
            strike = T - on
            lit = 1
        elseif T >= relight then
            strike = T - relight
            lit = 0.85
        end

        if T >= E + 40 and T < off then
            amp, speed, jitter = 42, 2.6, 1
        end

        if T >= E + 35.5 and T < E + 40.2 then
            converge = Smooth(E + 35.5, E + 39, T) * (1 - Smooth(E + 39.9, E + 40.2, T))
            target = UP * 950 + Vector(math.cos(i), math.sin(i), 0) * 40
        end

        if T >= relight and site then
            converge = 0.85
            target = site
        end

        if T >= P.stormAt and T < relight then
            lit = 0
        end
    elseif mode == "live" then
        lit = 0.7
        strike = 10

        if T < 30 then
            amp, speed, jitter = 40, 2.4, 1
            lit = 0.85
        end

        if site then
            converge = T < 30 and 0.5 or 0.75
            target = site

            if T < 5 then
                converge = 1
                amp, jitter = 4, 0.3
            end
        end
    end

    if lit <= 0 then
        b.level = 0
        return
    end

    local flick = 1

    if strike < 0.7 then
        flick = STRIKE[math.min(#STRIKE, math.floor(strike / 0.1) + 1)]

        if not UI.Flashy() then flick = math.min(1, strike / 0.7) end
    end

    if not b.struck then
        b.struck = true

        if mode == "prelude" and strike < 0.5 and not Blocked() then
            UI.Play(Pick(CLUNKS), 0.3, math.random(55, 70))

            if i == 1 then
                UI.Play("ambient/atmosphere/city_skybeam1.wav", 0.3, 85)
            end
        end
    end

    local t = now
    local az = b.yaw + 180 + amp * math.sin(t * b.w1 * speed + b.ph1) + jitter * 6 * math.sin(t * 9 + i)
    local el = 58 + 16 * math.sin(t * b.w2 * speed + b.ph2) + jitter * 4 * math.sin(t * 7.3 + i * 2)

    b.base = Dir(b.yaw, -4) * SKY + Vector(0, 0, -60)

    local aim = Dir(az, el)
    local len = 1500

    if converge > 0 and target then
        local to = target - b.base
        local dist = to:Length()
        local want = to / math.max(dist, 1)
        aim = (aim * (1 - converge) + want * converge):GetNormalized()
        len = len * (1 - converge) + (dist + 120) * converge
    end

    b.aim = aim
    b.len = len
    b.level = lit * flick
end

local function SiteSky(eye)
    local pos = SitePos()
    if not pos then return nil end

    local d = pos - eye
    d.z = 0
    local dist = d:Length()
    if dist < 1 then return UP * 950 end

    d = d / dist
    local out = math.Clamp(dist / 3000, 0, 1)

    return d * (150 + 400 * out) + UP * 950
end

local function Think()
    if A.broken then return end

    local now = CurTime()
    local dt = math.min(FrameTime(), 0.1)
    local mode, T, k = Envelope(now)

    if mode then
        A.mode, A.T, A.target = mode, T, k
        A.endedAt = nil
    elseif A.mode then
        A.mode = nil
        A.endedAt = now
    end

    if mode == "live" and not Blocked() then
        Finale(T, now)
    elseif A.fin then
        FinaleStop()
    end

    local fade = 1

    if not mode then
        if not A.endedAt or now - A.endedAt > 6 then
            A.level = 0

            if #A.crows > 0 then ClearCrows() end
            if A.beams then A.beams = nil end
            if #A.missiles > 0 then A.missiles = {} end

            if A.emitter then
                A.emitter:Finish()
                A.emitter = nil
            end

            return
        end

        fade = 1 - (now - A.endedAt) / 6
        k = (A.target or 0) * fade
    end

    if Blocked() then
        A.level = 0

        if #A.crows > 0 then ClearCrows() end
        if #A.missiles > 0 then A.missiles = {} end

        return
    end

    A.level = k

    local flash, fr, fg, fb = 0, 0, 0, 0

    for i = #A.flashes, 1, -1 do
        local f = A.flashes[i]
        local age = now - f.at

        if age > 3 then
            table.remove(A.flashes, i)
        else
            local e = math.min(age / 0.05, 1) * math.exp(-age * f.decay) * f.power
            f.level = e
            flash = flash + e
            fr = fr + e * 255
            fg = fg + e * (150 - 110 * f.hue)
            fb = fb + e * (70 - 50 * f.hue)
        end
    end

    flash = math.min(flash, 1.5)
    A.flash = flash

    local r, g, b = 58 * k, 9 * k, 5 * k
    fog.r = math.Clamp(r + fr * 0.55, 0, 255)
    fog.g = math.Clamp(g + fg * 0.55, 0, 255)
    fog.b = math.Clamp(b + fb * 0.55, 0, 255)
    fog.start = 1000 - 260 * k
    fog.stop = 2000 - 180 * k
    fog.density = math.Clamp(0.75 + 0.15 * k + 0.08 * math.min(flash, 1), 0, 1)

    tint.r = math.Clamp(90 + fr * 0.6, 0, 255)
    tint.g = math.Clamp(8 + fg * 0.6, 0, 255)
    tint.b = math.Clamp(2 + fb * 0.6, 0, 255)
    tint.a = math.Clamp(125 * k + 70 * math.min(flash, 1), 0, 235)

    if mode then
        local nextAt = A.nextFlash or 0

        if mode == "prelude" then
            if T < 1 then
                A.nextFlash = now + 1.5
                A.nextMissile = now + (E > 0 and E * 0.55 or 14)
                A.missiles = {}
                A.beams = nil
                A.flocked = nil
                A.gusted = nil
            elseif now >= nextAt then
                local gap

                if T < E then
                    gap = T >= 8 and Lerp(Smooth(8, E, T), 18, 6) or 0
                elseif T < E + 9 then
                    gap = T < 2.5 and 0 or 4.5
                elseif T < E + 40 then
                    gap = Lerp(Smooth(E + 9, E + 40, T), 7, 2.6)
                elseif T < P.buildup - 3.5 then
                    gap = 1.4
                elseif T < P.stormAt then
                    gap = nil
                elseif T < P.revealAt - 1 then
                    gap = 0.8
                elseif T >= P.armingAt then
                    gap = 9
                end

                if gap and gap > 0 then
                    local power = math.Rand(0.35, 0.7) + 0.4 * Smooth(E + 30, E + 57, T)
                    if T < E then power = power * (0.4 + 0.6 * Smooth(0, E, T)) end
                    A.Flash(power, nil, nil, T >= P.stormAt and T < P.revealAt and 1 or 0)
                    A.nextFlash = now + gap * math.Rand(0.6, 1.4)
                else
                    A.nextFlash = now + 0.5
                end
            end

            if T >= math.max(4, E * 0.4) and not A.flocked then
                A.flocked = 1
                A.Flock(math.random(7, 10))
                timer.Simple(0.7, function() if A.mode == "prelude" then A.Flock(math.random(5, 8)) end end)
            elseif T >= E + 40.3 and A.flocked == 1 then
                A.flocked = 2
                A.Flock(math.random(8, 11))
            end
        elseif mode == "live" and now >= nextAt then
            A.Flash(math.Rand(0.3, 0.6) + (T < 30 and 0.3 or 0))
            A.nextFlash = now + (T < 30 and math.Rand(1.1, 2.8) or math.Rand(16, 32))
        end

        if now >= (A.nextMissile or 0) then
            local gap

            if mode == "prelude" then
                if T < E + 14 and (E <= 0 or T < E * 0.55) then
                    gap = nil
                elseif T < E + 14 then
                    A.Missile()
                    gap = Lerp(Smooth(E * 0.55, E + 14, T), 15, 7.5)
                elseif T < E + 40 then
                    A.Missile()
                    gap = Lerp(Smooth(E + 14, E + 40, T), 7.5, 3.5)
                elseif T < P.buildup - 4 then
                    A.Salvo(math.random(2, 3))
                    gap = math.Rand(2, 3.4)
                elseif T >= P.stormAt and T < P.stormAt + 1 then
                    A.Salvo(3)
                    gap = 8
                end
            elseif mode == "live" then
                if T < 30 then
                    A.Salvo(math.random(2, 4))
                    gap = math.Rand(1.6, 3)
                else
                    A.Missile()
                    gap = math.Rand(20, 40)
                end
            end

            A.nextMissile = now + (gap and gap * math.Rand(0.75, 1.25) or 0.5)
        end
    end

    local eye = EyePos()
    local site = SiteSky(eye)
    local list = Beams()

    for i, beam in ipairs(list) do
        if mode then
            BeamPlan(mode, T, now, beam, i, site)
        else
            beam.level = beam.level * fade
        end

        if beam.level <= 0 then beam.struck = nil end
    end

    UpdateCrows(now, dt)
    UpdateMissiles(now)

    local outdoors = Outdoors(now)
    local rate = 0

    if mode == "prelude" then
        rate = 45 * Smooth(E > 0 and E * 0.5 or 18, E + 50, T)
        if T >= P.buildup - 3 and T < P.stormAt then rate = 8 end
        if T >= P.stormAt and T < P.revealAt then rate = 70 end
        if T >= P.revealAt then rate = 30 end
    elseif mode == "live" then
        rate = T < 30 and 35 or 12
    else
        rate = 12 * fade
    end

    if A.emitter and A.emitter:IsValid() then
        A.emitter:SetPos(eye)
    end

    if outdoors and rate > 0 then
        A.ashDebt = (A.ashDebt or 0) + rate * dt
        local em = Emitter()

        while A.ashDebt >= 1 and em do
            A.ashDebt = A.ashDebt - 1

            local ember = math.random() < 0.14
            local pos = eye + Vector(math.Rand(-900, 900), math.Rand(-900, 900), math.Rand(120, 650))
            local p = em:Add(ember and EMBER or Pick(ASH), pos)

            if p then
                p:SetVelocity(Vector(math.Rand(20, 60), math.Rand(-15, 25), ember and math.Rand(-15, 25) or -math.Rand(35, 70)))
                p:SetGravity(Vector(0, 0, ember and -4 or -12))
                p:SetAirResistance(6)
                p:SetDieTime(math.Rand(5, 8))
                p:SetStartAlpha(ember and 255 or math.random(150, 220))
                p:SetEndAlpha(0)
                p:SetRoll(math.Rand(0, 360))
                p:SetRollDelta(math.Rand(-1.5, 1.5))

                if ember then
                    local s = math.Rand(1.4, 2.6)
                    p:SetStartSize(s)
                    p:SetEndSize(s * 0.3)
                    p:SetColor(255, math.random(90, 140), 40)
                else
                    p:SetStartSize(math.Rand(1.4, 2.8))
                    p:SetEndSize(math.Rand(1, 2))
                    p:SetColor(135, 125, 118)
                end
            end
        end
    else
        A.ashDebt = 0
    end

    if mode == "prelude" then
        for _, cue in ipairs({ E * 0.6, E + 19, E + 34, E + 49 }) do
            if T >= cue and T < cue + 0.5 and (A.gusted or 0) < cue then
                A.gusted = cue
                UI.Play("ambient/wind/windgust_strong.wav", 0.18 + 0.004 * T, math.random(85, 100))
            end
        end
    end
end

local function Guard(fn)
    return function(...)
        if A.broken then return end

        local ok, a, b = pcall(fn, ...)

        if not ok then
            A.broken = tostring(a)
            ErrorNoHalt("[NukeDefusal] atmosphere: " .. A.broken .. "\n")
            ClearCrows()
            FinaleStop()
            return
        end

        return a, b
    end
end

local function Active()
    return (A.level or 0) > 0.001 and not A.broken and not Blocked()
end

local function ApplyFog(scale)
    render.FogMode(MATERIAL_FOG_LINEAR)
    render.FogStart(fog.start * scale)
    render.FogEnd(fog.stop * scale)
    render.FogMaxDensity(fog.density)
    render.FogColor(fog.r, fog.g, fog.b)
end

local function WorldFog()
    if not Active() then return end

    ApplyFog(1)

    return true
end

local function SkyboxFog(scale)
    if not Active() then return end

    ApplyFog(tonumber(scale) or 1 / 16)

    return true
end

local puffCol = Color(255, 255, 255, 255)
local hotCol = Color(255, 170, 80, 255)

local function DrawTrails(now)
    local shade = 1 - 0.3 * math.min(A.level or 0, 1)

    render.SetMaterial(PUFF)

    for _, m in ipairs(A.missiles) do
        local age = now - m.born

        if age > 0 then
            local first = math.max(0, math.ceil((age - TRAIL_LIFE) / PUFF_STEP))
            local last = math.floor(math.min(age, m.dur) / PUFF_STEP)

            for k = first, last do
                local tk = k * PUFF_STEP
                local pAge = age - tk
                local life = pAge / TRAIL_LIFE

                if life >= 0 and life < 1 then
                    local h1, h2, h3 = Hash1(m.seed + k), Hash1(m.seed + k * 3.7), Hash1(m.seed + k * 7.3)
                    local spread = 3 + 26 * life
                    local pos = MissileDir(m, tk / m.dur) * SKY + m.wind * pAge + Vector(h1 - 0.5, h2 - 0.5, h3 - 0.5) * spread
                    local size = (16 + 80 * math.sqrt(life)) * (0.8 + 0.4 * h1)
                    local hot = math.Clamp(1 - pAge / 0.6, 0, 1)

                    puffCol.r = (205 + 50 * hot) * shade
                    puffCol.g = (198 - 28 * hot) * shade
                    puffCol.b = (192 - 92 * hot) * shade
                    puffCol.a = 175 * math.Clamp(pAge / 0.15, 0, 1) * (1 - life) ^ 1.6
                    render.DrawSprite(pos, size, size * (0.8 + 0.4 * h2), puffCol)
                end
            end
        end
    end
end

local function DrawHeads(now)
    for _, m in ipairs(A.missiles) do
        local age = now - m.born

        if age > 0 and age < m.dur then
            local t = age / m.dur
            local head = MissileDir(m, t) * SKY
            local flick = 0.8 + 0.2 * math.sin(now * 41 + m.seed)
            local heat = 0.8 + 0.5 * t

            render.SetMaterial(PLASMA)
            hotCol.r, hotCol.g, hotCol.b = 255, 140 * flick, 50 * flick
            render.DrawBeam(MissileDir(m, math.max(0, t - 0.03)) * SKY, head, 15 * heat, 0, 1, hotCol)
            hotCol.r, hotCol.g, hotCol.b = 255, 235, 205
            render.DrawBeam(MissileDir(m, math.max(0, t - 0.012)) * SKY, head, 5 * heat, 0, 1, hotCol)

            render.SetMaterial(GLOW)
            glowCol.r, glowCol.g, glowCol.b, glowCol.a = 255 * flick, 115 * flick, 35 * flick, 255
            render.DrawSprite(head, 125 * heat, 125 * heat, glowCol)
            glowCol.r, glowCol.g, glowCol.b = 255, 246, 228
            render.DrawSprite(head, 30 * heat * flick, 30 * heat * flick, glowCol)
        end
    end
end

local function DrawMissiles()
    local now = CurTime()

    DrawTrails(now)
    DrawHeads(now)
end

local function SkyPass()
    if not Active() then return end

    local w, h = ScrW(), ScrH()

    render.OverrideDepthEnable(true, false)

    cam.Start2D()
        surface.SetDrawColor(tint.r, tint.g, tint.b, tint.a)
        surface.DrawRect(0, 0, w, h)
    cam.End2D()

    cam.Start3D(vector_origin, EyeAngles())
        render.SetMaterial(GLOW)

        for _, f in ipairs(A.flashes) do
            local e = math.min(f.level or 0, 1.2)

            if e > 0.01 then
                local pos = f.dir * SKY
                glowCol.r, glowCol.g, glowCol.b, glowCol.a = 255 * math.min(e, 1), (170 - 120 * f.hue) * math.min(e, 1), (90 - 70 * f.hue) * math.min(e, 1), 255
                render.DrawSprite(pos, 1100 * e, 520 * e, glowCol)
                glowCol.r, glowCol.g, glowCol.b = 255 * math.min(e, 1), (225 - 100 * f.hue) * math.min(e, 1), (190 - 120 * f.hue) * math.min(e, 1)
                render.DrawSprite(pos + UP * 10, 260 * e, 170 * e, glowCol)
            end
        end

        render.SetMaterial(BEAM)

        for _, b in ipairs(A.beams or {}) do
            local lv = b.level or 0

            if lv > 0.01 then
                local tip = b.base + b.aim * b.len
                local red = A.mode == "live" and A.T and A.T < 30 and 0.45 or 0
                beamCol.r = 255 * 0.7 * lv
                beamCol.g = (236 - 120 * red) * 0.7 * lv
                beamCol.b = (205 - 130 * red) * 0.7 * lv
                beamCol.a = 255
                render.DrawBeam(b.base, tip, 280, 0, 1, beamCol)
                beamCol.r, beamCol.g, beamCol.b = beamCol.r * 0.4, beamCol.g * 0.4, beamCol.b * 0.4
                render.DrawBeam(b.base, b.base + b.aim * b.len * 1.1, 700, 0, 1, beamCol)
                glowCol.r, glowCol.g, glowCol.b, glowCol.a = 255 * lv * 0.7, 230 * lv * 0.7, 200 * lv * 0.7, 255
                render.SetMaterial(GLOW)
                render.DrawSprite(b.base + UP * 8, 110, 70, glowCol)
                render.SetMaterial(BEAM)
            end
        end

        if A.mode == "live" and (A.core or 0) > 0.01 and A.coreDir then
            local c = A.core
            local pos = A.coreDir * SKY

            render.SetMaterial(GLOW)
            glowCol.r, glowCol.g, glowCol.b, glowCol.a = 255 * c, 190 * c, 120 * c, 255
            render.DrawSprite(pos, 800 + 2600 * c, 420 + 1400 * c, glowCol)
            glowCol.r, glowCol.g, glowCol.b = 255 * c, 245 * c, 225 * c
            render.DrawSprite(pos, 140 + 520 * c, 140 + 520 * c, glowCol)
        end

        DrawMissiles()
    cam.End3D()

    render.OverrideDepthEnable(false, false)
end

hook.Add("Think", "NUKEDEFUSAL.Atmos", Guard(Think))
hook.Add("SetupWorldFog", "NUKEDEFUSAL.Atmos", Guard(WorldFog))
hook.Add("SetupSkyboxFog", "NUKEDEFUSAL.Atmos", Guard(SkyboxFog))
hook.Add("PostDraw2DSkyBox", "NUKEDEFUSAL.Atmos", Guard(SkyPass))

local finaleGrade = {}

local function FinaleGrade()
    local f = A.fin
    if not f or A.mode ~= "live" or (A.T or 99) > 30 or Blocked() then return end

    local k = math.Clamp(1 - A.T / 30, 0, 1)
    local pulse = UI.Flashy() and math.exp(-(CurTime() - (f.beatAt or 0)) * 7) or 0

    finaleGrade["$pp_colour_addr"] = (0.02 + 0.05 * pulse) * k
    finaleGrade["$pp_colour_addg"] = 0
    finaleGrade["$pp_colour_addb"] = 0
    finaleGrade["$pp_colour_brightness"] = -0.04 * k + 0.03 * pulse * k
    finaleGrade["$pp_colour_contrast"] = 1 + 0.18 * k
    finaleGrade["$pp_colour_colour"] = 1 - 0.35 * k
    finaleGrade["$pp_colour_mulr"] = 0.12 * k
    finaleGrade["$pp_colour_mulg"] = 0
    finaleGrade["$pp_colour_mulb"] = 0

    DrawColorModify(finaleGrade)
end

hook.Add("RenderScreenspaceEffects", "NUKEDEFUSAL.Finale", Guard(FinaleGrade))

