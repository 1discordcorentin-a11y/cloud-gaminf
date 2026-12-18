-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_fish_buyer/cl_init.lua
include("shared.lua")

local iconMaterial = Material("icons/fish.png", "noclamp smooth")

function ENT:Draw(flags)
    self:DrawModel(flags)
    if UnifiedNPCOverhead then
        UnifiedNPCOverhead.DrawOverhead(self, "Fishmonger", MutinyNPCIcons.Get("npc_fishbuyer", iconMaterial))
    end
end

