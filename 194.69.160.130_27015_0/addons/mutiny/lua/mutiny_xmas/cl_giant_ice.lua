-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/cl_giant_ice.lua
local X = MutinyXmas
local G = X.Giant
local UP = Vector(0, 0, 1)
local TAU = math.pi * 2

if G.DropIcicle then G.DropIcicle() end
if G.DropCracks then G.DropCracks() end
if G.DropMarks then G.DropMarks() end

local SKIN = "zerochain/props_christmas/snowboss/zpn_snowboss_ice_diff"
local ICE = file.Exists("materials/" .. SKIN .. ".vtf", "GAME") and SKIN or "color/white"

local function sheet(name, texture, extra)
    local params = { ["$basetexture"] = texture, ["$vertexcolor"] = "1", ["$vertexalpha"] = "1", ["$translucent"] = "1", ["$nocull"] = "1" }
    for k, v in pairs(extra or {}) do params[k] = v end
    return CreateMaterial(name, "UnlitGeneric", params)
end

local skin = sheet("mutiny_giant_frostmark", ICE)
local flat = sheet("mutiny_giant_frostline", "color/white")
local frostBase = sheet("mutiny_giant_frostbase", ICE)
local frostLine = sheet("mutiny_giant_frostfern", "color/white")

local function hash(a, b)
    local x = math.sin(a * 12.9898 + (b or 0) * 78.233) * 43758.5453
    return x - math.floor(x)
end

local function floorAt(pos)
    local tr = util.TraceLine({ start = pos + Vector(0, 0, 48), endpos = pos - Vector(0, 0, 110), mask = MASK_SOLID_BRUSHONLY })
    if not tr.Hit or tr.StartSolid then return pos end
    return tr.HitPos + Vector(0, 0, 1.6)
end

local function vert(list, pos, r, g, b, a)
    list[#list + 1] = { pos = pos, normal = UP, u = pos.x * 0.006, v = pos.y * 0.006, color = Color(r, g, b, a) }
end

local function tri(list, a, b, c, r, g, bl, al)
    vert(list, a, r, g, bl, al) vert(list, b, r, g, bl, al) vert(list, c, r, g, bl, al)
end

local function quad(list, a, b, c, d, r, g, bl, al)
    tri(list, a, b, c, r, g, bl, al)
    tri(list, a, c, d, r, g, bl, al)
end

local function band(list, a, b, w0, w1, lift, r, g, bl, al)
    if al <= 0 then return end
    local side = (b - a):Cross(UP)
    if side:LengthSqr() < 0.0001 then return end
    side:Normalize()
    local up = UP * lift
    quad(list, a - side * w0 + up, b - side * w1 + up, b + side * w1 + up, a + side * w0 + up, r, g, bl, al)
end

local function build(material, list)
    if #list == 0 then return false end
    local m = Mesh(material)
    m:BuildFromTriangles(list)
    return m
end

local RIM = 32
local FERNS = 13
local LEVELS = 4
local held = {}

local function free(mark)
    for k, m in pairs(mark.meshes) do
        if m then m:Destroy() end
        mark.meshes[k] = nil
    end
    held[mark] = nil
end

function G.DropMarks(owner)
    if owner then
        for _, mark in pairs(owner.FrostMarks or {}) do free(mark) end
        owner.FrostMarks = nil
        return
    end
    for mark in pairs(held) do free(mark) end
end

local function plot(center, radius, seed)
    local mark = { center = floorAt(center), at = Vector(center), rim = {}, skirt = {}, ferns = {}, rays = {}, meshes = {} }
    held[mark] = true
    local c = mark.center
    for i = 1, RIM do
        local a = i * TAU / RIM
        local d = Vector(math.cos(a), math.sin(a), 0)
        local p = floorAt(c + d * radius * (1 + 0.04 * hash(seed, i)))
        if math.abs(p.z - c.z) > 60 then p.z = c.z end
        mark.rim[i], mark.skirt[i] = p, p + d * (4 + 11 * hash(seed, i + 70))
    end
    local function rim(a)
        local f = (a / TAU * RIM) % RIM
        local i = math.floor(f)
        return LerpVector(f - i, mark.rim[i % RIM + 1], mark.rim[(i + 1) % RIM + 1])
    end
    for i = 1, FERNS do
        local a = (i + hash(seed, i + 100) - 0.5) * TAU / FERNS
        local root = rim(a)
        local inward = c - root
        inward.z = 0
        local reach = inward:Length()
        inward:Normalize()
        local lean = (hash(seed, i + 130) - 0.5) * 0.9
        local dir = inward:Angle()
        dir.y = dir.y + math.deg(lean)
        local len = reach * (0.2 + 0.34 * hash(seed, i + 160))
        local function step(d, turn)
            local ang = Angle(0, dir.y + math.deg(turn), 0)
            local p = root + ang:Forward() * d
            p.z = root.z + (c.z - root.z) * (d / math.max(reach, 1))
            return p
        end
        local fern = { delay = hash(seed, i + 190) * 0.45, wide = 0.7 + 0.6 * hash(seed, i + 220), step(0, 0), step(len * 0.5, 0.06), step(len, -0.05) }
        fern.twig = {}
        for n = 1, 2 do
            local at = 0.28 + n * 0.2
            local base = step(len * at, 0.05)
            local turn = (n % 2 == 0 and 1 or -1) * (0.45 + 0.25 * hash(seed, i * 3 + n))
            local tip = step(len * (at + 0.22 - n * 0.03), turn)
            fern.twig[n] = { base, base + (tip - base) * (0.42 + 0.3 * hash(seed, i * 5 + n)) }
        end
        mark.ferns[i] = fern
    end
    for i = 1, 11 do
        local a = (i + 0.7 * hash(seed, i + 260)) * TAU / 11
        local ray = { c }
        local n = 6
        for k = 1, n do
            local swing = (hash(seed, i * 9 + k) - 0.5) * 0.34
            local along = rim(a + swing)
            ray[k + 1] = LerpVector(k / n, c, along) + (k < n and Vector((hash(seed, i * 7 + k) - 0.5) * radius * 0.07, (hash(seed, i * 11 + k) - 0.5) * radius * 0.07, 0) or vector_origin)
        end
        ray.speed = 0.85 + 0.3 * hash(seed, i + 290)
        ray.wide = 2.2 + 1.3 * hash(seed, i + 310)
        if i % 2 == 0 then
            local from = ray[4]
            local dir = rim(a + 0.35 * (hash(seed, i + 330) > 0.5 and 1 or -1)) - from
            ray.fork = { from, from + dir * 0.45, from + dir * 0.7 }
        end
        mark.rays[i] = ray
    end
    return mark
end

local function rimList(mark, style)
    local list, c, rim, skirt = {}, mark.center, mark.rim, mark.skirt
    local core = style == "fall" and 0.1 or 0.16
    for i = 1, RIM do
        local n = i % RIM + 1
        local p, q, o, u = rim[i], rim[n], skirt[i], skirt[n]
        vert(list, c, 178, 212, 230, 255 * core) vert(list, p, 206, 232, 246, 107) vert(list, q, 206, 232, 246, 107)
        vert(list, p, 214, 236, 248, 107) vert(list, o, 214, 236, 248, 0) vert(list, q, 214, 236, 248, 107)
        vert(list, q, 214, 236, 248, 107) vert(list, o, 214, 236, 248, 0) vert(list, u, 214, 236, 248, 0)
        band(list, p, q, 2, 2, 0.4, 24, 66, 108, 205)
    end
    return list
end

local function shadowList(mark)
    local list, c = {}, mark.center + UP * 0.6
    local steps = 14
    for i = 1, steps do
        local a, b = i * TAU / steps, (i + 1) * TAU / steps
        local da, db = Vector(math.cos(a), math.sin(a), 0), Vector(math.cos(b), math.sin(b), 0)
        tri(list, c, c + da * 22, c + db * 22, 8, 22, 42, 190)
        vert(list, c + da * 22, 8, 22, 42, 190) vert(list, c + da * 34, 8, 22, 42, 0) vert(list, c + db * 22, 8, 22, 42, 190)
        vert(list, c + db * 22, 8, 22, 42, 190) vert(list, c + da * 34, 8, 22, 42, 0) vert(list, c + db * 34, 8, 22, 42, 0)
    end
    return list
end

local function growth(mark, t, heave)
    local list = {}
    if heave then
        for _, ray in ipairs(mark.rays) do
            local count = #ray - 1
            local reach = t * ray.speed * count
            for k = 1, count do
                local part = math.Clamp(reach - k + 1, 0, 1)
                if part > 0 then
                    local from, to = ray[k], LerpVector(part, ray[k], ray[k + 1])
                    local w0, w1 = ray.wide * (1 - (k - 1) / (count + 1.5)), ray.wide * (1 - k / (count + 1.5))
                    band(list, from, to, w0, w1, 0.5, 14, 38, 68, 204)
                    band(list, from, to, w0 * 0.3, w1 * 0.3, 0.8, 206, 236, 250, 255 * (0.25 + 0.55 * t))
                end
            end
            if ray.fork then
                local part = math.Clamp(reach - 3, 0, 1)
                if part > 0 then
                    local e1 = LerpVector(part, ray.fork[1], ray.fork[2])
                    band(list, ray.fork[1], e1, ray.wide * 0.55, ray.wide * 0.4, 0.5, 14, 38, 68, 178)
                    if part > 0.6 then band(list, e1, ray.fork[3], ray.wide * 0.4, 0.2, 0.5, 14, 38, 68, 178) end
                end
            end
        end
        return list
    end
    for _, f in ipairs(mark.ferns) do
        local grow = math.Clamp((t * 1.25 - f.delay) / 0.45, 0, 1)
        if grow > 0 then
            local strokes = {}
            local trunk = LerpVector(math.min(grow * 1.7, 1), f[1], f[2])
            local tip = LerpVector(math.Clamp(grow * 1.7 - 0.7, 0, 1), f[2], f[3])
            strokes[1] = { f[1], trunk, f.wide, f.wide * 0.7 }
            if grow * 1.7 > 0.7 then strokes[2] = { f[2], tip, f.wide * 0.7, 0.1 } end
            for n, tw in ipairs(f.twig) do
                local k = math.Clamp(grow * 2 - 0.5 - n * 0.2, 0, 1)
                if k > 0 then strokes[#strokes + 1] = { tw[1], LerpVector(k, tw[1], tw[2]), f.wide * 0.5, 0.05 } end
            end
            for _, s in ipairs(strokes) do
                band(list, s[1], s[2], s[3] + 0.45, s[4] + 0.3, 0, 26, 66, 104, 102)
                band(list, s[1], s[2], s[3] * 0.55, s[4] * 0.5, 0.3, 230, 244, 252, 230)
            end
        end
    end
    return list
end

local place = Matrix()
local shift = Vector()
local detailAt, detailLeft = 0, 0

function G.FrostMark(owner, key, center, radius, t, alpha, style)
    if alpha <= 0.01 then return end
    local marks = owner.FrostMarks or {}
    owner.FrostMarks = marks
    local mark = marks[key]
    local moving = style == "move"
    if mark and (mark.radius ~= radius or mark.style ~= style or not moving and mark.at:DistToSqr(center) > 64) then
        free(mark)
        mark = nil
    end
    if mark and moving and center:DistToSqr(mark.probe) > 2304 then
        mark.probe = Vector(center)
        local floor = floorAt(center)
        if math.abs(floor.z - (mark.center.z + center.z - mark.at.z)) > 12 then
            free(mark)
            mark = nil
        end
    end
    if not mark then
        mark = plot(center, radius, owner:EntIndex() + #key)
        mark.radius, mark.style, mark.probe = radius, style, Vector(center)
        marks[key] = mark
    end
    local far = mark.center:DistToSqr(EyePos())
    if far > 4200 ^ 2 then return end
    local a = alpha * (far > 3400 ^ 2 and 0.5 or 1)
    local fill = t * t * (3 - 2 * t)
    local meshes = mark.meshes

    if moving then
        shift:SetUnpacked(center.x - mark.at.x, center.y - mark.at.y, center.z - mark.at.z)
        place:SetTranslation(shift)
        cam.PushModelMatrix(place)
    end

    if meshes.base == nil then meshes.base = build(frostBase, rimList(mark, style)) end
    if meshes.base then
        frostBase:SetFloat("$alpha", a)
        render.SetMaterial(frostBase)
        meshes.base:Draw()
    end
    if style == "fall" then
        if meshes.shadow == nil then meshes.shadow = build(frostLine, shadowList(mark)) end
        if meshes.shadow then
            frostLine:SetFloat("$alpha", a * (0.25 + 0.6 * fill))
            render.SetMaterial(frostLine)
            meshes.shadow:Draw()
        end
    end

    local now = CurTime()
    if now ~= detailAt then detailAt, detailLeft = now, 8 end
    local level = math.floor(fill * LEVELS + 0.001)
    if level > 0 and far < 1500 ^ 2 and detailLeft > 0 then
        detailLeft = detailLeft - 1
        if meshes[level] == nil then meshes[level] = build(frostLine, growth(mark, level / LEVELS, style == "heave")) end
        if meshes[level] then
            frostLine:SetFloat("$alpha", a)
            render.SetMaterial(frostLine)
            meshes[level]:Draw()
        end
    end
    if moving then cam.PopModelMatrix() end
end

local function put(pos, r, g, b, a)
    mesh.Position(pos)
    mesh.TexCoord(0, pos.x * 0.006, pos.y * 0.006)
    mesh.Color(r, g, b, a)
    mesh.AdvanceVertex()
end

local function stroke(a, b, w0, w1, r, g, bl, al)
    local side = (b - a):Cross(UP)
    side:Normalize()
    put(a - side * w0, r, g, bl, al)
    put(b - side * w1, r, g, bl, al)
    put(b + side * w1, r, g, bl, al)
    put(a + side * w0, r, g, bl, al)
end

function G.FrostLane(owner, key, start, aim, half, t, alpha)
    if alpha <= 0.01 then return end
    local lanes = owner.FrostLanes or {}
    owner.FrostLanes = lanes
    local lane = lanes[key]
    if not lane or lane.aim:DistToSqr(aim) > 100 or lane.start:DistToSqr(start) > 100 then
        local axis = aim - start
        axis.z = 0
        local length = axis:Length()
        if length < 8 then return end
        axis:Normalize()
        local side = Vector(-axis.y, axis.x, 0)
        local seed = owner:EntIndex()
        lane = { aim = Vector(aim), start = Vector(start), axis = axis, count = math.Clamp(math.ceil(length / 70), 2, 12) }
        for i = 0, lane.count do
            local f = i / lane.count
            local base = floorAt(start + axis * length * f + UP * (aim.z - start.z) * f - UP * 30)
            local wide = half * (0.78 + 0.22 * hash(seed, i)) * (i == 0 and 0.35 or 1)
            local left, right = base - side * wide, base + side * wide * (0.82 + 0.18 * hash(seed, i + 40))
            lane[i] = { left, right, base + side * (hash(seed, i + 20) - 0.5) * half * 0.5 }
            lane[i].tooth = { left - side * (6 + 12 * hash(seed, i + 60)) + axis * (12 + 20 * hash(seed, i + 70)), right + side * (6 + 12 * hash(seed, i + 80)) + axis * (12 + 20 * hash(seed, i + 90)) }
        end
        lanes[key] = lane
    end
    local far = lane[0][3]:DistToSqr(EyePos())
    if far > 3600 ^ 2 then return end

    local a, reach = 255 * alpha, t * lane.count
    render.SetMaterial(skin)
    mesh.Begin(MATERIAL_TRIANGLES, lane.count * 4)
    for i = 1, lane.count do
        local p, q = lane[i - 1], lane[i]
        local lit = math.Clamp(reach - i + 1, 0, 1)
        local shade = a * (0.1 + 0.5 * lit) * (math.abs(p[3].z - q[3].z) > 60 and 0 or 1)
        local edge = shade * 0.5
        put(p[3], 206, 232, 246, shade) put(p[1], 214, 236, 248, edge) put(q[3], 206, 232, 246, shade)
        put(q[3], 206, 232, 246, shade) put(p[1], 214, 236, 248, edge) put(q[1], 214, 236, 248, edge)
        put(p[3], 206, 232, 246, shade) put(q[3], 206, 232, 246, shade) put(p[2], 214, 236, 248, edge)
        put(p[2], 214, 236, 248, edge) put(q[3], 206, 232, 246, shade) put(q[2], 214, 236, 248, edge)
    end
    mesh.End()
    if far > 1500 ^ 2 then return end
    render.SetMaterial(flat)
    mesh.Begin(MATERIAL_QUADS, lane.count * 3)
    for i = 1, lane.count do
        local p, q = lane[i - 1], lane[i]
        local lit = math.Clamp(reach - i + 1, 0, 1)
        local level = a * 0.7 * lit * (math.abs(p[3].z - q[3].z) > 60 and 0 or 1)
        local crack = level * (hash(owner:EntIndex(), i + 300) > 0.28 and 1 or 0)
        stroke(p[3] + UP * 0.7, LerpVector(lit, p[3], q[3]) + UP * 0.7, 1.3, 0.9, 40, 84, 122, crack * 0.75)
        stroke(p[1] + UP * 0.7, q.tooth[1], 1.1, 0.05, 222, 240, 252, level * 0.8)
        stroke(p[2] + UP * 0.7, q.tooth[2], 1.1, 0.05, 222, 240, 252, level * 0.8)
    end
    mesh.End()
end

local spike

local function icicle()
    if IsValid(spike) then return spike end
    local path = G.Cfg().IcicleModel
    if not path or not file.Exists(path, "GAME") then return end
    spike = ClientsideModel(path, RENDERGROUP_OPAQUE)
    if IsValid(spike) then spike:SetNoDraw(true) end
    return spike
end

function G.DropIcicle()
    if IsValid(spike) then spike:Remove() end
    spike = nil
end

local function aimed(dir)
    local ang = dir:Angle()
    ang:RotateAroundAxis(ang:Right(), -90)
    return ang
end

function G.DrawIcicle(pos, dir, scale)
    local prop = icicle()
    if not IsValid(prop) or scale <= 0.02 then return end
    prop:SetPos(pos)
    prop:SetAngles(aimed(dir))
    prop:SetModelScale(scale, 0)
    prop:SetupBones()
    prop:DrawModel()
end

local LAYOUT = {
    { "r_ellbow_jnt", 0, 1, 0.15, 22, 30, 1.5 }, { "l_ellbow_jnt", 0, -1, 0.15, 22, 30, 1.5 },
    { "hip_jnt", 0.2, 1, 0.35, 60, 4, 1.9 }, { "hip_jnt", 0.2, -1, 0.35, 60, 4, 1.9 },
    { "hip_jnt", -1, 0, 0.5, 60, 24, 2.1 },
    { "r_arm_jnt", 0, 1, 0.5, 24, 22, 1.8 }, { "l_alm_jnt", 0, -1, 0.5, 24, 22, 1.8 },
    { "shoulder_jnt", -0.9, 0.55, 0.6, 52, -24, 2.3 }, { "shoulder_jnt", -0.9, -0.55, 0.6, 52, -24, 2.3 },
    { "shoulder_jnt", 0.9, 0.6, 0.4, 50, -34, 1.9 }, { "shoulder_jnt", 0.9, -0.6, 0.4, 50, -34, 1.9 },
    { "shoulder_jnt", -1, 0, 0.9, 46, 2, 2.6 },
}
G.IcePlates = #LAYOUT

local bound, boundTo

local function bindMatrix(b)
    local m = Matrix()
    local x, y, z, w = b[6], b[7], b[8], b[9]
    m:SetField(1, 1, 1 - 2 * (y * y + z * z)) m:SetField(1, 2, 2 * (x * y - w * z)) m:SetField(1, 3, 2 * (x * z + w * y)) m:SetField(1, 4, b[3])
    m:SetField(2, 1, 2 * (x * y + w * z)) m:SetField(2, 2, 1 - 2 * (x * x + z * z)) m:SetField(2, 3, 2 * (y * z - w * x)) m:SetField(2, 4, b[4])
    m:SetField(3, 1, 2 * (x * z - w * y)) m:SetField(3, 2, 2 * (y * z + w * x)) m:SetField(3, 3, 1 - 2 * (x * x + y * y)) m:SetField(3, 4, b[5])
    return m
end

local function layout()
    local bones = G.Pose and G.Pose.Bones
    if not bones then return end
    if bound and boundTo == bones then return bound end
    local world, at = {}, {}
    for i, b in ipairs(bones) do
        local m = bindMatrix(b)
        if world[b[2]] then m = world[b[2]] * m end
        world[i], at[b[1]] = m, m
    end
    local fwd = at.head_jnt:GetForward()
    local side = Vector(-fwd.y, fwd.x, 0)
    local out, low, high = {}, math.huge, -math.huge
    for k, p in ipairs(LAYOUT) do
        local m = at[p[1]]
        local dir = fwd * p[2] + side * p[3] + UP * p[4]
        dir:Normalize()
        local arm = p[1]:find("ellbow") or p[1]:find("_arm") or p[1]:find("_alm")
        local pos = m:GetTranslation() + dir * p[5] + (arm and m:GetUp() or UP) * p[6]
        local inv = m:GetInverse()
        local spread = dir:Cross(UP)
        spread:Normalize()
        local plate = { bone = p[1], scale = p[7], height = pos.z }
        low, high = math.min(low, pos.z), math.max(high, pos.z)
        for n = -1, 1 do
            local lean = (dir + spread * n * 0.42 + UP * (n == 0 and 0.25 or 0)):GetNormalized()
            local root = pos + spread * n * 17 - UP * math.abs(n) * 9
            plate[n + 2] = { pos = inv * root, dir = (inv * (root + lean)) - inv * root, scale = p[7] * (n == 0 and 1 or 0.7) }
        end
        out[k] = plate
    end
    for _, plate in ipairs(out) do plate.rank = (plate.height - low) / math.max(high - low, 1) end
    bound, boundTo = out, bones
    return out
end

local function flecks(at, dir, count, speed, size)
    local emitter = ParticleEmitter(at)
    if not emitter then return end
    for _ = 1, count do
        local p = emitter:Add("effects/fleck_glass" .. math.random(1, 3), at + VectorRand() * 10)
        if p then
            p:SetVelocity(dir * math.Rand(0.3, 1) * speed + VectorRand() * speed * 0.45 + UP * math.Rand(20, 120))
            p:SetDieTime(math.Rand(0.9, 1.7))
            p:SetStartAlpha(255)
            p:SetEndAlpha(0)
            p:SetStartSize(math.Rand(2, 6) * size)
            p:SetEndSize(1)
            p:SetRoll(math.Rand(0, 360))
            p:SetRollDelta(math.Rand(-9, 9))
            p:SetColor(206, 234, 250)
            p:SetGravity(Vector(0, 0, -720))
            p:SetCollide(true)
            p:SetBounce(0.2)
        end
    end
    emitter:Finish()
end

local function puff(at, dir, count, size, alpha, life, rise)
    local emitter = ParticleEmitter(at)
    if not emitter then return end
    for _ = 1, count do
        local p = emitter:Add("particle/smokesprites_000" .. math.random(1, 9), at + VectorRand() * size * 0.2)
        if p then
            p:SetVelocity(dir * math.Rand(0.5, 1) + VectorRand() * size * 0.6)
            p:SetDieTime(math.Rand(life * 0.7, life))
            p:SetStartAlpha(alpha)
            p:SetEndAlpha(0)
            p:SetStartSize(size * 0.3)
            p:SetEndSize(size)
            p:SetRoll(math.Rand(0, 360))
            p:SetRollDelta(math.Rand(-0.5, 0.5))
            p:SetColor(232, 240, 248)
            p:SetAirResistance(50)
            p:SetGravity(Vector(0, 0, rise or -40))
        end
    end
    emitter:Finish()
end

local function plateAt(plate, n, origin, ang, scale, grow)
    local s = plate[n]
    local pos, dir = LocalToWorld(s.pos * scale, angle_zero, origin, ang), Vector(s.dir)
    dir:Rotate(ang)
    local size = s.scale * scale * grow
    return pos + dir * 13 * size, dir, size
end

local function shed(ent, plate, origin, ang, scale, grow)
    local floor = ent:GetPos().z
    local centre = ent:GetPos()
    local mid
    for n = 1, 3 do
        local pos, dir, size = plateAt(plate, n, origin, ang, scale, grow)
        if n == 2 then mid = pos end
        local out = pos - centre
        out.z = 0
        out:Normalize()
        local bit = G.ThrowIcicle and G.ThrowIcicle(pos, out * math.Rand(70, 170) + dir * math.Rand(30, 90) + UP * math.Rand(40, 150), size, floor, 4.2)
        if bit then
            bit.ang = aimed(dir)
            bit.spin = Angle(math.Rand(-140, 140), math.Rand(-90, 90), math.Rand(-140, 140))
            if IsValid(bit.model) then bit.model:SetAngles(bit.ang) end
        end
    end
    if not mid then return end
    local out = mid - centre
    out.z = 0
    out:Normalize()
    flecks(mid, out, 12, 220, plate.scale * 0.6)
    puff(mid, out * 50, 3, 52, 70, 1.3)
    sound.Play("physics/glass/glass_sheet_break" .. math.random(1, 3) .. ".wav", mid, 88, math.random(78, 96), 0.8)
end

local function tick(ent, plate, now, state)
    if now < (state.tickAt or 0) then return end
    state.tickAt = now + 0.15
    local id = ent:LookupBone(plate.bone)
    local m = id and ent:GetBoneMatrix(id)
    if not m then return end
    local pos, dir = plateAt(plate, 2, m:GetTranslation(), m:GetAngles(), ent:GetModelScale(), 1)
    flecks(pos, dir, 4, 120, 0.8)
    sound.Play("physics/glass/glass_impact_bullet" .. math.random(1, 4) .. ".wav", pos, 80, math.random(70, 88), 0.55)
end

local function boneOf(ent, cache, name)
    local m = cache[name]
    if m == nil then
        local id = ent:LookupBone(name)
        m = id and ent:GetBoneMatrix(id) or false
        cache[name] = m
    end
    return m or nil
end

local function breathe(ent, state, cache)
    local wear = ent.MutinyWear
    if not wear then return end
    local last, phase = state.breath or wear.phase, wear.phase
    state.breath = phase
    if wear.tier < 2 or not (last < 0.3 and phase >= 0.3) then return end
    local head, mouth = boneOf(ent, cache, "head_jnt"), boneOf(ent, cache, "mouth_top_jnt")
    if not head or not mouth then return end
    local m = mouth:GetTranslation()
    local dir = m - head:GetTranslation()
    dir.z = 0
    if dir:LengthSqr() < 1 then return end
    dir:Normalize()
    local scale = ent:GetModelScale()
    puff(m + dir * 12 * scale - UP * 4 * scale, dir * 70 * scale, 1 + wear.tier, 22 * scale, 40 + 18 * wear.tier, 1.8, 10)
end

local function hurtOf(ent)
    local life = ent.GetArmour and ent:GetArmour() or 1
    ent.LifeShown = Lerp(math.min(1, FrameTime() * 4), ent.LifeShown or life, life)
    return math.Clamp(1 - ent.LifeShown, 0, 1)
end

function G.GiantTint(ent)
    local fall = G.FallFrost and G.FallFrost(ent)
    local wear = ent.MutinyWear
    local k = fall and 1 or wear and wear.d or hurtOf(ent)
    return 1 - 0.45 * k, 1 - 0.34 * k, 1 - 0.18 * k
end

function G.IceFraction(ent)
    return ent.GetShell and ent:GetShell() or 0
end

function G.DrawIce(ent)
    local fall = G.FallFrost and G.FallFrost(ent)
    local distant = ent:GetPos():DistToSqr(EyePos())
    if G.DrawScars then G.DrawScars(ent, fall, distant) end
    local plates = layout()
    if not plates then return end
    local now = CurTime()
    local state = ent.IceState
    if not state then
        state = { at = now }
        for k = 1, #plates do state[k] = 0 end
        ent.IceState = state
    end
    local dt = math.Clamp(now - state.at, 0, 0.1)
    state.at = now

    local scale = ent:GetModelScale()
    local frac = G.IceFraction(ent)
    local want = math.ceil(frac * #plates - 0.001)
    local cache = {}
    if distant > 5200 ^ 2 then
        for k = 1, #plates do state[k] = (fall or k > #plates - want) and 1 or 0 end
        state.frac, state.want = frac, want
        return
    end

    if not fall and ent:GetPhase() ~= G.Phase.Approach then breathe(ent, state, cache) end

    local front = #plates - want + 1
    local loose = want > 0 and 1 - math.Clamp(frac * #plates - (want - 1), 0, 1) or 0
    if not fall and state.frac and frac < state.frac and want == state.want and plates[front] then tick(ent, plates[front], now, state) end
    state.frac, state.want = frac, want

    for k, plate in ipairs(plates) do
        local on = k > #plates - want
        local grow = state[k]
        local target = on and 1 or 0
        if fall then target = math.Clamp(fall * 1.6 - plate.rank * 0.6, 0, 1) * 1.25 end
        local m
        if grow > 0 or target > 0 then m = boneOf(ent, cache, plate.bone) end
        if m then
            local origin, ang = m:GetTranslation(), m:GetAngles()
            if target == 0 and grow > 0 and not fall then
                state[k] = 0
                shed(ent, plate, origin, ang, scale, grow)
            else
                if grow < target then grow = math.min(target, grow + dt * (fall and 1.1 or 1.9)) else grow = target end
                state[k] = grow
                local weak = not fall and k == front and loose or 0
                if weak > 0 then render.SetColorModulation(1 - 0.3 * weak, 1 - 0.2 * weak, 1 - 0.08 * weak) end
                local full = distant < 2600 ^ 2
                for n = full and 1 or 2, full and 3 or 2 do
                    local pos, dir, size = plateAt(plate, n, origin, ang, scale, grow)
                    if weak > 0 then
                        local sway = math.sin(now * 29 + n * 2.1 + k) * 0.08 * weak
                        dir = dir + ang:Right() * sway - UP * 0.5 * weak
                        dir:Normalize()
                        pos = pos - UP * 6 * weak * scale
                    end
                    G.DrawIcicle(pos, dir, size)
                end
                if weak > 0 then render.SetColorModulation(1, 1, 1) end
            end
        end
    end
end

hook.Add("EntityRemoved", "MutinyXmas.GiantIce", function(ent)
    if ent.FrostMarks then G.DropMarks(ent) end
end)

hook.Add("ShutDown", "MutinyXmas.GiantIce", function()
    G.DropIcicle()
    if G.DropCracks then G.DropCracks() end
    G.DropMarks()
end)

