-- oink.industries
-- lua source: addons/mutiny/lua/entities/zgo2_dryline/cl_init.lua
include("shared.lua")

function ENT:Initialize()
	if (not zgo2.Dryline) then return end
	zgo2.Dryline.Initialize(self)
end

function ENT:Draw()
	self:DrawModel()
end

function ENT:Think()
	if (not zgo2.Dryline) then return end
	zgo2.Dryline.OnThink(self)
end

function ENT:OnRemove()
	if (not zgo2.Dryline) then return end
	zgo2.Dryline.OnRemove(self)
end

