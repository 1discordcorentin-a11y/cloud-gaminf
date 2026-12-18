-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_xmas_chimney/cl_init.lua
include("shared.lua")

local UP = Vector(0, 0, 1)
local SMOKE = "particle/smokesprites_0001"
local FALLBACK = "models/props_c17/furniturefireplace001a.mdl"
local ICON = Material("scb/emojis/house.png", "smooth mips")
local PLATE = Color(0, 0, 0, 100)

local fallback

local function Cfg()
    return MutinyXmas and MutinyXmas.Config and MutinyXmas.Config.Presents and MutinyXmas.Config.Presents.Chimney
end

function ENT:Initialize()
    self.NextSmoke = CurTime() + math.Rand(0, 1)
end

function ENT:MissingModel()
    if self.Missing == nil or self.MissingFor ~= self:GetModel() then
        self.MissingFor = self:GetModel()
        self.Missing = not file.Exists(self.MissingFor, "GAME")
    end

    return self.Missing
end

function ENT:Top()
    return self:GetPos() + UP * (self:OBBMaxs().z + 4)
end

function ENT:Smoke(now)
    if now < self.NextSmoke then return end
    self.NextSmoke = now + math.Rand(0.35, 0.6)

    local lp = LocalPlayer()
    if not IsValid(lp) or lp:GetPos():DistToSqr(self:GetPos()) > 2500 * 2500 then return end

    local top = self:Top()
    local emitter = ParticleEmitter(top, false)
    if not emitter then return end

    local p = emitter:Add(SMOKE, top + Vector(math.Rand(-6, 6), math.Rand(-6, 6), 0))
    if p then
        local storm = MutinyXmas and MutinyXmas.StormIntensity and MutinyXmas.StormIntensity() or 0
        p:SetVelocity(UP * math.Rand(26, 40) + Vector(18 + 120 * storm, 10 + 60 * storm, 0))
        p:SetAirResistance(10)
        p:SetDieTime(math.Rand(3.5, 5))
        p:SetStartAlpha(70)
        p:SetEndAlpha(0)
        p:SetStartSize(math.Rand(8, 12))
        p:SetEndSize(math.Rand(40, 60))
        p:SetRoll(math.Rand(0, 360))
        p:SetRollDelta(math.Rand(-0.4, 0.4))
        p:SetColor(110, 110, 114)
        p:SetLighting(false)
    end

    emitter:Finish()
end

function ENT:Label()
    if not Threebow then return end

    local cfg = Cfg()
    local range = cfg and cfg.LabelRange or 400
    local lp = LocalPlayer()
    if not IsValid(lp) then return end

    local distance = lp:GetPos():DistToSqr(self:GetPos())
    if distance > range * range then return end

    local text = cfg and cfg.Label or "Chimney"

    surface.SetAlphaMultiplier(1 - distance / (range * range))

    local pos = self:Top() + UP * (14 + Threebow.Wave(3) * 3)
    local ang = Angle(0, lp:EyeAngles().y - 90, 90)

    cam.Start3D2D(pos, ang, 0.06)
        local is = 64
        local tw, th = Threebow.TextSize("ABTNPCOverhead", text)
        tw = tw + is + 16
        local ty = -th * 0.5
        local padding = 20

        Threebow.DrawRoundedBox(16, -tw / 2 - padding, ty - padding, tw + padding * 2, th + padding * 2, PLATE)
        Threebow.DrawShadowMaterial(ICON, -tw / 2, ty + 5, is, is, color_white)
        Threebow.DrawShadowText(text, "ABTNPCOverhead", 32, 0, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    cam.End3D2D()

    surface.SetAlphaMultiplier(1)
end

function ENT:Draw()
    if self:MissingModel() then
        if not IsValid(fallback) then
            fallback = ClientsideModel(FALLBACK, RENDERGROUP_OPAQUE)
            if IsValid(fallback) then fallback:SetNoDraw(true) end
        end

        if IsValid(fallback) then
            local floor = self:GetPos() + UP * math.min(self:OBBMins().z, 0)
            fallback:SetPos(floor - UP * math.min(fallback:OBBMins().z, 0))
            fallback:SetAngles(self:GetAngles())
            fallback:SetupBones()
            fallback:DrawModel()
        end
    else
        self:DrawModel()
    end

    self:Smoke(CurTime())
    self:Label()
end

