-- oink.industries
-- lua source: addons/mutiny/lua/entities/zyb_distillery_constructionkit/cl_init.lua
include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function ENT:Initialize()

end

function ENT:Draw()
	self:DrawModel()

	if zyb.f.InDistance(EntGetPos(LocalPlayer()), EntGetPos(self), 300) then
		self:DrawInfo()
	end
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Think()
	self:SetNextClientThink(CurTime())

	return true
end

function ENT:DrawInfo()
	local ang = self:GetAngles()
	ang:RotateAroundAxis(self:GetRight(),180)
	ang:RotateAroundAxis(self:GetForward(),90)

	cam.Start3D2D(self:LocalToWorld(Vector(0, 18, 34)), ang, 0.05)

		draw.RoundedBox(25, -500, 0, 1000, 90, zyb.default_colors["black01"])
		draw.SimpleText(self.PrintName, "zyb_barrel_font01", 0, 10, zyb.default_colors["white01"], TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)

	cam.End3D2D()
end

