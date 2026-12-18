-- oink.industries
-- lua source: addons/mutiny/lua/chifumas/init.lua
if CHIFUMAS_LOADED then return end

chifumas = {}
chifumas.config = {}
chifumas.config.Languages = {}

local function IncludeFile(file)

	if SERVER then
		AddCSLuaFile(file)
	end

	if CLIENT then
		include(file)
	end

end

include("config.lua")

if SERVER then

	AddCSLuaFile("config.lua")

end

IncludeFile("language/english.lua")

IncludeFile("core/other.lua")

if SERVER then
	util.AddNetworkString("MutinyEvent.Show")
end
IncludeFile("core/mutiny_event.lua")

if chifumas.config.HUD_Enable then

	IncludeFile("core/hud.lua")

end

if chifumas.config.Agenda_Enable then

	IncludeFile("core/agenda.lua")

end

if chifumas.config.Vote_Enable then

	IncludeFile("core/vote.lua")

end

if chifumas.config.Ammo_Enable then

	IncludeFile("core/ammo.lua")

end

if chifumas.config.Voice_Enable then

	IncludeFile("core/voice.lua")

end

if chifumas.config.Notifications_Enable then

	IncludeFile("core/notifications.lua")

end

if chifumas.config.Doors_Enable then

	IncludeFile("core/doors.lua")

end

if chifumas.config.Overhead_Enable then

	IncludeFile("core/overhead.lua")

end

if chifumas.config.Entities_Enable then

	IncludeFile("core/entities.lua")

end
IncludeFile("core/dooroptions.lua")
IncludeFile("core/tipjar.lua")

for k, v in SortedPairs(file.Find("chifumas/modules/*", "LUA")) do

	if chifumas.config.Modules[string.Replace(v, ".lua", "")] then
		IncludeFile("modules/" .. v)
	end

end

if SERVER then

	resource.AddWorkshop("2363801664")

end

CHIFUMAS_LOADED = true
