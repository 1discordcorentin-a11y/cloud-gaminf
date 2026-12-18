-- oink.industries
-- lua source: addons/mutiny/lua/care_package/configuration/items.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local odds = SERVER and include("care_package/configuration/sv_items.lua") or {}

CarePackage.Config.Drops = {}

CarePackage:AddItem(1000000, "Money", {
	Chance = odds[1],
	Color = XeninUI.Theme.Yellow
})
CarePackage:AddItem("m9k_dbarrel", "Weapon", {
	Chance = odds[2],
	Color = XeninUI.Theme.Yellow
})

CarePackage:AddItem("m9k_dbarrel", "Weapon", {
	Chance = odds[3],
	Color = XeninUI.Theme.Purple
})

CarePackage:AddItem("m9k_barret_m82", "Weapon", {
	Chance = odds[4],
	Color = XeninUI.Theme.Purple
})

CarePackage:AddItem("m9k_rpg7", "Weapon", {
	Chance = odds[5],
	Color = XeninUI.Theme.Purple
})
CarePackage:AddItem(500000, "Money", {
	Chance = odds[6],
	Color = XeninUI.Theme.Purple
})
CarePackage:AddItem("m9k_machete", "Weapon", {
	Chance = odds[7],
	Color = XeninUI.Theme.Blue
})

CarePackage:AddItem("heavy_shield", "Weapon", {
	Chance = odds[8],
	Color = XeninUI.Theme.Blue
})

CarePackage:AddItem("m9k_minigun", "Weapon", {
	Chance = odds[9],
	Color = XeninUI.Theme.Blue
})

CarePackage:AddItem(300000, "Money", {
	Chance = odds[10],
	Color = XeninUI.Theme.Blue
})
CarePackage:AddItem("riot_shield", "Weapon", {
	Chance = odds[11],
	Color = XeninUI.Theme.Blue
})
CarePackage:AddItem("zen_healing_m", "Weapon", {
	Chance = odds[12],
	Color = XeninUI.Theme.Blue
})
CarePackage:AddItem("spiderman's_swepalt2", "Weapon", {
	Chance = odds[13],
	Color = XeninUI.Theme.Blue
})
CarePackage:AddItem("weapon_lightsaber", "Weapon", {
	Chance = odds[14],
	Color = XeninUI.Theme.Blue
})
CarePackage:AddItem("weapon_sh_doorcharge", "Weapon", {
	Chance = odds[15],
	Color = XeninUI.Theme.Blue
})

