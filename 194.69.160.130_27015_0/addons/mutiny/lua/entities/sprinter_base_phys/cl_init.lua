-- oink.industries
-- lua source: addons/mutiny/lua/entities/sprinter_base_phys/cl_init.lua
include("shared.lua")

function ENT:Initialize()
	self:SetCollisionGroup(COLLISION_GROUP_IN_VEHICLE)
	self:DrawShadow(false)
end

function ENT:Draw()
end
