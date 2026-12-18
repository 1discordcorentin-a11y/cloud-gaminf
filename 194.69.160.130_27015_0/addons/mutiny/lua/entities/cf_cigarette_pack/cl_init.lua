-- oink.industries
-- lua source: addons/mutiny/lua/entities/cf_cigarette_pack/cl_init.lua
include('shared.lua')

function ENT:Draw()
	self:DrawModel()
end

function ENT:Think()
	self:SetNextClientThink(CurTime() + 10)
	return true
end
