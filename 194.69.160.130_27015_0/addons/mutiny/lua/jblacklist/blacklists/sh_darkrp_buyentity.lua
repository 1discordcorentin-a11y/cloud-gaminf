-- oink.industries
-- lua source: addons/mutiny/lua/jblacklist/blacklists/sh_darkrp_buyentity.lua

hook.Add("loadCustomDarkRPItems","jBlacklist_LoadBuyEntityBlacklist",function( )

	local BLACKLIST = {}

	BLACKLIST.Name = "[DarkRP] Buy Entity"
	BLACKLIST.Enabled = true

	jBlacklist.RegisterBL(BLACKLIST)

	BLACKLIST.GetDescription = function(  )
		return jBlacklist.LoadedLanguage["BLACKLISTDESC_DarkRPBuyEntity"]
	end

	BLACKLIST.GetBlacklistedPhrase = function()
		return jBlacklist.LoadedLanguage["BLACKLIST_BUYENTITY"]
	end

	jBlacklist.AddHook("canBuyCustomEntity","jBlacklist_LoadBuyEntityBlacklist",function( ply )

		if !ply.jBlacklist then return false, true end

		if ply:IsBlacklisted(BLACKLIST) then

			jBlacklist.ShowBlacklistedPopup( ply, BLACKLIST )

			return false, true

		end

	end)

end)
