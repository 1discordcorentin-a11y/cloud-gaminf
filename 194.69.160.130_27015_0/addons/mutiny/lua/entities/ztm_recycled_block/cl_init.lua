-- oink.industries
-- lua source: addons/mutiny/lua/entities/ztm_recycled_block/cl_init.lua
include("shared.lua")

function ENT:Initialize()
	zclib.EntityTracker.Add(self)
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw()
	self:DrawModel()
end

