-- oink.industries
-- lua source: addons/mutiny/lua/entities/cf_roll_paper/cl_init.lua
include('shared.lua')

function ENT:Draw()
	self:DrawModel()
end

function ENT:Think()
	self:SetNextClientThink(CurTime() + 10)
	return true
end
