-- oink.industries
-- lua source: addons/mutiny/lua/zmlab2/sh_meth_config.lua
zmlab2 = zmlab2 or {}
zmlab2.config = zmlab2.config or {}
zmlab2.config.MethTypes = {}
local function AddMeth(data) return table.insert(zmlab2.config.MethTypes,data) end

AddMeth({
	name = zmlab2.language["meth_title"],
	desc = zmlab2.language["meth_desc"],

	price = 4,

	color = Color(187, 230, 210, 255),

	crystal_mdl = "models/zerochain/props_methlab/zmlab2_crystall02.mdl",

	material = {
		diff = "zerochain/props_methlab/meth/zmlab2_meth_type02_diff",
		nrm = "zerochain/props_methlab/meth/zmlab2_meth_type02_nrm",
	},

	difficulty = 1,

	batch_size = 7500,

	recipe_barrel = 1,
	recipe_alu = 2,

	mix_time = 15,

	vent_time = 25,

	filter_time = 60,

	OnConsumption = function(ply,meth_entity,meth_quality)

		ply.zmlab2_Effect_Speed = 1.5
		ply.zmlab2_Effect_DMG = 0.5
	end,

	OnEffectEnd = function(ply) end,

	visuals = {

		effect = "zmlab2_high_effect01",

		MaterialOverlay = "effects/tp_eyefx/tpeye3",
		MotionBlur = true,
		Bloom = true,

		effect_breaking = "zmlab2_meth_breaking",
		effect_filling = "zmlab2_meth_filling",
		effect_exploding = "zmlab2_meth_explo",
		effect_mixer_liquid = "zmlab2_mixer_liquid",
		effect_mixer_exhaust = "zmlab2_mixer_exhaust",
	},

})

AddMeth({
	name = zmlab2.language["bluemeth_title"],
	desc = zmlab2.language["bluemeth_desc"],
	price = 64,
	color = Color(40, 201, 230, 255),
	crystal_mdl = "models/zerochain/props_methlab/zmlab2_crystall02.mdl",
	material = {
		diff = "zerochain/props_methlab/meth/zmlab2_meth_type02_diff",
		nrm = "zerochain/props_methlab/meth/zmlab2_meth_type02_nrm",
	},
	difficulty = 7,
	batch_size = 3750,
	recipe_barrel = 2,
	recipe_alu = 1,
	mix_time = 60,
	vent_time = 120,
	filter_time = 120,
	OnConsumption = function(ply,meth_entity,meth_quality)
		ply.zmlab2_Effect_Speed = 3
	end,
	visuals = {
		music = "zmlab2/meth_music_blue.wav",
		effect = "zmlab2_high_effect01",
		MaterialOverlay = "effects/tp_eyefx/tpeye3",
		MotionBlur = true,
		Bloom = true,
		effect_breaking = "zmlab2_meth_breaking_blue",
		effect_filling = "zmlab2_meth_filling_blue",
		effect_exploding = "zmlab2_meth_explo_blue",
		effect_mixer_liquid = "zmlab2_mixer_liquid_blue",
		effect_mixer_exhaust = "zmlab2_mixer_exhaust_blue",
	}
})

AddMeth({
	name = zmlab2.language["kalaxi_title"],
	desc = zmlab2.language["kalaxi_desc"],
	price = 75,
	color = Color(230, 12, 104, 255),
	crystal_mdl = "models/zerochain/props_methlab/zmlab2_crystall03.mdl",
	difficulty = 10,
	batch_size = 5000,
	recipe_barrel = 2,
	recipe_alu = 2,
	mix_time = 30,
	vent_time = 10,
	filter_time = 200,
	OnConsumption = function(ply,meth_entity,meth_quality)
		ply.zmlab2_Effect_Speed = 3

		ply:SetJumpPower( 200 + ((300 / 100) * meth_quality) )
	end,
	OnEffectEnd = function(ply)
		ply:SetJumpPower( 200 )
	end,
	visuals = {
		music = "zmlab2/meth_music_kalaxian.wav",
		effect = "zmlab2_high_effect02",
		MaterialOverlay = "effects/tp_eyefx/tpeye3",
		MotionBlur = true,
		Bloom = true,
		effect_breaking = "zmlab2_meth_breaking_pink",
		effect_filling = "zmlab2_meth_filling_pink",
		effect_exploding = "zmlab2_meth_explo_pink",
		effect_mixer_liquid = "zmlab2_mixer_liquid_pink",
		effect_mixer_exhaust = "zmlab2_mixer_exhaust_pink",
	}
})

AddMeth({
	name = zmlab2.language["glitter_title"],
	desc = zmlab2.language["glitter_desc"],
	price = 46,
	color = Color(230, 168, 18, 255),
	crystal_mdl = "models/zerochain/props_methlab/zmlab2_crystall01.mdl",
	material = {
		diff = "zerochain/props_methlab/meth/zmlab2_meth_type03_diff",
		nrm = "zerochain/props_methlab/meth/zmlab2_meth_type03_nrm",
	},
	difficulty = 1,
	batch_size = 10000,
	recipe_barrel = 1,
	recipe_alu = 5,
	mix_time = 25,
	vent_time = 25,
	filter_time = 25,
	OnConsumption = function(ply,meth_entity,meth_quality)
		ply.zmlab2_Effect_DMG = {
			[DMG_FALL] = 0
		}
		ply.zmlab2_Effect_Speed = 3
	end,
	visuals = {
		music = "zmlab2/meth_music_glitter.wav",
		effect = "zmlab2_high_effect03",
		MaterialOverlay = "effects/tp_eyefx/tpeye3",
		MotionBlur = true,
		Bloom = true,
		effect_breaking = "zmlab2_meth_breaking_yellow",
		effect_filling = "zmlab2_meth_filling_yellow",
		effect_exploding = "zmlab2_meth_explo_yellow",
		effect_mixer_liquid = "zmlab2_mixer_liquid_yellow",
		effect_mixer_exhaust = "zmlab2_mixer_exhaust_yellow",
	}
})

AddMeth({
	name = zmlab2.language["kronole_title"],
	desc = zmlab2.language["kronole_desc"],
	price = 87,
	color = Color(89, 106, 136, 255),
	crystal_mdl = "models/zerochain/props_methlab/zmlab2_crystall01.mdl",
	material = {
		diff = "zerochain/props_methlab/meth/zmlab2_meth_type01_diff",
		nrm = "zerochain/props_methlab/meth/zmlab2_meth_type01_nrm",
	},
	difficulty = 10,
	batch_size = 5000,
	recipe_barrel = 1,
	recipe_alu = 1,
	mix_time = 10,
	vent_time = 100,
	filter_time = 215,
	OnConsumption = function(ply,meth_entity,meth_quality)
		ply.zmlab2_Effect_Speed = 1.1
	end,
	visuals = {
		music = "zmlab2/meth_music_kronole.wav",
		effect = "zmlab2_high_effect04",
		MaterialOverlay = "effects/tp_eyefx/tpeye3",
		MotionBlur = true,
		Bloom = true,
		effect_breaking = "zmlab2_meth_breaking_darkblue",
		effect_filling = "zmlab2_meth_filling_darkblue",
		effect_exploding = "zmlab2_meth_explo_darkblue",
		effect_mixer_liquid = "zmlab2_mixer_liquid_blue",
		effect_mixer_exhaust = "zmlab2_mixer_exhaust_blue",
	},
})

AddMeth({
	name = zmlab2.language["melange_title"],
	desc = zmlab2.language["melange_desc"],
	price = 80,
	color = Color(157, 78, 78, 255),
	crystal_mdl = "models/zerochain/props_methlab/zmlab2_crystall04.mdl",
	difficulty = 5,
	batch_size = 7500,
	recipe_barrel = 2,
	recipe_alu = 2,
	mix_time = 25,
	vent_time = 50,
	filter_time = 100,
	OnConsumption = function(ply,meth_entity,meth_quality)
		ply.zmlab2_Effect_Speed = 2
	end,

	visuals = {
		music = "zmlab2/meth_music_spice.wav",
		effect = "zmlab2_high_effect05",
		MaterialOverlay = "effects/tp_eyefx/tpeye3",
		MotionBlur = true,
		Bloom = true,
		effect_breaking = "zmlab2_meth_breaking_brown",
		effect_filling = "zmlab2_meth_filling_brown",
		effect_exploding = "zmlab2_meth_explo_brown",
		effect_mixer_liquid = "zmlab2_mixer_liquid_brown",
		effect_mixer_exhaust = "zmlab2_mixer_exhaust_brown",
	},
})

AddMeth({
	name = zmlab2.language["mdma_title"],
	desc = zmlab2.language["mdma_desc"],
	price = 94,
	color = Color(239, 57, 106, 255),
	crystal_mdl = "models/zerochain/props_methlab/zmlab2_crystall01.mdl",
	difficulty = 10,
	batch_size = 5000,
	recipe_barrel = 1,
	recipe_alu = 5,
	mix_time = 60,
	vent_time = 100,
	filter_time = 150,
	OnConsumption = function(ply,meth_entity,meth_quality)
		ply.zmlab2_Effect_Speed = 3
	end,
	visuals = {
		music = "zmlab2/meth_music_mdma.wav",
		effect = "zmlab2_high_effect04",
		MaterialOverlay = "effects/tp_eyefx/tpeye3",
		MotionBlur = true,
		Bloom = true,
		effect_breaking = "zmlab2_meth_breaking_pink",
		effect_filling = "zmlab2_meth_filling_pink",
		effect_exploding = "zmlab2_meth_explo_pink",
		effect_mixer_liquid = "zmlab2_mixer_liquid_pink",
		effect_mixer_exhaust = "zmlab2_mixer_exhaust_pink",
	},
})

