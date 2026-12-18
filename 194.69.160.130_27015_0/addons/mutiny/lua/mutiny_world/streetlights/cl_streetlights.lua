-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/streetlights/cl_streetlights.lua
local ML = MutinyStreetlights
local C = ML.Colors
local W = ML.Witching
local B = ML.Boss
local NK = ML.Nuke

local SIZE = 256
local RANGE = 10000 * 10000
local NEAR = 2500 * 2500
local CLICK = 1500 * 1500
local HAUNT = 1200 * 1200
local PROXY = 16
local POOLS = 4
local POOL_RANGE = 3000 * 3000
local KEY = 16384
local SEGMENTS = 10
local TAU = math.pi * 2
local DOWN = Vector(0, 0, -1)
local WARM = Vector(C.warm.r, C.warm.g, C.warm.b)
local FALL = W.surge
local DARK = W.surge + W.fall
local WAKE = DARK + W.dark
local SETTLED = WAKE + W.wake

local SPARKS = { "ambient/energy/spark1.wav", "ambient/energy/spark2.wav", "ambient/energy/spark3.wav", "ambient/energy/spark4.wav", "ambient/energy/spark5.wav", "ambient/energy/spark6.wav" }
local BANGS = { "ambient/levels/labs/electric_explosion1.wav", "ambient/levels/labs/electric_explosion2.wav", "ambient/levels/labs/electric_explosion3.wav", "ambient/energy/zap1.wav", "ambient/energy/zap2.wav", "ambient/energy/zap3.wav" }
local TUBE = { 1, 0, 0.3, 1, 0, 0, 1, 0.4, 1 }

local fx = CreateClientConVar("mutiny_streetlight_fx", "1", true, false)

local halo = CreateMaterial("mutiny_streetlight_halo", "UnlitGeneric", {
    ["$basetexture"] = "sprites/light_glow03",
    ["$additive"] = "1",
    ["$vertexcolor"] = "1",
    ["$vertexalpha"] = "1",
    ["$ignorez"] = "1",
    ["$nocull"] = "1",
})

local arc = Material("trails/electric")

local centre, reach = ML.Centre, ML.Reach
local lamps = {}

for i, entry in ipairs(ML.Lamps) do
    local p = entry.pos
    local dx, dy = p.x - centre.x, p.y - centre.y

    lamps[i] = {
        pos = p,
        x = p.x,
        y = p.y,
        z = p.z,
        flicker = entry.flicker,
        spread = math.min(math.sqrt(dx * dx + dy * dy) / reach, 1),
        angle = math.atan2(dx, dy) % TAU,
        handle = util.GetPixelVisibleHandle(),
        level = 0,
        r = C.warm.r,
        g = C.warm.g,
        b = C.warm.b,
        tint = 0,
        flare = 0,
        pool = 0,
        dark = false,
        popped = 0,
        pop = 0,
        relit = -10,
        cooldown = 0,
    }
end

do
    local order = {}

    for i = 1, #lamps do
        order[i] = lamps[i]
    end

    table.sort(order, function(a, b) return a.angle < b.angle end)

    for rank, lamp in ipairs(order) do
        lamp.sweep = (rank - 1) / #order
    end
end

local bosses, ghosts = {}, {}
local seen = setmetatable({}, { __mode = "k" })
local ripples = {}
local bx, by, bz, bstate, bphase, bgrow, bent, bn = {}, {}, {}, {}, {}, {}, {}, 0
local gx, gy, gz, gn = {}, {}, {}, 0
local beamLamp, beamBoss, beamN = {}, {}, 0
local nextScan = 0
local primed = false
local budget = 0
local lastProgress
local point = Vector(0, 0, 0)
local tint = Color(255, 255, 255, 255)
local beamColor = Color(C.drain.r, C.drain.g, C.drain.b, 220)
local chosen = {}

local function Hash(a, b)
    local x = math.sin(a * 12.9898 + b * 78.233) * 43758.5453
    return x - math.floor(x)
end

local function Noise(a, t)
    local k = math.floor(t)
    local f = t - k
    local h = Hash(a, k)
    f = f * f * (3 - 2 * f)
    return h + (Hash(a, k + 1) - h) * f
end

local function Letter(pattern, now)
    local n = #pattern
    if n == 0 then return 1 end

    return (string.byte(pattern, math.floor(now * 10) % n + 1) - 97) / 12
end

local function Blend(lamp, color, k)
    if k <= 0 then return end
    if k > 1 then k = 1 end

    lamp.r = lamp.r + (color.r - lamp.r) * k
    lamp.g = lamp.g + (color.g - lamp.g) * k
    lamp.b = lamp.b + (color.b - lamp.b) * k
end

local function Near(lamp, eye, range)
    local dx, dy, dz = lamp.x - eye.x, lamp.y - eye.y, lamp.z - eye.z
    return dx * dx + dy * dy + dz * dz < range
end

local function Burst(lamp, big, eye, now, hold)
    if now < lamp.cooldown or budget <= 0 or not fx:GetBool() or not Near(lamp, eye, NEAR) then return end

    budget = budget - 1
    lamp.cooldown = now + hold

    local data = EffectData()
    data:SetOrigin(lamp.pos)
    data:SetNormal(DOWN)
    data:SetMagnitude(big and 4 or 2)
    data:SetScale(1)
    data:SetRadius(big and 8 or 4)
    util.Effect("Sparks", data)

    local list = big and BANGS or SPARKS
    sound.Play(list[math.random(#list)], lamp.pos, big and 80 or 70, math.random(92, 108), big and 0.8 or 0.5)
end

function ML.Ripple(pos, color, radius, speed, power)
    if #ripples >= 12 then
        table.remove(ripples, 1)
    end

    local now = CurTime()
    speed = math.max(speed, 1)

    ripples[#ripples + 1] = { x = pos.x, y = pos.y, z = pos.z, color = color, radius = radius, speed = speed, power = power, start = now, stop = now + radius / speed + 3 }
end

net.Receive("msl_fx", function()
    local pos = net.ReadVector()
    local color = net.ReadColor()
    local radius = net.ReadUInt(16)
    local speed = net.ReadUInt(16)
    local power = net.ReadFloat()

    ML.Ripple(pos, color, radius, speed, power)
end)

local tracked = { zpn_boss = {}, zpn_ghost = {} }

local function Track(ent)
    local set = IsValid(ent) and tracked[ent:GetClass()]
    if set then set[ent] = true end
end

hook.Add("OnEntityCreated", "MutinyStreetlights.Track", Track)
hook.Add("EntityRemoved", "MutinyStreetlights.Track", function(ent)
    tracked.zpn_boss[ent] = nil
    tracked.zpn_ghost[ent] = nil
end)

for class in pairs(tracked) do
    for _, ent in ipairs(ents.FindByClass(class)) do
        Track(ent)
    end
end

for _, path in ipairs(SPARKS) do util.PrecacheSound(path) end
for _, path in ipairs(BANGS) do util.PrecacheSound(path) end
util.PrecacheSound("buttons/lightswitch2.wav")

local function Collect(set, out)
    local n = 0
    for ent in pairs(set) do
        if IsValid(ent) then
            n = n + 1
            out[n] = ent
        else
            set[ent] = nil
        end
    end
    for i = n + 1, #out do
        out[i] = nil
    end
    return out
end

local function Scan(now)
    if now >= nextScan then
        nextScan = now + 0.25
        bosses = Collect(tracked.zpn_boss, bosses)
        ghosts = Collect(tracked.zpn_ghost, ghosts)
    end

    bn = 0

    for _, boss in ipairs(bosses) do
        if IsValid(boss) then
            local phase = boss:GetPhase()
            local memo = seen[boss]

            if memo == nil then
                memo = { born = primed and now or -1000, phase = phase }
                seen[boss] = memo
            elseif phase > memo.phase then
                memo.phase = phase
                ML.Ripple(boss:GetPos(), C.blood, 30000, 3500, 1.2)
            end

            local p = boss:GetPos()
            bn = bn + 1
            bx[bn], by[bn], bz[bn] = p.x, p.y, p.z
            bstate[bn] = boss:GetActionState()
            bphase[bn] = phase
            bgrow[bn] = math.Clamp((now - memo.born) / B.grow, 0, 1)
            bent[bn] = boss
        end
    end

    gn = 0

    for _, ghost in ipairs(ghosts) do
        if IsValid(ghost) and not ghost:IsDormant() then
            local p = ghost:GetPos()
            gn = gn + 1
            gx[gn], gy[gn], gz[gn] = p.x, p.y, p.z
        end
    end

    for i = #ripples, 1, -1 do
        if now > ripples[i].stop then
            table.remove(ripples, i)
        end
    end
end

local function Flash()
    local witching = istable(zpn) and zpn.Witching
    local state = istable(witching) and witching.Client
    if not istable(state) or not isnumber(state.flashAt) or state.flashAt < 0 then return 0 end

    local rise = 0.15
    local dt = RealTime() - state.flashAt
    if dt < 0 or dt > rise * 2 then return 0 end
    if dt < rise then return dt / rise end

    return 1 - (dt - rise) / rise
end

local function Harvest()
    local harvest = istable(zpn) and zpn.Harvest
    if not istable(harvest) or not isfunction(harvest.Showing) or not harvest.Showing() then return nil end

    local target = harvest.Target()
    local progress = target > 0 and math.Clamp(harvest.Total() / target, 0, 1) or 0
    local hold = istable(zpn.config) and istable(zpn.config.Harvest) and zpn.config.Harvest.HoldTime or 25

    return progress, harvest.IsActive(), harvest.Won(), math.Clamp((harvest.ResultTime() - CurTime()) / math.max(hold, 1), 0, 1)
end

local function Patch()
    local patch = istable(zpn) and zpn.Patch
    if not istable(patch) or not isfunction(patch.IsActive) or not patch.IsActive() then return nil end

    local p = GetGlobal2Vector("msl_patch", vector_origin)
    if p.x == 0 and p.y == 0 and p.z == 0 then return nil end

    return p
end

local nextFrame = 0

local function Frame()
    local now = CurTime()
    if now < nextFrame and now > nextFrame - 1 then return end
    nextFrame = now + 1 / 24

    if not GetGlobal2Bool("msl_on") then return end

    local eye = EyePos()
    local name = GetGlobal2String("msl_mode", "normal")
    local mode = ML.Modes[name] or ML.Modes.normal
    local from = GetGlobal2String("msl_from", "")
    local t = from == "" and 1e9 or now - GetGlobal2Float("msl_since", 0)
    local color = GetGlobal2Vector("msl_color", WARM)
    local cr, cg, cb = color:Unpack()
    local rest = math.max((string.byte(mode.rest or "m") - 97) / 12, 0.05)
    local steady = Letter(GetGlobal2String("msl_p13", "m"), now) / rest
    local flickering = Letter(GetGlobal2String("msl_p14", ML.Flicker), now) / rest
    local pool = mode.pool or 0
    local witching = name == "witching"
    local dawn = not witching and from == "witching" and t < ML.Dawn + 1
    local dying = name == "throes"
    local omen = name == "omen"
    local omenAt = GetGlobal2Float("msl_omen", 0)
    local dread = omenAt > 0 and math.Clamp(1 - (omenAt - now) / 70, 0, 1) or 0.6
    local flash = witching and Flash() or 0
    local progress, reaping, won, fade = Harvest()
    local patch = Patch()
    local nukeT0 = GetGlobal2Float("msl_nuke", 0)
    local nuke = string.sub(name, 1, 4) == "nuke" and name or nil
    local nt = nuke and now - nukeT0 or -1
    local NP = nuke and ML.Prelude() or nil
    local na = nuke and NP.buildup / 60 or 1
    local site = nuke and GetGlobal2Vector("msl_nuke_pos", vector_origin) or nil
    local siteKnown = site ~= nil and (site.x ~= 0 or site.y ~= 0 or site.z ~= 0)
    local seed = nuke and math.floor(nukeT0) or 0
    local nukeLeft = 1e9

    if nuke == "nukelive" and istable(NUKEDEFUSAL) and isnumber(NUKEDEFUSAL.EndTime) then
        nukeLeft = NUKEDEFUSAL.EndTime - now
    end

    if nuke == "nukeprelude" then
        pool = pool * math.Clamp((nt - 6 * na) / (18 * na), 0, 1)
    end

    local summon = name == "summon"
    local st, sumPos, sumFar, sumFrom, sumTo = 0, centre, 1, 11.6, 34

    if summon then
        st = now - GetGlobal2Float("msl_pumpkin", now)
        sumPos = GetGlobal2Vector("msl_pumpkin_pos", centre)

        local MPC = istable(MutinyPumpkin) and MutinyPumpkin.Config

        if MPC then
            sumFrom, sumTo = MPC.DarkFrom or sumFrom, MPC.DarkTo or sumTo
        end

        for k = 1, #lamps do
            local dx, dy = lamps[k].x - sumPos.x, lamps[k].y - sumPos.y
            sumFar = math.max(sumFar, math.sqrt(dx * dx + dy * dy))
        end
    end

    local haunt = witching and ML.Ghost.witching or ML.Ghost.radius
    local haunt2 = haunt * haunt
    local window = math.floor(now / W.pass)
    local sweep = now - window * W.pass
    local passing = witching and t > SETTLED and sweep > 10 and sweep < 22
    local passX, passY, front = 0, 0, 0

    if passing then
        local ang = Hash(window, 3) * TAU
        passX, passY = math.cos(ang), math.sin(ang)
        front = -reach + (sweep - 10) / 12 * 2 * reach
    end

    Scan(now)
    budget = 2
    beamN = 0

    if progress and reaping then
        if lastProgress and progress > lastProgress then
            for _, mark in ipairs(ML.Milestones) do
                if lastProgress < mark and progress >= mark then
                    ML.Ripple(centre, C.soul, 30000, 2500, 1)
                end
            end
        end

        lastProgress = progress
    else
        lastProgress = nil
    end

    for i = 1, #lamps do
        local lamp = lamps[i]
        local level = lamp.flicker and flickering or steady
        local dark, pop = false, 2
        local stormFlash = false

        if level > 1.8 then level = 1.8 end

        local baked = level

        lamp.r, lamp.g, lamp.b = cr, cg, cb
        lamp.tint = 0
        lamp.flare = 0

        if witching then
            level = 0.85 + 0.25 * math.sin(now * 1.05 + i * 2.4)

            if t < FALL then
                local k = t / FALL
                level = 1 + 0.8 * k
                Blend(lamp, C.warm, 1 - k)
                Blend(lamp, C.white, 0.5 * k)
            elseif t < SETTLED then
                local die = FALL + W.fall * lamp.spread

                if t < die then
                    level = 1.1 * (0.55 + 0.45 * Noise(i, now * 9))
                    Blend(lamp, C.warm, 0.85)
                elseif t < WAKE + W.wake * Hash(i, 7) then
                    dark = true
                end
            else
                if passing then
                    local gap = math.abs((lamp.x - centre.x) * passX + (lamp.y - centre.y) * passY - front)

                    if gap < 700 then
                        level = level * (0.05 + 0.95 * (gap / 700) ^ 2)
                    end
                end

                if flash > 0 then
                    level = level + flash * 1.2
                    Blend(lamp, C.white, flash * 0.8)
                end
            end
        elseif dawn then
            if t < ML.Dawn * lamp.spread then
                dark, pop = true, 0
            else
                level = math.max(level, 1)
            end
        end

        if nuke == "nukeprelude" then
            local lockAt = NP.revealAt + NK.lock

            if nt < lockAt then
                local blowAt

                if Hash(i + 0.25, seed) < NK.blowShare then
                    blowAt = NK.blowStart * na + (NP.buildup - NK.drop - NK.blowStart * na) * Hash(i, seed) ^ 0.55
                else
                    blowAt = NP.buildup - NK.drop + 2.5 * lamp.spread
                end

                if nt >= blowAt then
                    dark, pop = true, 2
                    stormFlash = nt >= NP.stormAt and nt < NP.revealAt and baked > 1.5
                else
                    local k = math.Clamp((nt - 6 * na) / (18 * na), 0, 1)
                    local period = nt < 24 * na and 5.2 or nt < 40 * na and 2.8 or nt < 52 * na and 1.6 or 0.6
                    local beat = math.floor(nt / period)
                    local frac = nt / period - beat

                    Blend(lamp, (beat + i) % 2 == 0 and C.alert or C.hazard, k)
                    lamp.tint = k

                    if nt >= 24 * na and frac < 0.15 then
                        level = level * (1 + 0.9 * (1 - frac / 0.15))
                    end
                end
            else
                Blend(lamp, C.hazard, 1)
                Blend(lamp, C.gold, math.max(0, 1 - (nt - lockAt) / 4))
                lamp.tint = 1
                level = math.max(level, 1)
            end
        elseif nuke == "nukelive" then
            Blend(lamp, C.hazard, 1)
            lamp.tint = 0.8

            if siteKnown then
                local dx, dy, dz = lamp.x - site.x, lamp.y - site.y, lamp.z - site.z
                local d = math.sqrt(dx * dx + dy * dy + dz * dz)

                if d < NK.site then
                    local k = 1 - d / NK.site
                    Blend(lamp, C.alert, k * 0.8)
                    lamp.tint = 1
                    level = level * (1 + 0.9 * k * math.max(0, math.sin(now * 4 - d / 220)) ^ 8)
                end
            end

            if nukeLeft < 30 then
                level = level * (Hash(i, math.floor(now * 6)) < 0.5 and 1.6 or 0.3)
                Blend(lamp, C.alert, 0.7)
            end
        elseif nuke == "nukedead" then
            if siteKnown then
                local dx, dy, dz = lamp.x - site.x, lamp.y - site.y, lamp.z - site.z

                if t > math.sqrt(dx * dx + dy * dy + dz * dz) / 3000 then
                    dark, pop = true, 2
                end
            else
                dark, pop = true, 2
            end
        end

        if summon then
            local dx, dy = lamp.x - sumPos.x, lamp.y - sumPos.y
            local u = math.min(math.sqrt(dx * dx + dy * dy) / sumFar, 1)
            local dieAt = sumFrom + (sumTo - sumFrom) * u ^ 0.8 + 1.4 * Hash(i, 3)
            local k = math.Clamp((st - 3) / 8, 0, 1)

            Blend(lamp, C.pumpkin, 0.75 * k)
            lamp.tint = 0.5 * k

            if st >= dieAt then
                dark, pop = true, Hash(i, 5) < 0.3 and 2 or 0
            elseif st > dieAt - 5 then
                level = level * (0.2 + 0.8 * Noise(i, now * 11))
            else
                level = level * (0.75 + 0.25 * Noise(i, now * 3))
            end
        end

        if omen then
            if Hash(i + 0.5, math.floor(now * 4)) < 0.02 + 0.3 * dread * dread then
                level = level * 0.12
            end

            Blend(lamp, C.violet, 0.3 * dread)
            lamp.tint = 0.3 * dread
        end

        if progress then
            if reaping then
                if lamp.sweep < progress then
                    Blend(lamp, C.soul, 1)
                    lamp.tint = 1
                    level = level * (0.9 + 0.12 * math.sin(now * 3 + i))

                    if lamp.sweep > progress - 0.05 then
                        level = level * 1.45
                    end
                end
            elseif won then
                local wave = 0.5 + 0.5 * math.sin(now * 5 - lamp.spread * 12)
                Blend(lamp, C.soul, 1)
                Blend(lamp, C.gold, wave)
                lamp.tint = 1
                level = level * (1 + 0.4 * wave)
            elseif lamp.sweep < progress then
                Blend(lamp, C.soul, fade)
                lamp.tint = fade

                if Hash(i, math.floor(now * 6)) < 0.25 * fade then
                    level = level * 0.2
                end
            end
        end

        if patch then
            local dx, dy, dz = lamp.x - patch.x, lamp.y - patch.y, lamp.z - patch.z
            local d = math.sqrt(dx * dx + dy * dy + dz * dz)

            if d < ML.Patch.radius then
                local k = 1 - d / ML.Patch.radius
                Blend(lamp, C.pumpkin, k * 1.6)
                lamp.tint = math.max(lamp.tint, k)
                level = level * (1 + 0.9 * k * math.max(0, math.sin(now * 3 + d / 260)) ^ 6)

                if d < ML.Patch.heart then
                    level = level * (1.25 + 0.1 * math.sin(now * 2))
                end
            end
        end

        for k = 1, bn do
            local dx, dy, dz = lamp.x - bx[k], lamp.y - by[k], lamp.z - bz[k]
            local d = math.sqrt(dx * dx + dy * dy + dz * dz)

            if bstate[k] == 4 then
                if dying and d < B.unrest then
                    if d < B.dead then
                        if Hash(i, math.floor(now * 7)) < 0.75 then
                            dark, pop = true, 1
                        end
                    else
                        level = level * (Noise(i, now * 15) > 0.45 and 1.5 or 0.1)
                    end

                    Blend(lamp, C.throes, 0.6)
                end
            elseif d < B.dead * bgrow[k] then
                dark, pop = true, 2
            else
                if d < B.unrest then
                    local u = 1 - (d - B.dead) / (B.unrest - B.dead)
                    level = level * (1 - math.min(u, 1) * 0.75 * (1 - Noise(i, now * (4 + 3 * bphase[k]))))
                    Blend(lamp, C.blood, u * 0.6)
                    lamp.tint = math.max(lamp.tint, u * 0.6)
                end

                if bstate[k] == 3 and d < B.feed then
                    level = level * (0.35 + 0.65 * Noise(i, now * 20))
                    Blend(lamp, C.drain, 0.9)
                    lamp.tint = 1
                    beamN = beamN + 1
                    beamLamp[beamN], beamBoss[beamN] = i, k
                end
            end
        end

        for k = 1, gn do
            local dx, dy, dz = lamp.x - gx[k], lamp.y - gy[k], lamp.z - gz[k]
            local d2 = dx * dx + dy * dy + dz * dz

            if d2 < haunt2 then
                local u = 1 - math.sqrt(d2) / haunt
                local n = Noise(i * 3 + k, now * 14)

                if n < 0.2 + 0.35 * u then
                    level = level * 0.05

                    if Near(lamp, eye, HAUNT) then
                        Burst(lamp, false, eye, now, 2.5)
                    end
                else
                    level = level * (0.7 + 0.6 * n)
                end

                Blend(lamp, C.ghost, u)
                lamp.tint = math.max(lamp.tint, u * 0.8)
                break
            end
        end

        for k = 1, #ripples do
            local ripple = ripples[k]
            local dx, dy, dz = lamp.x - ripple.x, lamp.y - ripple.y, lamp.z - ripple.z
            local d = math.sqrt(dx * dx + dy * dy + dz * dz)

            if d <= ripple.radius then
                local width = ripple.power > 0 and 0.2 or 0.8
                local dt = now - ripple.start - d / ripple.speed

                if dt > -3 * width and dt < 3 * width then
                    local e = math.exp(-(dt / width) ^ 2)

                    if ripple.power > 0 then
                        level = level + ripple.power * e * 1.2
                        Blend(lamp, ripple.color, e)
                        lamp.flare = lamp.flare + ripple.power * e
                        lamp.tint = math.max(lamp.tint, e)
                    else
                        level = level * math.max(1 + ripple.power * e, 0)
                    end
                end
            end
        end

        if not primed then
            lamp.dark = dark
        elseif dark ~= lamp.dark then
            lamp.dark = dark

            if dark then
                lamp.popped, lamp.pop = now, pop

                if pop > 0 then
                    Burst(lamp, pop > 1, eye, now, pop > 1 and 1.2 or 0.6)
                end
            else
                lamp.relit = now

                if lamp.pop ~= 1 and now > lamp.cooldown and fx:GetBool() and Near(lamp, eye, CLICK) then
                    lamp.cooldown = now + 0.3
                    sound.Play("buttons/lightswitch2.wav", lamp.pos, 65, math.random(85, 100), 0.35)
                end
            end
        end

        if lamp.dark then
            if lamp.pop > 0 and now - lamp.popped < 0.12 then
                level = 2
                Blend(lamp, C.white, 0.7)
            else
                level = 0
            end

            lamp.tint = 0
            lamp.flare = 0
        elseif now - lamp.relit < 0.81 then
            level = level * TUBE[math.Clamp(math.floor((now - lamp.relit) / 0.09) + 1, 1, #TUBE)]
        end

        if stormFlash then
            level = 2
            Blend(lamp, C.white, 0.8)
        end

        if level < 0 then level = 0 end

        local lit = math.min(level, 1.5)
        lamp.level = level
        lamp.pool = pool * lit + lamp.tint * 0.55 * lit + lamp.flare
    end

    primed = true

    if not fx:GetBool() then return end

    local count = 0

    for i = 1, #lamps do
        local lamp = lamps[i]

        if lamp.pool > 0.05 and Near(lamp, eye, POOL_RANGE) then
            local dx, dy, dz = lamp.x - eye.x, lamp.y - eye.y, lamp.z - eye.z
            local d2 = dx * dx + dy * dy + dz * dz
            local slot = count + 1

            if count >= POOLS then
                slot = nil

                for s = 1, POOLS do
                    if d2 < chosen[s].d2 and (slot == nil or chosen[s].d2 > chosen[slot].d2) then
                        slot = s
                    end
                end
            else
                count = count + 1
                chosen[slot] = chosen[slot] or {}
            end

            if slot then
                chosen[slot].lamp, chosen[slot].d2, chosen[slot].index = lamp, d2, i
            end
        end
    end

    for s = 1, count do
        local lamp = chosen[s].lamp
        local light = DynamicLight(KEY + chosen[s].index)

        if light then
            local k = math.min(lamp.pool, 2) * 0.35
            light.Pos = lamp.pos
            light.r = lamp.r * k
            light.g = lamp.g * k
            light.b = lamp.b * k
            light.Brightness = 1
            light.Decay = 0
            light.Size = 520 + 160 * math.min(lamp.pool, 1)
            light.DieTime = now + 0.12
        end
    end
end

local function Beams(now)
    if beamN == 0 or not fx:GetBool() then return end

    render.SetMaterial(arc)

    local slot = math.floor(now * 20)

    for k = 1, beamN do
        local lamp = lamps[beamLamp[k]]
        local boss = bent[beamBoss[k]]

        if IsValid(boss) and not lamp.dark then
            local target = boss:WorldSpaceCenter()
            local sx, sy, sz = lamp.x, lamp.y, lamp.z
            local tx, ty, tz = target.x, target.y, target.z

            render.StartBeam(SEGMENTS + 1)

            for s = 0, SEGMENTS do
                local f = s / SEGMENTS
                local j = 70 * math.sin(f * math.pi)
                local seed = beamLamp[k] * 31 + s
                point:SetUnpacked(sx + (tx - sx) * f + (Hash(seed, slot) - 0.5) * 2 * j, sy + (ty - sy) * f + (Hash(seed + 7, slot) - 0.5) * 2 * j, sz + (tz - sz) * f + (Hash(seed + 13, slot) - 0.5) * 2 * j)
                render.AddBeam(point, 10 + 14 * lamp.level, f * 4 + now * 3, beamColor)
            end

            render.EndBeam()
        end
    end
end

local function Draw(depth, sky)
    if depth or sky or not GetGlobal2Bool("msl_on") then return end

    local ex, ey, ez = EyePos():Unpack()
    local vx, vy, vz = EyeVector():Unpack()
    local now = CurTime()

    render.SetMaterial(halo)

    for i = 1, #lamps do
        local lamp = lamps[i]
        local level = lamp.level

        if level > 0.01 then
            local dx, dy, dz = lamp.x - ex, lamp.y - ey, lamp.z - ez

            if dx * dx + dy * dy + dz * dz < RANGE and dx * vx + dy * vy + dz * vz > -PROXY then
                local visible = util.PixelVisible(lamp.pos, PROXY, lamp.handle)

                if visible > 0 then
                    local shimmer = math.min(1, 1 + 0.25 * math.sin(now * 2 + i * 363))
                    local size = SIZE * math.Clamp(level, 1, 2.2)
                    tint.r, tint.g, tint.b = lamp.r, lamp.g, lamp.b
                    tint.a = 255 * math.min(level, 1) * visible * shimmer
                    render.DrawSprite(lamp.pos, size, size, tint)
                end
            end
        end
    end

    Beams(now)
end

local function Guard(fn)
    return function(...)
        if ML.Broken then return end

        local ok, err = pcall(fn, ...)

        if not ok then
            ML.Broken = tostring(err)
            ErrorNoHalt("[MutinyStreetlights] " .. ML.Broken .. "\n")
        end
    end
end

ML.Broken = nil

hook.Add("Think", "MutinyStreetlights", Guard(Frame))
hook.Add("PostDrawTranslucentRenderables", "MutinyStreetlightHalos", Guard(Draw))

