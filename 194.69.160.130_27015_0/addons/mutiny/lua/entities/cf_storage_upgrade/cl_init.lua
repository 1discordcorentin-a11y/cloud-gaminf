-- oink.industries
-- lua source: addons/mutiny/lua/entities/cf_storage_upgrade/cl_init.lua
include('shared.lua')
include("entities/cf_cigarette_machine/cf_config.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function ENT:Draw()
	self:DrawModel()

	local dist = EntGetPos(self):Distance( EntGetPos(LocalPlayer()) )
	if(dist)>700 then return end

	local fixedAng = EntGetAngles(self)
	fixedAng:RotateAroundAxis( self:GetRight(), -90 )

	local fixedPos = EntGetPos(self) + self:GetUp()*9 + self:GetRight()*-4 + self:GetForward()*3.7
	cam.Start3D2D(fixedPos, fixedAng, 0.1)
			draw.RoundedBox(4,0,0,170,60, Color(0,0,0,225))
			draw.RoundedBoxEx(4,0,0,170,24, Color(255,255,255,25), true,true,false,false)
			draw.SimpleText( cf.StorageText, "cf_machine_main", 85, 0, Color( 255, 255, 255, 155 ), TEXT_ALIGN_CENTER)
			draw.SimpleText( cf.StorageDescText, "cf_machine_small", 85, 30, Color( 255, 255, 255, 155 ), TEXT_ALIGN_CENTER)
	cam.End3D2D()
end
