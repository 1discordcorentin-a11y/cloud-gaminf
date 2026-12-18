-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/cosmetics/cl_npc_overhead.lua
UnifiedNPCOverhead = {}

surface.CreateFont("ABTNPCOverhead", {font = "Roboto", size = 80})

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

local maxDist = 300 * 300
local maxDist2 = 900 * 300
local cacheColor = Color(0, 0, 0, 100)

function UnifiedNPCOverhead.DrawOverhead(ent, text, iconMat, height)
    local distance = VecDistToSqr(EntGetPos(LocalPlayer()), EntGetPos(ent))
    if(distance > maxDist) then return end
    surface.SetAlphaMultiplier(1 - distance / maxDist)

    local pos = ent:LocalToWorld(Vector(0, 0, (isnumber(height) and height or 78) + Threebow.Wave(3) * 3))
    local ang = ent:GetAngles()

    ang:RotateAroundAxis(ang:Up(), 90)
    ang:RotateAroundAxis(ang:Forward(), 90)

    cam.Start3D2D(pos, ang, .06)
    local x = 0
    local is = 64

    local tw, th = Threebow.TextSize("ABTNPCOverhead", text)
    tw = tw + (iconMat and is + 16 or 0)
    local ty = -th * 0.5

    local padding = 20
    Threebow.DrawShadowMaterial(iconMat, -tw/2, ty + 5, is, is, color_white)
    Threebow.DrawRoundedBox(16, -tw/2 - padding, ty - padding, tw + padding*2, th + padding*2, cacheColor)
    Threebow.DrawShadowText(text, "ABTNPCOverhead", 32, 0, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    cam.End3D2D()

    surface.SetAlphaMultiplier(1)
end

function UnifiedNPCOverhead.DrawOverhead2(ent, text, iconMat)
    local distance = VecDistToSqr(EntGetPos(LocalPlayer()), EntGetPos(ent))
	if(distance > maxDist2) then return end
	surface.SetAlphaMultiplier(1 - distance / maxDist2)

	local pos = ent:LocalToWorld(Vector(0, -20, 58 + Threebow.Wave(3) * 3))
	local ang = ent:GetAngles()

	ang:RotateAroundAxis(ang:Up(), 90)
	ang:RotateAroundAxis(ang:Forward(), 90)

    cam.Start3D2D(pos, ang, .06)
		local x = 0
		local is = 64

        local iconWidth = iconMat:Width()
		local tw, th = Threebow.TextSize("ABTNPCOverhead", text)
        tw = tw + (iconMat and iconWidth + 16 or 0)
		local ty = -th * 0.5

		local padding = 20
        Threebow.DrawShadowMaterial(iconMat, -tw/2, ty + 5, is, is, color_white)
		Threebow.DrawRoundedBox(16, -tw/2 - padding, ty - padding, tw + padding*2, th + padding*2, cacheColor)
		Threebow.DrawShadowText(text, "ABTNPCOverhead", 32, 0, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	cam.End3D2D()

    surface.SetAlphaMultiplier(1)

end
