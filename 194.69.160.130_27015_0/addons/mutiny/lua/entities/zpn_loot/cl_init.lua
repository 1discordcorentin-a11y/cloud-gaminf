-- oink.industries
-- lua source: addons/mutiny/lua/entities/zpn_loot/cl_init.lua

include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function ENT:Initialize()
	zclib.EntityTracker.Add(self)
	zpn.Loot.Initialize(self)
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw()
	zpn.Loot.OnDraw(self)
end

function ENT:OnRemove()
	zpn.Loot.OnRemove(self)
end


