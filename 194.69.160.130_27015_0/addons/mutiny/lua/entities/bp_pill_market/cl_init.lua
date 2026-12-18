-- oink.industries
-- lua source: addons/mutiny/lua/entities/bp_pill_market/cl_init.lua
include("shared.lua")
ENT.RenderGroup = RENDERGROUP_BOTH

local titleIcon = Material("blues_pharm/ui/title.png", "smooth")
local iconMaterial = Material("icons/pharmacy.png")

function ENT:Draw(flags)
	self:DrawModel(flags)

UnifiedNPCOverhead.DrawOverhead(self, "Pill Market", MutinyNPCIcons.Get("npc_pills", iconMaterial))
end

function ENT:SetRagdollBones( b )
	self.m_bRagdollSetup = b
end

function ENT:DrawTranslucent(flags)
	self:Draw(flags)
end


