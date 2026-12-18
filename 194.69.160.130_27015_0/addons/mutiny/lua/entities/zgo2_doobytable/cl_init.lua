-- oink.industries
-- lua source: addons/mutiny/lua/entities/zgo2_doobytable/cl_init.lua
include("shared.lua")
local CurTime = CurTime

function ENT:Initialize()
	zgo2.DoobyTable.Initialize(self)
end

function ENT:Draw()
	zgo2.DoobyTable.Draw(self)
end

function ENT:Think()
	zgo2.DoobyTable.Think(self)
	self:SetNextClientThink(CurTime())

	return true
end

