-- oink.industries
-- lua source: addons/mutiny/lua/entities/cf_export_van/cl_init.lua
include('shared.lua')

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

local cacheColor = Color(0,0,0,225)
local cacheColor2 = Color(255,255,255,10)
local cacheColor3 = Color( 255, 255, 255, 155 )
local DRAW_DIST_SQR = 1200 * 1200

local function DrawInfo(ent)
	local price = ent:GetNW2Int("cf_price", cf.sellPrice)
	if ent.sellingPrice ~= price or not ent.cf_descText then
		ent.sellingPrice = price
		ent.cf_descText = cf.VanDescText1..price..cf.CurrencyText..cf.VanDescText2
	end
	draw.RoundedBox(4,0,0,200,58, cacheColor)
	draw.RoundedBoxEx(4,0,0,200,24, cacheColor2, true,true,false,false)
	draw.SimpleText( cf.VanText, "cf_machine_main", 100, 0, cacheColor3, TEXT_ALIGN_CENTER)
	draw.SimpleText( ent.cf_descText, "cf_machine_small", 100, 30, cacheColor3, TEXT_ALIGN_CENTER)
end

function ENT:Draw()
	self:DrawModel()

	local lp = LocalPlayer()
	if not IsValid(lp) or VecDistToSqr(EntGetPos(self), EntGetPos(lp)) > DRAW_DIST_SQR then return end

	local fixedAng = EntGetAngles(self)
	fixedAng:RotateAroundAxis( self:GetRight(), -90 )
	fixedAng:RotateAroundAxis( self:GetForward(), 90 )

	local fixedPos = EntGetPos(self) + self:GetUp()*60 + self:GetRight()*20 + self:GetForward()*46
	cam.Start3D2D(fixedPos, fixedAng, 0.26)
		DrawInfo(self)
	cam.End3D2D()

	local fixedAng = EntGetAngles(self)
	fixedAng:RotateAroundAxis( self:GetRight(), 90 )
	fixedAng:RotateAroundAxis( self:GetForward(), 90 )

	local fixedPos = EntGetPos(self) + self:GetUp()*60 + self:GetRight()*-32 + self:GetForward()*-46
	cam.Start3D2D(fixedPos, fixedAng, 0.26)
		DrawInfo(self)
	cam.End3D2D()
end
