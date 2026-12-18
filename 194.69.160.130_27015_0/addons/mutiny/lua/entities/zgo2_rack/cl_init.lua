-- oink.industries
-- lua source: addons/mutiny/lua/entities/zgo2_rack/cl_init.lua
include("shared.lua")

function ENT:Initialize()

end

function ENT:Think()
	self:SetNextClientThink(CurTime() + 10)
	return true
end

function ENT:Draw()
	self:DrawModel()

end

function ENT:OnRemove()

end

