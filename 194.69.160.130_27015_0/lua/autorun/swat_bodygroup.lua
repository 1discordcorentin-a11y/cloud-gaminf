-- oink.industries
-- lua source: lua/autorun/swat_bodygroup.lua
local mdl = { "models/gta5/swatcom.mdl",
		"models/gta5/swatpol.mdl",
		"models/gta5/player/swat.mdl"}
hook.Add("PlayerSpawnedNPC","RandomBodyGroupSWAT",function(ply,npc)
	if table.HasValue( mdl, npc:GetModel() ) 					
		then npc:SetSkin( math.random(0,2) )
			npc:SetBodygroup( 1, math.random(0,1) )
			npc:SetBodygroup( 2, math.random(0,1) );
    end
end)
