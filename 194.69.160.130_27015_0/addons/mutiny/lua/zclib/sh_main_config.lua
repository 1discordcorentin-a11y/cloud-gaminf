-- oink.industries
-- lua source: addons/mutiny/lua/zclib/sh_main_config.lua
zclib = zclib or {}
zclib.config = zclib.config or {}

zclib.config.Debug = false

zclib.config.NetTrack = false

zclib.config.Currency = "$"

zclib.config.CurrencyInvert = false

zclib.config.AdminRanks = {
	["owner"] = true,
	["superadmin"] = true,
	["Super Admin"] = true,
}

zclib.config.ImageSizeLimit = 5000
zclib.config.ImageServices = {
	["imgur"] = "https://cdn.mty.gg/",
	["imgpile"] = "https://imgpile.com/images/",
	["cdn"] = "https://cdn.mty.gg/"
}

zclib.config.ActiveImageService = "cdn"

zclib.config.Police = {
	Jobs = {}
}

zclib.config.CleanUp = {
	SkipOnTeamChange = {}
}

zclib.config.Inventory = {

	PlayerInv = false,

	ShowItemPickup = false,

	DropOnDeath = false,

	AllowedItems = {
		"prop_physics",
		"weapon_",
		"weapons_",
		"durgz_",
		"drug_",
		"drugs_",
		"item_health",
		"item_battery",
		"item_ammo",
		"item_box",
		"item_rpg_round",
		"spawned_shipment",
		"spawned_weapon",
		"spawned_food",
		"food",
		"spawned_ammo",
		"m9k_",
		"ls_sniper",
		"bb_",
		"manhack_welder",
		"tfa_",
		"zss_mine",
		"combine_mine",
	},

	BannedItems = {"sent_ball"},
}

zclib.config.PredefinedNames = {
	["sent_ball"] = "Super Bouncer",
	["item_healthkit"] = "Health Kit",
	["item_ammo_357"] = "357 Ammo",
	["item_ammo_357_large"] = "357 Ammo (Large)",
	["item_ammo_ar2"] = "AR2 Ammo",
	["item_ammo_ar2_large"] = "AR2 Ammo (Large)",
	["item_ammo_ar2_altfire"] = "AR2 Orb",
	["item_ammo_crossbow"] = "Crossbow Bolts",
	["item_healthvial"] = "Health Viral",
	["item_ammo_pistol"] = "Pistol Ammo",
	["item_ammo_pistol_large"] = "Pistol Ammo (Large)",
	["item_rpg_round"] = "RPG Round",
	["item_box_buckshot"] = "Shotgun Ammo",
	["item_ammo_smg1"] = "SMG Ammo",
	["item_ammo_smg1_large"] = "SMG Ammo (Large)",
	["item_ammo_smg1_grenade"] = "SMG Grenade",
	["item_battery"] = "Suit Battery"
}

