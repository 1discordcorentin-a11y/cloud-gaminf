-- oink.industries
-- lua source: addons/mutiny/lua/entities/zgo2_tent/cl_init.lua
include("shared.lua")

function ENT:Initialize()
	if (not zgo2.Tent) then return end
	zgo2.Tent.Initialize(self)
end

function ENT:Draw()
	self:DrawModel()
	if (not zgo2.Tent) then return end
	zgo2.Tent.OnDraw(self)
end

function ENT:Think()
	if (not zgo2.Tent) then return end
	zgo2.Tent.OnThink(self)
end

