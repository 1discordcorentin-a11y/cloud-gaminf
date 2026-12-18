-- oink.industries
-- lua source: lua/autorun/citycop_bodygroup.lua
local mdl = { "models/gta5/player/citycop.mdl",
		"models/gta5/citycoppol.mdl" }	
hook.Add("PlayerSpawnedNPC","RandomBodyGroupCityCop",function(ply,npc)
	if table.HasValue( mdl, npc:GetModel() )					
		then npc:SetSkin( math.random(0,1) )
			npc:SetBodygroup( 2, math.random(0,1) );
    end
end)
