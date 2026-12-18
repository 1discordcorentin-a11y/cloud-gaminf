-- oink.industries
-- lua source: addons/mutiny/lua/jblacklist/blacklists/sh_toolgun.lua

local BLACKLIST = {}

BLACKLIST.Name = "Tool Gun"
BLACKLIST.Enabled = true

jBlacklist.RegisterBL(BLACKLIST)

local RemovedWeapons = {}

BLACKLIST.OnIssued = function( ply )

	if ply:HasWeapon( "gmod_tool" ) then
		ply:StripWeapon( "gmod_tool" )
		RemovedWeapons[ply:SteamID()] = true
	end

end

BLACKLIST.OnExpire = function( ply )

	if !jBlacklist.BLConfig.RefundItems then return end

	if RemovedWeapons[ply:SteamID()] != true then return end

	ply:Give("gmod_tool")

	RemovedWeapons[ply:SteamID()] = nil

end

BLACKLIST.GetDescription = function(  )
	return jBlacklist.LoadedLanguage["BLACKLISTDESC_ToolGun"]
end

BLACKLIST.GetBlacklistedPhrase = function()
	return jBlacklist.LoadedLanguage["BLACKLIST_TOOLGUN"]
end

jBlacklist.AddHook("PlayerDeath","jBlacklist_ToolGunBlacklist_PlayerDeath",function( ply )

	RemovedWeapons[ply:SteamID()] = false

end)

jBlacklist.AddHook("PlayerDisconnected","jBlacklist_ToolGunBlacklist_PlayerDisconnected",function( ply )

	RemovedWeapons[ply:SteamID()] = nil

end)

jBlacklist.AddHook("PlayerCanPickupWeapon","jBlacklist_ToolGunBlacklist",function( ply, wep )

	if ply:IsBlacklisted(BLACKLIST) && wep:GetClass() == "gmod_tool" then

		wep:Remove()

		RemovedWeapons[ply:SteamID()] = true

		jBlacklist.ShowBlacklistedPopup( ply, BLACKLIST )

	end

end)

jBlacklist.AddHook("jBlacklist_InitialPlayerLoaded", "jBlacklist_ToolGunBlacklist_InitialPlayerLoaded", function( ply )

	if ply:IsBlacklisted(BLACKLIST) && ply:HasWeapon("gmod_tool") then

		ply:StripWeapon("gmod_tool")

		RemovedWeapons[ply:SteamID()] = true

		jBlacklist.ShowBlacklistedPopup( ply, BLACKLIST )

	end

end)
