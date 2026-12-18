-- oink.industries
-- lua source: addons/mutiny/lua/entities/zfs_smoothie/cl_init.lua

include("shared.lua")

function ENT:Draw()
	self:DrawModel()
end

function ENT:DrawTranslucent()
	self:Draw()
end


