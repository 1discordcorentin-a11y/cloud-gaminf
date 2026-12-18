-- oink.industries
-- lua source: addons/mutiny/lua/entities/zgo2_packer/cl_init.lua
include("shared.lua")
local CurTime = CurTime

function ENT:Initialize()
	if (not zgo2.Packer) then return end
	zgo2.Packer.Initialize(self)
end

function ENT:Draw()
	self:DrawModel()
	if (not zgo2.Packer) then return end
	zgo2.Packer.OnDraw(self)
end

function ENT:Think()
	if (not zgo2.Packer) then return end
	zgo2.Packer.OnThink(self)
	self:SetNextClientThink(CurTime())
	return true
end

function ENT:OnRemove()
	if (not zgo2.Packer) then return end
	zgo2.Packer.OnRemove(self)
end

