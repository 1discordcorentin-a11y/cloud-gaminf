-- oink.industries
-- lua source: addons/mutiny/lua/entities/zpn_fireball/cl_init.lua

include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function ENT:Initialize()
	zclib.Effect.ParticleEffectAttach(zpn.Theme.Projectile.fly_effect, PATTACH_POINT_FOLLOW, self, 0)
	self:EmitSound("zpn_projectile_fly")
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw()

end

function ENT:OnRemove()
	if self.StopAndDestroyParticles then self:StopAndDestroyParticles() else self:StopParticles() end
	self:StopSound("zpn_projectile_fly")
	if not zpn.Boss.FX.NearLocal(EntGetPos(self), 3500) then return end
	local owner = self:GetOwner()
	local boss = IsValid(owner) and owner:GetClass() == "zpn_boss" and owner or nil
	zpn.Boss.FX.Burst(zpn.Theme.Projectile.explo_effect, EntGetPos(self), self:GetAngles(), boss)
	sound.Play(zpn.Sounds[zpn.Theme.Projectile.explo_sound], EntGetPos(self), 75, 100, 0.5)
end

