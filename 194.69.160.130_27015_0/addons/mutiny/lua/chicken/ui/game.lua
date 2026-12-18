-- oink.industries
-- lua source: addons/mutiny/lua/chicken/ui/game.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs
local cvCasinoMute = CreateClientConVar("mutiny_casino_muted", "0", true, false, "Mute all casino game sounds", 0, 1)

local S, MenuScale = MutinyUI.M, MutinyUI.MenuScale

local function CreateFonts()
    XeninUI:CreateFont("Chicken.Game.Subtitle", S(16))
    XeninUI:CreateFont("Chicken.Game.Button", S(18))
    XeninUI:CreateFont("Chicken.Game.BigButton", S(22))
    XeninUI:CreateFont("Chicken.Game.StatLabel", S(13))
    XeninUI:CreateFont("Chicken.Game.StatValue", S(16))
    XeninUI:CreateFont("Chicken.Game.LaneMult", S(15))
    XeninUI:CreateFont("Chicken.Game.HistoryDot", S(11))
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "Chicken.Game.Fonts", CreateFonts)

local INPUT_BG = Color(26, 26, 28)
local function StyleInput(entry)
    entry.Paint = function(pnl, w, h)
        draw.RoundedBox(S(6), 0, 0, w, h, INPUT_BG)
    end
end

local inactiveColor = Color(50, 50, 50)
local hoverOverlay = Color(255, 255, 255, 8)
local mutedColor = Color(150, 150, 150)
local profitColor = Color(100, 255, 100)
local bgColor = Color(22, 22, 24)
local laneColor = Color(36, 36, 39)
local laneAltColor = Color(41, 41, 44)
local dashColor = Color(255, 255, 255, 80)
local sidewalkColor = Color(92, 92, 98)
local sidewalkDark = Color(62, 62, 68)
local manholeOuter = Color(70, 70, 76)
local manholeInner = Color(48, 48, 53)
local manholeBar = Color(84, 84, 92)
local pillBg = Color(58, 58, 63)
local pillNext = XeninUI.Theme.Accent
local pillCrossed = Color(46, 204, 113)
local pillDead = Color(231, 76, 60)
local truckBody = Color(245, 248, 252)
local truckShadow = Color(0, 0, 0, 100)
local truckWindow = Color(110, 130, 160)
local truckBumper = Color(60, 90, 130)
local truckTail = Color(231, 76, 60)
local chickenBody = Color(255, 255, 255)
local chickenShade = Color(220, 224, 232)
local chickenComb = Color(231, 76, 60)
local chickenBeak = Color(252, 174, 30)
local chickenLeg = Color(252, 174, 30)
local barricadeWhite = Color(240, 240, 245)
local barricadeStripe = Color(240, 120, 28)

local nextDeny = 0

local function BetCurrencyId()
    local W = UnifiedGambling and UnifiedGambling.Wallet
    if W and W.XeninCurrencyId then return W.XeninCurrencyId() end
    return Chicken:GetCurrencyIfNil()
end

local function sndDeny()
    if cvCasinoMute:GetBool() then return end
    local now = RealTime()
    if now < nextDeny then return end
    nextDeny = now + 0.35
    UnifiedGambling.Audio.PlaySound("buttons/button10.wav")
end

local function sndStep(lane)
    if cvCasinoMute:GetBool() then return end
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    UnifiedGambling.Audio.EmitSound(ply, "garrysmod/ui_click.wav", 75, math.min(100 + lane * 2, 150), 0.5, CHAN_STATIC)
end

local function sndWin()
    if cvCasinoMute:GetBool() then return end
    UnifiedGambling.Audio.PlaySound("garrysmod/content_downloaded.wav")
end

local function sndBigWin()
    if cvCasinoMute:GetBool() then return end
    UnifiedGambling.Audio.PlaySound("garrysmod/content_downloaded.wav")
    timer.Simple(0.15, function()
        local ply = LocalPlayer()
        if not IsValid(ply) then return end
        UnifiedGambling.Audio.EmitSound(ply, "ambient/levels/labs/coinslot1.wav", 75, 110, 0.6, CHAN_STATIC)
    end)
end

local function sndPayout(mult, winnings, bet)
    if (winnings or 0) <= (bet or 0) then return end
    if (mult or 0) >= 10 then
        sndBigWin()
    else
        sndWin()
    end
end

local function panelShown(pnl)
    while IsValid(pnl) do
        if not pnl:IsVisible() then return false end
        pnl = pnl:GetParent()
    end
    return true
end

local SHEET_DIR = "ugtables"
local SHEET_FILE = "chicken_v2.png"
local SHEET_RETRY = 30
local SHEET_CELL = 512 / 2048
local SHEET_SMALL = 256 / 2048
local SHEET_SMALL_TOP = 1536 / 2048
local PNG_MAGIC = "\137PNG\r\n\26\n"

local SPR_CHICKEN, SPR_CHICKEN_HOP, SPR_CHICKEN_BLINK, SPR_CHICKEN_SHOCK = 0, 1, 2, 3
local SPR_VEHICLE, SPR_MANHOLE, SPR_BARRIER = 3, 10, 11
local SPR_LIGHT, SPR_TOPIARY, SPR_FLAME, SPR_DISC, SPR_RING = 100, 101, 102, 103, 104
local SPR_FEATHER, SPR_PILL, SPR_DUST, SPR_SHADOW = 105, 106, 107, 108
local DISC_FILL = 256 / 224
local CHICKEN_FILL = 512 / 360
local HOP_TIME = 0.34
local HOP_HEIGHT = 44

local sheet = {}

local function ValidPng(body)
    return isstring(body) and #body > 1024 and body:sub(1, 8) == PNG_MAGIC and body:sub(-8, -5) == "IEND"
end

local function SheetMaterial()
    local mat = Material("data/" .. SHEET_DIR .. "/" .. SHEET_FILE, "smooth mips")
    if mat and not mat:IsError() then
        sheet.mat = mat
    end
end

local function FetchSheet()
    sheet.busy = true
    local function fail()
        sheet.busy = false
        sheet.retryAt = SysTime() + SHEET_RETRY
    end
    http.Fetch("https://cdn.mty.gg/" .. SHEET_DIR .. "/" .. SHEET_FILE, function(body, _, _, code)
        if code ~= 200 or not ValidPng(body) then return fail() end
        file.CreateDir(SHEET_DIR)
        file.Write(SHEET_DIR .. "/" .. SHEET_FILE, body)
        sheet.busy = false
        SheetMaterial()
        if not sheet.mat then sheet.retryAt = SysTime() + SHEET_RETRY end
    end, fail)
end

local function Sheet()
    if sheet.mat then return sheet.mat end
    if sheet.busy or (sheet.retryAt and SysTime() < sheet.retryAt) then return nil end

    if not sheet.checked then
        sheet.checked = true
        local path = SHEET_DIR .. "/" .. SHEET_FILE
        if file.Exists(path, "DATA") and ValidPng(file.Read(path, "DATA")) then
            SheetMaterial()
            if sheet.mat then return sheet.mat end
        end
    end

    FetchSheet()
    return nil
end

local spriteQuad = {
    {x = 0, y = 0, u = 0, v = 0},
    {x = 0, y = 0, u = 0, v = 0},
    {x = 0, y = 0, u = 0, v = 0},
    {x = 0, y = 0, u = 0, v = 0}
}

local function TexturedQuad(mat, r, g, b, a)
    surface.SetMaterial(mat)
    surface.SetDrawColor(r, g, b, a)
    render.PushFilterMin(TEXFILTER.ANISOTROPIC)
    render.PushFilterMag(TEXFILTER.LINEAR)
    surface.DrawPoly(spriteQuad)
    render.PopFilterMag()
    render.PopFilterMin()
end

local function Sprite(index, cx, cy, w, h, rot, r, g, b, a)
    local mat = Sheet()
    if not mat then return false end
    if w <= 0 or h <= 0 then return true end

    local u0, v0, cell
    if index >= 100 then
        cell = SHEET_SMALL
        u0 = ((index - 100) % 8) * cell
        v0 = SHEET_SMALL_TOP + math.floor((index - 100) / 8) * cell
    else
        cell = SHEET_CELL
        u0 = (index % 4) * cell
        v0 = math.floor(index / 4) * cell
    end

    local u1, v1 = u0 + cell, v0 + cell
    local hw, hh = w * 0.5, h * 0.5
    local c, s = 1, 0
    if rot and rot ~= 0 then
        local rad = math.rad(rot)
        c, s = math.cos(rad), math.sin(rad)
    end

    local q = spriteQuad
    q[1].x, q[1].y, q[1].u, q[1].v = cx - hw * c + hh * s, cy - hw * s - hh * c, u0, v0
    q[2].x, q[2].y, q[2].u, q[2].v = cx + hw * c + hh * s, cy + hw * s - hh * c, u1, v0
    q[3].x, q[3].y, q[3].u, q[3].v = cx + hw * c - hh * s, cy + hw * s + hh * c, u1, v1
    q[4].x, q[4].y, q[4].u, q[4].v = cx - hw * c - hh * s, cy - hw * s + hh * c, u0, v1
    TexturedQuad(mat, r or 255, g or 255, b or 255, a or 255)
    return true
end

local function Slice(mat, index, px0, py0, px1, py1, x0, y0, x1, y1, col)
    local bu = ((index - 100) % 8) * SHEET_SMALL
    local bv = SHEET_SMALL_TOP + math.floor((index - 100) / 8) * SHEET_SMALL
    local u0, u1 = bu + px0 / 2048, bu + px1 / 2048
    local v0, v1 = bv + py0 / 2048, bv + py1 / 2048

    local q = spriteQuad
    q[1].x, q[1].y, q[1].u, q[1].v = x0, y0, u0, v0
    q[2].x, q[2].y, q[2].u, q[2].v = x1, y0, u1, v0
    q[3].x, q[3].y, q[3].u, q[3].v = x1, y1, u1, v1
    q[4].x, q[4].y, q[4].u, q[4].v = x0, y1, u0, v1
    TexturedQuad(mat, col.r, col.g, col.b, col.a or 255)
end

local function drawPill(x, y, w, h, col, textCol, text, font)
    local mat = Sheet()
    if mat and w >= h then
        local s = h / 150
        local cap = 75 * s
        local top, bottom = y - 2 * s, y + h + 2 * s
        Slice(mat, SPR_PILL, 15, 89.5, 53.5, 166.5, x - 2 * s, top, x + cap, bottom, col)
        Slice(mat, SPR_PILL, 53.5, 89.5, 202.5, 166.5, x + cap, top, x + w - cap, bottom, col)
        Slice(mat, SPR_PILL, 202.5, 89.5, 241, 166.5, x + w - cap, top, x + w + 2 * s, bottom, col)
    else
        draw.RoundedBox(h / 2, x, y, w, h, col)
    end
    draw.SimpleText(text, font, x + w / 2, y + h / 2, textCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

local function drawDashedLine(x, y1, y2, segLen, gapLen, thick, col)
    surface.SetDrawColor(col)
    local y = y1
    while y < y2 do
        local h = math.min(segLen, y2 - y)
        surface.DrawRect(x - thick / 2, y, thick, h)
        y = y + segLen + gapLen
    end
end

local function drawCircle(cx, cy, r, segs, col)
    if Sprite(SPR_DISC, cx, cy, r * 2 * DISC_FILL, r * 2 * DISC_FILL, 0, col.r, col.g, col.b, col.a) then return end

    surface.SetDrawColor(col)
    draw.NoTexture()
    local poly = {}
    for i = 0, segs do
        local a = math.rad(i / segs * 360)
        poly[i + 1] = {  x = cx + math.cos(a) * r, y = cy + math.sin(a) * r, u = 0, v = 0 }
    end
    surface.DrawPoly(poly)
end

local function drawEllipse(cx, cy, rx, ry, segs, col)
    if Sprite(SPR_DISC, cx, cy, rx * 2 * DISC_FILL, ry * 2 * DISC_FILL, 0, col.r, col.g, col.b, col.a) then return end

    surface.SetDrawColor(col)
    draw.NoTexture()
    local poly = {}
    for i = 0, segs do
        local a = math.rad(i / segs * 360)
        poly[i + 1] = {  x = cx + math.cos(a) * rx, y = cy + math.sin(a) * ry, u = 0, v = 0 }
    end
    surface.DrawPoly(poly)
end

local function drawManhole(cx, cy, r)
    if Sprite(SPR_MANHOLE, cx, cy, r * 2.404, r * 2.404) then return end

    drawEllipse(cx, cy + 2, r * 1.05, r * 0.46, 28, Color(0, 0, 0, 90))
    drawEllipse(cx, cy, r, r * 0.42, 28, Color(24, 24, 26))
    drawEllipse(cx, cy - 1, r * 0.96, r * 0.40, 28, manholeOuter)
    drawEllipse(cx, cy - 2, r * 0.86, r * 0.34, 28, manholeInner)

    surface.SetDrawColor(manholeBar)
    for i = -1, 1 do
        local barY = cy - 2 + i * r * 0.10 - 1
        local halfWidth = math.sqrt(math.max(0, (r * 0.78) ^ 2 - (i * r * 0.24 * 2.4) ^ 2)) * 0.72
        surface.DrawRect(cx - halfWidth, barY, halfWidth * 2, 2)
    end
end

local function drawChicken(cx, cy, size, flash, scaleX, scaleY)
    scaleX = scaleX or 1
    scaleY = scaleY or 1

    local body = flash and Color(255, 255, 235) or chickenBody
    local wingCol = Color(225, 230, 240)
    local wattle = Color(220, 65, 60)
    local beakDark = Color(208, 128, 18)

    local bodyRX = size * 0.34 * scaleX
    local bodyRY = size * 0.30 * scaleY
    local bodyCx = cx
    local bodyCy = cy + size * 0.12 * scaleY

    drawEllipse(bodyCx, bodyCy + bodyRY * 1.00, bodyRX * 1.10, bodyRY * 0.16, 18, Color(0, 0, 0, 110))

    surface.SetDrawColor(body)
    draw.NoTexture()
    do
        local rootX = bodyCx - bodyRX * 0.72
        local rootY = bodyCy - bodyRY * 0.10
        local feathers = { { ang = 162, len = 0.20 }, { ang = 142, len = 0.24 }, { ang = 122, len = 0.20 } }
        for _, f in ipairs(feathers) do
            local a = math.rad(f.ang)
            local lx = math.cos(a) * size * f.len * scaleX
            local ly = math.sin(a) * size * f.len * scaleY
            local thickX = size * 0.07 * scaleX
            local thickY = size * 0.07 * scaleY
            local nx, ny = -math.sin(a), math.cos(a)
            surface.DrawPoly({
                {  x = rootX - nx * thickX, y = rootY - ny * thickY, u = 0, v = 0 },
                {  x = rootX + lx, y = rootY + ly, u = 0, v = 0 },
                {  x = rootX + nx * thickX, y = rootY + ny * thickY, u = 0, v = 0 },
            })
        end
    end

    local legW = math.max(2, size * 0.05 * scaleX)
    local legSpread = size * 0.11 * scaleX
    local legTopY = bodyCy + bodyRY * 0.55
    local legBotY = bodyCy + bodyRY * 0.95 + size * 0.07 * scaleY
    surface.SetDrawColor(chickenLeg)
    draw.NoTexture()
    surface.DrawRect(bodyCx - legSpread - legW * 0.5, legTopY, legW, legBotY - legTopY)
    surface.DrawRect(bodyCx + legSpread - legW * 0.5, legTopY, legW, legBotY - legTopY)

    local toeLenX = size * 0.10 * scaleX
    local toeLenY = size * 0.06 * scaleY
    local toeThick = math.max(2, size * 0.028 * scaleX)
    local function drawFoot(footCx)
        for k = -1, 1 do
            local tipX = footCx + k * toeLenX * 0.6
            local tipY = legBotY + (k == 0 and toeLenY or toeLenY * 0.78)
            surface.SetDrawColor(chickenLeg)
            surface.DrawPoly({
                {  x = footCx - toeThick * 0.5, y = legBotY - 1, u = 0, v = 0 },
                {  x = footCx + toeThick * 0.5, y = legBotY - 1, u = 0, v = 0 },
                {  x = tipX + toeThick * 0.35, y = tipY, u = 0, v = 0 },
                {  x = tipX - toeThick * 0.35, y = tipY, u = 0, v = 0 },
            })
        end
    end
    drawFoot(bodyCx - legSpread)
    drawFoot(bodyCx + legSpread)

    drawEllipse(bodyCx, bodyCy, bodyRX, bodyRY, 32, body)

    do
        local wcx = bodyCx + bodyRX * 0.05
        local wcy = bodyCy + bodyRY * 0.10
        local wrx = bodyRX * 0.50
        local wry = bodyRY * 0.55
        local wing = {}
        for i = 0, 28 do
            local t = i / 28
            local a = math.rad(15 + t * 195)
            wing[i + 1] = {  x = wcx + math.cos(a) * wrx, y = wcy + math.sin(a) * wry, u = 0, v = 0 }
        end
        surface.SetDrawColor(wingCol)
        draw.NoTexture()
        surface.DrawPoly(wing)

        surface.SetDrawColor(200, 208, 222, 220)
        for i = 1, 3 do
            local fx = wcx - wrx * 0.30 + (i - 1) * wrx * 0.30
            surface.DrawLine(fx, wcy + wry * 0.10, fx + wrx * 0.10, wcy + wry * 0.55)
        end
    end

    local headRX = size * 0.22 * scaleX
    local headRY = size * 0.21 * scaleY
    local headCx = bodyCx + bodyRX * 0.45
    local headCy = bodyCy - bodyRY * 0.70
    drawEllipse(headCx, headCy, headRX, headRY, 28, body)

    surface.SetDrawColor(chickenComb)
    draw.NoTexture()
    do
        local combRowCx = headCx - headRX * 0.10
        local bumpRX = headRX * 0.24
        local bumpRY = headRY * 0.48
        local bumpCY = headCy - headRY * 1.18
        for i = -1, 1 do
            drawEllipse(combRowCx + i * bumpRX * 1.40, bumpCY, bumpRX, bumpRY, 18, chickenComb)
        end
    end

    do
        local bx = headCx + headRX * 0.85
        local by = headCy + headRY * 0.05
        local bl = headRX * 0.78
        surface.SetDrawColor(chickenBeak)
        surface.DrawPoly({
            {  x = bx, y = by - headRY * 0.16, u = 0, v = 0 },
            {  x = bx + bl, y = by + headRY * 0.02, u = 0, v = 0 },
            {  x = bx, y = by + headRY * 0.10, u = 0, v = 0 },
        })
        surface.SetDrawColor(beakDark)
        surface.DrawPoly({
            {  x = bx, y = by + headRY * 0.10, u = 0, v = 0 },
            {  x = bx + bl * 0.85, y = by + headRY * 0.10, u = 0, v = 0 },
            {  x = bx, y = by + headRY * 0.28, u = 0, v = 0 },
        })
    end

    do
        local wcx = headCx + headRX * 0.65
        local wcy = headCy + headRY * 0.36
        local wrx = headRX * 0.24
        local wry = headRY * 0.34
        drawEllipse(wcx, wcy, wrx, wry, 16, wattle)
        drawEllipse(wcx - wrx * 0.55, wcy - wry * 0.30, wrx * 0.62, wry * 0.55, 14, wattle)
        surface.SetDrawColor(Color(180, 40, 40))
        drawEllipse(wcx + wrx * 0.20, wcy + wry * 0.30, wrx * 0.45, wry * 0.40, 12, Color(180, 40, 40))
    end

    local eyeX = headCx + headRX * 0.30
    local eyeY = headCy - headRY * 0.12
    local eyeR = math.max(3, size * 0.07 * math.min(scaleX, scaleY))
    drawCircle(eyeX, eyeY, eyeR, 16, Color(22, 22, 26))
    drawCircle(eyeX + eyeR * 0.32, eyeY - eyeR * 0.32, eyeR * 0.42, 10, Color(255, 255, 255))
end

local function drawTruck(cx, topY, w, h)
    local x = cx - w / 2
    local y = topY

    surface.SetDrawColor(truckShadow)
    draw.NoTexture()
    draw.RoundedBox(10, x + 5, y + 8, w, h, truckShadow)

    surface.SetDrawColor(20, 20, 20)
    surface.DrawRect(x + w * 0.04, y + h * 0.78, w * 0.16, h * 0.18)
    surface.DrawRect(x + w * 0.80, y + h * 0.78, w * 0.16, h * 0.18)

    draw.RoundedBox(8, x, y, w, h * 0.22, truckBumper)
    draw.RoundedBox(10, x, y + h * 0.16, w, h * 0.66, truckBody)

    surface.SetDrawColor(220, 224, 232)
    surface.DrawRect(x, y + h * 0.16, w, 4)

    draw.RoundedBox(6, x + w * 0.08, y + h * 0.30, w * 0.84, h * 0.22, truckWindow)
    draw.RoundedBox(2, x + w * 0.50, y + h * 0.30, 2, h * 0.22, Color(60, 80, 110))

    surface.SetDrawColor(truckTail)
    surface.DrawRect(x + w * 0.08, y + h * 0.62, w * 0.18, h * 0.10)
    surface.DrawRect(x + w * 0.74, y + h * 0.62, w * 0.18, h * 0.10)

    surface.SetDrawColor(0, 0, 0, 80)
    surface.DrawRect(x + w * 0.08, y + h * 0.66, w * 0.18, 2)
    surface.DrawRect(x + w * 0.74, y + h * 0.66, w * 0.18, 2)

    draw.RoundedBox(4, x - 3, y + h * 0.28, 6, h * 0.30, Color(30, 38, 52))
    draw.RoundedBox(4, x + w - 3, y + h * 0.28, 6, h * 0.30, Color(30, 38, 52))
end

local function drawCar(cx, topY, w, h)
    local x = cx - w / 2
    local y = topY

    draw.RoundedBox(10, x + 4, y + 6, w, h, truckShadow)

    surface.SetDrawColor(20, 20, 20)
    surface.DrawRect(x - 2, y + h * 0.55, 6, h * 0.18)
    surface.DrawRect(x + w - 4, y + h * 0.55, 6, h * 0.18)
    surface.DrawRect(x + w * 0.04, y + h * 0.84, w * 0.16, h * 0.14)
    surface.DrawRect(x + w * 0.80, y + h * 0.84, w * 0.16, h * 0.14)

    draw.RoundedBox(12, x + w * 0.04, y, w * 0.92, h * 0.92, Color(241, 196, 15))
    draw.RoundedBox(8, x + w * 0.10, y + h * 0.10, w * 0.80, h * 0.30, Color(70, 90, 130))
    draw.RoundedBox(8, x + w * 0.10, y + h * 0.50, w * 0.80, h * 0.32, Color(110, 140, 180))

    surface.SetDrawColor(0, 0, 0)
    surface.DrawRect(x + w * 0.10, y + h * 0.40, w * 0.80, 4)

    surface.SetDrawColor(255, 255, 220)
    surface.DrawRect(x + w * 0.12, y + h * 0.04, w * 0.20, 6)
    surface.DrawRect(x + w * 0.68, y + h * 0.04, w * 0.20, 6)

    surface.SetDrawColor(255, 60, 60)
    surface.DrawRect(x + w * 0.10, y + h * 0.86, w * 0.18, 4)
    surface.DrawRect(x + w * 0.72, y + h * 0.86, w * 0.18, 4)
end

local function drawPoliceCar(cx, topY, w, h)
    local x = cx - w / 2
    local y = topY

    draw.RoundedBox(10, x + 4, y + 6, w, h, truckShadow)

    surface.SetDrawColor(20, 20, 20)
    surface.DrawRect(x - 2, y + h * 0.55, 6, h * 0.18)
    surface.DrawRect(x + w - 4, y + h * 0.55, 6, h * 0.18)
    surface.DrawRect(x + w * 0.04, y + h * 0.84, w * 0.16, h * 0.14)
    surface.DrawRect(x + w * 0.80, y + h * 0.84, w * 0.16, h * 0.14)

    draw.RoundedBox(12, x + w * 0.04, y, w * 0.92, h * 0.92, Color(35, 45, 70))
    draw.RoundedBox(0, x + w * 0.04, y + h * 0.42, w * 0.92, h * 0.16, Color(245, 248, 252))

    draw.RoundedBox(8, x + w * 0.10, y + h * 0.10, w * 0.80, h * 0.28, Color(60, 75, 110))
    draw.RoundedBox(8, x + w * 0.10, y + h * 0.58, w * 0.80, h * 0.26, Color(80, 100, 140))

    draw.RoundedBox(2, x + w * 0.30, y - 4, w * 0.18, 6, Color(64, 130, 255))
    draw.RoundedBox(2, x + w * 0.52, y - 4, w * 0.18, 6, Color(231, 76, 60))

    surface.SetDrawColor(255, 255, 220)
    surface.DrawRect(x + w * 0.12, y + h * 0.04, w * 0.20, 6)
    surface.DrawRect(x + w * 0.68, y + h * 0.04, w * 0.20, 6)
end

local function drawSportsCar(cx, topY, w, h)
    local x = cx - w / 2
    local y = topY

    draw.RoundedBox(10, x + 4, y + 6, w, h, truckShadow)

    surface.SetDrawColor(20, 20, 20)
    surface.DrawRect(x - 2, y + h * 0.55, 6, h * 0.18)
    surface.DrawRect(x + w - 4, y + h * 0.55, 6, h * 0.18)
    surface.DrawRect(x + w * 0.04, y + h * 0.86, w * 0.16, h * 0.12)
    surface.DrawRect(x + w * 0.80, y + h * 0.86, w * 0.16, h * 0.12)

    draw.RoundedBox(16, x + w * 0.06, y + h * 0.04, w * 0.88, h * 0.88, Color(231, 76, 60))
    draw.RoundedBox(8, x + w * 0.16, y + h * 0.18, w * 0.68, h * 0.24, Color(40, 50, 70))
    draw.RoundedBox(8, x + w * 0.16, y + h * 0.50, w * 0.68, h * 0.28, Color(70, 90, 130))

    surface.SetDrawColor(180, 60, 50)
    surface.DrawRect(x + w * 0.06, y + h * 0.46, w * 0.88, 3)

    surface.SetDrawColor(255, 255, 220)
    surface.DrawRect(x + w * 0.14, y + h * 0.06, w * 0.16, 5)
    surface.DrawRect(x + w * 0.70, y + h * 0.06, w * 0.16, 5)

    surface.SetDrawColor(255, 80, 80)
    surface.DrawRect(x + w * 0.14, y + h * 0.86, w * 0.16, 4)
    surface.DrawRect(x + w * 0.70, y + h * 0.86, w * 0.16, 4)
end

local function drawDeliveryVan(cx, topY, w, h)
    local x = cx - w / 2
    local y = topY

    draw.RoundedBox(10, x + 4, y + 6, w, h, truckShadow)

    surface.SetDrawColor(20, 20, 20)
    surface.DrawRect(x - 3, y + h * 0.50, 6, h * 0.20)
    surface.DrawRect(x + w - 3, y + h * 0.50, 6, h * 0.20)
    surface.DrawRect(x + w * 0.04, y + h * 0.84, w * 0.16, h * 0.14)
    surface.DrawRect(x + w * 0.80, y + h * 0.84, w * 0.16, h * 0.14)

    draw.RoundedBox(8, x, y, w, h * 0.20, Color(60, 90, 130))
    draw.RoundedBox(10, x, y + h * 0.16, w, h * 0.68, Color(120, 180, 240))

    draw.RoundedBox(6, x + w * 0.10, y + h * 0.26, w * 0.80, h * 0.16, Color(70, 100, 140))
    surface.SetDrawColor(220, 230, 245)
    surface.DrawRect(x + w * 0.50, y + h * 0.26, 2, h * 0.16)

    surface.SetDrawColor(255, 255, 255)
    surface.DrawRect(x + w * 0.20, y + h * 0.50, w * 0.60, 3)
    surface.DrawRect(x + w * 0.30, y + h * 0.58, w * 0.40, 3)

    surface.SetDrawColor(255, 80, 80)
    surface.DrawRect(x + w * 0.08, y + h * 0.66, w * 0.16, 6)
    surface.DrawRect(x + w * 0.76, y + h * 0.66, w * 0.16, 6)
end

local function drawCementMixer(cx, topY, w, h)
    local x = cx - w / 2
    local y = topY

    draw.RoundedBox(10, x + 4, y + 6, w, h, truckShadow)

    surface.SetDrawColor(20, 20, 20)
    surface.DrawRect(x + w * 0.04, y + h * 0.84, w * 0.16, h * 0.16)
    surface.DrawRect(x + w * 0.40, y + h * 0.84, w * 0.16, h * 0.16)
    surface.DrawRect(x + w * 0.80, y + h * 0.84, w * 0.16, h * 0.16)

    draw.RoundedBox(8, x, y, w, h * 0.20, Color(60, 90, 130))
    draw.RoundedBox(8, x, y + h * 0.16, w, h * 0.30, Color(245, 248, 252))
    draw.RoundedBox(6, x + w * 0.10, y + h * 0.22, w * 0.80, h * 0.18, Color(80, 110, 150))

    drawEllipse(cx, y + h * 0.66, w * 0.42, h * 0.26, 24, Color(220, 130, 30))
    drawEllipse(cx, y + h * 0.66, w * 0.36, h * 0.20, 20, Color(180, 100, 20))
    surface.SetDrawColor(140, 80, 10)
    for i = 0, 3 do
        local a = math.rad(i * 45)
        surface.DrawRect(cx + math.cos(a) * w * 0.18 - 1, y + h * 0.66 + math.sin(a) * h * 0.10 - 1, 3, 3)
    end
end

local VEHICLE_DRAWERS = {
    drawTruck,
    drawCar,
    drawPoliceCar,
    drawSportsCar,
    drawDeliveryVan,
    drawCementMixer,
}

local function drawVehicle(kind, cx, topY, w, h)
    local size = w * 512 / 300
    if Sprite(SPR_VEHICLE + kind, cx, topY + h / 2, size, size) then return end

    local drawer = VEHICLE_DRAWERS[kind] or drawTruck
    drawer(cx, topY, w, h)
end

local function drawFlameTongue(cx, baseY, w, h, alpha)
    if Sprite(SPR_FLAME, cx, baseY - h * 0.509, w * 2.56, h * 1.1636, 0, 255, 255, 255, alpha) then return end

    surface.SetDrawColor(40, 12, 8, alpha)
    draw.NoTexture()
    surface.DrawPoly({
        {  x = cx - w * 0.55, y = baseY + 4, u = 0, v = 0 },
        {  x = cx, y = baseY - h * 0.05, u = 0, v = 0 },
        {  x = cx + w * 0.55, y = baseY + 4, u = 0, v = 0 },
    })

    surface.SetDrawColor(220, 50, 25, alpha)
    surface.DrawPoly({
        {  x = cx - w * 0.50, y = baseY, u = 0, v = 0 },
        {  x = cx, y = baseY - h, u = 0, v = 0 },
        {  x = cx + w * 0.50, y = baseY, u = 0, v = 0 },
    })

    surface.SetDrawColor(255, 130, 30, alpha)
    surface.DrawPoly({
        {  x = cx - w * 0.32, y = baseY - h * 0.12, u = 0, v = 0 },
        {  x = cx, y = baseY - h * 0.85, u = 0, v = 0 },
        {  x = cx + w * 0.32, y = baseY - h * 0.12, u = 0, v = 0 },
    })

    surface.SetDrawColor(255, 220, 60, alpha)
    surface.DrawPoly({
        {  x = cx - w * 0.18, y = baseY - h * 0.30, u = 0, v = 0 },
        {  x = cx, y = baseY - h * 0.65, u = 0, v = 0 },
        {  x = cx + w * 0.18, y = baseY - h * 0.30, u = 0, v = 0 },
    })
end

local smokeDark = Color(44, 44, 48, 0)
local smokeLight = Color(62, 62, 68, 0)
local emberColor = Color(255, 200, 40, 220)

local function drawFireFromManhole(cx, baseY, r, anim, embers)
    local spread = math.min(1, anim * 1.6)
    local mainH = r * 3.2 * spread

    local time = CurTime()
    local tongues = 7
    for i = 1, tongues do
        local off = (i - (tongues + 1) / 2) * r * 0.22
        local flicker = 0.65 + math.abs(math.sin(time * 9 + i * 1.3)) * 0.45
        local h = mainH * flicker * (0.7 + (i == math.ceil(tongues / 2) and 0.5 or 0))
        local w = r * 0.55 * (0.8 + math.sin(time * 11 + i) * 0.15)
        drawFlameTongue(cx + off + math.sin(time * 8 + i * 2) * 3, baseY, w, h, math.min(255, 220 * spread))
    end

    smokeDark.a = 80 * spread
    smokeLight.a = 60 * spread
    drawEllipse(cx, baseY - mainH * 1.05, r * 1.2 * spread, r * 0.45 * spread, 16, smokeDark)
    drawEllipse(cx - r * 0.4, baseY - mainH * 1.30, r * 0.7 * spread, r * 0.30 * spread, 14, smokeLight)
    drawEllipse(cx + r * 0.4, baseY - mainH * 1.20, r * 0.7 * spread, r * 0.30 * spread, 14, smokeLight)

    if embers then
        for _, e in ipairs(embers) do
            local fade = math.max(0, 1 - e.t / 1.4)
            emberColor.g, emberColor.a = 200 - e.t * 100, 220 * fade
            drawCircle(cx + e.x, baseY + e.y, 2, 8, emberColor)
        end
    end
end

local function drawBaitFire(cx, baseY, r, info)
    local time = CurTime() * info.speed + info.phase
    local cycle = info.cycle
    local phaseT = (time % cycle) / cycle
    local active = phaseT < 0.55
    if not active then return end

    local rampIn = math.min(1, phaseT / 0.10)
    local rampOut = math.min(1, (0.55 - phaseT) / 0.12)
    local intensity = math.min(rampIn, rampOut)
    if intensity <= 0 then return end

    local heightScale = r * 1.6 * intensity

    local tongues = 4
    for i = 1, tongues do
        local off = (i - (tongues + 1) / 2) * r * 0.18
        local flicker = 0.6 + math.abs(math.sin(time * 12 + i * 1.7)) * 0.45
        local hh = heightScale * flicker
        local ww = r * 0.40 * (0.7 + math.sin(time * 14 + i) * 0.18)
        local cxOff = cx + off + math.sin(time * 9 + i * 2) * 2

        drawFlameTongue(cxOff, baseY, ww, hh, math.min(220, 220 * intensity))
    end
end

local function drawBarrier(cx, baseY, laneW)
    local barW = math.min(laneW * 0.78, 90 * MenuScale())
    local barH = 9
    local x = cx - barW / 2

    if Sprite(SPR_BARRIER, cx, baseY + barW * 0.1505, barW * 1.1011, barW * 1.1011) then return end

    draw.RoundedBox(2, x + 8, baseY + barH, 4, 14, Color(52, 52, 58))
    draw.RoundedBox(2, x + barW - 12, baseY + barH, 4, 14, Color(52, 52, 58))
    draw.RoundedBox(2, x + 8, baseY + barH + 12, 4, 4, Color(30, 30, 34))
    draw.RoundedBox(2, x + barW - 12, baseY + barH + 12, 4, 4, Color(30, 30, 34))

    draw.RoundedBox(3, x + 1, baseY + 2, barW, barH, Color(0, 0, 0, 150))
    draw.RoundedBox(3, x, baseY, barW, barH, barricadeWhite)

    local stripeW = barW / 5
    surface.SetDrawColor(barricadeStripe)
    draw.NoTexture()
    for i = 0, 4 do
        local sx = x + i * stripeW
        surface.DrawPoly({
            {  x = sx, y = baseY, u = 0, v = 0 },
            {  x = sx + stripeW * 0.45, y = baseY, u = 0, v = 0 },
            {  x = sx + stripeW * 0.05, y = baseY + barH, u = 0, v = 0 },
            {  x = sx - stripeW * 0.40, y = baseY + barH, u = 0, v = 0 },
        })
    end

    surface.SetDrawColor(0, 0, 0, 70)
    surface.DrawRect(x, baseY + barH - 2, barW, 2)
end

local function drawTrafficLight(centerX, topY)
    local size = S(128)
    if Sprite(SPR_LIGHT, centerX + 1, topY + S(54), size, size) then return end

    local housingW, housingH = 60, 28
    local hx = centerX - housingW / 2
    local hy = topY

    draw.RoundedBox(housingH / 2, hx + 2, hy + 3, housingW, housingH, Color(0, 0, 0, 110))
    draw.RoundedBox(housingH / 2, hx, hy, housingW, housingH, Color(64, 64, 72))
    draw.RoundedBox((housingH - 6) / 2, hx + 3, hy + 3, housingW - 6, housingH - 6, Color(28, 28, 32))

    drawCircle(hx + housingW * 0.30, hy + housingH * 0.50, 8, 18, Color(62, 62, 70))
    drawCircle(hx + housingW * 0.30, hy + housingH * 0.50, 6, 18, Color(42, 42, 48))

    drawCircle(hx + housingW * 0.70, hy + housingH * 0.50, 8, 18, Color(252, 175, 30))
    drawCircle(hx + housingW * 0.70 - 2, hy + housingH * 0.50 - 2, 3, 12, Color(255, 230, 120))

    local poleW = 7
    local poleTop = hy + housingH
    local poleBottom = poleTop + 64
    draw.RoundedBox(2, centerX - poleW / 2 + 2, poleTop + 2, poleW, poleBottom - poleTop, Color(0, 0, 0, 90))
    draw.RoundedBox(2, centerX - poleW / 2, poleTop, poleW, poleBottom - poleTop, Color(78, 78, 86))
    surface.SetDrawColor(56, 56, 62)
    surface.DrawRect(centerX - poleW / 2, poleTop, 2, poleBottom - poleTop)

    local baseW, baseH = 28, 14
    draw.RoundedBox(5, centerX - baseW / 2 + 2, poleBottom + 2, baseW, baseH, Color(0, 0, 0, 110))
    draw.RoundedBox(5, centerX - baseW / 2, poleBottom, baseW, baseH, Color(64, 64, 72))
    draw.RoundedBox(3, centerX - baseW / 2 + 3, poleBottom + 3, baseW - 6, baseH - 6, Color(48, 48, 54))
end

local SLAB_COL_W = 30

local SLAB_LIGHT = Color(134, 134, 142)
local SLAB_MID = Color(112, 112, 120)
local SLAB_DARK = Color(90, 90, 98)
local SLAB_EDGE = Color(30, 30, 34)
local SLAB_HI = Color(176, 176, 186)
local SLAB_MORTAR = Color(20, 20, 22)
local SLAB_SHADES = {[0] = SLAB_LIGHT, SLAB_MID, SLAB_DARK, SLAB_MID}

local function drawSlabRange(startX, rTop, rBottom)
    local colW = S(SLAB_COL_W)
    local rangeH = rBottom - rTop
    if rangeH < 20 then return end
    surface.SetDrawColor(SLAB_MORTAR)
    surface.DrawRect(startX - 2, rTop, colW + 4, rangeH)

    local count = math.max(1, math.floor(rangeH / (110 * MenuScale()) + 0.5))
    local sectionH = rangeH / count

    for i = 0, count - 1 do
        local slabTop = rTop + i * sectionH
        local slabBottom = rTop + (i + 1) * sectionH - 3
        local hh = slabBottom - slabTop
        if hh > 4 then
            surface.SetDrawColor(SLAB_SHADES[i % 4])
            surface.DrawRect(startX, slabTop, colW, hh)

            surface.SetDrawColor(SLAB_HI)
            surface.DrawRect(startX, slabTop, colW, 2)
            surface.DrawRect(startX, slabTop, 2, hh)

            surface.SetDrawColor(SLAB_EDGE)
            surface.DrawRect(startX, slabBottom - 3, colW, 3)
            surface.SetDrawColor(0, 0, 0, 120)
            surface.DrawRect(startX + colW - 2, slabTop, 2, hh)
        end
    end
end

local function drawCurbSlabs(rightX, y1, y2, gapTop, gapBottom)
    local startX = rightX - S(SLAB_COL_W)
    if gapTop and gapBottom and gapBottom > gapTop then
        drawSlabRange(startX, y1, gapTop)
        drawSlabRange(startX, gapBottom, y2)
    else
        drawSlabRange(startX, y1, y2)
    end
end

local function drawTopiary(centerX, baseY, w)
    if Sprite(SPR_TOPIARY, centerX, baseY - w * 0.3, w * 1.4027, w * 1.4027) then return end

    drawEllipse(centerX, baseY + 4, w * 0.55, 6, 16, Color(0, 0, 0, 110))

    local col = Color(34, 84, 52)
    local hi = Color(54, 116, 72)

    drawCircle(centerX - w * 0.22, baseY - w * 0.20, w * 0.30, 22, col)
    drawCircle(centerX + w * 0.22, baseY - w * 0.20, w * 0.30, 22, col)
    drawCircle(centerX, baseY - w * 0.42, w * 0.34, 24, col)
    drawCircle(centerX, baseY - w * 0.10, w * 0.36, 24, col)

    drawCircle(centerX - w * 0.10, baseY - w * 0.38, w * 0.10, 16, hi)
    drawCircle(centerX + w * 0.12, baseY - w * 0.32, w * 0.08, 14, hi)
end

local function drawConfettiPiece(x, y, t, col, piece)
    local rot = t * 360
    if piece and piece.flip then
        local alpha = math.Clamp((2.5 - t) / 0.5, 0, 1) * 255
        local flutter = 0.3 + 0.7 * math.abs(math.sin(t * piece.flip))
        if Sprite(SPR_PILL, x, y, 17, 17 * flutter, t * piece.vr, col.r, col.g, col.b, alpha) then return end
    end

    surface.SetDrawColor(col)
    draw.NoTexture()
    local s = 4
    local cosA = math.cos(math.rad(rot))
    local sinA = math.sin(math.rad(rot))
    local poly = {
        {  x = x - s * cosA, y = y - s * sinA, u = 0, v = 0 },
        {  x = x + s * sinA, y = y - s * cosA, u = 0, v = 0 },
        {  x = x + s * cosA, y = y + s * sinA, u = 0, v = 0 },
        {  x = x - s * sinA, y = y + s * cosA, u = 0, v = 0 },
    }
    surface.DrawPoly(poly)
end

local CONFETTI_COLORS = {
    Color(255, 215, 0),
    Color(46, 204, 113),
    Color(52, 152, 219),
    Color(231, 76, 60),
    Color(241, 196, 15),
}

local function paintChicken(cx, groundY, size, m, flash, shakeX, shakeY)
    cx = cx + (shakeX or 0)
    groundY = groundY + (shakeY or 0)

    local lift = m.air * HOP_HEIGHT * (size / 76)
    if not Sheet() then
        drawChicken(cx, groundY - lift, size, flash, m.sx, m.sy)
        return
    end

    local feet = size * 0.5
    local shadow = size * 1.1 * (1 - 0.35 * m.air)
    Sprite(SPR_SHADOW, cx, groundY + feet - 2, shadow, shadow * 0.26, 0, 255, 255, 255, 210 * (1 - 0.5 * m.air))
    Sprite(m.pose, cx, groundY + feet - lift - feet * m.sy, size * CHICKEN_FILL * m.sx, size * CHICKEN_FILL * m.sy, m.lean,
        255, 255, flash and 225 or 255)
end

local ROAD = {}

function ROAD:ResetMotion()
    self.Motion = {air = 0, sx = 1, sy = 1, lean = 0, pose = SPR_CHICKEN}
    self.Hop = nil
    self.SettleT = nil
    self.Victory = nil
    self.IdleT = 0
    self.Dust = {}
    self.Feathers = {}
    self.Smoke = {}
    self.Flung = nil
    self.Struck = false
    self.BarrierDusted = {}
    self.HitStopUntil = 0
end

function ROAD:StartHop(lane)
    self.Hop = {from = self.ChickenPos, to = lane, t = 0, dur = HOP_TIME}
    self.SettleT = nil
end

function ROAD:SpawnDust(lane, oy, count)
    for i = 1, count do
        local side = (i % 2 == 0) and 1 or -1
        self.Dust[#self.Dust + 1] = {
            lane = lane,
            ox = side * math.Rand(4, 14),
            oy = oy + math.Rand(-3, 2),
            vx = side * math.Rand(30, 95),
            vy = -math.Rand(8, 34),
            r = math.Rand(5, 9),
            t = 0,
            life = math.Rand(0.32, 0.55)
        }
    end
end

function ROAD:Fling(x, y, fire)
    local spin = (math.random(0, 1) == 1) and 1 or -1
    self.Flung = {
        x = x,
        y = y,
        vx = math.Rand(-150, 150),
        vy = fire and -780 or 940,
        g = fire and 1900 or 0,
        rot = 0,
        vr = spin * math.Rand(620, 980),
        t = 0,
        shade = fire and 58 or 255,
        smokeAt = fire and 0 or nil
    }

    for i = 1, fire and 9 or 15 do
        self.Feathers[#self.Feathers + 1] = {
            x = x + math.Rand(-10, 10),
            y = y + math.Rand(-14, 6),
            vx = math.Rand(-270, 270),
            vy = math.Rand(-350, -60),
            rot = math.Rand(0, 360),
            vr = math.Rand(-420, 420),
            t = 0,
            life = math.Rand(1.0, 1.7),
            phase = math.Rand(0, 6.28),
            size = math.Rand(16, 26),
            shade = fire and 92 or 255
        }
    end

    self.HitStopUntil = RealTime() + 0.06
end

function ROAD:ThinkMotion(dt)
    local m = self.Motion
    self.IdleT = self.IdleT + dt

    local hop = self.Hop
    if hop then
        hop.t = hop.t + dt
        local p = math.min(1, hop.t / hop.dur)

        if p < 0.18 then
            local k = math.sin(p / 0.18 * math.pi * 0.5)
            m.air, m.lean = 0, 0
            m.sx, m.sy = 1 + 0.16 * k, 1 - 0.22 * k
            m.pose = SPR_CHICKEN
            self.ChickenPos = hop.from
        elseif p < 0.86 then
            local q = (p - 0.18) / 0.68
            local v = math.abs(math.cos(q * math.pi))
            m.air = math.sin(q * math.pi)
            m.sx, m.sy = 1 - 0.09 * v, 1 + 0.15 * v
            m.lean = Lerp(q, -13, 11)
            m.pose = SPR_CHICKEN_HOP
            self.ChickenPos = Lerp(q, hop.from, hop.to)
        else
            local k = 1 - (p - 0.86) / 0.14
            m.air, m.lean = 0, 0
            m.sx, m.sy = 1 + 0.20 * k, 1 - 0.24 * k
            m.pose = SPR_CHICKEN
            self.ChickenPos = hop.to
            if not hop.landed then
                hop.landed = true
                self:SpawnDust(hop.to, 0, 6)
            end
        end

        if p >= 1 then
            self.Hop = nil
            self.SettleT = 0
        end
        return
    end

    self.ChickenPos = self.CurrentLane

    if self.State == "cashout" and self.Victory and self.Victory < 0.9 then
        self.Victory = self.Victory + dt
        local q = (self.Victory % 0.45) / 0.45
        local up = math.sin(q * math.pi)
        m.air = up * 0.6
        m.lean = math.sin(q * math.pi * 2) * 7
        m.sx, m.sy = 1 - 0.06 * up, 1 + 0.10 * up
        m.pose = up > 0.2 and SPR_CHICKEN_HOP or SPR_CHICKEN
        return
    end

    local settle = 0
    if self.SettleT then
        self.SettleT = self.SettleT + dt
        settle = math.sin(self.SettleT * 34) * math.exp(-self.SettleT * 11) * 0.07
        if self.SettleT > 0.5 then self.SettleT = nil end
    end

    local breath = math.sin(self.IdleT * 2.4) * 0.016
    m.air = 0
    m.sy = 1 + breath + settle
    m.sx = 1 - breath * 0.7 - settle * 0.8

    if self.State == "dead" then
        m.pose = SPR_CHICKEN_SHOCK
        m.lean = math.sin(self.IdleT * 70) * 2.5
        return
    end

    m.lean = 0

    local now = RealTime()
    if now >= (self.NextBlink or 0) then
        self.BlinkUntil = now + 0.13
        self.NextBlink = now + math.Rand(2.2, 4.8)
    end
    m.pose = now < (self.BlinkUntil or 0) and SPR_CHICKEN_BLINK or SPR_CHICKEN
end

function ROAD:ThinkDebris(dt)
    for i = #self.Dust, 1, -1 do
        local d = self.Dust[i]
        d.t = d.t + dt
        d.ox = d.ox + d.vx * dt
        d.oy = d.oy + d.vy * dt
        d.vx = d.vx * (1 - math.min(1, dt * 3.2))
        if d.t > d.life then table.remove(self.Dust, i) end
    end

    for i = #self.Feathers, 1, -1 do
        local f = self.Feathers[i]
        f.t = f.t + dt
        f.vy = math.min(f.vy + 300 * dt, 95)
        f.vx = f.vx * (1 - math.min(1, dt * 2.2))
        f.x = f.x + (f.vx + math.sin(f.t * 6 + f.phase) * 42) * dt
        f.y = f.y + f.vy * dt
        f.rot = f.rot + f.vr * dt * (0.35 + 0.65 * math.max(0, 1 - f.t))
        if f.t > f.life then table.remove(self.Feathers, i) end
    end

    for i = #self.Smoke, 1, -1 do
        local s = self.Smoke[i]
        s.t = s.t + dt
        s.y = s.y - 26 * dt
        if s.t > s.life then table.remove(self.Smoke, i) end
    end

    local fl = self.Flung
    if fl then
        fl.t = fl.t + dt
        fl.vy = fl.vy + fl.g * dt
        fl.x = fl.x + fl.vx * dt
        fl.y = fl.y + fl.vy * dt
        fl.rot = fl.rot + fl.vr * dt

        if fl.smokeAt then
            fl.smokeAt = fl.smokeAt - dt
            if fl.smokeAt <= 0 then
                fl.smokeAt = 0.03
                self.Smoke[#self.Smoke + 1] = {x = fl.x + math.Rand(-6, 6), y = fl.y + math.Rand(-6, 6), r = math.Rand(9, 15), t = 0, life = math.Rand(0.5, 0.8)}
            end
        end

        if fl.t > 1.6 then self.Flung = nil end
    end
end

function ROAD:PaintDust(laneW, offset, feetY)
    for _, d in ipairs(self.Dust) do
        local p = d.t / d.life
        local r = d.r * (1 + 1.5 * p)
        Sprite(SPR_DUST, d.lane * laneW - offset + laneW / 2 + d.ox, feetY + d.oy, r * 2.4, r * 2.4, 0, 206, 206, 212, 150 * (1 - p))
    end
end

function ROAD:PaintDebris(size)
    for _, s in ipairs(self.Smoke) do
        local p = s.t / s.life
        local r = s.r * (1 + 1.2 * p)
        Sprite(SPR_DUST, s.x, s.y, r * 2.4, r * 2.4, 0, 74, 72, 76, 170 * (1 - p))
    end

    for _, f in ipairs(self.Feathers) do
        local alpha = math.Clamp((f.life - f.t) / 0.4, 0, 1) * 235
        Sprite(SPR_FEATHER, f.x, f.y, f.size, f.size, f.rot, f.shade, f.shade, f.shade, alpha)
    end

    local fl = self.Flung
    if fl then
        local s = size * CHICKEN_FILL * (1 + fl.t * (fl.g > 0 and 0.25 or 0.8))
        Sprite(SPR_CHICKEN_SHOCK, fl.x, fl.y, s, s, fl.rot, fl.shade, fl.shade, fl.shade, 255)
    end
end

function ROAD:Init()
    self.Lanes = 25
    self.Multipliers = {}
    self.CurrentLane = 0
    self.Difficulty = "easy"
    self.State = "idle"
    self.ChickenPos = 0
    self.DiedLane = 0
    self.CarAnim = 0
    self.CashOutFlash = 0
    self.Confetti = {}
    self.BloodSplats = {}
    self.Embers = {}
    self.EmberCooldown = nil
    self.RevealedObstacles = nil
    self:ResetMotion()
    self.VehicleType = 1
    self.DeathType = "vehicle"
    self.BarrierDropTimes = {}
    self.FireBaitLanes = {}
    self.Sparks = {}
    self.ImpactRings = {}
    self.FlashAmt = 0
    self.ShakeAmt = 0
    self.SkidMark = nil
    self.BloodVariant = 0
    self:RegenerateFireBait()
end

function ROAD:RegenerateFireBait()
    self.FireBaitLanes = {}
    if math.random() < 0.45 then
        local picks = math.random(1, 3)
        for _ = 1, picks do
            local l = math.random(2, math.max(2, self.Lanes - 1))
            self.FireBaitLanes[l] = {
                phase = math.Rand(0, math.pi * 2),
                speed = math.Rand(0.7, 1.3),
                cycle = math.Rand(2.4, 4.8),
            }
        end
    end
end

function ROAD:Reset()
    self.CurrentLane = 0
    self.State = "idle"
    self.ChickenPos = 0
    self.DiedLane = 0
    self.CarAnim = 0
    self.CashOutFlash = 0
    self.Confetti = {}
    self.BloodSplats = {}
    self.Embers = {}
    self.EmberCooldown = nil
    self.RevealedObstacles = nil
    self:ResetMotion()
    self.BarrierDropTimes = {}
    self.Sparks = {}
    self.ImpactRings = {}
    self.FlashAmt = 0
    self.ShakeAmt = 0
    self.SkidMark = nil
    self:RegenerateFireBait()
end

function ROAD:SetDifficultyData(diffId, mults, lanes)
    self.Difficulty = diffId
    self.Multipliers = mults
    self.Lanes = lanes
end

function ROAD:OnStep(lane)
    self.CurrentLane = lane
    self:StartHop(lane)
    self.BarrierDropTimes = self.BarrierDropTimes or {}
    if not self.BarrierDropTimes[lane] then
        self.BarrierDropTimes[lane] = CurTime()
    end
end

function ROAD:OnDeath(lane, obstacles)
    self.State = "dead"
    self.DiedLane = lane
    self.CurrentLane = lane
    self:StartHop(lane)
    self.Struck = false
    self.Flung = nil
    self.Feathers = {}
    self.Smoke = {}
    self.CarAnim = 0
    self.RevealedObstacles = obstacles
    self.BloodSplats = {}
    self.Embers = {}
    self.Sparks = {}
    self.ImpactRings = {}
    self.FlashAmt = 0
    self.ShakeAmt = 0
    self.SkidMark = nil
    self.BloodVariant = math.random(1, 3)

    if math.random() < 0.30 then
        self.DeathType = "fire"
    else
        self.DeathType = "vehicle"
        self.VehicleType = math.random(1, #VEHICLE_DRAWERS)
        self.SkidMark = {
            offset = math.Rand(-6, 6),
            jitter = math.random(0, 1) == 1,
            seed = math.random(1, 100000),
        }
    end
end

function ROAD:SpawnImpactEffects(cx, cy)
    local ply = LocalPlayer()
    if not cvCasinoMute:GetBool() and IsValid(ply) then
        UnifiedGambling.Audio.EmitSound(ply, "physics/metal/metal_box_impact_hard2.wav", 75, 95, 0.8, CHAN_STATIC)
        UnifiedGambling.Audio.EmitSound(ply, "npc/crow/die1.wav", 75, 100, 0.5, CHAN_STATIC)
    end
    self.FlashAmt = 1
    self.ShakeAmt = 14
    for i = 1, 3 do
        self.ImpactRings[i] = { 
            x = cx,
            y = cy,
            t = (i - 1) * 0.05,
            maxR = math.random(60, 110),
            col = (self.DeathType == "fire") and Color(255, 140, 30) or Color(255, 220, 90), u = 0, v = 0 }
    end
    local sparkCount = math.random(14, 22)
    for i = 1, sparkCount do
        local angle = math.rad(math.random(0, 359))
        local speed = math.random(140, 320)
        self.Sparks[#self.Sparks + 1] = { 
            x = cx,
            y = cy,
            vx = math.cos(angle) * speed,
            vy = math.sin(angle) * speed - math.random(60, 180),
            t = 0,
            life = math.Rand(0.4, 0.95),
            len = math.random(4, 9),
            warm = math.random(0, 1) == 1, u = 0, v = 0 }
    end
end

local BLOOD_VARIANTS = {
    { main = Color(170, 24, 28), settled = Color(140, 18, 22), hi = Color(180, 30, 30) },
    { main = Color(190, 32, 34), settled = Color(150, 22, 24), hi = Color(210, 50, 50) },
    { main = Color(150, 18, 22), settled = Color(120, 14, 18), hi = Color(170, 28, 30) },
}

function ROAD:SpawnBlood(cx, cy)
    if #self.BloodSplats > 0 then return end
    self:SpawnImpactEffects(cx, cy)
    local count = math.random(16, 22)
    for i = 1, count do
        local angle = math.rad(math.random(0, 359))
        local speed = math.random(40, 220)
        self.BloodSplats[i] = { 
            x = cx + math.cos(angle) * 4,
            y = cy + math.sin(angle) * 4,
            vx = math.cos(angle) * speed,
            vy = math.sin(angle) * speed - math.random(40, 160),
            r = math.random(3, 9),
            t = 0,
            settled = false,
            settleR = math.random(6, 18),
            tint = math.Rand(0.85, 1.15),
            settleAngle = math.Rand(-0.5, 0.5), u = 0, v = 0 }
    end
end

function ROAD:OnCashOut(lane, obstacles)
    self.State = "cashout"
    self.CashOutFlash = 1
    self.RevealedObstacles = nil
    self.Victory = 0
    for i = 1, 46 do
        self.Confetti[i] = { 
            x = math.random(-16, 16),
            y = math.random(-24, 0),
            vx = math.Rand(-230, 230),
            vy = math.Rand(-430, -150),
            t = 0,
            flip = math.Rand(6, 14),
            vr = math.Rand(-540, 540),
            col = CONFETTI_COLORS[math.random(#CONFETTI_COLORS)], u = 0, v = 0 }
    end
end

function ROAD:GetVisibleLanes(w)
    local target = math.Round(w / (110 * MenuScale()))
    if target < 5 then target = 5 end
    if target > 9 then target = 9 end
    return target
end

function ROAD:Think()
    local dt = FrameTime()
    if dt > 0.1 then dt = 0.1 end

    if RealTime() < (self.HitStopUntil or 0) then return end

    self:ThinkMotion(dt)
    self:ThinkDebris(dt)

    if self.FlashAmt > 0 then
        self.FlashAmt = math.max(0, self.FlashAmt - dt * 5)
    end
    if self.ShakeAmt > 0 then
        self.ShakeAmt = math.max(0, self.ShakeAmt - dt * 28)
    end

    if #self.Sparks > 0 then
        for i = #self.Sparks, 1, -1 do
            local s = self.Sparks[i]
            s.t = s.t + dt
            s.x = s.x + s.vx * dt
            s.y = s.y + s.vy * dt
            s.vy = s.vy + 520 * dt
            s.vx = s.vx * (1 - dt * 1.6)
            if s.t > s.life then
                table.remove(self.Sparks, i)
            end
        end
    end

    if #self.ImpactRings > 0 then
        for i = #self.ImpactRings, 1, -1 do
            local r = self.ImpactRings[i]
            r.t = r.t + dt
            if r.t > 0.55 then
                table.remove(self.ImpactRings, i)
            end
        end
    end

    if self.State == "dead" then
        self.CarAnim = math.min(1, self.CarAnim + dt * 1.0)
        for i = #self.BloodSplats, 1, -1 do
            local b = self.BloodSplats[i]
            b.t = b.t + dt
            if not b.settled then
                b.x = b.x + b.vx * dt
                b.y = b.y + b.vy * dt
                b.vy = b.vy + 380 * dt
                if b.t > 0.45 then
                    b.settled = true
                end
            end
        end

        if self.DeathType == "fire" and self.CarAnim > 0.34 then
            if self.EmberCooldown == nil then self.EmberCooldown = 0 end
            self.EmberCooldown = self.EmberCooldown - dt
            if self.EmberCooldown <= 0 then
                self.EmberCooldown = 0.04
                table.insert(self.Embers, { 
                    x = math.random(-12, 12),
                    y = 0,
                    vx = math.random(-30, 30),
                    vy = math.random(-220, -120),
                    t = 0, u = 0, v = 0 })
            end
            for i = #self.Embers, 1, -1 do
                local e = self.Embers[i]
                e.t = e.t + dt
                e.x = e.x + e.vx * dt
                e.y = e.y + e.vy * dt
                e.vy = e.vy + 80 * dt
                if e.t > 1.4 then
                    table.remove(self.Embers, i)
                end
            end
        end
    end

    if self.State == "cashout" then
        self.CashOutFlash = math.max(0, self.CashOutFlash - dt * 1.5)
        for i = #self.Confetti, 1, -1 do
            local c = self.Confetti[i]
            c.t = c.t + dt
            c.x = c.x + c.vx * dt
            c.y = c.y + c.vy * dt
            c.vx = c.vx * (1 - math.min(1, dt * 1.3))
            c.vy = math.min(c.vy + 560 * dt, 170)
            if c.t > 2.5 then
                table.remove(self.Confetti, i)
            end
        end
    end
end

local pillText = Color(220, 220, 220)
local laneMultText = {}
local bloodSettled = Color(0, 0, 0, 220)
local bloodHi = Color(0, 0, 0, 200)
local bloodMain = Color(0, 0, 0)

local function drawBloodAt(b, variant)
    if b.settled then
        local sCol, hCol = variant.settled, variant.hi
        bloodSettled.r, bloodSettled.g, bloodSettled.b = sCol.r, sCol.g, sCol.b
        bloodHi.r, bloodHi.g, bloodHi.b = hCol.r, hCol.g, hCol.b
        drawEllipse(b.x, b.y, b.settleR * 1.6, b.settleR * 0.55, 14, bloodSettled)
        drawEllipse(b.x - b.settleR * 0.3, b.y + 1, b.settleR * 0.5, b.settleR * 0.22, 12, bloodHi)
    else
        local mCol = variant.main
        bloodMain.r, bloodMain.g, bloodMain.b = mCol.r, mCol.g, mCol.b
        drawCircle(b.x, b.y, b.r, 12, bloodMain)
    end
end

function ROAD:Paint(w, h)
    local k = MenuScale()
    XeninUI:DrawRoundedBox(S(6), 0, 0, w, h, bgColor)

    local visible = self:GetVisibleLanes(w)
    local laneW = w / visible
    local startScreenX = math.min(laneW * 0.75, 95 * k)
    local cruiseScreenX = laneW * 3
    local progress = math.min(1, math.max(0, self.ChickenPos / 3))
    local chickenScreenX = startScreenX + (cruiseScreenX - startScreenX) * progress

    local offset = self.ChickenPos * laneW + laneW / 2 - chickenScreenX

    local platformY = h * 0.55
    local manholeR = math.min(40 * k, laneW * 0.32)
    local pillW = math.min(80 * k, laneW * 0.78)
    local pillH = S(26)

    local chickenSize = math.min(76 * k, laneW * 0.92)
    local groundY = platformY - manholeR * 0.20
    local feetY = groundY + chickenSize * 0.5
    local chickenStandY = platformY - manholeR * 0.20
    local crossH = S(100)
    local crossTop = chickenStandY - S(22)
    local crossBottom = crossTop + crossH

    local startLane = math.max(-1, math.floor(offset / laneW))
    local endLane = math.min(self.Lanes + 2, math.ceil((offset + w) / laneW) + 1)

    for laneIdx = startLane, endLane do
        local lx = laneIdx * laneW - offset
        if lx + laneW < 0 or lx > w then continue end

        if laneIdx == 0 then
            local rightEdge = lx + laneW
            local sx = math.min(0, lx)
            local sw = rightEdge - sx
            surface.SetDrawColor(sidewalkColor)
            surface.DrawRect(sx, 0, sw, h)

            surface.SetDrawColor(sidewalkDark)
            surface.DrawRect(sx, 0, sw, 2)
            surface.DrawRect(sx, h - 2, sw, 2)

            drawCurbSlabs(rightEdge, 0, h, crossTop, crossBottom)

            local slabsLeft = rightEdge - S(SLAB_COL_W)
            local decorLeftSpace = slabsLeft - sx
            local decorX = sx + math.min(decorLeftSpace * 0.35, 50 * k)
            drawTrafficLight(decorX, crossTop - S(130))
            drawTopiary(decorX, math.min(h - S(16), crossBottom + S(90)), S(58))
        elseif laneIdx > self.Lanes then
            local sx = lx
            local sw = math.max(laneW, w - lx)
            local cell = S(16)
            for ry = 0, h, cell do
                for col = 0, 1 do
                    if ((math.floor(ry / cell) + col) % 2) == 0 then
                        surface.SetDrawColor(barricadeWhite)
                    else
                        surface.SetDrawColor(44, 44, 48)
                    end
                    surface.DrawRect(sx + col * (sw / 2), ry, sw / 2, cell)
                end
            end
        else
            local baseCol = (laneIdx % 2 == 0) and laneAltColor or laneColor
            surface.SetDrawColor(baseCol)
            surface.DrawRect(lx, 0, laneW, h)

            surface.SetDrawColor(0, 0, 0, 50)
            surface.DrawRect(lx, 0, laneW, S(12))

            if laneIdx > 1 then
                drawDashedLine(lx, 0, h, S(18), S(14), S(3), dashColor)
            end
            if laneIdx == self.Lanes then
                drawDashedLine(lx + laneW, 0, h, S(18), S(14), S(3), dashColor)
            end

            local cx = lx + laneW / 2

            local crossed = laneIdx <= self.CurrentLane
            local isDead = self.State == "dead" and laneIdx == self.DiedLane
            local isNext = laneIdx == self.CurrentLane + 1 and self.State == "playing"

            if crossed and not isDead then
                surface.SetDrawColor(46, 204, 113, 24)
                surface.DrawRect(lx, 0, laneW, h)
            elseif isNext then
                surface.SetDrawColor(pillNext.r, pillNext.g, pillNext.b, 26)
                surface.DrawRect(lx, 0, laneW, h)
            end

            drawManhole(cx, platformY, manholeR, false)

            local baitInfo = self.FireBaitLanes and self.FireBaitLanes[laneIdx]
            if baitInfo and not crossed and not isDead and self.State == "playing" then
                drawBaitFire(cx, platformY - manholeR * 0.10, manholeR, baitInfo)
            end

            if crossed and not isDead then
                local barrierFinalY = platformY - manholeR * 1.4
                local dropT = self.BarrierDropTimes and self.BarrierDropTimes[laneIdx]
                local barY = barrierFinalY
                if dropT then
                    local elapsed = CurTime() - dropT
                    local dur = 0.55
                    if elapsed < dur then
                        local p = elapsed / dur
                        local startY = -S(120)
                        local eased
                        if p < 0.78 then
                            local k = p / 0.78
                            eased = k * k
                        else
                            local k = (p - 0.78) / 0.22
                            eased = 1 - math.sin(k * math.pi) * 0.10
                        end
                        barY = Lerp(eased, startY, barrierFinalY)
                    end

                    if elapsed >= dur * 0.78 and not self.BarrierDusted[laneIdx] then
                        self.BarrierDusted[laneIdx] = true
                        self:SpawnDust(laneIdx, barrierFinalY + math.min(laneW * 0.78, 90 * k) * 0.28 - feetY, 4)
                    end
                end
                drawBarrier(cx, barY, laneW)
            end

            local mult = self.Multipliers[laneIdx] or 0
            local pillCol = pillBg
            local pillTextCol = pillText

            if crossed then
                pillCol = pillCrossed
                pillTextCol = color_white
            elseif isNext then
                pillCol = pillNext
                pillTextCol = color_white
            end

            if isDead then
                pillCol = pillDead
                pillTextCol = color_white
            end

            local multText = laneMultText[mult]
            if not multText then
                multText = string.format("%.2fx", mult)
                laneMultText[mult] = multText
            end
            drawPill(cx - pillW / 2, platformY + manholeR + S(14), pillW, pillH, pillCol, pillTextCol, multText, "Chicken.Game.LaneMult")
        end
    end

    local lane0RightX = laneW - offset
    if lane0RightX > 0 then
        local stripeGap = S(10)
        local desiredStripe = S(16)
        local period = desiredStripe + stripeGap
        local count = math.max(1, math.floor((laneW + stripeGap) / period))
        local stripeW = (laneW - stripeGap * (count - 1)) / count

        surface.SetDrawColor(228, 234, 244, 235)
        local rightmostWorldX = laneW - stripeW
        local i = 0
        while i < 400 do
            local worldX = rightmostWorldX - i * (stripeW + stripeGap)
            local sx = worldX - offset
            if sx + stripeW < 0 then break end
            if sx < w then
                surface.DrawRect(sx, crossTop, stripeW, crossH)
            end
            i = i + 1
        end
    end

    local laneIndex = math.max(0, math.min(self.Lanes, self.ChickenPos))
    local cx = laneIndex * laneW - offset + laneW / 2
    local m = self.Motion

    self:PaintDust(laneW, offset, feetY)

    if self.State == "dead" then
        local diedLaneCx = (self.DiedLane * laneW) - offset + laneW / 2
        local shake = self.ShakeAmt or 0
        local shakeX = shake > 0 and math.Rand(-shake, shake) or 0
        local shakeY = shake > 0 and math.Rand(-shake, shake) or 0
        local variant = BLOOD_VARIANTS[self.BloodVariant or 1] or BLOOD_VARIANTS[1]

        if self.DeathType == "fire" then
            local fireBaseY = platformY - manholeR * 0.10
            local fireAnim = math.max(0, (self.CarAnim - 0.30) / 0.70)

            if not self.Struck then
                paintChicken(cx, groundY, chickenSize, m, false, shakeX, shakeY)
                if self.CarAnim >= 0.44 then
                    self.Struck = true
                    self:SpawnImpactEffects(cx, groundY)
                    self:Fling(cx, groundY, true)
                end
            end

            if fireAnim > 0 then
                drawFireFromManhole(diedLaneCx, fireBaseY, manholeR, fireAnim, self.Embers)
            end
        else
            local vehicleW = math.min(laneW * 0.82, 110 * k)
            local vehicleH = vehicleW * 1.45
            local startY = -vehicleH - S(40)
            local endY = h + S(60)
            local impactY = groundY - vehicleH * 0.55
            local impactT = (impactY - startY) / (endY - startY)
            local vehicleY = Lerp(self.CarAnim, startY, endY)

            local skid = self.SkidMark
            if skid and self.CarAnim > impactT then
                local skidLeft = diedLaneCx - vehicleW * 0.30 + skid.offset
                local skidRight = diedLaneCx + vehicleW * 0.30 + skid.offset
                local skidTop = math.max(0, vehicleY)
                local skidBot = math.min(h, vehicleY + vehicleH)
                surface.SetDrawColor(0, 0, 0, 90)
                surface.DrawRect(skidLeft, skidTop, 4, skidBot - skidTop)
                surface.DrawRect(skidRight, skidTop, 4, skidBot - skidTop)
                if skid.jitter then
                    surface.SetDrawColor(0, 0, 0, 60)
                    for sy = skidTop, skidBot, 8 do
                        surface.DrawRect(skidLeft - 1, sy, 2, 4)
                        surface.DrawRect(skidRight + 4, sy, 2, 4)
                    end
                end
            end

            if not self.Struck then
                paintChicken(cx, groundY, chickenSize, m, false, shakeX, shakeY)
                if self.CarAnim >= impactT then
                    self.Struck = true
                    self:SpawnBlood(cx, groundY)
                    self:Fling(cx, groundY, false)
                end
            end

            if self.CarAnim < 1 then
                drawVehicle(self.VehicleType or 1, diedLaneCx + shakeX * 0.4, vehicleY + math.sin(self.CarAnim * 46) * 1.4, vehicleW, vehicleH)
            end

            if self.Struck then
                for _, b in ipairs(self.BloodSplats) do
                    drawBloodAt(b, variant)
                end
            end
        end

        self:PaintDebris(chickenSize)

        for _, ring in ipairs(self.ImpactRings) do
            local p = math.min(1, ring.t / 0.55)
            local r = ring.maxR * p
            local alpha = (1 - p) * 200
            if ring.t >= 0 and not Sprite(SPR_RING, ring.x, ring.y, r * 2 * DISC_FILL, r * 2 * DISC_FILL, 0, ring.col.r, ring.col.g, ring.col.b, alpha) then
                local segs = 28
                surface.SetDrawColor(ring.col.r, ring.col.g, ring.col.b, alpha)
                draw.NoTexture()
                local poly = {}
                for s = 0, segs do
                    local a = math.rad(s / segs * 360)
                    poly[s + 1] = {  x = ring.x + math.cos(a) * r, y = ring.y + math.sin(a) * r, u = 0, v = 0 }
                end
                local thickness = math.max(1, 5 * (1 - p))
                surface.SetDrawColor(ring.col.r, ring.col.g, ring.col.b, alpha)
                for k = 1, #poly - 1 do
                    local p1, p2 = poly[k], poly[k + 1]
                    surface.DrawLine(p1.x, p1.y, p2.x, p2.y)
                    if thickness > 2 then
                        surface.DrawLine(p1.x, p1.y + 1, p2.x, p2.y + 1)
                    end
                    if thickness > 3 then
                        surface.DrawLine(p1.x, p1.y - 1, p2.x, p2.y - 1)
                    end
                end
            end
        end

        for _, s in ipairs(self.Sparks) do
            local fade = 1 - s.t / s.life
            local r, g, b
            if s.warm then
                r, g, b = 255, 220, 80
            else
                r, g, b = 255, 140, 30
            end
            local mag = math.sqrt(s.vx * s.vx + s.vy * s.vy)
            local nx = mag > 0 and s.vx / mag or 1
            local ny = mag > 0 and s.vy / mag or 0
            if Sprite(SPR_DISC, s.x - nx * s.len * 0.5, s.y - ny * s.len * 0.5, (s.len + 4) * DISC_FILL, 3.4, math.deg(math.atan2(ny, nx)), r, g, b, 255 * fade) then
                Sprite(SPR_DISC, s.x, s.y, 3.2, 3.2, 0, 255, 255, 220, 220 * fade)
            else
                surface.SetDrawColor(r, g, b, 255 * fade)
                surface.DrawLine(s.x, s.y, s.x - nx * s.len, s.y - ny * s.len)
                surface.SetDrawColor(255, 255, 220, 220 * fade)
                surface.DrawRect(s.x - 1, s.y - 1, 2, 2)
            end
        end

        if self.FlashAmt > 0 then
            surface.SetDrawColor(255, 240, 200, 110 * self.FlashAmt)
            surface.DrawRect(0, 0, w, h)
        end
    else
        local flash = self.State == "cashout" and self.CashOutFlash > 0
        paintChicken(cx, groundY, chickenSize, m, flash)

        if self.State == "cashout" then
            local burstY = groundY - chickenSize * 0.2
            for _, c in ipairs(self.Confetti) do
                drawConfettiPiece(cx + c.x, burstY + c.y, c.t, c.col, c)
            end
        end
    end
end

vgui.Register("Chicken.Game.Road", ROAD, "Panel")

local PANEL = {}
local historyWin = Color(46, 204, 113, 220)
local historyPlain = Color(60, 62, 70, 220)
local historyPlainText = Color(160, 162, 170)

function PANEL:Init()
    self.State = "idle"
    self.Difficulty = "medium"
    self.Multipliers = {}
    self.CurrentLane = 0
    self.CurrentMultiplier = 0
    self.NextMultiplier = 0
    self.CurrentBet = 0
    self.NextActionAt = 0

    self.Container = self:Add("Panel")
    self.Container:Dock(FILL)
    self.Container:DockMargin(S(16), S(16), S(16), S(16))

    self.ControlsPanel = self.Container:Add("Panel")
    self.ControlsPanel:Dock(RIGHT)
    self.ControlsPanel:SetWide(S(300))
    self.ControlsPanel:DockMargin(S(16), 0, 0, 0)
    self.ControlsPanel.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(S(6), 0, 0, w, h, XeninUI.Theme.Navbar)
    end

    self.GameContainer = self.Container:Add("Panel")
    self.GameContainer:Dock(FILL)

    self.Road = self.GameContainer:Add("Chicken.Game.Road")
    self.Road:Dock(FILL)

    self:CreateControls()
    self:RebuildMultiplierTable()
    self:UpdateStatValues()
    self:RefreshButtonStates()

    hook.Add("Chicken.GameCreated", self, self.OnGameCreated)
    hook.Add("Chicken.StepResult", self, self.OnStepResult)
    hook.Add("Chicken.CashOutResult", self, self.OnCashOut)
    hook.Add("Chicken.ActiveGameLoaded", self, self.OnActiveGameLoaded)
    hook.Add("UnifiedGambling.CurrencyChanged", self, self.OnCurrencyChanged)

    net.Start("Chicken.CheckActiveGame")
    net.SendToServer()
end

function PANEL:CreateControls()
    local betLabel = self.ControlsPanel:Add("DLabel")
    betLabel:SetText("Bet amount")
    betLabel:SetFont("Chicken.Game.Subtitle")
    betLabel:SetTextColor(Color(220, 220, 220))
    betLabel:Dock(TOP)
    betLabel:DockMargin(S(12), S(16), S(12), S(4))
    betLabel:SetTall(S(18))

    self.BetInput = self.ControlsPanel:Add("XeninUI.TextEntry")
    self.BetInput:Dock(TOP)
    self.BetInput:DockMargin(S(12), 0, S(12), S(8))
    self.BetInput:SetTall(S(40))
    self.BetInput:SetFont("Chicken.Game.Button")
    self.BetInput:SetPlaceholder((Chicken:GetCurrency(BetCurrencyId()) or Chicken:GetCurrency()):Format(Chicken.Config.MinBet or 100))
    self.BetInput.textentry:SetNumeric(true)
    StyleInput(self.BetInput)
    self.BetInput.textentry.OnChange = function()
        self:UpdateStatValues()
    end

    local diffLabel = self.ControlsPanel:Add("DLabel")
    diffLabel:SetText("Difficulty")
    diffLabel:SetFont("Chicken.Game.Subtitle")
    diffLabel:SetTextColor(Color(220, 220, 220))
    diffLabel:Dock(TOP)
    diffLabel:DockMargin(S(12), 0, S(12), S(4))
    diffLabel:SetTall(S(18))

    self.DiffButtons = {}
    local order = Chicken:GetDifficultyOrder()
    for i, id in ipairs(order) do
        local diff = Chicken:GetDifficulty(id)
        if diff then
            local btn = self.ControlsPanel:Add("XeninUI.ButtonV2")
            btn:Dock(TOP)
            btn:DockMargin(S(12), 0, S(12), S(4))
            btn:SetTall(S(32))
            btn:SetText(diff.name)
            btn:SetFont("Chicken.Game.Button")
            btn:SetRoundness(S(6))
            btn:SetSolidColor(inactiveColor)
            btn.DiffId = id
            btn.DiffColor = diff.color
            btn.PaintOver = function(pnl, w, h)
                if pnl:IsHovered() and self.Difficulty ~= pnl.DiffId then
                    draw.RoundedBox(S(6), 0, 0, w, h, hoverOverlay)
                end
            end
            btn.DoClick = function()
                if self.State ~= "idle" then
                    sndDeny()
                    return
                end
                self.Difficulty = id
                self:UpdateDifficultyButtons()
                self:RebuildMultiplierTable()
                self:UpdateStatValues()
            end
            self.DiffButtons[id] = btn
        end
    end
    self:UpdateDifficultyButtons()

    local statSpacer = self.ControlsPanel:Add("Panel")
    statSpacer:Dock(TOP)
    statSpacer:SetTall(S(8))

    local function CreateStatRow(label, valueColor)
        local row = self.ControlsPanel:Add("Panel")
        row:Dock(TOP)
        row:SetTall(S(34))
        row:DockMargin(S(12), 0, S(12), S(4))
        row.labelText = label
        row.valueColor = valueColor
        row.Paint = function(pnl, w, h)
            XeninUI:DrawRoundedBox(S(6), 0, 0, w, h, XeninUI.Theme.Background)
            draw.SimpleText(pnl.labelText, "Chicken.Game.StatLabel", S(12), h / 2, mutedColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(pnl.valueText or "", "Chicken.Game.StatValue", w - S(12), h / 2, pnl.valueColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
        return row
    end

    self.MultRow = CreateStatRow("Current multiplier", Color(255, 215, 0))
    self.ProfitRow = CreateStatRow("Profit on cash out", profitColor)
    self.NextRow = CreateStatRow("Next multiplier", Color(180, 230, 255))
    self.NextProfitRow = CreateStatRow("Profit on next lane", Color(180, 230, 255))
    self.LaneRow = CreateStatRow("Lane", Color(220, 220, 220))

    local btnSpacer = self.ControlsPanel:Add("Panel")
    btnSpacer:Dock(TOP)
    btnSpacer:SetTall(S(12))

    self.PlayButton = self.ControlsPanel:Add("XeninUI.ButtonV2")
    self.PlayButton:Dock(TOP)
    self.PlayButton:DockMargin(S(12), 0, S(12), S(6))
    self.PlayButton:SetTall(S(48))
    self.PlayButton:SetText("Play")
    self.PlayButton:SetFont("Chicken.Game.BigButton")
    self.PlayButton:SetRoundness(S(6))
    self.PlayButton:SetSolidColor(XeninUI.Theme.Green)
    self.PlayButton:SetHoverColor(Color(39, 174, 96))
    self.PlayButton.DoClick = function()
        if self.State == "idle" then
            self:DoPlay()
        elseif self.State == "playing" then
            self:DoStep()
        end
    end

    self.CashOutButton = self.ControlsPanel:Add("XeninUI.ButtonV2")
    self.CashOutButton:Dock(TOP)
    self.CashOutButton:DockMargin(S(12), 0, S(12), S(8))
    self.CashOutButton:SetTall(S(42))
    self.CashOutButton:SetText("Cash out")
    self.CashOutButton:SetFont("Chicken.Game.Button")
    self.CashOutButton:SetRoundness(S(6))
    self.CashOutButton:SetSolidColor(Color(255, 200, 0))
    self.CashOutButton:SetHoverColor(Color(255, 220, 80))
    self.CashOutButton:SetTextColor(Color(30, 30, 30))
    self.CashOutButton:SetVisible(false)
    self.CashOutButton.DoClick = function()
        self:DoCashOut()
    end

    local historyLabel = self.ControlsPanel:Add("DLabel")
    historyLabel:SetText("Recent rounds")
    historyLabel:SetFont("Chicken.Game.StatLabel")
    historyLabel:SetTextColor(Color(100, 105, 115))
    historyLabel:Dock(TOP)
    historyLabel:DockMargin(S(12), S(6), S(12), S(4))
    historyLabel:SetTall(S(14))

    self.HistoryDots = self.ControlsPanel:Add("Panel")
    self.HistoryDots:Dock(TOP)
    self.HistoryDots:SetTall(S(28))
    self.HistoryDots:DockMargin(S(12), 0, S(12), S(8))
    self.HistoryDots.Paint = function(pnl, pw, ph)
        local results = Chicken.LastResults
        if not results or #results == 0 then return end

        local dotW = S(30)
        local dotSpacing = S(4)
        local maxDots = math.floor(pw / (dotW + dotSpacing))
        local count = math.min(#results, maxDots)

        for i = 1, count do
            local r = results[i]
            local dx = (i - 1) * (dotW + dotSpacing)
            draw.RoundedBox(S(4), dx, 0, dotW, ph, r.won and historyWin or historyPlain)
            local label = r.label
            if not label then
                label = r.won and string.format("%.2fx", r.multiplier) or "X"
                r.label = label
            end
            draw.SimpleText(label, "Chicken.Game.HistoryDot", dx + dotW / 2, ph / 2, r.won and color_white or historyPlainText, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
end

function PANEL:UpdateDifficultyButtons()
    for id, btn in pairs(self.DiffButtons) do
        if id == self.Difficulty then
            btn:SetSolidColor(btn.DiffColor)
            btn:SetHoverColor(btn.DiffColor)
        else
            btn:SetSolidColor(inactiveColor)
            btn:SetHoverColor(inactiveColor)
        end
    end
end

function PANEL:RebuildMultiplierTable()
    local diff = Chicken:GetDifficulty(self.Difficulty)
    self.Multipliers = Chicken:BuildMultiplierTable(diff)
    self.Road:SetDifficultyData(self.Difficulty, self.Multipliers, Chicken.Config.Lanes or 25)
end

local function Payout(bet, mult)
    local winnings = math.floor(bet * mult)
    return winnings - math.floor(winnings * (Chicken.Config.ServerTax or 0))
end

local function SetProfitRow(row, curr, profit)
    row.valueText = curr:Format(math.max(0, profit))
    row.valueColor = profit > 0 and profitColor or mutedColor
end

function PANEL:DisplayCurrency()
    local id = BetCurrencyId()
    if self.State ~= "idle" and self.RoundCurrency then
        id = self.RoundCurrency
    end
    return Chicken:GetCurrency(id) or Chicken:GetCurrency()
end

function PANEL:OnCurrencyChanged()
    if IsValid(self.BetInput) then
        self.BetInput:SetPlaceholder((Chicken:GetCurrency(BetCurrencyId()) or Chicken:GetCurrency()):Format(Chicken.Config.MinBet or 100))
    end
    self:UpdateStatValues()
end

function PANEL:UpdateStatValues()
    local diff = Chicken:GetDifficulty(self.Difficulty)
    local curr = self:DisplayCurrency()

    if self.State == "idle" then
        self.MultRow.valueText = "1.00x"
        self.NextRow.valueText = string.format("%.2fx", self.Multipliers[1] or 0)
        self.LaneRow.valueText = "0 / " .. (Chicken.Config.Lanes or 25)
        local bet = ((BRICKS_SERVER and BRICKS_SERVER.Func and BRICKS_SERVER.Func.ParseMoney(self.BetInput:GetText())) or tonumber(self.BetInput:GetText())) or 0
        SetProfitRow(self.ProfitRow, curr, 0)
        SetProfitRow(self.NextProfitRow, curr, Payout(bet, self.Multipliers[1] or 0) - bet)
    else
        self.MultRow.valueText = string.format("%.2fx", self.CurrentMultiplier)
        self.NextRow.valueText = string.format("%.2fx", self.NextMultiplier)
        self.LaneRow.valueText = self.CurrentLane .. " / " .. (Chicken.Config.Lanes or 25)
        SetProfitRow(self.ProfitRow, curr, Payout(self.CurrentBet, self.CurrentMultiplier) - self.CurrentBet)
        SetProfitRow(self.NextProfitRow, curr, Payout(self.CurrentBet, self.NextMultiplier) - self.CurrentBet)
    end
end

function PANEL:RefreshButtonStates()
    if self.State == "idle" then
        self.PlayButton:SetText("Play")
        self.PlayButton:SetSolidColor(XeninUI.Theme.Green)
        self.PlayButton:SetVisible(true)
        self.CashOutButton:SetVisible(false)
        self.BetInput:SetEnabled(true)
        for _, btn in pairs(self.DiffButtons) do
            btn:SetAlpha(255)
        end
    elseif self.State == "playing" then
        self.PlayButton:SetText("Step")
        self.PlayButton:SetSolidColor(XeninUI.Theme.Green)
        self.PlayButton:SetVisible(true)
        self.CashOutButton:SetVisible(self.CurrentLane >= 1)
        self.BetInput:SetEnabled(false)
        for _, btn in pairs(self.DiffButtons) do
            btn:SetAlpha(140)
        end
    elseif self.State == "ending" then
        self.PlayButton:SetVisible(false)
        self.CashOutButton:SetVisible(false)
        self.BetInput:SetEnabled(false)
        for _, btn in pairs(self.DiffButtons) do
            btn:SetAlpha(140)
        end
    end
end

function PANEL:DoPlay()
    if CurTime() < self.NextActionAt then return end

    local bet = ((BRICKS_SERVER and BRICKS_SERVER.Func and BRICKS_SERVER.Func.ParseMoney(self.BetInput:GetText())) or tonumber(self.BetInput:GetText()))
    if not bet or bet <= 0 then
        UnifiedGambling.Notify("Please enter a valid bet amount!", "error", 4)
        return
    end

    self.NextActionAt = CurTime() + 0.5
    self.CurrentBet = bet
    self.PendingFirstStep = true

    local currency = BetCurrencyId()
    self.PendingCurrency = currency

    net.Start("Chicken.CreateGame")
        net.WriteUInt(bet, 32)
        net.WriteString(self.Difficulty)
        net.WriteString(currency)
    net.SendToServer()
end

function PANEL:DoStep()
    if CurTime() < self.NextActionAt then return end
    self.NextActionAt = CurTime() + 0.4

    net.Start("Chicken.Step")
    net.SendToServer()
end

function PANEL:DoCashOut()
    if CurTime() < self.NextActionAt then return end
    self.NextActionAt = CurTime() + 0.4

    net.Start("Chicken.CashOut")
    net.SendToServer()
end

function PANEL:OnGameCreated(data)
    self.RoundCurrency = self.PendingCurrency or BetCurrencyId()
    self.State = "playing"
    self.Difficulty = data.difficulty
    self.Multipliers = data.multipliers
    self.CurrentLane = 0
    self.CurrentMultiplier = 1.00
    self.NextMultiplier = data.multipliers[1] or 0

    self.Road:Reset()
    self.Road:SetDifficultyData(data.difficulty, data.multipliers, data.lanes)
    self.Road.State = "playing"

    self:UpdateDifficultyButtons()
    self:UpdateStatValues()
    self:RefreshButtonStates()

    if self.PendingFirstStep then
        self.PendingFirstStep = false
        self.NextActionAt = CurTime() + 0.4
        net.Start("Chicken.Step")
        net.SendToServer()
    end
end

function PANEL:EnterEnding(delay)
    self.State = "ending"
    self.NextActionAt = CurTime() + delay
    self:RefreshButtonStates()

    self.RoundResetAt = CurTime() + delay
    timer.Simple(delay, function()
        if not IsValid(self) then return end
        if self.State ~= "ending" then return end
        self.State = "idle"
        self.CurrentLane = 0
        self.CurrentMultiplier = 0
        self.NextMultiplier = 0
        self.Road:Reset()
        self:RebuildMultiplierTable()
        self:UpdateStatValues()
        self:RefreshButtonStates()
    end)
end

function PANEL:OnStepResult(data)
    if data.died then
        self.Road:OnDeath(data.lane, data.obstacles)
        UnifiedGambling.Notify("Splat! You got hit on lane " .. data.lane, "info", 4)
        self:EnterEnding(2.5)
        return
    end

    self.CurrentLane = data.lane
    self.CurrentMultiplier = data.multiplier
    self.NextMultiplier = data.nextMultiplier
    self.Road:OnStep(data.lane)

    if data.finished then
        self.Road:OnCashOut(data.lane, data.obstacles)
        if panelShown(self) then
            sndPayout(data.multiplier, data.winnings, self.CurrentBet)
        end
        local curr = self:DisplayCurrency()
        UnifiedGambling.Notify("Crossed all lanes! Won " .. curr:Format(data.winnings) .. " at " .. string.format("%.2fx", data.multiplier), "success", 5, XeninUI.Theme.Green)
        self:EnterEnding(3.0)
        return
    end

    if panelShown(self) then
        sndStep(data.lane)
    end

    self:UpdateStatValues()
    self:RefreshButtonStates()
end

function PANEL:OnCashOut(data)
    self.Road:OnCashOut(data.lane, data.obstacles)
    self.CurrentMultiplier = data.multiplier

    if panelShown(self) then
        sndPayout(data.multiplier, data.winnings, self.CurrentBet)
    end

    local curr = self:DisplayCurrency()
    UnifiedGambling.Notify("Cashed out " .. curr:Format(data.winnings) .. " at " .. string.format("%.2fx", data.multiplier), "success", 5, XeninUI.Theme.Green)
    self:EnterEnding(3.0)
end

function PANEL:OnActiveGameLoaded(data)
    if self.State ~= "idle" then return end
    if not Chicken:GetDifficulty(data.difficulty) or #data.multipliers == 0 then return end

    self.RoundCurrency = data.currency
    self.State = "playing"
    self.Difficulty = data.difficulty
    self.Multipliers = data.multipliers
    self.CurrentBet = data.bet
    self.CurrentLane = data.lane
    self.CurrentMultiplier = data.multiplier
    self.NextMultiplier = data.multipliers[data.lane + 1] or 0

    self.Road:Reset()
    self.Road:SetDifficultyData(data.difficulty, data.multipliers, Chicken.Config.Lanes or 25)
    self.Road.State = "playing"
    self.Road.CurrentLane = data.lane
    self.Road.ChickenPos = data.lane

    self:UpdateDifficultyButtons()
    self:UpdateStatValues()
    self:RefreshButtonStates()
end

function PANEL:OnRemove()
    hook.Remove("Chicken.GameCreated", self)
    hook.Remove("Chicken.StepResult", self)
    hook.Remove("Chicken.CashOutResult", self)
    hook.Remove("Chicken.ActiveGameLoaded", self)
    hook.Remove("UnifiedGambling.CurrencyChanged", self)
end

vgui.Register("Chicken.Game", PANEL, "XeninUI.Panel")

net.Receive("Chicken.ActiveGameData", function()
    if not net.ReadBool() then
        hook.Run("Chicken.NoActiveGame")
        return
    end

    local data = {
        bet = net.ReadUInt(32),
        difficulty = net.ReadString(),
        multipliers = {}
    }
    data.currency = net.ReadString()
    data.lane = net.ReadUInt(8)
    data.multiplier = net.ReadFloat()

    local count = net.ReadUInt(8)
    for i = 1, count do
        data.multipliers[i] = net.ReadFloat()
    end

    hook.Run("Chicken.ActiveGameLoaded", data)
end)

