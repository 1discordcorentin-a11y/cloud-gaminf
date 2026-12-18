-- oink.industries
-- lua source: addons/mutiny/lua/entities/zgo2_npc_export/cl_init.lua
include("shared.lua")
local iconMaterial = Material("icons/weed.png")
function ENT:Initialize()
	if not zgo2 then return end
	zgo2.NPC.Initialize(self)
end

function ENT:Draw(flags)
	self:DrawModel(flags)
UnifiedNPCOverhead.DrawOverhead(self, "Drug Exporter", MutinyNPCIcons.Get("npc_export", iconMaterial))
end

