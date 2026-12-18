-- oink.industries
-- lua source: addons/mutiny/lua/chifumas/config.lua
if CHIFUMAS_LOADED then return end

chifumas.config.HUD_Enable = true

chifumas.config.HUD_Avatar = 1

chifumas.config.I_Have_No_Sense_Of_Style = true

chifumas.config.Hunger_Enable = false

chifumas.config.Agenda_Enable = true

chifumas.config.Vote_Enable = true

chifumas.config.Ammo_Enable = true

chifumas.config.Ammo_Blacklist = {

	weapon_physcannon = true,
	weapon_bugbait = true,

}

chifumas.config.Voice_Enable = true

chifumas.config.Notifications_Enable = true

chifumas.config.Doors_Enable = true

chifumas.config.Overhead_Enable = true

chifumas.config.Entities_Enable = true

chifumas.config.Font = "Nunito Regular"

chifumas.config.FontBold = "Nunito Bold"

chifumas.config.Language = "english"

chifumas.config.Theme = "default"

chifumas.config.Colors = {

	["default"] = {
		c363636 = Color(36, 36, 36),
		c404040 = Color(40, 40, 40),
		c242242242 = Color(242, 242, 242),
		c118118118 = Color(118, 118, 118),
	},
	["light"] = {
		c363636 = Color(240, 240, 240),
		c404040 = Color(230, 230, 230),
		c242242242 = Color(36, 36, 36),
		c118118118 = Color(160, 160, 160),
	},
	["red"] = {
		c363636 = Color(179, 57, 57),
		c404040 = Color(183, 67, 67),
		c242242242 = Color(242, 242, 242),
		c118118118 = Color(122, 49, 49),
	},
	["shendow"] = {
		c363636 = Color(52, 73, 94),
		c404040 = Color(44, 62, 80),
		c242242242 = Color(255, 255, 255),
		c118118118 = Color(118, 118, 118),
	},

}

chifumas.config.Elements = {

	CHudAmmo = true,
	CHudBattery = true,
	CHudHealth = true,
	CHudSecondaryAmmo = true,
	CHudSuitPower = true,

	DarkRP_Agenda = true,
	DarkRP_ArrestedHUD = true,
	DarkRP_EntityDisplay = true,
	DarkRP_HUD = true,
	DarkRP_Hungermod = true,
	DarkRP_LocalPlayerHUD = true,
	DarkRP_LockdownHUD = true,

}

chifumas.config.Modules = {

	vehicles = false,

	bricks_server = false,

	darkrpfiresystem = false,

	pcasino = false,

	pvault = false,

	sh_accessories = false,

	the_cocaine_factory = false,

	wcd = false,

	zeros_bloodlab = false,

	zeros_crackermachine = false,

	zeros_lawnmower = false,

	zeros_methlab = false,

	zeros_oilrush = false,

	zeros_pumpkinnight = false,

	zeros_weedfarm = false,

	zeros_yeastbeast = false,

}

