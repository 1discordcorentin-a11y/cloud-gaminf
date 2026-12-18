-- oink.industries
-- lua source: addons/mutiny/lua/entities/ztm_leafpile/cl_init.lua
include("shared.lua")

function ENT:Initialize()
	zclib.EntityTracker.Add(self)
end

function ENT:Draw()
	self:DrawModel()
end

