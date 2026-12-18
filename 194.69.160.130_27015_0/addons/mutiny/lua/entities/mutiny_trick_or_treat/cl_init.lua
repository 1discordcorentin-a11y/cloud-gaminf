-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_trick_or_treat/cl_init.lua
include("shared.lua")

local fallbackIcon = Material("icon16/cake.png", "smooth")
local plateCol = Color(0, 0, 0, 100)
local maxDist = 300 * 300

function ENT:Think()
    if not zpn or not zpn.Treat or not zpn.Treat.Watch then return end

    self:SetNextClientThink(CurTime() + zpn.Treat.Watch(self))

    return true
end

function ENT:Draw()
    if zpn and zpn.Treat and zpn.Treat.Turn then
        self:SetRenderAngles(zpn.Treat.Turn(self))
    end

    self:DrawModel()

    if not Threebow then return end

    local distance = LocalPlayer():GetPos():DistToSqr(self:GetPos())
    if distance > maxDist then return end

    local cfg = zpn and zpn.config and zpn.config.Treat
    local icon = zpn and zpn.default_materials and zpn.default_materials["zpn_candy_medium"] or fallbackIcon
    local text = cfg and cfg.Name or "Trick or Treat"

    surface.SetAlphaMultiplier(1 - distance / maxDist)

    local pos = self:GetPos() + Vector(0, 0, self:OBBMaxs().z + 16 + Threebow.Wave(3) * 3)
    local ang = Angle(0, LocalPlayer():EyeAngles().y - 90, 90)

    cam.Start3D2D(pos, ang, 0.06)
        local is = 64
        local tw, th = Threebow.TextSize("ABTNPCOverhead", text)
        tw = tw + is + 16
        local ty = -th * 0.5
        local padding = 20

        Threebow.DrawRoundedBox(16, -tw / 2 - padding, ty - padding, tw + padding * 2, th + padding * 2, plateCol)
        Threebow.DrawShadowMaterial(icon, -tw / 2, ty + 5, is, is, color_white)
        Threebow.DrawShadowText(text, "ABTNPCOverhead", 32, 0, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    cam.End3D2D()

    surface.SetAlphaMultiplier(1)
end

