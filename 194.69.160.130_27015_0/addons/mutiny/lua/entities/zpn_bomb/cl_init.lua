-- oink.industries
-- lua source: addons/mutiny/lua/entities/zpn_bomb/cl_init.lua

include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function ENT:Initialize()
	zclib.EntityTracker.Add(self)

	zclib.Effect.ParticleEffectAttach("zpn_fuse", PATTACH_POINT_FOLLOW, self, 1)
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw()
	self:DrawModel()
end

function ENT:OnRemove()
	if self.StopAndDestroyParticles then self:StopAndDestroyParticles() else self:StopParticles() end
end

