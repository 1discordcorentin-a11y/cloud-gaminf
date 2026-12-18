-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_economy/boosts/cl_paid.lua
MutinyBoosts = MutinyBoosts or {}
local B = MutinyBoosts

local IsValid = IsValid
local ipairs = ipairs
local math = math
local string = string
local surface = surface
local draw = draw
local net = net
local RealTime = RealTime

local C = {
    Text = Color(255, 255, 255),
    Body = Color(220, 220, 220),
    Second = Color(180, 180, 180),
    Muted = Color(150, 150, 150),
    Faint = Color(105, 105, 105),
    Red = Color(230, 58, 64),
    Money = Color(46, 204, 113),
    Link = Color(120, 205, 255),
    Chat = Color(235, 235, 235),
    Row = Color(49, 49, 49),
    RowSel = Color(56, 56, 56),
    Stage = Color(24, 24, 24),
    Track = Color(40, 40, 40),
}

local TONE = {
    drug2 = Color(190, 100, 235),
    drug4 = Color(190, 100, 235),
    printer2 = Color(90, 210, 130),
    printer4 = Color(90, 210, 130),
    bank2 = Color(240, 180, 60),
    bank4 = Color(240, 180, 60),
    fishing2 = Color(45, 200, 210),
    fishing4 = Color(45, 200, 210),
    challenge2 = Color(100, 180, 255),
    challenge4 = Color(100, 180, 255),
}

local TARGET = {
    drug2 = "DRUG SALES",
    drug4 = "DRUG SALES",
    printer2 = "PRINTERS OUTSIDE THE BANK",
    printer4 = "PRINTERS OUTSIDE THE BANK",
    bank2 = "BANK PRINTERS",
    bank4 = "BANK PRINTERS",
    fishing2 = "FISHING",
    fishing4 = "FISHING",
    challenge2 = "CHALLENGES",
    challenge4 = "CHALLENGES",
}

local NAMES = {
    drug2 = "2x Drug Boost",
    drug4 = "4x Drug Boost",
    printer2 = "2x Printer Boost",
    printer4 = "4x Printer Boost",
    bank2 = "2x Bank Boost",
    bank4 = "4x Bank Boost",
    fishing2 = "2x Fishing Boost",
    fishing4 = "4x Fishing Boost",
    challenge2 = "2x Challenge Boost",
    challenge4 = "4x Challenge Boost",
}

local FAMILY_TONE = {
    drug = Color(190, 100, 235),
    printers = Color(90, 210, 130),
    bank = Color(240, 180, 60),
    fishing = Color(45, 200, 210),
    challenge = Color(100, 180, 255),
}

setmetatable(TONE, { __index = function(_, id)
    for _, k in ipairs((MutinyBoosts.State or {}).kinds or {}) do
        if k.id == id then return FAMILY_TONE[k.family] end
    end
end })

local FAMILY_ORDER = { "printers", "bank", "drug", "fishing", "challenge" }

local UI = MutinyUI
local S, jf, Fit, Wrap, Num, Hover, Press = UI.S, UI.Font, UI.Fit, UI.Wrap, UI.Num, UI.Hover, UI.Press
local Pill, PillWidth, Strike, Button = UI.Pill, UI.PillWidth, UI.Strike, UI.Button

local function State()
    return B.State or { kinds = {}, fams = {}, mine = {}, now = os.time() }
end

local function ServerNow()
    return (State().now or os.time()) + (RealTime() - (B.StateAt or RealTime()))
end

local function Money(value)
    local cur = State().cur or "£"
    value = tonumber(value) or 0
    if math.floor(value) == value then return cur .. string.Comma(value) end
    return cur .. string.format("%.2f", value)
end

local function Duration(hours)
    hours = tonumber(hours) or 1
    if hours == 1 then return "1 hour" end
    if hours >= 48 and hours % 24 == 0 then return (hours / 24) .. " days" end
    return hours .. " hours"
end

local function Span(secs)
    secs = math.max(0, math.floor(secs))
    local h = math.floor(secs / 3600)
    local m = math.floor((secs % 3600) / 60)
    if h >= 48 then return math.floor(h / 24) .. " days" end
    if h > 0 then return h .. "h " .. m .. "m" end
    return math.max(1, m) .. "m"
end

local function Clock(secs)
    secs = math.max(0, math.floor(secs))
    local h = math.floor(secs / 3600)
    local m = math.floor((secs % 3600) / 60)
    local s = secs % 60
    if h > 0 then return string.format("%d:%02d:%02d", h, m, s) end
    return string.format("%d:%02d", m, s)
end

local function At(epoch)
    epoch = tonumber(epoch) or 0
    if epoch - ServerNow() > 18 * 3600 then return os.date("%a %H:%M", epoch) end
    return os.date("%H:%M", epoch)
end

local function KindName(id)
    for _, k in ipairs(State().kinds or {}) do
        if k.id == id then return k.name end
    end
    return NAMES[id] or "Boost"
end

local function Family(id)
    return (State().fams or {})[id]
end

local function Owned(kind, hours)
    local n = 0
    for _, t in ipairs(State().mine or {}) do
        if t.kind == kind and (hours == nil or t.hours == hours) then n = n + (t.n or 0) end
    end
    return n
end

local function TotalOwned()
    local n = 0
    for _, t in ipairs(State().mine or {}) do n = n + (t.n or 0) end
    return n
end

local function LiveRun(family)
    local f = Family(family)
    if not f then return end
    for _, r in ipairs(f.runs or {}) do
        if r.live then return r end
    end
end

local function PriceFor(k, hours)
    for _, p in ipairs(k.prices or {}) do
        if p.h == hours then return p end
    end
end

local function FromPrice(k)
    local best
    for _, p in ipairs(k.prices or {}) do
        if (p.pkg or 0) > 0 and (not best or p.price < best.price) then best = p end
    end
    return best
end

local function SelectedHours(frame, k)
    local h = frame.Hours[k.id]
    if h and PriceFor(k, h) then return h end
    for _, p in ipairs(k.prices or {}) do
        if Owned(k.id, p.h) > 0 then return p.h end
    end
    return k.prices[1] and k.prices[1].h or 1
end

local function Plan(k, hours)
    local f = Family(k.family) or {}
    local now = ServerNow()
    local tail, ahead, last = now, 0, nil

    for _, r in ipairs(f.runs or {}) do
        if (r.e or 0) > tail then
            tail = r.e
            last = r
        end
        ahead = ahead + 1
    end

    return {
        startsAt = tail,
        instant = ahead == 0 and not f.free,
        free = f.free,
        ahead = ahead,
        last = last,
        booked = math.max(0, tail - now),
        aheadMax = f.ahead or (72 * 3600),
        full = math.max(0, tail - now) + hours * 3600 > (f.ahead or (72 * 3600)),
        label = f.label or "boost",
    }
end

local function Request(open)
    net.Start("MutinyBoosts.Request")
    net.WriteBool(open == true)
    net.SendToServer()
end

local function Popup(title, height)
    local popW, popH = S(420), S(height or 280)

    local popup = vgui.Create("XeninUI.Popup")
    popup:SetAlpha(0)
    popup:AlphaTo(255, 0.15)
    popup:SetSize(ScrW(), ScrH())
    popup:SetBackgroundWidth(popW)
    popup:SetBackgroundHeight(popH)
    popup:SetTitle(title)
    popup:MakePopup()

    local body = vgui.Create("Panel", popup.background)
    body:SetPos(0, S(44))
    body:SetSize(popW, popH - S(44))
    body:DockPadding(S(16), S(6), S(16), S(14))

    local function Close()
        popup:AlphaTo(0, 0.15, nil, function()
            if IsValid(popup) then popup:Remove() end
        end)
    end

    return popup, body, Close
end

local function SummaryCard(body, k, leftLabel, leftValue, rightLabel, rightValue, rightCol, struck)
    local card = vgui.Create("Panel", body)
    card:Dock(TOP)
    card:SetTall(S(120))
    card.Paint = function(s, w, h)
        draw.RoundedBox(S(6), 0, 0, w, h, XeninUI.Theme.Background)
        draw.SimpleText(Fit(k.name, jf(20), w - S(24)), jf(20), w / 2, S(18), TONE[k.id] or C.Text, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
        draw.SimpleText(leftLabel, jf(14), S(16), S(56), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        Num(leftValue, jf(18), S(16), S(76), C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(rightLabel, jf(14), w - S(16), S(56), C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
        local rw = Num(rightValue, jf(18), w - S(16), S(76), rightCol or C.Body, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
        if struck then
            surface.SetFont(jf(14))
            local ow = surface.GetTextSize(struck)
            Strike(struck, jf(14), w - S(16) - rw - S(8) - ow, S(76) + S(11), C.Faint)
        end
    end
    return card
end

local function NoteLine(body, text, col)
    local line = vgui.Create("Panel", body)
    line:Dock(TOP)
    line:SetTall(S(40))
    line:DockMargin(0, S(8), 0, 0)
    line.Paint = function(s, w, h)
        local lines = Wrap(text, jf(14), w - S(4))
        for i = 1, math.min(#lines, 2) do
            draw.SimpleText(lines[i], jf(14), S(2), (i - 1) * S(19), col or C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end
    end
end

local function ConfirmStart(frame, k, hours)
    local plan = Plan(k, hours)
    local popup, body, Close = Popup("Start Boost")

    SummaryCard(body, k, "LENGTH", Duration(hours), "STARTS", plan.instant and "Now" or (plan.free and "After the event" or At(plan.startsAt)), plan.instant and C.Money or C.Body)

    local note = plan.instant and "Everyone on the server gets it and your name goes on the banner."
        or "It queues behind the boost that's running and starts on its own, even if you're offline."
    NoteLine(body, note)

    local buttons = vgui.Create("Panel", body)
    buttons:Dock(BOTTOM)
    buttons:SetTall(S(40))
    buttons:DockMargin(0, S(12), 0, 0)

    local cancel = Button(buttons, "Cancel", "secondary", Close)
    cancel:Dock(LEFT)
    cancel:SetWide(S(130))

    local confirm = Button(buttons, plan.instant and "Start for everyone" or "Queue it", "confirm", function(s)
        if s.Sent then return end
        s.Sent = true
        net.Start("MutinyBoosts.Start")
        net.WriteString(k.id)
        net.WriteUInt(hours, 8)
        net.SendToServer()
        Close()
    end)
    confirm:Dock(FILL)
    confirm:DockMargin(S(8), 0, 0, 0)
end

local function ConfirmBuy(frame, k, hours)
    local p = PriceFor(k, hours)
    if not p or (p.pkg or 0) <= 0 then return end

    local popup, body, Close = Popup("Buy Boost")

    SummaryCard(body, k, "LENGTH", Duration(hours), "PRICE", Money(p.price), C.Money, (p.was or 0) > 0 and Money(p.was) or nil)
    NoteLine(body, "Opens the store in the Steam overlay. Once you've paid it lands in Your Boosts, ready to start when you want.")

    local buttons = vgui.Create("Panel", body)
    buttons:Dock(BOTTOM)
    buttons:SetTall(S(40))
    buttons:DockMargin(0, S(12), 0, 0)

    local cancel = Button(buttons, "Cancel", "secondary", Close)
    cancel:Dock(LEFT)
    cancel:SetWide(S(130))

    local open = Button(buttons, "Open Store", "confirm", function()
        gui.OpenURL((State().store or "https://mutiny.tebex.io") .. "/checkout/packages/add/" .. p.pkg .. "/single")
        net.Start("MutinyBoosts.Buy")
        net.WriteString(k.id)
        net.WriteUInt(hours, 8)
        net.SendToServer()
        if IsValid(frame) then
            frame.Pending = { kind = k.id, hours = hours, base = Owned(k.id, hours), untilAt = RealTime() + 600 }
        end
        Close()
    end)
    open:Dock(FILL)
    open:DockMargin(S(8), 0, 0, 0)
end

local function IconBox(x, y, size, label, col)
    draw.RoundedBox(S(6), x, y, size, size, XeninUI.Theme.Background)
    if label and label ~= "" then
        draw.SimpleText(label, jf(18), x + size / 2, y + size / 2, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

local function MultLabel(name)
    local mult = string.match(tostring(name or ""), "^(%d+)x")
    return mult and (mult .. "x") or ""
end

local function RowBase(frame, list, isSelected, paint, onClick)
    local row = vgui.Create("DButton")
    list:Add(row)
    row:SetText("")
    row:Dock(TOP)
    row:SetTall(S(56))
    row:DockMargin(0, 0, S(6), S(6))
    row:SetCursor("hand")

    row.Paint = function(s, w, h)
        local sel = isSelected()
        local P = Press(s)
        local A = Hover(s, s:IsHovered() and not sel, 12)

        draw.RoundedBox(S(6), 0, P, w, h - P, sel and C.RowSel or C.Row)
        paint(s, w, h, P, sel)

        if not sel and A > 0.01 then
            draw.RoundedBox(S(6), 0, P, w, h - P, ColorAlpha(color_white, 8 * A))
        end
    end

    row.DoClick = onClick

    return row
end

local function LiveEntries()
    local out = {}
    for _, famId in ipairs(FAMILY_ORDER) do
        local f = Family(famId)
        if f then
            local live = LiveRun(famId)
            if live then
                out[#out + 1] = { family = famId, kind = live.kind, run = live }
            elseif f.free then
                out[#out + 1] = { family = famId, free = f.free, freeEnd = f.freeEnd }
            end
        end
    end
    return out
end

local function FirstKindOf(family)
    for _, k in ipairs(State().kinds or {}) do
        if k.family == family then return k end
    end
end

local function LiveRow(frame, list, entry)
    local kindId = entry.kind or (FirstKindOf(entry.family) or {}).id
    local tone = TONE[kindId] or C.Text
    local label = entry.run and MultLabel(KindName(entry.kind)) or MultLabel(entry.free)

    RowBase(frame, list, function() return false end, function(s, w, h, P)
        local iconSize = S(40)
        IconBox(S(8), P + (h - P - iconSize) / 2, iconSize, label, tone)

        local textX = S(8) + iconSize + S(12)
        local right = w - S(12)
        local now = ServerNow()

        if entry.run then
            local clock = Clock(entry.run.e - now)
            Num(clock, jf(16), right, P + h / 2, tone, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            surface.SetFont(jf(16))
            right = right - surface.GetTextSize(clock) - S(12)
            draw.SimpleText(Fit(KindName(entry.kind), jf(15), right - textX), jf(15), textX, P + S(10), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            draw.SimpleText(Fit("by " .. tostring(entry.run.by or "someone"), jf(13), right - textX), jf(13), textX, P + S(31), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        else
            local tail = entry.freeEnd and entry.freeEnd > now and Clock(entry.freeEnd - now) or "Until restart"
            local tailFont = entry.freeEnd and jf(16) or jf(14)
            Num(tail, tailFont, right, P + h / 2, entry.freeEnd and tone or C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            surface.SetFont(tailFont)
            right = right - surface.GetTextSize(tail) - S(12)
            draw.SimpleText(Fit(entry.free, jf(15), right - textX), jf(15), textX, P + S(10), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            draw.SimpleText("Free event", jf(13), textX, P + S(31), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end
    end, function()
        local k = entry.kind and B.FindKind(entry.kind) or FirstKindOf(entry.family)
        if k then frame:Select(k.id) end
    end)
end

function B.FindKind(id)
    for _, k in ipairs(State().kinds or {}) do
        if k.id == id then return k end
    end
end

local function BoostRow(frame, list, k)
    local tone = TONE[k.id] or C.Text

    RowBase(frame, list, function() return frame.KindId == k.id end, function(s, w, h, P, sel)
        local iconSize = S(40)
        IconBox(S(8), P + (h - P - iconSize) / 2, iconSize, k.mult .. "x", tone)

        local cy = P + h / 2
        local right = w - S(12)
        local own = Owned(k.id)
        local live = LiveRun(k.family)

        if own > 0 then
            local text = own .. " READY"
            right = right - Pill(right - PillWidth(text), cy - S(10), text, C.Money, true) - S(8)
        else
            local from = FromPrice(k)
            local text = from and ("from " .. Money(from.price)) or "Soon"
            Num(text, jf(15), right, cy, from and C.Money or C.Faint, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            surface.SetFont(jf(15))
            right = right - surface.GetTextSize(text) - S(10)
        end

        if live and live.kind == k.id then
            right = right - Pill(right - PillWidth("LIVE"), cy - S(10), "LIVE", tone, false) - S(8)
        end

        local textX = S(8) + iconSize + S(12)
        draw.SimpleText(Fit(k.name, jf(16), math.max(S(60), right - textX - S(6))), jf(16), textX, cy, sel and C.Text or C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end, function()
        frame:Select(k.id)
    end)
end

local function ListSignature()
    local parts = {}
    for _, e in ipairs(LiveEntries()) do
        parts[#parts + 1] = e.family .. ":" .. tostring(e.kind or e.free)
    end
    for _, k in ipairs(State().kinds or {}) do parts[#parts + 1] = k.id end
    return table.concat(parts, ",")
end

local function BuildList(frame)
    local list = frame.List
    list:Clear()

    local live = LiveEntries()
    local first = true

    if #live > 0 then
        UI.Section(list, "LIVE NOW", nil, true, C.Muted)
        first = false
        for _, entry in ipairs(live) do LiveRow(frame, list, entry) end
    end

    UI.Section(list, "BOOSTS", "For the whole server", first, C.Muted)
    for _, k in ipairs(State().kinds or {}) do BoostRow(frame, list, k) end

    frame.ListSig = ListSignature()
end

local function BuildOptions(frame)
    local options = frame.Options
    options:Clear()

    local base = B.FindKind(frame.KindId)
    if not base then return end

    for _, option in ipairs(base.prices or {}) do
        local hours = option.h
        local tile = vgui.Create("DButton", options)
        tile:SetText("")
        tile:SetCursor("hand")

        tile.Paint = function(s, w, h)
            local k = B.FindKind(frame.KindId) or base
            local p = PriceFor(k, hours) or option
            local sel = SelectedHours(frame, k) == p.h
            local P = Press(s)
            local A = Hover(s, s:IsHovered() and not sel, 12)

            draw.RoundedBox(S(6), 0, P, w, h - P, sel and C.RowSel or C.Row)
            draw.SimpleText(Duration(p.h), jf(16), S(12), P + S(9), sel and C.Text or C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

            if (p.pkg or 0) > 0 then
                local x = S(12)
                x = x + Num(Money(p.price), jf(15), x, P + S(32), C.Money, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP) + S(8)
                if (p.was or 0) > 0 then Strike(Money(p.was), jf(13), x, P + S(41), C.Faint) end
            else
                draw.SimpleText("Coming soon", jf(14), S(12), P + S(33), C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            end

            local own = Owned(k.id, p.h)
            if own > 0 then
                local text = own .. " READY"
                Pill(w - S(10) - PillWidth(text), P + S(31), text, C.Money, true)
            end

            if not sel and A > 0.01 then
                draw.RoundedBox(S(6), 0, P, w, h - P, ColorAlpha(color_white, 8 * A))
            end
        end

        tile.DoClick = function()
            frame.Hours[base.id] = hours
        end
    end

    options:InvalidateLayout()
end

local function Cta(frame)
    local k = B.FindKind(frame.KindId)
    if not k then return "Pick a boost", "disabled" end

    local hours = SelectedHours(frame, k)
    local p = PriceFor(k, hours)
    local own = Owned(k.id, hours)

    if own > 0 then
        local plan = Plan(k, hours)
        if plan.full then return "Booked up right now", "disabled" end
        if plan.instant then return "Start " .. Duration(hours) .. " now", "confirm", "start" end
        return "Queue " .. Duration(hours), "confirm", "start"
    end

    if p and (p.pkg or 0) > 0 then
        return "Buy " .. Duration(hours) .. " for " .. Money(p.price), "confirm", "buy"
    end

    return "Coming soon", "disabled"
end

local function StatusLines(frame, k, hours)
    local own = Owned(k.id, hours)
    local plan = Plan(k, hours)
    local live = LiveRun(k.family)
    local lines = {}

    local pending = frame.Pending
    if pending and pending.kind == k.id and pending.hours == hours then
        if Owned(k.id, hours) > pending.base or RealTime() > pending.untilAt then
            frame.Pending = nil
        else
            lines[#lines + 1] = { "Waiting for your purchase to come through...", C.Money }
        end
    end

    if own > 0 and plan.full then
        lines[#lines + 1] = { "The " .. plan.label .. " boosts are booked up for the next " .. Span(plan.booked) .. ". Try again once one finishes.", C.Body }
    elseif plan.free then
        lines[#lines + 1] = { "A free " .. plan.free .. " is running. " .. (own > 0 and "Yours" or "A bought one") .. " starts when it ends.", C.Body }
    elseif live or plan.ahead > 0 then
        local by = plan.last and plan.last.by or "someone"
        lines[#lines + 1] = { (plan.ahead > 1 and (plan.ahead .. " boosts are lined up") or (by .. "'s boost runs until " .. At(plan.startsAt))) .. ". " .. (own > 0 and "Yours" or "A new one") .. " would start at " .. At(plan.startsAt) .. ".", C.Body }
    elseif own > 0 then
        lines[#lines + 1] = { "Nothing is running. Yours starts the moment you press start.", C.Body }
    else
        lines[#lines + 1] = { "Buy it now and start it whenever you like.", C.Body }
    end

    if plan.booked > 0 and not plan.full then
        lines[#lines + 1] = { "Booked for the next " .. Span(plan.booked) .. ", you can book up to " .. Duration(math.floor(plan.aheadMax / 3600)) .. " ahead.", C.Muted }
    end

    return lines
end

local function BuildDetail(frame, detail)
    local stage = vgui.Create("Panel", detail)
    stage:Dock(TOP)
    stage:SetTall(S(170))
    stage:DockMargin(0, 0, 0, S(12))
    stage.Paint = function(s, w, h)
        draw.RoundedBox(S(8), 0, 0, w, h, C.Stage)

        local k = B.FindKind(frame.KindId)
        if not k then
            draw.SimpleText("Pick a boost from the list", jf(16), w / 2, h / 2, C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            return
        end

        local tone = TONE[k.id] or C.Text
        local live = LiveRun(k.family)
        local f = Family(k.family) or {}
        local busy = live or f.free
        local cy = busy and h * 0.36 or h * 0.44

        draw.SimpleText(k.mult .. "x", jf(80), w / 2, cy, tone, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(TARGET[k.id] or "", jf(14), w / 2, cy + S(46), C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        if not busy then return end

        local now = ServerNow()
        local pad = S(14)
        local y = h - S(30)

        if live then
            local liveTone = TONE[live.kind] or tone
            local x = pad + Pill(pad, y - S(10), "LIVE", liveTone, true) + S(8)
            local clock = Clock(live.e - now)
            surface.SetFont(jf(16))
            local cw = surface.GetTextSize(clock)
            draw.SimpleText(Fit(KindName(live.kind) .. ", by " .. tostring(live.by), jf(14), w - x - cw - pad * 2), jf(14), x, y, C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            Num(clock, jf(16), w - pad, y, liveTone, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

            local frac = math.Clamp((live.e - now) / math.max(1, live.e - live.s), 0, 1)
            local bw = w - pad * 2
            draw.RoundedBox(S(2), pad, h - S(12), bw, S(4), C.Track)
            if frac > 0 then draw.RoundedBox(S(2), pad, h - S(12), math.max(S(4), bw * frac), S(4), liveTone) end
        else
            local x = pad + Pill(pad, y - S(10), "FREE EVENT", C.Second, false) + S(8)
            draw.SimpleText(Fit(f.free, jf(14), w - x - pad - S(90)), jf(14), x, y, C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            local tail = f.freeEnd and f.freeEnd > now and Clock(f.freeEnd - now) or "Until restart"
            Num(tail, jf(15), w - pad, y, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end

    local info = vgui.Create("Panel", detail)
    info:Dock(TOP)
    info:SetTall(S(70))
    info:DockMargin(0, 0, 0, S(8))
    info.Paint = function(s, w, h)
        local k = B.FindKind(frame.KindId)
        if not k then return end

        local pad = S(4)
        draw.SimpleText(Fit(k.name, jf(22), w - pad * 2), jf(22), pad, 0, C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        local lines = Wrap(k.line, jf(14), w - pad * 2)
        for i = 1, math.min(#lines, 2) do
            draw.SimpleText(lines[i], jf(14), pad, S(30) + (i - 1) * S(19), C.Second, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end
    end

    local options = vgui.Create("Panel", detail)
    options:Dock(TOP)
    options:SetTall(S(60))
    options:DockMargin(0, 0, 0, S(12))
    options.PerformLayout = function(s, w, h)
        local children = s:GetChildren()
        if #children == 0 then return end
        local gap = S(8)
        local cw = math.floor((w - gap * (#children - 1)) / #children)
        for i, child in ipairs(children) do
            child:SetPos((i - 1) * (cw + gap), 0)
            child:SetSize(cw, h)
        end
    end
    frame.Options = options

    local buyBar = vgui.Create("Panel", detail)
    buyBar:Dock(BOTTOM)
    buyBar:SetTall(S(40))

    local more = Button(buyBar, "Buy more", "secondary", function()
        local k = B.FindKind(frame.KindId)
        if k then ConfirmBuy(frame, k, SelectedHours(frame, k)) end
    end)
    more:Dock(LEFT)
    more:SetWide(S(122))
    more:DockMargin(0, 0, S(8), 0)
    more:SetVisible(false)

    local main = Button(buyBar, "Pick a boost", "disabled", function()
        local k = B.FindKind(frame.KindId)
        if not k then return end
        local _, kind, action = Cta(frame)
        if kind == "disabled" then return end
        local hours = SelectedHours(frame, k)
        if action == "start" then
            ConfirmStart(frame, k, hours)
        elseif action == "buy" then
            ConfirmBuy(frame, k, hours)
        end
    end)
    main:Dock(FILL)

    buyBar.Think = function(s)
        local label, kind, action = Cta(frame)
        if main.Label ~= label then main.Label = label end
        if main.Kind ~= kind then main:SetKind(kind) end

        local k = B.FindKind(frame.KindId)
        local p = k and PriceFor(k, SelectedHours(frame, k))
        local showMore = action == "start" and p ~= nil and (p.pkg or 0) > 0
        if more:IsVisible() ~= showMore then
            more:SetVisible(showMore)
            s:InvalidateLayout()
        end
    end

    local status = vgui.Create("Panel", detail)
    status:Dock(FILL)
    status:DockMargin(0, 0, 0, S(10))
    status.Paint = function(s, w, h)
        local k = B.FindKind(frame.KindId)
        if not k then return end

        local pad = S(4)
        draw.SimpleText("STATUS", jf(14), pad, 0, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        local y = S(24)
        for _, entry in ipairs(StatusLines(frame, k, SelectedHours(frame, k))) do
            local font = entry[2] == C.Muted and jf(13) or jf(15)
            for _, line in ipairs(Wrap(entry[1], font, w - pad * 2)) do
                if y + S(18) > h then return end
                draw.SimpleText(line, font, pad, y, entry[2], TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
                y = y + (font == jf(13) and S(18) or S(20))
            end
            y = y + S(4)
        end
    end
end

local function DefaultKind()
    local kinds = State().kinds or {}
    for _, k in ipairs(kinds) do
        if Owned(k.id) > 0 then return k.id end
    end
    for _, famId in ipairs(FAMILY_ORDER) do
        local live = LiveRun(famId)
        if live then return live.kind end
    end
    for _, k in ipairs(kinds) do
        if k.id == "printer4" then return k.id end
    end
    return kinds[1] and kinds[1].id
end

function B.Open()
    if IsValid(B.Menu) then B.Menu:Remove() end

    for _, size in ipairs({ 13, 14, 15, 16, 18, 20, 22, 26, 80 }) do jf(size) end

    local frame = vgui.Create("XeninUI.Frame")
    B.Menu = frame
    frame.Hours = {}
    frame:SetSize(S(960), math.min(S(640), ScrH() - S(40)))
    frame:Center()
    frame:SetTitle("Server Boosts")
    frame:MakePopup()
    frame:SetAlpha(0)
    frame:AlphaTo(255, 0.18, 0)

    local header = frame:Add("Panel")
    header:Dock(TOP)
    header:DockMargin(S(16), S(14), S(16), S(10))
    header:SetTall(S(70))
    header.Paint = function(s, w, h)
        draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
        local pad = S(16)
        local ready = TotalOwned()
        local value = ready > 0 and (ready .. " ready to start") or "None yet"

        draw.SimpleText("YOUR BOOSTS", jf(14), w - pad, S(15), C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
        local vw = Num(value, jf(22), w - pad, S(50), ready > 0 and C.Money or C.Faint, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

        draw.SimpleText("Boost the whole server", jf(26), pad, S(13), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(Fit("Everyone on MUTINY gets it and your name goes on the banner", jf(14), w - pad * 3 - vw), jf(14), pad, S(45), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end

    local body = frame:Add("Panel")
    body:Dock(FILL)
    body:DockMargin(S(16), 0, S(16), S(16))

    local catalogue = vgui.Create("Panel", body)
    catalogue:Dock(LEFT)
    catalogue:SetWide(S(430))
    catalogue:DockMargin(0, 0, S(10), 0)
    catalogue:DockPadding(S(12), S(12), S(6), S(12))
    catalogue.Paint = function(s, w, h)
        draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
    end

    local list = vgui.Create("XeninUI.ScrollPanel", catalogue)
    list:Dock(FILL)
    frame.List = list

    local detail = vgui.Create("Panel", body)
    detail:Dock(FILL)
    detail:DockPadding(S(12), S(12), S(12), S(12))
    detail.Paint = function(s, w, h)
        draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
    end

    BuildDetail(frame, detail)

    frame.Select = function(s, kindId)
        if s.KindId == kindId and IsValid(s.Options) and #s.Options:GetChildren() > 0 then return end
        s.KindId = kindId
        BuildOptions(s)
    end

    frame.Apply = function(s)
        if s.ListSig ~= ListSignature() then BuildList(s) end
        if s.FocusKind and B.FindKind(s.FocusKind) then
            s.Hours[s.FocusKind] = s.FocusHours
            s.KindId = nil
            s:Select(s.FocusKind)
            s.FocusKind, s.FocusHours = nil, nil
        elseif not B.FindKind(s.KindId) then
            s.KindId = nil
            s:Select(DefaultKind())
        end
    end

    BuildList(frame)
    frame:Select(DefaultKind())

    local baseThink = frame.Think
    frame.Think = function(s)
        if baseThink then baseThink(s) end
        if (s.NextCheck or 0) > RealTime() then return end
        s.NextCheck = RealTime() + 1

        local now = ServerNow()
        for _, famId in ipairs(FAMILY_ORDER) do
            local live = LiveRun(famId)
            if live and live.e <= now and (s.LastPoll or 0) + 3 < RealTime() then
                s.LastPoll = RealTime()
                Request(false)
                return
            end
        end
    end
end

net.Receive("MutinyBoosts.State", function()
    local len = net.ReadUInt(16)
    local raw = net.ReadData(len)
    local json = raw and util.Decompress(raw)
    local data = json and util.JSONToTable(json)
    if not istable(data) then return end

    B.State = data
    B.StateAt = RealTime()

    if data.open then
        B.Open()
    elseif IsValid(B.Menu) then
        B.Menu:Apply()
    end
end)

net.Receive("MutinyBoosts.Changed", function(len)
    if len and len > 0 then
        local data = net.ReadTable()
        if istable(data) and istable(data.live) then
            B.Live = data.live
            B.LiveNow = tonumber(data.now) or os.time()
            B.LiveAt = RealTime()
        end
    end
    if not IsValid(B.Menu) then return end
    if (B.LastChanged or 0) + 1 > RealTime() then
        timer.Create("MutinyBoosts.Changed", 1, 1, function()
            if IsValid(B.Menu) then Request(false) end
        end)
        return
    end
    B.LastChanged = RealTime()
    Request(false)
end)

local function Chat(...)
    MutinyChat.AddText("Boosts", C.Money, "Boosts ", Color(160, 160, 160), "| ", ...)
end

local function Notify(text, kind, time)
    if XeninUI and XeninUI.PushNotify then
        XeninUI:PushNotify(text, kind, time)
    end
end

net.Receive("MutinyBoosts.Notice", function()
    local d = net.ReadTable() or {}
    local name = KindName(d.kind)
    local tone = TONE[d.kind] or C.Text

    if d.t == "granted" then
        Chat(C.Chat, "Your ", tone, name, C.Chat, " (" .. Duration(tonumber(d.hours) or 1) .. ") is ready. Type ", C.Link, "!boosts", C.Chat, " to start it.")
        Notify(name .. " is ready, type !boosts to start it", "success", 8)
        surface.PlaySound("garrysmod/content_downloaded.wav")
        if IsValid(B.Menu) then
            B.Menu.Pending = nil
            B.Menu.FocusKind = d.kind
            B.Menu.FocusHours = tonumber(d.hours)
        end
    elseif d.t == "started" then
        Chat(C.Link, tostring(d.by or "Someone"), C.Chat, " started a ", tone, name, C.Chat, " for everyone (" .. Duration(tonumber(d.hours) or 1) .. ")")
    elseif d.t == "queued" then
        local text = d.blocked and ("Queued. Your " .. name .. " starts when the current boost ends") or ("Queued. Your " .. name .. " starts at " .. At(d.s))
        Notify(text, "success", 6)
        Chat(C.Chat, text)
    elseif d.t == "error" then
        Notify(tostring(d.text or "That didn't work, try again"), "error", 6)
    elseif d.t == "ready" then
        local n = tonumber(d.n) or 1
        Chat(C.Chat, "You have " .. n .. (n == 1 and " boost" or " boosts") .. " ready. Type ", C.Link, "!boosts", C.Chat, " to start one.")
    end
end)

concommand.Add("mutiny_boosts", function()
    Request(true)
end)

local CHIP_ID = {
    printer2 = "printer2x",
    printer4 = "printer4x",
    bank2 = "bankboost",
    bank4 = "bankboost",
    drug2 = "drugboost",
    drug4 = "drugboost",
    fishing2 = "fishing2x",
    fishing4 = "fishing2x",
    challenge2 = "challengeboost",
    challenge4 = "challengeboost",
}

B.ChipText = B.ChipText or {}
B.ChipBase = B.ChipBase or {}

timer.Create("MutinyBoosts.Chips", 1, 0, function()
    if not (MutinyEvent and MutinyEvent.SetChip and MutinyEvent.CustomChips) then return end

    local now = (B.LiveNow or os.time()) + (RealTime() - (B.LiveAt or RealTime()))
    local texts = {}

    for _, run in pairs(B.Live or {}) do
        local id = CHIP_ID[run.kind]
        local left = (tonumber(run.e) or 0) - now
        if id and left > 0 then
            local base = NAMES[run.kind] or KindName(run.kind)
            texts[id] = base .. " by " .. tostring(run.by or "someone") .. " (" .. Span(left) .. ")"
            B.ChipBase[id] = base
        end
    end

    for id, base in pairs(B.ChipBase) do
        if not texts[id] then
            local chip = MutinyEvent.CustomChips[id]
            if chip and chip.text ~= base and string.find(chip.text or "", " by ", 1, true) then chip.text = base end
            B.ChipBase[id] = nil
        end
    end

    B.ChipText = texts

    if GetGlobalBool("MutinyDrugBoost", false) and not texts.drugboost then
        local chip = MutinyEvent.CustomChips["drugboost"]
        local text = GetGlobalInt("MutinyDrugBoostMult", 2) .. "x Drug Boost"
        if chip and chip.text ~= text then chip.text = text end
    end

    local on = GetGlobalBool("MutinyChallengeBoost", false) or texts.challengeboost ~= nil
    local chip = MutinyEvent.CustomChips["challengeboost"]
    local text = texts.challengeboost or (GetGlobalInt("MutinyChallengeBoostMult", 2) .. "x Challenge Boost")
    if on and not chip then
        MutinyEvent.SetChip("challengeboost", {
            text = text,
            color = Color(100, 180, 255),
            pulse = true,
            pulseSpeed = 2.5,
            icon = "icon16/award_star_gold_3.png",
        })
    elseif on and chip.text ~= text then
        chip.text = text
    elseif not on and chip then
        MutinyEvent.RemoveChip("challengeboost")
    end

    local bankMult = GetGlobalInt("MutinyBankBoost", 0)
    local bankChip = MutinyEvent.CustomChips["bankboost"]
    if bankMult <= 0 then
        if bankChip ~= nil then MutinyEvent.RemoveChip("bankboost") end
        return
    end
    local bankText = bankMult .. "x Bank Boost"
    if bankChip ~= nil and bankChip.text == bankText then return end
    MutinyEvent.SetChip("bankboost", {
        text = bankText,
        color = Color(90, 210, 130),
        pulse = true,
        pulseSpeed = 2.5,
        icon = "icon16/money_dollar.png",
    })
end)

hook.Add("MutinyEvent.Started", "MTMoney.BankStart", function(o)
    if not o or tostring(o.title or "") ~= "4x Bank Boost" or not MTMoney then return end
    MTMoney.active = true
    MTMoney.startTime = CurTime()
    MTMoney.holdTime = math.max(tonumber(o.holdTime) or 12, 1)
    MTMoney.burst = false
end)

hook.Add("PreDrawHUD", "MutinyBoosts.ChipText", function()
    local chips = MutinyEvent and MutinyEvent.CustomChips
    if not chips then return end
    for id, text in pairs(B.ChipText) do
        local chip = chips[id]
        if chip and chip.text ~= text then chip.text = text end
    end
end)

local function Hello()
    if not IsValid(LocalPlayer()) then return end
    net.Start("MutinyBoosts.Hello")
    net.SendToServer()
end

hook.Add("InitPostEntity", "MutinyBoosts.Hello", function()
    timer.Simple(5, Hello)
end)

if IsValid(LocalPlayer()) then timer.Simple(1, Hello) end

