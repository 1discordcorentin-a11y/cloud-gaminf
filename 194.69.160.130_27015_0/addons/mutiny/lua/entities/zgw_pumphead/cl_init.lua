-- oink.industries
-- lua source: addons/mutiny/lua/entities/zgw_pumphead/cl_init.lua
include("shared.lua")

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw()
	self:DrawModel()
end

