-- oink.industries
-- lua source: addons/mutiny/lua/entities/lean_buyer/cl_init.lua
include("shared.lua")
local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local EntEyePos = EntMeta.EyePos
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function ENT:Draw(flags)
	self:DrawModel(flags)
	local mypos = EntGetPos(self)
	if (EntGetPos(LocalPlayer()):Distance(mypos) >= 1000) then return end
	local offset = Vector(0, 0, 80)
	local pos = mypos + offset
	local ang = (EntEyePos(LocalPlayer()) - pos):Angle()
	ang.p = 0
	ang:RotateAroundAxis(ang:Right(), 90)
	ang:RotateAroundAxis(ang:Up(), 90)
	ang:RotateAroundAxis(ang:Forward(), 180)
	cam.Start3D2D(pos,ang,0.04)
		draw.RoundedBoxEx(2^5,-300,0,600,200,Color(0,0,0,150),true,true,false,false)
		draw.RoundedBoxEx(2^5,-300,0,600,100,Color(0,0,0,200),true,true,false,false)
		local mat = MutinyNPCIcons.Get("npc_lean")
		if mat then
			surface.SetFont("lean_top")
			local tw, th = surface.GetTextSize(lean_updated.overheadtxt.val)
			local tx = (th + 10) * 0.5
			surface.SetDrawColor(255,255,255,255)
			surface.SetMaterial(mat)
			surface.DrawTexturedRect(tx - tw * 0.5 - th - 10, 50 - th * 0.5, th, th)
			draw.SimpleText(lean_updated.overheadtxt.val,"lean_top",tx,50,Color(255,255,255),1,1)
		else
			draw.SimpleText(lean_updated.overheadtxt.val,"lean_top",0,50,Color(255,255,255),1,1)
		end
		draw.SimpleText(lean_updated.subheading.val,"lean_ingredients",0,150,Color(255,255,255),1,1)
	cam.End3D2D()
end
