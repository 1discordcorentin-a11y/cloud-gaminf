-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/gamemaker/cl_panel.lua
MGM = MGM or {}
MGM.Kit = MGM.Kit or {}
MGM.PanelData = MGM.PanelData or nil

local K = MGM.Kit
K.Version = 20260930

hook.Remove("InitPostEntity", "MGM.UI.Sync")

function K.S(v)
    return math.Round(v * (ScrH() / 1080))
end
local S = K.S

local fonts = {}

function K.Font(n)
    local size = math.Clamp(math.Round(n * (ScrH() / 1080)), 12, 100)

    if not fonts[size] then
        fonts[size] = true
        XeninUI:CreateFont("JobCreator:" .. size, size)
    end

    return "JobCreator:" .. size
end
local jf = K.Font

K.C = {
    Text = Color(255, 255, 255),
    Body = Color(220, 220, 220),
    Second = Color(180, 180, 180),
    Muted = Color(150, 150, 150),
    Faint = Color(105, 105, 105),
    Red = Color(230, 58, 64),
    Green = Color(46, 204, 113),
    Gold = Color(255, 195, 0),
    Row = Color(49, 49, 49),
    RowSel = Color(56, 56, 56),
    Raised = Color(60, 60, 60),
    Ink = Color(21, 21, 21),
    Accent = Color(158, 53, 210),
    AccentHover = Color(172, 72, 222),
}
local C = K.C

K.Kinds = {
    confirm = { Color(46, 204, 113), Color(60, 220, 128), Color(21, 21, 21) },
    danger = { Color(230, 58, 64), Color(242, 78, 84), Color(255, 255, 255) },
    secondary = { Color(49, 49, 49), Color(56, 56, 56), Color(220, 220, 220) },
    raised = { Color(60, 60, 60), Color(68, 68, 68), Color(220, 220, 220) },
    accent = { Color(158, 53, 210), Color(172, 72, 222), Color(255, 255, 255) },
    disabled = { Color(30, 30, 30), Color(30, 30, 30), Color(105, 105, 105) },
}

local function cleanMode(mode)
    return mode == "ffa" and "ffa" or "teams"
end

MGM.UIState = MGM.UIState or {
    tab = cookie.GetString("mgm_ui_tab", "Event"),
    mode = cleanMode(cookie.GetString("mgm_ui_mode", "teams")),
    title = "", scope = "all", player = nil, search = "", addSearch = "",
    weapon = "", hp = "", armor = "", ammo = "", scale = "", model = "",
    kitTeam = "both", rosterOpen = 1,
}

function K.Mode()
    local st = MGM.UIState
    st.mode = cleanMode(st.mode)
    return st.mode
end

function K.SetMode(mode)
    mode = cleanMode(mode)
    if MGM.UIState.mode == mode then return end
    MGM.UIState.mode = mode
    cookie.Set("mgm_ui_mode", mode)
    hook.Run("MGM.ModeChanged", mode)
end

function K.SetTab(name)
    if not isstring(name) or MGM.UIState.tab == name then return end
    MGM.UIState.tab = name
    cookie.Set("mgm_ui_tab", name)
end

function K.Event()
    return MGM.PanelData and MGM.PanelData.event or nil
end

function K.Limits()
    local data = MGM.PanelData
    return data and istable(data.limits) and data.limits or nil
end

function K.TeamColor(key)
    local cols = MGM.Config and MGM.Config.TeamColors
    return cols and cols[key] or C.Accent
end

function K.TextW(text, font)
    surface.SetFont(font)
    local w, h = surface.GetTextSize(tostring(text or ""))

    return w, h
end

local lineHeights = {}

function K.LineH(font)
    local h = lineHeights[font]
    if not h then
        surface.SetFont(font)
        local _, th = surface.GetTextSize("Ag")
        h = th
        lineHeights[font] = h
    end

    return h
end

local fitCache, fitCount = {}, 0

function K.Fit(text, font, maxWidth)
    text = tostring(text or "")
    maxWidth = math.floor(maxWidth or 0)

    local key = font .. "\1" .. maxWidth .. "\1" .. text
    local hit = fitCache[key]
    if hit then return hit end

    surface.SetFont(font)
    local out = text

    if surface.GetTextSize(text) > maxWidth then
        local n = #text
        local trimmed = string.sub(text, 1, 1)

        while n > 1 do
            n = n - 1
            local nextByte = string.byte(text, n + 1)
            if not nextByte or nextByte < 128 or nextByte > 191 then
                trimmed = string.sub(text, 1, n)
                if surface.GetTextSize(trimmed .. "...") <= maxWidth then break end
            end
        end

        out = trimmed .. "..."
    end

    if fitCount >= 4096 then
        fitCache, fitCount = {}, 0
    end
    fitCache[key] = out
    fitCount = fitCount + 1

    return out
end

function K.Wrap(text, font, maxWidth)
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

function K.Num(text, font, x, y, col, ax, ay)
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

function K.Hover(pnl, on, speed)
    pnl.HoverAmt = Lerp(math.min(1, FrameTime() * (speed or 12)), pnl.HoverAmt or 0, on and 1 or 0)

    return pnl.HoverAmt
end

function K.PaintRow(pnl, w, h, selected, hoverable)
    draw.RoundedBox(S(6), 0, 0, w, h, selected and C.RowSel or C.Row)

    if hoverable == false or selected then return end

    local a = K.Hover(pnl, pnl:IsHovered() or pnl:IsChildHovered(), 12)
    if a > 0.01 then
        draw.RoundedBox(S(6), 0, 0, w, h, ColorAlpha(color_white, 8 * a))
    end
end

function K.TagW(text)
    return K.TextW(text, jf(13)) + S(16)
end

function K.Tag(x, y, text, col, filled, height)
    local font = jf(13)
    height = height or math.max(S(20), K.LineH(font) + 2)
    local w = K.TagW(text)

    if filled then
        draw.RoundedBox(math.floor(height / 2), x, y, w, height, col)
        draw.SimpleText(text, font, x + w / 2, y + height / 2, C.Text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    else
        draw.RoundedBox(math.floor(height / 2), x, y, w, height, XeninUI.Theme.Background)
        draw.SimpleText(text, font, x + w / 2, y + height / 2, col or C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    return w
end

function K.Button(parent, label, kind, onClick)
    local btn = vgui.Create("XeninUI.ButtonV2", parent)
    btn:SetText("")
    btn.Label = label

    btn.SetKind = function(s, k)
        local def = K.Kinds[k] or K.Kinds.secondary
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
    btn:SetRoundness(S(6))

    btn.PaintOver = function(s, w, h)
        local text = s.Label
        if isfunction(text) then text = text() end
        text = tostring(text or "")

        local font = h < S(34) and jf(14) or jf(16)
        local col = (s.Kind ~= "disabled" and s.LabelColor) or s.TextCol or color_white
        draw.SimpleText(K.Fit(text, font, w - S(12)), font, w / 2, h / 2, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    btn.DoClick = function(s)
        if s.Kind == "disabled" then return end
        if onClick then onClick(s) end
    end

    btn.Hold = function(s, seconds)
        if s.Kind ~= "disabled" then s.HoldKind = s.Kind end
        s.HoldUntil = CurTime() + (seconds or 1.5)
        s:SetKind("disabled")
    end

    btn.Think = function(s)
        if s.HoldUntil and s.HoldUntil <= CurTime() then
            s.HoldUntil = nil
            s:SetKind(s.HoldKind or "secondary")
        end
    end

    btn.FitWidth = function(s, pad)
        local text = s.Label
        if isfunction(text) then text = text() end
        s:SetWide(K.TextW(text, jf(16)) + (pad or S(36)))

        return s
    end

    return btn
end

function K.Card(parent, pad)
    local card = vgui.Create("Panel", parent)
    pad = pad or S(12)
    card:DockPadding(pad, pad, pad, pad)
    card.Paint = function(s, w, h)
        draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
    end

    return card
end

function K.Section(parent, text, right, first, color)
    local pnl = vgui.Create("Panel", parent)
    pnl:Dock(TOP)
    pnl:SetTall(S(22))
    pnl:DockMargin(0, first and 0 or S(10), 0, S(4))
    pnl.Paint = function(s, w, h)
        local t = isfunction(text) and text() or text
        t = string.upper(tostring(t or ""))
        draw.SimpleText(t, jf(14), S(2), h / 2, color or C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local r = isfunction(right) and right() or right
        if r ~= nil and r ~= "" then
            local room = w - K.TextW(t, jf(14)) - S(16)
            draw.SimpleText(K.Fit(r, jf(14), room), jf(14), w - S(2), h / 2, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end

    return pnl
end

function K.Tabs(parent, items, getActive, onPick, height)
    local bar = vgui.Create("Panel", parent)
    bar:Dock(TOP)
    bar:SetTall(height or S(32))
    bar.Buttons = {}

    local gap = S(6)
    local total = 0

    for i, item in ipairs(items) do
        local bw = item.wide or (K.TextW(item.label, jf(14)) + S(28))
        local margin = i < #items and gap or 0

        local btn = vgui.Create("DButton", bar)
        btn:Dock(LEFT)
        btn:DockMargin(0, 0, margin, 0)
        btn:SetWide(bw)
        btn:SetText("")
        btn.Item = item
        btn.Paint = function(s, w, h)
            local active = getActive() == item.id
            draw.RoundedBox(S(6), 0, 0, w, h, active and (item.color or C.Accent) or C.Row)

            if not active then
                local a = K.Hover(s, s:IsHovered(), 12)
                if a > 0.01 then
                    draw.RoundedBox(S(6), 0, 0, w, h, ColorAlpha(color_white, 8 * a))
                end
            end

            draw.SimpleText(K.Fit(item.label, jf(14), w - S(8)), jf(14), w / 2, h / 2, active and C.Text or C.Body, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        btn.DoClick = function()
            if getActive() == item.id then return end
            surface.PlaySound("UI/buttonclick.wav")
            onPick(item.id)
        end

        bar.Buttons[#bar.Buttons + 1] = btn
        total = total + bw + margin
    end

    bar.ContentWide = total

    return bar
end

function K.Inner(entry)
    return IsValid(entry.textentry) and entry.textentry or entry
end

function K.Entry(parent, placeholder, opts)
    opts = opts or {}

    local entry = vgui.Create("XeninUI.TextEntry", parent)
    entry:SetPlaceholder(placeholder or "")
    entry:SetFont(opts.font or jf(15))
    entry:SetBackgroundColor(XeninUI.Theme.Background)
    entry:SetRounded(S(6))
    entry:SetTextColor(C.Body)

    local inner = K.Inner(entry)
    inner:DockMargin(S(10), 0, S(10), 0)
    inner.Paint = function(pnl, w, h)
        local col = entry:GetTextColor()
        pnl:DrawTextEntryText(col, C.Accent, col)

        if #pnl:GetText() == 0 then
            local font = pnl:GetFont()
            draw.SimpleText(K.Fit(entry:GetPlaceholder() or "", font, w - S(6)), font, 3, h / 2, entry:GetPlaceholderColor(), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    if opts.numeric then inner:SetNumeric(true) end

    if opts.value ~= nil and tostring(opts.value) ~= "" then
        entry:SetText(tostring(opts.value))
    end

    if opts.maxLen then
        inner.AllowInput = function(s, ch)
            if opts.numeric and s:CheckNumeric(ch) then return true end
            if #(s:GetText() or "") >= opts.maxLen then return true end
        end
    end

    inner:SetUpdateOnType(true)
    inner.OnValueChange = function()
        if opts.onChange then opts.onChange(entry:GetText() or "") end
    end
    inner.OnEnter = function()
        if opts.onEnter then opts.onEnter(entry:GetText() or "") end
    end

    return entry
end

function K.Focused(entry)
    return IsValid(entry) and K.Inner(entry):HasFocus() or false
end

function K.SyncEntry(entry, value)
    if not IsValid(entry) or K.Focused(entry) then return end
    value = tostring(value or "")
    if entry:GetText() ~= value then entry:SetText(value) end
end

function K.Header(parent, title, sub)
    local header = vgui.Create("Panel", parent)
    header:Dock(TOP)
    header:SetTall(S(70))
    header:DockMargin(0, 0, 0, S(10))
    header:DockPadding(S(16), S(17), S(16), S(17))
    header.Title = title
    header.Sub = sub
    header.Paint = function(s, w, h)
        draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)

        local reserve = S(16)
        for _, child in ipairs(s:GetChildren()) do
            if child:IsVisible() and child:GetDock() == RIGHT then
                reserve = math.max(reserve, w - child:GetX() + S(16))
            end
        end

        local maxW = math.max(S(60), w - S(16) - reserve)
        local t = isfunction(s.Title) and s.Title() or s.Title
        local sb = isfunction(s.Sub) and s.Sub() or s.Sub

        draw.SimpleText(K.Fit(t, jf(26), maxW), jf(26), S(16), S(13), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        if sb and sb ~= "" then
            draw.SimpleText(K.Fit(sb, jf(14), maxW), jf(14), S(16), S(45), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end
    end

    header.AddButton = function(s, label, kind, onClick, wide)
        local btn = K.Button(s, label, kind, onClick)
        btn:Dock(RIGHT)
        btn:DockMargin(S(8), 0, 0, 0)
        if wide then
            btn:SetWide(wide)
        else
            btn:FitWidth(S(28))
        end

        return btn
    end

    header.AddStat = function(s, label, value, color)
        local stat = vgui.Create("Panel", s)
        stat:Dock(RIGHT)
        stat:DockMargin(S(16), 0, 0, 0)
        stat.Think = function(p)
            local v = isfunction(value) and value() or value
            local want = math.max(K.TextW(string.upper(label), jf(14)), K.TextW(v, jf(24)))
            if p:GetWide() ~= want then p:SetWide(want) end
        end
        stat.Paint = function(p, w, h)
            local v = isfunction(value) and value() or value
            local col = isfunction(color) and color() or color
            draw.SimpleText(string.upper(label), jf(14), w, -S(2), C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
            K.Num(tostring(v or ""), jf(24), w, h - S(1), col or C.Text, TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
        end
        stat:Think()

        return stat
    end

    return header
end

function K.Empty(parent, title, sub, tall)
    local pnl = vgui.Create("Panel", parent)
    if parent.GetCanvas then
        pnl:Dock(TOP)
        pnl:SetTall(tall or S(140))
    else
        pnl:Dock(tall and TOP or FILL)
        if tall then pnl:SetTall(tall) end
    end
    pnl.Paint = function(s, w, h)
        local t = isfunction(title) and title() or title
        local sb = isfunction(sub) and sub() or sub

        if sb and sb ~= "" then
            draw.SimpleText(K.Fit(t, jf(16), w - S(16)), jf(16), w / 2, h / 2 - S(10), C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(K.Fit(sb, jf(14), w - S(16)), jf(14), w / 2, h / 2 + S(12), C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        else
            draw.SimpleText(K.Fit(t, jf(16), w - S(16)), jf(16), w / 2, h / 2, C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    return pnl
end

function K.Wipe(pnl)
    for _, child in ipairs(pnl:GetChildren()) do
        child:SetVisible(false)
        child:Remove()
    end
end

function K.Refill(scroll, build)
    local vbar = scroll:GetVBar()
    local y = IsValid(vbar) and vbar:GetScroll() or 0
    local canvas = scroll:GetCanvas()

    K.Wipe(canvas)
    build(scroll)

    canvas:InvalidateLayout(true)
    for _, child in ipairs(canvas:GetChildren()) do
        if child:IsVisible() then child:InvalidateLayout(true) end
    end
    canvas:InvalidateLayout(true)
    scroll:InvalidateLayout(true)

    if IsValid(vbar) then vbar:SetScroll(y) end
end

local POPUP_TOP = 40

function K.Popup(title, width, height)
    local popup = vgui.Create("XeninUI.Popup")
    popup:SetAlpha(0)
    popup:AlphaTo(255, 0.15)
    popup:SetSize(ScrW(), ScrH())
    popup:SetBackgroundWidth(width)
    popup:SetBackgroundHeight(height)
    popup:SetTitle(title)
    popup:MakePopup()
    popup.Owner = MGM.Frame

    local body = vgui.Create("Panel", popup.background)
    body:SetPos(0, POPUP_TOP)
    body:SetSize(width, height - POPUP_TOP)
    body:DockPadding(S(16), S(10), S(16), S(14))

    local function Close()
        if not IsValid(popup) or popup.Closing then return end
        popup.Closing = true
        popup:AlphaTo(0, 0.15, 0, function()
            if IsValid(popup) then popup:Remove() end
        end)
    end

    popup.Think = function(s)
        if s.Owner ~= nil and not IsValid(s.Owner) then
            s:Remove()
            return
        end
        if gui.IsGameUIVisible() then
            gui.HideGameUI()
            s:Remove()
        end
    end

    popup.KitClose = Close

    return popup, body, Close
end

function K.Confirm(title, text, confirmLabel, kind, onConfirm)
    local popW = S(420)
    local font = jf(15)
    local lineH = math.max(S(20), K.LineH(font) + 2)
    local lines = K.Wrap(text or "", font, popW - S(36))
    local popH = POPUP_TOP + S(10) + #lines * lineH + S(16) + S(40) + S(14)

    local popup, body, Close = K.Popup(title, popW, popH)

    local block = vgui.Create("Panel", body)
    block:Dock(TOP)
    block:SetTall(math.max(1, #lines) * lineH)
    block.Paint = function(s, w, h)
        for i, line in ipairs(lines) do
            draw.SimpleText(line, font, S(2), (i - 1) * lineH, C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end
    end

    local buttons = vgui.Create("Panel", body)
    buttons:Dock(BOTTOM)
    buttons:SetTall(S(40))

    local cancel = K.Button(buttons, "Cancel", "secondary", Close)
    cancel:Dock(LEFT)
    cancel:SetWide(S(130))

    local confirm = K.Button(buttons, confirmLabel or "Confirm", kind or "confirm", function(s)
        if s.Sent then return end
        s.Sent = true

        if onConfirm then onConfirm() end
        Close()
    end)
    confirm:Dock(FILL)
    confirm:DockMargin(S(8), 0, 0, 0)

    return popup
end

function K.Menu(options)
    local x, y = input.GetCursorPos()
    local dropdown = XeninUI:DropdownPopup(x, y)
    dropdown:SetBackgroundColor(XeninUI.Theme.Navbar)
    dropdown:SetTextColor(C.Body)
    dropdown:SetAccentColor(C.RowSel)

    for _, opt in ipairs(options) do
        dropdown:AddChoice(opt[1], opt[2], opt[3] or C.Body, C.RowSel)
    end

    return dropdown
end

function MGM.SendAction(action, writer)
    net.Start("MGM.Action")
    net.WriteUInt(action, 8)
    if writer then writer() end
    net.SendToServer()
end

function MGM.ActionOnPlayer(action, entIndex, teamKey)
    MGM.SendAction(action, function()
        net.WriteEntity(Entity(entIndex or 0))
        if teamKey ~= nil then
            net.WriteUInt(MGM.TeamEnumIndex[teamKey] or 0, 2)
        end
    end)
end

function MGM.SendOp(op, scope, entIndex, extra)
    MGM.SendAction(MGM.Actions.OP, function()
        net.WriteUInt(MGM.OpIndex[op] or 0, 4)
        net.WriteUInt(MGM.ScopeIndex[scope] or 0, 3)
        if scope == "player" then
            net.WriteEntity(Entity(entIndex or 0))
        end
        if MGM.OpTakesArg[op] then
            net.WriteString(string.sub(tostring(extra or ""), 1, 128))
        end
    end)
end

function MGM.SendSetting(key, value)
    local idx = MGM.Config.SettingIndex[key]
    local def = MGM.SettingDef(key)
    if not idx or not def then return end
    local raw
    if def.type == "bool" then
        raw = value and 1 or 0
    else
        raw = math.Clamp(math.floor(tonumber(value) or def.default), def.min, def.max)
    end
    MGM.SendAction(MGM.Actions.SETTING, function()
        net.WriteUInt(idx, 4)
        net.WriteUInt(raw, 16)
    end)
end

function MGM.GetSetting(key)
    local settings = MGM.PanelData and MGM.PanelData.settings
    local v = settings and settings[key]
    if v == nil then
        local def = MGM.SettingDef(key)
        return def and def.default
    end
    return v
end

function MGM.ClearSpawns(setKey)
    local index = 0
    if setKey ~= nil then
        index = MGM.SpawnSetIndex[setKey]
        if not index then return end
    end
    MGM.SendAction(MGM.Actions.SPAWNDELETE, function()
        net.WriteUInt(index, 3)
        net.WriteUInt(0, 8)
    end)
end

function MGM.AddKit(teamKey, class)
    local index = teamKey == "both" and 0 or MGM.TeamEnumIndex[teamKey]
    if not index then return end
    class = string.sub(string.lower(string.Trim(tostring(class or ""))), 1, 48)
    if class == "" then return end
    MGM.SendAction(MGM.Actions.LOADOUTADD, function()
        net.WriteUInt(index, 2)
        net.WriteString(class)
    end)
end

function MGM.OpenPanel()
    if IsValid(MGM.Frame) then
        MGM.Frame:Remove()
    end
    MGM.Frame = vgui.Create("MGM.Frame")
end

net.Receive("MGM.Panel", function()
    local openPanel = net.ReadBool()
    local len = net.ReadUInt(32)
    if len <= 0 or len > 2097152 then return end
    local raw = util.Decompress(net.ReadData(len))
    if not raw then return end
    local data = util.JSONToTable(raw)
    if not istable(data) then return end
    MGM.PanelData = data
    hook.Run("MGM.PanelUpdated")
    if openPanel then
        MGM.OpenPanel()
    end
end)

concommand.Add("mutiny_gamemaker_refresh", function()
    MGM.SendAction(MGM.Actions.REQUESTSTATE)
end)

