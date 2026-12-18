-- oink.industries
-- lua source: addons/mutiny/lua/entities/cocaine_drugs_buyer/cl_init.lua
include("shared.lua")

local vector_up = Vector(0, 0, 2.2)
local icon = Material("craphead_scripts/the_cocaine_factory/icon_cocaine.png")

local function headPos(self)
	local bone = self:LookupBone("ValveBiped.Bip01_Head1")
	local bp = bone and self:GetBonePosition(bone)
	return (bp or self:GetPos()) + vector_up
end

function ENT:Initialize()
	self.m_bInitialized = true

	local glasses = ents.CreateClientProp()
	glasses:SetModel("models/craphead_scripts/the_cocaine_factory/utility/sunglasses.mdl")
	glasses:SetPos(headPos(self))
	glasses:SetAngles(self:GetAttachment(1) and self:GetAttachment(1).Ang or self:GetAngles())
	glasses:Spawn()
	glasses:SetMoveType(MOVETYPE_NONE)
	glasses:SetSolid(SOLID_VPHYSICS)
	self.LocalSunglasses = glasses
end

function ENT:Think()
	if not self.m_bInitialized then self:Initialize() end

	if IsValid(self.LocalSunglasses) then
		self.LocalSunglasses:SetPos(headPos(self))
		local at = self:GetAttachment(1)
		if at then self.LocalSunglasses:SetAngles(at.Ang) end
	end
end

function ENT:OnRemove()
	if IsValid(self.LocalSunglasses) then self.LocalSunglasses:Remove() end
end

function ENT:Draw(flags)
	self:DrawModel(flags)
	if not (MCocaine and MCocaine.Config) then return end
	UnifiedNPCOverhead.DrawOverhead(self, MCocaine.Config.NPCDisplayName, MutinyNPCIcons.Get("npc_tyrone", icon))
end

function ENT:DrawTranslucent(flags)
	self:Draw(flags)
end

