-- oink.industries
-- lua source: addons/mutiny/lua/entities/zgw_bucket/cl_init.lua
include("shared.lua")

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw()
	self:DrawModel()
	zgw.Bucket.Draw(self)
end

