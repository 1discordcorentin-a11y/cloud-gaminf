-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/pumpkin/sh_config.lua
MutinyPumpkin = MutinyPumpkin or {}

local MP = MutinyPumpkin

MP.Config = {
    Tolls = 12,
    FirstToll = 64,
    TollGap = 5.2,
    Strike = 0.8,
    Rise = 1,
    After = 14,
    Radius = 470,
    Reach = 7000,
    MoonFrom = 14,
    MoonTo = 64,
    RootsAt = 22,
    RootSpeed = 55,
    LocalRootsAt = 28,
    SproutFrom = 36,
    SproutTo = 48,
    Stir = 48,
    Colors = {
        bone = Color(244, 232, 212),
        ember = Color(255, 128, 34),
        flame = Color(255, 190, 80),
        blood = Color(255, 58, 24),
        wisp = Color(120, 255, 170),
        soul = Color(170, 255, 215),
        violet = Color(120, 60, 170),
        shadow = Color(34, 10, 28),
        muted = Color(206, 190, 176),
    },
    Lines = {},
    Title = "THE PUMPKIN KING",
    Risen = "has risen",
    Reward = "Everyone who damages it shares the candy",
    Numerals = { "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII" },
}

local C = MP.Config

C.TollAt = {}

for i = 1, C.Tolls do
    C.TollAt[i] = C.FirstToll + (i - 1) * C.TollGap
end

C.Erupt = C.TollAt[C.Tolls] + C.Strike
C.Total = C.Erupt + C.After
C.Carve = { C.TollAt[6], C.TollAt[7], C.TollAt[9] }
C.DarkFrom = C.TollAt[3]
C.DarkTo = C.TollAt[11]
C.Inhale = C.TollAt[11]
C.Strikes = {
    { at = 26, power = 0.55, spread = 1600 },
    { at = 35, power = 0.6, spread = 1400 },
    { at = 44, power = 0.7, spread = 1100 },
    { at = C.Stir + 0.2, power = 0.9, spread = 600 },
    { at = 55, power = 0.8, spread = 800 },
    { at = 60.5, power = 0.85, spread = 500 },
    { at = C.TollAt[3] + 0.6, power = 0.85, spread = 350 },
    { at = C.TollAt[5] + 0.6, power = 0.9, spread = 200 },
    { at = C.TollAt[7] + 0.6, power = 1, spread = 0 },
    { at = C.TollAt[9] + 0.6, power = 1, spread = 0 },
    { at = C.TollAt[10] + 2.4, power = 1.1, spread = 0 },
    { at = C.TollAt[11] + 0.6, power = 1.2, spread = 0 },
    { at = C.TollAt[12] - 0.4, power = 1.4, spread = 0 },
}

function MP.Struck(T)
    if T < C.FirstToll then return 0 end

    return math.min(C.Tolls, math.floor((T - C.FirstToll) / C.TollGap + 1e-6) + 1)
end

