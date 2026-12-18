-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_nadal/cl_init.lua
include("shared.lua")

local iconMaterial = Material("mutiny_reactor/nadal_icon.png", "smooth mips")

function ENT:Draw(flags)
    self:DrawModel(flags)
    if UnifiedNPCOverhead then
        UnifiedNPCOverhead.DrawOverhead(self, "Nuclear Nadal", MutinyNPCIcons.Get("npc_nadal", iconMaterial))
    end
end

