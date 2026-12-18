-- oink.industries
-- lua source: addons/mutiny/lua/entities/cf_delievery_box/cl_init.lua
include('shared.lua')
include('entities/cf_cigarette_machine/cf_config.lua')

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function ENT:Think()
	self:SetNextClientThink(CurTime() + 10)
	return true
end

function ENT:Draw()
	self:DrawModel()

	local dist = EntGetPos(self):Distance( EntGetPos(LocalPlayer()) )
	if(dist)>700 then return end

	local fixedAng = EntGetAngles(self)
	fixedAng:RotateAroundAxis( self:GetUp(), 90 )

	local cigs = self:GetNW2Int("cf_cigs", -1)
	self.cigsStored = (cigs >= 0 and cigs or "unknown")
	local fixedPos = EntGetPos(self) + self:GetUp()*4.6 + self:GetRight()*8.5 + self:GetForward()*-1
	cam.Start3D2D(fixedPos, fixedAng, 0.1)
			draw.RoundedBox(4,0,0,200,(self.cigsStored!="unknown" and 100 or 62), Color(0,0,0,225))
			draw.RoundedBoxEx(4,0,0,200,24, Color(255,255,255,25), true,true,false,false)
			draw.SimpleText( cf.BoxText, "cf_machine_main", 100, 0, Color( 255, 255, 255, 155 ), TEXT_ALIGN_CENTER)
			draw.SimpleText( cf.BoxDescText1, "cf_machine_small", 100, 26, Color( 255, 255, 255, 155 ), TEXT_ALIGN_CENTER)
			draw.SimpleText( cf.BoxDescText2, "cf_machine_small", 100, 42, Color( 255, 255, 255, 155 ), TEXT_ALIGN_CENTER)
			if(self.cigsStored!="unknown") then
				draw.SimpleText( cf.BoxDescText3..self.cigsStored.."/"..math.max(cf.maxCigsBox, self.cigsStored), "cf_machine_main", 100, 60, Color( 255, 255, 255, 155 ), TEXT_ALIGN_CENTER)
				draw.SimpleText( cf.BoxDescText4..self.cigsStored*cf.sellPrice..cf.CurrencyText, "cf_machine_small", 100, 80, Color( 255, 255, 255, 155 ), TEXT_ALIGN_CENTER)
			end
	cam.End3D2D()
end
