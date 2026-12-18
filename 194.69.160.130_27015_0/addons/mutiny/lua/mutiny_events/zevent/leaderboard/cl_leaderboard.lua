-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/zevent/leaderboard/cl_leaderboard.lua

if SERVER then return end

local IsValid = IsValid
local ipairs = ipairs
local math = math
local surface = surface
local draw = draw
local net = net
local string = string
local RealTime = RealTime

zpn = zpn or {}
zpn.Leaderboard = zpn.Leaderboard or {}
zpn.Leaderboard.Rows = zpn.Leaderboard.Rows or {}
zpn.Leaderboard.Me = zpn.Leaderboard.Me or { rank = 0, earned = 0 }
zpn.Leaderboard.Loaded = zpn.Leaderboard.Loaded or false

local C = {
    Text = Color(255, 255, 255),
    Body = Color(220, 220, 220),
    Muted = Color(150, 150, 150),
    Faint = Color(105, 105, 105),
    Red = Color(230, 58, 64),
    Candy = Color(255, 140, 45),
    Row = Color(49, 49, 49),
    Warm = Color(57, 51, 46),
    Stage = Color(24, 24, 24),
}

local KINDS = {
    confirm = { Color(46, 204, 113), Color(60, 220, 128), Color(21, 21, 21) },
    secondary = { Color(49, 49, 49), Color(56, 56, 56), Color(220, 220, 220) },
    disabled = { Color(30, 30, 30), Color(30, 30, 30), Color(105, 105, 105) },
}

local candyFallback = Material("icon16/cake.png", "smooth")

local function S(v)
    return math.Round(v * (ScrH() / 1080))
end

local fonts = {}

local function jf(n)
    local size = math.Clamp(math.Round(n * (ScrH() / 1080)), 12, 100)

    if not fonts[size] then
        fonts[size] = true

        if XeninUI and XeninUI.CreateFont then
            XeninUI:CreateFont("JobCreator:" .. size, size)
        end
    end

    return "JobCreator:" .. size
end

local function PanelCol()
    return XeninUI and XeninUI.Theme and XeninUI.Theme.Navbar or Color(40, 40, 40)
end

local function SunkenCol()
    return XeninUI and XeninUI.Theme and XeninUI.Theme.Background or Color(30, 30, 30)
end

local function CandyMat()
    return zpn.default_materials and zpn.default_materials["zpn_candy_medium"] or candyFallback
end

local function Fit(text, font, maxWidth)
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

local function Button(parent, label, kind, onClick)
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

    btn:SetKind(kind or "secondary")

    if btn.SetRoundness then
        btn:SetRoundness(S(6))
    end

    btn.PaintOver = function(s, w, h)
        draw.SimpleText(s.Label or "", h < S(34) and jf(14) or jf(16), w / 2, h / 2, s.TextCol or color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    btn.DoClick = function(s)
        if s.Kind == "disabled" then return end
        if onClick then onClick(s) end
    end

    return btn
end

local function Cfg()
    return zpn.config.Leaderboard
end

local function Cooldown()
    local last = zpn.Leaderboard.LastRequest
    if last == nil then return 0 end

    return math.max(0, Cfg().RequestInterval - (RealTime() - last))
end

function zpn.Leaderboard.Request()
    if Cooldown() > 0 then return false end

    zpn.Leaderboard.LastRequest = RealTime()

    net.Start("zpn_Leaderboard_Request")
    net.SendToServer()

    return true
end

local function DrawCandy(x, y, text, font, col)
    surface.SetFont(font)
    local tw, th = surface.GetTextSize(text)
    local icon = th

    draw.SimpleText(text, font, x, y, col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

    surface.SetMaterial(CandyMat())
    surface.SetDrawColor(255, 255, 255, 255)
    surface.DrawTexturedRect(x - tw - S(6) - icon, y - icon / 2, icon, icon)

    return tw + S(6) + icon
end

local function Message(list, text)
    local panel = list:Add("Panel")
    panel:Dock(TOP)
    panel:SetTall(S(80))
    panel:DockMargin(0, 0, S(6), 0)
    panel.Paint = function(s, w, h)
        draw.SimpleText(Fit(text, jf(16), w - S(20)), jf(16), w / 2, h / 2, C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

local function Row(list, index, row, isMe)
    local top = index <= 3
    local name = isMe and (row.name .. " (you)") or row.name
    local rank = "#" .. index
    local earned = string.Comma(row.earned)

    local panel = list:Add("Panel")
    panel:Dock(TOP)
    panel:SetTall(S(36))
    panel:DockMargin(0, 0, S(6), S(6))
    panel.Paint = function(s, w, h)
        surface.SetDrawColor(top and C.Warm or C.Row)
        surface.DrawRect(0, 0, w, h)

        draw.SimpleText(rank, jf(16), S(14), h / 2, top and C.Text or C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local used = DrawCandy(w - S(14), h / 2, earned, jf(16), C.Candy)
        local room = w - S(64) - used - S(30)

        if s.FitRoom ~= room then
            s.FitRoom = room
            s.FitName = Fit(name, jf(16), room)
        end

        draw.SimpleText(s.FitName, jf(16), S(64), h / 2, top and C.Text or C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
end

local function Rebuild(frame)
    local list = frame.List
    if not IsValid(list) then return end

    list:Clear()

    local rows = zpn.Leaderboard.Rows

    if not zpn.Leaderboard.Loaded then
        Message(list, "Loading the leaderboard...")
    elseif #rows == 0 then
        Message(list, "Nobody has earned candy yet. Go smash some pumpkins.")
    else
        for i, row in ipairs(rows) do
            Row(list, i, row, i == zpn.Leaderboard.Me.rank)
        end
    end
end

function zpn.Leaderboard.Open()
    if IsValid(zpn.Leaderboard.Menu) then
        zpn.Leaderboard.Menu:Remove()
    end

    local cfg = Cfg()

    local frame = vgui.Create("XeninUI.Frame")
    zpn.Leaderboard.Menu = frame
    frame:SetSize(S(620), math.min(S(660), ScrH() - S(60)))
    frame:Center()
    frame:SetTitle(cfg.Name)
    frame:MakePopup()

    local header = frame:Add("Panel")
    header:Dock(TOP)
    header:DockMargin(S(16), S(14), S(16), S(10))
    header:SetTall(S(70))
    header.Paint = function(s, w, h)
        draw.RoundedBoxEx(S(8), 0, 0, w, h, PanelCol(), true, true, false, false)
        local pad = S(16)
        draw.SimpleText("Most candy earned", jf(24), pad, S(13), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(Fit(cfg.Title, jf(14), w - pad * 2 - S(140)), jf(14), pad, S(45), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end

    local refresh = Button(header, "Refresh", "secondary", function()
        zpn.Leaderboard.Request()
    end)
    refresh:Dock(RIGHT)
    refresh:DockMargin(0, S(17), S(16), S(17))
    refresh:SetWide(S(120))

    header.Think = function(s)
        if not IsValid(refresh) then return end

        local cd = Cooldown()
        if cd > 0 then
            if refresh.Kind ~= "disabled" then refresh:SetKind("disabled") end
            refresh.Label = "Refresh in " .. math.ceil(cd) .. "s"
        else
            if refresh.Kind ~= "secondary" then refresh:SetKind("secondary") end
            refresh.Label = "Refresh"
        end
    end

    local card = frame:Add("Panel")
    card:Dock(FILL)
    card:DockMargin(S(16), 0, S(16), S(16))
    card:DockPadding(S(12), S(12), S(12), S(12))
    card.Paint = function(s, w, h)
        draw.RoundedBoxEx(S(8), 0, 0, w, h, PanelCol(), true, true, false, false)
    end

    local me = card:Add("Panel")
    me:Dock(BOTTOM)
    me:SetTall(S(40))
    me:DockMargin(0, S(10), 0, 0)
    me.Paint = function(s, w, h)
        surface.SetDrawColor(SunkenCol())
        surface.DrawRect(0, 0, w, h)

        local m = zpn.Leaderboard.Me
        local icon = S(20)
        surface.SetMaterial(CandyMat())
        surface.SetDrawColor(255, 255, 255, 255)
        surface.DrawTexturedRect(S(12), h / 2 - icon / 2, icon, icon)

        local text = "You: " .. (m.rank > 0 and ("#" .. m.rank) or "not ranked yet") .. ", " .. string.Comma(m.earned) .. " candy earned"
        surface.SetFont(jf(16))
        local tw = surface.GetTextSize(text)
        draw.SimpleText(text, jf(16), S(12) + icon + S(8), h / 2, C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local left = w - S(12) - (S(12) + icon + S(8) + tw + S(16))
        if left > S(120) then
            draw.SimpleText(Fit("Spending candy never lowers your rank", jf(13), left), jf(13), w - S(12), h / 2, C.Faint, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end

    local list = card:Add("XeninUI.ScrollPanel")
    list:Dock(FILL)
    frame.List = list

    Rebuild(frame)
    zpn.Leaderboard.Request()
end

net.Receive("zpn_Leaderboard_Data", function()
    local count = net.ReadUInt(8)
    local rows = {}

    for i = 1, count do
        rows[i] = { name = net.ReadString(), earned = net.ReadUInt(32) }
    end

    zpn.Leaderboard.Rows = rows
    zpn.Leaderboard.Me = { rank = net.ReadUInt(16), earned = net.ReadUInt(32) }
    zpn.Leaderboard.Loaded = true

    if IsValid(zpn.Leaderboard.Menu) then
        Rebuild(zpn.Leaderboard.Menu)
    end
end)

net.Receive("zpn_Leaderboard_Open", function()
    zpn.Leaderboard.Open()
end)

concommand.Add("zpn_candytop", function()
    zpn.Leaderboard.Open()
end)

