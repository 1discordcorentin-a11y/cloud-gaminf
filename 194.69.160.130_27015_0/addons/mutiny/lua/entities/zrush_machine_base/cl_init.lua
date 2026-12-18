-- oink.industries
-- lua source: addons/mutiny/lua/entities/zrush_machine_base/cl_init.lua

include("shared.lua")

function ENT:Draw()
	self:DrawModel()
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:UpdatePitch()
	local maxSpeed = zrush.config.Machine[self.MachineID].Speed * 2
	local current_Speed = zrush.config.Machine[self.MachineID].Speed * (1 + self:GetSpeedBoost())
	self.SoundPitch = math.Clamp((140 / maxSpeed) * current_Speed, 0, 140)
end

function ENT:UpdateSoundInfo()
	self:UpdatePitch()
	self.UpdateSound = true
end


