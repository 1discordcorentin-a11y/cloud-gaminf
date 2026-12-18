-- oink.industries
-- lua source: addons/mutiny/lua/entities/custom_moneyprinter/cl_init.lua

include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

local COLOR_BG = Color(140, 0, 0, 100)
local COLOR_FG = Color(255, 255, 255, 255)

function ENT:Initialize()
end

function ENT:Draw()
    self:DrawModel()

    if VecDistToSqr(EntGetPos(self), EntGetPos(LocalPlayer())) > 490000 then return end

    local Pos = EntGetPos(self)
    local Ang = EntGetAngles(self)

    local ownerEnt = self:Getowning_ent()
    if ownerEnt ~= self.mpCachedOwnerEnt then
        self.mpCachedOwnerEnt = ownerEnt
        self.mpCachedOwner = (IsValid(ownerEnt) and ownerEnt:Nick()) or DarkRP.getPhrase("unknown")
        self.mpCachedText = DarkRP.getPhrase("money_printer")

        surface.SetFont("HUDNumber5")
        self.mpCachedTextWidth = surface.GetTextSize(self.mpCachedText)
        self.mpCachedTextWidth2 = surface.GetTextSize(self.mpCachedOwner)
    end

    local owner = self.mpCachedOwner
    local text = self.mpCachedText
    local TextWidth = self.mpCachedTextWidth
    local TextWidth2 = self.mpCachedTextWidth2

    Ang:RotateAroundAxis(Ang:Up(), 90)

    cam.Start3D2D(Pos + Ang:Up() * 11.5, Ang, 0.11)
        draw.WordBox(2, -TextWidth * 0.5, -30, text, "HUDNumber5", COLOR_BG, COLOR_FG)
        draw.WordBox(2, -TextWidth2 * 0.5, 18, owner, "HUDNumber5", COLOR_BG, COLOR_FG)
    cam.End3D2D()
end

function ENT:Think()
end

