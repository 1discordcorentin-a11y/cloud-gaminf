-- oink.industries
-- lua source: addons/mutiny/lua/entities/jc_npc/cl_init.lua
include("shared.lua")
local iconMaterial = Material("icons/gang.png")
function ENT:Draw(flags)
	self:DrawModel(flags)
    UnifiedNPCOverhead.DrawOverhead(self, "Custom Jobs", MutinyNPCIcons.Get("npc_jobs", iconMaterial))
end
