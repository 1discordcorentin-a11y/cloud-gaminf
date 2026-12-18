-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/leveling/config/config.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local C = {}

C.Debug = false

C.Admins = {
    ["superadmin"] = true
}

C.Prefix = "[Leveling]"

C.PrefixColor = Color(200, 0, 200)

C.XPBase = 400

C.XPScale = 90

C.XPPower = 1.5

C.OverflowXP = 80000

C.LevelLimit = 50

C.TopLimit = 25

C.TopCooldown = 60

C.CurrencyName = "Skill Points"

C.LastLevelBehaviour = "accumulate"

C.PrestigeIcon = "PRD5a77"
C.PrestigeIconChar = "★"
C.NoPrestigeColor = Color(117, 117, 117)
C.PrestigeColors = {
    Color(255, 255, 255),
    Color(253, 253, 168),
    Color(252, 178, 95),
    Color(255, 153, 0),
    Color(180, 255, 110),
    Color(30, 255, 0),
    Color(41, 255, 166),
    Color(0, 255, 170),
    Color(128, 0, 255),
    Color(255, 0, 0)
}

C.AutoPrestige = false
C.PlaytimeBonusInterval = 30
C.AnnounceEvery = 10

C.MaxPrestige = 4
C.PrestigeCost = 100000000
C.PrestigeXPBonus = 0.25
C.PrestigePointEvery = 2
C.LegacySwapCost = 100000000
C.SaleBonusHourlyCap = 3000000

C.GroupBonuses = {
    ["superadmin"] = 2
}

C.PerkPointsPerLevel = 1

C.StartingPerkPoints = 0

C.BasePerkCost = 2500000

C.PerkCostPerTier = 2500000

Leveling.Config = C
