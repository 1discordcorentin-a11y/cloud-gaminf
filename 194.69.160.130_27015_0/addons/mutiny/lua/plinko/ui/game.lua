-- oink.industries
-- lua source: addons/mutiny/lua/plinko/ui/game.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local S = MutinyUI.M

local function CreateFonts()
    XeninUI:CreateFont("Plinko.Game.Subtitle", S(18))
    XeninUI:CreateFont("Plinko.Game.Button", S(18))
    XeninUI:CreateFont("Plinko.Game.Info", S(16))
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "Plinko.Game.Fonts", CreateFonts)

CreateClientConVar("plinko_social_balls", "1", true, false, "Show other players' balls with their avatar")

local cvCasinoMute = CreateClientConVar("mutiny_casino_muted", "0", true, false, "Mute all casino game sounds", 0, 1)

local PURPLE = Color(147, 112, 219)
local PURPLE_HOVER = Color(127, 92, 199)
local BLUE = Color(52, 152, 219)
local BLUE_HOVER = Color(41, 128, 185)
local UNSELECTED = Color(50, 50, 50)
local INPUT_BG = Color(26, 26, 28)
local EXPERT = Color(200, 60, 200)

local function StyleInput(entry)
    entry.Paint = function(pnl, w, h)
        draw.RoundedBox(S(6), 0, 0, w, h, INPUT_BG)
    end
end

local function ClickSound()
    if cvCasinoMute:GetBool() then return end
    UnifiedGambling.Audio.PlaySound("garrysmod/ui_click.wav")
end

local MASS_MIN = 2
local MASS_MAX = 100
local MASS_RENDER_MAX = 100
local SOCIAL_MASS_RENDER_MAX = 24

local function BetCurrencyId()
    local W = UnifiedGambling and UnifiedGambling.Wallet
    if W and W.XeninCurrencyId then return W.XeninCurrencyId() end
    return Plinko:GetCurrencyIfNil()
end

local function FormatIn(currencyId, amount)
    local curr = Plinko:GetCurrency(currencyId) or Plinko:GetCurrency()
    return curr:Format(amount)
end

local function ParseBet(text)
    return (BRICKS_SERVER and BRICKS_SERVER.Func and BRICKS_SERVER.Func.ParseMoney(text)) or tonumber(text)
end

local function RiskName(risk)
    return risk:sub(1, 1):upper() .. risk:sub(2)
end

local function AckMassBall(massId, index)
    if not massId then return end

    net.Start("Plinko.MassBallLanded")
        net.WriteUInt(massId, 32)
        net.WriteUInt(index, 8)
    net.SendToServer()
end

local PANEL = {}

function PANEL:Init()
    self.Rows = 16
    self.Risk = "high"
    self.AutoDropActive = false
    self.AutoDropSpeed = 1
    self.ActiveBalls = {}
    self.CompactMode = false

    self.Container = self:Add("Panel")
    self.Container:Dock(FILL)
    self.Container:DockMargin(S(16), S(16), S(16), S(16))

    self.ControlsWrap = self.Container:Add("Panel")
    self.ControlsWrap:Dock(RIGHT)
    self.ControlsWrap:SetWide(S(340))
    self.ControlsWrap:DockMargin(S(16), 0, 0, 0)
    self.ControlsWrap.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(S(6), 0, 0, w, h, XeninUI.Theme.Navbar)
    end

    self.ControlsPanel = self.ControlsWrap:Add("Panel")
    self.ControlsPanel:Dock(FILL)
    self.ControlsPanel.Paint = function() end

    self.BoardContainer = self.Container:Add("Panel")
    self.BoardContainer:Dock(FILL)
    self.BoardContainer.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(S(6), 0, 0, w, h, XeninUI.Theme.Navbar)
    end

    self.Board = self.BoardContainer:Add("Plinko.GameBoard")
    self.Board:Dock(FILL)
    self.Board:DockMargin(S(8), S(8), S(8), S(8))

    self:CreateControls()

    hook.Add("Plinko.BallDropped", self, self.OnBallDropped)
    hook.Add("Plinko.BallLanded", self, self.OnBallLandedInSlot)
    hook.Add("Plinko.WinningsReceived", self, self.OnWinningsReceived)
    hook.Add("Plinko.SocialBallDropped", self, self.OnSocialBallDropped)
    hook.Add("Plinko.SocialMassDropped", self, self.OnSocialMassDropped)
    hook.Add("Plinko.MassDropped", self, self.OnMassDropped)
    hook.Add("Plinko.DropRejected", self, self.OnDropRejected)
    hook.Add("UnifiedGambling.CurrencyChanged", self, self.OnCurrencyChanged)

    self.SocialConVarCallbackId = "Plinko.SocialPurge." .. tostring(self)
    cvars.AddChangeCallback("plinko_social_balls", function(_, _, new)
        if not IsValid(self) then return end
        if tobool(new) == false then
            self:PurgeSocialBalls()
        end
    end, self.SocialConVarCallbackId)

    net.Start("Plinko.SessionStart")
    net.SendToServer()
end

function PANEL:CreateControls()
    local M = S(14)

    local betLabel = self.ControlsPanel:Add("DLabel")
    betLabel:SetText("Bet amount")
    betLabel:SetFont("Plinko.Game.Subtitle")
    betLabel:SetTextColor(Color(220, 220, 220))
    betLabel:Dock(TOP)
    betLabel:DockMargin(M, S(14), M, S(6))
    betLabel:SetTall(S(22))
    self:ShowBetCap(betLabel, true)

    self.BetInput = self.ControlsPanel:Add("XeninUI.TextEntry")
    self.BetInput:Dock(TOP)
    self.BetInput:DockMargin(M, 0, M, S(12))
    self.BetInput:SetTall(S(42))
    self.BetInput:SetFont("Plinko.Game.Button")
    self.BetInput:SetPlaceholder(FormatIn(BetCurrencyId(), 10000))
    self.BetInput.textentry:SetNumeric(true)
    self.BetInput.textentry.OnChange = function() self:ClampBet() end
    StyleInput(self.BetInput)

    local riskLabel = self.ControlsPanel:Add("DLabel")
    riskLabel:SetText("Risk level")
    riskLabel:SetFont("Plinko.Game.Subtitle")
    riskLabel:SetTextColor(Color(220, 220, 220))
    riskLabel:Dock(TOP)
    riskLabel:DockMargin(M, 0, M, S(6))
    riskLabel:SetTall(S(22))

    local riskPanel = self.ControlsPanel:Add("Panel")
    riskPanel:Dock(TOP)
    riskPanel:SetTall(S(38))
    riskPanel:DockMargin(M, 0, M, S(12))

    local expert = Plinko.Multipliers and Plinko.Multipliers[16] and Plinko.Multipliers[16].expert ~= nil
    if not expert and self.Risk == "expert" then
        self.Risk = "high"
    end

    local function CreateRiskButton(risk, color)
        local btn = riskPanel:Add("XeninUI.ButtonV2")
        btn:Dock(LEFT)
        btn:SetWide(expert and S(70) or S(95))
        btn:DockMargin(0, 0, S(5), 0)
        btn:SetText(risk:sub(1,1):upper() .. risk:sub(2))
        btn:SetFont("Plinko.Game.Button")
        btn:SetRoundness(S(6))
        btn:SetSolidColor(self.Risk == risk and color or UNSELECTED)
        btn:SetHoverColor(color)
        btn.DoClick = function()
            if #self.ActiveBalls > 0 then
                UnifiedGambling.Notify("Wait for your balls to land before changing risk", "error", 3)
                return
            end
            self.Risk = risk
            self.Board:SetRows(16, risk)
            self:UpdateRiskButtons()
            self:ClampBet()
        end
        btn.UpdateState = function(pnl)
            pnl:SetSolidColor(self.Risk == risk and color or UNSELECTED)
        end
        btn.Color = color
        return btn
    end

    self.RiskButtons = {
        CreateRiskButton("low", Color(100, 200, 100)),
        CreateRiskButton("medium", Color(255, 165, 0)),
        CreateRiskButton("high", Color(255, 100, 100))
    }
    if expert then
        self.RiskButtons[4] = CreateRiskButton("expert", EXPERT)
    end

    local speedLabel = self.ControlsPanel:Add("DLabel")
    speedLabel:SetText("Auto speed: " .. string.format("%.1f/s", 1/self.AutoDropSpeed))
    speedLabel:SetFont("Plinko.Game.Subtitle")
    speedLabel:SetTextColor(Color(220, 220, 220))
    speedLabel:Dock(TOP)
    speedLabel:DockMargin(M, 0, M, S(6))
    speedLabel:SetTall(S(22))

    local speedPanel = self.ControlsPanel:Add("Panel")
    speedPanel:Dock(TOP)
    speedPanel:SetTall(S(38))
    speedPanel:DockMargin(M, 0, M, S(14))

    local function CreateSpeedButton(speed, label)
        local btn = speedPanel:Add("XeninUI.ButtonV2")
        btn:Dock(LEFT)
        btn:SetWide(S(70))
        btn:DockMargin(0, 0, S(5), 0)
        btn:SetText(label)
        btn:SetFont("Plinko.Game.Button")
        btn:SetRoundness(S(6))
        btn:SetSolidColor(math.abs(self.AutoDropSpeed - speed) < 0.01 and BLUE or UNSELECTED)
        btn:SetHoverColor(BLUE_HOVER)
        btn.DoClick = function()
            self.AutoDropSpeed = speed
            self:UpdateSpeedButtons()
            speedLabel:SetText("Auto speed: " .. string.format("%.1f/s", 1/self.AutoDropSpeed))
            if self.AutoDropActive then
                self:StartAutoDrop()
            end
        end
        btn.UpdateState = function(pnl)
            pnl:SetSolidColor(math.abs(self.AutoDropSpeed - speed) < 0.01 and BLUE or UNSELECTED)
        end
        btn.Speed = speed
        return btn
    end

    self.SpeedButtons = {
        CreateSpeedButton(1, "1x"),
        CreateSpeedButton(0.5, "2x"),
        CreateSpeedButton(0.33, "3x"),
        CreateSpeedButton(0.2, "5x")
    }

    self.DropButton = self.ControlsPanel:Add("XeninUI.ButtonV2")
    self.DropButton:Dock(TOP)
    self.DropButton:DockMargin(M, 0, M, S(8))
    self.DropButton:SetTall(S(52))
    self.DropButton:SetText("Drop ball")
    self.DropButton:SetFont("Plinko.Game.Button")
    self.DropButton:SetRoundness(S(6))
    self.DropButton:SetSolidColor(BLUE)
    self.DropButton:SetHoverColor(BLUE_HOVER)
    self.DropButton.DoClick = function(btn)
        ClickSound()
        self:DropBall()
    end

    self.AutoDropButton = self.ControlsPanel:Add("XeninUI.ButtonV2")
    self.AutoDropButton:Dock(TOP)
    self.AutoDropButton:DockMargin(M, 0, M, S(12))
    self.AutoDropButton:SetTall(S(44))
    self.AutoDropButton:SetText("Auto drop")
    self.AutoDropButton:SetFont("Plinko.Game.Button")
    self.AutoDropButton:SetRoundness(S(6))
    self.AutoDropButton:SetSolidColor(XeninUI.Theme.Green)
    self.AutoDropButton:SetHoverColor(Color(39, 174, 96))
    self.AutoDropButton.DoClick = function(btn)
        ClickSound()
        self:SetAutoDrop(!self.AutoDropActive)
    end

    local massRow = self.ControlsPanel:Add("Panel")
    massRow:Dock(TOP)
    massRow:SetTall(S(42))
    massRow:DockMargin(M, 0, M, S(12))

    self.MassInput = massRow:Add("XeninUI.TextEntry")
    self.MassInput:Dock(LEFT)
    self.MassInput:SetWide(S(80))
    self.MassInput:DockMargin(0, 0, S(8), 0)
    self.MassInput:SetFont("Plinko.Game.Button")
    self.MassInput:SetPlaceholder("10")
    self.MassInput.textentry:SetNumeric(true)
    self.MassInput:SetText("10")
    StyleInput(self.MassInput)

    self.MassDropButton = massRow:Add("XeninUI.ButtonV2")
    self.MassDropButton:Dock(FILL)
    self.MassDropButton:SetText("Mass drop (" .. MASS_MIN .. "-" .. MASS_MAX .. ")")
    self.MassDropButton:SetFont("Plinko.Game.Button")
    self.MassDropButton:SetRoundness(S(6))
    self.MassDropButton:SetSolidColor(PURPLE)
    self.MassDropButton:SetHoverColor(PURPLE_HOVER)
    self.MassDropButton.DoClick = function(btn)
        ClickSound()
        self:DoMassDrop()
    end

    local socialRow = self.ControlsPanel:Add("Panel")
    socialRow:Dock(TOP)
    socialRow:SetTall(S(30))
    socialRow:DockMargin(M, 0, M, 0)
    socialRow.Paint = function() end

    local socialLabel = socialRow:Add("DLabel")
    socialLabel:Dock(LEFT)
    socialLabel:SetText("Show other players")
    socialLabel:SetFont("Plinko.Game.Subtitle")
    socialLabel:SetTextColor(Color(220, 220, 220))
    socialLabel:SizeToContents()

    self.SocialCheckbox = socialRow:Add("XeninUI.Checkbox")
    self.SocialCheckbox:Dock(RIGHT)
    self.SocialCheckbox:SetWide(S(80))
    self.SocialCheckbox:SetStateText("Off", "On")
    self.SocialCheckbox:SetState(GetConVar("plinko_social_balls"):GetBool(), true)
    self.SocialCheckbox.OnStateChanged = function(pnl, state)
        RunConsoleCommand("plinko_social_balls", state and "1" or "0")
    end

    self.Board:SetRows(16, self.Risk)
end

function PANEL:UpdateRiskButtons()
    for _, btn in ipairs(self.RiskButtons) do
        btn:UpdateState()
        if #self.ActiveBalls > 0 then
            btn:SetSolidColor(Color(60, 60, 60))
        end
    end
end

function PANEL:UpdateSpeedButtons()
    for _, btn in ipairs(self.SpeedButtons) do
        btn:UpdateState()
    end
end

function PANEL:BetCap()
    if not Plinko.GetMaxBet then return end
    local max = Plinko:GetMaxBet(self.Risk)
    if not max or max >= Plinko.Config.MaxBet then return end
    local ply = LocalPlayer()
    local mult = IsValid(ply) and MVPPlus and MVPPlus.GetBetMultiplier and MVPPlus:GetBetMultiplier(ply) or 1
    return math.floor(max * math.max(1, tonumber(mult) or 1))
end

function PANEL:ShowBetCap(label, long)
    label.PaintOver = function(pnl, w, h)
        local cap = self:BetCap()
        if not cap then return end
        local risk, currency = self.Risk, BetCurrencyId()
        if pnl.CapValue ~= cap or pnl.CapRisk ~= risk or pnl.CapCurrency ~= currency then
            pnl.CapValue, pnl.CapRisk, pnl.CapCurrency = cap, risk, currency
            pnl.CapText = (long and (RiskName(risk) .. " max ") or "Max ") .. FormatIn(currency, cap)
        end
        draw.SimpleText(pnl.CapText, pnl:GetFont(), w, h / 2, EXPERT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
end

function PANEL:ClampBet()
    local cap = self:BetCap()
    if not cap or not IsValid(self.BetInput) then return false end
    local bet = ParseBet(self.BetInput:GetText())
    if not bet or bet <= cap then return false end
    local text = string.format("%d", cap)
    self.BetInput:SetText(text)
    self.BetInput.textentry:SetCaretPos(#text)
    UnifiedGambling.Notify("Maximum bet on " .. RiskName(self.Risk) .. " is " .. FormatIn(BetCurrencyId(), cap), "info", 4)
    return true
end

function PANEL:DropBall()
    if self:ClampBet() then
        if self.AutoDropActive then self:SetAutoDrop(false) end
        return
    end

    local betAmount = ParseBet(self.BetInput:GetText())
    if !betAmount or betAmount <= 0 then
        UnifiedGambling.Notify("Enter a valid bet amount", "error", 4)
        if self.AutoDropActive then self:SetAutoDrop(false) end
        return
    end

    local currency = BetCurrencyId()

    net.Start("Plinko.DropBall")
        net.WriteUInt(betAmount, 32)
        net.WriteUInt(16, 8)
        net.WriteString(self.Risk)
        net.WriteString(currency)
    net.SendToServer()
end

function PANEL:AutoDropTimerName()
    self.AutoDropTimerId = self.AutoDropTimerId or "PlinkoAutoDrop_" .. tostring(self):sub(-8) .. "_" .. SysTime()
    return self.AutoDropTimerId
end

function PANEL:SetAutoDrop(active)
    self.AutoDropActive = active
    local btn = self.AutoDropButton
    if IsValid(btn) then
        if active then
            btn:SetText(self.CompactMode and "Stop" or "Stop auto")
            btn:SetSolidColor(XeninUI.Theme.Red)
            btn:SetHoverColor(Color(200, 50, 50))
        else
            btn:SetText(self.CompactMode and "Auto" or "Auto drop")
            btn:SetSolidColor(XeninUI.Theme.Green)
            btn:SetHoverColor(Color(39, 174, 96))
        end
    end
    if active then
        self:StartAutoDrop()
    else
        self:StopAutoDrop()
        self:EndSession()
    end
end

function PANEL:OnDropRejected()
    if self.AutoDropActive then
        self:SetAutoDrop(false)
    end
end

function PANEL:OnCurrencyChanged()
    if self.AutoDropActive then
        self:SetAutoDrop(false)
    end
    if IsValid(self.BetInput) then
        self.BetInput:SetPlaceholder(FormatIn(BetCurrencyId(), 10000))
    end
end

function PANEL:StartAutoDrop()
    if !self.AutoDropActive then return end

    local name = self:AutoDropTimerName()
    timer.Remove(name)
    timer.Create(name, self.AutoDropSpeed, 0, function()
        if not IsValid(self) or not self.AutoDropActive then
            timer.Remove(name)
            return
        end
        self:DropBall()
    end)
end

function PANEL:StopAutoDrop()
    if self.AutoDropTimerId then
        timer.Remove(self.AutoDropTimerId)
    end
end

function PANEL:OnBallDropped(data)
    self.LastBallCurrency = data.currency
    table.insert(self.ActiveBalls, {
        ballId = data.ballId,
        slot = data.slot,
        currency = data.currency
    })
    self.Board:AnimateBall(data.path, data.slot, data.ballId)
    self:UpdateRiskButtons()
end

function PANEL:OnBallLandedInSlot(slot, multiplier, ballId)
    for i, ballData in ipairs(self.ActiveBalls) do
        if ballData.ballId == ballId then
            self.LastBallCurrency = ballData.currency or self.LastBallCurrency
            net.Start("Plinko.BallLanded")
                net.WriteUInt(ballData.ballId, 32)
            net.SendToServer()
            table.remove(self.ActiveBalls, i)
            self:UpdateRiskButtons()
            break
        end
    end
end

function PANEL:OnWinningsReceived(data)
    if not data.won or (data.multiplier or 0) < 10 then return end
    UnifiedGambling.Notify("Won " .. FormatIn(self.LastBallCurrency or BetCurrencyId(), data.winnings) .. " on a " .. math.floor(data.multiplier + 0.5) .. "x", "success", 5, Color(255, 215, 0))
end

function PANEL:DoMassDrop()
    if self:ClampBet() then return end

    local betAmount = ParseBet(self.BetInput:GetText())
    if !betAmount or betAmount <= 0 then
        UnifiedGambling.Notify("Enter a valid bet amount", "error", 4)
        return
    end

    local count = tonumber(self.MassInput:GetText())
    if !count or count < MASS_MIN or count > MASS_MAX then
        UnifiedGambling.Notify("Ball count must be between " .. MASS_MIN .. " and " .. MASS_MAX, "error", 4)
        return
    end
    count = math.floor(count)

    local currency = BetCurrencyId()
    self.MassDropCurrency = currency

    net.Start("Plinko.MassDrop")
        net.WriteUInt(betAmount, 32)
        net.WriteUInt(count, 8)
        net.WriteUInt(16, 8)
        net.WriteString(self.Risk)
        net.WriteString(currency)
    net.SendToServer()
end

function PANEL:OnMassDropped(data)
    if not data or not data.results then return end

    local count = #data.results
    local renderCount = math.min(count, MASS_RENDER_MAX)
    local stagger = renderCount > 20 and 0.06 or 0.1
    local massId = data.massId

    if count > renderCount then
        UnifiedGambling.Notify("Animating " .. renderCount .. " of " .. count .. " balls. All results are paid.", "info", 4)
    end

    local best, paid = 0, 0
    for _, r in ipairs(data.results) do
        best = math.max(best, r.multiplier or 0)
        paid = paid + (r.winnings or 0)
    end
    local stake = (data.betAmount or 0) * count
    local remaining = renderCount
    local massCurrency = self.MassDropCurrency or BetCurrencyId()

    local function Landed()
        remaining = remaining - 1
        if remaining ~= 0 or not IsValid(self) then return end
        local curr = Plinko:GetCurrency(massCurrency) or Plinko:GetCurrency()
        UnifiedGambling.Notify(count .. " balls paid " .. curr:Format(paid) .. " from " .. curr:Format(stake), paid > stake and "success" or "info", 5)
        if IsValid(self.Board) and self.Board.PlayOutcome and (best >= 10 or paid > stake) then
            self.Board:PlayOutcome(best >= 10)
        end
    end

    local animated = 0
    for i, r in ipairs(data.results) do
        if animated >= renderCount then
            local index = i
            timer.Simple(0, function()
                AckMassBall(massId, index)
            end)
            continue
        end

        animated = animated + 1
        local delay = (animated - 1) * stagger
        local index = i
        local path = r.path
        local slot = r.slot
        timer.Simple(delay, function()
            if not IsValid(self) or not IsValid(self.Board) then return end
            local started = self.Board:AnimateBallSilent(path, slot, function()
                AckMassBall(massId, index)
                Landed()
            end)
            if started == false then
                AckMassBall(massId, index)
                Landed()
            end
        end)
    end
end

function PANEL:OnSocialBallDropped(ply, slot, rows)
    if not GetConVar("plinko_social_balls"):GetBool() then return end
    if not IsValid(self.Board) then return end
    if IsValid(ply) and ply:SteamID64() == LocalPlayer():SteamID64() then return end
    self.Board:AnimateSocialBall(ply, slot)
end

function PANEL:OnSocialMassDropped(ply, slots, rows)
    if not GetConVar("plinko_social_balls"):GetBool() then return end
    if not IsValid(self.Board) then return end
    if IsValid(ply) and ply:SteamID64() == LocalPlayer():SteamID64() then return end

    local count = math.min(#slots, SOCIAL_MASS_RENDER_MAX)
    local step = math.max(1, math.floor(#slots / count))
    local rendered = 0

    for i = 1, #slots, step do
        if rendered >= count then break end
        rendered = rendered + 1
        local slot = slots[i]
        timer.Simple((rendered - 1) * 0.12, function()
            if not GetConVar("plinko_social_balls"):GetBool() then return end
            if IsValid(self) and IsValid(self.Board) and IsValid(ply) then
                self.Board:AnimateSocialBall(ply, slot)
            end
        end)
    end
end

function PANEL:PurgeSocialBalls()
    if not IsValid(self.Board) then return end
    local balls = self.Board.Balls
    if not balls then return end
    for i = #balls, 1, -1 do
        local b = balls[i]
        if b and b.isSocial then
            if IsValid(b.avatarPanel) then b.avatarPanel:Remove() end
            table.remove(balls, i)
        end
    end
end

function PANEL:OnRemove()
    hook.Remove("UnifiedGambling.CurrencyChanged", self)
    self.AutoDropActive = false
    self:StopAutoDrop()
    if self.SocialConVarCallbackId then
        cvars.RemoveChangeCallback("plinko_social_balls", self.SocialConVarCallbackId)
    end
    net.Start("Plinko.SessionEnd")
    net.SendToServer()
end

function PANEL:EndSession()
    net.Start("Plinko.SessionEnd")
    net.SendToServer()
    net.Start("Plinko.SessionStart")
    net.SendToServer()
end

function PANEL:SetCompactMode()
    self.CompactMode = true

    self.ControlsPanel:Clear()
    self.ControlsPanel:SetWide(S(200))
    self.ControlsPanel:DockMargin(S(8), 0, 0, 0)

    local margin = S(8)

    local betLabel = self.ControlsPanel:Add("DLabel")
    betLabel:SetText("Bet amount")
    betLabel:SetFont("Plinko.Game.Info")
    betLabel:SetTextColor(Color(220, 220, 220))
    betLabel:Dock(TOP)
    betLabel:DockMargin(margin, S(12), margin, S(4))
    betLabel:SetTall(S(20))
    self:ShowBetCap(betLabel, false)

    self.BetInput = self.ControlsPanel:Add("XeninUI.TextEntry")
    self.BetInput:Dock(TOP)
    self.BetInput:DockMargin(margin, 0, margin, S(8))
    self.BetInput:SetTall(S(32))
    self.BetInput:SetFont("Plinko.Game.Info")
    self.BetInput:SetPlaceholder(FormatIn(BetCurrencyId(), 10000))
    self.BetInput.textentry:SetNumeric(true)
    self.BetInput.textentry.OnChange = function() self:ClampBet() end
    StyleInput(self.BetInput)

    local riskLabel = self.ControlsPanel:Add("DLabel")
    riskLabel:SetText("Risk")
    riskLabel:SetFont("Plinko.Game.Info")
    riskLabel:SetTextColor(Color(220, 220, 220))
    riskLabel:Dock(TOP)
    riskLabel:DockMargin(margin, 0, margin, S(4))
    riskLabel:SetTall(S(20))

    local riskPanel = self.ControlsPanel:Add("Panel")
    riskPanel:Dock(TOP)
    riskPanel:SetTall(S(28))
    riskPanel:DockMargin(margin, 0, margin, S(8))

    local expert = Plinko.Multipliers and Plinko.Multipliers[16] and Plinko.Multipliers[16].expert ~= nil
    if not expert and self.Risk == "expert" then
        self.Risk = "high"
    end

    local function CreateCompactRiskButton(risk, color)
        local btn = riskPanel:Add("XeninUI.ButtonV2")
        btn:Dock(LEFT)
        btn:SetWide(expert and S(43) or S(58))
        btn:DockMargin(0, 0, expert and S(3) or S(4), 0)
        btn:SetText(risk:sub(1,1):upper())
        btn:SetFont("Plinko.Game.Info")
        btn:SetRoundness(S(4))
        btn:SetSolidColor(self.Risk == risk and color or UNSELECTED)
        btn:SetHoverColor(color)
        btn.DoClick = function()
            if #self.ActiveBalls > 0 then
                UnifiedGambling.Notify("Wait for your balls to land before changing risk", "error", 3)
                return
            end
            self.Risk = risk
            self.Board:SetRows(16, risk)
            self:UpdateRiskButtons()
            self:ClampBet()
        end
        btn.UpdateState = function(pnl)
            pnl:SetSolidColor(self.Risk == risk and color or UNSELECTED)
        end
        btn.Color = color
        return btn
    end

    self.RiskButtons = {
        CreateCompactRiskButton("low", Color(100, 200, 100)),
        CreateCompactRiskButton("medium", Color(255, 165, 0)),
        CreateCompactRiskButton("high", Color(255, 100, 100))
    }
    if expert then
        self.RiskButtons[4] = CreateCompactRiskButton("expert", EXPERT)
    end

    local speedLabel = self.ControlsPanel:Add("DLabel")
    speedLabel:SetText("Speed: " .. string.format("%.0f/s", 1/self.AutoDropSpeed))
    speedLabel:SetFont("Plinko.Game.Info")
    speedLabel:SetTextColor(Color(220, 220, 220))
    speedLabel:Dock(TOP)
    speedLabel:DockMargin(margin, 0, margin, S(4))
    speedLabel:SetTall(S(20))
    self.SpeedLabel = speedLabel

    local speedPanel = self.ControlsPanel:Add("Panel")
    speedPanel:Dock(TOP)
    speedPanel:SetTall(S(28))
    speedPanel:DockMargin(margin, 0, margin, S(8))

    local function CreateCompactSpeedButton(speed, label)
        local btn = speedPanel:Add("XeninUI.ButtonV2")
        btn:Dock(LEFT)
        btn:SetWide(S(43))
        btn:DockMargin(0, 0, S(3), 0)
        btn:SetText(label)
        btn:SetFont("Plinko.Game.Info")
        btn:SetRoundness(S(4))
        btn:SetSolidColor(math.abs(self.AutoDropSpeed - speed) < 0.01 and BLUE or UNSELECTED)
        btn:SetHoverColor(BLUE_HOVER)
        btn.DoClick = function()
            self.AutoDropSpeed = speed
            self:UpdateSpeedButtons()
            self.SpeedLabel:SetText("Speed: " .. string.format("%.0f/s", 1/self.AutoDropSpeed))
            if self.AutoDropActive then
                self:StartAutoDrop()
            end
        end
        btn.UpdateState = function(pnl)
            pnl:SetSolidColor(math.abs(self.AutoDropSpeed - speed) < 0.01 and BLUE or UNSELECTED)
        end
        btn.Speed = speed
        return btn
    end

    self.SpeedButtons = {
        CreateCompactSpeedButton(1, "1x"),
        CreateCompactSpeedButton(0.5, "2x"),
        CreateCompactSpeedButton(0.33, "3x"),
        CreateCompactSpeedButton(0.2, "5x")
    }

    self.DropButton = self.ControlsPanel:Add("XeninUI.ButtonV2")
    self.DropButton:Dock(TOP)
    self.DropButton:DockMargin(margin, S(8), margin, S(4))
    self.DropButton:SetTall(S(36))
    self.DropButton:SetText("Drop")
    self.DropButton:SetFont("Plinko.Game.Info")
    self.DropButton:SetRoundness(S(4))
    self.DropButton:SetSolidColor(BLUE)
    self.DropButton:SetHoverColor(BLUE_HOVER)
    self.DropButton.DoClick = function(btn)
        ClickSound()
        self:DropBall()
    end

    self.AutoDropButton = self.ControlsPanel:Add("XeninUI.ButtonV2")
    self.AutoDropButton:Dock(TOP)
    self.AutoDropButton:DockMargin(margin, 0, margin, S(8))
    self.AutoDropButton:SetTall(S(32))
    self.AutoDropButton:SetText("Auto")
    self.AutoDropButton:SetFont("Plinko.Game.Info")
    self.AutoDropButton:SetRoundness(S(4))
    self.AutoDropButton:SetSolidColor(XeninUI.Theme.Green)
    self.AutoDropButton:SetHoverColor(Color(39, 174, 96))
    self.AutoDropButton.DoClick = function(btn)
        ClickSound()
        self:SetAutoDrop(!self.AutoDropActive)
    end

    local massLabel = self.ControlsPanel:Add("DLabel")
    massLabel:SetText("Mass drop")
    massLabel:SetFont("Plinko.Game.Info")
    massLabel:SetTextColor(Color(220, 220, 220))
    massLabel:Dock(TOP)
    massLabel:DockMargin(margin, 0, margin, S(4))
    massLabel:SetTall(S(20))

    self.MassInput = self.ControlsPanel:Add("XeninUI.TextEntry")
    self.MassInput:Dock(TOP)
    self.MassInput:DockMargin(margin, 0, margin, S(4))
    self.MassInput:SetTall(S(32))
    self.MassInput:SetFont("Plinko.Game.Info")
    self.MassInput:SetPlaceholder("10")
    self.MassInput.textentry:SetNumeric(true)
    self.MassInput:SetText("10")
    StyleInput(self.MassInput)

    self.MassDropButton = self.ControlsPanel:Add("XeninUI.ButtonV2")
    self.MassDropButton:Dock(TOP)
    self.MassDropButton:DockMargin(margin, 0, margin, S(8))
    self.MassDropButton:SetTall(S(32))
    self.MassDropButton:SetText("Mass drop")
    self.MassDropButton:SetFont("Plinko.Game.Info")
    self.MassDropButton:SetRoundness(S(4))
    self.MassDropButton:SetSolidColor(PURPLE)
    self.MassDropButton:SetHoverColor(PURPLE_HOVER)
    self.MassDropButton.DoClick = function(btn)
        ClickSound()
        self:DoMassDrop()
    end

    local socialRow = self.ControlsPanel:Add("Panel")
    socialRow:Dock(TOP)
    socialRow:SetTall(S(28))
    socialRow:DockMargin(margin, 0, margin, S(8))
    socialRow.Paint = function() end

    local socialLabel = socialRow:Add("DLabel")
    socialLabel:Dock(LEFT)
    socialLabel:SetText("Others")
    socialLabel:SetFont("Plinko.Game.Info")
    socialLabel:SetTextColor(Color(220, 220, 220))
    socialLabel:SizeToContents()

    self.SocialCheckbox = socialRow:Add("XeninUI.Checkbox")
    self.SocialCheckbox:Dock(RIGHT)
    self.SocialCheckbox:SetWide(S(70))
    self.SocialCheckbox:SetStateText("Off", "On")
    self.SocialCheckbox:SetState(GetConVar("plinko_social_balls"):GetBool(), true)
    self.SocialCheckbox.OnStateChanged = function(pnl, state)
        RunConsoleCommand("plinko_social_balls", state and "1" or "0")
    end

    self.Board:SetRows(16, self.Risk)
end

vgui.Register("Plinko.Game", PANEL, "XeninUI.Panel")

