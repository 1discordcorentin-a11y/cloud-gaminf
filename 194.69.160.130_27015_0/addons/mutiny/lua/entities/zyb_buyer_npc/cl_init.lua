-- oink.industries
-- lua source: addons/mutiny/lua/entities/zyb_buyer_npc/cl_init.lua
include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local PlyMeta = FindMetaTable("Player")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local EntEyeAngles = EntMeta.EyeAngles
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function ENT:Draw(flags)
	self:DrawModel(flags)

	if zyb.f.InDistance(EntGetPos(LocalPlayer()), EntGetPos(self), 500) then
		self:DrawInfo()
	end
end

function ENT:DrawInfo()
	local Pos = EntGetPos(self) + self:GetUp() * 80
	Pos = Pos + self:GetUp() * math.abs(math.sin(CurTime()) * 1)
	local Ang = Angle(0, EntEyeAngles(LocalPlayer()).y - 90, 90)
	cam.Start3D2D(Pos, Ang, 0.1)
		draw.RoundedBox(25, -200, 25, 400, 50, zyb.default_colors["black01"])

		draw.SimpleTextOutlined(self:GetPrice() .. zyb.config.Currency .. " / " .. zyb.language.NPC["Jar"], "zyb_npc_font02", 0, 53, zyb.default_colors["white01"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 3, zyb.default_colors["black02"])

		local mat = MutinyNPCIcons.Get("npc_moonshine")
		local titleX = 0
		if mat then
			local iconSize = 52
			surface.SetFont("zyb_npc_font01")
			local tw = surface.GetTextSize(zyb.language.NPC["MoonshineBuyer"])
			titleX = (iconSize + 10) / 2
			surface.SetDrawColor(zyb.default_colors["white01"])
			surface.SetMaterial(mat)
			surface.DrawTexturedRect(titleX - tw / 2 - iconSize - 10, -iconSize / 2, iconSize, iconSize)
		end
		draw.SimpleTextOutlined(zyb.language.NPC["MoonshineBuyer"], "zyb_npc_font01", titleX, 0, zyb.default_colors["white01"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 3, zyb.default_colors["black02"])
	cam.End3D2D()
end

