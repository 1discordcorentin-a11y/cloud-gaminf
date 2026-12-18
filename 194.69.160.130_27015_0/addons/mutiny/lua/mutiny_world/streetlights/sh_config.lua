-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/streetlights/sh_config.lua
MutinyStreetlights = MutinyStreetlights or {}

local ML = MutinyStreetlights

ML.Map = "rp_downtown_mutiny_halloween_v1"
ML.MinVersion = 10648
ML.Style = 13
ML.FlickerStyle = 14
ML.Flicker = "mmamammmmammamamaaamammma"

ML.Colors = {
    warm = Color(254, 216, 146),
    violet = Color(150, 80, 220),
    ember = Color(255, 120, 30),
    rage = Color(255, 80, 20),
    blood = Color(255, 40, 15),
    throes = Color(255, 170, 80),
    ghost = Color(170, 215, 255),
    soul = Color(110, 255, 170),
    pumpkin = Color(255, 125, 25),
    drain = Color(140, 255, 90),
    gold = Color(255, 205, 90),
    white = Color(255, 250, 240),
    hazard = Color(255, 196, 0),
    alert = Color(255, 36, 24),
    safe = Color(90, 230, 120),
}

local C = ML.Colors

ML.Modes = {
    normal = { pattern = "m", flicker = ML.Flicker, rest = "m", color = C.warm },
    omen = { pattern = string.rep("m", 29) .. "k" .. string.rep("m", 25) .. "hmjlhm", flicker = ML.Flicker, rest = "m", color = C.warm },
    witching = { pattern = "ccccccddddddeeeeeeffffffgggjggffffffeeeeeeddddddccccccbbbbbb", rest = "d", color = C.violet, pool = 1.3 },
    boss = { pattern = "ggggggggggggpgkg", rest = "g", color = C.ember, pool = 0.9 },
    boss2 = { pattern = "gggggggpgkg", rest = "g", color = C.rage, pool = 1 },
    boss3 = { pattern = "eeeqfle", rest = "e", color = C.blood, pool = 1.1 },
    throes = { pattern = "bzahqazmbqzahzbamqzhbazmqbhazqmbzhaqzbmahqzbzamhqzabm", rest = "g", color = C.throes, pool = 1 },
    harvest = { pattern = "m", flicker = ML.Flicker, rest = "m", color = C.warm },
    patch = { pattern = "m", flicker = ML.Flicker, rest = "m", color = C.warm },
    off = { pattern = "a", rest = "m", color = C.warm },
    nukeprelude = { pattern = "mmmmnnooppqqrrssrrqqppoonnmmmm", rest = "m", color = C.warm, pool = 1 },
    nukelive = { pattern = "mmmmnnooppqqrrssrrqqppoonnmmmm", rest = "m", color = C.hazard, pool = 1 },
    nukedead = { pattern = "a", rest = "m", color = C.warm },
    summon = { pattern = "a", rest = "m", color = C.pumpkin, pool = 0.5 },
}

ML.Nuke = { lock = 5.5, blowStart = 12, blowShare = 0.45, site = 1800, drop = 3 }
ML.NukeDefault = { buildup = 60, storm = 14, reveal = 10, arming = 18, stormAt = 60, revealAt = 74, armingAt = 84, total = 102 }

function ML.Prelude()
    local N = NUKEDEFUSAL
    local P = istable(N) and istable(N.Config) and N.Config.Prelude
    if istable(P) and isnumber(P.total) then return P end
    return ML.NukeDefault
end

ML.Witching = { surge = 0.6, fall = 6, dark = 4, wake = 6, pass = 40 }
ML.Dawn = 5
ML.Boss = { dead = 1300, unrest = 4200, feed = 3600, grow = 2.5 }
ML.Ghost = { radius = 700, witching = 1000 }
ML.Patch = { radius = 3600, heart = 900 }
ML.Milestones = { 0.25, 0.5, 0.75, 0.9 }

ML.Lamps = {
    { pos = Vector(2848, -2176, 247) },
    { pos = Vector(2849, -1552, 247) },
    { pos = Vector(2850, -928, 247) },
    { pos = Vector(2998, -2992, 247) },
    { pos = Vector(3369, -3767, 247) },
    { pos = Vector(2392.41, 915.6, 4.92) },
    { pos = Vector(4385.49, 4186.89, 4.92) },
    { pos = Vector(-3905.01, 2581.32, 4.92) },
    { pos = Vector(-3317.41, 4021.73, 4.92) },
    { pos = Vector(-3669, -4689.16, 10.79) },
    { pos = Vector(2311.61, -1092.09, 4.92) },
    { pos = Vector(2484.02, -2717.98, 4.92) },
    { pos = Vector(3105.28, -4053.07, 4.92) },
    { pos = Vector(2866.62, 3733.39, 4.92) },
    { pos = Vector(4145.07, 2973.86, 4.92) },
    { pos = Vector(4349.8, -5745.12, -115.16) },
    { pos = Vector(-2102, -683, 5) },
    { pos = Vector(2391, 1793, 5) },
    { pos = Vector(-2381, -1095, 5) },
    { pos = Vector(-1545, -4334, 5) },
    { pos = Vector(-1712, -5772, 5), flicker = true },
    { pos = Vector(28, 1847, 5) },
    { pos = Vector(9, 6410, 5) },
    { pos = Vector(1669, 7541, 5) },
    { pos = Vector(-1413, -2062, 5) },
    { pos = Vector(2380.4, 3254.82, 4.92) },
    { pos = Vector(2534, 6531, 5) },
    { pos = Vector(351, 7541, 5) },
    { pos = Vector(-256, -6712, 5) },
    { pos = Vector(-221, -4394, 5) },
    { pos = Vector(-1975, -4667, 5) },
    { pos = Vector(-2381, -2038, 5) },
    { pos = Vector(-1096, 466, 5) },
    { pos = Vector(4142.42, -6564.49, -104.5) },
    { pos = Vector(4152.75, -4378.19, -102.06) },
    { pos = Vector(2867.03, 2987.12, 4.92) },
    { pos = Vector(11576.1, -3276.34, -113.77) },
    { pos = Vector(2775.84, -3360.69, 4.92) },
    { pos = Vector(-162.01, -1890.62, 4.92) },
    { pos = Vector(-2708, -7374.8, 3) },
    { pos = Vector(-4130.75, 1073.03, 4.92) },
    { pos = Vector(-3927.32, 3614.6, 4.92) },
    { pos = Vector(-1092, -1326, 5) },
    { pos = Vector(3229, 929, 4.92) },
    { pos = Vector(4938.03, 2061.82, -8.28) },
    { pos = Vector(31, 3213, 5) },
    { pos = Vector(1184.87, -1082.72, 4.92) },
    { pos = Vector(-149.59, -686.16, 4.92) },
    { pos = Vector(438.26, 465.02, 4.92), flicker = true },
    { pos = Vector(-4759.94, 1587.16, 4.92) },
    { pos = Vector(-4811.5, 2583.95, 4.92) },
    { pos = Vector(-4782.14, 3800.19, 4.92) },
    { pos = Vector(5406.36, -2772.06, -15.36) },
    { pos = Vector(11606.7, -7905.59, -107.08) },
    { pos = Vector(6762.04, 1005.16, -4.68) },
    { pos = Vector(5667, -8924.2, 171.64) },
    { pos = Vector(-2869.34, -6671.58, 246.94) },
    { pos = Vector(-2869.34, -5561.58, 246.94) },
    { pos = Vector(261.34, -5621.42, 246.94) },
    { pos = Vector(261.34, -4511.42, 246.94) },
}

local sum = Vector(0, 0, 0)

for _, lamp in ipairs(ML.Lamps) do
    sum = sum + lamp.pos
end

ML.Centre = sum / #ML.Lamps
ML.Reach = 1

for _, lamp in ipairs(ML.Lamps) do
    ML.Reach = math.max(ML.Reach, lamp.pos:Distance(ML.Centre))
end

