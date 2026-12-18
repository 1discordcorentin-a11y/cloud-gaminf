-- oink.industries
-- lua source: addons/mutiny/lua/jblacklist/blacklists/sh_darkrp_buyshipment.lua

hook.Add("loadCustomDarkRPItems","jBlacklist_LoadBuyShipmentBlacklist",function( )

	local BLACKLIST = {}

	BLACKLIST.Name = "[DarkRP] Buy Shipment"
	BLACKLIST.Enabled = true

	jBlacklist.RegisterBL(BLACKLIST)

	BLACKLIST.GetDescription = function(  )
		return jBlacklist.LoadedLanguage["BLACKLISTDESC_DarkRPBuyShipment"]
	end

	BLACKLIST.GetBlacklistedPhrase = function()
		return jBlacklist.LoadedLanguage["BLACKLIST_BUYSHIPMENT"]
	end

	jBlacklist.AddHook("canBuyShipment","jBlacklist_LoadBuyShipmentBlacklist",function( ply )

		if !ply.jBlacklist then return false, true end

		if ply:IsBlacklisted(BLACKLIST) then

			jBlacklist.ShowBlacklistedPopup( ply, BLACKLIST )

			return false, true

		end

	end)

end)

