-- oink.industries
-- lua source: addons/mutiny/lua/entities/zyb_sugar/cl_init.lua
include("shared.lua")

function ENT:Draw()
	self:DrawModel()
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:OnRemove()
	self:StopParticlesNamed("yb_sugar")
end

