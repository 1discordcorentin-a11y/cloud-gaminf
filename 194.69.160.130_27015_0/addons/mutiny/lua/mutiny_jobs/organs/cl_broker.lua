-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/organs/cl_broker.lua
local MO = MUTINY_ORGANS
MO.BrokerUI = MO.BrokerUI or {}
local UI = MO.BrokerUI

local IsValid = IsValid
local ipairs = ipairs
local math = math
local draw = draw
local surface = surface
local RealTime = RealTime
local FrameTime = FrameTime
local Lerp = Lerp

local C = {
    Text = Color(255, 255, 255),
    Body = Color(220, 220, 220),
    Second = Color(180, 180, 180),
    Muted = Color(150, 150, 150),
    Faint = Color(105, 105, 105),
    Red = Color(230, 58, 64),
    Heat = Color(255, 140, 45),
    Money = Color(46, 204, 113),
    Row = Color(49, 49, 49),
    Quote = Color(205, 60, 66),
}

local KINDS = {
    confirm = { Color(46, 204, 113), Color(60, 220, 128), Color(21, 21, 21) },
    invite = { Color(32, 32, 32), Color(40, 40, 40), Color(46, 204, 113) },
    disabled = { Color(30, 30, 30), Color(30, 30, 30), Color(105, 105, 105) },
}
local BUTTON = { kinds = KINDS, fallback = "disabled" }

local LINES = {
    open = {
        "Let's see what you've brought me. Gently, please.",
        "Fresh deliveries. Set them down where I can see them.",
        "Still warm? Good. Warmth is a virtue in this trade.",
        "I won't ask whose they were. I never ask.",
        "Lay them out. I'll be the judge of the quality.",
        "The medical board took my licence, not my eye. Show me.",
        "Mind the drip. These floors don't mop themselves.",
        "Every jar tells a story. I'd rather not hear it.",
        "You smell like a long night's work. Let's make it worth something.",
        "My buyers pay for freshness, so I pay for freshness.",
        "Come in, close the door. The light attracts attention.",
        "Ah, my favourite kind of visitor. The kind carrying jars.",
        "Steady hands, I hope. The jars will tell me either way.",
        "Twenty years of surgery and I've never had customers this punctual.",
        "Put the good ones at the front. I'll find the bad ones myself.",
    },
    empty = {
        "Empty hands. Come back when you've done some surgery.",
        "No jars, no money. That's the whole arrangement.",
        "I buy organs, friend. Not conversation.",
        "Bring me something that used to be inside someone.",
        "Nothing on you? Then we're just two people in a dark room.",
        "The Kidnapper has the table. Find them, or become them.",
        "I'm a patient man. Come back with patients.",
        "Come back when your pockets are heavier and a good deal wetter.",
        "You've come to the wrong clinic if you've nothing to sell.",
        "Not even a kidney? I'm disappointed in you.",
        "My freezer is hungry and you've brought it nothing.",
    },
    sold = {
        "A pleasure. Wash your hands before you touch anything else.",
        "Paid in full. These will be on ice before you reach the door.",
        "Good doing business. Same time tomorrow, perhaps.",
        "That heart will beat again somewhere. Not here, thankfully.",
        "There's your money. You never saw me.",
        "Fine work. Mostly. I've seen worse from qualified men.",
        "The money's yours, the jars are mine. Everyone goes home happy.",
        "Lovely. Try not to bruise the next batch.",
        "Payment sent. Now go, before someone asks why you're so red.",
        "My buyers will be delighted. Their surgeons less so.",
        "Pleasure as always. Do keep your table clean.",
        "Money for meat. The oldest honest trade I know.",
    },
    stale = {
        "My prices moved while you dithered. Look again.",
        "Offers spoil just like organs. Here's the new one.",
        "Let me look again. Freshness waits for nobody.",
        "Things changed. They always do in here.",
    },
    kidneys = {
        "Kidneys. Now we're talking. Kidneys are the whole business.",
        "Oh, kidneys. You do know the way to my heart. I'd buy that too.",
        "Everyone needs a kidney. Nobody needs two. That's the beauty of it.",
        "A kidney! My buyers ask for kidneys before they ask my name.",
        "Kidneys pay the rent. Kidneys pay everyone's rent.",
        "Two kidneys walk in, one person walks out lighter. I love this job.",
        "Put the kidneys at the front. They always go first.",
        "Kidneys. The good stuff. Don't let anyone tell you otherwise.",
        "Is that a kidney or are you just happy to see me? It's a kidney.",
        "I'd know a fresh kidney anywhere. Smells like money.",
        "Kidneys again? You're my favourite customer and I'm not ashamed to say it.",
        "Nobody ever regrets selling a kidney. Well. The donor might.",
    },
    rough = {
        "Some of this looks like it came out with a shovel.",
        "Butchered. I'll take it, but I won't enjoy it.",
        "Did you use a scalpel or your teeth?",
        "I'll pay for it. I won't tell anyone who cut it.",
    },
}

local last = {}

local function Line(kind)
    local pool = LINES[kind] or LINES.open
    local index = math.random(#pool)
    if #pool > 1 and index == last[kind] then index = index % #pool + 1 end
    last[kind] = index
    return pool[index]
end

local MUI = MutinyUI
local S, Font, Fit, Number = MUI.S, MUI.Font, MUI.Fit, MUI.Number
local Cash, GradeColor, Set = MO.Cash, MO.GradeColor, MO.SetButton

local function Age(seconds)
    seconds = Number(seconds)
    if seconds < 60 then return "just cut" end
    if seconds < 3600 then return math.floor(seconds / 60) .. " min old" end
    return math.floor(seconds / 3600) .. " h old"
end

local function Sell(frame, payload)
    if frame.Pending or not IsValid(frame.Target) or (frame.NextAction or 0) > RealTime() then return end
    frame.Pending = RealTime()
    frame.NextAction = RealTime() + 0.45
    payload.token = frame.Snapshot.token
    net.Start("MutinyOrgans.C")
    net.WriteUInt(MO.C.SELL, 4)
    net.WriteEntity(frame.Target)
    net.WriteTable(payload)
    net.SendToServer()
end

local function Rough(items)
    for _, row in ipairs(items) do
        if Number(row.q) < 0.55 then return true end
    end
    return false
end

local function Kidneys(items)
    for _, row in ipairs(items) do
        if row.organ == "lkidney" or row.organ == "rkidney" then return true end
    end
    return false
end

local function PickLine(snap)
    local items = istable(snap.items) and snap.items or {}
    if snap.mood == "sold" then return Line("sold") end
    if snap.mood == "stale" and #items > 0 then return Line("stale") end
    if #items == 0 then return Line("empty") end
    if Kidneys(items) and math.random() < 0.6 then return Line("kidneys") end
    if Rough(items) and math.random() < 0.5 then return Line("rough") end
    return Line("open")
end

local function BuildList(frame)
    local list = frame.List
    list:Clear()
    frame.SaleButtons = {}
    local items = istable(frame.Snapshot.items) and frame.Snapshot.items or {}
    local head = vgui.Create("Panel")
    list:Add(head)
    head:Dock(TOP)
    head:SetTall(S(22))
    head:DockMargin(0, 0, S(6), S(4))
    head.Paint = function(s, w, h)
        draw.SimpleText("Your jars", Font(14), S(2), h / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(#items .. (#items == 1 and " organ" or " organs"), Font(14), w - S(2), h / 2, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
    for _, row in ipairs(items) do
        local def = MO.Organs[row.organ]
        if def then
            local pnl = vgui.Create("Panel")
            list:Add(pnl)
            pnl:Dock(TOP)
            pnl:SetTall(S(56))
            pnl:DockMargin(0, 0, S(6), S(6))
            local sell = MUI.Button(pnl, "Sell", "invite", function()
                Sell(frame, { action = "sell", slot = row.slot, id = row.id })
            end, BUTTON)
            sell:Dock(RIGHT)
            sell:DockMargin(0, S(11), S(11), S(11))
            sell:SetWide(S(84))
            frame.SaleButtons[#frame.SaleButtons + 1] = sell
            pnl.Paint = function(s, w, h)
                draw.RoundedBox(S(6), 0, 0, w, h, C.Row)
                draw.RoundedBox(S(4), S(10), S(12), S(6), h - S(24), def.color)
                local right = w - sell:GetWide() - S(23)
                local value = Cash(row.value)
                surface.SetFont(Font(15))
                local vw = surface.GetTextSize(value)
                draw.SimpleText(value, Font(15), right, h / 2, C.Money, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
                local textX = S(28)
                local maxW = math.max(S(60), right - vw - textX - S(12))
                local q = Number(row.q)
                local grade = MO.Grade(q)
                draw.SimpleText(Fit(def.name, Font(16), maxW), Font(16), textX, h / 2 - S(9), C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                surface.SetFont(Font(13))
                local gw = surface.GetTextSize(grade)
                draw.SimpleText(grade, Font(13), textX, h / 2 + S(10), GradeColor(q), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                local from = isstring(row.from) and row.from ~= "" and (", from " .. row.from) or ""
                draw.SimpleText(Fit(", " .. Age(row.age) .. from, Font(13), math.max(0, maxW - gw)), Font(13), textX + gw, h / 2 + S(10), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
        end
    end
    if #items == 0 then
        local pnl = vgui.Create("Panel")
        list:Add(pnl)
        pnl:Dock(TOP)
        pnl:SetTall(S(44))
        pnl:DockMargin(0, 0, S(6), S(6))
        pnl.Paint = function(s, w, h)
            draw.RoundedBox(S(6), 0, 0, w, h, XeninUI.Theme.Background)
            draw.SimpleText("You're not carrying any organs", Font(14), S(14), h / 2, C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end
end

local function Sync(frame)
    local snap = frame.Snapshot
    local any = istable(snap.items) and #snap.items > 0
    if frame.Pending then
        Set(frame.Primary, "Selling...", "disabled")
    elseif any then
        Set(frame.Primary, "Sell everything for " .. Cash(snap.total), "confirm")
    else
        Set(frame.Primary, "Nothing to sell", "disabled")
    end
    for _, btn in ipairs(frame.SaleButtons or {}) do
        if IsValid(btn) then Set(btn, "Sell", frame.Pending and "disabled" or "invite") end
    end
end

local function Apply(frame, snap)
    frame.Snapshot = snap
    frame.Pending = nil
    frame.Quote = PickLine(snap)
    if Number(snap.paid) > 0 then frame.Paid, frame.PaidAt = Number(snap.paid), RealTime() end
    BuildList(frame)
    Sync(frame)
end

function UI.Open(target, snap)
    if not IsValid(target) or not istable(snap) then return end
    if IsValid(UI.Frame) and UI.Frame.Target == target then
        Apply(UI.Frame, snap)
        return
    end
    if IsValid(UI.Frame) then UI.Frame:Remove() end
    for _, n in ipairs({ 13, 14, 15, 16, 24, 26 }) do Font(n) end
    local frame = vgui.Create("XeninUI.Frame")
    UI.Frame = frame
    frame.Target = target
    frame.SaleButtons = {}
    local rows = math.max(1, #(istable(snap.items) and snap.items or {}))
    frame:SetSize(S(620), math.Clamp(S(300) + rows * S(62), S(420), math.min(S(680), ScrH() - S(40))))
    frame:Center()
    frame:SetTitle("Organ Broker")
    frame:MakePopup()
    frame:SetAlpha(0)
    frame:AlphaTo(255, 0.18, 0)
    local header = frame:Add("Panel")
    header:Dock(TOP)
    header:DockMargin(S(16), S(14), S(16), S(10))
    header:SetTall(S(96))
    header.Paint = function(s, w, h)
        draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
        local pad = S(16)
        local total = Cash(frame.Snapshot.total)
        surface.SetFont(Font(24))
        local tw = surface.GetTextSize(total)
        draw.SimpleText("Payout", Font(14), w - pad, S(15), C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
        draw.SimpleText(total, Font(24), w - pad, S(50), C.Money, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        local room = w - pad * 2 - math.max(tw, S(60)) - S(24)
        draw.SimpleText("Doc Marrow", Font(26), pad, S(13), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(Fit(frame.Quote or "", Font(15), room), Font(15), pad, S(46), C.Quote, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        local paid = frame.PaidAt and RealTime() - frame.PaidAt < 5
        draw.SimpleText(paid and ("Paid " .. Cash(frame.Paid)) or "Prices drop the longer an organ sits", Font(13), pad, S(72), paid and C.Money or C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end
    local body = frame:Add("Panel")
    body:Dock(FILL)
    body:DockMargin(S(16), 0, S(16), S(16))
    local bar = vgui.Create("Panel", body)
    bar:Dock(BOTTOM)
    bar:SetTall(S(40))
    bar:DockMargin(0, S(10), 0, 0)
    frame.Primary = MUI.Button(bar, "Nothing to sell", "disabled", function()
        Sell(frame, { action = "sell_all" })
    end, BUTTON)
    frame.Primary:Dock(FILL)
    local catalogue = vgui.Create("Panel", body)
    catalogue:Dock(FILL)
    catalogue:DockPadding(S(12), S(12), S(6), S(12))
    catalogue.Paint = function(s, w, h)
        draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
    end
    local list = vgui.Create("XeninUI.ScrollPanel", catalogue)
    list:Dock(FILL)
    frame.List = list
    Apply(frame, snap)
    local baseThink = frame.Think
    frame.Think = function(s)
        if baseThink then baseThink(s) end
        local ply = LocalPlayer()
        local range = MO.Config.UseDistance + 40
        if not IsValid(s.Target) or not IsValid(ply) or not ply:Alive() or ply:GetPos():DistToSqr(s.Target:GetPos()) > range * range then
            s:Remove()
            return
        end
        if s.Pending and RealTime() - s.Pending > 6 then s.Pending = nil end
        Sync(s)
    end
    frame.OnRemove = function(s)
        if UI.Frame == s then UI.Frame = nil end
    end
end

MO.On(MO.S.BROKER, function(data)
    UI.Open(data.broker, data)
end)

if IsValid(UI.Frame) then UI.Frame:Remove() end

