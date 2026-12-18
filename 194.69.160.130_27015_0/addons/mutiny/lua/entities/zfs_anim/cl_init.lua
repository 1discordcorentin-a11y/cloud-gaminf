-- oink.industries
-- lua source: addons/mutiny/lua/entities/zfs_anim/cl_init.lua

include("shared.lua")
local CurTime = CurTime

function ENT:Draw()
	self:DrawModel()
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Think()
	self:SetNextClientThink(CurTime())

	return true
end


