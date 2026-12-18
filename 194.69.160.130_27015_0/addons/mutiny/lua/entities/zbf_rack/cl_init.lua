-- oink.industries
-- lua source: addons/mutiny/lua/entities/zbf_rack/cl_init.lua
include("shared.lua")

function ENT:Draw()
	self:DrawModel()
end

function ENT:Think()
	self:SetNextClientThink(CurTime() + 10)
	return true
end

