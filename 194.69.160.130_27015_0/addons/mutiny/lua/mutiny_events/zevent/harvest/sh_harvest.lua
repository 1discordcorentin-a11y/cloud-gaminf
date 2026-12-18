-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/zevent/harvest/sh_harvest.lua

zpn = zpn or {}
zpn.config = zpn.config or {}
zpn.Harvest = zpn.Harvest or {}

zpn.config.Harvest = {

    Name = "Soul Harvest",

    Scheduled = false,

    Every = 21600,

    Jitter = 1800,

    Duration = 2700,

    Warning = 120,

    MinPlayers = 8,

    Retry = 600,

    SkipWitching = true,

    WitchingGap = 300,

    Target = 3000,

    TargetPerPlayer = 55,

    TargetMin = 400,

    TargetMax = 7500,

    EndOnTarget = true,

    Qualify = 125,

    Case = 801000,

    CaseLabel = "Halloween Accessory Bag",

    CaseAmount = 1,

    ConsolationShare = 0.1,

    ConsolationMax = 75,

    Milestones = { 0.25, 0.5, 0.75, 0.9 },

    Ignore = { ["harvest"] = true },

    HoldTime = 25,

    ContribInterval = 5,

    SaveInterval = 30,

    GrantRetry = 5,

    PendingDays = 7,

    File = "zpn/harvest.txt",

    StartSound = "zpn_boss_howl_slow",

    WinSound = "zpn_partypopper_heavy",

    LoseSound = "zpn_ghost_warn",

    HideInBackrooms = true,

    Accent = Color(118, 212, 158),

    Banner = {
        Priority = 90,
        Width = 560,
        Height = 104,
        Title = "Soul Harvest",
    },
}

zpn.config.Activity.Sources["harvest"] = {
    label = zpn.config.Harvest.Name,
    unit = 1,
    rate = 1,
    minUnits = 1,
    maxAward = zpn.config.Harvest.ConsolationMax,
    cooldown = 0,
    hourly = zpn.config.Harvest.ConsolationMax * 2,
    announce = false,
}

function zpn.Harvest.Target()
    return GetGlobal2Int("zpn_harvest_target", 0)
end

function zpn.Harvest.Total()
    return GetGlobal2Int("zpn_harvest_total", 0)
end

function zpn.Harvest.StartTime()
    return GetGlobal2Float("zpn_harvest_start", 0)
end

function zpn.Harvest.EndTime()
    return GetGlobal2Float("zpn_harvest_end", 0)
end

function zpn.Harvest.ResultTime()
    return GetGlobal2Float("zpn_harvest_result", 0)
end

function zpn.Harvest.Won()
    return GetGlobal2Bool("zpn_harvest_won", false)
end

function zpn.Harvest.IsActive()
    local endTime = zpn.Harvest.EndTime()

    return endTime > 0 and CurTime() < endTime
end

function zpn.Harvest.Remaining()
    if not zpn.Harvest.IsActive() then return 0 end

    return zpn.Harvest.EndTime() - CurTime()
end

function zpn.Harvest.Showing()
    return zpn.Harvest.IsActive() or CurTime() < zpn.Harvest.ResultTime()
end

