-- oink.industries
-- lua source: addons/mutiny/lua/autorun/zpiz_load.lua
include("zpiz/sh/zpiz_config.lua")
AddCSLuaFile("zpiz/sh/zpiz_config.lua")

local function zpiz_LoadAllFiles(fdir)
	local files, dirs = file.Find(fdir .. "*", "LUA")

	for _, afile in ipairs(files) do
		if string.match(afile, ".lua") then
			if SERVER then
				AddCSLuaFile(fdir .. afile)
			end

			include(fdir .. afile)
		end
	end

	for _, dir in ipairs(dirs) do
		zpiz_LoadAllFiles(fdir .. dir .. "/")
	end
end

zpiz_LoadAllFiles("zpiz_languages/")
zpiz_LoadAllFiles("zpiz/")

