-- oink.industries
-- lua source: addons/mutiny/lua/effects/mutiny_meltdown/init.lua
EFFECT.FireMat = "effects/fire_cloud1"
EFFECT.SmokeMat = "particle/particle_smokegrenade"

function EFFECT:Init(data)
    local pos = data:GetOrigin()
    self.Pos = pos
    self.DieTime = CurTime() + 6
    self.LightTime = CurTime() + 5

    local ed = EffectData()
    ed:SetOrigin(pos)
    ed:SetScale(2)
    util.Effect("Explosion", ed)

    local emitter = ParticleEmitter(pos)
    if emitter then
        for _ = 1, 26 do
            local p = emitter:Add(self.FireMat, pos + VectorRand() * 36)
            if p then
                p:SetVelocity(VectorRand() * 110 + Vector(0, 0, math.random(90, 230)))
                p:SetDieTime(math.Rand(1.4, 2.8))
                p:SetStartAlpha(230)
                p:SetEndAlpha(0)
                p:SetStartSize(math.random(40, 85))
                p:SetEndSize(math.random(130, 210))
                p:SetColor(255, math.random(120, 200), math.random(40, 90))
                p:SetGravity(Vector(0, 0, 80))
                p:SetAirResistance(60)
                p:SetRoll(math.Rand(0, 360))
                p:SetRollDelta(math.Rand(-2, 2))
            end
        end

        for a = 0, 345, 15 do
            local dir = Vector(math.cos(math.rad(a)), math.sin(math.rad(a)), 0)
            local p = emitter:Add(self.SmokeMat, pos + dir * 28)
            if p then
                p:SetVelocity(dir * math.random(70, 150) + Vector(0, 0, math.random(40, 120)))
                p:SetDieTime(math.Rand(2.2, 4.0))
                p:SetStartAlpha(170)
                p:SetEndAlpha(0)
                p:SetStartSize(math.random(50, 90))
                p:SetEndSize(math.random(160, 260))
                local g = math.random(38, 64)
                p:SetColor(g, g, g)
                p:SetGravity(Vector(0, 0, 35))
                p:SetAirResistance(80)
                p:SetRoll(math.Rand(0, 360))
                p:SetRollDelta(math.Rand(-1, 1))
            end
        end

        emitter:Finish()
    end

    local sd = EffectData()
    sd:SetOrigin(pos)
    sd:SetMagnitude(2)
    sd:SetScale(2)
    sd:SetRadius(3)
    util.Effect("Sparks", sd)
end

function EFFECT:Think()
    local ct = CurTime()
    if ct < self.LightTime then
        local dl = DynamicLight(self:EntIndex())
        if dl then
            dl.pos = self.Pos
            dl.r = 120
            dl.g = 255
            dl.b = 90
            dl.brightness = 4
            dl.Decay = 1000
            dl.Size = 360 + math.sin(ct * 8) * 40
            dl.DieTime = ct + 0.1
        end
    end
    return ct < self.DieTime
end

function EFFECT:Render()
end

