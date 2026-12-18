-- oink.industries
-- lua source: addons/mutiny/lua/entities/zmlab2_table/cl_init.lua
include("shared.lua")

function ENT:Initialize()
	if (not zmlab2.Table) then return end
	zmlab2.Table.Initialize(self)
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw()
	self:DrawModel()
	if (not zmlab2.Table) then return end
	zmlab2.Table.Draw(self)
end

function ENT:Think()
	if (not zmlab2.Table) then return end
	zmlab2.Table.Think(self)
	self:SetNextClientThink(CurTime())

	return true
end

function ENT:OnRemove()
	if (not zmlab2.Table) then return end
	zmlab2.Table.OnRemove(self)
end

