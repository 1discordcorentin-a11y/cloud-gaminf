-- oink.industries
-- lua source: addons/mutiny/lua/jblacklist/blacklists/sh_wire.lua

local BLACKLIST = {}

BLACKLIST.Name = "Wiremod"
BLACKLIST.Enabled = true

jBlacklist.RegisterBL(BLACKLIST)

BLACKLIST.GetDescription = function(  )
	return jBlacklist.LoadedLanguage["BLACKLISTDESC_WireMod"]
end

BLACKLIST.GetBlacklistedPhrase = function()
	return jBlacklist.LoadedLanguage["BLACKLIST_WIREMOD"]
end

jBlacklist.AddHook("CanTool","jBlacklist_WiremodBlacklist",function( ply, _, tool )

	if !ply.jBlacklist then return false end

	if ply:IsBlacklisted(BLACKLIST) && string.Left(tool, 5) == "wire_" then

		jBlacklist.ShowBlacklistedPopup( ply, BLACKLIST )

		return false

	end

end)

