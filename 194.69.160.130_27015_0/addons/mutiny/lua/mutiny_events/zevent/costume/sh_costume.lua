-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/zevent/costume/sh_costume.lua

zpn = zpn or {}
zpn.config = zpn.config or {}
zpn.Costume = zpn.Costume or {}

zpn.config.Costume = {

    Name = "Costume Bonus",

    Case = 801000,

    Required = 3,

    Bonus = 1,

    Hourly = 30,

    RefreshInterval = 5,

    Set = {},
}

zpn.config.Activity.Sources["costume"] = {
    label = zpn.config.Costume.Name,
    unit = 1,
    rate = 1,
    minUnits = 1,
    maxAward = zpn.config.Costume.Bonus,
    cooldown = 0,
    hourly = zpn.config.Costume.Hourly,
}

