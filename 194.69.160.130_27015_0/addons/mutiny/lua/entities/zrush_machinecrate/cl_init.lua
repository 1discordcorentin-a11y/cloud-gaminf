-- oink.industries
-- lua source: addons/mutiny/lua/entities/zrush_machinecrate/cl_init.lua

include("shared.lua")

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw()
	self:DrawModel()
	zrush.Machinecrate.Draw(self)
end


