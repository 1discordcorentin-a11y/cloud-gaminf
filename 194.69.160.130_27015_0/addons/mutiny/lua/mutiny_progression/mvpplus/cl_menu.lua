-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/mvpplus/cl_menu.lua
MVPPlus = MVPPlus or {}
MVPPlus.PlayerData = MVPPlus.PlayerData or {}

if IsValid(MVPPlus.MenuFrame) then MVPPlus.MenuFrame:Remove() end

XeninUI:CreateFont("MVPPlus.Body", 15)
XeninUI:CreateFont("MVPPlus.Btn", 15)

local UI = MutinyUI
local S, jf, Hover, Fit, Button = UI.S, UI.Font, UI.Hover, UI.Fit, UI.Button

local C = {
    Text = Color(255, 255, 255),
    Body = Color(220, 220, 220),
    Muted = Color(150, 150, 150),
    Faint = Color(105, 105, 105),
    Red = Color(230, 58, 64),
    Green = Color(46, 204, 113),
    Row = Color(49, 49, 49),
    Raised = Color(60, 60, 60),
    Stage = Color(24, 24, 24),
    Ink = Color(21, 21, 21),
    Accent = Color(158, 53, 210),
    SBRow = Color(30, 30, 30),
    SBShadow = Color(0, 0, 0, 100),
    Stamp = Color(164, 164, 164),
    Floor1 = Color(0, 0, 0, 70),
    Floor2 = Color(0, 0, 0, 90),
}

local KINDS = {
    confirm = { Color(46, 204, 113), Color(60, 220, 128), Color(21, 21, 21) },
    secondary = { Color(49, 49, 49), Color(56, 56, 56), Color(220, 220, 220) },
    disabled = { Color(30, 30, 30), Color(30, 30, 30), Color(105, 105, 105) },
}

local BUTTON = { kinds = KINDS, fit = true }

local PALETTE = {
    Color(255, 255, 255), Color(255, 64, 80), Color(255, 140, 45), Color(255, 200, 40), Color(150, 230, 60),
    Color(46, 204, 113), Color(40, 200, 230), Color(70, 120, 255), Color(158, 53, 210), Color(255, 90, 200),
}

local FIELDS = {
    [1] = { "scoreboardColorMode", "scoreboardEffect", "scoreboardColor1", "scoreboardColor2", "scoreboardFont" },
    [2] = { "chatColorMode", "chatEffect", "chatColor1", "chatColor2", "chatFont" },
}

local MAT_R = Material("vgui/gradient-r")
local MAT_D = Material("vgui/gradient-d")
local MAT_HUE = Material("gui/colors.png")

local HOV = Color(255, 255, 255, 0)
local DIM = Color(255, 255, 255, 60)
local nextSaveAt = 0

local function Overlay(r, x, y, w, h, a, k)
    if a <= 0.01 then return end
    HOV.a = (k or 8) * a
    draw.RoundedBox(r, x, y, w, h, HOV)
end

local function Dim(col)
    DIM.r, DIM.g, DIM.b = col.r, col.g, col.b
    return DIM
end

local function TextW(text, font)
    surface.SetFont(font)
    local w = surface.GetTextSize(tostring(text or ""))
    return w
end

local function Kick(text, x, y)
    draw.SimpleText(string.upper(tostring(text or "")), jf(14), x, y, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

local function PaintCard(w, h)
    draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
end

local function Card(parent, dock, l, t, r, b)
    local card = vgui.Create("Panel", parent)
    card:Dock(dock)
    card:DockPadding(l, t, r, b)
    card.Paint = function(s, w, h) PaintCard(w, h) end
    return card
end

local function Stage(parent)
    local stage = vgui.Create("Panel", parent)
    stage:Dock(FILL)
    stage.Paint = function(s, w, h) draw.RoundedBox(S(8), 0, 0, w, h, C.Stage) end
    return stage
end

local function Kicker(parent, left, right)
    local pnl = vgui.Create("Panel", parent)
    pnl:Dock(TOP)
    pnl:SetTall(S(22))
    pnl:DockMargin(0, 0, 0, S(6))
    pnl:SetMouseInputEnabled(false)
    local l = string.upper(left)
    pnl.Paint = function(s, w, h)
        Kick(l, 0, h / 2)
        local r = right
        if isfunction(r) then r = r() end
        if r and r ~= "" then
            draw.SimpleText(Fit(r, jf(14), w - TextW(l, jf(14)) - S(4)), jf(14), w, h / 2, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end
    return pnl
end

local function PaintPill(s, w, h, label, active, disabled)
    local r = S(6)
    if disabled then
        draw.RoundedBox(r, 0, 0, w, h, XeninUI.Theme.Background)
        draw.SimpleText(label, jf(14), w / 2, h / 2, active and C.Muted or C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    elseif active then
        draw.RoundedBox(r, 0, 0, w, h, C.Accent)
        draw.SimpleText(label, jf(14), w / 2, h / 2, C.Text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    else
        local a = Hover(s, s:IsHovered())
        draw.RoundedBox(r, 0, 0, w, h, C.Row)
        Overlay(r, 0, 0, w, h, a)
        s.TC = s.TC or Color(150, 150, 150)
        local v = Lerp(a, 150, 220)
        s.TC.r, s.TC.g, s.TC.b = v, v, v
        draw.SimpleText(label, jf(14), w / 2, h / 2, s.TC, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    return true
end

local function FlowPills(parent, items, getActive, onPick)
    local bar = vgui.Create("Panel", parent)
    bar:Dock(TOP)
    bar:SetTall(S(30))
    bar.Buttons = {}
    for _, item in ipairs(items) do
        local b = vgui.Create("DButton", bar)
        b:SetText("")
        b:SetSize(TextW(item.label, jf(14)) + S(22), S(30))
        b.Paint = function(s, w, h) return PaintPill(s, w, h, item.label, getActive() == item.id, false) end
        b.DoClick = function()
            if getActive() == item.id then return end
            surface.PlaySound("UI/buttonclick.wav")
            onPick(item.id)
        end
        bar.Buttons[#bar.Buttons + 1] = b
    end
    bar.PerformLayout = function(s, w, h)
        local x, y = 0, 0
        for _, b in ipairs(s.Buttons) do
            if x > 0 and x + b:GetWide() > w then
                x = 0
                y = y + S(36)
            end
            b:SetPos(x, y)
            x = x + b:GetWide() + S(6)
        end
        if s:GetTall() ~= y + S(30) then s:SetTall(y + S(30)) end
    end
    return bar
end

local function MyData()
    local lp = LocalPlayer()
    if not IsValid(lp) then return nil end
    return MVPPlus.PlayerData[lp:SteamID64()]
end

local function Anim(id)
    return MVPPlus.AnimationsByID and MVPPlus.AnimationsByID[id or "none"]
end

local function TileId(id)
    local a = Anim(id)
    return a and a.id or "none"
end

local function NormEffect(id)
    local a = Anim(id)
    if not a then return "none" end
    if Anim(a.id) == a then return a.id end
    return id
end

local function NormMode(id)
    return (MVPPlus.ColorModesByID and MVPPlus.ColorModesByID[id or "solid"]) and id or "solid"
end

local function NormFont(id)
    return (MVPPlus.FontsByID and MVPPlus.FontsByID[id or "default"]) and id or "default"
end

local function FontName(id)
    return MVPPlus.FontName and MVPPlus.FontName(id) or "Default"
end

local function ReadStyle(data, saveType)
    local f = FIELDS[saveType]
    data = data or {}
    local c1, c2 = data[f[3]], data[f[4]]
    local effect, font = data[f[2]], NormFont(data[f[5]])
    local alias = MVPPlus.FontEffectAlias and MVPPlus.FontEffectAlias[effect or ""]
    if alias then
        if font == "default" then font = NormFont(alias) end
        effect = "none"
    end
    return {
        mode = NormMode(data[f[1]]),
        effect = NormEffect(effect),
        font = font,
        c1 = Color(c1 and c1.r or 255, c1 and c1.g or 255, c1 and c1.b or 255),
        c2 = Color(c2 and c2.r or 255, c2 and c2.g or 255, c2 and c2.b or 255),
    }
end

local function CopyStyle(s)
    return { mode = s.mode, effect = s.effect, font = s.font, c1 = Color(s.c1.r, s.c1.g, s.c1.b), c2 = Color(s.c2.r, s.c2.g, s.c2.b) }
end

local function SameRGB(a, b)
    return math.Round(a.r) == math.Round(b.r) and math.Round(a.g) == math.Round(b.g) and math.Round(a.b) == math.Round(b.b)
end

local function SameStyle(a, b)
    return a.mode == b.mode and a.effect == b.effect and (a.font or "default") == (b.font or "default") and SameRGB(a.c1, b.c1) and SameRGB(a.c2, b.c2)
end

local function Plain(style)
    return style.mode == "solid" and style.effect == "none" and (style.font or "default") == "default"
end

local saved = {}

local function SavedStyle(saveType)
    local d = MyData()
    if not saved.Set or saved.Ref ~= d then
        saved.Set, saved.Ref = true, d
        saved[1], saved[2] = ReadStyle(d, 1), ReadStyle(d, 2)
    end
    return saved[saveType]
end

local function PlainCol(ctx)
    local lp = LocalPlayer()
    if ctx == 2 and IsValid(lp) then return team.GetColor(lp:Team()) end
    return color_white
end

local function Look(style, ctx)
    if Plain(style) then
        local col = PlainCol(ctx)
        return "solid", "none", col, col
    end
    return style.mode, style.effect, style.c1, style.c2, style.font
end

local function FitName(name, basePx, minPx, maxW)
    if not MVPPlus.EffectFont then return "MVPPlus.ChatFont", name end
    local font = MVPPlus.EffectFont(basePx)
    local w = TextW(name, font)
    if w <= maxW then return font, name end
    font = MVPPlus.EffectFont(math.max(minPx, math.floor(basePx * maxW / math.max(1, w))))
    if TextW(name, font) <= maxW then return font, name end
    local chars = {}
    for ch in string.gmatch(name, utf8 and utf8.charpattern or "[%z\1-\127\194-\244][\128-\191]*") do chars[#chars + 1] = ch end
    while #chars > 1 do
        chars[#chars] = nil
        local t = table.concat(chars) .. "..."
        if TextW(t, font) <= maxW then return font, t end
    end
    return font, name
end

local function EffectName(id)
    local a = Anim(id)
    return a and a.name or "None"
end

local function ModeName(id)
    local m = MVPPlus.ColorModesByID and MVPPlus.ColorModesByID[id]
    return m and m.name or "Solid"
end

local function ModeUsesSecondary(id)
    local m = MVPPlus.ColorModesByID and MVPPlus.ColorModesByID[id]
    return m and m.usesSecondary and true or false
end

local function MyName()
    local lp = LocalPlayer()
    return IsValid(lp) and lp:Name() or "Player"
end

local function OnyxFont(pattern)
    if onyx and onyx.Font then
        local ok, f = pcall(onyx.Font, pattern)
        if ok and f then return f end
    end
    return jf(18)
end

local function ScoreboardRow(parent, getStyle)
    local rowH = math.Round(30 / 900 * ScrH())
    local pad = math.Round(5 / 900 * ScrH())
    local padX = pad + 1
    local av = rowH - pad * 2
    local nameW = math.Round(175 / 1600 * ScrW()) - av - pad
    local nameFont = OnyxFont("Comfortaa SemiBold@16")
    local colFont = OnyxFont("Montserrat Medium@16")
    local lp = LocalPlayer()

    local row = vgui.Create("Panel", parent)
    row:SetTall(rowH)
    row:SetMouseInputEnabled(false)

    local avatar = vgui.Create("XeninUI.Avatar", row)
    avatar:SetPos(padX, pad)
    avatar:SetSize(av, av)
    avatar:SetVertices(30)
    if IsValid(lp) then avatar:SetPlayer(lp, 64) end

    local label = vgui.Create("Panel", row)
    label:SetPos(padX + av + pad, pad)
    label:SetSize(nameW, av)
    label.Paint = function(s, w, h)
        local st = getStyle()
        local name = MyName()
        if Plain(st) then
            draw.SimpleText(name, nameFont, 2, h / 2 + 2, C.SBShadow, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(name, nameFont, 0, h / 2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            return
        end
        MVPPlus.DrawText(name, 0, h * 0.5, st.mode, st.effect, st.c1, st.c2, 0, 1, "MVPPlus.SBFont", st.font, w)
    end

    row.Paint = function(s, w, h)
        draw.RoundedBox(8, 0, 0, w, h, C.SBRow)
        if not IsValid(lp) then return end
        local x0 = padX + av + pad + nameW + pad
        local avail = w - x0 - padX
        local n = (DarkRP and DarkRP.formatMoney and lp.getDarkRPVar) and 3 or 2
        while n > 0 and avail / n < S(90) do n = n - 1 end
        if n == 0 then return end
        local cw = avail / n
        for i = 1, n do
            local text, col = lp:GetUserGroup(), C.Body
            if i == 1 then
                text, col = team.GetName(lp:Team()), team.GetColor(lp:Team())
            elseif i == 3 then
                text = DarkRP.formatMoney(lp:getDarkRPVar("money") or 0)
            end
            draw.SimpleText(Fit(text, colFont, cw - S(8)), colFont, x0 + cw * (i - 0.5), h / 2, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    return row
end

local function BuildChatLine(host, width, style, emoji)
    if not vgui.GetControlTable("SCB.ChatLine") then return nil end
    local lp = LocalPlayer()
    if not IsValid(lp) then return nil end
    local sid = lp:SteamID64()
    local real = MVPPlus.PlayerData[sid]
    local temp = {}
    if real then
        for k, v in pairs(real) do temp[k] = v end
    end
    if style then
        temp.chatColorMode = style.mode
        temp.chatEffect = style.effect
        temp.chatColor1 = style.c1
        temp.chatColor2 = style.c2
        temp.chatFont = style.font ~= "default" and style.font or nil
    end
    if emoji ~= nil then
        temp.rankEmoji = emoji ~= false and emoji or nil
    end
    MVPPlus.PlayerData[sid] = temp

    local made
    local ok, line = pcall(function()
        local line = vgui.Create("SCB.ChatLine", host)
        made = line
        line:Dock(NODOCK)
        line:SetMouseInputEnabled(false)
        line:SetAlpha(255)
        line:SetWide(width)
        line.parsing = true

        local stamps = GetConVar("scb_show_timestamps")
        if stamps and stamps:GetBool() and SCB_16 and SCB_18 then
            line:SetFont(SCB_16)
            line:NewLabel(os.date(scb.config and scb.config.timestamps_format or "%I:%M:%S %p") .. " ", C.Stamp)
            line:SetFont(SCB_18)
        end

        local avatars = GetConVar("scb_show_avatars")
        if scb and scb.config and scb.config.enable_avatars and avatars and avatars:GetBool() then
            line:NewAvatar(lp)
        end

        local tag = lp.SCB_GetTag and lp:SCB_GetTag() or nil
        if isstring(tag) then
            line.emoji_size = 18
            line:Parse(tag .. " ")
            line.emoji_size = 24
        end

        line:SetPlayer(lp)
        line:NewLabel(lp:Name(), team.GetColor(lp:Team()))
        line:NewLabel(": ")
        line:Parse("Hello!")
        line.parsing = nil
        line:SizeToChildren(false, true)
        return line
    end)

    MVPPlus.PlayerData[sid] = real

    if ok and IsValid(line) then return line end
    if IsValid(made) then made:Remove() end
    return nil
end

local function ChatContext(parent, getStyle, getEmoji)
    local host = vgui.Create("Panel", parent)
    host:SetTall(S(26))
    host:SetMouseInputEnabled(false)
    host.Think = function(s)
        local st = getStyle()
        if not st then return end
        local emoji = getEmoji and getEmoji()
        local w = s:GetWide()
        local k = s.Key
        if w < S(60) or (k and k.Emoji == emoji and k.W == w and SameStyle(k, st)) then return end
        if k and (s.NextBuild or 0) > RealTime() then return end
        k = CopyStyle(st)
        k.Emoji, k.W = emoji, w
        s.Key = k
        s.NextBuild = RealTime() + 0.15
        if IsValid(s.Line) then s.Line:Remove() end
        s.Line = BuildChatLine(s, w, st, emoji)
        local lh = IsValid(s.Line) and s.Line:GetTall() or 0
        local want = math.max(S(26), lh)
        if s:GetTall() ~= want then
            s:SetTall(want)
            if IsValid(s:GetParent()) then s:GetParent():InvalidateLayout() end
        end
        if IsValid(s.Line) then s.Line:SetPos(0, math.floor((want - lh) / 2)) end
    end
    host.Paint = function(s, w, h)
        if IsValid(s.Line) then return end
        local st = getStyle()
        if not st then return end
        local mode, eff, c1, c2, face = Look(st, 2)
        local name = MyName()
        MVPPlus.DrawText(name, 0, h / 2, mode, eff, c1, c2, 0, 1, "MVPPlus.ChatFont", face, TextW(name, "MVPPlus.ChatFont"), true)
        draw.SimpleText(": Hello!", "MVPPlus.ChatFont", TextW(name, "MVPPlus.ChatFont"), h / 2, C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    return host
end

local function Groups()
    local list = MVPPlus.Animations or {}
    local cats = MVPPlus.EffectCategories
    if not istable(cats) or #cats == 0 then
        local g = { id = "all", name = "Effects", items = {} }
        for _, a in ipairs(list) do g.items[#g.items + 1] = a end
        return { g }, false
    end
    local out, byId = {}, {}
    for _, c in ipairs(cats) do
        local g = { id = c.id, name = c.name, items = {} }
        out[#out + 1] = g
        byId[c.id] = g
    end
    local other
    for _, a in ipairs(list) do
        local g = byId[a.category or ""]
        if not g then
            other = other or { id = "other", name = "Effects", items = {} }
            g = other
        end
        g.items[#g.items + 1] = a
    end
    if other then out[#out + 1] = other end
    local kept = {}
    for _, g in ipairs(out) do
        if #g.items > 0 then kept[#kept + 1] = g end
    end
    return kept, true
end

local function BuildColourCard(parent, page)
    local card = Card(parent, LEFT, S(12), S(12), S(12), S(12))
    card:SetWide(S(340))

    Kicker(card, "Colour", function()
        if page:Fixed() then return "Set by the effect" end
        if Plain(page.Draft) then return "Pick an effect or font to show your colour" end
    end)

    local modes = vgui.Create("Panel", card)
    modes:Dock(TOP)
    local list = MVPPlus.ColorModes or {}
    local rows = math.max(1, math.ceil(#list / 3))
    modes:SetTall(rows * S(30) + (rows - 1) * S(6))
    for _, m in ipairs(list) do
        local pill = vgui.Create("DButton", modes)
        pill:SetText("")
        pill.Paint = function(s, w, h) return PaintPill(s, w, h, m.name, page.Draft.mode == m.id, page:Fixed()) end
        pill.DoClick = function()
            if page:Fixed() or page.Draft.mode == m.id then return end
            surface.PlaySound("UI/buttonclick.wav")
            page.Draft.mode = m.id
        end
    end
    modes.PerformLayout = function(s, w, h)
        local gap = S(6)
        local pw = math.floor((w - gap * 2) / 3)
        for i, child in ipairs(s:GetChildren()) do
            local col = (i - 1) % 3
            child:SetPos(col * (pw + gap), math.floor((i - 1) / 3) * (S(30) + gap))
            child:SetSize(col == 2 and (w - 2 * (pw + gap)) or pw, S(30))
        end
    end

    local slots = vgui.Create("Panel", card)
    slots:Dock(TOP)
    slots:SetTall(S(34))
    slots:DockMargin(0, S(10), 0, 0)
    for idx = 1, 2 do
        local slot = vgui.Create("DButton", slots)
        slot:SetText("")
        slot.Paint = function(s, w, h)
            local enabled = page:ChipEnabled(idx)
            local active = enabled and page.Target == idx
            local col = idx == 1 and page.Draft.c1 or page.Draft.c2
            local r = S(6)
            if not enabled then
                draw.RoundedBox(r, 0, 0, w, h, XeninUI.Theme.Background)
            elseif active then
                draw.RoundedBox(r, 0, 0, w, h, C.Accent)
            else
                draw.RoundedBox(r, 0, 0, w, h, C.Row)
                Overlay(r, 0, 0, w, h, Hover(s, s:IsHovered()))
            end
            local sw = S(18)
            draw.RoundedBox(S(4), S(8), math.floor((h - sw) / 2), sw, sw, enabled and col or Dim(col))
            draw.SimpleText(idx == 1 and "Primary" or "Secondary", jf(14), S(16) + sw, h / 2, not enabled and C.Faint or (active and C.Text or C.Body), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            return true
        end
        slot.DoClick = function()
            if not page:ChipEnabled(idx) then return end
            if page.Target == idx then
                page:OpenPicker()
                return
            end
            surface.PlaySound("UI/buttonclick.wav")
            page.Target = idx
        end
    end
    slots.PerformLayout = function(s, w, h)
        local kids = s:GetChildren()
        local cw = math.floor((w - S(6)) / 2)
        kids[1]:SetPos(0, 0)
        kids[1]:SetSize(cw, h)
        kids[2]:SetPos(cw + S(6), 0)
        kids[2]:SetSize(w - cw - S(6), h)
    end

    local pal = vgui.Create("Panel", card)
    page.PalRow = pal
    pal:Dock(TOP)
    pal:SetTall(S(24))
    pal:DockMargin(0, S(10), 0, 0)
    for _, col in ipairs(PALETTE) do
        local dot = vgui.Create("DButton", pal)
        dot:SetText("")
        dot.Paint = function(s, w, h)
            local enabled = page:ChipEnabled(page.Target)
            local d = S(22) + math.Round(S(2) * (enabled and Hover(s, s:IsHovered()) or 0))
            draw.RoundedBox(math.floor(d / 2), math.floor((w - d) / 2), math.floor((h - d) / 2), d, d, enabled and col or Dim(col))
            if enabled and SameRGB(col, page:TargetColor()) then
                local k = S(8)
                draw.RoundedBox(math.floor(k / 2), math.floor((w - k) / 2), math.floor((h - k) / 2), k, k, C.Ink)
            end
            return true
        end
        dot.DoClick = function()
            if not page:ChipEnabled(page.Target) then return end
            surface.PlaySound("UI/buttonclick.wav")
            page:SetTargetColor(col)
        end
    end
    local plus = vgui.Create("DButton", pal)
    plus:SetText("")
    plus.Paint = function(s, w, h)
        local enabled = page:ChipEnabled(page.Target)
        local d = S(22)
        local x, y = math.floor((w - d) / 2), math.floor((h - d) / 2)
        draw.RoundedBox(math.floor(d / 2), x, y, d, d, enabled and C.Row or XeninUI.Theme.Background)
        if enabled then Overlay(math.floor(d / 2), x, y, d, d, Hover(s, s:IsHovered()), 10) end
        local len, th = S(10), math.max(2, S(2))
        surface.SetDrawColor(enabled and C.Body or C.Faint)
        surface.DrawRect(math.floor(w / 2 - len / 2), math.floor(h / 2 - th / 2), len, th)
        surface.DrawRect(math.floor(w / 2 - th / 2), math.floor(h / 2 - len / 2), th, len)
        return true
    end
    plus.DoClick = function()
        if not page:ChipEnabled(page.Target) then return end
        page:OpenPicker()
    end
    pal.PerformLayout = function(s, w, h)
        local kids = s:GetChildren()
        local d = S(24)
        local gap = (w - #kids * d) / math.max(1, #kids - 1)
        for i, k in ipairs(kids) do
            k:SetPos(math.floor((i - 1) * (d + gap)), 0)
            k:SetSize(d, d)
        end
    end
end

local function BuildPreviewCard(parent, page)
    local card = Card(parent, FILL, S(12), S(12), S(12), S(12))
    card:DockMargin(S(10), 0, 0, 0)

    Kicker(card, "Preview", function()
        local d = page.Draft
        if (d.font or "default") == "default" then return EffectName(d.effect) end
        if d.effect == "none" then return FontName(d.font) .. " font" end
        return EffectName(d.effect) .. ", " .. FontName(d.font) .. " font"
    end)

    local stage = Stage(card)

    local getDraft = function() return page.Draft end
    if page.SaveType == 1 then
        local ctx = ScoreboardRow(stage, getDraft)
        ctx:Dock(BOTTOM)
        ctx:DockMargin(S(12), 0, S(12), S(12))
    else
        local ctx = ChatContext(stage, getDraft)
        ctx:Dock(BOTTOM)
        ctx:DockMargin(S(16), 0, S(16), S(14))
    end

    local hero = vgui.Create("Panel", stage)
    hero:Dock(FILL)
    hero:SetMouseInputEnabled(false)
    hero.PerformLayout = function(s, w, h)
        s.Font, s.Text = FitName(MyName(), S(44), S(20), w - S(32))
    end
    hero.Paint = function(s, w, h)
        if not s.Font then return end
        local mode, eff, c1, c2, face = Look(page.Draft, page.SaveType)
        MVPPlus.DrawText(s.Text, S(16), h / 2, mode, eff, c1, c2, 0, 1, s.Font, face, w - S(32))
    end
end

local function Segment(parent, items, getActive, onPick)
    local row = vgui.Create("Panel", parent)
    row:Dock(TOP)
    row:SetTall(S(36))
    local bar = vgui.Create("Panel", row)
    bar.Paint = function(s, w, h) draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Background) end
    bar.Buttons = {}
    for _, item in ipairs(items) do
        local b = vgui.Create("DButton", bar)
        b:SetText("")
        b.Paint = function(s, w, h)
            local active = getActive() == item.id
            local r = S(6)
            if active then
                draw.RoundedBox(r, 0, 0, w, h, C.Accent)
            else
                Overlay(r, 0, 0, w, h, Hover(s, s:IsHovered()))
            end
            local font = jf(15)
            local tw = TextW(item.label, font)
            local bw = item.badge and (TextW(item.badge, jf(12)) + S(12)) or 0
            local x = math.floor((w - tw - (bw > 0 and bw + S(8) or 0)) / 2)
            draw.SimpleText(item.label, font, x, h / 2, active and C.Text or C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            if bw > 0 then
                local bx = x + tw + S(8)
                draw.RoundedBox(S(4), bx, math.floor(h / 2 - S(9)), bw, S(18), active and C.Text or C.Accent)
                draw.SimpleText(item.badge, jf(12), bx + bw / 2, h / 2, active and C.Accent or C.Text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
            return true
        end
        b.DoClick = function()
            if getActive() == item.id then return end
            surface.PlaySound("UI/buttonclick.wav")
            onPick(item.id)
        end
        bar.Buttons[#bar.Buttons + 1] = b
    end
    row.PerformLayout = function(s, w, h)
        bar:SetPos(0, 0)
        bar:SetSize(math.min(w, S(320)), h)
    end
    bar.PerformLayout = function(s, w, h)
        local pad = S(3)
        local n = #s.Buttons
        local bw = math.floor((w - pad * 2) / n)
        for i, b in ipairs(s.Buttons) do
            b:SetPos(pad + (i - 1) * bw, pad)
            b:SetSize(i == n and (w - pad * 2 - (n - 1) * bw) or bw, h - pad * 2)
        end
    end
    return row
end

local function FontGroups()
    local out, byId = {}, {}
    for _, c in ipairs(MVPPlus.FontCategories or {}) do
        local g = { id = c.id, name = c.name, items = {} }
        out[#out + 1] = g
        byId[c.id] = g
    end
    for _, f in ipairs(MVPPlus.FontList or {}) do
        local g = byId[f.cat or ""]
        if g then g.items[#g.items + 1] = f end
    end
    local kept = {}
    for _, g in ipairs(out) do
        if #g.items > 0 then kept[#kept + 1] = g end
    end
    return kept
end

local function BuildFontsPane(card, page)
    local pane = vgui.Create("Panel", card)
    local groups = FontGroups()
    page.FontCat = "all"

    local scroll = vgui.Create("XeninUI.ScrollPanel", pane)
    local grid

    local items = { { id = "all", label = "All" } }
    for _, g in ipairs(groups) do items[#items + 1] = { id = g.id, label = g.name } end
    local pills = FlowPills(pane, items, function() return page.FontCat end, function(id)
        page.FontCat = id
        grid:Build()
        scroll:GetVBar():SetScroll(0)
    end)
    pills:DockMargin(0, 0, S(6), S(10))

    scroll:Dock(FILL)

    grid = vgui.Create("Panel")
    scroll:AddItem(grid)
    grid:Dock(TOP)
    grid:DockMargin(0, 0, S(6), 0)
    grid.Blocks = {}
    grid.Tiles = {}

    local function MakeTile(info)
        local tile = vgui.Create("DButton", grid)
        tile:SetText("")
        tile.Info = info
        tile.InView = true
        tile.Paint = function(s, w, h)
            if not s.InView then return true end
            local sel = (page.Draft.font or "default") == info.id
            local r = S(8)
            if sel then
                draw.RoundedBox(r, 0, 0, w, h, C.Accent)
            else
                draw.RoundedBox(r, 0, 0, w, h, C.Row)
                Overlay(r, 0, 0, w, h, Hover(s, s:IsHovered()))
            end
            if MVPPlus.DrawFontName then
                MVPPlus.DrawFontName(info.id, w / 2, h / 2, w - S(24), h - S(16), sel and C.Text or C.Body)
            end
            return true
        end
        tile.DoClick = function()
            if (page.Draft.font or "default") == info.id then return end
            surface.PlaySound("UI/buttonclick.wav")
            page.Draft.font = info.id
        end
        return tile
    end

    grid.Build = function(s)
        for _, b in ipairs(s.Blocks) do
            if IsValid(b.Header) then b.Header:Remove() end
            for _, t in ipairs(b.Tiles) do if IsValid(t) then t:Remove() end end
        end
        s.Blocks = {}
        s.Tiles = {}
        for _, g in ipairs(groups) do
            if page.FontCat == "all" or page.FontCat == g.id then
                local block = { Tiles = {} }
                local header = vgui.Create("Panel", s)
                header:SetMouseInputEnabled(false)
                local count = #g.items .. (#g.items == 1 and " font" or " fonts")
                header.Paint = function(p, w, h)
                    Kick(g.name, 0, h / 2)
                    draw.SimpleText(count, jf(14), w, h / 2, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
                end
                block.Header = header
                for _, f in ipairs(g.items) do
                    local t = MakeTile(f)
                    block.Tiles[#block.Tiles + 1] = t
                    s.Tiles[#s.Tiles + 1] = t
                end
                s.Blocks[#s.Blocks + 1] = block
            end
        end
        s:InvalidateLayout()
    end

    grid.PerformLayout = function(s, w, h)
        local gap = S(10)
        local cols = math.max(2, math.floor((w + gap) / (S(170) + gap)))
        local tw = math.floor((w - gap * (cols - 1)) / cols)
        local th = S(56)
        local y = 0
        for bi, b in ipairs(s.Blocks) do
            if bi > 1 then y = y + S(16) end
            b.Header:SetPos(0, y)
            b.Header:SetSize(w, S(22))
            y = y + S(30)
            for i, t in ipairs(b.Tiles) do
                t:SetPos(((i - 1) % cols) * (tw + gap), y + math.floor((i - 1) / cols) * (th + gap))
                t:SetSize(tw, th)
            end
            y = y + math.ceil(#b.Tiles / cols) * (th + gap) - gap
        end
        if s:GetTall() ~= y then s:SetTall(y) end
    end

    grid.Think = function(s)
        if not pane:IsVisible() then return end
        if not s.Scrolled then
            s.Frames = (s.Frames or 0) + 1
            if s.Frames >= 3 then
                s.Scrolled = true
                local want = page.Draft.font or "default"
                for _, t in ipairs(s.Tiles) do
                    if t.Info.id == want then
                        if t:GetY() + t:GetTall() > scroll:GetTall() then
                            scroll:GetVBar():SetScroll(math.max(0, t:GetY() - S(40)))
                        end
                        break
                    end
                end
            end
        end
        local top = -scroll:GetCanvas():GetY()
        local bottom = top + scroll:GetTall()
        for _, t in ipairs(s.Tiles) do
            local ty = t:GetY()
            t.InView = ty + t:GetTall() >= top and ty <= bottom
        end
    end

    grid:Build()
    return pane
end

local function BuildEffectsPane(card, page)
    local pane = vgui.Create("Panel", card)
    local groups, categorised = Groups()
    page.Category = "all"

    local scroll = vgui.Create("XeninUI.ScrollPanel", pane)
    local grid

    local fresh = { id = "new", name = "New", items = {} }
    for _, a in ipairs(MVPPlus.Animations or {}) do
        if a.isNew then fresh.items[#fresh.items + 1] = a end
    end

    if categorised and #groups > 1 then
        local items = { { id = "all", label = "All" } }
        if #fresh.items > 0 then items[2] = { id = "new", label = "New" } end
        for _, g in ipairs(groups) do items[#items + 1] = { id = g.id, label = g.name } end
        local pills = FlowPills(pane, items, function() return page.Category end, function(id)
            page.Category = id
            grid:Build()
            scroll:GetVBar():SetScroll(0)
        end)
        pills:DockMargin(0, 0, S(6), S(10))
    end

    scroll:Dock(FILL)

    grid = vgui.Create("Panel")
    scroll:AddItem(grid)
    grid:Dock(TOP)
    grid:DockMargin(0, 0, S(6), 0)
    grid.Blocks = {}
    grid.Tiles = {}

    local function MakeTile(anim)
        local tile = vgui.Create("DButton", grid)
        tile:SetText("")
        tile.Anim = anim
        tile.InView = true
        local well = vgui.Create("Panel", tile)
        well:SetMouseInputEnabled(false)
        well.Paint = function(s, w, h)
            if not tile.InView then return true end
            draw.RoundedBox(S(5), 0, 0, w, h, C.Stage)
            if not grid.Font then return true end
            local st = page.Draft
            local id = TileId(st.effect) == anim.id and st.effect or anim.id
            local c1, c2 = st.c1, st.c2
            if st.mode == "solid" and id == "none" and (st.font or "default") == "default" then
                c1 = PlainCol(page.SaveType)
                c2 = c1
            end
            MVPPlus.DrawText(grid.Text, w / 2, h / 2, st.mode, id, c1, c2, 1, 1, grid.Font, st.font, w - S(16))
            return true
        end
        tile.PerformLayout = function(s, w, h)
            well:SetPos(S(5), S(5))
            well:SetSize(w - S(10), h - S(38))
        end
        tile.Paint = function(s, w, h)
            if not s.InView then return true end
            local sel = TileId(page.Draft.effect) == anim.id
            local r = S(8)
            if sel then
                draw.RoundedBox(r, 0, 0, w, h, C.Accent)
            else
                draw.RoundedBox(r, 0, 0, w, h, C.Row)
                Overlay(r, 0, 0, w, h, Hover(s, s:IsHovered()))
            end
            local fy = h - S(17)
            local right = w - S(10)
            if anim.isNew then
                local pw = TextW("New", jf(12)) + S(14)
                right = right - pw - S(6)
                draw.RoundedBox(S(4), w - S(10) - pw, fy - S(9), pw, S(18), sel and C.Text or C.Accent)
                draw.SimpleText("New", jf(12), w - S(10) - pw / 2, fy, sel and C.Accent or C.Text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
            draw.SimpleText(Fit(anim.name, jf(15), right - S(12)), jf(15), S(12), fy, sel and C.Text or C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            return true
        end
        tile.DoClick = function()
            if page.Draft.effect == anim.id then return end
            surface.PlaySound("UI/buttonclick.wav")
            page.Draft.effect = anim.id
        end
        return tile
    end

    grid.Build = function(s)
        for _, b in ipairs(s.Blocks) do
            if IsValid(b.Header) then b.Header:Remove() end
            for _, t in ipairs(b.Tiles) do if IsValid(t) then t:Remove() end end
        end
        s.Blocks = {}
        s.Tiles = {}
        local list = groups
        if page.Category == "new" then list = { fresh } end
        for _, g in ipairs(list) do
            if page.Category == "all" or page.Category == g.id then
                local block = { Tiles = {} }
                local header = vgui.Create("Panel", s)
                header:SetMouseInputEnabled(false)
                local count = #g.items .. (#g.items == 1 and " effect" or " effects")
                header.Paint = function(p, w, h)
                    Kick(g.name, 0, h / 2)
                    draw.SimpleText(count, jf(14), w, h / 2, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
                end
                block.Header = header
                for _, a in ipairs(g.items) do
                    local t = MakeTile(a)
                    block.Tiles[#block.Tiles + 1] = t
                    s.Tiles[#s.Tiles + 1] = t
                end
                s.Blocks[#s.Blocks + 1] = block
            end
        end
        s:InvalidateLayout()
    end

    grid.PerformLayout = function(s, w, h)
        local gap = S(10)
        local cols = math.max(2, math.floor((w + gap) / (S(200) + gap)))
        local tw = math.floor((w - gap * (cols - 1)) / cols)
        local th = S(108)
        local y = 0
        for bi, b in ipairs(s.Blocks) do
            if bi > 1 then y = y + S(16) end
            b.Header:SetPos(0, y)
            b.Header:SetSize(w, S(22))
            y = y + S(30)
            for i, t in ipairs(b.Tiles) do
                t:SetPos(((i - 1) % cols) * (tw + gap), y + math.floor((i - 1) / cols) * (th + gap))
                t:SetSize(tw, th)
            end
            y = y + math.ceil(#b.Tiles / cols) * (th + gap) - gap
        end
        if s.FontW ~= tw then
            s.FontW = tw
            s.Font, s.Text = FitName(MyName(), S(26), S(14), tw - S(36))
        end
        if s:GetTall() ~= y then s:SetTall(y) end
    end

    grid.Think = function(s)
        if not pane:IsVisible() then return end
        if not s.Scrolled then
            s.Frames = (s.Frames or 0) + 1
            if s.Frames >= 3 then
                s.Scrolled = true
                for _, t in ipairs(s.Tiles) do
                    if t.Anim.id == TileId(page.Draft.effect) then
                        if t:GetY() + t:GetTall() > scroll:GetTall() then
                            scroll:GetVBar():SetScroll(math.max(0, t:GetY() - S(40)))
                        end
                        break
                    end
                end
            end
        end
        local top = -scroll:GetCanvas():GetY()
        local bottom = top + scroll:GetTall()
        for _, t in ipairs(s.Tiles) do
            local ty = t:GetY()
            t.InView = ty + t:GetTall() >= top and ty <= bottom
        end
    end

    grid:Build()
    return pane
end

local function BuildEffectsCard(page)
    local card = Card(page, FILL, S(12), S(12), S(6), S(12))
    page.Tab = "effects"
    local panes = {}
    local seg = Segment(card, { { id = "effects", label = "Effects" }, { id = "fonts", label = "Fonts", badge = "New" } }, function() return page.Tab end, function(id)
        page.Tab = id
        for k, p in pairs(panes) do p:SetVisible(k == id) end
        card:InvalidateLayout()
    end)
    seg:DockMargin(0, 0, S(6), S(10))
    panes.effects = BuildEffectsPane(card, page)
    panes.fonts = BuildFontsPane(card, page)
    panes.effects:Dock(FILL)
    panes.fonts:Dock(FILL)
    panes.fonts:SetVisible(false)
end

local function HexToColor(s)
    s = string.gsub(string.Trim(tostring(s or "")), "^#", "")
    if #s == 3 then
        s = string.rep(s:sub(1, 1), 2) .. string.rep(s:sub(2, 2), 2) .. string.rep(s:sub(3, 3), 2)
    end
    if not string.match(s, "^%x%x%x%x%x%x$") then return nil end
    return Color(tonumber(s:sub(1, 2), 16), tonumber(s:sub(3, 4), 16), tonumber(s:sub(5, 6), 16))
end

local function Hex(c)
    return string.format("#%02X%02X%02X", math.Round(c.r), math.Round(c.g), math.Round(c.b))
end

local function Drag(pnl, fn)
    pnl:SetCursor("hand")
    pnl.OnMousePressed = function(s, code)
        if code ~= MOUSE_LEFT then return end
        s:MouseCapture(true)
        s.Dragging = true
        fn(s)
    end
    pnl.OnMouseReleased = function(s)
        s:MouseCapture(false)
        s.Dragging = false
    end
    pnl.Think = function(s)
        if not s.Dragging then return end
        if not input.IsMouseDown(MOUSE_LEFT) then
            s:MouseCapture(false)
            s.Dragging = false
            return
        end
        fn(s)
    end
end

local function BuildPicker(page)
    page:ClosePicker()
    local frame = MVPPlus.MenuFrame
    if not IsValid(frame) or not IsValid(page.PalRow) then return end

    local pop = vgui.Create("Panel", frame)
    page.Picker = pop
    pop:SetSize(S(252), S(220))
    local ax, ay = page.PalRow:LocalToScreen(0, page.PalRow:GetTall())
    local fx, fy = frame:LocalToScreen(0, 0)
    pop:SetPos(math.Clamp(ax - fx, S(8), frame:GetWide() - pop:GetWide() - S(8)), math.Clamp(ay - fy + S(8), 48, frame:GetTall() - pop:GetTall() - S(8)))
    pop:MoveToFront()
    pop.WasDown = input.IsMouseDown(MOUSE_LEFT)
    pop.Think = function(s)
        if not IsValid(page) or not page:IsVisible() or not page:ChipEnabled(page.Target) then
            s:Remove()
            return
        end
        local down = input.IsMouseDown(MOUSE_LEFT)
        if down and not s.WasDown and not s:IsHovered() and not s:IsChildHovered() then
            s:Remove()
            return
        end
        s.WasDown = down
    end
    pop.Paint = function(s, w, h) draw.RoundedBox(S(8), 0, 0, w, h, C.Raised) end

    local hue, sat, val = ColorToHSV(page:TargetColor())
    local base, knob, hex

    local function Sync()
        base = HSVToColor(hue, 1, 1)
        knob = HSVToColor(hue, sat, val)
    end
    Sync()

    local function Push()
        Sync()
        page:SetTargetColor(knob)
        if IsValid(hex) and not hex.textentry:HasFocus() then hex:SetText(Hex(page:TargetColor())) end
    end

    local sv = vgui.Create("Panel", pop)
    sv:SetPos(S(12), S(12))
    sv:SetSize(S(196), S(150))
    Drag(sv, function(s)
        local mx, my = s:CursorPos()
        sat = math.Clamp(mx / s:GetWide(), 0, 1)
        val = 1 - math.Clamp(my / s:GetTall(), 0, 1)
        Push()
    end)
    sv.Paint = function(s, w, h)
        surface.SetDrawColor(base.r, base.g, base.b, 255)
        surface.DrawRect(0, 0, w, h)
        surface.SetMaterial(MAT_R)
        surface.SetDrawColor(255, 255, 255, 255)
        surface.DrawTexturedRectUV(0, 0, w, h, 1, 0, 0, 1)
        surface.SetMaterial(MAT_D)
        surface.SetDrawColor(0, 0, 0, 255)
        surface.DrawTexturedRect(0, 0, w, h)
        local kx, ky, r = math.floor(sat * w), math.floor((1 - val) * h), S(6)
        draw.RoundedBox(r, kx - r, ky - r, r * 2, r * 2, color_white)
        local r2 = r - S(2)
        draw.RoundedBox(r2, kx - r2, ky - r2, r2 * 2, r2 * 2, knob)
    end

    local hb = vgui.Create("Panel", pop)
    hb:SetPos(S(216), S(12))
    hb:SetSize(S(24), S(150))
    Drag(hb, function(s)
        local _, my = s:CursorPos()
        hue = (1 - math.Clamp(my / s:GetTall(), 0, 1)) * 360
        Push()
    end)
    hb.Paint = function(s, w, h)
        surface.SetMaterial(MAT_HUE)
        surface.SetDrawColor(255, 255, 255, 255)
        surface.DrawTexturedRect(0, 0, w, h)
        surface.DrawRect(0, math.Clamp(math.floor((1 - hue / 360) * h) - 1, 0, h - 3), w, 3)
    end

    hex = vgui.Create("XeninUI.TextEntry", pop)
    hex:SetPos(S(12), S(172))
    hex:SetSize(S(140), S(36))
    hex:SetFont(jf(15))
    hex:SetBackgroundColor(XeninUI.Theme.Background)
    hex:SetPlaceholder("#RRGGBB")
    hex:SetText(Hex(page:TargetColor()))
    local function Apply()
        if not IsValid(hex) or not IsValid(page) then return end
        local col = HexToColor(hex:GetText())
        if col and page:ChipEnabled(page.Target) then
            hue, sat, val = ColorToHSV(col)
            Sync()
            page:SetTargetColor(col)
        end
        hex:SetText(Hex(page:TargetColor()))
    end
    hex.textentry.OnEnter = Apply
    hex.textentry.OnFocusChanged = function(s, gained)
        if not gained then Apply() end
    end

    local done = Button(pop, "Done", "secondary", function() pop:Remove() end, BUTTON)
    done:SetPos(S(160), S(172))
    done:SetSize(S(80), S(36))
end

local SAVER = {}

function SAVER:Footer(label, onLeft)
    local footer = Card(self, BOTTOM, S(8), S(8), S(8), S(8))
    footer:SetTall(S(56))
    footer:DockMargin(0, S(10), 0, 0)
    self.LeftBtn = Button(footer, label, "disabled", onLeft, BUTTON)
    self.LeftBtn:Dock(LEFT)
    self.LeftBtn:SetWide(S(120))
    self.SaveBtn = Button(footer, "Save", "disabled", function() self:Save() end, BUTTON)
    self.SaveBtn:Dock(RIGHT)
    self.SaveBtn:SetWide(S(170))
    local status = vgui.Create("Panel", footer)
    status:Dock(FILL)
    status:DockMargin(S(12), 0, S(12), 0)
    status:SetMouseInputEnabled(false)
    status.Paint = function(s, w, h)
        local text, col = self:StatusText()
        if text then draw.SimpleText(text, jf(14), w, h / 2, col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER) end
    end
end

function SAVER:Save()
    if not self:Dirty() or self.Pending or CurTime() < nextSaveAt then return end
    self:Send()
    nextSaveAt = CurTime() + 1.2
    self.Pending = { value = self:Snapshot(), deadline = RealTime() + 3 }
    self.Flash = nil
end

function SAVER:StatusText()
    if self.Pending then return nil end
    if self.Flash and self.Flash.expires > RealTime() then return self.Flash.text, self.Flash.col end
    if self:Dirty() then return "Unsaved changes", C.Muted end
end

function SAVER:Think()
    local data = MyData()
    if data ~= self.DataRef then
        self.DataRef = data
        local wasClean = not self:Dirty()
        self.Baseline = self:ReadSaved(data)
        if self.Pending and self:Same(self.Pending.value, self.Baseline) then
            self.Pending = nil
            self.Flash = { text = "Saved", col = C.Green, expires = RealTime() + 2 }
        elseif wasClean then
            self:ResetDraft()
        end
    end
    if self.Pending and RealTime() > self.Pending.deadline then
        self.Pending = nil
        self.Flash = { text = "Not saved, try again", col = C.Red, expires = RealTime() + 4 }
    end
    local dirty = self:Dirty()
    local saveKind = (dirty and not self.Pending and CurTime() >= nextSaveAt) and "confirm" or "disabled"
    if self.SaveBtn.Kind ~= saveKind then self.SaveBtn:SetKind(saveKind) end
    self.SaveBtn.Label = self.Pending and "Saving..." or "Save"
    local leftKind = (self:LeftEnabled() and not self.Pending) and "secondary" or "disabled"
    if self.LeftBtn.Kind ~= leftKind then self.LeftBtn:SetKind(leftKind) end
    if self.Tick then self:Tick() end
end

local function Saver(t)
    for k, v in pairs(SAVER) do t[k] = v end
    return t
end

local function EditorPage(saveType)
    local PAGE = Saver({})

    function PAGE:Init()
        self.SaveType = saveType
        self:DockPadding(S(16), S(16), S(16), S(16))
        self.DataRef = MyData()
        self.Baseline = ReadStyle(self.DataRef, saveType)
        self.Draft = CopyStyle(self.Baseline)
        self.Target = 1
        self:Footer("Reset", function()
            self:ResetDraft()
            self:ClosePicker()
        end)
        local top = vgui.Create("Panel", self)
        top:Dock(TOP)
        top:SetTall(S(124) + math.max(1, math.ceil(#(MVPPlus.ColorModes or {}) / 3)) * S(36))
        top:DockMargin(0, 0, 0, S(10))
        BuildColourCard(top, self)
        BuildPreviewCard(top, self)
        BuildEffectsCard(self)
    end

    function PAGE:ReadSaved(data) return ReadStyle(data, saveType) end
    function PAGE:Snapshot() return CopyStyle(self.Draft) end
    function PAGE:Same(a, b) return SameStyle(a, b) end
    function PAGE:ResetDraft() self.Draft = CopyStyle(self.Baseline) end
    function PAGE:Dirty() return not SameStyle(self.Draft, self.Baseline) end
    function PAGE:LeftEnabled() return self:Dirty() end

    function PAGE:Send()
        local d = self.Draft
        net.Start("MVPPlus.SaveData")
        net.WriteUInt(saveType, 2)
        net.WriteString(d.mode)
        net.WriteString(NormEffect(d.effect))
        for _, c in ipairs({ d.c1, d.c2 }) do
            net.WriteUInt(math.Clamp(math.Round(c.r), 0, 255), 8)
            net.WriteUInt(math.Clamp(math.Round(c.g), 0, 255), 8)
            net.WriteUInt(math.Clamp(math.Round(c.b), 0, 255), 8)
        end
        net.WriteString(NormFont(d.font))
        net.SendToServer()
    end

    function PAGE:Tick()
        if self.Target == 2 and not ModeUsesSecondary(self.Draft.mode) then self.Target = 1 end
    end

    function PAGE:Fixed()
        local a = Anim(self.Draft.effect)
        return a and a.fixedPalette and true or false
    end

    function PAGE:ChipEnabled(idx)
        if self:Fixed() or self.Draft.mode == "rainbow" then return false end
        if idx == 2 then return ModeUsesSecondary(self.Draft.mode) end
        return true
    end

    function PAGE:TargetColor()
        return self.Target == 2 and self.Draft.c2 or self.Draft.c1
    end

    function PAGE:SetTargetColor(col)
        local c = self:TargetColor()
        c.r, c.g, c.b = math.Round(col.r), math.Round(col.g), math.Round(col.b)
    end

    function PAGE:OpenPicker() BuildPicker(self) end

    function PAGE:ClosePicker()
        if IsValid(self.Picker) then self.Picker:Remove() end
    end

    return PAGE
end

vgui.Register("MVPPlus.Menu.Scoreboard", EditorPage(1), "Panel")
vgui.Register("MVPPlus.Menu.Chat", EditorPage(2), "Panel")

local function ModelStage(parent)
    local stage = vgui.Create("Panel", parent)
    stage:SetMouseInputEnabled(false)
    stage.Paint = function(s, w, h)
        draw.RoundedBox(S(8), 0, 0, w, h, C.Stage)
        local cx, fy = w / 2, h - S(20)
        draw.RoundedBox(S(8), cx - S(56), fy - S(7), S(112), S(14), C.Floor1)
        draw.RoundedBox(S(6), cx - S(38), fy - S(5), S(76), S(10), C.Floor2)
    end

    local lp = LocalPlayer()
    local model = IsValid(lp) and lp:GetModel() or ""
    if model == "" or not util.IsValidModel(model) then
        local av = vgui.Create("XeninUI.Avatar", stage)
        av:SetVertices(40)
        if IsValid(lp) then av:SetPlayer(lp, 128) end
        stage.PerformLayout = function(s, w, h)
            local sz = math.min(w, h) - S(48)
            av:SetPos((w - sz) / 2, (h - sz) / 2)
            av:SetSize(sz, sz)
        end
        return stage
    end

    local mdl = vgui.Create("DModelPanel", stage)
    mdl:Dock(FILL)
    mdl:DockMargin(0, S(4), 0, S(4))
    mdl:SetMouseInputEnabled(false)
    mdl:SetModel(model)
    mdl:SetFOV(24)
    mdl:SetCamPos(Vector(165, 0, 44))
    mdl:SetLookAt(Vector(0, 0, 37))
    mdl:SetAmbientLight(Color(70, 70, 76))
    mdl:SetDirectionalLight(BOX_TOP, Color(255, 255, 255))
    mdl:SetDirectionalLight(BOX_FRONT, Color(150, 150, 160))
    mdl:SetDirectionalLight(BOX_LEFT, Color(158, 53, 210))
    local ent = mdl:GetEntity()
    if IsValid(ent) then
        ent:SetSkin(lp:GetSkin() or 0)
        for _, bg in ipairs(lp:GetBodyGroups() or {}) do
            ent:SetBodygroup(bg.id, lp:GetBodygroup(bg.id))
        end
        local pc = lp:GetPlayerColor()
        ent.GetPlayerColor = function() return pc end
        local seq = ent:LookupSequence("idle_all_01")
        if seq and seq > 0 then ent:ResetSequence(seq) end
    end
    mdl.LayoutEntity = function(s, e)
        if not IsValid(e) then return end
        e:SetAngles(Angle(0, 28 + math.sin(RealTime() * 0.5) * 22, 0))
        s:RunAnimation()
    end
    return stage
end

local function StyleCard(row, saveType)
    local card = Card(row, NODOCK, S(12), S(12), S(12), S(12))
    local function Saved() return SavedStyle(saveType) end
    Kicker(card, saveType == 1 and "Scoreboard" or "Chat")

    local bar = vgui.Create("Panel", card)
    bar:Dock(BOTTOM)
    bar:SetTall(S(34))
    bar:DockMargin(0, S(10), 0, 0)
    local edit = Button(bar, "Edit", "secondary", function()
        local f = MVPPlus.MenuFrame
        if IsValid(f) and IsValid(f.Sidebar) then f.Sidebar:SetActive(saveType + 1) end
    end, BUTTON)
    edit:Dock(RIGHT)
    edit:SetWide(S(96))
    local desc = vgui.Create("Panel", bar)
    desc:Dock(FILL)
    desc:SetMouseInputEnabled(false)
    desc.Paint = function(s, w, h)
        local st = Saved()
        if s.For ~= st then
            s.For = st
            if Plain(st) then
                s.Text, s.Col = "No style yet", C.Muted
            elseif st.effect == "none" then
                s.Text, s.Col = ModeName(st.mode) .. " colour", C.Body
            elseif Anim(st.effect) and Anim(st.effect).fixedPalette then
                s.Text, s.Col = EffectName(st.effect), C.Body
            else
                s.Text, s.Col = EffectName(st.effect) .. ", " .. string.lower(ModeName(st.mode)), C.Body
            end
            if not Plain(st) and (st.font or "default") ~= "default" then
                s.Text = s.Text .. ", " .. FontName(st.font) .. " font"
            end
        end
        draw.SimpleText(Fit(s.Text, jf(15), w - S(8)), jf(15), 0, h / 2, s.Col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local stage = Stage(card)
    local ctx = saveType == 1 and ScoreboardRow(stage, Saved) or ChatContext(stage, Saved)
    ctx:Dock(BOTTOM)
    if saveType == 1 then
        ctx:DockMargin(S(12), 0, S(12), S(12))
    else
        ctx:DockMargin(S(16), 0, S(16), S(14))
    end
    local big = vgui.Create("Panel", stage)
    big:Dock(FILL)
    big:SetMouseInputEnabled(false)
    big.PerformLayout = function(s, w, h)
        s.Font, s.Text = FitName(MyName(), S(40), S(18), w - S(32))
    end
    big.Paint = function(s, w, h)
        if not s.Font then return end
        local mode, eff, c1, c2, face = Look(Saved(), saveType)
        MVPPlus.DrawText(s.Text, w / 2, h / 2, mode, eff, c1, c2, 1, 1, s.Font, face, w - S(32))
    end
    return card
end

local function DayMonth(t)
    return tonumber(os.date("%d", t)) .. os.date(" %B", t)
end

local function SubscriptionLine(sub)
    if not sub then return nil end
    local now = os.time()
    local parts = {}
    if sub.ends > now then
        local days = math.max(1, math.ceil((sub.ends - now) / 86400))
        parts[#parts + 1] = "Prepaid until " .. DayMonth(sub.ends) .. os.date(" %Y", sub.ends) .. ", " .. days .. (days == 1 and " day" or " days") .. " left, doesn't renew"
    end
    if sub.renews > 0 then
        parts[#parts + 1] = sub.renews > now and ("Monthly, renews around " .. DayMonth(sub.renews)) or "Monthly, renewal payment due"
    end
    if #parts == 0 then return nil end
    return table.concat(parts, ". ")
end

local OVERVIEW = {}

function OVERVIEW:Init()
    self:DockPadding(S(16), S(16), S(16), S(16))

    local hero = vgui.Create("Panel", self)
    hero:Dock(TOP)
    hero:SetTall(S(260))
    hero:DockMargin(0, 0, 0, S(10))

    local model = ModelStage(hero)

    local function GoTo(tab)
        local f = MVPPlus.MenuFrame
        if IsValid(f) and IsValid(f.Sidebar) then f.Sidebar:SetActive(tab) end
    end
    local editSB = Button(hero, "Edit scoreboard name", "secondary", function() GoTo(2) end, BUTTON)
    local editChat = Button(hero, "Edit chat name", "secondary", function() GoTo(3) end, BUTTON)

    hero.PerformLayout = function(s, w, h)
        local mw = S(200)
        model:SetPos(S(12), S(12))
        model:SetSize(mw, h - S(24))
        s.TextX = S(12) + mw + S(28)
        s.Font, s.Text = FitName(MyName(), S(54), S(24), w - s.TextX - S(24))
        local bw = math.min(S(200), math.floor((w - s.TextX - S(34)) / 2))
        editSB:SetPos(s.TextX, h - S(24) - S(38))
        editSB:SetSize(bw, S(38))
        editChat:SetPos(s.TextX + bw + S(10), h - S(24) - S(38))
        editChat:SetSize(bw, S(38))
    end
    hero.Think = function(s)
        local d = MyData()
        if s.Sub and s.Ref == d and s.SubRef == MVPPlus.SubInfo then return end
        s.Ref, s.SubRef = d, MVPPlus.SubInfo
        s.Sub2 = SubscriptionLine(MVPPlus.SubInfo)
        local first = d and tonumber(d.firstSub)
        if not first or first <= 0 then
            s.Sub = "MVP+ member"
            return
        end
        local n = math.max(1, math.floor((os.time() - first) / 2592000) + 1)
        s.Sub = "MVP+ member since " .. os.date("%B %Y", first) .. ", " .. n .. (n == 1 and " month active" or " months active")
    end
    hero.Paint = function(s, w, h)
        PaintCard(w, h)
        local x = s.TextX or S(240)
        local pw = TextW("MVP+", jf(14)) + S(18)
        draw.RoundedBox(S(5), x, S(30), pw, S(24), C.Accent)
        draw.SimpleText("MVP+", jf(14), x + pw / 2, S(42), C.Text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        if s.Font then
            local st, ctx = SavedStyle(1), 1
            if Plain(st) and not Plain(SavedStyle(2)) then st, ctx = SavedStyle(2), 2 end
            local mode, eff, c1, c2, face = Look(st, ctx)
            MVPPlus.DrawText(s.Text, x, S(98), mode, eff, c1, c2, 0, 1, s.Font, face, w - x - S(24))
        end
        if s.Sub then
            draw.SimpleText(Fit(s.Sub, jf(16), w - x - S(24)), jf(16), x, S(134), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end
        if s.Sub2 then
            draw.SimpleText(Fit(s.Sub2, jf(16), w - x - S(24)), jf(16), x, S(158), C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end
    end

    local row = vgui.Create("Panel", self)
    row:Dock(FILL)
    local left = StyleCard(row, 1)
    local right = StyleCard(row, 2)
    row.PerformLayout = function(s, w, h)
        local cw = math.floor((w - S(10)) / 2)
        left:SetPos(0, 0)
        left:SetSize(cw, h)
        right:SetPos(cw + S(10), 0)
        right:SetSize(w - cw - S(10), h)
    end
end

vgui.Register("MVPPlus.Menu.Overview", OVERVIEW, "Panel")

local EMOJI_CATS = {}
for i, name in ipairs({ "People", "Nature", "Food", "Activities", "Travel", "Objects", "Symbols", "Flags", "Custom" }) do
    EMOJI_CATS[i] = { key = tostring(i), name = name }
end

local emojiCache
local emojiMats = {}

local function EmojiCats()
    if emojiCache then return emojiCache end
    local cats = {}
    for _, d in ipairs(EMOJI_CATS) do cats[d.key] = {} end
    for name, info in pairs(scb and scb.emojis or {}) do
        if isstring(name) and #name <= 32 and string.match(name, "^[%w_]+$") and isstring(info) and info ~= "" then
            if scb.is_custom_emoji and scb.is_custom_emoji(info) then
                if string.sub(info, 1, 4) ~= "http" then
                    cats["9"][#cats["9"] + 1] = { name = name, info = info, sort = name }
                end
            else
                local list = cats[string.sub(info, 1, 1)]
                if list then list[#list + 1] = { name = name, info = info, sort = tonumber(string.sub(info, 2)) or 0 } end
            end
        end
    end
    for _, list in pairs(cats) do
        table.sort(list, function(a, b)
            if isnumber(a.sort) and isnumber(b.sort) then return a.sort < b.sort end
            return tostring(a.sort) < tostring(b.sort)
        end)
    end
    emojiCache = cats
    return cats
end

hook.Add("SCB.EmojisModified", "MVPPlus.RankEmojiCache", function()
    emojiCache = nil
end)

local function EmojiMat(entry)
    local m = emojiMats[entry.name]
    if m == nil then
        local custom = scb and scb.is_custom_emoji and scb.is_custom_emoji(entry.info)
        m = Material(custom and entry.info or ("scb/emojis/" .. entry.name .. ".png"), "smooth")
        if not m or m:IsError() then m = false end
        emojiMats[entry.name] = m
    end
    return m or nil
end

local EMOJI = Saver({})

function EMOJI:Init()
    self:DockPadding(S(16), S(16), S(16), S(16))
    local page = self
    self.DataRef = MyData()
    self.Baseline = self:ReadSaved(self.DataRef)
    self.Draft = self.Baseline
    self.Cat = "1"
    self.Query = ""

    self:Footer("Remove", function() page.Draft = false end)

    local prev = Card(self, TOP, S(12), S(12), S(12), S(12))
    prev:SetTall(S(116))
    prev:DockMargin(0, 0, 0, S(10))
    Kicker(prev, "Preview", function()
        if page.Draft then return ":" .. page.Draft .. ":" end
        return "Tag default"
    end)
    local stage = Stage(prev)
    local ctx = ChatContext(stage, function() return SavedStyle(2) end, function() return page.Draft end)
    stage.PerformLayout = function(s, w, h)
        ctx:SetPos(S(16), math.floor((h - ctx:GetTall()) / 2))
        ctx:SetWide(w - S(32))
    end

    local card = Card(self, FILL, S(12), S(12), S(6), S(12))
    local cats = EmojiCats()
    local items = {}
    for _, d in ipairs(EMOJI_CATS) do
        if #(cats[d.key] or {}) > 0 then items[#items + 1] = { id = d.key, label = d.name } end
    end

    local grid, scroll
    local cell, gap, top0 = S(40), S(6), S(28)

    local pills = FlowPills(card, items, function() return page.Query == "" and page.Cat or nil end, function(id)
        page.Cat = id
        page.Query = ""
        if page.Search:GetText() ~= "" then page.Search:SetText("") end
        grid:Load()
        scroll:GetVBar():SetScroll(0)
    end)
    pills:DockMargin(0, 0, S(6), S(10))

    local search = vgui.Create("XeninUI.TextEntry", card)
    search:Dock(TOP)
    search:SetTall(S(36))
    search:DockMargin(0, 0, S(6), S(10))
    search:SetFont(jf(15))
    search:SetBackgroundColor(XeninUI.Theme.Background)
    search:SetPlaceholder("Search emojis")
    search:SetUpdateOnType(true)
    search.OnValueChange = function(s, text)
        page.Query = string.lower(string.Trim(text or ""))
        grid:Load()
        scroll:GetVBar():SetScroll(0)
    end
    self.Search = search

    scroll = vgui.Create("XeninUI.ScrollPanel", card)
    scroll:Dock(FILL)

    grid = vgui.Create("Panel")
    scroll:AddItem(grid)
    grid:Dock(TOP)
    grid:DockMargin(0, 0, S(6), 0)
    grid.List = {}
    grid.Title = ""
    grid.Count = ""
    grid.Cols = 1

    grid.Load = function(s)
        local all = EmojiCats()
        if page.Query ~= "" then
            local out = {}
            for _, d in ipairs(EMOJI_CATS) do
                for _, e in ipairs(all[d.key] or {}) do
                    if string.find(e.name, page.Query, 1, true) then out[#out + 1] = e end
                end
            end
            table.sort(out, function(a, b) return a.name < b.name end)
            s.List, s.Title = out, "Results"
        else
            s.List = all[page.Cat] or {}
            for _, d in ipairs(EMOJI_CATS) do
                if d.key == page.Cat then s.Title = d.name end
            end
        end
        local n = #s.List
        s.Count = n == 0 and "No emojis" or (n .. (n == 1 and " emoji" or " emojis"))
        s:InvalidateLayout()
    end

    grid.PerformLayout = function(s, w, h)
        s.Cols = math.max(1, math.floor((w + gap) / (cell + gap)))
        local rows = math.ceil(#s.List / s.Cols)
        local want = top0 + math.max(rows * (cell + gap) - gap, #s.List == 0 and S(80) or 0)
        if s:GetTall() ~= want then s:SetTall(want) end
    end

    grid.CellAt = function(s, mx, my)
        if my < top0 then return nil end
        local c = math.floor(mx / (cell + gap))
        local r = math.floor((my - top0) / (cell + gap))
        if c < 0 or c >= s.Cols then return nil end
        if mx - c * (cell + gap) > cell or (my - top0) - r * (cell + gap) > cell then return nil end
        local i = r * s.Cols + c + 1
        return s.List[i] and i or nil
    end

    grid.Rows = function(s, top, bottom)
        return math.max(0, math.floor((top - top0) / (cell + gap))), math.floor((bottom - top0) / (cell + gap))
    end

    grid.Think = function(s)
        local top = -scroll:GetCanvas():GetY()
        s.ViewTop, s.ViewBottom = top, top + scroll:GetTall()
        s.Hover = s:IsHovered() and s:CellAt(s:CursorPos()) or nil
        s:SetCursor(s.Hover and "hand" or "arrow")
        local budget = 24
        local r0, r1 = s:Rows(s.ViewTop, s.ViewBottom)
        for r = r0, r1 do
            for c = 0, s.Cols - 1 do
                local e = s.List[r * s.Cols + c + 1]
                if e and emojiMats[e.name] == nil then
                    EmojiMat(e)
                    budget = budget - 1
                    if budget <= 0 then return end
                end
            end
        end
    end

    grid.OnMousePressed = function(s, code)
        if code ~= MOUSE_LEFT then return end
        local i = s:CellAt(s:CursorPos())
        if not i then return end
        surface.PlaySound("UI/buttonclick.wav")
        page.Draft = s.List[i].name
    end

    grid.Paint = function(s, w, h)
        Kick(s.Title, 0, S(11))
        draw.SimpleText(s.Count, jf(14), w, S(11), C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        if #s.List == 0 then
            draw.SimpleText("No emojis match", jf(16), w / 2, top0 + S(40), C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            return
        end
        local r0, r1 = s:Rows(s.ViewTop or 0, s.ViewBottom or h)
        local rr = S(6)
        for r = r0, r1 do
            for c = 0, s.Cols - 1 do
                local i = r * s.Cols + c + 1
                local e = s.List[i]
                if not e then break end
                local x, y = c * (cell + gap), top0 + r * (cell + gap)
                local sel = page.Draft == e.name
                draw.RoundedBox(rr, x, y, cell, cell, sel and C.Accent or C.Row)
                if not sel and s.Hover == i then Overlay(rr, x, y, cell, cell, 1, 10) end
                local m = emojiMats[e.name]
                if m then
                    surface.SetMaterial(m)
                    surface.SetDrawColor(255, 255, 255, 255)
                    surface.DrawTexturedRect(x + S(6), y + S(6), cell - S(12), cell - S(12))
                end
            end
        end
    end

    grid:Load()
end

function EMOJI:ReadSaved(data)
    local e = data and data.rankEmoji
    return isstring(e) and e ~= "" and e or false
end

function EMOJI:Snapshot() return self.Draft or false end
function EMOJI:Same(a, b) return (a or false) == (b or false) end
function EMOJI:ResetDraft() self.Draft = self.Baseline end
function EMOJI:Dirty() return (self.Draft or false) ~= (self.Baseline or false) end
function EMOJI:LeftEnabled() return self.Draft and true or false end

function EMOJI:Send()
    net.Start("MVPPlus.SaveData")
    net.WriteUInt(3, 2)
    net.WriteString(self.Draft or "")
    net.SendToServer()
end

vgui.Register("MVPPlus.Menu.Emoji", EMOJI, "Panel")

local TABS = {
    { "Overview", "Your membership", "MVPPlus.Menu.Overview", "mty_evt_star" },
    { "Scoreboard", "Your scoreboard name", "MVPPlus.Menu.Scoreboard", "mty_evt_group" },
    { "Chat", "Your name in chat", "MVPPlus.Menu.Chat", "mty_evt_comments" },
    { "Rank Emoji", "Emoji by your tag", "MVPPlus.Menu.Emoji", "mty_evt_heart" },
}

local FRAME = {}

function FRAME:Init()
    self:SetSize(math.min(ScrW() - S(80), S(1180)), math.min(ScrH() - S(80), S(860)))
    self:Center()
    self:MakePopup()
    self:SetTitle("MUTINY MVP+")
    self:SetAlpha(0)
    self:AlphaTo(255, 0.18, 0)

    self.Sidebar = self:Add("XeninUI.SidebarV2F4")
    self.Sidebar:Dock(LEFT)
    self.Sidebar:SetWide(S(200))

    self.Body = self:Add("Panel")
    self.Body:Dock(FILL)
    self.Sidebar:SetBody(self.Body)

    for _, tab in ipairs(TABS) do
        self.Sidebar:CreatePanel(tab[1], tab[2], tab[3], tab[4], { colors = { Color(158, 53, 210), Color(109, 77, 213) } })
    end
end

function FRAME:PerformLayout(w, h)
    if self.BaseClass.PerformLayout then self.BaseClass.PerformLayout(self, w, h) end
    if not IsValid(self.Sidebar) then return end
    local widest = 0
    for _, btn in ipairs(self.Sidebar.Sidebar or {}) do
        local nameW = TextW(btn.Name, "XeninUI.SidebarV2.Name")
        local descW = TextW(btn.Desc, btn.DescFont or "XeninUI.SidebarV2.Desc")
        widest = math.max(widest, math.max(nameW, descW) + 8 + (btn.Icon and 68 or 0))
    end
    local want = math.max(S(200), widest)
    if self.Sidebar:GetWide() ~= want then self.Sidebar:SetWide(want) end
end

function FRAME:Think()
    if self.BaseClass.Think then self.BaseClass.Think(self) end
    if gui.IsGameUIVisible() and self:IsVisible() then
        gui.HideGameUI()
        self:Remove()
    end
end

function FRAME:OnRemove()
    if self.BaseClass.OnRemove then self.BaseClass.OnRemove(self) end
    if MVPPlus.MenuFrame == self then MVPPlus.MenuFrame = nil end
end

vgui.Register("MVPPlus.Menu", FRAME, "XeninUI.Frame")

local function OpenMenu(tab)
    if IsValid(MVPPlus.Frame) then MVPPlus.Frame:Remove() end
    if IsValid(MVPPlus.MenuFrame) then MVPPlus.MenuFrame:Remove() end
    for _, n in ipairs({ 13, 14, 15, 16, 18 }) do jf(n) end
    local frame = vgui.Create("MVPPlus.Menu")
    MVPPlus.MenuFrame = frame
    frame.Sidebar:SetActive(tab or 1)
    net.Start("MVPPlus.SubInfo")
    net.WriteBool(true)
    net.SendToServer()
end

net.Receive("MVPPlus.SubInfo", function()
    MVPPlus.SubInfo = { renews = net.ReadUInt(32), ends = net.ReadUInt(32) }
end)

hook.Add("OnScreenSizeChanged", "MVPPlus.Menu.Scale", function()
    local f = MVPPlus.MenuFrame
    if not IsValid(f) then return end
    local tab = IsValid(f.Sidebar) and f.Sidebar.Active or 1
    f:Remove()
    timer.Simple(0, function() OpenMenu(tab) end)
end)

net.Receive("MVPPlus.OpenMenu", function() OpenMenu() end)
concommand.Add("mvpplus_menu", function() OpenMenu() end)

net.Receive("MVPPlus.RequireMVP", function()
    if IsValid(MVPPlus.RequireMVPPopup) then
        MVPPlus.RequireMVPPopup:Remove()
    end

    local popup = vgui.Create("XeninUI.Popup")
    MVPPlus.RequireMVPPopup = popup
    popup:SetAlpha(0)
    popup:AlphaTo(255, 0.15)
    popup:SetSize(ScrW(), ScrH())
    popup:SetBackgroundWidth(480)
    popup:SetBackgroundHeight(260)
    popup:SetTitle("MVP+ Upgrade Failed")
    popup:MakePopup()

    local msg = vgui.Create("DLabel", popup.background)
    msg:SetPos(20, 55)
    msg:SetSize(440, 130)
    msg:SetWrap(true)
    msg:SetAutoStretchVertical(true)
    msg:SetFont("MVPPlus.Body")
    msg:SetTextColor(Color(220, 220, 220))
    msg:SetText("MVP+ requires an existing MVP rank. Your purchase was not applied.\n\nOpen a ticket at discord.gg/mutiny and our staff will sort you out.")

    local copyBtn = vgui.Create("XeninUI.ButtonV2", popup.background)
    copyBtn:SetPos(60, 205)
    copyBtn:SetSize(180, 38)
    copyBtn:SetText("Copy Discord Link")
    copyBtn:SetFont("MVPPlus.Btn")
    copyBtn:SetRoundness(6)
    copyBtn:SetSolidColor(XeninUI.Theme.Accent or Color(88, 101, 242))
    copyBtn.DoClick = function()
        SetClipboardText("https://discord.gg/mutiny")
        notification.AddLegacy("Copied discord.gg/mutiny", NOTIFY_GENERIC, 3)
        surface.PlaySound("buttons/button9.wav")
    end

    local closeBtn = vgui.Create("XeninUI.ButtonV2", popup.background)
    closeBtn:SetPos(260, 205)
    closeBtn:SetSize(160, 38)
    closeBtn:SetText("Close")
    closeBtn:SetFont("MVPPlus.Btn")
    closeBtn:SetRoundness(6)
    closeBtn:SetSolidColor(XeninUI.Theme.Red)
    closeBtn.DoClick = function()
        popup:AlphaTo(0, 0.15, nil, function()
            if IsValid(popup) then popup:Remove() end
        end)
    end
end)

if IsValid(LocalPlayer()) then
    net.Start("MVPPlus.SubInfo")
    net.WriteBool(false)
    net.SendToServer()
end

MVPPlus.MenuVersion = 2026101301

