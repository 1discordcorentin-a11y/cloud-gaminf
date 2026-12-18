-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/sh_giant_spire.lua
local G = MutinyXmas.Giant
local spire = {
    Type = "anim", Base = "base_anim", PrintName = "Rime spire",
    Spawnable = false, DoNotDuplicate = true, PhysgunDisabled = true,
    RenderGroup = RENDERGROUP_BOTH, BaseIntegrity = 6000
}

local foot = 53
local height = 108.2
local riseTime, settleTime = 2.8, 1.6
local up = Vector(0, 0, 1)

local function ease(x)
    x = math.Clamp(x, 0, 1)
    return x * x * (3 - 2 * x)
end

function spire:SetupDataTables()
    self:NetworkVar("Int", 0, "Fractures")
    self:NetworkVar("Float", 0, "RiseAt")
    self:NetworkVar("Float", 1, "BreachAt")
end

function spire:Growth(now)
    local born = self:GetRiseAt()
    if born <= 0 then return 0 end
    local rise = ease((now - born - .25) / riseTime)
    local breach = self:GetBreachAt()
    return breach > 0 and math.min(rise, ease((breach - now) / settleTime)) or rise
end

if SERVER then
    function spire:Initialize()
        self:SetModel(G.Cfg().IcicleModel)
        self:SetMoveType(MOVETYPE_NONE)
        self:SetCollisionGroup(COLLISION_GROUP_WEAPON)
        self:SetSolid(SOLID_NONE)
        self:SetRiseAt(math.max(CurTime(), .0001))
        self:SetUseType(CONTINUOUS_USE)
        self:SetMaxHealth(self.BaseIntegrity)
        self:SetHealth(self.BaseIntegrity)
    end

    function spire:Think()
        local now = CurTime()
        local h = self:Growth(now)
        local radius = 12 * h * (2 - h)
        self:SetCollisionBounds(Vector(-radius, -radius, -foot), Vector(radius, radius, height * h - foot))
        self:SetSolid(h * height >= 2 and SOLID_BBOX or SOLID_NONE)
        local breach = self:GetBreachAt()
        self:NextThink(h == 1 and breach > 0 and breach - settleTime or now + .03)
        return true
    end

    function spire:Use(ply)
        if not IsValid(ply) or not ply:IsPlayer() or self:NearestPoint(ply:EyePos()):DistToSqr(ply:EyePos()) > 110 ^ 2 then return end
        if CurTime() < (ply.MutinyRimeStrike or 0) then return end
        if G.StrikeSpire(self, ply, 70) then ply.MutinyRimeStrike = CurTime() + .46 end
    end

    function spire:OnTakeDamage(dmg)
        if dmg:GetDamage() > 0 then G.StrikeSpire(self, dmg:GetAttacker(), dmg:GetDamage()) end
    end
else
    local glow = Material("sprites/light_glow02_add")
    local line = Material("sprites/physbeam")
    local fissure = Color(145, 239, 252)

    function spire:Initialize()
        self:SetRenderBounds(Vector(-46, -46, -foot - 5), Vector(46, 46, height - foot + 5))
        self:DrawShadow(false)
        self.SeenAt = CurTime()
    end

    hook.Add("NotifyShouldTransmit", "MutinyXmas.RimeSpire", function(ent, transmitting)
        if transmitting and ent:GetClass() == "mutiny_xmas_rime_spire" then ent.SeenAt = CurTime() end
    end)

    function spire:DrawCrystal(h)
        if h <= 0 then return end
        if self.DrawnGrowth ~= h then
            local width = 3 * h * (2 - h)
            local m = self.CrystalTransform or Matrix()
            m:SetScale(Vector(width, width, 3 * h))
            m:SetTranslation(up * (foot * (h - 1)))
            self:EnableMatrix("RenderMultiply", m)
            self.CrystalTransform, self.DrawnGrowth = m, h
        end
        self:DrawModel()
    end

    function spire:Visibility(now)
        self.SeenAt = self.SeenAt or now
        return ease((now - self.SeenAt) / .4)
    end

    function spire:Draw()
        local now = CurTime()
        if self:Visibility(now) == 1 then self:DrawCrystal(self:Growth(now)) end
    end

    function spire:DrawTranslucent()
        local t = CurTime()
        local visibility = self:Visibility(t)
        local h = self:Growth(t)
        if visibility > 0 and visibility < 1 and h > 0 then
            local blend = render.GetBlend()
            render.SetBlend(visibility * blend)
            self:DrawCrystal(h)
            render.SetBlend(blend)
        end
        local p = self:GetPos()
        local distance = EyePos():Distance(p)
        local born, breach = self:GetRiseAt(), self:GetBreachAt()
        if born <= 0 or distance >= 2000 then return end
        local glowAmount = ease((t - born) / 1.1) * visibility
        if breach > 0 then glowAmount = glowAmount * ease((breach - t) / settleTime) end
        glowAmount = glowAmount * ease((2000 - distance) / 400)
        if glowAmount <= 0 then return end
        local k = self:GetFractures()
        local seed = self:EntIndex() * 1.17
        local base = p - up * foot
        render.SetMaterial(glow)
        local light = (16 + k * 6 + math.sin(seed + t * (2 + k)) * 3) * (.25 + .75 * glowAmount)
        fissure.a = 210 * glowAmount
        render.DrawSprite(base + up * (2 + 5 * h), light * 2, light, fissure)
        if k == 0 or distance >= 1100 or h <= 0 then return end
        fissure.a = 255 * glowAmount * ease((1100 - distance) / 200)
        local width = h * (2 - h)
        render.SetMaterial(line)
        for i = 1, k * 2 do
            local a = seed + i * 1.7
            local dir = Vector(math.cos(a), math.sin(a), 0)
            local side = Vector(-dir.y, dir.x, 0)
            local low = base + dir * (11 * width) + up * (4 * h)
            local mid = base + (dir * 10 + side * 3) * width + up * ((20 + i * 4) * h)
            local high = base + (dir * 6 - side * 2) * width + up * ((38 + i * 10) * h)
            render.DrawBeam(low, mid, 2.1, 0, .5, fissure)
            render.DrawBeam(mid, high, 1.4, .5, 1, fissure)
        end
    end
end

scripted_ents.Register(spire, "mutiny_xmas_rime_spire")

