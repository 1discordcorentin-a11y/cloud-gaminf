-- oink.industries
-- lua source: addons/mutiny/lua/entities/zfs_fruitbox/cl_init.lua

include("shared.lua")

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw()
	self:DrawModel()
	zfs.Fruitbox.Draw(self)
end


