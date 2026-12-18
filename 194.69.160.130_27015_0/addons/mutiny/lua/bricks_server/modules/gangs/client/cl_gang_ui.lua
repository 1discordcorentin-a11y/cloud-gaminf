-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/gangs/client/cl_gang_ui.lua
BRICKS_SERVER = BRICKS_SERVER or {}
BRICKS_SERVER.GangUI = BRICKS_SERVER.GangUI or {}
local GUI = BRICKS_SERVER.GangUI

hook.Remove("OnScreenSizeChanged", "BRICKS_SERVER.GangUI.Fonts")

GUI.Version = 2026101502

local C = {
    Text = Color(255, 255, 255),
    Body = Color(220, 220, 220),
    Second = Color(180, 180, 180),
    Muted = Color(150, 150, 150),
    Faint = Color(105, 105, 105),
    Red = Color(230, 58, 64),
    Green = Color(46, 204, 113),
    Gold = Color(255, 195, 0),
    Silver = Color(190, 190, 200),
    Bronze = Color(205, 145, 85),
    Orange = Color(255, 140, 45),
    Blue = Color(80, 160, 230),
    Row = Color(49, 49, 49),
    RowSel = Color(56, 56, 56),
    Raised = Color(60, 60, 60),
    Stage = Color(24, 24, 24),
    Floor = Color(36, 36, 36),
    Contact = Color(0, 0, 0, 70),
    Ink = Color(21, 21, 21),
}
GUI.C = C

local KINDS = {
    confirm = { Color(46, 204, 113), Color(60, 220, 128), Color(21, 21, 21) },
    danger = { Color(230, 58, 64), Color(242, 78, 84), Color(255, 255, 255) },
    secondary = { Color(49, 49, 49), Color(56, 56, 56), Color(220, 220, 220) },
    raised = { Color(60, 60, 60), Color(68, 68, 68), Color(220, 220, 220) },
    disabled = { Color(30, 30, 30), Color(30, 30, 30), Color(105, 105, 105) },
}
GUI.Kinds = KINDS

function GUI.S(v)
    return math.Round(v * (ScrH() / 1080))
end
local S = GUI.S

local fonts = {}

function GUI.Font(n)
    local size = math.Clamp(math.Round(n * (ScrH() / 1080)), 12, 100)

    if not fonts[size] then
        fonts[size] = true
        XeninUI:CreateFont("JobCreator:" .. size, size)
    end

    return "JobCreator:" .. size
end
local jf = GUI.Font

function GUI.Bg()
    return XeninUI.Theme.Background
end

function GUI.CardCol()
    return XeninUI.Theme.Navbar
end

function GUI.Accent()
    return XeninUI.Theme.Accent
end

function GUI.Gang()
    local ply = LocalPlayer()
    if not IsValid(ply) then return nil end

    return (BRICKS_SERVER_GANGS or {})[ply:GetGangID()]
end

function GUI.Can(permission)
    local ply = LocalPlayer()

    return IsValid(ply) and ply:GangHasPermission(permission) or false
end

function GUI.IsOwner()
    local gang = GUI.Gang()
    local ply = LocalPlayer()

    return gang ~= nil and IsValid(ply) and gang.Owner == ply:SteamID()
end

function GUI.MemberName(gang, steamID)
    if not isstring(steamID) or steamID == "" then return "Unknown" end

    local ply = player.GetBySteamID(steamID)
    if IsValid(ply) then return ply:Nick() end

    local member = gang and gang.Members and gang.Members[steamID]
    if member and member[1] then return member[1] end

    return "Unknown"
end

function GUI.Role(gang, roleID, steamID)
    if steamID and gang and gang.Owner == steamID then return BRICKS_SERVER.Func.L("gangOwner"), C.Gold end
    local role = gang and gang.Roles and gang.Roles[roleID or 0]
    if not role then return "Member", C.Muted end

    return role[1] or "Member", role[2] or C.Muted
end

function GUI.Money(n)
    return DarkRP.formatMoney(math.floor(tonumber(n) or 0))
end

function GUI.Ago(seconds)
    seconds = math.max(0, math.floor(seconds or 0))
    if seconds < 60 then return seconds .. "s ago" end
    if seconds < 3600 then return math.floor(seconds / 60) .. "m ago" end
    if seconds < 86400 then return math.floor(seconds / 3600) .. "h ago" end

    return math.floor(seconds / 86400) .. "d ago"
end

function GUI.Duration(seconds)
    seconds = math.max(0, math.floor(seconds or 0))
    local d = math.floor(seconds / 86400)
    local h = math.floor((seconds % 86400) / 3600)
    local m = math.floor((seconds % 3600) / 60)

    if d > 0 then return d .. "d " .. h .. "h" end
    if h > 0 then return h .. "h " .. m .. "m" end

    return m .. "m"
end

function GUI.TextW(text, font)
    surface.SetFont(font)
    local w, h = surface.GetTextSize(tostring(text or ""))

    return w, h
end

function GUI.Fit(text, font, maxWidth)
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

function GUI.Wrap(text, font, maxWidth)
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

function GUI.Num(text, font, x, y, col, ax, ay)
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

function GUI.Hover(pnl, on, speed)
    pnl.HoverAmt = Lerp(FrameTime() * (speed or 12), pnl.HoverAmt or 0, on and 1 or 0)

    return pnl.HoverAmt
end

function GUI.Press(pnl)
    local target = (pnl:IsHovered() and input.IsMouseDown(MOUSE_LEFT)) and 1 or 0
    pnl.PressAmt = target == 1 and 1 or Lerp(FrameTime() * 12, pnl.PressAmt or 0, 0)

    return math.Round(pnl.PressAmt)
end

function GUI.PaintCard(w, h)
    draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
end

function GUI.PaintWell(x, y, w, h, radius)
    draw.RoundedBox(radius or S(6), x, y, w, h, XeninUI.Theme.Background)
end

function GUI.PaintRow(pnl, w, h, selected, hoverable)
    draw.RoundedBox(S(6), 0, 0, w, h, selected and C.RowSel or C.Row)

    if hoverable == false or selected then return end

    local a = GUI.Hover(pnl, pnl:IsHovered() or (pnl.HoverChild and IsValid(pnl.HoverChild) and pnl.HoverChild:IsHovered()), 12)
    if a > 0.01 then
        draw.RoundedBox(S(6), 0, 0, w, h, ColorAlpha(color_white, 8 * a))
    end
end

function GUI.HoverOverlay(pnl, w, h, radius)
    local a = GUI.Hover(pnl, pnl:IsHovered(), 12)
    if a > 0.01 then
        draw.RoundedBox(radius or S(6), 0, 0, w, h, ColorAlpha(color_white, 8 * a))
    end
end

function GUI.Kick(text, x, y, ax, ay, col)
    draw.SimpleText(string.upper(tostring(text or "")), jf(14), x, y, col or C.Muted, ax or TEXT_ALIGN_LEFT, ay or TEXT_ALIGN_TOP)
end

function GUI.PillWidth(text, font)
    surface.SetFont(font or jf(13))

    return surface.GetTextSize(tostring(text or "")) + S(16)
end

function GUI.Capsule(x, y, w, h, col)
    x, y, w, h = math.Round(x), math.Round(y), math.Round(w), math.Round(h)
    if w <= 0 or h <= 0 then return end

    draw.RoundedBox(math.floor(math.min(w, h) / 2), x, y, w, h, col)
end

function GUI.Pill(x, y, text, col, filled, height, font)
    height = height or S(20)
    font = font or jf(13)
    local w = GUI.PillWidth(text, font)

    if filled then
        GUI.Capsule(x, y, w, height, col)
        draw.SimpleText(text, font, x + w / 2, y + height / 2, C.Ink, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    else
        GUI.Capsule(x, y, w, height, XeninUI.Theme.Background)
        draw.SimpleText(text, font, x + w / 2, y + height / 2, col or C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    return w
end

function GUI.Bar(x, y, w, h, frac, col, state, key)
    frac = math.Clamp(tonumber(frac) or 0, 0, 1)

    if state then
        key = key or "BarFrac"
        local shown = state[key]
        if shown == nil or math.abs(shown - frac) < 0.002 then
            shown = frac
        else
            shown = Lerp(math.min(1, FrameTime() * 8), shown, frac)
        end
        state[key] = shown
        frac = shown
    end

    GUI.Capsule(x, y, w, h, XeninUI.Theme.Background)

    if frac <= 0.001 then return end

    local fw = math.max(h, math.Round(w * frac))
    GUI.Capsule(x, y, fw, h, col or XeninUI.Theme.Accent)
end

function GUI.Steps(x, y, w, h, cur, max, col)
    max = math.max(1, math.floor(tonumber(max) or 1))
    cur = math.Clamp(math.floor(tonumber(cur) or 0), 0, max)

    local gap = math.max(2, S(3))
    if max > 12 or (w - gap * (max - 1)) / max < S(8) then
        GUI.Bar(x, y, w, h, cur / max, col)
        return
    end

    local radius = math.min(math.floor(h / 2), S(3))
    local sw = (w - gap * (max - 1)) / max

    for i = 1, max do
        local sx = math.floor(x + (i - 1) * (sw + gap))
        local ex = math.floor(x + (i - 1) * (sw + gap) + sw)
        draw.RoundedBox(radius, sx, y, ex - sx, h, i <= cur and (col or XeninUI.Theme.Accent) or XeninUI.Theme.Background)
    end
end

function GUI.Meter(x, y, w, left, right, frac, col, state, steps)
    local jf13 = jf(13)
    if left and left ~= "" then
        draw.SimpleText(GUI.Fit(left, jf13, w * 0.62), jf13, x, y, C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end
    if right and right ~= "" then
        draw.SimpleText(GUI.Fit(right, jf13, w * 0.36), jf13, x + w, y, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
    end

    local by = y + S(21)
    if steps then
        GUI.Steps(x, by, w, S(8), steps[1], steps[2], col)
    else
        GUI.Bar(x, by, w, S(8), frac, col, state)
    end

    return S(29)
end

local unitCircles, scratchVerts = {}, {}

function GUI.Ellipse(cx, cy, rx, ry, verts, col)
    local unit = unitCircles[verts]
    if not unit then
        unit = {}
        for i = 0, verts - 1 do
            local a = (i / verts) * math.pi * 2
            unit[i + 1] = { math.cos(a), math.sin(a) }
        end
        unitCircles[verts] = unit
    end

    local scratch = scratchVerts[verts]
    if not scratch then
        scratch = {}
        for i = 1, verts do scratch[i] = { x = 0, y = 0, u = 0, v = 0 } end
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

function GUI.PaintStage(w, h)
    draw.RoundedBox(S(8), 0, 0, w, h, C.Stage)

    local floorY = math.floor(h * 0.80)
    local rx = w * 0.30
    local ry = rx * 0.22
    GUI.Ellipse(w / 2, floorY, rx, ry, 48, C.Floor)
    GUI.Ellipse(w / 2, floorY, rx * 0.38, ry * 0.38, 32, C.Contact)
end

function GUI.FrameModel(mdl, margin, fov)
    local ent = mdl.Entity
    if not IsValid(ent) then return end

    local mins, maxs = ent:GetRenderBounds()
    local pivot = Vector(0, 0, (mins.z + maxs.z) / 2)
    local radius = 0

    for _, x in ipairs({ mins.x, maxs.x }) do
        for _, y in ipairs({ mins.y, maxs.y }) do
            for _, z in ipairs({ mins.z, maxs.z }) do
                radius = math.max(radius, (Vector(x, y, z) - pivot):Length())
            end
        end
    end

    fov = fov or 30
    local dist = radius / (math.tan(math.rad(fov / 2)) * 0.75) * (margin or 1.1)

    mdl:SetFOV(fov)
    mdl:SetCamPos(pivot + Vector(dist, 0, dist * 0.28))
    mdl:SetLookAt(pivot)
end

function GUI.Button(parent, label, kind, onClick)
    local btn = vgui.Create("XeninUI.ButtonV2", parent)
    btn:SetText("")
    btn.Label = label

    btn.SetKind = function(s, k)
        local def = KINDS[k] or KINDS.secondary
        s.Kind = k
        if s.EndAnimations then s:EndAnimations() end
        s:SetSolidColor(def[1])
        s:SetHoverColor(def[2])
        s:SetTextColor(def[3])
        s.TextCol = def[3]
        s:SetCursor(k == "disabled" and "arrow" or "hand")
    end

    btn.SetLabel = function(s, text)
        s.Label = text
    end

    btn:SetKind(kind or "secondary")

    if btn.SetRoundness then
        btn:SetRoundness(S(6))
    end

    btn.PaintOver = function(s, w, h)
        local text = s.Label
        if isfunction(text) then text = text() end
        text = tostring(text or "")

        local font = h < S(34) and jf(14) or jf(16)
        draw.SimpleText(GUI.Fit(text, font, w - S(12)), font, w / 2, h / 2, s.TextCol or color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    btn.DoClick = function(s)
        if s.Kind == "disabled" then return end
        if onClick then onClick(s) end
    end

    btn.FitWidth = function(s, pad)
        local text = s.Label
        if isfunction(text) then text = text() end
        s:SetWide(GUI.TextW(text, jf(16)) + (pad or S(36)))

        return s
    end

    return btn
end

function GUI.Card(parent, pad)
    local card = vgui.Create("Panel", parent)
    pad = pad or S(12)
    card:DockPadding(pad, pad, pad, pad)
    card.Paint = function(s, w, h)
        GUI.PaintCard(w, h)
    end

    return card
end

function GUI.Section(parent, text, right, first)
    local pnl = vgui.Create("Panel")
    if parent.AddItem and parent.GetCanvas then
        parent:Add(pnl)
    else
        pnl:SetParent(parent)
    end
    pnl:Dock(TOP)
    pnl:SetTall(S(22))
    pnl:DockMargin(0, first and 0 or S(10), 0, S(4))
    pnl.Paint = function(s, w, h)
        GUI.Kick(isfunction(text) and text() or text, S(2), h / 2, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local r = isfunction(right) and right() or right
        if r and r ~= "" then
            draw.SimpleText(tostring(r), jf(14), w - S(2), h / 2, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end

    return pnl
end

function GUI.Scroll(parent)
    local scroll = vgui.Create("XeninUI.ScrollPanel", parent)
    scroll:Dock(FILL)

    return scroll
end

function GUI.Inner(entry)
    return IsValid(entry.textentry) and entry.textentry or entry
end

function GUI.Entry(parent, placeholder, font, onChange, onEnter)
    local entry = vgui.Create("XeninUI.TextEntry", parent)
    entry:SetPlaceholder(placeholder or "")
    entry:SetFont(font or jf(16))
    entry.backColor = XeninUI.Theme.Background
    if entry.SetBackgroundColor then entry:SetBackgroundColor(XeninUI.Theme.Background) end
    if entry.SetRounded then entry:SetRounded(S(6)) end

    if entry.SetTextColor then entry:SetTextColor(C.Body) end

    local inner = GUI.Inner(entry)
    if inner ~= entry and inner.SetTextColor then inner:SetTextColor(C.Body) end

    if onChange then
        inner:SetUpdateOnType(true)
        inner.OnValueChange = function()
            onChange(entry:GetText() or "")
        end
    end

    if onEnter then
        inner.OnEnter = function()
            onEnter(entry:GetText() or "")
        end
    end

    return entry
end

function GUI.Header(parent, title, sub)
    local header = vgui.Create("Panel", parent)
    header:Dock(TOP)
    header:SetTall(S(70))
    header:DockMargin(0, 0, 0, S(10))
    header:DockPadding(S(16), S(17), S(16), S(17))
    header.Title = title
    header.Sub = sub
    header.Paint = function(s, w, h)
        GUI.PaintCard(w, h)

        local left = S(16)
        if IsValid(s.Icon) then
            left = s.Icon:GetX() + s.Icon:GetWide() + S(12)
        end

        local reserve = S(16)
        for _, child in ipairs(s:GetChildren()) do
            if child ~= s.Icon and child:IsVisible() and child:GetDock() == RIGHT then
                reserve = math.max(reserve, w - child:GetX() + S(16))
            end
        end

        local maxW = math.max(S(60), w - left - reserve)
        local t = isfunction(s.Title) and s.Title() or s.Title
        local sb = isfunction(s.Sub) and s.Sub() or s.Sub

        draw.SimpleText(GUI.Fit(t, jf(26), maxW), jf(26), left, S(13), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        if sb and sb ~= "" then
            draw.SimpleText(GUI.Fit(sb, jf(14), maxW), jf(14), left, S(45), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end
    end

    header.AddButton = function(s, label, kind, onClick, wide)
        local btn = GUI.Button(s, label, kind, onClick)
        btn:Dock(RIGHT)
        btn:DockMargin(S(8), 0, 0, 0)
        if wide then
            btn:SetWide(wide)
        else
            btn:FitWidth()
        end

        return btn
    end

    header.AddStat = function(s, label, value, color)
        surface.SetFont(jf(14))
        local _, labelHeight = surface.GetTextSize("Ag")
        surface.SetFont(jf(24))
        local _, valueHeight = surface.GetTextSize("Ag")
        s:SetTall(math.max(s:GetTall(), 2 * S(17) + labelHeight + valueHeight + S(4)))
        local stat = vgui.Create("Panel", s)
        stat:Dock(RIGHT)
        stat:DockMargin(S(16), 0, 0, 0)
        stat.Think = function(p)
            local v = isfunction(value) and value() or value
            local want = math.max(GUI.TextW(string.upper(label), jf(14)), GUI.TextW(v, jf(24))) + S(4)
            if p:GetWide() ~= want then p:SetWide(want) end
        end
        stat.Paint = function(p, w, h)
            local v = isfunction(value) and value() or value
            local col = isfunction(color) and color() or color
            GUI.Kick(label, w - S(2), 0, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
            draw.SimpleText(tostring(v or ""), jf(24), w - S(2), h - S(1), col or C.Text, TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
        end
        stat:Think()

        return stat
    end

    header.SetIcon = function(s, url)
        if not IsValid(s.Icon) then
            s.Icon = GUI.GangIcon(s, url, S(44))
            s.Icon:SetPos(S(13), S(13))
        else
            s.Icon.Inner:SetIconURL(url or "bricks_server/question.png")
        end

        return s.Icon
    end

    return header
end

function GUI.Empty(parent, title, sub, tall)
    local pnl = vgui.Create("Panel")
    if parent.AddItem and parent.GetCanvas then
        parent:Add(pnl)
        pnl:Dock(TOP)
        pnl:SetTall(tall or S(140))
    else
        pnl:SetParent(parent)
        pnl:Dock(tall and TOP or FILL)
        if tall then pnl:SetTall(tall) end
    end
    pnl.Paint = function(s, w, h)
        local t = isfunction(title) and title() or title
        local sb = isfunction(sub) and sub() or sub

        if sb and sb ~= "" then
            draw.SimpleText(t, jf(16), w / 2, h / 2 - S(10), C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(sb, jf(14), w / 2, h / 2 + S(12), C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        else
            draw.SimpleText(t, jf(16), w / 2, h / 2, C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    return pnl
end

function GUI.Avatar(parent, steamID, size, ringCol)
    local holder = vgui.Create("Panel", parent)
    holder:SetSize(size, size)
    holder:SetMouseInputEnabled(false)

    local avatar = vgui.Create("bricks_server_rounded_avatar", holder)
    avatar:Dock(FILL)
    avatar.rounded = S(6)
    avatar:SetMouseInputEnabled(false)

    local ply = player.GetBySteamID(steamID or "")
    if IsValid(ply) then
        avatar:SetPlayer(ply, 64)
    elseif steamID and steamID ~= "" then
        local sid64 = util.SteamIDTo64(steamID)
        if sid64 and sid64 ~= "0" then
            avatar:SetSteamID(sid64, 64)
        end
    end

    holder.SteamID = steamID
    holder.Avatar = avatar
    holder.PaintOver = function(s, w, h)
        if not IsValid(player.GetBySteamID(s.SteamID or "")) then return end

        local dot = math.max(S(8), math.floor(h / 3.8))
        local ring = math.max(2, S(2))
        local dx, dy = w - dot + ring / 2, h - dot + ring / 2
        GUI.Capsule(dx - ring, dy - ring, dot + ring * 2, dot + ring * 2, ringCol or C.Row)
        GUI.Capsule(dx, dy, dot, dot, C.Green)
    end

    return holder
end

local localIcons = {}

function GUI.PaintIcon(mat, x, y, w, h, radius)
    XeninUI:Mask(function()
        XeninUI:DrawRoundedBox(radius, x, y, w, h, color_white)
    end, function()
        surface.SetMaterial(mat)
        surface.SetDrawColor(255, 255, 255, 255)
        surface.DrawTexturedRect(x, y, w, h)
    end)
end

function GUI.GangIcon(parent, url, size)
    local icon = vgui.Create("Panel", parent)
    icon:SetSize(size, size)
    icon:SetMouseInputEnabled(false)
    icon.Inner = icon

    icon.SetIconURL = function(s, path)
        path = isstring(path) and path ~= "" and path or "bricks_server/question.png"
        if s.Path == path then return end

        s.Path = path
        s.Mat = nil
        s.Glyph = not string.StartWith(path, "http")

        if s.Glyph then
            localIcons[path] = localIcons[path] or Material(path, "smooth")
            s.Mat = localIcons[path]
            return
        end

        if not BRICKS_SERVER.Func.CheckGangIconURL(path) then return end

        BRICKS_SERVER.Func.GetImage(path, function(mat)
            if IsValid(s) and s.Path == path then s.Mat = mat end
        end)
    end

    icon.Paint = function(s, w, h)
        local radius = math.max(3, math.floor(w * 0.16))
        local mat = s.Mat

        if not mat or mat:IsError() then
            GUI.PaintWell(0, 0, w, h, radius)
            return
        end

        if s.Glyph then
            GUI.PaintWell(0, 0, w, h, radius)

            local inset = math.Round(w * 0.18)
            surface.SetMaterial(mat)
            surface.SetDrawColor(255, 255, 255, 255)
            surface.DrawTexturedRect(inset, inset, w - inset * 2, h - inset * 2)
            return
        end

        GUI.PaintIcon(mat, 0, 0, w, h, radius)
    end

    icon:SetIconURL(url)

    return icon
end

GUI.MapSpans = GUI.MapSpans or {}

local function MapArrow(x, y, size, yaw, col)
    local rad = math.rad(yaw)
    local base = math.atan2(-math.sin(rad), math.cos(rad))

    local function At(angle, dist)
        local a = base + math.rad(angle)
        return { x = x + math.cos(a) * dist, y = y + math.sin(a) * dist }
    end

    local a, b, c = At(0, size * 1.5), At(140, size), At(-140, size)
    if (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x) < 0 then
        b, c = c, b
    end

    draw.NoTexture()
    surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)
    surface.DrawPoly({ a, b, c })
end

local function MapDisc(x, y, r, col)
    GUI.Capsule(math.floor(x - r), math.floor(y - r), r * 2, r * 2, col)
end

function GUI.MapView(parent, opts)
    opts = opts or {}

    local stage = vgui.Create("Panel", parent)
    stage.Span = GUI.MapSpans[opts.id or "default"] or opts.span or 7000
    stage.Markers = {}

    local minSpan = opts.minSpan or 2500

    local function View(s, w, h, info)
        local worldW = info.maxs.x - info.mins.x
        local worldH = info.maxs.y - info.mins.y
        local maxSpan = math.min(worldW, worldH * w / math.max(h, 1))

        s.Span = math.Clamp(s.Span or 7000, minSpan, math.max(minSpan, maxSpan))

        local halfW = s.Span / 2
        local halfH = s.Span * h / math.max(w, 1) / 2

        local target = opts.focus and opts.focus()
        if not target then
            local ply = LocalPlayer()
            target = IsValid(ply) and ply:GetPos() or Vector((info.mins.x + info.maxs.x) / 2, (info.mins.y + info.maxs.y) / 2, 0)
        end

        if not s.CamX then
            s.CamX, s.CamY = target.x, target.y
        else
            local t = math.min(1, FrameTime() * 6)
            s.CamX = Lerp(t, s.CamX, target.x)
            s.CamY = Lerp(t, s.CamY, target.y)
        end

        local cx = worldW > s.Span and math.Clamp(s.CamX, info.mins.x + halfW, info.maxs.x - halfW) or (info.mins.x + info.maxs.x) / 2
        local cy = worldH > halfH * 2 and math.Clamp(s.CamY, info.mins.y + halfH, info.maxs.y - halfH) or (info.mins.y + info.maxs.y) / 2

        return cx, cy, halfW, halfH
    end

    stage.Paint = function(s, w, h)
        draw.RoundedBox(S(8), 0, 0, w, h, C.Stage)

        local cap = MutinyMap and MutinyMap.Capture
        local info = MutinyMap and MutinyMap.MapInfo and MutinyMap.MapInfo()
        local mat = cap and cap.Ready and cap.Ready(1) and cap.Material and cap.Material(1)

        s.Markers = {}

        if not mat or not istable(info) or not info.mins or not cap.WorldToUV then
            local progress = cap and cap.Progress and cap.Progress(1) or 0
            draw.SimpleText("Map is still loading", jf(15), w / 2, h / 2 - S(10), C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(math.floor(progress * 100) .. "%", jf(13), w / 2, h / 2 + S(12), C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            return
        end

        local cx, cy, halfW, halfH = View(s, w, h, info)
        local u1, v1 = cap.WorldToUV(cx - halfW, cy + halfH)
        local u2, v2 = cap.WorldToUV(cx + halfW, cy - halfH)

        XeninUI:Mask(function()
            XeninUI:DrawRoundedBox(S(8), 0, 0, w, h, color_white)
        end, function()
            surface.SetMaterial(mat)
            surface.SetDrawColor(255, 255, 255, 255)
            surface.DrawTexturedRectUV(0, 0, w, h, u1, v1, u2, v2)
        end)

        local function ToScreen(x, y)
            return (x - (cx - halfW)) / (halfW * 2) * w, ((cy + halfH) - y) / (halfH * 2) * h
        end

        local markers = opts.markers and opts.markers() or {}
        table.sort(markers, function(a, b)
            if (a.selected and true or false) ~= (b.selected and true or false) then return not a.selected end
            return tostring(a.key) < tostring(b.key)
        end)

        local pad = S(8)

        for _, m in ipairs(markers) do
            local p = m.pos
            if not p then continue end

            local sx, sy = ToScreen(p.x, p.y)
            if sx < -pad or sy < -pad or sx > w + pad or sy > h + pad then continue end

            local r = m.selected and S(8) or S(6)
            MapDisc(sx, sy, r + S(2), C.Stage)
            MapDisc(sx, sy, r, m.color or C.Muted)

            if m.label and m.label ~= "" then
                local font = m.selected and jf(15) or jf(13)
                local tw = GUI.TextW(m.label, font)
                local lh = m.selected and S(24) or S(20)
                local lx = math.floor(sx + r + S(6))
                if lx + tw + S(12) > w - S(4) then
                    lx = math.floor(sx - r - S(6) - tw - S(12))
                end
                local ly = math.floor(sy - lh / 2)

                draw.RoundedBox(S(4), lx, ly, tw + S(12), lh, m.selected and XeninUI.Theme.Accent or Color(24, 24, 24, 225))
                draw.SimpleText(m.label, font, lx + S(6), ly + lh / 2, m.selected and C.Text or C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end

            s.Markers[#s.Markers + 1] = { key = m.key, x = sx, y = sy }
        end

        local ply = LocalPlayer()
        if opts.showSelf ~= false and IsValid(ply) then
            local pp = ply:GetPos()
            local px, py = ToScreen(pp.x, pp.y)

            if px >= 0 and py >= 0 and px <= w and py <= h then
                MapArrow(px, py, S(9), ply:EyeAngles().y, C.Stage)
                MapArrow(px, py, S(6), ply:EyeAngles().y, C.Text)
            end
        end
    end

    local function MarkerAt(s)
        local mx, my = s:CursorPos()
        local reach = S(14) * S(14)

        for i = #s.Markers, 1, -1 do
            local m = s.Markers[i]
            local dx, dy = mx - m.x, my - m.y
            if m.key ~= nil and dx * dx + dy * dy <= reach then return m.key end
        end
    end

    stage.Think = function(s)
        s:SetCursor((opts.onPick and MarkerAt(s) ~= nil) and "hand" or "arrow")
    end

    stage.OnMousePressed = function(s, code)
        if code ~= MOUSE_LEFT or not opts.onPick then return end

        local key = MarkerAt(s)
        if key ~= nil then opts.onPick(key) end
    end

    stage.OnMouseWheeled = function(s, delta)
        s.Span = (s.Span or 7000) * (delta > 0 and 0.85 or (1 / 0.85))
        GUI.MapSpans[opts.id or "default"] = s.Span

        return true
    end

    return stage
end

function GUI.Tabs(parent, items, getActive, onPick, height)
    local bar = vgui.Create("Panel", parent)
    bar:Dock(TOP)
    bar:SetTall(height or S(34))
    bar.Buttons = {}

    for _, item in ipairs(items) do
        local btn = vgui.Create("DButton", bar)
        btn:Dock(LEFT)
        btn:DockMargin(0, 0, S(6), 0)
        btn:SetText("")
        btn:SetWide(GUI.TextW(item.label, jf(14)) + S(28))
        btn.Item = item
        btn.Paint = function(s, w, h)
            local active = getActive() == item.id
            local col = active and XeninUI.Theme.Accent or C.Row
            draw.RoundedBox(S(6), 0, 0, w, h, col)

            if not active then
                local a = GUI.Hover(s, s:IsHovered(), 12)
                if a > 0.01 then
                    draw.RoundedBox(S(6), 0, 0, w, h, ColorAlpha(color_white, 8 * a))
                end
            end

            draw.SimpleText(item.label, jf(14), w / 2, h / 2, active and C.Text or C.Body, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        btn.DoClick = function()
            if getActive() == item.id then return end
            surface.PlaySound("UI/buttonclick.wav")
            onPick(item.id)
        end

        bar.Buttons[#bar.Buttons + 1] = btn
    end

    return bar
end

local function PopupShell(title, width, height)
    local popup = vgui.Create("XeninUI.Popup")
    popup:SetAlpha(0)
    popup:AlphaTo(255, 0.15)
    popup:SetSize(ScrW(), ScrH())
    popup:SetBackgroundWidth(width)
    popup:SetBackgroundHeight(height)
    popup:SetTitle(title)
    popup:MakePopup()

    local body = vgui.Create("Panel", popup.background)
    body:SetPos(0, S(44))
    body:SetSize(width, height - S(44))
    body:DockPadding(S(16), S(6), S(16), S(14))

    local function Close()
        if not IsValid(popup) then return end
        popup:AlphaTo(0, 0.15, nil, function()
            if IsValid(popup) then popup:Remove() end
        end)
    end

    popup.KitClose = Close

    return popup, body, Close
end
GUI.PopupShell = PopupShell

local function TextBlock(body, text, maxW)
    local lines = GUI.Wrap(text or "", jf(15), maxW)
    local block = vgui.Create("Panel", body)
    block:Dock(TOP)
    block:SetTall(math.max(1, #lines) * S(20) + S(4))
    block.Paint = function(s, w, h)
        for i, line in ipairs(lines) do
            draw.SimpleText(line, jf(15), S(2), (i - 1) * S(20), C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end
    end

    return block, #lines
end

function GUI.Confirm(title, text, confirmLabel, kind, onConfirm)
    local popW = S(420)
    local lines = GUI.Wrap(text or "", jf(15), popW - S(36))
    local popH = S(44) + S(6) + #lines * S(20) + S(4) + S(16) + S(40) + S(14)

    local popup, body, Close = PopupShell(title, popW, popH)
    TextBlock(body, text, popW - S(36))

    local buttons = vgui.Create("Panel", body)
    buttons:Dock(BOTTOM)
    buttons:SetTall(S(40))

    local cancel = GUI.Button(buttons, "Cancel", "secondary", Close)
    cancel:Dock(LEFT)
    cancel:SetWide(S(130))

    local confirm = GUI.Button(buttons, confirmLabel or "Confirm", kind or "confirm", function(s)
        if s.Sent then return end
        s.Sent = true

        if onConfirm then onConfirm() end
        Close()
    end)
    confirm:Dock(FILL)
    confirm:DockMargin(S(8), 0, 0, 0)

    return popup
end

function GUI.Prompt(title, text, opts, onConfirm)
    opts = opts or {}
    local popW = S(420)
    local lines = GUI.Wrap(text or "", jf(15), popW - S(36))
    local popH = S(44) + S(6) + #lines * S(20) + S(4) + S(10) + S(42) + S(16) + S(40) + S(14)

    local popup, body, Close = PopupShell(title, popW, popH)
    TextBlock(body, text, popW - S(36))

    local entry = GUI.Entry(body, opts.placeholder or "", jf(16))
    entry:Dock(TOP)
    entry:DockMargin(0, S(10), 0, 0)
    entry:SetTall(S(42))
    if opts.numeric and GUI.Inner(entry).SetNumeric then GUI.Inner(entry):SetNumeric(true) end
    if opts.value then entry:SetText(tostring(opts.value)) end

    local buttons = vgui.Create("Panel", body)
    buttons:Dock(BOTTOM)
    buttons:SetTall(S(40))

    local cancel = GUI.Button(buttons, "Cancel", "secondary", Close)
    cancel:Dock(LEFT)
    cancel:SetWide(S(130))

    local function Submit(s)
        if IsValid(s) and s.Sent then return end

        local value = string.Trim(entry:GetText() or "")
        if opts.validate then
            local ok = opts.validate(value)
            if not ok then return end
        end

        if IsValid(s) then s.Sent = true end
        if onConfirm then onConfirm(value) end
        Close()
    end

    local confirm = GUI.Button(buttons, opts.confirm or "Confirm", opts.kind or "confirm", Submit)
    confirm:Dock(FILL)
    confirm:DockMargin(S(8), 0, 0, 0)

    if opts.validate then
        confirm.Think = function(s)
            local ok, reason = opts.validate(string.Trim(entry:GetText() or ""))
            local want = ok and (opts.kind or "confirm") or "disabled"
            if s.Kind ~= want then s:SetKind(want) end

            local label = ok and (opts.confirm or "Confirm") or (reason or opts.confirm or "Confirm")
            if s.Label ~= label then s.Label = label end
        end
    end

    GUI.Inner(entry).OnEnter = function()
        if confirm.Kind == "disabled" then return end
        Submit(confirm)
    end

    timer.Simple(0, function()
        if IsValid(entry) then GUI.Inner(entry):RequestFocus() end
    end)

    return popup, entry
end

function GUI.PickPlayer(title, text, list, confirmLabel, onPick)
    local popW, popH = S(460), math.min(S(560), ScrH() - S(80))
    local popup, body, Close = PopupShell(title, popW, popH)

    if text and text ~= "" then
        TextBlock(body, text, popW - S(36))
    end

    local Build

    local search = GUI.Entry(body, "Search players...", jf(15), function()
        if Build then Build() end
    end)
    search:Dock(TOP)
    search:DockMargin(0, S(6), 0, S(8))
    search:SetTall(S(38))

    local buttons = vgui.Create("Panel", body)
    buttons:Dock(BOTTOM)
    buttons:SetTall(S(40))
    buttons:DockMargin(0, S(10), 0, 0)

    local listPanel = vgui.Create("XeninUI.ScrollPanel", body)
    listPanel:Dock(FILL)

    local selected

    local cancel = GUI.Button(buttons, "Cancel", "secondary", Close)
    cancel:Dock(LEFT)
    cancel:SetWide(S(130))

    local confirm = GUI.Button(buttons, confirmLabel or "Confirm", "disabled", function(s)
        if not selected or s.Sent then return end
        s.Sent = true

        if onPick then onPick(selected.steamID, selected) end
        Close()
    end)
    confirm:Dock(FILL)
    confirm:DockMargin(S(8), 0, 0, 0)
    confirm.Think = function(s)
        local want = selected and "confirm" or "disabled"
        if s.Kind ~= want then s:SetKind(want) end
        local label = selected and ((confirmLabel or "Confirm") .. " " .. selected.name) or "Pick a player"
        if s.Label ~= label then s.Label = label end
    end

    Build = function()
        listPanel:Clear()

        local filter = string.lower(string.Trim(search:GetText() or ""))
        local count = 0

        for _, entry in ipairs(list) do
            if filter ~= "" and not string.find(string.lower(entry.name or ""), filter, 1, true) then continue end
            count = count + 1

            local row = vgui.Create("DButton")
            listPanel:Add(row)
            row:Dock(TOP)
            row:DockMargin(0, 0, S(6), S(6))
            row:SetTall(S(48))
            row:SetText("")

            local av = GUI.Avatar(row, entry.steamID, S(34), C.Row)
            av:SetPos(S(7), S(7))

            row.Paint = function(s, w, h)
                local sel = selected == entry
                GUI.PaintRow(s, w, h, sel)
                draw.SimpleText(GUI.Fit(entry.name, jf(16), w - S(60) - S(90)), jf(16), S(52), h / 2, sel and C.Text or C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

                if entry.note then
                    draw.SimpleText(entry.note, jf(13), w - S(12), h / 2, entry.noteCol or C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
                end
            end
            row.DoClick = function()
                selected = entry
            end
            row.DoDoubleClick = function()
                selected = entry
                confirm:DoClick()
            end
        end

        if count == 0 then
            GUI.Empty(listPanel, #list == 0 and "Nobody to pick" or "No players match", nil, S(120))
        end
    end

    Build()

    return popup
end

function GUI.Menu(options)
    local x, y = input.GetCursorPos()
    local dropdown = XeninUI:DropdownPopup(x, y)

    for _, opt in ipairs(options) do
        dropdown:AddChoice(opt[1], opt[2], color_white, opt[3] or XeninUI.Theme.Accent)
    end

    return dropdown
end

function GUI.Page(page)
    page:Clear()
    page:DockPadding(S(16), S(16), S(16), S(16))
    page.Paint = function() end
end

function GUI.CanManage(gang, steamID, permission)
    local ply = LocalPlayer()
    if not gang or not IsValid(ply) or not gang.Members or not gang.Members[steamID] then return false end
    if steamID == ply:SteamID() then return gang.Owner == steamID and permission == "ChangePlayerRoles" end
    if gang.Owner == steamID then return false end

    return ply:GangHasPermission(permission) and ply:GangCanTargetMember(steamID) and true or false
end

function GUI.ChangeRankMenu(gang, steamID)
    local member = gang and gang.Members and gang.Members[steamID]
    if not member then return end

    local x, y = input.GetCursorPos()
    local ranks = XeninUI:DropdownPopup(x, y)

    for roleID, role in pairs(gang.Roles or {}) do
        ranks:AddChoice(role[1] or ("Rank " .. roleID), function()
            if member[2] == roleID then
                notification.AddLegacy(BRICKS_SERVER.Func.L("gangPlayerAlreadyRank"), 1, 3)
                return
            end

            net.Start("BRS.Net.GangSetRank")
                net.WriteString(steamID)
                net.WriteUInt(roleID, 16)
            net.SendToServer()
        end, color_white, role[2] or XeninUI.Theme.Accent)
    end

    return ranks
end

function GUI.KickMember(gang, steamID)
    local name = GUI.MemberName(gang, steamID)

    GUI.Confirm("Kick member", "Kick " .. name .. " from " .. ((gang and gang.Name) or "the gang") .. "?", "Kick", "danger", function()
        net.Start("BRS.Net.GangKick")
            net.WriteString(steamID)
        net.SendToServer()
    end)
end

function GUI.MemberActions(gang, steamID)
    local ply = LocalPlayer()
    if not gang or not IsValid(ply) then return end

    local member = gang.Members and gang.Members[steamID]
    if not member then return end

    local options = {}

    options[#options + 1] = { "View Steam profile", function()
        gui.OpenURL("https://steamcommunity.com/profiles/" .. util.SteamIDTo64(steamID))
    end, C.Green }

    if GUI.CanManage(gang, steamID, "ChangePlayerRoles") then
        options[#options + 1] = { "Change rank", function()
            GUI.ChangeRankMenu(gang, steamID)
        end, XeninUI.Theme.Accent }
    end

    if GUI.CanManage(gang, steamID, "KickPlayers") then
        options[#options + 1] = { "Kick from gang", function()
            GUI.KickMember(gang, steamID)
        end, C.Red }
    end

    GUI.Menu(options)
end

function GUI.DepositMoney(gang)
    gang = gang or GUI.Gang()
    if not gang then return end

    local minimum = BRICKS_SERVER.CONFIG.GANGS["Minimum Deposit"] or 1000

    GUI.Prompt("Deposit money", "How much do you want to put into " .. (gang.Name or "the gang") .. "? The minimum is " .. GUI.Money(minimum) .. ".", {
        placeholder = "Amount",
        numeric = true,
        confirm = "Deposit",
        validate = function(value)
            local n = tonumber(value)
            if not n then return false, "Enter an amount" end
            if n < minimum then return false, "Minimum " .. GUI.Money(minimum) end

            local wallet = LocalPlayer():getDarkRPVar("money") or 0
            if n > wallet then return false, GUI.Money(n - wallet) .. " short" end

            return true
        end,
    }, function(value)
        net.Start("BRS.Net.GangDepositMoney")
            net.WriteDouble(tonumber(value) or 0)
        net.SendToServer()
    end)
end

function GUI.WithdrawMoney(gang)
    gang = gang or GUI.Gang()
    if not gang then return end

    local minimum = BRICKS_SERVER.CONFIG.GANGS["Minimum Withdraw"] or 1000

    GUI.Prompt("Withdraw money", "How much do you want to take out of " .. (gang.Name or "the gang") .. "? The minimum is " .. GUI.Money(minimum) .. ".", {
        placeholder = "Amount",
        numeric = true,
        confirm = "Withdraw",
        validate = function(value)
            local n = tonumber(value)
            if not n then return false, "Enter an amount" end
            if n < minimum then return false, "Minimum " .. GUI.Money(minimum) end

            local current = GUI.Gang()
            if n > ((current and current.Money) or 0) then return false, "Not enough in the bank" end

            return true
        end,
    }, function(value)
        net.Start("BRS.Net.GangWithdrawMoney")
            net.WriteDouble(tonumber(value) or 0)
        net.SendToServer()
    end)
end

function GUI.InvitePlayer(gang)
    gang = gang or GUI.Gang()
    if not gang then return end

    local list = {}
    for _, ply in ipairs(player.GetHumans()) do
        if ply == LocalPlayer() then continue end
        if gang.Members and gang.Members[ply:SteamID()] then continue end

        local hasGang = ply:GetGangID() > 0
        list[#list + 1] = { name = ply:Nick(), steamID = ply:SteamID(), note = hasGang and "In a gang" or nil, noteCol = C.Faint, inGang = hasGang }
    end

    table.sort(list, function(a, b)
        if a.inGang ~= b.inGang then return not a.inGang end

        return string.lower(a.name) < string.lower(b.name)
    end)

    GUI.PickPlayer("Invite a player", "Pick who to invite. They get the invite in their gang inbox.", list, "Invite", function(steamID)
        net.Start("BRS.Net.GangInvite")
            net.WriteString(steamID)
        net.SendToServer()
    end)
end

function GUI.TransferOwnership(gang)
    gang = gang or GUI.Gang()
    if not gang then return end

    local list = {}
    for steamID, member in pairs(gang.Members or {}) do
        if steamID == gang.Owner then continue end

        local online = IsValid(player.GetBySteamID(steamID))
        list[#list + 1] = { name = GUI.MemberName(gang, steamID), steamID = steamID, note = online and "Online" or nil, noteCol = C.Green, online = online }
    end

    table.sort(list, function(a, b)
        if a.online ~= b.online then return a.online end

        return string.lower(a.name) < string.lower(b.name)
    end)

    GUI.PickPlayer("Transfer ownership", "The new owner gets full control of " .. (gang.Name or "the gang") .. ". You stay on as a member.", list, "Transfer to", function(steamID)
        local name = GUI.MemberName(gang, steamID)
        GUI.Confirm("Transfer ownership", "Hand " .. (gang.Name or "the gang") .. " over to " .. name .. "? You cannot undo this yourself.", "Transfer", "danger", function()
            net.Start("BRS.Net.GangTransfer")
                net.WriteString(steamID)
            net.SendToServer()
        end)
    end)
end

function GUI.DisbandGang(gang)
    gang = gang or GUI.Gang()
    if not gang then return end

    local needed = string.upper(gang.Name or "")

    GUI.Prompt("Disband gang", "This deletes the gang, its bank and its storage for good. Type " .. needed .. " to confirm.", {
        placeholder = needed,
        confirm = "Disband",
        kind = "danger",
        validate = function(value)
            if value ~= needed then return false, "Type the name to confirm" end

            return true
        end,
    }, function()
        net.Start("BRS.Net.GangDisband")
        net.SendToServer()
    end)
end

function GUI.LeaveGang(gang)
    gang = gang or GUI.Gang()
    if not gang then return end

    GUI.Confirm("Leave gang", "Leave " .. (gang.Name or "the gang") .. "? You will need a new invite or join code to get back in.", "Leave", "danger", function()
        net.Start("BRS.Net.GangLeave")
        net.SendToServer()
    end)
end

