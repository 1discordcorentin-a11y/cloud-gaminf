-- oink.industries
-- lua source: addons/mutiny/lua/autorun/z_easyskins_setup.lua
local function findFiles(searchQuota, searchPath, foundTbl)
	foundTbl = foundTbl or {}
	searchPath = searchPath or "z_easyskins"

	local files, dirs = file.Find(searchPath .. "/*", "LUA")

	for i = 1, #dirs do
		findFiles(searchQuota, searchPath .. "/" .. dirs[i], foundTbl)
	end

	for i = 1, #files do
		local f = files[i]
		for ii = 1, #searchQuota do
			if string.StartWith(f, searchQuota[ii]) then
				table.insert(foundTbl, searchPath .. "/" .. f)
				break
			end
		end
	end

	return foundTbl
end

local searchQuota = {}
searchQuota.settings = {"settings"}
searchQuota.cl = {"sh_", "cl_", "p_"}
searchQuota.sv = {"sh_", "sv_"}

local settingFile = findFiles(searchQuota.settings)[1]
local clFiles = findFiles(searchQuota.cl)
local svFiles = findFiles(searchQuota.sv)

SH_EASYSKINS = {}

include(settingFile)

if CLIENT then
	CL_EASYSKINS = {}

	for _, clFile in pairs(clFiles) do
		include(clFile)
	end
end

if SERVER then
	resource.AddWorkshop(2241903438)

	AddCSLuaFile(settingFile)

	for _, clFile in pairs(clFiles) do
		AddCSLuaFile(clFile)
	end

	SV_EASYSKINS = {}

	for _, svFile in pairs(svFiles) do
		include(svFile)
	end
end

