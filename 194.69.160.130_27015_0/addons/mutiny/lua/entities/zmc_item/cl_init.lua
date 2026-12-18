-- oink.industries
-- lua source: addons/mutiny/lua/entities/zmc_item/cl_init.lua

include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function ENT:Initialize()
	zmc.Item.Initialize(self)
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw()
	self:DrawModel()
	zmc.Item.Draw(self)
end

function ENT:Think()

	zclib.util.LoopedSound(self, "zmc_flys_looped", self:GetIsRotten())

	if zclib.util.InDistance(EntGetPos(self), EntGetPos(LocalPlayer()), zmc.renderdist_ui) then
		if self:GetIsRotten() then
			if self.HasFlys ~= true then
				self.HasFlys = true
				zclib.Effect.ParticleEffectAttach("zmc_flys", PATTACH_POINT_FOLLOW, self, 0)
			end
		else
			if self.HasFlys then
				self:StopParticles()
				self.HasFlys = nil
			end
		end
	else
		if self.HasFlys then
			self:StopParticles()
			self.HasFlys = nil
		end
	end
end

function ENT:OnRemove()
	self:StopParticles()
	self:StopSound("zmc_flys_looped")
end

