-- oink.industries
-- lua source: addons/mutiny/lua/entities/fishing_bobber/cl_init.lua
include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local PlyMeta = FindMetaTable("Player")
local EntGetPos = EntMeta.GetPos
local EntGetOwner = EntMeta.GetOwner
local VecDistToSqr = VecMeta.DistToSqr
local PlyTeam = PlyMeta.Team
local PlyGetActiveWeapon = PlyMeta.GetActiveWeapon
local EntEyeAngles = EntMeta.EyeAngles
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local CurTime = CurTime

function ENT:Draw()
end

function ENT:Initialize()
    self.NextBaitCheck = 0
end

function ENT:OnRemove()
    if IsValid(self.BaitModelEnt) then
        self.BaitModelEnt:Remove()
        self.BaitModelEnt = nil
    end
end

function ENT:Think()
    local curTime = CurTime()
    if curTime < (self.NextBaitCheck or 0) then return end
    self.NextBaitCheck = curTime + 0.1

    local baitID = self:GetBaitID()
    local baitModel = baitID and baitID ~= "" and FISHING.BaitModels and FISHING.BaitModels[baitID]

    if not baitModel then
        if IsValid(self.BaitModelEnt) then
            self.BaitModelEnt:Remove()
            self.BaitModelEnt = nil
            self.BaitModelPath = nil
        end
        return
    end

    if not IsValid(self.BaitModelEnt) or self.BaitModelPath ~= baitModel then
        if IsValid(self.BaitModelEnt) then self.BaitModelEnt:Remove() end
        self.BaitModelEnt = ClientsideModel(baitModel, RENDERGROUP_OPAQUE)
        self.BaitModelPath = baitModel
        if IsValid(self.BaitModelEnt) then
            self.BaitModelEnt:SetModelScale(0.5, 0)
        end
    end

    if IsValid(self.BaitModelEnt) then
        local pos = EntGetPos(self)
        local bobOffset = math.sin(curTime * 2) * 2
        self.BaitModelEnt:SetPos(pos + Vector(0, 0, -14 + bobOffset))
        self.BaitModelEnt:SetAngles(Angle(20, (curTime * 60) % 360, 0))
    end
end

local matGlow = Material("sprites/light_glow02_add")
local matSplash = Material("effects/splash2")
local colTop = Color(255, 0, 0)
local colBottom = Color(255, 255, 255)
local colBox = Color(50, 50, 50)
local colGlow = Color(255, 100, 100, 100)
local colHook = Color(255, 255, 0)
local colSplash = Color(255, 255, 255, 100)
local colName = Color(255, 255, 255)
local boxMins, boxMaxs = Vector(-5, -5, -1), Vector(5, 5, 1)
local angleZero = Angle(0, 0, 0)
local scratch = Vector()
local DRAW_DIST_SQR = 4000 * 4000
local NAME_DIST_SQR = 1500 * 1500

function ENT:DrawTranslucent()
    local pos = EntGetPos(self)
    local distSqr = VecDistToSqr(pos, EyePos())
    if distSqr > DRAW_DIST_SQR then return end

    local curTime = CurTime()
    local bobOffset = math.sin(curTime * 2) * 2
    local px, py, pz = pos.x, pos.y, pos.z

    render.SetColorMaterial()

    scratch:SetUnpacked(px, py, pz + 8 + bobOffset)
    render.DrawSphere(scratch, 5, 12, 12, colTop)

    scratch:SetUnpacked(px, py, pz - 8 + bobOffset)
    render.DrawSphere(scratch, 5, 12, 12, colBottom)

    scratch:SetUnpacked(px, py, pz + bobOffset)
    render.DrawBox(scratch, angleZero, boxMins, boxMaxs, colBox)

    local glowSize = 20 + math.sin(curTime * 3) * 5
    render.SetMaterial(matGlow)
    render.DrawSprite(scratch, glowSize, glowSize, colGlow)

    if self:GetHooked() then
        local pullOffset = math.sin(curTime * 15) * 10
        render.SetColorMaterial()
        scratch:SetUnpacked(px, py, pz - 15 + pullOffset)
        render.DrawSphere(scratch, 4, 12, 12, colHook)

        render.SetMaterial(matSplash)
        render.DrawSprite(pos, 50 + pullOffset, 50 + pullOffset, colSplash)
    end

    if distSqr > NAME_DIST_SQR then return end

    local owner = EntGetOwner(self)
    if IsValid(owner) then
        local ang = EntEyeAngles(LocalPlayer())
        ang:RotateAroundAxis(ang:Forward(), 90)
        ang:RotateAroundAxis(ang:Right(), 90)

        scratch:SetUnpacked(px, py, pz + 20 + bobOffset)
        cam.Start3D2D(scratch, ang, 0.15)
            draw.SimpleText(owner:Nick(), "JobCreator:100", 0, 0, colName, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        cam.End3D2D()
    end
end
