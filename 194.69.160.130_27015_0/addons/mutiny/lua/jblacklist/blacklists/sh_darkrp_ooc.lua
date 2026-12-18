-- oink.industries
-- lua source: addons/mutiny/lua/jblacklist/blacklists/sh_darkrp_ooc.lua
hook.Add("DarkRPFinishedLoading","jBlacklist_LoadOOCBL",function( )

	local BLACKLIST = {}

	BLACKLIST.Name = "OOC"
	BLACKLIST.Enabled = true

	jBlacklist.RegisterBL(BLACKLIST)

	BLACKLIST.GetDescription = function(  )
		return jBlacklist.LoadedLanguage["BLACKLISTDESC_DarkRPOOC"]
	end

	BLACKLIST.GetBlacklistedPhrase = function()
		return jBlacklist.LoadedLanguage["BLACKLIST_OOC"]
	end

	jBlacklist.AddHook("PlayerSay","jBlacklist_OOCBlacklist",function( ply, text )

		if !ply.jBlacklist then return "" end

		text = string.lower(text)

		if ply:IsBlacklisted(BLACKLIST) && (string.Left(text, 2) == "//" or string.Left(text, 4) == "/ooc") then

			jBlacklist.ShowBlacklistedPopup( ply, BLACKLIST )

			return ""
		end

	end)

end)
