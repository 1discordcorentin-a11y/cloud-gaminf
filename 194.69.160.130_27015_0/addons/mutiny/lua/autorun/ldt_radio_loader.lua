-- oink.industries
-- lua source: addons/mutiny/lua/autorun/ldt_radio_loader.lua
local function AddFile(strPath,Include)
	local files, folders = file.Find(strPath.."*","LUA")

	for k,v in ipairs(files or {}) do
		if Include then
			include(strPath..v)
		else
			AddCSLuaFile(strPath..v)
		end
	end

	for k,v in ipairs(folders or {}) do
		AddFile(strPath..v.."/",Include)
	end
end

local function LoadFiles()
	if SERVER then
		AddCSLuaFile("ldt_radio/sh_config.lua")
		include("ldt_radio/sh_config.lua")

		AddFile("ldt_radio/shared/",true)
		AddFile("ldt_radio/shared/",false)

		AddFile("ldt_radio/server/",true)

		AddFile("ldt_radio/client/",false)

	elseif CLIENT then
		include("ldt_radio/sh_config.lua")

		AddFile("ldt_radio/shared/",true)
		AddFile("ldt_radio/client/",true)
	end
end

LoadFiles()
