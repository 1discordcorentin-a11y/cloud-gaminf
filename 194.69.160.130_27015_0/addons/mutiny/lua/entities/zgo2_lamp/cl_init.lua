-- oink.industries
-- lua source: addons/mutiny/lua/entities/zgo2_lamp/cl_init.lua
include("shared.lua")

function ENT:Initialize()
	if (not zgo2.Lamp) then return end
	zgo2.Lamp.Initialize(self)
end

function ENT:Draw()
	self:DrawModel()
	if (not zgo2.Lamp) then return end
	zgo2.Lamp.OnDraw(self)
end

function ENT:Think()
	if (not zgo2.Lamp) then return end
	zgo2.Lamp.OnThink(self)
end

function ENT:OnRemove()
	if (not zgo2.Lamp) then return end
	zgo2.Lamp.OnRemove(self)
end

