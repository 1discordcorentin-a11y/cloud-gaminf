-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_xmas_present/cl_init.lua
include("shared.lua")

local UP = Vector(0, 0, 1)
local SMOKE = "particle/particle_smokegrenade"
local FLAKE = "particle/snow"
local PlayerMeta = FindMetaTable("Player")

local fallback

local function Cfg()
    return MutinyXmas and MutinyXmas.Config and MutinyXmas.Config.Presents
end

local function Fallback()
    if IsValid(fallback) then return fallback end

    local cfg = Cfg()
    if not cfg then return nil end

    fallback = ClientsideModel(cfg.FallbackModel, RENDERGROUP_OPAQUE)
    if not IsValid(fallback) then return nil end

    fallback:SetNoDraw(true)

    return fallback
end

function ENT:Initialize()
    self.Seed = (self:EntIndex() % 97) * 0.731
    self.Landed = self:GetLandAt() <= CurTime() - 0.3
    self.NextTwinkle = CurTime() + math.Rand(0.2, 1.5)
end

function ENT:MissingModel()
    if self.Missing == nil or self.MissingFor ~= self:GetModel() then
        self.MissingFor = self:GetModel()
        self.Missing = not file.Exists(self.MissingFor, "GAME")
    end

    return self.Missing
end

function ENT:State()
    if IsValid(self:GetCarrier()) then return "carry" end
    if CurTime() < self:GetLandAt() then return "fall" end

    return "ground"
end

function ENT:Think()
    local state = self:State()

    local radius = state == "fall" and 60 + self:GetNW2Vector("MutinyXmas.RackOffset", vector_origin):Length2D() or 0
    if state ~= self.BoundsState or radius ~= self.FallRadius then
        self.BoundsState = state
        self.FallRadius = radius

        if state == "carry" then
            self:SetRenderBounds(Vector(-80, -80, -90), Vector(80, 80, 90))
        elseif state == "fall" then
            local h = self:GetFallHeight() + 60
            self:SetRenderBounds(Vector(-radius, -radius, -8), Vector(radius, radius, h))
        else
            self:SetRenderBounds(self:OBBMins() - Vector(4, 4, 4), self:OBBMaxs() + Vector(4, 4, 8))
        end
    end

    self:SetNextClientThink(CurTime() + 0.15)

    return true
end

function ENT:CarryPose(ply)
    local base
    local bone = ply:LookupBone("ValveBiped.Bip01_Spine2")

    if bone then
        local m = ply:GetBoneMatrix(bone)
        if m then base = m:GetTranslation() end
    end

    base = base or (ply:GetPos() + Vector(0, 0, 44))

    local body = ply:IsPlayer() and PlayerMeta.GetRenderAngles
    local yaw = (body and body(ply) or ply:GetAngles()).y
    local fwd = Angle(0, yaw, 0):Forward()
    local slot = math.max(1, self:GetSlot())
    local pos = base + fwd * 14 - UP * 10 + UP * ((slot - 1) * 15)

    return pos, Angle(0, yaw + 90, 0)
end

function ENT:DrawPresent(pos, ang)
    if self:MissingModel() then
        local model = Fallback()
        if not IsValid(model) then return end

        local col = self:GetColor()
        local r, g, b = render.GetColorModulation()

        model:SetPos(pos or self:GetPos())
        model:SetAngles(ang or self:GetAngles())
        model:SetupBones()

        render.SetColorModulation(col.r / 255, col.g / 255, col.b / 255)
        model:DrawModel()
        render.SetColorModulation(r, g, b)

        return
    end

    if not pos then
        self:DrawModel()
        return
    end

    self:SetRenderOrigin(pos)
    self:SetRenderAngles(ang)
    self:SetupBones()
    self:DrawModel()
    self:SetRenderOrigin()
    self:SetRenderAngles()
    self:SetupBones()
end

function ENT:Puff(pos)
    local emitter = ParticleEmitter(pos, false)
    if not emitter then return end

    for _ = 1, 8 do
        local p = emitter:Add(SMOKE, pos + Vector(math.Rand(-6, 6), math.Rand(-6, 6), 3))
        if p then
            local dir = Angle(0, math.Rand(0, 360), 0):Forward()
            p:SetVelocity(dir * math.Rand(40, 90) + UP * math.Rand(10, 30))
            p:SetAirResistance(120)
            p:SetDieTime(math.Rand(0.7, 1.2))
            p:SetStartAlpha(110)
            p:SetEndAlpha(0)
            p:SetStartSize(math.Rand(4, 7))
            p:SetEndSize(math.Rand(16, 24))
            p:SetRoll(math.Rand(0, 360))
            p:SetRollDelta(math.Rand(-1, 1))
            p:SetColor(236, 242, 248)
            p:SetLighting(false)
        end
    end

    for _ = 1, 6 do
        local p = emitter:Add(FLAKE, pos + UP * 4)
        if p then
            p:SetVelocity(VectorRand() * 50 + UP * 60)
            p:SetGravity(Vector(0, 0, -160))
            p:SetDieTime(math.Rand(0.6, 1))
            p:SetStartAlpha(220)
            p:SetEndAlpha(0)
            p:SetStartSize(1.4)
            p:SetEndSize(0.6)
            p:SetColor(240, 245, 250)
            p:SetLighting(false)
        end
    end

    emitter:Finish()
end

function ENT:OnLanded()
    local lp = LocalPlayer()
    if not IsValid(lp) or lp:GetPos():DistToSqr(self:GetPos()) > 2000 * 2000 then return end

    self:Puff(self:GetPos())

    local cfg = Cfg()
    if cfg then
        self:EmitSound(string.format(cfg.Sounds.Land, math.random(1, cfg.Sounds.LandCount)), 62, math.random(95, 110), 0.7)
    end
end

function ENT:Twinkle(now)
    if now < self.NextTwinkle then return end

    local gold = self:GetTier() == 3
    self.NextTwinkle = now + (gold and math.Rand(0.5, 0.9) or math.Rand(1.4, 2.4))

    local lp = LocalPlayer()
    if not IsValid(lp) or lp:GetPos():DistToSqr(self:GetPos()) > 1200 * 1200 then return end

    local top = self:GetPos() + UP * (self:OBBMaxs().z + 2)
    local emitter = ParticleEmitter(top, false)
    if not emitter then return end

    local col = self:GetColor()

    for _ = 1, gold and 3 or 2 do
        local p = emitter:Add(FLAKE, top + Vector(math.Rand(-8, 8), math.Rand(-8, 8), math.Rand(0, 6)))
        if p then
            p:SetVelocity(UP * math.Rand(10, 24))
            p:SetDieTime(math.Rand(0.6, 1.1))
            p:SetStartAlpha(255)
            p:SetEndAlpha(0)
            p:SetStartSize(gold and 1.6 or 1.2)
            p:SetEndSize(0)
            p:SetRoll(math.Rand(0, 360))
            p:SetRollDelta(math.Rand(-2, 2))
            p:SetColor(math.min(255, col.r + 40), math.min(255, col.g + 40), math.min(255, col.b + 40))
            p:SetLighting(false)
        end
    end

    emitter:Finish()
end

function ENT:Draw()
    local carrier = self:GetCarrier()

    if IsValid(carrier) then
        if carrier == LocalPlayer() and not carrier:ShouldDrawLocalPlayer() then return end
        if carrier:IsDormant() or not carrier:Alive() then return end

        self.Landed = true
        self:DrawPresent(self:CarryPose(carrier))
        return
    end

    local now = CurTime()
    local land = self:GetLandAt()

    if now < land then
        local fall = math.max(self:GetFallTime(), 0.1)
        local left = math.Clamp((land - now) / fall, 0, 1)
        local seed = self.Seed or 0
        local base = self:GetPos()
        local pos = MutinyXmas.FallingParcel(base, self:GetNW2Vector("MutinyXmas.RackOffset", vector_origin), self:GetFallHeight(), left, seed, now)
        local yaw = self:GetAngles().y + left * fall * 120
        local ang = Angle(math.sin(now * 2.3 + seed) * 24 * left, yaw, math.cos(now * 1.7 + seed) * 24 * left)

        self.Landed = false
        self:DrawPresent(pos, ang)
        return
    end

    if not self.Landed then
        self.Landed = true
        self:OnLanded()
    end

    self:DrawPresent()
    self:Twinkle(now)
end

