-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/cl_giant_fall.lua
local X = MutinyXmas
local G = X.Giant
local ID = "MutinyXmas.GiantFall"
local TAU = math.pi * 2
local UP = Vector(0, 0, 1)

local AUTHORED = 10.4
local CRACK = { 0.6, 0.66, 0.71, 0.755, 0.79, 0.82 }
local FROST = { 0.4, 0.62 }
local HUSH = 0.85
local RANGE = 5200

local snow = CreateMaterial("mutiny_giant_rubble", "VertexLitGeneric", { ["$basetexture"] = "nature/snowfloor001a", ["$model"] = "1" })
local ROCKS = {}
for _, path in ipairs({ "models/props_wasteland/rockgranite03a.mdl", "models/props_wasteland/rockgranite03b.mdl", "models/props_wasteland/rockgranite03c.mdl", "models/props_junk/rock001a.mdl" }) do
    if file.Exists(path, "GAME") then ROCKS[#ROCKS + 1] = path end
end

local BONES = { "head_jnt", "shoulder_jnt", "hip_jnt", "main_jnt", "r_arm_jnt", "r_ellbow_jnt", "r_hand_jnt", "l_alm_jnt", "l_ellbow_jnt", "l_hand_jnt" }

if G.StopFall then G.StopFall() end

local show
local bits = {}

local function hidden()
    if G.Sidelined then return G.Sidelined() end
    if MutinyComp and MutinyComp.MatchActive then return true end
    return MutinyBackrooms and MutinyBackrooms.Client and MutinyBackrooms.Client.inside == true or false
end

local function ramp(a, b, x)
    return math.Clamp((x - a) / (b - a), 0, 1)
end

local function smooth(a, b, x)
    local t = ramp(a, b, x)
    return t * t * (3 - 2 * t)
end

local function drop(bit)
    if IsValid(bit.model) then bit.model:Remove() end
end

local function add(path, pos, vel, scale, floor, life)
    if #bits >= 110 then
        drop(bits[1])
        table.remove(bits, 1)
    end
    local model = ClientsideModel(path, RENDERGROUP_OPAQUE)
    if not IsValid(model) then return end
    model:SetModelScale(scale, 0)
    model:SetPos(pos)
    model:DrawShadow(false)
    local bit = { model = model, pos = Vector(pos), vel = vel, floor = floor, ang = AngleRand(), scale = scale,
        spin = Angle(math.Rand(-260, 260), math.Rand(-260, 260), math.Rand(-160, 160)), die = CurTime() + life }
    bits[#bits + 1] = bit
    return bit
end

local function ground(pos, fallback)
    local tr = util.TraceLine({ start = pos + UP * 30, endpos = pos - UP * 900, mask = MASK_SOLID_BRUSHONLY })
    return tr.Hit and not tr.StartSolid and tr.HitPos.z or fallback
end

function G.ThrowIcicle(pos, vel, scale, floor, life)
    local path = G.Cfg().IcicleModel
    if not path or not file.Exists(path, "GAME") then return end
    return add(path, pos, vel, scale, ground(pos, floor), life or 3.2)
end

function G.ThrowRubble(pos, vel, scale, floor, life)
    if #ROCKS == 0 then return end
    local bit = add(ROCKS[math.random(#ROCKS)], pos, vel, scale, ground(pos, floor), life or 5)
    if bit then
        bit.model:SetMaterial("!mutiny_giant_rubble")
        bit.lift = 10 * scale
    end
    return bit
end

local function simulate(now, dt)
    for i = #bits, 1, -1 do
        local b = bits[i]
        local left = b.die - now
        if left <= 0 or not IsValid(b.model) then
            drop(b)
            table.remove(bits, i)
        else
            if not b.rest then
                b.vel.z = b.vel.z - 780 * dt
                b.pos = b.pos + b.vel * dt
                b.ang = b.ang + b.spin * dt
                if b.pos.z <= b.floor + (b.lift or 4) then
                    b.pos.z = b.floor + (b.lift or 4)
                    if b.stick then
                        b.rest = true
                        b.ang = b.stick
                        sound.Play("physics/glass/glass_impact_hard" .. math.random(1, 3) .. ".wav", b.pos, 80, math.random(66, 88), 0.6)
                        local emitter = ParticleEmitter(b.pos)
                        if emitter then
                            for _ = 1, 5 do
                                local p = emitter:Add("particle/smokesprites_000" .. math.random(1, 9), b.pos)
                                if p then
                                    p:SetVelocity(VectorRand() * 46 + UP * 30)
                                    p:SetDieTime(math.Rand(0.6, 1.1))
                                    p:SetStartAlpha(110)
                                    p:SetEndAlpha(0)
                                    p:SetStartSize(8)
                                    p:SetEndSize(40)
                                    p:SetColor(234, 242, 250)
                                end
                            end
                            emitter:Finish()
                        end
                    elseif b.vel.z < -90 then
                        b.vel = Vector(b.vel.x * 0.42, b.vel.y * 0.42, -b.vel.z * 0.22)
                        b.spin = b.spin * 0.4
                    else
                        b.rest = true
                    end
                end
            end
            local sink = math.Clamp(1.4 - left, 0, 1.4) / 1.4
            b.model:SetPos(b.pos - UP * sink * 34 * b.scale)
            b.model:SetAngles(b.ang)
        end
    end
end

local function voice(path, volume, pitch)
    local ply = LocalPlayer()
    if not show or hidden() or not IsValid(ply) then return end
    ply:EmitSound(path, 75, math.Clamp(pitch, 1, 255), math.Clamp(volume * show.gain, 0, 1))
    show.played[path] = true
end

local function at(path, volume, pitch, height)
    if not show or hidden() then return end
    sound.Play(path, show.pos + UP * (height or 180), 110, math.Clamp(pitch, 1, 255), math.Clamp(volume, 0, 1))
end

local function still()
    local ply = LocalPlayer()
    for path in pairs(show.played) do
        if IsValid(ply) then ply:StopSound(path) end
    end
    show.played = {}
    if show.grind then
        show.grind:FadeOut(0.15)
        show.grind = nil
    end
end

local function shake(power, freq, time)
    if not hidden() then util.ScreenShake(show.pos, power, freq, time, RANGE) end
end

local function near()
    return EyePos():DistToSqr(show.pos) < RANGE * RANGE and not hidden()
end

local function pose()
    local ent = show.ent
    if not IsValid(ent) then return end
    for _, name in ipairs(BONES) do
        local id = ent:LookupBone(name)
        local m = id and ent:GetBoneMatrix(id)
        if m then show.bones[name] = m:GetTranslation() end
    end
end

local function dust(pos, dir, count, spread, speed, size, alpha, life, gravity)
    local emitter = ParticleEmitter(pos)
    if not emitter then return end
    for _ = 1, count do
        local p = emitter:Add("particle/smokesprites_000" .. math.random(1, 9), pos + VectorRand() * spread)
        if p then
            p:SetVelocity(dir * math.Rand(0.3, 1) * speed + VectorRand() * speed * 0.35)
            p:SetDieTime(math.Rand(life * 0.6, life))
            p:SetStartAlpha(alpha)
            p:SetEndAlpha(0)
            p:SetStartSize(size * 0.3)
            p:SetEndSize(size)
            p:SetRoll(math.Rand(0, 360))
            p:SetRollDelta(math.Rand(-0.4, 0.4))
            p:SetColor(236, 243, 250)
            p:SetAirResistance(60)
            p:SetGravity(Vector(0, 0, gravity or -60))
        end
    end
    emitter:Finish()
end

local function glass(pos, dir, count, spread, speed)
    local emitter = ParticleEmitter(pos)
    if not emitter then return end
    for _ = 1, count do
        local p = emitter:Add("effects/fleck_glass" .. math.random(1, 3), pos + VectorRand() * spread)
        if p then
            p:SetVelocity(dir * math.Rand(0.2, 1) * speed + VectorRand() * speed * 0.6)
            p:SetDieTime(math.Rand(1, 2.2))
            p:SetStartAlpha(255)
            p:SetEndAlpha(0)
            p:SetStartSize(math.Rand(3, 11))
            p:SetEndSize(1)
            p:SetRoll(math.Rand(0, 360))
            p:SetRollDelta(math.Rand(-9, 9))
            p:SetColor(204, 233, 250)
            p:SetGravity(Vector(0, 0, -640))
            p:SetCollide(true)
            p:SetBounce(0.22)
        end
    end
    emitter:Finish()
end

local function cracked(i)
    local k = i / #CRACK
    show.heat = k
    voice("ambient/atmosphere/hole_hit1.wav", 0.3 + 0.4 * k, 78 - 22 * k)
    at("physics/glass/glass_largesheet_break" .. (i % 3 + 1) .. ".wav", 1, 98 - 30 * k)
    at("zpn/sfx/zpn_ice_explo.wav", 0.5 + 0.4 * k, 86 - 24 * k)
    shake(3 + 5 * k, 6, 0.7)
    if not near() then return end
    local name = ({ "l_hand_jnt", "r_ellbow_jnt", "hip_jnt", "l_alm_jnt", "shoulder_jnt", "head_jnt" })[i]
    local pos = show.bones[name] or show.pos + UP * 200
    local out = pos - show.pos
    out.z = 0
    if out:LengthSqr() < 1 then out = VectorRand() out.z = 0 end
    out:Normalize()
    glass(pos, out, 26, 30, 300)
    dust(pos, out, 8, 34, 120, 120, 120, 1.8, -120)
    for _ = 1, 3 do G.ThrowIcicle(pos + VectorRand() * 22, out * math.Rand(90, 300) + UP * math.Rand(40, 210), math.Rand(1.4, 2.6), show.pos.z, 12) end
    for _ = 1, 2 do
        if #ROCKS == 0 then break end
        local bit = add(ROCKS[math.random(#ROCKS)], pos + VectorRand() * 18, out * math.Rand(70, 210) + UP * math.Rand(10, 110), math.Rand(0.5, 1), ground(pos, show.pos.z), 13)
        if bit then bit.model:SetMaterial("!mutiny_giant_rubble") bit.lift = 10 end
    end
end

local function suspend()
    if not near() then return end
    local emitter = ParticleEmitter(show.pos)
    if not emitter then return end
    for _ = 1, 150 do
        local a, r = math.Rand(0, TAU), 90 + 520 * math.Rand(0, 1) ^ 0.7
        local p = emitter:Add("particle/snow", show.pos + Vector(math.cos(a) * r, math.sin(a) * r, math.Rand(10, 560)))
        if p then
            p:SetVelocity(Vector(0, 0, math.Rand(3, 16)))
            p:SetGravity(vector_origin)
            p:SetDieTime(math.Rand(1.25, 1.6))
            p:SetStartAlpha(0)
            p:SetEndAlpha(235)
            p:SetStartSize(math.Rand(1.2, 3.2))
            p:SetEndSize(math.Rand(1.2, 3.2))
            p:SetColor(244, 250, 255)
        end
    end
    emitter:Finish()
end

local function shatter()
    show.gone = true
    local ent = show.ent
    if IsValid(ent) then
        ent:SetNoDraw(true)
        if IsValid(ent.Drift) then ent.Drift:SetNoDraw(true) end
    end

    at("ambient/explosions/explode_9.wav", 1, 52, 60)
    at("physics/glass/glass_largesheet_break3.wav", 1, 58)
    at("physics/glass/glass_largesheet_break1.wav", 1, 76)
    at("zpn/sfx/zpn_ice_explo.wav", 1, 58)
    voice("ambient/levels/labs/teleport_postblast_thunder1.wav", 0.8, 62)
    voice("ambient/machines/thumper_hit.wav", 0.9, 46)
    shake(18, 5, 2.8)
    show.flash = CurTime()
    if not near() then return end

    for _, name in ipairs(BONES) do
        local pos = show.bones[name]
        if pos then
            local out = pos - show.pos - UP * 120
            out:Normalize()
            glass(pos, out, 22, 46, 560)
            dust(pos, out, 8, 60, 330, 260, 190, 3.2, -34)
            for _ = 1, 3 do
                if #ROCKS == 0 then break end
                local bit = add(ROCKS[math.random(#ROCKS)], pos + VectorRand() * 34, out * math.Rand(110, 430) + UP * math.Rand(60, 330) + VectorRand() * 90, math.Rand(0.6, 1.7), ground(pos, show.pos.z), math.Rand(13, 18))
                if bit then bit.model:SetMaterial("!mutiny_giant_rubble") bit.lift = 12 end
            end
        end
    end

    local head = show.bones.head_jnt or show.pos + UP * 400
    for i = 1, 14 do
        local a = i * TAU / 14 + math.Rand(-0.14, 0.14)
        local dir = Vector(math.cos(a), math.sin(a), 0)
        local speed = math.Rand(130, 470)
        local land = show.pos + dir * speed * 1.75
        local clear = util.TraceLine({ start = head, endpos = land + UP * 60, mask = MASK_SOLID_BRUSHONLY })
        if not clear.Hit then
            local bit = G.ThrowIcicle(head + dir * 30, dir * speed + UP * math.Rand(430, 720), math.Rand(2.4, 4), show.pos.z, math.Rand(15, 19))
            if bit then
                bit.floor = ground(land + UP * 60, show.pos.z)
                bit.lift = 15 * bit.scale
                bit.stick = Angle(math.Rand(-17, 17), math.Rand(0, 360), math.Rand(-17, 17))
                bit.stick:RotateAroundAxis(bit.stick:Forward(), 180)
            end
        end
    end

    local emitter = ParticleEmitter(show.pos)
    if not emitter then return end
    for ring = 1, 3 do
        local count = 20 + ring * 8
        for i = 1, count do
            local a = i * TAU / count + math.Rand(-0.06, 0.06)
            local dir = Vector(math.cos(a), math.sin(a), 0)
            local p = emitter:Add("particle/smokesprites_000" .. math.random(1, 9), show.pos + dir * 60 + UP * 14)
            if p then
                p:SetVelocity(dir * (420 + ring * 330) + UP * math.Rand(6, 44))
                p:SetDieTime(math.Rand(1.8, 2.9))
                p:SetStartAlpha(170 - ring * 30)
                p:SetEndAlpha(0)
                p:SetStartSize(36)
                p:SetEndSize(170 + ring * 36)
                p:SetRoll(math.Rand(0, 360))
                p:SetColor(238, 244, 251)
                p:SetAirResistance(95)
            end
        end
    end
    for _ = 1, 60 do
        local p = emitter:Add("particle/smokesprites_000" .. math.random(1, 9), show.pos + UP * math.Rand(20, 300) + VectorRand() * 60)
        if p then
            p:SetVelocity(Vector(math.Rand(-120, 120), math.Rand(-120, 120), math.Rand(220, 820)))
            p:SetDieTime(math.Rand(2.4, 4.4))
            p:SetStartAlpha(150)
            p:SetEndAlpha(0)
            p:SetStartSize(60)
            p:SetEndSize(math.Rand(200, 360))
            p:SetRoll(math.Rand(0, 360))
            p:SetColor(240, 245, 251)
            p:SetAirResistance(120)
            p:SetGravity(Vector(0, 0, -26))
        end
    end
    emitter:Finish()
end

local function settle(now)
    if now < (show.flurry or 0) or not near() then return end
    show.flurry = now + 0.12
    local emitter = ParticleEmitter(show.pos)
    if not emitter then return end
    local fade = 1 - smooth(G.Cfg().Fall.Shatter + 8, G.Cfg().Fall.Shatter + 13, now - show.at)
    for _ = 1, math.ceil(15 * fade) do
        local a, r = math.Rand(0, TAU), 1500 * math.sqrt(math.Rand(0, 1))
        local p = emitter:Add("particle/snow", show.pos + Vector(math.cos(a) * r, math.sin(a) * r, math.Rand(420, 780)))
        if p then
            p:SetVelocity(Vector(math.Rand(-16, 16), math.Rand(-16, 16), math.Rand(-92, -58)))
            p:SetDieTime(math.Rand(5, 8))
            p:SetStartAlpha(0)
            p:SetEndAlpha(220)
            p:SetStartSize(math.Rand(1.8, 4.2))
            p:SetEndSize(math.Rand(1.4, 3))
            p:SetRoll(math.Rand(0, 360))
            p:SetColor(248, 252, 255)
            p:SetCollide(true)
        end
    end
    emitter:Finish()
end

local function breath(power)
    if not near() then return end
    local head = show.bones.head_jnt
    if not head then return end
    local out = head - show.pos
    out.z = 0
    if out:LengthSqr() < 1 then out = Vector(1, 0, 0) end
    out:Normalize()
    dust(head + out * 60, out * 0.6 + UP * 0.25, math.ceil(4 * power), 20, 90, 70 + 60 * power, 70 * power, 2.2, 14)
end

local function slam(volume)
    pose()
    at("physics/concrete/boulder_impact_hard" .. math.random(1, 4) .. ".wav", volume, 52, 30)
    at("physics/concrete/boulder_impact_hard" .. math.random(1, 4) .. ".wav", volume, 64, 30)
    voice("ambient/machines/thumper_hit.wav", 0.8 * volume, 50)
    shake(4 + 6 * volume, 7, 0.9)
    if not near() then return end
    for _, name in ipairs({ "r_hand_jnt", "l_hand_jnt" }) do
        local pos = show.bones[name]
        if pos then
            local floor = Vector(pos.x, pos.y, ground(pos, show.pos.z) + 8)
            local out = floor - show.pos
            out.z = 0
            if out:LengthSqr() < 1 then out = VectorRand() out.z = 0 end
            out:Normalize()
            dust(floor, out + UP * 0.2, math.ceil(9 * volume), 40, 260, 170, 150, 2.4, -30)
            glass(floor + UP * 10, UP, math.ceil(10 * volume), 30, 220)
        end
    end
end

local function step()
    pose()
    local foot = show.bones.main_jnt or show.pos
    at("physics/concrete/boulder_impact_hard" .. math.random(1, 4) .. ".wav", 0.8, 60, 20)
    shake(3, 6, 0.5)
    if near() then dust(Vector(foot.x, foot.y, show.pos.z + 10), UP * 0.3, 5, 70, 160, 140, 110, 1.8, -20) end
end

local function score(S)
    local cues = {}
    local function on(time, fn) cues[#cues + 1] = { time = time, fn = fn } end
    local function beat(x) return x * S / AUTHORED end

    on(0, function()
        if G.StopOverture then G.StopOverture() end
        at("physics/glass/glass_largesheet_break2.wav", 1, 64)
        at("zpn/sfx/zpn_boss_howl_slow.wav", 1, 62, 300)
        voice("ambient/atmosphere/cave_hit5.wav", 0.7, 58)
        voice("ambient/machines/thumper_hit.wav", 0.75, 54)
        shake(9, 5, 1.4)
        if near() then
            pose()
            for _, name in ipairs({ "head_jnt", "shoulder_jnt", "hip_jnt" }) do
                if show.bones[name] then glass(show.bones[name], UP, 18, 70, 260) end
            end
        end
    end)
    local fall = G.Cfg().Fall or {}
    local frost = fall.Frost or { S * FROST[1], S * FROST[2] }
    local roar = function()
        pose()
        at("zpn/sfx/zpn_boss_howl_slow.wav", 0.9, 48, 400)
        voice("ambient/atmosphere/cave_hit2.wav", 0.5, 52)
        breath(1.2)
        shake(4, 4, 1.2)
    end
    if istable(fall.Steps) and istable(fall.Breaths) and fall.Knee and fall.Roar then
        for _, time in ipairs(fall.Steps) do on(time, step) end
        on(fall.Knee, function() slam(1) end)
        for i, time in ipairs(fall.Breaths) do
            on(time, function()
                pose()
                breath(1 - (i - 1) * 0.12)
                voice("ambient/wind/wind_snippet2.wav", 0.36 - i * 0.04, 54 - i * 2)
            end)
        end
        on(fall.Roar, roar)
        if fall.Strain then on(fall.Strain, function() at("physics/glass/glass_strain3.wav", 0.9, 58, 300) end) end
    else
        on(beat(1.05), step)
        on(beat(1.5), step)
        on(beat(1.88), function() slam(1) end)
        on(beat(2.25), function() pose() breath(1) voice("ambient/wind/wind_snippet2.wav", 0.35, 52) end)
        on(beat(2.95), function() pose() breath(0.8) end)
        on(beat(3.15), function() at("physics/glass/glass_strain3.wav", 0.9, 58, 300) end)
        on(beat(3.9), roar)
    end
    on(frost[1], function()
        pose()
        local top = show.pos.z
        for _, v in pairs(show.bones) do top = math.max(top, v.z) end
        show.top = top + 70
        at("ambient/materials/icegrind1.wav", 1, 62, 40)
        voice("physics/glass/glass_strain2.wav", 0.5, 66)
        local ply = LocalPlayer()
        if IsValid(ply) and not hidden() then
            show.grind = CreateSound(ply, "ambient/atmosphere/tone_quiet.wav")
            show.grind:PlayEx(0, 46)
            show.grind:ChangeVolume(0.6 * show.gain, 2.4)
        end
        shake(3, 11, 2.3)
    end)
    on((frost[1] + frost[2]) * 0.5, function() at("physics/glass/glass_strain4.wav", 0.8, 70, 260) end)
    on(frost[2], function() at("physics/glass/glass_strain1.wav", 0.9, 54, 420) end)
    for i, time in ipairs(fall.Crack or CRACK) do on(fall.Crack and time or S * time, function() pose() cracked(i) end) end
    on(fall.Hush or S * HUSH, function() still() suspend() end)
    on(S - 0.55, function() voice("physics/glass/glass_impact_bullet4.wav", 0.3, 60) end)
    on(S - 0.12, pose)
    on(S, shatter)
    on(S + 1.1, function() voice("ambient/wind/windgust_strong.wav", 0.5, 68) end)
    for k, pitch in ipairs({ 96, 84, 72, 64, 48 }) do
        on(S + 2 + k * 1.15, function() voice("ambient/levels/canals/windchime" .. (k % 2 == 0 and 5 or 2) .. ".wav", 0.34 - k * 0.03, pitch) end)
    end
    on(S + 13, function() G.StopFall(true) end)

    table.sort(cues, function(a, b) return a.time < b.time end)
    return cues
end

function G.StopFall(keep)
    if show then
        if show.grind then show.grind:FadeOut(0.3) end
        show = nil
    end
    if keep then return end
    for i = #bits, 1, -1 do
        drop(bits[i])
        bits[i] = nil
    end
end

function G.FallStart(ent)
    if show and show.ent == ent then return show.at end
end

local function frostSpan()
    local fall = G.Cfg().Fall
    if istable(fall.Frost) then return fall.Frost[1], fall.Frost[2] end
    return fall.Shatter * FROST[1], fall.Shatter * FROST[2]
end

function G.FallFrost(ent)
    if not show or show.gone or show.ent ~= ent then return end
    local a, b = frostSpan()
    return smooth(a, b, CurTime() - show.at)
end

function G.FallLine(ent)
    if not show or show.gone or show.ent ~= ent or not show.top then return end
    local a, b = frostSpan()
    local k = smooth(a, b, CurTime() - show.at)
    local floor = show.pos.z - 12
    return floor + (show.top - floor) * k, k
end

local function rime(now)
    if now < (show.rimeAt or 0) or not show.top or not near() then return end
    show.rimeAt = now + 0.07
    local line, k = G.FallLine(show.ent)
    if not line or k <= 0 or k >= 1 then return end
    local best, gap
    for _, v in pairs(show.bones) do
        local d = math.abs(v.z - line)
        if not gap or d < gap then best, gap = v, d end
    end
    if not best then return end
    local emitter = ParticleEmitter(best)
    if not emitter then return end
    for _ = 1, 3 do
        local a = math.Rand(0, TAU)
        local p = emitter:Add("effects/fleck_glass" .. math.random(1, 3), Vector(best.x + math.cos(a) * math.Rand(20, 90), best.y + math.sin(a) * math.Rand(20, 90), line))
        if p then
            p:SetVelocity(Vector(math.cos(a) * 20, math.sin(a) * 20, math.Rand(10, 40)))
            p:SetDieTime(math.Rand(0.5, 0.9))
            p:SetStartAlpha(255)
            p:SetEndAlpha(0)
            p:SetStartSize(math.Rand(2, 4))
            p:SetEndSize(0.5)
            p:SetRoll(math.Rand(0, 360))
            p:SetColor(214, 238, 252)
            p:SetGravity(Vector(0, 0, -60))
        end
    end
    emitter:Finish()
end

function G.FallHeat(ent)
    if not show or show.ent ~= ent then return 0 end
    return show.heat or 0
end

function G.BeginFall(ent, at0, pos)
    G.StopFall()
    local S = G.Cfg().Fall.Shatter
    local gain = 1 - 0.75 * ramp(1800, 7000, EyePos():Distance(pos))
    show = { ent = ent, at = at0, pos = pos, gain = gain, cues = score(S), cursor = 1, bones = {}, played = {} }
end

net.Receive("MutinyXmas.GiantFall", function()
    local ent, at0, pos = net.ReadEntity(), net.ReadFloat(), net.ReadVector()
    if IsValid(ent) then ent:StopParticles() end
    G.BeginFall(ent, at0, pos)
end)

hook.Add("Think", ID, function()
    local now = CurTime()
    if #bits > 0 then simulate(now, math.min(FrameTime(), 0.05)) end
    if not show then return end
    local t = now - show.at
    while show and show.cues[show.cursor] and show.cues[show.cursor].time <= t do
        local cue = show.cues[show.cursor]
        show.cursor = show.cursor + 1
        if t - cue.time < 0.9 then cue.fn() elseif cue.time > G.Cfg().Fall.Shatter + 12 then G.StopFall(true) end
    end
    if not show then return end
    if show.gone then
        if t > G.Cfg().Fall.Shatter + 0.8 then settle(now) end
    else
        rime(now)
    end
end)

hook.Add("HUDPaint", ID, function()
    if not show or not show.flash or hidden() then return end
    local u = 1 - (CurTime() - show.flash) / 0.45
    if u <= 0 then show.flash = nil return end
    surface.SetDrawColor(236, 246, 255, 96 * u * u * show.gain)
    surface.DrawRect(0, 0, ScrW(), ScrH())
end)

hook.Add("ShutDown", ID, function() G.StopFall() end)
hook.Add("PreCleanupMap", ID, function() G.StopFall() end)

