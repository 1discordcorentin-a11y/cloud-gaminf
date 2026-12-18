-- oink.industries
-- lua source: addons/mutiny/lua/entities/ztm_trashbag/cl_init.lua
include("shared.lua")

function ENT:Initialize()
	ztm.Trashbag.Initialize(self)
end

function ENT:Draw()
	self:DrawModel()
	ztm.Trashbag.Draw(self)
end

function ENT:OnRemove()
	zclib.EntityTracker.Remove(self)
	ztm.Trashbag.OnRemove(self)
end

