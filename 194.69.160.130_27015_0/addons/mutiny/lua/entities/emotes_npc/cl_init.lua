-- oink.industries
-- lua source: addons/mutiny/lua/entities/emotes_npc/cl_init.lua
include("shared.lua")

local iconMaterial = Material("icons/emotes.png")

function ENT:Draw(flags)
	self:DrawModel(flags)
	UnifiedNPCOverhead.DrawOverhead(self, "Emotes", MutinyNPCIcons.Get("npc_emotes", iconMaterial))
end

