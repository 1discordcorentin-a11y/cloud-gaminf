-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/sh_presents.lua
local X = MutinyXmas

local CFG = {
    Class = "mutiny_xmas_present",
    Models = {
        "models/zerochain/props_christmas/zpn_present01.mdl",
        "models/zerochain/props_christmas/zpn_present02.mdl",
        "models/zerochain/props_christmas/zpn_present03.mdl",
    },
    FallbackModel = "models/props_junk/cardboard_box004a.mdl",
    Tiers = {
        { key = "red", name = "Present", color = Color(214, 64, 69), source = "present", task = "present" },
        { key = "green", name = "Present", color = Color(64, 178, 112), source = "present", task = "present" },
        { key = "gold", name = "Gold present", color = Color(240, 196, 102), source = "present_gold", task = "present_gold", model = 1 },
    },
    GoldChance = 1 / 15,
    MaxLive = 40,
    EntityCeiling = 7600,
    MinDistance = 600,
    CarryWeapon = "weapon_mutiny_xmas_present",
    CarrySpeed = 0.9,
    CarryLimit = 1,
    CarryMax = 900,
    UseRange = 120,
    DeliverRadius = 110,
    DeliverHeight = 110,
    Lifetime = 600,
    DropLifetime = 240,
    AfterStorm = 300,
    FallSpeed = 200,
    FallHeight = 900,
    MinFall = 160,
    Spacing = 140,
    PlayerGap = 250,
    NearPlayer = { 350, 2500 },
    NearShare = 0.7,
    StormFrom = 0.2,
    StormPerPlayer = 0.08,
    StormPeak = { 2, 10 },
    AmbientPerMinute = 0.5,
    AmbientMax = 6,
    AmbientMinPlayers = 4,
    SpawnEvery = 3,
    NavBatch = 40,
    NavMax = 6000,
    MaxZ = 8000,
    NoticeGap = 4,
    CapNoticeGap = 120,
    SnowballHits = 2,
    SnowballWindow = 8,
    Sounds = {
        Land = "physics/cardboard/cardboard_box_impact_soft%d.wav",
        LandCount = 7,
        Break = "physics/cardboard/cardboard_box_break%d.wav",
        BreakCount = 3,
        Chimes = {
            "ambient/levels/canals/windchime2.wav",
            "ambient/levels/canals/windchime4.wav",
            "ambient/levels/canals/windchime5.wav",
        },
    },
    Chimney = {
        Class = "mutiny_xmas_chimney",
        Models = {
            "models/props_c17/furniturefireplace001a.mdl",
        },
        Count = 7,
        Max = 8,
        Spacing = 1400,
        LooseSpacing = 800,
        Anchors = {
            "bank_npc",
            "challenge_npc",
            "fishing_npc",
            "carms_medic_npc",
            "zgo2_npc",
            "zmlab2_npc",
            "mutiny_mining_npc",
            "pvault_npc",
            "npc_mayorvoting",
            "tasid_arenanpc",
            "cocaine_drugs_buyer",
            "zyb_buyer_npc",
            "wms_npc",
            "hotel_manager",
            "zfs_shop",
            "scrap_npc",
        },
        Radii = { 170, 230, 300 },
        Directions = 12,
        LevelTolerance = 24,
        FrontBlockDot = 0.55,
        FrontBlockDist = 240,
        DoorClearance = 140,
        Label = "Chimney",
        LabelRange = 400,
    },
    GiftDrop = {
        SleighModel = "models/mutiny/christmas/sleigh/northbound.mdl",
        FlightTime = 12,
        FlightHeight = 1480,
        FlightLength = 6500,
        FlightMinimum = 12,
        FlightMaximum = 128,
        FlightChance = 0.15,
        FlightCooldown = 21600,
        Count = 24,
        Radius = 650,
        Spacing = 70,
        Lead = 6,
        Stagger = 0.35,
        Duration = 900,
        Lifetime = 900,
        MinPlayers = 6,
        MinSite = 6,
        SiteTries = 80,
        ChimneyDist = { 1500, 5000 },
        MinRoom = 3,
        Title = "Gift Drop",
        Accent = "Gold",
        Priority = 70,
        Slots = {
            { wday = 1, hour = 20 },
            { wday = 4, hour = 20 },
            { day = 24, hour = 20, force = true },
        },
    },
    Gold = {
        Title = "Gold present",
        Accent = "Gold",
        Priority = 72,
        Every = 2,
    },
}

X.Config.Presents = CFG

function X.SleighPose(origin, yaw, t, height, length)
    length = length or CFG.GiftDrop.FlightLength
    local a = Angle(0, yaw, 0)
    local wave = t * math.pi * 2
    local pos = origin + a:Forward() * ((t - 0.5) * length) + a:Right() * (math.sin(wave) * 115 * length / 2600)
    pos.z = origin.z + height + math.sin(math.pi * t) * 145
    local velocity = a:Forward() * length + a:Right() * (math.cos(wave) * 230 * math.pi * length / 2600)
    velocity.z = math.pi * 145 * math.cos(math.pi * t)
    local attitude = velocity:Angle()
    attitude.r = -5 * math.sin(wave)
    return pos, attitude
end

function X.SleighDrift(left)
    local drift = math.Clamp((left - .6) / .4, 0, 1)
    return drift * drift * (3 - 2 * drift)
end

function X.FallingParcel(base, offset, height, left, seed, now)
    local sway = 72 * left * (1 - left)
    return base + offset * X.SleighDrift(left)
        + Vector(math.sin(now * 1.9 + seed) * sway, math.cos(now * 1.4 + seed) * sway, height * left)
end

X.PresentFX = {
    Deliver = 1,
    Bells = 2,
    Expire = 3,
    Knock = 4,
    CourierBell = 5,
}

function X.PresentTier(tier)
    return CFG.Tiers[tier] or CFG.Tiers[1]
end

hook.Add("SetupMove", "MutinyXmas.PresentCarry", function(ply, mv)
    if ply:GetNW2Int("MutinyXmas.Carry", 0) <= 0 then return end

    local mul = ply:GetNW2Float("MutinyXmas.CarrySpeed", CFG.CarrySpeed)
    if mul >= 1 or mul <= 0 then return end

    mv:SetMaxClientSpeed(mv:GetMaxClientSpeed() * mul)
    mv:SetMaxSpeed(mv:GetMaxSpeed() * mul)
end)

local function Blacklist()
    local inv = XeninInventory and XeninInventory.Config and XeninInventory.Config.Blacklist
    if not istable(inv) then return end

    inv[CFG.Class] = true
    inv[CFG.CarryWeapon] = true
    inv[CFG.Chimney.Class] = true
end

Blacklist()
hook.Add("InitPostEntity", "MutinyXmas.PresentBlacklist", Blacklist)

