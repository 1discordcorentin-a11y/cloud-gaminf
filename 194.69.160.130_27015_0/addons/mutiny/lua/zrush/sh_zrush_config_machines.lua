-- oink.industries
-- lua source: addons/mutiny/lua/zrush/sh_zrush_config_machines.lua
zrush = zrush or {}
zrush.config = zrush.config or {}

zrush.config.EquipmentSharing = false

zrush.config.Machine_NoCollide = true

zrush.config.Machine = zrush.config.Machine or {}

zrush.config.Machine["MachineCrate"] = {

	AllowSell = false
}

zrush.config.Machine["DrillHole"] = {

	RandomColor = true,

	CustomColor = Color(200,45,45),

	PostCooldown = 60,

	Cooldown = 600,

	ButanGas_Speed = 1,

	ButanGas_Damage = 1,

	ButanGas_DamageRadius = 100,
}

zrush.config.Machine["Drill"] = {

	Speed = 25,

	MaxHoldPipes = 3,

	JamChance = 60,

	SearchRadius = 250,

	NewDrillRadius = 300,
}

zrush.config.Machine["Burner"] = {

	Speed = 2,

	Amount = 2,

	OverHeat_Chance = 60,

	OverHeat_Countown = 15,

	OverHeat_Radius = 200,

	OverHeat_Damage = 25,
}

zrush.config.Machine["Pump"] = {

	Speed = 10,

	Amount = 3,

	JamChance = 60,
}

zrush.config.Machine["Refinery"] = {

	Speed = 3,

	Amount = 1,

	OverHeat_Chance = 60,

	OverHeat_Countown = 15,

	OverHeat_Radius = 200,

	OverHeat_Damage = 25,
}

zrush.Machines = {}
local function AddMachine(data) return table.insert(zrush.Machines, data) end

ZRUSH_DRILL = AddMachine({
	class = "zrush_drilltower",
	model = "models/zerochain/props_oilrush/zor_drilltower.mdl",
	limit = 2,
	price = 2500,
	machineID = "Drill",
	icon = Material("materials/zerochain/zrush/ui/zrush_machine_drilltower.png", "smooth"),
})

ZRUSH_BURNER = AddMachine({
	class = "zrush_burner",
	model = "models/zerochain/props_oilrush/zor_drillburner.mdl",
	limit = 2,
	price = 1000,
	machineID = "Burner",
	icon = Material("materials/zerochain/zrush/ui/zrush_machine_burner.png", "smooth"),
})

ZRUSH_PUMP = AddMachine({
	class = "zrush_pump",
	model = "models/zerochain/props_oilrush/zor_oilpump.mdl",
	limit = 3,
	price = 5000,
	machineID = "Pump",
	icon = Material("materials/zerochain/zrush/ui/zrush_machine_pump.png", "smooth"),
})

ZRUSH_REFINERY = AddMachine({
	class = "zrush_refinery",
	model = "models/zerochain/props_oilrush/zor_refinery.mdl",
	limit = 2,
	price = 10000,
	machineID = "Refinery",
	icon = Material("materials/zerochain/zrush/ui/zrush_machine_refinery.png", "smooth"),
})


