-- oink.industries
-- lua source: lua/autorun/deputy_skingroup.lua
local mdl = { "models/gta5/player/deputy.mdl",
		"models/gta5/deputypol.mdl" }
hook.Add("PlayerSpawnedNPC","RandomBodyGroupDeputy",function(ply,npc)
	if table.HasValue( mdl, npc:GetModel() )					
		then npc:SetSkin( math.random(0,1) );
    end
end)
