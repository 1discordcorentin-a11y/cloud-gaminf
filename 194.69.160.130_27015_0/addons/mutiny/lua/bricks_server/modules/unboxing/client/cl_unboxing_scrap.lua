-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/client/cl_unboxing_scrap.lua
local LocalPlayer = LocalPlayer
local RealTime = RealTime
local CurTime = CurTime

hook.Remove("PostRenderVGUI", "BRS_Scrap_StatTooltip")
hook.Remove("PostRenderVGUI", "BRS.ScrapUI.Tooltip")

BRS_SCRAPUI = BRS_SCRAPUI or {}
local UI = BRS_SCRAPUI

UI.Colors = {
    Text = Color(255, 255, 255),
    Body = Color(220, 220, 220),
    Second = Color(180, 180, 180),
    Muted = Color(150, 150, 150),
    Faint = Color(105, 105, 105),
    Accent = Color(158, 53, 210),
    AccentUp = Color(172, 74, 222),
    AccentSoft = Color(196, 140, 255),
    Green = Color(46, 204, 113),
    GreenUp = Color(60, 220, 128),
    Red = Color(230, 58, 64),
    RedRest = Color(78, 48, 52),
    Gold = Color(255, 215, 0),
    GoldUp = Color(255, 228, 64),
    Row = Color(49, 49, 49),
    RowSel = Color(56, 56, 56),
    Stage = Color(24, 24, 24),
    Well = Color(30, 30, 30),
    Heat = Color(232, 92, 36)
}

local C = UI.Colors
local mat_coins = Material("xenin/gear.png")

function UI.Scale(v)
    return math.Round(v * (ScrH() / 1080))
end

local S = UI.Scale

local uiFonts = {}

function UI.Font(n)
    local size = math.Clamp(math.Round(n * (ScrH() / 1080)), 12, 100)
    if not uiFonts[size] then
        uiFonts[size] = true
        if XeninUI and XeninUI.CreateFont then
            XeninUI:CreateFont("JobCreator:" .. size, size)
        end
    end
    return "JobCreator:" .. size
end

local jf = UI.Font

function UI.Panel()
    return XeninUI and XeninUI.Theme and XeninUI.Theme.Navbar or Color(40, 40, 40)
end

function UI.Sunken()
    return XeninUI and XeninUI.Theme and XeninUI.Theme.Background or Color(30, 30, 30)
end

function UI.Hover(pnl, on, speed)
    pnl.HoverAmt = Lerp(FrameTime() * (speed or 12), pnl.HoverAmt or 0, on and 1 or 0)
    return pnl.HoverAmt
end

function UI.Press(pnl)
    local target = (pnl:IsHovered() and input.IsMouseDown(MOUSE_LEFT)) and 1 or 0
    pnl.PressAmt = target == 1 and 1 or Lerp(FrameTime() * 12, pnl.PressAmt or 0, 0)
    return math.Round(pnl.PressAmt)
end

function UI.Fit(text, font, maxWidth)
    text = tostring(text or "")
    surface.SetFont(font)
    if surface.GetTextSize(text) <= maxWidth then return text end
    local n = #text
    local trimmed = text
    while n > 1 do
        n = n - 1
        trimmed = string.sub(text, 1, n)
        if surface.GetTextSize(trimmed .. "...") <= maxWidth then break end
    end
    return trimmed .. "..."
end

function UI.Wrap(text, font, maxWidth)
    surface.SetFont(font)
    text = string.gsub(tostring(text or ""), "\n", " ")
    local lines, cur = {}, ""
    for _, word in ipairs(string.Explode(" ", text)) do
        local try = cur == "" and word or (cur .. " " .. word)
        if cur ~= "" and surface.GetTextSize(try) > maxWidth then
            lines[#lines + 1] = cur
            cur = word
        else
            cur = try
        end
    end
    if cur ~= "" then lines[#lines + 1] = cur end
    return lines
end

local numAdv = {}

function UI.Num(text, font, x, y, col, ax, ay)
    text = tostring(text)
    surface.SetFont(font)
    local adv = numAdv[font]
    if not adv then
        adv = surface.GetTextSize("0")
        numAdv[font] = adv
    end
    local total = 0
    for i = 1, #text do
        local ch = string.sub(text, i, i)
        if ch >= "0" and ch <= "9" then
            total = total + adv
        else
            total = total + surface.GetTextSize(ch)
        end
    end
    local sx = x
    if ax == TEXT_ALIGN_RIGHT then
        sx = x - total
    elseif ax == TEXT_ALIGN_CENTER then
        sx = x - total / 2
    end
    ay = ay or TEXT_ALIGN_TOP
    for i = 1, #text do
        local ch = string.sub(text, i, i)
        if ch >= "0" and ch <= "9" then
            draw.SimpleText(ch, font, sx + adv / 2, y, col, TEXT_ALIGN_CENTER, ay)
            sx = sx + adv
        else
            draw.SimpleText(ch, font, sx, y, col, TEXT_ALIGN_LEFT, ay)
            sx = sx + surface.GetTextSize(ch)
        end
    end
    return total
end

function UI.PaintPanel(w, h)
    draw.RoundedBox(S(8), 0, 0, w, h, UI.Panel())
end

function UI.PaintWell(x, y, w, h, hoverAmt)
    draw.RoundedBox(S(6), x, y, w, h, UI.Sunken())
    if hoverAmt and hoverAmt > 0.01 then
        draw.RoundedBox(S(6), x, y, w, h, ColorAlpha(color_white, 10 * hoverAmt))
    end
end

local unitCircles, scratchVerts = {}, {}

function UI.Ellipse(cx, cy, rx, ry, verts, col)
    local unit = unitCircles[verts]
    if not unit then
        unit = {}
        for i = 0, verts - 1 do
            local a = (i / verts) * math.pi * 2
            unit[i + 1] = {math.cos(a), math.sin(a)}
        end
        unitCircles[verts] = unit
    end
    local scratch = scratchVerts[verts]
    if not scratch then
        scratch = {}
        for i = 1, verts do scratch[i] = {x = 0, y = 0, u = 0, v = 0} end
        scratchVerts[verts] = scratch
    end
    for i = 1, verts do
        local u = unit[i]
        local v = scratch[i]
        v.x = cx + u[1] * rx
        v.y = cy + u[2] * ry
    end
    draw.NoTexture()
    surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)
    surface.DrawPoly(scratch)
end

function UI.StageFloor(h)
    return math.floor(h * 0.80)
end

function UI.Stage(x, y, w, h)
    draw.RoundedBox(S(8), x, y, w, h, C.Stage)
    return y + UI.StageFloor(h)
end

function UI.Flash(holder, col, life)
    holder.flash = {born = CurTime(), life = life or 0.12, col = col}
end

function UI.DrawFlash(holder, w, h)
    local fl = holder.flash
    if not fl then return end
    local f = 1 - (CurTime() - fl.born) / fl.life
    if f <= 0 then
        holder.flash = nil
        return
    end
    draw.RoundedBox(S(8), 0, 0, w, h, ColorAlpha(fl.col, fl.col.a * f))
end

function UI.Spark(list, cap, x, y, vx, vy, life)
    if #list >= cap then return end
    list[#list + 1] = {
        x = x,
        y = y,
        vx = vx,
        vy = vy,
        life = life,
        max = life,
        len = math.Rand(S(5), S(12)),
        wid = math.max(1, S(2))
    }
end

function UI.TendSparks(list, ft, grav, drag)
    local k = math.max(0, 1 - (drag or 0) * ft)
    for i = #list, 1, -1 do
        local e = list[i]
        e.life = e.life - ft
        if e.life <= 0 then
            list[i] = list[#list]
            list[#list] = nil
        else
            e.vy = e.vy + grav * ft
            e.vx = e.vx * k
            e.vy = e.vy * k
            e.x = e.x + e.vx * ft
            e.y = e.y + e.vy * ft
        end
    end
end

function UI.DrawSparks(list, colorFn)
    if #list == 0 then return end
    draw.NoTexture()
    local ref = S(220)
    for i = 1, #list do
        local e = list[i]
        local f = math.Clamp(e.life / e.max, 0, 1)
        local r, g, b, a = colorFn(f)
        surface.SetDrawColor(r, g, b, a)
        local spd = math.sqrt(e.vx * e.vx + e.vy * e.vy)
        local len = e.len * (0.45 + 0.55 * math.min(1, spd / ref))
        surface.DrawTexturedRectRotated(e.x, e.y, len, e.wid, math.deg(math.atan2(-e.vy, e.vx)))
    end
end

function UI.Kicker(x, y, text, col, alignRight)
    draw.SimpleText(string.upper(text or ""), jf(14), x, y, col or C.Muted, alignRight and TEXT_ALIGN_RIGHT or TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
end

local function Luminance(col)
    return col.r * 0.299 + col.g * 0.587 + col.b * 0.114
end

UI.Luminance = Luminance

function UI.OnColor(col)
    return Luminance(col) > 150 and Color(21, 21, 21) or C.Text
end

function UI.Pill(x, y, text, col, filled, height, padX)
    height = height or S(20)
    padX = padX or S(8)
    surface.SetFont(jf(13))
    local tw = surface.GetTextSize(text)
    local w = tw + padX * 2
    if filled then
        draw.RoundedBox(height / 2, x, y, w, height, col)
        draw.SimpleText(text, jf(13), x + w / 2, y + height / 2, UI.OnColor(col), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    else
        draw.RoundedBox(height / 2, x, y, w, height, C.Row)
        draw.SimpleText(text, jf(13), x + w / 2, y + height / 2, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    return w
end

function UI.DrawScrap(x, y, text, font, col, alignRight)
    surface.SetFont(font)
    local tw, th = surface.GetTextSize(text)
    local icon = math.Round(th * 0.8)
    local total = icon + S(6) + tw
    local ix = alignRight and (x - total) or x
    surface.SetMaterial(mat_coins)
    surface.SetDrawColor(col.r, col.g, col.b, 255)
    surface.DrawTexturedRect(ix, y - icon / 2, icon, icon)
    UI.Num(text, font, ix + icon + S(6), y, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    return total
end

function UI.Section(parent, text, rightFn)
    local pnl = vgui.Create("Panel")
    parent:Add(pnl)
    pnl:Dock(TOP)
    pnl:SetTall(S(24))
    pnl:DockMargin(0, 0, 0, S(2))
    pnl.Paint = function(s, w, h)
        local label = text
        if isfunction(label) then label = label() end
        draw.SimpleText(string.upper(label or ""), jf(14), S(2), h / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        if rightFn then
            local r = rightFn()
            if r and r ~= "" then
                draw.SimpleText(tostring(r), jf(14), w - S(2), h / 2, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            end
        end
    end
    return pnl
end

function UI.Empty(list, title, sub)
    local pnl = vgui.Create("Panel")
    list:Add(pnl)
    pnl:Dock(TOP)
    pnl:SetTall(S(140))
    pnl.Paint = function(s, w, h)
        draw.SimpleText(title or "", jf(18), w / 2, h / 2 - S(12), C.Body, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(sub or "", jf(14), w / 2, h / 2 + S(12), C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    return pnl
end

function UI.Row(parent, tall, opts)
    opts = opts or {}
    local row = vgui.Create("DButton")
    parent:Add(row)
    row:SetText("")
    row:SetTall(tall)
    row:Dock(TOP)
    row:DockMargin(0, 0, 0, opts.gap or S(6))
    row.Paint = function(s, w, h)
        local sel = opts.selectedFn and opts.selectedFn(s) or false
        local dis = opts.disabledFn and opts.disabledFn(s) or false
        local P = dis and 0 or UI.Press(s)
        local A = UI.Hover(s, (s:IsHovered() or s:IsChildHovered()) and not dis and not sel, 12)
        draw.RoundedBox(S(6), 0, P, w, h - P, sel and C.RowSel or C.Row)
        if s.PaintContent then s.PaintContent(s, w, h, P, sel, dis) end
        if not sel and not dis and A > 0.01 then
            draw.RoundedBox(S(6), 0, P, w, h - P, ColorAlpha(color_white, 8 * A))
        end
    end
    row.Think = function(s)
        local dis = opts.disabledFn and opts.disabledFn(s) or false
        s:SetCursor((dis or not opts.onClick) and "arrow" or "hand")
    end
    row.DoClick = function(s)
        if opts.disabledFn and opts.disabledFn(s) then return end
        if opts.onClick then opts.onClick(s) end
    end
    return row
end

function UI.GateIcon(row, list, make, x, y, w, h)
    local base = row.Think
    row.Think = function(s)
        if base then base(s) end
        if (s.NextGate or 0) > RealTime() then return end
        s.NextGate = RealTime() + 0.15
        local _, sy = s:LocalToScreen(0, 0)
        local _, ly = list:LocalToScreen(0, 0)
        local rh = s:GetTall()
        local inside = s:IsVisible() and sy + rh > ly - rh and sy < ly + list:GetTall() + rh
        if inside and not IsValid(s.Icon) then
            local frame = FrameNumber()
            if UI.GateFrame ~= frame then
                UI.GateFrame = frame
                UI.GateMade = 0
            end
            if UI.GateMade >= 2 then
                s.NextGate = 0
                return
            end
            UI.GateMade = UI.GateMade + 1
            s.Icon = make(s)
            if IsValid(s.Icon) then
                s.Icon:SetPos(x, y)
                s.Icon:SetSize(w, h or w)
                s.Icon:SetMouseInputEnabled(false)
            end
        elseif not inside and IsValid(s.Icon) then
            s.Icon:Remove()
            s.Icon = nil
        end
    end
end

UI.Kinds = {
    primary = {Color(158, 53, 210), Color(172, 74, 222), Color(255, 255, 255)},
    confirm = {Color(46, 204, 113), Color(60, 220, 128), Color(21, 21, 21)},
    secondary = {Color(49, 49, 49), Color(56, 56, 56), Color(220, 220, 220)},
    destructive = {Color(78, 48, 52), Color(230, 58, 64), Color(255, 255, 255)},
    gold = {Color(255, 215, 0), Color(255, 228, 64), Color(21, 21, 21)},
    heat = {Color(196, 64, 28), Color(232, 92, 36), Color(255, 255, 255)},
    disabled = {Color(30, 30, 30), Color(30, 30, 30), Color(105, 105, 105)}
}

function UI.Button(parent, label, kind, onClick, w, h)
    local btn = vgui.Create("XeninUI.ButtonV2")
    parent:Add(btn)
    btn:SetText("")
    btn.KitLabel = label
    btn.SetKind = function(s, k)
        local def = UI.Kinds[k] or UI.Kinds.secondary
        s.KitKind = k
        if s.EndAnimations then s:EndAnimations() end
        s:SetSolidColor(def[1])
        s:SetHoverColor(def[2])
        s:SetTextColor(def[3])
        s.KitTextCol = def[3]
        s:SetMouseInputEnabled(k ~= "disabled")
        s:SetCursor(k == "disabled" and "arrow" or "hand")
    end
    btn.SetLabel = function(s, text)
        s.KitLabel = text
    end
    btn:SetKind(kind or "secondary")
    if w then
        btn:SetSize(w, h or S(34))
    end
    if btn.SetRoundness then
        btn:SetRoundness(S(6))
    end
    btn.PaintOver = function(s, bw, bh)
        local font = bh < S(34) and jf(14) or jf(16)
        draw.SimpleText(s.KitLabel or "", font, bw / 2, bh / 2, s.KitTextCol or color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    btn.DoClick = function(s)
        if s.KitKind == "disabled" then return end
        if onClick then onClick(s) end
    end
    return btn
end

function UI.RarityColor(rarity)
    local info = BRICKS_SERVER.Func.GetRarityInfo(rarity)
    return BRICKS_SERVER.Func.GetRarityColor(info) or C.Body
end

function UI.ScrapBalance(w, h, pad)
    local iconSize = S(20)
    UI.Kicker(w - pad, S(15), "Scrap banked", C.Muted, true)
    local numW = UI.Num(string.Comma(BRS_PLAYER_SCRAP or 0), jf(24), w - pad, S(36), C.Gold, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
    surface.SetMaterial(mat_coins)
    surface.SetDrawColor(C.Gold.r, C.Gold.g, C.Gold.b, 255)
    surface.DrawTexturedRect(w - pad - numW - S(9) - iconSize, S(36) + S(13) - iconSize / 2, iconSize, iconSize)
    return numW + S(9) + iconSize
end

function UI.Header(parent, title, subtitle, balance)
    local header = vgui.Create("Panel")
    parent:Add(header)
    header:Dock(TOP)
    header:SetTall(S(70))
    header:DockMargin(0, 0, 0, S(10))
    header.Paint = function(s, w, h)
        UI.PaintPanel(w, h)
        local pad = S(16)
        local balW = balance and UI.ScrapBalance(w, h, pad) or 0
        local textMax = w - pad * 2 - balW - (balance and S(20) or 0)
        draw.SimpleText(title, jf(26), pad, S(13), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(UI.Fit(subtitle, jf(14), textMax), jf(14), pad, S(45), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end
    return header
end

function UI.Split(parent)
    local body = vgui.Create("Panel", parent)
    body:Dock(FILL)
    body.Paint = function() end

    local catalogue = vgui.Create("Panel", body)
    catalogue:Dock(LEFT)
    catalogue:DockMargin(0, 0, S(10), 0)
    catalogue:DockPadding(S(12), S(12), S(6), S(12))
    catalogue.Paint = function(s, w, h)
        UI.PaintPanel(w, h)
    end

    local list = vgui.Create("XeninUI.ScrollPanel", catalogue)
    list:Dock(FILL)

    local detail = vgui.Create("Panel", body)
    detail:Dock(FILL)
    detail:DockPadding(S(12), S(12), S(12), S(12))
    detail.Paint = function(s, w, h)
        UI.PaintPanel(w, h)
    end

    body.PerformLayout = function(s, w, h)
        local want = math.floor(w * 0.46)
        if catalogue:GetWide() ~= want then
            catalogue:SetWide(want)
        end
    end

    return catalogue, detail, list
end

function UI.StagePanel(detail, onPaint, onLayout)
    local stage = vgui.Create("Panel", detail)
    stage:Dock(TOP)
    stage:SetTall(S(200))
    stage:DockMargin(0, 0, 0, S(12))
    stage.Paint = onPaint
    if onLayout then stage.PerformLayout = onLayout end
    detail.PerformLayout = function(s, w, h)
        local want = math.Clamp(math.floor(h * 0.52), S(220), S(420))
        if stage:GetTall() ~= want then
            stage:SetTall(want)
        end
    end
    return stage
end

function UI.Popup(title, bw, bh)
    local popup = vgui.Create("XeninUI.Popup")
    popup:SetAlpha(0)
    popup:AlphaTo(255, 0.15)
    popup:SetSize(ScrW(), ScrH())
    popup:SetBackgroundWidth(bw)
    popup:SetBackgroundHeight(bh)
    popup:SetTitle(title)
    popup:MakePopup()

    local body = vgui.Create("Panel", popup.background)
    body:SetPos(0, S(44))
    body:SetSize(bw, bh - S(44))
    body:DockPadding(S(16), S(6), S(16), S(14))

    popup.KitClose = function()
        popup:AlphaTo(0, 0.15, nil, function()
            if IsValid(popup) then popup:Remove() end
        end)
    end

    return popup, body
end

function UI.Confirm(opts)
    local popW, popH = S(420), S(280)
    local popup, body = UI.Popup(opts.title or "Confirm", popW, popH)

    local card = vgui.Create("Panel", body)
    card:Dock(TOP)
    card:SetTall(S(120))
    card.Paint = function(s, w, h)
        UI.PaintWell(0, 0, w, h)
        draw.SimpleText(UI.Fit(opts.name or "", jf(20), w - S(24)), jf(20), w / 2, S(18), C.Text, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
        local l, r = opts.left, opts.right
        if l then
            UI.Kicker(S(16), S(56), l[1], C.Muted, false)
            UI.Num(l[2], jf(18), S(16), S(76), l[3] or C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end
        if r then
            UI.Kicker(w - S(16), S(56), r[1], C.Muted, true)
            UI.Num(r[2], jf(18), w - S(16), S(76), r[3] or C.Body, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
        end
    end

    if opts.line then
        local line = vgui.Create("Panel", body)
        line:Dock(TOP)
        line:SetTall(S(30))
        line:DockMargin(0, S(8), 0, 0)
        line.Paint = function(s, w, h)
            local label, value, col = opts.line()
            draw.SimpleText(label or "", jf(14), S(2), h / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            if value then
                UI.Num(value, jf(16), w - S(2), h / 2, col or C.Body, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            end
        end
    end

    local buttons = vgui.Create("Panel", body)
    buttons:Dock(BOTTOM)
    buttons:SetTall(S(40))
    buttons:DockMargin(0, S(12), 0, 0)

    local cancelBtn = UI.Button(buttons, "Cancel", "secondary", function()
        popup.KitClose()
    end)
    cancelBtn:Dock(LEFT)
    cancelBtn:SetWide(S(130))

    local confirmBtn = UI.Button(buttons, opts.confirm or "Confirm", opts.kind or "confirm", function(s)
        if s.Sent then return end
        s.Sent = true
        if opts.onConfirm then opts.onConfirm() end
        popup.KitClose()
    end)
    confirmBtn:Dock(FILL)
    confirmBtn:DockMargin(S(8), 0, 0, 0)

    return popup
end

function UI.FrameModel(mdl, margin)
    local ent = mdl.Entity
    if not IsValid(ent) then return end
    local mins, maxs = ent:GetRenderBounds()
    local pivot = Vector(0, 0, (mins.z + maxs.z) / 2)
    local radius = 0
    for _, x in ipairs({mins.x, maxs.x}) do
        for _, y in ipairs({mins.y, maxs.y}) do
            for _, z in ipairs({mins.z, maxs.z}) do
                radius = math.max(radius, (Vector(x, y, z) - pivot):Length())
            end
        end
    end
    local fov = 30
    local dist = radius / (math.tan(math.rad(fov / 2)) * 0.75) * (margin or 1.1)
    mdl:SetFOV(fov)
    mdl:SetCamPos(pivot + Vector(dist, 0, dist * 0.28))
    mdl:SetLookAt(pivot)
end

function UI.Model(panel, model, options)
    options = options or {}
    panel:SetModel(model)
    panel:SetMouseInputEnabled(false)
    local fov = options.fov or 35
    panel:SetFOV(fov)
    panel.FramedW, panel.FramedH = nil, nil
    panel.RotAngle = options.startAngle
    panel.Spin = options.spin or 0
    panel.Follow = options.follow

    panel.Lights = {
        ambient = Color(70, 70, 70),
        top = Color(215, 215, 215),
        front = Color(170, 170, 170),
        right = Color(90, 90, 90),
        left = Color(40, 40, 40)
    }
    panel.Tint = Color(255, 255, 255, 255)
    panel:SetAmbientLight(panel.Lights.ambient)
    panel:SetDirectionalLight(BOX_TOP, panel.Lights.top)
    panel:SetDirectionalLight(BOX_FRONT, panel.Lights.front)
    panel:SetDirectionalLight(BOX_RIGHT, panel.Lights.right)
    panel:SetDirectionalLight(BOX_LEFT, panel.Lights.left)
    panel:SetColor(panel.Tint)

    local camDir = (options.camDir or Vector(1, 0.3, 0.22)):GetNormalized()
    local margin = options.margin or 1.04

    local function Frame(s)
        local ent = s.Entity
        if not IsValid(ent) then return end
        local w, h = s:GetSize()
        if w < 4 or h < 4 then return end
        if s.FramedW == w and s.FramedH == h then return end
        s.FramedW, s.FramedH = w, h

        local mn, mx = ent:GetModelBounds()
        if not mn or not mx or (mx - mn):Length() < 1 then
            mn, mx = ent:GetRenderBounds()
        end
        local center = (mn + mx) * 0.5
        local hx = math.max((mx.x - mn.x) * 0.5, 0.5)
        local hy = math.max((mx.y - mn.y) * 0.5, 0.5)
        local hz = math.max((mx.z - mn.z) * 0.5, 0.5)
        local orbit = math.sqrt(center.x * center.x + center.y * center.y)

        if s.RotAngle == nil then
            s.RotAngle = hy < hx and 90 or 0
        end

        local hr = math.sqrt(hx * hx + hy * hy) + orbit
        local lookAt = Vector(0, 0, center.z)

        local sinP = math.abs(camDir.z)
        local vr = hz * math.sqrt(math.max(0, 1 - sinP * sinP)) + hr * sinP

        local halfH = math.rad(fov) * 0.5
        local halfV = math.atan(math.tan(halfH) * (h / w))
        local dist = math.max(hr / math.tan(halfH), vr / math.tan(halfV)) + hr
        dist = math.max(dist * margin, hr + 8)

        local lift = (dist - hr) * math.tan(halfV) * 0.94 - vr
        if lift > 0 then
            local up = Vector(-camDir.z * camDir.x, -camDir.z * camDir.y, 1 - camDir.z * camDir.z):GetNormalized()
            lookAt = lookAt + up * lift
        end

        s:SetCamPos(lookAt + camDir * dist)
        s:SetLookAt(lookAt)
        s.FarZ = math.max(4096, dist + hr + 64)
    end

    panel.LayoutEntity = function(s, ent)
        if not IsValid(ent) then return end
        Frame(s)
        local lead = s.Follow
        if IsValid(lead) and lead.RotAngle then
            s.RotAngle = lead.RotAngle
            s.Roll = lead.Roll
        else
            s.RotAngle = (s.RotAngle or 0) + FrameTime() * (s.Spin or 0)
        end
        ent:SetAngles(Angle(0, s.RotAngle or 0, s.Roll or 0))
    end

    panel.PreDrawModel = function(s, ent)
        render.ClearDepth()
        return true
    end

    return panel
end

function UI.ModelIcon(parent, model, skinMat)
    if not isstring(model) or not file.Exists(model, "GAME") then return end
    local mdl = vgui.Create("DModelPanel", parent)
    UI.Model(mdl, model, {margin = 1.0})
    if skinMat and SH_EASYSKINS and IsValid(mdl.Entity) then
        SH_EASYSKINS.ApplySkinToModel(mdl.Entity, skinMat)
    end
    return mdl
end

if CLIENT then
    include("bricks_server/modules/unboxing/client/cl_furnace.lua")
    include("bricks_server/modules/unboxing/client/cl_disenchanter.lua")
end

local SCRAP_VALUES = {
    ["Common"] = 1,
    ["Uncommon"] = 2,
    ["Rare"] = 3,
    ["Epic"] = 5,
    ["Legendary"] = 20,
    ["Glitched"] = 200,
    ["Mythical"] = 500,
    ["Candy"] = 2000,
    ["Festive"] = 2000,
    ["Summer"] = 2000,
    ["Spooky"] = 2000,
    ["Anniversary"] = 2000,
    ["Ethereal"] = 3000,
    ["Royal"] = 5000
}

local KNIFE_SCRAP_VALUES = {
    ["Antique"]   = 1,
    ["Common"]    = 2,
    ["Uncommon"]  = 4,
    ["Rare"]      = 8,
    ["Epic"]      = 15,
    ["Legendary"] = 40,
    ["Glitched"]  = 250,
    ["Mythical"]  = 600
}

local function GetScrapValueForConfig(configItemTable)
    if not configItemTable then return 0 end
    if configItemTable.Type == "BoosterCard" then
        return SCRAP_VALUES[configItemTable.Rarity] or 0
    end
    if configItemTable.Type == "StatKnife" then
        return KNIFE_SCRAP_VALUES[configItemTable.Rarity] or 1
    end
    return 0
end

local function IsScrappableConfig(configItemTable)
    if not configItemTable then return false end
    return configItemTable.Type == "BoosterCard" or configItemTable.Type == "StatKnife"
end

local function InspectClass(configItemTable)
    if configItemTable.Type == "BoosterCard" then
        local boosterData = configItemTable.BoosterData
        if boosterData and boosterData.Boosts then
            return "bricks_server_unboxingmenu_boosterview_popup_x"
        end
    elseif configItemTable.Type == "StatKnife" then
        local knifeData = configItemTable.StatKnifeData
        if knifeData and knifeData.stats then
            return "bricks_server_unboxingmenu_statknife_popup_x"
        end
    end
end

local function HasMVP()
    return MVPPlus and MVPPlus:HasPermission(LocalPlayer()) or false
end

local function MVPMultiplier()
    return MVPPlus and MVPPlus.ScrapMultiplier or 1.25
end

local function ScrapPayout(base)
    if base <= 0 then return 0 end
    if HasMVP() then return math.floor(base * MVPMultiplier()) end
    return base
end

UI.ScrapperVersion = 2026120302

BRS_PLAYER_SCRAP = BRS_PLAYER_SCRAP or 0
BRS_PLAYER_CANDY = BRS_PLAYER_CANDY or 0
BRS_SCRAP_STORE_DATA = BRS_SCRAP_STORE_DATA or {}

local SCRAP_BATCH = 1000
local SCRAP_GAP = 1.1
local SCRAP_WAIT = 10
local SCRAP_GIVEUP = 45

local scrapJob
local scrapLast
local scrapSeq = 0
local inflight = {}
local invStamp = 0
local goneKeys = {}
local entryCache = {}
local storeSig

local function ScrapPanel()
    local p = BRS_SCRAP_PREVIEW_PANEL
    if IsValid(p) and p.Built then return p end
end

local function RefreshScrapPanel()
    local p = ScrapPanel()
    if p then p:MarkDirty() end
end

local function IsPending(key)
    return scrapJob ~= nil and scrapJob.pending[key] == true
end

local FinishScrapJob

local function SendScrapBatch()
    local job = scrapJob
    if not job then return end
    local batch = job.batches[job.at]
    if not batch then
        FinishScrapJob()
        return
    end
    scrapSeq = scrapSeq % 65535 + 1
    local seq = scrapSeq
    local payload = util.Compress(util.TableToJSON({s = seq, k = batch.keys}))
    if not payload or #payload < 1 or #payload > 65536 then
        job.error = "That selection is too big to send, pick fewer items"
        FinishScrapJob()
        return
    end
    net.Start("BRS.Net.ScrapItems")
    net.WriteUInt(#payload, 32)
    net.WriteData(payload, #payload)
    net.SendToServer()
    inflight[seq] = {job = job, batch = batch, stamp = invStamp}
    job.sentAt = RealTime()
    job.late = nil
    timer.Create("BRS.ScrapJob", SCRAP_WAIT, 1, function()
        if scrapJob ~= job or not inflight[seq] then return end
        job.late = true
        timer.Create("BRS.ScrapJob", SCRAP_GIVEUP - SCRAP_WAIT, 1, function()
            if scrapJob ~= job or not inflight[seq] then return end
            job.error = "No answer from the server yet, check your inventory"
            FinishScrapJob()
        end)
    end)
end

FinishScrapJob = function()
    local job = scrapJob
    scrapJob = nil
    timer.Remove("BRS.ScrapJob")
    if not job then return end
    scrapLast = {job = job, count = job.count, scrap = job.scrap, skipped = job.skipped, error = job.error, at = RealTime()}
    RefreshScrapPanel()
end

local function StartScrapJob(plan)
    if scrapJob or #plan.batches == 0 then return false end
    local pending = {}
    for _, batch in ipairs(plan.batches) do
        for _, key in ipairs(batch.keys) do pending[key] = true end
    end
    scrapJob = {batches = plan.batches, at = 1, count = 0, scrap = 0, skipped = 0, units = plan.units, pending = pending}
    scrapLast = nil
    SendScrapBatch()
    return true
end

net.Receive("BRS.Net.UpdateScrap", function()
    BRS_PLAYER_SCRAP = net.ReadUInt(32)
end)

net.Receive("BRS.Net.UpdatePlayerCandy", function()
    BRS_PLAYER_CANDY = net.ReadInt(32)
    if IsValid(BRS_CANDY_SHOP_PANEL) then
        BRS_CANDY_SHOP_PANEL:FillPanel()
    end
end)

net.Receive("BRS.Net.ScrapResult", function()
    local status = net.ReadUInt(3)
    local count = net.ReadUInt(32)
    local scrap = net.ReadUInt(32)
    local skipped = net.ReadUInt(16)
    local seq = net.ReadUInt(16)
    local sent = inflight[seq]
    if not sent then return end
    inflight[seq] = nil

    local job = sent.job
    if not scrapJob and scrapLast and scrapLast.job == job and job.batches[job.at] == sent.batch then
        scrapJob = job
        job.error = nil
        scrapLast = nil
    end
    local current = scrapJob == job and job.batches[job.at] == sent.batch
    if current then
        timer.Remove("BRS.ScrapJob")
        job.late = nil
    end

    if status == 1 then
        if current then timer.Create("BRS.ScrapJob", SCRAP_GAP, 1, SendScrapBatch) end
        return
    end

    if status == 3 then
        if current then
            job.error = "Your inventory is still loading, try again in a moment"
            FinishScrapJob()
        end
        return
    end

    job.count = job.count + count
    job.scrap = job.scrap + scrap
    job.skipped = job.skipped + skipped
    local hide = status == 0 and sent.stamp == invStamp
    for _, key in ipairs(sent.batch.keys) do
        job.pending[key] = nil
        if hide then goneKeys[key] = true end
    end

    if not current then
        RefreshScrapPanel()
        return
    end

    job.at = job.at + 1
    if job.batches[job.at] then
        timer.Create("BRS.ScrapJob", math.max(0.05, SCRAP_GAP - (RealTime() - (job.sentAt or 0))), 1, SendScrapBatch)
        RefreshScrapPanel()
    else
        FinishScrapJob()
    end
end)

net.Receive("BRS.Net.SendStoreData", function()
    local data = net.ReadTable()
    BRS_SCRAP_STORE_DATA = data
    storeSig = util.TableToJSON(data) or ""
    local store = BRS_SCRAP_STORE_PANEL
    if IsValid(store) and store.built and store.builtSig ~= storeSig then
        store:FillPanel()
    end
end)

hook.Add("BRS.Hooks.FillUnboxingInventory", "BRS.Scrapper.Inventory", function()
    invStamp = invStamp + 1
    goneKeys = {}
    RefreshScrapPanel()
end)

hook.Add("BRS.Hooks.InventoryDataUpdated", "BRS.Scrapper.InventoryData", function()
    RefreshScrapPanel()
end)

local STORE_ICON_COLORS = {
    nuke_event = Color(255, 100, 100),
    purge_event = Color(180, 90, 255),
    turfwar_zone_select = Color(100, 255, 100),
    nametag = Color(255, 170, 50),
}
local storeSkull = Material("xenin/party/skull.png", "smooth")
local hasStoreSkull = not storeSkull:IsError()

local function StoreIconShape(points)
    local verts = {}
    for i = 1, #points do verts[i] = {x = 0, y = 0, u = 0, v = 0} end
    return {points = points, verts = verts}
end

local radiationBlades = {}
for blade = 0, 2 do
    for segment = 0, 3 do
        local a = math.rad(-120 + blade * 120 + segment * 15)
        local b = a + math.rad(15)
        radiationBlades[#radiationBlades + 1] = StoreIconShape({
            {0.5 + math.cos(a) * 0.18, 0.5 + math.sin(a) * 0.18},
            {0.5 + math.cos(a) * 0.43, 0.5 + math.sin(a) * 0.43},
            {0.5 + math.cos(b) * 0.43, 0.5 + math.sin(b) * 0.43},
            {0.5 + math.cos(b) * 0.18, 0.5 + math.sin(b) * 0.18},
        })
    end
end
local flagHoist = StoreIconShape({{0.27, 0.19}, {0.54, 0.13}, {0.56, 0.52}, {0.27, 0.57}})
local flagFly = StoreIconShape({{0.58, 0.14}, {0.87, 0.24}, {0.83, 0.64}, {0.60, 0.53}})
local tagBody = StoreIconShape({{0.14, 0.14}, {0.43, 0.14}, {0.89, 0.60}, {0.60, 0.89}, {0.14, 0.43}})
local tagLineA = StoreIconShape({{0.46, 0.37}, {0.69, 0.60}, {0.65, 0.64}, {0.42, 0.41}})
local tagLineB = StoreIconShape({{0.37, 0.47}, {0.59, 0.69}, {0.55, 0.73}, {0.33, 0.51}})
local skullNose = StoreIconShape({{0.50, 0.49}, {0.55, 0.60}, {0.45, 0.60}})

local function PaintStoreIconShape(shape, x, y, size, col)
    for i = 1, #shape.points do
        local point, vert = shape.points[i], shape.verts[i]
        vert.x, vert.y = x + point[1] * size, y + point[2] * size
    end
    draw.NoTexture()
    surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)
    surface.DrawPoly(shape.verts)
end

UI.StoreIconVersion = 20261010
function UI.DrawStoreIcon(kind, x, y, size, background)
    local col = STORE_ICON_COLORS[kind]
    if not col or size <= 0 then return false end
    background = background or C.Stage

    if kind == "nuke_event" then
        for i = 1, #radiationBlades do
            PaintStoreIconShape(radiationBlades[i], x, y, size, col)
        end
        UI.Ellipse(x + size * 0.5, y + size * 0.5, size * 0.09, size * 0.09, 24, col)
    elseif kind == "purge_event" then
        if hasStoreSkull then
            surface.SetMaterial(storeSkull)
            surface.SetDrawColor(col.r, col.g, col.b, 255)
            surface.DrawTexturedRect(x + size * 0.1, y + size * 0.1, size * 0.8, size * 0.8)
        else
            UI.Ellipse(x + size * 0.5, y + size * 0.40, size * 0.30, size * 0.28, 32, col)
            draw.RoundedBox(size * 0.07, x + size * 0.31, y + size * 0.49, size * 0.38, size * 0.33, col)
            UI.Ellipse(x + size * 0.385, y + size * 0.43, size * 0.075, size * 0.085, 16, background)
            UI.Ellipse(x + size * 0.615, y + size * 0.43, size * 0.075, size * 0.085, 16, background)
            PaintStoreIconShape(skullNose, x, y, size, background)
            surface.SetDrawColor(background.r, background.g, background.b, background.a or 255)
            for tooth = 0, 2 do
                surface.DrawRect(x + size * (0.395 + tooth * 0.09), y + size * 0.70, size * 0.035, size * 0.13)
            end
        end
    elseif kind == "turfwar_zone_select" then
        draw.RoundedBox(size * 0.035, x + size * 0.17, y + size * 0.11, size * 0.07, size * 0.77, col)
        PaintStoreIconShape(flagHoist, x, y, size, col)
        PaintStoreIconShape(flagFly, x, y, size, col)
        draw.RoundedBox(size * 0.025, x + size * 0.10, y + size * 0.86, size * 0.21, size * 0.05, col)
    elseif kind == "nametag" then
        PaintStoreIconShape(tagBody, x, y, size, col)
        UI.Ellipse(x + size * 0.28, y + size * 0.28, size * 0.055, size * 0.055, 16, background)
        PaintStoreIconShape(tagLineA, x, y, size, background)
        PaintStoreIconShape(tagLineB, x, y, size, background)
    end
    return true
end

local STORAGE_CFG = {Name = "Storage Unit", Type = "Storage", Model = "models/props_junk/wood_crate001a.mdl", Rarity = "Uncommon"}

local function IsEvent(entry)
    return entry.type == "nuke_event" or entry.type == "purge_event" or entry.type == "turfwar_zone_select"
end

local function CaseConfig(id)
    local cfg = BRICKS_SERVER.CONFIG and BRICKS_SERVER.CONFIG.UNBOXING
    return cfg and cfg.Cases and cfg.Cases[id]
end

local STORE_SECTIONS = {
    {name = "Premium Cases", ids = {324557, 32456, 7503, 32455, 19945}},
    {name = "Pet Eggs", ids = {69878}},
    {name = "Charms", ids = {324600}},
    {name = "Accessories", ids = {6988}},
    {name = "Emotes", emotes = true},
    {name = "Regular Cases", ids = {79, 81, 82, 83, 84, 86, 7500, 7511, 100012}},
    {name = "More Cases", rest = true}
}

local function StoreCategories(data)
    local cases, events, items = data.cases or {}, data.events or {}, data.items or {}
    local used = {}

    local function caseEntry(id)
        local row = cases[id]
        if not row or used[id] then return end
        used[id] = true
        return {name = row.name, scrap = row.scrap, caseId = id, type = "case"}
    end

    local function sortedIds(keep)
        local ids = {}
        for id in pairs(cases) do
            if not used[id] and keep(id, CaseConfig(id)) then ids[#ids + 1] = id end
        end
        table.sort(ids, function(a, b)
            local sa, sb = cases[a].scrap or 0, cases[b].scrap or 0
            if sa ~= sb then return sa > sb end
            return a < b
        end)
        return ids
    end

    local sections = {}
    for _, def in ipairs(STORE_SECTIONS) do
        local ids = def.ids
        if def.emotes then
            ids = sortedIds(function(id, cfg) return cfg and cfg.MutinyEmotes and cfg.Visible ~= false end)
        elseif def.rest then
            ids = sortedIds(function(id, cfg) return cfg and not cfg.MutinyEmotes and cfg.Visible ~= false end)
        end
        local list = {}
        for _, id in ipairs(ids) do
            local entry = caseEntry(id)
            if entry then list[#list + 1] = entry end
        end
        if #list > 0 then sections[#sections + 1] = {name = def.name, items = list} end
    end

    local eventList = {}
    for _, key in ipairs({"nuke_event", "purge_event"}) do
        local row = events[key]
        if row then eventList[#eventList + 1] = {name = row.name, scrap = row.scrap, type = key} end
    end
    eventList[#eventList + 1] = {name = "Start Turf War", scrap = 1000, type = "turfwar_zone_select"}
    sections[#sections + 1] = {name = "Events", items = eventList}

    sections[#sections + 1] = {
        name = "Services",
        items = {
            {name = "Nametag", scrap = (items["nametag"] and items["nametag"].scrap) or 500, type = "nametag"},
            {name = "Storage Unit", scrap = (items["storage"] and items["storage"].scrap) or 50, type = "storage"},
        }
    }
    return sections
end

local STORE = {}

function STORE:Init()
    self.quantity = 1
    self.sections = {}
    BRS_SCRAP_STORE_PANEL = self
    net.Start("BRS.Net.GetStoreData")
    net.SendToServer()
end

function STORE:OnSwitchedTo()
    if not self.built then self:FillPanel() end
end

function STORE:Quantity(entry)
    if not entry or IsEvent(entry) then return 1 end
    return math.Clamp(self.quantity or 1, 1, 99)
end

function STORE:Cost(entry)
    if not entry then return 0 end
    return entry.scrap * self:Quantity(entry)
end

function STORE:Cta(entry)
    if not entry then return "Pick an item", "disabled" end
    local short = self:Cost(entry) - (BRS_PLAYER_SCRAP or 0)
    if short > 0 then
        return string.Comma(short) .. " scrap short", "disabled"
    end
    if entry.type == "turfwar_zone_select" then
        return "Select Zone", "confirm"
    end
    return "Purchase", "confirm"
end

function STORE:KindLine(entry)
    if entry.type == "case" then
        local cfg = CaseConfig(entry.caseId)
        if cfg and cfg.Rarity then
            return cfg.Rarity, UI.RarityColor(cfg.Rarity)
        end
        return "Case", C.Muted
    end
    if IsEvent(entry) then return "Server event", C.Muted end
    return "Service", C.Muted
end

function STORE:Model(parent, entry, margin)
    local cfg, kind
    if entry.type == "case" then
        cfg, kind = CaseConfig(entry.caseId), "CASE"
    elseif entry.type == "storage" then
        cfg, kind = STORAGE_CFG, "STORAGE"
    end
    if not cfg then return end

    local display = vgui.Create("bricks_server_unboxing_itemdisplay_x", parent)
    display:SetItemData(kind, cfg)
    display:SetIconSizeAdjust(0.8)
    display:SetMouseInputEnabled(false)
    if IsValid(display.itemModel) then
        UI.FrameModel(display.itemModel, margin)
    end
    return display
end

function STORE:FillPanel()
    self:Clear()
    self.built = true
    self.builtSig = storeSig
    self:DockPadding(S(16), S(14), S(16), S(16))

    UI.Header(self, "Scrap Store", "Cases, events and services, paid in scrap", true)

    local catalogue, detail, list = UI.Split(self)
    self.list = list
    self:BuildDetail(detail)

    local data = BRS_SCRAP_STORE_DATA
    if not data or not data.cases then
        UI.Empty(list, "Loading the store", "")
        self.sections = {}
        self:Select(nil)
        return
    end

    self.sections = StoreCategories(data)

    local first, keep
    for index, section in ipairs(self.sections) do
        UI.Section(list, section.name, function()
            return #section.items .. (#section.items == 1 and " item" or " items")
        end):DockMargin(0, index == 1 and 0 or S(10), S(6), S(4))

        for _, entry in ipairs(section.items) do
            entry.id = entry.type .. "_" .. (entry.caseId or "")
            first = first or entry
            if self.selectedId == entry.id then keep = entry end
            self:Row(list, entry)
        end
    end

    self:Select(keep or first, keep ~= nil)
end

function STORE:Row(list, entry)
    local iconX, iconSize = S(8), S(44)
    local caseCfg = entry.type == "case" and CaseConfig(entry.caseId) or nil
    local sub = caseCfg and caseCfg.Rarity or nil

    local row = UI.Row(list, S(56), {
        selectedFn = function() return self.selected == entry end,
        onClick = function() self:Select(entry) end
    })
    row:DockMargin(0, 0, S(6), S(6))

    row.PaintContent = function(s, w, h, P, sel)
        UI.PaintWell(iconX, P + (h - P - iconSize) / 2, iconSize, iconSize)
        local iconPad = S(5)
        UI.DrawStoreIcon(entry.type, iconX + iconPad, P + (h - P - iconSize) / 2 + iconPad,
            iconSize - iconPad * 2, UI.Sunken())

        local cy = P + h / 2
        local right = w - S(12)
        local afford = (BRS_PLAYER_SCRAP or 0) >= entry.scrap
        right = right - UI.DrawScrap(right, cy, string.Comma(entry.scrap), jf(15), afford and C.Gold or C.Faint, true) - S(8)

        local textX = iconX + iconSize + S(12)
        local maxW = math.max(S(60), right - textX - S(6))
        local nameCol = sel and C.Text or C.Body
        if sub then
            draw.SimpleText(UI.Fit(entry.name, jf(16), maxW), jf(16), textX, cy + S(1), nameCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
            draw.SimpleText(UI.Fit(sub, jf(13), maxW), jf(13), textX, cy + S(2), UI.RarityColor(caseCfg.Rarity), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        else
            draw.SimpleText(UI.Fit(entry.name, jf(16), maxW), jf(16), textX, cy, nameCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    if entry.type == "case" or entry.type == "storage" then
        UI.GateIcon(row, list, function(r)
            return self:Model(r, entry, 1.1)
        end, iconX, (S(56) - iconSize) / 2, iconSize, iconSize)
    end
end

function STORE:BuildDetail(detail)
    local stage = UI.StagePanel(detail, function(s, w, h)
        UI.Stage(0, 0, w, h)
        local entry = self.selected
        if entry and not IsValid(s.Model) then
            local iconSize = math.min(S(170), w * 0.52, h * 0.56)
            if not UI.DrawStoreIcon(entry.type, (w - iconSize) / 2, h * 0.44 - iconSize / 2, iconSize, C.Stage) then
                draw.SimpleText("No preview", jf(14), w / 2, h * 0.44, C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end
    end, function(s, w, h)
        if not IsValid(s.Model) then return end
        local floorY = UI.StageFloor(h)
        local mh = math.max(S(40), floorY - S(8))
        local mw = math.min(w - S(48), math.floor(mh * 1.3))
        s.Model:SetSize(mw, mh)
        s.Model:SetPos(math.floor((w - mw) / 2), floorY + S(12) - mh)
    end)
    self.stage = stage

    local buyBar = vgui.Create("Panel", detail)
    buyBar:Dock(BOTTOM)
    buyBar:SetTall(S(40))

    local stepper = vgui.Create("Panel", buyBar)
    stepper:Dock(LEFT)
    stepper:DockMargin(0, 0, S(8), 0)
    stepper:SetWide(S(122))
    stepper.Paint = function(s, w, h)
        UI.PaintWell(0, 0, w, h)
        UI.Num(tostring(self:Quantity(self.selected)), jf(16), w / 2, h / 2, C.Text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.stepper = stepper

    local minus = UI.Button(stepper, "-", "secondary", function()
        self.quantity = math.Clamp((self.quantity or 1) - 1, 1, 99)
    end)
    minus:Dock(LEFT)
    minus:DockMargin(S(3), S(3), 0, S(3))
    minus:SetWide(S(32))

    local plus = UI.Button(stepper, "+", "secondary", function()
        self.quantity = math.Clamp((self.quantity or 1) + 1, 1, 99)
    end)
    plus:Dock(RIGHT)
    plus:DockMargin(0, S(3), S(3), S(3))
    plus:SetWide(S(32))

    local buy = UI.Button(buyBar, "Pick an item", "disabled", function()
        local entry = self.selected
        if not entry then return end
        local _, kind = self:Cta(entry)
        if kind == "disabled" then return end

        if entry.type == "turfwar_zone_select" then
            self:ShowTurfWarZoneSelection(entry.scrap)
            return
        end

        self:ShowPurchaseConfirmation(entry, self:Quantity(entry))
    end)
    buy:Dock(FILL)
    self.buyButton = buy

    buyBar.Think = function(s)
        local label, kind = self:Cta(self.selected)
        if buy.KitLabel ~= label then buy:SetLabel(label) end
        if buy.KitKind ~= kind then buy:SetKind(kind) end
    end

    local info = vgui.Create("Panel", detail)
    info:Dock(FILL)
    info:DockMargin(0, 0, 0, S(12))
    info.Paint = function(s, w, h)
        local entry = self.selected
        if not entry then
            draw.SimpleText("Pick something from the list", jf(16), w / 2, h / 2, C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            return
        end

        local pad = S(4)
        local y = 0

        draw.SimpleText(UI.Fit(entry.name, jf(22), w - pad * 2), jf(22), pad, y, C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        y = y + S(28)

        local kindText, kindCol = self:KindLine(entry)
        draw.SimpleText(kindText, jf(14), pad, y, kindCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        local quantity = self:Quantity(entry)
        local cost = self:Cost(entry)

        local py = h - S(78)
        local vy = py + S(36)
        UI.Kicker(pad, py, "Price", C.Muted, false)
        UI.DrawScrap(pad, vy, string.Comma(entry.scrap), jf(24), C.Gold, false)

        if quantity > 1 then
            UI.Kicker(w - pad, py, "Total for " .. quantity, C.Muted, true)
            UI.DrawScrap(w - pad, vy, string.Comma(cost), jf(24), C.Gold, true)
        end

        local have = BRS_PLAYER_SCRAP or 0
        local left = have - cost
        local line
        if left >= 0 then
            line = "You have " .. string.Comma(have) .. " scrap, " .. string.Comma(left) .. " left after this"
        else
            line = "You have " .. string.Comma(have) .. " scrap, " .. string.Comma(-left) .. " short"
        end
        draw.SimpleText(UI.Fit(line, jf(14), w - pad * 2), jf(14), pad, h, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
    end
end

function STORE:Select(entry, keepQuantity)
    self.selected = entry
    self.selectedId = entry and entry.id or nil
    if not keepQuantity then self.quantity = 1 end

    local stage = self.stage
    if IsValid(stage) then
        if IsValid(stage.Model) then
            stage.Model:Remove()
            stage.Model = nil
        end
        if entry then
            local mdl = self:Model(stage, entry, 1.2)
            if IsValid(mdl) then
                stage.Model = mdl
                stage:InvalidateLayout(true)
            end
        end
    end

    if IsValid(self.stepper) then
        self.stepper:SetVisible(entry ~= nil and not IsEvent(entry))
        self.stepper:GetParent():InvalidateLayout()
    end
end

function STORE:ShowTurfWarZoneSelection(scrapCost)
    net.Start("BRS.Net.GetTurfWarZones")
    net.SendToServer()

    BRS_TURFWAR_SCRAP_COST = scrapCost
end

net.Receive("BRS.Net.SendTurfWarZones", function()
    local zonesData = net.ReadTable()
    local scrapCost = BRS_TURFWAR_SCRAP_COST or 500

    if IsValid(BRS_TURFWAR_ZONE_POPUP) then BRS_TURFWAR_ZONE_POPUP:Remove() end

    local popW, popH = S(440), S(500)
    local popup, body = UI.Popup("Select Turf War Zone", popW, popH)
    BRS_TURFWAR_ZONE_POPUP = popup

    local costBar = vgui.Create("Panel", body)
    costBar:Dock(TOP)
    costBar:SetTall(S(44))
    costBar:DockMargin(0, 0, 0, S(10))
    costBar.Paint = function(s, w, h)
        UI.PaintWell(0, 0, w, h)
        UI.Kicker(S(12), h / 2 - S(8), "Cost to start", C.Muted, false)
        UI.DrawScrap(w - S(12), h / 2, string.Comma(scrapCost), jf(18), C.Gold, true)
    end

    local closeBtn = UI.Button(body, "Close", "secondary", function()
        popup.KitClose()
    end)
    closeBtn:Dock(BOTTOM)
    closeBtn:DockMargin(0, S(10), 0, 0)
    closeBtn:SetTall(S(38))

    local scrollPanel = vgui.Create("XeninUI.ScrollPanel", body)
    scrollPanel:Dock(FILL)

    local sortedZones = {}
    for _, zone in pairs(zonesData) do
        table.insert(sortedZones, zone)
    end
    table.sort(sortedZones, function(a, b) return a.pot > b.pot end)

    for _, zone in ipairs(sortedZones) do
        local isAvailable = zone.available

        local row = UI.Row(scrollPanel, S(54), {
            disabledFn = function() return not isAvailable end,
            onClick = function()
                if (BRS_PLAYER_SCRAP or 0) < scrapCost then
                    BRICKS_SERVER.Func.CreateTopNotification("You need " .. string.Comma(scrapCost) .. " scrap to start a turf war", 3, C.Red)
                    return
                end
                net.Start("BRS.Net.StartTurfWarZone")
                net.WriteUInt(zone.id, 8)
                net.SendToServer()
                popup.KitClose()
            end
        })
        row:DockMargin(0, 0, S(6), S(6))
        row.PaintContent = function(s, w, h, P, sel, dis)
            draw.SimpleText(zone.name, jf(16), S(12), P + h / 2 - S(2), dis and C.Muted or C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
            local potW = UI.Num(string.Comma(zone.pot or 0), jf(14), S(12), P + h / 2 + S(3), C.Gold, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            draw.SimpleText("in the pot", jf(13), S(12) + potW + S(5), P + h / 2 + S(4), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

            if dis then
                local text = (zone.cooldown or 0) > 0 and string.FormattedTime(zone.cooldown, "%02i:%02i") or "Active"
                draw.SimpleText(text, jf(14), w - S(12), P + h / 2, C.Red, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            else
                draw.SimpleText("Start", jf(14), w - S(12), P + h / 2, C.Green, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            end
        end
    end

    if #sortedZones == 0 then
        UI.Empty(scrollPanel, "No zones are open right now", "")
    end
end)

function STORE:ShowPurchaseConfirmation(entry, quantity)
    local total = entry.scrap * quantity

    UI.Confirm({
        title = "Confirm Purchase",
        name = entry.name,
        left = {"Quantity", quantity .. "x", C.Body},
        right = {"Total", string.Comma(total), C.Gold},
        line = function()
            local left = (BRS_PLAYER_SCRAP or 0) - total
            return "Scrap left after this", string.Comma(math.max(0, left)), left < 0 and C.Red or C.Body
        end,
        confirm = "Confirm Purchase",
        kind = "confirm",
        onConfirm = function()
            net.Start("BRS.Net.PurchaseScrapItem")
            net.WriteString(entry.type)
            if entry.caseId then
                net.WriteUInt(entry.caseId, 32)
            end
            net.WriteUInt(quantity, 8)
            net.SendToServer()
        end
    })
end

function STORE:Paint(w, h)
end

vgui.Register("bricks_server_unboxingmenu_scrapstore", STORE, "DPanel")

local RARITY_LIST = {"Antique", "Common", "Uncommon", "Rare", "Epic", "Legendary", "Glitched", "Mythical", "Candy", "Festive", "Summer", "Spooky", "Anniversary", "Ethereal", "Royal"}

local RARITY_RANK = {}
for i, name in ipairs(RARITY_LIST) do RARITY_RANK[name] = i end

local TYPES = {
    {"BoosterCard", "Weapons"},
    {"StatKnife", "Knives"}
}

local SORTS = {
    {"value_high", "Value, high first"},
    {"value_low", "Value, low first"},
    {"rarity_high", "Rarity, high first"},
    {"rarity_low", "Rarity, low first"},
    {"newest", "Newest first"},
    {"oldest", "Oldest first"},
    {"type", "Type"},
    {"name_az", "Name, A to Z"},
    {"name_za", "Name, Z to A"}
}

local SORT_LABELS = {}
for _, s in ipairs(SORTS) do SORT_LABELS[s[1]] = s[2] end

local function ByName(a, b)
    if a.lname ~= b.lname then return a.lname < b.lname end
    return a.key < b.key
end

local SORTERS = {
    value_high = function(a, b)
        if a.value ~= b.value then return a.value > b.value end
        if a.rank ~= b.rank then return a.rank > b.rank end
        return ByName(a, b)
    end,
    value_low = function(a, b)
        if a.value ~= b.value then return a.value < b.value end
        if a.rank ~= b.rank then return a.rank < b.rank end
        return ByName(a, b)
    end,
    rarity_high = function(a, b)
        if a.rank ~= b.rank then return a.rank > b.rank end
        if a.value ~= b.value then return a.value > b.value end
        return ByName(a, b)
    end,
    rarity_low = function(a, b)
        if a.rank ~= b.rank then return a.rank < b.rank end
        if a.value ~= b.value then return a.value < b.value end
        return ByName(a, b)
    end,
    newest = function(a, b)
        if a.created ~= b.created then return a.created > b.created end
        return ByName(a, b)
    end,
    oldest = function(a, b)
        if a.created ~= b.created then return a.created < b.created end
        return ByName(a, b)
    end,
    type = function(a, b)
        if a.typeRank ~= b.typeRank then return a.typeRank < b.typeRank end
        if a.rank ~= b.rank then return a.rank > b.rank end
        return ByName(a, b)
    end,
    name_az = ByName,
    name_za = function(a, b)
        if a.lname ~= b.lname then return a.lname > b.lname end
        return a.key < b.key
    end
}

local IND_EQUIPPED = Color(0, 255, 0)
local IND_DEFAULT = Color(60, 150, 255)
local IND_FAVORITE = Color(255, 215, 0)
local C_AMBER = Color(255, 170, 60)
local C_SELTINT = ColorAlpha(C.Accent, 34)
local C_PENDING = Color(18, 18, 18, 200)
local SLOT_BUDGET = 4

local function MakeEntry(key, cfg)
    local name = tostring(cfg.Name or "Unknown")
    local rarity = tostring(cfg.Rarity or "")
    return {
        key = key,
        cfg = cfg,
        name = name,
        lname = string.lower(name),
        rarity = rarity,
        lrarity = string.lower(rarity),
        rank = RARITY_RANK[rarity] or 0,
        type = cfg.Type,
        typeRank = cfg.Type == "BoosterCard" and 1 or 2,
        value = GetScrapValueForConfig(cfg),
        stat = string.match(key, "^BC_%d+S") ~= nil,
        created = tonumber(string.match(key, "%-(%x+)$") or "", 16) or 0,
        inspect = InspectClass(cfg),
        amount = 0
    }
end

local function Matches(e, q)
    if string.find(e.lname, q, 1, true) or string.find(e.lrarity, q, 1, true) then return true end
    if e.stat and string.find("stattrak", q, 1, true) then return true end
    return e.nametag ~= nil and string.find(string.lower(e.nametag), q, 1, true) ~= nil
end

local function UnitValue(e)
    if HasMVP() then return math.floor(e.value * MVPMultiplier()) end
    return e.value
end

local function PlanScrap(list)
    local ordered = list
    if #list > SCRAP_BATCH then
        ordered = {}
        for i, e in ipairs(list) do ordered[i] = e end
        table.sort(ordered, function(a, b) return a.key < b.key end)
    end
    local batches, units, payout = {}, 0, 0
    local cur
    for _, e in ipairs(ordered) do
        if not cur or #cur.keys >= SCRAP_BATCH then
            cur = {keys = {}, base = 0}
            batches[#batches + 1] = cur
        end
        cur.keys[#cur.keys + 1] = e.key
        cur.base = cur.base + e.value * e.amount
        units = units + e.amount
    end
    for _, b in ipairs(batches) do payout = payout + ScrapPayout(b.base) end
    return {batches = batches, units = units, payout = payout, keys = #list}
end

local function ProtectedLine(list)
    local eq, df, fv = 0, 0, 0
    for _, e in ipairs(list) do
        if e.equipped then
            eq = eq + 1
        elseif e.default then
            df = df + 1
        elseif e.favorite then
            fv = fv + 1
        end
    end
    local parts = {}
    if eq > 0 then parts[#parts + 1] = string.Comma(eq) .. " equipped" end
    if df > 0 then parts[#parts + 1] = string.Comma(df) .. " default spawn" end
    if fv > 0 then parts[#parts + 1] = string.Comma(fv) .. " favorited" end
    if #parts == 0 then return nil end
    local text = parts[1]
    for i = 2, #parts do
        text = text .. (i == #parts and " and " or ", ") .. parts[i]
    end
    return "Includes " .. text
end

local function SlotPaintOver(s, w, h)
    local e = s.entry
    local p = s.owner
    if not e or not IsValid(p) then return end
    if IsPending(e.key) then
        draw.RoundedBox(S(4), 0, 0, w, h, C_PENDING)
        draw.SimpleText("Scrapping", jf(14), w / 2, h / 2, C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    elseif p.sel[e.key] then
        draw.RoundedBox(S(4), 0, 0, w, h, C_SELTINT)
    end
end

local PANEL = {}

function PANEL:Init()
    self.sel = {}
    self.slots = {}
    self.all = {}
    self.byKey = {}
    self.view = {}
    self.index = {}
    self.pills = {}
    self.rarityFilter = {}
    self.typeFilter = {}
    self.query = ""
    self.shownAll = false
    self.shownSelectable = 0
    self.summary = PlanScrap({})
    local sort = cookie.GetString("brs_scrap_sort", "value_high")
    self.sortKey = SORTERS[sort] and sort or "value_high"
    BRS_SCRAP_PREVIEW_PANEL = self
end

function PANEL:OnSwitchedTo()
    if not self.Built then self:Build() end
    if self.dirty or not self.loaded then self:Reload() end
    self:Think()
end

function PANEL:MarkDirty()
    self.dirty = true
end

function PANEL:Build()
    self.Built = true
    self:DockPadding(S(16), S(14), S(16), S(16))
    self:CreateHeader()
    self:CreateFilterBar()
    self:CreateActionBar()
    self:CreateGrid()
    self:InvalidateLayout(true)
    self.contentPanel:InvalidateLayout(true)
end

function PANEL:CreateHeader()
    self.headerPanel = vgui.Create("Panel", self)
    self.headerPanel:Dock(TOP)
    self.headerPanel:SetTall(S(70))
    self.headerPanel:DockMargin(0, 0, 0, S(10))
    self.headerPanel.Paint = function(s, w, h)
        UI.PaintPanel(w, h)
        local pad = S(16)
        local iconSize = S(24)
        surface.SetMaterial(mat_coins)
        surface.SetDrawColor(C.Gold.r, C.Gold.g, C.Gold.b, 255)
        surface.DrawTexturedRect(pad, h / 2 - iconSize / 2, iconSize, iconSize)

        local textX = pad + iconSize + S(12)
        UI.Kicker(textX, S(15), "Scrap banked", C.Muted, false)
        local numW = UI.Num(string.Comma(BRS_PLAYER_SCRAP or 0), jf(24), textX, S(36), C.Gold, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText("scrap", jf(14), textX + numW + S(7), S(44), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end

    self.searchBar = vgui.Create("XeninUI.TextEntry", self.headerPanel)
    self.searchBar:Dock(RIGHT)
    self.searchBar:DockMargin(S(10), S(17), S(16), S(17))
    self.searchBar:SetWide(S(200))
    self.searchBar:SetPlaceholder("Search...")
    if self.searchBar.SetBackgroundColor then self.searchBar:SetBackgroundColor(UI.Sunken()) end
    if self.searchBar.SetRounded then self.searchBar:SetRounded(S(6)) end
    self.searchBar.textentry:SetUpdateOnType(true)
    self.searchBar.textentry.OnValueChange = function()
        self.searchAt = RealTime() + 0.15
    end

    self.sortButton = UI.Button(self.headerPanel, "Sort: " .. SORT_LABELS[self.sortKey], "secondary", function(s)
        local x, y = s:LocalToScreen(0, s:GetTall())
        local dropdown = XeninUI:DropdownPopup(x, y)
        for _, def in ipairs(SORTS) do
            local key = def[1]
            dropdown:AddChoice(def[2], function()
                if not IsValid(self) then return end
                self.sortKey = key
                cookie.Set("brs_scrap_sort", key)
                s:SetLabel("Sort: " .. def[2])
                self:ApplyView(true)
            end, color_white, self.sortKey == key and C.Accent or C.Row)
        end
    end)
    self.sortButton:Dock(RIGHT)
    self.sortButton:DockMargin(0, S(17), 0, S(17))
    self.sortButton:SetWide(S(190))
end

function PANEL:PillActive(p)
    if p.kind == "type" then return self.typeFilter[p.id] == true end
    if p.kind == "rarity" then return self.rarityFilter[p.id] == true end
    return false
end

function PANEL:TogglePill(p)
    if not p then return end
    if p.kind == "clear" then
        self.rarityFilter = {}
        self.typeFilter = {}
    else
        local set = p.kind == "type" and self.typeFilter or self.rarityFilter
        if set[p.id] then
            set[p.id] = nil
        elseif (p.count or 0) > 0 then
            set[p.id] = true
        else
            return
        end
    end
    self:ApplyView(true)
end

function PANEL:CreateFilterBar()
    local bar = vgui.Create("DPanel", self)
    bar:Dock(TOP)
    bar:SetTall(S(24))
    bar:DockMargin(0, 0, 0, S(10))
    bar.Rects = {}
    self.filterBar = bar

    bar.PillAt = function(s, x, y)
        for i, r in pairs(s.Rects) do
            if x >= r[1] and x <= r[1] + r[3] and y >= r[2] and y <= r[2] + r[4] then return i end
        end
    end

    bar.PerformLayout = function(s, w, h)
        local rowH, gap = S(24), S(5)
        local x, y = 0, 0
        local rects = {}
        surface.SetFont(jf(13))
        for i, p in ipairs(self.pills) do
            local pw = surface.GetTextSize(p.label) + S(20)
            if p.count then pw = pw + surface.GetTextSize(string.Comma(p.count)) + S(7) end
            if p.gapBefore and x > 0 then x = x + S(10) end
            if x > 0 and x + pw > w then
                x = 0
                y = y + rowH + gap
            end
            rects[i] = {x, y, pw, rowH}
            x = x + pw + gap
        end
        s.Rects = rects
        local want = #rects > 0 and (y + rowH) or 0
        if s:GetTall() ~= want then s:SetTall(want) end
    end

    bar.Paint = function(s, w, h)
        local mx, my = s:CursorPos()
        local hover = s:IsHovered() and s:PillAt(mx, my) or nil
        surface.SetFont(jf(13))
        for i, p in ipairs(self.pills) do
            local r = s.Rects[i]
            if r then
                local active = self:PillActive(p)
                local col = p.kind == "rarity" and UI.RarityColor(p.id) or p.col
                local empty = p.count ~= nil and p.count <= 0 and not active
                local rx, ry, rw, rh = r[1], r[2], r[3], r[4]
                if active then
                    draw.RoundedBox(rh / 2, rx, ry, rw, rh, col)
                else
                    draw.RoundedBox(rh / 2, rx, ry, rw, rh, C.Row)
                    if hover == i and not empty then
                        draw.RoundedBox(rh / 2, rx, ry, rw, rh, ColorAlpha(color_white, 12))
                    end
                end
                local onCol = UI.OnColor(col)
                local textCol = active and onCol or (empty and C.Faint or col)
                local countCol = active and onCol or (empty and C.Faint or C.Muted)
                draw.SimpleText(p.label, jf(13), rx + S(10), ry + rh / 2, textCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                if p.count then
                    local tw = surface.GetTextSize(p.label)
                    UI.Num(string.Comma(p.count), jf(13), rx + S(10) + tw + S(7), ry + rh / 2, countCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                    surface.SetFont(jf(13))
                end
            end
        end
    end

    bar.Think = function(s)
        local i = s:IsHovered() and s:PillAt(s:CursorPos()) or nil
        local p = i and self.pills[i]
        s:SetCursor(p and (self:PillActive(p) or p.count == nil or p.count > 0) and "hand" or "arrow")
    end

    bar.OnMousePressed = function(s, code)
        if code ~= MOUSE_LEFT then return end
        local i = s:PillAt(s:CursorPos())
        if i then self:TogglePill(self.pills[i]) end
    end
end

function PANEL:CreateActionBar()
    local bar = vgui.Create("Panel", self)
    bar:Dock(BOTTOM)
    bar:SetTall(S(58))
    bar:DockMargin(0, S(10), 0, 0)
    self.actionBar = bar

    bar.Paint = function(s, w, h)
        UI.PaintPanel(w, h)
        local pad = S(16)
        local leftW = w - S(470)
        local job, sum, last = scrapJob, self.summary, scrapLast

        local function Pair(x, kicker, value, unit, col)
            UI.Kicker(x, S(11), kicker, C.Muted, false)
            local vw = UI.Num(string.Comma(value), jf(20), x, S(29), col, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            draw.SimpleText(unit, jf(14), x + vw + S(6), S(35), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            return math.max(S(110), vw + S(70))
        end

        if job then
            local x = pad + Pair(pad, "Scrapping", job.units, job.units == 1 and "item" or "items", C.Text)
            local note = #job.batches > 1 and ("Batch " .. math.min(job.at, #job.batches) .. " of " .. #job.batches) or nil
            if job.late then note = note and (note .. ", waiting for the server") or "Waiting for the server" end
            if note then
                draw.SimpleText(UI.Fit(note, jf(14), math.max(S(40), leftW - x)), jf(14), x, h / 2, job.late and C_AMBER or C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
            return
        end

        if sum.keys > 0 then
            local x = pad + Pair(pad, "Selected", sum.units, sum.units == 1 and "item" or "items", C.Text)
            x = x + Pair(x, HasMVP() and "Worth, MVP+" or "Worth", sum.payout, "scrap", C.Gold)
            if self.protectedLine then
                draw.SimpleText(UI.Fit(self.protectedLine, jf(14), math.max(S(40), leftW - x)), jf(14), x, h / 2, C_AMBER, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
            return
        end

        if last and RealTime() - last.at < 12 then
            if last.error then
                draw.SimpleText(UI.Fit(last.error, jf(14), leftW - pad), jf(14), pad, h / 2, C.Red, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            elseif last.count > 0 then
                local x = pad + Pair(pad, "Scrapped", last.count, last.count == 1 and "item" or "items", C.Text)
                x = x + Pair(x, "Received", last.scrap, "scrap", C.Gold)
                if last.skipped > 0 then
                    local text = string.Comma(last.skipped) .. (last.skipped == 1 and " item could not be scrapped" or " items could not be scrapped")
                    draw.SimpleText(UI.Fit(text, jf(14), math.max(S(40), leftW - x)), jf(14), x, h / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                end
            else
                draw.SimpleText("Nothing could be scrapped", jf(14), pad, h / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
            return
        end

        if #self.view > 0 then
            draw.SimpleText("Shift click picks a range", jf(14), pad, h / 2, C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    self.scrapButton = UI.Button(bar, "Scrap Selected", "disabled", function()
        self:ShowScrapConfirmation()
    end)
    self.scrapButton:Dock(RIGHT)
    self.scrapButton:DockMargin(S(10), S(11), S(16), S(11))
    self.scrapButton:SetWide(S(200))

    self.clearBtn = UI.Button(bar, "Clear", "disabled", function()
        self.sel = {}
        self.anchor = nil
        self:SelectionChanged()
    end)
    self.clearBtn:Dock(RIGHT)
    self.clearBtn:DockMargin(0, S(11), 0, S(11))
    self.clearBtn:SetWide(S(90))

    self.selectBtn = UI.Button(bar, "Select All", "disabled", function()
        self:ToggleSelectShown()
    end)
    self.selectBtn:Dock(RIGHT)
    self.selectBtn:DockMargin(0, S(11), S(8), S(11))
    self.selectBtn:SetWide(S(120))
end

function PANEL:CreateGrid()
    self.contentPanel = vgui.Create("Panel", self)
    self.contentPanel:Dock(FILL)
    self.contentPanel:DockPadding(S(12), S(12), S(6), S(12))
    self.contentPanel.Paint = function(s, w, h)
        UI.PaintPanel(w, h)
        if not self.loaded or #self.view > 0 then return end
        if #self.all == 0 then
            draw.SimpleText("Nothing here can be scrapped", jf(20), w / 2, h / 2 - S(12), C.Body, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText("Booster cards and stat knives from your inventory show up here", jf(14), w / 2, h / 2 + S(12), C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        else
            draw.SimpleText("No items match", jf(20), w / 2, h / 2, C.Body, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    self.scrollPanel = vgui.Create("XeninUI.ScrollPanel", self.contentPanel)
    self.scrollPanel:Dock(FILL)

    self.grid = self.scrollPanel:Add("Panel")
    self.grid:Dock(TOP)
    self.grid:SetTall(S(10))
    self.grid.Paint = function(s, w, h)
        self:PaintPlaceholders()
    end
end

function PANEL:Metrics()
    local sp = self.scrollPanel
    if not IsValid(sp) then return end
    local vbar = sp:GetVBar()
    local w = sp:GetWide() - (IsValid(vbar) and vbar:GetWide() or 12) - S(6)
    if w < S(200) then return end
    local gap = S(8)
    local cols = math.Clamp(math.floor((w + gap) / (S(132) + gap)), 3, 12)
    local size = math.floor((w - (cols - 1) * gap) / cols)
    return cols, size, math.floor(size * 1.3), gap
end

function PANEL:SlotPos(i)
    local row = math.floor((i - 1) / self.cols)
    local col = (i - 1) % self.cols
    return col * (self.size + self.gap), row * (self.tall + self.gap)
end

function PANEL:VisibleRows()
    local rowH = self.tall + self.gap
    local vbar = self.scrollPanel:GetVBar()
    local off = IsValid(vbar) and vbar:GetScroll() or 0
    local vh = math.max(self.scrollPanel:GetTall(), rowH)
    return math.floor(off / rowH), math.floor((off + vh - 1) / rowH)
end

function PANEL:Think()
    if not self.Built then return end

    if self.searchAt and RealTime() >= self.searchAt then
        self.searchAt = nil
        local q = string.lower(string.Trim(self.searchBar:GetText() or ""))
        if q ~= self.query then
            self.query = q
            self:ApplyView(true)
        end
    end

    if self.dirty then self:Reload() end

    local cols, size, tall, gap = self:Metrics()
    if not cols then return end
    if cols ~= self.cols or size ~= self.size then
        self.cols, self.size, self.tall, self.gap = cols, size, tall, gap
        for _, slot in pairs(self.slots) do
            if IsValid(slot) then slot:Remove() end
        end
        self.slots = {}
        self:Relayout()
    end

    self:Pump()
end

function PANEL:Reload()
    self.dirty = false
    local ply = LocalPlayer()
    local inv = ply:GetUnboxingInventory()
    local data = ply:GetUnboxingInventoryData()
    local favs = {}
    for _, k in ipairs(string.Split(cookie.GetString("favorite_items", ""), ",")) do
        if k ~= "" then favs[k] = true end
    end
    local boosters = istable(ply.boosters) and ply.boosters or {}
    local default = data.DefaultBoosterCard
    local getItem = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey

    local all, byKey = {}, {}
    for k, v in pairs(inv) do
        local amount = tonumber(v) or 0
        if amount > 0 and isstring(k) and not goneKeys[k] then
            local e = entryCache[k]
            if e == nil then
                e = false
                if k ~= "NAMETAG" and string.sub(k, 1, 8) ~= "STORAGE_" and string.sub(k, 1, 7) ~= "RENTED_" and string.sub(k, 1, 5) ~= "CASE_" and string.sub(k, 1, 4) ~= "KEY_" then
                    local cfg = getItem(k)
                    if IsScrappableConfig(cfg) and GetScrapValueForConfig(cfg) > 0 then
                        e = MakeEntry(k, cfg)
                    end
                end
                entryCache[k] = e
            end
            if e then
                local inst = data[k]
                e.amount = amount
                e.equipped = (istable(inst) and inst.Equipped == true) or (boosters[k] ~= nil and boosters[k] ~= false)
                e.default = default == k
                e.favorite = favs[k] == true
                e.protected = e.equipped or e.default or e.favorite
                e.nametag = istable(inst) and isstring(inst.Nametag) and inst.Nametag or nil
                all[#all + 1] = e
                byKey[k] = e
            end
        end
    end

    self.all = all
    self.byKey = byKey
    self.loaded = true
    for k in pairs(self.sel) do
        if not byKey[k] or IsPending(k) then self.sel[k] = nil end
    end
    if self.anchor and not byKey[self.anchor] then self.anchor = nil end
    self:ApplyView(false)
end

function PANEL:ApplyView(resetScroll)
    local q = self.query
    local present, typePresent = {}, {}
    for _, e in ipairs(self.all) do
        present[e.rarity] = true
        typePresent[e.type] = true
    end
    for r in pairs(self.rarityFilter) do
        if not present[r] then self.rarityFilter[r] = nil end
    end
    for t in pairs(self.typeFilter) do
        if not typePresent[t] then self.typeFilter[t] = nil end
    end

    local rf, tf = self.rarityFilter, self.typeFilter
    local anyR, anyT = next(rf) ~= nil, next(tf) ~= nil
    local view, rCount, tCount = {}, {}, {}
    for _, e in ipairs(self.all) do
        if q == "" or Matches(e, q) then
            local okR = not anyR or rf[e.rarity] == true
            local okT = not anyT or tf[e.type] == true
            if okT then rCount[e.rarity] = (rCount[e.rarity] or 0) + 1 end
            if okR then tCount[e.type] = (tCount[e.type] or 0) + 1 end
            if okR and okT then view[#view + 1] = e end
        end
    end
    table.sort(view, SORTERS[self.sortKey] or SORTERS.value_high)

    local index = {}
    for i, e in ipairs(view) do index[e.key] = i end
    self.view = view
    self.index = index

    local pills = {}
    if typePresent.BoosterCard and typePresent.StatKnife then
        for _, t in ipairs(TYPES) do
            pills[#pills + 1] = {kind = "type", id = t[1], label = t[2], count = tCount[t[1]] or 0, col = C.Body}
        end
    end
    local firstRarity = true
    local extra = {}
    for r in pairs(present) do
        if not RARITY_RANK[r] then extra[#extra + 1] = r end
    end
    table.sort(extra)
    local order = {}
    for _, r in ipairs(RARITY_LIST) do
        if present[r] then order[#order + 1] = r end
    end
    for _, r in ipairs(extra) do order[#order + 1] = r end
    for _, r in ipairs(order) do
        pills[#pills + 1] = {kind = "rarity", id = r, label = r, count = rCount[r] or 0, gapBefore = firstRarity and #pills > 0}
        firstRarity = false
    end
    if anyR or anyT then
        pills[#pills + 1] = {kind = "clear", label = "Clear filters", col = C.Muted, gapBefore = true}
    end
    self.pills = pills
    if IsValid(self.filterBar) then self.filterBar:InvalidateLayout() end

    if resetScroll and IsValid(self.scrollPanel) then
        local vbar = self.scrollPanel:GetVBar()
        if IsValid(vbar) then vbar:SetScroll(0) end
    end

    self:Relayout()
    self:SelectionChanged()
end

function PANEL:Relayout()
    if not self.cols or not IsValid(self.grid) then return end
    local rows = math.ceil(#self.view / self.cols)
    self.grid:SetTall(math.max(S(10), rows * (self.tall + self.gap) - self.gap))
    for key, slot in pairs(self.slots) do
        local i = self.index[key]
        local e = self.byKey[key]
        if not i or not e or not IsValid(slot) or slot.builtAmount ~= e.amount then
            if IsValid(slot) then slot:Remove() end
            self.slots[key] = nil
        else
            slot:SetPos(self:SlotPos(i))
            self:StyleSlot(slot, e)
        end
    end
    self.rangeLo, self.rangeHi = nil, nil
    self.scrollPanel:InvalidateLayout()
end

function PANEL:Pump()
    local view, cols = self.view, self.cols
    if not cols or #view == 0 then return end
    local r0, r1 = self:VisibleRows()
    local lo = math.max(1, (r0 - 1) * cols + 1)
    local hi = math.min(#view, (r1 + 2) * cols)

    if lo ~= self.rangeLo or hi ~= self.rangeHi then
        self.rangeLo, self.rangeHi = lo, hi
        local keepLo, keepHi = lo - cols, hi + cols
        for key, slot in pairs(self.slots) do
            local i = self.index[key]
            if not IsValid(slot) or not i or i < keepLo or i > keepHi then
                if IsValid(slot) then slot:Remove() end
                self.slots[key] = nil
            end
        end
    end

    local made = 0
    local vlo, vhi = math.max(1, r0 * cols + 1), math.min(#view, (r1 + 1) * cols)
    for pass = 1, 2 do
        local a, b = vlo, vhi
        if pass == 2 then a, b = lo, hi end
        for i = a, b do
            local e = view[i]
            if e and not IsValid(self.slots[e.key]) then
                if made >= SLOT_BUDGET then return end
                self.slots[e.key] = self:MakeSlot(e, i)
                made = made + 1
            end
        end
    end
end

function PANEL:PaintPlaceholders()
    local view, cols = self.view, self.cols
    if not cols or #view == 0 then return end
    local r0, r1 = self:VisibleRows()
    local size, tall = self.size, self.tall
    for i = math.max(1, r0 * cols + 1), math.min(#view, (r1 + 1) * cols) do
        local e = view[i]
        if not IsValid(self.slots[e.key]) then
            local x, y = self:SlotPos(i)
            draw.RoundedBox(4, x, y, size, tall, C.Row)
            if e.fitW ~= size then
                e.fitW = size
                e.fitName = UI.Fit(e.name, jf(15), size - S(16))
            end
            local ty = y + tall * 0.2
            draw.SimpleText(e.fitName, jf(15), x + size / 2, ty, C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
            draw.SimpleText(e.rarity, jf(12), x + size / 2, ty + S(2), UI.RarityColor(e.rarity), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
        end
    end
end

function PANEL:MakeSlot(e, i)
    local slot = vgui.Create("bricks_server_unboxingmenu_itemslot_x", self.grid)
    slot:SetSize(self.size, self.tall)
    slot:SetPos(self:SlotPos(i))
    slot.LazyDisplay = true
    slot.isScrapSlot = true
    slot.owner = self
    slot.globalKey = e.key
    slot.builtAmount = e.amount
    slot.cardCol = Color(49, 49, 49)
    slot:SetCardColor(slot.cardCol)
    slot:FillPanel(e.key, e.amount, {})
    slot:AddTag(string.Comma(UnitValue(e)) .. " Scrap", C.Gold, Color(21, 21, 21))
    if IsValid(slot.Button) then
        slot.Button.DoClick = function()
            self:ClickEntry(slot.entry)
        end
        slot.Button.DoRightClick = function()
            self:OpenInspect(slot.entry)
        end
    end
    slot.PaintOver = SlotPaintOver
    self:StyleSlot(slot, e)
    return slot
end

function PANEL:StyleSlot(slot, e)
    slot.entry = e
    slot:RemoveIndicator("equipped")
    slot:RemoveIndicator("default")
    slot:RemoveIndicator("favorite")
    if e.equipped then slot:AddIndicator("equipped", IND_EQUIPPED) end
    if e.default then slot:AddIndicator("default", IND_DEFAULT) end
    if e.favorite then slot:AddIndicator("favorite", IND_FAVORITE) end
    self:PaintSelection(slot)
end

function PANEL:PaintSelection(slot)
    local c = slot.cardCol
    if not c or not slot.entry then return end
    if self.sel[slot.entry.key] then
        c.r, c.g, c.b = 46, 34, 58
    else
        c.r, c.g, c.b = 49, 49, 49
    end
end

function PANEL:ClickEntry(e)
    if not e or IsPending(e.key) or not self.byKey[e.key] then return end
    local i = self.index[e.key]
    local a = self.anchor and self.index[self.anchor]
    if input.IsShiftDown() and a and i then
        for j = math.min(a, i), math.max(a, i) do
            local x = self.view[j]
            if x and (j == i or not x.protected) and not IsPending(x.key) then
                self.sel[x.key] = true
            end
        end
    else
        if self.sel[e.key] then
            self.sel[e.key] = nil
        else
            self.sel[e.key] = true
        end
    end
    self.anchor = e.key
    self:SelectionChanged()
end

function PANEL:ToggleSelectShown()
    local deselect = self.shownAll
    for _, e in ipairs(self.view) do
        if not e.protected and not IsPending(e.key) then
            if deselect then
                self.sel[e.key] = nil
            else
                self.sel[e.key] = true
            end
        end
    end
    self:SelectionChanged()
end

function PANEL:SelectedList()
    local list = {}
    for k in pairs(self.sel) do
        local e = self.byKey[k]
        if e then
            list[#list + 1] = e
        else
            self.sel[k] = nil
        end
    end
    return list
end

function PANEL:SelectionChanged()
    local list = self:SelectedList()
    self.summary = PlanScrap(list)
    self.protectedLine = ProtectedLine(list)

    local selectable, picked = 0, 0
    for _, e in ipairs(self.view) do
        if not e.protected and not IsPending(e.key) then
            selectable = selectable + 1
            if self.sel[e.key] then picked = picked + 1 end
        end
    end
    self.shownSelectable = selectable
    self.shownAll = selectable > 0 and picked == selectable

    for _, slot in pairs(self.slots) do
        if IsValid(slot) then self:PaintSelection(slot) end
    end
    self:UpdateActions()
end

function PANEL:UpdateActions()
    if not IsValid(self.scrapButton) then return end
    local sum = self.summary
    if scrapJob then
        self.scrapButton:SetLabel("Scrapping")
        self.scrapButton:SetKind("disabled")
    elseif sum.units > 0 then
        self.scrapButton:SetLabel("Scrap " .. string.Comma(sum.units) .. (sum.units == 1 and " Item" or " Items"))
        self.scrapButton:SetKind("confirm")
    else
        self.scrapButton:SetLabel("Scrap Selected")
        self.scrapButton:SetKind("disabled")
    end
    self.selectBtn:SetLabel(self.shownAll and "Deselect All" or "Select All")
    self.selectBtn:SetKind(self.shownSelectable > 0 and "secondary" or "disabled")
    self.clearBtn:SetKind(sum.keys > 0 and "secondary" or "disabled")
end

function PANEL:OpenInspect(item)
    if not item or not item.inspect then
        BRICKS_SERVER.Func.CreateTopNotification("Nothing to inspect on this one", 3, C.Muted)
        return
    end

    if IsValid(self.inspectPopout) then
        self.inspectPopout:Remove()
    end

    local popout = vgui.Create(item.inspect, self)
    if not IsValid(popout) then return end

    popout:SetPos(0, 0)
    popout:SetSize(self:GetWide(), self:GetTall())
    popout:FillPanel(item.cfg, false, true, item.key)
    popout:CreatePopout()

    self.inspectPopout = popout
end

function PANEL:ShowScrapConfirmation()
    if scrapJob then return end
    local list = self:SelectedList()
    if #list == 0 then return end
    table.sort(list, SORTERS.value_high)
    local plan = PlanScrap(list)
    local protectedLine = ProtectedLine(list)
    local hasMVP = HasMVP()

    local popW, popH = S(500), S(protectedLine and 590 or 560)
    local popup, body = UI.Popup("Confirm Scrap", popW, popH)

    local summary = vgui.Create("Panel", body)
    summary:Dock(TOP)
    summary:SetTall(S(74))
    summary.Paint = function(s, w, h)
        UI.PaintWell(0, 0, w, h)
        UI.Kicker(S(14), S(14), "Scrapping", C.Muted, false)
        local cw = UI.Num(string.Comma(plan.units), jf(22), S(14), S(36), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(plan.units == 1 and "item" or "items", jf(14), S(14) + cw + S(7), S(44), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        UI.Kicker(w - S(14), S(14), hasMVP and "You receive, MVP+ included" or "You receive", C.Muted, true)
        local vw = UI.Num(string.Comma(plan.payout), jf(22), w - S(14), S(36), C.Gold, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
        draw.SimpleText("scrap", jf(14), w - S(14) - vw - S(7), S(44), C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
    end

    if protectedLine then
        local note = vgui.Create("Panel", body)
        note:Dock(TOP)
        note:SetTall(S(30))
        note:DockMargin(0, S(8), 0, 0)
        note.Paint = function(s, w, h)
            draw.SimpleText(UI.Fit(protectedLine, jf(14), w - S(4)), jf(14), S(2), h / 2, C_AMBER, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    UI.Section(body, "Items", function()
        return string.Comma(#list)
    end):DockMargin(0, S(12), 0, S(4))

    local buttons = vgui.Create("Panel", body)
    buttons:Dock(BOTTOM)
    buttons:SetTall(S(40))

    local warning = vgui.Create("Panel", body)
    warning:Dock(BOTTOM)
    warning:SetTall(S(30))
    warning.Paint = function(s, w, h)
        draw.SimpleText("This cannot be undone", jf(14), w / 2, h / 2, C.Red, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local cancelBtn = UI.Button(buttons, "Cancel", "secondary", function()
        popup.KitClose()
    end)
    cancelBtn:Dock(LEFT)
    cancelBtn:SetWide(S(140))

    local listPanel = vgui.Create("XeninUI.ScrollPanel", body)
    listPanel:Dock(FILL)

    local confirmBtn = UI.Button(buttons, "Scrap " .. string.Comma(plan.units) .. (plan.units == 1 and " Item" or " Items"), "destructive", function(s)
        if s.Sent then return end
        s.Sent = true
        if StartScrapJob(plan) then
            self.sel = {}
            self.anchor = nil
            self:SelectionChanged()
        end
        popup.KitClose()
    end)
    confirmBtn:Dock(FILL)
    confirmBtn:DockMargin(S(8), 0, 0, 0)

    local shown = math.min(#list, 200)
    for i = 1, shown do
        local entry = list[i]
        local rarityCol = UI.RarityColor(entry.rarity)
        local name = entry.name
        if entry.stat then name = "StatTrak " .. name end
        if entry.nametag then name = name .. " \"" .. entry.nametag .. "\"" end
        if entry.amount > 1 then name = string.Comma(entry.amount) .. "x " .. name end
        local flagged = entry.protected

        local row = listPanel:Add("Panel")
        row:Dock(TOP)
        row:DockMargin(0, 0, S(6), S(4))
        row:SetTall(S(30))
        row.Paint = function(s, w, h)
            draw.RoundedBox(S(6), 0, 0, w, h, C.Row)

            local rx = w - S(10)
            surface.SetFont(jf(13))
            local rw = surface.GetTextSize(entry.rarity)
            draw.SimpleText(entry.rarity, jf(13), rx, h / 2, rarityCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            rx = rx - rw - S(12)

            local tx = S(10)
            if flagged then
                UI.Ellipse(tx + S(3), h / 2, S(3), S(3), 12, C_AMBER)
                tx = tx + S(12)
            end
            draw.SimpleText(UI.Fit(name, jf(14), math.max(S(60), rx - tx)), jf(14), tx, h / 2, C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    if #list > shown then
        local more = listPanel:Add("Panel")
        more:Dock(TOP)
        more:DockMargin(0, 0, S(6), S(4))
        more:SetTall(S(26))
        more.Paint = function(s, w, h)
            draw.SimpleText("and " .. string.Comma(#list - shown) .. " more", jf(13), w / 2, h / 2, C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
end

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_unboxingmenu_scrapper", PANEL, "DPanel")

local FRAME = {}

function FRAME:Init()
    BRS_SCRAP_FRAME = self
    self.sidebar = self:Add("XeninUI.SidebarV2")
    self.sidebar:Dock(LEFT)
    self.sidebar:SetBody(self)
    self.sidebar:CreatePanel("Store", "Spend your scrap", "bricks_server_unboxingmenu_scrapstore", "8033k1l")
    self.sidebar:CreatePanel("Scrapper", "Break items down", "bricks_server_unboxingmenu_scrapper", "RrxC9ZR")
    self.sidebar:CreatePanel("Furnace", "Burn a skin off", "bricks_server_unboxingmenu_furnace", "mty_furnace")
    self.sidebar:CreatePanel("Disenchanter", "Pull a crystal out", "bricks_server_unboxingmenu_disenchanter", "mty_crystal")
    self.sidebar:SetActive(1)
end

function FRAME:PerformLayout(w, h)
    self.BaseClass.PerformLayout(self, w, h)
    local sw = 0
    for i, v in ipairs(self.sidebar.Sidebar) do
        surface.SetFont("XeninUI.SidebarV2.Name")
        local nameTw = surface.GetTextSize(v.Name or "")
        surface.SetFont("XeninUI.SidebarV2.Desc")
        local descTw = surface.GetTextSize(v.Desc or "")
        local tw = math.max(nameTw, descTw) + S(12)
        if (v.Icon) then
            tw = tw + S(68)
        end
        sw = math.max(sw, tw)
    end
    self.sidebar:SetWide(math.max(S(180), sw))
end

vgui.Register("bricks_server_unboxingmenu_scrap", FRAME, "XeninUI.Frame")

net.Receive("BRS.Net.OpenScrapMenu", function()
    if IsValid(BRS_SCRAP_MENU) then
        BRS_SCRAP_MENU:Remove()
    end
    if not scrapJob then goneKeys = {} end
    BRS_SCRAP_MENU = vgui.Create("bricks_server_unboxingmenu_scrap")
    BRS_SCRAP_MENU:SetSize(math.Clamp(ScrW() * 0.74, S(1000), S(1320)), math.Clamp(ScrH() * 0.8, S(620), S(820)))
    BRS_SCRAP_MENU:Center()
    BRS_SCRAP_MENU:SetTitle("Arms Dealer")
    BRS_SCRAP_MENU:MakePopup()
end)

