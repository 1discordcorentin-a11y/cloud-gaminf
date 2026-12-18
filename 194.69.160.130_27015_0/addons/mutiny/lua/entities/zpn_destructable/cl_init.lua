-- oink.industries
-- lua source: addons/mutiny/lua/entities/zpn_destructable/cl_init.lua

include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function ENT:Initialize()
	zclib.EntityTracker.Add(self)
end

function ENT:Think()
	self:SetNextClientThink(CurTime() + 10)
	return true
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw()
	self:DrawModel()
end

