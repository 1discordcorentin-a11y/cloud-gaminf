-- oink.industries
-- lua source: addons/mutiny/lua/thirdperson/sh_thirdperson_config.lua
--[[
!ThirdPerson
By Imperial Knight.
Copyright © Imperial Knight 2019: Do not redistribute.
(76561198117251209)

CONFIGURATION FILE
]]

	THIRDPERSON.default.ThirdPerson = false;

	THIRDPERSON.default.Bind = "none";

	THIRDPERSON.default.PreventWallCollisions = true;

	THIRDPERSON.default.BulletCorrections = true;

	THIRDPERSON.default.Scoping = true;

	THIRDPERSON.default.Distance = 100;

	THIRDPERSON.default.VerticalView = 5;

	THIRDPERSON.default.HorizontalView = 20;

	THIRDPERSON.default.Crosshair = "None";

	THIRDPERSON.default.CrosshairColor = "0, 255, 0, 255";

	THIRDPERSON.default.EntityView = true;

THIRDPERSON.maxDistance = 100;

THIRDPERSON.LockpickKeypadcrack = true;

THIRDPERSON.contextMenu = true;

THIRDPERSON.persistentCrosshair = false;

THIRDPERSON.broadcastChat = true;

THIRDPERSON.permissionsSupport = true;

THIRDPERSON.useFonts = true;

THIRDPERSON.toggleCommands = {
	"!thirdperson",
	"!firstperson",
	"!fp",
	"!3p",
	"!1p",
};

THIRDPERSON.menuCommands = {
	"!thirdperson menu",
	"!thirdperson_menu",
	"!3p_menu",
	"!3p menu",
};

THIRDPERSON.entities = {

	["Keypad"] 			  	= 75,
	["keypad_wire"] 		= 75,

	["sent_arc_atm"] 	    = 75,
	["atm_wall"] 			= 75,

	["sent_arc_pinmachine"] = 60,
	["atm_reader"]		  	= 60,

};

THIRDPERSON.weapons = {

};

THIRDPERSON.access.SuperAdmin = {
	"thirdperson_preventwallcollisions",
};

THIRDPERSON.access.Admin = {

};

THIRDPERSON.access.User = {
	"thirdperson_view",
	"thirdperson_crosshair",
	"thirdperson_crosshaircolor",
	"thirdperson_scoping",
	"thirdperson_bulletcorrection",
	"thirdperson_distance",
	"thirdperson_viewangles",
	"thirdperson_entityview",
};

