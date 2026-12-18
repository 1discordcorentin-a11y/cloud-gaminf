-- oink.industries
-- lua source: addons/mutiny/lua/autorun/sh_rprotect_addents.lua

AddCSLuaFile()

local function addEntities()

	AddEntity( "Camera", {
		ent = "rprotect_camera",
		model = "models/tools/camera/camera.mdl",
		price = 500,
		max = 2,
		category = "Security System",
		cmd = "buycamera"
	} )

	AddEntity( "Terminal", {
		ent = "rprotect_terminal",
		model = "models/props_phx/rt_screen.mdl",
		price = 1000,
		max = 2,
	    category = "Security System",
		cmd = "buyterminal"
	} )

	AddEntity( "Scanner", {
		ent = "rprotect_scanner",
		model = "models/Items/battery.mdl",
		price = 2000,
		max = 3,
		category = "Security System",
		cmd = "buyscanner"
	} )
end

hook.Add( "Initialize", "sh_rprotect_ensure_addents", addEntities )
hook.Add( "OnGamemodeLoaded", "sh_rprotect_addents", function()
	hook.Remove(  "Initialize", "sh_rprotect_ensure_addents" )

	addEntities()
end )

