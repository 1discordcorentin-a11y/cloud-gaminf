-- oink.industries
-- lua source: addons/mutiny/lua/entities/zgo2_watertank/cl_init.lua
include("shared.lua")

function ENT:Initialize()
	if (not zgo2.Watertank) then return end
	zgo2.Watertank.Initialize(self)
end

function ENT:Draw()
	self:DrawModel()
	if (not zgo2.Watertank) then return end
	zgo2.Watertank.OnDraw(self)
end

function ENT:Think()
	if (not zgo2.Watertank) then return end
	zgo2.Watertank.OnThink(self)
end

