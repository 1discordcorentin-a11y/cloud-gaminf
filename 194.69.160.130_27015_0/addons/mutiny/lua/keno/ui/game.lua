-- oink.industries
-- lua source: addons/mutiny/lua/keno/ui/game.lua
local Sc = MutinyUI.M
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs
local cvCasinoMute = CreateClientConVar("mutiny_casino_muted", "0", true, false, "Mute all casino game sounds", 0, 1)

local function CreateFonts()
    XeninUI:CreateFont("Keno.Game.Label", Sc(15))
    XeninUI:CreateFont("Keno.Game.Button", Sc(17))
    XeninUI:CreateFont("Keno.Game.Small", Sc(13))
    XeninUI:CreateFont("Keno.Game.Stat", Sc(16))
    XeninUI:CreateFont("Keno.Mult.Val", Sc(15))
    XeninUI:CreateFont("Keno.Mult.K", Sc(11))
    XeninUI:CreateFont("Keno.Mult.Hint", Sc(15))
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "Keno.Game.Fonts", CreateFonts)

local accent = Color(158, 53, 210)
local accentHover = Color(178, 78, 224)
local green = XeninUI.Theme.Green or Color(46, 204, 113)
local greenHover = Color(70, 224, 140)
local red = Color(214, 71, 71)
local redHover = Color(231, 90, 90)
local riskColors = {
    classic = Color(158, 53, 210),
    low     = Color(90, 200, 120),
    medium  = Color(245, 170, 40),
    high    = Color(231, 76, 60),
}
local inactive = Color(50, 50, 50)
local navbar = XeninUI.Theme.Navbar
local stage = XeninUI.Theme.Background
local textDim = Color(140, 145, 158)
local inputBg = Color(26, 26, 28)
local blockedOverlay = Color(0, 0, 0, 110)

local function StyleInput(entry)
    entry.Paint = function(pnl, w, h)
        draw.RoundedBox(Sc(6), 0, 0, w, h, inputBg)
    end
end

local function shade(c, d)
    return Color(math.Clamp((c.r or 0) + d, 0, 255), math.Clamp((c.g or 0) + d, 0, 255), math.Clamp((c.b or 0) + d, 0, 255))
end

local gemQuad = {{x = 0, y = 0, u = 0, v = 0}, {x = 0, y = 0, u = 0, v = 0}, {x = 0, y = 0, u = 0, v = 0}, {x = 0, y = 0, u = 0, v = 0}}
local MULT_HIGHLIGHT_VAL, MULT_HIGHLIGHT_HIT = Color(244, 255, 248), Color(214, 255, 228)
local MULT_ACTIVE, MULT_ACTIVE_VAL, MULT_ACTIVE_HIT = Color(56, 57, 63), Color(236, 240, 250), Color(150, 156, 168)
local MULT_IDLE, MULT_IDLE_VAL, MULT_IDLE_HIT = Color(40, 41, 45), Color(98, 102, 112), Color(78, 82, 92)
local PICKS_TEXT = Color(235, 240, 250)
local K_TEXT = {}
for k = 0, 15 do K_TEXT[k] = tostring(k) end
local multText = {}
local edgeCache = {}

local function edgeOf(c)
    local e = edgeCache[c]
    if not e then
        e = shade(c, -20)
        edgeCache[c] = e
    end
    return e
end

local function drawGem(cx, cy, s, col)
    draw.NoTexture()
    surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)
    local q = gemQuad
    q[1].x, q[1].y = cx, cy - s
    q[2].x, q[2].y = cx + s, cy
    q[3].x, q[3].y = cx, cy + s
    q[4].x, q[4].y = cx - s, cy
    surface.DrawPoly(q)
end

local function parseMoney(str)
    if BRICKS_SERVER and BRICKS_SERVER.Func and BRICKS_SERVER.Func.ParseMoney then
        return BRICKS_SERVER.Func.ParseMoney(str) or tonumber(str)
    end
    return tonumber(str)
end

local function IsCreditsMode()
    local W = UnifiedGambling and UnifiedGambling.Wallet
    return W and W.Mode and W.Mode() == "credits" or false
end

local function BetCurrencyId()
    local W = UnifiedGambling and UnifiedGambling.Wallet
    if W and W.XeninCurrencyId then return W.XeninCurrencyId() end
    return Keno:GetCurrencyIfNil()
end

local function FormatIn(currencyId, amount)
    local curr = Keno:GetCurrency(currencyId) or Keno:GetCurrency()
    return curr:Format(amount)
end

local function sndClick()
    if cvCasinoMute:GetBool() then return end
    UnifiedGambling.Audio.PlaySound("garrysmod/ui_click.wav")
end

local nextWinSnd = 0

local function sndWin(multiplier)
    if cvCasinoMute:GetBool() or RealTime() < nextWinSnd then return end
    nextWinSnd = RealTime() + 0.4
    UnifiedGambling.Audio.PlaySound("garrysmod/content_downloaded.wav")
    if (multiplier or 0) >= 10 then
        timer.Simple(0.15, function()
            if not IsValid(LocalPlayer()) then return end
            UnifiedGambling.Audio.EmitSound(LocalPlayer(), "ambient/levels/labs/coinslot1.wav", 75, 110, 0.6, CHAN_STATIC)
        end)
    end
end

local function paintBlocked(pnl, w, h)
    if pnl.IsBlocked and pnl:IsBlocked() then
        draw.RoundedBox(Sc(6), 0, 0, w, h, blockedOverlay)
    end
end

local PANEL = {}

function PANEL:Init()
    self.Risk = "classic"
    self.CanPlay = true
    self.Auto = false
    self.AutoRunning = false
    self.HighlightHit = nil
    self.LastSentBet = 0

    self.Container = self:Add("Panel")
    self.Container:Dock(FILL)
    self.Container:DockMargin(Sc(16), Sc(16), Sc(16), Sc(16))

    self.ControlsPanel = self.Container:Add("Panel")
    self.ControlsPanel:Dock(RIGHT)
    self.ControlsPanel:SetWide(Sc(280))
    self.ControlsPanel:DockMargin(Sc(16), 0, 0, 0)
    self.ControlsPanel.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(Sc(6), 0, 0, w, h, navbar)
    end

    self.GameContainer = self.Container:Add("Panel")
    self.GameContainer:Dock(FILL)
    self.GameContainer.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(Sc(6), 0, 0, w, h, navbar)
    end

    self.MultBar = self.GameContainer:Add("Panel")
    self.MultBar:Dock(BOTTOM)
    self.MultBar:SetTall(Sc(70))
    self.MultBar:DockMargin(Sc(10), Sc(6), Sc(10), Sc(10))
    self.MultBar.Paint = function(pnl, w, h)
        self:PaintMultBar(pnl, w, h)
    end

    self.GridPanel = self.GameContainer:Add("Keno.Grid")
    self.GridPanel:Dock(FILL)
    self.GridPanel:DockMargin(Sc(10), Sc(10), Sc(10), 0)
    self.GridPanel.OnSelectionChanged = function()
        self.HighlightHit = nil
    end
    self.GridPanel.OnDrawComplete = function(_, caughtUp)
        self:OnDrawComplete(caughtUp)
    end

    self:CreateControls()
    self:UpdateRiskButtons()
    self:UpdateModeButtons()
    self:UpdatePlayButton()

    hook.Add("Keno.PlayResult", self, self.OnResult)
    hook.Add("Keno.PlayFailed", self, self.OnFailed)
    hook.Add("Keno.DrawSettled", self, self.OnDrawSettled)
    hook.Add("UnifiedGambling.CurrencyChanged", self, self.OnCurrencyChanged)
end

function PANEL:OnCurrencyChanged()
    if self.AutoRunning then
        self:StopAuto()
    end
    if IsValid(self.BetInput) then
        self.BetInput:SetPlaceholder(FormatIn(BetCurrencyId(), 10000))
    end
end

local function makeLabel(parent, text)
    local lbl = parent:Add("DLabel")
    lbl:SetText(text)
    lbl:SetFont("Keno.Game.Label")
    lbl:SetTextColor(Color(210, 216, 226))
    lbl:Dock(TOP)
    lbl:DockMargin(Sc(12), 0, Sc(12), Sc(4))
    lbl:SetTall(Sc(16))
    return lbl
end

function PANEL:CreateControls()
    local cp = self.ControlsPanel

    local betLabel = makeLabel(cp, "Bet amount")
    betLabel:DockMargin(Sc(12), Sc(16), Sc(12), Sc(4))

    self.BetInput = cp:Add("XeninUI.TextEntry")
    self.BetInput:Dock(TOP)
    self.BetInput:DockMargin(Sc(12), 0, Sc(12), Sc(12))
    self.BetInput:SetTall(Sc(38))
    self.BetInput:SetFont("Keno.Game.Button")
    self.BetInput:SetPlaceholder(FormatIn(BetCurrencyId(), 10000))
    self.BetInput.textentry:SetNumeric(true)
    StyleInput(self.BetInput)

    makeLabel(cp, "Risk")

    local riskRow = cp:Add("Panel")
    riskRow:Dock(TOP)
    riskRow:SetTall(Sc(32))
    riskRow:DockMargin(Sc(12), 0, Sc(12), Sc(10))

    self.RiskButtons = {}
    local risks = Keno.Risks or {"classic", "low", "medium", "high"}
    local count = #risks
    for i, risk in ipairs(risks) do
        local btn = riskRow:Add("XeninUI.ButtonV2")
        btn:Dock(i == count and FILL or LEFT)
        btn:SetWide(Sc(61))
        if i > 1 then btn:DockMargin(Sc(4), 0, 0, 0) end
        local rcol = riskColors[risk] or accent
        btn:SetText(Keno.RiskLabels and Keno.RiskLabels[risk] or risk)
        btn:SetFont("Keno.Game.Small")
        btn:SetRoundness(Sc(6))
        btn:SetSolidColor(risk == self.Risk and rcol or inactive)
        btn:SetHoverColor(risk == self.Risk and rcol or shade(inactive, 16))
        btn.DoClick = function()
            self.Risk = risk
            self.HighlightHit = nil
            self:UpdateRiskButtons()
        end
        self.RiskButtons[risk] = btn
    end

    self.PicksRow = cp:Add("Panel")
    self.PicksRow:Dock(TOP)
    self.PicksRow:SetTall(Sc(34))
    self.PicksRow:DockMargin(Sc(12), 0, Sc(12), Sc(8))
    self.PicksRow.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(Sc(6), 0, 0, w, h, stage)
        draw.SimpleText("Picks", "Keno.Game.Small", Sc(12), h / 2, textDim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        local maxPicks = (Keno.Config and Keno.Config.MaxPicks) or 10
        local cnt = self.GridPanel and self.GridPanel.SelectedCount or 0
        if pnl.Count ~= cnt or pnl.Max ~= maxPicks then
            pnl.Count, pnl.Max = cnt, maxPicks
            pnl.Text = cnt .. " / " .. maxPicks
        end
        draw.SimpleText(pnl.Text, "Keno.Game.Stat", w - Sc(12), h / 2, PICKS_TEXT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    local actionRow = cp:Add("Panel")
    actionRow:Dock(TOP)
    actionRow:SetTall(Sc(34))
    actionRow:DockMargin(Sc(12), 0, Sc(12), Sc(8))

    local function selectionBlocked()
        return self.AutoRunning or (IsValid(self.GridPanel) and self.GridPanel.Locked)
    end

    local function modeBlocked()
        return self.AutoRunning
    end

    local autoPick = actionRow:Add("XeninUI.ButtonV2")
    autoPick:Dock(LEFT)
    autoPick:SetWide(Sc(124))
    autoPick:SetText("Auto pick")
    autoPick:SetFont("Keno.Game.Small")
    autoPick:SetRoundness(Sc(6))
    autoPick:SetSolidColor(accent)
    autoPick:SetHoverColor(accentHover)
    autoPick.IsBlocked = selectionBlocked
    autoPick.PaintOver = paintBlocked
    autoPick.DoClick = function()
        if self.AutoRunning then return end
        self.GridPanel:AutoPick((Keno.Config and Keno.Config.MaxPicks) or 10)
    end

    local clearBtn = actionRow:Add("XeninUI.ButtonV2")
    clearBtn:Dock(FILL)
    clearBtn:DockMargin(Sc(6), 0, 0, 0)
    clearBtn:SetText("Clear")
    clearBtn:SetFont("Keno.Game.Small")
    clearBtn:SetRoundness(Sc(6))
    clearBtn:SetSolidColor(inactive)
    clearBtn:SetHoverColor(shade(inactive, 16))
    clearBtn.IsBlocked = selectionBlocked
    clearBtn.PaintOver = paintBlocked
    clearBtn.DoClick = function()
        if self.AutoRunning then return end
        self.GridPanel:ClearSelection()
    end

    local modeRow = cp:Add("Panel")
    modeRow:Dock(TOP)
    modeRow:SetTall(Sc(30))
    modeRow:DockMargin(Sc(12), 0, Sc(12), Sc(8))

    self.ManualBtn = modeRow:Add("XeninUI.ButtonV2")
    self.ManualBtn:Dock(LEFT)
    self.ManualBtn:SetWide(Sc(124))
    self.ManualBtn:SetText("Manual")
    self.ManualBtn:SetFont("Keno.Game.Small")
    self.ManualBtn:SetRoundness(Sc(6))
    self.ManualBtn:SetSolidColor(accent)
    self.ManualBtn:SetHoverColor(accentHover)
    self.ManualBtn.IsBlocked = modeBlocked
    self.ManualBtn.PaintOver = paintBlocked
    self.ManualBtn.DoClick = function()
        if self.AutoRunning then return end
        self.Auto = false
        self:UpdateModeButtons()
        self:UpdatePlayButton()
    end

    self.AutoBtn = modeRow:Add("XeninUI.ButtonV2")
    self.AutoBtn:Dock(FILL)
    self.AutoBtn:DockMargin(Sc(6), 0, 0, 0)
    self.AutoBtn:SetText("Auto")
    self.AutoBtn:SetFont("Keno.Game.Small")
    self.AutoBtn:SetRoundness(Sc(6))
    self.AutoBtn:SetSolidColor(inactive)
    self.AutoBtn:SetHoverColor(shade(inactive, 16))
    self.AutoBtn.IsBlocked = modeBlocked
    self.AutoBtn.PaintOver = paintBlocked
    self.AutoBtn.DoClick = function()
        if self.AutoRunning then return end
        self.Auto = true
        self:UpdateModeButtons()
        self:UpdatePlayButton()
    end

    self:CreateAutoPanel(cp)

    self.PlayButton = cp:Add("XeninUI.ButtonV2")
    self.PlayButton:Dock(TOP)
    self.PlayButton:DockMargin(Sc(12), Sc(4), Sc(12), Sc(14))
    self.PlayButton:SetTall(Sc(46))
    self.PlayButton:SetText("Play")
    self.PlayButton:SetFont("Keno.Game.Button")
    self.PlayButton:SetRoundness(Sc(6))
    self.PlayButton:SetSolidColor(green)
    self.PlayButton:SetHoverColor(greenHover)
    self.PlayButton.IsBlocked = function()
        return not self.AutoRunning and not self:CanStartRound()
    end
    self.PlayButton.PaintOver = paintBlocked
    self.PlayButton.DoClick = function()
        self:OnPlayClicked()
    end
end

local function makeNumInput(parent, default)
    local inp = parent:Add("XeninUI.TextEntry")
    inp:Dock(TOP)
    inp:DockMargin(0, 0, 0, Sc(6))
    inp:SetTall(Sc(30))
    inp:SetFont("Keno.Game.Small")
    inp:SetText(default)
    inp.textentry:SetNumeric(true)
    StyleInput(inp)
    return inp
end

function PANEL:CreateAutoPanel(cp)
    self.AutoPanel = cp:Add("Panel")
    self.AutoPanel:Dock(TOP)
    self.AutoPanel:SetTall(Sc(184))
    self.AutoPanel:DockMargin(Sc(12), 0, Sc(12), Sc(8))
    self.AutoPanel:DockPadding(Sc(10), Sc(8), Sc(10), Sc(4))
    self.AutoPanel.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(Sc(6), 0, 0, w, h, stage)
    end

    local function lbl(text)
        local l = self.AutoPanel:Add("DLabel")
        l:SetText(text)
        l:SetFont("Keno.Game.Small")
        l:SetTextColor(textDim)
        l:Dock(TOP)
        l:SetTall(Sc(15))
        return l
    end

    lbl("Number of bets (0 = infinite)")
    self.AutoBets = makeNumInput(self.AutoPanel, "10")

    local pctRow = self.AutoPanel:Add("Panel")
    pctRow:Dock(TOP)
    pctRow:SetTall(Sc(45))

    local winCol = pctRow:Add("Panel")
    winCol:Dock(LEFT)
    winCol:SetWide(Sc(123))
    local winLbl = winCol:Add("DLabel")
    winLbl:SetText("On win +%")
    winLbl:SetFont("Keno.Game.Small")
    winLbl:SetTextColor(textDim)
    winLbl:Dock(TOP)
    winLbl:SetTall(Sc(15))
    self.AutoOnWin = makeNumInput(winCol, "0")

    local lossCol = pctRow:Add("Panel")
    lossCol:Dock(FILL)
    lossCol:DockMargin(Sc(6), 0, 0, 0)
    local lossLbl = lossCol:Add("DLabel")
    lossLbl:SetText("On loss +%")
    lossLbl:SetFont("Keno.Game.Small")
    lossLbl:SetTextColor(textDim)
    lossLbl:Dock(TOP)
    lossLbl:SetTall(Sc(15))
    self.AutoOnLoss = makeNumInput(lossCol, "0")

    local stopRow = self.AutoPanel:Add("Panel")
    stopRow:Dock(TOP)
    stopRow:SetTall(Sc(45))

    local spCol = stopRow:Add("Panel")
    spCol:Dock(LEFT)
    spCol:SetWide(Sc(123))
    local spLbl = spCol:Add("DLabel")
    spLbl:SetText("Stop profit")
    spLbl:SetFont("Keno.Game.Small")
    spLbl:SetTextColor(textDim)
    spLbl:Dock(TOP)
    spLbl:SetTall(Sc(15))
    self.AutoStopProfit = makeNumInput(spCol, "0")

    local slCol = stopRow:Add("Panel")
    slCol:Dock(FILL)
    slCol:DockMargin(Sc(6), 0, 0, 0)
    local slLbl = slCol:Add("DLabel")
    slLbl:SetText("Stop loss")
    slLbl:SetFont("Keno.Game.Small")
    slLbl:SetTextColor(textDim)
    slLbl:Dock(TOP)
    slLbl:SetTall(Sc(15))
    self.AutoStopLoss = makeNumInput(slCol, "0")
end

function PANEL:UpdateRiskButtons()
    for risk, btn in pairs(self.RiskButtons) do
        if IsValid(btn) then
            local rcol = riskColors[risk] or accent
            local active = risk == self.Risk
            btn:SetSolidColor(active and rcol or inactive)
            btn:SetHoverColor(active and rcol or shade(inactive, 16))
        end
    end
end

function PANEL:UpdateModeButtons()
    self.ManualBtn:SetSolidColor(self.Auto and inactive or accent)
    self.ManualBtn:SetHoverColor(self.Auto and shade(inactive, 16) or accentHover)
    self.AutoBtn:SetSolidColor(self.Auto and accent or inactive)
    self.AutoBtn:SetHoverColor(self.Auto and accentHover or shade(inactive, 16))
    if IsValid(self.AutoPanel) then
        self.AutoPanel:SetVisible(self.Auto)
    end
    self.ControlsPanel:InvalidateLayout()
end

function PANEL:UpdatePlayButton()
    if self.AutoRunning then
        self.PlayButton:SetText("Stop autobet")
        self.PlayButton:SetSolidColor(red)
        self.PlayButton:SetHoverColor(redHover)
    elseif self.Auto then
        self.PlayButton:SetText("Start autobet")
        self.PlayButton:SetSolidColor(green)
        self.PlayButton:SetHoverColor(greenHover)
    else
        self.PlayButton:SetText("Play")
        self.PlayButton:SetSolidColor(green)
        self.PlayButton:SetHoverColor(greenHover)
    end
end

function PANEL:GetBet()
    local bet = parseMoney(self.BetInput:GetText())
    return bet and math.floor(bet) or 0
end

function PANEL:CanStartRound()
    if not self.CanPlay or self.Awaiting or self.WaitingSettlementId then return false end
    return not (IsValid(self.GridPanel) and self.GridPanel.Drawing)
end

function PANEL:OnPlayClicked()
    if self.AutoRunning then
        sndClick()
        self:StopAuto()
        return
    end

    local started
    if self.Auto then
        started = self:StartAuto()
    else
        started = self:DoPlayOnce(self:GetBet())
    end

    if started then
        sndClick()
    end
end

function PANEL:DoPlayOnce(bet)
    if not self:CanStartRound() then return false end

    if not self.GridPanel or self.GridPanel.SelectedCount < 1 then
        UnifiedGambling.Notify("Pick at least one number!", "error", 4)
        return false
    end

    if not bet or bet <= 0 then
        UnifiedGambling.Notify("Please enter a valid bet amount!", "error", 4)
        return false
    end

    local picks = self.GridPanel:GetSelectedList()

    self.CanPlay = false
    self.Awaiting = true
    self.PlaySeq = (self.PlaySeq or 0) + 1
    self.LastSentBet = bet
    self.HighlightHit = nil
    self.GridPanel:SetLocked(true)

    local currency = BetCurrencyId()
    self.LastSentCurrency = currency

    net.Start("Keno.Play")
        net.WriteUInt(bet, 32)
        net.WriteString(self.Risk)
        net.WriteUInt(#picks, 4)
        for _, p in ipairs(picks) do
            net.WriteUInt(p, 6)
        end
        net.WriteString(currency)
    net.SendToServer()

    local cooldown = (Keno.Config and Keno.Config.Cooldown) or 0.5
    timer.Simple(cooldown, function()
        if IsValid(self) then
            self.CanPlay = true
        end
    end)

    local seq = self.PlaySeq
    timer.Simple(4, function()
        if not IsValid(self) or self.PlaySeq ~= seq or not self.Awaiting then return end
        self.Awaiting = false
        if self.AutoRunning then
            self:StopAuto()
        elseif IsValid(self.GridPanel) and not self.GridPanel.Drawing then
            self.GridPanel:SetLocked(false)
        end
    end)

    return true
end

function PANEL:StartAuto()
    if not self:CanStartRound() then return false end

    if self.GridPanel.SelectedCount < 1 then
        UnifiedGambling.Notify("Pick at least one number!", "error", 4)
        return false
    end

    local bet = self:GetBet()
    if bet <= 0 then
        UnifiedGambling.Notify("Please enter a valid bet amount!", "error", 4)
        return false
    end

    self.BaseBet = bet
    self.CurrentBet = bet
    self.SessionProfit = 0
    self.AutoOnWinPct = math.max(0, tonumber(self.AutoOnWin:GetText()) or 0)
    self.AutoOnLossPct = math.max(0, tonumber(self.AutoOnLoss:GetText()) or 0)
    self.AutoStopProfitVal = math.max(0, parseMoney(self.AutoStopProfit:GetText()) or 0)
    self.AutoStopLossVal = math.max(0, parseMoney(self.AutoStopLoss:GetText()) or 0)

    local bets = math.floor(tonumber(self.AutoBets:GetText()) or 0)
    self.BetsLeft = bets > 0 and bets or -1

    self.AutoRunning = true
    self:UpdatePlayButton()

    if not self:DoPlayOnce(self.CurrentBet) then
        self:StopAuto()
        return false
    end

    return true
end

function PANEL:StopAuto()
    self.AutoRunning = false
    self:UpdatePlayButton()
    if IsValid(self.GridPanel) and not self.GridPanel.Drawing and not self.Awaiting then
        self.GridPanel:SetLocked(false)
    end
end

function PANEL:AutoAdvance()
    if not self.AutoRunning then return end

    if self.LastRoundWon then
        if self.AutoOnWinPct > 0 then
            self.CurrentBet = math.max(1, math.floor(self.CurrentBet * (1 + self.AutoOnWinPct / 100)))
        else
            self.CurrentBet = self.BaseBet
        end
    else
        if self.AutoOnLossPct > 0 then
            self.CurrentBet = math.max(1, math.floor(self.CurrentBet * (1 + self.AutoOnLossPct / 100)))
        else
            self.CurrentBet = self.BaseBet
        end
    end

    if self.BetsLeft > 0 then
        self.BetsLeft = self.BetsLeft - 1
        if self.BetsLeft == 0 then
            self:StopAuto()
            UnifiedGambling.Notify("Autobet finished.", "info", 3)
            return
        end
    end

    if self.AutoStopProfitVal > 0 and self.SessionProfit >= self.AutoStopProfitVal then
        self:StopAuto()
        UnifiedGambling.Notify("Autobet stopped: profit target reached.", "success", 4)
        return
    end

    if self.AutoStopLossVal > 0 and self.SessionProfit <= -self.AutoStopLossVal then
        self:StopAuto()
        UnifiedGambling.Notify("Autobet stopped: loss limit reached.", "info", 4)
        return
    end

    local lp = LocalPlayer()
    local settledBalance = self.SettledDrawBalance
    self.SettledDrawBalance = nil
    if settledBalance ~= nil then
        if settledBalance < self.CurrentBet then
            self:StopAuto()
            UnifiedGambling.Notify("Autobet stopped: insufficient funds.", "error", 4)
            return
        end
    elseif IsCreditsMode() then
        if not UnifiedGambling.Wallet.CanAfford(lp, self.CurrentBet) then
            self:StopAuto()
            UnifiedGambling.Notify("Autobet stopped: not enough credits.", "error", 4)
            return
        end
    elseif lp.canAfford and not lp:canAfford(self.CurrentBet) then
        self:StopAuto()
        UnifiedGambling.Notify("Autobet stopped: insufficient funds.", "error", 4)
        return
    end

    timer.Simple(0.25, function()
        if not IsValid(self) or not self.AutoRunning then return end
        self.GridPanel:SetLocked(true)
        if not self:DoPlayOnce(self.CurrentBet) then
            self:StopAuto()
        end
    end)
end

function PANEL:OnResult(data)
    self.Awaiting = false
    local profit = (data.wonAmount or 0) - (self.LastSentBet or 0)
    self.LastRoundWon = data.won
    if self.AutoRunning then
        self.SessionProfit = (self.SessionProfit or 0) + profit
    end
    self.PendingResult = data
    self.PendingProfit = profit
    self.GridPanel:PlayDraw(data.picks, data.drawn, data.hits)
end

function PANEL:OnDrawComplete(caughtUp)
    local data = self.PendingResult
    self.PendingResult = nil
    if data and data.roundId then
        local settled = Keno.LastDrawSettlement
        if settled and settled.id == data.roundId then
            self.SettledDrawBalance = settled.balance
        else
            self.WaitingSettlementId = data.roundId
        end
        net.Start("Keno.FinishDraw")
        net.WriteUInt(data.roundId, 32)
        net.SendToServer()
    end
    if data then
        self.HighlightHit = data.hits

        if (self.PendingProfit or 0) > 0 then
            if not self.AutoRunning then
                local curr = Keno:GetCurrency(self.LastSentCurrency or BetCurrencyId()) or Keno:GetCurrency()
                UnifiedGambling.Notify("Won " .. curr:Format(data.wonAmount) .. " at x" .. string.format("%.2f", data.multiplier) .. "!",
                    "success", 4, green)
            end
            if not caughtUp then
                sndWin(data.multiplier)
            end
        end
    end

    if self.AutoRunning then
        self.GridPanel:SetLocked(true)
        if not self.WaitingSettlementId then self:AutoAdvance() end
    end
end

function PANEL:OnDrawSettled(id, balance)
    if self.WaitingSettlementId ~= id then return end
    self.WaitingSettlementId = nil
    self.SettledDrawBalance = balance
    if self.AutoRunning then self:AutoAdvance() end
end

function PANEL:OnFailed(err)
    self.Awaiting = false
    if self.AutoRunning then
        self:StopAuto()
    elseif IsValid(self.GridPanel) and not self.GridPanel.Drawing then
        self.GridPanel:SetLocked(false)
    end
end

function PANEL:PaintMultBar(pnl, w, h)
    local maxPicks = (Keno.Config and Keno.Config.MaxPicks) or 10
    local spots = self.GridPanel and self.GridPanel.SelectedCount or 0
    if spots == 0 then
        XeninUI:DrawRoundedBox(Sc(6), 0, 0, w, h, stage)
        draw.SimpleText("Select 1 - " .. maxPicks .. " numbers to play", "Keno.Mult.Hint", w / 2, h / 2, textDim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        return
    end

    local n = spots + 1
    local gap = Sc(6)
    local segW = (w - gap * (n - 1)) / n
    local lift = Sc(3)

    for k = 0, spots do
        local mult = Keno:GetMultiplier(self.Risk, spots, k)
        local active = mult > 0
        local highlighted = (self.HighlightHit == k and (k > 0 or active))
        local x = k * (segW + gap)

        local face, valColor, hitColor
        if highlighted then
            face, valColor, hitColor = green, MULT_HIGHLIGHT_VAL, MULT_HIGHLIGHT_HIT
        elseif active then
            face, valColor, hitColor = MULT_ACTIVE, MULT_ACTIVE_VAL, MULT_ACTIVE_HIT
        else
            face, valColor, hitColor = MULT_IDLE, MULT_IDLE_VAL, MULT_IDLE_HIT
        end

        draw.RoundedBox(Sc(8), x, 0, segW, h, edgeOf(face))
        draw.RoundedBox(Sc(8), x, 0, segW, h - lift, face)

        local fcy = (h - lift) / 2
        local valText = "0.00x"
        if active then
            valText = multText[mult]
            if not valText then
                valText = string.format("%.2f", mult) .. "x"
                multText[mult] = valText
            end
        end
        draw.SimpleText(valText, "Keno.Mult.Val", x + segW / 2, fcy - Sc(8), valColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        local label = K_TEXT[k]
        surface.SetFont("Keno.Mult.K")
        local tw = surface.GetTextSize(label)
        local gemS, gemGap = Sc(4), Sc(5)
        local groupW = gemS + gemGap + tw
        local gx = x + segW / 2 - groupW / 2 + gemS
        local gy = fcy + Sc(12)
        drawGem(gx, gy, gemS, hitColor)
        draw.SimpleText(label, "Keno.Mult.K", gx + gemS + gemGap, gy, hitColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
end

function PANEL:OnRemove()
    hook.Remove("Keno.PlayResult", self)
    hook.Remove("Keno.PlayFailed", self)
    hook.Remove("Keno.DrawSettled", self)
    hook.Remove("UnifiedGambling.CurrencyChanged", self)
end

vgui.Register("Keno.Game", PANEL, "XeninUI.Panel")

