-- oink.industries
-- lua source: addons/mutiny/lua/entities/zgo2_clipper/cl_init.lua
include("shared.lua")
local CurTime = CurTime

function ENT:Initialize()
	if (not zgo2.Clipper) then return end
	zgo2.Clipper.Initialize(self)
end

function ENT:Draw()
	self:DrawModel()
	if (not zgo2.Clipper) then return end
	zgo2.Clipper.OnDraw(self)
end

function ENT:Think()
	if (not zgo2.Clipper) then return end
	zgo2.Clipper.OnThink(self)
	self:SetNextClientThink(CurTime())
	return true
end

function ENT:OnRemove()
	if (not zgo2.Clipper) then return end
	zgo2.Clipper.OnRemove(self)
end

