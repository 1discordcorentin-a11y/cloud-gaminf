-- oink.industries
-- lua source: addons/mutiny/lua/entities/pvault_moneybag/cl_init.lua
include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local PlyMeta = FindMetaTable("Player")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local EntEyeAngles = EntMeta.EyeAngles
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function ENT:Draw()
	self:DrawModel()
end

function ENT:DrawTranslucent()
	if EntGetPos(LocalPlayer()):Distance( EntGetPos(self) ) > 500 then return end

	local Pos = EntGetPos(self)
    local Ang = EntEyeAngles(LocalPlayer())
	Ang:RotateAroundAxis( Ang:Forward(), 90 )
	Ang:RotateAroundAxis( Ang:Right(), 90 )

	local centerx, centery = 0, -220

	cam.Start3D2D(Pos, Ang, 0.07)
		draw.SimpleText(DarkRP.formatMoney(self:GetValue()), "_pvault70", centerx, centery, Color(255,255,255), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
	cam.End3D2D()
end

