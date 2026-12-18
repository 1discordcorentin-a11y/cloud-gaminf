-- oink.industries
-- lua source: addons/mutiny/lua/zbot/util/player/cl_player.lua
if SERVER then return end

zclib.Hook.Add("zclib_PlayerInitialized", "zbf_zclib_PlayerInitialized", function()

	zbf.Currency.LoadFav()

	timer.Simple(1,function()
		if not IsValid(LocalPlayer()) then return end
		LocalPlayer().zbf_Initialized = true
	end)
end)

