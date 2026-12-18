-- oink.industries
-- lua source: addons/mutiny/lua/entities/npc_accessory_vendor/cl_init.lua
include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local EntEyePos = EntMeta.EyePos
local IsValid = IsValid
local LocalPlayer = LocalPlayer

surface.CreateFont("SH_ACC_VENDOR", {font = "Circular Std Bold", size = 200})
local offset = Vector(0, 0, 80)

ENT.RenderGroup = RENDERGROUP_TRANSLUCENT

function ENT:DrawTranslucent()
	self:DrawModel()

	local origin = EntGetPos(self)
	if (EntGetPos(LocalPlayer()):Distance(origin) >= 768) then
		return end

	local pos = origin + offset
	local ang = (EntEyePos(LocalPlayer()) - pos):Angle()
	ang.p = 0
	ang:RotateAroundAxis(ang:Right(), 90)
	ang:RotateAroundAxis(ang:Up(), 90)
	ang:RotateAroundAxis(ang:Forward(), 180)

	local text = SH_ACC.Language.accessory_vendor

	cam.Start3D2D(pos, ang, 0.04)
		surface.SetFont("SH_ACC_VENDOR")
		local wi, he = surface.GetTextSize(text)
		local pad = 16
		local mat = MutinyNPCIcons.Get("npc_accessory")
		local is = mat and he or 0
		local tx = mat and (is + pad) * 0.5 or 0
		wi = wi + pad * 2 + (mat and (is + pad) or 0)
		he = he + pad * 2

		draw.RoundedBox(8, -wi * 0.5, -pad, wi, he, SH_ACC.Style.header)

		if mat then
			surface.SetDrawColor(255, 255, 255, 255)
			surface.SetMaterial(mat)
			surface.DrawTexturedRect(-wi * 0.5 + pad, 0, is, is)
		end
		draw.SimpleText(text, "SH_ACC_VENDOR", tx, 0, SH_ACC.Style.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
	cam.End3D2D()
end
