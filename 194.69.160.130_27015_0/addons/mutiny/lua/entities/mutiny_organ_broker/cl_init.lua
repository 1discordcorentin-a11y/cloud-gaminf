-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_organ_broker/cl_init.lua
include("shared.lua")

local iconMaterial = Material("icons/medic.png")

function ENT:Draw(flags)
    self:DrawModel(flags)
    if UnifiedNPCOverhead then
        UnifiedNPCOverhead.DrawOverhead(self, "Organ Broker", MutinyNPCIcons.Get("npc_organbroker", iconMaterial))
    end
end

