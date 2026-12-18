-- oink.industries
-- lua source: addons/mutiny/lua/entities/zgo2_generator/cl_init.lua
include("shared.lua")

function ENT:Initialize()
	if (not zgo2.Generator) then return end
	zgo2.Generator.Initialize(self)
end

function ENT:Draw()
	self:DrawModel()
	if (not zgo2.Generator) then return end
	zgo2.Generator.OnDraw(self)
end

function ENT:Think()
	if (not zgo2.Generator) then return end
	zgo2.Generator.OnThink(self)
end

function ENT:OnRemove()
	if (not zgo2.Generator) then return end
	zgo2.Generator.OnRemove(self)
end

