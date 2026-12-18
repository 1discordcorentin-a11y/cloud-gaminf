-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_npcs/nadal/cl_dialogue.lua
MNadal = MNadal or {}
MNadal.UI = MNadal.UI or {}
local UI = MNadal.UI
local D = MutinyUI.Dialogue
local Wrap = MutinyUI.Wrap

local TOPIC_NAMES = {
    nadal_who = "Nadal's identity",
    nadal_country = "his country",
    nadal_reactor = "reactors",
    nadal_danger = "the dangers",
    nadal_energy = "energy",
    nadal_job = "the job",
}

local function col(k) return zclib.colors[k] end
local function orange() return col("orange01") end

local THEME = D.Theme("nadal", {
    title = "NUCLEAR NADAL",
    name = "NUCLEAR NADAL",
    subtitle = "Reactor supply, spent-fuel buyback, and the man himself",
    model = "models/Humans/Group02/male_07.mdl",
    prefix = "mnadal",
    fonts = { { "title", 17 }, { "name", 13 }, { "line", 9 }, { "resp", 7.5 }, { "small", 6, "Nexa Light" }, { "money", 9 } },
    size = { 1000, 660 },
    leftWide = 240,
    cps = 90,
    speechTall = 210,
    labelX = 40,
    layout = false,
    dimLabel = "asked",
    indexText = function(idx) return idx .. "." end,
    indexColor = function(dim, hv, accent) return ColorAlpha(accent, dim and (95 + hv * 70) or (160 + hv * 95)) end,
    accent = orange,
    light = orange,
})

local function claimButton(parent, onClick)
    local b = vgui.Create("DButton", parent)
    b:Dock(TOP)
    b:DockMargin(0, 0, 0, 10 * zclib.hM)
    b:SetTall(58 * zclib.hM)
    b:SetText("")
    b.hv = 0
    b.Paint = function(s, w, h)
        s.hv = Lerp(FrameTime() * 12, s.hv, s:IsHovered() and 1 or 0)
        local pulse = 0.5 + 0.5 * math.sin(CurTime() * 3)
        local red = col("red01")
        draw.RoundedBox(6, 0, 0, w, h, ColorAlpha(red, 28 + s.hv * 46))
        zclib.util.DrawOutlinedBox(0, 0, w, h, 2, ColorAlpha(red, 160 + 85 * pulse))
        local cs = 34 * zclib.hM
        draw.RoundedBox(6, 12 * zclib.wM, h * 0.5 - cs * 0.5, cs, cs, ColorAlpha(red, 55 + s.hv * 45))
        draw.SimpleText("!", zclib.GetFont("mnadal_title"), 12 * zclib.wM + cs * 0.5, h * 0.5,
            color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("COLLECT YOUR NUCLEAR DEVICE", zclib.GetFont("mnadal_name"), 58 * zclib.wM, h * 0.5 - 10 * zclib.hM,
            color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("Take it before anything else. The counter stays shut until you do.", zclib.GetFont("mnadal_small"),
            58 * zclib.wM, h * 0.5 + 11 * zclib.hM, ColorAlpha(color_white, 175), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    b.DoClick = function()
        surface.PlaySound("ui/buttonclickrelease.wav")
        onClick()
    end
    return b
end

local function banner(right)
    local banner = vgui.Create("DPanel", right)
    banner:Dock(TOP)
    banner:SetTall(30 * zclib.hM)
    banner:DockMargin(0, 0, 0, 10 * zclib.hM)
    banner.Paint = function(s, w, h)
        local pulse = 0.5 + 0.5 * math.sin(CurTime() * 3)
        draw.RoundedBox(5, 0, 0, w, h, ColorAlpha(col("red01"), 24))
        surface.SetDrawColor(ColorAlpha(col("red01"), 150 + 80 * pulse))
        surface.DrawRect(0, 0, 3, h)
        draw.SimpleText("DEVICE READY", zclib.GetFont("mnadal_resp"), 14 * zclib.wM, h * 0.5,
            col("red01"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("Nothing else opens until you take it.", zclib.GetFont("mnadal_small"),
            w - 12 * zclib.wM, h * 0.5, ColorAlpha(Color(220, 224, 232), 150), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
end

local function helpLabel(resp, mask)
    local names = {}
    for i, topic in ipairs(MNadal.ReadyTopics) do
        if math.floor(mask / 2 ^ (i - 1)) % 2 == 1 then names[#names + 1] = TOPIC_NAMES[topic] end
    end
    local help = vgui.Create("DLabel", resp)
    help:Dock(TOP)
    help:DockMargin(8 * zclib.wM, 0, 8 * zclib.wM, 12 * zclib.hM)
    help:SetFont(zclib.GetFont("mnadal_small"))
    help:SetTextColor(col("text01"))
    help:SetWrap(true)
    help:SetAutoStretchVertical(true)
    help:SetText("Before the test, ask about " .. table.concat(names, ", ") .. ". Select the test to continue studying.")
end

local function options(list, values, opts, choose)
    local flags, mask = values[1] or 0, values[2] or 0
    local first = 1
    if flags % 2 == 1 then
        claimButton(list, function() choose(1) end)
        first = 2
    end
    local safety = math.floor(flags / 2) % 2 == 1
    for index = first, #opts do
        local o = opts[index]
        D.Button(list, index - first + 1, o.text, function() choose(index) end, o.dim, THEME)
        if safety and index == first and mask > 0 then helpLabel(list, mask) end
    end
end

THEME.before = function(content, view)
    if view == "device" then banner(content) end
end
THEME.views = { node = options, device = options }

local ShowShop

local function shopBuyRow(parent, item)
    local r = vgui.Create("DPanel", parent)
    r:Dock(TOP)
    r:SetTall(92 * zclib.hM)
    r:DockMargin(0, 0, 10 * zclib.wM, 10 * zclib.hM)
    r.Paint = function(s, w, h) draw.RoundedBox(6, 0, 0, w, h, col("ui00")) end

    local m = vgui.Create("DModelPanel", r)
    m:Dock(LEFT)
    m:SetWide(92 * zclib.wM)
    m:SetModel(item.model)
    m:SetMouseInputEnabled(false)
    function m:LayoutEntity(e) e:SetAngles(Angle(0, RealTime() * 22 % 360, 0)) end
    if IsValid(m.Entity) then
        local mn, mx = m.Entity:GetRenderBounds()
        local sz = mx:Distance(mn)
        m:SetCamPos((mn + mx) * 0.5 + Vector(sz, sz, sz * 0.55))
        m:SetLookAt((mn + mx) * 0.5)
        m:SetFOV(34)
    end

    local buy = vgui.Create("DButton", r)
    buy:Dock(RIGHT)
    buy:SetWide(108 * zclib.wM)
    buy:DockMargin(0, 26 * zclib.hM, 12 * zclib.wM, 26 * zclib.hM)
    buy:SetText("")
    buy.hv = 0
    buy.Paint = function(s, w, h)
        s.hv = Lerp(FrameTime() * 12, s.hv, s:IsHovered() and 1 or 0)
        draw.RoundedBox(5, 0, 0, w, h, ColorAlpha(col("green01"), 26 + s.hv * 50))
        zclib.util.DrawOutlinedBox(0, 0, w, h, 2, col("green01"))
        draw.SimpleText("BUY", zclib.GetFont("mnadal_resp"), w * 0.5, h * 0.5, col("green01"),
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    buy.DoClick = function()
        net.Start("mnadal_buy")
        net.WriteString(item.id)
        net.SendToServer()
        surface.PlaySound("ui/buttonclickrelease.wav")
    end

    local info = vgui.Create("DPanel", r)
    info:Dock(FILL)
    info:DockMargin(12 * zclib.wM, 12 * zclib.hM, 8 * zclib.wM, 10 * zclib.hM)
    info.Paint = function(s, w, h)
        draw.SimpleText(item.name, zclib.GetFont("mnadal_resp"), 0, 0, Color(225, 229, 236),
            TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(item.desc, zclib.GetFont("mnadal_small"), 0, 24 * zclib.hM, col("text01"),
            TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(zclib.Money.Display(item.price), zclib.GetFont("mnadal_money"), 0, h - 2,
            col("orange01"), TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
    end
end

local function shopSellRow(parent, rod)
    local burnPct = math.Round((rod.burn or 0) * 100)
    local xePct = math.Round(MNadal.XenonFraction(rod.xe) * 100)
    local refund = MNadal.RodRefund(rod.burn, rod.xe)

    local r = vgui.Create("DPanel", parent)
    r:Dock(TOP)
    r:SetTall(78 * zclib.hM)
    r:DockMargin(0, 0, 10 * zclib.wM, 10 * zclib.hM)
    r.Paint = function(s, w, h)
        draw.RoundedBox(6, 0, 0, w, h, col("ui00"))
        draw.SimpleText("Spent Fuel Rod", zclib.GetFont("mnadal_resp"), 14 * zclib.wM, 13 * zclib.hM,
            Color(225, 229, 236), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText("Depleted " .. burnPct .. "%   Xenon " .. xePct .. "%", zclib.GetFont("mnadal_small"),
            14 * zclib.wM, h - 13 * zclib.hM, col("text01"), TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
        draw.SimpleText(zclib.Money.Display(refund), zclib.GetFont("mnadal_money"),
            w - 134 * zclib.wM, h * 0.5, col("orange01"), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    local sell = vgui.Create("DButton", r)
    sell:Dock(RIGHT)
    sell:SetWide(108 * zclib.wM)
    sell:DockMargin(0, 20 * zclib.hM, 12 * zclib.wM, 20 * zclib.hM)
    sell:SetText("")
    sell.hv = 0
    sell.Paint = function(s, w, h)
        s.hv = Lerp(FrameTime() * 12, s.hv, s:IsHovered() and 1 or 0)
        draw.RoundedBox(5, 0, 0, w, h, ColorAlpha(col("orange01"), 26 + s.hv * 50))
        zclib.util.DrawOutlinedBox(0, 0, w, h, 2, col("orange01"))
        draw.SimpleText("SELL", zclib.GetFont("mnadal_resp"), w * 0.5, h * 0.5, col("orange01"),
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    sell.DoClick = function()
        net.Start("mnadal_sell")
        net.WriteUInt(rod.slot, 10)
        net.SendToServer()
        surface.PlaySound("ui/buttonclickrelease.wav")
    end
end

local function styledScroll(parent)
    local sc = vgui.Create("DScrollPanel", parent)
    sc:Dock(FILL)
    local bar = sc:GetVBar()
    bar:SetWide(4 * zclib.wM)
    bar:SetHideButtons(true)
    function bar:Paint(w, h) end
    function bar.btnUp:Paint() end
    function bar.btnDown:Paint() end
    function bar.btnGrip:Paint(w, h)
        draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(col("orange01"), 120))
    end
    return sc
end

local function colHeader(parent, text)
    local p = vgui.Create("DPanel", parent)
    p:Dock(TOP)
    p:SetTall(28 * zclib.hM)
    p:DockMargin(0, 0, 0, 8 * zclib.hM)
    p.Paint = function(s, w, h)
        draw.SimpleText(text, zclib.GetFont("mnadal_resp"), 2, h * 0.5, col("orange01"),
            TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        surface.SetDrawColor(col("ui01"))
        surface.DrawRect(0, h - 2, w, 2)
    end
    return p
end

function ShowShop()
    if not IsValid(D.frame) then return end
    D.ClearBody()

    local back = vgui.Create("DButton", D.body)
    back:Dock(TOP)
    back:SetTall(34 * zclib.hM)
    back:DockMargin(0, 0, 0, 10 * zclib.hM)
    back:SetText("")
    back.hv = 0
    back.Paint = function(s, w, h)
        s.hv = Lerp(FrameTime() * 12, s.hv, s:IsHovered() and 1 or 0)
        draw.RoundedBox(5, 0, 0, w, h, col("ui00"))
        draw.SimpleText("< Back to Nadal", zclib.GetFont("mnadal_resp"), 14 * zclib.wM, h * 0.5,
            zclib.util.LerpColor(s.hv, col("text01"), col("orange01")), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    back.DoClick = function()
        surface.PlaySound("ui/buttonclickrelease.wav")
        net.Start("mnadal_act")
        net.WriteString("back")
        net.SendToServer()
    end

    local cols = vgui.Create("DPanel", D.body)
    cols:Dock(FILL)
    cols:SetPaintBackground(false)

    local left = vgui.Create("DPanel", cols)
    left:Dock(LEFT)
    left:SetWide(470 * zclib.wM)
    left:DockMargin(0, 0, 14 * zclib.wM, 0)
    left:SetPaintBackground(false)
    colHeader(left, "SUPPLY")
    local buyScroll = styledScroll(left)
    for _, item in ipairs(MNadal.Catalog) do shopBuyRow(buyScroll, item) end

    local right = vgui.Create("DPanel", cols)
    right:Dock(FILL)
    right:SetPaintBackground(false)
    colHeader(right, "SPENT-ROD BUYBACK")
    local sellScroll = styledScroll(right)
    if not UI.state.rods or #UI.state.rods == 0 then
        local e = vgui.Create("DPanel", sellScroll)
        e:Dock(TOP)
        e:SetTall(58 * zclib.hM)
        e.Paint = function(s, w, h)
            draw.SimpleText("No fuel rods in your inventory.", zclib.GetFont("mnadal_small"),
                4, 16 * zclib.hM, col("text01"), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end
    else
        for _, rod in ipairs(UI.state.rods) do shopSellRow(sellScroll, rod) end
    end
end

local function quizOption(parent, idx, label, onClick)
    local b = vgui.Create("DButton", parent)
    b:Dock(TOP)
    b:DockMargin(0, 0, 0, 8 * zclib.hM)
    b:SetTall(46 * zclib.hM)
    b:SetText("")
    b.hv = 0
    b.Paint = function(s, w, h)
        s.hv = Lerp(FrameTime() * 12, s.hv, s:IsHovered() and 1 or 0)
        draw.RoundedBox(5, 0, 0, w, h, col("ui00"))
        draw.RoundedBox(5, 0, 0, 3 + s.hv * 3, h, ColorAlpha(col("blue01"), 140 + s.hv * 115))
        local lbls = Wrap(label, zclib.GetFont("mnadal_resp"), w - 54 * zclib.wM)
        local y = h * 0.5 - (#lbls - 1) * 10 * zclib.hM
        draw.SimpleText(string.char(64 + idx), zclib.GetFont("mnadal_resp"), 18 * zclib.wM, h * 0.5,
            ColorAlpha(col("blue01"), 180 + s.hv * 75), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        for _, l in ipairs(lbls) do
            draw.SimpleText(l, zclib.GetFont("mnadal_resp"), 42 * zclib.wM, y, Color(225, 229, 236),
                TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            y = y + 20 * zclib.hM
        end
    end
    b.DoClick = function()
        surface.PlaySound("ui/buttonclickrelease.wav")
        onClick()
    end
    return b
end

local ShowQuestion
function ShowQuestion(i)
    if not IsValid(D.frame) then return end
    D.ClearBody()
    local q = UI.quiz[i]
    if not q then return end

    local head = vgui.Create("DPanel", D.body)
    head:Dock(TOP)
    head:SetTall(96 * zclib.hM)
    head:DockMargin(0, 0, 0, 12 * zclib.hM)
    head.Paint = function(s, w, h)
        draw.RoundedBox(6, 0, 0, w, h, col("ui00"))
        draw.SimpleText("SAFETY TEST   " .. i .. " / " .. #UI.quiz, zclib.GetFont("mnadal_small"),
            16 * zclib.wM, 14 * zclib.hM, col("orange01"), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        local qlines = Wrap(q.q, zclib.GetFont("mnadal_resp"), w - 32 * zclib.wM)
        local y = 38 * zclib.hM
        for _, l in ipairs(qlines) do
            draw.SimpleText(l, zclib.GetFont("mnadal_resp"), 16 * zclib.wM, y, Color(225, 229, 236),
                TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            y = y + 22 * zclib.hM
        end
    end

    local list = vgui.Create("DScrollPanel", D.body)
    list:Dock(FILL)
    local bar = list:GetVBar()
    bar:SetWide(0)
    function bar:Paint() end

    for oi, opt in ipairs(q.o) do
        local idx = oi
        quizOption(list, idx, opt, function()
            UI.answers[i] = idx
            if i < #UI.quiz then
                ShowQuestion(i + 1)
            else
                net.Start("mnadal_quiz_answer")
                net.WriteUInt(#UI.quiz, 5)
                for k = 1, #UI.quiz do net.WriteUInt(UI.answers[k] or 1, 4) end
                net.SendToServer()
            end
        end)
    end
end

local function ShowResult(passed, score, total)
    if not IsValid(D.frame) then return end
    D.ClearBody()
    local p = vgui.Create("DPanel", D.body)
    p:Dock(TOP)
    p:SetTall(220 * zclib.hM)
    p:DockMargin(0, 0, 0, 12 * zclib.hM)
    p.Paint = function(s, w, h)
        draw.RoundedBox(6, 0, 0, w, h, col("ui00"))
        local c = passed and col("green01") or col("red01")
        draw.SimpleText(passed and "LICENSED" or "FAILED", zclib.GetFont("mnadal_title"),
            w * 0.5, h * 0.30, c, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("Score: " .. score .. " / " .. total, zclib.GetFont("mnadal_resp"),
            w * 0.5, h * 0.52, col("text01"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(passed and "You are licensed. Take the job now?" or "Study up and come back in an hour.",
            zclib.GetFont("mnadal_small"), w * 0.5, h * 0.68, col("text01"),
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    if passed then
        D.Button(D.body, 1, "Yes, make me a Nuclear Engineer.", function()
            net.Start("mnadal_act")
            net.WriteString("become")
            net.SendToServer()
            D.Leave()
        end, nil, THEME)
        D.Button(D.body, 2, "Not right now.", function()
            D.Leave()
        end, nil, THEME)
    end
end

net.Receive("mnadal_shop", function()
    UI.state = UI.state or {}
    UI.state.plutonium = net.ReadUInt(32)
    UI.state.rods = {}
    local n = net.ReadUInt(8)
    for i = 1, n do
        UI.state.rods[i] = { slot = net.ReadUInt(10), burn = net.ReadFloat(), xe = net.ReadFloat() }
    end
    if IsValid(D.frame) and D.theme == THEME then ShowShop() end
end)

net.Receive("mnadal_quiz", function()
    UI.quiz = {}
    UI.answers = {}
    local n = net.ReadUInt(5)
    for i = 1, n do
        local q = { q = net.ReadString(), o = {} }
        local oc = net.ReadUInt(4)
        for k = 1, oc do q.o[k] = net.ReadString() end
        UI.quiz[i] = q
    end
    D.Open(THEME)
    ShowQuestion(1)
end)

net.Receive("mnadal_quiz_result", function()
    local passed = net.ReadBool()
    local score = net.ReadUInt(5)
    local total = net.ReadUInt(5)
    D.Open(THEME)
    ShowResult(passed, score, total)
end)

local function markNadalJob()
    if not (DarkRP and DarkRP.getCategories) then return end
    local cats = DarkRP.getCategories().jobs
    if not istable(cats) then return end
    for _, cat in ipairs(cats) do
        if istable(cat.members) then
            for _, job in ipairs(cat.members) do
                if istable(job) and job.command == "nuclearengineer" then
                    job.__isCustomXeninJob = true
                end
            end
        end
    end
    if RPExtraTeams and TEAM_NUCLEAR and RPExtraTeams[TEAM_NUCLEAR] then
        RPExtraTeams[TEAM_NUCLEAR].__isCustomXeninJob = true
    end
end

hook.Add("InitPostEntity", "MNadal.MarkJob", function()
    for _, t in ipairs({ 1, 4, 10 }) do timer.Simple(t, markNadalJob) end
end)
timer.Simple(1, markNadalJob)

