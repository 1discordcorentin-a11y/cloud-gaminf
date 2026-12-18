-- oink.industries
-- lua source: addons/mutiny/lua/jblacklist/blacklists/sh_swepcamera.lua

local BLACKLIST = {}

BLACKLIST.Name = "Camera SWEP"
BLACKLIST.Enabled = true

jBlacklist.RegisterBL(BLACKLIST)

local RemovedWeapons = {}

BLACKLIST.OnIssued = function( ply )

	if ply:HasWeapon( "gmod_camera" ) then
		ply:StripWeapon( "gmod_camera" )
		RemovedWeapons[ply:SteamID()] = true
	end

end

BLACKLIST.OnExpire = function( ply )

	if !jBlacklist.BLConfig.RefundItems then return end

	if RemovedWeapons[ply:SteamID()] != true then return end

	ply:Give("gmod_camera")

	RemovedWeapons[ply:SteamID()] = nil

end

BLACKLIST.GetDescription = function(  )
	return jBlacklist.LoadedLanguage["BLACKLISTDESC_CAMERASWEP"]
end

BLACKLIST.GetBlacklistedPhrase = function()
	return jBlacklist.LoadedLanguage["BLACKLIST_CAMERASWEP"]
end

jBlacklist.AddHook("PlayerDeath","jBlacklist_CameraBlacklist_PlayerDeath",function( ply )

	RemovedWeapons[ply:SteamID()] = false

end)

jBlacklist.AddHook("PlayerDisconnected","jBlacklist_CameraBlacklist_PlayerDisconnected",function( ply )

	RemovedWeapons[ply:SteamID()] = nil

end)

jBlacklist.AddHook("PlayerCanPickupWeapon","jBlacklist_CameraBlacklist",function( ply, wep )

	if ply:IsBlacklisted(BLACKLIST) && wep:GetClass() == "gmod_camera" then

		wep:Remove()

		RemovedWeapons[ply:SteamID()] = true

		jBlacklist.ShowBlacklistedPopup( ply, BLACKLIST )

	end

end)

jBlacklist.AddHook("jBlacklist_InitialPlayerLoaded", "jBlacklist_CameraBlacklist_InitialPlayerLoaded", function( ply )

	if ply:IsBlacklisted(BLACKLIST) && ply:HasWeapon("gmod_camera") then

		ply:StripWeapon("gmod_camera")

		RemovedWeapons[ply:SteamID()] = true

		jBlacklist.ShowBlacklistedPopup( ply, BLACKLIST )

	end

end)
