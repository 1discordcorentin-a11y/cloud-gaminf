-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/leveling/client/cl_theme.lua
Leveling.UI = Leveling.UI or {}

local UI = Leveling.UI

local math = math
local string = string
local surface = surface
local draw = draw
local FrameTime = FrameTime
local Lerp = Lerp

UI.C = {
    Text = Color(255, 255, 255),
    Body = Color(220, 220, 220),
    Second = Color(180, 180, 180),
    Muted = Color(150, 150, 150),
    Faint = Color(105, 105, 105),
    Money = Color(46, 204, 113),
    Red = Color(230, 58, 64),
    Gold = Color(255, 215, 0),
    Silver = Color(192, 192, 192),
    Bronze = Color(205, 127, 50),
    Accent = Color(158, 53, 210),
    Row = Color(49, 49, 49),
    RowSel = Color(56, 56, 56),
    Stage = Color(24, 24, 24),
    Floor = Color(36, 36, 36),
    Well = Color(30, 30, 30),
    Card = Color(41, 41, 41),
    Hover = Color(255, 255, 255, 8),
}

UI.Kinds = {
    accent = { Color(158, 53, 210), Color(172, 76, 222), Color(255, 255, 255) },
    confirm = { Color(46, 204, 113), Color(60, 220, 128), Color(21, 21, 21) },
    secondary = { Color(49, 49, 49), Color(58, 58, 58), Color(220, 220, 220) },
    well = { Color(32, 32, 32), Color(40, 40, 40), Color(220, 220, 220) },
    danger = { Color(230, 58, 64), Color(240, 74, 80), Color(21, 21, 21) },
    destructive = { Color(78, 48, 52), Color(230, 58, 64), Color(255, 255, 255) },
    disabled = { Color(30, 30, 30), Color(30, 30, 30), Color(105, 105, 105) },
}

UI.Medals = { UI.C.Gold, UI.C.Silver, UI.C.Bronze }

UI.Ico = {
    overview = "Tpm965d",
    xp = "PFRyItg",
    points = "sjWZcCS",
    signature = "hnalpdT",
    prestige = "PRD5a77",
    board = "DQlhZcJ",
    admin = "D3AzcfU",
    cash = "mty_evt_dollar",
    level = "mty_chart",
    lock = "UUsFtSQ",
    check = "JbzUHgx",
    sleep = "fJVOe2B",
    reset = "wvq8qFg",
    history = "rKPSnOg",
    legacy = "0DZWUuH",
    heart = "mty_evt_heart",
    combat = "gTzXWGa",
    search = "KKWIQXO",
    user = "vgkAC0F",
    group = "mB67w6I",
}

UI.CatIcon = {
    Survival = UI.Ico.heart,
    Combat = UI.Ico.combat,
    Money = UI.Ico.cash,
    Progress = UI.Ico.xp,
    Signature = UI.Ico.signature,
    Legacy = UI.Ico.legacy,
}

local C = UI.C

function UI.S(v)
    return math.Round(v * (ScrH() / 1080))
end

local S = UI.S

UI.Fonts = UI.Fonts or {}

function UI.Font(n)
    local size = math.Clamp(math.Round(n * (ScrH() / 1080)), 12, 100)
    if not UI.Fonts[size] and XeninUI and XeninUI.CreateFont then
        UI.Fonts[size] = true
        XeninUI:CreateFont("JobCreator:" .. size, size)
    end
    return "JobCreator:" .. size
end

function UI.BuildFonts()
    for _, n in ipairs({ 13, 14, 15, 16, 18, 20, 24, 26, 40 }) do
        UI.Font(n)
    end
end

local F = UI.Font

function UI.Theme(key)
    local T = XeninUI and XeninUI.Theme
    if key == "Background" then return T and T.Background or C.Well end
    if key == "Navbar" then return T and T.Navbar or C.Card end
    return T and T[key] or C.Card
end

function UI.Width(text, font)
    surface.SetFont(font)
    return (surface.GetTextSize(tostring(text or "")))
end

function UI.Fit(text, font, maxWidth)
    text = tostring(text or "")
    surface.SetFont(font)
    if surface.GetTextSize(text) <= maxWidth then return text end

    local n = #text
    local trimmed = text
    while n > 1 do
        n = n - 1
        trimmed = string.TrimRight(string.sub(text, 1, n))
        if surface.GetTextSize(trimmed .. "...") <= maxWidth then break end
    end

    return trimmed .. "..."
end

function UI.Wrap(text, font, maxWidth, maxLines)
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

    if maxLines and #lines > maxLines then
        local rest = table.concat(lines, " ", maxLines)
        for i = #lines, maxLines, -1 do lines[i] = nil end
        lines[maxLines] = UI.Fit(rest, font, maxWidth)
    end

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

function UI.NumWidth(text, font)
    text = tostring(text)
    surface.SetFont(font)
    local adv = numAdv[font] or surface.GetTextSize("0")
    numAdv[font] = adv

    local total = 0
    for i = 1, #text do
        local ch = string.sub(text, i, i)
        total = total + ((ch >= "0" and ch <= "9") and adv or surface.GetTextSize(ch))
    end
    return total
end

function UI.Money(n)
    n = n or 0
    local suffix, value = "", n
    if n >= 1e9 then
        suffix, value = "B", n / 1e9
    elseif n >= 1e6 then
        suffix, value = "M", n / 1e6
    elseif n >= 1e3 then
        suffix, value = "k", n / 1e3
    else
        return "$" .. string.Comma(math.floor(n))
    end
    local text = string.format("%.2f", value)
    text = string.gsub(text, "%.?0+$", "")
    return "$" .. text .. suffix
end

function UI.Roman(n)
    if not n or n <= 0 then return "" end
    return Leveling:NumberToRoman(n)
end

function UI.Glide(pnl, key, target, speed)
    local cur = pnl[key]
    if cur == nil then
        pnl[key] = target
        return target
    end
    cur = Lerp(math.min(FrameTime() * (speed or 12), 1), cur, target)
    if math.abs(cur - target) < 0.002 then cur = target end
    pnl[key] = cur
    return cur
end

function UI.HoverAmt(pnl, on, speed)
    pnl.HoverAmt = Lerp(math.min(FrameTime() * (speed or 12), 1), pnl.HoverAmt or 0, on and 1 or 0)
    return pnl.HoverAmt
end

function UI.Press(pnl)
    local target = (pnl:IsHovered() and input.IsMouseDown(MOUSE_LEFT)) and 1 or 0
    pnl.PressAmt = target == 1 and 1 or Lerp(math.min(FrameTime() * 12, 1), pnl.PressAmt or 0, 0)
    return math.Round(pnl.PressAmt)
end

local overlay = Color(255, 255, 255, 0)

function UI.Overlay(x, y, w, h, amt, r)
    if amt <= 0.01 then return end
    overlay.a = 8 * amt
    draw.RoundedBox(r or S(6), x, y, w, h, overlay)
end

function UI.Mix(pnl, key, a, b, t)
    local col = pnl[key]
    if not col then
        col = Color(a.r, a.g, a.b, a.a or 255)
        pnl[key] = col
    end
    col.r = a.r + (b.r - a.r) * t
    col.g = a.g + (b.g - a.g) * t
    col.b = a.b + (b.b - a.b) * t
    col.a = (a.a or 255) + ((b.a or 255) - (a.a or 255)) * t
    return col
end

function UI.Rail(pnl, key, x, y, w, h, frac, col, track)
    frac = math.Clamp(frac or 0, 0, 1)
    pnl[key] = Lerp(math.min(FrameTime() * 5, 1), pnl[key] or 0, frac)

    draw.RoundedBox(h / 2, x, y, w, h, track or C.Stage)
    if pnl[key] > 0.002 then
        draw.RoundedBox(h / 2, x, y, math.max(h, math.floor(w * pnl[key] + 0.5)), h, col)
    end
end

function UI.Icon(pnl, key, x, y, size, alpha)
    local mat = pnl[key]
    if type(mat) ~= "IMaterial" or mat:IsError() then return end
    surface.SetMaterial(mat)
    surface.SetDrawColor(255, 255, 255, alpha or 255)
    surface.DrawTexturedRect(math.floor(x), math.floor(y), size, size)
end

UI.Glyphs = UI.Glyphs or {}

function UI.Glyph(id)
    if not isstring(id) or id == "" then return end
    local g = UI.Glyphs[id]
    if not g then
        g = { next = 0 }
        UI.Glyphs[id] = g
    end
    if g.mat then return g.mat end

    local now = RealTime()
    if now < g.next then return end
    g.next = now + 1

    local rel = "xenin/icons/imgur/" .. string.lower(id) .. ".png"
    if file.Exists(rel, "DATA") then
        local mat = Material("../data/" .. rel, "smooth mips")
        if mat and not mat:IsError() then
            g.mat = mat
            return mat
        end
    end

    if XeninUI and now >= (g.ask or 0) then
        g.ask = now + 30
        if XeninUI.WarmIcons then
            XeninUI:WarmIcons({ id })
        elseif XeninUI.DownloadIcon then
            XeninUI:DownloadIcon(g, id, "Raw")
        end
    end
end

function UI.DrawGlyph(id, x, y, size, col, alpha)
    local mat = UI.Glyph(id)
    if not mat then return false end
    surface.SetMaterial(mat)
    if col then
        surface.SetDrawColor(col.r, col.g, col.b, alpha or col.a or 255)
    else
        surface.SetDrawColor(255, 255, 255, alpha or 255)
    end
    surface.DrawTexturedRect(math.floor(x), math.floor(y), size, size)
    return true
end

function UI.WarmGlyphs(ids)
    for _, id in pairs(ids) do
        UI.Glyph(id)
    end
end

function UI.Btn(parent, label, kind, onClick)
    local btn = vgui.Create("DButton", parent)
    btn:SetText("")
    btn:SetDoubleClickingEnabled(false)
    btn.Label = label or ""
    btn.Kind = kind or "secondary"

    btn.SetState = function(s, l, k, icon)
        s.Label = l or ""
        s.StateIcon = icon
        k = k or "secondary"
        if s.Kind ~= k then
            s.Kind = k
            s:SetCursor(k == "disabled" and "arrow" or "hand")
        end
    end

    btn.Paint = function(s, w, h)
        local def = UI.Kinds[s.Kind] or UI.Kinds.secondary
        local live = s.Kind ~= "disabled"
        local A = UI.HoverAmt(s, live and s:IsHovered(), 12)
        local P = live and UI.Press(s) or 0
        draw.RoundedBox(S(6), 0, P, w, h - P, UI.Mix(s, "FillCol", def[1], def[2], A))
        local font = s.Font or (h < S(34) and F(14) or F(16))
        local cy = P + (h - P) / 2
        local icon = s.StateIcon or s.Icon
        if not icon then
            draw.SimpleText(UI.Fit(s.Label, font, w - S(16)), font, w / 2, cy, def[3], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            return
        end
        local is = h < S(34) and S(14) or S(18)
        local gap = S(8)
        local text = UI.Fit(s.Label, font, w - S(16) - is - gap)
        local x0 = math.floor((w - is - gap - UI.Width(text, font)) / 2)
        UI.DrawGlyph(icon, x0, cy - is / 2, is, def[3])
        draw.SimpleText(text, font, x0 + is + gap, cy, def[3], TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    btn.Think = function(s)
        if s.State then s:SetState(s.State()) end
    end

    btn.DoClick = function(s)
        if s.Kind == "disabled" then return end
        if onClick then onClick(s) end
    end

    btn:SetCursor(btn.Kind == "disabled" and "arrow" or "hand")

    return btn
end

function UI.Fact(x, y, w, label, value, col, icon)
    draw.RoundedBox(S(6), x, y, w, S(44), C.Row)
    local tx = x + S(14)
    if icon then
        local is = S(18)
        UI.DrawGlyph(icon, tx, y + S(22) - is / 2, is, C.Muted)
        tx = tx + is + S(12)
    end
    draw.SimpleText(label, F(15), tx, y + S(22), C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    UI.Num(value, F(15), x + w - S(14), y + S(22), col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    return y + S(50)
end

function UI.NewCard(parent)
    local card = vgui.Create("Panel", parent)
    card.Paint = function(s, w, h)
        draw.RoundedBox(S(8), 0, 0, w, h, UI.Theme("Navbar"))
    end
    return card
end

function UI.Scroll(parent)
    local scroll = vgui.Create("XeninUI.ScrollPanel", parent)
    scroll:Dock(FILL)
    if scroll.VBar then
        scroll.VBar:SetWide(S(8))
        scroll.VBar.Paint = function(s, w, h)
            draw.RoundedBox(w / 2, 0, 0, w, h, UI.Theme("Background"))
        end
        if scroll.VBar.btnGrip then
            scroll.VBar.btnGrip.Paint = function(s, w, h)
                draw.RoundedBox(w / 2, 0, 0, w, h, s:IsHovered() and C.RowSel or C.Row)
            end
        end
    end
    return scroll
end

function UI.Kicker(text, x, cy, icon, col)
    col = col or C.Muted
    if icon then
        local is = S(14)
        UI.DrawGlyph(icon, x, cy - is / 2, is, col)
        x = x + is + S(7)
    end
    draw.SimpleText(text, F(14), x, cy, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

function UI.Section(list, label, right, first, icon)
    local pnl = vgui.Create("Panel")
    list:Add(pnl)
    pnl:Dock(TOP)
    pnl:SetTall(S(22))
    pnl:DockMargin(0, first and 0 or S(10), S(6), S(4))
    pnl.Paint = function(s, w, h)
        UI.Kicker(string.upper(label), S(2), h / 2, icon)
        local text, col = right, C.Muted
        if isfunction(right) then text, col = right() end
        if text and text ~= "" then
            draw.SimpleText(text, F(14), w - S(2), h / 2, col or C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end
    return pnl
end

function UI.Blank(list, text, tall)
    local pnl = vgui.Create("Panel")
    list:Add(pnl)
    pnl:Dock(TOP)
    pnl:SetTall(tall or S(44))
    pnl:DockMargin(0, 0, S(6), S(6))
    pnl.Paint = function(s, w, h)
        draw.RoundedBox(S(6), 0, 0, w, h, UI.Theme("Background"))
        local t = isfunction(text) and text() or text
        draw.SimpleText(UI.Fit(t, F(14), w - S(28)), F(14), S(14), h / 2, C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    return pnl
end

function UI.PerkState(perk)
    local lply = LocalPlayer()
    local id = perk:GetID()
    local rank = lply:GetPerkLevel(id)
    local active = lply:GetActivePerkLevel(id)

    if active < rank then return "asleep", perk:GetRequiredLevel(active + 1) end
    if rank >= perk:GetMaxLevel() then return "max" end

    local need = perk:GetRequiredLevel(rank + 1)
    if lply:GetLevel() < need then return "level", need end
    if lply:GetPerkPoints() < 1 then return "points" end

    local cost = lply:GetPerkCashCost(perk, rank + 1)
    if not lply:canAfford(cost) then return "cash", cost end

    return "ready", cost
end

function UI.PerkStatus(perk)
    local state, value = UI.PerkState(perk)
    if state == "ready" then return UI.Money(value), C.Money end
    if state == "cash" then return UI.Money(value), C.Faint end
    if state == "level" then return "Level " .. value, C.Faint end
    if state == "points" then return "No points", C.Faint end
    if state == "max" then return "Max", C.Gold end
    return "Wakes at " .. value, C.Muted
end

function UI.PickSwap(perk)
    local lply = LocalPlayer()
    for _, other in pairs(Leveling:GetAllPerks()) do
        if other ~= perk and other:IsPick() and other:GetCategory() == perk:GetCategory() and other:GetTier() == perk:GetTier() and lply:GetPerkLevel(other:GetID()) > 0 then
            return other
        end
    end
end

function UI.PickState(perk)
    local lply = LocalPlayer()
    local id = perk:GetID()

    if lply:GetPerkLevel(id) > 0 then
        return lply:GetActivePerkLevel(id) > 0 and "picked" or "asleep"
    end

    if perk:IsLegacy() then
        if lply:GetPrestige() < perk:GetTier() then return "locked" end
    elseif lply:GetLevel() < perk:GetRequiredLevel(1) then
        return "locked"
    end

    local cost = lply:GetPerkCashCost(perk, 1)
    if cost > 0 and not lply:canAfford(cost) then return "cash", cost end

    return "open", cost
end

function UI.PickStatus(perk)
    local state, cost = UI.PickState(perk)
    if state == "picked" then return "Picked", C.Body end
    if state == "asleep" then return "Asleep", C.Muted end
    if state == "locked" then return "", C.Faint end
    if state == "cash" then return "Need " .. UI.Money(cost), C.Faint end
    if cost <= 0 then return "Pick", C.Money end
    if UI.PickSwap(perk) then return "Swap, " .. UI.Money(cost), C.Money end
    return "Pick, " .. UI.Money(cost), C.Money
end

function UI.PickTile(parent, perk, onPick)
    local tile = vgui.Create("DButton", parent)
    tile:SetText("")
    tile:SetDoubleClickingEnabled(false)
    XeninUI:DownloadIcon(tile, perk:GetIcon(), "PerkIcon")

    tile.Paint = function(s, w, h)
        local state = UI.PickState(perk)
        local live = state == "open"
        local owned = state == "picked" or state == "asleep"
        local A = UI.HoverAmt(s, live and s:IsHovered(), 12)
        local P = live and UI.Press(s) or 0
        local pad = S(12)
        local well = S(40)
        local icon = S(28)

        local bg = owned and C.RowSel or (state == "locked" and UI.Theme("Background") or C.Row)
        draw.RoundedBox(S(6), 0, P, w, h - P, bg)
        draw.RoundedBox(S(6), pad, P + pad, well, well, state == "locked" and C.Floor or UI.Theme("Background"))
        UI.Icon(s, "PerkIcon", pad + (well - icon) / 2, P + pad + (well - icon) / 2, icon, (state == "locked" or state == "asleep") and 80 or 255)

        local status, statusCol = UI.PickStatus(perk)
        local statusIcon = (state == "picked" and UI.Ico.check) or (state == "asleep" and UI.Ico.sleep) or nil
        local sy = P + pad + well / 2
        local is = S(14)
        local statusText = UI.Fit(status, F(13), w - pad * 3 - well - (statusIcon and is + S(6) or 0))
        draw.SimpleText(statusText, F(13), w - pad, sy, statusCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        if statusIcon then
            UI.DrawGlyph(statusIcon, w - pad - UI.Width(statusText, F(13)) - S(6) - is, sy - is / 2, is, statusCol)
        end

        local nameCol = owned and perk:GetColor() or (state == "locked" and C.Muted or C.Body)
        local nameY = P + pad + well + S(8)
        draw.SimpleText(UI.Fit(perk:GetName(), F(16), w - pad * 2), F(16), pad, nameY, nameCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        local textW = w - pad * 2
        local lineH = S(17)
        local room = math.max(1, math.floor((h - (nameY - P) - S(24) - S(10) + S(4)) / lineH))
        if s.WrapW ~= textW or s.WrapRoom ~= room then
            s.WrapW = textW
            s.WrapRoom = room
            s.Lines = UI.Wrap(perk:GetDescription(), F(14), textW, room)
        end

        local descCol = state == "locked" and C.Faint or C.Second
        for i, line in ipairs(s.Lines) do
            draw.SimpleText(line, F(14), pad, nameY + S(24) + (i - 1) * lineH, descCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end

        UI.Overlay(0, P, w, h - P, A)
    end

    tile.Think = function(s)
        local live = UI.PickState(perk) == "open"
        if s.Live ~= live then
            s.Live = live
            s:SetCursor(live and "hand" or "arrow")
        end
    end

    tile.DoClick = function()
        if UI.PickState(perk) ~= "open" then return end
        if onPick then onPick(perk) end
    end

    return tile
end

function UI.TierHeader(parent, title, sub)
    local head = vgui.Create("Panel", parent)
    head:Dock(TOP)
    head:SetTall(S(44))
    head:DockMargin(0, 0, 0, S(8))
    head.Paint = function(s, w, h)
        local open, text, col = sub()
        local room = w - S(4) - (open and 0 or S(22))
        draw.SimpleText(UI.Fit(title, F(18), room), F(18), S(2), S(2), open and C.Text or C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(UI.Fit(text, F(13), w - S(4)), F(13), S(2), S(26), col or C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        if not open then
            local is = S(16)
            UI.DrawGlyph(UI.Ico.lock, w - is - S(2), S(4), is, C.Faint)
        end
    end
    return head
end

function UI.PickGrid(parent, tiers)
    local grid = vgui.Create("Panel", parent)
    grid:Dock(FILL)
    grid.Columns = {}

    for _, tier in ipairs(tiers) do
        local col = vgui.Create("Panel", grid)
        col.Head = UI.TierHeader(col, tier.title, tier.sub)
        col.Tiles = {}
        for _, perk in ipairs(tier.perks) do
            col.Tiles[#col.Tiles + 1] = UI.PickTile(col, perk, tier.onPick)
        end
        col.PerformLayout = function(s, w, h)
            local top = s.Head:GetTall() + S(8)
            local gap = S(8)
            local n = math.max(1, #s.Tiles)
            local th = math.floor((h - top - gap * (n - 1)) / n)
            for i, tile in ipairs(s.Tiles) do
                tile:SetPos(0, top + (i - 1) * (th + gap))
                tile:SetSize(w, th)
            end
        end
        grid.Columns[#grid.Columns + 1] = col
    end

    grid.PerformLayout = function(s, w, h)
        local gap = S(12)
        local n = math.max(1, #s.Columns)
        local cw = math.floor((w - gap * (n - 1)) / n)
        for i, col in ipairs(s.Columns) do
            col:SetPos((i - 1) * (cw + gap), 0)
            col:SetSize(i == n and (w - (i - 1) * (cw + gap)) or cw, h)
        end
    end

    return grid
end

function UI.Avatar(parent)
    local av = vgui.Create("XeninUI.Avatar", parent)
    av:SetVertices(90)
    av:SetMouseInputEnabled(false)
    return av
end

UI.BuildFonts()

if IsValid(Leveling.Frame) then
    Leveling.Frame:Remove()
end

