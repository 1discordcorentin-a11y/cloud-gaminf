-- oink.industries
-- lua source: addons/mutiny/lua/xenin_deathscreen/configuration/config.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local cfg = XeninDS.ConfigWrapper()

cfg:addChatCommand("!deathscreen")
cfg:addChatCommand("/deathscreen")
cfg:addChatCommand("!ds")
cfg:addChatCommand("/ds")

cfg:setCurrency("darkrp")

cfg:setSortOrder({
	"priceAscending", "priceDescending", "alphabetical"
})

cfg:setRespawnUIEnabled(true)

cfg:setOutline(1)

cfg:setGreyFilterOn(true)

cfg:setPlayerOutlineColor("inventory")

cfg:setSmoothRespawnCam(false)

cfg:setMenuTitle("Deathscreens")

cfg:setNPCTitle("Deathscreen Cards")

cfg:setNPCColor(XeninUI.Theme.Blue)

cfg:setNPCModel("models/humans/group02/female_01.mdl")

cfg:setArmorEnabled(true)

cfg:setRespawnTime(0)

cfg:setRespawnTimeUsergroups({
	["superadmin"] = 0,
})

cfg:setRespawnTimerEnabled(false)

cfg:setKillfeedEnabled(false)

cfg:setKillfeedTime(3)

cfg:setFollowKiller(false)

cfg:setPosition("bottom")

cfg:setMargin(32)

cfg:setDefaultCard("QxH0874")

cfg:setUsergroupEnabled(false)

cfg:addUsergroup("superadmin", "Superadmin", XeninUI.Theme.Green)

cfg:setHidePriceIfOwned(true)

cfg:addSuicideCard("OaHa1fJ")
cfg:addSuicideCard("ZTH3VDQ")

cfg:addWorldCard("OaHa1fJ")

cfg:addCard("cod_bo3_survialist", {
	name = "Survialist",
	price = 500000,
	src = "aAuAoV0",
	category = "Call of Duty"
})

cfg:addCard("cod_bo3_shadows", {
	name = "Shadows",
	price = 350000,
	src = "27zp0Ht",
	category = "Call of Duty",
})

cfg:addCard("cod_bo3_dead_aim", {
	name = "Dead Aim",
	price = 500000,
	src = "7vGBEXs",
	category = "Call of Duty"
})

cfg:addCard("cod_bo3_tango_down", {
	name = "Tango Down",
	price = 500000,
	src = "UP4J6pl",
	category = "Call of Duty"
})

cfg:addCard("cod_bo3_fractal", {
	name = "Fractal",
	price = 500000,
	src = "HWy4NM4",
	category = "Call of Duty"
})

cfg:addCard("cod_bo3_squid", {
	name = "Squid. 45",
	price = 50000,
	src = "ctNWbnq",
	unpurchasable = true,
	category = "Call of Duty"
})

cfg:addCard("tf2_titan", {
	name = "Titan",
	price = 450000,
	src = "XShEv2i",
	category = "Art"
})

cfg:addCard("cod_mw_covering", {
	name = "Covering",
	price = 385000,
	src = "BEqVbEG",
	category = "Call of Duty"
})

cfg:addCard("custom_unnamed_goose", {
	name = "Unnamed goose",
	price = 450000,
	src = "7uBXBAO",
	category = "Funny"
})

cfg:addCard("custom_cat", {
	name = "Cat",
	price = 100000,
	src = "jqSeKUp",
	category = "Relaxing"
})

cfg:addCard("custom_temple", {
	name = "Temple",
	price = 550000,
	src = "FUM8hEV",
	category = "Relaxing"
})

cfg:addCard("custom_elephant", {
	name = "Letter",
	price = 250000,
	src = "8A9k2BZ",
	category = "Others"
})

cfg:addCard("custom_stare", {
	name = "Bruh moment",
	price = 450000,
	src = "LbT2qda",
	category = "Funny"
})

cfg:addCard("custom_george", {
	name = "George the Goose",
	price = 1500000,
	src = "Lo90f0T",
	category = "Funny"
})

cfg:addCard("custom_anime_ghost_in_the_shell", {
	name = "Ghost in the Shell",
	price = 850000,
	src = "x17fhlx",
	category = "Anime"
})

cfg:addCard("custom_anime_smile", {
	name = "Smiling couple",
	price = 1000000,
	src = "l3dBolA",
	category = "Relaxing"
})

cfg:addCard("custom_anime_food", {
	name = "The Menu",
	price = 750000,
	src = "WCPUTx4",
	category = "Anime"
})

cfg:addCard("custom_anime_magician", {
	name = "The Magician",
	price = 720000,
	src = "j9IoQoH",
	category = "Anime"
})

cfg:addCard("custom_anime_spongebob", {
	name = "Spongebob t-shirt",
	price = 580000,
	src = "HY1dViW",
	category = "Anime"
})

cfg:addCard("custom_anime_over_the_shoulder", {
	name = "Over the shoulder",
	price = 1250000,
	src = "ERwsTy2",
	category = "Anime"
})

cfg:addCard("custom_art_garden", {
	name = "Garden",
	price = 800000,
	src = "SxSlnjg",
	category = "Art"
})

cfg:addCard("custom_art_towersofdoom", {
	name = "Towers of Doom",
	price = 600000,
	src = "9aVlQTm",
	category = "Art",
})

cfg:addCard("custom_shattered", {
	name = "Shattered",
	price = 500000,
	src = "PZDSzvr",
	category = "Art",
})

cfg:addCard("custom_art_pathway", {
	name = "Pathway",
	price = 1000000,
	src = "g4t9POh",
	category = "Art",
})

cfg:addCard("custom_art_rogue", {
	name = "Rogue",
	price = 825000,
	src = "SulO6fP",
	category = "Art"
})

cfg:addCard("custom_art_lucifer", {
	name = "Lord Lucifer",
	price = 2250000,
	src = "dVWzWTK",
	category = "Art"
})

cfg:addCard("custom_art_werewolf", {
	name = "Werewolf",
	price = 800000,
	src = "soz0rA6",
	category = "Art"
})

cfg:addCard("custom_art_swamp", {
	name = "Swamp",
	price = 730000,
	src = "wWGRI2D",
	category = "Art"
})

cfg:addCard("custom_art_game_time", {
	name = "Game time",
	price = 450000,
	src = "ixl4bgo",
	category = "Art"
})

cfg:addCard("custom_art_project_hero", {
	name = "Project Hero",
	price = 1825000,
	src = "PpUWG6N",
	category = "Art"
})
cfg:addCard("custom_art_mario", {
	name = "Mario",
	price = 420000,
	src = "sAZ3sVv",
	category = "Art"
})
cfg:addCard("custom_art_anessix", {
	name = "Anessix",
	price = 690000,
	src = "URuZdOn",
	category = "Art"
})
cfg:addCard("custom_art_stadium", {
	name = "Stadium",
	price = 583000,
	src = "GKm8HTl",
	category = "Art"
})
cfg:addCard("custom_relaxing_sunset", {
	name = "Sunset",
	price = 1250000,
	src = "eRU3Ddi",
	category = "Relaxing"
})
cfg:addCard("custom_anime_pikapika", {
	name = "Pika pika",
	price = 333330,
	src = "OIvWJi5",
	category = "Anime",

})
cfg:addCard("custom_art_akali_lol", {
	name = "Akali",
	price = 520000,
	src = "nhQHDgb",
	category = "Art"
})
cfg:addCard("custom_art_tomb_raider_lara", {
	name = "Lara Croft",
	price = 550000,
	src = "vrg9gbi",
	category = "Art"
})
cfg:addCard("custom_art_anonymous", {
	name = "Anonymous",
	price = 1337000,
	src = "TvbSbDT",
	category = "Art"
})
cfg:addCard("custom_2020_be_like", {
	name = "2020 be like",
	price = 500000,
	src = "0vJ2ckt",
	category = "Others"
})

cfg:addCard("custom_2020_be_like", {
	name = "2020 be like",
	price = 500000,
	src = "0vJ2ckt",
	category = "Others"
})

cfg:addCard("custom_shiesty", {
	name = "Shiesty",
	price = 0,
	src = "yQe2zju",
	steamids = {
      ["76561198426354397"] = true,
      ["76561198019389563"] = true,
      ["76561198119604210"] = true,
      ["76561198883870901"] = true,
      ["76561198300647798"] = true,
      ["76561199301937476"] = true,
      ["76561198936810630"] = true,
      ["76561198410191970"] = true,
      ["76561198218614211"] = true,
      ["76561199013626226"] = true,
      ["76561198985624761"] = true,
      ["76561198814852239"] = true,
      ["76561199012931414"] = true,
      ["76561198068015746"] = true,
      ["76561198095786785"] = true,
      ["76561198141060752"] = true,
      ["76561198119613514"] = true,
	  ["76561199512113709"] = true
  },
	category = "Others"
})

cfg:addAnimatedCard("custom_fatally_wounded", {
	name = "Fatally wounded",
	price = 25000000,
	src = "animated/wounded",
	times = { 0.05, 0.05 },
	category = "Animated"
})

cfg:addAnimatedCard("custom_machinegun", {
	name = "Machine gun",
	price = 35000000,
	src = "animated/machinegun",
	times = { 0.05, 0.05 },
	category = "Animated"
})

cfg:addAnimatedCard("custom_rampage", {
	name = "RAMPAGE",
	price = 35000000,
	src = "animated/Rampage",
	times = { 0.05, 0.05 },
	category = "Animated"
})

cfg:addAnimatedCard("custom_revolution", {
	name = "Revolution",
	price = 50000000,
	src = "animated/Revolution",
	times = { 0.05, 0.05 },
	category = "Animated"
})

cfg:addAnimatedCard("custom_screened", {
	name = "Screened",
	price = 30000000,
	src = "animated/Screened",
	times = { 0.05, 0.05 },
	category = "Animated"
})

cfg:addAnimatedCard("custom_serenity", {
	name = "Serenity",
	price = 30000000,
	src = "animated/Serenity",
	times = { 0.05, 0.05 },
	category = "Animated"
})

cfg:addAnimatedCard("custom_shocked", {
	name = "Shocked",
	price = 65000000,
	src = "animated/Shocked",
	times = { 0.05, 0.05 },
	category = "Animated"
})

cfg:addAnimatedCard("custom_TheNumbersMason", {
	name = "The Numbers Mason",
	price = 55000000,
	src = "animated/The_Numbers_Mason",
	times = { 0.05, 0.05 },
	category = "Animated"
})

cfg:addAnimatedCard("custom_Trip", {
	name = "Trip",
	price = 68000000,
	src = "animated/Trip",
	times = { 0.05, 0.05 },
	category = "Animated"
})

cfg:addAnimatedCard("custom_Woods", {
	name = "Woods",
	price = 45000000,
	src = "animated/Woods",
	times = { 0.05, 0.05 },
	category = "Animated"
})

cfg:addAnimatedCard("custom_YourHead", {
	name = "Your Head",
	price = 55000000,
	src = "animated/Your_Head",
	times = { 0.05, 0.05 },
	category = "Animated"
})

cfg:addAnimatedCard("custom_PointTaken", {
	name = "Point Taken",
	price = 35000000,
	src = "animated/Point_Taken",
	times = { 0.05, 0.05 },
	category = "Animated"
})

cfg:addAnimatedCard("custom_Mutilation", {
	name = "Mutilation",
	price = 38000000,
	src = "animated/Mutilation",
	times = { 0.05, 0.05 },
	category = "Animated"
})

cfg:addAnimatedCard("custom_MakeItRain", {
	name = "Make It Rain",
	price = 100000000,
	src = "animated/Make_It_Rain",
	times = { 0.05, 0.05 },
	category = "Animated"
})

cfg:addAnimatedCard("custom_InTheWeeds", {
	name = "In The Weeds",
	price = 80000000,
	src = "animated/In_The_Weeds",
	times = { 0.05, 0.05 },
	category = "Animated"
})

cfg:addAnimatedCard("custom_GhostInAShell", {
	name = "Ghost In A Shell",
	price = 25000000,
	src = "animated/Ghost_In_A_Shell",
	times = { 0.05, 0.05 },
	category = "Animated"
})

cfg:addAnimatedCard("custom_GetThisPartyStarted", {
	name = "Get This Party Started",
	price = 45000000,
	src = "animated/Get_This_Party_Started",
	times = { 0.05, 0.05 },
	category = "Animated"
})

cfg:addAnimatedCard("custom_Fools_Errand", {
	name = "Fools Errand",
	price = 34000000,
	src = "animated/Fools_Errand",
	times = { 0.05, 0.05 },
	category = "Animated"
})

cfg:addAnimatedCard("custom_EnGarde", {
	name = "En Garde",
	price = 30000000,
	src = "animated/En_Garde",
	times = { 0.05, 0.05 },
	category = "Animated"
})

cfg:addAnimatedCard("custom_Demonic_Intervention", {
	name = "Demonic Intervention",
	price = 50000000,
	src = "animated/Demonic_Intervention",
	times = { 0.05, 0.05 },
	category = "Animated"
})

cfg:addAnimatedCard("custom_EnGarde", {
	name = "En Garde",
	price = 30000000,
	src = "animated/En_Garde",
	times = { 0.05, 0.05 },
	category = "Animated"
})

cfg:addAnimatedCard("custom_DeathCard", {
	name = "Death Card",
	price = 66000000,
	src = "animated/Death_Card",
	times = { 0.05, 0.05 },
	category = "Animated"
})

cfg:addAnimatedCard("custom_EnGarde", {
	name = "En Garde",
	price = 30000000,
	src = "animated/En_Garde",
	times = { 0.05, 0.05 },
	category = "Animated"
})

cfg:addAnimatedCard("custom_CYA", {
	name = "CYA",
	price = 33000000,
	src = "animated/CYA",
	times = { 0.05, 0.05 },
	category = "Animated"
})

cfg:addAnimatedCard("custom_Cutie_Tootie", {
	name = "Cutie Tootie",
	price = 73000000,
	src = "animated/Cutie_Tootie",
	times = { 0.05, 0.05 },
	category = "Animated"
})

cfg:addAnimatedCard("custom_Bubbles", {
	name = "Bubbles",
	price = 40000000,
	src = "animated/Bubbles",
	times = { 0.05, 0.05 },
	category = "Animated"
})

cfg:addAnimatedCard("custom_Blood_Thirsty", {
	name = "Blood Thirsty",
	price = 78000000,
	src = "animated/Blood_Thirsty",
	times = { 0.05, 0.05 },
	category = "Animated"
})

cfg:addAnimatedCard("custom_BioHazard", {
	name = "Bio Hazard",
	price = 37000000,
	src = "animated/Bio_Hazard",
	times = { 0.05, 0.05 },
	category = "Animated"
})

cfg:addAnimatedCard("custom_callum", {
	name = "Callum",
	price = 0,
	src = "animated/callum",
	times = { 0.08, 0.08 },
	steamids = {
	["76561198872400106"] = true,
 },
	category = "Custom Cards"
})

cfg:addAnimatedCard("custom_rage", {
	name = "Rage",
	price = 0,
	src = "animated/rage",
	times = { 0.05, 0.05 },
	steamids = {
	["76561199109412279"] = true,
 },
	category = "Custom Cards"
})

cfg:addAnimatedCard("custom_pablo", {
	name = "Pablo",
	price = 0,
	src = "animated/pablo",
	times = { 0.04, 0.04 },
	steamids = {
	["76561199202347145"] = true,
 },
	category = "Custom Cards"
})

cfg:addAnimatedCard("custom_lilstick", {
	name = "LilStick",
	price = 0,
	src = "animated/pablo",
	times = { 0.04, 0.04 },
	steamids = {
	["76561199202347145"] = true,
 },
	category = "Custom Cards"
})

cfg:addCard("custom_stick", {
	name = "Stick",
	price = 0,
	src = "NLweLF9",
	steamids = {
      ["76561198050670866"] = true,
	  ["76561198047248261"] = true,
	  ["76561198155450056"] = true,
	  ["76561198038076007"] = true,
	  ["76561199607009444"] = true,
  },
	category = "Others"
})

cfg:addAnimatedCard("custom_chull", {
	name = "Chull",
	price = 0,
	src = "animated/chull",
	times = { 0.07, 0.07 },
	steamids = {
	["76561198985594621"] = true,
 },
	category = "Custom Cards"
})

