-- oink.industries
-- lua source: addons/mutiny/lua/entities/lean_smallcrate/cl_init.lua
include("shared.lua")
local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local VecDistToSqr = VecMeta.DistToSqr
local EntEyePos = EntMeta.EyePos
local IsValid = IsValid
local LocalPlayer = LocalPlayer

local leancup = Material("lean_prod/lean.png")
local colWhite = Color(255,255,255)
local colBg1 = Color(0,0,0,150)
local colBg2 = Color(0,0,0,200)
local holdOffset = Vector(0, 0, 25)

function ENT:Draw()
    self:DrawModel()

    local pos = EntGetPos(self)
    if VecDistToSqr(pos, EntGetPos(LocalPlayer())) >= 1000000 then return end
    local ang = EntGetAngles(self)

    ang:RotateAroundAxis(ang:Up(),90)
    ang:RotateAroundAxis(ang:Forward(),90)
    cam.Start3D2D(pos + ang:Up()*16.15,ang,0.1)

        surface.SetDrawColor(colWhite)
        surface.SetMaterial(leancup)
        surface.DrawTexturedRect(-(195*0.25), -(120*0.5), 75,125)
    cam.End3D2D()

	local pos2 = pos + holdOffset
	local ang2 = (EntEyePos(LocalPlayer()) - pos2):Angle()
	ang2.p = 0
	ang2:RotateAroundAxis(ang2:Right(), 90)
	ang2:RotateAroundAxis(ang2:Up(), 90)
	ang2:RotateAroundAxis(ang2:Forward(), 180)

	local holding = self:Getholding()
	if holding ~= self.LastHolding then
		self.LastHolding = holding
		self.HoldingText = holding .. " / " .. lean_updated.smallhold.val
	end

	cam.Start3D2D(pos2,ang2,0.04)
		draw.RoundedBoxEx(2^5,-300,0,600,200,colBg1,true,true,false,false)
		draw.RoundedBoxEx(2^5,-300,0,600,100,colBg2,true,true,false,false)
		draw.SimpleText("Small Box Of Lean","lean_top",0,50,colWhite,1,1)
		draw.SimpleText(self.HoldingText,"lean_ingredients",0,150,colWhite,1,1)
	cam.End3D2D()
end
