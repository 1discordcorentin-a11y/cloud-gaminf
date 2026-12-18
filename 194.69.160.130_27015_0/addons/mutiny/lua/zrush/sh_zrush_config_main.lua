-- oink.industries
-- lua source: addons/mutiny/lua/zrush/sh_zrush_config_main.lua
zrush = zrush or {}
zrush.config = zrush.config or {}

zclib.config.Currency = "$"

zclib.config.CurrencyInvert = true

zclib.config.AdminRanks = {
	["superadmin"] = true,
    ["developer"] = true,
}

zrush.config.selectedLanguage = "en"

zrush.config.UoM = "L"

zrush.config.Jobs = {}
if TEAM_ZRUSH_FUELPRODUCER then zrush.config.Jobs[TEAM_ZRUSH_FUELPRODUCER] = true end

zrush.config.Drill_Mode = 1

if GM and GM.Config and GM.Config.PocketBlacklist then
	GM.Config.PocketBlacklist["zrush_barrel"] = true
	GM.Config.PocketBlacklist["zrush_drillhole"] = true
	GM.Config.PocketBlacklist["zrush_drillpipe_holder"] = true
	GM.Config.PocketBlacklist["zrush_machinecrate"] = true
	GM.Config.PocketBlacklist["zrush_module"] = true
	GM.Config.PocketBlacklist["zrush_npc"] = true
	GM.Config.PocketBlacklist["zrush_oilspot"] = true
	GM.Config.PocketBlacklist["zrush_palette"] = true
	GM.Config.PocketBlacklist["zrush_burner"] = true
	GM.Config.PocketBlacklist["zrush_drilltower"] = true
	GM.Config.PocketBlacklist["zrush_pump"] = true
	GM.Config.PocketBlacklist["zrush_refinery"] = true
end

zrush.config.Damageable = {
	["zrush_barrel"] = -1,
	["zrush_palette"] = -1,
	["zrush_drilltower"] = -1,
	["zrush_burner"] = -1,
	["zrush_pump"] = -1,
	["zrush_refinery"] = -1,
}

zrush.config.Barrel = {

	Storage = 160,

	Rank_PickUpCheck = true,

	Owner_PickUpCheck = false
}

zrush.config.Player = {

	DropFuelOnDeath = true,

	MaxActiveDrillHoles = 3,

	FuelInvSize = 20
}

zrush.config.ChaosEvents = {

	Interval = 60,

	Cooldown = 300,
}

zrush.config.MachineBuilder = {

	SellValue = 0.5,
}

zrush.config.Palette = {

	Capacity = 18,
}

zrush.config.FuelBuyer = {

	SellMode = 1,

	Model = "models/odessa.mdl",

	NotifyImage = "entities/npc_odessa.png",

	RefreshRate = 300,

	MaxBuyRate = 150,

	MinBuyRate = 75,

	anim_idle = {"idle_angry","idle_subtle"},

	anim_sell = {"takepackage","cheer1","cheer2"},

	names = {"Jeff","Martin","Alex","Henry","Thomas"},
}

zrush.config.OilSpot = {

	Cooldown = 60,
OilLoss = 1,
}

zrush.config.OilSpot_Zone = {

	Rate = 3,

	MaxOilSpots = 3,

	MaxLifeTime = 1000,
}

zrush.config.Vrondakis = {}
zrush.config.Vrondakis.Enabled = false
zrush.config.Vrondakis["Selling"] = {XP = 25}
zrush.config.Vrondakis["DrillingPipe"] = {XP = 100}
zrush.config.Vrondakis["BurningGas"] = {XP = 25}
zrush.config.Vrondakis["ReachingOil"] = {XP = 200}
zrush.config.Vrondakis["PumpingOil"] = {XP = 25}
zrush.config.Vrondakis["RefiningOil"] = {XP = 25}

