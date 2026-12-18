-- oink.industries
-- lua source: addons/mutiny/lua/zgo2/sh_zgo2_config_main.lua
zgo2 = zgo2 or {}
zgo2.config = zgo2.config or {}

zclib.config.Currency = "$"

zclib.config.CurrencyInvert = true

zclib.config.AdminRanks = {
	[ "superadmin" ] = true
}

zgo2.config.Jobs = {}

zgo2.config.Jobs.Amateur = {}
if TEAM_ZGO2_AMATEUR then zgo2.config.Jobs.Amateur[TEAM_ZGO2_AMATEUR] = true end

zgo2.config.Jobs.Basic = {}
if TEAM_ZGO2_BASIC then zgo2.config.Jobs.Basic[TEAM_ZGO2_BASIC] = true end

zgo2.config.Jobs.Pro = {}
if TEAM_ZGO2_PRO then zgo2.config.Jobs.Pro[TEAM_ZGO2_PRO] = true end
if TEAM_AOD then zgo2.config.Jobs.Pro[TEAM_AOD] = true end
if TEAM_CUSTOM6 then zgo2.config.Jobs.Pro[TEAM_CUSTOM6] = true end
if TEAM_CRIMCUS11 then zgo2.config.Jobs.Pro[TEAM_CRIMCUS11] = true end
if TEAM_KERMIT then zgo2.config.Jobs.Pro[TEAM_KERMIT] = true end
if TEAM_CASINOCUS2 then zgo2.config.Jobs.Pro[TEAM_CASINOCUS2] = true end
if TEAM_WEEDCUSBERRY then zgo2.config.Jobs.Pro[TEAM_WEEDCUSBERRY] = true end
if TEAM_SUPERVILLAIN then zgo2.config.Jobs.Pro[TEAM_SUPERVILLAIN] = true end
if TEAM_TOPG then zgo2.config.Jobs.Pro[TEAM_TOPG] = true end
if TEAM_DARKONE then zgo2.config.Jobs.Pro[TEAM_DARKONE] = true end
if TEAM_SLIPPING then zgo2.config.Jobs.Pro[TEAM_SLIPPING] = true end
if TEAM_JOHNWICK then zgo2.config.Jobs.Pro[TEAM_JOHNWICK] = true end
if TEAM_THIEFCUSS222222222 then zgo2.config.Jobs.Pro[TEAM_THIEFCUSS222222222] = true end
if TEAM_CASINOCUS2 then zgo2.config.Jobs.Pro[TEAM_CASINOCUS2] = true end
if TEAM_THE then zgo2.config.Jobs.Pro[TEAM_THE] = true end
if TEAM_RDMER then zgo2.config.Jobs.Pro[TEAM_RDMER] = true end
if TEAM_TOMMY then zgo2.config.Jobs.Pro[TEAM_TOMMY] = true end
if TEAM_BRAX then zgo2.config.Jobs.Pro[TEAM_BRAX] = true end
if TEAM_VISION then zgo2.config.Jobs.Pro[TEAM_VISION] = true end
if TEAM_SQUISH then zgo2.config.Jobs.Pro[TEAM_SQUISH] = true end
if TEAM_SAVINI then zgo2.config.Jobs.Pro[TEAM_SAVINI] = true end
if TEAM_BALLS then zgo2.config.Jobs.Pro[TEAM_BALLS] = true end
if TEAM_MARLEY then zgo2.config.Jobs.Pro[TEAM_MARLEY] = true end
if TEAM_PAD then zgo2.config.Jobs.Pro[TEAM_PAD] = true end
if TEAM_BIGZ then zgo2.config.Jobs.Pro[TEAM_BIGZ] = true end
if TEAM_TMOD then zgo2.config.Jobs.Pro[TEAM_TMOD] = true end
if TEAM_BADMIN then zgo2.config.Jobs.Pro[TEAM_BADMIN] = true end
if TEAM_GUMBLE then zgo2.config.Jobs.Pro[TEAM_GUMBLE] = true end
if TEAM_ZEUS then zgo2.config.Jobs.Pro[TEAM_ZEUS] = true end
if TEAM_GINGER then zgo2.config.Jobs.Pro[TEAM_GINGER] = true end

zgo2.config.Damageable = {
	["zgo2_plant"] = 15,
	["zgo2_weedbranch"] = 5,
	["zgo2_weedblock"] = 150,
	["zgo2_jar"] = 10,
	["zgo2_pot"] = 15,

	["zgo2_crate"] = 25,
	["zgo2_soil"] = 15,
	["zgo2_motor"] = 15,
	["zgo2_logbook"] = 25,
	["zgo2_jarcrate"] = 25,
	["zgo2_fuel"] = 15,
	["zgo2_bulb"] = 15,
	["zgo2_battery"] = 15,
	["zgo2_seed"] = 15,
	["zgo2_palette"] = 250,
	["zgo2_clipper"] = 100,
	["zgo2_dryline"] = 50,
	["zgo2_generator"] = 100,
	["zgo2_tent"] = 100,
	["zgo2_rack"] = 50,
	["zgo2_pump"] = 50,
	["zgo2_watertank"] = 50,
	["zgo2_packer"] = 100,
	["zgo2_bong"] = 15,
	["zgo2_lamp"] = 35,
	["zgo2_doobytable"] = 35,
	["zgo2_splicer"] = 100,
	["zgo2_baggy"] = 6,
	["zgo2_joint_ent"] = 3,

	["zgo2_backmix"] = 3,
	["zgo2_edible"] = 3,
	["zgo2_mixer"] = 25,
	["zgo2_mixerbowl"] = 25,
	["zgo2_oven"] = 25,
	["zgo2_seedlibary"] = 25,
}

zgo2.config.UoM = "g"

zgo2.config.SelectedLanguage = "en"

zgo2.config.CollisionFix = false

if GAMEMODE and GAMEMODE.Config and GAMEMODE.Config.PocketBlacklist then
	GAMEMODE.Config.PocketBlacklist[ "zgo2_npc" ] = true
	GAMEMODE.Config.PocketBlacklist[ "zgo2_npc_export" ] = true
	GAMEMODE.Config.PocketBlacklist[ "zgo2_plant" ] = true
	for k, v in pairs(zgo2.util.ClassList) do
		GAMEMODE.Config.PocketBlacklist[ k ] = true
	end
end

zgo2.config.RenderTargetSize = 128

zgo2.config.WeedPriceMultiplicator = 1

zgo2.config.Shop = {

	Refund = 50,

	PlaceOnEntity = true,
}

zgo2.config.Plant = {

	proximity_check = true,

	overheat_dist = 80,

	overheat_time = 5,

	tent_weed_penalty = 0.5,

	heat_water_penalty = 1.5,

	grow_time = {min = 30 , max = 1200},

	water_need = {min = 1000 , max = 5000},

	weed_amount = {min = 100 , max = 5000},

	branch_count = 3,

	thc_bonus_time = 300,

	thc_bonus_boost = 10,

	spawnlimit_weedbranch = 12,

	spawnlimit_jar = 10,

	spawnlimit_weedblock = 100,

	spawnlimit_baggy = 5,
}

zgo2.config.Pot = {

	RequiereRack = true,

	TiltCheck = true,

	SpawnLimitOverwrite = {
		["superadmin"] = 50,
	}
}

zgo2.config.Battery = {

	Power = 300,
}

zgo2.config.Bulb = {

	Lifetime = {min = 1000,max = 1200},
}

zgo2.config.Watertank = {

	UseAmount = 200,
}

zgo2.config.Cable = {

	Distance = 700,

	AlwaysRender = false,
}

zgo2.config.Pump = {

	PotLimit = 12,

	TransferRate = 25,

	PowerUsage = 1,
}

zgo2.config.Generator = {

	FuelPerCan = 500,

	TransferRate = 25,
}

zgo2.config.Dryline = {

	BranchLimit = 50,

	Distance = 1000,

	CostPerUnit = 25,

	DryTime = 60,

	WorldOnly = false,
}

zgo2.config.Jar = {

	Capacity = 1000,
}

zgo2.config.Clipper = {

	Limit = 25,

	PowerUsage = 1,
}

zgo2.config.Packer = {

	Capacity = 5000,
}

zgo2.config.Palette = {

	Limit = 24,
}

zgo2.config.Seedbox = {

	Count = 10,

	Cost = 10,
}

zgo2.config.Bong = {

	Use = 5,
}

zgo2.config.HighEffect = {

	Duration = 10,

	MaxDuration = 60,

	Babble = true,
}

zgo2.config.NPC = {

	QuickSell = {

		Rate = 100,

		Amount = 50000,

		Cooldown = 600,
	},

	Export = {

		Location = -1,

		Time = 120,

		OwnerCheck = true,

		ReduceTimeOnArrival = true
	},

	jobs = {}
}
table.Merge(zgo2.config.NPC.jobs,zgo2.config.Jobs.Amateur)
table.Merge(zgo2.config.NPC.jobs,zgo2.config.Jobs.Basic)
table.Merge(zgo2.config.NPC.jobs,zgo2.config.Jobs.Pro)

zgo2.config.Marketplace = {

	DisableMules = false,

	Sell = {

		Enabled = true,

		Interval = 600,

		Min = 100,
		Max = 130,
	},

	TransferLimit = {
		["Default"] = 3,
		["superadmin"] = 6,
	},

	TravelDuration = 0.75,

	Save = {

		Enabled = true,

		LifeTime = 2678400,
	},

	Contracts = {

		Enabled = false,

		Limit = 3,

		SigningFee = 10,

		Interval = 300,

		Time = {min = 300, max = 600},

		Profit = {min = 50,max = 100}
	}
}

zgo2.config.DoobyTable = {

    Capacity = 100,

    WeedPerJoint = 50,

	ColoredJoints = true
}

zgo2.config.Splicer = {

    SplicingCostPerPlant = 10,

	SpliceTime = 60,

	Cooldown = 120,

	LifeTime = {
		["default"] = 604800,
		["vip"] = 259200,
		["superadmin"] = 604800,
	}
}

zgo2.config.Sniffer = {

    distance = 1000,

    duration = 3,

    interval = 1,
}

zgo2.config.Baggy = {

	Capacity = 300
}

zgo2.config.Backpack = {

	DropOnDeath = true,

	DespawnTime = 600,

	SlotCount = 24,

	DrawModel = true,

	Allowed = {

	},

	Blocked = {
		"edit_sky",
	},

	Save = {

		Enabled = true,

		LifeTime = 2678400,
	},
}

zgo2.config.SeedLibary = {

	InactivityReset = true,

	LifeTime = 5260000,
}

