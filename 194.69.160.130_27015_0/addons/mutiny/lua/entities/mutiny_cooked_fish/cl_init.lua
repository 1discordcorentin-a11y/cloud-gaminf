-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_cooked_fish/cl_init.lua
include("shared.lua")

function ENT:Draw()
    self:DrawModel()
    if LocalPlayer():GetPos():DistToSqr(self:GetPos()) > 250000 then return end
    local ang = Angle(0, LocalPlayer():EyeAngles().y - 90, 90)
    cam.Start3D2D(self:GetPos() + Vector(0, 0, 30), ang, 0.12)
    draw.SimpleText("COOKED FISH", "DermaLarge", 0, 0, Color(255, 166, 74), TEXT_ALIGN_CENTER)
    draw.SimpleText(self:GetFishCount() .. " fish · take to the buyer", "DermaDefaultBold", 0, 38, color_white, TEXT_ALIGN_CENTER)
    cam.End3D2D()
end

