-- oink.industries
-- lua source: addons/mutiny/lua/jblacklist/blacklists/sh_darkrp_buypistol.lua

hook.Add("loadCustomDarkRPItems","jBlacklist_LoadBuyPistolBlacklist",function( )

	local BLACKLIST = {}

	BLACKLIST.Name = "[DarkRP] Buy Pistol"
	BLACKLIST.Enabled = true

	jBlacklist.RegisterBL(BLACKLIST)

	BLACKLIST.GetDescription = function(  )
		return jBlacklist.LoadedLanguage["BLACKLISTDESC_DarkRPBuyPistol"]
	end

	BLACKLIST.GetBlacklistedPhrase = function()
		return jBlacklist.LoadedLanguage["BLACKLIST_BUYPISTOL"]
	end

	jBlacklist.AddHook("canBuyPistol","jBlacklist_LoadBuyPistolBlacklist",function( ply )

		if !ply.jBlacklist then return false, true end

		if ply:IsBlacklisted(BLACKLIST) then

			jBlacklist.ShowBlacklistedPopup( ply, BLACKLIST )

			return false, true

		end

	end)

end)

