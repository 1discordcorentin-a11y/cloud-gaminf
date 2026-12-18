-- oink.industries
-- lua source: addons/mutiny/lua/entities/zmlab2_machine_ventilation/cl_init.lua
include("shared.lua")

function ENT:Initialize()
	if (not zmlab2.Ventilation) then return end
	zmlab2.Ventilation.Initialize(self)
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw()
	self:DrawModel()
	if (not zmlab2.Ventilation) then return end
	zmlab2.Ventilation.Draw(self)
end

function ENT:Think()
	if (not zmlab2.Ventilation) then return end
	zmlab2.Ventilation.OnThink(self)
end

function ENT:OnRemove()
	if (not zmlab2.Ventilation) then return end
	zmlab2.Ventilation.OnRemove(self)
end

