-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_xmas_snowball/cl_init.lua
include("shared.lua")

local DEBUG_WHITE = Material("models/debug/debugwhite")
local DUST = "particle/snow"
local PUFF = "particle/smokesprites_0001"
local SNOW_TINT = { 226, 233, 240 }

local function SnowMaterial()
    local S = MutinyXmas and MutinyXmas.Snowball
    if S and S.Material then return S.Material() end

    return DEBUG_WHITE
end

local trail

local function Trail(pos)
    if not trail or not trail:IsValid() then
        trail = ParticleEmitter(pos, false)
        if not trail then return end
    end

    trail:SetPos(pos)

    return trail
end

function ENT:Initialize()
    self:SetRenderBounds(Vector(-96, -96, -96), Vector(96, 96, 96))
    self.SpinP = math.Rand(-600, 600)
    self.SpinY = math.Rand(-400, 400)
    self.NextDust = 0
end

function ENT:Draw()
    local launched = self:GetLaunchTime()
    local t = CurTime() - launched
    local pos = launched > 0 and self:FlightPos(t) or self:GetPos()

    self:SetRenderOrigin(pos)
    self:SetRenderAngles(Angle(t * (self.SpinP or 0), t * (self.SpinY or 0), 0))
    self:SetupBones()

    render.MaterialOverride(SnowMaterial())
    self:DrawModel()
    render.MaterialOverride()

    self:SetRenderOrigin()
    self:SetRenderAngles()

    local now = RealTime()
    if now < (self.NextDust or 0) or launched <= 0 then return end
    self.NextDust = now + 0.045

    local em = Trail(pos)
    if not em then return end

    local p = em:Add(DUST, pos + VectorRand() * 1.5)
    if not p then return end

    p:SetVelocity(VectorRand() * 10)
    p:SetGravity(Vector(0, 0, -60))
    p:SetAirResistance(40)
    p:SetDieTime(math.Rand(0.25, 0.45))
    p:SetStartAlpha(150)
    p:SetEndAlpha(0)
    p:SetStartSize(math.Rand(0.9, 1.6))
    p:SetEndSize(0.4)
    p:SetRoll(math.Rand(-math.pi, math.pi))
    p:SetColor(SNOW_TINT[1], SNOW_TINT[2], SNOW_TINT[3])
    p:SetLighting(false)
end

local EFFECT = {}

local BODY = "physics/body/body_medium_impact_soft%d.wav"
local CRUNCH = "player/footsteps/sand%d.wav"

function EFFECT:Init(data)
    local pos = data:GetOrigin()
    local normal = data:GetNormal()
    local scale = math.Clamp(data:GetScale(), 0.4, 2)
    local flags = data:GetFlags()
    local onPlayer = bit.band(flags, 1) ~= 0
    local quiet = bit.band(flags, 2) ~= 0

    if normal:IsZero() then normal = Vector(0, 0, 1) end

    if not quiet then
        if onPlayer then
            sound.Play(string.format(BODY, math.random(1, 7)), pos, 68, math.random(112, 126), 0.5)
        end

        sound.Play(string.format(CRUNCH, math.random(1, 4)), pos, onPlayer and 70 or 64, math.random(84, 98), onPlayer and 0.9 or 0.65)
    end

    local em = ParticleEmitter(pos, false)
    if not em then return end

    for _ = 1, math.Round(7 * scale) do
        local p = em:Add(PUFF, pos + VectorRand() * 2)
        if p then
            local dir = normal * math.Rand(0.4, 1) + VectorRand() * 0.8
            dir:Normalize()

            p:SetVelocity(dir * math.Rand(30, 110) * scale)
            p:SetAirResistance(150)
            p:SetGravity(Vector(0, 0, -45))
            p:SetDieTime(math.Rand(0.7, 1.3))
            p:SetStartAlpha(math.Rand(150, 205))
            p:SetEndAlpha(0)
            p:SetStartSize(math.Rand(3, 6) * scale)
            p:SetEndSize(math.Rand(16, 26) * scale)
            p:SetRoll(math.Rand(0, 360))
            p:SetRollDelta(math.Rand(-1, 1))
            p:SetColor(SNOW_TINT[1], SNOW_TINT[2], SNOW_TINT[3])
            p:SetLighting(false)
        end
    end

    for _ = 1, math.Round(14 * scale) do
        local p = em:Add(DUST, pos)
        if p then
            local dir = normal + VectorRand() * 0.9
            dir:Normalize()

            local size = math.Rand(0.9, 2.2)
            p:SetVelocity(dir * math.Rand(70, 210) * scale + Vector(0, 0, math.Rand(20, 70)))
            p:SetGravity(Vector(0, 0, -600))
            p:SetAirResistance(20)
            p:SetDieTime(math.Rand(0.45, 0.95))
            p:SetStartAlpha(255)
            p:SetEndAlpha(0)
            p:SetStartSize(size)
            p:SetEndSize(size * 0.6)
            p:SetRoll(math.Rand(-math.pi, math.pi))
            p:SetRollDelta(math.Rand(-6, 6))
            p:SetColor(240, 244, 248)
            p:SetCollide(true)
            p:SetBounce(0.15)
            p:SetLighting(false)
        end
    end

    em:Finish()
end

function EFFECT:Think()
    return false
end

function EFFECT:Render()
end

effects.Register(EFFECT, "mutiny_xmas_snowburst")

