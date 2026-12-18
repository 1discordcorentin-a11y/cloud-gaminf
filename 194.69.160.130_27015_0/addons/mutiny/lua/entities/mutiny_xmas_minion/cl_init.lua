-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_xmas_minion/cl_init.lua
include("shared.lua")

local up = Vector(0, 0, 1)
local ring = {}
for i = 0, 28 do
    local a = i * math.pi / 14
    ring[i] = Vector(math.cos(a), math.sin(a), 0)
end

local frost = CreateMaterial("mutiny_retinue_frost", "UnlitGeneric", {
    ["$basetexture"] = "nature/snowfloor001a", ["$vertexcolor"] = "1", ["$vertexalpha"] = "1", ["$translucent"] = "1", ["$nocull"] = "1",
})
local snowcoat = CreateMaterial("mutiny_retinue_snowcoat", "VertexLitGeneric", {
    ["$basetexture"] = "nature/snowfloor001a", ["$model"] = "1", ["$halflambert"] = "1", ["$color2"] = "[0.94 0.97 1]",
})
local icecap = CreateMaterial("mutiny_retinue_icecap", "VertexLitGeneric", {
    ["$basetexture"] = "nature/snowfloor001a", ["$model"] = "1", ["$halflambert"] = "1", ["$color2"] = "[0.56 0.74 0.92]",
    ["$envmap"] = "env_cubemap", ["$envmaptint"] = "[0.3 0.38 0.46]",
})
local tone = Color(255, 255, 255, 255)
local function shade(r, g, b, a)
    tone.r, tone.g, tone.b, tone.a = r, g, b, a
    return tone
end

local function hash(a, b)
    local x = math.sin(a * 12.9898 + (b or 0) * 78.233) * 43758.5453
    return x - math.floor(x)
end

local props, retry = {}, {}
local models = {
    shard = "models/zerochain/props_christmas/zpn_icicle.mdl",
    parcel = "models/zerochain/props_christmas/zpn_presentbomb.mdl",
}

local function clearProps()
    for _, prop in pairs(props) do if IsValid(prop) then prop:Remove() end end
    props, retry = {}, {}
end

local LINGER = {[2] = 4, [4] = 3}

local function lingering(self, id)
    return self:GetWindup() > 0 or self:GetLastStrike() > CurTime() - (LINGER[id] or .75)
end
local shutdown = hook.GetTable().ShutDown
if shutdown and shutdown["MutinyXmas.MinionProps"] then shutdown["MutinyXmas.MinionProps"]() end
hook.Add("ShutDown", "MutinyXmas.MinionProps", clearProps)

function ENT:UpdateFXBounds()
    local role = self:RoleData()
    local wide = lingering(self, self:GetFrostRole())
    self.WideBounds = wide
    local extent = wide and role.reach + role.radius + 32 or 100
    if self:GetFrostRole() == 3 then extent = math.max(extent, 360) end
    self:SetRenderBounds(Vector(-extent,-extent,-extent),Vector(extent,extent,extent))
end

function ENT:Initialize()
    self:UpdateFXBounds()
end

function ENT:OnReloaded()
    self:UpdateFXBounds()
    self.DecorRole = nil
end

function ENT:Think()
    local id = self:GetFrostRole()
    if id == 0 then return end
    local now = CurTime()
    self:SetNextClientThink(now + 0.18)
    local wide = lingering(self, id)
    if self.DecorRole ~= id or wide ~= self.WideBounds then
        self.DecorRole = id
        self:UpdateFXBounds()
    end
    for key,path in pairs(models) do
        if not IsValid(props[key]) and (key == "shard" or id == 4) and now >= (retry[key] or 0) then
            retry[key] = now + 8
            if file.Exists(path, "GAME") then
                local prop = ClientsideModel(path, RENDERGROUP_OPAQUE)
                if IsValid(prop) then prop:SetNoDraw(true) props[key] = prop end
            end
        end
    end
    return true
end

local function drawProp(key, pos, angle, scale)
    local prop = props[key]
    if not IsValid(prop) then return end
    prop:SetPos(pos)
    prop:SetAngles(angle)
    if prop:GetModelScale() ~= scale then prop:SetModelScale(scale, 0) end
    prop:SetupBones()
    prop:DrawModel()
end

local function iceSpine(base, tip, scale)
    local axis = (tip - base):Angle()
    axis:RotateAroundAxis(axis:Right(), -90)
    drawProp("shard", (base + tip) * 0.5, axis, scale)
end

local function animate(self, id, wind, role)
    local clip
    if id == 2 then clip = wind > 0 and "steal" or self:GetMoving() and "chase_loop" or "idle"
    else clip = wind > 0 and "idle" or self:GetBraceUntil() > CurTime() and "munch" or self:GetMoving() and "walk" or "idle" end
    if self.FrostClip ~= clip then
        self.FrostClip = clip
        self.FrostSeq = self:LookupSequence(clip)
        self.FrostDuration = math.max(self:SequenceDuration(self.FrostSeq), .1)
        self.ClipEpoch = CurTime()
    end
    if self.FrostSeq < 0 then return end
    if self:GetSequence() ~= self.FrostSeq then self:ResetSequence(self.FrostSeq) end
    if wind > 0 and id == 2 then self:SetCycle(1 - math.Clamp((wind - CurTime()) / role.windup, 0, 1))
    elseif id == 3 and self:GetBraceUntil() > CurTime() then self:SetCycle(.53+.045*math.sin(CurTime()*4))
    else self:SetCycle(((CurTime() - self.ClipEpoch) / self.FrostDuration) % 1) end
end

local function puff(pos, count, spread, lift, size, alpha)
    local emitter = ParticleEmitter(pos)
    if not emitter then return end
    for _ = 1, count do
        local dir = VectorRand()
        dir.z = math.abs(dir.z) * 0.6
        local p = emitter:Add("particle/smokesprites_000" .. math.random(1, 9), pos + dir * 8)
        if p then
            p:SetVelocity(dir * spread + up * lift)
            p:SetDieTime(math.Rand(0.6, 1.1))
            p:SetStartAlpha(alpha)
            p:SetEndAlpha(0)
            p:SetStartSize(size * 0.3)
            p:SetEndSize(size)
            p:SetRoll(math.Rand(0, 360))
            p:SetColor(234, 242, 250)
            p:SetAirResistance(90)
        end
    end
    emitter:Finish()
end

local function chips(pos, dir, count, speed)
    local emitter = ParticleEmitter(pos)
    if not emitter then return end
    for _ = 1, count do
        local p = emitter:Add("effects/fleck_glass" .. math.random(1, 3), pos)
        if p then
            p:SetVelocity(dir * math.Rand(0.2, 1) * speed + VectorRand() * speed * 0.5)
            p:SetDieTime(math.Rand(0.5, 1.1))
            p:SetStartAlpha(255)
            p:SetEndAlpha(0)
            p:SetStartSize(math.Rand(2, 5))
            p:SetEndSize(0.5)
            p:SetRoll(math.Rand(0, 360))
            p:SetRollDelta(math.Rand(-8, 8))
            p:SetColor(206, 234, 250)
            p:SetGravity(Vector(0, 0, -620))
            p:SetCollide(true)
            p:SetBounce(0.2)
        end
    end
    emitter:Finish()
end

local function flake(self, pos, vel, size)
    local emitter = self.FlakeEmitter
    if not emitter then
        emitter = ParticleEmitter(pos)
        if not emitter then return end
        self.FlakeEmitter = emitter
    end
    emitter:SetPos(pos)
    for _ = 1, 2 do
        local p = emitter:Add("particle/snow", pos + VectorRand() * 4)
        if p then
            p:SetVelocity(vel + VectorRand() * 18)
            p:SetDieTime(math.Rand(0.4, 0.8))
            p:SetStartAlpha(230)
            p:SetEndAlpha(0)
            p:SetStartSize(size)
            p:SetEndSize(0.4)
            p:SetColor(246, 251, 255)
            p:SetGravity(Vector(0, 0, -220))
        end
    end
end

local function every(self, key, gap, now)
    if now < (self[key] or 0) then return false end
    self[key] = now + gap
    return true
end

local RUNNER_CRACKS = {0.3, 0.55, 0.8}

local function crackle(self, f, pos)
    local stage = self.RunnerStage or 0
    local edge = RUNNER_CRACKS[stage + 1]
    if not edge or f < edge then return end
    self.RunnerStage = stage + 1
    local a = math.Rand(0, math.pi * 2)
    local out = Vector(math.cos(a), math.sin(a), 0)
    local at = pos + out * 12 + up * (14 + stage * 7)
    chips(at, out + up * 0.4, 5 + stage * 2, 120)
    puff(at, 1, 10, -40, 18, 120)
    sound.Play("physics/glass/glass_impact_bullet" .. math.random(1, 4) .. ".wav", at, 74, 92 + stage * 14, 0.6)
end

local function plant(self, goal, start)
    local dir = goal - start
    dir.z = 0
    if dir:LengthSqr() < 1 then return end
    dir:Normalize()
    local stick = (up * 0.9 - dir):GetNormalized()
    local side = dir:Cross(up)
    self.Planted = self.Planted or {}
    if #self.Planted >= 4 then table.remove(self.Planted, 1) end
    self.Planted[#self.Planted + 1] = {pos = Vector(goal), stick = stick, side = side, at = CurTime()}
end

local function planted(self, now)
    local keep = false
    for _, p in ipairs(self.Planted) do
        local age = now - p.at
        if age < 4 then
            keep = true
            local sink = math.Clamp((age - 3.3) / 0.7, 0, 1)
            local base = p.pos - p.stick * (12 + 40 * sink)
            iceSpine(base, base + p.stick * 46, 1.5)
            for k = -1, 1, 2 do
                local foot = p.pos + p.side * k * (10 + 3 * k) - up * 30 * sink
                iceSpine(foot, foot + (up + p.side * k * 0.7):GetNormalized() * 15, 0.55 + 0.1 * k)
            end
        end
    end
    if not keep then self.Planted = nil end
end

local function bossAnchor(boss)
    local id = boss:LookupBone("hip_jnt") or boss:LookupBone("shoulder_jnt")
    local m = id and boss:GetBoneMatrix(id)
    return m and m:GetTranslation() or boss:GetPos() + up * 190
end

local function tether(self, boss, now)
    local from = self:GetPos() + up * 30 - self:GetForward() * 6
    local to = bossAnchor(boss)
    local length = from:Distance(to)
    if length < 20 then return end
    local slack = 26 + length * 0.11
    local seed = self:EntIndex()
    local points = {}
    for n = 0, 10 do
        local f = n / 10
        local p = LerpVector(f, from, to)
        p.z = p.z - slack * 4 * f * (1 - f) * (1 + 0.06 * math.sin(now * 1.5 + seed))
        points[n] = p
    end
    render.SetMaterial(frost)
    render.StartBeam(11)
    for n = 0, 10 do render.AddBeam(points[n], 8 + math.sin(n * 1.9 + seed) * 1.6, n * 1.1, shade(156, 196, 226, 245)) end
    render.EndBeam()
    render.StartBeam(11)
    for n = 0, 10 do render.AddBeam(points[n] + up * 0.8, 3, n * 1.4, shade(244, 251, 255, 235)) end
    render.EndBeam()
    for n = 1, 5 do
        local p = points[n * 2 - (hash(seed, n) > 0.5 and 0 or 1)]
        iceSpine(p - up * 2, p - up * (16 + 22 * hash(seed, n + 10)), 0.5 + 0.4 * hash(seed, n + 20))
    end
    return points
end

local function unstrung(points)
    if not points then return end
    for n = 1, 10, 3 do chips(points[n], up * -1, 4, 90) end
    sound.Play("physics/glass/glass_sheet_break" .. math.random(1, 3) .. ".wav", points[5], 82, math.random(92, 108), 0.7)
end

local function ribbon(self, start, aim, flight, now)
    local lob = MutinyXmas.Giant.MinionLob
    render.SetMaterial(frost)
    for band = 1, 2 do
        render.StartBeam(9)
        for n = 0, 8 do
            local f = math.max(0, flight - n * 0.034)
            local p = lob(start, aim, f)
            local sway = math.sin(now * 9 + n * 0.9) * n * 1.1
            local side = Vector(aim.y - start.y, start.x - aim.x, 0):GetNormalized()
            local at = p + side * sway + up * math.sin(now * 7 + n * 1.3) * n * 0.5
            local w = band == 1 and 5.2 * (1 - n / 9) + 0.4 or 1.4 * (1 - n / 9)
            render.AddBeam(at + (band == 2 and up * 1.2 or vector_origin), w, n * 0.5, band == 1 and shade(186, 34, 44, 235) or shade(246, 206, 120, 230))
        end
        render.EndBeam()
    end
end

function ENT:Draw()
    local id = self:GetFrostRole()
    if id == 0 or self:GetBorn() <= 0 then return end
    local wind = self:GetWindup()
    local role = self:RoleData()
    local now = CurTime()
    local rise = math.Clamp((now-self:GetBorn())/self:GiantCfg().Minions.Rise,0,1)
    local f = wind > 0 and 1 - math.Clamp((wind - now) / role.windup, 0, 1) or 0
    local hop = id == 4 and wind <= 0 and self:GetMoving() and math.abs(math.sin(now * 7 + self:EntIndex())) or 0
    if rise < 1 or hop > 0 or wind > 0 and id ~= 2 then
        local m = Matrix()
        if rise < 1 then
            local lift = math.max(.015,rise*rise*(3-2*rise))
            m:Scale(Vector(.32+.68*lift,.32+.68*lift,lift))
        elseif id == 4 then
            local squat = wind > 0 and math.sin(math.pi*f) or -0.45 * hop
            if hop > 0 then m:Translate(up * hop * 15) end
            m:Scale(Vector(1+.22*squat,1+.22*squat,1-.31*squat))
        elseif id == 3 then
            local rear = f < .8 and math.sin(f / .8 * math.pi * .5) or 1 - ((f - .8) / .2) ^ 2
            local heel = Vector(-30, 0, 0)
            m:Translate(heel)
            m:Rotate(Angle(-30 * rear, 0, 0))
            m:Translate(-heel)
        else
            local swell = 1 + .1 * f
            m:Rotate(Angle(20 * f * f * (3 - 2 * f), 0, 0))
            m:Scale(Vector(swell, swell, swell))
        end
        self:EnableMatrix("RenderMultiply", m)
        self.FrostSwollen = true
    elseif self.FrostSwollen then
        self:DisableMatrix("RenderMultiply")
        self.FrostSwollen = nil
    end
    if wind <= 0 then self.RunnerStage = nil end
    if id == 2 or id == 3 then animate(self,id,wind,role) end
    if id == 2 then
        render.MaterialOverrideByIndex(0, icecap)
        render.MaterialOverrideByIndex(1, snowcoat)
        self:DrawModel()
        render.MaterialOverrideByIndex()
    else
        self:DrawModel()
    end

    local pos = self:GetPos()
    if self.Planted then planted(self, now) end
    local far = pos:DistToSqr(EyePos())
    if far > 3500^2 then return end
    if rise < 1 and not self.Emerged then
        self.Emerged = true
        puff(pos - up * (role.hover - 34), 6, 90, 46, 64, 130)
        chips(pos - up * (role.hover - 30), up, 5, 170)
    end
    if rise < .4 then return end

    local left = self:GetStaggerUntil() - now
    if left > 0 then
        local grow = math.min(1, left * 4)
        local seed = self:EntIndex()
        for i = 0, 3 do
            local d = ring[math.floor(i * 7 + hash(seed, i) * 5 + seed) % 28]
            local size = 0.7 + 0.7 * hash(seed, i + 40)
            local foot = pos - up * (role.hover - 2) + d * (11 + id * 3 + 6 * hash(seed, i + 60))
            iceSpine(foot, foot + d * 12 * grow * size + up * (34 + id * 7) * grow * size, (1 + id * 0.14) * grow * size)
        end
    end

    local side, forward = self:GetRight(), self:GetForward()
    if id == 2 then
        self.LanceHand = self.LanceHand or self:LookupBone("l_hand_jnt")
        local bone = self.LanceHand and self:GetBoneMatrix(self.LanceHand)
        local hand = bone and bone:GetTranslation() or pos + up * 26 - side * 15
        local aim = wind > 0 and (self:GetAttackPoint() - hand):GetNormalized() or (forward * 0.9 + up * 0.3):GetNormalized()
        local recent = now - self:GetLastStrike()
        local size = wind > 0 and 0.9 + 1.2 * f or recent < 1.2 and math.max(0.02, recent - 0.5) or 0.9
        iceSpine(hand - aim * 10, hand + aim * (30 + size * 18), size * rise)
        if wind > 0 and self:GetSplitAttack() then
            local other = (self:GetWingPoint() - hand):GetNormalized()
            iceSpine(hand - other * 10, hand + other * (30 + size * 14), size * 0.8 * rise)
        end
        if wind > 0 and every(self, "NextFrost", 0.07, now) then flake(self, hand + aim * 26, up * 16, 1.6) end
    elseif id == 3 then
        for sign = -1,1,2 do
            local root = pos + side * (sign * 10) + up * 27
            iceSpine(root,root - forward * 16 + side * (sign * 14) + up * 26,.88)
        end
        local root = pos - forward * 15 + up * 23
        iceSpine(root,root - forward * 15 + up * 24,.78)
        local brace = self:GetBraceUntil() - now
        if brace > 0 then
            local grow = math.min(1, (2.5 - brace) * 5, brace * 8)
            for i = -2, 2 do
                local a = i * math.rad(24)
                local d = forward * math.cos(a) + side * math.sin(a)
                local foot = pos - up * 5 + d * (36 + 10 * grow)
                iceSpine(foot, foot + up * (64 - math.abs(i) * 8) * grow - d * 8 * grow, (2.1 - math.abs(i) * 0.22) * grow)
            end
        end
    elseif id == 1 and wind > 0 then
        crackle(self, f, pos)
        if (role.plant or 0) > 0 and wind - now <= role.plant and self.RunnerDug ~= wind then
            self.RunnerDug = wind
            puff(pos + up * 4, 6, 80, 12, 46, 150)
            sound.Play("physics/concrete/concrete_impact_soft" .. math.random(1, 3) .. ".wav", pos, 72, math.random(70, 84), 0.7)
        end
        if every(self, "NextFrost", 0.12, now) then flake(self, pos + VectorRand() * 15 + up * 12, up * -20, 2.2) end
    end
    if id == 3 and far < 2600 ^ 2 then
        local boss = self:GetWardenBoss()
        if self:GetLinked() and IsValid(boss) then
            self.TetherPoints = tether(self, boss, now)
        elseif self.TetherPoints then
            unstrung(self.TetherPoints)
            self.TetherPoints = nil
        end
    end
end

local function impact(self, id, aim, role, now)
    if id == 1 or id == 4 then return end
    if id == 2 then
        local from = self:GetPos() + up * 35
        chips(aim, (from - aim):GetNormalized(), 12, 190)
        puff(aim, 2, 40, 10, 34, 90)
        plant(self, aim, from)
        if self:GetSplitAttack() then
            chips(self:GetWingPoint(), (from - aim):GetNormalized(), 9, 190)
            plant(self, self:GetWingPoint(), from)
        end
    else
        puff(aim + up * 6, 9, 190, 22, 92, 130)
        chips(aim + up * 10, up, 12, 240)
    end
end

function ENT:OnRemove()
    if self.TetherPoints then
        unstrung(self.TetherPoints)
        self.TetherPoints = nil
    end
    if self.FlakeEmitter then
        self.FlakeEmitter:Finish()
        self.FlakeEmitter = nil
    end
end

function ENT:DrawTranslucent()
    local id = self:GetFrostRole()
    local pos = self:GetPos()
    if id == 0 or pos:DistToSqr(EyePos()) > 3700^2 then return end
    local G = MutinyXmas.Giant
    local now, wind, role = CurTime(), self:GetWindup(), self:RoleData()
    if self:GetBorn() <= 0 then return end

    local strike = self:GetLastStrike()
    local flash = now - strike
    local scar = id == 4 and not self:GetSplitAttack() and strike > 0 and flash < 3
    if wind <= 0 and (strike <= 0 or flash > .72) and not scar then return end
    local aim = self:GetAttackPoint()
    local start = pos + up * (id == 2 and 35 or 18)

    if wind <= 0 then
        if self.StruckAt ~= strike then
            self.StruckAt = strike
            impact(self, id, aim, role, now)
        end
        if scar and G.FrostMark then
            local fade = 1 - math.Clamp((flash - 1.6) / 1.4, 0, 1)
            G.FrostMark(self, "a", aim, role.radius, 1, fade, "scar")
        end
        if id == 2 and flash < .62 then
            local u = math.min(flash / .13, 1)
            for n = 1, self:GetSplitAttack() and 2 or 1 do
                local goal = n == 1 and aim or self:GetWingPoint()
                local dir = (goal - start):GetNormalized()
                local at = LerpVector(u, start, goal - dir * 14)
                local fade = 1 - math.Clamp((flash - .42) / .2, 0, 1)
                iceSpine(at - dir * 30, at + dir * 30, 1.7 * fade)
            end
        elseif id == 3 and flash < .72 then
            local f = math.Clamp(flash/.72,0,1)
            local grow = math.sin(f*math.pi)
            local mark = self.FrostMarks and self.FrostMarks.a
            local seed = self:EntIndex()
            if mark and mark.rays then
                for i, ray in ipairs(mark.rays) do
                    local tip = ray[#ray]
                    local d = tip - mark.center
                    d.z = 0
                    d:Normalize()
                    local size = 0.7 + 0.7 * hash(seed, i)
                    local foot = LerpVector(math.min(1, f * 2.4) * (0.78 + 0.18 * hash(seed, i + 30)), mark.center, tip)
                    iceSpine(foot - up * 8, foot + d * 20 * grow * size + up * 52 * grow * size, 1.6 * grow * size)
                end
            else
                for i = 0, 8 do
                    local d = ring[i * 3 + 1]
                    local size = 0.7 + 0.7 * hash(seed, i)
                    local foot = aim + d * role.radius * math.min(0.82, f * 2.4)
                    iceSpine(foot - up * 8, foot + d * 20 * grow * size + up * 52 * grow * size, 1.6 * grow * size)
                end
            end
        end
        return
    end

    local t = 1 - math.Clamp((wind - now) / role.windup, 0, 1)
    local shown = math.min(1, t * 6)
    if id == 2 then
        if not G.FrostLane then return end
        G.FrostLane(self, "a", start, aim, role.radius, t, shown)
        if self:GetSplitAttack() then G.FrostLane(self, "b", start, self:GetWingPoint(), role.radius, t, shown) end
        return
    end
    if id == 1 then
        local plant, left = role.plant or 0, wind - now
        if plant > 0 and left > plant then return end
        local dug = plant > 0 and 1 - math.Clamp(left / plant, 0, 1) or t
        if G.FrostMark then G.FrostMark(self, "a", Vector(pos.x, pos.y, aim.z), role.radius, dug, math.min(1, 0.35 + dug * 5), "move") end
        return
    end
    if G.FrostMark then G.FrostMark(self, "a", aim, role.radius, t, shown, id == 3 and "heave" or "fall") end
    if id == 4 then
        local flight = math.Clamp((t - 0.2) / 0.8, 0, 1)
        if flight > 0 then
            local ball = G.MinionLob(start, aim, flight)
            ribbon(self, start, aim, flight, now)
            drawProp("parcel", ball, Angle(0, flight * 460, flight * 190), self:GetSplitAttack() and .95 or .5)
            if every(self, "NextFrost", 0.03, now) then flake(self, ball, vector_origin, 2.6) end
        end
    end
end

