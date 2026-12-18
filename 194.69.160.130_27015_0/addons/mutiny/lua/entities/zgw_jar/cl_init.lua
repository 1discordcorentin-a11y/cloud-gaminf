-- oink.industries
-- lua source: addons/mutiny/lua/entities/zgw_jar/cl_init.lua
include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local PlyMeta = FindMetaTable("Player")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local EntEyeAngles = EntMeta.EyeAngles
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function ENT:Initialize()
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw()
	self:DrawModel()

	if zclib.Convar.Get("zclib_cl_drawui") == 1 and zclib.util.InDistance(EntGetPos(LocalPlayer()), EntGetPos(self), 300) then
		self:DrawInfo()
	end
end

function ENT:DrawInfo()
	if not zgw then return end
	cam.Start3D2D(EntGetPos(self) + Vector(0, 0, 25), Angle(0, EntEyeAngles(LocalPlayer()).y - 90, 90), 0.1)
		draw.SimpleText(self:GetGold() .. zgw.config.UoM, zclib.GetFont("zgw_font01"), 0, 0, zgw.default_colors["gold"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	cam.End3D2D()
end

function ENT:OnRemove()
end

