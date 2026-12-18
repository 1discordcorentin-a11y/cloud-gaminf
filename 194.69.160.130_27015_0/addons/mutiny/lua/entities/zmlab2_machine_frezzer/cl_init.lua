-- oink.industries
-- lua source: addons/mutiny/lua/entities/zmlab2_machine_frezzer/cl_init.lua
include("shared.lua")

function ENT:Initialize()
	if (not zmlab2.Frezzer) then return end
	zmlab2.Frezzer.Initialize(self)
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw()
	self:DrawModel()
	if (not zmlab2.Frezzer) then return end
	zmlab2.Frezzer.Draw(self)
end

function ENT:Think()
	if (not zmlab2.Frezzer) then return end
    zmlab2.Frezzer.Think(self)
	self:SetNextClientThink(CurTime())
	return true
end

function ENT:OnRemove()
	if (not zmlab2.Frezzer) then return end
    zmlab2.Frezzer.OnRemove(self)
end

