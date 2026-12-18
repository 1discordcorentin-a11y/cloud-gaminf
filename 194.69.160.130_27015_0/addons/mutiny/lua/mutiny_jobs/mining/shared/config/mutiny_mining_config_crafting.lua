-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/mining/shared/config/mutiny_mining_config_crafting.lua
MUTINY_Mining.Crafting = {}

MUTINY_Mining.Crafting["weapon_csgo_hegrenade"] = {
	Name = "HE Grenade",
	Description = "A high-explosive fragmentation grenade.",
	Model = "models/weapons/w_grenade.mdl",
	WeaponClass = "weapon_csgo_hegrenade",
	RequiredLevel = 15,
	XPEarn = 250,
	MoneyCost = 0,
	MineralsCost = {
		["Iron"] = 18750,
		["Gold"] = 12500,
		["Bloodstone"] = 6250,
		["Ruby"] = 3500,
		["Amethyst"] = 2000,
		["Emerald"] = 1000,
		["Diamond"] = 250,
	},
	CustomCheck = function( ply ) return true end,
	CustomCheckFailMessage = "",
}

MUTINY_Mining.Crafting["weapon_emp"] = {
	Name = "EMP Grenade",
	Description = "A powerful electromagnetic pulse grenade.",
	Model = "models/weapons/w_grenade.mdl",
	WeaponClass = "weapon_emp",
	RequiredLevel = 30,
	XPEarn = 500,
	MoneyCost = 0,
	MineralsCost = {
		["Iron"] = 37500,
		["Gold"] = 25000,
		["Bloodstone"] = 12500,
		["Ruby"] = 7000,
		["Amethyst"] = 4000,
		["Emerald"] = 2000,
		["Diamond"] = 500,
	},
	CustomCheck = function( ply ) return true end,
	CustomCheckFailMessage = "",
}

MUTINY_Mining.Crafting["m9k_nerve_gas"] = {
	Name = "Nerve Gas",
	Description = "A deadly chemical weapon. Extremely rare and dangerous.",
	Model = "models/weapons/w_smokegrenade.mdl",
	WeaponClass = "m9k_nerve_gas",
	RequiredLevel = 50,
	XPEarn = 1000,
	MoneyCost = 0,
	MineralsCost = {
		["Iron"] = 75000,
		["Gold"] = 50000,
		["Bloodstone"] = 25000,
		["Ruby"] = 14000,
		["Amethyst"] = 8000,
		["Emerald"] = 4000,
		["Diamond"] = 1000,
		["Rare"] = 60,
	},
	CustomCheck = function( ply ) return true end,
	CustomCheckFailMessage = "",
}

