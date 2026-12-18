-- oink.industries
-- lua source: addons/mutiny/lua/entities/guurgle_basenpc/cl_init.lua
surface.CreateFont("BebasNeue90", { font = "Bebas Neue", size = 90 })

include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local PlyMeta = FindMetaTable("Player")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local EntEyeAngles = EntMeta.EyeAngles
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function ENT:Initialize()
    if (self.InitializeNPC) then self:InitializeNPC() end
end

function ENT:Draw(flags)
    self.Entity:DrawModel(flags)

    if (self.NameText and type(self.NameText) == "string" and string.len(self.NameText) > 0) then
        local textPosition  = EntGetPos(self) + (self.namePosition or Vector(0, 0, 77))
        local textAngle     = EntEyeAngles(LocalPlayer())

        textAngle:RotateAroundAxis(textAngle:Forward(), 90)
        textAngle:RotateAroundAxis(textAngle:Right(), 90)

        cam.Start3D2D(textPosition, Angle(0, textAngle.y, 90), 0.1)
            draw.DrawText(self.NameText, "BebasNeue90", 0, -50, (self.NameColor or Color(255, 255, 255, 255)), TEXT_ALIGN_CENTER)
        cam.End3D2D()
    end
end

netstream.Hook("gCore_UseNPC", function(npcEntity) if (IsValid(npcEntity) and npcEntity.OnUseNPC) then npcEntity:OnUseNPC(LocalPlayer()) end end)

