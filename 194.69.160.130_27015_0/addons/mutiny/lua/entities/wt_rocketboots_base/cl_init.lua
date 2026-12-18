-- oink.industries
-- lua source: addons/mutiny/lua/entities/wt_rocketboots_base/cl_init.lua

include('shared.lua')

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

local Colors = {
	Black = Color(0,0,0),
	Black80 = Color(0,0,0,200),
	White = Color(255,255,255),
	White80 = Color(255,255,255,200),
	Yellow = Color(255,255,0),
}
local vector_up = Vector(0,0,1)
local vector_fwdy = Vector(0,1,0)
local vector_rightx = Vector(1,0,0)
local function OurDir(ent,vector)
	return ent:LocalToWorld(vector)-ent:LocalToWorld(vector_origin)
end

surface.CreateFont(
	"wt_rocketboots_font1",
	{
		font = "Verdana",
		size=28,
		weight = 900
	}
)
surface.CreateFont(
	"wt_rocketboots_font2",
	{
		font = "Verdana",
		size=18,
		weight = 500
	}
)

function ENT:Draw()

	self:DrawModel()

	local LP = LocalPlayer()
	local FullFadeDistSqr = 160000
	local FullVisDistSqr = 90000
	local PlayerDistSqr = VecDistToSqr(LP:GetShootPos(), EntGetPos(self))
	local AlphaMultiplier = 1
	if PlayerDistSqr > FullVisDistSqr then
		if PlayerDistSqr > FullFadeDistSqr then
			AlphaMultiplier = 0
		else
			local frac = (PlayerDistSqr - FullVisDistSqr) / (FullFadeDistSqr - FullVisDistSqr)
			AlphaMultiplier = 1 - math.Clamp(frac, 0, 1)
		end
	end
	if AlphaMultiplier == 0 then return end

	local OurUp = OurDir(self, vector_up)
	local OurFwd = OurDir(self, vector_fwdy)
	local OurRight = OurDir(self, vector_rightx)

	local Pos = EntGetPos(self)
	Pos = Pos+OurUp*self.ScreenOffsetZ
	Pos = Pos+OurRight*self.ScreenOffsetX
	Pos = Pos+OurFwd*self.ScreenOffsetY

	local Ang = EntGetAngles(self)
	Ang:RotateAroundAxis( OurRight, 90)

	local Scale = 8
	local iScale = 1/Scale

	cam.Start3D2D(Pos, Ang, iScale)

		surface.SetAlphaMultiplier(AlphaMultiplier)

		surface.SetDrawColor(Colors.Black)
		surface.SetTexture(0)
		surface.DrawRect(0,0,self.ScreenWidth*Scale,self.ScreenHeight*Scale)

		draw.DrawText("Rocket boots", "wt_rocketboots_font1",
			self.ScreenWidth*0.5*Scale, (self.ScreenHeight*0.5-5)*Scale,
			Colors.White,
			TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
		draw.DrawText("Press USE (E) to equip", "wt_rocketboots_font2",
			self.ScreenWidth*0.5*Scale, (self.ScreenHeight*0.5+1)*Scale,
			Colors.Yellow,
			TEXT_ALIGN_CENTER)

		surface.SetAlphaMultiplier(1)

	cam.End3D2D()

end
