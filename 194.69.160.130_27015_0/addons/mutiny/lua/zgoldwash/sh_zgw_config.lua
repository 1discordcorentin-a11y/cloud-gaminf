-- oink.industries
-- lua source: addons/mutiny/lua/zgoldwash/sh_zgw_config.lua
zgw = zgw or {}
zgw.config = zgw.config or {}

zgw.config.UoM = "g"

zgw.config.Language = {}
zgw.config.Language["Upgrades"] = "Upgrades"
zgw.config.Language["BUY"] = "BUY"
zgw.config.Language["OWNED"] = "OWNED"
zgw.config.Language["UPGRADE"] = "UPGRADE"
zgw.config.Language["MissingWater"] = "The Hose needs to be submerged in water."
zgw.config.Language["NoMoney"] = "You dont have enough money!"
zgw.config.Language["RankRestricted"] = "You dont have the correct Rank!"
zgw.config.Language["JobRestricted"] = "You dont have the correct Job!"
zgw.config.Language["LanternNeedSky"] = "Needs to be outside first!"
zgw.config.Language["SellMessage"] = "You sold $Amount for $Money!"
zgw.config.Language["WrongOwner"] = "You dont own this!"
zgw.config.Language["FoundLoot"] = "You found loot!"
zgw.config.Language["SieveWater"] = "Sieve needs water!"
zgw.config.Language["SieveFull"] = "Sieve is full!"

zgw.config.Damageable = {
	["zgw_bucket"] = -1,
	["zgw_bucket_follow"] = -1,
	["zgw_bucket_jar"] = -1,
	["zgw_mat"] = -1,
	["zgw_lantern"] = -1
}

zgw.config.GoldVein = {

	SpawnInterval = 120,

	GoldRatio_min = 5,
	GoldRatio_max = 15,

	Amount_min = 1000,
	Amount_max = 5000,

	MaxVisibleDistance = 100,

	Lifetime = 60,

	Limit = 10,
}

zgw.config.GoldWasher = {

	InfiniteWater = true,

	RopeLength = 200,

	MaxDirt = 10000,

	DirtPerEvent = 100,

	WorkInterval = 1,

	Health = 100,

	GoldHint = true,

	Upgrades = {
		[1] = {
			name = "EXTENSION",
			desc = "Allows for more rubber mats to be added!",
			price = 10000,
			ranks = {

			},
			jobs = {},
		},
		[2] = {
			name = "SUPER PUMP",
			desc = "Increases the workspeed!",
			val = 0.25,
			price = 10000,
			ranks = {
["vip"] = true,
["vip+"] = true,
["reserve-staff"] = true,
["t-moderator"] = true,
["moderator"] = true,
["senior-moderator"] = true,
["administrator"] = true,
["headadmin"] = true,
["serverdirector"] = true,
["senioradmin"] = true,
["superadmin"] = true,
["mvp"] = true,
["mvp+"] = true
},
			jobs = {

			},
		},
		[3] = {
			name = "CAPACITY",
			desc = "Increases the max amount of dirt which can be added!",
			val = 30000,
			price = 10000,
			ranks = {},
			jobs = {},
		},
		[4] = {
			name = "ARMOR",
			desc = "Protects against damage!",
			val = 500,
			price = 10000,
			ranks = {},
			jobs = {},
		},
	}
}

zgw.config.RubberMat = {

	MaxGold = 500
}

zgw.config.Bucket = {

	MaxDirt = 10000,
}

zgw.config.Jar = {

	MaxGold = 1000,
}

zgw.config.Shovel = {

	Amount = 500,

	MatTypes = {
		[MAT_DIRT] = true,
		[MAT_SAND] = true,
		[MAT_GRASS] = true,
		[MAT_SNOW] = true
	},

	RandomLoot = {
		enabled = true,

		requirements = {

			cooldown = 600,

			digs = 50,
		},

		loot = {"sent_ball"}
	}
}

zgw.config.Sieve = {

	MaxDirt = 600,

	NeedsWater = false,
}

zgw.config.Lantern = {

	NeedSky = true,

	GoldValue = 250,

	Time = 30,
}

