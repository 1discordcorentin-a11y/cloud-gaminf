-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/zevent/witching/sh_witching.lua

zpn = zpn or {}
zpn.config = zpn.config or {}
zpn.Witching = zpn.Witching or {}

zpn.config.Witching = {

    Enabled = false,

    Window = { 18, 24 },

    File = "zpn/witching.txt",

    Duration = 600,

    Warning = 60,

    MinPlayers = 4,

    Retry = 600,

    Boost = {
        pickup = { rate = 2, hourly = 0 },
        ghost = { rate = 2, hourly = 0 },
        minion = { rate = 2, hourly = 0 },
    },

    GhostSpawnMul = 3,

    GhostCap = 45,

    GhostAliveMul = 2.5,

    GhostSpeedMul = 1.35,

    Aggression = {
        BehaviorGap = 0.4,
        WeightBias = 0.4,
        AttackCooldown = 0.35,
        TypeCooldown = 0.45,
        EngagementSlots = 3,
        EngagementRate = 2.75,
        EngagementPerPlayers = 0.45,
        ClaimsPerPlayer = 1.5,
    },

    PumpkinIntervalMul = 0.5,

    StartSound = "zpn_boss_howl_slow",

    Accent = Color(150, 80, 220),

    Fog = {
        Color = Color(40, 20, 60),
        Start = 300,
        End = 2600,
        Density = 0.75,
        FadeIn = 6,
        FadeOut = 6,
    },

    Colour = {
        Saturation = 0.6,
        Contrast = 1.08,
        Add = { 0.03, 0, 0.08 },
    },

    Ambient = {
        Paths = {
            "ambient/atmosphere/hole_amb.wav",
            "ambient/atmosphere/ambience_base.wav",
            "ambient/wind/wind_moderate1.wav",
        },
        Volume = 0.35,
        Fade = 4,
    },

    Flash = {
        GapMin = 40,
        GapMax = 90,
        Brightness = 0.25,
        Rise = 0.15,
        Sounds = { "zpn_ghost_woow", "zpn_ghost_warn" },
        Volume = 0.5,
    },

    Banner = {
        Priority = 80,
        Width = 560,
        Height = 88,
        Title = "Witching Hour",
        Line = "Pumpkins and ghosts pay double",
    },
}

function zpn.Witching.StartTime()
    return GetGlobal2Float("zpn_witching_start", 0)
end

function zpn.Witching.EndTime()
    return GetGlobal2Float("zpn_witching_end", 0)
end

function zpn.Witching.IsActive()
    local endTime = zpn.Witching.EndTime()

    return endTime > 0 and CurTime() < endTime
end

function zpn.Witching.Remaining()
    if not zpn.Witching.IsActive() then return 0 end

    return zpn.Witching.EndTime() - CurTime()
end

