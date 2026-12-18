-- oink.industries
-- lua source: addons/mutiny/lua/zfruitslicer/sh_zfs_config_toppings.lua

zfs = zfs or {}
zfs.config = zfs.config or {}
zfs.config.Toppings = {}
local function AddTopping(data)
	if SERVER and data.Model then util.PrecacheModel(data.Model) end
	table.insert(zfs.config.Toppings,data)
end

AddTopping({
	Name = "No Topping",
	ExtraPrice = 0,
	Icon = Material("materials/zfruitslicer/ui/zfs_ui_nothing.png","smooth"),
	Model = nil,
	mScale = 1,
	Info = "At least its Free xD",
	ToppingBenefits = {},
	ToppingBenefit_Duration = -1,
	ConsumInfo = "Tasty!",
	Ranks_consume = {},
	Ranks_create = {},
	Job_consume = {}
})

AddTopping({

	Name = "Baby",

	ExtraPrice = 1000,

	Icon = nil,

	Model = "models/props_c17/doll01.mdl",

	mScale = 0.5,

	Info = "Stem Cells can cure cancer, so eating this gives you extra Health!",

	ToppingBenefits = {
		["Health"] = 200,
		["Armor"] = 50,
	},

	ToppingBenefit_Duration = 0,

	ConsumInfo = "You feel very Healthy!",

	Ranks_consume = {},

	Ranks_create = {
	},

	Job_consume = {

	}
})

AddTopping({
	Name = "Coffee",
	ExtraPrice = 1000,
	Icon = nil,
	Model = "models/props_junk/garbage_metalcan002a.mdl",
	mScale = 0.5,
	Info = "Not good for the Health but gives you an enery boost!",
	ToppingBenefits = {
		["ParticleEffect"] = "zfs_energetic",
		["SpeedBoost"] = 5
	},
	ToppingBenefit_Duration = 25,
	ConsumInfo = "You feel high on Energy!",
	Ranks_consume = {},
	Ranks_create = {},
	Job_consume = {}
})

AddTopping({
	Name = "Floating Orb",
	ExtraPrice = 5000,
	Icon = nil,
	Model = "models/Combine_Helicopter/helicopter_bomb01.mdl",
	mScale = 0.2,
	Info = "I found it in a crater so, do you want it?",
	ToppingBenefits = {
		["AntiGravity"] = 400
	},
	ToppingBenefit_Duration = 30,
	ConsumInfo = "You feel very light!",
	Ranks_consume = {},
	Ranks_create = {
	},
	Job_consume = {}
})

AddTopping({
	Name = "Old Skull",
	ExtraPrice = 3000,
	Icon = nil,
	Model = "models/Gibs/HGIBS.mdl",
	mScale = 0.5,
	Info = "Some say you can enter the ghost dimension by licking it.",
	ToppingBenefits = {
		["Ghost"] = 25,
		["ParticleEffect"] = "zfs_ghost_effect"
	},
	ToppingBenefit_Duration = 30,
	ConsumInfo = "You filled with Dark Energy!",
	Ranks_consume = {},
	Ranks_create = {},
	Job_consume = {}
})

AddTopping({
	Name = "Mis Hulala",
	ExtraPrice = 6000,
	Icon = nil,
	Model = "models/props_lab/huladoll.mdl",
	mScale = 0.8,
	Info = "It says Party on the Bottom.",
	ToppingBenefits = {
		["Drugs"] = "MDMA"
	},
	ToppingBenefit_Duration = 45,
	ConsumInfo = "You tripping Ballz!",
	Ranks_consume = {},
	Ranks_create = {
	},
	Job_consume = {}
})

AddTopping({
	Name = "Cactus juice",
	ExtraPrice = 6000,
	Icon = nil,
	Model = "models/props_lab/cactus.mdl",
	mScale = 0.8,
	Info = "Drink cactus juice. It'll quench ya! It's the quenchiest!",
	ToppingBenefits = {
		["Drugs"] = "CACTI"
	},
	ToppingBenefit_Duration = 45,
	ConsumInfo = "I feel quenchier!",
	Ranks_consume = {},
	Ranks_create = {},
	Job_consume = {}
})

AddTopping({
	Name = "Energy Drink",
	ExtraPrice = 5000,
	Icon = nil,
	Model = "models/props_junk/PopCan01a.mdl",
	mScale = 0.5,
	Info = "Not good for the Health but gives you an enery boost!",
	ToppingBenefits = {
		["ParticleEffect"] = "zfs_energetic",
		["SpeedBoost"] = 10
	},
	ToppingBenefit_Duration = 25,
	ConsumInfo = "You feel high on Energy!",
	Ranks_consume = {},
	Ranks_create = {
	},
	Job_consume = {}
})

AddTopping({
	Name = "Helium",
	ExtraPrice = 500,
	Icon = nil,
	Model = "models/Items/combine_rifle_ammo01.mdl",
	mScale = 0.4,
	Info = "Makes you feel light headed.",
	ToppingBenefits = {
		["AntiGravity"] = 50
	},
	ToppingBenefit_Duration = 30,
	ConsumInfo = "You feel very light!",
	Ranks_consume = {},
	Ranks_create = {},
	Job_consume = {}
})

AddTopping({
	Name = "Cough Syrup",
	ExtraPrice = 100,
	Icon = nil,
	Model = "models/Items/HealthKit.mdl",
	mScale = 0.2,
	Info = "Needs no prescription.",
	ToppingBenefits = {
		["Health"] = 25
	},
	ToppingBenefit_Duration = 0,
	ConsumInfo = "You feel very Healthy!",
	Ranks_consume = {},
	Ranks_create = {},
	Job_consume = {}
})

AddTopping({
	Name = "CTD",
	ExtraPrice = 5000,
	Icon = nil,
	Model = "models/Items/battery.mdl",
	mScale = 0.5,
	Info = "Thats one of these new Cell Tarning Devices.",
	ToppingBenefits = {
		["Ghost"] = 25
	},
	ToppingBenefit_Duration = 30,
	ConsumInfo = "You feel almost invisible!",
	Ranks_consume = {},
	Ranks_create = {
	},
	Job_consume = {
	}
})

