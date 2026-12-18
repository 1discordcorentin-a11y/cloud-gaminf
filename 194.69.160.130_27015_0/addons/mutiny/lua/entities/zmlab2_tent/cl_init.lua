-- oink.industries
-- lua source: addons/mutiny/lua/entities/zmlab2_tent/cl_init.lua
include("shared.lua")

function ENT:Initialize()
	if (not zmlab2.Tent) then return end
	zmlab2.Tent.Initialize(self)
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw()
	self:DrawModel()
	if (not zmlab2.Tent) then return end
	zmlab2.Tent.Draw(self)
end

function ENT:Think()
	self:SetNextClientThink(CurTime())
	if (not zmlab2.Tent) then return end
	zmlab2.Tent.OnThink(self)

	return true
end

function ENT:OnRemove()
	if (not zmlab2.Tent) then return end
	zmlab2.Tent.OnRemove(self)
end

