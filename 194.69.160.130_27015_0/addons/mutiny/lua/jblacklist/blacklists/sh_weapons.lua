-- oink.industries
-- lua source: addons/mutiny/lua/jblacklist/blacklists/sh_weapons.lua

local BLACKLIST = {}

BLACKLIST.Name = "Weapons"
BLACKLIST.Enabled = true

jBlacklist.RegisterBL(BLACKLIST)

BLACKLIST.GetDescription = function(  )
	return jBlacklist.LoadedLanguage["BLACKLISTDESC_Weapons"]
end

BLACKLIST.GetBlacklistedPhrase = function()
	return jBlacklist.LoadedLanguage["BLACKLIST_WEAPONS"]
end

local AllowedWeapon = function(className)

	if table.HasValue(jBlacklist.BLConfig.WeaponWhitelist,className) then return true end

	for k,v in pairs(jBlacklist.BLConfig.WeaponPacks) do
		if string.StartWith(className,v) then return false end
	end

	return !table.HasValue(jBlacklist.BLConfig.WeaponsBlacklist,className)

end

local RemovedWeapons = {}

local RemoveWeapon = function( ply, weaponClass )

	RemovedWeapons[ply:SteamID()] = RemovedWeapons[ply:SteamID()] or {}

	ply:StripWeapon(weaponClass)

	RemovedWeapons[ply:SteamID()][weaponClass] = true

end

local StripAllWeapons = function ( ply )

	for k,v in pairs(ply:GetWeapons()) do

		if !AllowedWeapon(v:GetClass()) then
			RemoveWeapon(ply, v:GetClass())
		end

	end

end

BLACKLIST.OnExpire = function( ply )

	if !jBlacklist.BLConfig.RefundItems then return end

	if !RemovedWeapons[ply:SteamID()] then return end

	for k,v in pairs(RemovedWeapons[ply:SteamID()]) do
		ply:Give(k)
	end

	RemovedWeapons[ply:SteamID()] = nil

end

BLACKLIST.OnIssued = StripAllWeapons

jBlacklist.AddHook("jBlacklist_InitialPlayerLoaded", "jBlacklist_WeaponsBlacklist_InitialPlayerLoaded", function ( ply )

	if ply:IsBlacklisted(BLACKLIST) then

		StripAllWeapons(ply)

	end

end)

jBlacklist.AddHook("PlayerDeath","jBlacklist_WeaponsBlacklist_PlayerDeath",function( ply )

	RemovedWeapons[ply:SteamID()] = {}

end)

jBlacklist.AddHook("PlayerDisconnected","jBlacklist_WeaponsBlacklist_PlayerDisconnected",function( ply )

	RemovedWeapons[ply:SteamID()] = nil

end)

jBlacklist.AddHook("PlayerCanPickupWeapon","jBlacklist_WeaponsBlacklist",function( ply, wep )

	if ply:IsBlacklisted(BLACKLIST) && !AllowedWeapon(wep:GetClass()) then

		RemovedWeapons[ply:SteamID()] = RemovedWeapons[ply:SteamID()] or {}

		RemovedWeapons[ply:SteamID()][wep:GetClass()] = true

		wep:Remove()

		jBlacklist.ShowBlacklistedPopup( ply, BLACKLIST )

	end

end)
