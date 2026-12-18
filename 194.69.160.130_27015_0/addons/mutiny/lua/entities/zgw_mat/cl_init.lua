-- oink.industries
-- lua source: addons/mutiny/lua/entities/zgw_mat/cl_init.lua
include("shared.lua")

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw()
	self:DrawModel()
	zgw.RubberMat.Draw(self)
end

