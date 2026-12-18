-- oink.industries
-- lua source: addons/mutiny/lua/entities/deathscreen_npc/cl_init.lua
include("shared.lua")
local iconMaterial = Material("icons/deathcard.png")
function ENT:Draw(flags)
  self:DrawModel(flags)
  UnifiedNPCOverhead.DrawOverhead(self, "Deathcards", MutinyNPCIcons.Get("npc_deathcard", iconMaterial))
end

