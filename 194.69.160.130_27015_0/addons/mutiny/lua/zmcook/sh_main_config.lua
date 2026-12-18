-- oink.industries
-- lua source: addons/mutiny/lua/zmcook/sh_main_config.lua
zmc = zmc or {}
zmc.config = zmc.config or {}

zclib.config.Currency = "$"

zclib.config.CurrencyInvert = true

zclib.config.AdminRanks = {
	["superadmin"] = true
}

zmc.config.SelectedLanguage = "en"

zmc.config.HideItemHUD = false

zmc.config.Medieval = false

zmc.config.NetDelay = 0.1

zmc.config.FridgeItemsForFree = false

zmc.config.Damageable = {
	["zmc_washtable"] = -1,
	["zmc_worktable"] = -1,
	["zmc_wok"] = -1,
	["zmc_souppot"] = -1,
	["zmc_oven"] = -1,
	["zmc_ordertable"] = -1,
	["zmc_mixer"] = -1,
	["zmc_grill"] = -1,
	["zmc_garbagepin"] = -1,
	["zmc_fridge"] = -1,
	["zmc_dishtable"] = -1,
	["zmc_customertable"] = -1,
	["zmc_boilpot"] = -1,
	["zmc_dish"] = 15,
	["zmc_item"] = 15,
	["zmc_cookbook"] = -1,
}

if GAMEMODE and GAMEMODE.Config and GAMEMODE.Config.PocketBlacklist then
	GAMEMODE.Config.PocketBlacklist["zmc_worktable"] = true
	GAMEMODE.Config.PocketBlacklist["zmc_wok"] = true
	GAMEMODE.Config.PocketBlacklist["zmc_souppot"] = true
	GAMEMODE.Config.PocketBlacklist["zmc_oven"] = true
	GAMEMODE.Config.PocketBlacklist["zmc_ordertable"] = true
	GAMEMODE.Config.PocketBlacklist["zmc_mixer"] = true
	GAMEMODE.Config.PocketBlacklist["zmc_grill"] = true
	GAMEMODE.Config.PocketBlacklist["zmc_garbagepin"] = true
	GAMEMODE.Config.PocketBlacklist["zmc_fridge"] = true
	GAMEMODE.Config.PocketBlacklist["zmc_dishtable"] = true
	GAMEMODE.Config.PocketBlacklist["zmc_customertable"] = true
	GAMEMODE.Config.PocketBlacklist["zmc_boilpot"] = true
	GAMEMODE.Config.PocketBlacklist["zmc_dish"] = true
	GAMEMODE.Config.PocketBlacklist["zmc_item"] = true
	GAMEMODE.Config.PocketBlacklist["zmc_cookbook"] = true
	GAMEMODE.Config.PocketBlacklist["zmc_washtable"] = true
	GAMEMODE.Config.PocketBlacklist["zmc_buildkit"] = true
end

zmc.config.Jobs = {}
if TEAM_ZMC_COOK then zmc.config.Jobs[TEAM_ZMC_COOK] = true end

zmc.config.Item = {

	Limit = 15,

	DespawnTime = 600,

	RotTime = 300,
}

zmc.config.Plates = {
    "models/zerochain/props_kitchen/zmc_plate01.mdl",
    "models/zerochain/props_kitchen/zmc_plate02.mdl",
    "models/zerochain/props_kitchen/zmc_plate03.mdl",
    "models/zerochain/props_kitchen/zmc_plate04.mdl",
    "models/zerochain/props_kitchen/zmc_plate05.mdl",
}

zmc.config.Gastank = {

    enabled = true,

    fuel = 600,

	CanExplode = true,
}

zmc.config.Grill = {

	CanIgniteObjects = true,

    heat_speed_mul = 2,

    qte_interval = 10,

    qte_chance = 70,

    qte_respone_time = 3,

    qte_fail_loss = 3,
}

zmc.config.Order = {

	allow_customer_orders_adminonly = false,

	edit_whitelist_adminonly = true,

    search_dist = 2000,

	customer_interval = {min = 15,max = 150},

    rating_penaltiy_time = 10,

    rating_reward_time = 10,

	player_order_limit = 3,
}

zmc.config.SpawnMoney = function(money, pos)
    if DarkRP then
        DarkRP.createMoneyBag(pos, money)
    end
end

zmc.config.CustomerTable = {

	edit_appearance_adminonly = true,
}

zmc.config.Washtable = {

	progress_count = 3,

	limit = 12,
}

zmc.config.Customers = {
    [1] = "models/player/group01/female_01.mdl",
    [2] = "models/player/group01/female_02.mdl",
    [3] = "models/player/group01/female_03.mdl",
    [4] = "models/player/group01/female_04.mdl",
    [5] = "models/player/group01/female_05.mdl",
    [6] = "models/player/group01/female_06.mdl",
    [7] = "models/player/group01/male_01.mdl",
    [8] = "models/player/group01/male_02.mdl",
    [9] = "models/player/group01/male_03.mdl",
    [10] = "models/player/group01/male_04.mdl",
    [11] = "models/player/group01/male_05.mdl",
    [12] = "models/player/group01/male_06.mdl",
    [13] = "models/player/group01/male_07.mdl",
    [14] = "models/player/group01/male_08.mdl",
    [15] = "models/player/group01/male_09.mdl",

    [16] = "models/player/mossman.mdl",
    [17] = "models/player/alyx.mdl",
    [18] = "models/player/barney.mdl",
    [19] = "models/player/breen.mdl",
    [20] = "models/player/eli.mdl",
    [21] = "models/player/gman_high.mdl",
    [22] = "models/player/kleiner.mdl",
    [23] = "models/player/monk.mdl",
    [24] = "models/player/odessa.mdl",

    [25] = "models/player/combine_soldier.mdl",
    [26] = "models/player/combine_soldier_prisonguard.mdl",
    [27] = "models/player/combine_super_soldier.mdl",
    [28] = "models/player/police.mdl",
    [29] = "models/player/police_fem.mdl",
    [30] = "models/player/magnusson.mdl",
}

zmc.config.Buildkit = {

	Refund = 0.5,
}

zmc.config.Seats = {}
local function AddSeat(mdl, offset, sitpos, ang_offset, sitang)
    table.insert(zmc.config.Seats, {
        mdl = mdl,
        offset = offset,
        sitpos = sitpos,
        ang_offset = ang_offset,
        sitang = sitang or angle_zero
    })
end
AddSeat("models/zerochain/props_kitchen/zmc_seat.mdl",Vector(0,0,-23),Vector(0,0,2),nil,angle_zero)
AddSeat("models/props_c17/chair02a.mdl",Vector(4.8,-25,-9),Vector(0,-6,-3))
AddSeat("models/chairs/armchair.mdl",Vector(0,-5,-36),vector_origin)
AddSeat("models/props_c17/FurnitureChair001a.mdl",vector_origin,Vector(0,0,-5))
AddSeat("models/props_combine/breenchair.mdl",Vector(0,-6,-23),Vector(0,0,-5))
AddSeat("models/props_interiors/Furniture_chair01a.mdl",Vector(0,-2,-3),Vector(0,0,-3))
AddSeat("models/props_interiors/Furniture_chair03a.mdl",Vector(0,-3,-3),Vector(0,-2,0))
AddSeat("models/props_interiors/Furniture_Couch02a.mdl",Vector(0,-10,-2),Vector(0,-5,-9))
AddSeat("models/props_wasteland/controlroom_chair001a.mdl",Vector(0,-8,-3.9),Vector(0,0,-5))
AddSeat("models/props_c17/chair_office01a.mdl",Vector(5,0,-23.3),vector_origin,Angle(0,-90,0))
AddSeat("models/props_c17/chair_stool01a.mdl",Vector(0,-5,-25.5),Vector(0,-6,12))

zmc.config.Tables = {}
local function AddTable(data) return table.insert(zmc.config.Tables,data) end

AddTable({

    mdl = "models/zerochain/props_kitchen/zmc_table.mdl",

    positions = {
        [1] = { seat = {pos = Vector(0,30,22.5),ang = Angle(0,-90,0)}, plate = {pos = Vector(0,18,39.4),ang = angle_zero}},
        [2] = { seat = {pos = Vector(30,0,22.5),ang = Angle(0,180,0)}, plate = {pos = Vector(18,0,39.4),ang = angle_zero}},
        [3] = { seat = {pos = Vector(0,-30,22.5),ang = Angle(0,90,0)}, plate = {pos = Vector(0,-18,39.4),ang = angle_zero}},
        [4] = { seat = {pos = Vector(-30,0,22.5),ang = angle_zero}, plate = {pos = Vector(-18,0,39.4),ang = angle_zero}},
    }
})

AddTable({
    mdl = "models/props_c17/FurnitureTable001a.mdl",
    positions = {
        [1] = { seat = {pos = Vector(0,30,5),ang = Angle(0,-90,0)}, plate = {pos = Vector(0,15,18),ang = angle_zero}},
        [2] = { seat = {pos = Vector(30,0,5),ang = Angle(0,180,0)}, plate = {pos = Vector(15,0,18),ang = angle_zero}},
        [3] = { seat = {pos = Vector(0,-30,5),ang = Angle(0,90,0)}, plate = {pos = Vector(0,-15,18),ang = angle_zero}},
        [4] = { seat = {pos = Vector(-30,0,5),ang = angle_zero}, plate = {pos = Vector(-15,0,18),ang = angle_zero}},
    }
})

AddTable({
    mdl = "models/props_c17/furnituretable002a.mdl",
    positions = {
        [1] = { seat = {pos = Vector(0,40,5),ang = Angle(0,-90,0)}, plate = {pos = Vector(0,25,18),ang = angle_zero}},
        [2] = { seat = {pos = Vector(25,0,5),ang = Angle(0,180,0)}, plate = {pos = Vector(12,0,18),ang = angle_zero}},
        [3] = { seat = {pos = Vector(0,-40,5),ang = Angle(0,90,0)}, plate = {pos = Vector(0,-25,18),ang = angle_zero}},
        [4] = { seat = {pos = Vector(-25,0,5),ang = angle_zero}, plate = {pos = Vector(-12,0,18),ang = angle_zero}},
    }
})

AddTable({
    mdl = "models/props_wasteland/cafeteria_table001a.mdl",
    positions = {
        [1] = { seat = {pos = Vector(0,65,8),ang = Angle(0,-90,0)}, plate = {pos = Vector(0,55,15),ang = angle_zero}},

        [2] = { seat = {pos = Vector(25,35,8),ang = Angle(0,180,0)}, plate = {pos = Vector(11,35,15),ang = angle_zero}},
        [3] = { seat = {pos = Vector(25,12,8),ang = Angle(0,180,0)}, plate = {pos = Vector(11,12,15),ang = angle_zero}},
        [4] = { seat = {pos = Vector(25,-12,8),ang = Angle(0,180,0)}, plate = {pos = Vector(11,-12,15),ang = angle_zero}},
        [5] = { seat = {pos = Vector(25,-35,8),ang = Angle(0,180,0)}, plate = {pos = Vector(11,-35,15),ang = angle_zero}},

        [6] = { seat = {pos = Vector(0,-65,8),ang = Angle(0,90,0)}, plate = {pos = Vector(0,-55,15),ang = angle_zero}},

        [7] = { seat = {pos = Vector(-25,35,8),ang = angle_zero}, plate = {pos = Vector(-11,35,15),ang = angle_zero}},
        [8] = { seat = {pos = Vector(-25,12,8),ang = angle_zero}, plate = {pos = Vector(-11,12,15),ang = angle_zero}},
        [9] = { seat = {pos = Vector(-25,-12,8),ang = angle_zero}, plate = {pos = Vector(-11,-12,15),ang = angle_zero}},
        [10] = { seat = {pos = Vector(-25,-35,8),ang = angle_zero}, plate = {pos = Vector(-11,-35,15),ang = angle_zero}},
    }
})

AddTable({
    mdl = "models/squad/sf_plates/sf_plate1x1.mdl",
    positions = {
        [1] = { seat = {pos = Vector(5.5,5,5),ang = Angle(0,-90,0)}, plate = {pos = Vector(5.5,-15,14),ang = angle_zero}},
    }
})

if SH_ACC then
    if CLIENT then
        SH_ACC:DefineOffsetEasy("models/zerochain/props_kitchen/zmc_hat01.mdl", "ValveBiped.Bip01_Head1", Vector(3.6, 0, 0), Angle(-90, 23.3, 0))
    end
    SH_ACC:AddAccessory("zmc_hat01", {name = "Cooking Hat01", price = 5000, slot = SH_SLOT_HEAD, mdl = "models/zerochain/props_kitchen/zmc_hat01.mdl",scale = 0.82})

	if CLIENT then
        SH_ACC:DefineOffsetEasy("models/zerochain/props_kitchen/zmc_hat02.mdl", "ValveBiped.Bip01_Head1", Vector(4, 0, 0), Angle(-90, 30, 0))
    end
    SH_ACC:AddAccessory("zmc_hat02", {name = "Cooking Hat02", price = 5000, slot = SH_SLOT_HEAD, mdl = "models/zerochain/props_kitchen/zmc_hat02.mdl",scale = 0.85})

	if CLIENT then
        SH_ACC:DefineOffsetEasy("models/zerochain/props_kitchen/zmc_hat03.mdl", "ValveBiped.Bip01_Head1", Vector(4, 0, 0), Angle(0, 117, 90))
    end
    SH_ACC:AddAccessory("zmc_hat03", {name = "Cooking Hat03", price = 5000, slot = SH_SLOT_HEAD, mdl = "models/zerochain/props_kitchen/zmc_hat03.mdl",scale = 0.86})
end

if AAS and SERVER then
	timer.Simple(5, function()

		if not AAS.ItemExist("models/zerochain/props_kitchen/zmc_hat01.mdl", 0) then
			AAS.AddItem({
				["scale"] = Vector(0.6875, 0.53125, 0.875),
				["options"] = {
					["new"] = false,
					["activate"] = true,
					["iconPos"] = Vector(0, 0, 0),
					["color"] = Color(240, 240, 240, 255),
					["iconFov"] = 0,
					["vip"] = false,
					["bone"] = "ValveBiped.Bip01_Head1",
					["skin"] = "0"
				},
				["uniqueId"] = 96,
				["model"] = "models/zerochain/props_kitchen/zmc_hat01.mdl",
				["pos"] = Vector(4.875, 0, 0),
				["category"] = "Hat",
				["job"] = {},
				["ang"] = Angle(-54.375, 0, -89.59400177002),
				["price"] = 1000,
				["name"] = "Cooking Hat",
				["description"] = "Have you always wanted to become a chef? "
			}, nil, false, true)
		end

		if not AAS.ItemExist("models/zerochain/props_kitchen/zmc_hat02.mdl", 0) then
			AAS.AddItem({
				["scale"] = Vector(0.78125, 0.59375, 1),
				["options"] = {
					["new"] = false,
					["activate"] = true,
					["iconPos"] = Vector(0, 0, 0),
					["color"] = Color(240, 240, 240, 255),
					["iconFov"] = 0,
					["vip"] = false,
					["bone"] = "ValveBiped.Bip01_Head1",
					["skin"] = "0"
				},
				["uniqueId"] = 97,
				["model"] = "models/zerochain/props_kitchen/zmc_hat02.mdl",
				["pos"] = Vector(5.375, 0, 0),
				["category"] = "Hat",
				["job"] = {},
				["ang"] = Angle(-69.561996459961, 0, -89.59400177002),
				["price"] = 1000,
				["name"] = "Cooking Hat",
				["description"] = "Have you always wanted to become a chef? "
			}, nil, false, true)
		end

		if not AAS.ItemExist("models/zerochain/props_kitchen/zmc_hat03.mdl", 0) then
			AAS.AddItem({
				["scale"] = Vector(0.8125, 0.625, 1),
				["options"] = {
					["new"] = false,
					["activate"] = true,
					["iconPos"] = Vector(0, 0, 0),
					["color"] = Color(240, 240, 240, 255),
					["iconFov"] = 0,
					["vip"] = false,
					["bone"] = "ValveBiped.Bip01_Head1",
					["skin"] = "0"
				},
				["uniqueId"] = 98,
				["model"] = "models/zerochain/props_kitchen/zmc_hat03.mdl",
				["pos"] = Vector(5.09375, 0, 0),
				["category"] = "Hat",
				["job"] = {},
				["ang"] = Angle(-70.15599822998, 0, -89.75),
				["price"] = 1000,
				["name"] = "Cooking Hat",
				["description"] = "Have you always wanted to become a chef? "
			}, nil, false, true)
		end
	end)
end

