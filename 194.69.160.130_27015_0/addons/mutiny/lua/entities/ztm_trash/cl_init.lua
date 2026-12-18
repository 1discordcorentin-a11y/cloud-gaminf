-- oink.industries
-- lua source: addons/mutiny/lua/entities/ztm_trash/cl_init.lua
include("shared.lua")

function ENT:Initialize()
	ztm.Trash.Initialize(self)
end

function ENT:Draw()
	self:DrawModel()
	ztm.Trash.Draw(self)
end

function ENT:OnRemove()
	zclib.EntityTracker.Remove(self)
	ztm.Trash.OnRemove(self)
end

