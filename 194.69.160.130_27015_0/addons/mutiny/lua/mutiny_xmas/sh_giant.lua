-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/sh_giant.lua
local X = MutinyXmas

X.Giant = X.Giant or {}

local G = X.Giant

local FESTIVE = { kind = "case", id = 7503, amount = 1, name = "Festive Case" }

local CFG = {
    Class = "mutiny_xmas_giant",
    MinionClass = "mutiny_xmas_minion",
    Model = "models/zerochain/props_christmas/zpn_snowboss.mdl",
    GroundModel = "models/zerochain/props_christmas/zpn_snowboss_ground.mdl",
    MinionModel = "models/zerochain/props_christmas/zpn_minion_snow01.mdl",
    IcicleModel = "models/zerochain/props_christmas/zpn_icicle.mdl",
    Workshop = "1890110902",
    FaceYaw = 180,
    Scale = 1.8,
    Arrival = {
        Aurora = 4,
        Fracture = 19,
        Procession = 39,
        Convergence = 67,
        Hush = 103,
        Breach = 109,
        Plant = 110.8,
        Combat = 112 + 1/3,
        Ends = 121,
        Pulses = {44,55,67,78,88},
    },
    MinFightTime = 90,
    MinionFaceYaw = 180,

    Title = "Frost Giant",
    Priority = 60,
    MinPlayers = 6,
    PeakChance = 0.6,
    PeakDelay = 15,
    Lifetime = 600,
    HardCap = 3600,
    LeaveCap = 25,

    Ice = {
        Share = 0.1,
        Spire = 0.2,
        Reel = 1.6,
        Shatter = 900,
        Stagger = 2.4,
    },

    Fall = {
        Hold = 1.9,
        Rate = 0.44,
        Shatter = 16.5,
        Length = 16.5,
        Steps = { 0.75, 1.6, 2.35 },
        Knee = 3.1,
        Breaths = { 4.3, 5.55, 6.8, 8.0 },
        Roar = 9.0,
        Strain = 9.85,
        Frost = { 6.6, 11.2 },
        Crack = { 11.6, 12.3, 12.9, 13.5, 14.1, 14.6 },
        Hush = 15.1,
    },

    Lethal = {
        Soak = 0.25,
        Edge = 0.6,
        Core = 0.5,
        Grace = 4,
    },

    Health = {
        Base = 60000,
        PerFighter = 10000,
        SeedRadius = 3000,
        SeedMin = 2,
        SeedMax = 24,
        MaxFighters = 128,
        RegisterAt = 1500,
        ForcedMul = 0.6,
        StormRef = 3600,
        StormMinMul = 0.25,
        StormMaxMul = 1.5,
        Pace = { Target = 300, After = 45, Every = 5, Window = 40, Step = 0.12, Floor = 45, Raise = 0.6, Min = 0.55, Max = 1.8 },
    },

    Damage = {
        Near = 350,
        Far = 2400,
        FarMul = 0.5,
        HitFloor = 300,
        HitFrac = 0.004,
        ClinkGap = 0.12,
        Above = 500,
        Clamp = {
            m9k_minigun = 32,
            m9k_minigun2 = 32,
            stunstick = 0,
        },
    },

    Move = {
        Speed = 340,
        LeaveSpeed = 175,
        Accel = 700,
        YawRate = 160,
        StepHeight = 30,
        Repath = 6,
        Reposition = 0.5,
        StrikeDistance = 90,
        ArriveDist = 85,
        WaypointDist = 64,
        StuckCheck = 0.5,
        StuckMove = 24,
        StuckTries = 2,
        IndoorCost = 4,
        NarrowCost = 1.5,
        ChaseHeight = 130,
        ChaseChecks = 8,
        Body = { Radius = 50, Height = 250, Lift = 36 },
        Shelter = { Rings = { 150, 290, 430 }, Spokes = 8, Memo = 1.5, Forget = 8, Hold = 160 },
        Progress = { Idle = 6, Move = 150, Forget = 12, Recover = 6, Away = 500, Retry = 2 },
        SpawnGuard = 760,
        SpawnTunnels = { { Map = "rp_downtown_tits_v2", Box = { -730, -2600, 280, -1950 } } },
    },

    Site = {
        ClusterRadius = 1200,
        Min = 250,
        Max = 700,
        Tries = 24,
        Anchors = 6,
        Radius = 160,
        Height = 340,
        SafeMargin = 320,
    },

    Spawn = {
        Search = 4600,
        MinDist = 2000,
        PreferDist = 3200,
        EyeMin = 1400,
        Candidates = 60,
        RelaxSearch = 7000,
        RelaxMin = 1600,
        HideRange = 10000,
        Ring = 40,
    },

    Leave = {
        MinDist = 1800,
        UnseenDist = 1800,
        CheckAfter = 4,
        Finish = 0.1,
    },

    Brain = {
        Range = 3400,
        SightRange = 1400,
        Gap = 0.9,
        FirstAttack = 2,
        Idle = 30,
    },

    Pace = {
        Keep = 260,
        Sprint = 470,
        Chain = 0.5,
        Rake = { Free = 1.42 },
        Calve = { Free = 1.7 },
        Breakwater = { Free = 2.6 },
        Hush = { Drift = 210 },
        Whitebreath = { Drift = 150, Until = 5.8, Free = 5.85, Track = 0.25, Turn = 6 },
        Hailshot = { Free = 1.7 },
        Avalanche = { Free = 1.2 },
        FollowUp = 2.6,
    },

    Stages = {
        { At = 1, Gap = 0.3, Cool = 0.8, Every = 10, Alive = 0.55, Order = { "Charge", "Rake", "Calve", "Hailshot", "Rake", "Avalanche" }, Roles = { 1, 2, 1, 1, 2 } },
        { At = 0.66, Time = 110, Gap = 0.25, Cool = 0.7, Every = 9, Alive = 0.8, Frost = 1, Order = { "Breakwater", "Rake", "Charge", "Avalanche", "Calve", "Rake", "Whitebreath", "Hailshot" }, Roles = { 1, 3, 2, 1, 4, 2 } },
        { At = 0.33, Time = 230, Gap = 0.15, Cool = 0.55, Every = 8, Alive = 1, Frost = 2, Order = { "Hush", "Rake", "Charge", "Avalanche", "Calve", "Rake", "Breakwater", "Hailshot", "Whitebreath", "Charge" }, Roles = { 1, 2, 3, 4, 1, 2, 1, 4, 3, 2 } },
        { At = 0.18, Time = 330, Gap = 0.1, Cool = 0.45, Every = 7, Alive = 1, Frost = 2, FrostMul = 0.65, Speed = 1.2, Trample = 1.5, Enrage = true, Order = { "Avalanche", "Charge", "Rake", "Hailshot", "Whitebreath", "Calve", "Rake", "Breakwater", "Charge", "Hush" }, Roles = { 1, 2, 3, 4, 1, 4, 2, 3 } },
    },
    Turn = { Act = 1.5, Radius = 900, Stagger = 2, Guard = 6 },

    Trample = { Radius = 175, Palm = 95, Height = 90, Damage = 60, Every = 0.9, Push = 300, Lift = 150 },

    Charge = {
        Sequence = "action_idle", Cooldown = 4, Range = 1180, Reach = 118,
        Windup = 1.15, Speed = 1000, Recovery = 0.55, Damage = 180, Lead = 0.75, Bend = 7,
    },
    Rake = {
        Sequence = "attack_circlesmash", Cooldown = 2.5, Range = 330, Height = 38,
        Begin = .73, Sweep = .64, Arc = 80, Duration = 2.45, Damage = 175, Full = .65,
    },
    Calve = {
        Sequence = "attack_smash", Cooldown = 14, Range = 2240, Width = 52, Spacing = 210,
        Windup = 1.35, Stagger = .15, Speed = 1180, Height = 94, Duration = 3.5, Damage = 170,
    },
    Hush = {
        Sequence = "attack_spell", Cooldown = 32, Range = 3000, Speed = 52,
        Windup = 1.65, Hold = .35, Release = 2.85, Duration = 3.3, Damage = 100,
        Grace = .4, Airborne = 1.2,
    },
    Breakwater = {
        Sequence = "attack_smash", Cooldown = 45, Range = 1020, Windup = 1.5, Sweep = 2.0,
        Duration = 4.4, Damage = 170, Sectors = 30, Samples = 6, Step = 150, Core = 118, Width = 23, Height = 117,
        Full = 420, Pin = 2.4,
        Warp = { { 0, 0 }, { 1.5, 3.2 }, { 1.8, 3.6 }, { 2.6, 6.2 }, { 4.4, 7.15 } },
        Walls = { { 0, 0 }, { 1.5, 3.2 }, { 3.5, 6.0 }, { 4.4, 7.15 } },
    },
    Whitebreath = {
        Sequence = "action_idle", Range = 1520, Cooldown = 40, Windup = 2.55, Release = 5.8,
        Duration = 6.95, Arc = 46, Damage = 46, Interval = .38, MaxHits = 4, JetSpeed = 2650,
    },
    Frostfall = {
        Windup = 2.3, Radius = 162, Height = 120, Linger = .9,
        First = 4, Interval = 6, PerSite = 6, MaxSites = 14, Damage = 150,
    },
    Avalanche = {
        Sequence = "attack_spell", Pose = "Stage", Cooldown = 22, Duration = 1.6, Range = 1500, Cluster = 330, Group = 4,
        Ring = 300, Spacing = 290, Sites = 12, MinSites = 4, Damage = 150, Quiet = 2,
    },
    Hailshot = {
        Sequence = "attack_smash", Pose = "Calve", Cooldown = 11, Duration = 3.5, Near = 1100, Above = 140,
        Sites = 6, Spacing = 330, Damage = 150, Quiet = 2,
    },

    Minions = {
        First = 0,
        Every = 9,
        WaveBase = 7,
        WavePer = 3.5,
        WaveMax = 28,
        AliveBase = 10,
        AlivePer = 2.25,
        AliveMin = 10,
        AliveMax = 42,
        Health = 240,
        Speed = 200,
        Reach = 90,
        GuardRange = 310,
        Opening = 2.6,
        Windup = 0.6,
        BurstRadius = 140,
        Damage = 50,
        Chill = 2,
        Life = 90,
        Leash = 3500,
        Sight = 2500,
        SpawnMin = 150,
        SpawnMax = 440,
        Rise = 0.7,
        Hover = 16,
    },

    Chill = {
        Mul = 0.55,
        Max = 4,
    },

    Rewards = {
        Base = 250,
        Share = 450,
        MinDamage = 900,
        MinFrac = 0,
        Top = { 100, 60, 40 },
        TopRewards = { FESTIVE },
        EscapeShare = 0.5,
    },

    Text = {
        Placed = "You placed %s on the Frost Giant: %s.",
    },

    Light = 733000,
}

CFG.Entrance = CFG.Arrival.Combat
CFG.RiseAt = CFG.Arrival.Breach
G.Defaults = CFG
X.Config = X.Config or {}
X.Config.Giant = CFG

G.NetFX = "MutinyXmas.GiantFX"
G.NetArrival = "MutinyXmas.GiantArrival"

G.FX = {
    Combat = 1,
    Frostfall = 2,
    ShellHit = 3,
    Burst = 8,
    Puff = 9,
    Shatter = 10,
    Thaw = 11,
}

G.CastID = {Charge = 1, Rake = 2, Calve = 3, Hush = 4, Breakwater = 5, Whitebreath = 6}
G.TrackStep = 72

function G.TrackPoint(points, distance)
    local index = math.Clamp(distance/G.TrackStep, 0, #points-1)
    local base = math.floor(index)+1
    return LerpVector(index % 1, points[base], points[math.min(base+1,#points)])
end

G.Phase = {
    Approach = 0,
    Fight = 1,
    Leave = 2,
    Dying = 3,
}

function G.Cfg()
    return (X.Config and X.Config.Giant) or G.Defaults
end

local function Smooth(x)
    x = math.Clamp(x, 0, 1)

    return x * x * (3 - 2 * x)
end

function G.Intensity()
    if X.StormIntensity then return X.StormIntensity() end

    local s, e = GetGlobalFloat("MutinySnow.Start", 0), GetGlobalFloat("MutinySnow.End", 0)
    local now = CurTime()
    if e <= s or now >= e then return 0 end

    local snow = MutinySnow
    if not snow or not isfunction(snow.Intensity) then return 0 end

    return math.Clamp(snow.Intensity(math.Clamp((now - s) / (e - s), 0, 1)) or 0, 0, 1)
end

function G.HasModel(path)
    if not isstring(path) or path == "" then return false end
    if not file.Exists(path, "GAME") then return false end

    return util.IsValidModel(path)
end

local PCF = {
    { "particles/zpn_snowboss_vfx.pcf", { "zpn_snowboss_eye" } },
    { "particles/zpn_snowminion_vfx.pcf", { "zpn_snowminion_eye", "zpn_snowminion_mouth" } },
    { "particles/zpn_icestorm.pcf", { "zpn_icestorm" } },
}

G.Particles = G.Particles or {}

for _, entry in ipairs(PCF) do
    if file.Exists(entry[1], "GAME") then
        game.AddParticles(entry[1])

        for _, name in ipairs(entry[2]) do
            PrecacheParticleSystem(name)
            G.Particles[name] = true
        end
    end
end

function G.ChillMul(ply)
    if not IsValid(ply) then return 1 end
    if ply:GetNW2Float("MutinyXmas.Chill", 0) <= CurTime() then return 1 end

    return G.Cfg().Chill.Mul
end

hook.Add("SetupMove", "MutinyXmas.GiantChill", function(ply, mv)
    if ply:GetNW2Float("MutinyXmas.Chill", 0) <= CurTime() then return end

    local mul = G.Cfg().Chill.Mul

    mv:SetMaxClientSpeed(mv:GetMaxClientSpeed() * mul)
    mv:SetMaxSpeed(mv:GetMaxSpeed() * mul)
end)

