-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_henri/cl_init.lua
include("shared.lua")

local iconMaterial = Material("winemaking_system/grapes.png", "smooth mips")

function ENT:Draw(flags)
    self:DrawModel(flags)
    if UnifiedNPCOverhead then
        UnifiedNPCOverhead.DrawOverhead(self, "Henri Duval", MutinyNPCIcons.Get("npc_henri", iconMaterial))
    end
end

