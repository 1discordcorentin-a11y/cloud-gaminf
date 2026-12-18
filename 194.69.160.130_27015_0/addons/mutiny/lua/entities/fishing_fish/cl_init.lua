-- oink.industries
-- lua source: addons/mutiny/lua/entities/fishing_fish/cl_init.lua
include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local PlyMeta = FindMetaTable("Player")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local EntEyeAngles = EntMeta.EyeAngles
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local CurTime = CurTime

surface.CreateFont("Fishing:Large", {
    font = "Montserrat Bold",
    size = 72,
    weight = 700
})

surface.CreateFont("Fishing:Medium", {
    font = "Montserrat Bold",
    size = 48,
    weight = 600
})

surface.CreateFont("Fishing:Small", {
    font = "Montserrat",
    size = 36,
    weight = 400
})

function ENT:Draw()
    self:DrawModel()
    self:DrawFishInfo()
end

function ENT:DrawFishInfo()
    local name = self:GetFishName()
    if not name or name == "" then return end

    local pos = EntGetPos(self) + Vector(0, 0, 50)
    local angle = EntEyeAngles(LocalPlayer())

    angle.p = 0
    angle.r = 0
    angle:RotateAroundAxis(angle:Right(), 90)
    angle:RotateAroundAxis(angle:Up(), -90)

    local dist = EntGetPos(LocalPlayer()):Distance(EntGetPos(self))
    local alpha = math.Clamp(1 - (dist / 2000), 0, 1) * 255

    if alpha <= 0 then return end

    local scale = math.Clamp(0.2 + (1 - dist / 1000) * 0.3, 0.2, 0.5)

    cam.Start3D2D(pos, angle, scale)
        local rarity = self:GetFishRarity()
        local rarityData = FISHING.Rarities[rarity]
        local textColor = color_white

        if rarityData then
            textColor = Color(
                rarityData.color.r,
                rarityData.color.g,
                rarityData.color.b,
                alpha
            )
        end

        draw.SimpleText(name, "Fishing:Large", 0, 0, textColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        if self:GetHooked() then
            local flash = math.sin(CurTime() * 10) * 0.5 + 0.5
            draw.SimpleText("!!!", "Fishing:Medium", 0, -100, Color(255, 100, 100, alpha * flash), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    cam.End3D2D()
end
