-- oink.industries
-- lua source: addons/mutiny/lua/entities/zpiz_customertable/cl_init.lua
include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function ENT:Draw()
	self:DrawModel()
end
function ENT:DrawTranslucent()
	self:Draw()
end

