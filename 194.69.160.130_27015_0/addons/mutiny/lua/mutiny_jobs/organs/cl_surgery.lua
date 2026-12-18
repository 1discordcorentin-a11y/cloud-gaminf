-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/organs/cl_surgery.lua
local MO = MUTINY_ORGANS
MO.UI = MO.UI or {}
local UI = MO.UI

local IsValid = IsValid
local ipairs = ipairs
local pairs = pairs
local math = math
local draw = draw
local surface = surface
local RealTime = RealTime
local CurTime = CurTime
local FrameTime = FrameTime
local Lerp = Lerp

local C = {
    Text = Color(255, 255, 255),
    Body = Color(220, 220, 220),
    Second = Color(180, 180, 180),
    Muted = Color(150, 150, 150),
    Faint = Color(105, 105, 105),
    Red = Color(230, 58, 64),
    Heat = Color(255, 140, 45),
    Money = Color(46, 204, 113),
    Row = Color(49, 49, 49),
    RowSel = Color(56, 56, 56),
    Stage = Color(24, 24, 24),
    Strip = Color(20, 20, 20, 232),
    Floor = Color(36, 36, 36),
    Table = Color(62, 65, 68),
    TableRim = Color(80, 84, 88),
    TableDeep = Color(52, 55, 58),
    Skin = Color(206, 160, 138),
    Pale = Color(196, 180, 172),
    Dead = Color(172, 164, 150),
    Rot = Color(128, 132, 98),
    SkinEdge = Color(140, 96, 80),
    Hair = Color(48, 38, 32),
    Lips = Color(160, 92, 88),
    Drape = Color(60, 82, 78),
    DrapeFold = Color(48, 68, 64),
    DrapeHem = Color(72, 96, 92),
    Cavity = Color(78, 14, 18),
    CavityDeep = Color(44, 6, 9),
    Blood = Color(122, 12, 18),
    BloodDark = Color(86, 8, 12),
    Bone = Color(228, 220, 200),
    BoneEdge = Color(170, 160, 136),
    Vein = Color(98, 84, 170),
    Artery = Color(212, 46, 54),
    Nerve = Color(242, 206, 92),
    Steel = Color(198, 204, 212),
    SteelDark = Color(120, 126, 134),
    Guide = Color(255, 255, 255, 190),
    Band = Color(255, 255, 255, 22),
    Glass = Color(210, 225, 235, 120),
    Ruined = Color(92, 76, 70),
    Rotten = Color(96, 104, 62),
    Sclera = Color(236, 232, 226),
    Iris = Color(74, 52, 40),
    Strap = Color(58, 42, 32),
    Gauze = Color(232, 228, 220),
}


local HINTS = {
    incision = "Hold left mouse and trace the dotted line. Lift over the yellow nerves.",
    clamp = "Click each bleeder before it bursts.",
    sever = "Slash across each vessel between the marks. Veins first, the red artery last.",
    saw = "Hold left mouse and saw back and forth along the sternum. Keep a steady rhythm.",
    extract = "Grab it and lift it into the jar. Don't touch anything on the way out.",
}

local EYES_HINT = "Slash across each nerve between the marks."

local MUI = MutinyUI
local S, Font, Fit, Hover, Button = MUI.S, MUI.Font, MUI.Fit, MUI.Hover, MUI.Button
local Cash, GradeColor, Set = MO.Cash, MO.GradeColor, MO.SetButton

local function Number(value)
    local n = tonumber(value) or 0
    if n ~= n or n == math.huge or n == -math.huge then return 0 end
    return n
end
local function Bar(pnl, key, x, y, w, h, frac, col, snap)
    frac = math.Clamp(frac or 0, 0, 1)
    pnl[key] = snap and frac or Lerp(math.min(FrameTime() * 10, 1), pnl[key] or frac, frac)
    draw.RoundedBox(h / 2, x, y, w, h, C.Floor)
    if pnl[key] > 0.002 then draw.RoundedBox(h / 2, x, y, math.max(h, w * pnl[key]), h, col) end
end



local function Quality(damage)
    return 1 - (1 - MO.Config.SkillFloor) * math.Clamp(Number(damage) / 100, 0, 1)
end

local function Mix(a, b, f)
    f = math.Clamp(f, 0, 1)
    return Color(Lerp(f, a.r, b.r), Lerp(f, a.g, b.g), Lerp(f, a.b, b.b), Lerp(f, a.a or 255, b.a or 255))
end

local function Alpha(col, a)
    return Color(col.r, col.g, col.b, a)
end

local function Send(frame, op, writer)
    if not IsValid(frame.Target) then return end
    net.Start("MutinyOrgans.C")
    net.WriteUInt(op, 4)
    net.WriteEntity(frame.Target)
    if writer then writer() end
    net.SendToServer()
end

local function Flash(frame, text, col)
    frame.FlashText = text
    frame.FlashCol = col or C.Red
    frame.FlashAt = RealTime()
    if col ~= C.Money and col ~= C.Heat then frame.Hurt = RealTime() end
end

local function StageTime(sg)
    return RealTime() - sg.t0
end

local function Rng(seed)
    local state = seed % 2147483647
    if state <= 0 then state = state + 2147483646 end
    return function(a, b)
        state = state * 16807 % 2147483647
        local f = (state - 1) / 2147483646
        return a + f * (b - a)
    end
end

local function Ellipse(cx, cy, rx, ry, rot, seg)
    seg = seg or 24
    local r = math.rad(rot or 0)
    local cr, sr = math.cos(r), math.sin(r)
    local pts = {}
    for i = 0, seg - 1 do
        local a = math.rad(i / seg * -360)
        local lx, ly = math.cos(a) * rx, math.sin(a) * ry
        pts[#pts + 1] = { cx + lx * cr - ly * sr, cy + lx * sr + ly * cr }
    end
    return pts
end

local function ToScreen(v, x, y)
    return v.ox + (x - v.x) * v.s, v.oy + (y - v.y) * v.s
end

local function ToBody(v, sx, sy)
    return v.x + (sx - v.ox) / v.s, v.y + (sy - v.oy) / v.s
end

local function Fill(v, pts, col)
    local n = #pts
    local poly = {}
    for i = 1, n do
        local x, y = ToScreen(v, pts[i][1], pts[i][2])
        poly[i] = { x = x, y = y }
    end
    local area = 0
    for i = 1, n do
        local a, b = poly[i], poly[i % n + 1]
        area = area + a.x * b.y - b.x * a.y
    end
    if area < 0 then
        local rev = {}
        for i = n, 1, -1 do rev[#rev + 1] = poly[i] end
        poly = rev
    end
    surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)
    draw.NoTexture()
    surface.DrawPoly(poly)
    return poly
end

local function Outline(poly, col)
    surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)
    local n = #poly
    for i = 1, n do
        local a, b = poly[i], poly[i % n + 1]
        surface.DrawLine(a.x, a.y, b.x, b.y)
    end
end

local function Trace(v, pts, col)
    local poly = {}
    for i, p in ipairs(pts) do
        local x, y = ToScreen(v, p[1], p[2])
        poly[i] = { x = x, y = y }
    end
    Outline(poly, col)
end

local function Seg(v, x1, y1, x2, y2, width, col)
    local dx, dy = x2 - x1, y2 - y1
    local len = math.sqrt(dx * dx + dy * dy)
    if len < 1e-4 then return end
    local hw = math.max(width / 2, 0.6 / v.s)
    local px, py = -dy / len * hw, dx / len * hw
    Fill(v, { { x1 + px, y1 + py }, { x2 + px, y2 + py }, { x2 - px, y2 - py }, { x1 - px, y1 - py } }, col)
end

local function Dot(v, x, y, r, col, seg)
    Fill(v, Ellipse(x, y, r, r, 0, seg or 10), col)
end

local function Arc(v, x, y, r, from, to, width, col)
    local steps = math.max(2, math.ceil(math.abs(to - from) / 0.25))
    local lx, ly
    for i = 0, steps do
        local a = from + (to - from) * i / steps
        local px, py = x + math.cos(a) * r, y + math.sin(a) * r
        if lx then Seg(v, lx, ly, px, py, width, col) end
        lx, ly = px, py
    end
end

local HIT_ORDER = { "heart", "eyes", "lkidney", "rkidney", "liver", "lungs" }
local VERTS, BUF = {}, {}
local INK = { 255, 255, 255, 255, 0 }
local LX, LY = -0.42, -0.91
local G = {}

local function Put(i, x, y)
    local p = VERTS[i]
    if not p then
        p = {}
        VERTS[i] = p
    end
    p.x, p.y = x, y
    BUF[i] = p
end

local function Flush(n)
    for i = n + 1, INK[5] do BUF[i] = nil end
    INK[5] = n
    surface.SetDrawColor(INK[1], INK[2], INK[3], INK[4])
    draw.NoTexture()
    surface.DrawPoly(BUF)
end

local function Ink(col, t, a)
    t = t or 0
    local r, g, b = col.r, col.g, col.b
    if t > 0 then
        r, g, b = r + (255 - r) * t, g + (255 - g) * t, b + (255 - b) * t
    elseif t < 0 then
        r, g, b = r * (1 + t), g * (1 + t), b * (1 + t)
    end
    INK[1], INK[2], INK[3], INK[4] = r, g, b, a or col.a or 255
end

local function Spline(ctrl, per, open)
    local n = #ctrl
    local out = {}
    for i = 1, open and n - 1 or n do
        local p0 = ctrl[open and math.max(1, i - 1) or (i - 2) % n + 1]
        local p1 = ctrl[i]
        local p2 = ctrl[open and i + 1 or i % n + 1]
        local p3 = ctrl[open and math.min(n, i + 2) or (i + 1) % n + 1]
        for j = 0, per - 1 do
            local t = j / per
            local t2, t3 = t * t, t * t * t
            out[#out + 1] = {
                0.5 * (2 * p1[1] + (p2[1] - p0[1]) * t + (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t2 + (3 * p1[1] - p0[1] - 3 * p2[1] + p3[1]) * t3),
                0.5 * (2 * p1[2] + (p2[2] - p0[2]) * t + (2 * p0[2] - 5 * p1[2] + 4 * p2[2] - p3[2]) * t2 + (3 * p1[2] - p0[2] - 3 * p2[2] + p3[2]) * t3),
            }
        end
    end
    if open then out[#out + 1] = { ctrl[n][1], ctrl[n][2] } end
    return out
end

local function Bake(pts, mirror, rot, tx, ty)
    if mirror then
        for i = #pts, 1, -1 do
            if math.abs(pts[i][2]) > 1e-3 then pts[#pts + 1] = { pts[i][1], -pts[i][2] } end
        end
    end
    if rot then
        local r = math.rad(rot)
        local cr, sr = math.cos(r), math.sin(r)
        for _, p in ipairs(pts) do p[1], p[2] = (tx or 0) + p[1] * cr - p[2] * sr, (ty or 0) + p[1] * sr + p[2] * cr end
    end
    local cx, cy, area = 0, 0, 0
    for i, p in ipairs(pts) do
        local q = pts[i % #pts + 1]
        cx, cy = cx + p[1], cy + p[2]
        area = area + p[1] * q[2] - q[1] * p[2]
    end
    pts.cx, pts.cy, pts.dir = cx / #pts, cy / #pts, area < 0 and -1 or 1
    local size = 0
    for _, p in ipairs(pts) do size = size + math.sqrt((p[1] - pts.cx) ^ 2 + (p[2] - pts.cy) ^ 2) end
    pts.size = size / #pts
    return pts
end

local function Blob(v, sh, f, dx, dy, ox, oy, k, ky)
    f, dx, dy, ox, oy, k = f or 1, dx or 0, dy or 0, ox or 0, oy or 0, k or 1
    ky = ky or k
    local s = v.s
    local bx, by = v.ox - v.x * s, v.oy - v.y * s
    local cx, cy = sh.cx, sh.cy
    local n = #sh
    local rev = sh.dir * k * ky < 0
    Put(1, bx + (ox + (cx + dx) * k) * s, by + (oy + (cy + dy) * ky) * s)
    for i = 1, n + 1 do
        local j = (i - 1) % n + 1
        if rev then j = n + 1 - j end
        local p = sh[j]
        Put(i + 1, bx + (ox + (cx + (p[1] - cx) * f + dx) * k) * s, by + (oy + (cy + (p[2] - cy) * f + dy) * ky) * s)
    end
    Flush(n + 2)
end

local SHADE = { { 1, 0, -0.3 }, { 0.94, 0.04, 0 }, { 0.8, 0.1, 0.06 }, { 0.58, 0.17, 0.12 }, { 0.3, 0.24, 0.2 } }
local FLAT = { { 1, 0, -0.2 }, { 0.985, 0.012, 0 }, { 0.93, 0.03, 0.035 } }

local function Shaded(v, sh, col, layers, ox, oy, k, ky, a)
    local sx = (k or 1) < 0 and -1 or 1
    local sy = (ky or k or 1) < 0 and -1 or 1
    local size = sh.size
    for _, L in ipairs(layers or SHADE) do
        Ink(col, L[3], a)
        Blob(v, sh, L[1], LX * L[2] * size * sx, LY * L[2] * size * sy, ox, oy, k, ky)
    end
end

local function Stroke(v, pts, w1, w2, ox, oy, k, ky)
    ox, oy, k, w2 = ox or 0, oy or 0, k or 1, w2 or w1
    ky = ky or k
    local s = v.s
    local bx, by = v.ox - v.x * s, v.oy - v.y * s
    local n = #pts
    local px, py
    for i = 1, n do
        local x, y = bx + (ox + pts[i][1] * k) * s, by + (oy + pts[i][2] * ky) * s
        if px then
            local dx, dy = x - px, y - py
            local len = math.sqrt(dx * dx + dy * dy)
            if len > 1e-3 then
                local wa = math.max(0.5, Lerp((i - 2) / (n - 1), w1, w2) * math.abs(k) * s * 0.5)
                local wb = math.max(0.5, Lerp((i - 1) / (n - 1), w1, w2) * math.abs(k) * s * 0.5)
                local nx, ny = -dy / len, dx / len
                Put(1, px - nx * wa, py - ny * wa)
                Put(2, x - nx * wb, y - ny * wb)
                Put(3, x + nx * wb, y + ny * wb)
                Put(4, px + nx * wa, py + ny * wa)
                Flush(4)
            end
        end
        px, py = x, y
    end
end

local function Dashed(v, pts, dash, gap, width, closed)
    local seg = {}
    local on, left = true, dash
    local n = #pts
    for i = 1, closed and n or n - 1 do
        local a, b = pts[i], pts[i % n + 1]
        local dx, dy = b[1] - a[1], b[2] - a[2]
        local len = math.sqrt(dx * dx + dy * dy)
        local at = 0
        while at < len do
            local step = math.min(left, len - at)
            local x1, y1 = a[1] + dx * at / len, a[2] + dy * at / len
            local x2, y2 = a[1] + dx * (at + step) / len, a[2] + dy * (at + step) / len
            if on then
                seg[1], seg[2] = { x1, y1 }, { x2, y2 }
                Stroke(v, seg, width)
            end
            at, left = at + step, left - step
            if left <= 1e-4 then
                on = not on
                left = on and dash or gap
            end
        end
    end
end

local function Tube(ax, ay, bx, by, prof, m, sx, sy)
    local dx, dy = bx - ax, by - ay
    local len = math.sqrt(dx * dx + dy * dy)
    local ux, uy = dx / len, dy / len
    local nx, ny = -uy, ux
    local pts = {}
    local function add(x, y) pts[#pts + 1] = { x + (sx or 0), y + (sy or 0) } end
    for _, q in ipairs(prof) do add(ax + dx * q[1] + nx * q[2] * m, ay + dy * q[1] + ny * q[2] * m) end
    local wb = prof[#prof][2] * m
    for i = 1, 5 do
        local th = math.pi * i / 6
        add(bx + (nx * math.cos(th) + ux * math.sin(th)) * wb, by + (ny * math.cos(th) + uy * math.sin(th)) * wb)
    end
    for i = #prof, 1, -1 do
        local q = prof[i]
        add(ax + dx * q[1] - nx * q[2] * m, ay + dy * q[1] - ny * q[2] * m)
    end
    local wa = prof[1][2] * m
    for i = 1, 5 do
        local th = math.pi * i / 6
        add(ax + (-nx * math.cos(th) - ux * math.sin(th)) * wa, ay + (-ny * math.cos(th) - uy * math.sin(th)) * wa)
    end
    return Bake(pts)
end

local TUBE_LAYERS = { { 1, 0, -0.3 }, { 0.86, 0.12, 0 }, { 0.6, 0.32, 0.07 }, { 0.28, 0.55, 0.15 } }

local function TubeSet(ax, ay, bx, by, prof)
    local set = {}
    for i, L in ipairs(TUBE_LAYERS) do
        local w = prof[math.ceil(#prof / 2)][2]
        set[i] = Tube(ax, ay, bx, by, prof, L[1], LX * L[2] * w, LY * L[2] * w)
        set[i].tone = L[3]
    end
    return set
end

local function RRect(x1, y1, x2, y2, r, rot, tx, ty)
    local pts = {}
    local corners = { { x2 - r, y2 - r, 0 }, { x1 + r, y2 - r, 90 }, { x1 + r, y1 + r, 180 }, { x2 - r, y1 + r, 270 } }
    for _, c in ipairs(corners) do
        for i = 0, 4 do
            local a = math.rad(c[3] + i * 22.5)
            pts[#pts + 1] = { c[1] + math.cos(a) * r, c[2] + math.sin(a) * r }
        end
    end
    return Bake(pts, false, rot, tx, ty)
end

local function Round(x, y, rx, ry, rot, seg)
    return Bake(Ellipse(x, y, rx, ry, rot, seg or 20))
end

local function Lens(hl, hw, e, rot, tx, ty)
    local pts = {}
    for i = 0, 15 do
        local t = -1 + i / 8
        pts[#pts + 1] = { t * hl, -hw * (1 - math.abs(t) ^ 2.2) ^ e }
    end
    for i = 0, 15 do
        local t = 1 - i / 8
        pts[#pts + 1] = { t * hl, hw * (1 - math.abs(t) ^ 2.2) ^ e }
    end
    return Bake(pts, false, rot, tx, ty)
end

G.Table = RRect(-4.5, -13.9, 120, 13.9, 2.4)
G.TableShadow = RRect(-3.7, -12.5, 121, 15.4, 2.4)
G.Pads = { RRect(-3.9, -13.3, 15.1, 13.3, 1.7), RRect(15.7, -13.3, 56.7, 13.3, 1.4), RRect(57.3, -13.3, 119.4, 13.3, 1.4) }
G.Stitch = {}
for i, pad in ipairs(G.Pads) do
    local x1 = i == 1 and -3.3 or i == 2 and 16.3 or 57.9
    local x2 = i == 1 and 14.5 or i == 2 and 56.1 or 118.8
    local inner = RRect(x1, -12.7, x2, 12.7, 1.1)
    inner[#inner + 1] = inner[1]
    G.Stitch[i] = inner
end
G.Boards = {}
for _, sgn in ipairs({ -1, 1 }) do
    local ax, ay, bx, by = 18.6, sgn * 11.6, 1.0, sgn * 27.8
    local ang = math.deg(math.atan2(by - ay, bx - ax))
    local len = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
    local cx, cy = (ax + bx) / 2, (ay + by) / 2
    G.Boards[sgn] = {
        rim = RRect(-len / 2 - 0.35, -3.35, len / 2 + 0.35, 3.35, 1.5, ang, cx, cy),
        pad = RRect(-len / 2, -3.0, len / 2, 3.0, 1.2, ang, cx, cy),
        plate = RRect(-1.6, -0.9, 1.6, 0.9, 0.3, 0, 16.2, sgn * 13.6),
    }
end
G.Rails = {}
for _, sgn in ipairs({ -1, 1 }) do
    G.Rails[sgn] = RRect(-2.5, sgn * 14.2 - 0.3, 120, sgn * 14.2 + 0.3, 0.25)
end

local function DrawTable(v, w, h)
    local s = v.s
    local grid = 16
    local gx0 = math.floor((v.x - v.ox / s) / grid) * grid
    local gy0 = math.floor((v.y - v.oy / s) / grid) * grid
    surface.SetDrawColor(255, 255, 255, 6)
    for gx = gx0, gx0 + w / s + grid, grid do
        local sx = ToScreen(v, gx, 0)
        if sx > 0 and sx < w then surface.DrawLine(sx, 0, sx, h) end
    end
    for gy = gy0, gy0 + h / s + grid, grid do
        local _, sy = ToScreen(v, 0, gy)
        if sy > 0 and sy < h then surface.DrawLine(0, sy, w, sy) end
    end
    Ink(color_black, 0, 90)
    Blob(v, G.TableShadow)
    for _, sgn in ipairs({ -1, 1 }) do
        Ink(color_black, 0, 70)
        Blob(v, G.Boards[sgn].rim, 1, 0.7, 1.1)
    end
    Shaded(v, G.Table, C.TableRim, FLAT)
    for i, pad in ipairs(G.Pads) do
        Shaded(v, pad, C.Table, FLAT)
        Ink(C.TableRim, 0, 60)
        Dashed(v, G.Stitch[i], 0.5, 0.35, 0.07, false)
    end
    for _, sgn in ipairs({ -1, 1 }) do
        Shaded(v, G.Rails[sgn], C.SteelDark, FLAT)
        Shaded(v, G.Boards[sgn].plate, C.SteelDark, FLAT)
        Shaded(v, G.Boards[sgn].rim, C.TableRim, FLAT)
        Shaded(v, G.Boards[sgn].pad, C.Table, FLAT)
    end
end

local function DecayFrac(snap)
    if snap.phase == "alive" then return 0 end
    if snap.phase ~= "dead" then return 1 end
    return math.Clamp((CurTime() - Number(snap.deathAt)) / MO.Config.DecaySeconds, 0, 1)
end

local function SkinColor(snap)
    if snap.phase == "alive" then return Mix(C.Pale, C.Skin, Number(snap.blood) / 100) end
    return Mix(C.Dead, C.Rot, DecayFrac(snap))
end

local function OrganAt(bx, by)
    for _, key in ipairs(HIT_ORDER) do
        for _, sh in ipairs(MO.Anatomy[key].shapes) do
            if MO.InEllipse(bx, by, sh[1], sh[2], sh[3] + 0.4, sh[4] + 0.4, sh[5]) then return key end
        end
    end
end

local function Opened(snap, key)
    local a = MO.Anatomy[key]
    return key == "eyes" or (snap.opened or {})[key] or (a.chest and snap.chestOpen) or false
end

local function Available(frame, key)
    local snap = frame.Snapshot
    return (snap.organs or {})[key] == "intact" and (snap.phase == "alive" or snap.phase == "dead") and not snap.op and not frame.Confirm
end

local function Pools(frame)
    local name = tostring(frame.Snapshot.name or "body")
    if frame.PoolSeed == name then return frame.PoolList end
    local rng = Rng(tonumber(util.CRC(name)) or 7)
    local list = {}
    for i = 1, 8 do
        local side = i % 2 == 0 and 1 or -1
        local ctrl = {}
        local rx, ry = rng(1.8, 3.4), rng(1.2, 2.2)
        for j = 0, 8 do
            local a = j / 9 * math.pi * 2
            local r = rng(0.72, 1.15)
            ctrl[#ctrl + 1] = { math.cos(a) * rx * r, math.sin(a) * ry * r }
        end
        list[i] = { x = rng(18, 54), y = side * rng(11, 16), sh = Bake(Spline(ctrl, 4)) }
    end
    frame.PoolSeed, frame.PoolList = name, list
    return list
end

local function DrawPools(frame, v)
    local snap = frame.Snapshot
    local lost = snap.phase == "alive" and (100 - Number(snap.blood)) or 100
    local taken = 0
    for _, state in pairs(snap.organs or {}) do
        if state ~= "intact" then taken = taken + 1 end
    end
    local amount = lost / 12 + taken
    for i, p in ipairs(Pools(frame)) do
        local f = math.Clamp(amount - (i - 1), 0, 1)
        if f <= 0 then break end
        local k = 0.4 + 0.6 * f
        Ink(C.BloodDark, -0.2, 215)
        Blob(v, p.sh, 1, 0, 0, p.x, p.y, k)
        Ink(C.BloodDark, 0.06, 200)
        Blob(v, p.sh, 0.9, 0.05, 0.08, p.x, p.y, k)
        Ink(color_white, 0, 45)
        Blob(v, p.sh, 0.1, -1.3, -0.8, p.x, p.y, k)
    end
end

G.Arms = {}
for _, sgn in ipairs({ -1, 1 }) do
    local sx, sy, ex, ey, wx, wy = 19.6, sgn * 10.6, 11.6, sgn * 18.7, 4.6, sgn * 24.7
    local ux, uy = wx - ex, wy - ey
    local ul = math.sqrt(ux * ux + uy * uy)
    ux, uy = ux / ul, uy / ul
    local tx, ty = -uy * sgn, ux * sgn
    if tx > 0 then tx, ty = -tx, -ty end
    local function H(a, b) return { wx + ux * a + tx * b, wy + uy * a + ty * b } end
    local palm = {}
    for _, q in ipairs({ { -0.1, -0.85 }, { 0.6, -1.02 }, { 1.9, -1.08 }, { 2.4, -0.7 }, { 2.5, 0.15 }, { 2.35, 0.95 }, { 1.6, 1.18 }, { 0.7, 1.1 }, { -0.1, 0.88 } }) do palm[#palm + 1] = H(q[1], q[2]) end
    local fingers = {}
    for i, f in ipairs({ { -0.74, 3.55, -0.86 }, { -0.25, 3.95, -0.3 }, { 0.24, 4.05, 0.26 }, { 0.72, 3.8, 0.84 } }) do
        local a, b = H(2.2, f[1]), H(f[2], f[3])
        fingers[i] = TubeSet(a[1], a[2], b[1], b[2], { { 0, 0.27 }, { 0.5, 0.26 }, { 1, 0.22 } })
        fingers[i].tip = b
        fingers[i].root = a
    end
    local t1, t2 = H(0.75, 0.95), H(2.0, 1.85)
    local strapA, strapB = H(-1.25, -2.1), H(-1.25, 2.1)
    G.Arms[sgn] = {
        upper = TubeSet(sx, sy, ex, ey, { { 0, 2.5 }, { 0.22, 2.42 }, { 0.42, 2.3 }, { 0.75, 2.0 }, { 1, 1.95 } }),
        fore = TubeSet(ex, ey, wx, wy, { { 0, 1.95 }, { 0.25, 2.08 }, { 0.55, 1.78 }, { 0.85, 1.38 }, { 1, 1.3 } }),
        thumb = TubeSet(t1[1], t1[2], t2[1], t2[2], { { 0, 0.42 }, { 0.6, 0.32 }, { 1, 0.28 } }),
        palm = Bake(Spline(palm, 3)),
        fingers = fingers,
        creases = {
            Spline({ H(0.9, -0.9), H(1.15, -0.1), H(1.4, 0.7) }, 4, true),
            Spline({ H(1.55, -0.95), H(1.7, -0.2), H(1.6, 0.4) }, 4, true),
            Spline({ H(0.3, 0.75), H(0.95, 0.3), H(1.25, -0.4) }, 4, true),
        },
        elbow = Spline({ { ex + 0.7, ey + sgn * 0.2 }, { ex + 0.2, ey + sgn * 0.75 }, { ex - 0.5, ey + sgn * 0.85 } }, 4, true),
        strap = RRect(-0.6, -2.35, 0.6, 2.35, 0.2, math.deg(math.atan2(uy, ux)), (strapA[1] + strapB[1]) / 2, (strapA[2] + strapB[2]) / 2),
        stitchA = { H(-1.75, -2.2), H(-1.75, 2.2) },
        stitchB = { H(-0.75, -2.2), H(-0.75, 2.2) },
        buckle = RRect(-0.45, -0.35, 0.45, 0.35, 0.08, math.deg(math.atan2(uy, ux)), H(-1.25, 1.55)[1], H(-1.25, 1.55)[2]),
        tongue = { H(-1.25, 1.2), H(-1.25, 2.55) },
    }
end

local TORSO_HALF = { { 16.4, 0 }, { 16.6, -3.4 }, { 17.2, -6.6 }, { 18.3, -9.6 }, { 20.1, -11.6 }, { 22.6, -12.1 }, { 25, -11.3 }, { 28.5, -10.9 }, { 33, -10.5 }, { 37.5, -9.7 }, { 42, -9.1 }, { 46.5, -9.3 }, { 51, -9.9 }, { 55, -10.2 }, { 58.6, -9.6 }, { 59, -4.5 }, { 59, 0 } }
G.Torso = Bake(Spline(TORSO_HALF, 4, true), true)
G.Neck = Bake(Spline({ { 11.2, -3.1 }, { 14.5, -3.3 }, { 17.4, -4.3 }, { 17.4, 4.3 }, { 14.5, 3.3 }, { 11.2, 3.1 } }, 3))
G.ChestDetail = {}
for _, sgn in ipairs({ -1, 1 }) do
    G.ChestDetail[sgn] = {
        clav = Spline({ { 17.6, sgn * 1.5 }, { 18.0, sgn * 4.2 }, { 18.3, sgn * 7.2 }, { 19.4, sgn * 9.6 } }, 5, true),
        clavShade = Spline({ { 18.5, sgn * 1.9 }, { 18.9, sgn * 4.4 }, { 19.2, sgn * 7.2 }, { 20.3, sgn * 9.4 } }, 5, true),
        pec = Spline({ { 21.2, sgn * 1.3 }, { 25.4, sgn * 2.6 }, { 26.6, sgn * 5.4 }, { 25.6, sgn * 8.2 }, { 23.2, sgn * 10.2 } }, 5, true),
        pecLit = Bake(Spline({ { 19.6, sgn * 2.2 }, { 19.8, sgn * 6.6 }, { 21.6, sgn * 9.4 }, { 24.0, sgn * 8.0 }, { 24.8, sgn * 4.6 }, { 23.4, sgn * 2.2 } }, 3)),
        areola = Round(24.7, sgn * 5.6, 0.62, 0.58, 0, 14),
        nipple = Round(24.65, sgn * 5.55, 0.2, 0.2, 0, 8),
        ribs = {
            Spline({ { 29.6, sgn * 6.4 }, { 31.0, sgn * 8.2 }, { 32.0, sgn * 9.6 } }, 4, true),
            Spline({ { 31.6, sgn * 5.8 }, { 33.2, sgn * 7.8 }, { 34.4, sgn * 9.2 } }, 4, true),
            Spline({ { 33.8, sgn * 5.0 }, { 35.6, sgn * 7.2 }, { 36.8, sgn * 8.8 } }, 4, true),
        },
        costal = Spline({ { 30.2, sgn * 0.6 }, { 32.6, sgn * 2.8 }, { 35.6, sgn * 5.6 }, { 38.2, sgn * 8.6 } }, 5, true),
        oblique = Spline({ { 50.6, sgn * 8.2 }, { 53.4, sgn * 6.4 }, { 56.0, sgn * 3.8 } }, 4, true),
        abs = {
            Spline({ { 37.2, sgn * 0.5 }, { 37.0, sgn * 2.4 }, { 37.4, sgn * 4.1 } }, 3, true),
            Spline({ { 41.6, sgn * 0.5 }, { 41.4, sgn * 2.4 }, { 41.8, sgn * 4.2 } }, 3, true),
            Spline({ { 45.8, sgn * 0.5 }, { 45.7, sgn * 2.3 }, { 46.0, sgn * 4.0 } }, 3, true),
        },
        flank = Spline({ { 37, sgn * 9.3 }, { 46, sgn * 8.9 }, { 54.5, sgn * 9.7 } }, 4, true),
    }
end
G.Linea = Spline({ { 31.5, 0 }, { 40, 0.05 }, { 47.6, 0 } }, 4, true)
G.Navel = Round(48.6, 0, 0.42, 0.3, 0, 12)
G.NavelLip = Spline({ { 48.2, -0.45 }, { 48.65, -0.55 }, { 49.1, -0.4 } }, 3, true)
G.Notch = Round(17.8, 0, 0.38, 0.62, 0, 12)

local DRAPE_HEM = { { 55.8, -13.8 }, { 55.1, -10.6 }, { 55.9, -7.2 }, { 55.3, -3.6 }, { 56.1, 0 }, { 55.4, 3.8 }, { 56.0, 7.4 }, { 55.2, 10.8 }, { 55.9, 13.8 } }
local drape = Spline(DRAPE_HEM, 4, true)
for _, q in ipairs({ { 80, 14.2 }, { 104, 13.9 }, { 122, 14.1 }, { 122, -14.1 }, { 104, -13.9 }, { 80, -14.2 } }) do drape[#drape + 1] = q end
G.Drape = Bake(drape)
G.DrapeHem = Spline(DRAPE_HEM, 4, true)
G.DrapeLegs = {}
for _, sgn in ipairs({ -1, 1 }) do
    G.DrapeLegs[#G.DrapeLegs + 1] = Bake(Spline({ { 57, sgn * 1.4 }, { 70, sgn * 1.0 }, { 96, sgn * 1.5 }, { 122, sgn * 1.8 }, { 122, sgn * 7.6 }, { 96, sgn * 8.4 }, { 70, sgn * 9.6 }, { 57.6, sgn * 9.2 } }, 3))
end
G.DrapeFolds = {
    { Spline({ { 58, -11.6 }, { 66, -12.4 }, { 80, -12.0 }, { 100, -12.8 }, { 122, -12.4 } }, 4, true), -0.16 },
    { Spline({ { 57, 0.2 }, { 72, -0.3 }, { 92, 0.4 }, { 122, -0.2 } }, 4, true), -0.22 },
    { Spline({ { 58, 11.4 }, { 70, 12.2 }, { 86, 11.8 }, { 106, 12.6 }, { 122, 12.2 } }, 4, true), -0.16 },
    { Spline({ { 60, -5.6 }, { 64, -6.4 }, { 69, -5.2 } }, 4, true), 0.1 },
    { Spline({ { 61, 4.6 }, { 66, 5.8 }, { 71, 5.0 } }, 4, true), 0.1 },
    { Spline({ { 74, -3.4 }, { 82, -4.4 }, { 88, -3.8 } }, 4, true), -0.12 },
    { Spline({ { 76, 6.6 }, { 84, 7.6 }, { 92, 7.0 } }, 4, true), -0.12 },
}
G.ThighStrap = RRect(-0.9, -14.6, 0.9, 14.6, 0.25, 0, 72, 0)
G.ThighBuckle = RRect(-0.7, -0.55, 0.7, 0.55, 0.12, 0, 72, -9.4)
G.ThighStitch = { { { 71.3, -14.4 }, { 71.3, 14.4 } }, { { 72.7, -14.4 }, { 72.7, 14.4 } } }

local function DrawArms(v, skin)
    for _, sgn in ipairs({ -1, 1 }) do
        local arm = G.Arms[sgn]
        for i = 1, #TUBE_LAYERS do
            Ink(skin, arm.upper[i].tone)
            Blob(v, arm.upper[i])
            Ink(skin, arm.fore[i].tone)
            Blob(v, arm.fore[i])
        end
        Ink(skin, -0.24, 140)
        Stroke(v, arm.elbow, 0.12)
        for i = 1, #TUBE_LAYERS do
            for _, f in ipairs(arm.fingers) do
                Ink(skin, f[i].tone)
                Blob(v, f[i])
            end
        end
        Shaded(v, arm.palm, skin, SHADE)
        for i = 1, #TUBE_LAYERS do
            Ink(skin, arm.thumb[i].tone)
            Blob(v, arm.thumb[i])
        end
        Ink(skin, -0.3, 150)
        for _, c in ipairs(arm.creases) do Stroke(v, c, 0.08) end
        Ink(color_black, 0, 70)
        Blob(v, arm.strap, 1, 0.25, 0.35)
        Shaded(v, arm.strap, C.Strap, FLAT)
        Ink(C.Strap, 0.3, 160)
        Dashed(v, arm.stitchA, 0.28, 0.2, 0.06)
        Dashed(v, arm.stitchB, 0.28, 0.2, 0.06)
        Shaded(v, arm.buckle, C.Steel, FLAT)
        Ink(C.Strap, -0.2)
        Blob(v, arm.buckle, 0.55)
        Ink(C.Strap, 0.12)
        Stroke(v, arm.tongue, 0.32)
    end
end

local function DrawTorso(frame, v, skin, breathe)
    local snap = frame.Snapshot
    local edge = Mix(skin, C.SkinEdge, 0.6)
    Shaded(v, G.Neck, skin, SHADE)
    Shaded(v, G.Torso, skin, { { 1, 0, -0.3 }, { 0.975, 0.025, -0.14 }, { 0.95, 0.04, 0 }, { 0.86, 0.07, 0.04 }, { 0.7, 0.1, 0.08 } }, 0, 0, 1, breathe)
    Ink(skin, -0.25, 80)
    Blob(v, G.Notch)
    for _, sgn in ipairs({ -1, 1 }) do
        local d = G.ChestDetail[sgn]
        if not snap.chestOpen then
            Ink(skin, 0.12, 90)
            Blob(v, d.pecLit)
            Ink(skin, -0.28, 120)
            Stroke(v, d.pec, 0.28, 0.08)
            Ink(skin, 0.2, 150)
            Stroke(v, d.clav, 0.2, 0.1)
            Ink(skin, -0.22, 110)
            Stroke(v, d.clavShade, 0.26, 0.08)
            Ink(Mix(skin, C.Lips, 0.55))
            Blob(v, d.areola)
            Ink(Mix(skin, C.Lips, 0.75), -0.1)
            Blob(v, d.nipple)
            Ink(skin, -0.2, 70)
            for _, r in ipairs(d.ribs) do Stroke(v, r, 0.16, 0.05) end
            Ink(skin, -0.18, 90)
            Stroke(v, d.costal, 0.18, 0.06)
        end
        Ink(skin, -0.16, 80)
        for _, a in ipairs(d.abs) do Stroke(v, a, 0.2, 0.06) end
        Ink(skin, -0.22, 100)
        Stroke(v, d.oblique, 0.06, 0.22)
        Ink(edge, 0, sgn > 0 and 70 or 30)
        Stroke(v, d.flank, 0.3, 1.1)
    end
    Ink(skin, -0.16, 90)
    Stroke(v, G.Linea, 0.08, 0.16)
    Ink(skin, -0.45)
    Blob(v, G.Navel)
    Ink(skin, 0.2, 160)
    Stroke(v, G.NavelLip, 0.1)
end

local function DrawDrape(v, alive)
    Ink(color_black, 0, 70)
    Stroke(v, G.DrapeHem, 1.8, 1.8, -0.8, 0)
    Shaded(v, G.Drape, C.Drape, { { 1, 0, -0.25 }, { 0.995, 0.004, 0 } })
    for _, leg in ipairs(G.DrapeLegs) do
        Ink(C.Drape, 0.05, 140)
        Blob(v, leg)
        Ink(C.Drape, 0.1, 110)
        Blob(v, leg, 0.6, -1.2, -0.6)
    end
    for _, fold in ipairs(G.DrapeFolds) do
        Ink(C.Drape, fold[2], 200)
        Stroke(v, fold[1], 0.14, 0.5)
    end
    Ink(C.Drape, -0.3)
    Stroke(v, G.DrapeHem, 0.75)
    Ink(C.DrapeHem, 0.08)
    Stroke(v, G.DrapeHem, 0.35)
    Ink(color_black, 0, 80)
    Blob(v, G.ThighStrap, 1, 0.3, 0.45)
    Shaded(v, G.ThighStrap, C.Strap, FLAT)
    Ink(C.Strap, 0.3, 150)
    for _, s in ipairs(G.ThighStitch) do Dashed(v, s, 0.3, 0.22, 0.06) end
    Shaded(v, G.ThighBuckle, C.Steel, FLAT)
    Ink(C.Strap, -0.2)
    Blob(v, G.ThighBuckle, 0.55)
end

local function Band(v, a, b, ox, oy, k, ky)
    ox, oy, k = ox or 0, oy or 0, k or 1
    ky = ky or k
    local s = v.s
    local bx, by = v.ox - v.x * s, v.oy - v.y * s
    for i = 1, math.min(#a, #b) - 1 do
        local q = { a[i], a[i + 1], b[i + 1], b[i] }
        local area = 0
        for j = 1, 4 do
            local p, r = q[j], q[j % 4 + 1]
            area = area + p[1] * r[2] - r[1] * p[2]
        end
        local rev = area * k * ky < 0
        for j = 1, 4 do
            local p = q[rev and 5 - j or j]
            Put(j, bx + (ox + p[1] * k) * s, by + (oy + p[2] * ky) * s)
        end
        Flush(4)
    end
end

local function Lerped(a, b, f)
    local out = {}
    for i = 1, math.min(#a, #b) do out[i] = { Lerp(f, a[i][1], b[i][1]), Lerp(f, a[i][2], b[i][2]) } end
    return out
end

local HAIRS = { Color(46, 34, 28), Color(26, 24, 24), Color(96, 52, 30), Color(132, 104, 66), Color(88, 84, 80) }
local IRISES = { Color(84, 58, 38), Color(104, 86, 50), Color(70, 104, 138), Color(78, 110, 76), Color(98, 108, 116) }

local FACE_HALF = { { 3.4, 0 }, { 3.6, -2.4 }, { 4.4, -4.1 }, { 6.2, -4.9 }, { 8.6, -5.0 }, { 10.8, -4.5 }, { 12.5, -3.2 }, { 13.6, -1.6 }, { 14.0, 0 } }
G.Face = Bake(Spline(FACE_HALF, 4, true), true)
G.HairBack = Bake(Spline({ { -0.9, 0 }, { -0.6, -2.9 }, { 0.4, -4.9 }, { 2.2, -6.2 }, { 4.6, -6.7 }, { 7.0, -6.5 }, { 9.2, -6.1 }, { 10.7, -5.3 }, { 10.7, 5.3 }, { 9.2, 6.1 }, { 7.0, 6.5 }, { 4.6, 6.7 }, { 2.2, 6.2 }, { 0.4, 4.9 }, { -0.6, 2.9 } }, 3))
G.Fringe = Bake(Spline({ { 2.0, -4.8 }, { 3.5, -4.7 }, { 4.2, -3.4 }, { 4.15, -1.7 }, { 4.45, -0.2 }, { 4.2, 1.5 }, { 4.25, 3.2 }, { 3.5, 4.7 }, { 2.0, 4.8 }, { 1.2, 0 } }, 4))
G.Fringe.cx = 2.4
G.JawShadow = Bake(Spline({ { 12.8, -3.4 }, { 14.2, -2.6 }, { 14.9, 0 }, { 14.2, 2.6 }, { 12.8, 3.4 } }, 3))
G.Strands = {}
for _, sgn in ipairs({ -1, 1 }) do
    for _, c in ipairs({
        { { 1.6, 0.4 }, { 0.6, 2.6 }, { 1.0, 4.6 }, { 2.4, 5.9 } },
        { { 2.6, 0.9 }, { 2.0, 3.4 }, { 3.2, 5.4 }, { 5.0, 6.4 } },
        { { 0.8, 0.2 }, { -0.3, 1.8 }, { -0.3, 3.0 } },
        { { 3.6, 3.8 }, { 5.6, 5.6 }, { 8.2, 6.1 }, { 10.2, 5.4 } },
        { { 3.0, 2.2 }, { 4.2, 4.6 }, { 6.6, 6.0 } },
    }) do
        local pts = {}
        for i, p in ipairs(c) do pts[i] = { p[1], p[2] * sgn } end
        G.Strands[#G.Strands + 1] = Spline(pts, 4, true)
    end
end
do
    local rng = Rng(1717)
    for i = 1, 26 do
        local th = math.rad(rng(95, 265))
        local r0, r1 = rng(0.6, 2.2), rng(4.6, 6.2)
        local curl = rng(-0.7, 0.7)
        local pts = {}
        for j = 0, 3 do
            local f = j / 3
            local r = Lerp(f, r0, r1)
            local a = th + curl * f * f
            pts[#pts + 1] = { 4.6 + math.cos(a) * r, math.sin(a) * r * 1.08 }
        end
        G.Strands[#G.Strands + 1] = Spline(pts, 3, true)
    end
end
G.FringeStrands = {}
for i = -4, 4 do
    local y = i * 1.05
    G.FringeStrands[#G.FringeStrands + 1] = Spline({ { 1.6, y * 0.7 }, { 2.8, y * 0.95 }, { 3.9, y + (i % 2 == 0 and 0.25 or -0.2) } }, 3, true)
end
G.Ears = {}
G.Eyes = {}
G.Brows = {}
for _, sgn in ipairs({ -1, 1 }) do
    G.Ears[sgn] = { outer = Round(8.7, sgn * 5.05, 1.3, 0.7, 0, 16), inner = Spline({ { 8.0, sgn * 5.2 }, { 8.6, sgn * 5.45 }, { 9.3, sgn * 5.2 } }, 3, true) }
    local up = Spline({ { 7.3, sgn * 1.05 }, { 6.88, sgn * 1.7 }, { 6.82, sgn * 2.4 }, { 7.08, sgn * 3.0 }, { 7.42, sgn * 3.18 } }, 3, true)
    local low = Spline({ { 7.3, sgn * 1.05 }, { 7.62, sgn * 1.35 }, { 7.84, sgn * 1.95 }, { 7.76, sgn * 2.65 }, { 7.42, sgn * 3.18 } }, 3, true)
    local almond = {}
    for i = 1, #up do almond[#almond + 1] = { up[i][1], up[i][2] } end
    for i = #low - 1, 2, -1 do almond[#almond + 1] = { low[i][1], low[i][2] } end
    local lashes = {}
    for i = 3, #up - 1, 2 do
        local p = up[i]
        lashes[#lashes + 1] = { { p[1], p[2] }, { p[1] - 0.32, p[2] + sgn * (0.06 + (i / #up) * 0.18) } }
    end
    G.Eyes[sgn] = {
        up = up,
        low = low,
        almond = Bake(almond),
        socket = Round(7.25, sgn * 2.15, 1.35, 1.75, 0, 18),
        crease = Spline({ { 6.85, sgn * 1.15 }, { 6.42, sgn * 1.9 }, { 6.45, sgn * 2.7 }, { 6.9, sgn * 3.3 } }, 3, true),
        lashes = lashes,
        cx = 7.35, cy = sgn * 2.12,
        trails = {
            Spline({ { 7.5, sgn * 3.0 }, { 8.1, sgn * 3.9 }, { 8.6, sgn * 4.7 }, { 9.0, sgn * 5.5 } }, 4, true),
            Spline({ { 7.85, sgn * 2.2 }, { 8.9, sgn * 3.0 }, { 9.9, sgn * 4.1 }, { 10.4, sgn * 5.0 } }, 4, true),
        },
    }
    G.Brows[sgn] = {
        Spline({ { 6.2, sgn * 0.95 }, { 5.78, sgn * 1.9 }, { 5.82, sgn * 2.9 }, { 6.25, sgn * 3.6 } }, 4, true),
        Spline({ { 6.05, sgn * 1.2 }, { 5.9, sgn * 2.2 }, { 6.05, sgn * 3.2 } }, 4, true),
    }
end
G.Iris = Round(0, 0, 0.42, 0.42, 0, 16)
G.Pupil = Round(0, 0, 0.17, 0.17, 0, 10)
G.Glint = Round(-0.13, -0.12, 0.08, 0.08, 0, 8)
G.NoseTip = Round(9.85, 0, 0.72, 0.92, 0, 16)
G.Alae = { [-1] = Round(10.0, -0.85, 0.42, 0.4, 0, 12), [1] = Round(10.0, 0.85, 0.42, 0.4, 0, 12) }
G.Nostrils = { [-1] = Round(10.3, -0.42, 0.22, 0.13, -25, 10), [1] = Round(10.3, 0.42, 0.22, 0.13, 25, 10) }
G.NoseShade = Spline({ { 7.5, 0.7 }, { 8.6, 0.85 }, { 9.4, 1.05 } }, 3, true)
G.NoseLit = Spline({ { 7.4, -0.15 }, { 8.6, -0.18 }, { 9.5, -0.2 } }, 3, true)
local tape = {}
for _, p in ipairs({ { 11.05, -2.55 }, { 11.05, 2.45 }, { 11.4, 2.66 }, { 11.72, 2.48 }, { 12.05, 2.72 }, { 12.4, 2.52 }, { 12.75, 2.62 }, { 12.75, -2.52 }, { 12.4, -2.7 }, { 12.05, -2.5 }, { 11.72, -2.7 }, { 11.4, -2.5 } }) do tape[#tape + 1] = { p[1], p[2] } end
G.Tape = Bake(tape)
G.TapeCreases = {
    { { 11.25, -1.7 }, { 12.55, -1.5 } },
    { { 11.3, 0.9 }, { 12.5, 1.3 } },
    { { 11.2, 2.0 }, { 11.9, 2.15 } },
}
G.TapeLips = Spline({ { 11.95, -1.7 }, { 12.05, 0 }, { 11.95, 1.7 } }, 4, true)
G.Cheek = Spline({ { 6.0, 4.55 }, { 9.0, 4.7 }, { 11.6, 3.9 }, { 13.2, 2.3 } }, 4, true)
G.Sweat = { { 5.1, -2.6 }, { 4.9, 1.4 }, { 5.5, 3.1 }, { 9.2, -3.6 }, { 21.6, -3.2 }, { 22.8, 2.4 }, { 30.4, -6.8 }, { 38.6, 4.4 } }
G.Bead = Round(0, 0, 0.17, 0.15, 0, 8)

local function HeadLook(frame)
    local name = tostring(frame.Snapshot.name or "body")
    if frame.LookSeed ~= name then
        local crc = tonumber(util.CRC(name)) or 7
        frame.LookSeed = name
        frame.HairCol = HAIRS[crc % #HAIRS + 1]
        frame.IrisCol = IRISES[math.floor(crc / 7) % #IRISES + 1]
    end
    return frame.HairCol, frame.IrisCol
end

local function DrawEye(frame, v, sgn, skin, state, decay)
    local e = G.Eyes[sgn]
    local snap = frame.Snapshot
    local _, iris = HeadLook(frame)
    Ink(skin, -0.22, 90)
    Blob(v, e.socket)
    if state == "taken" or state == "ruined" then
        Ink(Mix(skin, C.Lips, 0.5), -0.25, 170)
        Blob(v, e.almond, 1.3)
        Ink(C.CavityDeep)
        Blob(v, e.almond, 1.04)
        Ink(C.Cavity, 0.05)
        Blob(v, e.almond, 0.62, -0.08, -0.1 * sgn)
        if state == "ruined" then
            Ink(C.Ruined, -0.1)
            Blob(v, e.almond, 0.55, 0.05, 0)
            Ink(C.Ruined, 0.2, 160)
            Blob(v, e.almond, 0.22, -0.1, -0.15)
        end
        Ink(C.Blood, 0, 230)
        for _, t in ipairs(e.trails) do Stroke(v, t, 0.34, 0.1) end
        Ink(C.BloodDark, 0, 200)
        for _, t in ipairs(e.trails) do Stroke(v, t, 0.14, 0.04) end
        return
    end
    local now = RealTime()
    local close = 0
    if snap.phase == "alive" then
        local seed = sgn > 0 and 0 or 0.02
        if (now + seed) % 3.7 < 0.14 then close = 1 end
        if frame.Hurt and now - frame.Hurt < 0.45 then close = 1 end
    else
        close = 0.5 + decay * 0.2
    end
    local rotten = state == "rotten"
    Ink(rotten and Mix(C.Sclera, C.Rot, 0.5) or C.Sclera, -0.12)
    Blob(v, e.almond)
    Ink(rotten and Mix(C.Sclera, C.Rot, 0.5) or C.Sclera, 0.05)
    Blob(v, e.almond, 0.62, -0.06, -0.12 * sgn)
    local gx, gy = 0, 0
    if snap.phase == "alive" then
        local rng = Rng(math.floor(now / 1.6) * 31 + 5)
        gx, gy = rng(-0.08, 0.1), rng(-0.24, 0.24)
    end
    local col = iris
    if snap.phase ~= "alive" then col = Mix(iris, Color(176, 186, 190), 0.45 + decay * 0.4) end
    Ink(col, -0.35)
    Blob(v, G.Iris, 1, 0, 0, e.cx + gx, e.cy + gy)
    Ink(col, 0)
    Blob(v, G.Iris, 0.78, 0, 0, e.cx + gx, e.cy + gy)
    Ink(col, 0.22)
    Blob(v, G.Iris, 0.42, 0.12, 0.1, e.cx + gx, e.cy + gy)
    if snap.phase == "alive" then
        Ink(color_black)
        Blob(v, G.Pupil, 1, 0, 0, e.cx + gx, e.cy + gy)
        Ink(color_white, 0, 230)
        Blob(v, G.Glint, 1, 0, 0, e.cx + gx, e.cy + gy)
    else
        Ink(Color(96, 104, 112), 0, 200)
        Blob(v, G.Pupil, 1.1, 0, 0, e.cx + gx, e.cy + gy)
    end
    if close > 0 then
        local lid = Lerped(e.up, e.low, close)
        Ink(skin, -0.06)
        Band(v, e.up, lid)
        Ink(skin, -0.4, 220)
        Stroke(v, lid, 0.14, 0.1)
    end
    Ink(Mix(C.Hair, skin, 0.2), -0.2)
    Stroke(v, close > 0 and Lerped(e.up, e.low, close) or e.up, 0.2, 0.12)
    if close < 1 then
        for _, l in ipairs(e.lashes) do Stroke(v, l, 0.08, 0.04) end
    end
    Ink(skin, -0.3, 80)
    Stroke(v, e.low, 0.06, 0.1)
    Ink(skin, -0.25, 110)
    Stroke(v, e.crease, 0.05, 0.1)
end

local function DrawHead(frame, v, skin, decay)
    local snap = frame.Snapshot
    local hair = HeadLook(frame)
    local organs = snap.organs or {}
    local sg = frame.Stage
    local eyes = organs.eyes or "intact"
    if sg and sg.kind == "extract" and sg.organ == "eyes" then eyes = "taken" end
    Shaded(v, G.HairBack, hair, { { 1, 0, -0.4 }, { 0.94, 0.03, -0.15 }, { 0.82, 0.08, 0 } })
    for i, s in ipairs(G.Strands) do
        Ink(hair, i % 2 == 0 and 0.16 or -0.3, 200)
        Stroke(v, s, 0.24, 0.06)
    end
    Ink(color_black, 0, 55)
    Blob(v, G.JawShadow)
    for _, sgn in ipairs({ -1, 1 }) do
        Shaded(v, G.Ears[sgn].outer, skin, SHADE)
        Ink(skin, -0.32, 170)
        Stroke(v, G.Ears[sgn].inner, 0.16, 0.08)
    end
    Shaded(v, G.Face, skin, { { 1, 0, -0.24 }, { 0.95, 0.03, -0.09 }, { 0.89, 0.06, -0.02 }, { 0.76, 0.1, 0.02 }, { 0.54, 0.14, 0.045 } })
    Ink(skin, -0.18, 70)
    Stroke(v, G.Cheek, 0.2, 1.0)
    for _, sgn in ipairs({ -1, 1 }) do DrawEye(frame, v, sgn, skin, eyes, decay) end
    Ink(skin, -0.2, 120)
    Stroke(v, G.NoseShade, 0.42, 0.2)
    Ink(skin, 0.18, 110)
    Stroke(v, G.NoseLit, 0.12, 0.22)
    for _, sgn in ipairs({ -1, 1 }) do
        Ink(skin, -0.16)
        Blob(v, G.Alae[sgn])
    end
    Shaded(v, G.NoseTip, skin, { { 1, 0, -0.08 }, { 0.8, 0.1, 0.02 }, { 0.38, 0.2, 0.14 } })
    for _, sgn in ipairs({ -1, 1 }) do
        Ink(skin, -0.62)
        Blob(v, G.Nostrils[sgn])
    end
    local tape = Color(150, 152, 148)
    Ink(color_black, 0, 70)
    Blob(v, G.Tape, 1, 0.12, 0.2)
    Shaded(v, G.Tape, tape, FLAT)
    Ink(tape, -0.14, 160)
    Stroke(v, G.TapeLips, 0.5, 0.5)
    Ink(tape, 0.22, 150)
    for _, c in ipairs(G.TapeCreases) do Stroke(v, c, 0.07) end
    Shaded(v, G.Fringe, hair, { { 1, 0, -0.3 }, { 0.86, 0.06, -0.08 }, { 0.6, 0.14, 0.02 } })
    for i, s in ipairs(G.FringeStrands) do
        Ink(hair, i % 2 == 0 and 0.14 or -0.28, 200)
        Stroke(v, s, 0.2, 0.06)
    end
    Ink(hair, 0.18, 150)
    for _, sgn in ipairs({ -1, 1 }) do
        for _, b in ipairs(G.Brows[sgn]) do Stroke(v, b, 0.42, 0.12) end
    end
    Ink(hair, -0.2, 220)
    for _, sgn in ipairs({ -1, 1 }) do Stroke(v, G.Brows[sgn][1], 0.3, 0.08) end
end

local FAT = Color(222, 186, 104)
local MUSCLE = Color(152, 36, 40)
local MARKER = Color(112, 64, 168)

local function Rotated(list, rot)
    local r = math.rad(rot)
    local cr, sr = math.cos(r), math.sin(r)
    local out = {}
    for i, p in ipairs(list) do out[i] = { p[1] * cr - p[2] * sr, p[1] * sr + p[2] * cr } end
    return out
end

local function Opening(lens, retract)
    local o = { lens = lens, lobes = {}, retract = {} }
    local cx, cy = lens.cx, lens.cy
    for i = 1, #lens, 2 do
        local p = lens[i]
        o.lobes[#o.lobes + 1] = { cx + (p[1] - cx) * 0.92, cy + (p[2] - cy) * 0.92 }
    end
    if retract then
        for _, side in ipairs({ 8, 24 }) do
            local p = lens[side]
            local dx, dy = p[1] - cx, p[2] - cy
            local d = math.sqrt(dx * dx + dy * dy)
            local nx, ny = dx / d, dy / d
            local ang = math.deg(math.atan2(ny, nx)) + 90
            o.retract[#o.retract + 1] = {
                blade = RRect(-1.0, -0.22, 1.0, 0.22, 0.1, ang, p[1] - nx * 0.25, p[2] - ny * 0.25),
                handle = { { p[1], p[2] }, { p[1] + nx * 3.2, p[2] + ny * 3.2 } },
                ring = Round(p[1] + nx * 3.6, p[2] + ny * 3.6, 0.5, 0.5, 0, 12),
            }
        end
    end
    return o
end

G.Lobule = Round(0, 0, 0.32, 0.26, 0, 8)
G.Unit = Round(0, 0, 1, 1, 0, 10)
G.Open = {
    lkidney = Opening(Lens(4.2, 2.5, 0.75, -12, 43.5, -5.4), true),
    rkidney = Opening(Lens(4.2, 2.5, 0.75, 12, 44.5, 5.4), true),
    liver = Opening(Lens(6.6, 5.6, 0.42, 25, 36.0, 3.4), true),
    chest = Opening(Lens(9.8, 9.4, 0.3, 0, 26.6, 0), false),
}
G.Sternum = {}
for _, sgn in ipairs({ -1, 1 }) do
    local pts = {}
    for x = 18.2, 34.6, 0.8 do
        local t = (x - 26.6) / 9.8
        pts[#pts + 1] = { x, sgn * (9.4 * (1 - math.abs(t) ^ 2.2) ^ 0.3 - 0.35) }
    end
    G.Sternum[sgn] = pts
end
G.Spreader = {
    rack = RRect(-0.38, -11.6, 0.38, 11.6, 0.15, 0, 15.9, 0),
    arms = {},
    crank = { { 15.9, -11.6 }, { 14.4, -13.0 } },
    knob = Round(14.2, -13.2, 0.55, 0.55, 0, 12),
}
for _, sgn in ipairs({ -1, 1 }) do
    G.Spreader.arms[sgn] = {
        bar = RRect(-1.6, -0.32, 1.6, 0.32, 0.12, 0, 17.4, sgn * 8.7),
        blade = RRect(-1.8, -0.26, 1.8, 0.26, 0.12, 0, 20.2, sgn * 8.15),
    }
end
G.Teeth = {}
for y = -10.8, 10.8, 0.9 do G.Teeth[#G.Teeth + 1] = { { 15.55, y }, { 16.25, y } } end

local KIDNEY = Rotated(Spline({ { -2.8, 0 }, { -2.5, -1.2 }, { -1.4, -1.75 }, { 0, -1.85 }, { 1.4, -1.75 }, { 2.5, -1.2 }, { 2.85, 0 }, { 2.4, 1.25 }, { 1.3, 1.6 }, { 0.5, 1.1 }, { 0, 0.85 }, { -0.5, 1.1 }, { -1.3, 1.6 }, { -2.4, 1.25 } }, 3), -12)
G.Organ = {
    kidney = {
        body = Bake(KIDNEY),
        adrenal = Bake(Rotated(Spline({ { -3.5, -0.4 }, { -2.6, -1.4 }, { -2.1, -0.2 }, { -2.6, 0.8 } }, 3), -12)),
        sheen = Rotated(Spline({ { -1.9, -1.32 }, { 0, -1.55 }, { 1.9, -1.32 } }, 4, true), -12),
        artery = Rotated(Spline({ { 0.2, 0.9 }, { 0.45, 1.5 }, { 0.55, 2.0 } }, 3, true), -12),
        vein = Rotated(Spline({ { -0.4, 0.95 }, { -0.5, 1.5 }, { -0.4, 2.05 } }, 3, true), -12),
        ureter = Rotated(Spline({ { 0.3, 1.0 }, { 1.1, 1.45 }, { 2.0, 1.55 } }, 3, true), -12),
        stumps = { Round(0.45, 1.05, 0.3, 0.3), Round(-0.35, 1.08, 0.34, 0.34) },
    },
    liver = {
        body = Bake(Spline({ { -4.2, -1.0 }, { -3.6, -3.6 }, { -2.6, -5.6 }, { -1.0, -5.0 }, { 0.9, -3.7 }, { 3.0, -2.6 }, { 4.6, -0.6 }, { 4.8, 1.9 }, { 3.6, 3.8 }, { 1.2, 4.4 }, { -1.6, 3.9 }, { -3.7, 2.2 } }, 3)),
        falciform = Spline({ { -4.0, -1.5 }, { -2.0, -2.1 }, { 0.4, -2.7 } }, 4, true),
        gall = Round(3.8, 2.7, 1.1, 0.6, 35, 14),
        sheens = { Spline({ { -2.6, -3.8 }, { -1.0, -3.7 }, { 0.6, -2.8 } }, 4, true), Spline({ { 0.6, -1.5 }, { 2.6, -1.2 }, { 3.8, 0.2 } }, 4, true) },
        stumps = { Round(-1.2, 2.2, 0.42, 0.42), Round(-0.2, 2.6, 0.32, 0.32) },
    },
    lungs = {
        left = Bake(Spline({ { -6.6, -4.2 }, { -5.4, -6.8 }, { -2.4, -8.4 }, { 1.4, -8.6 }, { 4.6, -7.6 }, { 6.6, -5.4 }, { 6.4, -3.2 }, { 4.6, -2.4 }, { 3.0, -2.9 }, { 1.4, -2.0 }, { -1.6, -1.4 }, { -4.6, -1.6 } }, 3)),
        right = Bake(Spline({ { -6.6, 4.2 }, { -5.4, 6.8 }, { -2.4, 8.4 }, { 1.4, 8.6 }, { 4.6, 7.6 }, { 6.6, 5.6 }, { 6.2, 3.0 }, { 4.0, 1.6 }, { 0.6, 1.3 }, { -2.6, 1.3 }, { -5.2, 2.0 } }, 3)),
        fissures = {
            Spline({ { -3.6, -8.3 }, { 0.4, -6.0 }, { 3.4, -4.2 }, { 5.6, -3.0 } }, 4, true),
            Spline({ { -3.4, 8.3 }, { 0.6, 6.0 }, { 3.6, 4.0 }, { 5.4, 2.6 } }, 4, true),
            Spline({ { -0.4, 8.5 }, { 0.2, 7.4 }, { 0.9, 6.4 } }, 3, true),
        },
        trachea = Spline({ { -9.4, 0 }, { -7.6, 0 }, { -6.6, -0.9 } }, 3, true),
        bronchus = Spline({ { -7.6, 0 }, { -6.6, 0.9 } }, 2, true),
        spots = {},
    },
    heart = {
        body = Bake(Spline({ { -3.0, 1.2 }, { -3.2, -0.6 }, { -2.4, -2.2 }, { -0.8, -2.9 }, { 1.0, -2.7 }, { 2.6, -2.0 }, { 3.4, -1.5 }, { 2.6, -0.4 }, { 1.4, 0.9 }, { -0.2, 2.0 }, { -1.8, 2.3 } }, 3)),
        auricle = Round(-2.3, -2.0, 0.95, 0.6, -30, 12),
        aorta = Spline({ { -2.0, 0.6 }, { -3.6, 0.4 }, { -4.6, -0.6 }, { -4.3, -2.0 } }, 4, true),
        pulmonary = Spline({ { -1.8, -1.2 }, { -3.2, -1.6 }, { -3.9, -2.6 } }, 4, true),
        svc = Spline({ { -2.4, 1.7 }, { -4.6, 1.9 } }, 2, true),
        groove = Spline({ { -1.6, -0.8 }, { 0.4, -1.2 }, { 2.0, -1.5 }, { 3.0, -1.5 } }, 4, true),
        branch = Spline({ { -2.2, 0.6 }, { -0.6, 1.4 }, { 1.2, 0.8 } }, 4, true),
        sheen = Spline({ { -2.0, -1.5 }, { -0.6, -2.2 }, { 1.0, -2.1 } }, 4, true),
        stumps = { Round(-2.4, 0.4, 0.55, 0.55), Round(-2.1, -1.3, 0.48, 0.48), Round(-2.5, 1.7, 0.42, 0.42) },
    },
    eye = Round(0, 0, 0.62, 0.62, 0, 16),
    nerve = Spline({ { 0.4, 0 }, { 1.0, 0.2 }, { 1.6, 0.1 } }, 3, true),
}
do
    local rng = Rng(4242)
    for i = 1, 22 do
        local side = i % 2 == 0 and 1 or -1
        G.Organ.lungs.spots[i] = { rng(-5.4, 5.0), side * rng(2.4, 7.6), rng(0.12, 0.34) }
    end
end
G.Mark = {}
for key, list in pairs({
    lkidney = { { G.Organ.kidney.body, 43.5, -5.2, 1 } },
    rkidney = { { G.Organ.kidney.body, 44.5, 5.2, -1 } },
    liver = { { G.Organ.liver.body, 36.2, 4.0, 1 } },
    lungs = { { G.Organ.lungs.left, 25.5, 0, 1 }, { G.Organ.lungs.right, 25.5, 0, 1 } },
    heart = { { G.Organ.heart.body, 28.5, -1.6, 1 } },
}) do
    local out = {}
    for _, e in ipairs(list) do
        local pts = {}
        for i, p in ipairs(e[1]) do pts[i] = { e[2] + p[1], e[3] + p[2] * e[4] } end
        pts[#pts + 1] = pts[1]
        out[#out + 1] = pts
    end
    G.Mark[key] = out
end

local function OrganColor(key, mode)
    if mode == "ruined" then return C.Ruined end
    if mode == "rotten" then return C.Rotten end
    return MO.Organs[key].color
end

local function Spoil(v, sh, mode, ox, oy, k, ky)
    if mode == "ruined" then
        Ink(C.CavityDeep, 0, 200)
        Blob(v, sh, 0.35, 0.3 * sh.size, -0.1 * sh.size, ox, oy, k, ky)
        Ink(C.Blood, -0.2, 220)
        Blob(v, sh, 0.18, -0.4 * sh.size, 0.2 * sh.size, ox, oy, k, ky)
    elseif mode == "rotten" then
        Ink(Color(60, 70, 40), 0, 170)
        Blob(v, sh, 0.4, 0.25 * sh.size, 0.15 * sh.size, ox, oy, k, ky)
        Ink(Color(190, 196, 150), 0, 90)
        Blob(v, sh, 0.12, -0.3 * sh.size, -0.25 * sh.size, ox, oy, k, ky)
    end
end

local function DrawOrgan(v, key, mode, ox, oy, k, bare, pulse)
    local col = OrganColor(key, mode)
    local fresh = mode == "open"
    local ky = key == "rkidney" and -k or k
    local o = G.Organ
    if key == "lkidney" or key == "rkidney" then
        local kd = o.kidney
        if fresh and not bare then
            Ink(C.Artery, -0.1)
            Stroke(v, kd.artery, 0.62, 0.5, ox, oy, k, ky)
            Ink(C.Vein, -0.05)
            Stroke(v, kd.vein, 0.78, 0.66, ox, oy, k, ky)
            Ink(Color(226, 214, 168))
            Stroke(v, kd.ureter, 0.36, 0.3, ox, oy, k, ky)
        end
        Shaded(v, kd.adrenal, fresh and Color(214, 156, 72) or col, SHADE, ox, oy, k, ky)
        Shaded(v, kd.body, col, SHADE, ox, oy, k, ky)
        Ink(color_white, 0, fresh and 70 or 25)
        Stroke(v, kd.sheen, 0.05, 0.22, ox, oy, k, ky)
        if bare == "carry" and fresh then
            Ink(C.Artery, -0.2)
            Blob(v, kd.stumps[1], 1, 0, 0, ox, oy, k, ky)
            Ink(C.Vein, -0.2)
            Blob(v, kd.stumps[2], 1, 0, 0, ox, oy, k, ky)
        end
        Spoil(v, kd.body, mode, ox, oy, k, ky)
    elseif key == "liver" then
        local lv = o.liver
        Shaded(v, lv.body, col, SHADE, ox, oy, k, ky)
        Ink(col, 0.3, 140)
        Stroke(v, lv.falciform, 0.14, 0.05, ox, oy, k, ky)
        Shaded(v, lv.gall, fresh and Color(120, 146, 66) or col, SHADE, ox, oy, k, ky)
        Ink(color_white, 0, fresh and 60 or 20)
        for _, s in ipairs(lv.sheens) do Stroke(v, s, 0.06, 0.24, ox, oy, k, ky) end
        if bare == "carry" and fresh then
            Ink(C.Vein, -0.2)
            Blob(v, lv.stumps[1], 1, 0, 0, ox, oy, k, ky)
            Ink(C.Artery, -0.2)
            Blob(v, lv.stumps[2], 1, 0, 0, ox, oy, k, ky)
        end
        Spoil(v, lv.body, mode, ox, oy, k, ky)
    elseif key == "lungs" then
        local lu = o.lungs
        if fresh then
            Ink(Color(214, 200, 184))
            Stroke(v, lu.trachea, 1.3, 1.1, ox, oy, k, ky)
            Stroke(v, lu.bronchus, 1.0, 0.9, ox, oy, k, ky)
        end
        for _, sh in ipairs({ lu.left, lu.right }) do
            Shaded(v, sh, col, SHADE, ox, oy, k * (pulse or 1), ky * (pulse or 1))
            Spoil(v, sh, mode, ox, oy, k, ky)
        end
        Ink(Mix(col, color_black, 0.3), 0, 170)
        for _, f in ipairs(lu.fissures) do Stroke(v, f, 0.16, 0.08, ox, oy, k, ky) end
        Ink(Color(80, 70, 76), 0, 70)
        for _, s in ipairs(lu.spots) do Blob(v, G.Unit, 1, 0, 0, ox + s[1] * k, oy + s[2] * ky, s[3] * k, s[3] * ky) end
    elseif key == "heart" then
        local h = o.heart
        local kp = k * (pulse or 1)
        if fresh and not bare then
            Ink(C.Vein, -0.1)
            Stroke(v, h.svc, 0.9, 0.85, ox, oy, k, ky)
            Ink(Color(110, 96, 170))
            Stroke(v, h.pulmonary, 1.0, 0.9, ox, oy, k, ky)
            Ink(C.Artery, -0.05)
            Stroke(v, h.aorta, 1.15, 0.95, ox, oy, k, ky)
            Ink(C.Artery, 0.25, 160)
            Stroke(v, h.aorta, 0.3, 0.2, ox - 0.12 * k, oy - 0.18 * k, k, ky)
        end
        Shaded(v, h.auricle, col, SHADE, ox, oy, kp, kp)
        Shaded(v, h.body, col, SHADE, ox, oy, kp, kp)
        Ink(fresh and Color(232, 206, 120) or col, 0, 170)
        Stroke(v, h.groove, 0.5, 0.3, ox, oy, kp, kp)
        Stroke(v, h.branch, 0.4, 0.2, ox, oy, kp, kp)
        Ink(fresh and Color(196, 40, 50) or Mix(col, color_black, 0.3))
        Stroke(v, h.groove, 0.15, 0.08, ox, oy, kp, kp)
        Stroke(v, h.branch, 0.12, 0.06, ox, oy, kp, kp)
        Ink(color_white, 0, fresh and 70 or 20)
        Stroke(v, h.sheen, 0.05, 0.2, ox, oy, kp, kp)
        if bare == "carry" and fresh then
            Ink(C.Artery, -0.25)
            Blob(v, h.stumps[1], 1, 0, 0, ox, oy, k, ky)
            Ink(Color(110, 96, 170), -0.2)
            Blob(v, h.stumps[2], 1, 0, 0, ox, oy, k, ky)
            Ink(C.Vein, -0.2)
            Blob(v, h.stumps[3], 1, 0, 0, ox, oy, k, ky)
        end
        Spoil(v, h.body, mode, ox, oy, kp, kp)
    end
end

local function DrawCarriedEyes(v, x, y, k, iris)
    for _, off in ipairs({ -0.66, 0.66 }) do
        local ey = y + off * k
        Ink(Color(226, 210, 176))
        Stroke(v, G.Organ.nerve, 0.32, 0.18, x, ey, k, k)
        Shaded(v, G.Organ.eye, C.Sclera, SHADE, x, ey, k, k)
        Ink(C.Artery, 0, 120)
        Stroke(v, { { 0.55, -0.2 }, { 0.3, -0.12 }, { 0.2, 0.05 } }, 0.05, 0.02, x, ey, k, k)
        Ink(iris, -0.3)
        Blob(v, G.Iris, 0.68, 0, 0, x - 0.2 * k, ey, k, k)
        Ink(color_black)
        Blob(v, G.Pupil, 0.75, 0, 0, x - 0.2 * k, ey, k, k)
        Ink(color_white, 0, 200)
        Blob(v, G.Glint, 0.8, 0, 0, x - 0.2 * k, ey, k, k)
    end
end

local function DrawOpening(v, key, skin, taken)
    local o = G.Open[key]
    local lens = o.lens
    local size = lens.size
    Ink(skin, -0.38)
    Blob(v, lens, 1.12, 0.1, 0.16)
    Ink(Mix(skin, C.Lips, 0.6), -0.18)
    Blob(v, lens, 1.05)
    Ink(FAT, -0.05)
    Blob(v, lens, 0.97)
    Ink(FAT, 0.12)
    for _, p in ipairs(o.lobes) do Blob(v, G.Lobule, 1, 0, 0, p[1], p[2], size / 4) end
    Ink(MUSCLE)
    Blob(v, lens, 0.86)
    Ink(MUSCLE, 0.12, 160)
    Blob(v, lens, 0.82, -LX * 0.05 * size, -LY * 0.05 * size)
    Ink(C.Cavity)
    Blob(v, lens, 0.76)
    Ink(C.CavityDeep)
    Blob(v, lens, 0.62, LX * 0.06 * size, LY * 0.06 * size)
    if taken then
        Ink(C.BloodDark, -0.2, 230)
        Blob(v, lens, 0.5, 0.05 * size, 0.08 * size)
        Ink(color_white, 0, 50)
        Blob(v, lens, 0.1, -0.12 * size, -0.05 * size)
    end
end

local function DrawRetractors(v, key)
    for _, r in ipairs(G.Open[key].retract) do
        Ink(color_black, 0, 70)
        Stroke(v, r.handle, 0.5, 0.5, 0.2, 0.3)
        Ink(C.Steel, -0.25)
        Stroke(v, r.handle, 0.42)
        Ink(C.Steel, 0.2)
        Stroke(v, r.handle, 0.14, 0.14, -0.06, -0.08)
        Shaded(v, r.blade, C.Steel, FLAT)
        Shaded(v, r.ring, C.Steel, FLAT)
        Ink(C.SteelDark, -0.2)
        Blob(v, r.ring, 0.5)
    end
end

local function DrawChestOpen(frame, v, skin)
    DrawOpening(v, "chest", skin, false)
    Ink(C.CavityDeep, -0.3)
    Blob(v, G.Open.chest.lens, 0.55, LX * 0.5, LY * 0.5)
    for _, sgn in ipairs({ -1, 1 }) do
        Ink(C.BoneEdge, -0.1)
        Stroke(v, G.Sternum[sgn], 0.7)
        Ink(C.Bone, -0.04)
        Stroke(v, G.Sternum[sgn], 0.36, 0.36, -0.04, -0.08)
    end
end

local function DrawSpreader(v)
    local sp = G.Spreader
    Ink(color_black, 0, 80)
    Blob(v, sp.rack, 1, 0.3, 0.45)
    Shaded(v, sp.rack, C.Steel, FLAT)
    Ink(C.SteelDark, -0.1)
    for _, t in ipairs(G.Teeth) do Stroke(v, t, 0.18) end
    for _, sgn in ipairs({ -1, 1 }) do
        local a = sp.arms[sgn]
        Ink(color_black, 0, 70)
        Blob(v, a.bar, 1, 0.25, 0.4)
        Shaded(v, a.bar, C.Steel, FLAT)
        Shaded(v, a.blade, C.Steel, FLAT)
    end
    Ink(C.Steel, -0.2)
    Stroke(v, sp.crank, 0.36)
    Shaded(v, sp.knob, C.Strap, SHADE)
end

local function DrawMarkings(frame, v, skin)
    if frame.Stage then return end
    local snap = frame.Snapshot
    local organs = snap.organs or {}
    local hover = frame.HoverOrgan
    for _, key in ipairs({ "lungs", "heart", "liver", "lkidney", "rkidney" }) do
        if (organs[key] or "intact") ~= "taken" and not Opened(snap, key) then
            local avail = Available(frame, key)
            if hover == key and avail then
                for _, pts in ipairs(G.Mark[key]) do
                    Ink(MO.Organs[key].color, 0, 60)
                    Blob(v, Bake(pts))
                    Ink(color_white, 0, 220)
                    Stroke(v, pts, 0.14)
                end
            else
                Ink(avail and MARKER or Mix(skin, C.SkinEdge, 0.5), 0, avail and 190 or 110)
                for _, pts in ipairs(G.Mark[key]) do Dashed(v, pts, 0.7, 0.45, 0.12) end
            end
        end
    end
    if hover == "eyes" and Available(frame, "eyes") then
        Ink(color_white, 0, 220)
        for _, sgn in ipairs({ -1, 1 }) do
            local pts = {}
            for i, p in ipairs(G.Eyes[sgn].almond) do pts[i] = { p[1], p[2] } end
            pts[#pts + 1] = pts[1]
            Stroke(v, pts, 0.12)
        end
    end
end

local LIVOR = Color(118, 70, 112)
G.Livor = {}
for i, p in ipairs(G.Torso) do G.Livor[i] = { p[1], p[2] } end
G.Livor[#G.Livor + 1] = G.Livor[1]
G.Veins = {}
do
    local rng = Rng(9191)
    for i = 1, 10 do
        local x, y = rng(20, 54), rng(-8.5, 8.5)
        local pts = { { x, y } }
        for _ = 1, 4 do
            x, y = x + rng(-2.4, 2.4), math.Clamp(y + rng(-1.8, 1.8), -9, 9)
            pts[#pts + 1] = { x, y }
        end
        G.Veins[i] = Spline(pts, 3, true)
    end
end

local function DrawFlies(v, decay)
    local n = math.min(6, math.floor((decay - 0.45) * 12))
    if n <= 0 then return end
    local now = RealTime()
    for i = 1, n do
        local bx, by = 20 + (i * 37) % 34, (i * 53) % 17 - 8.5
        local a = now * (1.6 + i * 0.37) + i
        local x, y = bx + math.cos(a) * 1.4 + math.sin(a * 2.3) * 0.5, by + math.sin(a * 1.3) * 1.1
        Ink(color_white, 0, 70)
        Blob(v, G.Unit, 1, 0, 0, x - 0.1, y - 0.17, 0.17, 0.1)
        Blob(v, G.Unit, 1, 0, 0, x - 0.1, y + 0.17, 0.17, 0.1)
        Ink(Color(20, 22, 18))
        Blob(v, G.Unit, 1, 0, 0, x, y, 0.2, 0.13)
    end
end

local function OrganMode(state)
    if state == "ruined" or state == "rotten" then return state end
    return "open"
end

local function DrawBody(frame, v, w, h)
    local snap = frame.Snapshot
    local sg = frame.Stage
    local skin = SkinColor(snap)
    local decay = DecayFrac(snap)
    local alive = snap.phase == "alive"
    local now = RealTime()
    local breathe = alive and 1 + 0.012 * math.sin(now * 1.9) or 1
    DrawTable(v, w, h)
    DrawPools(frame, v)
    DrawArms(v, skin)
    DrawTorso(frame, v, skin, breathe)
    if not alive then
        Ink(LIVOR, 0, 40 + 110 * decay)
        Stroke(v, G.Livor, 0.9)
        Ink(Color(70, 84, 64), 0, 150 * math.Clamp((decay - 0.25) / 0.6, 0, 1))
        for _, vein in ipairs(G.Veins) do Stroke(v, vein, 0.14, 0.04) end
    end
    DrawHead(frame, v, skin, decay)
    DrawDrape(v)
    DrawMarkings(frame, v, skin)
    local organs = snap.organs or {}
    local carrying = sg and sg.kind == "extract" and sg.organ
    local bare = sg and sg.kind == "sever" and sg.organ
    local hover = frame.HoverOrgan
    for _, key in ipairs({ "liver", "lkidney", "rkidney" }) do
        local state = organs[key] or "intact"
        if Opened(snap, key) or state == "taken" or state == "ruined" or carrying == key then
            local empty = state == "taken" or carrying == key
            DrawOpening(v, key, skin, empty)
            if not empty then
                local a = MO.Anatomy[key]
                DrawOrgan(v, key, OrganMode(state), a.x, a.y, 1, bare == key and "sever")
                if hover == key and Available(frame, key) then
                    Ink(color_white, 0, 220)
                    for _, pts in ipairs(G.Mark[key]) do Stroke(v, pts, 0.14) end
                end
            end
            if state == "intact" or (sg and sg.organ == key) then DrawRetractors(v, key) end
        end
    end
    if snap.chestOpen then
        DrawChestOpen(frame, v, skin)
        local beat = alive and 1 + 0.045 * math.max(0, math.sin(now * 7.4)) ^ 6 or 1
        local lungs = organs.lungs or "intact"
        if lungs ~= "taken" and carrying ~= "lungs" then
            DrawOrgan(v, "lungs", OrganMode(lungs), 25.5, 0, 1, false, alive and 1 + 0.02 * math.sin(now * 1.9) or 1)
        end
        local heart = organs.heart or "intact"
        if heart ~= "taken" and carrying ~= "heart" then
            DrawOrgan(v, "heart", OrganMode(heart), 28.5, -1.6, 1, bare == "heart" and "sever", beat)
        end
        for _, key in ipairs({ "lungs", "heart" }) do
            if hover == key and Available(frame, key) then
                Ink(color_white, 0, 220)
                for _, pts in ipairs(G.Mark[key]) do Stroke(v, pts, 0.14) end
            end
        end
        DrawSpreader(v)
    end
    if alive and Number(snap.blood) < 65 then
        local a = math.Clamp((65 - Number(snap.blood)) / 35, 0.2, 1)
        for _, p in ipairs(G.Sweat) do
            Ink(skin, -0.22, 130 * a)
            Blob(v, G.Bead, 1, 0, 0, p[1], p[2])
            Ink(color_white, 0, 210 * a)
            Blob(v, G.Bead, 0.4, -0.05, -0.06, p[1], p[2])
        end
    end
    if not alive then DrawFlies(v, decay) end
end

G.Saw = {
    guard = RRect(-1.9, -0.45, 1.9, 0.2, 0.15),
    body = RRect(-1.05, -2.6, 1.05, -0.35, 0.5),
    grip = RRect(-0.8, -4.7, 0.8, -2.4, 0.4),
    button = Round(0, -1.5, 0.34, 0.34, 0, 12),
    cable = Spline({ { 0, -4.6 }, { 0.6, -5.6 }, { 2.4, -6.4 }, { 4.8, -6.6 } }, 4, true),
}

local function SawTool(v, x, y)
    local s = G.Saw
    Ink(color_black, 0, 80)
    Blob(v, s.body, 1, 0.3, 0.45, x, y)
    Blob(v, s.grip, 1, 0.3, 0.45, x, y)
    Ink(Color(30, 30, 32))
    Stroke(v, s.cable, 0.32, 0.32, x, y)
    Shaded(v, s.grip, Color(46, 48, 52), SHADE, x, y)
    Ink(Color(70, 72, 76), 0, 200)
    for gy = -4.3, -2.8, 0.45 do Stroke(v, { { -0.6, gy }, { 0.6, gy } }, 0.08, 0.08, x, y) end
    Shaded(v, s.body, Color(186, 192, 200), SHADE, x, y)
    Shaded(v, s.button, Color(60, 150, 90), SHADE, x, y)
    Shaded(v, s.guard, C.Steel, FLAT, x, y)
    Ink(C.SteelDark)
    for k = -1.75, 1.6, 0.34 do Stroke(v, { { k, 0.15 }, { k + 0.17, 0.48 } }, 0.2, 0.02, x, y) end
end

local function Hemostat(v, x, y, a)
    local ca, sa = math.cos(a), math.sin(a)
    local function P(u, w) return { x + ca * u - sa * w, y + sa * u + ca * w } end
    Ink(color_black, 0, 70)
    Stroke(v, { P(0.4, 0), P(2.7, 0) }, 0.55, 0.9, 0.15, 0.25)
    for _, sgn in ipairs({ -1, 1 }) do
        Ink(C.SteelDark)
        Stroke(v, { P(-0.25, sgn * 0.05), P(1.25, sgn * 0.09), P(2.45, sgn * 0.5) }, 0.2, 0.17)
        Ink(C.Steel, 0.15)
        Stroke(v, { P(-0.2, sgn * 0.04), P(1.2, sgn * 0.07), P(2.4, sgn * 0.47) }, 0.08, 0.07)
        local ring = {}
        for i = 0, 12 do
            local t = i / 12 * math.pi * 2
            ring[#ring + 1] = P(2.82 + math.cos(t) * 0.36, sgn * 0.62 + math.sin(t) * 0.32)
        end
        Ink(C.SteelDark)
        Stroke(v, ring, 0.17)
        Ink(C.Steel, 0.2)
        Stroke(v, ring, 0.06)
    end
    Ink(C.Steel, -0.1)
    Stroke(v, { P(1.06, 0), P(1.44, 0) }, 0.44)
    Ink(C.SteelDark, -0.2)
    Stroke(v, { P(2.1, -0.32), P(2.1, 0.32) }, 0.08)
end

local function DrawIncision(frame, sg, v, t)
    local p = sg.p
    local ox, oy = MO.ShiftAt(sg.shift, t)
    local prog = math.max(Number(sg.prog), Number(sg.localProg))
    local step = 0.5
    local s = 0
    while s < p.len do
        local x1, y1 = MO.PathAt(p.pts, sg.cum, s)
        local x2, y2 = MO.PathAt(p.pts, sg.cum, math.min(p.len, s + step))
        Seg(v, x1 + ox, y1 + oy, x2 + ox, y2 + oy, p.hw * 2, C.Band)
        if s + step * 0.5 > prog then
            local mx, my = MO.PathAt(p.pts, sg.cum, math.min(p.len, s + step * 0.55))
            Seg(v, x1 + ox, y1 + oy, mx + ox, my + oy, 0.12, C.Guide)
        end
        s = s + step
    end
    for i, n in ipairs(p.nerves) do
        local x, y, tx, ty = MO.PathAt(p.pts, sg.cum, n)
        local nx, ny = -ty, tx
        local col = sg.nerveHit[i] and C.Red or C.Nerve
        Seg(v, x + ox - nx * 1.3, y + oy - ny * 1.3, x + ox + nx * 1.3, y + oy + ny * 1.3, p.nl * 1.4, Alpha(col, 230))
    end
    if prog > 0.02 then
        local lx, ly = MO.PathAt(p.pts, sg.cum, 0)
        local s2 = 0
        while s2 < prog do
            s2 = math.min(prog, s2 + 0.35)
            local x, y = MO.PathAt(p.pts, sg.cum, s2)
            Seg(v, lx + ox, ly + oy, x + ox, y + oy, 0.5, Alpha(C.Blood, 170))
            Seg(v, lx + ox, ly + oy, x + ox, y + oy, 0.2, C.CavityDeep)
            lx, ly = x, y
        end
        local rng = Rng(math.floor(p.len * 1000))
        for d = 0.6, prog, 0.9 do
            local x, y, tx, ty = MO.PathAt(p.pts, sg.cum, d)
            local side = rng(-1, 1)
            Dot(v, x + ox - ty * side * 0.45, y + oy + tx * side * 0.45, rng(0.08, 0.16), C.Blood, 6)
        end
    else
        local x, y = MO.PathAt(p.pts, sg.cum, 0)
        Arc(v, x + ox, y + oy, 0.75, 0, math.pi * 2, 0.1, C.Heat)
    end
    local ex, ey = MO.PathAt(p.pts, sg.cum, p.len)
    Dot(v, ex + ox, ey + oy, 0.18, C.Guide, 8)
end

local function DrawClamp(frame, sg, v, t)
    local p = sg.p
    local now = RealTime()
    for _, b in ipairs(sg.burst) do
        Fill(v, Ellipse(b.x, b.y, 1.4, 1.0, b.ang, 14), C.BloodDark)
        Fill(v, Ellipse(b.x - 0.15, b.y - 0.1, 1.0, 0.7, b.ang, 12), C.Blood)
    end
    for _, b in ipairs(sg.clamped) do
        Dot(v, b.x, b.y, 0.35, C.CavityDeep, 8)
        Hemostat(v, b.x, b.y, b.ang)
    end
    for _, b in pairs(sg.active) do
        local age = now - b.at
        local left = math.Clamp(1 - age / b.window, 0, 1)
        Dot(v, b.x, b.y, 0.5, C.CavityDeep, 10)
        Dot(v, b.x, b.y, 0.3, C.Artery, 8)
        for i = 0, 5 do
            local f = (age * 2.2 + i / 6) % 1
            local spread = math.sin(i * 2.1) * 0.35
            local dx, dy = math.cos(b.ang + spread), math.sin(b.ang + spread)
            local d = 0.5 + f * 2.2
            Dot(v, b.x + dx * d, b.y + dy * d - f * f * 0.6, 0.16 * (1 - f * 0.6), Alpha(C.Artery, 255 * (1 - f)), 6)
        end
        Arc(v, b.x, b.y, p.r, -math.pi / 2, -math.pi / 2 + math.pi * 2 * left, 0.14, left < 0.35 and C.Red or C.Heat)
    end
    for i = #sg.clicks, 1, -1 do
        local c = sg.clicks[i]
        local age = now - c.at
        if age > 0.35 then
            table.remove(sg.clicks, i)
        else
            Arc(v, c.x, c.y, 0.3 + age * 3, 0, math.pi * 2, 0.08, Alpha(C.Steel, 255 * (1 - age / 0.35)))
        end
    end
end

local function VesselColor(kind)
    if kind == "artery" then return C.Artery end
    if kind == "nerve" then return C.Nerve end
    return C.Vein
end

local function Vessel(v, ax, ay, bx, by, width, col)
    local seg = { { ax, ay }, { bx, by } }
    Ink(col, -0.45)
    Stroke(v, seg, width + 0.16)
    Ink(col)
    Stroke(v, seg, width)
    Ink(col, 0.32, 210)
    Stroke(v, seg, width * 0.26, width * 0.26, LX * width * 0.22, LY * width * 0.22)
end

local function DrawSever(frame, sg, v, t)
    local p = sg.p
    for i, ves in ipairs(p.vessels) do
        local col = VesselColor(ves.kind)
        local width = ves.kind == "artery" and 0.75 or ves.kind == "nerve" and 0.42 or 0.6
        if sg.cut[i] then
            local u = math.Clamp(Number(sg.cut[i]), 0.12, 0.88)
            local mx, my = Lerp(u - 0.08, ves.ax, ves.bx), Lerp(u - 0.08, ves.ay, ves.by)
            local nx, ny = Lerp(u + 0.08, ves.ax, ves.bx), Lerp(u + 0.08, ves.ay, ves.by)
            Vessel(v, ves.ax, ves.ay, mx, my, width, col)
            Vessel(v, nx, ny, ves.bx, ves.by, width, col)
            Dot(v, mx, my, width * 0.55, C.Blood, 8)
            Dot(v, nx, ny, width * 0.55, C.Blood, 8)
        else
            Vessel(v, ves.ax, ves.ay, ves.bx, ves.by, width, col)
            local c = MO.ZoneAt(ves, t)
            local dx, dy = ves.bx - ves.ax, ves.by - ves.ay
            local len = math.sqrt(dx * dx + dy * dy)
            local nx, ny = -dy / len, dx / len
            local z1, z2 = c - ves.zw, c + ves.zw
            local ax, ay = ves.ax + dx * z1, ves.ay + dy * z1
            local bx, by = ves.ax + dx * z2, ves.ay + dy * z2
            Seg(v, ax, ay, bx, by, width + 0.5, Alpha(color_white, 40))
            Seg(v, ax - nx * (width / 2 + 0.35), ay - ny * (width / 2 + 0.35), ax + nx * (width / 2 + 0.35), ay + ny * (width / 2 + 0.35), 0.1, C.Text)
            Seg(v, bx - nx * (width / 2 + 0.35), by - ny * (width / 2 + 0.35), bx + nx * (width / 2 + 0.35), by + ny * (width / 2 + 0.35), 0.1, C.Text)
        end
    end
    local now = RealTime()
    local trail = sg.slash
    for i = 2, #trail do
        local a, b = trail[i - 1], trail[i]
        local f = math.Clamp(1 - (now - b.at) / 0.25, 0, 1)
        if f > 0 then Seg(v, a.x, a.y, b.x, b.y, 0.12, Alpha(C.Steel, 230 * f)) end
    end
end

local function DrawSaw(frame, sg, v, t)
    local p = sg.p
    local frac = math.Clamp(Number(sg.count) / p.strokes, 0, 1)
    Seg(v, p.ax, p.ay, p.bx, p.by, p.hw * 2, C.Band)
    for s = 0, 1, 0.04 do
        local x1, y1 = Lerp(s, p.ax, p.bx), Lerp(s, p.ay, p.by)
        local x2, y2 = Lerp(s + 0.02, p.ax, p.bx), Lerp(s + 0.02, p.ay, p.by)
        Seg(v, x1, y1, x2, y2, 0.1, C.Guide)
    end
    if frac > 0 then
        Seg(v, p.ax, p.ay, p.bx, p.by, 0.2 + 0.5 * frac, Alpha(C.Blood, 120 + 120 * frac))
        Seg(v, p.ax, p.ay, p.bx, p.by, 0.1 + 0.25 * frac, C.CavityDeep)
        local rng = Rng(77)
        for _ = 1, math.floor(frac * 14) do
            Dot(v, rng(p.ax, p.bx), rng(-1.4, 1.4), rng(0.06, 0.14), C.Bone, 6)
        end
    end
    if sg.along then
        local x = Lerp(sg.along, p.ax, p.bx)
        local y = Lerp(sg.along, p.ay, p.by)
        SawTool(v, x, y)
    end
end

G.Jar = {
    rim = Round(0, 0, 1.95, 1.95, 0, 28),
    glass = Round(0, 0, 1.72, 1.72, 0, 28),
    fluid = Round(0, 0, 1.45, 1.45, 0, 24),
    glint = Spline({ { -1.3, -0.7 }, { -1.0, -1.15 }, { -0.45, -1.4 } }, 4, true),
    glint2 = { { 0.9, 1.1 }, { 1.25, 0.6 } },
}

local function DrawJar(v, x, y)
    local j = G.Jar
    Ink(color_black, 0, 90)
    Blob(v, j.rim, 1, 0.35, 0.55, x, y)
    Shaded(v, j.rim, C.Steel, FLAT, x, y)
    Ink(Color(200, 218, 226), 0, 235)
    Blob(v, j.glass, 1, 0, 0, x, y)
    Ink(Color(150, 92, 70), -0.15, 235)
    Blob(v, j.fluid, 1, 0, 0, x, y)
    Ink(Color(150, 92, 70), 0.1, 200)
    Blob(v, j.fluid, 0.7, 0.15, 0.2, x, y)
    Ink(color_white, 0, 150)
    Stroke(v, j.glint, 0.16, 0.05, x, y)
    Stroke(v, j.glint2, 0.1, 0.03, x, y)
end

local function Obstacle(v, o, i, hit)
    local inside = o.x > 16 and o.x < 57 and math.abs(o.y) < 10.5 or ((o.x - 7.5) / 6.5) ^ 2 + (o.y / 5.8) ^ 2 < 1
    local r = o.r
    local function tint(col) return hit > 0 and Mix(col, C.Red, hit) or col end
    if inside and o.look == 2 then
        local ring = {}
        for k = 0, 16 do
            local t = k / 16 * math.pi * 2.15 + i
            local rr = r * (0.58 + 0.1 * math.sin(t * 3))
            ring[#ring + 1] = { o.x + math.cos(t) * rr, o.y + math.sin(t) * rr * 0.85 }
        end
        Ink(tint(C.Artery), -0.45)
        Stroke(v, ring, r * 0.5)
        Ink(tint(C.Artery))
        Stroke(v, ring, r * 0.34)
        Ink(color_white, 0, 90)
        Stroke(v, ring, r * 0.08, r * 0.08, -r * 0.06, -r * 0.08)
    elseif inside and o.look == 3 then
        for k = 0, 4 do
            local t = k / 4 * math.pi * 2 + i
            local rr = k == 0 and 0 or r * 0.46
            local rad = r * (k == 0 and 0.5 or 0.42)
            Shaded(v, G.Unit, tint(FAT), SHADE, o.x + math.cos(t) * rr, o.y + math.sin(t) * rr, rad)
        end
    elseif inside then
        local a = i * 1.3
        local ca, sa = math.cos(a), math.sin(a)
        local shaft = { { o.x - ca * r * 0.66, o.y - sa * r * 0.66 }, { o.x + ca * r * 0.66, o.y + sa * r * 0.66 } }
        Ink(tint(C.BoneEdge))
        Stroke(v, shaft, r * 0.56)
        for _, e in ipairs(shaft) do Shaded(v, G.Unit, tint(C.Bone), SHADE, e[1], e[2], r * 0.36) end
        Ink(tint(C.Bone))
        Stroke(v, shaft, r * 0.38)
        Ink(color_white, 0, 80)
        Stroke(v, shaft, r * 0.1, r * 0.1, -r * 0.05, -r * 0.08)
    elseif o.look == 1 then
        local kd = G.Organ.kidney
        local k = r / 2.7
        Ink(color_black, 0, 80)
        Blob(v, kd.body, 1, 0.3, 0.45, o.x, o.y, k)
        Shaded(v, kd.body, tint(C.Steel), FLAT, o.x, o.y, k)
        Ink(C.SteelDark, 0.15)
        Blob(v, kd.body, 0.78, 0, 0, o.x, o.y, k)
        Ink(C.BloodDark, 0, 220)
        Blob(v, kd.body, 0.42, 0.3, 0.2, o.x, o.y, k)
        Ink(color_white, 0, 110)
        Stroke(v, kd.sheen, 0.3, 0.05, o.x, o.y, k)
    else
        o.pad = o.pad or RRect(-r * 0.9, -r * 0.9, r * 0.9, r * 0.9, r * 0.1, o.look * 37 + i * 11, 0, 0)
        local ang = math.rad(o.look * 37 + i * 11)
        local ca, sa = math.cos(ang), math.sin(ang)
        Ink(color_black, 0, 70)
        Blob(v, o.pad, 1, 0.2, 0.32, o.x, o.y)
        Shaded(v, o.pad, tint(C.Gauze), FLAT, o.x, o.y)
        Ink(C.BoneEdge, 0, 60)
        for t = -0.6, 0.61, 0.3 do
            Stroke(v, { { o.x + (ca * t - sa * -0.8) * r, o.y + (sa * t + ca * -0.8) * r }, { o.x + (ca * t - sa * 0.8) * r, o.y + (sa * t + ca * 0.8) * r } }, 0.05)
            Stroke(v, { { o.x + (ca * -0.8 - sa * t) * r, o.y + (sa * -0.8 + ca * t) * r }, { o.x + (ca * 0.8 - sa * t) * r, o.y + (sa * 0.8 + ca * t) * r } }, 0.05)
        end
        Ink(C.Blood, -0.1, 190)
        Blob(v, G.Unit, 1, 0, 0, o.x - r * 0.18, o.y + r * 0.12, r * 0.42, r * 0.3)
        Ink(C.BloodDark, 0, 200)
        Blob(v, G.Unit, 1, 0, 0, o.x - r * 0.24, o.y + r * 0.16, r * 0.2, r * 0.14)
    end
end

local function DrawExtract(frame, sg, v, t)
    local p = sg.p
    local now = RealTime()
    DrawJar(v, p.ex, p.ey)
    Arc(v, p.ex, p.ey, p.target, 0, math.pi * 2, 0.08, Alpha(C.Money, 140))
    for i, o in ipairs(p.obstacles) do
        Obstacle(v, o, i, sg.hitAt[i] and math.Clamp(1 - (now - sg.hitAt[i]) / 0.4, 0, 1) or 0)
    end
    local a = MO.Anatomy[sg.organ]
    local extent = 0.1
    for _, sh in ipairs(a.shapes) do extent = math.max(extent, math.sqrt((sh[1] - a.x) ^ 2 + (sh[2] - a.y) ^ 2) + math.max(sh[3], sh[4])) end
    local scale = p.rc / extent
    if not sg.held then
        Arc(v, sg.x, sg.y, p.rc + 0.4, 0, math.pi * 2, 0.08, Alpha(C.Heat, 200))
    end
    Ink(color_black, 0, sg.held and 70 or 40)
    Blob(v, G.Unit, 1, 0, 0, sg.x + (sg.held and 0.7 or 0.2), sg.y + (sg.held and 1.0 or 0.3), p.rc * 0.85, p.rc * 0.7)
    if sg.organ == "eyes" then
        local _, iris = HeadLook(frame)
        DrawCarriedEyes(v, sg.x, sg.y, 1, iris)
    else
        DrawOrgan(v, sg.organ, "open", sg.x, sg.y, scale, "carry")
    end
end

local DRAW = { incision = DrawIncision, clamp = DrawClamp, sever = DrawSever, saw = DrawSaw, extract = DrawExtract }

local function Area(frame, w, h)
    if frame.Stage then return S(64), h - S(58) end
    return S(6), h - S(48)
end

local function UpdateView(frame, w, h)
    local top, bottom = Area(frame, w, h)
    local r = frame.Stage and frame.Stage.p.view or MO.IdleView
    local ah = bottom - top
    local ts = math.min(w / r.w, ah / r.h)
    local v = frame.View
    if not v then
        v = { x = r.x, y = r.y, s = ts }
        frame.View = v
    end
    local k = 1 - math.exp(-math.min(FrameTime(), 0.1) * 9)
    v.x, v.y, v.s = Lerp(k, v.x, r.x), Lerp(k, v.y, r.y), Lerp(k, v.s, ts)
    v.ox, v.oy = w / 2, top + ah / 2
    local shake = frame.ShakeAt and math.Clamp(1 - (RealTime() - frame.ShakeAt) / 0.35, 0, 1) or 0
    if shake > 0 then
        v.ox = v.ox + math.sin(RealTime() * 70) * S(5) * shake
        v.oy = v.oy + math.cos(RealTime() * 61) * S(4) * shake
    end
    return v
end

local function CursorBody(frame, pnl)
    local v = frame.View
    if not v then return 0, 0 end
    local mx, my = pnl:CursorPos()
    return ToBody(v, mx, my)
end

local function Reticle(x, y, col)
    surface.SetDrawColor(0, 0, 0, 160)
    surface.DrawRect(x - S(9), y - 1, S(18), 3)
    surface.DrawRect(x - 1, y - S(9), 3, S(18))
    surface.SetDrawColor(col)
    surface.DrawRect(x - S(8), y, S(6), 1)
    surface.DrawRect(x + S(3), y, S(6), 1)
    surface.DrawRect(x, y - S(8), 1, S(6))
    surface.DrawRect(x, y + S(3), 1, S(6))
end

local function Tooltip(frame, key, mx, my, w, h)
    local def = MO.Organs[key]
    local snap = frame.Snapshot
    local title = def.name
    local value = "Up to " .. Cash(def.value)
    local note
    if snap.op then
        note = "Finish what you're cutting first"
    elseif def.vital and snap.phase == "alive" then
        note = "Vital. Taking it kills them"
    elseif MO.Anatomy[key].chest and not snap.chestOpen then
        note = "Saw through the sternum first"
    elseif not def.vital then
        note = "Safe to take while they live"
    end
    surface.SetFont(Font(16, 120))
    local tw = surface.GetTextSize(title)
    surface.SetFont(Font(14, 120))
    tw = math.max(tw, surface.GetTextSize(value), note and surface.GetTextSize(note) or 0)
    local bw, bh = tw + S(24), note and S(74) or S(54)
    local bx = math.Clamp(mx + S(18), S(6), w - bw - S(6))
    local by = math.Clamp(my + S(14), S(6), h - bh - S(6))
    draw.RoundedBox(S(6), bx, by, bw, bh, C.Strip)
    draw.RoundedBox(S(2), bx, by + S(8), S(3), bh - S(16), def.color)
    draw.SimpleText(title, Font(16, 120), bx + S(12), by + S(8), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    draw.SimpleText(value, Font(14, 120), bx + S(12), by + S(30), C.Money, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    if note then draw.SimpleText(note, Font(13, 120), bx + S(12), by + S(50), def.vital and snap.phase == "alive" and C.Red or C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP) end
end

local function PaintCanvas(frame, pnl, w, h)
    draw.RoundedBox(S(8), 0, 0, w, h, C.Stage)
    local v = UpdateView(frame, w, h)
    local sg = frame.Stage
    local snap = frame.Snapshot
    DrawBody(frame, v, w, h)
    local t = sg and StageTime(sg) or 0
    if sg then DRAW[sg.kind](frame, sg, v, math.max(0, t)) end
    local mx, my = pnl:CursorPos()
    local inside = pnl:IsHovered() or frame.MouseDown
    local pad = S(16)
    if sg then
        draw.RoundedBoxEx(S(8), 0, 0, w, S(58), C.Strip, true, true, false, false)
        local def = MO.Organs[sg.organ]
        draw.SimpleText(def.name .. ", step " .. sg.index .. " of " .. sg.total, Font(14, 120), w - pad, S(12), C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
        surface.SetFont(Font(14, 120))
        local sw = surface.GetTextSize(def.name .. ", step " .. sg.index .. " of " .. sg.total)
        draw.SimpleText(Fit(sg.title or "", Font(20, 120), w - sw - pad * 3), Font(20, 120), pad, S(8), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        local hint = sg.organ == "eyes" and sg.kind == "sever" and EYES_HINT or HINTS[sg.kind] or ""
        draw.SimpleText(Fit(hint, Font(13, 120), w - pad * 2), Font(13, 120), pad, S(34), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        local extra
        if sg.kind == "clamp" then
            extra = (#sg.clamped + #sg.burst) .. " of " .. sg.p.n
        elseif sg.kind == "saw" then
            extra = Number(sg.count) .. " of " .. sg.p.strokes .. " strokes"
        elseif sg.kind == "sever" then
            local cut = 0
            for _ in pairs(sg.cut) do cut = cut + 1 end
            extra = cut .. " of " .. #sg.p.vessels .. " cut"
        end
        draw.RoundedBoxEx(S(8), 0, h - S(52), w, S(52), C.Strip, false, false, true, true)
        local dmg = Number(frame.Damage)
        local q = Quality(dmg)
        draw.SimpleText("Damage", Font(13, 120), pad, h - S(40), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        if extra then draw.SimpleText(extra, Font(13, 120), w / 2, h - S(40), C.Body, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER) end
        draw.SimpleText(math.min(100, math.floor(dmg)) .. " of 100, " .. (dmg >= 100 and "ruined" or string.lower(MO.Grade(q))), Font(13, 120), w - pad, h - S(40), dmg >= 100 and C.Red or GradeColor(q), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        Bar(pnl, "Damage", pad, h - S(26), w - pad * 2, S(8), dmg / 100, dmg >= 60 and C.Red or dmg >= 30 and C.Heat or C.Second)
        if sg.kind == "saw" then
            local rw = math.min(w - pad * 2, S(360))
            local rx, ry = w / 2 - rw / 2, h - S(76)
            local span = sg.p.maxGap * 1.5
            draw.RoundedBox(S(4), rx, ry, rw, S(10), C.Floor)
            local z0, z1 = rx + rw * (sg.p.minGap / span), rx + rw * (sg.p.maxGap / span)
            draw.RoundedBox(S(3), z0, ry, z1 - z0, S(10), Alpha(C.Money, 90))
            if sg.lastStroke then
                local since = math.min(span, RealTime() - sg.lastStroke)
                local col = since < sg.p.minGap and C.Red or since <= sg.p.maxGap and C.Money or C.Red
                surface.SetDrawColor(col)
                surface.DrawRect(rx + rw * (since / span) - 2, ry - S(4), 4, S(18))
            end
        end
        if t < 0 then
            local cy = S(64) + (h - S(122)) / 2
            draw.RoundedBox(S(8), w / 2 - S(80), cy - S(24), S(160), S(48), C.Strip)
            draw.SimpleText("Ready", Font(24, 120), w / 2, cy, C.Heat, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        if inside and not (sg.kind == "extract" and sg.held) then Reticle(mx, my, t < 0 and C.Faint or C.Text) end
    else
        local text, sub
        if snap.phase == "done" then
            text, sub = "Every organ is gone", "Nothing left to cut"
        elseif snap.phase == "dead" then
            text, sub = "Click an organ to start cutting", "Work fast. The body is going off"
        else
            text, sub = "Click an organ to start cutting", "Eyes and kidneys come out while they live. The rest will kill them"
        end
        draw.RoundedBoxEx(S(8), 0, h - S(44), w, S(44), C.Strip, false, false, true, true)
        draw.SimpleText(text, Font(16, 120), pad, h - S(22), C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        surface.SetFont(Font(16, 120))
        local tw = surface.GetTextSize(text)
        draw.SimpleText(Fit(sub, Font(13, 120), w - tw - pad * 3), Font(13, 120), w - pad, h - S(22), snap.phase == "dead" and C.Red or C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        if frame.HoverOrgan and inside then Tooltip(frame, frame.HoverOrgan, mx, my, w, h) end
    end
    local hurt = frame.Hurt and math.Clamp(1 - (RealTime() - frame.Hurt) / 0.45, 0, 1) or 0
    if hurt > 0 then
        surface.SetDrawColor(C.Red.r, C.Red.g, C.Red.b, 200 * hurt)
        surface.DrawOutlinedRect(0, 0, w, h, S(4))
    end
    local age = frame.FlashAt and RealTime() - frame.FlashAt or 99
    if age < 1.4 and frame.FlashText then
        local a = math.Clamp(1.4 - age, 0, 1)
        local col = frame.FlashCol or C.Red
        local fy = sg and h - S(98) or h - S(70)
        surface.SetFont(Font(18, 120))
        local fw = surface.GetTextSize(frame.FlashText)
        draw.RoundedBox(S(6), w / 2 - fw / 2 - S(12), fy - S(16), fw + S(24), S(32), Color(20, 20, 20, 220 * a))
        draw.SimpleText(frame.FlashText, Font(18, 120), w / 2, fy, Color(col.r, col.g, col.b, 255 * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

local function Quant(v, lo, hi)
    return math.Clamp(math.Round((v - lo) / (hi - lo) * 65535), 0, 65535)
end

local function Flush(frame)
    frame.LastFlush = RealTime()
    local q = frame.Queue
    if not q or #q == 0 then return end
    frame.Queue = {}
    local T = MO.Trace
    Send(frame, MO.C.TRACE, function()
        net.WriteUInt(#q, 5)
        for _, s in ipairs(q) do
            net.WriteUInt(Quant(s.x, T.XMin, T.XMax), 16)
            net.WriteUInt(Quant(s.y, T.YMin, T.YMax), 16)
            net.WriteBool(s.down)
            net.WriteUInt(math.Clamp(math.Round(s.dt * 1000), 0, 255), 8)
        end
    end)
end

local function Sample(frame, x, y, down, force)
    local now = RealTime()
    local last = frame.LastSample
    if not force and last and last.down == down then
        if now - last.at < 1 / 45 then return end
        if math.abs(last.x - x) + math.abs(last.y - y) < 0.03 and now - last.at < 0.15 then return end
    end
    local s = { x = x, y = y, down = down, dt = last and math.min(0.255, now - last.at) or 0, at = now }
    frame.LastSample = s
    frame.Queue[#frame.Queue + 1] = s
    if force or #frame.Queue >= 20 then Flush(frame) end
end

local Local = {}

function Local.incision(frame, sg, x, y, phase)
    if phase == "release" then
        sg.lastLocal = nil
        return
    end
    local p = sg.p
    local t = math.max(0, StageTime(sg))
    local ox, oy = MO.ShiftAt(sg.shift, t)
    local pos, d = MO.PathProject(p.pts, sg.cum, x - ox, y - oy)
    local prog = math.max(Number(sg.prog), Number(sg.localProg))
    if phase == "press" then
        sg.lastLocal = true
        if d > p.hw + 0.35 then return end
        for i, n in ipairs(p.nerves) do
            if not sg.nerveHit[i] and n - p.nl >= prog - 0.4 and n + p.nl <= pos and pos - (n + p.nl) <= 1.6 then
                sg.localProg = pos
                return
            end
        end
        return
    end
    if not sg.lastLocal then return end
    if d <= p.hw and pos > prog and pos <= prog + 1.2 then sg.localProg = pos end
end

function Local.clamp(frame, sg, x, y, phase)
    if phase == "press" then sg.clicks[#sg.clicks + 1] = { x = x, y = y, at = RealTime() } end
end

function Local.sever(frame, sg, x, y, phase)
    if phase == "release" then return end
    if phase == "press" then sg.slash = {} end
    local trail = sg.slash
    trail[#trail + 1] = { x = x, y = y, at = RealTime() }
    if #trail > 14 then table.remove(trail, 1) end
end

function Local.saw(frame, sg, x, y, phase)
    if phase == "release" then
        sg.along = nil
        return
    end
    local p = sg.p
    local d, u = MO.SegDist(x, y, p.ax, p.ay, p.bx, p.by)
    sg.along = d <= p.hw * 1.6 and u or nil
end

function Local.extract(frame, sg, x, y, phase)
    local p = sg.p
    if phase == "press" then
        if math.sqrt((x - sg.x) ^ 2 + (y - sg.y) ^ 2) <= p.rc + 1.0 then
            sg.held = true
            sg.ox, sg.oy = sg.x - x, sg.y - y
        end
        return
    end
    if not sg.held then return end
    if phase == "release" then
        sg.held = false
        if math.sqrt((sg.x - p.ex) ^ 2 + (sg.y - p.ey) ^ 2) > p.target then sg.x, sg.y = p.sx, p.sy end
        return
    end
    sg.x, sg.y = x + sg.ox, y + sg.oy
end

local function Header(frame)
    local header = frame:Add("Panel")
    header:Dock(TOP)
    header:DockMargin(S(16), S(14), S(16), S(10))
    header:SetTall(S(70))
    header.Paint = function(s, w, h)
        draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
        local snap = frame.Snapshot
        local now = CurTime()
        local pad = S(16)
        local title, sub, subCol
        local stats = {}
        stats[#stats + 1] = { "Taken so far", Cash(snap.earned), C.Money }
        if snap.phase == "alive" then
            local blood = Number(snap.blood)
            title = "Operating on " .. tostring(snap.name or "someone")
            sub = "Strapped down. Anyone can walk in and cut them loose"
            stats[#stats + 1] = { "Blood", math.max(0, math.ceil(blood)) .. "%", blood < 35 and C.Red or C.Body }
            stats[#stats + 1] = { "Straps hold for", MO.Clock(Number(snap.releaseAt) - now), C.Heat }
        elseif snap.phase == "dead" then
            title = tostring(snap.name or "Someone") .. "'s body"
            sub, subCol = "Dead. Every second the organs get harder to take and worth less", C.Red
            stats[#stats + 1] = { "Goes off in", MO.Clock(Number(snap.decayEnd) - now), C.Red }
        else
            title = "Nothing left worth taking"
            sub = "Dispose of the body or leave it for the flies"
            stats[#stats + 1] = { "Cleared in", MO.Clock(Number(snap.clearAt) - now), C.Muted }
        end
        local x = w - pad
        for _, stat in ipairs(stats) do
            surface.SetFont(Font(14, 120))
            local lw = surface.GetTextSize(stat[1])
            surface.SetFont(Font(24, 120))
            local vw = surface.GetTextSize(stat[2])
            draw.SimpleText(stat[1], Font(14, 120), x, S(15), C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
            draw.SimpleText(stat[2], Font(24, 120), x, S(50), stat[3], TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            x = x - math.max(lw, vw) - S(36)
        end
        local room = x + S(36) - pad - S(20)
        draw.SimpleText(Fit(title, Font(26, 120), room), Font(26, 120), pad, S(13), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(Fit(sub, Font(14, 120), room), Font(14, 120), pad, S(45), subCol or C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end
end

local function Begin(frame, key)
    if not Available(frame, key) then return end
    if (frame.NextBegin or 0) > RealTime() then return end
    frame.NextBegin = RealTime() + 0.8
    Send(frame, MO.C.BEGIN, function()
        net.WriteString(key)
        net.WriteBool(false)
    end)
end

local function OrganRow(frame, list, key)
    local def = MO.Organs[key]
    local pnl = vgui.Create("DButton", list)
    pnl:SetText("")
    pnl:Dock(TOP)
    pnl:SetTall(S(56))
    pnl:DockMargin(0, 0, 0, S(6))
    pnl.Paint = function(s, w, h)
        local snap = frame.Snapshot
        local state = (snap.organs or {})[key] or "intact"
        local working = snap.op and snap.op.organ == key
        local open = Available(frame, key)
        local A = Hover(s, (s:IsHovered() or frame.HoverOrgan == key) and open, 12)
        draw.RoundedBox(S(6), 0, 0, w, h, working and C.RowSel or C.Row)
        draw.RoundedBox(S(4), S(10), S(10), S(6), h - S(20), state == "intact" and def.color or C.Floor)
        local textX = S(28)
        local right = w - S(14)
        local value, valueCol, detail, detailCol
        local result = (snap.results or {})[key]
        if state == "taken" then
            value, valueCol = result and Cash(result.value) or "Taken", C.Money
            detail, detailCol = result and (MO.Grade(result.q) .. " and in your inventory") or "In your inventory", C.Money
        elseif state == "ruined" then
            value, valueCol, detail, detailCol = "Ruined", C.Red, "Too much damage", C.Muted
        elseif state == "rotten" then
            value, valueCol, detail, detailCol = "Rotten", C.Faint, "Left too long", C.Faint
        else
            value, valueCol = "Up to " .. Cash(def.value), open and C.Body or C.Muted
            if working then
                detail, detailCol = "Cutting, step " .. snap.op.index .. " of " .. snap.op.total, C.Heat
            elseif def.vital and snap.phase == "alive" then
                detail, detailCol = "Vital. Taking it kills them", C.Red
            elseif MO.Anatomy[key].chest and not snap.chestOpen then
                detail, detailCol = "Saw through the sternum first", C.Muted
            else
                detail, detailCol = def.vital and "Vital" or "Safe to take while they live", C.Muted
            end
        end
        surface.SetFont(Font(14, 120))
        local vw = surface.GetTextSize(value)
        draw.SimpleText(value, Font(14, 120), right, h / 2 - S(9), valueCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        draw.SimpleText(Fit(def.name, Font(16, 120), right - vw - textX - S(12)), Font(16, 120), textX, h / 2 - S(9), state == "intact" and C.Text or C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(Fit(detail, Font(13, 120), w - textX - S(14)), Font(13, 120), textX, h / 2 + S(11), detailCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        if A > 0.01 then draw.RoundedBox(S(6), 0, 0, w, h, ColorAlpha(color_white, 8 * A)) end
    end
    pnl.Think = function(s)
        s:SetCursor(Available(frame, key) and "hand" or "arrow")
    end
    pnl.DoClick = function()
        Begin(frame, key)
    end
    return pnl
end

local function BuildConfirm(frame, stage)
    local over = vgui.Create("Panel", stage)
    over:Dock(FILL)
    over:SetVisible(false)
    over:DockPadding(S(40), 0, S(40), S(40))
    over.Paint = function(s, w, h)
        draw.RoundedBox(S(8), 0, 0, w, h, C.Stage)
        local key = frame.Confirm
        local def = key and MO.Organs[key]
        if not def then return end
        local name = tostring(frame.Snapshot.name or "them")
        draw.SimpleText("Take the " .. string.lower(def.name) .. "?", Font(26, 120), w / 2, h / 2 - S(60), C.Text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(Fit("This kills " .. name .. ". Once they're dead the body starts going off.", Font(15, 120), w - S(40)), Font(15, 120), w / 2, h / 2 - S(22), C.Second, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("Take the eyes and kidneys first. They're worth more alive.", Font(14, 120), w / 2, h / 2 + S(4), C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    local bar = vgui.Create("Panel", over)
    bar:Dock(BOTTOM)
    bar:SetTall(S(40))
    local cancel = Button(bar, "Not yet", "secondary", function()
        frame.Confirm = nil
    end)
    cancel:Dock(LEFT)
    cancel:SetWide(S(160))
    local go = Button(bar, "Cut anyway", "danger", function()
        local key = frame.Confirm
        frame.Confirm = nil
        if not key then return end
        Send(frame, MO.C.BEGIN, function()
            net.WriteString(key)
            net.WriteBool(true)
        end)
    end)
    go:Dock(FILL)
    go:DockMargin(S(10), 0, 0, 0)
    frame.ConfirmPanel = over
end

local function SyncButtons(frame)
    local snap = frame.Snapshot
    local btn = frame.Primary
    if snap.op then
        Set(btn, "Stop cutting", "secondary")
    elseif snap.phase == "alive" then
        Set(btn, "Let them go", "secondary")
    else
        Set(btn, "Dispose of the body", "danger")
    end
    if IsValid(frame.ConfirmPanel) then frame.ConfirmPanel:SetVisible(frame.Confirm ~= nil) end
end

local function PrimaryClick(frame)
    local snap = frame.Snapshot
    if (frame.NextPrimary or 0) > RealTime() then return end
    frame.NextPrimary = RealTime() + 0.6
    if snap.op then
        Send(frame, MO.C.ABORT)
    elseif snap.phase == "alive" then
        Send(frame, MO.C.RELEASE)
    else
        Send(frame, MO.C.DISPOSE)
    end
end

local function EndPress(frame, canvas)
    if not frame.MouseDown then return end
    frame.MouseDown = false
    if IsValid(canvas) then canvas:MouseCapture(false) end
    local sg = frame.Stage
    if not sg then return end
    local x, y = CursorBody(frame, canvas)
    Local[sg.kind](frame, sg, x, y, "release")
    Sample(frame, x, y, false, true)
end

function UI.Open(target, snap)
    if not IsValid(target) or not istable(snap) then return end
    if IsValid(UI.Frame) then
        UI.Frame.Target = nil
        UI.Frame:Remove()
    end
    for _, n in ipairs({ 13, 14, 15, 16, 17, 18, 20, 22, 24, 26 }) do Font(n, 120) end
    local frame = vgui.Create("XeninUI.Frame")
    UI.Frame = frame
    frame.Target = target
    frame.Snapshot = snap
    frame.Queue = {}
    frame.Damage = snap.op and snap.op.damage or 0
    frame:SetSize(math.min(S(1120), ScrW() - S(40)), math.min(S(720), ScrH() - S(40)))
    frame.MutinyMinSize = { S(980), S(640) }
    frame:Center()
    frame:SetTitle("Operating Table")
    frame:MakePopup()
    frame:SetAlpha(0)
    frame:AlphaTo(255, 0.18, 0)
    Header(frame)
    local body = frame:Add("Panel")
    body:Dock(FILL)
    body:DockMargin(S(16), 0, S(16), S(16))
    local side = vgui.Create("Panel", body)
    side:Dock(LEFT)
    side:SetWide(S(300))
    side:DockMargin(0, 0, S(10), 0)
    side:DockPadding(S(12), S(12), S(12), S(12))
    side.Paint = function(s, w, h)
        draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
    end
    local label = vgui.Create("Panel", side)
    label:Dock(TOP)
    label:SetTall(S(24))
    label:DockMargin(0, 0, 0, S(6))
    label.Paint = function(s, w, h)
        draw.SimpleText("Organs", Font(14, 120), S(2), h / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    for _, key in ipairs(MO.Order) do OrganRow(frame, side, key) end
    local note = vgui.Create("Panel", side)
    note:Dock(BOTTOM)
    note:SetTall(S(40))
    note.Paint = function(s, w, h)
        draw.SimpleText(Fit("Damage lowers the price. Organs drop if you die.", Font(13, 120), w), Font(13, 120), 0, h / 2 - S(8), C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(Fit("Sell them to the Organ Broker while they're fresh.", Font(13, 120), w), Font(13, 120), 0, h / 2 + S(10), C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    local detail = vgui.Create("Panel", body)
    detail:Dock(FILL)
    detail:DockPadding(S(12), S(12), S(12), S(12))
    detail.Paint = function(s, w, h)
        draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
    end
    local bar = vgui.Create("Panel", detail)
    bar:Dock(BOTTOM)
    bar:SetTall(S(40))
    bar:DockMargin(0, S(12), 0, 0)
    frame.Primary = Button(bar, "", "secondary", function()
        PrimaryClick(frame)
    end)
    frame.Primary:Dock(FILL)
    local canvas = vgui.Create("Panel", detail)
    canvas:Dock(FILL)
    frame.Canvas = canvas
    canvas.Paint = function(s, w, h)
        PaintCanvas(frame, s, w, h)
    end
    canvas.OnMousePressed = function(s, code)
        if code ~= MOUSE_LEFT or frame.Confirm then return end
        local sg = frame.Stage
        if not sg then
            if frame.HoverOrgan then Begin(frame, frame.HoverOrgan) end
            return
        end
        if StageTime(sg) < 0 then return end
        frame.MouseDown = true
        s:MouseCapture(true)
        local x, y = CursorBody(frame, s)
        Local[sg.kind](frame, sg, x, y, "press")
        Sample(frame, x, y, true, true)
    end
    canvas.OnMouseReleased = function(s, code)
        if code == MOUSE_LEFT then EndPress(frame, s) end
    end
    canvas.Think = function(s)
        local sg = frame.Stage
        local inside = s:IsHovered()
        if sg then
            s:SetCursor(inside and "blank" or "arrow")
            frame.HoverOrgan = nil
            if frame.MouseDown then
                if not input.IsMouseDown(MOUSE_LEFT) then
                    EndPress(frame, s)
                else
                    local x, y = CursorBody(frame, s)
                    Local[sg.kind](frame, sg, x, y, "move")
                    Sample(frame, x, y, true)
                end
            end
            if RealTime() - (frame.LastFlush or 0) >= 0.07 then Flush(frame) end
        else
            local key
            if inside and frame.View then
                key = OrganAt(CursorBody(frame, s))
                if key and not Available(frame, key) then key = nil end
            end
            frame.HoverOrgan = key
            s:SetCursor(key and "hand" or "arrow")
        end
    end
    BuildConfirm(frame, canvas)
    SyncButtons(frame)
    local baseThink = frame.Think
    frame.Think = function(s)
        if baseThink then baseThink(s) end
        local ply = LocalPlayer()
        local range = MO.Config.UseDistance + 40
        if not IsValid(s.Target) or not IsValid(ply) or not ply:Alive() or ply:GetPos():DistToSqr(s.Target:GetPos()) > range * range then
            s:Remove()
            return
        end
        SyncButtons(s)
    end
    frame.OnRemove = function(s)
        if UI.Frame == s then UI.Frame = nil end
        if IsValid(s.Target) then Send(s, MO.C.CLOSE) end
    end
    return frame
end

local function Current()
    local frame = UI.Frame
    if IsValid(frame) then return frame end
end

local function ClearStage(frame)
    frame.Stage = nil
    if frame.MouseDown and IsValid(frame.Canvas) then frame.Canvas:MouseCapture(false) end
    frame.MouseDown = false
    frame.Queue = {}
    frame.LastSample = nil
end

MO.On(MO.S.OPEN, function(data)
    UI.Open(data.table, data.snap)
end)

MO.On(MO.S.STATE, function(data)
    local frame = Current()
    if not frame then return end
    frame.Snapshot = data
    if not data.op then
        ClearStage(frame)
    else
        frame.Damage = math.max(Number(frame.Damage), Number(data.op.damage))
    end
end)

MO.On(MO.S.STAGE, function(data)
    local frame = Current()
    if not frame or not istable(data.p) then return end
    ClearStage(frame)
    local p = data.p
    local sg = { kind = data.kind, p = p, organ = data.organ, index = data.index, total = data.total, title = data.title, t0 = RealTime() + Number(data.lead), cool = {} }
    if sg.kind == "incision" then
        sg.cum = MO.PathCum(p.pts)
        sg.prog, sg.localProg, sg.nerveHit = 0, 0, {}
    elseif sg.kind == "clamp" then
        sg.active, sg.clamped, sg.burst, sg.clicks = {}, {}, {}, {}
    elseif sg.kind == "sever" then
        sg.cut, sg.slash = {}, {}
    elseif sg.kind == "saw" then
        sg.count = 0
    elseif sg.kind == "extract" then
        sg.x, sg.y, sg.held, sg.hitAt = p.sx, p.sy, false, {}
    end
    frame.Stage = sg
    frame.Damage = Number(data.dmg)
    frame.Confirm = nil
end)

MO.On(MO.S.PROMPT, function(data)
    local frame = Current()
    local sg = frame and frame.Stage
    if not sg or sg.kind ~= "clamp" then return end
    sg.active[data.id] = { x = Number(data.x), y = Number(data.y), at = RealTime(), window = Number(data.window), ang = math.Rand(0, math.pi * 2) }
    surface.PlaySound("physics/flesh/flesh_squishy_impact_hard" .. math.random(1, 4) .. ".wav")
end)

local EV = {}

function EV.progress(frame, sg, data)
    if sg.kind ~= "incision" then return end
    sg.prog = Number(data.s)
    if Number(sg.localProg) > sg.prog + 1 then sg.localProg = sg.prog end
end

function EV.twitch(frame, sg, data)
    if sg.kind == "incision" then sg.shift = { t = math.max(0, StageTime(sg)), dx = Number(data.dx), dy = Number(data.dy) } end
    frame.ShakeAt = RealTime()
    Flash(frame, "They flinched!", C.Heat)
end

function EV.nerve(frame, sg, data)
    if sg.kind == "incision" and data.idx then sg.nerveHit[data.idx] = true end
end

function EV.clamped(frame, sg, data)
    if sg.kind ~= "clamp" then return end
    local b = sg.active[data.id]
    if not b then return end
    sg.active[data.id] = nil
    sg.clamped[#sg.clamped + 1] = b
    surface.PlaySound("buttons/lever7.wav")
end

function EV.burst(frame, sg, data)
    if sg.kind ~= "clamp" then return end
    local b = sg.active[data.id]
    if not b then return end
    sg.active[data.id] = nil
    sg.burst[#sg.burst + 1] = b
end

function EV.cut(frame, sg, data)
    if sg.kind ~= "sever" then return end
    local ves = sg.p.vessels[data.idx]
    if not ves then return end
    sg.cut[data.idx] = MO.ZoneAt(ves, math.max(0, StageTime(sg)))
    surface.PlaySound("physics/flesh/flesh_squishy_impact_hard" .. math.random(1, 4) .. ".wav")
end

function EV.stroke(frame, sg, data)
    if sg.kind ~= "saw" then return end
    sg.count = Number(data.count)
    sg.lastStroke = RealTime()
end

function EV.jump(frame, sg, data)
    if sg.kind == "saw" then sg.lastStroke = RealTime() end
end

function EV.hit(frame, sg, data)
    if sg.kind == "extract" and data.idx then sg.hitAt[data.idx] = RealTime() end
end

function EV.drop(frame, sg, data)
    if sg.kind ~= "extract" then return end
    sg.held = false
    sg.x, sg.y = sg.p.sx, sg.p.sy
end

local QUIET = { progress = true, cut = true, clamped = true, stroke = true, grab = true, twitch = true }

MO.On(MO.S.EVENT, function(data)
    local frame = Current()
    if not frame then return end
    if data.kind == "confirm" then
        frame.Confirm = data.organ
        return
    end
    if data.dmg then frame.Damage = Number(data.dmg) end
    local sg = frame.Stage
    if data.kind == "abort" then
        ClearStage(frame)
        if data.text then Flash(frame, data.text, C.Heat) end
        return
    end
    if sg and EV[data.kind] then EV[data.kind](frame, sg, data) end
    if QUIET[data.kind] then return end
    if data.text then Flash(frame, data.text, C.Red) else frame.Hurt = RealTime() end
    surface.PlaySound("buttons/button10.wav")
end)

MO.On(MO.S.RESULT, function(data)
    local frame = Current()
    if not frame then return end
    ClearStage(frame)
    local def = MO.Organs[data.organ]
    if not def then return end
    if data.ruined then
        Flash(frame, def.name .. " ruined", C.Red)
        surface.PlaySound("buttons/button8.wav")
    else
        Flash(frame, def.name .. " taken. " .. tostring(data.grade) .. ", " .. Cash(data.value), C.Money)
        surface.PlaySound("buttons/button9.wav")
    end
end)

MO.On(MO.S.CLOSE, function(data)
    local frame = Current()
    if not frame then return end
    frame.Target = nil
    frame:Remove()
    if data.reason and notification and notification.AddLegacy then notification.AddLegacy(data.reason, NOTIFY_ERROR, 5) end
end)

if IsValid(UI.Frame) then UI.Frame:Remove() end

