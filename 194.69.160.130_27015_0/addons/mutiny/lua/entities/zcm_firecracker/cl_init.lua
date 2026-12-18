-- oink.industries
-- lua source: addons/mutiny/lua/entities/zcm_firecracker/cl_init.lua
include("shared.lua")

function ENT:Draw()
	self:DrawModel()
end

function ENT:Initialize()
	if not (zcm.f) then return end
	zcm.f.EntList_Add(self)
end

function ENT:DrawTranslucent()
	self:Draw()
end

