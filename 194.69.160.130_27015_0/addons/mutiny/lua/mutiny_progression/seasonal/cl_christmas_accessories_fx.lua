-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/seasonal/cl_christmas_accessories_fx.lua
local MAX_DISTANCE = 1500
local RAY_DISTANCE = 900
local SOUND_DISTANCE = 700
local LIGHT_WEARERS = 6
local PARTICLES_PER_FRAME = 10
local RAYS_PER_FRAME = 96
local SOUND_GAP_MIN = 24
local SOUND_GAP_MAX = 48
local MAX_FRAME_STEP = 0.1
local LIGHT_LIFETIME = 0.12
local SOUND_LEVEL = 65
local LIGHT_BASE = 8192
local FROST_START = 0.45
local FROST_BUILD = 1 / 35
local FROST_MELT = 1 / 22
local FROST_ALPHA = 0.55
local RAY_THRESHOLD = 0.82

local MAX_DISTANCE_SQR = MAX_DISTANCE * MAX_DISTANCE
local RAY_DISTANCE_SQR = RAY_DISTANCE * RAY_DISTANCE
local SOUND_DISTANCE_SQR = SOUND_DISTANCE * SOUND_DISTANCE

local enabled = CreateClientConVar("mutiny_xmas_accessory_fx", "1", true, false, "Christmas accessory effects: 0 off, 1 on", 0, 1)

local FX = MUTINY_CHRISTMAS_ACCESSORY_FX or {}
MUTINY_CHRISTMAS_ACCESSORY_FX = FX
if FX.emitter and FX.emitter:IsValid() then FX.emitter:Finish() end
FX.emitter = nil

local sin, min, max, Rand, Clamp = math.sin, math.min, math.max, math.Rand, math.Clamp
local TAU = math.pi * 2
local matRay = Material("trails/laser")
local matFrost = Material("models/debug/debugwhite")
local smoke = {}
for i = 1, 9 do smoke[i] = string.format("particle/smokesprites_%04d", i) end
local flecks = {"effects/fleck_glass1", "effects/fleck_glass2", "effects/fleck_glass3"}
local chimes = {"ambient/levels/canals/windchime2.wav", "ambient/levels/canals/windchime4.wav", "ambient/levels/canals/windchime5.wav"}
local glass = {"physics/glass/glass_impact_soft1.wav", "physics/glass/glass_impact_soft2.wav", "physics/glass/glass_impact_soft3.wav"}
local vectorUp = Vector(0, 0, 1)

local STAR_TIPS = {{"star", 0, 0, 2.15}, {"star", 0, -2.045, 0.664}, {"star", 0, -1.264, -1.739}, {"star", 0, 1.264, -1.739}, {"star", 0, 2.045, 0.664}}
local ANTLER_TIPS = {{"antler_l", 0.6, 3.9, 6.3}, {"antler_l", 0, 2.35, 6.2}, {"antler_l", -0.8, 4.5, 6.8}, {"antler_r", 0.6, -3.9, 6.3}, {"antler_r", 0, -2.35, 6.2}, {"antler_r", -0.8, -4.5, 6.8}}
local WING_TIPS = {{"tip_l", 0.042, 8.471, 1.303}, {"tip_r", 0.042, -8.471, 1.303}}

local P = {
    xmas_star_topper_halo = {
        anim = true,
        lights = {
            {"halo", 3.848, 1.096, -1.219, 255, 90, 95, 0.8, 1.5},
            {"halo", 2.378, 2.869, -1.219, 255, 210, 122, 1.15, 1.5},
            {"halo", 0, 3.546, -1.219, 125, 255, 166, 1.6, 1.5},
            {"halo", -2.378, 2.869, -1.219, 140, 198, 255, 0.8, 1.5},
            {"halo", -3.848, 1.096, -1.219, 255, 156, 203, 1.15, 1.5},
            {"halo", -3.848, -1.096, -1.219, 255, 90, 95, 1.6, 1.5},
            {"halo", -2.378, -2.869, -1.219, 255, 210, 122, 0.8, 1.5},
            {"halo", 0, -3.546, -1.219, 125, 255, 166, 1.15, 1.5},
            {"halo", 2.378, -2.869, -1.219, 140, 198, 255, 1.6, 1.5},
            {"halo", 3.848, -1.096, -1.219, 255, 156, 203, 0.8, 1.5},
            {"star", 0, 0, 0, 255, 210, 122, 1.15, 4.6},
            {"star", 0, 0, 2.15, 242, 250, 255, 0.8, 1.3},
            {"star", 0, -2.045, 0.664, 242, 250, 255, 0.8, 1.3},
            {"star", 0, -1.264, -1.739, 242, 250, 255, 0.8, 1.3},
            {"star", 0, 1.264, -1.739, 242, 250, 255, 0.8, 1.3},
            {"star", 0, 2.045, 0.664, 242, 250, 255, 0.8, 1.3},
        },
        light = {255, 214, 140, 76, 1.3, "star", 0, 0, 0},
        emit = {kind = "spark", rate = 1.4, points = STAR_TIPS, colors = {{255, 230, 160}, {242, 250, 255}}},
        sound = {list = chimes, pitch = {150, 175}, volume = 0.22},
    },
    xmas_snow_globe_pack = {
        anim = true,
        lights = {
            {"scene", 0.95, -0.7, 3.52, 255, 210, 122, 0.8, 1.5},
        },
        light = {222, 234, 255, 64, 1, "root", 3.5, 0, 0.4},
        emit = {kind = "snow", rate = 2.2, sphere = {"root", 3.5, 0, 0.4, 4.2}},
        sound = {list = chimes, pitch = {95, 115}, volume = 0.2},
    },
    xmas_string_lights_scarf = {
        anim = true,
        lights = {
            {"root", 4.189, 0.925, 2.815, 255, 90, 95, 0.8, 1.5},
            {"root", 3.345, 2.569, 0.355, 125, 255, 166, 1.15, 1.5},
            {"root", 2.589, 4.62, 2.698, 255, 210, 122, 1.6, 1.5},
            {"root", 0.694, 6.063, 1.735, 140, 198, 255, 0.8, 1.5},
            {"root", -1.95, 7.236, 2.037, 255, 156, 203, 1.15, 1.5},
            {"root", -4.45, 5.955, 3.558, 242, 250, 255, 1.6, 1.5},
            {"root", -5.086, 3.077, 1.641, 255, 90, 95, 0.8, 1.5},
            {"root", -5.233, 0.943, 4.332, 125, 255, 166, 1.15, 1.5},
            {"root", -5.233, -0.944, 1.635, 255, 210, 122, 1.6, 1.5},
            {"root", -5.085, -3.076, 4.095, 140, 198, 255, 0.8, 1.5},
            {"root", -4.45, -5.955, 1.752, 255, 156, 203, 1.15, 1.5},
            {"root", -1.912, -7.074, 2.715, 242, 250, 255, 1.6, 1.5},
            {"root", 0.729, -6.228, 2.413, 255, 90, 95, 0.8, 1.5},
            {"root", 2.603, -4.645, 0.892, 125, 255, 166, 1.15, 1.5},
            {"root", 3.427, -2.624, 2.809, 255, 210, 122, 1.6, 1.5},
            {"root", 4.226, -0.933, 0.118, 140, 198, 255, 0.8, 1.5},
            {"tail_a1", 0.892, 0.079, 3.216, 255, 210, 122, 1.15, 1.5},
            {"tail_a2", 0.487, 0.006, -1.191, 140, 198, 255, 1.6, 1.5},
            {"tail_a3", 0.757, -0.066, -1.175, 255, 156, 203, 0.8, 1.5},
        },
        light = {255, 214, 170, 70, 1.2, "root", 0, 0, 1.6, mix = true},
    },
    xmas_icicle_wings = {
        anim = true,
        lights = {
            {"tip_l", 0.042, 8.471, 1.303, 191, 233, 255, 1.15, 2.4},
            {"tip_r", 0.042, -8.471, 1.303, 191, 233, 255, 1.15, 2.4},
        },
        light = {191, 233, 255, 70, 1, "root", 0, 0, 3},
        emit = {kind = "mote", rate = 1.6, points = WING_TIPS},
        sound = {list = glass, pitch = {150, 175}, volume = 0.2},
    },
    xmas_reindeer_antlers = {
        anim = true,
        lights = {
            {"antler_l", 0.6, 3.9, 6.3, 191, 233, 255, 4, 1.1},
            {"antler_l", 0, 2.35, 6.2, 191, 233, 255, 4, 1.1},
            {"antler_l", -0.8, 4.5, 6.8, 191, 233, 255, 4, 1.1},
            {"antler_r", 0.6, -3.9, 6.3, 191, 233, 255, 4, 1.1},
            {"antler_r", 0, -2.35, 6.2, 191, 233, 255, 4, 1.1},
            {"antler_r", -0.8, -4.5, 6.8, 191, 233, 255, 4, 1.1},
        },
        emit = {kind = "mote", rate = 0.9, points = ANTLER_TIPS},
        sound = {list = chimes, pitch = {165, 190}, volume = 0.2},
    },
    xmas_snowflake_earmuffs = {
        anim = true,
        glints = {points = {{"flake_l", 0, 0, 0}, {"flake_r", 0, 0, 0}}, every = {1.2, 3}, size = 1.6},
        breath = true,
    },
    xmas_holly_crown = {
        anim = true,
        lights = {
            {"root", 4.83, 0, -1.25, 255, 90, 95, 2.4, 1.7},
        },
    },
    xmas_candy_cane_cross = {
        anim = true,
    },
    xmas_frost_specs = {
        anim = true,
        glints = {points = {{"root", 0.8, 1.55, 0}, {"root", 0.8, -1.55, 0}}, every = {1.5, 3.5}, size = 1.3},
        emit = {kind = "mote", rate = 0.8, points = {{"icicles_l", 0, 0, -0.8}, {"icicles_r", 0, 0, -0.8}}},
        breath = true,
        sound = {list = glass, pitch = {165, 185}, volume = 0.16},
    },
    xmas_elf_hat = {
        anim = true,
        glints = {points = {{"tip4", -0.57, 0.37, -1.8}}, every = {2, 5}, size = 1.2},
        sound = {list = chimes, pitch = {180, 200}, volume = 0.18},
    },
    xmas_wreath_necklace = {
        anim = true,
        lights = {
            {"pendant", 1.987, 0, -0.5, 255, 210, 122, 1.15, 1.9},
        },
    },
    xmas_fn_tacticalsanta = {
        pose = true,
        emit = {kind = "snow", rate = 1.8, points = {{false, -1.6, 7.8, 24.8}}},
    },
    xmas_fn_winterholiday = {
        pose = true,
        glints = {points = {{false, -3.6, 4.6, 11.2}, {false, -3.6, -4.6, 11.2}, {false, -3.6, 0, 15.8}, {false, -3.6, 0, 6.6}}, every = {1, 2.6}, size = 1.5},
    },
    xmas_fn_snowman = {
        pose = true,
        emit = {kind = "flurry", rate = 2.4, points = {{false, -0.7, 1.3, 19.6}}},
    },
    xmas_fn_penguin = {
        pose = true,
        breath = {point = {false, -3.3, 0, 9.6}, forward = -1},
    },
    xmas_santa_hat = {
        emit = {kind = "snow", rate = 0.9, points = {{false, -13.8, -3.7, 1}}},
    },
    xmas_snowboard_goggles = {
        glints = {points = {{false, 5.6, 1.6, 0}, {false, 5.6, -1.6, 0}}, every = {1.5, 3.5}, size = 1.4},
        breath = true,
    },
}
FX.Profiles = P

for _, profile in pairs(P) do
    for _, point in ipairs(profile.lights or {}) do
        point.hot = {point[5] + (255 - point[5]) * 0.45, point[6] + (255 - point[6]) * 0.45, point[7] + (255 - point[7]) * 0.45}
    end
end

local states = setmetatable({}, {__mode = "k"})
local wearers = setmetatable({}, {__mode = "k"})
local boneCache = {}
local mouthCache = {}
local lightList, lightRank = {}, {}
local frameNo, particlesLeft, raysLeft = -1, 0, 0
local viewPos, viewRight, viewUp = Vector(), Vector(0, 1, 0), Vector(0, 0, 1)
local storm, stormNext = 0, 0
local rayColor = Color(255, 255, 255, 255)
local skyTrace = {mask = MASK_SOLID}

local function Storm()
    local X = MutinyXmas
    if X and isfunction(X.StormIntensity) then
        local ok, value = pcall(X.StormIntensity)
        if ok and isnumber(value) then return Clamp(value, 0, 1) end
    end
    local S = MutinySnow
    if not S or not isfunction(S.Intensity) then return 0 end
    local start, finish = GetGlobalFloat("MutinySnow.Start", 0), GetGlobalFloat("MutinySnow.End", 0)
    local now = CurTime()
    if finish <= start or now <= start or now >= finish then return 0 end
    local ok, value = pcall(S.Intensity, (now - start) / (finish - start))
    if ok and isnumber(value) then return Clamp(value, 0, 1) end
    return 0
end

local function Outdoors(ply)
    local pos = ply:GetPos() + Vector(0, 0, 80)
    local X = MutinyXmas
    if X and isfunction(X.Outdoors) then
        local ok, value = pcall(X.Outdoors, pos)
        if ok and value ~= nil then return value and true or false end
    end
    skyTrace.start = pos
    skyTrace.endpos = pos + Vector(0, 0, 16384)
    skyTrace.filter = ply
    local tr = util.TraceLine(skyTrace)
    skyTrace.filter = nil
    return tr.HitSky and not tr.StartSolid
end

local function BeginFrame(frame, now)
    if frameNo == frame then return end
    frameNo = frame
    particlesLeft, raysLeft = PARTICLES_PER_FRAME, RAYS_PER_FRAME
    table.sort(lightList, function(a, b) return a.dist < b.dist end)
    for key in pairs(lightRank) do lightRank[key] = nil end
    for i = 1, min(#lightList, LIGHT_WEARERS) do lightRank[lightList[i].ply] = true end
    for i = #lightList, 1, -1 do lightList[i] = nil end
    viewPos = EyePos()
    local view = EyeAngles()
    viewRight, viewUp = view:Right(), view:Up()
    if now >= stormNext then
        stormNext = now + 0.25
        storm = Storm()
    end
end

local function GetEmitter()
    local emitter = FX.emitter
    if emitter and emitter:IsValid() then return emitter end
    emitter = ParticleEmitter(vector_origin, false)
    FX.emitter = emitter
    return emitter
end

local function Particle(material, pos, life)
    if particlesLeft <= 0 then return end
    local emitter = GetEmitter()
    if not emitter then return end
    local particle = emitter:Add(material, pos)
    if not particle then return end
    particlesLeft = particlesLeft - 1
    particle:SetDieTime(life)
    particle:SetLighting(false)
    particle:SetCollide(false)
    return particle
end

local function Twinkle(period, now)
    return 0.15 + 0.425 * (sin(TAU * now / period) + 1)
end

local function BoneIndex(cs, name)
    local model = cs.m_sModel or ""
    local cache = boneCache[model]
    if not cache then
        cache = {}
        boneCache[model] = cache
    end
    local index = cache[name]
    if index == nil then
        index = cs:LookupBone(name) or -1
        cache[name] = index
    end
    return index
end

local function Position(cs, bone, x, y, z)
    if bone then
        local index = BoneIndex(cs, bone)
        if index >= 0 then
            local matrix = cs:GetBoneMatrix(index)
            if matrix then
                local ang = matrix:GetAngles()
                return matrix:GetTranslation() + ang:Forward() * x - ang:Right() * y + ang:Up() * z
            end
        end
    end
    local scale = cs:GetModelScale() or 1
    return cs:LocalToWorld(Vector(x * scale, y * scale, z * scale))
end

local function PointPosition(cs, point)
    return Position(cs, point[1], point[2], point[3], point[4])
end

local function Mouth(ply)
    local model = ply:GetModel() or ""
    local index = mouthCache[model]
    if index == nil then
        local mouth, eyes = ply:LookupAttachment("mouth") or 0, ply:LookupAttachment("eyes") or 0
        index = mouth > 0 and mouth or (eyes > 0 and -eyes or 0)
        mouthCache[model] = index
    end
    if index == 0 then return end
    local attachment = ply:GetAttachment(math.abs(index))
    if not attachment then return end
    local forward = ply:EyeAngles():Forward()
    if index < 0 then return attachment.Pos - attachment.Ang:Up() * 3 + forward * 1.5, forward end
    return attachment.Pos + forward * 0.8, forward
end

local function Ray(pos, length, width, r, g, b)
    if raysLeft <= 0 then return end
    raysLeft = raysLeft - 1
    rayColor.r, rayColor.g, rayColor.b = r, g, b
    local h, v = viewRight * length, viewUp * length
    render.SetMaterial(matRay)
    render.StartBeam(3)
    render.AddBeam(pos - h, 0, 0, rayColor)
    render.AddBeam(pos, width, 0.5, rayColor)
    render.AddBeam(pos + h, 0, 1, rayColor)
    render.EndBeam()
    render.StartBeam(3)
    render.AddBeam(pos - v, 0, 0, rayColor)
    render.AddBeam(pos, width, 0.5, rayColor)
    render.AddBeam(pos + v, 0, 1, rayColor)
    render.EndBeam()
end

local function Snow(pos, velocity, size, alpha)
    local particle = Particle("particle/snow", pos, Rand(1.8, 2.6))
    if not particle then return end
    particle:SetVelocity(velocity)
    particle:SetGravity(Vector(0, 0, -16))
    particle:SetAirResistance(35)
    particle:SetStartAlpha(alpha)
    particle:SetEndAlpha(0)
    particle:SetStartSize(size)
    particle:SetEndSize(size * 0.5)
    particle:SetRoll(Rand(0, TAU))
    particle:SetRollDelta(Rand(-1.5, 1.5))
    particle:SetColor(240, 246, 255)
end

local function Mote(pos, velocity)
    local particle = Particle(flecks[math.random(#flecks)], pos, Rand(0.9, 1.4))
    if not particle then return end
    particle:SetVelocity(velocity)
    particle:SetGravity(Vector(0, 0, -12))
    particle:SetAirResistance(20)
    particle:SetStartAlpha(255)
    particle:SetEndAlpha(0)
    particle:SetStartSize(Rand(0.3, 0.5))
    particle:SetEndSize(0)
    particle:SetRoll(Rand(0, TAU))
    particle:SetRollDelta(Rand(-8, 8))
    particle:SetColor(200, 232, 255)
end

local function Spark(pos, direction, color)
    local particle = Particle("effects/spark", pos, Rand(0.35, 0.6))
    if not particle then return end
    particle:SetVelocity(direction * Rand(9, 15) + vectorUp * Rand(1, 3))
    particle:SetGravity(Vector(0, 0, -6))
    particle:SetAirResistance(12)
    particle:SetStartAlpha(255)
    particle:SetEndAlpha(0)
    particle:SetStartSize(0.3)
    particle:SetEndSize(0)
    particle:SetStartLength(1.4)
    particle:SetEndLength(0.1)
    particle:SetColor(color[1], color[2], color[3])
end

local function Puff(pos, direction, strength)
    for i = 1, 2 do
        local particle = Particle(smoke[math.random(#smoke)], pos + direction * (i - 1) * 0.8, Rand(1, 1.4))
        if not particle then return end
        particle:SetVelocity(direction * Rand(10, 15) + VectorRand() * 1.5 + vectorUp * 2)
        particle:SetGravity(Vector(0, 0, 4))
        particle:SetAirResistance(80)
        particle:SetStartAlpha(40 + 45 * strength)
        particle:SetEndAlpha(0)
        particle:SetStartSize(Rand(0.8, 1.3))
        particle:SetEndSize(Rand(4.5, 6.5))
        particle:SetRoll(Rand(0, TAU))
        particle:SetRollDelta(Rand(-0.6, 0.6))
        particle:SetColor(232, 240, 252)
    end
end

local function SpherePoint(cs, sphere)
    local yaw, lift = Rand(0, TAU), Rand(0.15, 1)
    local flat = math.sqrt(1 - lift * lift)
    local r = sphere[5]
    return Position(cs, sphere[1], sphere[2] + math.cos(yaw) * flat * r, sphere[3] + sin(yaw) * flat * r, sphere[4] + lift * r)
end

local function Emit(cs, state, spec, now)
    local nextSpawn = state.emit
    if not nextSpawn then
        state.emit = now + Rand(0, 1 / spec.rate)
        return
    end
    if now < nextSpawn or particlesLeft <= 0 then return end
    state.emit = now + Rand(0.6, 1.4) / (spec.rate * (1 + storm * 0.5))
    local kind = spec.kind
    if kind == "snow" then
        local pos = spec.sphere and SpherePoint(cs, spec.sphere) or PointPosition(cs, spec.points[math.random(#spec.points)])
        Snow(pos, Vector(Rand(-4, 4), Rand(-4, 4), Rand(4, 8)), Rand(0.4, 0.75), 235)
    elseif kind == "flurry" then
        local pos = PointPosition(cs, spec.points[math.random(#spec.points)])
        local yaw = Rand(0, TAU)
        Snow(pos + Vector(math.cos(yaw) * 3, sin(yaw) * 3, Rand(-1, 2)), Vector(-sin(yaw) * 9, math.cos(yaw) * 9, Rand(3, 6)), Rand(0.45, 0.8), 240)
    elseif kind == "mote" then
        local pos = PointPosition(cs, spec.points[math.random(#spec.points)])
        Mote(pos, Vector(Rand(-2, 2), Rand(-2, 2), Rand(-1, 2)))
    elseif kind == "spark" then
        local pos = PointPosition(cs, spec.points[math.random(#spec.points)])
        local direction = pos - cs:GetPos()
        direction:Normalize()
        Spark(pos, direction, spec.colors[math.random(#spec.colors)])
    end
end

local function Breath(cs, state, profile, ply, now)
    local nextPuff = state.breath
    if not nextPuff then
        state.breath = now + Rand(0.5, 3.5)
        return
    end
    if now < nextPuff or particlesLeft < 2 then return end
    state.breath = now + Rand(3, 4.2) * (1 - storm * 0.35)
    local spec = profile.breath
    if spec == true then
        local pos, direction = Mouth(ply)
        if pos then Puff(pos, direction, 0.3 + 0.7 * storm) end
        return
    end
    local direction = cs:GetForward() * spec.forward
    Puff(PointPosition(cs, spec.point), direction, 0.3 + 0.7 * storm)
end

local function Glints(cs, state, spec, now, frost)
    local glint = state.glint
    if not glint then
        state.glint = {next = now + Rand(spec.every[1], spec.every[2])}
        return
    end
    if glint.point and now - glint.start < 0.35 then
        local k = sin((now - glint.start) / 0.35 * math.pi)
        local pos = PointPosition(cs, glint.point)
        Ray(pos, spec.size * (0.6 + 0.4 * k), 0.28 * k + 0.08, 230 * k, 242 * k, 255 * k)
        return
    end
    glint.point = nil
    if now < glint.next then return end
    glint.point = spec.points[math.random(#spec.points)]
    glint.start = now
    glint.next = now + Rand(spec.every[1], spec.every[2]) * (1 - frost * 0.6)
end

local function Lights(cs, profile, now, drawRays)
    local lights = profile.lights
    local mixR, mixG, mixB, total = 0, 0, 0, 0
    for i = 1, #lights do
        local point = lights[i]
        local glow = Twinkle(point[8], now)
        if profile.light and profile.light.mix then
            mixR, mixG, mixB, total = mixR + point[5] * glow, mixG + point[6] * glow, mixB + point[7] * glow, total + glow
        end
        if drawRays and glow > RAY_THRESHOLD then
            local k = (glow - RAY_THRESHOLD) / (1 - RAY_THRESHOLD)
            local hot = point.hot
            Ray(Position(cs, point[1], point[2], point[3], point[4]), point[9] * (0.55 + 0.45 * k), max(0.14, point[9] * 0.09) * (0.5 + 0.5 * k), hot[1] * k, hot[2] * k, hot[3] * k)
        end
    end
    if total > 0 then return mixR / total, mixG / total, mixB / total, total / #lights end
end

local function Light(ply, cs, spec, now, r, g, b, glow)
    local light = DynamicLight(LIGHT_BASE + ply:EntIndex())
    if not light then return end
    light.pos = Position(cs, spec[6], spec[7], spec[8], spec[9])
    light.r = r or spec[1]
    light.g = g or spec[2]
    light.b = b or spec[3]
    light.size = spec[4]
    light.brightness = spec[5] * (0.75 + 0.35 * (glow or 0.7))
    light.decay = spec[4] * 6
    light.dietime = now + LIGHT_LIFETIME
    light.style = 0
end

local function Sound(cs, state, spec, now, distSqr)
    if distSqr > SOUND_DISTANCE_SQR then return end
    local nextSound = state.sound
    if not nextSound then
        state.sound = now + Rand(6, SOUND_GAP_MAX)
        return
    end
    if now < nextSound then return end
    state.sound = now + Rand(SOUND_GAP_MIN, SOUND_GAP_MAX)
    sound.Play(spec.list[math.random(#spec.list)], cs:GetPos(), SOUND_LEVEL, math.random(spec.pitch[1], spec.pitch[2]), spec.volume)
end

local function FrostPoint(cs)
    local mins, maxs = cs:OBBMins(), cs:OBBMaxs()
    return cs:LocalToWorld(Vector(Rand(mins.x, maxs.x), Rand(mins.y, maxs.y), Rand(mins.z, maxs.z)))
end

local function FrostFX(cs, state, now, frost)
    if frost < 0.2 then return end
    local nextFleck = state.frost
    if not nextFleck then
        state.frost = now + Rand(0.5, 2) / frost
        return
    end
    if now < nextFleck then return end
    state.frost = now + Rand(0.8, 2.2) / frost
    local pos = FrostPoint(cs)
    if math.random() < 0.5 then
        Snow(pos, Vector(Rand(-1, 1), Rand(-1, 1), Rand(0, 1)), Rand(0.3, 0.5), 220)
    else
        Mote(pos, Vector(Rand(-1, 1), Rand(-1, 1), 0))
    end
    if raysLeft > 0 and math.random() < frost then
        Ray(FrostPoint(cs), 1.2, 0.2, 200, 225, 255)
    end
end

local function UpdateFrost(ply, wearer, now, frame)
    if wearer.frostFrame == frame then return wearer.frost or 0 end
    wearer.frostFrame = frame
    local dt = now - (wearer.frostTime or now)
    wearer.frostTime = now
    if dt <= 0 then return wearer.frost or 0 end
    dt = min(dt, 30)
    if now >= (wearer.skyNext or 0) then
        wearer.skyNext = now + Rand(1, 1.3)
        wearer.outdoors = storm > FROST_START and Outdoors(ply) or false
    end
    local frost = wearer.frost or 0
    local cap = wearer.outdoors and Clamp((storm - FROST_START) / (1 - FROST_START), 0, 1) or 0
    if frost < cap then
        frost = min(cap, frost + dt * FROST_BUILD * (0.4 + 0.6 * cap))
    else
        frost = max(cap, frost - dt * FROST_MELT)
    end
    wearer.frost = frost
    return frost
end

local function DrawFrost(cs, frost)
    local r, g, b = render.GetColorModulation()
    local blend = render.GetBlend()
    render.MaterialOverride(matFrost)
    render.SetColorModulation(0.82, 0.92, 1)
    render.SetBlend(frost * FROST_ALPHA)
    cs:DrawModel()
    render.SetBlend(blend)
    render.SetColorModulation(r, g, b)
    render.MaterialOverride(nil)
end

local function Advance(cs, state, profile, now)
    if profile.pose then
        if not state.posed then
            state.posed = true
            cs:ResetSequence(0)
            cs:SetCycle(0)
            cs:SetPlaybackRate(0)
        end
        return
    end
    if not profile.anim then return end
    local seq = state.seq
    if seq == nil then
        seq = cs:LookupSequence("idle") or -1
        state.seq = seq
        state.stamp = now
        if seq >= 0 then
            cs:ResetSequence(seq)
            cs:SetCycle(Rand(0, 1))
            cs:SetPlaybackRate(1)
        end
        return
    end
    if seq < 0 then return end
    local step = now - (state.stamp or now)
    state.stamp = now
    if step > 0 then cs:FrameAdvance(min(step, MAX_FRAME_STEP)) end
end

local function Wearer(ply)
    local wearer = wearers[ply]
    if not wearer then
        wearer = {}
        wearers[ply] = wearer
    end
    return wearer
end

hook.Add("SH_ACC.PostDrawAccessory", "MutinyChristmasAccessories.FX", function(target, ply, id, cs)
    local profile = P[id]
    if not profile or not IsValid(cs) or string.find(cs:GetModel() or "", "/alpine/", 1, true) then return end
    local frame = FrameNumber()
    local now = CurTime()
    local state = states[cs]
    if not state or state.id ~= id then
        state = {id = id}
        states[cs] = state
    end
    if state.frame ~= frame then
        state.frame = frame
        Advance(cs, state, profile, now)
    end
    if not enabled:GetBool() or not IsValid(ply) or target ~= ply or not ply:Alive() then return end
    if render.GetRenderTarget and render.GetRenderTarget() ~= nil then return end
    BeginFrame(frame, now)
    local distSqr = viewPos:DistToSqr(cs:GetPos())
    local me = LocalPlayer()
    local isLocal = ply == me
    if distSqr > MAX_DISTANCE_SQR and not isLocal then return end
    local wearer = Wearer(ply)
    wearer.drawFrame = frame
    local frost = UpdateFrost(ply, wearer, now, frame)
    if frost > 0.02 then DrawFrost(cs, frost) end
    if state.fxFrame == frame then return end
    state.fxFrame = frame
    local drawRays = distSqr < RAY_DISTANCE_SQR
    local r, g, b, glow
    if profile.lights then r, g, b, glow = Lights(cs, profile, now, drawRays) end
    if profile.light and wearer.lightFrame ~= frame then
        wearer.lightFrame = frame
        lightList[#lightList + 1] = {ply = ply, dist = distSqr}
        if isLocal or lightRank[ply] then Light(ply, cs, profile.light, now, r, g, b, glow) end
    end
    if drawRays and profile.glints then Glints(cs, state, profile.glints, now, frost) end
    if profile.emit then Emit(cs, state, profile.emit, now) end
    if profile.breath then Breath(cs, state, profile, ply, now) end
    if profile.sound then Sound(cs, state, profile.sound, now, distSqr) end
    FrostFX(cs, state, now, frost)
end)

hook.Add("Think", "MutinyChristmasAccessories.Self", function()
    if not enabled:GetBool() then return end
    local me = LocalPlayer()
    if not IsValid(me) or not me.SH_Accessories or not me:Alive() then return end
    local frame = FrameNumber()
    local wearer = wearers[me]
    if wearer and wearer.drawFrame and wearer.drawFrame >= frame - 1 then return end
    for id, cs in pairs(me.SH_Accessories) do
        local profile = P[id]
        if profile and profile.light and IsValid(cs) and not string.find(cs:GetModel() or "", "/alpine/", 1, true) then
            local spec = profile.light
            local light = DynamicLight(LIGHT_BASE + me:EntIndex())
            if not light then return end
            light.pos = me:GetPos() + Vector(0, 0, 56)
            light.r, light.g, light.b = spec[1], spec[2], spec[3]
            light.size = spec[4]
            light.brightness = spec[5] * 0.8
            light.decay = spec[4] * 6
            light.dietime = CurTime() + LIGHT_LIFETIME
            light.style = 0
            return
        end
    end
end)

local function Shutdown()
    if FX.emitter and FX.emitter:IsValid() then FX.emitter:Finish() end
    FX.emitter = nil
end
FX.Shutdown = Shutdown
hook.Add("ShutDown", "MutinyChristmasAccessories.Cleanup", Shutdown)

function FX.Frost(ply)
    local wearer = wearers[ply or LocalPlayer()]
    return wearer and wearer.frost or 0, storm
end

