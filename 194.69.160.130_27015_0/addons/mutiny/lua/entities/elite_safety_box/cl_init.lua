-- oink.industries
-- lua source: addons/mutiny/lua/entities/elite_safety_box/cl_init.lua
include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function ENT:Draw()
	self:DrawModel()
end

function ENT:GetWeaponName()
	if(self.CachedName) then return self.CachedName end

	local class = self:GetWeaponClass()
	local tbl = weapons.Get(class)
	self.CachedName = tbl.PrintName || class

	return self.CachedName
end

surface.CreateFont("EliteShelvesBox", {font = "Roboto", size = 18})

local maxDist = math.pow(EliteShelves.Config.ViewDistance, 2)
function ENT:DrawTranslucent()

	local distance = VecDistToSqr(EntGetPos(LocalPlayer()), EntGetPos(self))
	if(distance > maxDist) then return end
	surface.SetAlphaMultiplier(1 - distance / maxDist)

	local pos = self:LocalToWorld(Vector(-2.9, 8, 10.1))
	local ang = EntGetAngles(self)
	ang:RotateAroundAxis(ang:Right(), 90)
	ang:RotateAroundAxis(ang:Up(), -90)

	local w = 267
	local h = 155

	cam.Start3D2D(pos, ang, 0.06)
		surface.SetDrawColor(0, 0, 0, 240)
		surface.DrawRect(0, 0, w, h)

		local str = self:GetWeaponName()
		local font = "EliteShelvesBox"
		local tw, th = surface.GetTextSize(str)

		local is = 32
		local o = th/2 + 2
		TDLibUtil.DrawCircle(w/2, h/2-o, is, EliteShelves.Config.Colors.Primary)
		Threebow.DrawMaterial(EliteShelves.Icons.SlotFilled, w/2-is/2, h/2-is/2-o, is, is, color_white)

		draw.SimpleText(str, "EliteShelvesBox", w/2, h/2 + is + 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	cam.End3D2D()

	surface.SetAlphaMultiplier(1)
end
