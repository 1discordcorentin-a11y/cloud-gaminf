-- oink.industries
-- lua source: addons/mutiny/lua/entities/zcm_paperroll/cl_init.lua
include("shared.lua")

function ENT:Draw()
	self:DrawModel()
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Initialize()
	if not zcm then return end
    zcm.f.EntList_Add(self)
end

