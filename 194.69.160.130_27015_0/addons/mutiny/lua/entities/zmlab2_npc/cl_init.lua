-- oink.industries
-- lua source: addons/mutiny/lua/entities/zmlab2_npc/cl_init.lua
include("shared.lua")
local iconMaterial = Material("icons/meth.png")
function ENT:Initialize()
	zmlab2.NPC.Initialize(self)
end

function ENT:DrawTranslucent(flags)
	self:Draw(flags)
end

function ENT:Draw(flags)
	self:DrawModel(flags)
UnifiedNPCOverhead.DrawOverhead(self, "Meth Buyer", MutinyNPCIcons.Get("npc_meth", iconMaterial))

end

