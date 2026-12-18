-- oink.industries
-- lua source: addons/mutiny/lua/entities/zmlab2_item_frezzertray/cl_init.lua
include("shared.lua")

function ENT:Initialize()
	if (not zmlab2.FrezzerTray) then return end
	zmlab2.FrezzerTray.Initialize(self)
end

function ENT:Think()
	self:SetNextClientThink(CurTime() + 10)
	return true
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw()
	self:DrawModel()
	if (not zmlab2.FrezzerTray) then return end
	zmlab2.FrezzerTray.Draw(self)
end

