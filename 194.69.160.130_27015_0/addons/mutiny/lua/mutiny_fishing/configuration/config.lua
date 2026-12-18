-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_fishing/configuration/config.lua
FISHING.DefaultFishModel = "models/tsbb/fishes/goldfish.mdl"

FISHING.Levels = {
	{level = 1, xpRequired = 0, title = "Novice Angler", bonus = 0.00},
	{level = 2, xpRequired = 500, title = "Amateur Fisher", bonus = 0.02},
	{level = 3, xpRequired = 1500, title = "Apprentice Fisher", bonus = 0.04},
	{level = 4, xpRequired = 3000, title = "Skilled Angler", bonus = 0.06},
	{level = 5, xpRequired = 5000, title = "Expert Fisher", bonus = 0.08},
	{level = 6, xpRequired = 8000, title = "Master Angler", bonus = 0.10},
	{level = 7, xpRequired = 12000, title = "Elite Fisher", bonus = 0.12},
	{level = 8, xpRequired = 17000, title = "Legendary Angler", bonus = 0.14},
	{level = 9, xpRequired = 23000, title = "Mythic Fisher", bonus = 0.16},
	{level = 10, xpRequired = 30000, title = "Seasoned Angler", bonus = 0.18},
	{level = 11, xpRequired = 40000, title = "Old Salt", bonus = 0.20},
	{level = 12, xpRequired = 52000, title = "Harbor Veteran", bonus = 0.22},
	{level = 13, xpRequired = 66000, title = "Dock Legend", bonus = 0.24},
	{level = 14, xpRequired = 82000, title = "Trophy Hunter", bonus = 0.26},
	{level = 15, xpRequired = 100000, title = "Charter Captain", bonus = 0.28},
	{level = 16, xpRequired = 125000, title = "Tide Walker", bonus = 0.30},
	{level = 17, xpRequired = 155000, title = "Deep Sea Legend", bonus = 0.32},
	{level = 18, xpRequired = 190000, title = "Deep Water Expert", bonus = 0.34},
	{level = 19, xpRequired = 230000, title = "Big Game Fisher", bonus = 0.36},
	{level = 20, xpRequired = 275000, title = "Dock Boss", bonus = 0.38},
	{level = 21, xpRequired = 330000, title = "Fleet Captain", bonus = 0.40},
	{level = 22, xpRequired = 395000, title = "Living Legend", bonus = 0.42},
	{level = 23, xpRequired = 470000, title = "Offshore Ace", bonus = 0.44},
	{level = 24, xpRequired = 555000, title = "Grand Angler", bonus = 0.46},
	{level = 25, xpRequired = 650000, title = "Master of the Deep", bonus = 0.48},
	{level = 26, xpRequired = 760000, title = "King Fisher", bonus = 0.50},
	{level = 27, xpRequired = 885000, title = "Apex Angler", bonus = 0.52},
	{level = 28, xpRequired = 1025000, title = "The Captain", bonus = 0.54},
	{level = 29, xpRequired = 1180000, title = "Ultimate Angler", bonus = 0.56},
	{level = 30, xpRequired = 1350000, title = "The Fisherman", bonus = 0.60}
}

FISHING.Rarities = {
	common = {
		name = "Common",
		color = Color(200, 200, 200),
		baseValue = 7200,
		difficulty = 1,
		xp = 5
	},
	uncommon = {
		name = "Uncommon",
		color = Color(30, 255, 0),
		baseValue = 18000,
		difficulty = 1.5,
		xp = 12
	},
	rare = {
		name = "Rare",
		color = Color(0, 112, 221),
		baseValue = 43200,
		difficulty = 2,
		xp = 25
	},
	epic = {
		name = "Epic",
		color = Color(163, 53, 238),
		baseValue = 108000,
		difficulty = 2.5,
		xp = 50
	},
	legendary = {
		name = "Legendary",
		color = Color(255, 128, 0),
		baseValue = 288000,
		difficulty = 3,
		xp = 125
	},
	mythic = {
		name = "Mythical",
		color = Color(238, 0, 255),
		baseValue = 720000,
		difficulty = 4,
		xp = 500
	}
}

FISHING.Baits = {
	basic = {
		name = "Sardine Chunks",
		price = 500,
		description = "Cut bait for beginners",
		rarityBonus = 0.00,
		speedBonus = 0.00,
		color = Color(139, 90, 43),
		levelRequired = 1
	},
	bread = {
		name = "Bread Balls",
		price = 1000,
		description = "Attracts more fish",
		rarityBonus = 0.05,
		speedBonus = 0.10,
		color = Color(222, 184, 135),
		levelRequired = 2
	},
	corn = {
		name = "Sweet Corn",
		price = 2000,
		description = "Fish love the sweet taste",
		rarityBonus = 0.10,
		speedBonus = 0.15,
		color = Color(255, 215, 0),
		levelRequired = 3
	},
	shrimp = {
		name = "Fresh Shrimp",
		price = 3000,
		description = "Attracts better quality fish",
		rarityBonus = 0.15,
		speedBonus = 0.20,
		color = Color(255, 192, 203),
		levelRequired = 5
	},
	squid = {
		name = "Squid Chunks",
		price = 4000,
		description = "Premium deep water bait",
		rarityBonus = 0.20,
		speedBonus = 0.25,
		color = Color(147, 112, 219),
		levelRequired = 8
	},
	minnow = {
		name = "Live Minnows",
		price = 4500,
		description = "Live bait attracts rare fish",
		rarityBonus = 0.25,
		speedBonus = 0.30,
		color = Color(135, 206, 235),
		levelRequired = 12
	},
	crab = {
		name = "Crab Meat",
		price = 5000,
		description = "Irresistible to predatory fish",
		rarityBonus = 0.30,
		speedBonus = 0.35,
		color = Color(255, 69, 0),
		levelRequired = 16
	},
	lure = {
		name = "Professional Lure",
		price = 5500,
		description = "High-quality artificial lure",
		rarityBonus = 0.35,
		speedBonus = 0.40,
		color = Color(255, 215, 0),
		levelRequired = 20
	},
	electronic = {
		name = "Electronic Lure",
		price = 6000,
		description = "Vibrating lure with lights",
		rarityBonus = 0.40,
		speedBonus = 0.45,
		color = Color(0, 255, 255),
		levelRequired = 24
	},
	magic = {
		name = "Enchanted Bait",
		price = 6500,
		description = "The best money can buy",
		rarityBonus = 0.45,
		speedBonus = 0.50,
		color = Color(255, 0, 255),
		levelRequired = 28
	}
}

FISHING.Fish = {
	{name = "Sardine", rarity = "common", minWeight = 0.1, maxWeight = 0.3, model = "models/tsbb/fishes/sardine.mdl", scale = 0.2},
	{name = "Anchovy", rarity = "common", minWeight = 0.05, maxWeight = 0.15, model = "models/tsbb/fishes/anchovy.mdl", scale = 0.2},
	{name = "Mackerel", rarity = "common", minWeight = 1.0, maxWeight = 2.5, model = "models/tsbb/fishes/mackerel.mdl", scale = 0.3},
	{name = "Herring", rarity = "common", minWeight = 0.3, maxWeight = 0.8, model = "models/tsbb/fishes/pollock.mdl", scale = 0.2},
	{name = "Perch", rarity = "common", minWeight = 0.5, maxWeight = 2.0, model = "models/tsbb/fishes/japanese_perch.mdl", scale = 0.3},
	{name = "Carp", rarity = "common", minWeight = 2.0, maxWeight = 8.0, model = "models/tsbb/fishes/carp.mdl", scale = 0.4},
	{name = "Bluegill", rarity = "common", minWeight = 0.25, maxWeight = 1.0, model = "models/tsbb/fishes/goby.mdl", scale = 0.25},
	{name = "Crappie", rarity = "common", minWeight = 0.5, maxWeight = 2.0, model = "models/tsbb/fishes/bitterling.mdl", scale = 0.25},
	{name = "Minnow", rarity = "common", minWeight = 0.02, maxWeight = 0.08, model = "models/tsbb/fishes/minnow.mdl", scale = 0.15},
	{name = "Sunfish", rarity = "common", minWeight = 0.25, maxWeight = 0.6, model = "models/tsbb/fishes/snapper.mdl", scale = 0.5},

	{name = "Bass", rarity = "uncommon", minWeight = 2.0, maxWeight = 8.0, model = "models/tsbb/fishes/bass.mdl", scale = 0.4},
	{name = "Trout", rarity = "uncommon", minWeight = 1.5, maxWeight = 10.0, model = "models/tsbb/fishes/trout.mdl", scale = 0.4},
	{name = "Pike", rarity = "uncommon", minWeight = 3.0, maxWeight = 15.0, model = "models/tsbb/fishes/pike.mdl", scale = 0.5},
	{name = "Catfish", rarity = "uncommon", minWeight = 5.0, maxWeight = 35.0, model = "models/tsbb/fishes/catfish.mdl", scale = 0.45},
	{name = "Flounder", rarity = "uncommon", minWeight = 2.0, maxWeight = 6.0, model = "models/tsbb/fishes/sculpin.mdl", scale = 0.4},
	{name = "Walleye", rarity = "uncommon", minWeight = 1.5, maxWeight = 10.0, model = "models/tsbb/fishes/loach.mdl", scale = 0.4},
	{name = "Tilapia", rarity = "uncommon", minWeight = 1.0, maxWeight = 4.0, model = "models/tsbb/fishes/parrot_fish.mdl", scale = 0.35},
	{name = "Sea Bass", rarity = "uncommon", minWeight = 5.0, maxWeight = 15.0, model = "models/tsbb/fishes/cod.mdl", scale = 0.45},

	{name = "Salmon", rarity = "rare", minWeight = 8.0, maxWeight = 30.0, model = "models/tsbb/feedandgrow/salmon.mdl", scale = 0.5},
	{name = "Tuna", rarity = "rare", minWeight = 15.0, maxWeight = 80.0, model = "models/tsbb/fishes/tuna.mdl", scale = 0.6},
	{name = "Snapper", rarity = "rare", minWeight = 5.0, maxWeight = 25.0, model = "models/tsbb/fishes/snapper.mdl", scale = 0.5},
	{name = "Grouper", rarity = "rare", minWeight = 10.0, maxWeight = 50.0, model = "models/tsbb/fishes/grouper.mdl", scale = 0.6},
	{name = "Mahi-Mahi", rarity = "rare", minWeight = 10.0, maxWeight = 40.0, model = "models/tsbb/feedandgrow/mahimahi.mdl", scale = 0.35},
	{name = "Halibut", rarity = "rare", minWeight = 20.0, maxWeight = 100.0, model = "models/tsbb/fishes/halibut.mdl", scale = 0.5},
	{name = "Yellowtail", rarity = "rare", minWeight = 10.0, maxWeight = 40.0, model = "models/tsbb/fishes/mullet.mdl", scale = 0.35},

	{name = "Swordfish", rarity = "epic", minWeight = 80.0, maxWeight = 300.0, model = "models/tsbb/feedandgrow/swordfish.mdl", scale = 0.3},
	{name = "Marlin", rarity = "epic", minWeight = 150.0, maxWeight = 500.0, model = "models/tsbb/fishes/blue_marlin.mdl", scale = 0.7},
	{name = "Shark", rarity = "epic", minWeight = 50.0, maxWeight = 250.0, model = "models/tsbb/feedandgrow/tiger_shark.mdl", scale = 1.5},
	{name = "Sailfish", rarity = "epic", minWeight = 50.0, maxWeight = 150.0, model = "models/tsbb/fishes/mako_shark.mdl", scale = 0.5},
	{name = "Barracuda", rarity = "epic", minWeight = 15.0, maxWeight = 50.0, model = "models/tsbb/fishes/barracuda.mdl", scale = 0.5},
	{name = "Giant Trevally", rarity = "epic", minWeight = 50.0, maxWeight = 150.0, model = "models/tsbb/fishes/alligator_gar.mdl", scale = 1.4},

	{name = "Golden Koi", rarity = "legendary", minWeight = 20.0, maxWeight = 60.0, model = "models/tsbb/feedandgrow/gold.mdl", scale = 0.5},
	{name = "Great Sturgeon", rarity = "legendary", minWeight = 100.0, maxWeight = 400.0, model = "models/tsbb/fishes/coelacanth.mdl", scale = 1.6},
	{name = "Rainbow Fish", rarity = "legendary", minWeight = 30.0, maxWeight = 80.0, model = "models/tsbb/feedandgrow/clownfish.mdl", scale = 0.5},
	{name = "Ghost Bass", rarity = "legendary", minWeight = 40.0, maxWeight = 120.0, model = "models/tsbb/feedandgrow/ghost_shark.mdl", scale = 0.6},
	{name = "Albino Pike", rarity = "legendary", minWeight = 50.0, maxWeight = 180.0, model = "models/tsbb/feedandgrow/pike.mdl", scale = 0.6},

	{name = "Giant Squid", rarity = "mythic", minWeight = 200.0, maxWeight = 800.0, model = "models/tsbb/feedandgrow/cuttlefish.mdl", scale = 1.8},
	{name = "Oarfish", rarity = "mythic", minWeight = 300.0, maxWeight = 1000.0, model = "models/tsbb/fishes/oarfish.mdl", scale = 0.8},
	{name = "Leviathan", rarity = "mythic", minWeight = 500.0, maxWeight = 2000.0, model = "models/tsbb/feedandgrow/megalodon.mdl", scale = 2.0}
}

FISHING.DiscoveryBonuses = {
	common = {money = 50000, xp = 100},
	uncommon = {money = 150000, xp = 200},
	rare = {money = 400000, xp = 400},
	epic = {money = 800000, xp = 800},
	legendary = {money = 2000000, xp = 1500},
	mythic = {money = 6000000, xp = 6000}
}

FISHING.BaitModels = {
	basic = "models/zerochain/props_kitchen/food/zmc_fish01.mdl",
	bread = "models/zerochain/props_growop2/zgo2_food_roll.mdl",
	corn = "models/zerochain/props_growop2/zgo2_food_muffin.mdl",
	shrimp = "models/zerochain/props_kitchen/food/zmc_fish01.mdl",
	squid = "models/zerochain/props_kitchen/food/zmc_steak.mdl",
	minnow = "models/zerochain/props_kitchen/food/zmc_fish01.mdl",
	crab = "models/zerochain/props_kitchen/food/zmc_steak.mdl",
	lure = "models/weapons/hl2meleepack/w_hook.mdl",
	electronic = "models/props_lab/tpplug.mdl",
	magic = "models/zerochain/props_methlab/zmlab2_crystall02.mdl"
}

