-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/organs/sh_config.lua
MUTINY_ORGANS = MUTINY_ORGANS or {}
local MO = MUTINY_ORGANS

MO.Config = {
    DecaySeconds = 180,
    UseDistance = 150,
    RescueSeconds = 8,
    TablePrice = 200000,
    TableHealth = 1000,
    TableModel = "models/props_wasteland/prison_bedframe001b.mdl",
    PlateModel = "models/props_phx/construct/metal_plate1x2.mdl",
    BlobModel = "models/props_phx/misc/egg.mdl",
    BodyLift = 11.3,
    FreshSeconds = 1200,
    StaleSeconds = 3600,
    StaleFloor = 0.5,
    SkillFloor = 0.3,
}

MO.Order = { "eyes", "lkidney", "rkidney", "liver", "lungs", "heart" }

MO.Organs = {
    eyes = {
        name = "Eyes", vital = false, value = 250000,
        color = Color(222, 226, 236),
        stages = { "sever", "extract" },
        titles = { sever = "Cut the optic nerves", extract = "Scoop them out" },
    },
    lkidney = {
        name = "Left kidney", vital = false, value = 1200000,
        color = Color(150, 52, 62),
        stages = { "incision", "clamp", "sever", "extract" },
        titles = { incision = "Open the left flank", clamp = "Clamp the bleeders", sever = "Cut the renal vessels", extract = "Lift the kidney out" },
    },
    rkidney = {
        name = "Right kidney", vital = false, value = 1200000,
        color = Color(150, 52, 62),
        stages = { "incision", "clamp", "sever", "extract" },
        titles = { incision = "Open the right flank", clamp = "Clamp the bleeders", sever = "Cut the renal vessels", extract = "Lift the kidney out" },
    },
    liver = {
        name = "Liver", vital = true, value = 450000,
        color = Color(118, 38, 32),
        stages = { "incision", "sever", "extract" },
        titles = { incision = "Open the abdomen", sever = "Cut the hepatic vessels", extract = "Lift the liver out" },
    },
    lungs = {
        name = "Lungs", vital = true, value = 650000, strokes = 10,
        color = Color(214, 126, 140),
        stages = { "saw", "clamp", "extract" },
        titles = { saw = "Saw through the sternum", clamp = "Clamp the bleeders", extract = "Lift the lungs out" },
    },
    heart = {
        name = "Heart", vital = true, value = 850000, strokes = 13,
        color = Color(176, 24, 36),
        stages = { "saw", "sever", "clamp", "extract" },
        titles = { saw = "Saw through the sternum", sever = "Cut the great vessels", clamp = "Clamp the bleeders", extract = "Lift the heart out" },
    },
}

for index, key in ipairs(MO.Order) do
    MO.Organs[key].bit = bit.lshift(1, index - 1)
    MO.Organs[key].key = key
end

MO.Anatomy = {
    eyes = {
        x = 7.3, y = 0, carry = 1.3, exit = { 8.5, -14.5 }, chest = false,
        shapes = { { 7.3, -2.0, 1.0, 1.0, 0 }, { 7.3, 2.0, 1.0, 1.0, 0 } },
    },
    lkidney = {
        x = 43.5, y = -5.2, carry = 1.5, exit = { 44, -20.5 },
        shapes = { { 43.5, -5.2, 2.8, 1.7, -12 } },
        cut = { x = 43.6, y = -6.2, angle = 8, len = 8.6, bulge = -0.9 },
    },
    rkidney = {
        x = 44.5, y = 5.2, carry = 1.5, exit = { 45, 20.5 },
        shapes = { { 44.5, 5.2, 2.8, 1.7, 12 } },
        cut = { x = 44.6, y = 6.2, angle = -8, len = 8.6, bulge = 0.9 },
    },
    liver = {
        x = 36.2, y = 4.0, carry = 2.2, exit = { 37, 20.5 },
        shapes = { { 36.2, 4.0, 4.6, 4.0, 15 }, { 34.2, 0.6, 2.6, 2.1, -10 } },
        cut = { x = 35.6, y = 4.6, angle = 62, len = 11, bulge = 1.1 },
    },
    lungs = {
        x = 25.5, y = 0, carry = 2.4, exit = { 25, -20.5 }, chest = true,
        shapes = { { 25.5, -5.0, 6.6, 3.7, 0 }, { 25.5, 5.0, 6.6, 3.7, 0 } },
    },
    heart = {
        x = 28.5, y = -1.6, carry = 1.8, exit = { 29, -20.5 }, chest = true,
        shapes = { { 28.5, -1.6, 3.3, 2.6, -25 } },
    },
}

MO.Sternum = { ax = 18.5, ay = 0, bx = 34, by = 0 }
MO.IdleView = { x = 32, y = 0, w = 66, h = 57 }

MO.Phase = { empty = 0, alive = 1, dead = 2, done = 3 }

MO.S = { OPEN = 1, STATE = 2, STAGE = 3, EVENT = 4, PROMPT = 5, SYNC = 6, CLOSE = 7, BROKER = 8, RESULT = 9, BLIND = 10 }
MO.C = { BEGIN = 1, ABORT = 3, DISPOSE = 4, SELL = 5, CLOSE = 6, RELEASE = 7, TRACE = 8 }
MO.Trace = { XMin = -10, XMax = 110, YMin = -40, YMax = 40, Max = 24 }

function MO.IsKidnapper(ply)
    return IsValid(ply) and TEAM_KIDNAP ~= nil and ply:Team() == TEAM_KIDNAP
end

function MO.Finite(n)
    return isnumber(n) and n == n and n > -math.huge and n < math.huge
end

function MO.Clock(seconds)
    seconds = math.max(0, math.ceil(tonumber(seconds) or 0))
    return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

function MO.Grade(q)
    q = tonumber(q) or 0
    if q >= 0.92 then return "Pristine" end
    if q >= 0.75 then return "Clean" end
    if q >= 0.55 then return "Rough" end
    return "Butchered"
end

function MO.Freshness(harvested, now)
    local cfg = MO.Config
    local age = math.max(0, (now or os.time()) - (tonumber(harvested) or 0))
    if age <= cfg.FreshSeconds then return 1 end
    local f = math.Clamp((age - cfg.FreshSeconds) / (cfg.StaleSeconds - cfg.FreshSeconds), 0, 1)
    return 1 - (1 - cfg.StaleFloor) * f
end

function MO.SaleValue(data, now)
    if not istable(data) or not MO.Organs[data.organ] or not MO.Finite(data.v) or data.v <= 0 then return 0 end
    return math.floor(data.v * MO.Freshness(data.t, now) / 1000) * 1000
end

function MO.SegDist(px, py, ax, ay, bx, by)
    local dx, dy = bx - ax, by - ay
    local len2 = dx * dx + dy * dy
    local u = len2 > 0 and math.Clamp(((px - ax) * dx + (py - ay) * dy) / len2, 0, 1) or 0
    local cx, cy = ax + dx * u - px, ay + dy * u - py
    return math.sqrt(cx * cx + cy * cy), u
end

function MO.SegCross(ax, ay, bx, by, cx, cy, dx, dy)
    local rx, ry = bx - ax, by - ay
    local sx, sy = dx - cx, dy - cy
    local den = rx * sy - ry * sx
    if math.abs(den) < 1e-9 then return end
    local qx, qy = cx - ax, cy - ay
    local t = (qx * sy - qy * sx) / den
    local u = (qx * ry - qy * rx) / den
    if t >= 0 and t <= 1 and u >= 0 and u <= 1 then return u end
end

function MO.PathCum(pts)
    local cum = { 0 }
    for i = 2, #pts do
        local a, b = pts[i - 1], pts[i]
        cum[i] = cum[i - 1] + math.sqrt((b.x - a.x) ^ 2 + (b.y - a.y) ^ 2)
    end
    return cum
end

function MO.PathProject(pts, cum, x, y)
    local bestD, bestS = math.huge, 0
    for i = 2, #pts do
        local a, b = pts[i - 1], pts[i]
        local d, u = MO.SegDist(x, y, a.x, a.y, b.x, b.y)
        if d < bestD then
            bestD = d
            bestS = cum[i - 1] + (cum[i] - cum[i - 1]) * u
        end
    end
    return bestS, bestD
end

function MO.PathAt(pts, cum, s)
    s = math.Clamp(s, 0, cum[#cum])
    for i = 2, #pts do
        if s <= cum[i] or i == #pts then
            local a, b = pts[i - 1], pts[i]
            local seg = cum[i] - cum[i - 1]
            local u = seg > 0 and (s - cum[i - 1]) / seg or 0
            local tx, ty = b.x - a.x, b.y - a.y
            local tl = math.sqrt(tx * tx + ty * ty)
            if tl > 0 then tx, ty = tx / tl, ty / tl end
            return a.x + (b.x - a.x) * u, a.y + (b.y - a.y) * u, tx, ty
        end
    end
    return pts[1].x, pts[1].y, 1, 0
end

function MO.ShiftAt(shift, t)
    if not shift or t < shift.t then return 0, 0 end
    local f = math.max(0, 1 - (t - shift.t) / 1.4)
    return shift.dx * f, shift.dy * f
end

function MO.ZoneAt(v, t)
    return v.c + v.amp * math.sin(v.w * math.max(0, t) + v.ph)
end

function MO.InEllipse(x, y, cx, cy, rx, ry, rot)
    local r = math.rad(-(rot or 0))
    local dx, dy = x - cx, y - cy
    local lx = dx * math.cos(r) - dy * math.sin(r)
    local ly = dx * math.sin(r) + dy * math.cos(r)
    return (lx / rx) ^ 2 + (ly / ry) ^ 2 <= 1
end

function MO.EllipseRadius(rx, ry, rot, ang)
    local a = ang - math.rad(rot or 0)
    local c, s = math.cos(a), math.sin(a)
    return rx * ry / math.sqrt((ry * c) ^ 2 + (rx * s) ^ 2)
end

