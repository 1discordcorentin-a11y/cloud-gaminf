-- oink.industries
-- lua source: addons/mutiny/lua/gmodadminsuite/modules/fpsbooster/cl_menu.lua
if (GAS.FPSBooster and IsValid(GAS.FPSBooster.Menu)) then
	GAS.FPSBooster.Menu:Close()
end

GAS.FPSBooster = {}

function GAS.FPSBooster:OpenMenu()
	if (MutinyPerf and MutinyPerf.Open) then
		MutinyPerf.Open()
	else
		RunConsoleCommand("mutiny_fps")
	end
end

GAS:hook("gmodadminsuite:ModuleMenu:fpsbooster", "FPSBooster:menu", function()
	GAS.FPSBooster:OpenMenu()
	return true
end)

