-- oink.industries
-- lua source: addons/mutiny/lua/yaws/core/sh_consoleent.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

YAWS.ConsoleEnt = {}
YAWS.ConsoleEnt.IsConsole = true

function YAWS.ConsoleEnt:GetUserGroup()
    return "Console"
end
function YAWS.ConsoleEnt:Name()
    return "Console"
end
function YAWS.ConsoleEnt:SteamID()
    return "STEAM_0:0:0"
end
function YAWS.ConsoleEnt:SteamID64()
    return "0"
end
