-- oink.industries
-- lua source: addons/mutiny/lua/jblacklist/blacklists/sh_gravitygun.lua

local BLACKLIST = {}

BLACKLIST.Name = "Gravity Gun"
BLACKLIST.Enabled = true

jBlacklist.RegisterBL(BLACKLIST)

BLACKLIST.GetDescription = function(  )
	return jBlacklist.LoadedLanguage["BLACKLISTDESC_GravityGun"]
end

BLACKLIST.GetBlacklistedPhrase = function()
	return jBlacklist.LoadedLanguage["BLACKLIST_GRAVGUN"]
end

local RemovedWeapons = {}

BLACKLIST.OnIssued = function( ply )

	if ply:HasWeapon( "weapon_physcannon" ) then
		ply:StripWeapon( "weapon_physcannon" )
		RemovedWeapons[ply:SteamID()] = true
	end

end

BLACKLIST.OnExpire = function( ply )

	if !jBlacklist.BLConfig.RefundItems then return end

	if RemovedWeapons[ply:SteamID()] != true then return end

	ply:Give("weapon_physcannon")

	RemovedWeapons[ply:SteamID()] = nil

end

jBlacklist.AddHook("PlayerDeath","jBlacklist_GravGunBlacklist_PlayerDeath", function( ply )

	RemovedWeapons[ply:SteamID()] = false

end)

jBlacklist.AddHook("PlayerDisconnected","jBlacklist_GravGunBlacklist_PlayerDisconnected",  function( ply )

	RemovedWeapons[ply:SteamID()] = nil

end)

jBlacklist.AddHook("PlayerCanPickupWeapon","jBlacklist_GravGunBlacklist",function( ply, wep )

	if ply:IsBlacklisted(BLACKLIST) && wep:GetClass() == "weapon_physcannon" then

		wep:Remove()

		RemovedWeapons[ply:SteamID()] = true

		jBlacklist.ShowBlacklistedPopup( ply, BLACKLIST )

	end

end)

jBlacklist.AddHook("jBlacklist_InitialPlayerLoaded", "jBlacklist_GravGunBlacklist_InitialPlayerLoaded", function( ply )

	if ply:IsBlacklisted(BLACKLIST) && ply:HasWeapon("weapon_physcannon") then

		ply:StripWeapon("weapon_physcannon")

		RemovedWeapons[ply:SteamID()] = true

		jBlacklist.ShowBlacklistedPopup( ply, BLACKLIST )

	end

end)
