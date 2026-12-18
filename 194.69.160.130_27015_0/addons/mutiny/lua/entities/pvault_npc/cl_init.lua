-- oink.industries
-- lua source: addons/mutiny/lua/entities/pvault_npc/cl_init.lua
include("shared.lua")
local iconMaterial = Material("icons/bank.png")
function ENT:Draw(flags)
	self:DrawModel(flags)
	UnifiedNPCOverhead.DrawOverhead(self, "Corrupt Banker", MutinyNPCIcons.Get("npc_launder", iconMaterial))
end
