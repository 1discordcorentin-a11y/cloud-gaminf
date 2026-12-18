-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_fishing/configuration/christmas.lua
local HOLLY = Color(214, 64, 69)
local PINE = Color(64, 178, 112)
local FROST = Color(150, 206, 255)
local RIBBON = Color(240, 196, 102)
local SNOW = Color(236, 242, 248)

FISHING:RegisterSeason("christmas", {
	label = "Christmas",
	color = HOLLY,
	convar = "mutiny_fishing_christmas",
	help = "Christmas fishing: -1 follows December, a Christmas map or the Christmas event, 0 disables, 1 enables.",
	month = "12",
	maps = {"xmas", "christmas"},
	auto = function()
		local X = MutinyXmas
		return X ~= nil and isfunction(X.Active) and X.Active() == true
	end,
	stateKey = "Fishing.ChristmasActive",
	hook = "Fishing.ChristmasChanged",
	priority = 20,
	tagCOTD = true
})

FISHING.ChristmasStorm = {
	threshold = 0.5,
	pick = 6,
	snowflakes = 10,
	shoutCooldown = 120
}

FISHING.ChristmasFish = {
	{name = "Holly Redfish", rarity = "common", minWeight = 0.6, maxWeight = 1.8, model = "models/tsbb/feedandgrow/norway_redfish.mdl", scale = 0.4, effect = "frost", glow = HOLLY, flavor = "Red as a holly berry and just as easy to spot against the snow."},
	{name = "Tinsel Sprat", rarity = "common", minWeight = 0.05, maxWeight = 0.15, model = "models/tsbb/fishes/stickleback.mdl", scale = 0.2, effect = "frost", glow = SNOW, flavor = "Whole shoals of them shimmer like tinsel under the ice."},
	{name = "Snowdrop Snailfish", rarity = "common", minWeight = 0.3, maxWeight = 0.9, model = "models/tsbb/fishes/snailfish.mdl", scale = 0.25, effect = "snow", glow = FROST, flavor = "Soft, pale and happiest in water that ought to have frozen."},
	{name = "Gingerbread Crab", rarity = "uncommon", minWeight = 1.0, maxWeight = 3.0, model = "models/tsbb/feedandgrow/crab.mdl", scale = 0.3, effect = "snow", glow = RIBBON, flavor = "Smells faintly of cinnamon. The shell is not edible, whatever your friends say."},
	{name = "Sleigh Bell Sockeye", rarity = "uncommon", minWeight = 4.0, maxWeight = 11.0, model = "models/tsbb/fishes/sockeye_salmon2.mdl", scale = 0.45, effect = "frost", glow = HOLLY, flavor = "Turns bright red every December and swims like it can hear bells."},
	{name = "Jolly Penguin", rarity = "rare", minWeight = 25.0, maxWeight = 70.0, model = "models/tsbb/feedandgrow/penguin.mdl", scale = 1, effect = "snow", glow = SNOW, flavor = "Not technically a fish. Nobody has had the heart to tell it."},
	{name = "Peppermint Mantis Shrimp", rarity = "rare", minWeight = 1.5, maxWeight = 4.0, model = "models/tsbb/feedandgrow/mantis_shrimp.mdl", scale = 0.4, effect = "frost", glow = HOLLY, flavor = "Striped like a candy cane and hits like a runaway sleigh."},
	{name = "Snowglobe Jelly", rarity = "epic", minWeight = 6.0, maxWeight = 18.0, model = "models/tsbb/feedandgrow/jellyfish.mdl", scale = 1.5, effect = "snow", glow = FROST, flavor = "Hold it up to the light and a tiny blizzard swirls inside."},
	{name = "Nutcracker King Crab", rarity = "legendary", minWeight = 15.0, maxWeight = 40.0, model = "models/tsbb/feedandgrow/king_crab.mdl", scale = 1.5, effect = "frost", glow = RIBBON, flavor = "Cracks walnuts, anchors and the occasional fishing rod."},
	{name = "Yule Colossus", rarity = "mythic", minWeight = 400.0, maxWeight = 1100.0, model = "models/tsbb/feedandgrow/colossal_crab.mdl", scale = 2.5, effect = "snow", glow = PINE, flavor = "Old anglers swear it carries the whole winter on its back."},
	{name = "Whiteout Narwhal", rarity = "epic", minWeight = 700.0, maxWeight = 1800.0, model = "models/tsbb/feedandgrow/narwhal.mdl", scale = 1, effect = "storm", glow = FROST, storm = FISHING.ChristmasStorm.threshold, pick = FISHING.ChristmasStorm.pick, tag = "Whiteout catch", pill = "WHITEOUT", flavor = "Only rises when the snow is too thick to see the shore.", hint = "Bites only at the height of a Whiteout."}
}

FISHING.ChristmasCOTD = {
	{name = "Silent Night Seal", rarity = "cotd", minWeight = 500, maxWeight = 1300, model = "models/tsbb/feedandgrow/leopard_seal.mdl", scale = 1.4, baseValue = 260000, effect = "snow", glow = SNOW},
	{name = "Snowcap Beluga", rarity = "cotd", minWeight = 450, maxWeight = 1200, model = "models/tsbb/feedandgrow/beluga.mdl", scale = 1.7, baseValue = 310000, effect = "frost", glow = FROST},
	{name = "Frostbeard Shark", rarity = "cotd", minWeight = 300, maxWeight = 800, model = "models/tsbb/fishes/greenland_shark.mdl", scale = 1.6, baseValue = 370000, effect = "frost", glow = FROST},
	{name = "Northern Lights Orca", rarity = "cotd", minWeight = 900, maxWeight = 2400, model = "models/tsbb/feedandgrow/orca.mdl", scale = 1.8, baseValue = 420000, effect = "storm", glow = PINE},
	{name = "The Yule Whale", rarity = "cotd", minWeight = 1600, maxWeight = 4200, model = "models/tsbb/feedandgrow/sperm_whale.mdl", scale = 2.0, baseValue = 480000, effect = "storm", glow = RIBBON}
}

FISHING:AddSeasonSpecies("christmas", FISHING.ChristmasFish, FISHING.ChristmasCOTD)

FISHING.ChristmasByName = {}
for _, catalog in ipairs({FISHING.ChristmasFish, FISHING.ChristmasCOTD}) do
	for _, fish in ipairs(catalog) do
		FISHING.ChristmasByName[fish.name] = fish
	end
end

