-- oink.industries
-- lua source: addons/mutiny/lua/autorun/sh_medic_npc_main.lua

AddCSLuaFile( "medic_npc/sh_config.lua" );
AddCSLuaFile( "medic_npc/cl_medic_menu.lua" );
AddCSLuaFile( "medic_npc/cl_dnumslider.lua" );

include( "medic_npc/sh_config.lua" );

if CLIENT then
	include( "medic_npc/cl_medic_menu.lua" );
	include( "medic_npc/cl_dnumslider.lua" );
end;

if SERVER then
	include( "medic_npc/sv_purchasing.lua" );
	include( "medic_npc/sv_saving.lua" );
end;

