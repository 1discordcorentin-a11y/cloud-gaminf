-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/jackpot/client/cl_jackpot.lua
local Sc = MutinyUI.M
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs
local rad, sin, cos, floor, max, ceil = math.rad, math.sin, math.cos, math.floor, math.max, math.ceil
local NoTexture, SimpleText, RoundedBox = draw.NoTexture, draw.SimpleText, draw.RoundedBox
local SetDrawColor, DrawPoly, DrawLine = surface.SetDrawColor, surface.DrawPoly, surface.DrawLine
local SEG_STEPS = 32

local cvCasinoMute = CreateClientConVar("mutiny_casino_muted", "0", true, false, "Mute all casino game sounds", 0, 1)

local CASH, CREDITS = "cash", "credits"
local CURRENCY_FROM_BIT = { [0] = CASH, [1] = CREDITS }

JACKPOT = JACKPOT or {}
JACKPOT.States = JACKPOT.States or { cash = {}, credits = {} }
JACKPOT.Spins = JACKPOT.Spins or {}
JACKPOT.ViewCurrency = JACKPOT.ViewCurrency or CASH
JACKPOT.GameState = JACKPOT.States[JACKPOT.ViewCurrency]
JACKPOT.UI = JACKPOT.UI or {}

local function Wallet()
    return UnifiedGambling and UnifiedGambling.Wallet
end

local function HubMode()
    local W = Wallet()
    if W and W.Mode and W.Mode() == CREDITS then return CREDITS end
    return CASH
end

local function Money(n, cur)
    local W = Wallet()
    if W and W.Format then return W.Format(n, cur or JACKPOT.ViewCurrency) end
    return DarkRP.formatMoney(n)
end

local COL_TEXT = Color(220, 220, 220)
local COL_SECONDARY = Color(180, 180, 180)
local COL_MUTED = Color(150, 150, 150)
local COL_WIN = Color(100, 255, 100)
local COL_LOSS = Color(255, 100, 100)
local COL_GOLD = Color(255, 215, 0)
local COL_HOVER = Color(255, 255, 255, 10)
local COL_BET_HOVER = Color(39, 174, 96)
local COL_BET_LOCKED = Color(60, 60, 64)
local COL_BET_LOCKED_TEXT = Color(140, 140, 145)
local COL_LABEL = Color(255, 255, 255, 200)

local function UIVisible()
    local pnl = JACKPOT.UI and JACKPOT.UI.Wheel
    if not IsValid(pnl) then return false end
    while IsValid(pnl) do
        if not pnl:IsVisible() then return false end
        pnl = pnl:GetParent()
    end
    return true
end

local function SndClick()
    if cvCasinoMute:GetBool() then return end
    UnifiedGambling.Audio.PlaySound("garrysmod/ui_click.wav")
end

local function SndWin(big)
    if cvCasinoMute:GetBool() then return end
    UnifiedGambling.Audio.PlaySound("garrysmod/content_downloaded.wav")
    if not big then return end
    timer.Simple(0.15, function()
        local lp = LocalPlayer()
        if not IsValid(lp) then return end
        UnifiedGambling.Audio.EmitSound(lp, "ambient/levels/labs/coinslot1.wav", 75, 110, 0.6, CHAN_STATIC)
    end)
end

local function NotifyError(msg)
    if UnifiedGambling and UnifiedGambling.Notify then
        UnifiedGambling.Notify(msg, "error", 4)
    end
end

local function BetsOpen()
    local state = JACKPOT.GameState
    if state.spinning then return false end
    return table.Count(state.players or {}) < ((JACKPOT.Config and JACKPOT.Config.MaxPlayers) or 20)
end

local function RefreshBetButton()
    local btn = JACKPOT.UI.BetButton
    if not IsValid(btn) then return end

    local open = BetsOpen()
    if btn.BetsOpen == open then return end
    btn.BetsOpen = open

    btn:SetCursor(open and "hand" or "arrow")
    if open then
        btn:SetSolidColor(XeninUI.Theme.Green)
        btn:SetHoverColor(COL_BET_HOVER)
        btn:SetTextColor(color_white)
    else
        btn:SetSolidColor(COL_BET_LOCKED)
        btn:SetHoverColor(COL_BET_LOCKED)
        btn:SetTextColor(COL_BET_LOCKED_TEXT)
    end
end

local function CreateFonts()
    XeninUI:CreateFont("Jackpot.Title", Sc(32))
    XeninUI:CreateFont("Jackpot.Subtitle", Sc(20))
    XeninUI:CreateFont("Jackpot.Timer", Sc(48))
    XeninUI:CreateFont("Jackpot.Pot", Sc(36))
    XeninUI:CreateFont("Jackpot.PlayerName", Sc(18))
    XeninUI:CreateFont("Jackpot.PlayerBet", Sc(14))
    XeninUI:CreateFont("Jackpot.PlayerPercent", Sc(20))
    XeninUI:CreateFont("Jackpot.Button", Sc(18))
    XeninUI:CreateFont("Jackpot.Header", Sc(24))
end
hook.Add("InitPostEntity", "JackpotFonts", CreateFonts)
hook.Add("OnScreenSizeChanged", "Jackpot.Fonts", CreateFonts)

local WHEEL = {}

function WHEEL:Init()
    self.rotation = 0
    self.targetRotation = 0
    self.spinning = false
    self.segments = {}
    self.colors = {}
    self.winner = nil
    self.spinSpeed = 0
    self.spinStartTime = 0
    self.spinDuration = (JACKPOT.Config and JACKPOT.Config.SpinDuration) or 16
    self.initialSpeed = 12000
    self.lockedRotation = nil

    self:GenerateColors()
end

function WHEEL:GenerateColors()
    local baseColors = {
        Color(231, 76, 60),
        Color(46, 204, 113),
        Color(52, 152, 219),
        Color(155, 89, 182),
        Color(241, 196, 15),
        Color(230, 126, 34),
        Color(26, 188, 156),
        Color(149, 165, 166),
        Color(192, 57, 43),
        Color(44, 62, 80),
        Color(211, 84, 0),
        Color(39, 174, 96),
        Color(41, 128, 185),
        Color(142, 68, 173),
        Color(243, 156, 18),
        Color(192, 57, 43),
        Color(22, 160, 133),
        Color(127, 140, 141),
    }

    self.playerColors = {}
    local sortedPlayers = {}
    for sid64, _ in pairs(JACKPOT.GameState.players or {}) do
        table.insert(sortedPlayers, sid64)
    end
    table.sort(sortedPlayers)

    for i, sid64 in ipairs(sortedPlayers) do
        self.playerColors[sid64] = baseColors[((i - 1) % #baseColors) + 1]
    end
end

function WHEEL:UpdateSegments()
    self.segments = {}
    self:GenerateColors()

    if not JACKPOT.GameState.players or table.Count(JACKPOT.GameState.players) == 0 then
        if not JACKPOT.GameState.active and not JACKPOT.GameState.spinning then
            self.lockedRotation = nil
        end
        return
    end

    local sortedPlayers = {}
    for sid64, data in pairs(JACKPOT.GameState.players) do
        table.insert(sortedPlayers, {sid64 = sid64, data = data})
    end
    table.sort(sortedPlayers, function(a, b) return a.sid64 < b.sid64 end)

    local currentAngle = 0
    for _, player in ipairs(sortedPlayers) do
        local percentage = (player.data.amount / JACKPOT.GameState.pot) * 100
        local angleSize = (percentage / 100) * 360
        local vertices = {}
        for i = 1, SEG_STEPS + 2 do vertices[i] = { x = 0, y = 0, u = 0, v = 0 } end

        table.insert(self.segments, {
            sid64 = player.sid64,
            startAngle = currentAngle,
            endAngle = currentAngle + angleSize,
            percentage = percentage,
            label = string.format("%.1f%%", percentage),
            color = self.playerColors[player.sid64],
            data = player.data,
            vertices = vertices
        })

        currentAngle = currentAngle + angleSize
    end
end

function WHEEL:ResetSpin()
    self.rotation = 0
    self.targetRotation = 0
    self.spinning = false
    self.winner = nil
    self.lockedRotation = nil
end

function WHEEL:StartSpin(winnerSteamID, pot, startedAt, target)
    self.winner = winnerSteamID
    self.spinning = true
    self.spinStartTime = startedAt or CurTime()
    self.lockedRotation = nil

    local lp = LocalPlayer()
    local own = IsValid(lp) and JACKPOT.GameState.players and JACKPOT.GameState.players[lp:SteamID64()]
    self.ownStake = own and own.amount or 0
    self.spinPot = pot or JACKPOT.GameState.pot or 0

    local winnerSegment = nil
    for _, segment in ipairs(self.segments) do
        if segment.sid64 == winnerSteamID then
            winnerSegment = segment
            break
        end
    end

    if not winnerSegment then return end

    if target then
        self.targetRotation = target
        return target
    end

    local segmentMidAngle = (winnerSegment.startAngle + winnerSegment.endAngle) / 2
    local randomOffset = math.random(-10, 10)
    local finalAngle = (360 - segmentMidAngle + randomOffset) % 360

    local totalSpins = math.random(8, 12)
    self.targetRotation = (360 * totalSpins) + finalAngle
    return self.targetRotation
end

function WHEEL:Think()
    if self.spinning then
        local elapsed = CurTime() - self.spinStartTime
        local progress = math.min(elapsed / self.spinDuration, 1)

        if progress < 1 then
            local currentRotation = self.targetRotation * self:EaseOutExpo(progress)
            self.rotation = currentRotation % 360
        else
            self.spinning = false
            self.rotation = self.targetRotation % 360
            self.lockedRotation = self.rotation

            if self.winner and JACKPOT.GameState.spinning then
                JACKPOT.WinnerSteamID = self.winner
                JACKPOT.UpdatePlayersList()

                local lp = LocalPlayer()
                local stake = self.ownStake or 0
                local pot = self.spinPot or 0
                if elapsed < self.spinDuration + 1 and IsValid(lp) and self.winner == lp:SteamID64() and stake > 0 and pot > stake and UIVisible() then
                    SndWin(pot >= stake * 10)
                end
            end
        end
    elseif self.lockedRotation then
        self.rotation = self.lockedRotation
    end
end

function WHEEL:EaseOutExpo(t)
    if t == 1 then
        return 1
    else
        return 1 - math.pow(2, -10 * t)
    end
end

local function Circle(out, cx, cy, r)
    for i = 0, 30 do
        local a = rad((i / 30) * -360)
        local v = out[i + 1]
        if not v then
            v = { u = 0, v = 0 }
            out[i + 1] = v
        end
        v.x, v.y = cx + sin(a) * r, cy + cos(a) * r
    end
    return out
end

function WHEEL:Layout(w, h)
    if self.layoutW == w and self.layoutH == h then return end
    self.layoutW, self.layoutH = w, h
    local cx, cy = w / 2, h / 2
    self.radius = math.min(w, h) / 2 - Sc(10)
    self.bgCircle = Circle(self.bgCircle or {}, cx, cy, self.radius)
    self.dotCircle = Circle(self.dotCircle or {}, cx, cy, Sc(8))
    self.pointer = {
        { x = cx - Sc(20), y = Sc(5), u = 0, v = 0 },
        { x = cx + Sc(20), y = Sc(5), u = 0, v = 0 },
        { x = cx, y = Sc(40), u = 0, v = 0 }
    }
end

function WHEEL:Paint(w, h)
    self:Layout(w, h)
    local centerX, centerY = w/2, h/2
    local radius = self.radius

    NoTexture()
    SetDrawColor(30, 30, 30, 255)
    DrawPoly(self.bgCircle)

    local segments = self.segments
    if #segments > 0 then
        local displayRotation = self.lockedRotation or self.rotation
        local nameRadius = radius * 0.7

        for i = 1, #segments do
            local segment = segments[i]
            local startAngle = segment.startAngle + displayRotation
            local endAngle = segment.endAngle + displayRotation

            self:DrawSegment(centerX, centerY, radius, startAngle, endAngle, segment)

            if segment.percentage > 5 then
                local midAngle = rad((startAngle + endAngle) / 2 - 90)
                local nameX = centerX + cos(midAngle) * nameRadius
                local nameY = centerY + sin(midAngle) * nameRadius

                SimpleText(segment.data.nick or "Unknown", "Jackpot.PlayerBet",
                    nameX, nameY - Sc(8), color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

                SimpleText(segment.label, "Jackpot.PlayerBet",
                    nameX, nameY + Sc(8), COL_LABEL, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end
    end

    SetDrawColor(255, 255, 255)
    DrawPoly(self.dotCircle)

    SetDrawColor(255, 215, 0)
    local poly = self.pointer
    DrawPoly(poly)

    SetDrawColor(0, 0, 0)
    DrawLine(poly[1].x, poly[1].y, poly[2].x, poly[2].y)
    DrawLine(poly[2].x, poly[2].y, poly[3].x, poly[3].y)
    DrawLine(poly[3].x, poly[3].y, poly[1].x, poly[1].y)
end

function WHEEL:DrawSegment(cx, cy, radius, startAngle, endAngle, segment)
    local vertices = segment.vertices
    local center = vertices[1]
    center.x, center.y = cx, cy

    for i = 0, SEG_STEPS do
        local angle = rad(Lerp(i / SEG_STEPS, startAngle, endAngle) - 90)
        local v = vertices[i + 2]
        v.x, v.y = cx + cos(angle) * radius, cy + sin(angle) * radius
    end

    NoTexture()
    SetDrawColor(segment.color)
    DrawPoly(vertices)

    SetDrawColor(0, 0, 0, 100)
    for i = 2, #vertices do
        DrawLine(vertices[i-1].x, vertices[i-1].y, vertices[i].x, vertices[i].y)
    end
end

vgui.Register("Jackpot.Wheel", WHEEL, "DPanel")

local PLAYER_ROW = {}

function PLAYER_ROW:Init()
    self.Background = XeninUI.Theme.Navbar
    self.Avatar = self:Add("XeninUI.Avatar")
    self.Avatar:SetVertices(90)

    self.Name = self:Add("DLabel")
    self.Name:SetFont("Jackpot.PlayerName")
    self.Name:SetTextColor(COL_TEXT)

    self.Bet = self:Add("DLabel")
    self.Bet:SetFont("Jackpot.PlayerBet")
    self.Bet:SetTextColor(COL_SECONDARY)

    self.Percentage = self:Add("DLabel")
    self.Percentage:SetFont("Jackpot.PlayerPercent")
    self.Percentage:SetContentAlignment(6)

    self.IsWinner = false
end

function PLAYER_ROW:SetPlayer(data, sid64, color)
    self.PlayerData = data
    self.SteamID64 = sid64
    self.Color = color or Color(255, 255, 255)

    local ply = player.GetBySteamID64(sid64)
    if IsValid(ply) then
        self.Avatar:SetPlayer(ply, 64)
    else
        self.Avatar.avatar:SetSteamID(sid64, 64)
    end

    self.Name:SetText(data.nick)
    self.Name:SizeToContents()

    self.Bet:SetText(Money(data.amount))
    self.Bet:SizeToContents()

    local percentage = 0
    if JACKPOT.GameState.pot and JACKPOT.GameState.pot > 0 then
        percentage = (data.amount / JACKPOT.GameState.pot) * 100
    end
    self.Percentage:SetText(string.format("%.1f%%", percentage))
    self.Percentage:SetTextColor(self.Color)

    self.IsWinner = (JACKPOT.WinnerSteamID == sid64)
    self:InvalidateLayout()
end

function PLAYER_ROW:Paint(w, h)
    draw.RoundedBox(Sc(6), 0, 0, w, h, self.Background)

    if self.IsWinner then
        draw.RoundedBox(Sc(6), 0, 0, w, h, COL_HOVER)
    end

    draw.RoundedBox(Sc(4), self.Avatar.x + self.Avatar:GetWide() + Sc(10), h / 2 - Sc(4), Sc(8), Sc(8), self.Color)

    if self.IsWinner then
        draw.SimpleText("Winner", "Jackpot.PlayerBet", w / 2, h - Sc(10), COL_GOLD, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

function PLAYER_ROW:PerformLayout(w, h)
    self.Avatar:SetPos(Sc(12), Sc(8))
    self.Avatar:SetSize(h - Sc(16), h - Sc(16))

    self.Name:SetPos(self.Avatar.x + self.Avatar:GetWide() + Sc(26), Sc(10))
    self.Bet:SetPos(self.Name.x, self.Name.y + self.Name:GetTall() + Sc(2))

    self.Percentage:SizeToContentsX()
    self.Percentage:SetTall(h)
    self.Percentage:AlignRight(Sc(16))
end

vgui.Register("Jackpot.PlayerRow", PLAYER_ROW)

local function PlaceBet(betInput)
    if not BetsOpen() then return end

    local amount = (BRICKS_SERVER and BRICKS_SERVER.Func and BRICKS_SERVER.Func.ParseMoney(betInput:GetText())) or tonumber(betInput:GetText())
    if not JACKPOT.ValidAmount(amount, HubMode()) then
        NotifyError("Enter a valid bet amount")
        return
    end

    if amount < JACKPOT.Config.MinBet then
        NotifyError("Minimum bet is " .. Money(JACKPOT.Config.MinBet))
        return
    end

    local lp = LocalPlayer()
    local W = Wallet()
    if W and W.Pending and W.Pending() then return end

    if JACKPOT.ViewCurrency ~= HubMode() then
        JACKPOT.SetView(HubMode())
        return
    end

    if JACKPOT.ViewCurrency == CREDITS then
        local st = W.State or {}
        if st.gamesOpen == false or st.pvpOpen == false then
            NotifyError("Credits play is closed right now")
            return
        end
        if not (W.CanAfford and W.CanAfford(lp, amount)) then
            NotifyError("You can't afford that bet")
            return
        end
    elseif IsValid(lp) and lp.canAfford and not lp:canAfford(amount) then
        NotifyError("You can't afford that bet")
        return
    end

    SndClick()

    net.Start("Jackpot.PlaceBetWide")
    net.WriteDouble(amount)
    net.SendToServer()

    betInput:SetText("")
end

local GAME_PANEL = {}

function GAME_PANEL:Init()
    JACKPOT.SetView(HubMode())

    hook.Add("UnifiedGambling.CurrencyChanged", self, function(pnl, mode)
        JACKPOT.SetView(mode)
        if IsValid(JACKPOT.UI.Wheel) and UIVisible() then
            net.Start("Jackpot.OpenMenu")
            net.SendToServer()
        end
    end)

    self.leftPanel = self:Add("DPanel")
    self.leftPanel:Dock(LEFT)
    self.leftPanel:DockMargin(Sc(16), Sc(16), Sc(8), Sc(16))
    self.leftPanel.Paint = function(pnl, w, h)
        draw.RoundedBox(Sc(6), 0, 0, w, h, XeninUI.Theme.Navbar)
    end

    local potPanel = self.leftPanel:Add("DPanel")
    potPanel:Dock(TOP)
    potPanel:SetTall(Sc(80))
    potPanel:DockMargin(Sc(16), Sc(16), Sc(16), Sc(8))
    potPanel.Paint = function(pnl, w, h)
        draw.RoundedBox(Sc(6), 0, 0, w, h, XeninUI.Theme.Background)

        local pot = JACKPOT.GameState.pot or 0
        pnl.DisplayPot = pnl.DisplayPot or 0

        if pot < pnl.DisplayPot then
            pnl.DisplayPot = pot
        else
            pnl.DisplayPot = Lerp(math.min(FrameTime() * 8, 1), pnl.DisplayPot, pot)
            if pot - pnl.DisplayPot < 1 then
                pnl.DisplayPot = pot
            end
        end

        local shown = floor(pnl.DisplayPot)
        if pnl.PotShown ~= shown or pnl.PotCurrency ~= JACKPOT.ViewCurrency then
            pnl.PotShown, pnl.PotCurrency = shown, JACKPOT.ViewCurrency
            pnl.PotText = Money(shown)
        end

        SimpleText("Total pot", "Jackpot.PlayerBet", w/2, Sc(22), COL_MUTED, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        SimpleText(pnl.PotText, "Jackpot.Pot", w/2, Sc(50), COL_GOLD, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    JACKPOT.UI.Pot = potPanel

    local timerPanel = self.leftPanel:Add("DPanel")
    timerPanel:Dock(TOP)
    timerPanel:SetTall(Sc(60))
    timerPanel:DockMargin(Sc(16), Sc(8), Sc(16), Sc(8))
    timerPanel.Paint = function(pnl, w, h)
        draw.RoundedBox(Sc(6), 0, 0, w, h, XeninUI.Theme.Background)

        if JACKPOT.GameState.active and not JACKPOT.GameState.spinning then
            local time = max(0, ceil((JACKPOT.GameState.endsAt or 0) - CurTime()))
            if pnl.TimeShown ~= time then
                pnl.TimeShown = time
                pnl.TimeText = string.format("%02d:%02d", floor(time / 60), time % 60)
            end

            local textColor = COL_TEXT
            if time <= 10 then
                textColor = COL_LOSS
            end

            SimpleText(pnl.TimeText, "Jackpot.Timer", w/2, h/2, textColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        elseif JACKPOT.GameState.spinning then
            local winner = JACKPOT.WinnerSteamID and JACKPOT.GameState.players and JACKPOT.GameState.players[JACKPOT.WinnerSteamID]
            local nick = winner and winner.nick
            if pnl.WinnerNick ~= nick then
                pnl.WinnerNick = nick
                pnl.WinnerText = nick and (nick .. " won") or "Spinning"
            end
            SimpleText(pnl.WinnerText or "Spinning", "Jackpot.Subtitle", w/2, h/2, COL_GOLD, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        else
            draw.SimpleText("Waiting for players", "Jackpot.Subtitle", w/2, h/2, COL_MUTED, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    local wheelContainer = self.leftPanel:Add("DPanel")
    wheelContainer:Dock(FILL)
    wheelContainer:DockMargin(Sc(16), Sc(8), Sc(16), Sc(16))
    wheelContainer.Paint = function(pnl, w, h)
        draw.RoundedBox(Sc(6), 0, 0, w, h, XeninUI.Theme.Background)
    end

    local wheel = wheelContainer:Add("Jackpot.Wheel")
    wheel:Dock(FILL)
    wheel:DockMargin(Sc(8), Sc(8), Sc(8), Sc(8))
    wheel:UpdateSegments()
    JACKPOT.UI.Wheel = wheel

    local rightPanel = self:Add("DPanel")
    rightPanel:Dock(FILL)
    rightPanel:DockMargin(Sc(8), Sc(16), Sc(16), Sc(16))
    rightPanel.Paint = function(pnl, w, h)
        draw.RoundedBox(Sc(6), 0, 0, w, h, XeninUI.Theme.Navbar)
    end

    local header = rightPanel:Add("DPanel")
    header:Dock(TOP)
    header:SetTall(Sc(50))
    header:DockMargin(Sc(16), Sc(16), Sc(16), Sc(8))
    header.Paint = function(pnl, w, h)
        SimpleText("Players", "Jackpot.Header", 0, h/2, COL_TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local players = JACKPOT.GameState.players
        local playerCount = players and table.Count(players) or 0
        if pnl.CountShown ~= playerCount then
            pnl.CountShown = playerCount
            pnl.CountText = playerCount == 1 and "1 player" or (playerCount .. " players")
        end
        SimpleText(pnl.CountText, "Jackpot.PlayerBet", w, h/2, COL_MUTED, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    local scroll = rightPanel:Add("XeninUI.Scrollpanel.Wyvern")
    scroll:Dock(FILL)
    scroll:DockMargin(Sc(16), 0, Sc(16), Sc(8))
    JACKPOT.UI.Scroll = scroll

    local betContainer = rightPanel:Add("DPanel")
    betContainer:Dock(BOTTOM)
    betContainer:SetTall(Sc(120))
    betContainer:DockMargin(Sc(16), Sc(8), Sc(16), Sc(16))
    betContainer.Paint = function(pnl, w, h)
        draw.RoundedBox(Sc(6), 0, 0, w, h, XeninUI.Theme.Background)
    end

    local betInput = betContainer:Add("XeninUI.TextEntry")
    betInput:Dock(TOP)
    betInput:DockMargin(Sc(16), Sc(16), Sc(16), Sc(8))
    betInput:SetTall(Sc(40))
    betInput:SetFont("Jackpot.Button")
    betInput:SetPlaceholder("Enter bet amount...")
    betInput.textentry:SetNumeric(true)

    local betBtn = betContainer:Add("XeninUI.ButtonV2")
    betBtn:Dock(BOTTOM)
    betBtn:DockMargin(Sc(16), Sc(8), Sc(16), Sc(16))
    betBtn:SetTall(Sc(40))
    betBtn:SetText("Place bet")
    betBtn:SetFont("Jackpot.Button")
    betBtn:SetRoundness(Sc(6))
    betBtn:SetSolidColor(XeninUI.Theme.Green)
    betBtn:SetHoverColor(COL_BET_HOVER)
    betBtn.DoClick = function() PlaceBet(betInput) end
    JACKPOT.UI.BetInput = betInput

    JACKPOT.UI.BetButton = betBtn
    RefreshBetButton()

    JACKPOT.UpdatePlayersList()
end

function GAME_PANEL:PerformLayout(w, h)
    self.leftPanel:SetWide(w * 0.65)
end

function GAME_PANEL:OnSwitchedTo()
    JACKPOT.SetView(HubMode())
    net.Start("Jackpot.OpenMenu")
    net.SendToServer()
end

function GAME_PANEL:OnRemove()
    hook.Remove("UnifiedGambling.CurrencyChanged", self)
end

vgui.Register("Jackpot.Game", GAME_PANEL, "XeninUI.Panel")

local HISTORY_ROW = {}

function HISTORY_ROW:Init()
    self.background = XeninUI.Theme.Navbar
end

function HISTORY_ROW:SetRound(data)
    self.RoundData = data

    local cur = data.currency
    self.TitleText = "Round #" .. data.round_id
    self.PotText = "Pot: " .. Money(data.pot, cur)
    self.PlayersText = data.players .. " players"

    if data.won then
        self.ResultText, self.ResultColor = "WON " .. Money(data.amount, cur), COL_WIN
    elseif data.played then
        self.ResultText, self.ResultColor = "Bet " .. Money(data.bet, cur), COL_MUTED
    else
        self.ResultText, self.ResultColor = "DID NOT PLAY", COL_MUTED
    end
end

function HISTORY_ROW:Paint(w, h)
    RoundedBox(Sc(6), 0, 0, w, h, self.background)

    if !self.RoundData then return end

    SimpleText(self.TitleText, "Jackpot.PlayerName", Sc(16), Sc(10), COL_TEXT)
    SimpleText(self.PotText, "Jackpot.PlayerBet", Sc(16), Sc(30), COL_SECONDARY)
    SimpleText(self.PlayersText, "Jackpot.PlayerBet", Sc(16), Sc(45), COL_MUTED)
    SimpleText(self.ResultText, "Jackpot.PlayerName", w - Sc(16), h / 2, self.ResultColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
end

vgui.Register("Jackpot.HistoryRow", HISTORY_ROW)

local HISTORY_PANEL = {}

function HISTORY_PANEL:Init()
    self.Title = self:Add("DLabel")
    self.Title:SetText("Last 25 rounds")
    self.Title:SetFont("Jackpot.Header")
    self.Title:SetTextColor(COL_TEXT)

    self.Scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
    self.Scroll:Dock(FILL)
    self.Scroll:DockMargin(Sc(16), Sc(60), Sc(16), Sc(16))

    self.Loading = true
    self.History = {}
end

function HISTORY_PANEL:Refresh()
    self.Loading = true

    net.Start("Jackpot.RequestHistory")
    net.SendToServer()

    hook.Add("Jackpot.HistoryReceived", self, function(self, history)
        if !IsValid(self) then return end

        self.History = history
        self.Loading = false
        self:Populate()
    end)
end

function HISTORY_PANEL:Populate()
    self.Scroll:Clear()

    for i, round in ipairs(self.History) do
        local row = self.Scroll:Add("Jackpot.HistoryRow")
        row:Dock(TOP)
        row:DockMargin(0, 0, Sc(8), Sc(8))
        row:SetTall(Sc(64))
        row:SetRound(round)
    end
end

function HISTORY_PANEL:OnSwitchedTo()
    self:Refresh()
end

function HISTORY_PANEL:Paint(w, h)
    if self.Loading then
        local x = w / 2
        local y = h / 2
        local size = Sc(150)

        XeninUI:DrawLoadingCircle(x, y, size)
    end
end

function HISTORY_PANEL:PerformLayout(w, h)
    self.Title:SetPos(Sc(16), Sc(12))
    self.Title:SizeToContents()
end

vgui.Register("Jackpot.History", HISTORY_PANEL, "XeninUI.Panel")

local MENU_FRAME = {}

function MENU_FRAME:Init()
    JACKPOT.UI.Frame = self

    if UnifiedGambling and UnifiedGambling.NotifyStandaloneMenuOpened then
        UnifiedGambling.NotifyStandaloneMenuOpened("jackpot")
    end

    self.sidebar = self:Add("XeninUI.SidebarV2")
    self.sidebar:Dock(LEFT)
    self.sidebar:SetBody(self)
    self.sidebar:CreatePanel("Game", "Play jackpot", "Jackpot.Game", "DcQynUQ")
    self.sidebar:CreatePanel("History", "View past games", "Jackpot.History", "rKPSnOg")
    self.sidebar:SetActive(1)
end

function MENU_FRAME:PerformLayout(w, h)
    self.BaseClass.PerformLayout(self, w, h)
    self.sidebar:SetWide(Sc(200))
end

function MENU_FRAME:OnRemove()
    JACKPOT.UI.Frame = nil

    if UnifiedGambling and UnifiedGambling.NotifyStandaloneMenuClosed then
        UnifiedGambling.NotifyStandaloneMenuClosed("jackpot")
    end
end

vgui.Register("Jackpot.Frame", MENU_FRAME, "XeninUI.Frame")

function JACKPOT.OpenMenu()
    if IsValid(JACKPOT.UI.Frame) then
        JACKPOT.UI.Frame:Remove()
    end

    local frame = vgui.Create("Jackpot.Frame")
    frame:SetSize(Sc(1200), Sc(700))
    frame:Center()
    frame:SetTitle("Jackpot")
    frame:MakePopup()
end

function JACKPOT.UpdatePlayersList()
    local scroll = JACKPOT.UI.Scroll
    if not IsValid(scroll) then return end

    scroll.Rows = scroll.Rows or {}

    local players = JACKPOT.GameState.players or {}

    for sid64, row in pairs(scroll.Rows) do
        if not players[sid64] or not IsValid(row) then
            if IsValid(row) then
                row:Remove()
            end
            scroll.Rows[sid64] = nil
        end
    end

    local sorted = {}
    for sid64, data in pairs(players) do
        table.insert(sorted, {sid64 = sid64, data = data})
    end
    table.sort(sorted, function(a, b) return a.data.amount > b.data.amount end)

    for i, entry in ipairs(sorted) do
        local row = scroll.Rows[entry.sid64]
        if not IsValid(row) then
            row = scroll:Add("Jackpot.PlayerRow")
            row:Dock(TOP)
            row:DockMargin(0, 0, Sc(8), Sc(8))
            scroll.Rows[entry.sid64] = row
        end

        row:SetZPos(i)
        row:SetTall(Sc(JACKPOT.WinnerSteamID == entry.sid64 and 72 or 56))

        local color = IsValid(JACKPOT.UI.Wheel) and JACKPOT.UI.Wheel.playerColors[entry.sid64] or color_white
        row:SetPlayer(entry.data, entry.sid64, color)
    end
end

function JACKPOT.SetView(cur)
    cur = cur == CREDITS and CREDITS or CASH
    local changed = JACKPOT.ViewCurrency ~= cur
    JACKPOT.ViewCurrency = cur
    JACKPOT.GameState = JACKPOT.States[cur]
    if not changed then return end

    JACKPOT.WinnerSteamID = nil

    local wheel = JACKPOT.UI.Wheel
    if IsValid(wheel) then
        wheel:ResetSpin()
        wheel:UpdateSegments()
        local spin = JACKPOT.GameState.spinning and JACKPOT.Spins[cur]
        if spin then
            spin.target = wheel:StartSpin(spin.winner, spin.amount, spin.at, spin.target)
        end
    end

    if IsValid(JACKPOT.UI.Pot) then
        JACKPOT.UI.Pot.DisplayPot = JACKPOT.GameState.pot or 0
    end

    JACKPOT.UpdatePlayersList()
    RefreshBetButton()
end

net.Receive("Jackpot.UpdateState", function()
    local cur = CURRENCY_FROM_BIT[net.ReadUInt(1)]
    local active = net.ReadBool()
    local spinning = net.ReadBool()
    local endsAt = net.ReadFloat()
    local pot = net.ReadDouble()

    local players = {}
    local count = net.ReadUInt(8)
    for i = 1, count do
        local sid64 = net.ReadString()
        local nick = net.ReadString()
        players[sid64] = { nick = nick, amount = net.ReadDouble() }
    end

    local state = {
        active = active,
        spinning = spinning,
        endsAt = endsAt,
        pot = pot,
        players = players
    }
    JACKPOT.States[cur] = state

    if not spinning then
        JACKPOT.Spins[cur] = nil
    end
    hook.Run("Jackpot.StateUpdated", cur, state)

    if cur ~= JACKPOT.ViewCurrency then return end

    JACKPOT.GameState = state

    if not JACKPOT.GameState.spinning and not JACKPOT.GameState.active then
        JACKPOT.WinnerSteamID = nil
    end

    if IsValid(JACKPOT.UI.Wheel) then
        JACKPOT.UI.Wheel:UpdateSegments()
    end

    JACKPOT.UpdatePlayersList()
    RefreshBetButton()
end)

net.Receive("Jackpot.StartSpin", function()
    local cur = CURRENCY_FROM_BIT[net.ReadUInt(1)]
    local winner = net.ReadString()
    local amount = net.ReadDouble()

    local spin = { winner = winner, amount = amount, at = CurTime() }
    JACKPOT.Spins[cur] = spin
    hook.Run("Jackpot.SpinStarted", cur, spin)

    if cur ~= JACKPOT.ViewCurrency then return end

    if IsValid(JACKPOT.UI.Wheel) then
        spin.target = JACKPOT.UI.Wheel:StartSpin(winner, amount)
    end
end)

net.Receive("Jackpot.HistoryReceived", function()
    local cur = CURRENCY_FROM_BIT[net.ReadUInt(1)]
    local count = net.ReadUInt(16)
    local history = {}

    for i = 1, count do
        history[i] = {
            round_id = net.ReadUInt(16),
            pot = net.ReadDouble(),
            players = net.ReadUInt(8),
            played = net.ReadBool(),
            won = net.ReadBool(),
            bet = net.ReadDouble(),
            amount = net.ReadDouble(),
            currency = cur
        }
    end

    hook.Run("Jackpot.HistoryReceived", history)
end)

net.Receive("Jackpot.Menu", function()
    if UnifiedGambling and UnifiedGambling.OpenMenu then
        UnifiedGambling.OpenMenu("jackpot")
        return
    end

    JACKPOT.OpenMenu()
end)

