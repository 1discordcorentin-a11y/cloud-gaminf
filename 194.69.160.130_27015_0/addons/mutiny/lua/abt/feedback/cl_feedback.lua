-- oink.industries
-- lua source: addons/mutiny/lua/abt/feedback/cl_feedback.lua
local F = ABT.Feedback
F.Active = {}
F.Shots = {}
F.HitPulse = nil
local beam = Material("trails/laser")
local glow = CreateMaterial("mty_crystal_feedback_glow", "UnlitGeneric", {
    ["$basetexture"] = "sprites/light_glow02", ["$additive"] = "1",
    ["$translucent"] = "1", ["$vertexcolor"] = "1", ["$vertexalpha"] = "1"
})
local smoke = "particle/particle_smokegrenade"
local left = Material("vgui/gradient-l")
local right = Material("vgui/gradient-r")
local col = Color(255, 255, 255)
local nextScan, nextAmbient, nextSound = 0, 0, 0
local particleBudget, budgetFrame = 0, -1
local sounds = {
    cluster = "physics/glass/glass_impact_bullet1.wav",
    impact = "physics/body/body_medium_impact_hard2.wav",
    stun = "ambient/energy/zap1.wav",
    tracking = "buttons/blip1.wav",
    ricochet = "weapons/fx/rics/ric1.wav",
    barbed = "physics/flesh/flesh_impact_bullet1.wav",
    burrowing = "buttons/blip2.wav",
    cryo = "physics/glass/glass_impact_bullet3.wav",
    poisoned = "ambient/water/drip2.wav",
    piercing = "weapons/physcannon/energy_sing_explosion2.wav",
    homing = "weapons/physcannon/energy_bounce1.wav"
}

local function Tint(key, alpha)
    local c = F.Colour(key)
    col.r, col.g, col.b, col.a = c.r, c.g, c.b, alpha
    return col
end

local function Near(pos, distance)
    return EyePos():DistToSqr(pos) < distance * distance
end

local function Glow(pos, size, colour)
    render.SetMaterial(glow)
    render.DrawQuadEasy(pos, (EyePos() - pos):GetNormalized(), size, size, colour)
end

local function Burst(key, pos, normal, count, tick)
    if not Near(pos, 1800) then return end
    if budgetFrame ~= FrameNumber() then particleBudget, budgetFrame = 64, FrameNumber() end
    count = math.min(count, particleBudget)
    if count <= 0 then return end
    particleBudget = particleBudget - count
    local emitter = ParticleEmitter(pos)
    if not emitter then return end
    local c = F.Colour(key)
    local mist = key == "poisoned" or key == "cryo"
    local blast = key == "explosive" or key == "burrowing"
    for i = 1, count do
        local mat = mist and smoke or "effects/spark"
        if key == "barbed" then mat = "effects/blood_core" end
        local flame = blast and i <= math.ceil(count * 0.4)
        local soot = blast and not flame and i <= math.ceil(count * 0.65)
        if flame then mat = "particles/flamelet" .. math.random(1, 5) elseif soot then mat = smoke end
        local p = emitter:Add(mat, pos + VectorRand() * (tick and 9 or 2))
        if p then
            p:SetVelocity(normal * math.Rand(10, 30) + VectorRand() * (mist and 14 or 65))
            p:SetDieTime(mist and math.Rand(0.3, 0.65) or math.Rand(0.12, 0.32))
            p:SetStartAlpha((mist or soot) and 65 or 210)
            p:SetEndAlpha(0)
            p:SetStartSize(flame and 5 or ((mist or soot) and 3 or 1.2))
            p:SetEndSize(flame and 10 or ((mist or soot) and 12 or 0))
            if flame then p:SetColor(255, 220, 180)
            elseif soot then p:SetColor(65, 55, 45)
            else p:SetColor(c.r, c.g, c.b) end
            p:SetGravity(Vector(0, 0, mist and 18 or -90))
            p:SetRoll(math.Rand(0, 360))
            p:SetRollDelta(math.Rand(-2, 2))
        end
    end
    emitter:Finish()
end

local function Cue(key, tick)
    local now = CurTime()
    if now < nextSound or not sounds[key] then return end
    nextSound = now + (tick and 0.7 or 0.35)
    local ply = LocalPlayer()
    if IsValid(ply) then ply:EmitSound(sounds[key], 45, key == "burrowing" and 110 or 100, tick and 0.14 or 0.22, CHAN_AUTO) end
end

local predictedBlasts, nextBlast = {}, 0

function F.PredictExplosion(attacker, tr)
    local now = CurTime()
    if now < nextBlast then return end
    nextBlast = now + 0.055
    F.ReceiveEvent("explosive", 0, attacker, nil, tr.StartPos, tr.HitPos, tr.HitNormal, tr.HitPos, false, true)
end

local function BlastEcho(pos, predicted)
    local now = SysTime()
    while predictedBlasts[1] and now - predictedBlasts[1].time > 0.35 do
        table.remove(predictedBlasts, 1)
    end
    if predicted then
        if #predictedBlasts >= 8 then table.remove(predictedBlasts, 1) end
        predictedBlasts[#predictedBlasts + 1] = {pos = pos, time = now}
        return false
    end
    for i, blast in ipairs(predictedBlasts) do
        if blast.pos:DistToSqr(pos) <= 8 * 8 then
            table.remove(predictedBlasts, i)
            return true
        end
    end
    return false
end

function F.ReceiveEvent(key, mode, attacker, target, start, pos, normal, via, special, predicted)
    local now = CurTime()
    if IsValid(target) and target == LocalPlayer() and target:Alive() then
        F.HitPulse = {key = key, time = now, tick = mode == 1}
        Cue(key, mode == 1)
    end
    if not Near(pos, 2400) and not Near(start, 2400) then return end
    if key == "explosive" and mode == 0 and attacker == LocalPlayer() and BlastEcho(pos, predicted) then return end
    if mode == 1 then Burst(key, pos, vector_up, 5, true) return end
    if #F.Shots >= 96 then table.remove(F.Shots, 1) end
    local duration = (key == "tracking" and 0.45) or (mode == 2 and 0.35) or 0.24
    F.Shots[#F.Shots + 1] = {key = key, mode = mode, start = start, pos = pos, normal = normal,
        via = via, special = special, attacker = attacker, time = now, duration = duration}
    Burst(key, pos, normal, (key == "explosive" or mode == 2) and 12 or 5)
    if key == "ricochet" and now >= nextSound and Near(pos, 650) then
        sound.Play(sounds.ricochet, pos, 60, 105, 0.22)
        nextSound = now + 0.18
    end
end

net.Receive(F.Network, function()
    local key = F.Keys[net.ReadUInt(4)]
    local mode = net.ReadUInt(2)
    local attacker, target = net.ReadEntity(), net.ReadEntity()
    local start, pos, normal = net.ReadVector(), net.ReadVector(), net.ReadNormal()
    local via, special = net.ReadVector(), net.ReadBool()
    if key then F.ReceiveEvent(key, mode, attacker, target, start, pos, normal, via, special) end
end)

local nwKeys = {}
for _, key in ipairs(F.StatusOrder) do
    nwKeys[key] = {F.NWKey(key, "until"), F.NWKey(key, "duration"), F.NWKey(key, "pos"), F.NWKey(key, "count")}
end
local noStates = {}
local defaultPos = Vector(0, 0, 40)

local function StatusFor(ply, now)
    local previous = F.Active[ply] or noStates
    local active, count
    for _, key in ipairs(F.StatusOrder) do
        local keys = nwKeys[key]
        local expires = ply:GetNW2Float(keys[1], 0)
        if expires > now then
            local state = previous[key] or {appeared = now}
            state.expires = expires
            state.duration = ply:GetNW2Float(keys[2], F.Status[key].duration)
            state.pos = ply:GetNW2Vector(keys[3], defaultPos)
            state.count = ply:GetNW2Int(keys[4], 1)
            active = active or {}
            active[key], count = state, (count or 0) + 1
            if not previous[key] and ply == LocalPlayer() then Cue(key, false) end
        elseif previous[key] and key == "cryo" and ply ~= LocalPlayer() then
            Burst(key, ply:GetPos() + Vector(0, 0, 14), vector_up, 8)
        end
    end
    return active
end

hook.Add("Think", "ABT.Feedback.State", function()
    local now = CurTime()
    for i = #F.Shots, 1, -1 do
        if now >= F.Shots[i].time + F.Shots[i].duration then table.remove(F.Shots, i) end
    end
    if now < nextScan then return end
    nextScan = now + 0.075
    local viewer = LocalPlayer()
    if not IsValid(viewer) then return end
    if not viewer:Alive() then F.HitPulse = nil end
    for ply in pairs(F.Active) do
        if not IsValid(ply) or not ply:Alive() or ply:IsDormant() then F.Active[ply] = nil end
    end
    local eye = EyePos()
    for _, ply in player.Iterator() do
        if not ply:IsDormant() and ply:Alive() and (ply == viewer or eye:DistToSqr(ply:GetPos()) < 3240000) then
            F.Active[ply] = StatusFor(ply, now)
        else
            F.Active[ply] = nil
        end
    end
    local own = F.Active[viewer]
    local charge = own and own.burrowing
    if charge and (charge.nextBeep or 0) < now then
        charge.nextBeep = now + math.Clamp((charge.expires - now) * 0.35, 0.18, 0.7)
        Cue("burrowing", false)
    end
    if now < nextAmbient then return end
    nextAmbient = now + 0.25
    local emitted = 0
    for ply, states in pairs(F.Active) do
        if ply ~= viewer and Near(ply:GetPos(), 1100) then
            if states.poisoned then Burst("poisoned", ply:WorldSpaceCenter(), vector_up, 2, true) end
            if states.cryo then Burst("cryo", ply:GetPos() + Vector(0, 0, 12), vector_up, 2, true) end
            emitted = emitted + 1
            if emitted >= 16 then break end
        end
    end
end)

local function Ring(pos, normal, radius, width, colour, phase, fraction)
    local ang = normal:Angle()
    local a, b = ang:Right(), ang:Up()
    local prev
    render.SetMaterial(beam)
    for i = 0, 24 do
        local t = (phase or 0) + i / 24 * math.pi * 2 * (fraction or 1)
        local p = pos + a * math.cos(t) * radius + b * math.sin(t) * radius
        if prev then render.DrawBeam(prev, p, width * 1.6, 0, 1, colour) end
        prev = p
    end
end

local function Shard(pos, up, rightVec, length, width, colour)
    local a, b, c, d = pos + up * length, pos + rightVec * width, pos - up * 2, pos - rightVec * width
    render.SetColorMaterial()
    render.DrawQuad(a, b, c, d, colour)
    render.DrawQuad(d, c, b, a, colour)
    render.SetMaterial(beam)
    render.DrawBeam(a, c, 0.65, 0, 1, colour)
end

local function DrawShot(shot, now)
    local progress = math.Clamp((now - shot.time) / shot.duration, 0, 1)
    local fade = (1 - progress) ^ 2
    local key, pos = shot.key, shot.pos + shot.normal * 0.7
    local c = Tint(key, 230 * fade)
    local size = key == "cluster" and 5 or 12
    Glow(pos, size * (1 - progress), c)
    if key == "impact" or key == "explosive" or shot.mode == 2 then
        Ring(pos, shot.normal, 3 + progress * (key == "impact" and 35 or 25), 2 * fade, c)
        if key == "explosive" or shot.mode == 2 then
            Glow(pos, 36 * (1 - progress), c)
        end
    elseif key == "tracking" then
        Ring(pos, shot.normal, 2 + progress * ABT.Config.Types.tracking.scanRadius, 1.2, c)
        Ring(pos, vector_up, 2 + progress * ABT.Config.Types.tracking.scanRadius, 0.8, c)
    elseif key == "homing" and shot.special then
        local prev = shot.start
        render.SetMaterial(beam)
        for i = 1, 12 do
            local t = i / 12
            local p = shot.start * ((1 - t) ^ 2) + shot.via * (2 * (1 - t) * t) + shot.pos * (t ^ 2)
            render.DrawBeam(prev, p, 1.6 * fade, 0, 1, c)
            prev = p
        end
        Ring(pos, shot.normal, 12 * (1 - progress), 1, c)
    elseif key == "piercing" and shot.special then
        render.SetMaterial(beam)
        render.DrawBeam(shot.via, shot.pos, 1.6 * fade, 0, 1, c)
        Ring(shot.via, (shot.pos - shot.start):GetNormalized(), 3 + progress * 9, 1, c, 0, 0.8)
        Ring(pos, shot.normal, 2 + progress * 7, 1, c)
    elseif key == "ricochet" then
        render.SetMaterial(beam)
        render.DrawBeam(shot.start, shot.pos, 1.1 * fade, 0, 1, c)
        Ring(pos, shot.normal, 3 + progress * 7, 0.7, c, progress * 3, 0.65)
    elseif key == "cluster" then
        render.SetMaterial(beam)
        local a = shot.normal:Angle()
        render.DrawBeam(pos - a:Right() * 3, pos + a:Right() * 3, 0.8, 0, 1, c)
        render.DrawBeam(pos - a:Up() * 3, pos + a:Up() * 3, 0.8, 0, 1, c)
    end
end

local function DrawStatuses(ply, states, now)
    local center = ply:WorldSpaceCenter()
    local head = ply:EyePos() + Vector(0, 0, 5)
    if states.stun then
        local bone = ply:LookupBone("ValveBiped.Bip01_Head1")
        local pos = bone and ply:GetBonePosition(bone)
        if pos then head = pos + Vector(0, 0, 9) end
    end
    for _, key in ipairs(F.StatusOrder) do
        local state = states[key]
        if state and state.expires > now then
            local fade = math.min(1, (state.expires - now) / 0.3)
            local c = Tint(key, 180 * fade)
            if key == "stun" then
                Ring(head, vector_up, 12, 1.5, c, now * 2, 0.3)
                Ring(head, vector_up, 12, 1.5, c, now * 2 + math.pi, 0.3)
                Glow(head + Vector(math.cos(now * 2), math.sin(now * 2), 0) * 12, 4, c)
            elseif key == "tracking" then
                local sweep = (now - state.appeared) % 1
                Ring(ply:GetPos() + Vector(0, 0, 10 + sweep * 55), vector_up, 18, 1.1, c)
            elseif key == "burrowing" then
                local pos = ply:LocalToWorld(state.pos)
                pos = pos + (pos - center):GetNormalized() * 2
                local pulse = 0.5 + 0.5 * math.sin(now * (8 + 8 * (1 - math.Clamp((state.expires - now) / state.duration, 0, 1))))
                Glow(pos, 7 + pulse * 7, c)
                Ring(pos, (pos - center):GetNormalized(), 3 + pulse * 2, 0.7, c)
            elseif key == "barbed" then
                local pos = ply:LocalToWorld(state.pos)
                local normal = (pos - center):GetNormalized()
                local a = normal:Angle()
                for i = 1, 3 do
                    Shard(pos + a:Right() * (i - 2) * 3, normal, a:Up(), 5 + i, 1.5, c)
                end
            elseif key == "cryo" then
                local base = ply:GetPos()
                local rightVec = ply:GetRight()
                for i = 1, 6 do
                    local side = i % 2 == 0 and 1 or -1
                    local pos = base + rightVec * (side * (6 + i % 3)) + Vector(0, 0, 3 + math.floor((i - 1) / 2) * 6)
                    Shard(pos, (vector_up + rightVec * side * 0.35):GetNormalized(), rightVec, 8 + i, 2.5, c)
                end
            elseif key == "poisoned" then
                for i = 1, 4 do
                    local phase = now * 1.4 + i * 1.7
                    local pos = center + Vector(math.cos(phase) * 14, math.sin(phase) * 14, math.sin(phase * 0.7) * 18)
                    Ring(pos, (EyePos() - pos):GetNormalized(), 1.2 + i * 0.2, 0.65, c)
                    Glow(pos, 4, c)
                end
            end
        end
    end
end

hook.Add("PostDrawTranslucentRenderables", "ABT.Feedback.World", function(depth, skybox)
    if depth or skybox then return end
    local now = CurTime()
    for _, shot in ipairs(F.Shots) do DrawShot(shot, now) end
    local viewer, drawn = LocalPlayer(), 0
    for ply, states in pairs(F.Active) do
        if IsValid(ply) and ply:Alive() and not ply:IsDormant() and Near(ply:GetPos(), 1500)
            and (ply ~= viewer or viewer:ShouldDrawLocalPlayer()) then
            DrawStatuses(ply, states, now)
            drawn = drawn + 1
            if drawn >= 24 then break end
        end
    end
end)

hook.Add("HUDPaint", "ABT.Feedback.Edges", function()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    local now, states = CurTime(), F.Active[ply]
    local hit = F.HitPulse
    if not states and not (hit and now - hit.time < 0.35) then return end
    if not ply:Alive() or ply:GetObserverMode() ~= OBS_MODE_NONE then return end
    if gui.IsGameUIVisible() or hook.Run("HUDShouldDraw", "CHudGMod") == false then return end
    local key, strength
    if states then
        for _, candidate in ipairs(F.StatusOrder) do
            local state = states[candidate]
            if state and state.expires > now then
                key = candidate
                strength = 8 + 4 * (0.5 + 0.5 * math.sin(now * 2))
                break
            end
        end
    end
    if hit and now - hit.time < 0.35 then
        key = hit.key
        strength = (hit.tick and 22 or 38) * (1 - (now - hit.time) / 0.35)
    end
    if not key or not strength or strength <= 0 then return end
    local c = F.Colour(key)
    local w, h = ScrW(), ScrH()
    surface.SetDrawColor(c.r, c.g, c.b, strength)
    surface.SetMaterial(left)
    surface.DrawTexturedRect(0, 0, w * 0.13, h)
    surface.SetMaterial(right)
    surface.DrawTexturedRect(w * 0.87, 0, w * 0.13, h)
    if key == "cryo" or key == "barbed" or key == "poisoned" then
        surface.SetDrawColor(c.r, c.g, c.b, strength * 1.4)
        for side = 0, 1 do
            local direction = side == 0 and 1 or -1
            local x = side * w
            for i = 1, 6 do
                local y = h * (0.1 + i * 0.115)
                local reach = (key == "cryo" and 22 or 12) * h / 1080
                surface.DrawLine(x, y, x + direction * reach, y - reach * 0.7)
                if key == "cryo" then
                    surface.DrawLine(x + direction * reach * 0.6, y - reach * 0.42,
                        x + direction * reach * 0.5, y - reach * 1.1)
                end
            end
        end
    end
end)

hook.Add("ShutDown", "ABT.Feedback.Cleanup", function() F.Active, F.Shots = {}, {} end)

