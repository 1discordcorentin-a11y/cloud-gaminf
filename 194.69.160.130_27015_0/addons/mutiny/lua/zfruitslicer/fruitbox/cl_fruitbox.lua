-- oink.industries
-- lua source: addons/mutiny/lua/zfruitslicer/fruitbox/cl_fruitbox.lua

if (not CLIENT) then return end

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

zfs = zfs or {}
zfs.Fruitbox = zfs.Fruitbox or {}

function zfs.Fruitbox.Draw(Fruitbox)
	if zclib.util.InDistance(EntGetPos(LocalPlayer()), EntGetPos(Fruitbox), zfs.dist_interaction) then
		cam.Start3D2D(Fruitbox:LocalToWorld(Vector(0, 0, 17)), Fruitbox:LocalToWorldAngles(Angle(0, 0, 0)), 0.2)

			surface.SetDrawColor(color_white)
			surface.SetMaterial(zfs.Fruit.GetIcon(Fruitbox:GetFruitID()))
			surface.DrawTexturedRect(-50, -50, 100, 100)

			draw.SimpleText(zfs.config.FruitBox.Amount, zclib.GetFont("zclib_world_font_big"), 0, 0, color_white, TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
		cam.End3D2D()
	end
end


