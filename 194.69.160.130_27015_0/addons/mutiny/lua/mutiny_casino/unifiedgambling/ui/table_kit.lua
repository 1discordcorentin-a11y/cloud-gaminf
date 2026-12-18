-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/unifiedgambling/ui/table_kit.lua
UnifiedGambling = UnifiedGambling or {}
UnifiedGambling.Table = UnifiedGambling.Table or {}

local T = UnifiedGambling.Table
local UI = UnifiedGambling.UI
local M = MutinyUI.M

local scaledFonts = {}

local function MakeFont(name, spec)
    if spec.data then
        spec.data.size = M(spec.size)
        surface.CreateFont(name, spec.data)
    else
        XeninUI:CreateFont(name, M(spec.size), spec.weight, spec.extra)
    end
end

function T.ScaledFont(name, size, weight, extra)
    local spec = {size = size, weight = weight, extra = extra}
    scaledFonts[name] = spec
    MakeFont(name, spec)
end

function T.ScaledSurfaceFont(name, data)
    local spec = {size = data.size, data = data}
    scaledFonts[name] = spec
    MakeFont(name, spec)
end

hook.Add("OnScreenSizeChanged", "UnifiedGambling.Table.Fonts", function()
    for name, spec in pairs(scaledFonts) do
        MakeFont(name, spec)
    end
    T.Radius = M(6)
end)

T.ScaledFont("UnifiedGambling.Table.Section", 14)
T.ScaledFont("UnifiedGambling.Table.Label", 15)
T.ScaledFont("UnifiedGambling.Table.Small", 13)
T.ScaledFont("UnifiedGambling.Table.Stat", 16)
T.ScaledFont("UnifiedGambling.Table.Phase", 18)
T.ScaledFont("UnifiedGambling.Table.Timer", 34)
T.ScaledFont("UnifiedGambling.Table.Hero", 30)
T.ScaledFont("UnifiedGambling.Table.Cell", 16)
T.ScaledFont("UnifiedGambling.Table.CellSmall", 12)
T.ScaledFont("UnifiedGambling.Table.Cell.S", 13)
T.ScaledFont("UnifiedGambling.Table.Cell.M", 16)
T.ScaledFont("UnifiedGambling.Table.Cell.L", 20)
T.ScaledFont("UnifiedGambling.Table.Cell.XL", 24)
T.ScaledFont("UnifiedGambling.Table.Mark.S", 10)
T.ScaledFont("UnifiedGambling.Table.Mark.M", 12)
T.ScaledFont("UnifiedGambling.Table.Mark.L", 14)
T.ScaledFont("UnifiedGambling.Table.Mono", 11)

local chipFonts = {}

local function ChipTextFont(px)
    px = math.floor(px)
    local name = "UnifiedGambling.Table.ChipF." .. px
    if not chipFonts[name] then
        surface.CreateFont(name, {font = "Montserrat Medium", size = px, weight = 500, antialias = true, extended = true})
        chipFonts[name] = true
    end
    return name
end

local zoneFonts = {}

function T.ZoneFont(px)
    px = math.floor(px)
    local name = "UnifiedGambling.Table.Zone." .. px
    if not zoneFonts[name] then
        surface.CreateFont(name, {font = "Montserrat Medium", size = px, weight = 500, antialias = true, extended = true})
        zoneFonts[name] = true
    end
    return name
end

T.Radius = M(6)

T.Felt = Color(16, 44, 34)
T.FeltRaised = Color(23, 62, 47)
T.Rail = Color(26, 24, 29)
T.Gold = Color(201, 172, 116)
T.FeltText = Color(152, 158, 168)
T.Input = Color(24, 25, 28)
T.Inactive = Color(50, 50, 50)

T.TableRed = Color(206, 45, 62)
T.TableBlack = Color(46, 51, 62)
T.TableGreen = Color(42, 148, 90)

T.Surface = Color(23, 25, 30)
T.Zone = Color(37, 41, 50)
T.TileEdge = Color(255, 255, 255, 32)
T.TileHover = Color(255, 255, 255, 20)
T.TileText = Color(238, 240, 244)
T.Turret = Color(233, 184, 58)

function T.DrawTile(x, y, w, h, fill, hovered, mark, radius)
    radius = radius or 4

    if mark then
        XeninUI:DrawRoundedBox(radius + 2, x - 3, y - 3, w + 6, h + 6, mark)
    end

    if fill then
        XeninUI:DrawRoundedBox(radius, x, y, w, h, fill)
    else
        XeninUI:DrawRoundedBox(radius, x, y, w, h, T.TileEdge)
        XeninUI:DrawRoundedBox(radius, x + 1, y + 1, w - 2, h - 2, T.Surface)
    end

    if hovered then
        XeninUI:DrawRoundedBox(radius, x, y, w, h, T.TileHover)
    end
end

T.CardFace = Color(247, 245, 240)
T.CardFaceEdge = Color(214, 210, 202)
T.SuitRed = Color(193, 30, 42)
T.SuitBlack = Color(24, 26, 32)

T.SuitChars = {[0] = "♠", [1] = "♥", [2] = "♦", [3] = "♣"}
T.RankChars = {"A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"}

T.ChipTiers = {
    {limit = 10000, body = Color(232, 234, 240), edge = Color(150, 154, 164), text = Color(28, 30, 36)},
    {limit = 100000, body = Color(196, 52, 58), edge = Color(126, 30, 34), text = Color(255, 240, 240)},
    {limit = 1000000, body = Color(46, 140, 90), edge = Color(24, 84, 54), text = Color(240, 255, 246)},
    {limit = 10000000, body = Color(44, 66, 122), edge = Color(24, 38, 74), text = Color(232, 240, 255)},
    {limit = 50000000, body = Color(112, 58, 150), edge = Color(64, 30, 90), text = Color(244, 236, 255)},
    {limit = math.huge, body = Color(214, 172, 64), edge = Color(140, 106, 28), text = Color(38, 30, 8)}
}

function T.ChipTier(amount)
    for i = 1, #T.ChipTiers do
        if amount < T.ChipTiers[i].limit then return T.ChipTiers[i], i end
    end
    return T.ChipTiers[#T.ChipTiers], #T.ChipTiers
end

function T.Shade(c, d)
    return Color(math.Clamp(c.r + d, 0, 255), math.Clamp(c.g + d, 0, 255), math.Clamp(c.b + d, 0, 255), c.a or 255)
end

T.Profit = UI.Profit
T.Loss = UI.Loss
T.Backplate = Color(255, 255, 255, 9)
T.TrackBg = Color(255, 255, 255, 16)
T.Divider = Color(255, 255, 255, 18)
T.GridLine = Color(255, 255, 255, 30)
T.WheelRim = Color(17, 19, 24)
T.WheelHub = Color(13, 15, 19)
T.WheelFret = Color(19, 21, 26)
T.TooltipBg = Color(16, 17, 21, 240)
T.BallWhite = Color(248, 249, 252)
T.TextDisabled = Color(255, 255, 255, 90)
T.RingHover = Color(255, 255, 255, 90)
T.BarHi = T.Shade(T.Zone, 24)
T.BarLo = T.Zone

function T.FormatMoney(n)
    return DarkRP and DarkRP.formatMoney and DarkRP.formatMoney(n) or ("$" .. string.Comma(math.floor(n)))
end

function T.ShortMoney(n)
    n = math.floor(n or 0)
    local sign = n < 0 and "-" or ""
    n = math.abs(n)
    if n >= 1000000000 then return sign .. string.format("%.1fB", n / 1000000000) end
    if n >= 1000000 then
        local v = n / 1000000
        return sign .. (v >= 100 and string.format("%.0fM", v) or (string.format("%.1fM", v):gsub("%.0M", "M")))
    end
    if n >= 1000 then
        local v = n / 1000
        return sign .. (v >= 100 and string.format("%.0fK", v) or (string.format("%.1fK", v):gsub("%.0K", "K")))
    end
    return sign .. tostring(n)
end

function T.FormatAmount(n, cur)
    if cur ~= "credits" then return T.FormatMoney(n) end
    n = math.floor(n or 0)
    local W = UnifiedGambling.Wallet
    local abs = math.abs(n)
    local body = (W and W.Format) and W.Format(abs, "credits") or (string.Comma(abs) .. " CR")
    return n < 0 and ("-" .. body) or body
end

function T.ShortAmount(n, cur)
    if cur ~= "credits" then return T.ShortMoney(n) end
    n = math.floor(n or 0)
    local W = UnifiedGambling.Wallet
    local abs = math.abs(n)
    local body = (W and W.Short) and W.Short(abs, "credits") or (T.ShortMoney(abs) .. " CR")
    return n < 0 and ("-" .. body) or body
end

function T.ParseMoney(str)
    if BRICKS_SERVER and BRICKS_SERVER.Func and BRICKS_SERVER.Func.ParseMoney then
        return BRICKS_SERVER.Func.ParseMoney(str) or tonumber(str)
    end
    return tonumber(str)
end

function T.EaseOutCubic(t)
    return 1 - math.pow(1 - t, 3)
end

function T.EaseInCubic(t)
    return t * t * t
end

function T.Disc(cx, cy, r, col, segs)
    segs = segs or 28
    draw.NoTexture()
    surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)
    local verts = {}
    for i = 0, segs - 1 do
        local a = (i / segs) * math.pi * 2
        verts[i + 1] = {x = cx + math.cos(a) * r, y = cy + math.sin(a) * r, u = 0, v = 0}
    end
    surface.DrawPoly(verts)
end

local PNG_MAGIC = "\137PNG\r\n\26\n"
local SHEET_DIR = "ugtables"
local SHEET_RETRY = 30

local sheets = {
    cards = {file = "cards_v1.png"},
    kit = {file = "kit_v1.png"},
    wheel = {file = "wheel_v1.png"}
}

T.KitVersion = 2

local function ValidPng(body)
    return isstring(body) and #body > 1024 and body:sub(1, 8) == PNG_MAGIC and body:sub(-8, -5) == "IEND"
end

local function SheetMaterial(sheet)
    local mat = Material("data/" .. SHEET_DIR .. "/" .. sheet.file, "smooth mips")
    if mat and not mat:IsError() then
        sheet.mat = mat
    end
end

local function FetchSheet(sheet)
    sheet.busy = true
    local function fail()
        sheet.busy = false
        sheet.retryAt = SysTime() + SHEET_RETRY
    end
    http.Fetch("https://cdn.mty.gg/" .. SHEET_DIR .. "/" .. sheet.file, function(body, _, _, code)
        if code ~= 200 or not ValidPng(body) then return fail() end
        file.CreateDir(SHEET_DIR)
        file.Write(SHEET_DIR .. "/" .. sheet.file, body)
        sheet.busy = false
        SheetMaterial(sheet)
        if not sheet.mat then sheet.retryAt = SysTime() + SHEET_RETRY end
    end, fail)
end

function T.Sheet(name)
    local sheet = sheets[name]
    if sheet.mat then return sheet.mat end
    if sheet.busy or (sheet.retryAt and SysTime() < sheet.retryAt) then return nil end

    local path = SHEET_DIR .. "/" .. sheet.file
    if not sheet.checked then
        sheet.checked = true
        if file.Exists(path, "DATA") and ValidPng(file.Read(path, "DATA")) then
            SheetMaterial(sheet)
            if sheet.mat then return sheet.mat end
        end
    end

    FetchSheet(sheet)
    return nil
end

local quad = {
    {x = 0, y = 0, u = 0, v = 0},
    {x = 0, y = 0, u = 0, v = 0},
    {x = 0, y = 0, u = 0, v = 0},
    {x = 0, y = 0, u = 0, v = 0}
}

function T.TexPoly(mat, verts, r, g, b, a)
    surface.SetMaterial(mat)
    surface.SetDrawColor(r, g, b, a)
    surface.DrawPoly(verts)
end

function T.TexQuad(mat, u0, v0, u1, v1, cx, cy, w, h, rot, r, g, b, a)
    local hw, hh = w * 0.5, h * 0.5
    local c, s = 1, 0
    if rot and rot ~= 0 then
        local rad = math.rad(rot)
        c, s = math.cos(rad), math.sin(rad)
    end

    local q = quad
    q[1].x, q[1].y, q[1].u, q[1].v = cx - hw * c + hh * s, cy - hw * s - hh * c, u0, v0
    q[2].x, q[2].y, q[2].u, q[2].v = cx + hw * c + hh * s, cy + hw * s - hh * c, u1, v0
    q[3].x, q[3].y, q[3].u, q[3].v = cx + hw * c - hh * s, cy + hw * s + hh * c, u1, v1
    q[4].x, q[4].y, q[4].u, q[4].v = cx - hw * c - hh * s, cy - hw * s + hh * c, u0, v1
    T.TexPoly(mat, q, r, g, b, a)
end

local KIT_CELL = 256 / 1024
local KIT_DISC, KIT_HOOP, KIT_SELECT, KIT_SLASH = 6, 7, 8, 9
local KIT_DISC_FILL = 128 / 120
local KIT_SELECT_FILL = 128 / 122
local KIT_SELECT_STROKE = 11 / 122

local function KitSprite(index, cx, cy, size, col, alpha)
    local mat = T.Sheet("kit")
    if not mat then return false end
    local u = (index % 4) * KIT_CELL
    local v = math.floor(index / 4) * KIT_CELL
    T.TexQuad(mat, u, v, u + KIT_CELL, v + KIT_CELL, cx, cy, size, size, 0,
        col.r, col.g, col.b, alpha or col.a or 255)
    return true
end

function T.Ring(cx, cy, r, thickness, col, segs)
    local stroke = thickness / math.max(1, r)
    if stroke > KIT_SELECT_STROKE * 0.6 and stroke < KIT_SELECT_STROKE * 1.8
        and KitSprite(KIT_SELECT, cx, cy, (r + thickness * 0.5) * 2 * KIT_SELECT_FILL, col) then
        return
    end

    segs = segs or 48
    draw.NoTexture()
    surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)
    local rO, rI = r + thickness * 0.5, r - thickness * 0.5
    local lastS, lastC
    for i = 0, segs do
        local a = (i / segs) * math.pi * 2
        local s, c = math.sin(a), math.cos(a)
        if lastS then
            surface.DrawPoly({
                {x = cx + lastS * rI, y = cy + lastC * rI, u = 0, v = 0},
                {x = cx + s * rI, y = cy + c * rI, u = 0, v = 0},
                {x = cx + s * rO, y = cy + c * rO, u = 0, v = 0},
                {x = cx + lastS * rO, y = cy + lastC * rO, u = 0, v = 0}
            })
        end
        lastS, lastC = s, c
    end
end

function T.Dot(cx, cy, r, col)
    if KitSprite(KIT_DISC, cx, cy, r * 2 * KIT_DISC_FILL, col) then return end
    T.Disc(cx, cy, r, col, 22)
end

function T.Hoop(cx, cy, r, col)
    if KitSprite(KIT_HOOP, cx, cy, r * 2 * KIT_DISC_FILL, col) then return end
    T.Ring(cx, cy, r * 0.875, r * 0.25, col, 22)
end

function T.Slash(cx, cy, r, col)
    if KitSprite(KIT_SLASH, cx, cy, r * 2 * KIT_DISC_FILL, col) then return end
    local d = r * 0.66
    local t = r * 0.08
    draw.NoTexture()
    surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)
    surface.DrawPoly({
        {x = cx - d - t, y = cy + d - t, u = 0, v = 0},
        {x = cx + d - t, y = cy - d - t, u = 0, v = 0},
        {x = cx + d + t, y = cy - d + t, u = 0, v = 0},
        {x = cx - d + t, y = cy + d + t, u = 0, v = 0}
    })
end

function T.Wedge(cx, cy, rInner, rOuter, angStart, angEnd, col, segs)
    segs = segs or 3
    draw.NoTexture()
    surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)
    for i = 0, segs - 1 do
        local a0 = math.rad(Lerp(i / segs, angStart, angEnd))
        local a1 = math.rad(Lerp((i + 1) / segs, angStart, angEnd))
        surface.DrawPoly({
            {x = cx + math.sin(a0) * rOuter, y = cy - math.cos(a0) * rOuter, u = 0, v = 0},
            {x = cx + math.sin(a1) * rOuter, y = cy - math.cos(a1) * rOuter, u = 0, v = 0},
            {x = cx + math.sin(a1) * rInner, y = cy - math.cos(a1) * rInner, u = 0, v = 0},
            {x = cx + math.sin(a0) * rInner, y = cy - math.cos(a0) * rInner, u = 0, v = 0}
        })
    end
end

local function polyOrdered(pts)
    local area = 0
    for i = 1, #pts do
        local p, q = pts[i], pts[i % #pts + 1]
        area = area + (p.x * q.y - q.x * p.y)
    end
    if area < 0 then
        local rev = {}
        for i = #pts, 1, -1 do rev[#rev + 1] = pts[i] end
        pts = rev
    end
    draw.NoTexture()
    surface.DrawPoly(pts)
end

function T.Spoke(cx, cy, ang, rFrom, rTo, width, col)
    local a = math.rad(ang)
    local sx, sy = math.sin(a), -math.cos(a)
    local px, py = -sy * width * 0.5, sx * width * 0.5
    local x1, y1 = cx + sx * rFrom, cy + sy * rFrom
    local x2, y2 = cx + sx * rTo, cy + sy * rTo

    surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)
    polyOrdered({
        {x = x1 + px, y = y1 + py, u = 0, v = 0},
        {x = x2 + px, y = y2 + py, u = 0, v = 0},
        {x = x2 - px, y = y2 - py, u = 0, v = 0},
        {x = x1 - px, y = y1 - py, u = 0, v = 0}
    })
end

function T.Tracked(text, font, cx, cy, col, spacing)
    surface.SetFont(font)
    spacing = spacing or 3
    local total = 0
    local widths = {}
    for i = 1, #text do
        widths[i] = surface.GetTextSize(text:sub(i, i))
        total = total + widths[i] + (i < #text and spacing or 0)
    end
    local x = cx - total / 2
    for i = 1, #text do
        draw.SimpleText(text:sub(i, i), font, x, cy, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        x = x + widths[i] + spacing
    end
end

function T.FadeLine(cx, y, halfW, col)
    local steps = 36
    local segW = (halfW * 2) / steps + 1
    for i = 0, steps - 1 do
        local t = (i / (steps - 1)) * 2 - 1
        surface.SetDrawColor(col.r, col.g, col.b, (1 - math.abs(t)) * (col.a or 255))
        surface.DrawRect(cx + t * halfW, y, segW, 1)
    end
end

function T.Line(x, y, w, h, col)
    surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)
    surface.DrawRect(x, y, math.max(1, w), math.max(1, h))
end

function T.Outline(x, y, w, h, thickness, col)
    surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)
    surface.DrawOutlinedRect(x, y, w, h, thickness or 1)
end

function T.CellFont(cellW)
    if cellW < M(34) then return "UnifiedGambling.Table.Cell.S" end
    if cellW < M(46) then return "UnifiedGambling.Table.Cell.M" end
    if cellW < M(58) then return "UnifiedGambling.Table.Cell.L" end
    return "UnifiedGambling.Table.Cell.XL"
end

function T.MarkFont(cellW)
    if cellW < M(38) then return "UnifiedGambling.Table.Mark.S" end
    if cellW < M(54) then return "UnifiedGambling.Table.Mark.M" end
    return "UnifiedGambling.Table.Mark.L"
end

function T.Emboss(x, y, w, h)
    surface.SetDrawColor(255, 255, 255, 13)
    surface.DrawRect(x, y, w, math.max(1, h * 0.12))

    local band = math.max(1, h * 0.15)
    surface.SetDrawColor(0, 0, 0, 10)
    surface.DrawRect(x, y + h * 0.55, w, band)
    surface.SetDrawColor(0, 0, 0, 18)
    surface.DrawRect(x, y + h * 0.70, w, band)
    surface.SetDrawColor(0, 0, 0, 27)
    surface.DrawRect(x, y + h * 0.85, w, h * 0.15)
end

function T.Vignette(x, y, w, h, depth, steps)
    steps = steps or 22
    depth = depth or 52
    for i = 0, steps - 1 do
        local f = 1 - (i / steps)
        local a = f * f * depth
        if a >= 1 then
            surface.SetDrawColor(0, 0, 0, a)
            surface.DrawRect(x + i, y + i, w - i * 2, 1)
            surface.DrawRect(x + i, y + h - i - 1, w - i * 2, 1)
            surface.DrawRect(x + i, y + i, 1, h - i * 2)
            surface.DrawRect(x + w - i - 1, y + i, 1, h - i * 2)
        end
    end
end

function T.GoldFrame(x, y, w, h, gap)
    gap = gap or 4
    T.Outline(x, y, w, h, 2, T.Gold)
    T.Outline(x + gap, y + gap, w - gap * 2, h - gap * 2, 1, ColorAlpha(T.Gold, 120))
end

function T.FeltShell(w, h, feltCol)
    XeninUI:DrawRoundedBox(T.Radius + 2, 0, 0, w, h, T.Rail)
    local inset = M(4)
    XeninUI:DrawRoundedBox(T.Radius, inset, inset, w - inset * 2, h - inset * 2, feltCol or T.Felt)

    surface.SetDrawColor(255, 255, 255, 3)
    for lx = -h, w, 30 do
        surface.DrawLine(lx, h - 5, lx + h, 5)
    end

    for i = 0, 9 do
        local a = 10 - i
        surface.SetDrawColor(0, 0, 0, a)
        surface.DrawRect(12, 5 + i, w - 24, 1)
        surface.DrawRect(12, h - 6 - i, w - 24, 1)
    end
end

function T.SectionLabel(parent, text, accentCol)
    local pnl = parent:Add("Panel")
    pnl:Dock(TOP)
    pnl:SetTall(M(28))
    pnl:DockMargin(0, 0, 0, M(8))
    pnl.Text = text
    pnl.Accent = accentCol or XeninUI.Theme.Accent
    pnl.Paint = function(s, w, h)
        draw.SimpleText(string.upper(s.Text), "UnifiedGambling.Table.Section", M(14), h / 2,
            UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        if s.RightText then
            draw.SimpleText(s.RightText, "UnifiedGambling.Table.Small", w - M(12), h / 2,
                s.RightColor or UI.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end
    return pnl
end

function T.PaintSectionHeader(x, y, w, text, accentCol, rightText, rightColor)
    local h = M(24)
    draw.SimpleText(string.upper(text), "UnifiedGambling.Table.Section", x + M(14), y + h / 2,
        UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    if rightText then
        draw.SimpleText(rightText, "UnifiedGambling.Table.Small", x + w - M(12), y + h / 2,
            rightColor or UI.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
    return h
end

local chipShadow = Color(0, 0, 0, 55)
local chipRingLite = Color(255, 255, 255, 60)

local function ChipShadow(cx, cy, r)
    if T.Sheet("kit") then return end
    T.Disc(cx, cy + r * 0.16, r * 0.9, chipShadow, 22)
end

local KIT_CHIP_FILL = 128 / 104
local KIT_CHIP_DROP = 4 / 104

local function ChipBody(cx, cy, tierIdx, r, detail, alpha)
    if KitSprite(tierIdx - 1, cx, cy + r * KIT_CHIP_DROP, r * 2 * KIT_CHIP_FILL, color_white, alpha) then return end

    local tier = T.ChipTiers[tierIdx]
    T.Disc(cx, cy, r, tier.edge, 30)
    if detail and r >= 10 then
        for t = 0, 5 do
            local c = t * 60
            T.Wedge(cx, cy, r * 0.82, r, c - 10, c + 10, tier.text, 2)
        end
    end
    T.Disc(cx, cy, r * 0.80, tier.body, 30)
    if detail then
        local ringCol = (tierIdx >= 2 and tierIdx <= 5) and chipRingLite or T.Shade(tier.body, -30)
        T.Ring(cx, cy, r * 0.64, math.max(1, r * 0.05), ringCol, 24)
    end
end

local function ChipText(cx, cy, r, amount, tier, alpha, cur)
    if r < M(11) then return false end
    local px = math.Clamp(math.Round(r * 0.60), 8, M(20))
    local font = ChipTextFont(px)
    local str = T.ShortMoney(amount)
    surface.SetFont(font)
    local tw = surface.GetTextSize(str)
    if tw > 1.44 * r and px - 2 >= 8 then
        font = ChipTextFont(px - 2)
        surface.SetFont(font)
        tw = surface.GetTextSize(str)
    end
    if tw > 1.6 * r then return false end
    local col = (not alpha or alpha >= 255) and tier.text or ColorAlpha(tier.text, alpha)
    if cur == "credits" and r >= M(16) then
        local markPx = math.Clamp(math.Round(r * 0.34), 8, M(12))
        draw.SimpleText(str, font, cx, cy - px * 0.28, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("CR", ChipTextFont(markPx), cx, cy + px * 0.46, ColorAlpha(tier.text, (alpha or 255) * 0.75),
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        return true
    end
    draw.SimpleText(str, font, cx, cy, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    return true
end

function T.DrawChip(cx, cy, r, amount, alpha, cur)
    alpha = alpha or 255
    local tier, ti = T.ChipTier(amount)
    ChipShadow(cx, cy, r)
    ChipBody(cx, cy, ti, r, true, alpha)
    return ChipText(cx, cy, r, amount, tier, alpha, cur)
end

function T.Chip(x, y, amount, size, faded)
    return T.DrawChip(x, y, size, amount, faded and 170 or 255)
end

local function ChipLayers(v)
    return 1 + math.Clamp(math.floor(math.log10(math.max(v, 1) / 1000)), 0, 2)
end

function T.ChipStack(x, y, mine, others, size, maxX, cur)
    maxX = maxX or math.huge
    mine = math.max(0, mine or 0)
    others = math.max(0, others or 0)
    local total = mine + others
    if total <= 0 then return end
    local dual = mine > 0 and others > 0
    if dual then
        local _, tio = T.ChipTier(others)
        local ko = ChipLayers(others)
        local ox = x - size * 0.45
        local oy = y + size * 0.10
        ChipShadow(ox, oy, size)
        for j = 0, ko - 1 do
            ChipBody(ox, oy - j * 0.18 * size, tio, size, j == ko - 1)
        end
    end
    local amt = mine > 0 and mine or others
    local k = dual and ChipLayers(mine) or ChipLayers(total)
    local tier, ti = T.ChipTier(amt)
    ChipShadow(x, y, size)
    for j = 0, k - 1 do
        ChipBody(x, y - j * 0.18 * size, ti, size, j == k - 1)
    end
    local topY = y - (k - 1) * 0.18 * size
    local drew = ChipText(x, topY, size, dual and mine or total, tier, 255, cur)
    if not drew then
        local str = T.ShortAmount(total, cur)
        surface.SetFont("UnifiedGambling.Table.CellSmall")
        local tw = surface.GetTextSize(str)
        local col = mine > 0 and XeninUI.Theme.Accent or UI.Muted
        local gap = M(4)
        if x + size + gap + tw > maxX then
            draw.SimpleText(str, "UnifiedGambling.Table.CellSmall", x - size - gap, topY, col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        else
            draw.SimpleText(str, "UnifiedGambling.Table.CellSmall", x + size + gap, topY, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end
end

function T.AttachAvatar(parent, sid64, size)
    local holder = parent:Add("Panel")
    holder:SetSize(size, size)
    holder:SetMouseInputEnabled(false)

    local avatar = holder:Add("XeninUI.Avatar")
    avatar:Dock(FILL)
    avatar:SetVertices(90)
    avatar:SetMouseInputEnabled(false)

    if IsValid(avatar.avatar) then
        avatar.avatar:SetMouseInputEnabled(false)
    end

    if sid64 and sid64 ~= "" and IsValid(avatar.avatar) then
        local ply = player.GetBySteamID64(sid64)
        if IsValid(ply) then
            avatar:SetPlayer(ply, 64)
        else
            avatar.avatar:SetSteamID(sid64, 64)
        end
    end

    holder.Avatar = avatar
    return holder
end

function T.PhaseColors()
    return {
        open = XeninUI.Theme.Accent,
        closed = Color(226, 168, 62),
        settle = XeninUI.Theme.Green
    }
end

