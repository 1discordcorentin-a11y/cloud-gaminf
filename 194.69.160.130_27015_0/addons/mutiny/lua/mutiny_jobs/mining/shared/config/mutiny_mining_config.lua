-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/mining/shared/config/mutiny_mining_config.lua
MUTINY_Mining = MUTINY_Mining or {}
MUTINY_Mining.Config = MUTINY_Mining.Config or {}
MUTINY_Mining.Currencies = MUTINY_Mining.Currencies or {}
MUTINY_Mining.Config.Currency = "darkrp"
MUTINY_Mining.Config.DistanceToRockMining = 10000
MUTINY_Mining.Config.MiningTeams = {
	["Citizen"] = true,
	["Mine Worker"] = true,
}
MUTINY_Mining.Config.WeaponSoundLevel = 50
MUTINY_Mining.Config.PickaxeSkinLevels = {
	["Gold"] = 20,
	["Diamond"] = 50,
}
MUTINY_Mining.Config.IncreaseTemperaturePerHit = 2.5
MUTINY_Mining.Config.RegainAfterOverheatingTemperature = 75
MUTINY_Mining.Config.DistanceTo3D2D = 100000
MUTINY_Mining.Config.MinimumMinerals = 100
MUTINY_Mining.Config.MaximumMinerals = 1000
MUTINY_Mining.Config.MinimumDurability = 100
MUTINY_Mining.Config.MaximumDurability = 1000
MUTINY_Mining.Config.RankXPMultiplier = {
	["mvp"] = 1.25,
	["mvp+"] = 1.25,
	["reserve-staff"] = 1.25,
	["t-moderator"] = 1.25,
	["moderator"] = 1.25,
	["senior-moderator"] = 1.25,
	["administrator"] = 1.25,
	["headadmin"] = 1.25,
	["serverdirector"] = 1.25,
	["senioradmin"] = 1.25,
	["superadmin"] = 1.25,
}
MUTINY_Mining.Config.XPRequiredForLevelDefault = 5000
MUTINY_Mining.Config.XPGrowthRate = 1.4
MUTINY_Mining.Config.AbilityToDecreaseSkills = true
MUTINY_Mining.Config.EnableSkillResetButton = true
MUTINY_Mining.Config.ShouldCostToUpgradeSkills = false
MUTINY_Mining.Config.CostToUpgradeSkillPerLevel = 2500
MUTINY_Mining.Config.InventoryXPos = 0.01
MUTINY_Mining.Config.InventoryYPos = 0.27
MUTINY_Mining.Config.LevelXPos = 0.50
MUTINY_Mining.Config.LevelYPos = 0.03
MUTINY_Mining.Config.HUDShowTime = 30
MUTINY_Mining.Config.MiningZoneEnabled = true
MUTINY_Mining.Config.MiningZoneMin = Vector(3217.401855, 279.906982, -603.196045)
MUTINY_Mining.Config.MiningZoneMax = Vector(4312.140625, 2283.685547, -354.307373)
MUTINY_Mining.Config.SortCraftingBy = "RequiredLevel"
MUTINY_Mining.Config.SortCraftingDescending = false
