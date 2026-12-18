-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/pumpkin/cl_harvest.lua
local MP = MutinyPumpkin
local C = MP.Config
local COL = C.Colors

MP.Harvest = MP.Harvest or {}

local H = MP.Harvest

for _, list in ipairs({ H.pumpkins or {}, H.court or {}, H.lanterns or {} }) do
    for _, p in ipairs(list) do
        if IsValid(p.ent) then p.ent:Remove() end
    end
end

for _, key in ipairs({ "emitter", "fireEmitter" }) do
    if H[key] and H[key].Finish then H[key]:Finish() end
end

H.pumpkins = {}
H.court = {}
H.lanterns = {}
H.swarms = {}
H.souls = {}
H.bolts = {}
H.rootSets = {}
H.rootJobs = {}
H.siteRoots = nil
H.localRoots = nil
H.spots = nil
H.orbit = nil
H.emberDebt = 0
H.pillar = nil
H.emitter = nil
H.fireEmitter = nil
H.mistDebt = 0
H.soulDebt = 0
H.flameDebt = 0
H.courtDebt = 0
H.nextSky = 0
H.outdoors = true

local FLAT, ADD, GLOW, ELECTRIC = MP.FLAT, MP.ADD, MP.GLOW, MP.ELECTRIC

local MIST = "particle/particle_smokegrenade"
local EMBER = "sprites/light_glow02_add"
local FLAMES = { "sprites/flamelet1", "sprites/flamelet2", "sprites/flamelet3", "sprites/flamelet4", "sprites/flamelet5" }
local CHUNKS = { "effects/fleck_cement1", "effects/fleck_cement2" }
local PUMPKINS = {
    "models/zerochain/props_pumpkinnight/zpn_pumpkin01.mdl",
    "models/zerochain/props_pumpkinnight/zpn_pumpkin02.mdl",
    "models/zerochain/props_pumpkinnight/zpn_pumpkin03.mdl",
    "models/zerochain/props_pumpkinnight/zpn_pumpkin04.mdl",
}
local SCARECROW = "models/zerochain/props_pumpkinnight/zpn_scarecrow.mdl"
local LANTERNS = {
    "models/zerochain/props_pumpkinnight/zpn_minion_pumpkin01.mdl",
    "models/zerochain/props_pumpkinnight/zpn_minion_pumpkin02.mdl",
    "models/zerochain/props_pumpkinnight/zpn_minion_pumpkin03.mdl",
    "models/zerochain/props_pumpkinnight/zpn_minion_pumpkin04.mdl",
}
local THUNDER = { "ambient/atmosphere/thunder1.wav", "ambient/atmosphere/thunder2.wav", "ambient/atmosphere/thunder3.wav", "ambient/atmosphere/thunder4.wav" }
local ZAPS = { "ambient/levels/labs/electric_explosion1.wav", "ambient/levels/labs/electric_explosion2.wav", "ambient/levels/labs/electric_explosion3.wav" }
local SMASH = { "physics/flesh/flesh_squishy_impact_hard1.wav", "physics/flesh/flesh_squishy_impact_hard2.wav", "physics/flesh/flesh_squishy_impact_hard3.wav", "physics/flesh/flesh_squishy_impact_hard4.wav" }
local CREAKS = { "ambient/materials/wood_creak3.wav", "ambient/materials/wood_creak5.wav" }
local RUBBLE = { "ambient/materials/rock1.wav", "ambient/materials/rock5.wav", "physics/concrete/concrete_break2.wav", "physics/concrete/concrete_break3.wav" }
local TAU = math.pi * 2
local UP = Vector(0, 0, 1)
local COURT_SCALE = 1.35

local spriteCol, scratch = MP.SpriteCol, MP.Scratch

local function Ground(x, y, z, up, down)
    local tr = util.TraceLine({ start = Vector(x, y, z + (up or 90)), endpos = Vector(x, y, z - (down or 300)), mask = MASK_SOLID_BRUSHONLY })
    if tr.Hit and not tr.StartSolid and tr.HitNormal.z > 0.6 then return tr.HitPos end
    return nil
end

local function OpenSky(pos)
    local tr = util.TraceLine({ start = pos + UP * 8, endpos = pos + UP * 3000, mask = MASK_SOLID_BRUSHONLY })
    return (not tr.Hit) or tr.HitSky
end

local function Dirt(pos, power)
    local em = MP.Emitter(H)
    if not em then return end

    for i = 1, math.floor(6 + 10 * power) do
        local p = em:Add(MIST, pos + Vector(math.Rand(-20, 20), math.Rand(-20, 20), 6))

        if p then
            p:SetVelocity(Vector(math.Rand(-90, 90), math.Rand(-90, 90), math.Rand(40, 140)))
            p:SetGravity(Vector(0, 0, -60))
            p:SetAirResistance(90)
            p:SetDieTime(math.Rand(1.2, 2.2))
            p:SetStartAlpha(120)
            p:SetEndAlpha(0)
            p:SetStartSize(math.Rand(10, 18))
            p:SetEndSize(math.Rand(40, 70))
            p:SetRoll(math.Rand(0, 360))
            p:SetColor(82, 64, 50)
        end
    end

    for i = 1, math.floor(4 + 8 * power) do
        local p = em:Add(MP.Pick(CHUNKS), pos + UP * 6)

        if p then
            p:SetVelocity(Vector(math.Rand(-120, 120), math.Rand(-120, 120), math.Rand(160, 320)))
            p:SetGravity(Vector(0, 0, -600))
            p:SetDieTime(math.Rand(1, 1.8))
            p:SetStartAlpha(255)
            p:SetEndAlpha(255)
            p:SetStartSize(math.Rand(1.2, 2.6))
            p:SetEndSize(1)
            p:SetRoll(math.Rand(0, 360))
            p:SetRollDelta(math.Rand(-8, 8))
            p:SetColor(70, 56, 44)
            p:SetCollide(true)
            p:SetBounce(0.25)
        end
    end
end

local function Mist(T, now, dt)
    local L = MP.Level(T)
    if L < 0.05 or T > C.Erupt + 4 or not MP.Outdoors(H, now) then return end

    H.mistDebt = H.mistDebt + (2 + 5 * L) * dt
    if H.mistDebt < 1 then return end

    local em = MP.Emitter(H)
    if not em then
        H.mistDebt = 0
        return
    end

    local eye = EyePos()
    local toward = MP.SiteDir() or Vector(1, 0, 0)
    local inhale = T >= C.Inhale and T < C.Erupt

    while H.mistDebt >= 1 do
        H.mistDebt = H.mistDebt - 1

        local ang = math.Rand(0, TAU)
        local dist = math.Rand(120, 1100)
        local g = Ground(eye.x + math.cos(ang) * dist, eye.y + math.sin(ang) * dist, eye.z - 30, 60, 500)

        if g then
            local p = em:Add(MIST, g + UP * math.Rand(6, 30))

            if p then
                local drift = inhale and math.Rand(220, 380) or math.Rand(8, 34)
                p:SetVelocity(toward * drift + Vector(math.Rand(-10, 10), math.Rand(-10, 10), math.Rand(0, 6)))
                p:SetAirResistance(inhale and 10 or 5)
                p:SetDieTime(math.Rand(6, 9))
                p:SetStartAlpha(math.random(34, 48))
                p:SetEndAlpha(0)
                p:SetStartSize(math.Rand(80, 140))
                p:SetEndSize(math.Rand(220, 320))
                p:SetRoll(math.Rand(0, 360))
                p:SetRollDelta(math.Rand(-0.15, 0.15))
                p:SetColor(92, 70, 118)
                p:SetLighting(false)
            end
        end
    end
end

function MP.BatSwarm(count)
    local S = MP.S
    if not S or MP.Suppressed() then return end

    local eye = EyePos()
    local yaw = math.rad(EyeAngles().y + math.Rand(-35, 35))
    local f = Vector(math.cos(yaw), math.sin(yaw), 0)
    local r = Vector(f.y, -f.x, 0)
    local side = math.random() < 0.5 and 1 or -1

    local swarm = {
        born = CurTime(),
        dur = math.Rand(3.2, 4.4),
        a = eye + f * math.Rand(500, 900) - r * side * 1500 + UP * math.Rand(60, 200),
        c = eye + f * math.Rand(160, 360) + UP * math.Rand(10, 90),
        b = eye + f * math.Rand(-300, 200) + r * side * 1600 + UP * math.Rand(140, 320),
        members = {},
    }

    for i = 1, count do
        swarm.members[i] = { ox = math.Rand(-160, 160), oy = math.Rand(-160, 160), oz = math.Rand(-70, 70), s = math.Rand(9, 15), ph = math.Rand(0, TAU), rate = math.Rand(17, 25), lag = math.Rand(-0.1, 0.1), wob = math.Rand(1.5, 3) }
    end

    H.swarms[#H.swarms + 1] = swarm
end

local function Bezier(a, c, b, u)
    local k = 1 - u
    return a.x * k * k + 2 * c.x * k * u + b.x * u * u, a.y * k * k + 2 * c.y * k * u + b.y * u * u, a.z * k * k + 2 * c.z * k * u + b.z * u * u
end

local eyes = {}
local bx, by, bz, brx, bry, bux, buy, buz, bfx, bfy, bfz = 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0

local function P(side, fwd, up)
    MP.V3(bx + brx * side + bfx * fwd + bux * up, by + bry * side + bfy * fwd + buy * up, bz + bfz * fwd + buz * up, 16, 10, 14, 240)
end

local function Bat3D(x, y, z, fx, fy, fz, s, flap)
    local rl = math.sqrt(fx * fx + fy * fy)
    if rl < 1e-4 then return end

    local rx, ry = fy / rl, -fx / rl

    bx, by, bz = x, y, z
    brx, bry = rx, ry
    bux, buy, buz = ry * fz, -rx * fz, rx * fy - ry * fx
    bfx, bfy, bfz = fx, fy, fz

    P(0, 0.3 * s, 0)
    P(0.08 * s, 0, 0)
    P(0, -0.3 * s, 0)

    P(0, 0.3 * s, 0)
    P(0, -0.3 * s, 0)
    P(-0.08 * s, 0, 0)

    for _, side in ipairs({ 1, -1 }) do
        P(side * 0.1 * s, 0.05 * s, 0)
        P(side * s, 0.15 * s, 0.5 * flap * s)
        P(side * 0.8 * s, -0.3 * s, 0.4 * flap * s)

        P(side * 0.1 * s, 0.05 * s, 0)
        P(side * 0.8 * s, -0.3 * s, 0.4 * flap * s)
        P(side * 0.35 * s, -0.35 * s, 0.15 * flap * s)

        P(side * 0.1 * s, 0.05 * s, 0)
        P(side * 0.35 * s, -0.35 * s, 0.15 * flap * s)
        P(0, -0.25 * s, 0)
    end

    eyes[#eyes + 1] = x + fx * 0.3 * s
    eyes[#eyes + 1] = y + fy * 0.3 * s
    eyes[#eyes + 1] = z + fz * 0.3 * s + 1.5
end

local function DrawSwarms(now)
    if #H.swarms == 0 then return end

    for i = #eyes, 1, -1 do eyes[i] = nil end

    for i = #H.swarms, 1, -1 do
        local sw = H.swarms[i]
        local age = now - sw.born

        if age > sw.dur + 0.4 then
            table.remove(H.swarms, i)
        else
            for _, m in ipairs(sw.members) do
                local u = math.Clamp(age / sw.dur + m.lag, 0, 1)
                local x, y, z = Bezier(sw.a, sw.c, sw.b, u)
                local x2, y2, z2 = Bezier(sw.a, sw.c, sw.b, math.min(u + 0.02, 1))
                local fx, fy, fz = x2 - x, y2 - y, z2 - z
                local fl = math.sqrt(fx * fx + fy * fy + fz * fz)

                if fl > 1e-3 then
                    fx, fy, fz = fx / fl, fy / fl, fz / fl
                    x = x + m.ox + math.sin(now * m.wob + m.ph) * 22
                    y = y + m.oy + math.cos(now * m.wob * 0.8 + m.ph) * 22
                    z = z + m.oz + math.sin(now * m.wob * 1.3 + m.ph) * 26
                    Bat3D(x, y, z, fx, fy, fz, m.s, math.sin(now * m.rate + m.ph))
                end
            end
        end
    end

    MP.Flush(FLAT)

    if #eyes > 0 then
        render.SetMaterial(GLOW)
        spriteCol.r, spriteCol.g, spriteCol.b, spriteCol.a = 255, 40, 20, 255

        for i = 1, #eyes, 3 do
            scratch:SetUnpacked(eyes[i], eyes[i + 1], eyes[i + 2])
            render.DrawSprite(scratch, 4, 4, spriteCol)
        end
    end
end

local function Generate(starts, seed, budget, stepsMin, stepsVar, branch, maxDepth)
    local segs = {}
    local stack = {}

    for i, s in ipairs(starts) do
        stack[#stack + 1] = { s[1], s[2], s[3], s[4], 0, s[5], 0, stepsMin + math.floor(MP.Hash(i + 2, seed) * stepsVar) }
    end

    local n = 0

    while #stack > 0 and budget > 0 do
        local b = table.remove(stack, 1)
        local x, y, z, ang, d, w, depth, steps = b[1], b[2], b[3], b[4], b[5], b[6], b[7], b[8]

        for k = 1, steps do
            budget = budget - 1
            n = n + 1

            if n % 16 == 0 then coroutine.yield() end

            ang = ang + (MP.Hash(n, seed) - 0.5) * 0.75

            local len = 70 + 55 * MP.Hash(n + 7, seed)
            local nx, ny = x + math.cos(ang) * len, y + math.sin(ang) * len
            local g = Ground(nx, ny, z, 70, 200)
            if not g or math.abs(g.z - z) > 48 then break end

            local wall = util.TraceLine({ start = Vector(x, y, z + 10), endpos = Vector(g.x, g.y, g.z + 10), mask = MASK_SOLID_BRUSHONLY })
            if wall.Hit then break end

            local nw = math.max(w * (1 - 0.8 * k / (steps + 2)), 1.6)
            segs[#segs + 1] = { x, y, z + 2.5, g.x, g.y, g.z + 2.5, d, d + len, nw }
            x, y, z, d, w = g.x, g.y, g.z, d + len, nw

            if depth < maxDepth and MP.Hash(n + 13, seed) < branch then
                stack[#stack + 1] = { x, y, z, ang + (MP.Hash(n + 17, seed) < 0.5 and 0.85 or -0.85), d, w * 0.75, depth + 1, 6 + math.floor(MP.Hash(n + 19, seed) * 10) }
            end

            if budget <= 0 then break end
        end
    end

    return segs
end

local function SiteStarts(site, seed)
    local out = {}

    for i = 1, 16 do
        local ang = (i / 16 + MP.Hash(i, seed) * 0.04) * TAU
        local g = Ground(site.x + math.cos(ang) * C.Radius * 1.1, site.y + math.sin(ang) * C.Radius * 1.1, site.z, 70, 200)

        if g then
            out[#out + 1] = { g.x, g.y, g.z, ang, 7 }
        end
    end

    return out
end

local function LocalStarts(base, seed)
    local out = {}

    for i = 1, 9 do
        local ang = (i / 9 + MP.Hash(i, seed) * 0.08) * TAU
        local dist = 650 + 550 * MP.Hash(i + 5, seed)
        local g = Ground(base.x + math.cos(ang) * dist, base.y + math.sin(ang) * dist, base.z, 140, 320)

        if g then
            out[#out + 1] = { g.x, g.y, g.z, ang + math.pi + (MP.Hash(i + 9, seed) - 0.5) * 1.1, 5 }
        end
    end

    return out
end

local function Queue(set, fn)
    H.rootSets[#H.rootSets + 1] = set
    H.rootJobs[#H.rootJobs + 1] = { set = set, co = coroutine.create(fn) }
end

local function GrowRoots(S, T)
    if not H.siteRoots and T >= C.RootsAt - 5 and MP.Near(S.site, 12000) then
        local site = S.site
        local seed = math.floor(S.t0 * 7) % 997
        H.siteRoots = { segs = {}, t0 = C.RootsAt, speed = C.RootSpeed }
        Queue(H.siteRoots, function() return Generate(SiteStarts(site, seed), seed, 1000, 30, 22, 0.2, 3) end)
    end

    if not H.localRoots and T >= C.LocalRootsAt - 3 and not MP.Suppressed() then
        local ply = LocalPlayer()
        local base = IsValid(ply) and ply:GetPos() or EyePos()
        local seed = (math.floor(S.t0 * 13) + math.floor(math.abs(base.x) + math.abs(base.y))) % 991
        H.localRoots = { segs = {}, t0 = C.LocalRootsAt, speed = 58 }
        Queue(H.localRoots, function() return Generate(LocalStarts(base, seed), seed, 300, 14, 10, 0.18, 1) end)
    end

    local job = H.rootJobs[1]
    if not job then return end

    local ok, result = coroutine.resume(job.co)

    if not ok then
        table.remove(H.rootJobs, 1)
        error(result)
    end

    if coroutine.status(job.co) == "dead" then
        job.set.segs = result or {}
        table.remove(H.rootJobs, 1)
    end
end

local NEAR2 = 800 * 800
local MID2 = 1600 * 1600
local FAR2 = 3500 * 3500

local function DrawRootSet(set, T, now, eye, tips)
    local segs = set.segs
    if #segs == 0 then return end

    local front = math.max(T - set.t0, 0) * set.speed
    local fade = 1 - MP.Smooth(C.Erupt + 1, C.Erupt + 6, T)
    if front <= 0 or fade <= 0 then return end

    local struck = MP.Struck(T)
    local p1 = struck >= 1 and T - C.TollAt[struck] or -1
    local p2 = struck >= 2 and T - C.TollAt[struck - 1] or -1
    local stir = T - (C.Stir or 0)
    local inhale = MP.Ramp(C.Inhale, C.Erupt, T)
    local flare = T >= C.Erupt and 2 * math.exp(-(T - C.Erupt) * 1.5) or 0
    local suck = (1 - ((now * 0.9) % 1)) * math.min(front, 5000)
    local ex, ey = eye.x, eye.y

    for _, s in ipairs(segs) do
        local d1, d2 = s[7], s[8]

        if d1 < front then
            local ox, oy = s[1] - ex, s[2] - ey
            local far2 = ox * ox + oy * oy

            if far2 < FAR2 then
                local u = 1
                if d2 > front then u = (front - d1) / (d2 - d1) end

                local x1, y1, z1 = s[1], s[2], s[3]
                local x2, y2, z2 = x1 + (s[4] - x1) * u, y1 + (s[5] - y1) * u, z1 + (s[6] - z1) * u
                local mid = (d1 + d2) * 0.5
                local glow = 0.35 + 0.25 * MP.Noise(d1 * 0.01, now * 1.3) + flare

                if p1 >= 0 then
                    local dd = (mid - p1 * 1500) / 180
                    glow = glow + 1.4 * math.exp(-dd * dd) * math.exp(-p1 * 0.5)
                end

                if p2 >= 0 then
                    local dd = (mid - p2 * 1500) / 180
                    glow = glow + 1.4 * math.exp(-dd * dd) * math.exp(-p2 * 0.5)
                end

                if stir >= 0 and stir < 6 then
                    local dd = (mid - stir * 1200) / 220
                    glow = glow + 1.6 * math.exp(-dd * dd) * math.exp(-stir * 0.4)
                end

                if inhale > 0 then
                    local dd = (mid - suck) / 220
                    glow = glow + 1.2 * inhale * math.exp(-dd * dd)
                end

                if u < 1 then
                    glow = glow + 1
                    if far2 < MID2 then tips[#tips + 1] = { x2, y2, z2 } end
                end

                glow = glow * fade

                local hot = math.Clamp(glow - 0.35, 0, 1)
                local dx, dy = x2 - x1, y2 - y1
                local l = math.max(math.sqrt(dx * dx + dy * dy), 1)
                local nx, ny = -dy / l, dx / l
                local w = s[9]
                local cr, cg, cb = 255, 150 + 90 * hot, 60 + 120 * hot
                local ca = math.min(255 * glow * 1.2, 255)

                if far2 > MID2 then
                    local cw = w * 0.9

                    MP.V3(x1 + nx * cw, y1 + ny * cw, z1 + 0.3, cr, cg, cb, ca)
                    MP.V3(x2 + nx * cw, y2 + ny * cw, z2 + 0.3, cr, cg, cb, ca)
                    MP.V3(x2 - nx * cw, y2 - ny * cw, z2 + 0.3, cr, cg, cb, ca)

                    MP.V3(x1 + nx * cw, y1 + ny * cw, z1 + 0.3, cr, cg, cb, ca)
                    MP.V3(x2 - nx * cw, y2 - ny * cw, z2 + 0.3, cr, cg, cb, ca)
                    MP.V3(x1 - nx * cw, y1 - ny * cw, z1 + 0.3, cr, cg, cb, ca)
                else
                    local ax, ay, az
                    local subs = far2 > NEAR2 and 1 or 2

                    for q = 0, subs do
                        local f = q / subs
                        local dd = d1 + (d2 - d1) * f * u
                        local off = (q == 0 or (q == subs and u >= 1)) and 0 or math.sin(dd * 0.045 + d1) * w * 1.8
                        local bx2, by2, bz2 = x1 + dx * f + nx * off, y1 + dy * f + ny * off, z1 + (z2 - z1) * f

                        if ax then
                            local gw, cw = w * 3.4, w * 0.5
                            local ga = math.min(90 * glow, 255)
                            local gr, gg, gb = 255, 80 + 60 * hot, 15 + 30 * hot

                            MP.V3(ax + nx * gw, ay + ny * gw, az, gr, gg, gb, 0)
                            MP.V3(bx2 + nx * gw, by2 + ny * gw, bz2, gr, gg, gb, 0)
                            MP.V3(bx2, by2, bz2, gr, gg, gb, ga)

                            MP.V3(ax + nx * gw, ay + ny * gw, az, gr, gg, gb, 0)
                            MP.V3(bx2, by2, bz2, gr, gg, gb, ga)
                            MP.V3(ax, ay, az, gr, gg, gb, ga)

                            MP.V3(ax, ay, az, gr, gg, gb, ga)
                            MP.V3(bx2, by2, bz2, gr, gg, gb, ga)
                            MP.V3(bx2 - nx * gw, by2 - ny * gw, bz2, gr, gg, gb, 0)

                            MP.V3(ax, ay, az, gr, gg, gb, ga)
                            MP.V3(bx2 - nx * gw, by2 - ny * gw, bz2, gr, gg, gb, 0)
                            MP.V3(ax - nx * gw, ay - ny * gw, az, gr, gg, gb, 0)

                            MP.V3(ax + nx * cw, ay + ny * cw, az + 0.3, cr, cg, cb, ca)
                            MP.V3(bx2 + nx * cw, by2 + ny * cw, bz2 + 0.3, cr, cg, cb, ca)
                            MP.V3(bx2 - nx * cw, by2 - ny * cw, bz2 + 0.3, cr, cg, cb, ca)

                            MP.V3(ax + nx * cw, ay + ny * cw, az + 0.3, cr, cg, cb, ca)
                            MP.V3(bx2 - nx * cw, by2 - ny * cw, bz2 + 0.3, cr, cg, cb, ca)
                            MP.V3(ax - nx * cw, ay - ny * cw, az + 0.3, cr, cg, cb, ca)
                        end

                        ax, ay, az = bx2, by2, bz2
                    end
                end
            end
        end
    end

    MP.Flush(ADD)
end

local function DrawRoots(T, now)
    if #H.rootSets == 0 then return end

    local eye = EyePos()
    local tips = {}

    for _, set in ipairs(H.rootSets) do
        DrawRootSet(set, T, now, eye, tips)
    end

    if #tips > 0 then
        local fade = 1 - MP.Smooth(C.Erupt + 1, C.Erupt + 6, T)
        render.SetMaterial(GLOW)
        spriteCol.r, spriteCol.g, spriteCol.b, spriteCol.a = 255 * fade, 150 * fade, 50 * fade, 255

        for _, t in ipairs(tips) do
            scratch:SetUnpacked(t[1], t[2], t[3] + 6)
            render.DrawSprite(scratch, 46, 34, spriteCol)
        end
    end
end

local function Embers(T, now, dt)
    local set = H.localRoots
    if not set or #set.segs == 0 or MP.Suppressed() or T > C.Erupt + 2 then return end

    local front = math.max(T - set.t0, 0) * set.speed
    if front <= 60 then return end

    H.emberDebt = H.emberDebt + 7 * dt
    if H.emberDebt < 1 then return end

    local em = MP.Emitter(H)
    if not em then
        H.emberDebt = 0
        return
    end

    while H.emberDebt >= 1 do
        H.emberDebt = H.emberDebt - 1

        local s = set.segs[math.random(#set.segs)]

        if s[7] < front then
            local f = math.random()
            local p = em:Add(EMBER, Vector(s[1] + (s[4] - s[1]) * f, s[2] + (s[5] - s[2]) * f, s[3] + (s[6] - s[3]) * f + 4))

            if p then
                p:SetVelocity(Vector(math.Rand(-12, 12), math.Rand(-12, 12), math.Rand(25, 70)))
                p:SetGravity(Vector(0, 0, 30))
                p:SetDieTime(math.Rand(1.4, 2.8))
                p:SetStartAlpha(255)
                p:SetEndAlpha(0)
                p:SetStartSize(math.Rand(2.5, 4.5))
                p:SetEndSize(0.5)
                p:SetColor(255, math.random(110, 170), 30)
            end
        end
    end
end

function MP.Sprout()
    local S = MP.S
    if not S or MP.Suppressed() or #H.pumpkins >= 9 then return end

    local eye = EyePos()
    local ply = LocalPlayer()
    local base = IsValid(ply) and ply:GetPos() or eye

    for try = 1, 6 do
        local ang = math.Rand(0, TAU)
        local dist = math.Rand(170, 720)
        local g = Ground(base.x + math.cos(ang) * dist, base.y + math.sin(ang) * dist, base.z, 60, 160)

        if g and OpenSky(g) then
            local los = util.TraceLine({ start = eye, endpos = g + UP * 20, mask = MASK_SOLID_BRUSHONLY })
            local clear = not los.Hit

            for _, p in ipairs(H.pumpkins) do
                if p.pos:DistToSqr(g) < 110 * 110 then
                    clear = false
                    break
                end
            end

            if clear then
                local ent = ClientsideModel(MP.Pick(PUMPKINS), RENDERGROUP_OPAQUE)
                if not IsValid(ent) then return end

                local face = (eye - g):Angle().y + math.Rand(-35, 35)
                local scale = math.Rand(1, 1.6)

                ent:SetPos(g - UP * 40)
                ent:SetAngles(Angle(0, face, 0))
                ent:SetModelScale(scale * 0.5, 0)

                H.pumpkins[#H.pumpkins + 1] = { ent = ent, pos = g, yaw = face, scale = scale, born = CurTime(), ph = math.Rand(0, TAU) }

                Dirt(g, 0.6)
                sound.Play(MP.Pick(RUBBLE), g, 72, math.random(70, 90), 0.55)
                sound.Play(MP.Pick(CREAKS), g, 70, math.random(60, 80), 0.5)
                return
            end
        end
    end
end

function MP.IgnitePumpkins()
    local now = CurTime()

    for i, p in ipairs(H.pumpkins) do
        p.litAt = now + (i - 1) * 0.18 + math.Rand(0, 0.12)
    end
end

local function Smash(p)
    local pos = p.pos + UP * 14 * p.scale
    local em = MP.Emitter(H)

    if em then
        for i = 1, 18 do
            local q = em:Add(MP.Pick(CHUNKS), pos + VectorRand() * 8)

            if q then
                q:SetVelocity(VectorRand() * 230 + UP * 260)
                q:SetGravity(Vector(0, 0, -600))
                q:SetDieTime(math.Rand(1.2, 2))
                q:SetStartAlpha(255)
                q:SetEndAlpha(255)
                q:SetStartSize(math.Rand(2, 4.5))
                q:SetEndSize(1.5)
                q:SetRoll(math.Rand(0, 360))
                q:SetRollDelta(math.Rand(-9, 9))
                q:SetColor(235, 110, 20)
                q:SetCollide(true)
                q:SetBounce(0.3)
            end
        end

        for i = 1, 12 do
            local q = em:Add(MP.Pick(FLAMES), pos + VectorRand() * 10)

            if q then
                q:SetVelocity(VectorRand() * 90 + UP * math.Rand(120, 260))
                q:SetDieTime(math.Rand(0.4, 0.8))
                q:SetStartAlpha(255)
                q:SetEndAlpha(0)
                q:SetStartSize(math.Rand(14, 26))
                q:SetEndSize(4)
                q:SetRoll(math.Rand(0, 360))
                q:SetColor(255, 255, 255)
            end
        end

        for i = 1, 5 do
            local q = em:Add(MIST, pos + VectorRand() * 10)

            if q then
                q:SetVelocity(VectorRand() * 60 + UP * 50)
                q:SetAirResistance(60)
                q:SetDieTime(math.Rand(1.5, 2.5))
                q:SetStartAlpha(90)
                q:SetEndAlpha(0)
                q:SetStartSize(20)
                q:SetEndSize(80)
                q:SetColor(80, 60, 44)
            end
        end
    end

    if p.loud then
        sound.Play(MP.Pick(SMASH), pos, 75, math.random(85, 100), 0.5)
        sound.Play("ambient/fire/gascan_ignite1.wav", pos, 70, 110, 0.3)
    end

    if IsValid(p.ent) then p.ent:Remove() end
end

local function UpdatePumpkins(T, now)
    for i = #H.pumpkins, 1, -1 do
        local p = H.pumpkins[i]

        if not IsValid(p.ent) then
            table.remove(H.pumpkins, i)
        elseif p.burstAt and now >= p.burstAt then
            Smash(p)
            table.remove(H.pumpkins, i)
        else
            local age = now - p.born
            local u = math.Clamp(age / 0.9, 0, 1)
            local e = 1 - (1 - u) ^ 3
            local pop = 1 + 0.18 * math.sin(u * math.pi)

            p.ent:SetPos(p.pos - UP * 40 * (1 - e))
            p.ent:SetModelScale(p.scale * (0.5 + 0.5 * e) * pop, 0)

            if T > C.TollAt[10] and T < C.Erupt then
                local k = T > C.Inhale and 2.2 or 1
                p.ent:SetAngles(Angle(math.sin(now * 31 + p.ph) * 2 * k, p.yaw + math.sin(now * 23 + p.ph) * 4 * k, 0))
            end

            if p.litAt and now >= p.litAt and not p.lit then
                p.lit = true
                sound.Play("ambient/fire/ignite.wav", p.pos, 68, math.random(105, 120), 0.35)
            end
        end
    end
end

local function DrawPumpkins(now)
    local lit = 0
    render.SetMaterial(GLOW)

    for _, p in ipairs(H.pumpkins) do
        if p.lit then
            local flick = 0.75 + 0.25 * MP.Noise(p.ph * 10, now * 9)
            local k = math.min((now - p.litAt) / 0.4, 1) * flick

            scratch:SetUnpacked(p.pos.x, p.pos.y, p.pos.z + 12 * p.scale)
            spriteCol.r, spriteCol.g, spriteCol.b, spriteCol.a = 255 * k, 120 * k, 20 * k, 255
            render.DrawSprite(scratch, 90 * p.scale, 70 * p.scale, spriteCol)
            spriteCol.r, spriteCol.g, spriteCol.b = 255 * k, 220 * k, 140 * k
            render.DrawSprite(scratch, 22 * p.scale, 18 * p.scale, spriteCol)
        end
    end

    local eye = EyePos()

    for _, p in ipairs(H.pumpkins) do
        if lit >= 2 then break end

        if p.lit and p.pos:DistToSqr(eye) < 900 * 900 then
            lit = lit + 1

            local dl = DynamicLight(52720 + lit)
            if dl then
                dl.pos = p.pos + UP * 16 * p.scale
                dl.r, dl.g, dl.b = 255, 120, 30
                dl.brightness = 1.2 + 0.5 * MP.Noise(p.ph, now * 8)
                dl.decay = 1000
                dl.size = 200
                dl.dietime = now + 0.1
            end
        end
    end
end

local function CourtSpot(S, i)
    local ang = math.rad((S.yaw or 0) + 90 - (i - 1) * 30)
    local r = C.Radius * 1.22
    local x, y = S.site.x + math.cos(ang) * r, S.site.y + math.sin(ang) * r
    return Ground(x, y, S.site.z, 90, 220) or Vector(x, y, S.site.z)
end

local function Summon(i)
    local S = MP.S
    if not S or MP.Suppressed() or not MP.Near(S.site, 6000) then return end

    local g = H.spots and H.spots[i] or CourtSpot(S, i)
    local ent = ClientsideModel(SCARECROW, RENDERGROUP_OPAQUE)
    if not IsValid(ent) then return end

    local face = (S.site - g):Angle().y

    ent:SetPos(g - UP * 140)
    ent:SetAngles(Angle(0, face, 0))
    ent:SetModelScale(COURT_SCALE, 0)

    H.court[#H.court + 1] = { ent = ent, pos = g, yaw = face, born = CurTime(), ph = math.Rand(0, TAU) }

    Dirt(g, 1)
    sound.Play(MP.Pick(RUBBLE), g, 80, math.random(60, 75), 0.8)
    sound.Play(MP.Pick(CREAKS), g, 75, math.random(50, 65), 0.7)
end

local function UpdateCourt(T, now, dt)
    local rest = 26 * COURT_SCALE

    for i = #H.court, 1, -1 do
        local c = H.court[i]

        if not IsValid(c.ent) then
            table.remove(H.court, i)
        else
            local age = now - c.born
            local u = math.Clamp(age / 1.6, 0, 1)
            local e = 1 - (1 - u) ^ 3
            local z = -140 + (140 + rest) * e
            local shake = (1 - u) * 3

            if c.burnAt then
                local sink = MP.Smooth(c.burnAt + 4, c.burnAt + 7, now)
                z = rest - (140 + rest) * sink

                if now > c.burnAt + 7.2 then
                    c.ent:Remove()
                    table.remove(H.court, i)
                end
            end

            if IsValid(c.ent) then
                if T > C.Inhale and T < C.Erupt then shake = shake + 2 end

                c.ent:SetPos(c.pos + Vector(math.sin(now * 37 + c.ph) * shake, math.cos(now * 29 + c.ph) * shake, z))
                c.ent:SetAngles(Angle(0, c.yaw + math.sin(now * 1.3 + c.ph) * (T > C.Inhale and 9 or 3), math.sin(now * 17 + c.ph) * shake))
            end
        end
    end

    local burning = 0

    for _, c in ipairs(H.court) do
        if c.burnAt and now >= c.burnAt and now < c.burnAt + 5.5 then burning = burning + 1 end
    end

    if burning == 0 then return end

    local em = MP.Emitter(H)
    if not em then return end

    H.courtDebt = H.courtDebt + burning * 10 * dt

    while H.courtDebt >= 1 do
        H.courtDebt = H.courtDebt - 1

        local c = H.court[math.random(#H.court)]

        if c and c.burnAt and now >= c.burnAt and now < c.burnAt + 5.5 and IsValid(c.ent) then
            local p = em:Add(MP.Pick(FLAMES), c.ent:GetPos() + Vector(math.Rand(-40, 40), math.Rand(-12, 12), math.Rand(10, 90) * COURT_SCALE))

            if p then
                p:SetVelocity(Vector(math.Rand(-15, 15), math.Rand(-15, 15), math.Rand(70, 150)))
                p:SetDieTime(math.Rand(0.6, 1.1))
                p:SetStartAlpha(255)
                p:SetEndAlpha(0)
                p:SetStartSize(math.Rand(18, 32))
                p:SetEndSize(math.Rand(3, 8))
                p:SetRoll(math.Rand(0, 360))
                p:SetRollDelta(math.Rand(-2, 2))
                p:SetColor(255, 255, 255)
            end
        end
    end
end

local function UpdateSouls(S, T, now, dt)
    if T >= (C.Stir or C.TollAt[5]) and T < C.Inhale and not MP.Suppressed() then
        H.soulDebt = H.soulDebt + 1.4 * dt

        while H.soulDebt >= 1 do
            H.soulDebt = H.soulDebt - 1

            local eye = EyePos()
            local ang = math.Rand(0, TAU)
            local dist = math.Rand(150, 950)
            local g = Ground(eye.x + math.cos(ang) * dist, eye.y + math.sin(ang) * dist, eye.z - 30, 60, 500)

            if g and #H.souls < 10 then
                H.souls[#H.souls + 1] = { x = g.x, y = g.y, z = g.z, born = now, life = math.Rand(2.8, 3.8), speed = math.Rand(150, 240), ph = math.Rand(0, TAU) }
            end
        end
    end

    for i = #H.souls, 1, -1 do
        local s = H.souls[i]
        if now - s.born > s.life then table.remove(H.souls, i) end
    end
end

local function DrawSouls(now)
    if #H.souls == 0 then return end

    render.SetMaterial(GLOW)

    for _, s in ipairs(H.souls) do
        local age = now - s.born
        local fade = MP.Smooth(0, 0.5, age) * (1 - MP.Smooth(s.life - 1, s.life, age))
        local z = s.z + 10 + age * s.speed
        local sway = math.sin(age * 3 + s.ph) * 14

        for k = 0, 4 do
            local kk = fade * (1 - k / 5) * (k == 0 and 1 or 0.55)
            scratch:SetUnpacked(s.x + sway * (1 - k * 0.2), s.y + math.cos(age * 2 + s.ph) * 10, z - k * 26)
            spriteCol.r, spriteCol.g, spriteCol.b, spriteCol.a = COL.soul.r * kk, COL.soul.g * kk, COL.soul.b * kk, 255
            render.DrawSprite(scratch, 28 - k * 3, 64 - k * 6, spriteCol)
        end

        scratch:SetUnpacked(s.x + sway, s.y + math.cos(age * 2 + s.ph) * 10, z + 16)
        spriteCol.r, spriteCol.g, spriteCol.b = 230 * fade, 255 * fade, 240 * fade
        render.DrawSprite(scratch, 10, 10, spriteCol)
    end
end

local function UpdatePillar(now, dt)
    local pl = H.pillar
    if not pl then return end

    local age = now - pl.at

    if age > 11 then
        H.pillar = nil

        if H.fireEmitter then
            H.fireEmitter:Finish()
            H.fireEmitter = nil
        end

        return
    end

    if age > 3 and not pl.faded then
        pl.faded = true

        if MP.loops.roar then
            MP.Loop("roar", "ambient/fire/fire_big_loop1.wav", 0, 80, 3)
        end
    end

    if age > 6.5 and MP.loops.roar then
        MP.loops.roar:Stop()
        MP.loops.roar = nil
    end

    local k = math.min(age / 0.2, 1) * (1 - MP.Smooth(5, 10, age))

    if k > 0.02 and MP.Near(pl.site, 12000) then
        local dl = DynamicLight(52708)
        if dl then
            dl.pos = pl.site + UP * 220
            dl.r, dl.g, dl.b = 255, 120, 30
            dl.brightness = 5 * k * (0.8 + 0.2 * MP.Noise(4, now * 9))
            dl.decay = 2000
            dl.size = 2800 * k
            dl.dietime = now + 0.1
        end
    end

    if not MP.Near(pl.site, 12000) then return end

    if not H.fireEmitter or not H.fireEmitter:IsValid() then
        H.fireEmitter = ParticleEmitter(pl.site, false)
    end

    local em = H.fireEmitter
    if not em then return end

    local rate = age < 2.5 and 70 or 70 * math.max(1 - (age - 2.5) / 4.5, 0)
    H.flameDebt = H.flameDebt + rate * dt

    while H.flameDebt >= 1 do
        H.flameDebt = H.flameDebt - 1

        local ang = math.Rand(0, TAU)
        local r = math.Rand(0, 90)
        local p = em:Add(MP.Pick(FLAMES), pl.site + Vector(math.cos(ang) * r, math.sin(ang) * r, math.Rand(0, 60)))

        if p then
            p:SetVelocity(Vector(math.Rand(-50, 50), math.Rand(-50, 50), math.Rand(700, 1300)))
            p:SetDieTime(math.Rand(0.9, 1.5))
            p:SetStartAlpha(255)
            p:SetEndAlpha(0)
            p:SetStartSize(math.Rand(60, 110))
            p:SetEndSize(math.Rand(10, 30))
            p:SetRoll(math.Rand(0, 360))
            p:SetRollDelta(math.Rand(-2, 2))
            p:SetColor(255, 255, 255)
        end
    end
end

local function DrawPillar(now)
    local pl = H.pillar
    if not pl or not MP.Near(pl.site, 14000) then return end

    local age = now - pl.at
    local k = math.min(age / 0.2, 1) * (1 - MP.Smooth(5, 10, age))
    if k <= 0.01 then return end

    local h = 2600 * math.min(age / 0.6, 1)

    render.SetMaterial(GLOW)

    for i = 0, 13 do
        local u = i / 13
        local flick = 0.8 + 0.2 * MP.Noise(i * 3, now * 7)
        local size = (520 - 330 * u) * k * flick

        scratch:SetUnpacked(pl.site.x + math.sin(now * 2 + i) * 20 * u, pl.site.y + math.cos(now * 1.7 + i) * 20 * u, pl.site.z + 40 + h * u)
        spriteCol.r, spriteCol.g, spriteCol.b, spriteCol.a = 255 * k * 0.8, (130 + 80 * (1 - u)) * k * 0.8, (30 + 60 * (1 - u)) * k * 0.8, 255
        render.DrawSprite(scratch, size, size * 1.4, spriteCol)
    end

    scratch:SetUnpacked(pl.site.x, pl.site.y, pl.site.z + h * 0.5)
    spriteCol.r, spriteCol.g, spriteCol.b = 255 * k, 235 * k, 180 * k
    render.DrawSprite(scratch, 170, h * 1.1, spriteCol)
end

local function GlowLine(ax, ay, az, bx, by, bz, gw, cw, glow)
    local dx, dy = bx - ax, by - ay
    local l = math.max(math.sqrt(dx * dx + dy * dy), 1)
    local nx, ny = -dy / l, dx / l
    local hot = math.Clamp(glow - 0.6, 0, 1)
    local ga, ca = math.min(110 * glow, 255), math.min(255 * glow, 255)
    local gr, gg, gb = 255, 90 + 60 * hot, 20 + 40 * hot
    local cr, cg, cb = 255, 170 + 70 * hot, 80 + 120 * hot

    MP.V3(ax + nx * gw, ay + ny * gw, az, gr, gg, gb, 0)
    MP.V3(bx + nx * gw, by + ny * gw, bz, gr, gg, gb, 0)
    MP.V3(bx, by, bz, gr, gg, gb, ga)

    MP.V3(ax + nx * gw, ay + ny * gw, az, gr, gg, gb, 0)
    MP.V3(bx, by, bz, gr, gg, gb, ga)
    MP.V3(ax, ay, az, gr, gg, gb, ga)

    MP.V3(ax, ay, az, gr, gg, gb, ga)
    MP.V3(bx, by, bz, gr, gg, gb, ga)
    MP.V3(bx - nx * gw, by - ny * gw, bz, gr, gg, gb, 0)

    MP.V3(ax, ay, az, gr, gg, gb, ga)
    MP.V3(bx - nx * gw, by - ny * gw, bz, gr, gg, gb, 0)
    MP.V3(ax - nx * gw, ay - ny * gw, az, gr, gg, gb, 0)

    MP.V3(ax + nx * cw, ay + ny * cw, az + 0.3, cr, cg, cb, ca)
    MP.V3(bx + nx * cw, by + ny * cw, bz + 0.3, cr, cg, cb, ca)
    MP.V3(bx - nx * cw, by - ny * cw, bz + 0.3, cr, cg, cb, ca)

    MP.V3(ax + nx * cw, ay + ny * cw, az + 0.3, cr, cg, cb, ca)
    MP.V3(bx - nx * cw, by - ny * cw, bz + 0.3, cr, cg, cb, ca)
    MP.V3(ax - nx * cw, ay - ny * cw, az + 0.3, cr, cg, cb, ca)
end

local function DrawStar(S, T, now)
    local spots = H.spots
    if not spots or not MP.Near(S.site, 7000) then return end

    local struck = MP.Struck(T)
    if struck == 0 then return end

    local fade = 1 - MP.Smooth(C.Erupt + 0.5, C.Erupt + 3.5, T)
    if fade <= 0 then return end

    local world = MP.World
    local pulse = world and world.tollAt and math.exp(-(now - world.tollAt) * 2) or 0
    local flare = T >= C.Erupt and 2 * math.exp(-(T - C.Erupt) * 2) or 0
    local tips = {}

    for i = 1, struck do
        local a = spots[i]
        local b = spots[(i + 4) % C.Tolls + 1]
        local u = math.Clamp((T - C.TollAt[i]) / 1.4, 0, 1)

        if u > 0 and a and b then
            local ex, ey, ez = a.x + (b.x - a.x) * u, a.y + (b.y - a.y) * u, a.z + (b.z - a.z) * u
            local glow = (0.7 + 0.5 * pulse + flare + 0.2 * MP.Noise(i, now * 3)) * fade

            GlowLine(a.x, a.y, a.z + 3, ex, ey, ez + 3, 26, 4, glow)

            if u < 1 then
                tips[#tips + 1] = Vector(ex, ey, ez + 8)
            end
        end
    end

    MP.Flush(ADD)

    if #tips > 0 then
        render.SetMaterial(GLOW)
        spriteCol.r, spriteCol.g, spriteCol.b, spriteCol.a = 255, 200, 120, 255

        for _, p in ipairs(tips) do
            render.DrawSprite(p, 70, 50, spriteCol)
        end
    end
end

function MP.Lantern()
    local S = MP.S
    if not S or MP.Suppressed() or #H.lanterns >= 5 then return end

    local ent = ClientsideModel(MP.Pick(LANTERNS), RENDERGROUP_OPAQUE)
    if not IsValid(ent) then return end

    ent:SetModelScale(0.05, 0)

    H.lanterns[#H.lanterns + 1] = {
        ent = ent,
        born = CurTime(),
        ang = math.Rand(0, TAU),
        r = math.Rand(240, 420),
        h = math.Rand(80, 170),
        spd = math.Rand(0.22, 0.4) * (math.random() < 0.5 and -1 or 1),
        ph = math.Rand(0, TAU),
        fresh = true,
    }
end

function MP.LanternWoo()
    if #H.lanterns == 0 or MP.Suppressed() then return end

    local l = H.lanterns[math.random(#H.lanterns)]
    if not l or not l.pos then return end

    sound.Play("zpn/sfx/zpn_ghost_woow.wav", l.pos, 72, math.random(80, 95), 0.55)
end

local function Puff(pos, r, g, b)
    local em = MP.Emitter(H)
    if not em then return end

    for i = 1, 10 do
        local p = em:Add(MIST, pos + VectorRand() * 10)

        if p then
            p:SetVelocity(VectorRand() * 70)
            p:SetAirResistance(80)
            p:SetDieTime(math.Rand(0.8, 1.4))
            p:SetStartAlpha(110)
            p:SetEndAlpha(0)
            p:SetStartSize(math.Rand(10, 18))
            p:SetEndSize(math.Rand(40, 60))
            p:SetRoll(math.Rand(0, 360))
            p:SetColor(r, g, b)
            p:SetLighting(false)
        end
    end
end

local function UpdateLanterns(S, T, now, dt)
    if #H.lanterns == 0 then return end

    local ply = LocalPlayer()
    local center = IsValid(ply) and ply:GetPos() or EyePos()

    if H.orbit then
        H.orbit = LerpVector(math.min(dt * 2, 1), H.orbit, center)
    else
        H.orbit = center
    end

    local eye = EyePos()

    for i = #H.lanterns, 1, -1 do
        local l = H.lanterns[i]

        if not IsValid(l.ent) then
            table.remove(H.lanterns, i)
        else
            local age = now - l.born
            local pos

            if T >= C.Inhale and not l.leave and l.pos then
                l.leave = now
                l.from = l.pos
            end

            if l.leave then
                local u = math.Clamp((now - l.leave) / 2.6, 0, 1)
                local target = S.site + UP * 220
                local k = u * u
                local mid = (l.from + target) * 0.5 + UP * 700
                local a = l.from * ((1 - k) * (1 - k)) + mid * (2 * (1 - k) * k) + target * (k * k)
                pos = a

                if u >= 1 then
                    Puff(target, 255, 140, 40)
                    l.ent:Remove()
                    table.remove(H.lanterns, i)
                    pos = nil
                end
            else
                local a = l.ang + age * l.spd
                pos = H.orbit + Vector(math.cos(a) * l.r, math.sin(a) * l.r, l.h + math.sin(age * 1.3 + l.ph) * 18)
            end

            if pos then
                local grow = math.Clamp(age / 0.8, 0, 1)
                local look = (eye - pos):Angle()

                l.ent:SetModelScale(1.15 * (1 - (1 - grow) ^ 3), 0)
                l.ent:SetPos(pos)
                l.ent:SetAngles(Angle(math.sin(age * 2 + l.ph) * 6, look.y, math.sin(age * 1.6 + l.ph) * 8))
                l.pos = pos

                if l.fresh then
                    l.fresh = false
                    Puff(pos, 150, 110, 190)
                    sound.Play("zpn/sfx/zpn_ghost_puff.wav", pos, 70, math.random(90, 110), 0.5)
                end
            end
        end
    end
end

local function DrawLanterns(now)
    if #H.lanterns == 0 then return end

    render.SetMaterial(GLOW)

    local eye = EyePos()
    local best, bestd

    for _, l in ipairs(H.lanterns) do
        if l.pos then
            local flick = 0.75 + 0.25 * MP.Noise(l.ph * 10, now * 9)
            local k = math.min((now - l.born) / 0.8, 1) * flick

            spriteCol.r, spriteCol.g, spriteCol.b, spriteCol.a = 255 * k, 110 * k, 20 * k, 255
            render.DrawSprite(l.pos, 110, 90, spriteCol)
            spriteCol.r, spriteCol.g, spriteCol.b = 255 * k, 220 * k, 140 * k
            render.DrawSprite(l.pos, 26, 22, spriteCol)

            local d = l.pos:DistToSqr(eye)
            if bestd == nil or d < bestd then best, bestd = l, d end
        end
    end

    if best then
        local dl = DynamicLight(52740)
        if dl then
            dl.pos = best.pos
            dl.r, dl.g, dl.b = 255, 120, 30
            dl.brightness = 1.4
            dl.decay = 1000
            dl.size = 260
            dl.dietime = now + 0.1
        end
    end
end

function MP.Strike(power, spread)
    local S = MP.S
    if not S then return end

    local now = CurTime()
    local site = S.site
    local ang = math.Rand(0, TAU)
    local r = (spread or 0) * math.Rand(0.4, 1)
    local g = Ground(site.x + math.cos(ang) * r, site.y + math.sin(ang) * r, site.z, 200, 400) or site
    local bolt = { at = now, pos = g, seed = math.random(1, 9999), power = power or 1, top = g + Vector(math.Rand(-700, 700), math.Rand(-700, 700), 4200) }

    H.bolts[#H.bolts + 1] = bolt
    if #H.bolts > 6 then table.remove(H.bolts, 1) end

    if MP.Suppressed() then return end

    local d = EyePos():Distance(g)
    local near = 1 - math.Clamp(d / 9000, 0, 1)

    if d < 3500 then
        sound.Play(MP.Pick(ZAPS), g, 100, math.random(70, 85), 0.65)
        util.ScreenShake(EyePos(), 3 + 6 * near, 8, 0.8, 300)
    end

    timer.Simple(math.Clamp(d / 12000, 0, 1.6), function()
        if MP.S then MP.Play(MP.Pick(THUNDER), 0.2 + 0.35 * near, math.random(75, 95)) end
    end)

    if d > 9000 then return end

    local em = MP.Emitter(H)
    if not em then return end

    for i = 1, 26 do
        local p = em:Add(EMBER, g + UP * 8)

        if p then
            p:SetVelocity(VectorRand() * 260 + UP * 240)
            p:SetGravity(Vector(0, 0, -500))
            p:SetDieTime(math.Rand(0.5, 1.2))
            p:SetStartAlpha(255)
            p:SetEndAlpha(0)
            p:SetStartSize(math.Rand(4, 8))
            p:SetEndSize(1)
            p:SetColor(170, 255, 200)
            p:SetCollide(true)
            p:SetBounce(0.4)
        end
    end

    Dirt(g, 0.8)
end

local path = {}
for i = 1, 15 do path[i] = Vector(0, 0, 0) end

local function BoltPath(b, frame)
    local steps = 14

    for i = 0, steps do
        local u = i / steps
        local jitter = 260 * (1 - u) ^ 0.7
        local jx = (MP.Hash(b.seed + i * 3, frame) - 0.5) * 2 * jitter
        local jy = (MP.Hash(b.seed + i * 5 + 1, frame) - 0.5) * 2 * jitter

        if i == steps then jx, jy = 0, 0 end

        path[i + 1]:SetUnpacked(b.top.x + (b.pos.x - b.top.x) * u + jx, b.top.y + (b.pos.y - b.top.y) * u + jy, b.top.z + (b.pos.z - b.top.z) * u)
    end

    return steps + 1
end

local boltCol = Color(255, 255, 255, 255)

local function DrawBolts(now)
    if #H.bolts == 0 then return end

    for i, b in ipairs(H.bolts) do
        local age = now - b.at

        if age >= 0 and age < 2.2 and MP.Near(b.pos, 15000) then
            if age < 0.6 then
                local frame = math.floor(age * 14)
                local on = MP.Hash(b.seed + frame, 3) > 0.25
                local k = (on and 1 or 0.15) * (1 - age / 0.6) * b.power
                local n = BoltPath(b, frame)

                render.SetMaterial(GLOW)
                boltCol.r, boltCol.g, boltCol.b, boltCol.a = 90 * k, 255 * k, 150 * k, 255

                for j = 1, n - 1 do
                    render.DrawBeam(path[j], path[j + 1], 170 * k, 0, 1, boltCol)
                end

                render.SetMaterial(ELECTRIC)
                boltCol.r, boltCol.g, boltCol.b = math.min(220 * k, 255), 255 * math.min(k, 1), math.min(235 * k, 255)

                for j = 1, n - 1 do
                    render.DrawBeam(path[j], path[j + 1], 34 * math.min(k, 1.2), 0, 1, boltCol)
                end

                for f = 0, 1 do
                    local from = path[4 + f * 5]
                    local fx = (MP.Hash(b.seed + f, frame + 7) - 0.5) * 900
                    local fy = (MP.Hash(b.seed + f + 3, frame + 7) - 0.5) * 900
                    local prev = from

                    for s = 1, 4 do
                        local p = Vector(from.x + fx * s / 4 + (MP.Hash(s, frame + f) - 0.5) * 80, from.y + fy * s / 4 + (MP.Hash(s + 9, frame + f) - 0.5) * 80, from.z - 260 * s)
                        render.DrawBeam(prev, p, 16 * math.min(k, 1), 0, 1, boltCol)
                        prev = p
                    end
                end

                local dl = DynamicLight(52730 + i)
                if dl then
                    dl.pos = b.pos + UP * 80
                    dl.r, dl.g, dl.b = 140, 255, 190
                    dl.brightness = 6 * math.min(k, 1)
                    dl.decay = 4000
                    dl.size = 1800 * b.power
                    dl.dietime = now + 0.1
                end
            end

            local scorch = (1 - age / 2.2) * b.power
            render.SetMaterial(GLOW)
            spriteCol.r, spriteCol.g, spriteCol.b, spriteCol.a = 255 * scorch, 130 * scorch, 40 * scorch, 255
            scratch:SetUnpacked(b.pos.x, b.pos.y, b.pos.z + 10)
            render.DrawSprite(scratch, 160 * scorch, 90 * scorch, spriteCol)
        end
    end
end

local function Kick(power)
    if MP.Suppressed() or not MP.Outdoors(H, CurTime()) then return end

    local em = MP.Emitter(H)
    if not em then return end

    local eye = EyePos()

    for i = 1, math.floor(8 + 10 * power) do
        local ang = math.Rand(0, TAU)
        local dist = math.Rand(60, 700)
        local g = Ground(eye.x + math.cos(ang) * dist, eye.y + math.sin(ang) * dist, eye.z - 30, 60, 500)

        if g then
            local p = em:Add(MIST, g + UP * 4)

            if p then
                p:SetVelocity(Vector(math.Rand(-30, 30), math.Rand(-30, 30), math.Rand(30, 90)))
                p:SetGravity(Vector(0, 0, -40))
                p:SetAirResistance(60)
                p:SetDieTime(math.Rand(1.2, 2.2))
                p:SetStartAlpha(80)
                p:SetEndAlpha(0)
                p:SetStartSize(math.Rand(14, 24))
                p:SetEndSize(math.Rand(60, 100))
                p:SetRoll(math.Rand(0, 360))
                p:SetColor(96, 80, 70)
            end

            local c = em:Add(MP.Pick(CHUNKS), g + UP * 3)

            if c then
                c:SetVelocity(Vector(math.Rand(-40, 40), math.Rand(-40, 40), math.Rand(120, 220)))
                c:SetGravity(Vector(0, 0, -600))
                c:SetDieTime(math.Rand(0.8, 1.4))
                c:SetStartAlpha(255)
                c:SetEndAlpha(255)
                c:SetStartSize(math.Rand(1, 2))
                c:SetEndSize(1)
                c:SetRoll(math.Rand(0, 360))
                c:SetRollDelta(math.Rand(-8, 8))
                c:SetColor(70, 60, 50)
                c:SetCollide(true)
                c:SetBounce(0.3)
            end
        end
    end
end

local function Clear(all)
    for _, list in ipairs({ H.pumpkins, H.court, H.lanterns }) do
        for _, p in ipairs(list) do
            if IsValid(p.ent) then p.ent:Remove() end
        end
    end

    H.pumpkins = {}
    H.court = {}
    H.lanterns = {}
    H.swarms = {}
    H.souls = {}

    if all then
        H.rootSets = {}
        H.rootJobs = {}
        H.siteRoots = nil
        H.localRoots = nil
        H.bolts = {}
        H.spots = nil
        H.orbit = nil
        H.pillar = nil
    end
end

local function Think()
    local now = CurTime()
    local dt = math.min(FrameTime(), 0.1)
    local S = MP.S

    UpdatePillar(now, dt)

    if not S then
        if #H.court > 0 then UpdateCourt(99999, now, dt) end
        return
    end

    local T = now - S.t0

    if not MP.Suppressed() then
        Mist(T, now, dt)
    end

    GrowRoots(S, T)
    Embers(T, now, dt)
    UpdatePumpkins(T, now)
    UpdateCourt(T, now, dt)
    UpdateSouls(S, T, now, dt)
    UpdateLanterns(S, T, now, dt)
end

local function Draw(depth, sky)
    if depth or sky or MP.Suppressed() then return end

    local now = CurTime()
    local S = MP.S

    DrawPillar(now)
    DrawBolts(now)
    DrawSwarms(now)
    DrawPumpkins(now)
    DrawLanterns(now)

    if not S then return end

    local T = now - S.t0

    DrawRoots(T, now)
    DrawStar(S, T, now)
    DrawSouls(now)
end

hook.Add("MutinyPumpkin.Begin", "MutinyPumpkin.Harvest", function()
    Clear(true)
end)

hook.Add("MutinyPumpkin.Abort", "MutinyPumpkin.Harvest", function()
    Clear(true)
end)

hook.Add("MutinyPumpkin.End", "MutinyPumpkin.Harvest", function(S, quiet)
    for _, list in ipairs({ H.pumpkins, H.lanterns }) do
        for _, p in ipairs(list) do
            if IsValid(p.ent) then p.ent:Remove() end
        end
    end

    H.pumpkins = {}
    H.lanterns = {}
    H.swarms = {}
    H.souls = {}
    H.rootSets = {}
    H.rootJobs = {}
    H.siteRoots = nil
    H.localRoots = nil

    if quiet then Clear(true) end
end)

hook.Add("MutinyPumpkin.Toll", "MutinyPumpkin.Harvest", function(i)
    local S = MP.S

    if S and MP.Near(S.site, 7000) and not H.spots then
        H.spots = {}

        for k = 1, C.Tolls do
            H.spots[k] = CourtSpot(S, k)
        end
    end

    Summon(i)

    if i >= 8 then
        Kick(0.4 + 0.12 * (i - 8))
    end
end)

hook.Add("MutinyPumpkin.Erupt", "MutinyPumpkin.Harvest", function(S)
    local now = CurTime()

    local eye = EyePos()
    local order = {}

    for _, p in ipairs(H.pumpkins) do
        p.burstAt = now + 0.05 + math.Rand(0, 0.45)
        order[#order + 1] = p
    end

    table.sort(order, function(a, b) return a.pos:DistToSqr(eye) < b.pos:DistToSqr(eye) end)

    for k = 1, math.min(3, #order) do
        order[k].loud = true
    end

    for _, c in ipairs(H.court) do
        c.burnAt = now + math.Rand(0, 0.3)
    end

    for _, l in ipairs(H.lanterns) do
        if IsValid(l.ent) then
            if l.pos then Puff(l.pos, 255, 140, 40) end
            l.ent:Remove()
        end
    end

    H.lanterns = {}

    if S and not MP.Suppressed() then
        H.pillar = { at = now, site = S.site }

        local d = EyePos():Distance(S.site)
        MP.Loop("roar", "ambient/fire/fire_big_loop1.wav", 0.1 + 0.25 * (1 - math.Clamp(d / 8000, 0, 1)), 80, 0.3)
        Kick(1)
    end
end)

hook.Add("Think", "MutinyPumpkin.Harvest", MP.Guard("harvest", Think))
hook.Add("PostDrawTranslucentRenderables", "MutinyPumpkin.Harvest", MP.Guard("harvestdraw", Draw))

