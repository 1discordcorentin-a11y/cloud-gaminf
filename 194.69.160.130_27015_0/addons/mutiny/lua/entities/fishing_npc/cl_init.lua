-- oink.industries
-- lua source: addons/mutiny/lua/entities/fishing_npc/cl_init.lua
include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

surface.CreateFont("FishingNPC:Title", {
    font = "Montserrat Bold",
    size = 48,
    weight = 800
})

surface.CreateFont("FishingNPC:Subtitle", {
    font = "Montserrat",
    size = 28,
    weight = 500
})

local iconMaterial = Material("icons/fish.png", "noclamp smooth")

function ENT:Draw(flags)
    self:DrawModel(flags)

    if UnifiedNPCOverhead then
        UnifiedNPCOverhead.DrawOverhead(self, "Fishing Shop", MutinyNPCIcons.Get("npc_fishing", iconMaterial))
    else
        local pos = EntGetPos(self)
        local ang = EntGetAngles(self)

        ang:RotateAroundAxis(ang:Up(), 90)
        ang:RotateAroundAxis(ang:Forward(), 90)

        local dist = VecDistToSqr(EntGetPos(LocalPlayer()), EntGetPos(self))
        if dist < 562500 then
            local alpha = math.Clamp(1 - (dist / 562500), 0, 1) * 255

            cam.Start3D2D(pos + ang:Up() * 85, ang, 0.1)
                draw.RoundedBox(16, -200, -50, 400, 100, Color(0, 0, 0, alpha * 0.8))

                draw.SimpleText("Fishing Shop", "FishingNPC:Title", 0, -20, Color(255, 255, 255, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

                draw.SimpleText("Press E to browse", "FishingNPC:Subtitle", 0, 20, Color(255, 255, 100, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            cam.End3D2D()
        end
    end
end
