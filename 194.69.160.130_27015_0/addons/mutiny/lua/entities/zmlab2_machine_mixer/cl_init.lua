-- oink.industries
-- lua source: addons/mutiny/lua/entities/zmlab2_machine_mixer/cl_init.lua
include("shared.lua")

function ENT:Initialize()
	if (not zmlab2.Mixer) then return end
	zmlab2.Mixer.Initialize(self)
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw()
	self:DrawModel()
	if (not zmlab2.Mixer) then return end
	zmlab2.Mixer.Draw(self)
end

function ENT:Think()
	if (not zmlab2.Mixer) then return end
	zmlab2.Mixer.Think(self)
end

function ENT:OnRemove()
	if (not zmlab2.Mixer) then return end
	zmlab2.Mixer.OnRemove(self)
end

