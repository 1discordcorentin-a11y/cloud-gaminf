-- oink.industries
-- lua source: addons/mutiny/lua/ztrashman/sh_ztm_config.lua
ztm = ztm or {}
ztm.config = ztm.config or {}

zclib.config.Currency = "$"

zclib.config.CurrencyInvert = true

zclib.config.AdminRanks = {
	["superadmin"] = true,
    ["developer"] = true,
}

ztm.config.SelectedLanguage = "en"

ztm.config.UoW = "kg"

ztm.config.MoneySpawn = function(pos, money , ply)

    return DarkRP.createMoneyBag(pos, money)
end

if SERVER then
	local AllowedClass = {
		[ "ztm_trashbag" ] = true,
		[ "ztm_recycled_block" ] = true,
		[ "ztm_trash" ] = true,
	}
	hook.Add("KeyPress", "ztm_custom_pickup", function(ply, key)
		if key == IN_USE then
			local tr = ply:GetEyeTrace()

			if tr and tr.Hit and IsValid(tr.Entity) and AllowedClass[ tr.Entity:GetClass() ] and not tr.Entity:IsPlayerHolding() then

				local phys = tr.Entity:GetPhysicsObject()
				if IsValid(phys) then
					phys:Wake()
					phys:EnableMotion(true)
				end

				timer.Simple(0,function()
					if IsValid(ply) and IsValid(tr.Entity) then
						ply:PickupObject(tr.Entity)
					end
				end)
			end
		end
	end)
end

ztm.config.Jobs = {}

if TEAM_ZTM_TRASHMAN then ztm.config.Jobs[TEAM_ZTM_TRASHMAN] = true end

ztm.config.TrashClass = {
    ["money_printer"] = {

        Trash = function(ply,ent)
            return 10
        end,

        CanCollect = function(ply,ent)
            return true
        end,

        OnCollect = function(ply,ent)
            ztm.TrashCollector.XP(ply,5)
        end,
    },
    ["spawned_shipment"] = {
        Trash = function(ply,ent)
            return 25
        end,
        CanCollect = function(ply,ent)
            return true
        end,
        OnCollect = function(ply,ent)
            ztm.TrashCollector.XP(ply,5)
        end,
    },
    ["spawned_weapon"] = {
        Trash = function(ply,ent)
            return 5
        end,
        CanCollect = function(ply,ent)
            return true
        end,
        OnCollect = function(ply,ent)
        end,
    },
    ["spawned_money"] = {
        Trash = function(ply,ent)
            return 1
        end,
        CanCollect = function(ply,ent)
            return true
        end,
        OnCollect = function(ply,ent)
        end,
    },
    ["spawned_food"] = {
        Trash = function(ply,ent)
            return 5
        end,
        CanCollect = function(ply,ent)
            return true
        end,
        OnCollect = function(ply,ent)
        end,
    },
    ["spawned_ammo"] = {
        Trash = function(ply,ent)
            return 5
        end,
        CanCollect = function(ply,ent)
            return true
        end,
        OnCollect = function(ply,ent)
        end,
    },
    ["zbl_corpse"] = {
        Trash = function(ply,ent)
            return 50
        end,
        CanCollect = function(ply,ent)
            return true
        end,
        OnCollect = function(ply,ent)
            ztm.TrashCollector.XP(ply,5)
        end,
    },
}

ztm.config.Damageable = {
    ["ztm_trashbag"] = 100,
}

ztm.config.Trash = {

    spawn = {

        enabled = true,

        time = 15,

        count = 10,

        trash_max = 30,

        trash_min = 15,
    },

    cleanup_time = 120,

    models = {
        "models/zerochain/props_trashman/ztm_trash_apple.mdl",
        "models/zerochain/props_trashman/ztm_trash_box01.mdl",
        "models/zerochain/props_trashman/ztm_trash_box02.mdl",
        "models/zerochain/props_trashman/ztm_trash_can01.mdl",
        "models/zerochain/props_trashman/ztm_trash_can02.mdl",
        "models/zerochain/props_trashman/ztm_trash_cap01.mdl",
        "models/zerochain/props_trashman/ztm_trash_fish.mdl",
        "models/zerochain/props_trashman/ztm_trash_paper.mdl",

        "models/props_junk/garbage_bag001a.mdl",
        "models/props_junk/garbage_milkcarton001a.mdl",
        "models/props_junk/garbage_milkcarton002a.mdl",
        "models/props_junk/garbage_newspaper001a.mdl",
        "models/props_junk/garbage_plasticbottle001a.mdl",
        "models/props_junk/garbage_plasticbottle002a.mdl",
        "models/props_junk/garbage_plasticbottle003a.mdl",
        "models/props_junk/metal_paintcan001a.mdl",
        "models/props_junk/garbage_metalcan001a.mdl",
        "models/props_junk/garbage_metalcan002a.mdl",
        "models/props_junk/Shoe001a.mdl",
        "models/props_lab/box01a.mdl"
    }
}

ztm.config.PlayerTrash = {

    Enabled = true,

    Interval = 60,

    Count = 3,

    Limit = 50,

    trash_max = 300,

    trash_min = 15,

    jobs = {

    },
}

ztm.config.TrashCans = {

    Enabled = true,

    Refresh_Interval = 60,

    Refresh_Amount = 500,

    class = {
        ["prop_dynamic"] = true,
        ["prop_physics"] = true,
    },

    models = {
        ["models/props_lab/scrapyarddumpster_static.mdl"] = 200000,
        ["models/props_junk/trashdumpster01a.mdl"] = 100000,
        ["models/props_junk/trashbin01a.mdl"] = 50000,
        ["models/props_trainstation/trashcan_indoor001a.mdl"] = 30000,
        ["models/props_trainstation/trashcan_indoor001b.mdl"] = 30000,
["models/props_trainstation/trashcan_indoor001b.mdl"] = 100000,
    }
}

ztm.config.Manhole = {

    max_amount = 100000,

    min_amount = 500,

    cooldown = 60,

    chance = 60,
}

ztm.config.LeafPile = {

    trash_max = 30000,

    trash_min = 150,

    trash_count = 6,

    trash_chance = 50,

    refresh_count = 3,

    refresh_interval = 120,

    refresh_cooldown = 60
}

ztm.config.Trashbags = {

    limit = 3,

    capacity = 100,
}

ztm.config.TrashSWEP = {

    DropTrashOnDeath = true,

    xp_per_kg = 1,

    xp_modify = function(ply,xp)

        if ply:IsSuperAdmin() then
            xp = xp * 2
        end

        return xp
    end,

    allow_physmanipulation = false,

    data_save = true,

    data_save_interval = 100,

    data_save_whitelist = {

    },

    level = {
        [1] = {
            next_xp = 1000,
            primaty_interval = 3,
            secondary_interval = 0.5,
            inv_cap = 100
        },
        [2] = {
            next_xp = 3000,
            primaty_interval = 2,
            secondary_interval = 0.4,
            inv_cap = 150
        },
        [3] = {
            next_xp = 6000,
            primaty_interval = 1,
            secondary_interval = 0.3,
            inv_cap = 200
        },
        [4] = {
            next_xp = 9000,
            primaty_interval = 0.5,
            secondary_interval = 0.2,
            inv_cap = 250
        },
        [5] = {
            next_xp = 15000,
            primaty_interval = 0.25,
            secondary_interval = 0.1,
            inv_cap = 300
        },
    }
}

ztm.config.TrashBurner = {

    burn_load = 1000,

    burn_time = 0.1,

    money_per_kg = 25,
}

ztm.config.Recycler = {

    capacity = 10000,

    job_restriction = {
        ["Trashman"] = true,
    },

    rank_restriction = {

    },

    recycle_types = {
        [1] = {

            name = "Paper",

            trash_per_block = 100,

            recycle_time = 10,

            money = 5000,

            mat = "zerochain/props_trashman/recycleblock/ztm_recycledblock_paper_diff",

            ranks = {

            }
        },
        [2] = {
            name = "Aluminium",
            trash_per_block = 200,
            recycle_time = 30,
            money = 15000,
            mat = "zerochain/props_trashman/recycleblock/ztm_recycledblock_aluminium_diff",
            ranks = {}
        },
        [3] = {
            name = "Plastic",
            trash_per_block = 300,
            recycle_time = 60,
            money = 60000,
            mat = "zerochain/props_trashman/recycleblock/ztm_recycledblock_plastic_diff",
            ranks = {}
        },
        [4] = {
            name = "Glass",
            trash_per_block = 400,
            recycle_time = 100,
            money = 90000,
            mat = "zerochain/props_trashman/recycleblock/ztm_recycledblock_glass_diff",
            ranks = {}
        },

        [5] = {
            name = "Precious Metals",
            trash_per_block = 600,
            recycle_time = 240,
            money = 180000,
            mat = "zerochain/props_trashman/recycleblock/ztm_recycledblock_metal_diff",
            ranks = {}
        },
    }
}

ztm.config.Buyermachine = {

    DynamicBuyRate = false,

    MaxBuyRate = 150,

    MinBuyRate = 95,

    RefreshRate = 600,
}

