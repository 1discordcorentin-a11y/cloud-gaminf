-- oink.industries
-- lua source: addons/mutiny/lua/jblacklist/blacklists/sh_darkrp_buyammo.lua

hook.Add("loadCustomDarkRPItems","jBlacklist_LoadBuyAmmoBlacklist",function( )

	local BLACKLIST = {}

	BLACKLIST.Name = "[DarkRP] Buy Ammo"
	BLACKLIST.Enabled = true

	jBlacklist.RegisterBL(BLACKLIST)

	BLACKLIST.GetDescription = function(  )
		return jBlacklist.LoadedLanguage["BLACKLISTDESC_DarkRPBuyAmmo"]
	end

	BLACKLIST.GetBlacklistedPhrase = function()
		return jBlacklist.LoadedLanguage["BLACKLIST_BUYAMMO"]
	end

	jBlacklist.AddHook("canBuyAmmo","jBlacklist_LoadBuyAmmoBlacklist",function( ply )

		if !ply.jBlacklist then return false, true end

		if ply:IsBlacklisted(BLACKLIST) then

			jBlacklist.ShowBlacklistedPopup( ply, BLACKLIST )

			return false, true

		end

	end)

end)

