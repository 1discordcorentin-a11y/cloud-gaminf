-- oink.industries
-- lua source: addons/mutiny/lua/entities/zgo2_crate/cl_init.lua
include("shared.lua")

function ENT:Draw()
	self:DrawModel()

end

function ENT:Initialize()
	if (not zgo2.Crate) then return end
	zgo2.Crate.Initialize(self)
end

function ENT:OnRemove()
	if (not zgo2.Crate) then return end
	zgo2.Crate.OnRemove(self)
end

function ENT:Think()
	if (not zgo2.Crate) then return end
    zgo2.Crate.OnThink(self)
end

