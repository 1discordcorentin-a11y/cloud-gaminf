-- oink.industries
-- lua source: addons/mutiny/lua/jblacklist/sh_blacklists_config.lua

jBlacklist.BLConfig.RefundItems = true

jBlacklist.BLConfig.ClassWhitelist = {"prop_vehicle_prisoner_pod"}

jBlacklist.BLConfig.WeaponsBlacklist = {
	"stunstick",
	"gmod_camera",
}

jBlacklist.BLConfig.WeaponPacks = {
	"weapon_",
	"cw_",
	"fas2_",
	"m9k_",
}

jBlacklist.BLConfig.WeaponWhitelist = {
	"gmod_camera",

	"weapon_physcannon",
	"weapon_bugbait",
	"weapon_fists",
	"weapon_medkit",
	"weapon_physgun",
	"weapon_keypadchecker",

	"fas2_ammobox",
	"fas2_ifak",

	"cw_smoke_grenade",
	"cw_flash_grenade",
	"weapon_handcuffed",
}

jBlacklist.BLConfig.RespawnTimer = 5

jBlacklist.BLConfig.DrawNLRTime = true

jBlacklist.BLConfig.IgnoredTools = {
	"editentity",
	"example",
}

jBlacklist.BLConfig.PropsEnts = {
	Props = true,
	Entities = true,
	Vehicles = true,
	NPCs = true,
	Ragdolls = true,
	SWEPs = true,
}
