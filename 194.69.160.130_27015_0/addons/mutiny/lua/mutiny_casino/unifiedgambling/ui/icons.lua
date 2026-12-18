-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/unifiedgambling/ui/icons.lua
UnifiedGambling.UI = UnifiedGambling.UI or {}
local UI = UnifiedGambling.UI

local function white(a)
    surface.SetDrawColor(255, 255, 255, a or 255)
end

local function cross(a, b, c)
    return (b[1] - a[1]) * (c[2] - a[2]) - (b[2] - a[2]) * (c[1] - a[1])
end

local function convex(pts)
    local n = #pts
    for i = 1, n do
        if cross(pts[i], pts[i % n + 1], pts[(i + 1) % n + 1]) < 0 then return false end
    end
    return true
end

local function inside(p, a, b, c)
    return cross(a, b, p) > 0 and cross(b, c, p) > 0 and cross(c, a, p) > 0
end

local function drawPoly(pts)
    local v = {}
    for i, p in ipairs(pts) do
        v[i] = { x = p[1], y = p[2], u = 0, v = 0 }
    end
    surface.DrawPoly(v)
end

local function poly(pts)
    local area = 0
    for i = 1, #pts do
        local p, q = pts[i], pts[i % #pts + 1]
        area = area + (p[1] * q[2] - q[1] * p[2])
    end
    if area < 0 then
        local rev = {}
        for i = #pts, 1, -1 do rev[#rev + 1] = pts[i] end
        pts = rev
    end
    draw.NoTexture()
    if #pts <= 3 or convex(pts) then return drawPoly(pts) end
    local ring = {}
    for i = 1, #pts do ring[i] = pts[i] end
    while #ring > 3 do
        local n, clipped = #ring, false
        for i = 1, n do
            local a, b, c = ring[(i - 2) % n + 1], ring[i], ring[i % n + 1]
            if cross(a, b, c) > 0 then
                local ear = true
                for j = 1, n do
                    local p = ring[j]
                    if p ~= a and p ~= b and p ~= c and inside(p, a, b, c) then
                        ear = false
                        break
                    end
                end
                if ear then
                    drawPoly({ a, b, c })
                    table.remove(ring, i)
                    clipped = true
                    break
                end
            end
        end
        if not clipped then break end
    end
    drawPoly(ring)
end

local function ellipse(cx, cy, rx, ry, segs)
    segs = segs or 48
    local pts = {}
    for i = 0, segs - 1 do
        local a = (i / segs) * math.pi * 2
        pts[#pts + 1] = { cx + math.cos(a) * rx, cy + math.sin(a) * ry }
    end
    poly(pts)
end

local function circle(cx, cy, r, segs)
    ellipse(cx, cy, r, r, segs)
end

local function fan(cx, cy, pts)
    for i = 1, #pts do
        local a = pts[i]
        local b = pts[i % #pts + 1]
        poly({ { cx, cy }, { a[1], a[2] }, { b[1], b[2] } })
    end
end

local function pline(x1, y1, x2, y2, wd)
    local dx, dy = x2 - x1, y2 - y1
    local l = math.sqrt(dx * dx + dy * dy)
    if l < 0.001 then return end
    local px, py = -dy / l * wd * 0.5, dx / l * wd * 0.5
    poly({ { x1 + px, y1 + py }, { x2 + px, y2 + py }, { x2 - px, y2 - py }, { x1 - px, y1 - py } })
end

local function coverOn()
    render.OverrideBlend(true, BLEND_SRC_ALPHA, BLEND_ONE_MINUS_SRC_ALPHA, BLENDFUNC_ADD,
        BLEND_ONE, BLEND_ONE_MINUS_SRC_ALPHA, BLENDFUNC_ADD)
end

local function punchOn()
    render.OverrideBlend(true, BLEND_ZERO, BLEND_ONE, BLENDFUNC_ADD,
        BLEND_ZERO, BLEND_ONE_MINUS_SRC_ALPHA, BLENDFUNC_ADD)
end

local function punchOff()
    coverOn()
end

local function seg(x1, y1, x2, y2, wd)
    local dx, dy = x2 - x1, y2 - y1
    local l = math.sqrt(dx * dx + dy * dy)
    if l < 0.001 then return end
    local ex, ey = dx / l * wd * 0.5, dy / l * wd * 0.5
    pline(x1 - ex, y1 - ey, x2 + ex, y2 + ey, wd)
end

local function ring(cx, cy, r1, r2, segs, a0, a1)
    segs = segs or 40
    a0 = a0 or 0
    a1 = a1 or math.pi * 2
    for i = 0, segs - 1 do
        local a = a0 + (a1 - a0) * i / segs
        local b = a0 + (a1 - a0) * (i + 1) / segs
        poly({
            { cx + math.cos(a) * r2, cy + math.sin(a) * r2 },
            { cx + math.cos(b) * r2, cy + math.sin(b) * r2 },
            { cx + math.cos(b) * r1, cy + math.sin(b) * r1 },
            { cx + math.cos(a) * r1, cy + math.sin(a) * r1 },
        })
    end
end

local function tray(S)
    local wd = S * 0.1
    seg(S * 0.12, S * 0.5, S * 0.12, S * 0.88, wd)
    seg(S * 0.12, S * 0.88, S * 0.88, S * 0.88, wd)
    seg(S * 0.88, S * 0.88, S * 0.88, S * 0.5, wd)
    seg(S * 0.12, S * 0.5, S * 0.27, S * 0.5, wd)
    seg(S * 0.73, S * 0.5, S * 0.88, S * 0.5, wd)
end

local painters = UI.VectorIcons or {}

painters.gatorhunters2 = function(S)
    local scale = S / 32
    local function polygon(points)
        local vertices = {}
        for i = 1, #points, 2 do
            vertices[#vertices + 1] = {points[i] * scale, points[i + 1] * scale}
        end
        poly(vertices)
    end
    local function jaw(rows)
        for i = 2, #rows do
            local a, b = rows[i - 1], rows[i]
            polygon({a[1], a[2], b[1], b[2], b[1], b[3], a[1], a[3]})
        end
    end
    white()
    jaw({{1,17,21},{4,13,23},{8,12,22},{10,8,21},{13,7,20},{16,10,20},
        {19,12,19},{23,13,19},{27,12,18},{29,10,17},{31,11,15}})
    jaw({{2,19,22},{5,20,24},{9,22,26},{13,24,27},{17,24,27},{22,22,26},
        {26,20,24},{29,18,21},{30,18,19}})
    polygon({12,19,15.5,18.7,14,23})
    polygon({18,18.2,21,17.9,19.3,21.6})
    polygon({24,17.7,26.8,17.1,25.4,20.4})
    punchOn()
    polygon({7.4,12.7,15.3,10.4,14.4,13.4,12.5,15.1,9.7,15.1})
    polygon({27.7,13.3,29.4,12.2,29.2,14,27.8,14.9})
    punchOff()
end

painters.deposit = function(S)
    white()
    tray(S)
    pline(S * 0.5, S * 0.04, S * 0.5, S * 0.5, S * 0.12)
    poly({ { S * 0.29, S * 0.44 }, { S * 0.71, S * 0.44 }, { S * 0.5, S * 0.7 } })
end

painters.withdraw = function(S)
    white()
    tray(S)
    pline(S * 0.5, S * 0.74, S * 0.5, S * 0.26, S * 0.12)
    poly({ { S * 0.29, S * 0.3 }, { S * 0.71, S * 0.3 }, { S * 0.5, S * 0.04 } })
end

painters.credits_history = function(S)
    white()
    local cx, cy = S * 0.5, S * 0.5
    ring(cx, cy, S * 0.35, S * 0.46, 48)
    seg(cx, cy, cx, S * 0.25, S * 0.1)
    seg(cx, cy, S * 0.68, S * 0.6, S * 0.1)
end

painters.credits_coin = function(S)
    white()
    local cx, cy = S * 0.5, S * 0.5
    ring(cx, cy, S * 0.37, S * 0.48, 48)
    circle(cx, cy, S * 0.27, 36)
end

painters.credits_other = function(S)
    white()
    local cx, cy = S * 0.5, S * 0.5
    ring(cx, cy, S * 0.3, S * 0.41, 36, math.rad(-60), math.rad(200))
    poly({ { S * 0.62, S * 0.02 }, { S * 0.88, S * 0.2 }, { S * 0.6, S * 0.36 } })
    circle(cx, cy, S * 0.1, 20)
end

painters.dice = function(S)
    draw.RoundedBox(S * 0.16, S * 0.08, S * 0.08, S * 0.84, S * 0.84, color_white)
    punchOn()
    white()
    local pr = S * 0.088
    for _, p in ipairs({ { 0.31, 0.31 }, { 0.69, 0.31 }, { 0.5, 0.5 }, { 0.31, 0.69 }, { 0.69, 0.69 } }) do
        circle(S * p[1], S * p[2], pr, 28)
    end
    punchOff()
end

painters.aviamasters = function(S)
    white()
    local function s(t)
        local o = {}
        for i, p in ipairs(t) do o[i] = { p[1] * S, p[2] * S } end
        return o
    end
    poly(s({ { 0.5, 0.04 }, { 0.585, 0.26 }, { 0.415, 0.26 } }))
    poly(s({ { 0.415, 0.24 }, { 0.585, 0.24 }, { 0.585, 0.74 }, { 0.415, 0.74 } }))
    poly(s({ { 0.415, 0.74 }, { 0.585, 0.74 }, { 0.55, 0.90 }, { 0.45, 0.90 } }))
    poly(s({ { 0.415, 0.36 }, { 0.415, 0.54 }, { 0.05, 0.66 }, { 0.05, 0.555 } }))
    poly(s({ { 0.585, 0.36 }, { 0.95, 0.555 }, { 0.95, 0.66 }, { 0.585, 0.54 } }))
    poly(s({ { 0.415, 0.76 }, { 0.415, 0.88 }, { 0.20, 0.945 }, { 0.20, 0.865 } }))
    poly(s({ { 0.585, 0.76 }, { 0.80, 0.865 }, { 0.80, 0.945 }, { 0.585, 0.88 } }))
    punchOn()
    white()
    poly(s({ { 0.462, 0.165 }, { 0.538, 0.165 }, { 0.552, 0.23 }, { 0.448, 0.23 } }))
    punchOff()
end

painters.chicken = function(S)
    white()
    local function s(t)
        local o = {}
        for i, p in ipairs(t) do o[i] = { p[1] * S, p[2] * S } end
        return o
    end
    poly(s({ { 0.34, 0.42 }, { 0.04, 0.14 }, { 0.28, 0.56 } }))
    poly(s({ { 0.37, 0.47 }, { 0.13, 0.05 }, { 0.32, 0.52 } }))
    poly(s({ { 0.33, 0.52 }, { 0.02, 0.34 }, { 0.30, 0.63 } }))
    ellipse(S * 0.52, S * 0.62, S * 0.30, S * 0.245)
    circle(S * 0.685, S * 0.45, S * 0.15)
    circle(S * 0.76, S * 0.315, S * 0.115)
    circle(S * 0.695, S * 0.19, S * 0.05, 20)
    circle(S * 0.765, S * 0.163, S * 0.05, 20)
    circle(S * 0.833, S * 0.19, S * 0.048, 20)
    poly(s({ { 0.868, 0.275 }, { 0.985, 0.315 }, { 0.868, 0.355 } }))
    circle(S * 0.862, S * 0.415, S * 0.052, 20)
    punchOn()
    white()
    circle(S * 0.80, S * 0.285, S * 0.034, 16)
    poly(s({ { 0.40, 0.56 }, { 0.66, 0.60 }, { 0.47, 0.75 } }))
    punchOff()
end

painters.rakeback = function(S)
    white()
    local cx, cy = S * 0.5, S * 0.53
    local pts = {}
    for i = 0, 9 do
        local r = (i % 2 == 0) and 0.47 or 0.195
        local a = math.rad(-90 + i * 36)
        pts[#pts + 1] = { cx + math.cos(a) * r * S, cy + math.sin(a) * r * S }
    end
    fan(cx, cy, pts)
end

painters.keno = function(S)
    local pad, gap = 0.12, 0.05
    local cell = (1 - pad * 2 - gap * 2) / 3
    local rad = math.max(2, math.Round(S * cell * 0.22))
    local lit = { [1] = true, [5] = true, [9] = true }
    for row = 0, 2 do
        for col = 0, 2 do
            local idx = row * 3 + col + 1
            local x = (pad + col * (cell + gap)) * S
            local y = (pad + row * (cell + gap)) * S
            draw.RoundedBox(rad, x, y, cell * S, cell * S, Color(255, 255, 255, lit[idx] and 255 or 82))
        end
    end
end

painters.blackjack = function(S)
    draw.RoundedBox(S * 0.07, S * 0.34, S * 0.08, S * 0.52, S * 0.70, Color(255, 255, 255, 110))
    draw.RoundedBox(S * 0.07, S * 0.12, S * 0.22, S * 0.52, S * 0.70, color_white)
    punchOn()
    white()
    local cx, cy = S * 0.38, S * 0.57
    poly({ { cx, cy - S * 0.17 }, { cx + S * 0.13, cy }, { cx, cy + S * 0.17 }, { cx - S * 0.13, cy } })
    local function pip(px, py, r)
        poly({ { px, py - r }, { px + r * 0.78, py }, { px, py + r }, { px - r * 0.78, py } })
    end
    pip(S * 0.185, S * 0.305, S * 0.05)
    pip(S * 0.575, S * 0.835, S * 0.05)
    punchOff()
end

painters.dragonshoard = function(S)
    white()
    poly({ { S * 0.26, S * 0.22 }, { S * 0.74, S * 0.22 }, { S * 0.92, S * 0.44 }, { S * 0.08, S * 0.44 } })
    poly({ { S * 0.08, S * 0.47 }, { S * 0.92, S * 0.47 }, { S * 0.5, S * 0.92 } })
    punchOn()
    white()
    pline(S * 0.35, S * 0.22, S * 0.24, S * 0.44, S * 0.02)
    pline(S * 0.65, S * 0.22, S * 0.76, S * 0.44, S * 0.02)
    pline(S * 0.30, S * 0.47, S * 0.485, S * 0.90, S * 0.02)
    pline(S * 0.70, S * 0.47, S * 0.515, S * 0.90, S * 0.02)
    punchOff()
    local cx, cy = S * 0.815, S * 0.135
    local pts = {}
    for i = 0, 7 do
        local r = (i % 2 == 0) and 0.105 or 0.038
        local a = math.rad(-90 + i * 45)
        pts[#pts + 1] = { cx + math.cos(a) * r * S, cy + math.sin(a) * r * S }
    end
    fan(cx, cy, pts)
end

painters.lesahur = function(S)
    white()
    poly({
        { S * 0.09, S * 0.09 }, { S * 0.35, S * 0.22 }, { S * 0.44, S * 0.17 },
        { S * 0.56, S * 0.17 }, { S * 0.65, S * 0.22 }, { S * 0.91, S * 0.09 },
        { S * 0.83, S * 0.39 }, { S * 0.90, S * 0.53 }, { S * 0.80, S * 0.73 },
        { S * 0.63, S * 0.88 }, { S * 0.50, S * 0.95 }, { S * 0.37, S * 0.88 },
        { S * 0.20, S * 0.73 }, { S * 0.10, S * 0.53 }, { S * 0.17, S * 0.39 }
    })
    punchOn()
    white()
    poly({ { S * 0.13, S * 0.17 }, { S * 0.31, S * 0.25 }, { S * 0.18, S * 0.33 } })
    poly({ { S * 0.87, S * 0.17 }, { S * 0.69, S * 0.25 }, { S * 0.82, S * 0.33 } })
    ellipse(S * 0.33, S * 0.50, S * 0.22, S * 0.14, 32)
    ellipse(S * 0.67, S * 0.50, S * 0.22, S * 0.14, 32)
    poly({
        { S * 0.43, S * 0.41 }, { S * 0.57, S * 0.41 }, { S * 0.62, S * 0.51 },
        { S * 0.55, S * 0.59 }, { S * 0.45, S * 0.59 }, { S * 0.38, S * 0.51 }
    })
    poly({ { S * 0.43, S * 0.68 }, { S * 0.57, S * 0.68 }, { S * 0.50, S * 0.76 } })
    pline(S * 0.50, S * 0.75, S * 0.50, S * 0.82, S * 0.025)
    pline(S * 0.50, S * 0.82, S * 0.43, S * 0.85, S * 0.025)
    pline(S * 0.50, S * 0.82, S * 0.57, S * 0.85, S * 0.025)
    punchOff()
    white()
    ellipse(S * 0.33, S * 0.49, S * 0.075, S * 0.040, 24)
    ellipse(S * 0.67, S * 0.49, S * 0.075, S * 0.040, 24)
end

painters.fishingtime = function(S)
    white()
    ellipse(S * 0.43, S * 0.53, S * 0.31, S * 0.20, 44)
    poly({
        { S * 0.17, S * 0.42 }, { S * 0.03, S * 0.25 }, { S * 0.08, S * 0.53 },
        { S * 0.03, S * 0.81 }, { S * 0.18, S * 0.65 }
    })
    poly({ { S * 0.38, S * 0.35 }, { S * 0.53, S * 0.16 }, { S * 0.57, S * 0.39 } })
    poly({ { S * 0.38, S * 0.70 }, { S * 0.53, S * 0.88 }, { S * 0.57, S * 0.66 } })
    seg(S * 0.72, S * 0.12, S * 0.90, S * 0.12, S * 0.055)
    seg(S * 0.90, S * 0.12, S * 0.90, S * 0.57, S * 0.055)
    punchOn()
    white()
    circle(S * 0.57, S * 0.48, S * 0.045, 20)
    punchOff()
    white()
    seg(S * 0.90, S * 0.57, S * 0.82, S * 0.68, S * 0.052)
    seg(S * 0.82, S * 0.68, S * 0.76, S * 0.61, S * 0.052)
end

painters.sweetrush = function(S)
    white()
    pline(S * 0.51, S * 0.51, S * 0.20, S * 0.94, S * 0.085)
    circle(S * 0.59, S * 0.35, S * 0.30, 48)
    punchOn()
    white()
    ring(S * 0.59, S * 0.35, S * 0.17, S * 0.215, 32, 0, math.pi * 1.7)
    circle(S * 0.59, S * 0.35, S * 0.075, 20)
    punchOff()
end

painters.olympus = function(S)
    white()
    poly({ { S * 0.58, S * 0.03 }, { S * 0.76, S * 0.03 }, { S * 0.50, S * 0.56 }, { S * 0.18, S * 0.56 } })
    poly({ { S * 0.50, S * 0.40 }, { S * 0.84, S * 0.40 }, { S * 0.34, S * 0.97 }, { S * 0.42, S * 0.56 } })
end

painters.plinko_halloween = function(S)
    white()
    ellipse(S * 0.5, S * 0.38, S * 0.31, S * 0.26, 36)
    pline(S * 0.5, S * 0.15, S * 0.56, S * 0.04, S * 0.065)
    punchOn()
    white()
    poly({{S * 0.30, S * 0.32}, {S * 0.43, S * 0.32}, {S * 0.38, S * 0.43}})
    poly({{S * 0.57, S * 0.32}, {S * 0.70, S * 0.32}, {S * 0.62, S * 0.43}})
    poly({{S * 0.31, S * 0.48}, {S * 0.47, S * 0.51}, {S * 0.51, S * 0.46}, {S * 0.57, S * 0.52}, {S * 0.70, S * 0.47}, {S * 0.60, S * 0.58}, {S * 0.42, S * 0.58}})
    punchOff()
    white()
    for row = 0, 1 do
        for column = 0, row + 2 do circle(S * (0.27 - row * 0.10 + column * 0.23), S * (0.76 + row * 0.17), S * 0.045, 16) end
    end
end

local iconMats = {}
local bakeQueue = {}

local function rtSizeFor(size)
    local want = math.max(32, size * 2)
    local s = 32
    while s < want and s < 512 do s = s * 2 end
    return s
end

local function bake(id, s)
    local name = "ug_vicon3_" .. id .. "_" .. s
    local tex = GetRenderTargetEx(name, s, s, RT_SIZE_NO_CHANGE, MATERIAL_RT_DEPTH_NONE,
        bit.bor(4, 8, 256), 0, IMAGE_FORMAT_BGRA8888)
    render.PushRenderTarget(tex)
    render.OverrideAlphaWriteEnable(true, true)
    render.Clear(255, 255, 255, 0)
    cam.Start2D()
    coverOn()
    local ok = pcall(painters[id], s)
    render.OverrideBlend(false)
    cam.End2D()
    render.OverrideAlphaWriteEnable(false)
    render.PopRenderTarget()
    if not ok then return false end
    return CreateMaterial(name .. "_m", "UnlitGeneric", {
        ["$basetexture"] = name,
        ["$translucent"] = "1",
        ["$vertexcolor"] = "1",
        ["$vertexalpha"] = "1",
    })
end

hook.Add("PreRender", "UnifiedGambling.VectorIconBake", function()
    if next(bakeQueue) == nil then return end
    local jobs = bakeQueue
    bakeQueue = {}
    for key, job in pairs(jobs) do
        iconMats[key] = bake(job[1], job[2])
    end
end)

hook.Add("OnScreenSizeChanged", "UnifiedGambling.VectorIconRebake", function()
    iconMats = {}
end)

UI.VectorIcons = painters

function UI.HasVectorIcon(id)
    return painters[id] ~= nil
end

function UI.DrawGameIcon(id, x, y, size, panel, color)
    if painters[id] then
        local s = rtSizeFor(size)
        local key = id .. "_" .. s
        local mat = iconMats[key]
        if mat == nil then
            bakeQueue[key] = bakeQueue[key] or {id, s}
            return
        end
        if not mat then return end
        color = color or color_white
        surface.SetMaterial(mat)
        surface.SetDrawColor(color.r, color.g, color.b, color.a or 255)
        surface.DrawTexturedRect(x, y, size, size)
        return
    end
    if panel and XeninUI and XeninUI.DrawIcon then
        XeninUI:DrawIcon(x, y, size, size, panel, color or color_white)
    end
end

function UI.DownloadGameIcon(panel, id)
    if painters[id] then return end
    local iconId = UI.GameIcon and UI.GameIcon(id)
    if iconId and XeninUI and XeninUI.DownloadIcon then
        XeninUI:DownloadIcon(panel, iconId)
    end
end

function UI.DrawSidebarIcon(id, panel, w, h)
    local size = h - 32
    UI.DrawGameIcon(id, 16, 16, size, panel, color_white)
end

painters.roulette = function(S)
    local cx, cy = S * 0.5, S * 0.5

    white()
    circle(cx, cy, S * 0.47, 44)
    punchOn()
    white()
    circle(cx, cy, S * 0.35, 40)
    punchOff()

    white()
    for i = 0, 3 do
        local a = math.rad(i * 45)
        pline(cx - math.cos(a) * S * 0.42, cy - math.sin(a) * S * 0.42,
            cx + math.cos(a) * S * 0.42, cy + math.sin(a) * S * 0.42, S * 0.052)
    end
    circle(cx, cy, S * 0.17, 28)

    punchOn()
    white()
    circle(cx, cy, S * 0.082, 20)
    circle(cx + math.cos(math.rad(-55)) * S * 0.41, cy + math.sin(math.rad(-55)) * S * 0.41, S * 0.072, 18)
    punchOff()
end

painters.baccarat = function(S)
    local r = S * 0.195

    local function ring(cx, cy)
        white()
        circle(cx, cy, r, 30)
        punchOn()
        white()
        circle(cx, cy, r * 0.50, 24)
        punchOff()
    end

    ring(S * 0.28, S * 0.28)
    ring(S * 0.72, S * 0.28)
    ring(S * 0.28, S * 0.72)

    white()
    pline(S * 0.57, S * 0.87, S * 0.87, S * 0.57, S * 0.085)
end

painters.moremummy = function(S)
    white()
    poly({ { S * 0.44, S * 0.09 }, { S * 0.56, S * 0.09 }, { S * 0.60, S * 0.20 }, { S * 0.40, S * 0.20 } })
    poly({ { S * 0.50, S * 0.19 }, { S * 0.71, S * 0.30 }, { S * 0.73, S * 0.55 }, { S * 0.63, S * 0.83 }, { S * 0.50, S * 0.91 }, { S * 0.37, S * 0.83 }, { S * 0.27, S * 0.55 }, { S * 0.29, S * 0.30 } })
    pline(S * 0.31, S * 0.36, S * 0.13, S * 0.30, S * 0.045)
    pline(S * 0.29, S * 0.55, S * 0.11, S * 0.56, S * 0.045)
    pline(S * 0.33, S * 0.73, S * 0.17, S * 0.83, S * 0.045)
    pline(S * 0.69, S * 0.36, S * 0.87, S * 0.30, S * 0.045)
    pline(S * 0.71, S * 0.55, S * 0.89, S * 0.56, S * 0.045)
    pline(S * 0.67, S * 0.73, S * 0.83, S * 0.83, S * 0.045)
    punchOn()
    white()
    pline(S * 0.50, S * 0.23, S * 0.50, S * 0.87, S * 0.035)
    punchOff()
end

painters.duelatdawn = function(S)
    white()
    fan(S * 0.5, S * 0.44, {
        { S * 0.20, S * 0.65 }, { S * 0.28, S * 0.25 },
        { S * 0.40, S * 0.20 }, { S * 0.50, S * 0.27 },
        { S * 0.60, S * 0.20 }, { S * 0.72, S * 0.25 },
        { S * 0.80, S * 0.65 },
    })
    ellipse(S * 0.5, S * 0.68, S * 0.47, S * 0.14, 40)
    punchOn()
    white()
    pline(S * 0.29, S * 0.55, S * 0.71, S * 0.55, S * 0.055)
    punchOff()
end

painters.miamimayhem = function(S)
    white()
    circle(S * 0.79, S * 0.24, S * 0.13, 28)
    poly({{S * 0.35, S * 0.92}, {S * 0.49, S * 0.92}, {S * 0.54, S * 0.58}, {S * 0.51, S * 0.29}, {S * 0.45, S * 0.30}, {S * 0.45, S * 0.58}})
    poly({{S * 0.49, S * 0.32}, {S * 0.32, S * 0.10}, {S * 0.09, S * 0.12}, {S * 0.30, S * 0.22}})
    poly({{S * 0.49, S * 0.32}, {S * 0.24, S * 0.22}, {S * 0.04, S * 0.36}, {S * 0.28, S * 0.32}})
    poly({{S * 0.49, S * 0.32}, {S * 0.24, S * 0.35}, {S * 0.14, S * 0.57}, {S * 0.34, S * 0.42}})
    poly({{S * 0.49, S * 0.32}, {S * 0.55, S * 0.08}, {S * 0.74, S * 0.04}, {S * 0.63, S * 0.20}})
    poly({{S * 0.49, S * 0.32}, {S * 0.74, S * 0.31}, {S * 0.90, S * 0.48}, {S * 0.67, S * 0.39}})
    poly({{S * 0.49, S * 0.32}, {S * 0.68, S * 0.43}, {S * 0.67, S * 0.62}, {S * 0.57, S * 0.44}})
    pline(S * 0.16, S * 0.93, S * 0.90, S * 0.93, S * 0.07)
end

do
    local body = { { 0.45, 0.41 }, { 0.55, 0.41 }, { 0.585, 0.5 }, { 0.57, 0.66 }, { 0.5, 0.74 }, { 0.43, 0.66 }, { 0.415, 0.5 } }
    local sides = {
        { { 0.44, 0.44 }, { 0.445, 0.31 }, { 0.49, 0.42 } },
        { { 0.43, 0.46 }, { 0.31, 0.37 }, { 0.3, 0.66 }, { 0.43, 0.6 } },
        { { 0.32, 0.37 }, { 0.19, 0.31 }, { 0.17, 0.6 }, { 0.31, 0.56 } },
        { { 0.2, 0.31 }, { 0.04, 0.37 }, { 0.06, 0.53 }, { 0.18, 0.52 } }
    }
    painters.levampire = function(S)
        surface.SetDrawColor(255, 255, 255, 255)
        local points = {}
        for i, p in ipairs(body) do points[i] = { S * p[1], S * p[2] } end
        poly(points)
        for _, shape in ipairs(sides) do
            local left, right = {}, {}
            for i, p in ipairs(shape) do
                left[i] = { S * p[1], S * p[2] }
                right[i] = { S * (1 - p[1]), S * p[2] }
            end
            poly(left)
            poly(right)
        end
    end
end

painters.lefisherman = function(S)
    surface.SetDrawColor(255, 255, 255, 255)
    for i = 0, 13 do
        local a, b = math.pi * (1 + i / 14), math.pi * (1 + (i + 1) / 14)
        poly({
            { S * (0.5 + math.cos(a) * 0.37), S * (0.6 + math.sin(a) * 0.27) }, { S * (0.5 + math.cos(b) * 0.37), S * (0.6 + math.sin(b) * 0.27) },
            { S * (0.5 + math.cos(b) * 0.32), S * (0.6 + math.sin(b) * 0.22) }, { S * (0.5 + math.cos(a) * 0.32), S * (0.6 + math.sin(a) * 0.22) }
        })
    end
    poly({ { S * 0.12, S * 0.60 }, { S * 0.88, S * 0.60 }, { S * 0.77, S * 0.96 }, { S * 0.23, S * 0.96 } })
    poly({ { S * 0.45, S * 0.61 }, { S * 0.57, S * 0.61 }, { S * 0.58, S * 0.36 }, { S * 0.47, S * 0.36 } })
    poly({ { S * 0.47, S * 0.38 }, { S * 0.24, S * 0.06 }, { S * 0.525, S * 0.22 } })
    poly({ { S * 0.58, S * 0.38 }, { S * 0.525, S * 0.22 }, { S * 0.81, S * 0.06 } })
end

do
    local function disc(cx, cy, r)
        local points = {}
        for i = 0, 23 do
            local a = i / 24 * math.pi * 2
            points[#points + 1] = { cx + math.cos(a) * r, cy + math.sin(a) * r }
        end
        poly(points)
    end
    painters.leprechaun = function(S)
        surface.SetDrawColor(255, 255, 255, 255)
        local cx, cy = S * 0.5, S * 0.44
        local d, o, r = S * 0.2, S * 0.085, S * 0.125
        for i = 0, 2 do
            local a = -math.pi / 2 + i * math.pi * 2 / 3
            local ux, uy = math.cos(a), math.sin(a)
            local vx, vy = -uy, ux
            local ax, ay = cx + ux * d + vx * o, cy + uy * d + vy * o
            local bx, by = cx + ux * d - vx * o, cy + uy * d - vy * o
            disc(ax, ay, r)
            disc(bx, by, r)
            poly({ { cx, cy }, { ax + vx * r, ay + vy * r }, { bx - vx * r, by - vy * r } })
        end
        poly({ { S * 0.47, S * 0.5 }, { S * 0.53, S * 0.5 }, { S * 0.66, S * 0.95 }, { S * 0.6, S * 0.96 } })
    end
end

do
    local body = { { 0.16, 0.5 }, { 0.26, 0.37 }, { 0.42, 0.29 }, { 0.6, 0.3 }, { 0.72, 0.4 }, { 0.76, 0.5 }, { 0.72, 0.6 }, { 0.6, 0.7 }, { 0.42, 0.71 }, { 0.26, 0.63 } }
    local tail = { { 0.72, 0.5 }, { 0.92, 0.32 }, { 0.88, 0.5 }, { 0.92, 0.68 } }
    local fin = { { 0.38, 0.31 }, { 0.48, 0.17 }, { 0.58, 0.3 } }
    painters.bigbass = function(S)
        surface.SetDrawColor(255, 255, 255, 255)
        for _, shape in ipairs({ body, tail, fin }) do
            local points = {}
            for i, p in ipairs(shape) do points[i] = { S * p[1], S * p[2] } end
            poly(points)
        end
        punchOn()
        white()
        circle(S * 0.27, S * 0.46, math.max(1, S * 0.04), 16)
        punchOff()
    end
end

do
    local foot = { { 0.05, 0.82 }, { 0.1, 0.72 }, { 0.3, 0.67 }, { 0.82, 0.65 }, { 0.95, 0.72 }, { 0.96, 0.81 }, { 0.9, 0.86 }, { 0.12, 0.86 } }
    local head = { { 0.08, 0.82 }, { 0.1, 0.58 }, { 0.18, 0.5 }, { 0.27, 0.56 }, { 0.32, 0.74 } }
    local stalks = { { { 0.13, 0.56 }, { 0.17, 0.55 }, { 0.12, 0.27 }, { 0.08, 0.28 } }, { { 0.2, 0.55 }, { 0.24, 0.56 }, { 0.29, 0.28 }, { 0.25, 0.27 } } }
    local function scaled(shape, S)
        local points = {}
        for i, p in ipairs(shape) do points[i] = { S * p[1], S * p[2] } end
        return points
    end
    local function dot(S, cx, cy, r)
        local points = {}
        for i = 1, 32 do
            local a = (i - 1) / 32 * math.pi * 2
            points[i] = { S * (cx + math.cos(a) * r), S * (cy + math.sin(a) * r) }
        end
        poly(points)
    end
    painters.ganjasnail = function(S)
        surface.SetDrawColor(255, 255, 255, 255)
        poly(scaled(foot, S))
        poly(scaled(head, S))
        for _, stalk in ipairs(stalks) do poly(scaled(stalk, S)) end
        dot(S, 0.1, 0.25, 0.055)
        dot(S, 0.27, 0.25, 0.055)
        dot(S, 0.6, 0.43, 0.27)
        surface.SetDrawColor(0, 0, 0, 255)
        dot(S, 0.575, 0.455, 0.195)
        surface.SetDrawColor(255, 255, 255, 255)
        dot(S, 0.555, 0.475, 0.14)
        surface.SetDrawColor(0, 0, 0, 255)
        dot(S, 0.54, 0.49, 0.085)
        surface.SetDrawColor(255, 255, 255, 255)
        dot(S, 0.53, 0.5, 0.04)
    end
end

painters.lepharaoh = function(S)
    surface.SetDrawColor(255, 255, 255, 255)
    local cx, cy, n = S * 0.5, S * 0.27, 32
    local outer, inner = {}, {}
    for i = 0, n do
        local a = i / n * math.pi * 2
        local c, s = math.cos(a), math.sin(a)
        local k = s > 0 and 1 - 0.32 * s or 1
        outer[i] = { cx + c * S * 0.165 * k, cy + s * S * 0.2 }
        inner[i] = { cx + c * S * 0.085 * k, cy + s * S * 0.12 }
    end
    for i = 0, n - 1 do poly({ outer[i], outer[i + 1], inner[i + 1], inner[i] }) end
    poly({ { S * 0.14, S * 0.43 }, { S * 0.45, S * 0.475 }, { S * 0.45, S * 0.565 }, { S * 0.14, S * 0.61 } })
    poly({ { S * 0.86, S * 0.43 }, { S * 0.86, S * 0.61 }, { S * 0.55, S * 0.565 }, { S * 0.55, S * 0.475 } })
    poly({ { S * 0.45, S * 0.45 }, { S * 0.55, S * 0.45 }, { S * 0.63, S * 0.93 }, { S * 0.37, S * 0.93 } })
end

do
    local painters = UI.VectorIcons

    local cos, sin, pi, sqrt = math.cos, math.sin, math.pi, math.sqrt

    local function white(a)
        surface.SetDrawColor(255, 255, 255, a or 255)
    end

    local function poly(pts)
        local area = 0
        for i = 1, #pts do
            local p, q = pts[i], pts[i % #pts + 1]
            area = area + (p[1] * q[2] - q[1] * p[2])
        end
        local v = {}
        if area < 0 then
            for i = #pts, 1, -1 do v[#v + 1] = {x = pts[i][1], y = pts[i][2], u = 0, v = 0} end
        else
            for i, p in ipairs(pts) do v[i] = {x = p[1], y = p[2], u = 0, v = 0} end
        end
        draw.NoTexture()
        surface.DrawPoly(v)
    end

    local function ellipse(cx, cy, rx, ry, segs)
        segs = segs or 40
        local pts = {}
        for i = 0, segs - 1 do
            local a = i / segs * pi * 2
            pts[#pts + 1] = {cx + cos(a) * rx, cy + sin(a) * ry}
        end
        poly(pts)
    end

    local function circle(cx, cy, r, segs)
        ellipse(cx, cy, r, r, segs)
    end

    local function ring(cx, cy, r1, r2, segs, a0, a1)
        segs, a0, a1 = segs or 40, a0 or 0, a1 or pi * 2
        for i = 0, segs - 1 do
            local a, b = a0 + (a1 - a0) * i / segs, a0 + (a1 - a0) * (i + 1) / segs
            poly({{cx + cos(a) * r2, cy + sin(a) * r2}, {cx + cos(b) * r2, cy + sin(b) * r2}, {cx + cos(b) * r1, cy + sin(b) * r1}, {cx + cos(a) * r1, cy + sin(a) * r1}})
        end
    end

    local function seg(x1, y1, x2, y2, wd, cap)
        local dx, dy = x2 - x1, y2 - y1
        local l = sqrt(dx * dx + dy * dy)
        if l < 0.001 then return end
        local ex, ey = 0, 0
        if cap then ex, ey = dx / l * wd * 0.5, dy / l * wd * 0.5 end
        local px, py = -dy / l * wd * 0.5, dx / l * wd * 0.5
        poly({{x1 - ex + px, y1 - ey + py}, {x2 + ex + px, y2 + ey + py}, {x2 + ex - px, y2 + ey - py}, {x1 - ex - px, y1 - ey - py}})
    end

    local function fan(cx, cy, pts)
        for i = 1, #pts do
            local a, b = pts[i], pts[i % #pts + 1]
            poly({{cx, cy}, {a[1], a[2]}, {b[1], b[2]}})
        end
    end

    local function star(cx, cy, ro, ri, n)
        local pts = {}
        for i = 0, n * 2 - 1 do
            local r = i % 2 == 0 and ro or ri
            local a = -pi / 2 + i * pi / n
            pts[#pts + 1] = {cx + cos(a) * r, cy + sin(a) * r}
        end
        fan(cx, cy, pts)
    end

    local function punchOn()
        render.OverrideBlend(true, BLEND_ZERO, BLEND_ONE, BLENDFUNC_ADD, BLEND_ZERO, BLEND_ONE_MINUS_SRC_ALPHA, BLENDFUNC_ADD)
    end

    local function punchOff()
        render.OverrideBlend(true, BLEND_SRC_ALPHA, BLEND_ONE_MINUS_SRC_ALPHA, BLENDFUNC_ADD, BLEND_ONE, BLEND_ONE_MINUS_SRC_ALPHA, BLENDFUNC_ADD)
    end

    painters.coinflip = function(S)
        white()
        ring(S * 0.5, S * 0.5, S * 0.36, S * 0.46, 48)
        circle(S * 0.5, S * 0.5, S * 0.29, 40)
        punchOn()
        white()
        seg(S * 0.5, S * 0.33, S * 0.5, S * 0.67, S * 0.08, true)
        punchOff()
    end

    painters.crash = function(S)
        white()
        seg(S * 0.08, S * 0.86, S * 0.36, S * 0.58, S * 0.1, true)
        seg(S * 0.36, S * 0.58, S * 0.52, S * 0.7, S * 0.1, true)
        seg(S * 0.52, S * 0.7, S * 0.8, S * 0.3, S * 0.1, true)
        poly({{S * 0.62, S * 0.2}, {S * 0.93, S * 0.1}, {S * 0.88, S * 0.42}})
    end

    painters.jackpot = function(S)
        white()
        poly({{S * 0.1, S * 0.46}, {S * 0.9, S * 0.46}, {S * 0.8, S * 0.9}, {S * 0.2, S * 0.9}})
        circle(S * 0.32, S * 0.34, S * 0.13, 28)
        circle(S * 0.62, S * 0.3, S * 0.15, 28)
        circle(S * 0.48, S * 0.17, S * 0.11, 24)
        punchOn()
        white()
        seg(S * 0.1, S * 0.56, S * 0.9, S * 0.56, S * 0.05)
        punchOff()
    end

    painters.plinko = function(S)
        white()
        circle(S * 0.5, S * 0.14, S * 0.1, 24)
        for row = 0, 2 do
            for col = 0, row + 1 do
                local x = S * (0.5 - (row + 1) * 0.13 + col * 0.26)
                circle(x, S * (0.42 + row * 0.2), S * 0.055, 16)
            end
        end
    end

    painters.mines = function(S)
        white()
        circle(S * 0.44, S * 0.6, S * 0.32, 40)
        seg(S * 0.62, S * 0.34, S * 0.74, S * 0.2, S * 0.08)
        star(S * 0.8, S * 0.13, S * 0.12, S * 0.045, 4)
        punchOn()
        white()
        circle(S * 0.34, S * 0.5, S * 0.07, 16)
        punchOff()
    end

    painters.russianroulette = function(S)
        white()
        circle(S * 0.5, S * 0.5, S * 0.46, 48)
        punchOn()
        white()
        for i = 0, 5 do
            local a = -pi / 2 + i * pi / 3
            circle(S * 0.5 + cos(a) * S * 0.25, S * 0.5 + sin(a) * S * 0.25, S * 0.1, 20)
        end
        circle(S * 0.5, S * 0.5, S * 0.06, 14)
        punchOff()
    end

    painters.hub_home = function(S)
        white()
        poly({{S * 0.5, S * 0.08}, {S * 0.94, S * 0.46}, {S * 0.06, S * 0.46}})
        poly({{S * 0.16, S * 0.44}, {S * 0.84, S * 0.44}, {S * 0.84, S * 0.92}, {S * 0.16, S * 0.92}})
        punchOn()
        white()
        poly({{S * 0.41, S * 0.6}, {S * 0.59, S * 0.6}, {S * 0.59, S * 0.92}, {S * 0.41, S * 0.92}})
        punchOff()
    end

    painters.hub_star = function(S)
        white()
        star(S * 0.5, S * 0.54, S * 0.48, S * 0.2, 5)
    end

    painters.hub_clock = function(S)
        white()
        ring(S * 0.5, S * 0.5, S * 0.35, S * 0.46, 48)
        seg(S * 0.5, S * 0.52, S * 0.5, S * 0.24, S * 0.1, true)
        seg(S * 0.5, S * 0.52, S * 0.7, S * 0.62, S * 0.1, true)
    end

    painters.hub_slots = function(S)
        white()
        draw.RoundedBox(S * 0.12, S * 0.04, S * 0.16, S * 0.92, S * 0.68, color_white)
        punchOn()
        white()
        for i = 0, 2 do
            draw.RoundedBox(S * 0.05, S * (0.13 + i * 0.26), S * 0.28, S * 0.22, S * 0.44, color_white)
        end
        punchOff()
        white()
        for i = 0, 2 do
            circle(S * (0.24 + i * 0.26), S * 0.5, S * 0.06, 16)
        end
    end

    painters.hub_originals = function(S)
        white()
        star(S * 0.42, S * 0.56, S * 0.4, S * 0.12, 4)
        star(S * 0.8, S * 0.2, S * 0.18, S * 0.06, 4)
    end

    painters.hub_tables = function(S)
        white()
        draw.RoundedBox(S * 0.08, S * 0.36, S * 0.06, S * 0.5, S * 0.68, Color(255, 255, 255, 110))
        draw.RoundedBox(S * 0.08, S * 0.14, S * 0.24, S * 0.5, S * 0.68, color_white)
        punchOn()
        white()
        poly({{S * 0.39, S * 0.42}, {S * 0.5, S * 0.58}, {S * 0.39, S * 0.74}, {S * 0.28, S * 0.58}})
        punchOff()
    end

    painters.hub_pvp = function(S)
        white()
        seg(S * 0.14, S * 0.14, S * 0.76, S * 0.76, S * 0.1, true)
        seg(S * 0.86, S * 0.14, S * 0.24, S * 0.76, S * 0.1, true)
        seg(S * 0.62, S * 0.9, S * 0.9, S * 0.62, S * 0.1, true)
        seg(S * 0.38, S * 0.9, S * 0.1, S * 0.62, S * 0.1, true)
    end

    painters.hub_trophy = function(S)
        white()
        poly({{S * 0.22, S * 0.08}, {S * 0.78, S * 0.08}, {S * 0.72, S * 0.42}, {S * 0.5, S * 0.58}, {S * 0.28, S * 0.42}})
        ring(S * 0.22, S * 0.26, S * 0.09, S * 0.16, 20, pi * 0.5, pi * 1.5)
        ring(S * 0.78, S * 0.26, S * 0.09, S * 0.16, 20, -pi * 0.5, pi * 0.5)
        poly({{S * 0.44, S * 0.56}, {S * 0.56, S * 0.56}, {S * 0.58, S * 0.76}, {S * 0.42, S * 0.76}})
        draw.RoundedBox(S * 0.04, S * 0.26, S * 0.78, S * 0.48, S * 0.14, color_white)
    end

    painters.hub_history = function(S)
        white()
        for i = 0, 2 do
            local y = S * (0.2 + i * 0.3)
            circle(S * 0.14, y, S * 0.08, 16)
            draw.RoundedBox(S * 0.05, S * 0.32, y - S * 0.06, S * 0.6, S * 0.12, color_white)
        end
    end

    painters.hub_search = function(S)
        white()
        ring(S * 0.42, S * 0.42, S * 0.24, S * 0.34, 40)
        seg(S * 0.64, S * 0.64, S * 0.9, S * 0.9, S * 0.13, true)
    end

    painters.hub_lock = function(S)
        white()
        ring(S * 0.5, S * 0.42, S * 0.17, S * 0.27, 24, pi, pi * 2)
        poly({{S * 0.23, S * 0.42}, {S * 0.33, S * 0.42}, {S * 0.33, S * 0.5}, {S * 0.23, S * 0.5}})
        poly({{S * 0.67, S * 0.42}, {S * 0.77, S * 0.42}, {S * 0.77, S * 0.5}, {S * 0.67, S * 0.5}})
        draw.RoundedBox(S * 0.08, S * 0.14, S * 0.46, S * 0.72, S * 0.48, color_white)
        punchOn()
        white()
        circle(S * 0.5, S * 0.66, S * 0.07, 16)
        seg(S * 0.5, S * 0.66, S * 0.5, S * 0.8, S * 0.06)
        punchOff()
    end

    painters.hub_play = function(S)
        white()
        poly({{S * 0.22, S * 0.1}, {S * 0.9, S * 0.5}, {S * 0.22, S * 0.9}})
    end

    painters.hub_left = function(S)
        white()
        seg(S * 0.66, S * 0.14, S * 0.32, S * 0.5, S * 0.14, true)
        seg(S * 0.32, S * 0.5, S * 0.66, S * 0.86, S * 0.14, true)
    end

    painters.hub_right = function(S)
        white()
        seg(S * 0.34, S * 0.14, S * 0.68, S * 0.5, S * 0.14, true)
        seg(S * 0.68, S * 0.5, S * 0.34, S * 0.86, S * 0.14, true)
    end

    painters.hub_down = function(S)
        white()
        seg(S * 0.14, S * 0.34, S * 0.5, S * 0.68, S * 0.14, true)
        seg(S * 0.5, S * 0.68, S * 0.86, S * 0.34, S * 0.14, true)
    end

    painters.hub_close = function(S)
        white()
        seg(S * 0.18, S * 0.18, S * 0.82, S * 0.82, S * 0.12, true)
        seg(S * 0.82, S * 0.18, S * 0.18, S * 0.82, S * 0.12, true)
    end

    painters.hub_pip = function(S)
        white()
        draw.RoundedBox(S * 0.1, S * 0.04, S * 0.14, S * 0.92, S * 0.72, color_white)
        punchOn()
        white()
        draw.RoundedBox(S * 0.05, S * 0.13, S * 0.23, S * 0.74, S * 0.54, color_white)
        punchOff()
        white()
        draw.RoundedBox(S * 0.05, S * 0.48, S * 0.47, S * 0.34, S * 0.25, color_white)
    end

    painters.hub_volume = function(S)
        white()
        poly({{S * 0.06, S * 0.36}, {S * 0.26, S * 0.36}, {S * 0.26, S * 0.64}, {S * 0.06, S * 0.64}})
        poly({{S * 0.24, S * 0.36}, {S * 0.52, S * 0.14}, {S * 0.52, S * 0.86}, {S * 0.24, S * 0.64}})
        ring(S * 0.52, S * 0.5, S * 0.14, S * 0.23, 14, -pi * 0.28, pi * 0.28)
        ring(S * 0.52, S * 0.5, S * 0.32, S * 0.41, 18, -pi * 0.28, pi * 0.28)
    end

    painters.hub_user = function(S)
        white()
        circle(S * 0.5, S * 0.3, S * 0.2, 28)
        ellipse(S * 0.5, S * 0.94, S * 0.38, S * 0.36, 32)
    end

    painters.hub_shield = function(S)
        white()
        poly({{S * 0.5, S * 0.04}, {S * 0.9, S * 0.18}, {S * 0.86, S * 0.56}, {S * 0.5, S * 0.96}, {S * 0.14, S * 0.56}, {S * 0.1, S * 0.18}})
        punchOn()
        white()
        seg(S * 0.3, S * 0.5, S * 0.45, S * 0.65, S * 0.09, true)
        seg(S * 0.45, S * 0.65, S * 0.72, S * 0.36, S * 0.09, true)
        punchOff()
    end

    painters.hub_cash = function(S)
        white()
        draw.RoundedBox(S * 0.1, S * 0.04, S * 0.22, S * 0.92, S * 0.56, color_white)
        punchOn()
        white()
        ring(S * 0.5, S * 0.5, S * 0.1, S * 0.17, 24)
        circle(S * 0.17, S * 0.5, S * 0.05, 12)
        circle(S * 0.83, S * 0.5, S * 0.05, 12)
        punchOff()
    end

    painters.hub_filter = function(S)
        white()
        poly({{S * 0.06, S * 0.12}, {S * 0.94, S * 0.12}, {S * 0.6, S * 0.52}, {S * 0.4, S * 0.52}})
        poly({{S * 0.4, S * 0.5}, {S * 0.6, S * 0.5}, {S * 0.6, S * 0.8}, {S * 0.4, S * 0.92}})
    end

    painters.hub_grid = function(S)
        white()
        for r = 0, 1 do
            for c = 0, 1 do
                draw.RoundedBox(S * 0.08, S * (0.08 + c * 0.46), S * (0.08 + r * 0.46), S * 0.38, S * 0.38, color_white)
            end
        end
    end

    painters.hub_list = function(S)
        white()
        for i = 0, 2 do
            draw.RoundedBox(S * 0.05, S * 0.08, S * (0.14 + i * 0.28), S * 0.84, S * 0.16, color_white)
        end
    end

    painters.hub_help = function(S)
        white()
        ring(S * 0.5, S * 0.5, S * 0.36, S * 0.46, 48)
        ring(S * 0.5, S * 0.4, S * 0.08, S * 0.17, 18, pi, pi * 2.4)
        seg(S * 0.5, S * 0.55, S * 0.5, S * 0.62, S * 0.09)
        circle(S * 0.5, S * 0.74, S * 0.055, 12)
    end
end

