-- oink.industries
-- lua source: addons/mutiny/lua/entities/hotel_manager/cl_init.lua
include("shared.lua")
local iconMaterial = Material("icons/hotel.png")

function ENT:Draw(flags)
    self:DrawModel(flags)
    UnifiedNPCOverhead.DrawOverhead(self, "Hotel Manager", MutinyNPCIcons.Get("npc_hotel", iconMaterial))
end
