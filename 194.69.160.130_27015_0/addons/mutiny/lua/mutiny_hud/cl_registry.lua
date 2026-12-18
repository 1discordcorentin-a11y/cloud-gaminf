-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_hud/cl_registry.lua
MutinyHUD = MutinyHUD or {}

local Register = MutinyHUD.Register

local function HasLeveling()
	return Leveling ~= nil or LEVELING ~= nil
end

Register("chifumas.mainpanel", {
	label = "Player info card",
	group = "Core HUD",
	ax = 0, ay = 1,
	x = 20, y = -104,
	w = 489, h = 84,
})

Register("chifumas.chiprow", {
	label = "Status chips (props, wanted, boosts, candy)",
	group = "Core HUD",
	ax = 0, ay = 1,
	x = 20, y = -144,
	w = 520, h = 36,
	bounds = function()
		return MutinyHUD.ChipRowWidth or 520, 36
	end,
})

Register("chifumas.ammo", {
	label = "Ammo and weapon name",
	group = "Core HUD",
	ax = 1, ay = 1,
	x = -440, y = -130,
	w = 420, h = 110,
})

Register("chifumas.weaponselector", {
	label = "Weapon selector",
	group = "Core HUD",
	ax = 0.5, ay = 0,
	x = -672, y = 15,
	w = 1344, h = 120,
})

Register("mutiny.pickups", {
	label = "Weapon and ammo pickups",
	group = "Core HUD",
	ax = 1, ay = 0.5,
	x = -320, y = -85,
	w = 300, h = 170,
})

Register("mutiny.killfeed", {
	label = "Killfeed",
	group = "Core HUD",
	ax = 1, ay = 0,
	x = -400, y = 20,
	w = 380, h = 560,
})

Register("chifumas.notifications", {
	label = "Notification toasts",
	group = "Core HUD",
	ax = 1, ay = 1,
	x = -420, y = -170,
	w = 400, h = 66,
})

Register("chifumas.timers", {
	label = "Cooldown timers",
	group = "Core HUD",
	ax = 1, ay = 0,
	x = -260, y = 10,
	w = 250, h = 56,
})

Register("chifumas.voicelist", {
	label = "Voice chat list",
	group = "Core HUD",
	ax = 1, ay = 1,
	x = -220, y = -428,
	w = 200, h = 320,
})

Register("chifumas.agenda", {
	label = "Agenda",
	group = "Roleplay",
	ax = 0, ay = 0,
	x = 20, y = 20,
	w = 360, h = 142,
})

Register("chifumas.govwork", {
	label = "Government work",
	group = "Roleplay",
	ax = 0, ay = 0,
	x = 20, y = 170,
	w = 360, h = 102,
})

Register("chifumas.laws", {
	label = "Laws (hold Tab)",
	group = "Roleplay",
	ax = 1, ay = 0,
	x = -380, y = 20,
	w = 360, h = 180,
})

Register("chifumas.votes", {
	label = "Vote popups",
	group = "Roleplay",
	ax = 0, ay = 0,
	x = 20, y = 20,
	w = 208, h = 96,
})

Register("events.banner", {
	label = "Event banners",
	group = "Events",
	ax = 0.5, ay = 0,
	x = -280, y = 50,
	w = 560, h = 88,
	bounds = function()
		return MutinyHUD.BannerBounds()
	end,
})

Register("xenin.topnotify", {
	label = "Server notifications",
	group = "Events",
	ax = 0.5, ay = 0,
	x = -220, y = 50,
	w = 440, h = 48,
})

Register("xenin.pip", {
	label = "Picture in picture window",
	group = "Events",
	ax = 1, ay = 0,
	x = -364, y = 120,
	w = 340, h = 230,
})

Register("progression.renown", {
	label = "Renown and Mastery bar",
	group = "Progression",
	ax = 0.5, ay = 0,
	x = -350, y = 16,
	w = 700, h = 80,
	available = HasLeveling,
})

Register("mining.inventory", {
	label = "Mining inventory",
	group = "Progression",
	ax = 0, ay = 0,
	x = 19, y = 292,
	w = 240, h = 200,
	available = function() return MUTINY_Mining ~= nil end,
})

Register("fishing.toasts", {
	label = "Fishing rewards",
	group = "Progression",
	ax = 1, ay = 0,
	x = -400, y = 120,
	w = 380, h = 64,
	available = function() return FISHING ~= nil end,
})

Register("party.teamdisplay", {
	label = "Party members",
	group = "Social",
	ax = 0, ay = 0,
	x = 16, y = 16,
	w = 225, h = 300,
})

Register("gangturf.hud", {
	label = "Turf war timer",
	group = "Social",
	ax = 0.5, ay = 0,
	x = -60, y = 10,
	w = 120, h = 58,
	available = function() return GANGTURF ~= nil end,
})

Register("gangturf.zonestatus", {
	label = "Turf zone status",
	group = "Social",
	ax = 0.5, ay = 1,
	x = -110, y = -70,
	w = 220, h = 50,
	available = function() return GANGTURF ~= nil end,
})

Register("bricks.gangcard", {
	label = "Looked-at player gang card",
	group = "Social",
	ax = 0.5, ay = 1,
	x = -150, y = -141,
	w = 300, h = 65,
})

Register("comp.roundheader", {
	label = "Match timer and score",
	group = "Gang Wars",
	ax = 0.5, ay = 0,
	x = -300, y = 10,
	w = 600, h = 110,
	available = function() return MutinyComp ~= nil end,
})

Register("comp.seriesbar", {
	label = "Match series bar",
	group = "Gang Wars",
	ax = 0.5, ay = 0,
	x = -160, y = 72,
	w = 320, h = 26,
	available = function() return MutinyComp ~= nil end,
})

Register("comp.bottompanel", {
	label = "Match team and money",
	group = "Gang Wars",
	ax = 0.5, ay = 1,
	x = -90, y = -95,
	w = 180, h = 80,
	available = function() return MutinyComp ~= nil end,
})

Register("comp.actionbar", {
	label = "Plant and defuse bar",
	group = "Gang Wars",
	ax = 0.5, ay = 0.5,
	x = -140, y = 70,
	w = 280, h = 25,
	available = function() return MutinyComp ~= nil end,
})

Register("comp.moneyticker", {
	label = "Match money ticker",
	group = "Gang Wars",
	ax = 1, ay = 0,
	x = -220, y = 324,
	w = 200, h = 120,
	available = function() return MutinyComp ~= nil end,
})

Register("comp.spectatorleft", {
	label = "Spectator roster (left)",
	group = "Gang Wars",
	ax = 0, ay = 0,
	x = 15, y = 100,
	w = 220, h = 300,
	available = function() return MutinyComp ~= nil end,
})

Register("comp.spectatorright", {
	label = "Spectator roster (right)",
	group = "Gang Wars",
	ax = 1, ay = 0,
	x = -235, y = 100,
	w = 220, h = 300,
	available = function() return MutinyComp ~= nil end,
})

Register("comp.spectatorinfo", {
	label = "Spectator target info",
	group = "Gang Wars",
	ax = 0.5, ay = 1,
	x = -200, y = -150,
	w = 400, h = 60,
	available = function() return MutinyComp ~= nil end,
})

Register("govwork.carrybar", {
	label = "Carrying food tray",
	group = "Jobs",
	ax = 0.5, ay = 0,
	x = -173, y = 86,
	w = 346, h = 27,
	available = function() return GovWork ~= nil end,
})

Register("govwork.paypopup", {
	label = "Government work payouts",
	group = "Jobs",
	ax = 0.5, ay = 0,
	x = -150, y = 432,
	w = 300, h = 60,
	available = function() return GovWork ~= nil end,
})

Register("safezones.label", {
	label = "Safezone name",
	group = "Jobs",
	ax = 0.5, ay = 0,
	x = -150, y = 30,
	w = 300, h = 60,
	available = function() return SH_SZ ~= nil end,
})

Register("nuke.progress", {
	label = "Nuke defusal progress",
	group = "Jobs",
	ax = 0.5, ay = 1,
	x = -350, y = -160,
	w = 700, h = 140,
})

Register("eradication.roster", {
	label = "Purge squad list",
	group = "Jobs",
	ax = 0, ay = 0,
	x = 19, y = 16,
	w = 280, h = 400,
	available = function() return Eradication ~= nil end,
})

Register("cig.counter", {
	label = "Cigarette counter",
	group = "Misc",
	ax = 1, ay = 0,
	x = -120, y = 15,
	w = 105, h = 105,
})

Register("statknife.charge", {
	label = "StatTrak knife charge",
	group = "Misc",
	ax = 1, ay = 1,
	x = -240, y = -70,
	w = 220, h = 56,
})

Register("gamemaker.frozen", {
	label = "Frozen banner",
	group = "Misc",
	ax = 0.5, ay = 0.5,
	x = -200, y = 151,
	w = 400, h = 60,
})

