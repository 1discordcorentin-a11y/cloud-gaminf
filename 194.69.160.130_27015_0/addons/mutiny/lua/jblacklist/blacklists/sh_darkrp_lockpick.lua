-- oink.industries
-- lua source: addons/mutiny/lua/jblacklist/blacklists/sh_darkrp_lockpick.lua

hook.Add("loadCustomDarkRPItems","jBlacklist_LoadLockpickBlacklist",function( )

	local BLACKLIST = {}

	BLACKLIST.Name = "[DarkRP] Lockpick"
	BLACKLIST.Enabled = true

	jBlacklist.RegisterBL(BLACKLIST)

	BLACKLIST.GetDescription = function(  )
		return jBlacklist.LoadedLanguage["BLACKLISTDESC_DarkRPLockpick"]
	end

	BLACKLIST.GetBlacklistedPhrase = function()
		return jBlacklist.LoadedLanguage["BLACKLIST_LOCKPICK"]
	end

	jBlacklist.AddHook("canLockpick","jBlacklist_LoadLockpickBlacklist",function( ply )

		if !ply.jBlacklist then return false end

		if ply:IsBlacklisted(BLACKLIST) then

			jBlacklist.ShowBlacklistedPopup( ply, BLACKLIST )

			return false

		end

	end)

end)
