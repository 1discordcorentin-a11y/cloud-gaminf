-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/mayorcoup/sh_config.lua
MAYORCOUP = MAYORCOUP or {}
MAYORCOUP.Config = {}

MAYORCOUP.Config.MinBounty = 150000000
MAYORCOUP.Config.MaxBounty = 5000000000
MAYORCOUP.Config.BountyStep = 10000000

MAYORCOUP.Config.MinMayorTime = 300
MAYORCOUP.Config.CountdownTime = 60
MAYORCOUP.Config.CoupDuration = 450

MAYORCOUP.Config.AttackerReward = 1.0
MAYORCOUP.Config.DefenderReward = 0.5

MAYORCOUP.Config.DefenderCategories = {"Government", "TSF"}

MAYORCOUP.Config.Barriers = {
    {
        model = "models/hunter/blocks/cube2x3x025.mdl",
        pos = Vector(-1491.39, 91.84, -108.21),
        ang = Angle(89.97, 0, 180)
    },
    {
        model = "models/hunter/blocks/cube2x2x025.mdl",
        pos = Vector(-1885.12, -155.03, -139.85),
        ang = Angle(89.99, 90.22, 180)
    }
}

MAYORCOUP.Colors = {
    Background = Color(18, 18, 22),
    BackgroundLight = Color(26, 26, 32),
    Navbar = Color(32, 32, 40),
    Primary = Color(59, 130, 246),
    Success = Color(34, 197, 94),
    Warning = Color(245, 158, 11),
    Error = Color(239, 68, 68),
    Text = Color(255, 255, 255),
    TextMuted = Color(156, 163, 175),
    TextDark = Color(107, 114, 128),
    Accent = Color(99, 102, 241),
    Gold = Color(255, 215, 0),
    Red = Color(220, 38, 38),
    Green = Color(22, 163, 74)
}

