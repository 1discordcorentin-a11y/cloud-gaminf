-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_economy_trader_npc/cl_init.lua
include("shared.lua")

local icon = Material("icon16/chart_line.png", "smooth")

surface.CreateFont("MET.NPC.Title", {
    font = "Montserrat Bold",
    size = 42,
    weight = 800,
})

surface.CreateFont("MET.NPC.Subtitle", {
    font = "Montserrat",
    size = 22,
    weight = 500,
})

function ENT:Draw()
    self:DrawModel()

    if UnifiedNPCOverhead and UnifiedNPCOverhead.DrawOverhead then
        UnifiedNPCOverhead.DrawOverhead(self, "Silas Sable", MutinyNPCIcons.Get("npc_trader", icon))
        return
    end

    local ply = LocalPlayer()
    if not IsValid(ply) or ply:GetPos():DistToSqr(self:GetPos()) > 562500 then return end

    local pos = self:GetPos()
    local ang = self:GetAngles()
    ang:RotateAroundAxis(ang:Up(), 90)
    ang:RotateAroundAxis(ang:Forward(), 90)

    local alpha = math.Clamp(1 - (ply:GetPos():DistToSqr(pos) / 562500), 0, 1) * 255
    cam.Start3D2D(pos + ang:Up() * 84, ang, 0.1)
        draw.RoundedBox(14, -210, -48, 420, 96, Color(19, 22, 29, alpha * 0.94))
        draw.RoundedBox(4, -210, 43, 420, 5, Color(69, 199, 142, alpha))
        draw.SimpleText("SILAS SABLE", "MET.NPC.Title", 0, -13,
            Color(245, 247, 250, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("Press E to deal", "MET.NPC.Subtitle", 0, 23,
            Color(116, 226, 177, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    cam.End3D2D()
end


