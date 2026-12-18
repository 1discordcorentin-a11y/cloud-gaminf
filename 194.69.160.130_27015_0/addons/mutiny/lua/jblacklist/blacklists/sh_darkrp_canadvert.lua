-- oink.industries
-- lua source: addons/mutiny/lua/jblacklist/blacklists/sh_darkrp_canadvert.lua

hook.Add("loadCustomDarkRPItems","jBlacklist_LoadAdvertBlacklist",function( )

	local BLACKLIST = {}

	BLACKLIST.Name = "[DarkRP] Advert"
	BLACKLIST.Enabled = true

	jBlacklist.RegisterBL(BLACKLIST)

	BLACKLIST.GetDescription = function(  )
		return jBlacklist.LoadedLanguage["BLACKLISTDESC_DarkRPAdvert"]
	end

	BLACKLIST.GetBlacklistedPhrase = function()
		return jBlacklist.LoadedLanguage["BLACKLIST_CANADVERT"]
	end

	jBlacklist.AddHook("canAdvert","jBlacklist_LoadAdvertBlacklist",function( ply )

		if !ply.jBlacklist then return false end

		if ply:IsBlacklisted(BLACKLIST) then

			jBlacklist.ShowBlacklistedPopup( ply, BLACKLIST )

			return false

		end

	end)

	jBlacklist.AddHook("PlayerSay","jBlacklist_AdvertBlacklist",function( ply, text )

		if !ply.jBlacklist then return "" end

		text = string.Left( string.lower(text), 7 )

		if ply:IsBlacklisted(BLACKLIST) && text == "/advert" then

			jBlacklist.ShowBlacklistedPopup( ply, BLACKLIST )

			return ""
		end

	end)

end)

