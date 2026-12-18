-- oink.industries
-- lua source: addons/mutiny/lua/autorun/party.lua

PARTY = PARTY or {}

if SERVER then
	AddCSLuaFile( "mutiny_world/party/sh_resources.lua" )
	AddCSLuaFile( "mutiny_world/party/sh_init.lua" )
end

include( "mutiny_world/party/sh_resources.lua" )
include( "mutiny_world/party/sh_init.lua" )
