-- oink.industries
-- lua source: addons/mutiny/lua/jblacklist/blacklists/sh_darkrp_jobs.lua

local function loadModule(  )

	local Jobs = {}

	for k,v in pairs(RPExtraTeams) do

		local BLACKLIST = {}

		BLACKLIST.Name = "[TEAM] " .. v.name
		BLACKLIST.Enabled = true

		jBlacklist.RegisterBL(BLACKLIST)
		Jobs[k] = BLACKLIST

		BLACKLIST.GetDescription = function(  )
			return jBlacklist.LoadedLanguage["BLACKLISTDESC_DarkRPJobs"]
		end

		BLACKLIST.GetBlacklistedPhrase = function()
			return jBlacklist.LoadedLanguage["BLACKLIST_TEAM"]
		end

		BLACKLIST.OnIssued = function( ply )
			if ply:Team() == k then
				ply:changeTeam(GAMEMODE.DefaultTeam, true)
			end
		end

	end

	jBlacklist.AddHook("playerCanChangeTeam","jBlacklist_TEAMBLACKLIST",function( ply, index )

		if !ply.jBlacklist then return false end

		if !Jobs[index] then return end

		if ply:IsBlacklisted(Jobs[index]) then

			jBlacklist.ShowBlacklistedPopup( ply, Jobs[index] )

			return false

		end

	end)

end

timer.Simple(0,function (  )

	if ezJobs then

		hook.Add("ezJobsLoaded","jBlacklist_LoadDarkRPJobs_EzJobs",function(  )

			timer.Simple(1,function(  )
				loadModule()
			end)

		end)

	elseif DCONFIG then

		hook.Add("DConfigDataLoaded","jBlacklist_LoadDarkRPJobs_DConfig",function (  )

			timer.Simple(1,function(  )
				loadModule()
			end)

		end)

	else

		if DarkRP and DarkRP.disabledDefaults then
			loadModule()
		else
			hook.Add("loadCustomDarkRPItems","jBlacklist_LoadDarkRPJobs",function(  )
				loadModule()
			end)
		end

	end

end)
