-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/zevent/stash/sh_stash.lua

zpn = zpn or {}
zpn.config = zpn.config or {}
zpn.Stash = zpn.Stash or {}

zpn.config.Stash = {

    Name = "Candy Stash",

    Enabled = false,

    Model = "models/zerochain/props_pumpkinnight/zpn_candydrop.mdl",

    Color = Color(255, 176, 84),

    Count = 4,

    Band = { 700, 2600 },

    Spread = 500,

    Value = { 4, 10 },

    MaxPerRun = 30,

    MinClearance = 1,

    MinLine = 350,

    ExitKeepOut = 500,

    Tries = 60,

    FloodLimit = 6000,

    EntityCeiling = 7500,

    UseDistance = 150,

    TriggerPad = 12,

    NotifyCooldown = 3,

    CheckInterval = 5,

    Light = {
        Color = Color(255, 150, 60),
        Brightness = 0.35,
        Size = 140,
        Height = 18,
        Interval = 0.1,
    },
}

zpn.config.Activity.Sources["stash"] = { unit = 1, rate = 1, minUnits = 1, maxAward = zpn.config.Stash.Value[2], cooldown = 0, hourly = 50 }

