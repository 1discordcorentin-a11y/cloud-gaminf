-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/vault/cl_vault.lua
UnifiedVault = UnifiedVault or {}
UnifiedVault.PAYOUT_THRESHOLD = 200000000
UnifiedVault.PD_COUP_THRESHOLD = 100000000
UnifiedVault.BankTotal = UnifiedVault.BankTotal or 0
UnifiedVault.PDTotal = UnifiedVault.PDTotal or 0

function UnifiedVault.GetBank()
    return UnifiedVault.BankTotal or 0
end

function UnifiedVault.GetPD()
    return UnifiedVault.PDTotal or 0
end

function UnifiedVault.GetThreshold(mode)
    if mode == "pd" then return UnifiedVault.PD_COUP_THRESHOLD end
    return UnifiedVault.PAYOUT_THRESHOLD
end

net.Receive("UnifiedVault_Sync", function()
    UnifiedVault.BankTotal = net.ReadDouble()
    UnifiedVault.PDTotal = net.ReadDouble()
end)

local carry
if IsValid(UnifiedVault.HeistPanel) then
    carry = { endTime = UnifiedVault.HeistPanel.EndTime, window = UnifiedVault.HeistPanel.Window }
    if MutinyHUD and MutinyHUD.BannerRelease then MutinyHUD.BannerRelease(UnifiedVault.HeistPanel) end
    UnifiedVault.HeistPanel:Remove()
elseif UnifiedVault._intro and UnifiedVault._intro.endTime then
    carry = { endTime = UnifiedVault._intro.endTime, window = UnifiedVault._intro.window }
end
UnifiedVault.HeistPanel = nil
UnifiedVault._intro = nil
UnifiedVault._result = nil

local C_GREEN = Color(46, 204, 113)
local C_RED = Color(244, 67, 54)
local C_WARN = Color(255, 150, 150)
local C_TEXT = Color(240, 242, 246)
local C_SUB = Color(204, 208, 216)
local C_LINE = Color(210, 210, 210)

local S0 = Color(12, 13, 17)
local S1 = Color(23, 25, 31)
local S2 = Color(34, 37, 45)
local S3 = Color(46, 50, 60)
local S4 = Color(64, 70, 84)
local S5 = Color(94, 102, 120)
local S6 = Color(140, 149, 168)
local G0 = Color(98, 71, 32)
local G1 = Color(146, 108, 50)
local G2 = Color(206, 164, 92)
local G3 = Color(243, 212, 146)

local T = { DARK = 1.0, BLOW = 3.0, REVEAL = 3.5, HOLD = 6.0, DONE = 7.4 }
local RT = { IN = 0.5, HOLD = 3.6, DONE = 5.2 }
local RT_CRACK = { IN = 0.4, HOLD = 4.4, DONE = 6.2, BLOW = 0.3 }

local function fmtMoney(v)
    if DarkRP and DarkRP.formatMoney then return DarkRP.formatMoney(math.floor(v)) end
    return "$" .. string.Comma(math.floor(v))
end

local function jcf(n, s)
    return "JobCreator:" .. math.Clamp(math.Round(n * s), 6, 100)
end

local function ease4(t)
    t = math.Clamp(t, 0, 1)
    return 1 - (1 - t) ^ 4
end

local function easeBack(t)
    t = math.Clamp(t, 0, 1)
    local c1 = 1.70158
    local c3 = c1 + 1
    return 1 + c3 * (t - 1) ^ 3 + c1 * (t - 1) ^ 2
end

local textCol = Color(255, 255, 255, 255)
local shadowCol = Color(0, 0, 0, 255)

local function tint(c, a)
    textCol.r, textCol.g, textCol.b, textCol.a = c.r, c.g, c.b, math.Clamp((c.a or 255) * a, 0, 255)
    return textCol
end

local function shadowed(text, font, x, y, c, a, ax, dist, strength)
    if a <= 0.003 then return end
    shadowCol.a = math.Clamp(255 * a * (strength or 0.8), 0, 255)
    draw.SimpleText(text, font, x + dist, y + dist, shadowCol, ax, TEXT_ALIGN_CENTER)
    draw.SimpleText(text, font, x, y, tint(c, a), ax, TEXT_ALIGN_CENTER)
end

local function tracked(text, font, x, y, c, a, track, dist)
    if a <= 0.003 then return end
    surface.SetFont(font)
    local widths, total = {}, 0
    for i = 1, #text do
        local w = surface.GetTextSize(string.sub(text, i, i))
        widths[i] = w
        total = total + w
    end
    total = total + track * (#text - 1)
    local px = x - total * 0.5
    for i = 1, #text do
        local ch = string.sub(text, i, i)
        if ch ~= " " then
            shadowed(ch, font, px, y, c, a, TEXT_ALIGN_LEFT, dist)
        end
        px = px + widths[i] + track
    end
end

local function segmented(parts, font, x, y, a, dist)
    if a <= 0.003 then return end
    surface.SetFont(font)
    local total = 0
    for i = 1, #parts do
        parts[i].w = surface.GetTextSize(parts[i][1])
        total = total + parts[i].w
    end
    local px = x - total * 0.5
    for i = 1, #parts do
        shadowed(parts[i][1], font, px, y, parts[i][2], a, TEXT_ALIGN_LEFT, dist, 0.7)
        px = px + parts[i].w
    end
end

local matSmoke = Material("particle/smokesprites_0001")
local matGradU = Material("vgui/gradient-u")
local logoMat = Material("icons/mutiny.png", "smooth mips")
local logoOK = logoMat and not logoMat:IsError()

local billRT, billMat
local bills, shards, wheels, fire, smoke, sparks, flecks, emitters = {}, {}, {}, {}, {}, {}, {}, {}

local function clearFX()
    bills, shards, wheels, fire, smoke, sparks, flecks, emitters = {}, {}, {}, {}, {}, {}, {}, {}
end

local function makeFonts()
    surface.CreateFont("UVHeist.Bill", { font = "Georgia", size = 48, weight = 700, antialias = true })
    surface.CreateFont("UVHeist.BillCorner", { font = "Georgia", size = 16, weight = 700, antialias = true })
end
makeFonts()

local function buildBill()
    billRT = GetRenderTarget("uvheist_bill_v4", 192, 96)
    billMat = billMat or CreateMaterial("uvheist_bill_v4_mat", "UnlitGeneric", {
        ["$basetexture"] = billRT:GetName(),
        ["$translucent"] = "1",
        ["$vertexalpha"] = "1",
        ["$vertexcolor"] = "1",
    })
    render.PushRenderTarget(billRT)
    render.OverrideAlphaWriteEnable(true, true)
    render.Clear(0, 0, 0, 0, true, true)
    cam.Start2D()
        draw.RoundedBox(9, 6, 9, 180, 82, Color(0, 0, 0, 70))
        draw.RoundedBox(9, 3, 3, 186, 84, Color(63, 133, 89))
        draw.RoundedBox(9, 3, 3, 186, 40, Color(255, 255, 255, 16))
        draw.RoundedBox(7, 11, 11, 170, 68, Color(118, 196, 148))
        draw.RoundedBox(6, 15, 15, 162, 60, Color(56, 124, 82))
        draw.RoundedBox(28, 67, 16, 58, 58, Color(96, 168, 121))
        draw.RoundedBox(25, 71, 20, 50, 50, Color(72, 144, 98))
        if logoOK then
            surface.SetMaterial(logoMat)
            surface.SetDrawColor(245, 240, 210, 255)
            surface.DrawTexturedRect(72, 21, 48, 48)
        else
            draw.SimpleText("$", "UVHeist.Bill", 96, 45, Color(240, 232, 192), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        draw.SimpleText("$", "UVHeist.BillCorner", 28, 24, Color(234, 226, 184), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("$", "UVHeist.BillCorner", 164, 66, Color(234, 226, 184), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    cam.End2D()
    render.OverrideAlphaWriteEnable(false)
    render.PopRenderTarget()
end

local function paintBlend()
    render.OverrideBlend(true, BLEND_SRC_ALPHA, BLEND_ONE_MINUS_SRC_ALPHA, BLENDFUNC_ADD, BLEND_ONE, BLEND_ONE_MINUS_SRC_ALPHA, BLENDFUNC_ADD)
end

local function circ(x, y, r, c)
    draw.RoundedBox(r, x - r, y - r, r * 2, r * 2, c)
end

local function fill(pts, c)
    local area = 0
    for i = 1, #pts do
        local p, q = pts[i], pts[i % #pts + 1]
        area = area + (p[1] * q[2] - q[1] * p[2])
    end
    local v = {}
    if area < 0 then
        for i = #pts, 1, -1 do v[#v + 1] = { x = pts[i][1], y = pts[i][2], u = 0, v = 0 } end
    else
        for i = 1, #pts do v[i] = { x = pts[i][1], y = pts[i][2], u = 0, v = 0 } end
    end
    surface.SetDrawColor(c.r, c.g, c.b, c.a or 255)
    draw.NoTexture()
    surface.DrawPoly(v)
end

local function band(cx, cy, r0, r1, c, a0, a1, segs)
    a0, a1 = a0 or 0, a1 or math.pi * 2
    segs = segs or 96
    surface.SetDrawColor(c.r, c.g, c.b, c.a or 255)
    draw.NoTexture()
    for i = 0, segs - 1 do
        local t0 = a0 + (a1 - a0) * i / segs
        local t1 = a0 + (a1 - a0) * (i + 1) / segs
        local c0, s0, c1, s1 = math.cos(t0), math.sin(t0), math.cos(t1), math.sin(t1)
        surface.DrawPoly({
            { x = cx + c0 * r1, y = cy + s0 * r1, u = 0, v = 0 },
            { x = cx + c1 * r1, y = cy + s1 * r1, u = 0, v = 0 },
            { x = cx + c1 * r0, y = cy + s1 * r0, u = 0, v = 0 },
            { x = cx + c0 * r0, y = cy + s0 * r0, u = 0, v = 0 },
        })
    end
end

local function sheen(cx, cy, r, a, c)
    c = c or color_white
    local v = {}
    for i = 0, 63 do
        local t = i / 64 * math.pi * 2
        local y = cy + math.sin(t) * r
        v[#v + 1] = { x = cx + math.cos(t) * r, y = y, u = 0.5, v = math.Clamp((y - (cy - r)) / (r * 1.4), 0, 1) }
    end
    surface.SetMaterial(matGradU)
    surface.SetDrawColor(c.r, c.g, c.b, a)
    surface.DrawPoly(v)
end

local function hex(x, y, r, rot, c)
    local pts = {}
    for i = 0, 5 do
        local t = math.rad(rot + i * 60)
        pts[#pts + 1] = { x + math.cos(t) * r, y + math.sin(t) * r }
    end
    fill(pts, c)
end

local function raised(x, y, r, d, lo, hi, face)
    circ(x - d, y - d * 1.3, r, hi)
    circ(x + d, y + d * 1.3, r, lo)
    circ(x, y, r - d * 1.1, face)
end

local function sunken(x, y, r, d, lo, hi, face)
    circ(x - d, y - d * 1.3, r, lo)
    circ(x + d, y + d * 1.3, r, hi)
    circ(x, y, r - d * 1.1, face)
end

local PARTS = {}

PARTS.frame = { extent = 3.2, paint = function(cx, cy, u)
    circ(cx, cy + 0.08 * u, 1.49 * u, Color(0, 0, 0, 30))
    circ(cx, cy + 0.06 * u, 1.44 * u, Color(0, 0, 0, 62))

    for _, sy in ipairs({ -1, 1 }) do
        local hy = cy + sy * 0.52 * u
        draw.RoundedBox(0.03 * u, cx + 1.1 * u, hy - 0.09 * u, 0.3 * u, 0.18 * u, S0)
        draw.RoundedBox(0.025 * u, cx + 1.1 * u, hy - 0.072 * u, 0.28 * u, 0.144 * u, S3)
        draw.RoundedBox(0.09 * u, cx + 1.29 * u, hy - 0.225 * u, 0.18 * u, 0.45 * u, S0)
        draw.RoundedBox(0.075 * u, cx + 1.305 * u, hy - 0.21 * u, 0.15 * u, 0.42 * u, S4)
        draw.RoundedBox(0.02 * u, cx + 1.325 * u, hy - 0.17 * u, 0.04 * u, 0.34 * u, S6)
        draw.RoundedBox(0.015 * u, cx + 1.415 * u, hy - 0.17 * u, 0.028 * u, 0.34 * u, S2)
        draw.RoundedBox(0, cx + 1.305 * u, hy - 0.016 * u, 0.15 * u, 0.032 * u, S1)
    end

    circ(cx, cy, 1.4 * u, S0)
    raised(cx, cy, 1.385 * u, 0.012 * u, S1, S5, S3)
    sheen(cx, cy, 1.36 * u, 30)
    sunken(cx, cy, 1.1 * u, 0.012 * u, S0, S4, S2)
    circ(cx, cy, 1.05 * u, S0)

    for i = 0, 7 do
        local t = math.rad(i * 45 + 22.5)
        local bx, by = cx + math.cos(t) * 1.228 * u, cy + math.sin(t) * 1.228 * u
        circ(bx + 0.008 * u, by + 0.012 * u, 0.064 * u, Color(0, 0, 0, 110))
        hex(bx, by, 0.062 * u, 17 + i * 23, S1)
        hex(bx, by, 0.05 * u, 17 + i * 23, S5)
        circ(bx + 0.006 * u, by + 0.008 * u, 0.03 * u, S3)
        circ(bx, by, 0.026 * u, S4)
    end
end }

PARTS.door = { extent = 2.1, paint = function(cx, cy, u)
    raised(cx, cy, 1.0 * u, 0.012 * u, S0, S5, S2)
    circ(cx, cy, 0.945 * u, G0)
    raised(cx, cy, 0.94 * u, 0.006 * u, G1, G3, G2)
    sheen(cx, cy, 0.93 * u, 70, G3)
    sunken(cx, cy, 0.868 * u, 0.008 * u, S0, S4, S2)
    sheen(cx, cy, 0.85 * u, 22)
    circ(cx + 0.012 * u, cy + 0.018 * u, 0.61 * u, Color(0, 0, 0, 90))
    raised(cx, cy, 0.6 * u, 0.01 * u, S1, S5, S3)
    sheen(cx, cy, 0.585 * u, 26)
end }

PARTS.wheel = { extent = 1.4, paint = function(cx, cy, u)
    local function spoke(t, w0, w1, r0, r1, c)
        local ca, sa = math.cos(t), math.sin(t)
        local nx, ny = -sa, ca
        fill({
            { cx + ca * r0 * u + nx * w0 * u, cy + sa * r0 * u + ny * w0 * u },
            { cx + ca * r1 * u + nx * w1 * u, cy + sa * r1 * u + ny * w1 * u },
            { cx + ca * r1 * u - nx * w1 * u, cy + sa * r1 * u - ny * w1 * u },
            { cx + ca * r0 * u - nx * w0 * u, cy + sa * r0 * u - ny * w0 * u },
        }, c)
    end

    for k = 0, 4 do
        local t = math.rad(-90 + k * 72)
        spoke(t, 0.062, 0.046, 0.05, 0.6, S0)
    end
    band(cx, cy, 0.41 * u, 0.515 * u, S0)
    for k = 0, 4 do
        local t = math.rad(-90 + k * 72)
        spoke(t, 0.048, 0.034, 0.05, 0.58, S4)
        spoke(t, 0.014, 0.01, 0.1, 0.56, S6)
    end
    band(cx, cy, 0.425 * u, 0.5 * u, S4)
    band(cx, cy, 0.452 * u, 0.468 * u, S6)
    for k = 0, 4 do
        local t = math.rad(-90 + k * 72)
        local kx, ky = cx + math.cos(t) * 0.6 * u, cy + math.sin(t) * 0.6 * u
        circ(kx, ky, 0.068 * u, S0)
        circ(kx, ky, 0.056 * u, G1)
        circ(kx, ky, 0.043 * u, G2)
        circ(kx, ky, 0.02 * u, G3)
    end
    circ(cx, cy, 0.17 * u, S0)
    circ(cx, cy, 0.155 * u, S4)
    circ(cx, cy, 0.118 * u, G0)
    circ(cx, cy, 0.106 * u, G2)
    circ(cx, cy, 0.052 * u, G3)
end }

PARTS.hole = { extent = 2.1, paint = function(cx, cy, u)
    circ(cx, cy, 1.05 * u, S0)
    local rr = 0.64 * u
    draw.RoundedBox(0, cx - rr, cy - rr, rr * 2, rr * 2, Color(33, 29, 25))
    local gy = cy + 0.2 * u
    for row = 0, 3 do
        for col = -4, 3 do
            local bx = cx + (col * 0.15 + 0.012) * u
            local by = cy - 0.62 * u + row * 0.2 * u
            draw.RoundedBox(0.012 * u, bx, by, 0.136 * u, 0.18 * u, Color(46, 41, 35))
            draw.RoundedBox(0.006 * u, bx + 0.05 * u, by + 0.08 * u, 0.036 * u, 0.018 * u, Color(92, 78, 52))
        end
    end
    draw.RoundedBox(0, cx - rr, gy, rr * 2, rr, Color(22, 19, 16))
    draw.RoundedBox(0, cx - rr, gy, rr * 2, 0.02 * u, Color(58, 50, 40))

    local function bar(x, y)
        local w, h, d = 0.17 * u, 0.062 * u, 0.034 * u
        fill({ { x - w * 0.5, y }, { x + w * 0.5, y }, { x + w * 0.42, y - h }, { x - w * 0.42, y - h } }, G1)
        fill({ { x - w * 0.42, y - h }, { x + w * 0.42, y - h }, { x + w * 0.36, y - h - d }, { x - w * 0.36, y - h - d } }, G3)
        fill({ { x - w * 0.46, y - 0.006 * u }, { x + w * 0.46, y - 0.006 * u }, { x + w * 0.4, y - h + 0.006 * u }, { x - w * 0.4, y - h + 0.006 * u } }, G2)
    end
    local base = gy + 0.19 * u
    for i = -1, 1 do bar(cx + i * 0.18 * u, base) end
    for i = 0, 1 do bar(cx + (i - 0.5) * 0.18 * u, base - 0.096 * u) end
    bar(cx, base - 0.192 * u)

    local function stack(x, y, n)
        for i = 0, n - 1 do
            local sy = y - i * 0.064 * u
            draw.RoundedBox(0.008 * u, x - 0.1 * u, sy - 0.058 * u, 0.2 * u, 0.058 * u, Color(40, 92, 60))
            draw.RoundedBox(0.008 * u, x - 0.1 * u, sy - 0.058 * u, 0.2 * u, 0.02 * u, Color(94, 164, 118))
            draw.RoundedBox(0, x - 0.022 * u, sy - 0.058 * u, 0.044 * u, 0.058 * u, Color(220, 210, 180))
        end
    end
    stack(cx - 0.44 * u, base, 3)
    stack(cx + 0.44 * u, base, 2)

    local steps = { { 0.64, 0.7, Color(9, 9, 12) }, { 0.7, 0.78, Color(13, 14, 17) }, { 0.78, 0.86, Color(17, 18, 22) }, { 0.86, 0.94, Color(21, 23, 28) }, { 0.94, 1.0, Color(26, 28, 34) } }
    for _, st in ipairs(steps) do band(cx, cy, st[1] * u, st[2] * u, st[3]) end
    band(cx, cy, 0.64 * u, 1.0 * u, Color(0, 0, 0, 120), math.rad(200), math.rad(340), 40)
    band(cx, cy, 1.0 * u, 1.05 * u, S1)
end }

PARTS.rim = { extent = 2.1, paint = function(cx, cy, u)
    band(cx, cy, 1.0 * u, 1.05 * u, Color(255, 255, 255, 255))
    band(cx, cy, 0.975 * u, 1.0 * u, Color(255, 255, 255, 90))
end }

local baked = {}

local function partSize(part, rad)
    return math.Clamp(math.ceil(PARTS[part].extent * rad * 2 / 32) * 32, 64, 1024)
end

local function bakePart(part, n)
    local p = PARTS[part]
    local name = "uvheist2_" .. part .. "_" .. n
    local rt = GetRenderTargetEx(name, n, n, RT_SIZE_NO_CHANGE, MATERIAL_RT_DEPTH_NONE, bit.bor(4, 8, 256), 0, IMAGE_FORMAT_BGRA8888)
    if not rt then return false end
    render.PushRenderTarget(rt)
    render.OverrideAlphaWriteEnable(true, true)
    render.Clear(0, 0, 0, 0)
    cam.Start2D()
    paintBlend()
    local ok, err = pcall(p.paint, n * 0.5, n * 0.5, n / p.extent)
    render.OverrideBlend(false)
    cam.End2D()
    render.OverrideAlphaWriteEnable(false)
    render.PopRenderTarget()
    if not ok then
        ErrorNoHalt("[UVHeist] " .. part .. ": " .. tostring(err) .. "\n")
        return false
    end
    return CreateMaterial(name .. "_m", "UnlitGeneric", {
        ["$basetexture"] = name,
        ["$translucent"] = "1",
        ["$vertexcolor"] = "1",
        ["$vertexalpha"] = "1",
    })
end

local function partMat(part, rad, noBake)
    local n = partSize(part, rad)
    local key = part .. n
    local m = baked[key]
    if m == nil then
        if noBake then return nil end
        m = bakePart(part, n)
        baked[key] = m
    end
    return m or nil
end

local function premul(on)
    if on then
        render.OverrideBlend(true, BLEND_ONE, BLEND_ONE_MINUS_SRC_ALPHA, BLENDFUNC_ADD)
    else
        render.OverrideBlend(false)
    end
end

local function sprite(mat, x, y, size, rot, a, r, g, b, ws)
    if not mat or a <= 0.003 then return end
    surface.SetMaterial(mat)
    surface.SetDrawColor((r or 255) * a, (g or 255) * a, (b or 255) * a, 255 * a)
    surface.DrawTexturedRectRotated(x, y, size * (ws or 1), size, rot or 0)
end

local function drawVault(cx, cy, rad, a, spin, open, heat, scale)
    if a <= 0.003 then return end
    local fm = partMat("frame", rad)
    local dm = not open and partMat("door", rad)
    local wm = not open and partMat("wheel", rad)
    local hm = open and partMat("hole", rad)
    local rm = open and heat > 0.01 and partMat("rim", rad)
    local r = rad * (scale or 1)
    premul(true)
    sprite(fm, cx, cy, r * 3.2, 0, a)
    if open then
        sprite(hm, cx, cy, r * 2.1, 0, a)
        if rm then
            sprite(rm, cx, cy, r * 2.1, 0, a * heat ^ 1.5, 255, 110 + 130 * heat, 40 + 110 * heat * heat)
        end
    else
        sprite(dm, cx, cy, r * 2.1, 0, a)
        sprite(wm, cx + r * 0.03, cy + r * 0.05, r * 1.4, -spin, a * 0.55, 0, 0, 0)
        sprite(wm, cx, cy, r * 1.4, -spin, a)
    end
    premul(false)
end

local function drawVaultIcon(mats, x, y, r, spin, a)
    if not mats then return end
    local fm, dm, wm = mats[1], mats[2], mats[3]
    if not (fm and dm and wm) then return end
    local m = surface.GetAlphaMultiplier and surface.GetAlphaMultiplier() or 1
    local k = a * m
    premul(true)
    surface.SetMaterial(fm)
    surface.SetDrawColor(255 * k, 255 * k, 255 * k, 255 * a)
    surface.DrawTexturedRectRotated(x, y, r * 3.2, r * 3.2, 0)
    surface.SetMaterial(dm)
    surface.DrawTexturedRectRotated(x, y, r * 2.1, r * 2.1, 0)
    surface.SetMaterial(wm)
    surface.SetDrawColor(0, 0, 0, 255 * a * 0.55)
    surface.DrawTexturedRectRotated(x + r * 0.03, y + r * 0.05, r * 1.4, r * 1.4, -spin)
    surface.SetDrawColor(255 * k, 255 * k, 255 * k, 255 * a)
    surface.DrawTexturedRectRotated(x, y, r * 1.4, r * 1.4, -spin)
    premul(false)
end

local function spawnBill(cx, cy, rad, power)
    local s = ScrH() / 1080
    local t = math.rad(-90 + math.Rand(-68, 68))
    local spd = math.Rand(420, 1000) * s * power
    bills[#bills + 1] = {
        x = cx + math.Rand(-0.42, 0.42) * rad,
        y = cy + math.Rand(-0.3, 0.3) * rad,
        vx = math.cos(t) * spd,
        vy = math.sin(t) * spd,
        w = math.Rand(36, 50) * s,
        rot = math.Rand(0, 360),
        rotSpd = math.Rand(-240, 240),
        flip = math.Rand(0, 360),
        flipSpd = math.Rand(150, 420) * (math.random() < 0.5 and -1 or 1),
        sway = math.Rand(0, math.pi * 2),
        swaySpd = math.Rand(1.3, 2.7),
        swayAmp = math.Rand(20, 52) * s,
        drag = math.Rand(2.3, 3.3),
        fall = math.Rand(110, 180) * s,
        born = CurTime(),
        life = math.Rand(3.4, 5.0),
    }
end

local function spawnShards(cx, cy, rad)
    local s = ScrH() / 1080
    local ct = CurTime()
    local n = math.random(6, 8)
    local base = math.Rand(0, math.pi * 2)
    local rays, cracks = {}, {}
    for i = 1, n do
        rays[i] = base + (i - 1) / n * math.pi * 2 + math.Rand(-0.2, 0.2) * math.pi / n
    end
    for i = 1, n do
        local t = rays[i]
        local j1 = t + math.Rand(-0.09, 0.09)
        local j2 = t + math.Rand(-0.07, 0.07)
        local sr = math.Rand(0.5, 0.64)
        cracks[i] = {
            { math.cos(t) * 0.1, math.sin(t) * 0.1 },
            { math.cos(j1) * 0.34, math.sin(j1) * 0.34 },
            { math.cos(j2) * sr, math.sin(j2) * sr },
            { math.cos(t), math.sin(t) },
        }
    end

    local function add(poly)
        local mx, my = 0, 0
        for _, p in ipairs(poly) do mx, my = mx + p[1], my + p[2] end
        mx, my = mx / #poly, my / #poly
        local pts = {}
        for j, p in ipairs(poly) do
            pts[j] = { p[1] - mx, p[2] - my, 0.5 + p[1] / 2.1, 0.5 + p[2] / 2.1 }
        end
        local d = math.sqrt(mx * mx + my * my)
        local dir = d > 0.05 and math.atan2(my, mx) or math.Rand(0, math.pi * 2)
        local spd = (math.Rand(200, 380) + d * math.Rand(280, 560)) * s
        local tilt = math.Rand(0, math.pi)
        shards[#shards + 1] = {
            pts = pts,
            u = 0.5 + mx / 2.1,
            v = 0.5 + my / 2.1,
            x = cx + mx * rad,
            y = cy + my * rad,
            vx = math.cos(dir) * spd,
            vy = math.sin(dir) * spd - math.Rand(140, 360) * s,
            grav = math.Rand(1150, 1650) * s,
            rot = 0,
            rotSpd = math.Rand(-360, 360),
            ax = math.cos(tilt),
            ay = math.sin(tilt),
            flip = 0,
            flipSpd = math.Rand(-480, 480),
            born = ct,
            life = math.Rand(1.0, 1.6),
            rad = rad,
        }
    end

    for i = 1, n do
        local c1, c2 = cracks[i], cracks[i % n + 1]
        local a1, a2 = rays[i], rays[i % n + 1]
        if a2 <= a1 then a2 = a2 + math.pi * 2 end
        local mid = { (c1[3][1] + c2[3][1]) * 0.5, (c1[3][2] + c2[3][2]) * 0.5 }
        local k = math.Rand(0.94, 1.08)
        mid[1], mid[2] = mid[1] * k, mid[2] * k

        add({ c1[1], c1[2], c1[3], mid, c2[3], c2[2], c2[1] })

        local outer = { c1[3], c1[4] }
        local steps = math.max(2, math.ceil((a2 - a1) / (math.pi / 14)))
        for j = 1, steps - 1 do
            local t = a1 + (a2 - a1) * j / steps
            outer[#outer + 1] = { math.cos(t), math.sin(t) }
        end
        outer[#outer + 1] = c2[4]
        outer[#outer + 1] = c2[3]
        outer[#outer + 1] = mid
        add(outer)
    end
end

local function spawnFire(cx, cy, rad, n)
    local s = ScrH() / 1080
    local ct = CurTime()
    for i = 1, n do
        local plume = i % 3 == 0
        local t = math.Rand(0, math.pi * 2)
        local spd = (plume and math.Rand(520, 900) or math.Rand(120, 420)) * s
        local off = rad * math.Rand(0, 0.45)
        fire[#fire + 1] = {
            x = cx + math.cos(t) * off,
            y = cy + math.sin(t) * off,
            vx = math.cos(t) * spd,
            vy = math.sin(t) * spd - math.Rand(30, 140) * s,
            drag = math.Rand(3.6, 5.8),
            size = rad * (plume and math.Rand(0.2, 0.34) or math.Rand(0.32, 0.6)),
            grow = math.Rand(1.2, 2.2),
            rot = math.Rand(0, 360),
            rotSpd = math.Rand(-70, 70),
            born = ct + math.Rand(0, 0.05),
            life = math.Rand(0.26, 0.48),
        }
    end
end

local function spawnSmoke(cx, cy, rad, n, spread)
    local s = ScrH() / 1080
    local ct = CurTime()
    for _ = 1, n do
        local t = math.Rand(0, math.pi * 2)
        local spd = math.Rand(30, 260) * s * (spread or 1)
        local off = rad * math.Rand(0, 0.55)
        smoke[#smoke + 1] = {
            x = cx + math.cos(t) * off,
            y = cy + math.sin(t) * off,
            vx = math.cos(t) * spd,
            vy = math.sin(t) * spd - math.Rand(30, 110) * s,
            drag = math.Rand(1.2, 2.2),
            size = rad * math.Rand(0.42, 0.9),
            grow = math.Rand(1.0, 2.2),
            rot = math.Rand(0, 360),
            rotSpd = math.Rand(-40, 40),
            born = ct + math.Rand(0, 0.2),
            life = math.Rand(1.5, 2.8),
            shade = math.Rand(0, 1),
        }
    end
end

local function spawnSparks(cx, cy, rad, n)
    local s = ScrH() / 1080
    local ct = CurTime()
    for _ = 1, n do
        local t = math.Rand(0, math.pi * 2)
        local d = t + math.rad(math.Rand(-28, 28))
        local spd = math.Rand(300, 1050) * s
        local off = rad * math.Rand(0.1, 0.85)
        sparks[#sparks + 1] = {
            x = cx + math.cos(t) * off,
            y = cy + math.sin(t) * off,
            vx = math.cos(d) * spd,
            vy = math.sin(d) * spd - math.Rand(0, 200) * s,
            grav = math.Rand(800, 1300) * s,
            drag = math.Rand(1.6, 3.2),
            size = math.Rand(1.6, 3.0) * s,
            born = ct,
            life = math.Rand(0.35, 0.9),
        }
    end
end

local function spawnFlecks(cx, cy, rad, n)
    local s = ScrH() / 1080
    local ct = CurTime()
    for _ = 1, n do
        local t = math.Rand(0, math.pi * 2)
        local spd = math.Rand(360, 980) * s
        local gold = math.random() < 0.3
        local base = gold and G2 or (math.random() < 0.5 and S5 or S6)
        flecks[#flecks + 1] = {
            x = cx + math.cos(t) * rad * 0.6,
            y = cy + math.sin(t) * rad * 0.6,
            vx = math.cos(t) * spd,
            vy = math.sin(t) * spd - math.Rand(100, 300) * s,
            grav = math.Rand(1300, 1900) * s,
            size = math.Rand(1.4, 3.2) * s,
            rot = math.Rand(0, 360),
            rotSpd = math.Rand(-900, 900),
            born = ct,
            life = math.Rand(0.6, 1.2),
            col = base,
            shape = {
                { -1, -0.55 + math.Rand(-0.15, 0.15) },
                { 1, -0.25 + math.Rand(-0.15, 0.15) },
                { -0.15 + math.Rand(-0.2, 0.2), 0.9 },
            },
        }
    end
end

local function blast(cx, cy, rad, spin, power)
    local s = ScrH() / 1080
    local ct = CurTime()
    spawnShards(cx, cy, rad)
    wheels[#wheels + 1] = {
        x = cx,
        y = cy,
        vx = math.Rand(-190, 190) * s,
        vy = -math.Rand(560, 760) * s * math.min(power, 1.15),
        grav = 1500 * s,
        rot = spin,
        rotSpd = (math.random() < 0.5 and -1 or 1) * math.Rand(540, 880),
        flip = 0,
        flipSpd = math.Rand(220, 420),
        born = ct,
        life = 1.4,
        rad = rad,
    }
    spawnFire(cx, cy, rad, 18)
    spawnSmoke(cx, cy, rad, 12)
    spawnSparks(cx, cy, rad, 26)
    spawnFlecks(cx, cy, rad, 12)
    for _ = 1, math.floor(36 * power) do spawnBill(cx, cy, rad, 1) end
    emitters[#emitters + 1] = { kind = "bill", x = cx, y = cy, rad = rad, rate = 34 * power, t1 = ct + 2.2, acc = 0 }
    emitters[#emitters + 1] = { kind = "smoke", x = cx, y = cy, rad = rad, rate = 9, t1 = ct + 1.3, acc = 0 }
end

local function runEmitters(ct, dt)
    for i = #emitters, 1, -1 do
        local em = emitters[i]
        if ct >= em.t1 then
            table.remove(emitters, i)
        else
            em.acc = em.acc + em.rate * dt
            while em.acc >= 1 do
                em.acc = em.acc - 1
                if em.kind == "bill" then
                    spawnBill(em.x, em.y, em.rad, math.Rand(0.8, 1))
                else
                    spawnSmoke(em.x, em.y, em.rad, 1, 0.5)
                end
            end
        end
    end
end

local function drawSmoke(ct, dt)
    surface.SetMaterial(matSmoke)
    local s = ScrH() / 1080
    for i = #smoke, 1, -1 do
        local m = smoke[i]
        local age = ct - m.born
        if age > m.life then
            table.remove(smoke, i)
        elseif age > 0 then
            local k = math.exp(-m.drag * dt)
            m.vx = m.vx * k
            m.vy = m.vy * k - 36 * s * dt
            m.x = m.x + m.vx * dt
            m.y = m.y + m.vy * dt
            m.rot = m.rot + m.rotSpd * dt
            local p = age / m.life
            local sz = m.size * (1 + p * m.grow)
            local a = math.min(1, age / 0.2) * (1 - p) ^ 1.5 * 150
            local g = 50 + m.shade * 16 + p * 24
            surface.SetDrawColor(g, g, g + 4, a)
            surface.DrawTexturedRectRotated(m.x, m.y, sz * 2, sz * 2, m.rot)
        end
    end
end

local function drawFire(ct, dt)
    surface.SetMaterial(matSmoke)
    for i = #fire, 1, -1 do
        local m = fire[i]
        local age = ct - m.born
        if age > m.life then
            table.remove(fire, i)
        elseif age > 0 then
            local k = math.exp(-m.drag * dt)
            m.vx = m.vx * k
            m.vy = m.vy * k
            m.x = m.x + m.vx * dt
            m.y = m.y + m.vy * dt
            m.rot = m.rot + m.rotSpd * dt
            local p = age / m.life
            local sz = m.size * (1 + (1 - (1 - p) ^ 2) * m.grow)
            local r, g, b
            if p < 0.25 then
                local q = p / 0.25
                r, g, b = 255, 214 - q * 60, 120 - q * 72
            elseif p < 0.6 then
                local q = (p - 0.25) / 0.35
                r, g, b = 255 - q * 70, 154 - q * 90, 48 - q * 24
            else
                local q = (p - 0.6) / 0.4
                r, g, b = 185 - q * 135, 64 - q * 28, 24 + q * 6
            end
            local a = math.min(1, age / 0.03) * (1 - p) ^ 1.7 * 235
            surface.SetDrawColor(r, g, b, a)
            surface.DrawTexturedRectRotated(m.x, m.y, sz * 2, sz * 2, m.rot)
        end
    end
end

local function drawBills(ct, dt)
    if not billMat then buildBill() end
    surface.SetMaterial(billMat)
    for i = #bills, 1, -1 do
        local b = bills[i]
        local age = ct - b.born
        if age > b.life then
            table.remove(bills, i)
        else
            local k = math.exp(-b.drag * dt)
            b.vx = b.vx * k
            b.vy = b.fall + (b.vy - b.fall) * k
            local sway = math.sin(ct * b.swaySpd + b.sway) * b.swayAmp * math.Clamp(age / 0.9, 0, 1)
            b.x = b.x + (b.vx + sway) * dt
            b.y = b.y + b.vy * dt
            b.rot = b.rot + b.rotSpd * dt
            b.rotSpd = b.rotSpd * math.exp(-0.5 * dt)
            b.flip = b.flip + b.flipSpd * dt
            local a = math.min(1, age / 0.1)
            if age > b.life - 0.8 then a = a * (b.life - age) / 0.8 end
            local f = math.cos(math.rad(b.flip))
            local shade = f < 0 and 205 or 255
            surface.SetDrawColor(shade, shade, shade, 255 * a)
            surface.DrawTexturedRectRotated(b.x, b.y, b.w, b.w * 0.5 * math.max(0.06, math.abs(f)), b.rot)
        end
    end
end

local function drawShards(ct, dt)
    local drag = math.exp(-0.7 * dt)
    local mats = {}
    for _, sh in ipairs(shards) do
        mats[sh.rad] = mats[sh.rad] or partMat("door", sh.rad) or false
    end
    for _, w in ipairs(wheels) do
        mats["w" .. w.rad] = mats["w" .. w.rad] or partMat("wheel", w.rad) or false
    end

    premul(true)
    for i = #shards, 1, -1 do
        local sh = shards[i]
        local age = ct - sh.born
        if age > sh.life then
            table.remove(shards, i)
        else
            sh.vx = sh.vx * drag
            sh.vy = sh.vy * drag + sh.grav * dt
            sh.x = sh.x + sh.vx * dt
            sh.y = sh.y + sh.vy * dt
            sh.rot = sh.rot + sh.rotSpd * dt
            sh.flip = sh.flip + sh.flipSpd * dt
            local mat = mats[sh.rad]
            local k = math.cos(math.rad(sh.flip))
            if mat and math.abs(k) > 0.04 then
                local a = math.Clamp((sh.life - age) / 0.35, 0, 1)
                local lit = (0.55 + 0.45 * math.abs(k)) * a
                local cr, sr = math.cos(math.rad(sh.rot)), math.sin(math.rad(sh.rot))
                local verts = { { x = sh.x, y = sh.y, u = sh.u, v = sh.v } }
                for j, p in ipairs(sh.pts) do
                    local fx, fy = p[1], p[2]
                    local d = (fx * sh.ax + fy * sh.ay) * (k - 1)
                    fx, fy = fx + sh.ax * d, fy + sh.ay * d
                    verts[j + 1] = { x = sh.x + (fx * cr - fy * sr) * sh.rad, y = sh.y + (fx * sr + fy * cr) * sh.rad, u = p[3], v = p[4] }
                end
                if k < 0 then
                    local rev = { verts[1] }
                    for j = #verts, 2, -1 do rev[#rev + 1] = verts[j] end
                    verts = rev
                end
                local first = verts[2]
                verts[#verts + 1] = { x = first.x, y = first.y, u = first.u, v = first.v }
                if k < 0 then
                    draw.NoTexture()
                    surface.SetDrawColor(S4.r * lit, S4.g * lit, S4.b * lit, 255 * a)
                else
                    surface.SetMaterial(mat)
                    surface.SetDrawColor(255 * lit, 255 * lit, 255 * lit, 255 * a)
                end
                surface.DrawPoly(verts)
            end
        end
    end

    for i = #wheels, 1, -1 do
        local w = wheels[i]
        local age = ct - w.born
        if age > w.life then
            table.remove(wheels, i)
        else
            w.vx = w.vx * drag
            w.vy = w.vy * drag + w.grav * dt
            w.x = w.x + w.vx * dt
            w.y = w.y + w.vy * dt
            w.rot = w.rot + w.rotSpd * dt
            w.flip = w.flip + w.flipSpd * dt
            local p = age / w.life
            local a = math.Clamp((w.life - age) / 0.4, 0, 1)
            local k = math.cos(math.rad(w.flip))
            local lit = (0.55 + 0.45 * math.abs(k)) * (k < 0 and 0.62 or 1)
            local mat = mats["w" .. w.rad]
            if mat then
                sprite(mat, w.x, w.y, w.rad * 1.4 * (1 + 0.28 * p), -w.rot, a, 255 * lit, 255 * lit, 255 * lit, math.max(0.05, math.abs(k)))
            end
        end
    end
    premul(false)
end

local function drawFlecks(ct, dt)
    draw.NoTexture()
    for i = #flecks, 1, -1 do
        local f = flecks[i]
        local age = ct - f.born
        if age > f.life then
            table.remove(flecks, i)
        else
            f.vy = f.vy + f.grav * dt
            f.x = f.x + f.vx * dt
            f.y = f.y + f.vy * dt
            f.rot = f.rot + f.rotSpd * dt
            local a = 255 * math.Clamp((f.life - age) / 0.3, 0, 1)
            local cr, sr = math.cos(math.rad(f.rot)), math.sin(math.rad(f.rot))
            local v = {}
            for j = 1, 3 do
                local px, py = f.shape[j][1] * f.size, f.shape[j][2] * f.size
                v[j] = { x = f.x + px * cr - py * sr, y = f.y + px * sr + py * cr, u = 0, v = 0 }
            end
            surface.SetDrawColor(f.col.r, f.col.g, f.col.b, a)
            surface.DrawPoly(v)
        end
    end
end

local function drawSparks(ct, dt)
    draw.NoTexture()
    for i = #sparks, 1, -1 do
        local sp = sparks[i]
        local age = ct - sp.born
        if age > sp.life then
            table.remove(sparks, i)
        else
            local k = math.exp(-sp.drag * dt)
            sp.vx = sp.vx * k
            sp.vy = sp.vy * k + sp.grav * dt
            sp.x = sp.x + sp.vx * dt
            sp.y = sp.y + sp.vy * dt
            local p = age / sp.life
            local a = 255 * math.Clamp(1 - p ^ 2.2, 0, 1)
            local tx, ty = sp.x - sp.vx * 0.028, sp.y - sp.vy * 0.028
            local dx, dy = sp.x - tx, sp.y - ty
            local len = math.max(1, math.sqrt(dx * dx + dy * dy))
            local ang = -math.deg(math.atan2(dy, dx))
            surface.SetDrawColor(236, 110 + (1 - p) * 60, 36, a * 0.55)
            surface.DrawTexturedRectRotated((sp.x + tx) * 0.5, (sp.y + ty) * 0.5, len, sp.size, ang)
            surface.SetDrawColor(255, 238 - p * 90, 196 - p * 120, a)
            surface.DrawTexturedRectRotated(sp.x - dx * 0.25, sp.y - dy * 0.25, len * 0.5, sp.size * 0.55, ang)
        end
    end
end

local function renderFX()
    local ct = CurTime()
    local dt = math.min(FrameTime(), 0.05)
    if #emitters > 0 then runEmitters(ct, dt) end
    if #smoke > 0 then drawSmoke(ct, dt) end
    if #bills > 0 then drawBills(ct, dt) end
    if #shards > 0 or #wheels > 0 then drawShards(ct, dt) end
    if #flecks > 0 then drawFlecks(ct, dt) end
    if #fire > 0 then drawFire(ct, dt) end
    if #sparks > 0 then drawSparks(ct, dt) end
end

hook.Add("OnScreenSizeChanged", "UVHeist.Fonts", function()
    makeFonts()
    billMat = nil
    baked = {}
    if IsValid(UnifiedVault.HeistPanel) then UnifiedVault.HeistPanel.EmblemMats = nil end
end)

function UnifiedVault.CreateHeistPanel(endTime, window)
    local old = UnifiedVault.HeistPanel
    if IsValid(old) then
        if MutinyHUD and MutinyHUD.BannerRelease then MutinyHUD.BannerRelease(old) end
        old:Remove()
    end

    local s = ScrH() / 1080
    local panel = vgui.Create("DPanel")
    panel:SetSize(560 * s, 88 * s)
    MutinyHUD.BannerSlot(panel, 40)
    panel:SetMouseInputEnabled(false)
    panel:SetAlpha(0)
    panel:AlphaTo(255, 0.5)
    panel.EndTime = endTime
    panel.Window = (window and window > 0) and window or 600
    panel.EmblemR = 17 * s
    panel.Lines = {
        function() return fmtMoney(UnifiedVault.GetBank()) .. " up for grabs" end,
        function() return "No NLR for Raiders or Defenders" end,
        function() return "Bankers cash out if the vault holds" end,
    }
    panel.Index = 1
    panel.Switched = CurTime()

    function panel:Paint(w, h)
        local ss = ScrH() / 1080
        local ct = CurTime()
        local timeLeft = math.max(0, self.EndTime - ct)
        local urgent = timeLeft < 60
        local accent = urgent and C_RED or C_GREEN

        MutinyHUD.EventPlate(self, w, h, accent, { ss = ss, frac = math.Clamp(timeLeft / self.Window, 0, 1) })

        local ey = (h - 4 * ss) * 0.5
        local er = self.EmblemR
        drawVaultIcon(self.EmblemMats, 46 * ss, ey, er, ct * 22, 1)
        drawVaultIcon(self.EmblemMats, w - 46 * ss, ey, er, -ct * 22, 1)

        draw.SimpleText("BANK HEIST", jcf(19, ss), w / 2, h * 0.21, accent, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        local timeColor = color_white
        if urgent then
            timeColor = accent
        elseif timeLeft < 120 then
            timeColor = C_WARN
        end
        draw.SimpleText(string.format("%02d:%02d", math.floor(timeLeft / 60), math.floor(timeLeft % 60)), jcf(32, ss), w / 2, h * 0.5, timeColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        if ct - self.Switched >= 3.5 then
            self.Index = self.Index % #self.Lines + 1
            self.Switched = ct
        end
        local tin = ct - self.Switched
        local la = math.Clamp(math.min(tin / 0.3, (3.5 - tin) / 0.3), 0, 1)
        draw.SimpleText(self.Lines[self.Index](), jcf(14, ss), w / 2, h * 0.8, tint(C_LINE, la), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        if timeLeft <= 0 then self:Remove() end
    end

    UnifiedVault.HeistPanel = panel
end

function UnifiedVault.RemoveHeistPanel()
    if IsValid(UnifiedVault.HeistPanel) then
        local panel = UnifiedVault.HeistPanel
        panel:AlphaTo(0, 0.4, 0, function()
            if IsValid(panel) then panel:Remove() end
        end)
    end
    UnifiedVault.HeistPanel = nil
end

function UnifiedVault.PlayHeistIntro(endTime, window)
    clearFX()
    UnifiedVault._result = nil
    UnifiedVault._intro = {
        start = CurTime(),
        endTime = endTime,
        window = (window and window > 0) and window or 600,
        blown = false,
        panelDone = false,
    }

    surface.PlaySound("ambient/alarms/citadel_alert_loop2.wav")
    surface.PlaySound("ambient/alarms/warningbell1.wav")
    timer.Simple(T.BLOW, function() surface.PlaySound("ambient/explosions/explode_2.wav") end)
    timer.Simple(T.BLOW, function() surface.PlaySound("ambient/alarms/klaxon1.wav") end)
end

function UnifiedVault.ShowHeistResult(robbed, totalPaid, bankers, guards)
    UnifiedVault._intro = nil
    clearFX()
    UnifiedVault._result = {
        start = CurTime(),
        robbed = robbed,
        paid = totalPaid,
        bankers = bankers,
        guards = guards,
        blown = false,
        locked = false,
    }

    if robbed then
        surface.PlaySound("ambient/alarms/warningbell1.wav")
        surface.PlaySound("ambient/alarms/klaxon1.wav")
        timer.Simple(RT_CRACK.BLOW, function() surface.PlaySound("ambient/explosions/explode_2.wav") end)
    else
        surface.PlaySound("ui/achievement_earned.wav")
    end
end

local coreCol = Color(255, 246, 222, 255)

local function flash(te, dur, peak, x, y, rad)
    if te < 0 or te >= dur then return end
    local fp = te / dur
    if fp < 0.75 then
        local k = fp / 0.75
        coreCol.a = 255 * (1 - k) ^ 1.5
        circ(x, y, rad * (0.3 + 0.55 * k), coreCol)
    end
    surface.SetDrawColor(255, 232, 198, (1 - fp) ^ 2 * peak)
    surface.DrawRect(0, 0, ScrW(), ScrH())
end

local function shake(te, dur, amt)
    if te < 0 or te >= dur then return 0, 0 end
    local k = (1 - te / dur) ^ 2
    return math.sin(te * 90) * amt * k, math.cos(te * 78) * amt * 0.8 * k
end

local function drawIntro(intro)
    local e = CurTime() - intro.start
    local scrw, scrh = ScrW(), ScrH()
    local s = scrh / 1080
    local cx, cy = scrw / 2, scrh * 0.22

    if e >= T.DONE then
        UnifiedVault._intro = nil
        if not intro.panelDone then
            UnifiedVault.CreateHeistPanel(intro.endTime, intro.window)
            intro.panelDone = true
        end
        renderFX()
        return
    end

    local fade = math.Clamp(e / T.DARK, 0, 1)
    if e > T.HOLD then fade = fade * (1 - math.Clamp((e - T.HOLD) / (T.DONE - T.HOLD), 0, 1)) end

    local rad = 76 * s
    local inT = math.Clamp(e / 0.8, 0, 1)
    local vAlpha = inT * fade
    local te = e - T.BLOW
    local spin = math.min(e, T.BLOW) * 46

    if not intro.warm and e > 0.3 then
        intro.warm = true
        partMat("hole", rad)
        partMat("rim", rad)
        if not billMat then buildBill() end
    end

    if te >= 0 and not intro.blown then
        intro.blown = true
        blast(cx, cy, rad, spin, 1)
    end

    local ox, oy = shake(te, 0.45, 10 * s)
    drawVault(cx + ox, cy + oy, rad, vAlpha, spin, intro.blown, math.Clamp(1 - te / 1.1, 0, 1), 0.96 + 0.04 * ease4(inT))

    renderFX()

    flash(te, 0.12, 90, cx, cy, rad)

    if e >= T.REVEAL then
        local p1 = ease4((e - T.REVEAL) / 0.55)
        local p2 = ease4((e - T.REVEAL - 0.15) / 0.5)
        local p3 = ease4((e - T.REVEAL - 0.3) / 0.5)
        local titleY = cy + rad * 1.5 + 34 * s
        tracked("BANK HEIST", jcf(40, s), cx, titleY + (1 - p1) * 12 * s, C_TEXT, p1 * fade, 6 * s, 2)
        segmented({ { fmtMoney(UnifiedVault.GetBank()), C_GREEN }, { " up for grabs", C_SUB } }, jcf(22, s), cx, titleY + 38 * s + (1 - p2) * 8 * s, p2 * fade, 1)
        shadowed("Crack the vault. No NLR for Raiders or Defenders", jcf(16, s), cx, titleY + 64 * s + (1 - p3) * 6 * s, C_SUB, p3 * fade, TEXT_ALIGN_CENTER, 1, 0.7)
    end
end

local function drawResultSecured(result)
    local e = CurTime() - result.start
    local scrw, scrh = ScrW(), ScrH()
    local s = scrh / 1080
    local cx, cy = scrw / 2, scrh * 0.13

    if e >= RT.DONE then
        UnifiedVault._result = nil
        renderFX()
        return
    end

    local alpha = math.Clamp(e / RT.IN, 0, 1)
    if e > RT.HOLD then alpha = alpha * (1 - math.Clamp((e - RT.HOLD) / (RT.DONE - RT.HOLD), 0, 1)) end

    local rad = 40 * s
    local lock = math.Clamp((e - 0.15) / 1.25, 0, 1)
    if lock >= 1 and not result.locked then
        result.locked = true
        surface.PlaySound("doors/heavy_metal_stop1.wav")
    end
    drawVault(cx, cy, rad, alpha, 320 * (1 - easeBack(lock)), false, 0)

    renderFX()

    local ta = ease4((e - RT.IN * 0.5) / 0.5) * alpha
    local titleY = cy + rad * 1.5 + 24 * s
    tracked("VAULT SECURED", jcf(24, s), cx, titleY, C_GREEN, ta, 3.5 * s, 2)

    local sa = ease4((e - RT.IN * 0.5 - 0.25) / 0.45) * alpha
    shadowed(fmtMoney(result.paid) .. " to the Banker & " .. result.guards .. " Security", jcf(14, s), cx, titleY + 26 * s, C_SUB, sa, TEXT_ALIGN_CENTER, 1, 0.7)
end

local function drawResultCracked(result)
    local e = CurTime() - result.start
    local scrw, scrh = ScrW(), ScrH()
    local s = scrh / 1080
    local cx, cy = scrw / 2, scrh * 0.42

    if e >= RT_CRACK.DONE then
        UnifiedVault._result = nil
        renderFX()
        return
    end

    local out = 1 - math.Clamp((e - RT_CRACK.HOLD) / (RT_CRACK.DONE - RT_CRACK.HOLD), 0, 1)
    local alpha = math.Clamp(e / RT_CRACK.IN, 0, 1) * out

    surface.SetDrawColor(0, 0, 0, 150 * alpha)
    surface.DrawRect(0, 0, scrw, scrh)

    local rad = 104 * s
    local te = e - RT_CRACK.BLOW
    local spin = math.min(e, RT_CRACK.BLOW) * 140

    if not result.warm and e > 0.05 then
        result.warm = true
        partMat("hole", rad)
        partMat("rim", rad)
        if not billMat then buildBill() end
    end

    if te >= 0 and not result.blown then
        result.blown = true
        blast(cx, cy, rad, spin, 1.3)
    end

    local ox, oy = shake(te, 0.6, 16 * s)
    drawVault(cx + ox, cy + oy, rad, math.Clamp(e / 0.2, 0, 1) * out, spin, result.blown, math.Clamp(1 - te / 1.3, 0, 1))

    renderFX()

    flash(te, 0.16, 120, cx, cy, rad)

    local ta = ease4((te - 0.1) / 0.5) * alpha
    local titleY = cy + rad * 1.42 + 46 * s
    tracked("VAULT CRACKED", jcf(50, s), cx, titleY + (1 - ta) * 10 * s, C_RED, ta, 7 * s, 2)

    local sa = ease4((te - 0.35) / 0.45) * alpha
    shadowed("Raiders cleaned out the vault", jcf(19, s), cx, titleY + 48 * s, Color(235, 222, 222), sa, TEXT_ALIGN_CENTER, 1, 0.7)
end

local function drawResult(result)
    if result.robbed then
        drawResultCracked(result)
    else
        drawResultSecured(result)
    end
end

hook.Add("HUDPaint", "UVHeist.Render", function()
    local panel = UnifiedVault.HeistPanel
    if IsValid(panel) and panel.EmblemR and not panel.EmblemMats then
        panel.EmblemMats = { partMat("frame", panel.EmblemR), partMat("door", panel.EmblemR), partMat("wheel", panel.EmblemR) }
    end

    if UnifiedVault._intro then
        drawIntro(UnifiedVault._intro)
    elseif UnifiedVault._result then
        drawResult(UnifiedVault._result)
    else
        renderFX()
    end
end)

net.Receive("UnifiedVault_HeistState", function()
    local active = net.ReadBool()
    if active then
        local endTime = net.ReadFloat()
        local playIntro = net.ReadBool()
        local window = net.ReadUInt(16)
        if window <= 0 then window = 600 end

        if playIntro then
            UnifiedVault.PlayHeistIntro(endTime, window)
        else
            UnifiedVault.CreateHeistPanel(endTime, window)
        end
    else
        UnifiedVault.RemoveHeistPanel()
        UnifiedVault._intro = nil
    end
end)

net.Receive("UnifiedVault_HeistEnd", function()
    local robbed = net.ReadBool()
    local totalPaid = net.ReadDouble()
    local bankers = net.ReadUInt(8)
    local guards = net.ReadUInt(8)

    UnifiedVault.RemoveHeistPanel()
    UnifiedVault._intro = nil
    UnifiedVault.ShowHeistResult(robbed, totalPaid, bankers, guards)
end)

if carry and carry.endTime and carry.endTime > CurTime() then
    UnifiedVault.CreateHeistPanel(carry.endTime, carry.window)
end

