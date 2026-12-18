-- oink.industries
-- lua source: addons/mutiny/lua/autorun/title_store_init.lua
TitleStore = {}
TitleStore.Config = {}
TitleStore.Core = {}
TitleStore.Core.EzSQL = {}
TitleStore.Core.Translation = {}

TitleStore.Core.spamCooldowns = {}
TitleStore.Core.spamInterval = .1

function TitleStore.Core.spamCheck(pl, name)
    if TitleStore.Core.spamCooldowns[pl:SteamID()] then
        if TitleStore.Core.spamCooldowns[pl:SteamID()][name] then
            if TitleStore.Core.spamCooldowns[pl:SteamID()][name] > CurTime() then
                return false
            else
                TitleStore.Core.spamCooldowns[pl:SteamID()][name] = CurTime() + TitleStore.Core.spamInterval
                return true
            end
        else
            TitleStore.Core.spamCooldowns[pl:SteamID()][name] = CurTime() + TitleStore.Core.spamInterval
            return true
        end
    else
        TitleStore.Core.spamCooldowns[pl:SteamID()] = {}
        TitleStore.Core.spamCooldowns[pl:SteamID()][name] = CurTime() + TitleStore.Core.spamInterval

        return true
    end
end

local path = "titlestore_core/"
AddCSLuaFile("titlestore_core/config/sh_config.lua")
include("titlestore_core/config/sh_config.lua")

AddCSLuaFile("titlestore_core/dermas/sh_core.lua")
include("titlestore_core/dermas/sh_core.lua")

if SERVER then
	local files, folders = file.Find(path .. "*", "LUA")

	for _, folder in SortedPairs(folders, true) do
		print("Loading folder:", folder)
		for b, File in SortedPairs(file.Find(path .. folder .. "/sh_*.lua", "LUA"), true) do
			print("Loading file:", File)
			AddCSLuaFile(path .. folder .. "/" .. File)
			include(path .. folder .. "/" .. File)
		end

		for b, File in SortedPairs(file.Find(path .. folder .. "/sv_*.lua", "LUA"), true) do
			print("Loading file:", File)
			include(path .. folder .. "/" .. File)
		end

		for b, File in SortedPairs(file.Find(path .. folder .. "/cl_*.lua", "LUA"), true) do
			print("Loading file:", File)
			AddCSLuaFile(path .. folder .. "/" .. File)
		end
	end
end

if CLIENT then
	local files, folders = file.Find(path .. "*", "LUA")

	for _, folder in SortedPairs(folders, true) do
		print("Loading folder:", folder)
		for b, File in SortedPairs(file.Find(path .. folder .. "/sh_*.lua", "LUA"), true) do
			print("Loading file:", File)
			include(path .. folder .. "/" .. File)
		end

		for b, File in SortedPairs(file.Find(path .. folder .. "/cl_*.lua", "LUA"), true) do
			print("Loading file:", File)
			include(path .. folder .. "/" .. File)
		end
	end
end

print("Loaded Titlestore V2")


