-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/zevent/boss/cl_boss_death.lua
if SERVER then return end

zpn = zpn or {}
zpn.Boss = zpn.Boss or {}
local Scenes = zpn.Boss.DeathScenes or {}
zpn.Boss.DeathScenes = Scenes
zpn.Boss.DeathSceneVersion = 2

local THROES = 9
local AFTER = 14
local RANGE = 6000
local SINK = 303
local HIT = 1.1
local SWELL = 1.6
local MAX_PIECES = 520
local MAX_SPARKS = 220
local MAX_PROPS = 72
local SEGMENTS = 72
local UP = Vector(0, 0, 1)
local P = Vector()
local N = Vector()
local TAIL = Vector()
local TINT = Color(255, 255, 255)
local BEAM_A = Color(255, 255, 255)
local BEAM_B = Color(255, 255, 255)
local BEAM_C = Color(255, 255, 255)

local function Flat(name, additive)
    return CreateMaterial("zpn_bossdeath_" .. name, "UnlitGeneric", {
        ["$basetexture"] = "color/white",
        ["$vertexcolor"] = 1,
        ["$vertexalpha"] = 1,
        ["$additive"] = additive and 1 or 0,
        ["$translucent"] = additive and 0 or 1,
        ["$nocull"] = 1,
    })
end

local function Paper(name, texture)
    return CreateMaterial("zpn_bossdeath_" .. name, "UnlitGeneric", {
        ["$basetexture"] = texture,
        ["$vertexcolor"] = 1,
        ["$vertexalpha"] = 1,
        ["$translucent"] = 1,
        ["$nocull"] = 1,
    })
end

local LIGHT = Flat("light", true)
local CHAR = Flat("char", false)

local KINDS = {
    {mat = Paper("bit", "zerochain/zpn/particles/partypopper/zpn_confetti_bit"), w = 9, h = 9, tint = true, weight = 32},
    {mat = Paper("string", "zerochain/zpn/particles/partypopper/zpn_confetti_string"), w = 5, h = 20, tint = true, weight = 16},
    {mat = Paper("face", "zerochain/zpn/particles/partypopper/zpn_pumbkinface"), w = 20, h = 20, tint = true, weight = 22},
    {mat = Paper("corn", "zerochain/zpn/particles/partypopper/zpn_candycorn"), w = 15, h = 15, tint = false, weight = 16},
    {mat = Paper("leaf1", "zerochain/zpn/particles/leafstorm/zpn_leaf01"), w = 20, h = 20, tint = false, weight = 7},
    {mat = Paper("leaf3", "zerochain/zpn/particles/leafstorm/zpn_leaf03"), w = 20, h = 20, tint = false, weight = 7},
}

local WEIGHT = 0
for _, kind in ipairs(KINDS) do WEIGHT = WEIGHT + kind.weight end

local TINTS = {
    {255, 120, 20},
    {255, 170, 40},
    {150, 70, 215},
    {110, 215, 70},
    {235, 225, 200},
    {45, 35, 55},
}

local BONES = {"hip_jnt", "shoulder_jnt", "head_jnt", "r_arm_jnt", "r_ellbow_jnt", "l_alm_jnt", "l_ellbow_jnt"}

local COS, SIN = {}, {}
for i = 0, SEGMENTS do
    local a = i / SEGMENTS * math.pi * 2
    COS[i], SIN[i] = math.cos(a), math.sin(a)
end

local function Smooth(x)
    x = math.Clamp(x, 0, 1)
    return x * x * (3 - 2 * x)
end

local function OutCubic(x)
    local i = 1 - math.Clamp(x, 0, 1)
    return 1 - i * i * i
end

local function Near(pos, dist)
    local ply = LocalPlayer()
    return IsValid(ply) and ply:GetPos():DistToSqr(pos) < dist * dist
end

local function Hidden()
end

local function Floor(pos)
    local tr = util.TraceLine({start = pos + UP * 40, endpos = pos - UP * 200, mask = MASK_SOLID_BRUSHONLY})
    if tr.Hit and not tr.StartSolid then return tr.HitPos end
    return pos
end

local function RemoveScene(index)
    local scene = table.remove(Scenes, index)
    if IsValid(scene.model) then scene.model:Remove() end
    for _, prop in ipairs(scene.props) do
        if IsValid(prop.ent) then prop.ent:Remove() end
    end
    if IsValid(scene.boss) and scene.boss.zpn_DeathHidden then
        scene.boss.zpn_DeathHidden = nil
        scene.boss.RenderOverride = nil
    end
end

local function Clear()
    for i = #Scenes, 1, -1 do RemoveScene(i) end
end

Clear()

local function Pose(scene, age)
    if age < HIT then return 0.15 * OutCubic(age / HIT) end
    local hold = scene.throes - SWELL
    local t = math.min(age, hold) - HIT
    local span = math.max(hold - HIT, 0.1)
    local cycle = 0.15 + 0.235 * (1 - math.cos(1.9 * t + 0.65 * t * t / span))
    if age <= hold then return cycle end
    local settle = Smooth((age - hold) / 0.6)
    return Lerp(settle, cycle, 0.2) + math.sin(age * 47) * 0.006 * settle
end

local function BodyPoint(scene, bone)
    local model = scene.model
    if IsValid(model) and bone then
        local pos, ang = model:GetBonePosition(bone)
        if pos and pos ~= model:GetPos() then return pos, ang end
    end
    return scene.pos + Vector(math.Rand(-70, 70), math.Rand(-70, 70), math.Rand(130, 320)), angle_zero
end

local function Burst(effect, pos, ang)
    local fx = zpn.Boss.FX
    if fx and fx.Burst then fx.Burst(effect, pos, ang or angle_zero) end
end

local function Smoke(pos, count, speed, from, to, life, shade)
    local emitter = ParticleEmitter(pos, false)
    if not emitter then return end
    for i = 1, count do
        local particle = emitter:Add("particle/smokesprites_000" .. math.random(1, 9), pos + VectorRand() * from * 0.4)
        if particle then
            particle:SetVelocity(VectorRand() * speed + Vector(0, 0, speed * 0.9))
            particle:SetDieTime(life * math.Rand(0.7, 1.25))
            particle:SetStartAlpha(math.random(150, 210))
            particle:SetEndAlpha(0)
            particle:SetStartSize(from * math.Rand(0.7, 1.2))
            particle:SetEndSize(to * math.Rand(0.8, 1.3))
            particle:SetRoll(math.Rand(0, 360))
            particle:SetRollDelta(math.Rand(-0.8, 0.8))
            particle:SetColor(shade, shade * 0.92, shade * 0.85)
            particle:SetAirResistance(90)
            particle:SetGravity(Vector(0, 0, 55))
            particle:SetLighting(false)
        end
    end
    emitter:Finish()
end

local function Flames(pos, count, speed, size, life)
    local emitter = ParticleEmitter(pos, false)
    if not emitter then return end
    for i = 1, count do
        local particle = emitter:Add("particles/flamelet" .. math.random(1, 5), pos + VectorRand() * size * 0.5)
        if particle then
            particle:SetVelocity(VectorRand() * speed + Vector(0, 0, speed * 0.5))
            particle:SetDieTime(life * math.Rand(0.6, 1.2))
            particle:SetStartAlpha(255)
            particle:SetEndAlpha(0)
            particle:SetStartSize(size * math.Rand(0.6, 1.1))
            particle:SetEndSize(size * math.Rand(1.6, 2.6))
            particle:SetRoll(math.Rand(0, 360))
            particle:SetRollDelta(math.Rand(-2, 2))
            particle:SetColor(255, math.random(150, 215), math.random(60, 110))
            particle:SetAirResistance(140)
            particle:SetGravity(Vector(0, 0, 120))
            particle:SetLighting(false)
        end
    end
    emitter:Finish()
end

local function Embers(pos, count, spread, rise, life)
    local emitter = ParticleEmitter(pos, false)
    if not emitter then return end
    for i = 1, count do
        local particle = emitter:Add("effects/fire_embers" .. math.random(1, 3), pos + Vector(math.Rand(-spread, spread), math.Rand(-spread, spread), math.Rand(0, 60)))
        if particle then
            particle:SetVelocity(Vector(math.Rand(-40, 40), math.Rand(-40, 40), rise * math.Rand(0.6, 1.3)))
            particle:SetDieTime(life * math.Rand(0.7, 1.2))
            particle:SetStartAlpha(255)
            particle:SetEndAlpha(0)
            particle:SetStartSize(math.Rand(7, 14))
            particle:SetEndSize(2)
            particle:SetRoll(math.Rand(0, 360))
            particle:SetRollDelta(math.Rand(-3, 3))
            particle:SetColor(255, math.random(140, 200), 60)
            particle:SetAirResistance(30)
            particle:SetGravity(Vector(math.Rand(-20, 20), math.Rand(-20, 20), 30))
            particle:SetLighting(false)
        end
    end
    emitter:Finish()
end

local function PickKind()
    local roll = math.Rand(0, WEIGHT)
    for index, kind in ipairs(KINDS) do
        roll = roll - kind.weight
        if roll <= 0 then return index end
    end
    return 1
end

local function Confetti(scene, origin, count, slow, fast, up, age, life)
    for i = 1, count do
        if scene.pieceCount >= MAX_PIECES then return end
        local index = PickKind()
        local kind = KINDS[index]
        local dir = VectorRand()
        dir.z = math.abs(dir.z) * up + 0.3
        dir:Normalize()
        local speed = math.Rand(slow, fast)
        local tint = TINTS[math.random(#TINTS)]
        local scale = math.Rand(0.75, 1.3)
        local list = scene.pieces[index]
        list[#list + 1] = {
            x = origin.x, y = origin.y, z = origin.z,
            vx = dir.x * speed, vy = dir.y * speed, vz = dir.z * speed,
            pitch = math.Rand(0, 360), yaw = math.Rand(0, 360), roll = math.Rand(0, 360),
            dp = math.Rand(-420, 420), dy = math.Rand(-260, 260), dr = math.Rand(-120, 120),
            w = kind.w * scale, h = kind.h * scale,
            r = kind.tint and tint[1] or 255, g = kind.tint and tint[2] or 255, b = kind.tint and tint[3] or 255,
            k = math.Rand(2.2, 3.2), g0 = math.Rand(250, 340),
            f = math.Rand(1.6, 3.4), seed = math.Rand(0, 6.28), sway = math.Rand(18, 46),
            rest = math.Rand(1.2, 2.4),
            die = math.min(age + life * math.Rand(0.8, 1.15), scene.length - 0.1),
        }
        scene.pieceCount = scene.pieceCount + 1
    end
end

local function Sparks(scene, origin, count, slow, fast, age)
    for i = 1, count do
        if #scene.sparks >= MAX_SPARKS then return end
        local dir = VectorRand()
        dir.z = math.abs(dir.z) + 0.15
        dir:Normalize()
        local speed = math.Rand(slow, fast)
        scene.sparks[#scene.sparks + 1] = {
            x = origin.x, y = origin.y, z = origin.z,
            vx = dir.x * speed, vy = dir.y * speed, vz = dir.z * speed,
            w = math.Rand(2, 4.5),
            born = age,
            die = age + math.Rand(0.5, 1.3),
        }
    end
end

local function Fling(scene, mdl, pos, vel, scale, age, life)
    if #scene.props >= MAX_PROPS or not util.IsValidModel(mdl) then return end
    local prop = ents.CreateClientProp(mdl)
    if not IsValid(prop) then return end
    prop:SetPos(pos)
    prop:SetAngles(AngleRand())
    prop:Spawn()
    prop:SetCollisionGroup(COLLISION_GROUP_WORLD)
    prop:SetModelScale(scale, 0)
    prop:DrawShadow(false)
    local phys = prop:GetPhysicsObject()
    if not IsValid(phys) then
        prop:Remove()
        return
    end
    phys:SetMaterial("default_silent")
    phys:SetVelocity(vel)
    phys:AddAngleVelocity(VectorRand() * 700)
    scene.props[#scene.props + 1] = {ent = prop, die = age + life}
end

local function Shard(scene, pos, slow, fast, age)
    local mdl = "models/zerochain/props_pumpkinnight/zpn_pumpkin0" .. math.random(1, 4) .. "_break0" .. math.random(1, 10) .. ".mdl"
    local dir = VectorRand()
    dir.z = math.abs(dir.z) + 0.4
    dir:Normalize()
    Fling(scene, mdl, pos, dir * math.Rand(slow, fast), math.Rand(1.3, 2), age, math.Rand(6, 8.5))
end

local function Candy(scene, pos, age)
    local models = zpn.Theme and zpn.Theme.Candytypes
    if not istable(models) then return end
    local mdl = table.Random(table.GetKeys(models))
    local dir = VectorRand()
    dir.z = math.abs(dir.z) * 2 + 1.2
    dir:Normalize()
    Fling(scene, mdl, pos, dir * math.Rand(450, 900), math.Rand(1.6, 2.4), age, math.Rand(6.5, 9))
end

local function Pulse(scene, age, from, to, life, width, r, g, b, alpha, inward)
    scene.rings[#scene.rings + 1] = {born = age, life = life, from = from, to = to, width = width, r = r, g = g, b = b, alpha = alpha, inward = inward}
end

local function Cracks(scene)
    local segments = {}
    local function Walk(x, y, heading, nodes, width, start, step)
        local ax, ay = x, y
        local az = scene.ground.z
        local wa = width
        for node = 1, nodes do
            heading = heading + math.Rand(-0.55, 0.55)
            local length = math.Rand(55, 90)
            local bx, by = ax + math.cos(heading) * length, ay + math.sin(heading) * length
            local bz = az
            local tr = util.TraceLine({start = Vector(bx, by, az + 40), endpos = Vector(bx, by, az - 60), mask = MASK_SOLID_BRUSHONLY})
            if tr.Hit and not tr.StartSolid then bz = tr.HitPos.z end
            local wb = width * (1 - node / (nodes + 1))
            local px, py = -(by - ay) / length, (bx - ax) / length
            segments[#segments + 1] = {
                at = start + (node - 1) * step,
                a1 = Vector(ax + px * wa, ay + py * wa, az + 3), a2 = Vector(bx + px * wb, by + py * wb, bz + 3),
                a3 = Vector(bx - px * wb, by - py * wb, bz + 3), a4 = Vector(ax - px * wa, ay - py * wa, az + 3),
                b1 = Vector(ax + px * wa * 2.6, ay + py * wa * 2.6, az + 2), b2 = Vector(bx + px * wb * 2.6, by + py * wb * 2.6, bz + 2),
                b3 = Vector(bx - px * wb * 2.6, by - py * wb * 2.6, bz + 2), b4 = Vector(ax - px * wa * 2.6, ay - py * wa * 2.6, az + 2),
            }
            if node == 4 and nodes > 6 then
                Walk(bx, by, heading + (math.random(2) == 1 and 0.9 or -0.9), 5, wb * 0.8, start + node * step, step)
            end
            ax, ay, az, wa = bx, by, bz, wb
        end
    end
    local count = 9
    for i = 1, count do
        local heading = (i + math.Rand(-0.3, 0.3)) / count * math.pi * 2
        local radius = math.Rand(90, 140)
        Walk(scene.pos.x + math.cos(heading) * radius, scene.pos.y + math.sin(heading) * radius, heading, math.random(9, 13), math.Rand(6, 9), math.Rand(0, 0.12), 0.062)
    end
    return segments
end

local function Rupture(scene, age, quiet)
    local model = scene.model
    local bone = IsValid(model) and scene.bones[math.random(#scene.bones)] or nil
    local pos, ang = BodyPoint(scene, bone)
    local out = pos - scene.core
    out.z = math.abs(out.z) * 0.5 + 20
    out = out + VectorRand() * 60
    out:Normalize()
    local localDir = WorldToLocal(out, angle_zero, vector_origin, ang)
    scene.shafts[#scene.shafts + 1] = {bone = bone, offset = pos - scene.pos, dir = localDir, born = age, length = math.Rand(520, 900), seed = math.Rand(0, 6.28), width = math.Rand(38, 70)}
    if quiet then return end
    scene.kick = 1
    Pulse(scene, age, 1000, 140, 0.9, 12, 255, 150, 40, 210, true)
    if not Near(scene.pos, RANGE) then return end
    Burst("zpn_pumpkinsmash", pos)
    Flames(pos, 7, 160, 22, 0.55)
    Smoke(pos, 3, 60, 28, 90, 1.6, 70)
    Sparks(scene, pos, 12, 250, 650, age)
    Confetti(scene, pos, 8, 200, 520, 1, age, 6)
    Shard(scene, pos, 250, 520, age)
    sound.Play("physics/flesh/flesh_squishy_impact_hard" .. math.random(1, 4) .. ".wav", pos, 90, math.random(60, 80), 1)
    sound.Play("ambient/fire/gascan_ignite1.wav", pos, 85, math.random(95, 125), 0.6)
end

local function Explode(scene, age)
    local core = scene.core
    scene.kick = 3
    Pulse(scene, age, 120, 2400, 1.1, 36, 255, 225, 170, 255, false)
    Pulse(scene, age + 0.18, 120, 2100, 1.2, 26, 255, 150, 40, 230, false)
    Pulse(scene, age + 0.36, 120, 1800, 1.3, 18, 255, 95, 20, 200, false)
    util.Decal("Scorch", scene.ground + UP * 16, scene.ground - UP * 48)
    for i = 1, 6 do
        local a = i / 6 * math.pi * 2 + math.Rand(-0.3, 0.3)
        local spot = scene.ground + Vector(math.cos(a), math.sin(a), 0) * math.Rand(110, 210)
        util.Decal("Scorch", spot + UP * 16, spot - UP * 48)
    end
    if not Near(scene.pos, RANGE) then return end
    for i = 0, 2 do
        Burst("zpn_fireexplosion", scene.pos + UP * (80 + i * 120))
    end
    for i = 1, 4 do
        local a = i / 4 * math.pi * 2
        Burst("zpn_pumpkinsmash", core + Vector(math.cos(a) * 90, math.sin(a) * 90, math.Rand(-60, 80)))
    end
    for i = 1, 6 do
        Burst(i % 2 == 0 and "zpn_pumbkin_shot" or "zpn_candycorn_shot", core, Angle(-62, i * 60, 0))
    end
    Flames(core, 46, 520, 70, 0.8)
    Smoke(core, 26, 260, 70, 300, 4.2, 55)
    Embers(scene.ground, 40, 220, 170, 4)
    Sparks(scene, core, 150, 500, 1500, age)
    Confetti(scene, core, 340, 350, 1250, 1.6, age, 10)
    for i = 1, 26 do
        Shard(scene, core + VectorRand() * 70, 450, 1100, age)
    end
    for i = 1, 30 do
        Candy(scene, core + VectorRand() * 50, age)
    end
    if scene.preview then util.ScreenShake(scene.pos, 12, 40, 1.6, 3200) end
    sound.Play("ambient/explosions/explode_4.wav", core, 100, 85, 1)
    sound.Play("zpn/sfx/zpn_partypopper_heavy.wav", core, 95, 90, 1)
    sound.Play("zpn/sfx/zpn_boss_smash.wav", core, 95, 70, 0.9)
    if Near(scene.pos, 3000) then scene.flash = RealTime() end
end

function zpn.Boss.DeathScene(boss, pos, serverTime, throes, yaw)
    throes = throes and throes > 0 and throes or THROES
    local delay = math.max(CurTime() - serverTime, 0)
    if delay > throes - 0.5 then return end
    if IsValid(boss) and boss.zpn_DeathSceneStarted then return end
    if IsValid(boss) then boss.zpn_DeathSceneStarted = true end
    while #Scenes >= 2 do RemoveScene(1) end
    local ground = Floor(pos)
    local scene = {
        boss = IsValid(boss) and boss or nil,
        pos = Vector(pos.x, pos.y, pos.z),
        ang = Angle(0, yaw or (IsValid(boss) and boss:GetAngles().y or 0), 0),
        core = pos + UP * 210,
        ground = ground,
        floor = ground.z,
        born = RealTime() - delay,
        throes = throes,
        length = throes + AFTER,
        last = delay,
        kick = 0,
        pieces = {},
        pieceCount = 0,
        sparks = {},
        props = {},
        shafts = {},
        rings = {},
        bones = {},
        ruptures = {},
        cues = {},
        nextSmoke = 0,
        nextWork = 0,
        works = 0,
    }
    for index in ipairs(KINDS) do scene.pieces[index] = {} end
    local at, gap = 1.2, 1.15
    while at < throes - 0.3 do
        scene.ruptures[#scene.ruptures + 1] = at
        at = at + gap
        gap = math.max(gap * 0.86, 0.22)
    end
    local model = ClientsideModel(zpn.Theme.Boss.model_main, RENDERGROUP_OPAQUE)
    if IsValid(model) then
        scene.model = model
        model:SetNoDraw(true)
        model:SetPos(scene.pos)
        model:SetAngles(scene.ang)
        model:ResetSequence(model:LookupSequence(zpn.Theme.Boss.anim.action_death))
        model:SetCycle(0)
        for _, name in ipairs(BONES) do
            local bone = model:LookupBone(name)
            if bone then scene.bones[#scene.bones + 1] = bone end
        end
        if IsValid(boss) then
            boss.zpn_DeathHidden = true
            boss.RenderOverride = Hidden
            boss:DrawShadow(false)
        end
    end
    scene.cracks = Cracks(scene)
    Scenes[#Scenes + 1] = scene
    return scene
end

net.Receive("zpn_Boss_Death_net", function()
    local boss = net.ReadEntity()
    local pos = net.ReadVector()
    local started = net.ReadFloat()
    local throes = net.ReadFloat()
    zpn.Boss.DeathScene(boss, pos, started, throes)
end)

local function Cue(scene, age, key, at, path, level, pitch, volume)
    if age < at or scene.cues[key] then return end
    scene.cues[key] = true
    if age - at > 0.6 or not Near(scene.pos, RANGE) then return end
    sound.Play(path, scene.core, level, pitch, volume)
end

local function Simulate(scene, age, dt, now)
    local floor = scene.floor
    for _, list in ipairs(scene.pieces) do
        for i = #list, 1, -1 do
            local p = list[i]
            if age >= p.die then
                list[i] = list[#list]
                list[#list] = nil
                scene.pieceCount = scene.pieceCount - 1
            elseif not p.landed then
                local k = p.k * dt
                p.vx = p.vx - p.vx * k
                p.vy = p.vy - p.vy * k
                p.vz = p.vz - p.vz * k - p.g0 * dt
                local sway = math.sin(now * p.f + p.seed) * p.sway
                p.x = p.x + (p.vx + sway * math.cos(p.seed)) * dt
                p.y = p.y + (p.vy + sway * math.sin(p.seed)) * dt
                p.z = p.z + p.vz * dt
                p.pitch = p.pitch + p.dp * dt
                p.yaw = p.yaw + p.dy * dt
                p.roll = p.roll + p.dr * dt
                if p.vz < 0 and p.z <= floor + p.rest then
                    p.landed = true
                    p.z = floor + p.rest
                    p.pitch = 90
                end
            end
        end
    end
    local sparks = scene.sparks
    for i = #sparks, 1, -1 do
        local s = sparks[i]
        if age >= s.die or s.z < floor then
            sparks[i] = sparks[#sparks]
            sparks[#sparks] = nil
        else
            local k = 0.9 * dt
            s.vx = s.vx - s.vx * k
            s.vy = s.vy - s.vy * k
            s.vz = s.vz - s.vz * k - 620 * dt
            s.x = s.x + s.vx * dt
            s.y = s.y + s.vy * dt
            s.z = s.z + s.vz * dt
        end
    end
    local props = scene.props
    for i = #props, 1, -1 do
        local prop = props[i]
        local left = prop.die - age
        if left <= 0 or not IsValid(prop.ent) then
            if IsValid(prop.ent) then prop.ent:Remove() end
            table.remove(props, i)
        elseif left < 1.2 then
            TINT.r, TINT.g, TINT.b, TINT.a = 255, 255, 255, 255 * left / 1.2
            prop.ent:SetRenderMode(RENDERMODE_TRANSCOLOR)
            prop.ent:SetColor(TINT)
        end
    end
    local rings = scene.rings
    for i = #rings, 1, -1 do
        if age >= rings[i].born + rings[i].life then table.remove(rings, i) end
    end
end

hook.Add("Think", "zpn_Boss_DeathScene", function()
    if #Scenes == 0 then return end
    local now = RealTime()
    for i = #Scenes, 1, -1 do
        local scene = Scenes[i]
        local age = now - scene.born
        if age >= scene.length then
            RemoveScene(i)
        else
            local dt = math.Clamp(age - scene.last, 0, 0.05)
            local throes = scene.throes
            local fresh = age - scene.last < 0.6
            scene.last = age
            scene.kick = math.max(scene.kick - dt * 2.2, 0)
            while scene.ruptures[1] and age >= scene.ruptures[1] do
                local at = table.remove(scene.ruptures, 1)
                Rupture(scene, age, age - at > 0.6)
            end
            Cue(scene, age, "howl", throes - 2.4, "zpn/sfx/zpn_boss_howl_slow.wav", 100, 72, 0.85)
            Cue(scene, age, "inhale", throes - SWELL, "ambient/levels/labs/teleport_preblast_suckin1.wav", 95, 100, 0.7)
            Cue(scene, age, "candy1", throes + 0.35, "zpn/sfx/zpn_candy_collect01.wav", 90, 100, 0.8)
            Cue(scene, age, "candy2", throes + 0.6, "zpn/sfx/zpn_candy_collect02.wav", 90, 112, 0.8)
            Cue(scene, age, "candy3", throes + 0.85, "zpn/sfx/zpn_candy_collect03.wav", 90, 124, 0.8)
            if age >= throes and not scene.exploded then
                scene.exploded = true
                if IsValid(scene.model) then
                    scene.model:Remove()
                    scene.model = nil
                end
                if fresh and age - throes < 0.6 then Explode(scene, age) end
                scene.nextSmoke = age
                scene.nextWork = throes + 0.9
            end
            if scene.exploded and Near(scene.pos, RANGE) then
                if age < throes + 2.6 and age >= scene.nextSmoke then
                    scene.nextSmoke = age + 0.12
                    Smoke(scene.ground + UP * 40, 2, 70, 60, 240, 3.6, 60)
                    Embers(scene.ground, 3, 200, 150, 3.5)
                end
                if scene.works < 10 and age >= scene.nextWork then
                    scene.nextWork = age + 0.38
                    scene.works = scene.works + 1
                    local a = scene.works * 2.399963
                    local spot = scene.pos + Vector(math.cos(a) * math.Rand(220, 520), math.sin(a) * math.Rand(220, 520), math.Rand(380, 620))
                    Burst("zpn_ppp_burst", spot)
                    Confetti(scene, spot, 14, 120, 420, 0.6, age, 8)
                    sound.Play("zpn/sfx/zpn_partypopper_projectile_explosion.wav", spot, 90, math.random(92, 112), 0.5)
                end
            end
            Simulate(scene, age, dt, now)
            local after = math.max(age - throes, 0)
            local dl = after < 2.2 and Near(scene.pos, 4000) and DynamicLight(58210 + i)
            if dl then
                local charge = math.Clamp(age / throes, 0, 1)
                dl.Pos = scene.core
                dl.r, dl.g, dl.b = 255, 140 + 60 * scene.kick / 3, 40
                dl.Brightness = scene.exploded and math.max(7 - after * 3.5, 0) + scene.kick or 1 + charge * charge * 3.5 + scene.kick * 1.5
                dl.Size = scene.exploded and 1900 or 600 + charge * 500 + scene.kick * 150
                dl.Decay = 1200
                dl.DieTime = CurTime() + 0.12
            end
        end
    end
end)

hook.Add("PostDrawOpaqueRenderables", "zpn_Boss_DeathScene", function(depth, skybox, skybox3D)
    if depth or skybox or skybox3D or #Scenes == 0 then return end
    local now = RealTime()
    for _, scene in ipairs(Scenes) do
        local model = scene.model
        local age = now - scene.born
        if IsValid(model) and age < scene.throes then
            local charge = math.Clamp(age / scene.throes, 0, 1)
            local swell = math.Clamp((age - (scene.throes - SWELL)) / SWELL, 0, 1)
            local cycle = Pose(scene, age)
            local scale = 1 + 0.02 * charge * math.sin(age * 11) + 0.14 * Smooth(swell) + 0.03 * swell * math.sin(age * 34)
            if swell > 0.93 then scale = scale + (swell - 0.93) / 0.07 * 0.22 end
            local shake = 1.2 + 7 * charge * charge + 6 * swell + scene.kick * 4
            P:SetUnpacked(
                scene.pos.x + (math.sin(age * 61.3) + math.sin(age * 37.1)) * 0.5 * shake,
                scene.pos.y + (math.sin(age * 53.7 + 1.3) + math.sin(age * 29.9 + 0.4)) * 0.5 * shake,
                scene.pos.z + SINK * Smooth(cycle) * scale
            )
            model:SetPos(P)
            model:SetModelScale(scale, 0)
            model:SetCycle(cycle)
            model:SetupBones()
            local heat = Smooth((charge - 0.25) / 0.75)
            local flicker = 1 + math.sin(age * 41) * 0.18 * heat + scene.kick * 0.25
            render.SetColorModulation((1 + 2.4 * heat) * flicker, (1 + heat) * flicker, math.max(1 - 0.35 * heat, 0.2) * flicker)
            model:DrawModel()
            render.SetColorModulation(1, 1, 1)
        end
    end
end)

local function DrawRing(scene, ring, age)
    local t = (age - ring.born) / ring.life
    if t < 0 or t >= 1 then return end
    local eased = ring.inward and t * t or OutCubic(t)
    local radius = Lerp(eased, ring.from, ring.to)
    local alpha = ring.inward and ring.alpha * t or ring.alpha * (1 - t) * (1 - t)
    if alpha < 2 then return end
    local half = ring.width * (ring.inward and 1 or 1 - t * 0.7) * 0.5
    local inner, outer = math.max(radius - half, 0), radius + half
    local cx, cy, z = scene.ground.x, scene.ground.y, scene.ground.z + 4
    local r, g, b = ring.r, ring.g, ring.b
    mesh.Begin(MATERIAL_QUADS, SEGMENTS)
    for i = 0, SEGMENTS - 1 do
        local c0, s0, c1, s1 = COS[i], SIN[i], COS[i + 1], SIN[i + 1]
        P:SetUnpacked(cx + c0 * inner, cy + s0 * inner, z)
        mesh.Position(P)
        mesh.Color(r, g, b, alpha)
        mesh.AdvanceVertex()
        P:SetUnpacked(cx + c0 * outer, cy + s0 * outer, z)
        mesh.Position(P)
        mesh.Color(r, g, b, alpha)
        mesh.AdvanceVertex()
        P:SetUnpacked(cx + c1 * outer, cy + s1 * outer, z)
        mesh.Position(P)
        mesh.Color(r, g, b, alpha)
        mesh.AdvanceVertex()
        P:SetUnpacked(cx + c1 * inner, cy + s1 * inner, z)
        mesh.Position(P)
        mesh.Color(r, g, b, alpha)
        mesh.AdvanceVertex()
    end
    mesh.End()
end

hook.Add("PostDrawTranslucentRenderables", "zpn_Boss_DeathScene", function(depth, skybox, skybox3D)
    if depth or skybox or skybox3D or #Scenes == 0 then return end
    local now = RealTime()
    for _, scene in ipairs(Scenes) do
        local age = now - scene.born
        if age >= 0 and age < scene.length and Near(scene.pos, RANGE) then
            local throes = scene.throes
            local after = age - throes
            local out = math.Clamp((scene.length - age) / 2.5, 0, 1)
            local reveal = Smooth(age / (throes * 0.9))
            local hot = after < 0 and 120 + 100 * Smooth(age / throes) + scene.kick * 35 or 255 * math.max(1 - after / 6, 0)
            render.SetMaterial(CHAR)
            for _, seg in ipairs(scene.cracks) do
                local show = math.Clamp((reveal - seg.at) / 0.062, 0, 1)
                if show > 0 then
                    TINT.r, TINT.g, TINT.b, TINT.a = 12, 8, 6, 215 * show * out
                    render.DrawQuad(seg.b1, seg.b2, seg.b3, seg.b4, TINT)
                end
            end
            render.SetMaterial(LIGHT)
            if hot > 2 then
                for _, seg in ipairs(scene.cracks) do
                    local show = math.Clamp((reveal - seg.at) / 0.062, 0, 1)
                    if show > 0 then
                        TINT.r, TINT.g, TINT.b, TINT.a = 255, 130 + 60 * scene.kick / 3, 30, math.min(hot * show, 255)
                        render.DrawQuad(seg.a1, seg.a2, seg.a3, seg.a4, TINT)
                    end
                end
            end
            for _, ring in ipairs(scene.rings) do
                DrawRing(scene, ring, age)
            end
            if after < 0 then
                for _, shaft in ipairs(scene.shafts) do
                    local origin, ang
                    if IsValid(scene.model) and shaft.bone then
                        origin, ang = scene.model:GetBonePosition(shaft.bone)
                    end
                    if not origin then origin, ang = scene.pos + shaft.offset, angle_zero end
                    local dir = LocalToWorld(shaft.dir, angle_zero, vector_origin, ang)
                    local grow = OutCubic((age - shaft.born) / 0.35)
                    local length = shaft.length * grow * (0.92 + 0.08 * math.sin(age * 23 + shaft.seed))
                    local alpha = (150 + 70 * math.sin(age * 31 + shaft.seed)) * grow
                    BEAM_A.r, BEAM_A.g, BEAM_A.b, BEAM_A.a = 255, 215, 130, alpha
                    BEAM_B.r, BEAM_B.g, BEAM_B.b, BEAM_B.a = 255, 150, 40, alpha * 0.5
                    BEAM_C.r, BEAM_C.g, BEAM_C.b, BEAM_C.a = 255, 100, 20, 0
                    render.StartBeam(3)
                    render.AddBeam(origin, 5, 0, BEAM_A)
                    render.AddBeam(origin + dir * length * 0.45, 5 + shaft.width * 0.45, 0.5, BEAM_B)
                    render.AddBeam(origin + dir * length, 5 + shaft.width, 1, BEAM_C)
                    render.EndBeam()
                end
            end
            for _, s in ipairs(scene.sparks) do
                local fade = math.Clamp((s.die - age) / 0.35, 0, 1)
                P:SetUnpacked(s.x, s.y, s.z)
                TAIL:SetUnpacked(s.x - s.vx * 0.035, s.y - s.vy * 0.035, s.z - s.vz * 0.035)
                TINT.r, TINT.g, TINT.b, TINT.a = 255, 190, 80, 255 * fade
                render.DrawBeam(P, TAIL, s.w, 0, 1, TINT)
            end
            for index, list in ipairs(scene.pieces) do
                if #list > 0 then
                    render.SetMaterial(KINDS[index].mat)
                    for _, p in ipairs(list) do
                        local pitch, yaw = math.rad(p.pitch), math.rad(p.yaw)
                        local flat = math.cos(pitch)
                        P:SetUnpacked(p.x, p.y, p.z)
                        N:SetUnpacked(flat * math.cos(yaw), flat * math.sin(yaw), math.sin(pitch))
                        TINT.r, TINT.g, TINT.b, TINT.a = p.r, p.g, p.b, 255 * math.Clamp((p.die - age) / 1.5, 0, 1)
                        render.DrawQuadEasy(P, N, p.w, p.h, TINT, p.roll)
                    end
                end
            end
        end
    end
end)

hook.Add("HUDPaint", "zpn_Boss_DeathScene", function()
    if #Scenes == 0 then return end
    local now = RealTime()
    for _, scene in ipairs(Scenes) do
        local since = scene.flash and now - scene.flash
        if since and since < 0.14 then
            surface.SetDrawColor(255, 170, 70, 80 * (1 - since / 0.14))
            surface.DrawRect(0, 0, ScrW(), ScrH())
        end
    end
end)

hook.Add("PreCleanupMap", "zpn_Boss_DeathScene", Clear)

concommand.Add("zpn_boss_death_preview", function()
    local ply = LocalPlayer()
    if not IsValid(ply) or not zclib.Player.IsAdmin(ply) then return end
    local trace = ply:GetEyeTrace()
    if not trace.Hit or ply:GetPos():DistToSqr(trace.HitPos) > 2500 * 2500 then return end
    local pos = trace.HitPos + trace.HitNormal * 4
    local scene = zpn.Boss.DeathScene(nil, pos, CurTime(), THROES, (ply:GetPos() - pos):Angle().y)
    if not scene then return end
    scene.preview = true
    sound.Play("zpn/sfx/zpn_boss_death.wav", scene.core, 90, 100, 0.8)
end)

