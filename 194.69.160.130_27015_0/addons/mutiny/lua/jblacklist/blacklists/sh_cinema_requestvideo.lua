-- oink.industries
-- lua source: addons/mutiny/lua/jblacklist/blacklists/sh_cinema_requestvideo.lua

hook.Add("Initialize","jBlacklist_Cinema_AwaitGamemode",function(  )

	if engine.ActiveGamemode() == "cinema" then

		local BLACKLIST = {}

		BLACKLIST.Name = "[Cinema] Request Video"
		BLACKLIST.Enabled = true

		jBlacklist.RegisterBL(BLACKLIST)

		BLACKLIST.GetDescription = function(  )
			return jBlacklist.LoadedLanguage["BLACKLISTDESC_CINEMA_REQUESTVIDEO"]
		end

		BLACKLIST.GetBlacklistedPhrase = function()
			return jBlacklist.LoadedLanguage["BLACKLIST_CINEMA_REQUESTVIDEO"]
		end

		jBlacklist.AddHook("PreVideoQueued","jBlacklist_Cinema_RequestVideoBlacklist",function( Video )

			local ply = Video:GetOwner()

			if !IsValid(ply) then return end

			if !ply.jBlacklist then return false end

			if ply:IsBlacklisted(BLACKLIST) then

				jBlacklist.ShowBlacklistedPopup( ply, BLACKLIST )

				return false

			end

		end)

	end

end)
