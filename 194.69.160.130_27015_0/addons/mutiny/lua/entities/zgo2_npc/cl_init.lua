-- oink.industries
-- lua source: addons/mutiny/lua/entities/zgo2_npc/cl_init.lua
include("shared.lua")
local iconMaterial = Material("icons/weed.png")
function ENT:Initialize()
	zgo2.NPC.Initialize(self)
end

function ENT:Draw(flags)
	self:DrawModel(flags)
UnifiedNPCOverhead.DrawOverhead(self, "Weed Dealer", MutinyNPCIcons.Get("npc_weed", iconMaterial))
end

