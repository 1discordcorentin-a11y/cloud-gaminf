-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_fishing/configuration/catch_of_the_day.lua
FISHING.COTDConfig = {
	color = Color(255, 195, 70),
	accentColor = Color(255, 220, 130),

	resetHour = 0,

	maxStreak = 14,
	shieldRegenInterval = 14,

	payoutMultiplier = {
		[1]  = 1.50,
		[2]  = 1.75,
		[3]  = 2.00,
		[4]  = 2.30,
		[5]  = 2.70,
		[6]  = 3.20,
		[7]  = 3.80,
		[8]  = 4.50,
		[9]  = 5.30,
		[10] = 6.20,
		[11] = 7.20,
		[12] = 8.50,
		[13] = 10.0,
		[14] = 12.5,
	},

	difficultyCurve = {
		[1]  = {zoneWidth = 0.36, zoneDriftSpeed = 0.20, zoneAmp = 0.18, decayMult = 1.00, diffMult = 1.30},
		[2]  = {zoneWidth = 0.34, zoneDriftSpeed = 0.22, zoneAmp = 0.19, decayMult = 1.05, diffMult = 1.40},
		[3]  = {zoneWidth = 0.32, zoneDriftSpeed = 0.25, zoneAmp = 0.20, decayMult = 1.10, diffMult = 1.50},
		[4]  = {zoneWidth = 0.30, zoneDriftSpeed = 0.28, zoneAmp = 0.22, decayMult = 1.15, diffMult = 1.60},
		[5]  = {zoneWidth = 0.28, zoneDriftSpeed = 0.32, zoneAmp = 0.24, decayMult = 1.22, diffMult = 1.70},
		[6]  = {zoneWidth = 0.26, zoneDriftSpeed = 0.36, zoneAmp = 0.26, decayMult = 1.30, diffMult = 1.85},
		[7]  = {zoneWidth = 0.24, zoneDriftSpeed = 0.40, zoneAmp = 0.28, decayMult = 1.40, diffMult = 2.00},
		[8]  = {zoneWidth = 0.23, zoneDriftSpeed = 0.43, zoneAmp = 0.29, decayMult = 1.48, diffMult = 2.15},
		[9]  = {zoneWidth = 0.22, zoneDriftSpeed = 0.46, zoneAmp = 0.30, decayMult = 1.55, diffMult = 2.30},
		[10] = {zoneWidth = 0.21, zoneDriftSpeed = 0.49, zoneAmp = 0.31, decayMult = 1.62, diffMult = 2.45},
		[11] = {zoneWidth = 0.20, zoneDriftSpeed = 0.52, zoneAmp = 0.32, decayMult = 1.70, diffMult = 2.60},
		[12] = {zoneWidth = 0.19, zoneDriftSpeed = 0.55, zoneAmp = 0.33, decayMult = 1.78, diffMult = 2.75},
		[13] = {zoneWidth = 0.18, zoneDriftSpeed = 0.58, zoneAmp = 0.34, decayMult = 1.85, diffMult = 2.90},
		[14] = {zoneWidth = 0.17, zoneDriftSpeed = 0.62, zoneAmp = 0.35, decayMult = 1.95, diffMult = 3.10},
	},

	petRollMinStreak = 7,
	petRollChance = {
		[7]  = 0.0005,
		[8]  = 0.0010,
		[9]  = 0.0015,
		[10] = 0.0025,
		[11] = 0.0040,
		[12] = 0.0060,
		[13] = 0.0100,
		[14] = 0.0150,
	},

	rarityRank = {
		Common = 1,
		Uncommon = 2,
		Rare = 3,
		Epic = 4,
		Mythical = 5,
		Glitched = 6,
	},

	seaPets = {
		{globalKey = "ITEM_115935", petID = "octopus",   name = "Octopus",    rarity = "Glitched",  color = Color(255, 60, 110),  weight = 2,  camDist = 1.7, camUp = 0.5},
		{globalKey = "ITEM_11576",  petID = "Tortoise",  name = "Tortoise",   rarity = "Mythical",  color = Color(238, 0, 255),   weight = 6,  camDist = 1.8, camUp = 0.2},
		{globalKey = "ITEM_11587",  petID = "walrus",    name = "Walrus",     rarity = "Mythical",  color = Color(238, 0, 255),   weight = 6,  camDist = 2.4, camUp = 0.25},
		{globalKey = "ITEM_11585",  petID = "Penguin",   name = "Penguin",    rarity = "Mythical",  color = Color(238, 0, 255),   weight = 5,  camDist = 1.7, camUp = 0.45},
		{globalKey = "ITEM_11581",  petID = "Goldfish",  name = "Goldfish",   rarity = "Epic",      color = Color(163, 53, 238),  weight = 30, camDist = 1.4, camUp = 0.15},
		{globalKey = "ITEM_11590",  petID = "polarbear", name = "Polar Bear", rarity = "Epic",      color = Color(163, 53, 238),  weight = 16, camDist = 1.6, camUp = 0.25},
		{globalKey = "ITEM_11591",  petID = "puffin",    name = "Puffin",     rarity = "Rare",      color = Color(0, 112, 221),   weight = 25, camDist = 2.0, camUp = 0.3},
	},

	species = {
		{name = "Mantaray",        rarity = "cotd", model = "models/tsbb/fishes/mantaray.mdl",         minWeight = 80,   maxWeight = 220,  scale = 1.4, baseValue = 320000},
		{name = "Mako Shark",      rarity = "cotd", model = "models/tsbb/fishes/mako_shark.mdl",       minWeight = 60,   maxWeight = 180,  scale = 1.5, baseValue = 280000},
		{name = "Greenland Shark", rarity = "cotd", model = "models/tsbb/fishes/greenland_shark.mdl",  minWeight = 200,  maxWeight = 500,  scale = 1.6, baseValue = 380000},
		{name = "Hammerhead",      rarity = "cotd", model = "models/tsbb/feedandgrow/hammerhead.mdl",  minWeight = 90,   maxWeight = 240,  scale = 1.4, baseValue = 300000},
		{name = "Anglerfish",      rarity = "cotd", model = "models/tsbb/fishes/anglerfish.mdl",       minWeight = 8,    maxWeight = 25,   scale = 0.8, baseValue = 220000},
		{name = "Arapaima",        rarity = "cotd", model = "models/tsbb/fishes/arapaima.mdl",         minWeight = 50,   maxWeight = 150,  scale = 1.3, baseValue = 250000},
		{name = "Wobbegong",       rarity = "cotd", model = "models/tsbb/fishes/wobbegong.mdl",        minWeight = 30,   maxWeight = 90,   scale = 1.2, baseValue = 240000},
		{name = "Beluga Whale",    rarity = "cotd", model = "models/tsbb/feedandgrow/beluga.mdl",      minWeight = 400,  maxWeight = 900,  scale = 1.7, baseValue = 420000},
		{name = "Orca",            rarity = "cotd", model = "models/tsbb/feedandgrow/orca.mdl",        minWeight = 800,  maxWeight = 1800, scale = 1.8, baseValue = 500000},
		{name = "Sperm Whale",     rarity = "cotd", model = "models/tsbb/feedandgrow/sperm_whale.mdl", minWeight = 1500, maxWeight = 4000, scale = 2.0, baseValue = 600000},
		{name = "Whale Shark",     rarity = "cotd", model = "models/tsbb/feedandgrow/whale_shark.mdl", minWeight = 800,  maxWeight = 2200, scale = 1.9, baseValue = 520000},
		{name = "Mosasaurus",      rarity = "cotd", model = "models/tsbb/feedandgrow/mosasaurus.mdl",  minWeight = 500,  maxWeight = 1400, scale = 1.8, baseValue = 480000},
		{name = "Dunkleosteus",    rarity = "cotd", model = "models/tsbb/feedandgrow/dunkleosteus.mdl",minWeight = 300,  maxWeight = 900,  scale = 1.5, baseValue = 360000},
		{name = "Xiphactinus",     rarity = "cotd", model = "models/tsbb/feedandgrow/xiphactinus.mdl", minWeight = 200,  maxWeight = 600,  scale = 1.4, baseValue = 340000},
		{name = "Tiger Shark",     rarity = "cotd", model = "models/tsbb/fishes/tiger_shark.mdl",      minWeight = 150,  maxWeight = 400,  scale = 1.5, baseValue = 290000},
		{name = "Megalodon",       rarity = "cotd", model = "models/tsbb/feedandgrow/megalodon.mdl",   minWeight = 1000, maxWeight = 3500, scale = 2.0, baseValue = 580000},
		{name = "Leopard Shark",   rarity = "cotd", model = "models/tsbb/fishes/leopard_shark.mdl",    minWeight = 40,   maxWeight = 110,  scale = 1.2, baseValue = 230000},
		{name = "Nurse Shark",     rarity = "cotd", model = "models/tsbb/fishes/nurse_shark.mdl",      minWeight = 80,   maxWeight = 200,  scale = 1.3, baseValue = 250000},
		{name = "Kronosaurus",     rarity = "cotd", model = "models/tsbb/feedandgrow/kronosaurus.mdl", minWeight = 600,  maxWeight = 1600, scale = 1.7, baseValue = 460000},
		{name = "Ichthyosaurus",   rarity = "cotd", model = "models/tsbb/feedandgrow/ichthyosaurus.mdl",minWeight= 200,  maxWeight = 500,  scale = 1.5, baseValue = 350000},
	},
}

FISHING.COTDSpeciesIndex = {}
for _, sp in ipairs(FISHING.COTDConfig.species) do
	FISHING.COTDSpeciesIndex[sp.name] = sp
end

