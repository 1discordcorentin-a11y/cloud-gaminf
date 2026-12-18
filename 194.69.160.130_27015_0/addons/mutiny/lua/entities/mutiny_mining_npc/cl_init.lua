-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_mining_npc/cl_init.lua
include( "shared.lua" )

local iconMaterial = Material( "craphead_scripts/mining/gui/skills/extraction.png", "noclamp smooth" )

function ENT:DrawTranslucent()
	self:DrawModel()
	UnifiedNPCOverhead.DrawOverhead(self, "Mining", MutinyNPCIcons.Get("npc_mining", iconMaterial))
end
