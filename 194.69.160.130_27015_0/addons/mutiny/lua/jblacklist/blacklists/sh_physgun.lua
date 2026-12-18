-- oink.industries
-- lua source: addons/mutiny/lua/jblacklist/blacklists/sh_physgun.lua

local BLACKLIST = {}

BLACKLIST.Name = "Physics Gun"
BLACKLIST.Enabled = true

jBlacklist.RegisterBL(BLACKLIST)

local RemovedWeapons = {}

BLACKLIST.OnIssued = function( ply )

	if ply:HasWeapon( "weapon_physgun" ) then
		ply:StripWeapon( "weapon_physgun" )
		RemovedWeapons[ply:SteamID()] = true
	end

end

BLACKLIST.OnExpire = function( ply )

	if !jBlacklist.BLConfig.RefundItems then return end

	if RemovedWeapons[ply:SteamID()] != true then return end

	ply:Give("weapon_physgun")

	RemovedWeapons[ply:SteamID()] = nil

end

BLACKLIST.GetDescription = function(  )
	return jBlacklist.LoadedLanguage["BLACKLISTDESC_PhysGun"]
end

BLACKLIST.GetBlacklistedPhrase = function()
	return jBlacklist.LoadedLanguage["BLACKLIST_PHYSGUN"]
end

jBlacklist.AddHook("PlayerDeath","jBlacklist_PhysGunBlacklist_PlayerDeath",function( ply )

	RemovedWeapons[ply:SteamID()] = false

end)

jBlacklist.AddHook("PlayerDisconnected","jBlacklist_PhysGunBlacklist_PlayerDisconnected",function( ply )

	RemovedWeapons[ply:SteamID()] = nil

end)

jBlacklist.AddHook("PlayerCanPickupWeapon","jBlacklist_PhysGunBlacklist",function( ply, wep )

	if ply:IsBlacklisted(BLACKLIST) && wep:GetClass() == "weapon_physgun" then

		wep:Remove()

		RemovedWeapons[ply:SteamID()] = true

		jBlacklist.ShowBlacklistedPopup( ply, BLACKLIST )

	end

end)

jBlacklist.AddHook("jBlacklist_InitialPlayerLoaded", "jBlacklist_PhysGunBlacklist_InitialPlayerLoaded", function( ply )

	if ply:IsBlacklisted(BLACKLIST) && ply:HasWeapon("weapon_physgun") then

		ply:StripWeapon("weapon_physgun")

		RemovedWeapons[ply:SteamID()] = true

		jBlacklist.ShowBlacklistedPopup( ply, BLACKLIST )

	end

end)
