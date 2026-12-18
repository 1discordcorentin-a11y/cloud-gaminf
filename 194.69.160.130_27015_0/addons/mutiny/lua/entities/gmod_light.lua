-- oink.industries
-- lua source: addons/mutiny/lua/entities/gmod_light.lua
AddCSLuaFile()
DEFINE_BASECLASS("base_gmodentity")

local EntMeta = FindMetaTable("Entity")
local EntGetPos = EntMeta.GetPos
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local CurTime = CurTime
local DynamicLight = DynamicLight
local math_Clamp = math.Clamp
local SINGLE_PLAYER = game.SinglePlayer()
local EntGetColor4Part = EntMeta.GetColor4Part
local colScratch = Color(255, 255, 255, 255)

ENT.PrintName = "Light"
ENT.Editable = true

local MODEL = Model("models/maxofs2d/light_tubular.mdl")

function ENT:SetupDataTables()
    self:NetworkVar("Bool", 0, "On", { KeyName = "on", Edit = { type = "Boolean", order = 1, title = "#entedit.enabled" } })
    self:NetworkVar("Bool", 1, "Toggle", { KeyName = "tg", Edit = { type = "Boolean", order = 2, title = "#tool.light.toggle" } })
    self:NetworkVar("Float", 1, "LightSize", { KeyName = "sz", Edit = { type = "Float", order = 3, min = 0, max = 1024, title = "#tool.light.size" } })
    self:NetworkVar("Float", 2, "Brightness", { KeyName = "br", Edit = { type = "Int", order = 4, min = 0, max = 6, title = "#tool.light.brightness" } })
    self:NetworkVar("Bool", 2, "LightWorld", { KeyName = "world", Edit = { type = "Boolean", order = 5, title = "#tool.light.noworld", category = "#entedit.advanced" } })
    self:NetworkVar("Bool", 3, "LightModels", { KeyName = "models", Edit = { type = "Boolean", order = 6, title = "#tool.light.nomodels", category = "#entedit.advanced" } })
end

function ENT:Initialize()
    if CLIENT then
        self.PixVis = util.GetPixelVisibleHandle()
    end

    if SERVER then
        self:SetModel(MODEL)
        self:PhysicsInit(SOLID_VPHYSICS)
        self:DrawShadow(false)

        local phys = self:GetPhysicsObject()
        if IsValid(phys) then phys:Wake() end
    end
end

function ENT:OnTakeDamage(dmginfo)
    self:TakePhysicsDamage(dmginfo)
end

function ENT:Toggle()
    self:SetOn(!self:GetOn())
end

function ENT:Think()
    if CLIENT then
        if !self:GetOn() or self:IsDormant() then
            self:SetNextClientThink(CurTime() + 0.5)
            return true
        end

        local lp = LocalPlayer()
        if not IsValid(lp) then return end

        local selfPos = self:GetPos()
        if selfPos:DistToSqr(lp:GetPos()) > 6250000 then
            self:SetNextClientThink(CurTime() + 0.5)
            return true
        end

        local noworld = self:GetLightWorld()
        local perf = MutinyPerf
        if not noworld and perf and perf.LightNoWorld and perf.LightNoWorld[self] then
            noworld = true
        end
        local dlight = DynamicLight(self:EntIndex(), noworld)

        if dlight then
            local c = colScratch
            if EntGetColor4Part then
                c.r, c.g, c.b = EntGetColor4Part(self)
            else
                c = self:GetColor()
            end

            local size = self:GetLightSize()
            local brght = self:GetBrightness()

            if !SINGLE_PLAYER then
                size = math_Clamp(size, 0, 1024)
                brght = math_Clamp(brght, 0, 6)
            end

            dlight.Pos = selfPos
            dlight.r = c.r
            dlight.g = c.g
            dlight.b = c.b
            dlight.Brightness = brght
            dlight.Decay = size * 5
            dlight.Size = size
            dlight.DieTime = CurTime() + 1

            dlight.noworld = noworld
            dlight.nomodel = self:GetLightModels()
        end

        self:SetNextClientThink(CurTime())
    end

    self:NextThink(CurTime() + 0.1)
    return true
end

function ENT:GetOverlayText()
    return self:GetPlayerName()
end

local matLight = Material("sprites/light_ignorez")
local colSprite = Color(255, 255, 255, 255)
local colGlow = Color(255, 255, 255, 64)
function ENT:DrawEffects()
    if !self:GetOn() then return end

    local LightPos = self:GetPos()
    if LightPos:DistToSqr(EntGetPos(LocalPlayer())) > 10000 then return end

    local Visibile = util.PixelVisible(LightPos, 4, self.PixVis)
    if !Visibile or Visibile < 0.1 then return end

    local c = self:GetColor()
    colSprite.a = 255 * Visibile
    local up = self:GetAngles():Up()

    render.SetMaterial(matLight)
    render.DrawSprite(LightPos - up * 2, 8, 8, colSprite)
    render.DrawSprite(LightPos - up * 4, 8, 8, colSprite)
    render.DrawSprite(LightPos - up * 6, 8, 8, colSprite)
    colGlow.r = c.r
    colGlow.g = c.g
    colGlow.b = c.b
    render.DrawSprite(LightPos - up * 5, 64, 64, colGlow)
end

ENT.WantsTranslucency = true
function ENT:DrawTranslucent(flags)
    if self:GetPos():DistToSqr(EntGetPos(LocalPlayer())) <= 10000 then
        BaseClass.DrawTranslucent(self, flags)
        self:DrawEffects()
    end
end

