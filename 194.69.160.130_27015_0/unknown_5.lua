-- oink.industries
-- lua source: mutiny/reports.player
local R = MutinyReports
local N = R.Net
local CL = R.Client
local C = R.C
local UI = MutinyUI

local S, jf, Fit, Hover, Button = UI.S, UI.Font, UI.Fit, UI.Hover, UI.Button
local IsValid, ipairs, CurTime, RealTime = IsValid, ipairs, CurTime, RealTime
local draw, surface, net, math, string, table = draw, surface, net, math, string, table
local LEFT_A, RIGHT_A, CENTER_A, TOP_A = TEXT_ALIGN_LEFT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP

local PL = R.Player or {}
R.Player = PL

local M = {}

local WASH = Color(255, 255, 255, 0)
local FULL = "You have " .. R.MaxPerPlayer .. " open reports"

local function wash(a)
    WASH.a = 8 * a
    return WASH
end

local function section(parent, text, right)
    local p = vgui.Create("Panel", parent)
    p:Dock(TOP)
    p:SetTall(S(22))
    p:DockMargin(0, 0, 0, S(4))
    p.Paint = function(s, w, h)
        draw.SimpleText(text, jf(14), 0, h / 2, C.Muted, LEFT_A, CENTER_A)
        if right then draw.SimpleText(right(s), jf(14), w, h / 2, C.Muted, RIGHT_A, CENTER_A) end
    end
    return p
end

local function entry(parent, placeholder, multi)
    local e = vgui.Create("XeninUI.TextEntry", parent)
    e:SetBackgroundColor(XeninUI.Theme.Background)
    e:SetRounded(S(6))
    e:SetPlaceholder(placeholder)
    e:SetFont(jf(15))
    e.textentry:DockMargin(S(12), S(6), S(12), S(6))
    if multi then e:SetMultiLine(true) end
    return e
end

local function pill(parent, text, active, onClick)
    local b = vgui.Create("DButton", parent)
    b:SetText("")
    b:SetCursor("hand")
    b.Text = text
    surface.SetFont(jf(14))
    b:SetSize(surface.GetTextSize(text) + S(28), S(32))
    b.Paint = function(s, w, h)
        local on = active()
        draw.RoundedBox(h / 2, 0, 0, w, h, on and C.Accent or XeninUI.Theme.Background)
        if not on and s:IsHovered() then draw.RoundedBox(h / 2, 0, 0, w, h, C.Hover) end
        draw.SimpleText(s.Text, jf(14), w / 2, h / 2, on and C.Text or C.Second, CENTER_A, CENTER_A)
    end
    b.DoClick = onClick
    return b
end

local function flow(parent, gap)
    local p = vgui.Create("Panel", parent)
    p.PerformLayout = function(s, w)
        local x, y, rowH = 0, 0, 0
        for _, c in ipairs(s:GetChildren()) do
            local cw, ch = c:GetWide(), c:GetTall()
            if x > 0 and x + cw > w then
                x = 0
                y = y + rowH + gap
                rowH = 0
            end
            c:SetPos(x, y)
            x = x + cw + gap
            rowH = math.max(rowH, ch)
        end
        local tall = y + rowH
        if s:GetTall() ~= tall then s:SetTall(tall) end
    end
    return p
end

local function mineRow(parent, r)
    local row = vgui.Create("Panel", parent)
    row:Dock(TOP)
    row:SetTall(S(54))
    row:DockMargin(0, 0, 0, S(6))
    row.R = r
    local cancel = Button(row, "Cancel", "well", function(s)
        if s.Sent then return end
        s.Sent = true
        s:SetKind("disabled")
        net.Start(N.Close)
        net.WriteUInt(r.id, 32)
        net.WriteUInt(0, 4)
        net.WriteString("")
        net.SendToServer()
    end)
    cancel:Dock(RIGHT)
    cancel:DockMargin(0, S(10), S(10), S(10))
    cancel:SetWide(S(96))
    row.Paint = function(s, w, h)
        draw.RoundedBox(S(6), 0, 0, w, h, C.Row)
        local secs = R.Now() - s.R.created
        if secs ~= s.Secs then
            s.Secs = secs
            s.Status = s.R.claimer ~= "" and (s.R.claimer .. (s.R.sit and " has you in a sit" or " is handling it")) or ("Waiting " .. R.Duration(secs))
        end
        if s.FitW ~= w then
            s.FitW = w
            s.Top = Fit("Against " .. s.R.reported, jf(16), w * 0.5)
            s.Sub = Fit(R.Reasons[s.R.reason] or "Other", jf(13), w * 0.5)
        end
        draw.SimpleText(s.Top, jf(16), S(14), h / 2 - S(9), C.Body, LEFT_A, CENTER_A)
        draw.SimpleText(s.Sub, jf(13), S(14), h / 2 + S(10), C.Muted, LEFT_A, CENTER_A)
        draw.SimpleText(s.Status, jf(14), w - S(120), h / 2, s.R.claimer ~= "" and C.Green or C.Amber, RIGHT_A, CENTER_A)
    end
    return row
end

local function fillMine(f)
    local box = f.MineBox
    if not IsValid(box) then return end
    box:Clear()
    local list = CL.mine
    if #list == 0 then
        box:SetTall(0)
        box:DockMargin(0, 0, 0, 0)
        return
    end
    section(box, "YOUR OPEN REPORTS", function() return #CL.mine .. " of " .. R.MaxPerPlayer end)
    for _, r in ipairs(list) do mineRow(box, r) end
    box:SetTall(S(26) + #list * S(60))
    box:DockMargin(0, 0, 0, S(10))
end

local function targetRow(f, list, entryData)
    local row = vgui.Create("DButton")
    list:Add(row)
    row:SetText("")
    row:Dock(TOP)
    row:SetTall(S(42))
    row:DockMargin(0, 0, S(6), S(4))
    row.D = entryData
    if entryData.sid ~= R.OTHER then
        local av = vgui.Create("XeninUI.Avatar", row)
        av:SetVertices(90)
        av:SetPos(S(8), S(7))
        av:SetSize(S(28), S(28))
        av:SetMouseInputEnabled(false)
        if IsValid(entryData.ply) then av:SetPlayer(entryData.ply, 64) end
    end
    row.Paint = function(s, w, h)
        local on = f.Target == s.D.sid
        local A = Hover(s, s:IsHovered(), 12)
        draw.RoundedBox(S(6), 0, 0, w, h, on and C.Accent or C.Row)
        if s.FitW ~= w then
            s.FitW = w
            s.Name = Fit(s.D.name, jf(15), w * 0.6)
        end
        local x = s.D.sid == R.OTHER and S(14) or S(46)
        draw.SimpleText(s.Name, jf(15), x, h / 2, on and C.Text or C.Body, LEFT_A, CENTER_A)
        if s.D.tag then draw.SimpleText(s.D.tag, jf(13), w - S(12), h / 2, on and C.Text or C.Muted, RIGHT_A, CENTER_A) end
        if A > 0.01 and not on then draw.RoundedBox(S(6), 0, 0, w, h, wash(A)) end
    end
    row.DoClick = function(s)
        f.Target = s.D.sid
        f.TargetName = s.D.name
    end
    return row
end

local function fillTargets(f)
    local list = f.TargetList
    list:Clear()
    local q = string.lower(string.Trim(f.Query or ""))
    local me = LocalPlayer()
    local rows = {}
    for _, ply in ipairs(player.GetAll()) do
        if ply ~= me and (q == "" or string.find(string.lower(ply:Nick()), q, 1, true)) then
            local sid = ply:SteamID64()
            local tag = sid == f.Killer and "Killed you last" or sid == f.Arrester and "Arrested you last" or team.GetName(ply:Team())
            rows[#rows + 1] = { sid = sid, name = ply:Nick(), ply = ply, tag = tag, first = (sid == f.Killer or sid == f.Arrester) and 0 or 1 }
        end
    end
    table.sort(rows, function(a, b)
        if a.first ~= b.first then return a.first < b.first end
        return string.lower(a.name) < string.lower(b.name)
    end)
    for _, d in ipairs(rows) do targetRow(f, list, d) end
    targetRow(f, list, { sid = R.OTHER, name = "Someone not on this list", tag = "Explain below" })
end

local function submit(f)
    if f.Sent or not f.Target or not f.Reason then return end
    f.Sent = true
    net.Start(N.Submit)
    net.WriteString(f.Target)
    net.WriteUInt(f.Reason, 8)
    net.WriteString(string.Trim(f.Comment:GetText() or ""):sub(1, R.CommentMax))
    net.SendToServer()
    f:Remove()
end

local function pickAuto(f, reason)
    local kind = R.AutoTarget[reason]
    if f.Target or not kind then return end
    local sid = kind == "killer" and f.Killer or f.Arrester
    local ply = sid and sid ~= "" and player.GetBySteamID64(sid)
    if IsValid(ply) then
        f.Target = sid
        f.TargetName = ply:Nick()
    end
end

local function Form(prefill)
    if IsValid(PL.frame) then PL.frame:Remove() end
    prefill = prefill or {}

    local f = vgui.Create("XeninUI.Frame")
    PL.frame = f
    f.Killer = prefill.killer ~= "" and prefill.killer or nil
    f.Arrester = prefill.arrester ~= "" and prefill.arrester or nil
    f:SetSize(math.min(S(640), ScrW() - S(40)), math.min(S(820), ScrH() - S(40)))
    f.MutinyMinSize = { S(600), S(640) }
    f:Center()
    f:SetTitle("Report a player")
    f:MakePopup()
    f:SetAlpha(0)
    f:AlphaTo(255, 0.18, 0)
    f.OnRemove = function(s) if PL.frame == s then PL.frame = nil end end

    local body = f:Add("Panel")
    body:Dock(FILL)
    body:DockPadding(S(16), S(14), S(16), S(16))

    local box = vgui.Create("Panel", body)
    box:Dock(TOP)
    f.MineBox = box
    fillMine(f)

    local bar = vgui.Create("Panel", body)
    bar:Dock(BOTTOM)
    bar:SetTall(S(40))
    bar:DockMargin(0, S(10), 0, 0)
    local cancel = Button(bar, "Cancel", "secondary", function() f:Remove() end)
    cancel:Dock(LEFT)
    cancel:SetWide(S(130))
    local send = Button(bar, "Send report", "disabled", function() submit(f) end)
    send:Dock(FILL)
    send:DockMargin(S(8), 0, 0, 0)
    send.Think = function(s)
        local full = #CL.mine >= R.MaxPerPlayer
        local label, kind
        if full then
            label, kind = FULL, "disabled"
        elseif not f.Target then
            label, kind = "Pick who you are reporting", "disabled"
        elseif not f.Reason then
            label, kind = "Pick a reason", "disabled"
        else
            label, kind = "Send report", "confirm"
        end
        if s.Label ~= label then s.Label = label end
        if s.Kind ~= kind then s:SetKind(kind) end
    end

    local form = vgui.Create("Panel", body)
    form:Dock(FILL)
    form:DockPadding(S(14), S(14), S(8), S(14))
    form.Paint = function(s, w, h) draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar) end

    section(form, "WHO ARE YOU REPORTING", function()
        return f.TargetName and Fit(f.TargetName, jf(14), S(260)) or ""
    end):DockMargin(0, 0, S(6), S(4))

    local search = entry(form, "Search players")
    search:Dock(TOP)
    search:SetTall(S(38))
    search:DockMargin(0, 0, S(6), S(8))
    search:SetUpdateOnType(true)
    search.OnValueChange = function(s, text)
        f.Query = text
        fillTargets(f)
    end

    local comment = entry(form, "Times, names, what you saw. Staff read this first.", true)
    comment:Dock(BOTTOM)
    comment:SetTall(S(104))
    comment:DockMargin(0, 0, S(6), 0)

    local count = section(form, "WHAT HAPPENED", function()
        return #(f.Comment and f.Comment:GetText() or "") .. " / " .. R.CommentMax
    end)
    count:Dock(BOTTOM)
    count:DockMargin(0, 0, S(6), S(4))

    local reasons = flow(form, S(8))
    reasons:Dock(BOTTOM)
    reasons:DockMargin(0, 0, S(6), S(12))
    for i, name in ipairs(R.Reasons) do
        pill(reasons, name, function() return f.Reason == i end, function()
            f.Reason = i
            pickAuto(f, i)
        end)
    end

    local why = section(form, "REASON")
    why:Dock(BOTTOM)
    why:DockMargin(0, 0, S(6), S(6))

    local list = vgui.Create("XeninUI.ScrollPanel", form)
    list:Dock(FILL)
    list:DockMargin(0, 0, 0, S(12))
    f.TargetList = list
    fillTargets(f)
    comment:SetText(prefill.comment or "")
    comment.textentry.AllowInput = function(s)
        return #s:GetText() >= R.CommentMax
    end
    f.Comment = comment

    return f
end

local function Mine()
    return Form({})
end

local function Rate(id, name)
    if IsValid(PL.rate) then PL.rate:Remove() end
    local f = vgui.Create("XeninUI.Frame")
    PL.rate = f
    f.Value = 0
    f:SetSize(S(480), S(348))
    f:Center()
    f:SetTitle("Rate your sit")
    f:MakePopup()
    f:SetAlpha(0)
    f:AlphaTo(255, 0.18, 0)
    f.OnRemove = function(s) if PL.rate == s then PL.rate = nil end end

    local body = f:Add("Panel")
    body:Dock(FILL)
    body:DockPadding(S(16), S(14), S(16), S(16))

    local top = vgui.Create("Panel", body)
    top:Dock(TOP)
    top:SetTall(S(150))
    top:DockMargin(0, 0, 0, S(10))
    top.Paint = function(s, w, h)
        draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
        if s.FitW ~= w then
            s.FitW = w
            s.Title = Fit("How did " .. name .. " handle your report?", jf(18), w - S(32))
        end
        draw.SimpleText(s.Title, jf(18), w / 2, S(22), C.Text, CENTER_A, TOP_A)
    end

    local stars = vgui.Create("Panel", top)
    stars:SetSize(S(5 * 52), S(52))
    top.PerformLayout = function(s, w, h)
        stars:SetPos(w / 2 - stars:GetWide() / 2, S(62))
    end
    local hover = 0
    for i = 1, 5 do
        local b = vgui.Create("DButton", stars)
        b:SetText("")
        b:SetCursor("hand")
        b:SetPos((i - 1) * S(52), 0)
        b:SetSize(S(52), S(52))
        b.Paint = function(s, w, h)
            local lit = (hover > 0 and hover or f.Value) >= i
            R.Star(w / 2, h / 2, S(21), lit and C.Star or C.StarOff)
        end
        b.OnCursorEntered = function() hover = i end
        b.OnCursorExited = function() if hover == i then hover = 0 end end
        b.DoClick = function() f.Value = i end
    end

    local feedback = entry(body, "Anything to add? Optional")
    feedback:SetBackgroundColor(XeninUI.Theme.Navbar)
    feedback:Dock(TOP)
    feedback:SetTall(S(40))

    local bar = vgui.Create("Panel", body)
    bar:Dock(BOTTOM)
    bar:SetTall(S(40))
    local skip = Button(bar, "Skip", "secondary", function() f:Remove() end)
    skip:Dock(LEFT)
    skip:SetWide(S(130))
    local go = Button(bar, "Send rating", "disabled", function(s)
        if f.Value < 1 or f.Sent then return end
        f.Sent = true
        net.Start(N.Rate)
        net.WriteUInt(id, 32)
        net.WriteUInt(f.Value, 3)
        net.WriteString(string.Trim(feedback:GetText() or ""):sub(1, R.FeedbackMax))
        net.SendToServer()
        f:Remove()
    end)
    go:Dock(FILL)
    go:DockMargin(S(8), 0, 0, 0)
    go.Think = function(s)
        local kind = f.Value > 0 and "confirm" or "disabled"
        if s.Kind ~= kind then s:SetKind(kind) end
    end
    feedback.textentry.OnEnter = function() go:DoClick() end
    return f
end

function M.Refresh()
    if IsValid(PL.frame) then
        fillMine(PL.frame)
        PL.frame:InvalidateLayout(true)
    end
end

M.Form = Form
M.Mine = Mine
M.Rate = Rate

function M.Unload()
    if IsValid(PL.frame) then PL.frame:Remove() end
    if IsValid(PL.rate) then PL.rate:Remove() end
end

return M

