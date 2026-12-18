-- oink.industries
-- lua source: addons/mutiny/lua/jblacklist/blacklists/sh_vehicles.lua

local BLACKLIST = {}

BLACKLIST.Name = "Vehicles"
BLACKLIST.Enabled = true

jBlacklist.RegisterBL(BLACKLIST)

BLACKLIST.GetDescription = function(  )
	return jBlacklist.LoadedLanguage["BLACKLISTDESC_Vehicles"]
end

BLACKLIST.GetBlacklistedPhrase = function()
	return jBlacklist.LoadedLanguage["BLACKLIST_VEHICLES"]
end

BLACKLIST.OnIssued = function( ply )

	if ply:InVehicle() then
		ply:ExitVehicle()
	end

end

jBlacklist.AddHook("PlayerEnteredVehicle","jBlacklist_VehicleBlacklist",function( ply, vec )

	if !ply.jBlacklist then ply:ExitVehicle() return end

	if ply:IsBlacklisted(BLACKLIST) && vec:GetDriver() == ply && !table.HasValue(jBlacklist.BLConfig.ClassWhitelist, vec:GetClass()) then

		ply:ExitVehicle()

		jBlacklist.ShowBlacklistedPopup( ply, BLACKLIST )

	end

end)
