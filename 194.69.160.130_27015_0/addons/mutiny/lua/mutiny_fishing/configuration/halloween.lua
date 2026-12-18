-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_fishing/configuration/halloween.lua
FISHING.HalloweenFish = {
	{name = "Pumpkin Perch", rarity = "common", minWeight = 0.5, maxWeight = 2.0, model = "models/mutiny/fish/halloween/pumpkin_perch.mdl", scale = 1},
	{name = "Candy Corn Minnow", rarity = "common", minWeight = 0.05, maxWeight = 0.2, model = "models/mutiny/fish/halloween/candy_corn_minnow.mdl", scale = 1},
	{name = "Bone Sardine", rarity = "common", minWeight = 0.1, maxWeight = 0.4, model = "models/mutiny/fish/halloween/bone_sardine.mdl", scale = 1},
	{name = "Vampire Piranha", rarity = "uncommon", minWeight = 1.0, maxWeight = 5.0, model = "models/mutiny/fish/halloween/vampire_piranha.mdl", scale = 1},
	{name = "Zombie Carp", rarity = "uncommon", minWeight = 3.0, maxWeight = 12.0, model = "models/mutiny/fish/halloween/zombie_carp.mdl", scale = 1},
	{name = "Witchfin Wrasse", rarity = "uncommon", minWeight = 2.0, maxWeight = 8.0, model = "models/mutiny/fish/halloween/witchfin_wrasse.mdl", scale = 1},
	{name = "Ghost Koi", rarity = "rare", minWeight = 8.0, maxWeight = 30.0, model = "models/mutiny/fish/halloween/ghost_koi.mdl", scale = 1},
	{name = "Spider Crabfish", rarity = "rare", minWeight = 5.0, maxWeight = 25.0, model = "models/mutiny/fish/halloween/spider_crabfish.mdl", scale = 1},
	{name = "Lantern Angler", rarity = "epic", minWeight = 15.0, maxWeight = 60.0, model = "models/mutiny/fish/halloween/lantern_angler.mdl", scale = 1},
	{name = "Banshee Eel", rarity = "epic", minWeight = 30.0, maxWeight = 120.0, model = "models/mutiny/fish/halloween/banshee_eel.mdl", scale = 1},
	{name = "Reaper Shark", rarity = "legendary", minWeight = 100.0, maxWeight = 400.0, model = "models/mutiny/fish/halloween/reaper_shark.mdl", scale = 1},
	{name = "Abyssal Horror", rarity = "mythic", minWeight = 300.0, maxWeight = 1200.0, model = "models/mutiny/fish/halloween/abyssal_horror.mdl", scale = 1}
}

FISHING.HalloweenCOTD = {
	{name = "Headless Haddock", rarity = "cotd", minWeight = 40, maxWeight = 120, model = "models/mutiny/fish/halloween/headless_haddock.mdl", scale = 1, baseValue = 250000},
	{name = "Count Codula", rarity = "cotd", minWeight = 60, maxWeight = 180, model = "models/mutiny/fish/halloween/count_codula.mdl", scale = 1, baseValue = 290000},
	{name = "Frankenfish", rarity = "cotd", minWeight = 150, maxWeight = 450, model = "models/mutiny/fish/halloween/frankenfish.mdl", scale = 1, baseValue = 340000},
	{name = "Pumpkin Leviathan", rarity = "cotd", minWeight = 500, maxWeight = 1600, model = "models/mutiny/fish/halloween/pumpkin_leviathan.mdl", scale = 1, baseValue = 460000},
	{name = "The Drowned King", rarity = "cotd", minWeight = 700, maxWeight = 2200, model = "models/mutiny/fish/halloween/drowned_king.mdl", scale = 1, baseValue = 520000},
	{name = "Nightmare Kraken", rarity = "cotd", minWeight = 1000, maxWeight = 3500, model = "models/mutiny/fish/halloween/nightmare_kraken.mdl", scale = 1, baseValue = 580000}
}

FISHING:AddSeasonSpecies("halloween", FISHING.HalloweenFish, FISHING.HalloweenCOTD)

