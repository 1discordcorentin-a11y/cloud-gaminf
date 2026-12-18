-- oink.industries
-- lua source: addons/mutiny/lua/entities/zmlab2_dropoff/cl_init.lua
include("shared.lua")

local CurTime = CurTime

function ENT:Initialize()
	if (not zmlab2.Dropoff) then return end
	zmlab2.Dropoff.Initialize(self)
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw()
	if (not zmlab2.Dropoff) then return end
	zmlab2.Dropoff.Draw(self)
end

function ENT:OnRemove()
	if (not zmlab2.Dropoff) then return end
	zmlab2.Dropoff.OnRemove(self)
end

function ENT:Think()
	if (not zmlab2.Dropoff) then return end
	zmlab2.Dropoff.Think(self)
	self:SetNextClientThink(CurTime())
	return true
end

