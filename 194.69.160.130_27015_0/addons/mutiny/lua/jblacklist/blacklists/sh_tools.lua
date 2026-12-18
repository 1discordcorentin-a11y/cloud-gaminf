-- oink.industries
-- lua source: addons/mutiny/lua/jblacklist/blacklists/sh_tools.lua

timer.Simple(3,function(  )

	local DisableBlacklist = false

	for k,v in pairs(jBlacklist.BLConfig.IgnoredTools) do
		jBlacklist.BLConfig.IgnoredTools[k] = string.lower(v)
	end

	local files = file.Find("weapons/gmod_tool/stools/*","LUA")

	for k,v in pairs(files) do

		local tool = string.Left(v,#v - 4)

		if table.HasValue(jBlacklist.BLConfig.IgnoredTools,tool) then continue end

		tool = string.upper(string.Left(tool,1)) .. string.Right(tool,#tool - 1)

		local BLACKLIST = {}

		BLACKLIST.Name = "[TOOL] " .. tool
		BLACKLIST.Enabled = v and !DisableBlacklist

		jBlacklist.RegisterBL(BLACKLIST)

		BLACKLIST.GetDescription = function(  )
			return jBlacklist.LoadedLanguage["BLACKLISTDESC_Tools"]
		end

		BLACKLIST.GetBlacklistedPhrase = function()
			return jBlacklist.LoadedLanguage["BLACKLIST_TOOL"]
		end

	end

	jBlacklist.AddHook("CanTool","jBlacklist_ToolsBlacklist",function( ply, _, tool )

		if !ply.jBlacklist then return false end

		local ToolName = "[TOOL] " .. string.upper(string.Left(tool,1)) .. string.Right(tool,#tool - 1)

		if !jBlacklist.RegistredBlacklists[ToolName] then return end

		if ply:IsBlacklisted(jBlacklist.RegistredBlacklists[ToolName]) then

			jBlacklist.ShowBlacklistedPopup( ply, jBlacklist.RegistredBlacklists[ToolName] )

			return false

		end

	end)

end)


