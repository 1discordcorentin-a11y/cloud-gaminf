-- oink.industries
-- lua source: addons/mutiny/lua/entities/zpn_partypopper_projectile/cl_init.lua
include("shared.lua")

function ENT:Initialize()
	ParticleEffectAttach(MTY_PARTYPOPPER.Effects.projectile_head, PATTACH_POINT_FOLLOW, self, 0)
end

function ENT:Draw()
	self:DrawModel()
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:OnRemove()
	local pos = self:GetPos()

	self:StopParticles()

	ParticleEffect(MTY_PARTYPOPPER.Effects.projectile_explosion, pos, self:GetAngles())
	sound.Play(MTY_PARTYPOPPER.Sounds.explosion, pos, 90, 100, 0.5)
end

