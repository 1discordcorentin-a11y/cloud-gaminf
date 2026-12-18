-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/seasonal/cl_halloween_pet_fx.lua
local old = PetFXHauntedV2
if old and old.Shutdown then old.Shutdown() end
local enabled = CreateClientConVar("pet_halloween_effects", "1", true, false, "Show subtle Haunted pet effects", 0, 1)
local lightsEnabled = CreateClientConVar("pet_halloween_lights", "1", true, false, "Show small Haunted pet lights", 0, 1)
local soundsEnabled = CreateClientConVar("pet_halloween_sounds", "1", true, false, "Play occasional Haunted pet signature sounds", 0, 1)
local state = {Version = 8, Clock = "RealTime", Backend = "motes"}
PetFXHauntedV2 = state

local sin, cos, pi, min, max, Rand, atan2, sqrt = math.sin, math.cos, math.pi, math.min, math.max, math.Rand, math.atan2, math.sqrt
local FX_RANGE, FULL_RANGE, LIGHT_RANGE = 950, 520, 600
local MAX_RATE, MAX_ACTIVE, MAX_LIGHTS = 90, 160, 4
local LIGHT_BASE, PREVIEW_SCALE = 731000, 2.4
local matGlow = Material("sprites/light_glow02_add")
local matRay = Material("trails/laser")
local matBubble = Material("effects/bubble")
local matPebble = Material("effects/fleck_cement1")
local matCandy = Material("sprites/sent_ball")
local smokeMats, flameMats = {}, {}
for i = 1, 16 do smokeMats[i] = Material(string.format("particle/smokesprites_%04d", i)) end
for i = 1, 5 do flameMats[i] = Material("particles/flamelet" .. i) end
local CANDY = {Color(255, 92, 160), Color(120, 232, 120), Color(255, 214, 74), Color(110, 180, 255), Color(255, 140, 60)}
local WHITE = Color(255, 255, 255)
local zero = Vector(0, 0, 0)

local SPECIES = {
    werewolfpup = {look = "mist", anchor = {bone = "head", offset = Vector(8.32, 0, -0.62), fallback = Vector(13.52, 0, 12.8)}, color = Color(214, 226, 238), accent = Color(236, 242, 248), glintColor = Color(255, 232, 190), light = 0.18, lightColor = Color(223, 191, 137), signature = "howl", signatureCount = 3, sigSound = "npc/fast_zombie/fz_alert_far1.wav", pitch = 80, glints = {{bone = "head", offset = Vector(6.2795, 4.2778, 2.3678), fallback = Vector(11.4795, 4.2778, 15.7878)}, {bone = "head", offset = Vector(6.2795, -4.2778, 2.3678), fallback = Vector(11.4795, -4.2778, 15.7878)}}},
    candygolem = {look = "candy", anchor = {bone = "candy", offset = Vector(0, 0, 4.6885), fallback = Vector(0, 0, 18.6885)}, color = Color(255, 214, 120), accent = Color(255, 236, 190), light = 0.22, lightColor = Color(239, 188, 113), signature = "spill", signatureCount = 3, sigSound = "ambient/levels/labs/coinslot1.wav", pitch = 112},
    nightmarepony = {look = "flame", anchor = {bone = "mane", offset = Vector(-3.6142, 0, 7.3085), fallback = Vector(4.78579, 0, 29.3013)}, color = Color(255, 150, 60), accent = Color(255, 211, 128), light = 0.25, lightColor = Color(233, 151, 80), signature = "rear", signatureCount = 4, sigSound = "ambient/energy/whiteflash.wav", pitch = 95},
    gargoyle = {look = "dust", anchor = {bone = "wing_l", offset = Vector(-4, 10.2, 6.7339), fallback = Vector(-6, 12.8, 19.3839)}, color = Color(150, 150, 158), accent = Color(207, 190, 153), light = 0.1, signature = "wings_unfurl", signatureCount = 2, sigSound = "npc/antlion_guard/growl_idle.wav", pitch = 115, wings = {{bone = "wing_l", offset = Vector(-4, 10.2, 6.7339), fallback = Vector(-6, 12.8, 19.3839)}, {bone = "wing_r", offset = Vector(-4, -10.2, 6.7375), fallback = Vector(-6, -12.8, 19.3875)}}},
    bonebowl = {look = "bubble", anchor = {bone = "water", offset = Vector(0, 0, 0.25), fallback = Vector(0, 0, 14.95)}, color = Color(167, 211, 216), accent = Color(225, 243, 245), light = 0.16, signature = "bubble", signatureCount = 3, sigSound = "ambient/water/drip2.wav", pitch = 110},
    bansheekitten = {look = "wisp", anchor = {bone = "tail", offset = Vector(-3, 0, 0.75), fallback = Vector(-9, 0, 5)}, ringAnchor = {bone = "head", offset = Vector(2, 0, 2), fallback = Vector(6, 0, 16)}, color = Color(190, 214, 240), accent = Color(170, 225, 255), flow = Vector(-2.4, 0, 1.4), light = 0.1, signature = "wail", signatureCount = 2, sigSound = "ambient/creatures/town_moan1.wav", pitch = 125, ribbon = true},
    mummycat = {look = "wisp", anchor = {bone = "head", offset = Vector(0, 0, 0), fallback = Vector(9, 0, 15)}, color = Color(170, 197, 145), accent = Color(205, 210, 167), flow = Vector(1, 0, 2), light = 0.14, signature = "unravel", signatureCount = 3, sigSound = "npc/headcrab/alert1.wav", pitch = 135},
    cursedteddy = {look = "wisp", anchor = {bone = "body", offset = Vector(0, 0, 3), fallback = Vector(0, 0, 12)}, color = Color(150, 130, 160), accent = Color(220, 201, 179), flow = Vector(0, 0, 1.4), light = 0.1, signature = "head_tilt", signatureCount = 2, sigSound = "ambient/creatures/teddy.wav", pitch = 90},
    lanternspider = {look = "flame", small = true, anchor = {bone = "body", offset = Vector(0, 0, 2), fallback = Vector(5, 0, 10)}, color = Color(255, 170, 80), accent = Color(237, 204, 144), light = 0.22, lightColor = Color(232, 169, 94), signature = "flare", signatureCount = 3, sigSound = "npc/antlion/distract1.wav", pitch = 110},
    frankenbunny = {look = "zap", anchor = {bone = "head", offset = Vector(0, 0, 0), fallback = Vector(1.6, 0, 14)}, color = Color(150, 220, 255), accent = Color(220, 240, 255), light = 0.18, lightColor = Color(144, 200, 208), signature = "zap", signatureCount = 4, sigSound = "ambient/energy/zap1.wav", pitch = 110},
    wispswarm = {look = "wisp", anchor = {bone = "body", offset = Vector(0, 0, 0), fallback = Vector(0, 0, 10)}, color = Color(187, 173, 211), accent = Color(176, 209, 199), flow = Vector(0, 0, 1.4), light = 0.14, signature = "scatter", signatureCount = 3, sigSound = "ambient/levels/citadel/strange_talk3.wav", pitch = 140, ribbon = true},
    plaguecrow = {look = "wisp", anchor = {bone = "body", offset = Vector(0, 0, 2), fallback = Vector(0, 0, 10)}, color = Color(130, 150, 120), accent = Color(172, 186, 165), flow = Vector(-1, 0, 1), light = 0.1, signature = "caw", signatureCount = 2, sigSound = "npc/crow/alert1.wav", pitch = 100}
}
local TIER = {Common = {tone = .90}, Uncommon = {tone = .92}, Rare = {tone = .95}, Epic = {tone = .98}, Legendary = {tone = 1}, Glitched = {tone = 1.02}, Mythical = {tone = 1.04}}
local entities = setmetatable({}, {__mode = "k"})
local timestamps, activeLights = {}, {}
state.EmissionTimes = timestamps
local nextScan, lastTime, lastSound, activeCount = 0, 0, 0, 0
local stats = {emitted = 0, denied = 0, signatures = 0}
local viewPos, viewRight, viewUp, viewFrame, previewing = Vector(), Vector(0, 1, 0), Vector(0, 0, 1), -1, false

local function Clamp(n, a, b) return max(a, min(b, n)) end
local function Finite(n) return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge end
local function ValidVector(v) return v and Finite(v.x) and Finite(v.y) and Finite(v.z) end
local function Fade(ent) local v = ent.DPets_ViewFade or 1 return Finite(v) and Clamp(v, 0, 1) or 0 end
local function RandVec(r) return Vector(Rand(-r, r), Rand(-r, r), Rand(-r, r)) end

local function ClearLight(id)
    if not id or not activeLights[id] then return end
    local light = DynamicLight(id)
    if light then light.brightness = 0 light.size = 0 light.dietime = CurTime() end
    activeLights[id] = nil
end

local function KillMotes(st)
    if st and st.motes then activeCount = max(0, activeCount - #st.motes) st.motes = {} end
end

function state.Shutdown()
    for _, st in pairs(entities) do KillMotes(st) end
    activeCount = 0
    for id in pairs(activeLights) do ClearLight(id) end
end

function state.GetStats()
    local ids = {}
    for id in pairs(activeLights) do ids[#ids + 1] = id end
    return {emitted = stats.emitted, denied = stats.denied, signatures = stats.signatures, trackedParticles = activeCount,
        lights = #ids, lightIDs = ids, rateLimit = MAX_RATE, activeLimit = MAX_ACTIVE, version = state.Version, clock = state.Clock, backend = state.Backend}
end

local function BoneFrame(ent, st, anchor)
    local cached = st.cache[anchor]
    if cached then return cached[1], cached[2] end
    local bone = st.bones[anchor.bone]
    if bone == nil then bone = ent:LookupBone(anchor.bone) or false st.bones[anchor.bone] = bone end
    local matrix = bone and ent:GetBoneMatrix(bone)
    local position, direction
    if matrix then
        position = matrix * anchor.offset
        if ValidVector(position) then
            local origin = matrix:GetTranslation()
            direction = function(v) return matrix * v - origin end
        end
    end
    if not direction then
        local scale, origin = st.scale, ent:GetPos()
        position = ent:LocalToWorld(anchor.fallback * scale)
        direction = function(v) return ent:LocalToWorld(v * scale) - origin end
    end
    st.cache[anchor] = {position, direction}
    return position, direction
end

local function Additive(c, alpha)
    local k = Clamp(alpha / 255, 0, 1)
    return Color(c.r * k, c.g * k, c.b * k, 255)
end

local function Lift(at, d)
    local dir = viewPos - at
    local len = dir:Length()
    if len < .001 then return at end
    return at + dir * (min(d, len * .5) / len)
end

local function Facing(p)
    local n = viewPos - p
    n:Normalize()
    return n
end

local function Sprite(at, w, h, c)
    if previewing then render.DrawQuadEasy(at, Facing(at), w, h, c, 0) else render.DrawSprite(at, w, h, c) end
end

local function Ray(at, dir, length, width, c, alpha)
    if alpha < 1 then return end
    local col = Color(c.r, c.g, c.b, Clamp(alpha, 0, 255))
    render.SetMaterial(matRay)
    render.StartBeam(3)
    render.AddBeam(at - dir * length, 0, 0, col)
    render.AddBeam(at, width, .5, col)
    render.AddBeam(at + dir * length, 0, 1, col)
    render.EndBeam()
end

local function Streak(from, to, width, c, alpha)
    if alpha < 1 then return end
    render.SetMaterial(matRay)
    render.StartBeam(2)
    render.AddBeam(from, 0, 0, Color(c.r, c.g, c.b, 0))
    render.AddBeam(to, width, 1, Color(c.r, c.g, c.b, Clamp(alpha, 0, 255)))
    render.EndBeam()
end

local function Glint(at, size, c, alpha, rays, spin)
    if alpha < 1 or size <= 0 then return end
    at = Lift(at, size * .75)
    render.SetMaterial(matGlow)
    Sprite(at, size, size, Additive(c, alpha * .75))
    local hot = Additive(Color(c.r + (255 - c.r) * .7, c.g + (255 - c.g) * .7, c.b + (255 - c.b) * .7), alpha)
    Sprite(at, size * .5, size * .5, hot)
    Sprite(at, size * .28, size * .28, hot)
    if rays <= 0 then return end
    local d1 = viewRight * cos(spin) + viewUp * sin(spin)
    local d2 = viewRight * -sin(spin) + viewUp * cos(spin)
    Ray(at, d1, size * 1.7 * rays, size * .1, c, alpha)
    Ray(at, d2, size * 1.1 * rays, size * .08, c, alpha * .85)
end

local function Arc(center, radius, from, span, width, c, alpha, segments)
    if alpha < 1 then return end
    local col = Color(c.r, c.g, c.b, Clamp(alpha, 0, 255))
    render.SetMaterial(matRay)
    render.StartBeam(segments + 1)
    for j = 0, segments do
        local a = from + span * j / segments
        local taper = sin(pi * j / segments)
        render.AddBeam(center + viewRight * (cos(a) * radius) + viewUp * (sin(a) * radius), width * taper, j / segments, col)
    end
    render.EndBeam()
end

local function Spend(now)
    if #timestamps >= MAX_RATE or activeCount >= MAX_ACTIVE then stats.denied = stats.denied + 1 return false end
    timestamps[#timestamps + 1] = now
    stats.emitted = stats.emitted + 1
    return true
end

local function Add(ent, st, spec, m, now)
    if not Spend(now) then return end
    m.spec, m.born, m.base = spec, now, BoneFrame(ent, st, spec)
    m.off, m.lv, m.wv, m.g, m.attach = m.off or zero, m.lv or zero, m.wv or zero, m.g or 0, m.attach or 1
    st.motes[#st.motes + 1] = m
    activeCount = activeCount + 1
end

local function Smoke(ent, st, spec, c, now, lv, wv, s0, s1, alpha, life, attach)
    Add(ent, st, spec, {kind = "smoke", mat = smokeMats[math.random(16)], off = RandVec(.6), lv = lv, wv = wv, life = life, s0 = s0 * st.vs, s1 = s1 * st.vs, a = alpha, c = c, roll = Rand(0, 360), spin = Rand(-30, 30), attach = attach}, now)
end

local function Flame(ent, st, spec, now, r, power)
    local p = power or 1
    Add(ent, st, spec, {kind = "flame", mat = flameMats[math.random(5)], off = RandVec(r), wv = Vector(Rand(-1, 1), Rand(-1, 1), Rand(7, 11) * p) * st.scale, life = Rand(.32, .48), s0 = Rand(2.2, 3) * st.vs * p, s1 = .5 * st.vs, a = 230, c = WHITE, roll = Rand(0, 360), spin = Rand(-120, 120)}, now)
end

local function Ember(ent, st, spec, c, now, power)
    local p = power or 1
    Add(ent, st, spec, {kind = "ember", off = RandVec(1), wv = Vector(Rand(-4, 4) * p, Rand(-4, 4) * p, Rand(12, 18) * p) * st.scale, g = 6 * st.scale, life = Rand(.7, 1), s0 = .3 * st.vs, a = 255, c = c, attach = .7}, now)
end

local function Candy(ent, st, spec, now, power)
    local p = power or 1
    Add(ent, st, spec, {kind = "candy", off = RandVec(1.5), wv = Vector(Rand(-6, 6) * p, Rand(-6, 6) * p, Rand(18, 24) * p) * st.scale, g = -60 * st.scale, life = .7, s0 = Rand(.7, 1) * st.vs, a = 255, c = CANDY[math.random(#CANDY)], roll = Rand(0, 360), spin = Rand(-400, 400), attach = .5}, now)
end

local function Twinkle(ent, st, spec, c, now, r)
    Add(ent, st, spec, {kind = "twinkle", off = RandVec(r), life = Rand(.35, .55), s0 = Rand(1.6, 2.3) * st.vs, a = 255, c = c, roll = Rand(0, pi)}, now)
end

local function Bubble(ent, st, spec, now, r, power)
    Add(ent, st, spec, {kind = "bubble", off = RandVec(r), wv = Vector(0, 0, Rand(4, 6.5) * (power or 1)) * st.scale, life = Rand(.9, 1.3), s0 = Rand(.6, 1.05) * st.vs, a = 230, c = WHITE, roll = Rand(0, 6.28)}, now)
end

local function Pebble(ent, st, spec, now, power)
    local p = power or 1
    Add(ent, st, spec, {kind = "pebble", off = RandVec(1.5), wv = Vector(Rand(-3, 3) * p, Rand(-3, 3) * p, Rand(-1, 3) * p) * st.scale, g = -120 * st.scale, life = Rand(.45, .6), s0 = Rand(.45, .7) * st.vs, a = 255, c = Color(150, 148, 145), roll = Rand(0, 360), spin = Rand(-300, 300), attach = .2}, now)
end

local function Wave(ent, st, spec, c, now)
    Add(ent, st, spec, {kind = "wave", life = .75, s0 = 1.2 * st.vs, s1 = 8 * st.vs, a = 240, c = c}, now)
end

local function Bolt(ent, st, spec, c, now)
    local d = RandVec(1)
    d:Normalize()
    Add(ent, st, spec, {kind = "bolt", off = RandVec(1.2), life = .14, s0 = Rand(2.5, 4) * st.vs, a = 255, c = c, dir = d, jag = {Rand(-.5, .5), Rand(-.5, .5)}}, now)
end

local LOOKS = {
    mist = {
        ambient = function(ent, st, def, now)
            if now < (st.t1 or 0) then return end
            st.t1 = now + Rand(1.1, 1.7)
            for _ = 1, 2 do Smoke(ent, st, def.anchor, def.color, now, Vector(Rand(3, 5), Rand(-.8, .8), Rand(.4, 1)), Vector(0, 0, 1.5 * st.scale), 1.1, 3.4, 55, Rand(1.1, 1.5), .75) end
        end,
        burst = function(ent, st, def, now)
            Wave(ent, st, def.anchor, def.accent, now)
            for _ = 1, 2 do Smoke(ent, st, def.anchor, def.color, now, Vector(Rand(6, 9), Rand(-1.5, 1.5), Rand(1, 2)), Vector(0, 0, 2 * st.scale), 1.4, 4.2, 65, 1.2, .75) end
        end,
    },
    candy = {
        ambient = function(ent, st, def, now)
            if now >= (st.t1 or 0) then st.t1 = now + Rand(.25, .45) Twinkle(ent, st, def.anchor, math.random(3) == 1 and WHITE or CANDY[math.random(#CANDY)], now, 3.5) end
            if now >= (st.t2 or 0) then st.t2 = now + Rand(.6, 1) Candy(ent, st, def.anchor, now) end
        end,
        burst = function(ent, st, def, now)
            for _ = 1, 5 do Candy(ent, st, def.anchor, now, 1.4) end
            Twinkle(ent, st, def.anchor, WHITE, now, 2)
        end,
    },
    flame = {
        ambient = function(ent, st, def, now)
            local small = def.small and .6 or 1
            if now >= (st.t1 or 0) then st.t1 = now + (def.small and .14 or .07) Flame(ent, st, def.anchor, now, 1.2 * small, small) end
            if now >= (st.t2 or 0) then st.t2 = now + Rand(.25, .45) / small Ember(ent, st, def.anchor, def.color, now, small) end
        end,
        burst = function(ent, st, def, now)
            for _ = 1, 3 do Flame(ent, st, def.anchor, now, 1.6, 1.25) end
            for _ = 1, 5 do Ember(ent, st, def.anchor, def.accent, now, 1.5) end
        end,
    },
    dust = {
        ambient = function(ent, st, def, now)
            if now >= (st.t1 or 0) then
                st.t1 = now + Rand(.4, .6)
                st.side = (st.side or 0) % #def.wings + 1
                Smoke(ent, st, def.wings[st.side], def.color, now, zero, Vector(Rand(-1, 1), Rand(-1, 1), -Rand(1.5, 3)) * st.scale, 1.3, 3.4, 75, 1.3, .6)
            end
            if now >= (st.t2 or 0) then st.t2 = now + Rand(.9, 1.4) Pebble(ent, st, def.wings[math.random(#def.wings)], now) end
        end,
        burst = function(ent, st, def, now)
            for _, wing in ipairs(def.wings) do
                for _ = 1, 2 do Smoke(ent, st, wing, def.color, now, RandVec(3), Vector(0, 0, -2 * st.scale), 1.4, 3.6, 70, 1.1, .6) end
                for _ = 1, 3 do Pebble(ent, st, wing, now, 1.6) end
            end
        end,
    },
    bubble = {
        ambient = function(ent, st, def, now)
            if now >= (st.t1 or 0) then st.t1 = now + Rand(.25, .4) Bubble(ent, st, def.anchor, now, 2.2) end
        end,
        burst = function(ent, st, def, now)
            for _ = 1, 5 do Bubble(ent, st, def.anchor, now, 2.8, 1.4) end
        end,
    },
    wisp = {
        ambient = function(ent, st, def, now)
            if now >= (st.t1 or 0) then st.t1 = now + Rand(.22, .32) Smoke(ent, st, def.anchor, def.color, now, def.flow or zero, Vector(0, 0, 2 * st.scale), .9, 3, 50, 1.2, .55) end
        end,
        burst = function(ent, st, def, now)
            Wave(ent, st, def.ringAnchor or def.anchor, def.accent, now)
            for _ = 1, 2 do Smoke(ent, st, def.anchor, def.accent, now, (def.flow or zero) * 2, Vector(0, 0, 3 * st.scale), 1.2, 3.6, 70, 1.2, .55) end
        end,
    },
    zap = {
        ambient = function(ent, st, def, now)
            if now >= (st.t1 or 0) then st.t1 = now + Rand(.7, 1.3) Bolt(ent, st, def.anchor, def.color, now) Bolt(ent, st, def.anchor, def.accent, now) end
        end,
        burst = function(ent, st, def, now)
            for _ = 1, 3 do Bolt(ent, st, def.anchor, def.accent, now) end
            Twinkle(ent, st, def.anchor, def.color, now, 1)
        end,
    },
}

local function MotePos(ent, st, m, age)
    local anchor, direction = BoneFrame(ent, st, m.spec)
    if not ValidVector(anchor) then return end
    if m.attach < 1 and m.base then anchor = m.base + (anchor - m.base) * m.attach end
    local p = anchor + direction(m.off + m.lv * age) + m.wv * age
    p.z = p.z + m.g * age * age * .5
    return p, anchor
end

local function DrawMote(ent, st, m, now)
    local age = now - m.born
    local f = age / m.life
    if f <= 0 or f >= 1 then return end
    local p, anchor = MotePos(ent, st, m, age)
    if not p or not ValidVector(p) or p:DistToSqr(anchor) > st.reach then return end
    local kind, c, fade = m.kind, m.c, st.fade
    if kind == "smoke" then
        local size = m.s0 + (m.s1 - m.s0) * f
        render.SetMaterial(m.mat)
        render.DrawQuadEasy(p, Facing(p), size, size, Color(c.r, c.g, c.b, m.a * min(1, f * 5) * (1 - f) * fade), m.roll + m.spin * age)
    elseif kind == "flame" then
        local size = m.s0 + (m.s1 - m.s0) * f
        render.SetMaterial(m.mat)
        render.DrawQuadEasy(p, Facing(p), size, size * 1.3, Color(255, 255, 255, m.a * (1 - f * f) * fade), m.roll + m.spin * age)
    elseif kind == "ember" then
        local tail = MotePos(ent, st, m, max(0, age - .06))
        if tail then Streak(tail, p, m.s0, c, m.a * (1 - f) * fade) end
    elseif kind == "bubble" then
        p = p + viewRight * (sin(age * 9 + m.roll) * .5 * st.vs)
        render.SetMaterial(matBubble)
        Sprite(p, m.s0, m.s0, Color(255, 255, 255, m.a * min(1, f * 6) * (f > .85 and (1 - f) / .15 or 1) * fade))
    elseif kind == "candy" then
        render.SetMaterial(matCandy)
        Sprite(p, m.s0, m.s0, Color(c.r, c.g, c.b, 255 * fade * (f > .8 and (1 - f) / .2 or 1)))
    elseif kind == "pebble" then
        render.SetMaterial(matPebble)
        render.DrawQuadEasy(p, Facing(p), m.s0, m.s0, Color(c.r, c.g, c.b, 255 * fade), m.roll + m.spin * age)
    elseif kind == "twinkle" then
        Glint(p, m.s0 * sin(pi * f), c, m.a * fade, .8, m.roll)
    elseif kind == "wave" then
        local _, direction = BoneFrame(ent, st, m.spec)
        local forward = direction(Vector(1, 0, 0))
        forward:Normalize()
        local x, y = forward:Dot(viewRight), forward:Dot(viewUp)
        local flat = Clamp(sqrt(x * x + y * y), 0, 1)
        local span = 1.5 + (1 - flat) * (pi * 2 - 1.5)
        local r = m.s0 + (m.s1 - m.s0) * (1 - (1 - f) * (1 - f))
        Arc(Lift(p, 2 * st.vs), r, atan2(y, x) - span / 2, span, .35 * st.vs, c, m.a * (1 - f) * min(1, f * 6) * fade, 16)
    elseif kind == "bolt" then
        local tip = p + m.dir * m.s0
        local mid1 = p + m.dir * (m.s0 * .35) + viewRight * (m.jag[1] * m.s0 * .3)
        local mid2 = p + m.dir * (m.s0 * .7) + viewUp * (m.jag[2] * m.s0 * .3)
        local col = Color(c.r, c.g, c.b, Clamp(m.a * (1 - f) * fade, 0, 255))
        local w = .22 * st.vs
        render.SetMaterial(matRay)
        render.StartBeam(4)
        render.AddBeam(Lift(p, 1), w, 0, col)
        render.AddBeam(Lift(mid1, 1), w, .33, col)
        render.AddBeam(Lift(mid2, 1), w, .66, col)
        render.AddBeam(Lift(tip, 1), 0, 1, col)
        render.EndBeam()
    end
end

local function UpdateLight(st, def, tier, now)
    local id = LIGHT_BASE + st.ownerIndex
    st.lightID = id
    if not lightsEnabled:GetBool() or not st.allowLight or st.fade < .03 or st.distance >= LIGHT_RANGE then ClearLight(id) return end
    local light = DynamicLight(id)
    if not light then return end
    local pulse = .94 + .06 * sin(now * 1.25 + st.ownerIndex * .7)
    local color = def.lightColor or def.color
    light.pos = st.anchor
    light.r, light.g, light.b = color.r, color.g, color.b
    light.brightness = min(.45, def.light * (.75 + min(st.scale, 1.3) * .25) * tier.tone * pulse) * st.fade * Clamp((LIGHT_RANGE - st.distance) / 160, 0, 1)
    light.size = Clamp(18 + 24 * st.scale, 20, 65)
    light.decay = 0
    light.dietime = CurTime() + .12
    light.style = 0
    activeLights[id] = now
end

local function DrawAttached(ent, st, def, now)
    if def.glints then
        local pulse = .85 + .15 * sin(now * 1.7 + st.seed)
        local blink = (now + st.seed) % 4.2 < .12 and .1 or 1
        for i, spec in ipairs(def.glints) do
            local p = BoneFrame(ent, st, spec)
            if ValidVector(p) then Glint(p, 2.2 * st.vs, def.glintColor, 230 * pulse * blink * st.fade, .5, .25 + i * .2) end
        end
    end
    if not def.ribbon then return end
    local trail = st.trail
    if now >= (st.trailNext or 0) then st.trailNext = now + .04 trail[#trail + 1] = {pos = st.anchor, time = now} end
    while #trail > 9 or (#trail > 0 and (now - trail[1].time > .3 or trail[1].pos:DistToSqr(st.anchor) > (4 + st.scale * 8) ^ 2)) do table.remove(trail, 1) end
    if #trail < 2 then return end
    render.SetMaterial(matRay)
    render.StartBeam(#trail)
    for i, point in ipairs(trail) do
        local k = Clamp(1 - (now - point.time) / .3, 0, 1)
        render.AddBeam(point.pos, .45 * st.vs * k, i / #trail, Color(def.color.r, def.color.g, def.color.b, 150 * k * st.fade))
    end
    render.EndBeam()
end

local function Signature(ent, st, def, now)
    local playing = ent.PlayingIdle
    if playing ~= st.playing then
        st.playing = playing
        st.signature = nil
        if playing and playing.Name == def.signature and ent:GetCycle() < .22 then
            st.signature = {next = now + .12, remaining = def.signatureCount, expires = now + 1.1}
            stats.signatures = stats.signatures + 1
            if soundsEnabled:GetBool() and def.sigSound and st.distance < 300 and now >= (st.soundAt or 0) and now >= lastSound then
                st.soundAt = now + 32
                lastSound = now + 6
                ent:EmitSound(def.sigSound, 52, def.pitch or 100, .10, CHAN_AUTO)
            end
        end
    end
    local sig = st.signature
    if not sig then return end
    if now > sig.expires or sig.remaining <= 0 or not playing or playing.Name ~= def.signature then st.signature = nil return end
    if now >= sig.next then
        sig.next = now + .18
        sig.remaining = sig.remaining - 1
        LOOKS[def.look].burst(ent, st, def, now)
    end
end

local function DrawPet(ent, species, def, ownerIndex, tier, eye, previewAng)
    local preview = previewAng ~= nil
    local scale = ent:GetModelScale()
    if not Finite(scale) or scale <= 0 or scale > 8 then return end
    if preview then scale = scale * PREVIEW_SCALE end
    local pos = ent:GetPos()
    if not ValidVector(pos) or not ValidVector(eye) then return end
    local distance = pos:Distance(eye)
    if distance >= FX_RANGE then return end
    local now, frame = RealTime(), FrameNumber()
    local st = entities[ent]
    if not st or st.model ~= ent:GetModel() or st.species ~= species then
        if st then KillMotes(st) ClearLight(st.lightID) end
        st = {model = ent:GetModel(), species = species, preview = preview, bones = {}, motes = {}, trail = {}, cache = {}, seed = ownerIndex * 1.37 % 6.28}
        entities[ent] = st
    end
    if st.frame == frame then return end
    st.frame = frame
    st.cache = {}
    previewing = preview
    if preview then
        viewFrame = -1
        viewPos, viewRight, viewUp = eye, previewAng:Right(), previewAng:Up()
    elseif viewFrame ~= frame then
        viewFrame = frame
        local ang = EyeAngles()
        viewPos, viewRight, viewUp = eye, ang:Right(), ang:Up()
    end
    st.ownerIndex, st.scale, st.distance, st.vs = ownerIndex, scale, distance, scale ^ .5
    st.reach = (30 * scale + 12) ^ 2
    st.fade = Fade(ent) * Clamp((FX_RANGE - distance) / (FX_RANGE - FULL_RANGE), 0, 1)
    if st.fade <= .01 then ClearLight(st.lightID) return end
    local dt = st.seen and now - st.seen or .016
    local delta = st.position and pos - st.position or zero
    if delta:LengthSqr() > (32 + 64 * scale) ^ 2 or dt < 0 or dt > .3 then
        KillMotes(st)
        st.trail = {}
        st.signature = nil
        st.resume = now + .12
    end
    st.position = Vector(pos.x, pos.y, pos.z)
    st.seen = now
    local previousAnchor = st.anchor
    st.anchor = BoneFrame(ent, st, def.anchor)
    if not ValidVector(st.anchor) then return end
    if previousAnchor and previousAnchor:DistToSqr(st.anchor) > (2 + 4 * scale) ^ 2 then st.trail = {} end
    DrawAttached(ent, st, def, now)
    for _, m in ipairs(st.motes) do DrawMote(ent, st, m, now) end
    if preview then
        st.demo = st.demo or now + .8
        if now >= st.demo then st.demo, st.demoLeft, st.demoNext = now + 4, def.signatureCount, now end
        if (st.demoLeft or 0) > 0 and now >= st.demoNext then
            st.demoNext, st.demoLeft = now + .18, st.demoLeft - 1
            LOOKS[def.look].burst(ent, st, def, now)
        end
    else
        UpdateLight(st, def, tier, now)
        Signature(ent, st, def, now)
    end
    if now >= (st.resume or 0) and st.fade >= .08 then LOOKS[def.look].ambient(ent, st, def, now) end
end

local function OnPetDraw(ent)
    if not enabled:GetBool() or not IsValid(ent) then return end
    local def = SPECIES[ent.DPetClass]
    local owner = ent.Owner
    if not def or not IsValid(owner) or owner:IsDormant() then return end
    local ownerIndex = owner:EntIndex()
    if not Finite(ownerIndex) or ownerIndex < 1 then return end
    if render.GetRenderTarget and render.GetRenderTarget() ~= nil then return end
    local data = DPets.PlayerData and DPets.PlayerData[ownerIndex]
    DrawPet(ent, ent.DPetClass, def, ownerIndex, TIER[data and data.DPets_Rarity] or TIER.Common, EyePos())
end

function state.DrawPreview(ent, species, rarity, eye, ang)
    local def = SPECIES[species]
    if not enabled:GetBool() or not def or not IsValid(ent) or not ang then return end
    DrawPet(ent, species, def, 0, TIER[rarity] or TIER.Common, eye, ang)
end

hook.Add("Think", "PetFX_HauntedV2_Lights", function()
    local now = RealTime()
    if now < lastTime then
        state.Shutdown()
        entities = setmetatable({}, {__mode = "k"})
        for i = #timestamps, 1, -1 do timestamps[i] = nil end
        nextScan = 0
    end
    lastTime = now
    if not enabled:GetBool() then state.Shutdown() return end
    for i = #timestamps, 1, -1 do if timestamps[i] <= now - 1 or timestamps[i] > now then table.remove(timestamps, i) end end
    local count = 0
    for ent, st in pairs(entities) do
        if not IsValid(ent) or (st.preview and now - (st.seen or 0) > .5) or (not st.preview and (not IsValid(ent.Owner) or ent.Owner:IsDormant())) then
            st.motes = {}
            entities[ent] = nil
        else
            local motes = st.motes
            for i = #motes, 1, -1 do
                local m = motes[i]
                if now >= m.born + m.life or now < m.born then table.remove(motes, i) end
            end
            count = count + #motes
        end
    end
    activeCount = count
    if now >= nextScan then
        nextScan = now + .2
        local candidates = {}
        for ent, st in pairs(entities) do
            st.allowLight = false
            if IsValid(ent) and not st.preview and now - (st.seen or 0) < .2 and (st.fade or 0) > .03 and (st.distance or math.huge) < LIGHT_RANGE then candidates[#candidates + 1] = st end
        end
        table.sort(candidates, function(a, b) return a.distance < b.distance end)
        local selected = {}
        for i = 1, min(MAX_LIGHTS, #candidates) do
            candidates[i].allowLight = true
            selected[LIGHT_BASE + candidates[i].ownerIndex] = true
        end
        for id in pairs(activeLights) do if not selected[id] then ClearLight(id) end end
    end
    for id, lastSeen in pairs(activeLights) do if not lightsEnabled:GetBool() or now - lastSeen > .13 then ClearLight(id) end end
end)
hook.Add("ShutDown", "PetFX_HauntedV2_Finish", state.Shutdown)
hook.Add("OnReloaded", "PetFX_HauntedV2_Finish", state.Shutdown)
hook.Add("PostCleanupMap", "PetFX_HauntedV2_Finish", state.Shutdown)
cvars.AddChangeCallback("pet_halloween_effects", function(_, _, v) if tonumber(v) == 0 then state.Shutdown() end end, "PetFX_HauntedV2_OptOut")
cvars.AddChangeCallback("pet_halloween_lights", function(_, _, v) if tonumber(v) == 0 then for id in pairs(activeLights) do ClearLight(id) end end end, "PetFX_HauntedV2_LightOptOut")
DPets.OnPetDraw = OnPetDraw
state.Species = SPECIES
state.Tier = TIER

