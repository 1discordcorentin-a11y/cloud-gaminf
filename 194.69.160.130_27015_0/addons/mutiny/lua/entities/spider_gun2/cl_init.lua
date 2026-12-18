-- oink.industries
-- lua source: addons/mutiny/lua/entities/spider_gun2/cl_init.lua
include("shared.lua")

ENT.RenderGroup = RENDERGROUP_OPAQUE

function ENT:Draw()
	self.Entity:DrawModel()
end
