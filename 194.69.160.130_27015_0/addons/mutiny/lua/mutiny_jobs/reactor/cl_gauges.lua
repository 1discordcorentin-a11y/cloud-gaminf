-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/reactor/cl_gauges.lua
zclib.AddFont("mreactor_gauge_huge", {
    font = "Nexa Bold",
    extended = true,
    size = ScreenScale(52),
    weight = ScreenScale(200),
    antialias = true,
})

zclib.AddFont("mreactor_gauge_big", {
    font = "Nexa Bold",
    extended = true,
    size = ScreenScale(34),
    weight = ScreenScale(200),
    antialias = true,
})

zclib.AddFont("mreactor_gauge_mid", {
    font = "Nexa Bold",
    extended = true,
    size = ScreenScale(19),
    weight = ScreenScale(200),
    antialias = true,
})

zclib.AddFont("mreactor_gauge_unit", {
    font = "Nexa Light",
    extended = true,
    size = ScreenScale(9),
    weight = ScreenScale(1),
    antialias = true,
})

zclib.AddFont("mreactor_gauge_val", {
    font = "Nexa Bold",
    extended = true,
    size = ScreenScale(9),
    weight = ScreenScale(200),
    antialias = true,
})

zclib.AddFont("mreactor_label", {
    font = "Nexa Bold",
    extended = true,
    size = ScreenScale(6),
    weight = ScreenScale(100),
    antialias = true,
})

MReactor = MReactor or {}
MReactor.UI = MReactor.UI or {}

local UI = MReactor.UI
local cos = math.cos
local sin = math.sin
local rad = math.rad
local Clamp = math.Clamp
local Lerp = Lerp

local white = Material("vgui/white")

local col_track = Color(28, 31, 37)
local col_green = Color(120, 210, 120)
local col_amber = Color(225, 175, 70)
local col_red = Color(225, 70, 60)
local col_blue = Color(90, 170, 220)

function UI.DangerColor(frac)
    frac = Clamp(frac, 0, 1)
    if frac < 0.5 then
        return zclib.util.LerpColor(frac / 0.5, col_green, col_amber)
    end
    return zclib.util.LerpColor((frac - 0.5) / 0.5, col_amber, col_red)
end

function UI.ZoneColor(density)
    local f = Clamp((density - 0.4) / 2.0, 0, 1)
    return UI.DangerColor(f)
end

function UI.FillArc(cx, cy, rIn, rOut, a0, a1, segs, color)
    surface.SetDrawColor(color.r, color.g, color.b, color.a or 255)
    draw.NoTexture()
    for i = 0, segs - 1 do
        local t0, t1 = i / segs, (i + 1) / segs
        local an0, an1 = rad(Lerp(t0, a0, a1)), rad(Lerp(t1, a0, a1))
        surface.DrawPoly({
            { x = cx + cos(an0) * rIn, y = cy + sin(an0) * rIn },
            { x = cx + cos(an0) * rOut, y = cy + sin(an0) * rOut },
            { x = cx + cos(an1) * rOut, y = cy + sin(an1) * rOut },
            { x = cx + cos(an1) * rIn, y = cy + sin(an1) * rIn },
        })
    end
end

function UI.ArcGauge(cx, cy, r, frac, color, valueText, label, redZone)
    frac = Clamp(frac, 0, 1)
    local a0, a1 = 130, 410
    UI.FillArc(cx, cy, r * 0.74, r, a0, a1, 32, col_track)
    if redZone and redZone < 1 then
        UI.FillArc(cx, cy, r * 0.74, r, Lerp(redZone, a0, a1), a1, 14, Color(70, 26, 24))
    end
    if frac > 0 then
        UI.FillArc(cx, cy, r * 0.74, r, a0, Lerp(frac, a0, a1), 32, color)
    end

    local na = rad(Lerp(frac, a0, a1))
    surface.SetMaterial(white)
    surface.SetDrawColor(245, 245, 245)
    surface.DrawTexturedRectRotated(cx + cos(na) * r * 0.55, cy + sin(na) * r * 0.55,
        r * 0.9, math.max(2, 3 * zclib.hM), -math.deg(na))

    draw.SimpleText(valueText, zclib.GetFont("mreactor_gauge_val"), cx, cy + r * 0.92,
        color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    if label then
        draw.SimpleText(label, zclib.GetFont("mreactor_label"), cx, cy + r * 1.26,
            zclib.colors["text01"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

function UI.GhostNeedle(cx, cy, r, frac, color)
    frac = Clamp(frac, 0, 1)
    local na = rad(Lerp(frac, 130, 410))
    surface.SetMaterial(white)
    surface.SetDrawColor(color.r, color.g, color.b, 95)
    surface.DrawTexturedRectRotated(cx + cos(na) * r * 0.55, cy + sin(na) * r * 0.55,
        r * 0.88, math.max(2, 2 * zclib.hM), -math.deg(na))
end

function UI.HBar(x, y, w, h, frac, color, bg)
    draw.RoundedBox(h * 0.5, x, y, w, h, bg or col_track)
    frac = Clamp(frac, 0, 1)
    if frac > 0 then
        draw.RoundedBox(h * 0.5, x, y, math.max(h, w * frac), h, color)
    end
end

function UI.VBar(x, y, w, h, frac, color, bg)
    draw.RoundedBox(w * 0.5, x, y, w, h, bg or col_track)
    frac = Clamp(frac, 0, 1)
    local fh = h * frac
    if fh > 0 then
        draw.RoundedBox(w * 0.5, x, y + h - fh, w, math.max(w, fh), color)
    end
end

function UI.Sparkline(x, y, w, h, buf, minV, maxV, color, threshV)
    draw.RoundedBox(4, x, y, w, h, Color(14, 16, 20, 220))
    local span = math.max(0.0001, maxV - minV)
    if threshV then
        local ty = y + h - h * Clamp((threshV - minV) / span, 0, 1)
        surface.SetDrawColor(200, 70, 60, 110)
        surface.DrawLine(x, ty, x + w, ty)
    end
    local n = buf and #buf or 0
    if n < 2 then return end
    surface.SetDrawColor(color.r, color.g, color.b, color.a or 255)
    local px, py
    for i = 1, n do
        local fx = x + w * (i - 1) / (n - 1)
        local fy = y + h - h * Clamp((buf[i] - minV) / span, 0, 1)
        if px then
            surface.DrawLine(px, py, fx, fy)
            surface.DrawLine(px, py + 1, fx, fy + 1)
        end
        px, py = fx, fy
    end
end

local hexPts = {}
for i = 0, 5 do
    hexPts[i + 1] = { cos(rad(i * 60 - 90)), sin(rad(i * 60 - 90)) }
end

function UI.Hex(cx, cy, size, color, lineColor)
    local d = size * 1.85
    local r = d * 0.5
    if lineColor then
        draw.RoundedBox(r + 1, cx - r - 1, cy - r - 1, d + 2, d + 2, lineColor)
    end
    draw.RoundedBox(r, cx - r, cy - r, d, d, color)
end

function UI.Cartogram(x, y, size, zones, scrambleAlarm)
    local cx, cy = x + size * 0.5, y + size * 0.5
    local hs = size * 0.15
    local ring = size * 0.3
    local layout = {
        { cx, cy },
    }
    for i = 0, 5 do
        local a = rad(i * 60 - 90)
        layout[i + 2] = { cx + cos(a) * ring, cy + sin(a) * ring }
    end
    local edge = Color(20, 22, 27, 255)
    for z = 1, #zones do
        local density = (zones[z] or (1 / #zones)) * #zones
        local c = UI.ZoneColor(density)
        local p = layout[z]
        if p then
            UI.Hex(p[1], p[2], hs, c, edge)
            draw.SimpleText(string.format("%.1f", density), zclib.GetFont("zclib_font_smoll"),
                p[1], p[2], Color(10, 12, 14, 220), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
end

function UI.CartogramLayer(x, y, size, vals, colorFn, fmtFn)
    local cx, cy = x + size * 0.5, y + size * 0.5
    local hs = size * 0.15
    local ring = size * 0.3
    local layout = { { cx, cy } }
    for i = 0, 5 do
        local a = rad(i * 60 - 90)
        layout[i + 2] = { cx + cos(a) * ring, cy + sin(a) * ring }
    end
    local edge = Color(20, 22, 27, 255)
    for z = 1, #layout do
        local v = vals[z] or 0
        local c = colorFn(v)
        local p = layout[z]
        UI.Hex(p[1], p[2], hs, c, edge)
        draw.SimpleText(fmtFn(v), zclib.GetFont("zclib_font_smoll"),
            p[1], p[2], Color(10, 12, 14, 230), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

function UI.MimicNode(x, y, w, h, color, glow)
    glow = glow or 0
    if glow > 0 then
        draw.RoundedBox(12, x - 6, y - 6, w + 12, h + 12, ColorAlpha(color, 12 + 30 * Clamp(glow, 0, 1)))
    end
    draw.RoundedBox(8, x, y, w, h, zclib.colors["ui00"])
    zclib.util.DrawOutlinedBox(x, y, w, h, 2, color)
end

function UI.MimicPipe(x, y, w, h, frac, color, t)
    draw.RoundedBox(h * 0.5, x, y, w, h, Color(16, 18, 23))
    frac = Clamp(frac, 0, 1)
    local dashW = h * 1.3
    local period = dashW * 2.2
    local off = (t * (28 + 150 * frac)) % period
    surface.SetDrawColor(color.r, color.g, color.b, 60 + 150 * frac)
    local dx = x - period + off
    while dx < x + w do
        local s0 = math.max(x, dx)
        local s1 = math.min(x + w, dx + dashW)
        if s1 > s0 then surface.DrawRect(s0, y + h * 0.24, s1 - s0, h * 0.52) end
        dx = dx + period
    end
end

function UI.DivBar(cx, y, halfW, h, frac, posColor, negColor)
    frac = math.Clamp(frac, -1, 1)
    surface.SetDrawColor(50, 54, 62)
    surface.DrawRect(cx - 1, y - 2, 2, h + 4)
    if frac >= 0 then
        surface.SetDrawColor(posColor.r, posColor.g, posColor.b, 235)
        surface.DrawRect(cx, y, halfW * frac, h)
    else
        surface.SetDrawColor(negColor.r, negColor.g, negColor.b, 235)
        surface.DrawRect(cx + halfW * frac, y, -halfW * frac, h)
    end
end

function UI.SectionTitle(parent, text)
    local p = vgui.Create("DPanel", parent)
    p:SetTall(20 * zclib.hM)
    p:Dock(TOP)
    p:DockMargin(0, 0, 0, 4 * zclib.hM)
    p.Paint = function(s, w, h)
        draw.SimpleText(text, zclib.GetFont("zclib_font_medium"), 0, h * 0.5,
            zclib.colors["orange01"], TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        surface.SetDrawColor(zclib.colors["ui01"])
        surface.DrawRect(0, h - 2 * zclib.hM, w, 2 * zclib.hM)
    end
    return p
end

function UI.TabButton(parent, text, onClick)
    local b = vgui.Create("DButton", parent)
    b:SetText("")
    b:SetCursor("hand")
    b.selected = false
    b.hv = 0
    b.Paint = function(s, w, h)
        s.hv = Lerp(FrameTime() * 10, s.hv, s:IsHovered() and 1 or 0)
        local base = s.selected and zclib.colors["ui02"] or zclib.colors["ui00"]
        draw.RoundedBox(5, 0, 0, w, h, base)
        if s.hv > 0 then
            draw.RoundedBox(5, 0, 0, w, h, ColorAlpha(zclib.colors["white_a15"], s.hv * 15))
        end
        if s.selected then
            draw.RoundedBox(3, 0, h - 3 * zclib.hM, w, 3 * zclib.hM, zclib.colors["orange01"])
        end
        local tc = s.selected and color_white or zclib.colors["text01"]
        draw.SimpleText(text, zclib.GetFont("zclib_font_mediumsmall"), w * 0.5, h * 0.5,
            tc, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    b.DoClick = function(s)
        zclib.vgui.PlaySound("UI/buttonclick.wav")
        onClick(s)
    end
    function b:SetSelected(v) self.selected = v end
    return b
end

function UI.ActionButton(parent, text, color, onClick, getEnabled)
    local b = vgui.Create("DButton", parent)
    b:SetText("")
    b:SetCursor("hand")
    b.hv = 0
    b.lockUntil = 0
    b.getEnabled = getEnabled
    b.Paint = function(s, w, h)
        local enabled = (not s.getEnabled) or s.getEnabled()
        local locked = CurTime() < s.lockUntil
        s.hv = Lerp(FrameTime() * 10, s.hv, (enabled and not locked and s:IsHovered()) and 1 or 0)
        local col = enabled and color or zclib.colors["ui02_grey"]
        zclib.util.DrawOutlinedBox(0, 0, w, h, 2, col)
        draw.RoundedBox(4, 2, 2, w - 4, h - 4, ColorAlpha(col, (enabled and 22 or 8) + s.hv * 26))
        local tc = (locked or not enabled) and zclib.colors["ui02_grey"] or color
        draw.SimpleText(s.text or text, zclib.GetFont("zclib_font_mediumsmall"), w * 0.5, h * 0.5,
            tc, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        if locked then
            local f = (s.lockUntil - CurTime()) / 1.5
            surface.SetDrawColor(0, 0, 0, 120)
            surface.DrawRect(0, 0, w * Clamp(f, 0, 1), h)
        end
    end
    b.DoClick = function(s)
        if CurTime() < s.lockUntil then return end
        if s.getEnabled and not s.getEnabled() then return end
        zclib.vgui.PlaySound("UI/buttonclick.wav")
        onClick(s)
    end
    function b:Lock(dur) self.lockUntil = CurTime() + (dur or 1.5) end
    return b
end

function UI.StepButton(parent, text, onClick, getEnabled)
    local b = vgui.Create("DButton", parent)
    b:SetText("")
    b:SetCursor("hand")
    b.hv = 0
    b.Paint = function(s, w, h)
        local en = (not getEnabled) or getEnabled()
        s.hv = Lerp(FrameTime() * 10, s.hv, (s:IsHovered() and en) and 1 or 0)
        draw.RoundedBox(3, 0, 0, w, h, ColorAlpha(zclib.colors["ui02"], 210))
        if s.hv > 0 then draw.RoundedBox(3, 0, 0, w, h, ColorAlpha(zclib.colors["white_a15"], s.hv * 32)) end
        draw.SimpleText(text, zclib.GetFont("zclib_font_smoll"), w * 0.5, h * 0.5 - 1,
            en and color_white or zclib.colors["ui02_grey"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    b.DoClick = function(s)
        if getEnabled and not getEnabled() then surface.PlaySound("common/wpn_denyselect.wav") return end
        surface.PlaySound("garrysmod/ui_click.wav")
        onClick(s)
    end
    return b
end

function UI.VRodSlider(parent, label, getVal, onChange, getEnabled, getGhost)
    local b = vgui.Create("DButton", parent)
    b:SetText("")
    b:SetCursor("hand")
    b.held = false
    b.getEnabled = getEnabled
    b.Paint = function(s, w, h)
        local enabled = (not s.getEnabled) or s.getEnabled()
        local scram = UI.Data and UI.Data.state == MReactor.STATE_SCRAM
        local val = Clamp(getVal() or 0, 0, 1)
        local labelH = 16 * zclib.hM
        local trackY = labelH
        local trackH = h - labelH - 24 * zclib.hM
        draw.RoundedBox(4, w * 0.5 - 4 * zclib.wM, trackY, 8 * zclib.wM, trackH, zclib.colors["black_a100"])
        local fillH = trackH * val
        local fillCol = enabled and zclib.colors["orange01"]
            or (scram and Color(200, 60, 50) or zclib.colors["ui02_grey"])
        draw.RoundedBox(4, w * 0.5 - 4 * zclib.wM, trackY, 8 * zclib.wM, fillH, fillCol)
        if getGhost then
            local g = Clamp(getGhost() or 0, 0, 1)
            if math.abs(g - val) > 0.005 then
                local gy = trackY + trackH * g
                surface.SetDrawColor(235, 235, 235, 110)
                surface.DrawRect(w * 0.5 - 13 * zclib.wM, gy - 1, 26 * zclib.wM, 2)
            end
        end
        local knobY = trackY + fillH
        local knobCol = not enabled and zclib.colors["ui02_grey"] or (s.held and color_white or zclib.colors["ui03"])
        draw.RoundedBox(3, w * 0.5 - 11 * zclib.wM, knobY - 4 * zclib.hM, 22 * zclib.wM, 8 * zclib.hM, knobCol)
        draw.SimpleText(label, zclib.GetFont("zclib_font_smoll"), w * 0.5, 7 * zclib.hM,
            enabled and zclib.colors["text01"] or zclib.colors["ui02_grey"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(math.Round(val * 100) .. "%", zclib.GetFont("zclib_font_smoll"), w * 0.5, h - 9 * zclib.hM,
            enabled and color_white or zclib.colors["ui02_grey"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    local function trackBounds(s)
        local labelH = 16 * zclib.hM
        return labelH, s:GetTall() - labelH - 24 * zclib.hM
    end
    local function setFromCursor(s)
        local _, y = s:CursorPos()
        local trackY, trackH = trackBounds(s)
        local v = Clamp((y - trackY) / math.max(1, trackH), 0, 1)
        onChange(math.Round(v * 100) / 100)
    end
    local function onKnob(s)
        local x, y = s:CursorPos()
        local trackY, trackH = trackBounds(s)
        local knobY = trackY + trackH * Clamp(getVal() or 0, 0, 1)
        return math.abs(x - s:GetWide() * 0.5) <= 14 * zclib.wM
            and math.abs(y - knobY) <= 9 * zclib.hM
    end
    b.OnMousePressed = function(s)
        if s.getEnabled and not s.getEnabled() then surface.PlaySound("common/wpn_denyselect.wav") return end
        if not onKnob(s) then return end
        s.held = true s:MouseCapture(true)
    end
    b.OnMouseReleased = function(s) s.held = false s:MouseCapture(false) end
    b.OnCursorMoved = function(s) if s.held then setFromCursor(s) end end
    b.DoClick = function() end
    local function step(d)
        onChange(Clamp(math.Round((getVal() or 0) * 100) / 100 + d, 0, 1))
    end
    local minus = UI.StepButton(b, "-", function() step(-0.01) end, getEnabled)
    local plus = UI.StepButton(b, "+", function() step(0.01) end, getEnabled)
    b.PerformLayout = function(s, w, h)
        local bw, bh = 20 * zclib.wM, 13 * zclib.hM
        local labelH = 16 * zclib.hM
        local trackH = h - labelH - 24 * zclib.hM
        minus:SetSize(bw, bh)
        minus:SetPos(w * 0.5 - bw * 0.5, labelH + 1)
        plus:SetSize(bw, bh)
        plus:SetPos(w * 0.5 - bw * 0.5, labelH + trackH - bh - 1)
    end
    return b
end

function UI.HSlider(parent, label, getVal, onChange, fmt, getEnabled, getGhost, opts)
    opts = opts or {}
    local step = opts.step or 0.01
    local b = vgui.Create("DButton", parent)
    b:SetText("")
    b:SetCursor("hand")
    b.held = false
    b.getEnabled = getEnabled
    b.Paint = function(s, w, h)
        local enabled = (not s.getEnabled) or s.getEnabled()
        local val = Clamp(getVal() or 0, 0, 1)
        draw.RoundedBox(4, 0, 0, w, h, zclib.colors["black_a50"])
        draw.SimpleText(label, zclib.GetFont("zclib_font_small"), 8 * zclib.wM, h * 0.32,
            enabled and zclib.colors["text01"] or zclib.colors["ui02_grey"], TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        local vt = fmt and fmt(val) or (math.Round(val * 100) .. "%")
        draw.SimpleText(vt, zclib.GetFont("zclib_font_small"), w - 8 * zclib.wM, h * 0.32,
            enabled and color_white or zclib.colors["ui02_grey"], TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        local tx, ty, tw, th = 8 * zclib.wM, h * 0.66, w - 16 * zclib.wM, 5 * zclib.hM
        draw.RoundedBox(3, tx, ty, tw, th, zclib.colors["black_a100"])
        draw.RoundedBox(3, tx, ty, tw * val, th, enabled and zclib.colors["orange01"] or zclib.colors["ui02_grey"])
        if getGhost then
            local g = Clamp(getGhost() or 0, 0, 1)
            if math.abs(g - val) > 0.005 then
                surface.SetDrawColor(235, 235, 235, 130)
                surface.DrawRect(tx + tw * g - 1, ty - 4 * zclib.hM, 2, th + 8 * zclib.hM)
            end
        end
        draw.RoundedBox(3, tx + tw * val - 4 * zclib.wM, ty - 5 * zclib.hM, 8 * zclib.wM, 15 * zclib.hM,
            not enabled and zclib.colors["ui02_grey"] or (s.held and color_white or zclib.colors["ui03"]))
    end
    local function trackBounds(s)
        return 8 * zclib.wM, s:GetWide() - 16 * zclib.wM, s:GetTall() * 0.66, 5 * zclib.hM
    end
    local function setFromCursor(s)
        local x = s:CursorPos()
        local tx, tw = trackBounds(s)
        local v = Clamp((x - tx) / math.max(1, tw), 0, 1)
        onChange(Clamp(math.Round(v / step) * step, 0, 1))
    end
    local function canGrab(s)
        local x, y = s:CursorPos()
        local tx, tw, ty, th = trackBounds(s)
        if y < ty - 9 * zclib.hM or y > ty + th + 9 * zclib.hM then return false end
        if opts.grab then
            return math.abs(x - (tx + tw * Clamp(getVal() or 0, 0, 1))) <= 10 * zclib.wM
        end
        return x >= tx - 6 * zclib.wM and x <= tx + tw + 6 * zclib.wM
    end
    b.OnMousePressed = function(s)
        if s.getEnabled and not s.getEnabled() then surface.PlaySound("common/wpn_denyselect.wav") return end
        if not canGrab(s) then return end
        s.held = true s:MouseCapture(true)
        if not opts.grab then setFromCursor(s) end
    end
    b.OnMouseReleased = function(s) s.held = false s:MouseCapture(false) end
    b.OnCursorMoved = function(s) if s.held then setFromCursor(s) end end
    b.DoClick = function() end
    return b
end

