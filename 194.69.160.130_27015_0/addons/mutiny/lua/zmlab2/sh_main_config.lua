-- oink.industries
-- lua source: addons/mutiny/lua/zmlab2/sh_main_config.lua
zmlab2 = zmlab2 or {}
zmlab2.config = zmlab2.config or {}

zmlab2.config.SelectedLanguage = "en"

zmlab2.config.Currency = "$"

zmlab2.config.CurrencyInvert = true

zmlab2.config.UoM = "g"

zmlab2.config.DropMeth = "!dropmeth"

zmlab2.config.BagMeth = "!bagmeth"

zmlab2.config.AdminRanks = {
	["superadmin"] = true
}

zmlab2.config.SharedEquipment = true

zmlab2.config.DropMethOnDeath = false

zmlab2.config.Jobs = {}
if TEAM_ZMLAB2_COOK then zmlab2.config.Jobs[TEAM_ZMLAB2_COOK] = true end
if TEAM_ZMLAB2_COOK_PRO then zmlab2.config.Jobs[TEAM_ZMLAB2_COOK_PRO] = true end

zmlab2.config.SellJobs = {}

if GAMEMODE and GAMEMODE.Config and GAMEMODE.Config.PocketBlacklist then
	GAMEMODE.Config.PocketBlacklist["zmlab2_equipment"] = true
	GAMEMODE.Config.PocketBlacklist["zmlab2_storage"] = true
	GAMEMODE.Config.PocketBlacklist["zmlab2_table"] = true
	GAMEMODE.Config.PocketBlacklist["zmlab2_tent"] = true
	GAMEMODE.Config.PocketBlacklist["zmlab2_tent_door"] = true

	GAMEMODE.Config.PocketBlacklist["zmlab2_item_acid"] = true
	GAMEMODE.Config.PocketBlacklist["zmlab2_item_aluminium"] = true
	GAMEMODE.Config.PocketBlacklist["zmlab2_item_crate"] = true
	GAMEMODE.Config.PocketBlacklist["zmlab2_item_frezzertray"] = true
	GAMEMODE.Config.PocketBlacklist["zmlab2_item_lox"] = true
	GAMEMODE.Config.PocketBlacklist["zmlab2_item_methylamine"] = true
	GAMEMODE.Config.PocketBlacklist["zmlab2_item_palette"] = true
	GAMEMODE.Config.PocketBlacklist["zmlab2_item_autobreaker"] = true

	GAMEMODE.Config.PocketBlacklist["zmlab2_machine_mixer"] = true
	GAMEMODE.Config.PocketBlacklist["zmlab2_machine_filler"] = true
	GAMEMODE.Config.PocketBlacklist["zmlab2_machine_filter"] = true
	GAMEMODE.Config.PocketBlacklist["zmlab2_machine_frezzer"] = true
	GAMEMODE.Config.PocketBlacklist["zmlab2_machine_furnace"] = true
	GAMEMODE.Config.PocketBlacklist["zmlab2_machine_ventilation"] = true

	GAMEMODE.Config.PocketBlacklist["zmlab2_dropoff"] = true
	GAMEMODE.Config.PocketBlacklist["zmlab2_npc"] = true
end

zmlab2.config.Damageable = {

	["zmlab2_machine_ventilation"] = 200,
	["zmlab2_storage"] = 200,
	["zmlab2_machine_furnace"] = 200,
	["zmlab2_machine_mixer"] = 200,
	["zmlab2_machine_filter"] = 200,
	["zmlab2_machine_filler"] = 200,
	["zmlab2_machine_frezzer"] = 200,
	["zmlab2_table"] = 200,

	["zmlab2_item_acid"] = 15,
	["zmlab2_item_aluminium"] = 15,
	["zmlab2_item_lox"] = 25,
	["zmlab2_item_methylamine"] = 25,

	["zmlab2_item_meth"] = 3,
	["zmlab2_item_crate"] = 15,
	["zmlab2_item_palette"] = 50,

	["zmlab2_tent"] = 400000000,

}

zmlab2.config.Equipment = {

	OnGroundCheck = false,

	RotationCheck = false,

	Refund = 0.5,

	PhysgunDisabled = true,

	PlayerCollide = true,

	RepairOnly = false,

	RestrictToTent = true,
}

zmlab2.config.PollutionSystem = {

	Enabled = false,

	Multiplier = 1,

	EvaporationAmount = 3,

	UseTraces = true,

	Damage = {min = 1,max = 10},

	DamageInflictorSelf = false,

	ImmunityCheck = function(ply)

		if ply.SH_AccessoryInfo and ply.SH_AccessoryInfo.equipped and ply.SH_AccessoryInfo.equipped["zmlab2_gasmask"] == true then return true end

		if BH_ACC and ply.bh_acc_equipped then
			local immune = false
			for k,v in pairs(ply.bh_acc_equipped) do
				local v_data = BH_ACC.GetItemData(v)
				if v_data.model == "models/zerochain/props_methlab/zmlab2_gasmask.mdl" then
					immune = true
					break
				end
			end
			if immune == true then return true end
		end

		if AAS and ply:AASModelEquiped("models/zerochain/props_methlab/zmlab2_gasmask.mdl") then return true end

	end,

	AmountPerMachine = {

		["Furnace_Cycle"] = 4,

		["Mixer_Cycle"] = 4,

		["Filter_Cycle"] = 6,

		["Filler_Cycle"] = 4,

		["Frezzing_Cycle"] = 4,
	}
}

zmlab2.config.Ventilation = {

	Hose_length = 1000,

	Radius = 300,

	AmountPerSecond = 25,
}

zmlab2.config.MiniGame = {

	OccurrenceMultiplier = 1,

	RespondTime = 5,

	Quality_Penalty = 10,

	Quality_Reward = 15,

	Punishment = {

		Pollu_Chance = 50,

		Pollu_Difficulty = 1,

		Pollu_Amount = 100,

		Fire_Chance = 25,
		Fire_Difficulty = 3,
		Fire_Duration = 10,

		Explo_Chance = 0,
		Explo_Difficulty = 7,
	}
}

zmlab2.config.Storage = {

	BuyInterval = 0.4,
}

zmlab2.config.Furnace = {

	Capacity = 3,

	HeatingCylce_Duration = 60,
}

zmlab2.config.Filler = {

	Fill_Time = 3,
}

zmlab2.config.Frezzer = {

	Tray_Capacity = 5000,

	Tray_DisplayState = true,

	Time = 180,

	Lox_Usage = 10,
}

zmlab2.config.Packing = {

	Manual_IceBreak_Interval = 0.5,

	Auto_IceBreak_Interval = 0.4,
}

zmlab2.config.Crate = {
	Capacity = 5000,
}

zmlab2.config.Palette = {

	Limit = 32,
}

zmlab2.config.NPC = {

	Name = "Meth Buyer",

	Model = "models/Humans/Group03/male_07.mdl",

	SellMode = 4,

	SellRanks = {
		["default"] = 1,
	},
}

zmlab2.config.DropOffPoint = {

	DeliverTime = 120,

	DeliverRequest_CoolDown = 300,

	Draw_Icon = true,

	Draw_Time = true,
}

zmlab2.config.Police = {

	WantedOnMethSell = true,

	Jobs = {

	},

	PoliceCut = 0.5,

	cmd_strip = "!stripmeth",
}
if TEAM_POLICE then zmlab2.config.Police.Jobs[TEAM_POLICE] = true end

zmlab2.config.Meth = {

	Duration = 10,

	Amount = 20,

	MaxDuration = 100,

	ConsumMixing = true,
}

if SH_ACC then
    if CLIENT then
        SH_ACC:DefineOffsetEasy("models/zerochain/props_methlab/zmlab2_gasmask.mdl", "ValveBiped.Bip01_Head1", Vector(2.5, 1.6, 0), Angle(-180, 96, 90))
    end
    SH_ACC:AddAccessory("zmlab2_gasmask", {name = "GasMask", price = 5000, slot = 1, mdl = "models/zerochain/props_methlab/zmlab2_gasmask.mdl"})
end

if BH_ACC then
	BH_ACC.New("Accessories", "GasMask", {price = 5000, model = "models/zerochain/props_methlab/zmlab2_gasmask.mdl", bone = "ValveBiped.Bip01_Head1", offsetV = Vector(2.48, 1, 0), offsetA = Angle(180, 100, 90), ui_CamPos = Vector(76.93, 24.17, 35), ui_LookAng = Angle(12.53, -162.64, 0), ui_FOV = 10  } )
end

if AAS and SERVER then
	AAS.AddItem({
		['scale'] = Vector(1, 1, 1),
		['options'] = {
			['skin'] = "0",
			['activate'] = true,
			['iconPos'] = Vector(0, 0, 0),
			['color'] = Color(240, 240, 240, 255),
			['vip'] = false,
			['bone'] = "ValveBiped.Bip01_Head1",
			['iconFov'] = -4.4444444444444,
			['new'] = false
		},
		['uniqueId'] = 26,
		['model'] = "models/zerochain/props_methlab/zmlab2_gasmask.mdl",
		['pos'] = Vector(2.71875, 1.8125, 0),
		['category'] = "Face Mask",
		['job'] = {},
		['ang'] = Angle(-89.59400177002, 0, -89.59400177002),
		['price'] = 1000,
		['name'] = "Meth Mask",
		['description'] = "If you need a good mask for your business"
	}, nil, false, true)
end

zmlab2.config.Lockpick = {

	Enabled = true,

	Duration = 10,

	Wanted_enabled = true,
	Wanted_time = 120,
	Wanted_msg = "Picked locks!",
}

zmlab2.config.Extinguisher = {

	Interval = 3,
}

