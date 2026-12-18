-- oink.industries
-- lua source: addons/mutiny/lua/entities/zrush_npc/cl_init.lua

include("shared.lua")

function ENT:Initialize()
	zrush.FuelBuyer.Initialize(self)
end

function ENT:DrawTranslucent(flags)
	self:Draw(flags)
end

function ENT:Draw(flags)
	self:DrawModel(flags)
	zrush.FuelBuyer.Draw(self)
end


