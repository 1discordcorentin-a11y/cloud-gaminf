-- oink.industries
-- lua source: addons/mutiny/lua/entities/zpiz_opensign/cl_init.lua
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

	if zpiz.f.InDistance(EntGetPos(LocalPlayer()), EntGetPos(self), 500) then
		self:Draw_MainInfo()
	end
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw_MainInfo()
	local Pos = EntGetPos(self)
	local Ang = Angle(0, EntEyeAngles(LocalPlayer()).y - 90, 90)
	local status
	local sState = self:GetSignState()

	if (sState) then
		status = zpiz.language.OpenSign_open
	else
		status = zpiz.language.OpenSign_closed
	end

	cam.Start3D2D(Pos, Ang, 0.1)
		surface.SetDrawColor(0, 0, 0, 100)
		surface.SetMaterial(zpiz.default_materials["zpiz_button"])
		surface.DrawTexturedRect(-225, -360, 450, 80)

		if (sState) then
			surface.SetDrawColor(0, 0, 0, 100)
			surface.SetMaterial(zpiz.default_materials["zpiz_button"])
			surface.DrawTexturedRect(-150, -280, 300, 80)
			draw.DrawText(zpiz.language.OpenSign_Revenue .. zpiz.config.Currency .. self:GetSessionEarnings(), "zpiz_vgui_font03", 0, -250, zpiz.default_colors["white01"], TEXT_ALIGN_CENTER)
		end

		draw.DrawText(status, "zpiz_plate_font02", 0, -350, zpiz.default_colors["white01"], TEXT_ALIGN_CENTER)
	cam.End3D2D()
end

