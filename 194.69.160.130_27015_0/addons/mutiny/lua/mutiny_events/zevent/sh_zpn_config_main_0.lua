-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/zevent/sh_zpn_config_main.lua

zpn = zpn or {}
zpn.config = zpn.config or {}

local odds = SERVER and include("mutiny_events/zevent/sv_zpn_config_main.lua") or {}

zclib.config.Currency = "$"

zclib.config.CurrencyInvert = true

zclib.config.AdminRanks = {
	["superadmin"] = true
}

zpn.config.SelectedLanguage = "en"

zpn.config.DamageClamp = {
    ["stunstick"] = 0,

    ["m9k_minigun"] = 32,

    ["m9k_minigun2"] = 32,
}

zpn.config.Theme = 1

zpn.config.Mask = {

	DropOnDeath = false,

	NoDraw = false,
}

zpn.config.Destructable = {

	DisableProjectileDamage = true,

    Health = {
        min = 5,
        max = 10,
    },

    Candy = {
        min = 1,
        max = 2,
    },

    DespawnTime = 300,

    CustomDrop = {

        [1] = {
            chance = odds.DestructableCustomDropChance,
            drop = function(ply,pos)

                ply:SetHealth(100)
                zclib.Notify(ply, "You got healed!", 0)
            end,
        }
    }
}

zpn.config.DestructableSpawner = {

    Enabled = false,

    Interval = 15,

    Chance = odds.DestructableSpawnerChance,

    Count = 15,

    UseCustomSpawns = false,

}

zpn.config.Boss = {
    AutoSpawn = {
        Enabled = false,
        Interval = 86400,
        FirstDelay = 3600,
        Chance = odds.BossAutoSpawnChance,
        Limit = 1,
    },

    Notify = {
        Enabled = true,
        notify_spawn = "A Pumpkin Boss has risen $where. Everyone who damages it shares the candy.",
        notify_where = "near the $poi",
        notify_nowhere = "in the city",
        notify_death = "The Pumpkin Boss is down.",
        notify_death_top = "$player dealt the most damage.",
        notify_despawn = "The Pumpkin Boss sank back into the ground.",
        notify_phase2 = "The Reaping begins. The Pumpkin Boss is hitting harder.",
        notify_phase3 = "Harvest Moon. The Pumpkin Boss is enraged and closing the ring.",
        notify_heal = "The Pumpkin Boss is shielded and healing. Break the shield to stop it.",
        notify_grasp = "The Pumpkin Boss has you in its grasp.",
        chatprint = true,
    },

    Prefix = "{orange Pumpkin Boss |}",

    HintRadius = 1800,

    Accent = Color(240, 130, 40),

    Banner = {
        Priority = 60,
        Width = 560,
        Height = 116,
        Title = "Pumpkin Boss",
    },

    PhaseNames = {
        [1] = "The Rising",
        [2] = "The Reaping",
        [3] = "Harvest Moon",
    },

    MusicPaths = {},

    Health = 60000,
    HealthPerPlayer = 15000,
    FighterMinDamage = 2500,
    MaxFighters = 65,
    MaxDamagePerHit = 0.004,
    HealShield = 25000,
    HealCooldown = 60,
    HealMaxDuration = 8,
    KillCandy = 300,
    KillCandyTop = 500,
    Tornado = true,
    Spotlight = true,
    AttackDistance = 5000,
    IdleDespawn = 900,

    AttackBlackList = {},

    Targeting = {
        EngageRadius = 2600,
        RequireLOSBeyond = true,
        LOSCacheTime = 0.5,
        EyeHeight = 250,
    },

    SmallGroup = {
        Threshold = 10,
        MinMult = 0.35,
    },

    Pace = {
        MinGap = 0.25,
        BrainTick = 0.2,
    },

    Phases = {
        Phase2 = 0.7,
        Phase3 = 0.4,
        Mult1 = 1,
        Mult2 = 0.7,
        Mult3 = 0.45,
    },

    DamageFalloff = {
        NearRange = 0,
        FarRange = 2400,
        MinMult = 0.5,
    },

    Weighting = {
        NearRange = 1200,
        MidRange = 2400,
        WeightNear = odds.BossWeightNear,
        WeightMid = odds.BossWeightMid,
        WeightFar = odds.BossWeightFar,
    },

    Heal = {
        Threshold = 0.55,
        PerSecond = 0.001,
        MaxTotal = 0.02,
        ShieldFrac = 0.1,
    },

    Relocate = {
        Interval = 32,
        EnrageInterval = 22,
        EagerCooldown = 14,
        EagerRadius = 1400,
        MinTargets = 10,
        MinTargetsFrac = 0.6,
        Busy = 2.2,
        SinkTime = 1.1,
        RiseTime = 2.2,
        EruptDamage = 135,
        EruptRadius = 520,
        EruptZWindow = 200,
        EruptPush = 750,
        EruptPits = 6,
        EruptPitMin = 300,
        EruptPitMax = 600,
    },

    Pressure = {
        Tick = 0.5,
        HealMult = 1.5,
        MinionAssignInterval = 1,
    },

    Ember = {
        Telegraph = 1.15,
        Radius = 175,
        ZWindow = 120,
        Damage = 69,
        DamageType = DMG_BLAST,
        Push = 0,
        MinCount = 1,
        MaxCount = 22,
        Ratio1 = 0.16,
        Ratio2 = 0.22,
        Ratio3 = 0.34,
        Interval1 = 1.4,
        Interval2 = 1.2,
        Interval3 = 1,
        PerPlayerCooldown = 0.8,
        PitChance = odds.BossEmberPitChance,
        StormCount = 26,
        StormBatches = 4,
        StormDuration = 3.2,
        StormCooldown = 9,
        StormWeight = odds.BossEmberStormWeight,
        StormBusy = 3.6,
    },

    Hazard = {
        Duration = 12,
        Radius = 150,
        ZWindow = 90,
        Damage = 16.5,
        MaxStack = 2,
        DamageType = DMG_BLAST,
        Cap = 26,
        CapEnrage = 40,
        Interval1 = 4,
        Interval2 = 3,
        Interval3 = 2.5,
        PerWave1 = 2,
        PerWave2 = 3,
        PerWave3 = 4,
        OnTargetChance = odds.BossHazardOnTargetChance,
        RingMin = 100,
        RingMax = 1800,
    },

    SlapperFire = {
        Damage = 1,
        Duration = 5,
        Radius = 48,
        ZWindow = 48,
        Cooldown = 0.75,
    },

    Smash = {
        Damage = 180,
        OuterDamage = 52.5,
        Radius = 180,
        OuterRadius = 420,
        ZWindow = 150,
        TrackTime = 0.55,
        TrackStep = 0.1,
        LockTime = 0.85,
        Push = 700,
        OuterPush = 500,
        Range = 750,
        Cooldown = 6,
        Duration = 2.2,
        Weight = odds.BossSmashWeight,
        PitOnImpact = true,
    },

    Shockwave = {
        Damage = 127.5,
        DamageType = DMG_CLUB,
        Telegraph = 1.2,
        MinRadius = 150,
        MaxRadius = 1700,
        Speed = 1035,
        StepTime = 0.1,
        RequireGrounded = true,
        Push = 500,
        Range = 1700,
        Cooldown = 12,
        Duration = 2.8,
        Weight = odds.BossShockwaveWeight,
    },

    Detonation = {
        Damage = 165,
        DamageType = DMG_BLAST,
        Telegraph = 1.7,
        InnerRadius = 250,
        OuterRadius = 1000,
        ZWindow = 250,
        Push = 800,
        Range = 950,
        Cooldown = 18,
        Duration = 2.6,
        Weight = odds.BossDetonationWeight,
        Pits = 8,
        PitMin = 350,
        PitMax = 900,
    },

    Lance = {
        Damage = 225,
        DamageType = DMG_BLAST,
        Radius = 210,
        ZWindow = 120,
        LockTime = 1.6,
        Salvos = 2,
        SalvoCount = 3,
        SalvoDelay = 1.6,
        MinRange = 800,
        Push = 300,
        Cooldown = 10,
        Duration = 3.4,
        Weight = odds.BossLanceWeight,
        PitOnImpact = true,
    },

    Mortar = {
        Count = 12,
        Batches = 3,
        BatchDelay = 0.75,
        Damage = 135,
        RimScale = 0.5,
        Radius = 260,
        ZWindow = 150,
        DamageType = DMG_BLAST,
        FlightTime = 1.1,
        FuseDelay = 0.15,
        LeadTime = 0.5,
        Health = 1200,
        ArmTime = 0.55,
        MinRange = 500,
        MaxRange = 3000,
        Push = 400,
        Cooldown = 11,
        Duration = 3.4,
        Weight = odds.BossMortarWeight,
    },

    Grasp = {
        Telegraph = 1.5,
        PullTime = 1.1,
        PullTicks = 12,
        PullStrength = 900,
        StopDistance = 400,
        MarkRadius = 120,
        MinRange = 1300,
        MinTargets = 4,
        MaxTargets = 12,
        Cooldown = 26,
        Duration = 3.2,
        Weight = odds.BossGraspWeight,
        Phase = 2,
    },

    Fireball = {
        Speed = 900,
        MinionSpeed = 1400,
    },

    Minions = {
        Interval = 18,
        WaveSize = 6,
        Count = 14,
        CountPerTarget = 0.25,
        MinCount = 2,
        Health = 2200,
        Weight = odds.BossMinionsWeight,
        Duration = 2,
        SpawnRetries = 5,

        Shoot = {
            Damage = 22,
            Interval = 1.6,
            Range = 2600
        },

        CircleBoss = true,

        CandyDropOnDeath = {
            max = 4,
            min = 2,
        },
    },

    Enrage = {
        RingStart = 3000,
        RingEnd = 1100,
        RingDuration = 100,
        RingInterval = 2,
        RingPits = 3,
        RingPitLife = 6,
        RingAngleStep = 37,
    },

    FireworkOnDeath = true,
    FireworkMax = 24,

    Loot = {
        ["zpn_destructable"] = 10,
        ["zpn_partypopper"] = 8,
    }
}

zpn.config.Minion = {

    AutoSpawn = {

        Interval = 120,

        Chance = odds.MinionAutoSpawnChance,

        Limit = 5,
    }
}

zpn.config.Candy = {

    DespawnTime = 60,

    SellValue = 0,
}

zpn.config.Data = {

    Save = true,

    Save_Interval = 120,

    Whitelist = {

    }
}

zpn.config.Scoreboard = {

    UpdateInterval = 60,

    ShowGlobal = true,

    RankBlackList = {

    }
}

zpn.config.Ghost = {

    Health = 1500,

    Scale = 0.5,

    Health_OnSuccess = 0.1,

    HidingPos = Vector(0,0,0),

    Steal = {
        enabled = false,
        max = 10,
        min = 5
    },

    KillReward = 10,

    Action_Interval = 60,

    ParalizeTime = 3,

    IdleTime = 5,

    Targets = {
        Destructables = true,
        Players = true,
    },

    HuntDamage = 20,

    PlayerAttack_Cooldown = 120,

    Roam = {

        Enabled = false,

        PerPlayers = 2,

        Min = 3,

        Max = 16,

        Speed = 140,

        HoverMin = 4,

        HoverMax = 14,

        BobHeight = 5,
    },

    Types = {

        [1] = {
            name = "Wisp",

            color = Color(90, 170, 255, 255),

            weight = odds.WispWeight,

            MaxAlive = 6,

            CooldownMin = 20,

            CooldownMax = 34,

            AmbientSpeed = 1.15,

            Behaviors = odds.WispBehaviors,

            Ambient = odds.WispAmbient,
        },

        [2] = {
            name = "Wraith",

            color = Color(215, 25, 25, 255),

            weight = odds.WraithWeight,

            MaxAlive = 5,

            CooldownMin = 16,

            CooldownMax = 28,

            AmbientSpeed = 1.05,

            Behaviors = odds.WraithBehaviors,

            Ambient = odds.WraithAmbient,
        },

        [3] = {
            name = "Gorger",

            color = Color(255, 110, 0, 255),

            weight = odds.GorgerWeight,

            MaxAlive = 4,

            CooldownMin = 14,

            CooldownMax = 24,

            AmbientSpeed = 1,

            Behaviors = odds.GorgerBehaviors,

            Ambient = odds.GorgerAmbient,
        },

        [4] = {
            name = "Lurker",

            color = Color(145, 40, 230, 255),

            weight = odds.LurkerWeight,

            MaxAlive = 3,

            CooldownMin = 18,

            CooldownMax = 30,

            AmbientSpeed = 0.8,

            Behaviors = odds.LurkerBehaviors,

            Ambient = odds.LurkerAmbient,
        },

        [5] = {
            name = "Banshee",

            color = Color(0, 205, 195, 255),

            weight = odds.BansheeWeight,

            MaxAlive = 2,

            CooldownMin = 30,

            CooldownMax = 48,

            AmbientSpeed = 0.8,

            Behaviors = odds.BansheeBehaviors,

            Ambient = odds.BansheeAmbient,

            Wail = {
                Windup = 1.8,
                Radius = 600,
                Damage = 14,
                SlowMult = 0.55,
                SlowTime = 6,
                MaxTargets = 6,
                Shake = 6,
                FXDuration = 2.5,
            },
        },

        [6] = {
            name = "Leech",

            color = Color(95, 215, 30, 255),

            weight = odds.LeechWeight,

            MaxAlive = 3,

            CooldownMin = 26,

            CooldownMax = 42,

            AmbientSpeed = 1,

            Behaviors = odds.LeechBehaviors,

            Ambient = odds.LeechAmbient,

            Drain = {
                Range = 260,
                Duration = 8,
                Interval = 1,
                Damage = 6,
                Heal = 40,
                BreakDistance = 700,
                Speed = 330,
            },
        },

        [7] = {
            name = "Flicker",

            color = Color(255, 205, 0, 255),

            weight = odds.FlickerWeight,

            MaxAlive = 3,

            CooldownMin = 15,

            CooldownMax = 26,

            AmbientSpeed = 1.4,

            Behaviors = odds.FlickerBehaviors,

            Ambient = odds.FlickerAmbient,

            Blink = {
                Hops = 4,
                Interval = 0.55,
                Distance = 420,
                Range = 1800,
            },
        },

        [8] = {
            name = "Shade",

            color = Color(80, 45, 175, 255),

            weight = odds.ShadeWeight,

            MaxAlive = 2,

            CooldownMin = 28,

            CooldownMax = 45,

            AmbientSpeed = 0.9,

            Behaviors = odds.ShadeBehaviors,

            Ambient = odds.ShadeAmbient,

            Douse = {
                Duration = 7,
                Range = 450,
                Radius = 550,
                Darkness = 0.85,
                FXDuration = 7,
                MaxTargets = 6,
                Search = 1400,
                Speed = 380,
                Damage = 6,
                SlowMult = 0.7,
                SlowTime = 5,
            },
        },
    },

    Scare = {
        Damage = 10,
        SlowTime = 8,
        SlowMult = 0.75,
        FXTime = 1.5,
    },

    BlackList = {

    },

    Rebirth = false,

    SpawnOnMapLoad = false,
}

zpn.config.Ghost.Fairness = {

    Enabled = true,

    PeriodPerPlayer = 12,

    PeriodMin = 60,

    PeriodMax = 600,

    ApproachRange = 12000,

    ApproachMaxDist = 6000,

    MaxAnchorsPerPlayer = 2,

    StarvationWeight = 4,

    DistanceWeight = 1,

    RecentWeight = 1.5,

    RecentWindow = 600,

    RecentCap = 4,

    UnseenBonus = 0.6,

    SeenBonus = 0.6,

    GrudgeBonus = 1.2,

    Jitter = 0.35,

    MaxGhostsPerPlayer = 2,

    ClaimedPenalty = 2.5,

    DoubleUpStarve = 0.75,

    ClaimTime = 22,

    CommitGrace = 4,

    SoftFraction = 0.35,

    ScaleAtPlayers = 10,

    MinMult = 1,

    MaxMult = 1.35,

    DeathCooldown = 12,

    LedgerRetain = 900,

    InShopTimeout = 60,
}

zpn.config.Ghost.Perception = {

    Interval = 0.5,

    SenseRange = 2200,

    SenseMaxPlayers = 12,

    TraceRange = 1200,

    TraceBudget = 3,

    NoticeRange = 900,

    StareAngle = 25,

    NoticeGain = 0.25,

    NoticeDecay = 0.35,

    NoticeThreshold = 0.8,

    FaceRange = 700,

    ReactRange = 650,

    ReactDelay = 1.1,

    ReactCooldown = 25,
}

zpn.config.Ghost.Memory = {

    GrudgeTime = 45,

    LastSeenTTL = 25,

    InvestigateTime = 5,

    InvestigateSpeed = 200,

    ReacquireRange = 700,

    SweepRadius = 140,
}

zpn.config.Ghost.Coordination = {

    Separation = 500,

    AreaOverlap = 700,
}

zpn.config.Ghost.Defense = {

    BurstWindow = 1.5,

    BreakOffDamage = 150,

    StaggerTime = 0.9,

    StaggerImmune = 4,

    CautiousHealth = 0.45,

    FleeHealth = 0.25,

    FleeSpeed = 520,

    FleeTime = 4,

    FleeCooldown = 10,

    FleeMin = 700,

    FleeMax = 1100,

    CoverTries = 6,

    JukeMin = 180,

    JukeMax = 320,

    JukeSpeed = 700,
}

zpn.config.Ghost.Retaliation = {

    Chance = odds.GhostRetaliationChance,

    GrudgeScale = 4,

    GrudgeMax = 35,

    MaxHunters = 1,
}

zpn.config.Ghost.Scoring = {

    WeightBias = 25,

    Sharpness = 2,

    RepeatMult = 0.6,

    RepeatMult2 = 0.55,

    FailMult = 0.25,

    FailSuppress = 12,

    OverlapMult = 0.4,

    StaredAtMult = 0.5,

    LowHealthRiskyMult = 0.4,

    LowHealthSafeMult = 1.5,

    GapMin = 9,

    GapMax = 18,

    GapScaleAt = 10,

    GapMinMult = 0.5,

    GapMaxMult = 1.5,

    RetryMin = 2.5,

    RetryMax = 5,
}

zpn.config.Ghost.Stalk = {

    MinRange = 250,

    MinStandoff = 180,

    MaxStandoff = 420,

    OrbitDrift = 14,

    HoldGrace = 1.5,
}

zpn.config.Ghost.Haunt = {

    PounceRange = 150,

    Lead = 0.35,
}

zpn.config.Ghost.Ambush = {

    MaxTravel = 3500,

    PlaceTries = 4,

    Deadline = 10,

    HoldTime = 12,

    TriggerRange = 160,
}

zpn.config.Ghost.Pumpkin = {

    MaxTravel = 3500,

    IdleTravel = 6000,
}

zpn.config.Ghost.Director = {

    SpawnPerTick = 3,
}

zpn.config.Ghost.Engagement = {

    Enabled = true,

    PerPlayers = 12,

    Min = 4,

    Max = 5,

    RatePerPlayer = 0.156,

    RateMin = 3.7,

    RateMax = 14,

    IntervalJitter = 0.25,

    SlotTime = 60,

    RetryMin = 4,

    RetryMax = 8,
}

zpn.config.Ghost.Ambient = {

    RepeatMult = 0.35,

    PatrolMin = 12,

    PatrolMax = 22,

    PatrolRadMin = 900,

    PatrolRadMax = 2000,

    TransitMin = 1800,

    TransitMax = 3200,

    LingerMin = 70,

    LingerMax = 170,

    WatchMin = 650,

    WatchMax = 1150,

    WatchCandidates = 4,

    CrowdPenalty = 1.5,

    EngagedPenalty = 0.75,

    AnchorPenalty = 0.5,

    MaxObservers = 1,

    WatchFloor = -0.35,

    GatherRange = 4000,
}

zpn.config.Ghost.HuntReach = 90

zpn.config.Ghost.Look = {

    GlowMap = "soft",

    TextureURL = "https://cdn.mty.gg/halloween/",

    SoftEmissive = "zpn_ghost_em_soft_v1",

    SoftDiffuse = "zpn_ghost_diff_soft_v1",

    GlowPeak = 0.4,

    GlowStrength = 0.85,

    BodyGlow = 0.25,

    FlatScale = 0.5,
}

zpn.config.Ghost.Roam.ApproachSpeed = 240

zpn.config.Ghost.Roam.ApproachClose = 900

zpn.config.Ghost.Roam.StageMin = 500

zpn.config.Ghost.Roam.StageMax = 900

zpn.config.Ghost.Roam.PatrolMin = 700

zpn.config.Ghost.Roam.PatrolMax = 1400

zpn.config.Ghost.Roam.WaypointMin = 6

zpn.config.Ghost.Roam.WaypointMax = 14

zpn.config.Ghost.Roam.WaypointTries = 6

zpn.config.Ghost.Roam.WaypointFailCap = 3

zpn.config.Ghost.Roam.MaxZDelta = 220

zpn.config.Ghost.Roam.StuckProgress = 48

zpn.config.Ghost.Roam.StuckInterval = 3

zpn.config.Ghost.Roam.ArriveDist = 6

zpn.config.Ghost.Roam.HuntStandoff = 55

zpn.config.Ghost.Roam.GroundTraceUp = 8

zpn.config.Ghost.Roam.GroundTraceDown = 4096

zpn.config.Ghost.Roam.HoverRise = 600

zpn.config.Ghost.Roam.HoverFall = 320

zpn.config.Ghost.Roam.TurnSpeed = 540

zpn.config.Ghost.Roam.FaceHeight = 14

zpn.config.Ghost.Roam.FaceSpeedMax = 220

zpn.config.Ghost.Roam.FloorDrop = 48

zpn.config.Ghost.Types[5].Wail.MinTargets = 2

zpn.config.Ghost.Types[8].Douse.Patience = 2.5

zpn.config.AntiGhostSign = {

    Distance = 500
}

zpn.config.PartyPopper = {

    Damage = {

        ["zpn_bomb"] = 10000,

        ["zpn_destructable"] = 10000,

        ["zpn_ghost"] = 750,

        ["zpn_minion"] = 400,

        ["zpn_boss"] = 5000,
    },

    ttt_damage = 100,

    Ammo = 3,
}

zpn.config.NPC = {

    Capabilities = true,
}

zpn.config.LootSpawner = {

	Radius = 50,

	Count = 8,

	Interval = 1800,

	Limit = 6,

    RandomStyle = true,
}

zpn.config.Beartrap = {

	Duration = 60,

	TrapCooldown = 30
}

zpn.config.Activity = {

    Enabled = false,

    CapWindow = 3600,

    Multiplier = 1,

    AnnounceAt = 10,

    PlaytimeInterval = 1800,

    Sources = {

        ["playtime"] = { label = "Time on the Server", unit = 1, rate = 12, minUnits = 1, maxAward = 12, cooldown = 0, hourly = 24 },

        ["pickup"] = { label = "Candy Pickup", unit = 1, rate = 1, minUnits = 1, maxAward = 90, cooldown = 0, hourly = 90 },

        ["ghost"] = { unit = 1, rate = 1, minUnits = 1, maxAward = 100, cooldown = 0, hourly = 100 },

        ["minion"] = { label = "Pumpkin Minion", unit = 1, rate = 1, minUnits = 1, maxAward = 10, cooldown = 0, hourly = 60 },

        ["boss"] = { label = "Pumpkin Boss", unit = 1, rate = 1, minUnits = 1, maxAward = 800, cooldown = 0, hourly = 1600 },

        ["bank_vault"] = { label = "Bank Vault", unit = 1, rate = 60, minUnits = 1, maxAward = 60, cooldown = 0, hourly = 180 },

        ["bank_vault_crew"] = { label = "Bank Raid", unit = 1, rate = 25, minUnits = 1, maxAward = 25, cooldown = 0, hourly = 75 },

        ["mayor_vault"] = { label = "Mayor Vault", unit = 1, rate = 45, minUnits = 1, maxAward = 45, cooldown = 0, hourly = 135 },

        ["hitman"] = { label = "Hit Contract", unit = 1, rate = 10, minUnits = 1, maxAward = 10, cooldown = 0, hourly = 60 },

        ["money_clean"] = { label = "Money Wash", unit = 100000, rate = 1, minUnits = 50000, maxAward = 20, cooldown = 0, hourly = 60 },

        ["care_package"] = { label = "Care Package", unit = 1, rate = 8, minUnits = 1, maxAward = 8, cooldown = 60, hourly = 40 },

        ["backrooms"] = { label = "Backrooms Escape", unit = 1, rate = 75, minUnits = 1, maxAward = 75, cooldown = 0, hourly = 150 },

        ["treat"] = { label = "Trick or Treat", unit = 1, rate = 1, minUnits = 1, maxAward = 4, cooldown = 0, hourly = 40, announce = false },

        ["arrest"] = { label = "Wanted Arrest", unit = 1, rate = 4, minUnits = 1, maxAward = 4, cooldown = 0, hourly = 30 },

        ["arena"] = { label = "Arena Win", unit = 1, rate = 8, minUnits = 1, maxAward = 8, cooldown = 300, hourly = 32 },

        ["comp_win"] = { label = "Battles Win", unit = 1, rate = 40, minUnits = 1, maxAward = 40, cooldown = 0, hourly = 80 },

        ["comp_loss"] = { label = "Battles Match", unit = 1, rate = 15, minUnits = 1, maxAward = 15, cooldown = 0, hourly = 30 },

        ["nuke_defuse"] = { label = "Device Defusal", unit = 1, rate = 25, minUnits = 0.01, maxAward = 25, cooldown = 0, hourly = 50 },

        ["coup_attack"] = { label = "Mayor Coup", unit = 1, rate = 30, minUnits = 1, maxAward = 30, cooldown = 0, hourly = 60 },

        ["coup_defend"] = { label = "Coup Defence", unit = 1, rate = 15, minUnits = 1, maxAward = 15, cooldown = 0, hourly = 45 },

        ["challenge_Daily"] = { label = "Daily Challenge", unit = 1, rate = 15, minUnits = 1, maxAward = 15, cooldown = 0, hourly = 30 },

        ["challenge_Weekly"] = { label = "Weekly Challenge", unit = 1, rate = 40, minUnits = 1, maxAward = 40, cooldown = 0, hourly = 120 },

        ["challenge_Monthly"] = { label = "Monthly Challenge", unit = 1, rate = 75, minUnits = 1, maxAward = 75, cooldown = 0, hourly = 225 },

        ["levelup"] = { label = "Level Up", unit = 1, rate = 12, minUnits = 1, maxAward = 60, cooldown = 0, hourly = 60 },

        ["weed"] = { label = "Weed Sale", unit = 5000, rate = 2, minUnits = 500, maxAward = 40, cooldown = 0, hourly = 80 },

        ["meth"] = { label = "Meth Sale", unit = 25000, rate = 1, minUnits = 5000, maxAward = 40, cooldown = 0, hourly = 80 },

        ["cocaine"] = { label = "Cocaine Sale", unit = 1, rate = 2, minUnits = 1, maxAward = 12, cooldown = 0, hourly = 80 },

        ["moonshine"] = { label = "Moonshine Sale", unit = 1, rate = 2, minUnits = 1, maxAward = 40, cooldown = 0, hourly = 80 },

        ["lean"] = { label = "Lean Sale", unit = 3, rate = 1, minUnits = 1, maxAward = 25, cooldown = 0, hourly = 60 },

        ["pills"] = { label = "Pill Sale", unit = 1, rate = 4, minUnits = 1, maxAward = 30, cooldown = 0, hourly = 80 },

        ["cigarettes"] = { label = "Cigarette Run", unit = 8, rate = 1, minUnits = 1, maxAward = 30, cooldown = 0, hourly = 80 },

        ["fireworks"] = { label = "Firework Sale", unit = 1, rate = 1, minUnits = 1, maxAward = 40, cooldown = 0, hourly = 80 },

        ["wine"] = { label = "Wine Sale", unit = 8000, rate = 1, minUnits = 1750, maxAward = 30, cooldown = 0, hourly = 60 },

        ["printer"] = { label = "Printer Rack", unit = 100000, rate = 1, minUnits = 20000, maxAward = 60, cooldown = 0, hourly = 60 },

        ["crypto"] = { label = "Crypto Wallet", unit = 100000, rate = 1, minUnits = 20000, maxAward = 30, cooldown = 0, hourly = 60 },

        ["mining"] = { label = "Mineral Sale", unit = 25, rate = 1, minUnits = 1, maxAward = 40, cooldown = 0, hourly = 80 },

        ["oil"] = { label = "Fuel Sale", unit = 8, rate = 1, minUnits = 1, maxAward = 30, cooldown = 0, hourly = 80 },

        ["trash"] = { label = "Scrap Sale", unit = 25000, rate = 1, minUnits = 2500, maxAward = 25, cooldown = 0, hourly = 60 },

        ["gold"] = { label = "Gold Sale", unit = 15000, rate = 1, minUnits = 1000, maxAward = 30, cooldown = 0, hourly = 60 },

        ["pizza"] = { label = "Pizza Sale", unit = 1, rate = 1, minUnits = 1, maxAward = 4, cooldown = 0, hourly = 30 },

        ["smoothie"] = { label = "Smoothie Sale", unit = 1, rate = 1, minUnits = 1, maxAward = 4, cooldown = 0, hourly = 30 },

        ["fishing"] = { label = "Catch", unit = 2, rate = 1, minUnits = 1, maxAward = 3, cooldown = 0, hourly = 60 },

        ["cityworker"] = { label = "City Job", unit = 1, rate = 3, minUnits = 1, maxAward = 6, cooldown = 0, hourly = 75 },

        ["govwork"] = { label = "Government Work", unit = 1, rate = 3, minUnits = 1, maxAward = 6, cooldown = 0, hourly = 75 },

        ["craft"] = { label = "Crafting", unit = 1, rate = 2, minUnits = 1, maxAward = 6, cooldown = 0, hourly = 60 },

        ["unbox_Rare"] = { label = "Rare Unbox", unit = 1, rate = 1, minUnits = 1, maxAward = 100, cooldown = 0, hourly = 0 },

        ["unbox_Epic"] = { label = "Epic Unbox", unit = 1, rate = 3, minUnits = 1, maxAward = 100, cooldown = 0, hourly = 0 },

        ["unbox_Legendary"] = { label = "Legendary Unbox", unit = 1, rate = 8, minUnits = 1, maxAward = 100, cooldown = 0, hourly = 0 },

        ["unbox_Glitched"] = { label = "Glitched Unbox", unit = 1, rate = 15, minUnits = 1, maxAward = 100, cooldown = 0, hourly = 0 },

        ["unbox_Mythical"] = { label = "Mythical Unbox", unit = 1, rate = 25, minUnits = 1, maxAward = 120, cooldown = 0, hourly = 0 },

        ["unbox_Antique"] = { label = "Antique Unbox", unit = 1, rate = 1, minUnits = 1, maxAward = 100, cooldown = 0, hourly = 0 },

        ["unbox_Ethereal"] = { label = "Ethereal Unbox", unit = 1, rate = 20, minUnits = 1, maxAward = 120, cooldown = 0, hourly = 0 },

        ["unbox_Royal"] = { label = "Royal Unbox", unit = 1, rate = 6, minUnits = 1, maxAward = 120, cooldown = 0, hourly = 0 },

        ["unbox_Summer"] = { label = "Summer Unbox", unit = 1, rate = 8, minUnits = 1, maxAward = 100, cooldown = 0, hourly = 0 },

        ["unbox_Festive"] = { label = "Festive Unbox", unit = 1, rate = 8, minUnits = 1, maxAward = 100, cooldown = 0, hourly = 0 },

        ["unbox_Anniversary"] = { label = "Anniversary Unbox", unit = 1, rate = 8, minUnits = 1, maxAward = 100, cooldown = 0, hourly = 0 },

        ["unbox_Spooky"] = { label = "Spooky Unbox", unit = 1, rate = 10, minUnits = 1, maxAward = 150, cooldown = 0, hourly = 0 },

        ["unbox_Candy"] = { label = "Candy Unbox", unit = 1, rate = 12, minUnits = 1, maxAward = 150, cooldown = 0, hourly = 0 },
    }
}

