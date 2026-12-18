-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/nukedefusal/sh_config.lua
NUKEDEFUSAL = NUKEDEFUSAL or {}

NUKEDEFUSAL.Config = {

    DefusalTime = 300,
    DefusalReward = 500000000,
    KillReward = 50000,
    DefusalRadius = 850,
    RequiredDefusalTime = 225,

    EncryptionDuration = 20,
    DecryptionDuration = 15,
    DecryptedDisplayDuration = 7,
    CountdownDuration = 60,

    NukeKillRadius = 99999,
    NukeDamage = 10000,

    Prelude = {
        ease = 60,
        buildup = 120,
        storm = 12,
        reveal = 10,
        arming = 0,
    },

    Stages = { "CASING", "POWER", "TRIGGER", "CORE", "SAFE" },

    DefusalLocations = {
        ["rp_downtown_tits_v2"] = {
            {
                name = "City Center",
                pos = Vector(-1901.073730, -1697.031250, -131.968750),
                ang = Angle(0, 0, 0)
            },
            {
                name = "Car Park",
                pos = Vector(-1952.201538, -5170.742676, -131.968750),
                ang = Angle(0, 90, 0)
            },
            {
                name = "Pier Terminal",
                pos = Vector(2700.836426, -4021.840332, -131.968750),
                ang = Angle(0, 180, 0)
            }
        },
         ["rp_downtown_tits_v2_xmas"] = {
            {
                name = "City Center",
                pos = Vector(-1901.073730, -1697.031250, -131.968750),
                ang = Angle(0, 0, 0)
            },
            {
                name = "Car Park",
                pos = Vector(-1952.201538, -5170.742676, -131.968750),
                ang = Angle(0, 90, 0)
            },
            {
                name = "Pier Terminal",
                pos = Vector(2700.836426, -4021.840332, -131.968750),
                ang = Angle(0, 180, 0)
            }
        }
    },

    Colors = {
        Nuclear = Color(255, 255, 0),
        Warning = Color(255, 50, 50),
        Success = Color(50, 255, 50),
        Background = Color(46, 46, 46),
        BackgroundDark = Color(36, 36, 36),
        Text = Color(255, 255, 255),
        Encrypted = Color(0, 255, 0),
        Hazard = Color(255, 196, 0),
        Alert = Color(255, 36, 24),
        Safe = Color(90, 230, 120),
    }
}

local P = NUKEDEFUSAL.Config.Prelude

P.stormAt = P.buildup
P.revealAt = P.buildup + P.storm
P.armingAt = P.revealAt + P.reveal
P.total = P.armingAt + P.arming

