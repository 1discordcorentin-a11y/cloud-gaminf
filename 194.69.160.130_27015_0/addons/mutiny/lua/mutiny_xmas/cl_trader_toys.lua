-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/cl_trader_toys.lua
local X = MutinyXmas
local T = X.TraderToys
local models, spans, canon, shreds, wrappers = {}, {}, {}, {}, {}
local bulbs, colors = {}, {Color(255, 185, 82), Color(127, 218, 255), Color(250, 80, 73)}
local paper = {{191, 48, 49}, {247, 216, 151}, {245, 244, 222}, {53, 143, 107}, {214, 170, 74}}
local palette = {{214, 58, 58}, {244, 196, 66}, {62, 166, 104}, {72, 136, 222}, {226, 104, 168}}
local treeModel = X.Config.Trader.Toys[2].model
local crackerToy = X.Config.Trader.Toys[3]
for _, toy in ipairs(X.Config.Trader.Toys) do if toy.id == "cracker" then crackerToy = toy end end
local glow = Material("sprites/light_glow02_add")
local white, outline = Color(238, 238, 233), Color(33, 36, 35, 215)
local nextAim, aimedTree = 0, nil
local lightFrame, lightCount = -1, 0
local sqrt, sin, cos, exp, abs, min, max = math.sqrt, math.sin, math.cos, math.exp, math.abs, math.min, math.max
local active = {}
local invite
local ghostUntil = 0
local worldAwake, hintsAwake = false, false
local WORLD, HINTS, CROWNS = "MutinyXmas.TraderToyWorld", "MutinyXmas.TraderToyInteraction", "MutinyXmas.CrackerCrown"
local SCALE, REACH_OFFSET = 0.9, 3.4
local GRIP = 8.3 * SCALE
local HOLD, VIEW_RANGE, CHEST = 1.55, 1500, 10
local R1, R2 = {}, {}
local scratch, scaled, crownMatrix, stretchMatrix = Vector(), Vector(), Matrix(), Matrix()
local tint = Vector(1, 1, 1)

T.Reaching = T.Reaching or {}
T.Crowns = T.Crowns or {}
T.ViewHand = T.ViewHand or {f = 17, r = 7.5, u = -9, at = -1}
T.Active = active

if T.ClearModels then T.ClearModels() end
hook.Remove("PostDrawTranslucentRenderables", WORLD)
hook.Remove("HUDPaint", HINTS)
hook.Remove("PostPlayerDraw", CROWNS)
function T.ClearModels()
    for _, instance in pairs(models) do if IsValid(instance) then instance:Remove() end end
    for _, instance in pairs(spans) do if IsValid(instance) then instance:Remove() end end
    for ent, aim in pairs(T.Reaching) do
        if IsValid(ent) and aim.id then ent:RemoveCallback("BuildBonePositions", aim.id) end
        T.Reaching[ent] = nil
    end
    if T.CrownMesh then T.CrownMesh:Destroy() T.CrownMesh = nil end
end
hook.Add("ShutDown", "MutinyXmas.TraderToyModels", T.ClearModels)

local paperMaterial = CreateMaterial("mutiny_xmas_cracker_paper", "UnlitGeneric", {
    ["$basetexture"] = "color/white", ["$vertexcolor"] = "1", ["$vertexalpha"] = "1", ["$translucent"] = "1", ["$nocull"] = "1"
})
local crownMaterial = CreateMaterial("mutiny_xmas_cracker_crown", "UnlitGeneric", {
    ["$basetexture"] = "color/white", ["$vertexcolor"] = "1", ["$nocull"] = "1", ["$color"] = "[1 1 1]"
})

for index, color in ipairs(colors) do
    bulbs[index] = CreateMaterial("mutiny_xmas_pocket_lights_" .. index, "UnlitGeneric", {
        ["$basetexture"] = "color/white", ["$color2"] = ("[%f %f %f]"):format(color.r / 255, color.g / 255, color.b / 255)
    })
end

local function smooth(x)
    if x <= 0 then return 0 end
    if x >= 1 then return 1 end
    return x * x * (3 - 2 * x)
end

local function unit(x, y, z)
    local length = sqrt(x * x + y * y + z * z)
    if length < 1e-6 then return 0, 0, 0, 0 end
    return x / length, y / length, z / length, length
end

local function position(m)
    local _, _, _, x, _, _, _, y, _, _, _, z = m:Unpack()
    return x, y, z
end

function T.DrawTree(tree)
    local mode = math.Clamp(tree:GetLightMode(), 1, #bulbs)
    if tree.PaintedMode ~= mode then
        tree:SetSubMaterial(4, "!" .. bulbs[mode]:GetName())
        tree.PaintedMode = mode
    end
    tree:DrawModel()
    if EyePos():DistToSqr(tree:GetPos()) > 380 ^ 2 then return end
    if lightFrame ~= FrameNumber() then lightFrame, lightCount = FrameNumber(), 0 end
    if lightCount >= 3 then return end
    local lamp = DynamicLight(tree:EntIndex())
    if lamp then
        lightCount = lightCount + 1
        local c = colors[mode]
        lamp.pos = tree:GetPos() + Vector(0, 0, 17)
        lamp.r, lamp.g, lamp.b = c.r, c.g, c.b
        lamp.brightness, lamp.size, lamp.decay, lamp.dietime = 0.48, 42, 96, CurTime() + 0.14
        lamp.noworld = false
        lamp.nomodel = true
    end
end

local function model(path)
    if IsValid(models[path]) then return models[path] end
    local instance = ClientsideModel(path, RENDERGROUP_OTHER)
    if not IsValid(instance) then return end
    instance:SetNoDraw(true)
    models[path] = instance
    return instance
end

local function drawModel(instance, origin, angle, scale)
    instance:SetModelScale(scale, 0)
    instance:SetPos(origin)
    instance:SetAngles(angle)
    instance:SetupBones()
    instance:DrawModel()
end

local function span(path)
    local instance = spans[path]
    if IsValid(instance) then return instance, canon[path] end
    instance = ClientsideModel(path, RENDERGROUP_OTHER)
    if not IsValid(instance) then return end
    instance:SetNoDraw(true)
    local mins, maxs = instance:GetModelBounds()
    local sx, sy, sz = maxs.x - mins.x, maxs.y - mins.y, maxs.z - mins.z
    local cx, cy, cz = (mins.x + maxs.x) * 0.5, (mins.y + maxs.y) * 0.5, (mins.z + maxs.z) * 0.5
    local rows
    if sx >= sy and sx >= sz then
        local k = 20 * SCALE / max(sx, 1)
        rows = {k, 0, 0, -cx * k, 0, k, 0, -cy * k, 0, 0, k, -cz * k}
    elseif sy >= sz then
        local k = 20 * SCALE / max(sy, 1)
        rows = {0, k, 0, -cy * k, -k, 0, 0, cx * k, 0, 0, k, -cz * k}
    else
        local k = 20 * SCALE / max(sz, 1)
        rows = {0, 0, k, -cz * k, 0, k, 0, -cy * k, -k, 0, 0, cx * k}
    end
    instance:SetRenderBounds(Vector(-60, -60, -60), Vector(60, 60, 60))
    spans[path], canon[path] = instance, rows
    return instance, rows
end

local function drawSpan(cx, cy, cz, angle, sx, sr)
    local instance, c = span(X.TraderToyModel(crackerToy))
    if not IsValid(instance) then return end
    stretchMatrix:SetUnpacked(
        c[1] * sx, c[2] * sx, c[3] * sx, c[4] * sx,
        c[5] * sr, c[6] * sr, c[7] * sr, c[8] * sr,
        c[9] * sr, c[10] * sr, c[11] * sr, c[12] * sr,
        0, 0, 0, 1)
    instance:EnableMatrix("RenderMultiply", stretchMatrix)
    scratch:SetUnpacked(cx, cy, cz)
    instance:SetPos(scratch)
    instance:SetAngles(angle)
    instance:SetupBones()
    instance:DrawModel()
end

local function buildCrown()
    local tris = {}
    local lx, ly = unit(0.35, -0.45, 0.82)
    local function vertex(a, radius, z, shade)
        local nx, ny = cos(a), sin(a)
        local light = math.Clamp(shade + 0.24 * max(0, nx * lx + ny * ly), 0, 1) * 255
        tris[#tris + 1] = {pos = Vector(nx * radius, ny * radius, z), normal = Vector(nx, ny, 0), u = 0, v = 0, color = Color(light, light, light)}
    end
    local points = 8
    for i = 0, points - 1 do
        local a0, a1 = i / points * math.pi * 2, (i + 1) / points * math.pi * 2
        local am = (a0 + a1) * 0.5
        local crinkle = i % 2 == 0 and 0.05 or -0.03
        local band, left, right = 0.7 + crinkle, 0.8 + crinkle, 0.66 + crinkle
        vertex(a0, 1, 0, band) vertex(a1, 1, 0, band) vertex(a1, 1.02, 0.27, band)
        vertex(a0, 1, 0, band) vertex(a1, 1.02, 0.27, band) vertex(a0, 1.02, 0.27, band)
        vertex(a0, 1.02, 0.27, left) vertex(am, 1.02, 0.27, left) vertex(am, 1.07, 0.74, left + 0.08)
        vertex(am, 1.02, 0.27, right) vertex(a1, 1.02, 0.27, right) vertex(am, 1.07, 0.74, right + 0.08)
    end
    local built = Mesh()
    built:BuildFromTriangles(tris)
    return built
end

local function drawCrownMesh(r, g, b)
    if not T.CrownMesh then T.CrownMesh = buildCrown() end
    tint:SetUnpacked(r, g, b)
    crownMaterial:SetVector("$color", tint)
    render.SetMaterial(crownMaterial)
    cam.PushModelMatrix(crownMatrix)
    T.CrownMesh:Draw()
    cam.PopModelMatrix()
end

local function drawRing(px, py, pz, ux, uy, uz, radius, height)
    local ax, ay, az = 0, 0, 1
    if abs(uz) > 0.9 then ax, ay, az = 1, 0, 0 end
    local xx, xy, xz = unit(ay * uz - az * uy, az * ux - ax * uz, ax * uy - ay * ux)
    local yx, yy, yz = uy * xz - uz * xy, uz * xx - ux * xz, ux * xy - uy * xx
    crownMatrix:SetUnpacked(
        xx * radius, yx * radius, ux * height, px,
        xy * radius, yy * radius, uy * height, py,
        xz * radius, yz * radius, uz * height, pz,
        0, 0, 0, 1)
    drawCrownMesh(0.66, 0.17, 0.2)
end

local rigs = {}
local function rig(ent)
    local path = ent:GetModel()
    if not path then return false end
    local known = rigs[path]
    if known ~= nil then return known end
    local upper, fore, hand = ent:LookupBone("ValveBiped.Bip01_R_UpperArm"), ent:LookupBone("ValveBiped.Bip01_R_Forearm"), ent:LookupBone("ValveBiped.Bip01_R_Hand")
    if not upper or not fore or not hand then rigs[path] = false return false end
    local upperOnly, foreChain = {}, {}
    for i = 0, ent:GetBoneCount() - 1 do
        local parent, underUpper, underFore = i, false, false
        while parent and parent >= 0 do
            if parent == fore then underFore = true end
            if parent == upper then underUpper = true break end
            parent = ent:GetBoneParent(parent)
        end
        if underFore then foreChain[#foreChain + 1] = i elseif underUpper then upperOnly[#upperOnly + 1] = i end
    end
    known = {upper = upper, fore = fore, hand = hand, upperOnly = upperOnly, foreChain = foreChain}
    rigs[path] = known
    return known
end

local function turn(R, ax, ay, az, bx, by, bz, weight)
    local cx, cy, cz = ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx
    local s = sqrt(cx * cx + cy * cy + cz * cz)
    local theta = math.atan2(s, ax * bx + ay * by + az * bz) * weight
    if s < 1e-6 or abs(theta) < 1e-6 then
        R[1], R[2], R[3], R[4], R[5], R[6], R[7], R[8], R[9] = 1, 0, 0, 0, 1, 0, 0, 0, 1
        return
    end
    local kx, ky, kz = cx / s, cy / s, cz / s
    local c, sn = cos(theta), sin(theta)
    local t = 1 - c
    R[1], R[2], R[3] = t * kx * kx + c, t * kx * ky - sn * kz, t * kx * kz + sn * ky
    R[4], R[5], R[6] = t * kx * ky + sn * kz, t * ky * ky + c, t * ky * kz - sn * kx
    R[7], R[8], R[9] = t * kx * kz - sn * ky, t * ky * kz + sn * kx, t * kz * kz + c
end

local function apply(R, x, y, z)
    return R[1] * x + R[2] * y + R[3] * z, R[4] * x + R[5] * y + R[6] * z, R[7] * x + R[8] * y + R[9] * z
end

local function spin(m, R, px, py, pz)
    local a11, a12, a13, a14, a21, a22, a23, a24, a31, a32, a33, a34 = m:Unpack()
    local b14, b24, b34 = apply(R, a14 - px, a24 - py, a34 - pz)
    m:SetUnpacked(
        R[1] * a11 + R[2] * a21 + R[3] * a31, R[1] * a12 + R[2] * a22 + R[3] * a32, R[1] * a13 + R[2] * a23 + R[3] * a33, b14 + px,
        R[4] * a11 + R[5] * a21 + R[6] * a31, R[4] * a12 + R[5] * a22 + R[6] * a32, R[4] * a13 + R[5] * a23 + R[6] * a33, b24 + py,
        R[7] * a11 + R[8] * a21 + R[9] * a31, R[7] * a12 + R[8] * a22 + R[9] * a32, R[7] * a13 + R[8] * a23 + R[9] * a33, b34 + pz,
        0, 0, 0, 1)
end

local function reach(ent)
    local aim = T.Reaching[ent]
    local r = aim and rig(ent)
    if not r then return end
    local mu, mf, mh = ent:GetBoneMatrix(r.upper), ent:GetBoneMatrix(r.fore), ent:GetBoneMatrix(r.hand)
    if not mu or not mf or not mh then return end
    local sx, sy, sz = position(mu)
    local ex, ey, ez = position(mf)
    local hx, hy, hz = position(mh)
    aim.sx, aim.sy, aim.sz, aim.frame = sx, sy, sz, FrameNumber()
    local w = aim.w or 0
    local ux, uy, uz, c = unit(aim.px - sx, aim.py - sy, aim.pz - sz)
    if w <= 0.001 or c < 1 then
        local fx, fy, fz = unit(hx - ex, hy - ey, hz - ez)
        aim.gx, aim.gy, aim.gz = hx + fx * REACH_OFFSET, hy + fy * REACH_OFFSET, hz + fz * REACH_OFFSET
        return
    end
    local _, _, _, la = unit(ex - sx, ey - sy, ez - sz)
    local _, _, _, lb = unit(hx - ex, hy - ey, hz - ez)
    c = math.Clamp(c, abs(la - lb) + 0.5, la + lb - 0.05)
    local qx, qy, qz = aim.qx, aim.qy, aim.qz
    local dot = qx * ux + qy * uy + qz * uz
    local px, py, pz, pl = unit(qx - ux * dot, qy - uy * dot, qz - uz * dot)
    if pl < 1e-4 then px, py, pz = unit(-uy, ux, 0) end
    local cosA = math.Clamp((la * la + c * c - lb * lb) / (2 * la * c), -1, 1)
    local sinA = sqrt(1 - cosA * cosA)
    local tx, ty, tz = sx + la * (cosA * ux + sinA * px), sy + la * (cosA * uy + sinA * py), sz + la * (cosA * uz + sinA * pz)
    local ax, ay, az = unit(ex - sx, ey - sy, ez - sz)
    local bx, by, bz = unit(tx - sx, ty - sy, tz - sz)
    turn(R1, ax, ay, az, bx, by, bz, w)
    local e1x, e1y, e1z = apply(R1, ex - sx, ey - sy, ez - sz)
    e1x, e1y, e1z = e1x + sx, e1y + sy, e1z + sz
    local h1x, h1y, h1z = apply(R1, hx - sx, hy - sy, hz - sz)
    h1x, h1y, h1z = h1x + sx, h1y + sy, h1z + sz
    ax, ay, az = unit(h1x - e1x, h1y - e1y, h1z - e1z)
    bx, by, bz = unit(sx + ux * c - e1x, sy + uy * c - e1y, sz + uz * c - e1z)
    turn(R2, ax, ay, az, bx, by, bz, w)
    for _, bone in ipairs(r.upperOnly) do
        local m = ent:GetBoneMatrix(bone)
        if m then
            spin(m, R1, sx, sy, sz)
            ent:SetBoneMatrix(bone, m)
        end
    end
    for _, bone in ipairs(r.foreChain) do
        local m = ent:GetBoneMatrix(bone)
        if m then
            spin(m, R1, sx, sy, sz)
            spin(m, R2, e1x, e1y, e1z)
            ent:SetBoneMatrix(bone, m)
        end
    end
    local h2x, h2y, h2z = apply(R2, h1x - e1x, h1y - e1y, h1z - e1z)
    local fx, fy, fz = unit(h2x, h2y, h2z)
    aim.gx, aim.gy, aim.gz = e1x + h2x + fx * REACH_OFFSET, e1y + h2y + fy * REACH_OFFSET, e1z + h2z + fz * REACH_OFFSET
end

local function reachSafely(ent)
    if not pcall(reach, ent) then
        local aim = T.Reaching[ent]
        if aim then aim.w, aim.broken = 0, true end
    end
end

local function holdOut(ent)
    if not IsValid(ent) then return end
    local aim = T.Reaching[ent]
    if aim then return aim end
    aim = {w = 0, px = 0, py = 0, pz = 0, qx = 0, qy = 0, qz = -1}
    aim.id = ent:AddCallback("BuildBonePositions", reachSafely)
    T.Reaching[ent] = aim
    return aim
end

local function letGo(ent)
    local aim = T.Reaching[ent]
    if not aim then return end
    if IsValid(ent) and aim.id then ent:RemoveCallback("BuildBonePositions", aim.id) end
    T.Reaching[ent] = nil
end

local function fresh(aim)
    return aim and aim.frame and aim.frame >= FrameNumber() - 2
end

local function shoulder(ent, aim, tx, ty)
    if fresh(aim) then return aim.sx, aim.sy, aim.sz end
    local p = ent:GetPos()
    local s = ent:GetModelScale() or 1
    return p.x + tx * 4 * s, p.y + ty * 4 * s, p.z + 55 * s
end

local function grip(ent, aim, tx, ty)
    if fresh(aim) and aim.gx then return aim.gx, aim.gy, aim.gz end
    local p = ent:GetPos()
    local s = ent:GetModelScale() or 1
    return p.x + tx * 22 * s, p.y + ty * 22 * s, p.z + 44 * s
end

local function viewGrip(eye, ang, host)
    local view = T.ViewHand
    local f, r, u = 17, 7.5, -9
    if host and view.at > RealTime() - 0.3 then
        local setup = render.GetViewSetup()
        local k = 1
        if setup and setup.fov and setup.fovviewmodel and setup.fovviewmodel > 1 then
            k = math.tan(math.rad(setup.fov * 0.5)) / math.tan(math.rad(setup.fovviewmodel * 0.5))
        end
        f, r, u = view.f, view.r * k, view.u * k
    end
    local fw, rt, up = ang:Forward(), ang:Right(), ang:Up()
    return eye.x + fw.x * f + rt.x * r + up.x * u, eye.y + fw.y * f + rt.y * r + up.y * u, eye.z + fw.z * f + rt.z * r + up.z * u
end

local function tension(t)
    local s = 1 + 0.1 * smooth((t - 0.14) / 0.1) + 0.13 * smooth((t - 0.56) / 0.1) + 0.05 * smooth((t - 0.88) / 0.12)
    if t > 0.14 then s = s + 0.05 * exp(-(t - 0.14) * 13) * sin((t - 0.14) * 42) end
    if t > 0.56 then s = s + 0.07 * exp(-(t - 0.56) * 13) * sin((t - 0.56) * 42) end
    return s
end

local function shiver(t)
    return 0.012 + 0.05 * smooth((t - 0.5) / 0.45)
end

local function tug(t)
    local s = 0
    if t > 0.14 then
        local k = t - 0.14
        s = -4.2 * smooth(k / 0.07) * (0.3 + 0.7 * exp(-k * 5))
    end
    if t > 0.56 then
        local k = t - 0.56
        s = s + 7 * smooth(k / 0.07) * (0.35 + 0.65 * exp(-k * 5))
    end
    if t > 0.8 then s = s + 0.6 * smooth((t - 0.8) / 0.2) * sin(t * 118) end
    return s
end

function T.ViewShift(weapon)
    local e = active[weapon]
    return e and e.view or 0
end

local function confetti(px, py, pz, ax, ay, az, count, force)
    local at = Vector(px, py, pz)
    if EyePos():DistToSqr(at) > VIEW_RANGE * VIEW_RANGE then return end
    local floor = util.TraceLine({start = at, endpos = Vector(px, py, pz - 220), mask = MASK_SOLID_BRUSHONLY})
    local floorZ = (floor.Hit and floor.HitPos.z or pz - 220) + 0.45
    local now = CurTime()
    for _ = 1, min(count, 160 - #shreds) do
        local c = paper[math.random(#paper)]
        local side = math.Rand(-1, 1)
        shreds[#shreds + 1] = {
            x = px, y = py, z = pz, floor = floorZ, born = now, life = math.Rand(1.5, 2.5),
            vx = (math.Rand(-1, 1) * 105 + ax * side * 70) * force, vy = (math.Rand(-1, 1) * 105 + ay * side * 70) * force,
            vz = (math.Rand(60, 135) + az * side * 40) * force, r = c[1], g = c[2], b = c[3],
            spin = math.Rand(0, 360), width = math.Rand(0.55, 0.95), length = math.Rand(1, 2.6)
        }
    end
end

local function wake()
    if worldAwake then return end
    worldAwake = true
    hook.Add("PostDrawTranslucentRenderables", WORLD, T.DrawWorld)
end

local function mine(e, ply)
    return e and IsValid(ply) and (e.host == ply or e.guest == ply)
end

function T.BeginPull(weapon, host, guest, start, hostWins, tear)
    if not IsValid(weapon) or not IsValid(host) or not IsValid(guest) then return end
    local lp = LocalPlayer()
    local involved = host == lp or guest == lp
    if involved then
        T.Lock(lp, start + T.PullTime + 0.25)
        invite = nil
    elseif EyePos():DistToSqr(host:GetPos()) > VIEW_RANGE * VIEW_RANGE then
        return
    end
    for other, o in pairs(active) do
        if other == weapon or o.host == host or o.guest == host or o.host == guest or o.guest == guest then T.FinishPull(other) end
    end
    local e = {weapon = weapon, host = host, guest = guest, start = start, hostWins = hostWins, tear = tear or 128, roll = math.Rand(0, 360)}
    e.hostAim, e.guestAim = holdOut(host), holdOut(guest)
    active[weapon] = e
    wake()
end

function T.FinishPull(weapon)
    local e = active[weapon]
    if not e then return end
    active[weapon] = nil
    letGo(e.host)
    letGo(e.guest)
    if IsValid(weapon) then weapon.MutinyCrackerBack = CurTime() + 0.1 end
end

function T.StopPull(weapon)
    local e = active[weapon]
    local lp = LocalPlayer()
    if mine(e, lp) then T.Unlock(lp) end
    if e and not e.cancel and not e.tore then e.cancel = CurTime() end
end

function T.Bang(weapon, px, py, pz, ax, ay, az, hostWins, tear)
    local e = active[weapon]
    local lp = LocalPlayer()
    if mine(e, lp) then T.Unlock(lp) end
    if e and not e.cancel and not e.tore and e.frame then
        e.tore = CurTime()
        e.hostWins = hostWins
        e.tear = tear or e.tear
        local share = 0.56 + 0.1 * e.tear / 255
        e.cut = hostWins and (-10 + 20 * share) or (10 - 20 * share)
        local along = e.cut * SCALE * e.sx
        confetti(e.cx + e.ax * along, e.cy + e.ay * along, e.cz + e.az * along, e.ax, e.ay, e.az, 42, 1)
        return
    end
    if e then T.FinishPull(weapon) end
    if EyePos():DistToSqr(Vector(px, py, pz)) > VIEW_RANGE * VIEW_RANGE then return end
    if #wrappers < 4 then
        wrappers[#wrappers + 1] = {pos = Vector(px, py, pz), axis = Vector(ax, ay, az), start = CurTime(), force = 30}
    end
    confetti(px, py, pz, ax, ay, az, 34, 1)
    wake()
end

function T.Pop(px, py, pz, ax, ay, az)
    if EyePos():DistToSqr(Vector(px, py, pz)) > VIEW_RANGE * VIEW_RANGE then return end
    if #wrappers < 4 then
        wrappers[#wrappers + 1] = {pos = Vector(px, py, pz), axis = Vector(ax, ay, az), start = CurTime(), force = 16}
    end
    confetti(px, py, pz, ax, ay, az, 10, 0.58)
    wake()
end

local function aimAt(aim, gx, gy, gz, dx, dy, dz, w, back)
    if not aim then return end
    aim.w = w
    aim.px, aim.py, aim.pz = gx - dx * REACH_OFFSET, gy - dy * REACH_OFFSET, gz - dz * REACH_OFFSET
    aim.qx, aim.qy, aim.qz = dy * 0.75 - dx * back, -dx * 0.75 - dy * back, -1
end

local function plan(e, t, now, eye, ang, viewer, fp)
    local host, guest = e.host, e.guest
    local hostView, guestView = fp and host == viewer, fp and guest == viewer
    local hp, gp = host:GetPos(), guest:GetPos()
    local tx, ty = unit(gp.x - hp.x, gp.y - hp.y, 0)
    local hx, hy, hz = shoulder(host, e.hostAim, tx, ty)
    local gx, gy, gz = shoulder(guest, e.guestAim, -tx, -ty)
    hz, gz = hz - CHEST, gz - CHEST
    local dx, dy, dz = unit(gx - hx, gy - hy, gz - hz)
    local w, span, shift, apart, recoil, back = 1, 0, 0, 0, 0, 0
    if e.tore then
        local k = now - e.tore
        w = 1 - smooth((k - 0.4) / 0.6)
        span = e.span or 2 * GRIP
        shift = (e.shift or 0) * exp(-k * 7)
        apart = 9 * (1 - exp(-k * 16))
        recoil = apart * 0.5 * (1 - smooth((k - 0.5) / 0.7))
        back = 0.9 * smooth(k / 0.15)
    elseif e.cancel then
        w = 1 - smooth((now - e.cancel) / 0.3)
        span = e.span or 2 * GRIP
        shift = (e.shift or 0) * w
    else
        local s = min(t, T.PullTime + 0.4)
        w = smooth(t / 0.16)
        span = 2 * GRIP * tension(s)
        shift = tug(s)
        e.shift, e.span = shift, span
    end
    local half = (span + apart) * 0.5
    local mx, my, mz = (hx + gx) * 0.5 + dx * shift, (hy + gy) * 0.5 + dy * shift, (hz + gz) * 0.5 + dz * shift
    local ax, ay, az = mx - dx * half, my - dy * half, mz - dz * half
    local bx, by, bz = mx + dx * half, my + dy * half, mz + dz * half
    if hostView then
        local vx, vy, vz = viewGrip(eye, ang, true)
        local own = shift * 0.8 - recoil
        if T.ViewHand.at <= RealTime() - 0.3 then vx, vy, vz = vx + dx * own, vy + dy * own, vz + dz * own end
        e.view = own
        local rx, ry, rz = unit(vx - bx, vy - by, vz - bz)
        aimAt(e.guestAim, bx, by, bz, rx, ry, rz, w, back)
        ax, ay, az = vx, vy, vz
        bx, by, bz = grip(guest, e.guestAim, -tx, -ty)
    elseif guestView then
        local vx, vy, vz = viewGrip(eye, ang, false)
        local own = shift + recoil
        vx, vy, vz = vx + dx * own, vy + dy * own, vz + dz * own
        local rx, ry, rz = unit(vx - ax, vy - ay, vz - az)
        aimAt(e.hostAim, ax, ay, az, rx, ry, rz, w, back)
        ax, ay, az = grip(host, e.hostAim, tx, ty)
        bx, by, bz = vx, vy, vz
    else
        aimAt(e.hostAim, ax, ay, az, dx, dy, dz, w, back)
        aimAt(e.guestAim, bx, by, bz, -dx, -dy, -dz, w, back)
        ax, ay, az = grip(host, e.hostAim, tx, ty)
        bx, by, bz = grip(guest, e.guestAim, -tx, -ty)
    end
    return ax, ay, az, bx, by, bz
end

local function drawWhole(e, t, ax, ay, az, bx, by, bz)
    local dx, dy, dz, length = unit(bx - ax, by - ay, bz - az)
    if length < 0.5 then return end
    local shake = shiver(t)
    local sx = math.Clamp(length / (2 * GRIP), 0.8, 2.2) * (1 + shake * 0.5 * sin(t * 47))
    local sr = sx ^ -0.25
    local cx, cy, cz = (ax + bx) * 0.5, (ay + by) * 0.5, (az + bz) * 0.5 + shake * 1.1 * sin(t * 53)
    e.cx, e.cy, e.cz, e.ax, e.ay, e.az, e.sx, e.sr, e.frame = cx, cy, cz, dx, dy, dz, sx, sr, FrameNumber()
    scaled:SetUnpacked(dx, dy, dz)
    local angle = scaled:Angle()
    angle:RotateAroundAxis(scaled, e.roll + 160 * shake * sin(t * 31))
    drawSpan(cx, cy, cz, angle, sx, sr)
end

local function droop(dx, dy, dz, amount)
    local ux, uy, uz, length = unit(-dx * dz, -dy * dz, 1 - dz * dz)
    if length == 0 then return dx, dy, dz end
    local c, s = cos(amount), sin(amount)
    return unit(dx * c - ux * s, dy * c - uy * s, dz * c - uz * s)
end

local function drawHalf(e, k, gx, gy, gz, dx, dy, dz, keepHost, fade)
    local bend = math.rad(40) * smooth(k / 0.9) - math.rad(12) * sin(min(k, 0.35) / 0.35 * math.pi) * exp(-k * 3)
    local ox, oy, oz = droop(dx, dy, dz, bend)
    local mx, my, mz = ox, oy, oz
    if not keepHost then mx, my, mz = -ox, -oy, -oz end
    local reachOut = GRIP * e.sx
    local cx, cy, cz = gx + ox * reachOut, gy + oy * reachOut, gz + oz * reachOut
    local cutAt = e.cut * SCALE * e.sx
    local px, py, pz = cx + mx * cutAt, cy + my * cutAt, cz + mz * cutAt
    local nx, ny, nz = mx, my, mz
    if keepHost then nx, ny, nz = -mx, -my, -mz end
    scaled:SetUnpacked(mx, my, mz)
    local angle = scaled:Angle()
    angle:RotateAroundAxis(scaled, e.roll)
    scratch:SetUnpacked(nx, ny, nz)
    render.SetBlend(fade)
    local clipping = render.EnableClipping(true)
    render.PushCustomClipPlane(scratch, nx * px + ny * py + nz * pz)
    drawSpan(cx, cy, cz, angle, e.sx, e.sr)
    render.PopCustomClipPlane()
    render.EnableClipping(clipping)
    render.SetBlend(1)
    if fade > 0.05 then drawRing(px, py, pz, -nx, -ny, -nz, 2.15 * SCALE * e.sr, 1.7 * fade) end
end

local function step(e, now, eye, ang, viewer, fp)
    local host, guest = e.host, e.guest
    if not IsValid(host) or not IsValid(guest) then return false end
    local t = now - e.start
    if not e.tore and not e.cancel and (not IsValid(e.weapon) or t > T.PullTime + 0.75) then e.cancel = now end
    if e.cancel and now - e.cancel >= 0.3 then return false end
    if e.tore and now - e.tore >= HOLD then return false end
    if viewer ~= host and viewer ~= guest and eye:DistToSqr(host:GetPos()) > VIEW_RANGE * VIEW_RANGE then return true end
    local ax, ay, az, bx, by, bz = plan(e, t, now, eye, ang, viewer, fp)
    if e.tore then
        local k = now - e.tore
        local fade = 1 - smooth((k - (HOLD - 0.35)) / 0.35)
        drawHalf(e, k, ax, ay, az, e.ax, e.ay, e.az, true, fade)
        drawHalf(e, k, bx, by, bz, -e.ax, -e.ay, -e.az, false, fade)
        return true
    end
    if not e.cancel and not e.strain1 and t >= 0.14 then
        e.strain1 = true
        sound.Play("physics/cardboard/cardboard_box_strain1.wav", Vector(ax, ay, az), 62, 132, 0.55)
    end
    if not e.cancel and not e.strain2 and t >= 0.56 then
        e.strain2 = true
        sound.Play("physics/cardboard/cardboard_box_strain1.wav", Vector(bx, by, bz), 64, 112, 0.7)
    end
    render.SetBlend(e.cancel and 1 - (now - e.cancel) / 0.3 or 1)
    drawWhole(e, min(t, T.PullTime + 0.4), ax, ay, az, bx, by, bz)
    render.SetBlend(1)
    return true
end

function T.DrawPulls(eye, ang, viewer, fp)
    local now = CurTime()
    for weapon, e in pairs(active) do
        if not step(e, now, eye, ang, viewer, fp) then T.FinishPull(weapon) end
    end
end

local corner = Vector()
local function vertex(x, y, z, r, g, b, a)
    corner:SetUnpacked(x, y, z)
    mesh.Position(corner)
    mesh.Color(r, g, b, a)
    mesh.AdvanceVertex()
end

function T.DrawShreds()
    local now = CurTime()
    local count = #shreds
    local i = 1
    while i <= count do
        local s = shreds[i]
        if now - s.born >= s.life then
            shreds[i] = shreds[count]
            shreds[count] = nil
            count = count - 1
        else
            i = i + 1
        end
    end
    if count == 0 then return end
    local eye = EyePos()
    local ex, ey, ez = eye.x, eye.y, eye.z
    render.SetMaterial(paperMaterial)
    mesh.Begin(MATERIAL_QUADS, count)
    for n = 1, count do
        local s = shreds[n]
        local t = now - s.born
        local u = (1 - exp(-t * 2.4)) / 2.4
        local waving = sin(t * 9 + s.spin)
        local x = s.x + s.vx * u + waving * t * 2.5
        local y = s.y + s.vy * u
        local z = max(s.floor, s.z + s.vz * u - 65 * t * t)
        local near = (x - ex) ^ 2 + (y - ey) ^ 2 + (z - ez) ^ 2
        local k = near < 2025 and max(0.3, sqrt(near) / 45) or 1
        local yaw, pitch = math.rad(s.spin + t * 165), math.rad(s.spin * 0.5 - t * 123)
        local fx, fy, fz = cos(yaw) * cos(pitch) * s.length * k, sin(yaw) * cos(pitch) * s.length * k, sin(pitch) * s.length * k
        local rx, ry = -sin(yaw) * s.width * k, cos(yaw) * s.width * k
        local shade = 0.72 + 0.28 * abs(sin(pitch * 2 + waving))
        local a = math.Clamp((s.life - t) * 500, 0, 255)
        local r, g, b = s.r * shade, s.g * shade, s.b * shade
        vertex(x - rx - fx, y - ry - fy, z - fz, r, g, b, a)
        vertex(x + rx - fx, y + ry - fy, z - fz, r, g, b, a)
        vertex(x + rx + fx, y + ry + fy, z + fz, r, g, b, a)
        vertex(x - rx + fx, y - ry + fy, z + fz, r, g, b, a)
    end
    mesh.End()
end

local function captureViewHand(vm)
    local bone = vm:LookupBone("ValveBiped.Grenade_body")
    local matrix = bone and vm:GetBoneMatrix(bone)
    if not matrix then return end
    local x, y, z = position(matrix)
    local eye, angle = EyePos(), EyeAngles()
    local fw, rt, up = angle:Forward(), angle:Right(), angle:Up()
    local dx, dy, dz = x - eye.x, y - eye.y, z - eye.z
    local view = T.ViewHand
    view.f = dx * fw.x + dy * fw.y + dz * fw.z
    view.r = dx * rt.x + dy * rt.y + dz * rt.z
    view.u = dx * up.x + dy * up.y + dz * up.z
    view.at = RealTime()
end

function T.DrawHeld(weapon, vm)
    local ply = weapon:GetOwner()
    if not IsValid(ply) then return end
    local toy = weapon.Toy
    if toy.id == "cracker" and active[weapon] then
        if IsValid(vm) then captureViewHand(vm) end
        return
    end
    local path = X.TraderToyModel(toy)
    local instance = model(path)
    if not IsValid(instance) then return end
    local pos, angle = nil, ply:EyeAngles()
    if IsValid(vm) then
        local bone = vm:LookupBone("ValveBiped.Grenade_body")
        local matrix = bone and vm:GetBoneMatrix(bone)
        pos = matrix and matrix:GetTranslation() or EyePos() + angle:Forward() * 20 + angle:Right() * 7 - angle:Up() * 6
    else
        local attachment = ply:GetAttachment(ply:LookupAttachment("anim_attachment_RH"))
        local bone = ply:LookupBone("ValveBiped.Bip01_R_Hand")
        pos = attachment and attachment.Pos or bone and ply:GetBonePosition(bone)
    end
    if not pos then return end
    if toy.id == "pocket_tree" then
        drawModel(instance, pos - Vector(0, 0, 1), Angle(0, angle.y, 0), 0.17)
    else
        local age = CurTime() - max(weapon:GetPulledAt() + 0.45, weapon.MutinyCrackerBack or -10)
        if age < 0 then return end
        local snap = math.Clamp(1 - age / 0.3, 0, 1) ^ 2
        local offer = weapon:GetPullUntil() > CurTime() and 2 or 0
        local published = path == toy.workshopModel
        local rotation = Angle(angle.p * 0.6 - 8 - snap * 15, angle.y + 30, 15)
        pos = pos + rotation:Forward() * (3 + offer - snap * 3)
        if not published then rotation:RotateAroundAxis(rotation:Up(), 90) end
        drawModel(instance, pos, rotation, (published and 0.8 or 0.35) * (1 - snap * 0.6))
    end
end

local function drawWrappers()
    local path = X.TraderToyModel(crackerToy)
    local object = model(path)
    if not IsValid(object) then return end
    local clipping = render.EnableClipping(true)
    for i = #wrappers, 1, -1 do
        local w = wrappers[i]
        local t = CurTime() - w.start
        if t >= 0.48 then
            table.remove(wrappers, i)
        else
            render.SetBlend(min(1, (0.48 - t) * 7))
            for sign = -1, 1, 2 do
                local angle = w.axis:Angle()
                angle:RotateAroundAxis(angle:Right(), sign * t * 92)
                local cut = angle:Forward() * sign
                local pos = w.pos + w.axis * (sign * (0.7 + t * w.force)) + Vector(0, 0, t * 23 - 80 * t * t)
                if path ~= crackerToy.workshopModel then angle:RotateAroundAxis(angle:Up(), 90) end
                render.PushCustomClipPlane(cut, cut:Dot(pos))
                drawModel(object, pos, angle, path == crackerToy.workshopModel and 0.8 or 0.35)
                render.PopCustomClipPlane()
            end
        end
    end
    render.SetBlend(1)
    render.EnableClipping(clipping)
end

local spot, spotAt
local function drawGhost(ply)
    local weapon = IsValid(ply) and ply:GetActiveWeapon()
    if not IsValid(weapon) or not weapon.Toy or weapon.Toy.id ~= "pocket_tree" or not ply:Alive() then return end
    if not spotAt or spotAt < RealTime() then
        spot, spotAt = T.PlantSpot(ply), RealTime() + 0.045
    end
    local ghost = spot and model(treeModel)
    if IsValid(ghost) then
        render.SetBlend(0.34)
        drawModel(ghost, spot, Angle(0, ply:EyeAngles().y + 180, 0), T.TreeScale)
        render.SetBlend(1)
        render.SetMaterial(glow)
        render.DrawQuadEasy(spot + Vector(0, 0, 0.3), vector_up, 28, 28, Color(134, 226, 173, 145), 0)
    end
end

function T.DrawWorld(depth, sky)
    if depth or sky then return end
    local ply = LocalPlayer()
    local ghost = ghostUntil > RealTime()
    if ghost then drawGhost(ply) end
    if next(active) then T.DrawPulls(EyePos(), EyeAngles(), ply, IsValid(ply) and not ply:ShouldDrawLocalPlayer()) end
    if #wrappers > 0 then drawWrappers() end
    if #shreds > 0 then T.DrawShreds() end
    if not ghost and next(active) == nil and #wrappers == 0 and #shreds == 0 then
        worldAwake = false
        hook.Remove("PostDrawTranslucentRenderables", WORLD)
    end
end

local fits = {}
local function crownFit(ent)
    local path = ent:GetModel()
    if not path then return false end
    local fit = fits[path]
    if fit ~= nil then return fit end
    local bone = ent:LookupBone("ValveBiped.Bip01_Head1")
    if not bone then fits[path] = false return false end
    local lo, hi
    local set = ent:GetHitboxSet() or 0
    for i = 0, (ent:GetHitBoxCount(set) or 0) - 1 do
        if ent:GetHitBoxBone(i, set) == bone then
            local mins, maxs = ent:GetHitBoxBounds(i, set)
            if mins and maxs then lo, hi = {mins.x, mins.y, mins.z}, {maxs.x, maxs.y, maxs.z} end
            break
        end
    end
    lo, hi = lo or {-1.5, -6, -3.4}, hi or {8, 3.5, 3.4}
    local best, sign, top = 1, 1, -1
    for a = 1, 3 do
        if hi[a] > top then best, sign, top = a, 1, hi[a] end
        if -lo[a] > top then best, sign, top = a, -1, -lo[a] end
    end
    local o1, o2 = best % 3 + 1, (best + 1) % 3 + 1
    local origin = {(lo[1] + hi[1]) * 0.5, (lo[2] + hi[2]) * 0.5, (lo[3] + hi[3]) * 0.5}
    origin[best] = sign * top * 0.72
    local z, x = {0, 0, 0}, {0, 0, 0}
    z[best], x[o1] = sign, 1
    local y = {z[2] * x[3] - z[3] * x[2], z[3] * x[1] - z[1] * x[3], z[1] * x[2] - z[2] * x[1]}
    local r1, r2 = (hi[o1] - lo[o1]) * 0.53, (hi[o2] - lo[o2]) * 0.53
    fit = {bone = bone, r1 = r1, r2 = r2, h = (r1 + r2) * 0.5, x = x, y = y, z = z, o = origin}
    fits[path] = fit
    return fit
end

function T.DrawCrown(ent, untilAt)
    local info = T.Crowns[ent]
    local fit = info and crownFit(ent)
    if not fit then return end
    local m = ent:GetBoneMatrix(fit.bone)
    if not m then return end
    local now = CurTime()
    local x = math.Clamp((now - untilAt + T.CrownTime) / 0.35, 0, 1) - 1
    local grow = (1 + 2.70158 * x * x * x + 1.70158 * x * x) * smooth((untilAt - now) / 0.3)
    if grow <= 0.01 then return end
    local s1, s2, h = fit.r1 * grow, fit.r2 * grow, fit.h * grow
    local X1, Y1, Z1, O = fit.x, fit.y, fit.z, fit.o
    local a11, a12, a13, a14, a21, a22, a23, a24, a31, a32, a33, a34 = m:Unpack()
    local b14 = a11 * O[1] + a12 * O[2] + a13 * O[3] + a14
    local b24 = a21 * O[1] + a22 * O[2] + a23 * O[3] + a24
    local b34 = a31 * O[1] + a32 * O[2] + a33 * O[3] + a34
    crownMatrix:SetUnpacked(
        (a11 * X1[1] + a12 * X1[2] + a13 * X1[3]) * s1, (a11 * Y1[1] + a12 * Y1[2] + a13 * Y1[3]) * s2, (a11 * Z1[1] + a12 * Z1[2] + a13 * Z1[3]) * h, b14,
        (a21 * X1[1] + a22 * X1[2] + a23 * X1[3]) * s1, (a21 * Y1[1] + a22 * Y1[2] + a23 * Y1[3]) * s2, (a21 * Z1[1] + a22 * Z1[2] + a23 * Z1[3]) * h, b24,
        (a31 * X1[1] + a32 * X1[2] + a33 * X1[3]) * s1, (a31 * Y1[1] + a32 * Y1[2] + a33 * Y1[3]) * s2, (a31 * Z1[1] + a32 * Z1[2] + a33 * Z1[3]) * h, b34,
        0, 0, 0, 1)
    if (info.lightAt or 0) < now then
        scratch:SetUnpacked(b14, b24, b34)
        local light = render.GetLightColor(scratch)
        info.lr, info.lg, info.lb = math.Clamp(sqrt(light.x) * 1.2, 0.3, 1), math.Clamp(sqrt(light.y) * 1.2, 0.3, 1), math.Clamp(sqrt(light.z) * 1.2, 0.3, 1)
        info.lightAt = now + 0.3
    end
    local c = palette[math.floor(untilAt * 7) % #palette + 1]
    drawCrownMesh(c[1] / 255 * info.lr, c[2] / 255 * info.lg, c[3] / 255 * info.lb)
end

local function crownDraw(ply)
    local info = T.Crowns[ply]
    if not info or info.untilAt <= CurTime() then return end
    if ply:GetPos():DistToSqr(EyePos()) > 2200 * 2200 then return end
    T.DrawCrown(ply, info.untilAt)
end

function T.SetCrown(ent, untilAt)
    if IsValid(ent) then
        local id = "MutinyXmas.Crown." .. ent:EntIndex()
        if not untilAt or untilAt <= CurTime() then
            T.Crowns[ent] = nil
            timer.Remove(id)
        else
            T.Crowns[ent] = {untilAt = untilAt}
            timer.Create(id, untilAt - CurTime() + 0.1, 1, function() T.SetCrown(ent, 0) end)
        end
    end
    for other in pairs(T.Crowns) do
        if not IsValid(other) then T.Crowns[other] = nil end
    end
    if next(T.Crowns) then
        hook.Add("PostPlayerDraw", CROWNS, crownDraw)
    else
        hook.Remove("PostPlayerDraw", CROWNS)
    end
end

hook.Add("EntityNetworkedVarChanged", CROWNS, function(ent, name, _, value)
    if name ~= T.CrownKey then return end
    T.SetCrown(ent, tonumber(value) or 0)
end)

local function seedCrowns()
    for _, ply in ipairs(player.GetAll()) do
        local untilAt = ply:GetNW2Float(T.CrownKey, 0)
        if untilAt > CurTime() then T.SetCrown(ply, untilAt) end
    end
end
seedCrowns()
hook.Add("InitPostEntity", CROWNS, seedCrowns)

net.Receive(T.NetPull, function()
    local kind = net.ReadUInt(2)
    local weapon = net.ReadEntity()
    if kind == 0 then
        local host, untilAt = net.ReadEntity(), net.ReadFloat()
        invite = {weapon = weapon, host = host, untilAt = untilAt}
        T.WakeHints()
    elseif kind == 1 then
        local host, guest = net.ReadEntity(), net.ReadEntity()
        local start, hostWins, tear = net.ReadFloat(), net.ReadBool(), net.ReadUInt(8)
        T.BeginPull(weapon, host, guest, start, hostWins, tear)
    else
        T.StopPull(weapon)
    end
end)

net.Receive("MutinyXmas.TraderCracker", function()
    local pos, paired, axis = net.ReadVector(), net.ReadBool(), net.ReadNormal()
    local weapon = net.ReadEntity()
    if paired then
        local hostWins, tear = net.ReadBool(), net.ReadUInt(8)
        T.Bang(weapon, pos.x, pos.y, pos.z, axis.x, axis.y, axis.z, hostWins, tear)
    else
        T.Pop(pos.x, pos.y, pos.z, axis.x, axis.y, axis.z)
    end
end)

surface.CreateFont("MutinyXmas.ToyHint", {font = "Montserrat SemiBold", size = 18, weight = 600, antialias = true})
local keyFill, keyText, softText, panelFill = Color(54, 60, 65, 235), Color(233, 237, 238), Color(176, 190, 198), Color(25, 28, 32, 225)
local function rawBinding(action)
    return string.upper(input.LookupBinding(action) or action)
end
local function binding(action, fallback)
    local key = input.LookupBinding(action)
    if not key then return fallback end
    key = key:upper()
    if key == "MOUSE1" then return "Left click" end
    if key == "MOUSE2" then return "Right click" end
    return key
end
local function hint(text, y)
    draw.SimpleTextOutlined(text, "MutinyXmas.ToyHint", ScrW() * 0.5, ScrH() * y, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, outline)
end
local function fonts()
    local s = math.Clamp(ScrH() / 1080, 0.75, 1.5)
    if MutinyHUD and MutinyHUD.Font then return MutinyHUD.Font(17, s), MutinyHUD.Font(14, s), s end
    return "MutinyXmas.ToyHint", "MutinyXmas.ToyHint", s
end

local function partWidth(key, label, keyPad, keyGap)
    local width = surface.GetTextSize(label)
    if key then width = width + surface.GetTextSize(key) + keyPad * 2 + keyGap end
    return width
end

local function drawPart(key, label, x, y, keyH, keyPad, keyGap, font, s)
    if key then
        local kw = surface.GetTextSize(key) + keyPad * 2
        draw.RoundedBox(math.Round(3 * s), x, y - keyH * 0.5, kw, keyH, keyFill)
        draw.SimpleText(key, font, x + kw * 0.5, y, keyText, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        x = x + kw + keyGap
    end
    draw.SimpleText(label, font, x, y, white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    return x + surface.GetTextSize(label)
end

function T.DrawRow(key1, label1, key2, label2, note, centerY)
    local font, small, s = fonts()
    local pad, gap, keyPad, keyGap = math.Round(10 * s), math.Round(18 * s), math.Round(7 * s), math.Round(7 * s)
    local keyH = math.Round(22 * s)
    surface.SetFont(font)
    local width = partWidth(key1, label1, keyPad, keyGap)
    if label2 then width = width + gap + partWidth(key2, label2, keyPad, keyGap) end
    surface.SetFont(small)
    local noteW = note and surface.GetTextSize(note) or 0
    local body = max(width, noteW) + pad * 2
    local height = keyH + pad * 2 + (note and math.Round(20 * s) or 0)
    local x, y = math.Round(ScrW() * 0.5 - body * 0.5), math.Round(centerY - height * 0.5)
    draw.RoundedBox(math.Round(4 * s), x, y, body, height, panelFill)
    surface.SetFont(font)
    local cx, cy = math.Round(ScrW() * 0.5 - width * 0.5), y + pad + keyH * 0.5
    cx = drawPart(key1, label1, cx, cy, keyH, keyPad, keyGap, font, s)
    if label2 then drawPart(key2, label2, cx + gap, cy, keyH, keyPad, keyGap, font, s) end
    if note then draw.SimpleText(note, small, ScrW() * 0.5, y + pad + keyH + math.Round(11 * s), softText, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER) end
end

function T.DrawControls(weapon)
    if weapon.Toy.id == "pocket_tree" then
        ghostUntil = RealTime() + 0.25
        wake()
        hint(rawBinding("+attack") .. "   Plant      " .. rawBinding("+attack2") .. "   Pack up", 0.80)
        return
    end
    if active[weapon] then return end
    local guest = weapon:GetPullGuest()
    if IsValid(guest) and weapon:GetPullUntil() > CurTime() then
        T.DrawRow(false, "Holding out the other end for " .. guest:Nick(), false, false, "They face you and press " .. binding("+use", "E") .. " to pull", ScrH() * 0.8)
        return
    end
    T.DrawRow(binding("+attack", "Left click"), "Offer an end to a friend", binding("+attack2", "Right click"), "Pull it yourself", "Pull with a friend: " .. T.Prize .. " Snowflakes each, " .. T.PaidPulls .. " paid pulls a day", ScrH() * 0.8)
end

local function drawHints()
    local ply = LocalPlayer()
    local trees = next(T.Trees) ~= nil
    local open = invite
    if open and (open.untilAt <= CurTime() or not IsValid(open.weapon) or not IsValid(open.host) or open.weapon:GetPullGuest() ~= ply or open.weapon:GetPullUntil() <= CurTime()) then
        invite, open = nil, nil
    end
    if not trees and not open then
        hintsAwake = false
        hook.Remove("HUDPaint", HINTS)
        return
    end
    if not IsValid(ply) or not ply:Alive() or ply:InVehicle() then return end
    if trees and nextAim < RealTime() then
        aimedTree, nextAim = T.AimedTree(ply), RealTime() + 0.16
    end
    if trees and IsValid(aimedTree) then
        hint(rawBinding("+use") .. "   Switch lights   /   " .. T.Lights[math.Clamp(aimedTree:GetLightMode(), 1, #T.Lights)], 0.57)
        return
    end
    if not open then return end
    if ply:GetEyeTrace().Entity == open.host then
        if T.WithinReach(open.host, ply) then
            T.DrawRow(binding("+use", "E"), "Pull the cracker with " .. open.host:Nick(), false, false, nil, ScrH() * 0.6)
        else
            T.DrawRow(false, "Step closer to " .. open.host:Nick() .. " to pull", false, false, nil, ScrH() * 0.6)
        end
    elseif ply:GetPos():DistToSqr(open.host:GetPos()) <= 250 * 250 then
        T.DrawRow(false, open.host:Nick() .. " is holding out a cracker", false, false, "Face them and press " .. binding("+use", "E"), ScrH() * 0.66)
    end
end

function T.WakeHints()
    if hintsAwake then return end
    hintsAwake = true
    hook.Add("HUDPaint", HINTS, drawHints)
end
if next(T.Trees) then T.WakeHints() end

