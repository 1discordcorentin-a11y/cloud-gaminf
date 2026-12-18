-- oink.industries
-- lua source: addons/mutiny/lua/entities/zcm_blackpowder/cl_init.lua
include("shared.lua")

function ENT:Draw()
	self:DrawModel()
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Initialize()
	zcm.f.EntList_Add(self)
end

