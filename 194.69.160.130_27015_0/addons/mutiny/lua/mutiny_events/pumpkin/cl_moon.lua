-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/pumpkin/cl_moon.lua
local MP = MutinyPumpkin
local C = MP.Config

MP.Moon = MP.Moon or {}

local M = MP.Moon

M.bats = {}
M.fires = {}
M.drips = {}
M.vis = 0
M.yaw = nil
M.flare = 0
M.dim = 0
M.phase = 1
M.target = nil
M.nextScan = 0

local FLAT, ADD, GLOW, ELECTRIC = MP.FLAT, MP.ADD, MP.GLOW, MP.ELECTRIC
local CLOUD = Material("particle/particle_smokegrenade")
local SKY = 1000
local TAU = math.pi * 2
local UP = Vector(0, 0, 1)
local SEGS = 28

local cosT, sinT = {}, {}
for k = 0, SEGS do
    cosT[k] = math.cos(k / SEGS * TAU)
    sinT[k] = math.sin(k / SEGS * TAU)
end

local MARIA = {
    { x = -0.34, y = 0.3, r = 0.27, seed = 1 },
    { x = 0.2, y = 0.06, r = 0.31, seed = 2 },
    { x = 0.04, y = -0.44, r = 0.19, seed = 3 },
    { x = -0.5, y = -0.2, r = 0.14, seed = 4 },
}

local RIBS = { -0.68, -0.27, 0.27, 0.68 }

local PALE = { c = { 238, 236, 222 }, e = { 190, 186, 172 } }
local ORANGE = { c = { 255, 198, 112 }, e = { 226, 104, 30 } }
local GOURD = { c = { 238, 136, 42 }, e = { 158, 56, 10 } }
local BLOODY = { c = { 226, 74, 32 }, e = { 120, 16, 8 } }

local FIRE = {
    normal = { o = { 255, 104, 16 }, i = { 255, 216, 112 } },
    hot = { o = { 255, 136, 30 }, i = { 255, 242, 176 } },
    blood = { o = { 226, 30, 10 }, i = { 255, 118, 50 } },
    heal = { o = { 70, 160, 255 }, i = { 210, 246, 255 } },
}

local HOLE = { 40, 12, 4 }

local cx, cy, cz, rx, ry, rz, ux, uy, uz = 0, 0, 0, 0, 0, 0, 0, 0, 0
local spriteCol = MP.SpriteCol
local V3, Flush = MP.V3, MP.Flush

local function Frame(c, r, u, R)
    cx, cy, cz = c.x, c.y, c.z
    rx, ry, rz = r.x * R, r.y * R, r.z * R
    ux, uy, uz = u.x * R, u.y * R, u.z * R
end

local function V(x, y, r, g, b, a)
    V3(cx + rx * x + ux * y, cy + ry * x + uy * y, cz + rz * x + uz * y, r, g, b, a)
end

local function P(x, y)
    return Vector(cx + rx * x + ux * y, cy + ry * x + uy * y, cz + rz * x + uz * y)
end

local function Lerp3(a, b, k)
    return a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k
end

local function Palette(k1, k2, k3)
    local cr, cg, cb = Lerp3(PALE.c, ORANGE.c, k1)
    local er, eg, eb = Lerp3(PALE.e, ORANGE.e, k1)

    cr, cg, cb = cr + (GOURD.c[1] - cr) * k2, cg + (GOURD.c[2] - cg) * k2, cb + (GOURD.c[3] - cb) * k2
    er, eg, eb = er + (GOURD.e[1] - er) * k2, eg + (GOURD.e[2] - eg) * k2, eb + (GOURD.e[3] - eb) * k2

    cr, cg, cb = cr + (BLOODY.c[1] - cr) * k3, cg + (BLOODY.c[2] - cg) * k3, cb + (BLOODY.c[3] - cb) * k3
    er, eg, eb = er + (BLOODY.e[1] - er) * k3, eg + (BLOODY.e[2] - eg) * k3, eb + (BLOODY.e[3] - eb) * k3

    return cr, cg, cb, er, eg, eb
end

local function Disc(cr, cg, cb, er, eg, eb, a)
    local mid = 0.62
    local mr, mg, mb = cr + (er - cr) * 0.3, cg + (eg - cg) * 0.3, cb + (eb - cb) * 0.3

    for k = 0, SEGS - 1 do
        local c0, s0, c1, s1 = cosT[k], sinT[k], cosT[k + 1], sinT[k + 1]

        V(0, 0, cr, cg, cb, a)
        V(c0 * mid, s0 * mid, mr, mg, mb, a)
        V(c1 * mid, s1 * mid, mr, mg, mb, a)

        V(c0 * mid, s0 * mid, mr, mg, mb, a)
        V(c0, s0, er, eg, eb, a)
        V(c1, s1, er, eg, eb, a)

        V(c0 * mid, s0 * mid, mr, mg, mb, a)
        V(c1, s1, er, eg, eb, a)
        V(c1 * mid, s1 * mid, mr, mg, mb, a)
    end
end

local function Maria(cr, cg, cb, a)
    if a <= 1 then return end

    local r, g, b = cr * 0.7, cg * 0.68, cb * 0.66

    for _, m in ipairs(MARIA) do
        for k = 0, 9 do
            local a0, a1 = k / 10 * TAU, (k + 1) / 10 * TAU
            local w0 = m.r * (1 + 0.22 * math.sin(3 * a0 + m.seed * 1.7))
            local w1 = m.r * (1 + 0.22 * math.sin(3 * a1 + m.seed * 1.7))

            V(m.x, m.y, r, g, b, a)
            V(m.x + math.cos(a0) * w0, m.y + math.sin(a0) * w0, r, g, b, 0)
            V(m.x + math.cos(a1) * w1, m.y + math.sin(a1) * w1, r, g, b, 0)
        end
    end
end

local function Ribs(er, eg, eb, a)
    if a <= 1 then return end

    local r, g, b = er * 0.62, eg * 0.5, eb * 0.4
    local half = 0.03
    local steps = 12

    for _, x0 in ipairs(RIBS) do
        for k = 0, steps - 1 do
            local y0 = -0.96 + 1.92 * k / steps
            local y1 = -0.96 + 1.92 * (k + 1) / steps
            local x1a = x0 * math.sqrt(1 - y0 * y0)
            local x1b = x0 * math.sqrt(1 - y1 * y1)
            local w0 = half * math.sqrt(1 - y0 * y0) + 0.004
            local w1 = half * math.sqrt(1 - y1 * y1) + 0.004

            V(x1a - w0, y0, r, g, b, a)
            V(x1a + w0, y0, r, g, b, a)
            V(x1b + w1, y1, r, g, b, a)

            V(x1a - w0, y0, r, g, b, a)
            V(x1b + w1, y1, r, g, b, a)
            V(x1b - w1, y1, r, g, b, a)
        end
    end
end

local function Stem(a)
    if a <= 1 then return end

    local r, g, b = 62, 70, 28

    V(-0.09, 0.9, r, g, b, a)
    V(0.08, 0.9, r, g, b, a)
    V(0.14, 1.12, r * 0.8, g * 0.8, b * 0.8, a)

    V(-0.09, 0.9, r, g, b, a)
    V(0.14, 1.12, r * 0.8, g * 0.8, b * 0.8, a)
    V(0.02, 1.16, r * 0.8, g * 0.8, b * 0.8, a)

    V(0.02, 1.16, r * 0.8, g * 0.8, b * 0.8, a)
    V(0.14, 1.12, r * 0.8, g * 0.8, b * 0.8, a)
    V(0.2, 1.22, r * 0.7, g * 0.7, b * 0.7, a)
end

local function FireColor(style, carve, flick, inner)
    local f = FIRE[style] or FIRE.normal
    local col = inner and f.i or f.o
    local k = MP.Smooth(0.3, 1, carve)
    local boost = flick * (1 + M.flare * 0.6)

    return (HOLE[1] + (col[1] - HOLE[1]) * k) * boost, (HOLE[2] + (col[2] - HOLE[2]) * k) * boost, (HOLE[3] + (col[3] - HOLE[3]) * k) * boost
end

local function Eye(side, carve, style, flick, vis)
    if carve <= 0 then return end

    local a = 255 * MP.Smooth(0, 0.35, carve) * vis
    local ir, ig, ib = FireColor(style, carve, flick, true)
    local orr, og, ob = FireColor(style, carve, flick, false)

    V(side * 0.56, 0.1, ir, ig, ib, a)
    V(side * 0.15, 0.1, ir, ig, ib, a)
    V(side * 0.38, 0.47, orr, og, ob, a)
end

local function MouthEdge(x, open)
    local n = x / 0.64
    local upper = -0.12 - 0.2 * (1 - n * n)
    local depth = 0.3 * open * (1 - n * n) ^ 0.8

    for _, t in ipairs({ -0.21, 0.21 }) do
        local d = math.abs(x - t)
        if d < 0.07 then
            upper = upper - 0.1 * MP.Smooth(0.07, 0.035, d)
        end
    end

    local lower = upper - depth
    local tooth = math.abs(x)
    if tooth < 0.075 then
        lower = lower + 0.09 * MP.Smooth(0.075, 0.04, tooth) * open
    end

    if lower > upper - 0.004 then lower = upper - 0.004 end

    return upper, lower
end

local function Mouth(carve, style, flick, vis, open)
    if carve <= 0 then return end

    local a = 255 * MP.Smooth(0, 0.35, carve) * vis
    local ir, ig, ib = FireColor(style, carve, flick, true)
    local orr, og, ob = FireColor(style, carve, flick, false)
    local steps = 40
    local reveal = MP.Smooth(0, 0.5, carve)
    local span = 0.64 * reveal

    for k = 0, steps - 1 do
        local x0 = -span + 2 * span * k / steps
        local x1 = -span + 2 * span * (k + 1) / steps
        local u0, l0 = MouthEdge(x0, open)
        local u1, l1 = MouthEdge(x1, open)

        V(x0, u0, orr, og, ob, a)
        V(x1, u1, orr, og, ob, a)
        V(x1, l1, ir, ig, ib, a)

        V(x0, u0, orr, og, ob, a)
        V(x1, l1, ir, ig, ib, a)
        V(x0, l0, ir, ig, ib, a)
    end
end

local function Drips(now, vis, style, flick, open)
    local k = (M.drip or 0) * vis
    if k <= 0.01 then return end

    while #M.drips < 7 do
        M.drips[#M.drips + 1] = { x = math.Rand(-0.46, 0.46), born = now + math.Rand(0, 2.5), acc = math.Rand(0.05, 0.12), w = math.Rand(0.02, 0.042) }
    end

    local fire = FIRE[style] or FIRE.normal
    local a = 255 * k * flick
    local heads = {}

    for _, d in ipairs(M.drips) do
        local age = now - d.born

        if age > 0 then
            local _, lower = MouthEdge(d.x, open)
            local y0 = lower + 0.01
            local fall = 0.5 * d.acc * age * age + 0.03 * age
            local head = y0 - fall

            if head < -4.4 then
                d.born = now + math.Rand(0.2, 1.8)
                d.x = math.Rand(-0.46, 0.46)
            else
                local top = math.min(y0, head + math.min(fall, 0.9))
                local wh = d.w * (0.6 + 0.4 * math.min(fall * 4, 1))
                local wt = d.w * 0.25

                V(d.x - wt, top, fire.o[1], fire.o[2], fire.o[3], 0)
                V(d.x + wt, top, fire.o[1], fire.o[2], fire.o[3], 0)
                V(d.x + wh, head, fire.i[1], fire.i[2], fire.i[3], a)

                V(d.x - wt, top, fire.o[1], fire.o[2], fire.o[3], 0)
                V(d.x + wh, head, fire.i[1], fire.i[2], fire.i[3], a)
                V(d.x - wh, head, fire.i[1], fire.i[2], fire.i[3], a)

                V(d.x - wh, head, fire.i[1], fire.i[2], fire.i[3], a)
                V(d.x + wh, head, fire.i[1], fire.i[2], fire.i[3], a)
                V(d.x, head - wh * 2.2, 255, 240, 200, a)

                heads[#heads + 1] = { d.x, head }
            end
        end
    end

    return heads, k
end

local function Nose(carve, style, flick, vis)
    if carve <= 0 then return end

    local a = 255 * MP.Smooth(0, 0.35, carve) * vis
    local ir, ig, ib = FireColor(style, carve, flick, true)
    local orr, og, ob = FireColor(style, carve, flick, false)

    V(-0.08, -0.04, ir, ig, ib, a)
    V(0.08, -0.04, ir, ig, ib, a)
    V(0, 0.1, orr, og, ob, a)
end

local function Bat(x, y, s, f, a)
    local r, g, b = 22, 12, 20

    V(x, y + 0.22 * s, r, g, b, a)
    V(x + 0.1 * s, y, r, g, b, a)
    V(x, y - 0.3 * s, r, g, b, a)

    V(x, y + 0.22 * s, r, g, b, a)
    V(x, y - 0.3 * s, r, g, b, a)
    V(x - 0.1 * s, y, r, g, b, a)

    for _, side in ipairs({ 1, -1 }) do
        local sx, sy = x + side * 0.06 * s, y + 0.08 * s
        local tx, ty = x + side * s, y + (0.35 + 0.55 * f) * s
        local ax, ay = x + side * 0.72 * s, y + (-0.05 + 0.3 * f) * s
        local bx, by = x + side * 0.4 * s, y + (-0.02 + 0.12 * f) * s

        V(sx, sy, r, g, b, a)
        V(tx, ty, r, g, b, a)
        V(ax, ay, r, g, b, a)

        V(sx, sy, r, g, b, a)
        V(ax, ay, r, g, b, a)
        V(bx, by, r, g, b, a)

        V(sx, sy, r, g, b, a)
        V(bx, by, r, g, b, a)
        V(x + side * 0.06 * s, y - 0.12 * s, r, g, b, a)
    end
end

function MP.Bats(count)
    local flock = {
        born = CurTime(),
        dur = math.Rand(5, 6.5),
        dir = math.random() < 0.5 and 1 or -1,
        y0 = math.Rand(-0.3, 0.75),
        members = {},
    }

    for i = 1, count do
        flock.members[i] = { dx = math.Rand(-0.75, 0.75), dy = math.Rand(-0.35, 0.35), s = math.Rand(0.075, 0.125), ph = math.Rand(0, TAU), rate = math.Rand(15, 21) }
    end

    M.bats[#M.bats + 1] = flock
end

local function DrawBats(now, vis)
    for i = #M.bats, 1, -1 do
        local flock = M.bats[i]
        local age = now - flock.born

        if age > flock.dur then
            table.remove(M.bats, i)
        else
            local u = age / flock.dur
            local fade = MP.Smooth(0, 0.08, u) * (1 - MP.Smooth(0.92, 1, u))

            for _, b in ipairs(flock.members) do
                local x = flock.dir * (-3.4 + 6.8 * u) + b.dx
                local y = flock.y0 + b.dy + 0.07 * math.sin(age * 2.3 + b.ph)
                Bat(x, y, b.s, math.sin(now * b.rate + b.ph), 235 * vis * fade)
            end
        end
    end
end

local function ApproachAngle(cur, target, step)
    local diff = math.NormalizeAngle(target - cur)
    if math.abs(diff) <= step then return target end
    return cur + (diff > 0 and step or -step)
end

local moonBosses = {}

hook.Add("OnEntityCreated", "MutinyPumpkin.MoonTrack", function(ent)
    if IsValid(ent) and ent:GetClass() == "zpn_boss" then moonBosses[ent] = true end
end)
hook.Add("EntityRemoved", "MutinyPumpkin.MoonTrack", function(ent)
    moonBosses[ent] = nil
end)
for _, ent in ipairs(ents.FindByClass("zpn_boss")) do
    moonBosses[ent] = true
end

local function Scan(now)
    if now < M.nextScan then return M.target end

    M.nextScan = now + 0.5
    M.target = nil

    local eye = EyePos()
    local best

    for ent in pairs(moonBosses) do
        if not IsValid(ent) then
            moonBosses[ent] = nil
        elseif not ent:GetNoDraw() then
            local d = ent:GetPos():DistToSqr(eye)

            if best == nil or d < best then
                best = d
                M.target = ent
            end
        end
    end

    if not M.target and IsValid(MP.PreviewBoss) then
        M.target = MP.PreviewBoss
    end

    return M.target
end

local function Approach(cur, target, up, down, dt)
    if target > cur then return math.min(cur + up * dt, target) end
    return math.max(cur - down * dt, target)
end

function MP.MoonFlare(power)
    M.flare = math.max(M.flare, power or 1)
end

local function Update()
    local now = CurTime()
    local dt = math.min(FrameTime(), 0.1)
    local S = MP.S
    local T = S and now - S.t0 or nil
    local site, want

    M.flare = math.max(M.flare - dt * 1.4, 0)

    if S then
        site = S.site
        want = MP.Smooth(C.MoonFrom - 2, C.MoonFrom + 4, T)
        M.el = Lerp(MP.Smooth(C.MoonFrom, C.MoonTo, T), -7, 25)
        M.R = Lerp(MP.Smooth(C.MoonFrom, C.MoonTo, T), 125, 100)
        M.orange = MP.Smooth(C.MoonFrom + 4, C.MoonTo - 6, T)
        M.gourd = MP.Smooth(C.TollAt[2], C.TollAt[5], T)
        M.drip = T >= C.TollAt[10] and math.min((T - C.TollAt[10]) / 2, 1) or 0
        M.face1 = MP.Ramp(C.Carve[1], C.Carve[1] + 1.4, T)
        M.face2 = MP.Ramp(C.Carve[2], C.Carve[2] + 1.4, T)
        M.face3 = MP.Ramp(C.Carve[3], C.Carve[3] + 1.4, T)
        M.open = 1 + (T >= C.Erupt and (0.18 + 0.6 * math.exp(-(T - C.Erupt) * 1.1)) or 0)
        M.style = "normal"
        M.blood = 0
        M.dim = 0
        M.fight = 0

        if T >= C.Erupt and not S.moonFlared then
            S.moonFlared = true
            M.flare = 1.4
        end
    else
        local boss = Scan(now)

        if IsValid(boss) then
            site = boss:GetPos()
            M.el = Approach(M.el or 25, 25, 3, 3, dt)
            M.R = 100
            M.orange, M.gourd = 1, 1
            M.face1, M.face2, M.face3 = 1, 1, 1
            M.open = Approach(M.open or 1.18, 1.18, 1, 1, dt)
            M.fight = 1

            local state = boss.GetActionState and boss:GetActionState() or 0
            local phase = boss.GetPhase and boss:GetPhase() or 1

            if phase > M.phase then
                M.flare = 1.2
            end

            M.phase = phase
            M.style = state == 3 and "heal" or phase >= 3 and "blood" or phase == 2 and "hot" or "normal"
            M.blood = Approach(M.blood or 0, phase >= 3 and 1 or 0, 0.4, 0.4, dt)
            M.drip = Approach(M.drip or 0, phase >= 3 and state ~= 4 and 1 or 0, 0.5, 0.5, dt)

            if state == 4 then
                M.dim = Approach(M.dim, 1, 0.2, 1, dt)
                want = 1 - MP.Smooth(0.4, 1, M.dim)
            else
                M.dim = Approach(M.dim, 0, 1, 1, dt)
                want = 1
            end
        else
            want = 0
            M.phase = 1
            M.drip = 0
        end
    end

    M.vis = Approach(M.vis, want or 0, 0.35, 0.22, dt)

    local world = MP.World
    M.pulse = world and world.tollAt and math.exp(-(now - world.tollAt) * 2.5) or 0

    if S and T < C.MoonTo + 6 and not MP.Suppressed() then
        if now >= (M.nextFire or 0) then
            M.nextFire = now + math.Rand(2, 4.4)

            if T > 4 then
                M.fires[#M.fires + 1] = { at = now, yaw = (M.yaw or 0) + math.Rand(40, 320), el = math.Rand(2, 9), green = math.random() < 0.6, seed = math.random(1, 999), w = math.Rand(450, 800) }

                if math.random() < 0.55 then
                    local delay = math.Rand(1.2, 2.4)
                    timer.Simple(delay, function()
                        if MP.S then MP.Play("ambient/atmosphere/thunder" .. math.random(1, 4) .. ".wav", 0.16, math.random(52, 62)) end
                    end)
                end
            end
        end
    end

    for i = #M.fires, 1, -1 do
        if now - M.fires[i].at > 0.9 then table.remove(M.fires, i) end
    end

    if site then
        local d = site - EyePos()
        local yaw = math.deg(math.atan2(d.y, d.x))

        if M.yaw == nil or M.vis < 0.01 then
            M.yaw = yaw
        elseif d.x * d.x + d.y * d.y > 700 * 700 then
            M.yaw = ApproachAngle(M.yaw, yaw, 40 * dt)
        end
    end
end

local function Dir(yaw, pitch)
    local cyw, syw = math.cos(math.rad(yaw)), math.sin(math.rad(yaw))
    local cp, sp = math.cos(math.rad(pitch)), math.sin(math.rad(pitch))
    return Vector(cp * cyw, cp * syw, sp)
end

local function DrawMoon()
    local vis = M.vis
    if vis < 0.005 or not M.yaw then return end

    local now = CurTime()
    local R = M.R or 100
    local f = Dir(M.yaw, M.el or 21)
    local r = f:Cross(UP)
    r:Normalize()
    local u = r:Cross(f)
    local c = f * SKY
    local S = MP.S
    local level = S and MP.Level(now - S.t0) or 0
    local flick = 0.82 + 0.18 * MP.Noise(3, now * (M.style == "hot" and 9 or 6)) * (1 - M.dim)
    local light = 1 - M.dim
    local cr, cg, cb, er, eg, eb = Palette(M.orange or 0, M.gourd or 0, M.blood or 0)
    local haze = (0.45 + 0.55 * (M.orange or 0)) * vis * (1 + 0.7 * (M.pulse or 0))

    render.SetMaterial(GLOW)
    spriteCol.r, spriteCol.g, spriteCol.b, spriteCol.a = math.min(er * 0.55 * haze, 255), math.min(eg * 0.4 * haze, 255), math.min(eb * 0.3 * haze, 255), 255
    render.DrawSprite(c, R * 11, R * 11, spriteCol)
    spriteCol.r, spriteCol.g, spriteCol.b = math.min(cr * 0.6 * haze, 255), math.min(cg * 0.5 * haze, 255), math.min(cb * 0.35 * haze, 255)
    render.DrawSprite(c, R * 4.4, R * 4.4, spriteCol)

    Frame(c, r, u, R)

    local a = 255 * vis
    Disc(cr, cg, cb, er, eg, eb, a)
    Maria(cr, cg, cb, 150 * vis * (1 - (M.gourd or 0)))
    Ribs(er, eg, eb, 150 * vis * (M.gourd or 0))
    Stem(255 * vis * MP.Smooth(0.3, 1, M.gourd or 0))

    local style = M.style or "normal"
    local fl = flick * light

    Eye(-1, M.face1 or 0, style, fl, vis)
    Eye(1, M.face2 or 0, style, fl, vis)
    Nose(M.face3 or 0, style, fl, vis)
    Mouth(M.face3 or 0, style, fl, vis, M.open or 1)
    Flush(FLAT)

    local heads, dripK = Drips(now, vis, style, fl, M.open or 1)
    Flush(ADD)

    if heads and #heads > 0 then
        local fire = FIRE[style] or FIRE.normal
        render.SetMaterial(GLOW)

        for _, h in ipairs(heads) do
            spriteCol.r, spriteCol.g, spriteCol.b, spriteCol.a = fire.o[1] * dripK, fire.o[2] * dripK, fire.o[3] * dripK, 255
            render.DrawSprite(P(h[1], h[2]), R * 0.32, R * 0.32, spriteCol)
        end
    end

    if #M.bats > 0 then
        DrawBats(now, vis)
        Flush(FLAT)
    end

    render.SetMaterial(CLOUD)

    for k = 1, 3 do
        local speed = 0.035 + 0.012 * k
        local x = (now * speed + k * 1.37) % 5 - 2.5
        local y = 0.5 - 0.5 * k + 0.1 * math.sin(now * 0.1 + k)
        spriteCol.r, spriteCol.g, spriteCol.b, spriteCol.a = 34, 18, 40, 150 * vis * (0.35 + 0.65 * level)
        render.DrawSprite(c + r * (x * R) + u * (y * R), R * 3.2, R * 0.6, spriteCol)
    end

    local swirl = 0

    if S then
        local T = now - S.t0
        swirl = MP.Ramp(C.TollAt[8], C.TollAt[11], T) * (1 - MP.Smooth(C.Erupt, C.Erupt + 5, T))
    elseif (M.fight or 0) > 0 then
        swirl = 0.6 * (M.blood or 0)
    end

    if swirl > 0.01 then
        render.SetMaterial(GLOW)

        for k = 1, 8 do
            local ang = k / 8 * TAU - now * (0.2 + 0.4 * swirl)
            local rad = 1.35 + 0.25 * MP.Hash(k, 11)
            spriteCol.r, spriteCol.g, spriteCol.b, spriteCol.a = 255 * 0.3 * swirl * vis, 110 * 0.3 * swirl * vis, 30 * 0.3 * swirl * vis, 255
            render.DrawSprite(P(math.cos(ang) * rad, math.sin(ang) * rad * 0.85), R * 1.6, R * 0.8, spriteCol)
        end

        render.SetMaterial(CLOUD)

        for k = 1, 16 do
            local frac = MP.Hash(k, 5)
            local ang = k / 16 * TAU + now * (0.12 + 0.45 * swirl) * (1 + frac * 0.4)
            local rad = (1.5 + 1.8 * frac) * (1 - 0.25 * swirl)
            spriteCol.r, spriteCol.g, spriteCol.b, spriteCol.a = 30, 14, 36, 185 * swirl * vis
            render.DrawSprite(P(math.cos(ang) * rad, math.sin(ang) * rad * 0.8), R * (1.3 + frac), R * (0.55 + 0.3 * frac), spriteCol)
        end
    end

    local fire = FIRE[style] or FIRE.normal
    local glow = vis * fl

    render.SetMaterial(GLOW)

    local function Bloom(x, y, w, h, carve)
        local k = MP.Smooth(0.3, 1, carve) * glow * (1 + M.flare)
        if k <= 0.01 then return end

        spriteCol.r, spriteCol.g, spriteCol.b, spriteCol.a = math.min(fire.o[1] * k, 255), math.min(fire.o[2] * k, 255), math.min(fire.o[3] * k, 255), 255
        render.DrawSprite(P(x, y), w * R, h * R, spriteCol)
    end

    Bloom(-0.36, 0.24, 1.1, 0.9, M.face1 or 0)
    Bloom(0.36, 0.24, 1.1, 0.9, M.face2 or 0)
    Bloom(0, -0.34, 2, 0.95, M.face3 or 0)

    if M.flare > 0.01 then
        local k = math.min(M.flare, 1) * vis
        spriteCol.r, spriteCol.g, spriteCol.b, spriteCol.a = 255 * k, 170 * k, 80 * k, 255
        render.DrawSprite(c, R * 7, R * 7, spriteCol)
    end
end

local function DrawFires(level)
    if #M.fires == 0 or level <= 0.01 then return end

    local now = CurTime()

    render.SetMaterial(GLOW)

    for _, f in ipairs(M.fires) do
        local age = now - f.at
        local on = MP.Hash(f.seed, math.floor(age * 22)) > 0.42 and 1 or 0.12
        local k = on * (1 - age / 0.9) * level

        if k > 0.01 then
            local pos = Dir(f.yaw, f.el) * SKY

            if f.green then
                spriteCol.r, spriteCol.g, spriteCol.b = 70 * k, 255 * k, 140 * k
            else
                spriteCol.r, spriteCol.g, spriteCol.b = 170 * k, 90 * k, 255 * k
            end

            spriteCol.a = 255
            render.DrawSprite(pos, f.w, f.w * 0.38, spriteCol)
            spriteCol.r, spriteCol.g, spriteCol.b = 220 * k, 255 * k, 230 * k
            render.DrawSprite(pos + UP * 12, f.w * 0.22, f.w * 0.12, spriteCol)
        end
    end
end

local function DrawPillar()
    local H = MP.Harvest
    local pillar = H and H.pillar
    if not pillar then return end

    local age = CurTime() - pillar.at
    if age < 0 or age > 11 then return end

    local k = math.min(age / 0.25, 1) * (1 - MP.Smooth(5, 11, age))
    if k <= 0.01 then return end

    local d = pillar.site - EyePos()
    local yaw = math.deg(math.atan2(d.y, d.x))
    local flick = 0.85 + 0.15 * MP.Noise(9, CurTime() * 8)
    local base = Dir(yaw, 2) * SKY

    render.SetMaterial(GLOW)
    spriteCol.r, spriteCol.g, spriteCol.b, spriteCol.a = 255 * k * flick, 110 * k * flick, 20 * k * flick, 255
    render.DrawSprite(base + UP * 160 * k, 520 + 260 * k, 900 * k, spriteCol)
    spriteCol.r, spriteCol.g, spriteCol.b = 255 * k, 200 * k * flick, 110 * k
    render.DrawSprite(base + UP * 220 * k, 130, 760 * k, spriteCol)
    spriteCol.r, spriteCol.g, spriteCol.b = 255 * k * 0.6, 90 * k * 0.6, 20 * k * 0.6
    render.DrawSprite(base, 1400 * k, 420 * k, spriteCol)
end

local function DrawSkyBolts()
    local H = MP.Harvest
    if not H or not H.bolts or #H.bolts == 0 then return end

    local now = CurTime()
    local eye = EyePos()

    for _, b in ipairs(H.bolts) do
        local age = now - b.at

        if age >= 0 and age < 0.6 then
            local frame = math.floor(age * 14)
            local on = MP.Hash(b.seed + frame, 3) > 0.25 and 1 or 0.2
            local k = on * (1 - age / 0.6) * b.power
            local d = b.pos - eye
            local yaw = math.deg(math.atan2(d.y, d.x))
            local dist = math.sqrt(d.x * d.x + d.y * d.y)

            render.SetMaterial(GLOW)
            spriteCol.r, spriteCol.g, spriteCol.b, spriteCol.a = math.min(110 * k, 255), math.min(255 * k * 0.8, 255), math.min(170 * k * 0.8, 255), 255
            render.DrawSprite(Dir(yaw, 9) * SKY, 1100 * k, 800 * k, spriteCol)

            if dist > 2500 then
                render.SetMaterial(ELECTRIC)
                spriteCol.r, spriteCol.g, spriteCol.b = math.min(220 * k, 255), math.min(255 * k, 255), math.min(235 * k, 255)

                local prev = Dir(yaw, 40) * SKY

                for i = 1, 10 do
                    local u = i / 10
                    local jy = (MP.Hash(b.seed * 7 + i, frame * 13 + 11) - 0.5) * 5 * (1 - u * 0.5)
                    local p = Dir(yaw + (i == 10 and 0 or jy), 40 + (1 - 40) * u) * SKY
                    render.DrawBeam(prev, p, 12 * math.min(b.power, 1.3), 0, 1, spriteCol)
                    prev = p
                end
            end
        end
    end
end

local function SkyPass()
    local S = MP.S
    local level = S and MP.Level(CurTime() - S.t0) or 0
    local vis = M.vis
    if (level <= 0.001 and vis <= 0.005) or MP.Suppressed() then return end

    render.OverrideDepthEnable(true, false)

    local shade = math.max(level, 0.3 * vis * (M.fight or 0))

    if shade > 0.001 then
        cam.Start2D()
            surface.SetDrawColor(24, 8, 34, 165 * shade)
            surface.DrawRect(0, 0, ScrW(), ScrH())
        cam.End2D()
    end

    cam.Start3D(vector_origin, EyeAngles())
        DrawFires(level)
        DrawSkyBolts()
        DrawPillar()
        DrawMoon()
    cam.End3D()

    render.OverrideDepthEnable(false, false)
end

hook.Add("MutinyPumpkin.Begin", "MutinyPumpkin.Moon", function()
    M.bats = {}
    M.fires = {}
    M.drips = {}
    M.phase = 1
end)

hook.Add("Think", "MutinyPumpkin.Moon", MP.Guard("moon", Update))
hook.Add("PostDraw2DSkyBox", "MutinyPumpkin.Moon", MP.Guard("sky", SkyPass))

