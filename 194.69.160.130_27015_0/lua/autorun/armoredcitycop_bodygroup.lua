-- oink.industries
-- lua source: lua/autorun/armoredcitycop_bodygroup.lua
local mdl = { "models/gta5/player/armoredcitycop.mdl",
		"models/gta5/armoredcitycoppol.mdl" }	
hook.Add("PlayerSpawnedNPC","RandomBodyGroupArmoredCityCop",function(ply,npc)
	if table.HasValue( mdl, npc:GetModel() )					
		then npc:SetSkin( math.random(0,1) )
			npc:SetBodygroup( 2, math.random(0,1) );
    end
end)
