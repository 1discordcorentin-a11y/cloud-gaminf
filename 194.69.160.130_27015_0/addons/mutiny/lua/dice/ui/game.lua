-- oink.industries
-- lua source: addons/mutiny/lua/dice/ui/game.lua
local Sc = MutinyUI.M
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs
local cvCasinoMute = CreateClientConVar("mutiny_casino_muted", "0", true, false, "Mute all casino game sounds", 0, 1)

local function CreateFonts()
    XeninUI:CreateFont("Dice.Game.Subtitle", Sc(16))
    XeninUI:CreateFont("Dice.Game.Button", Sc(18))
    XeninUI:CreateFont("Dice.Game.Info", Sc(16))
    XeninUI:CreateFont("Dice.Game.StatLabel", Sc(13))
    XeninUI:CreateFont("Dice.Game.StatValue", Sc(16))
    XeninUI:CreateFont("Dice.Game.HistoryLabel", Sc(12))
    XeninUI:CreateFont("Dice.Game.HistoryDot", Sc(10))
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "Dice.Game.Fonts", CreateFonts)

local INPUT_BG = Color(26, 26, 28)
local DOT_WIN = Color(46, 204, 113, 220)
local DOT_PLAIN = Color(60, 62, 70, 220)
local DOT_TEXT = Color(255, 255, 255)
local DOT_TEXT_PLAIN = Color(160, 162, 170)
local function StyleInput(entry)
    entry.Paint = function(pnl, w, h)
        draw.RoundedBox(Sc(6), 0, 0, w, h, INPUT_BG)
    end
end

local inactiveColor = Color(50, 50, 50)
local greenHover = Color(39, 174, 96)
local redFill = Color(231, 76, 60)
local redHover = Color(192, 57, 43)
local primaryColor = Color(220, 220, 220)
local secondaryColor = Color(180, 180, 180)
local mutedColor = Color(150, 150, 150)
local hoverOverlay = Color(255, 255, 255, 8)
local blockedOverlay = Color(0, 0, 0, 110)

local function PlayClick()
    if cvCasinoMute:GetBool() then return end
    UnifiedGambling.Audio.PlaySound("garrysmod/ui_click.wav")
end

local function PlayWin(multiplier)
    if cvCasinoMute:GetBool() then return end
    UnifiedGambling.Audio.PlaySound("garrysmod/content_downloaded.wav")
    if (multiplier or 0) >= 10 then
        timer.Simple(0.15, function()
            if !IsValid(LocalPlayer()) then return end
            UnifiedGambling.Audio.EmitSound(LocalPlayer(), "ambient/levels/labs/coinslot1.wav", 75, 110, 0.6, CHAN_STATIC)
        end)
    end
end

local function PillPaintOver(pnl, w, h)
    if pnl.IsInactivePill and pnl:IsHovered() then
        draw.RoundedBox(Sc(6), 0, 0, w, h, hoverOverlay)
    end
end

local function BetCurrency()
    local W = UnifiedGambling.Wallet
    if W and W.XeninCurrencyId then return W.XeninCurrencyId() end
    return Dice:GetCurrencyIfNil()
end

local PANEL = {}

function PANEL:Init()
    self.Target = 50.00
    self.Mode = "over"
    self.CanRoll = true
    self.CurrentMultiplier = 1.98
    self.CurrentWinChance = 50.00

    self.Container = self:Add("Panel")
    self.Container:Dock(FILL)
    self.Container:DockMargin(Sc(16), Sc(16), Sc(16), Sc(16))

    self.ControlsPanel = self.Container:Add("Panel")
    self.ControlsPanel:Dock(RIGHT)
    self.ControlsPanel:SetWide(Sc(280))
    self.ControlsPanel:DockMargin(Sc(16), 0, 0, 0)
    self.ControlsPanel.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(Sc(6), 0, 0, w, h, XeninUI.Theme.Navbar)
    end

    self.GameContainer = self.Container:Add("Panel")
    self.GameContainer:Dock(FILL)

    self.ResultPanel = self.GameContainer:Add("Dice.GameResult")
    self.ResultPanel:Dock(FILL)

    self.ResultPanel.OnTargetChanged = function(_, target)
        self.Target = target
        self.TargetInput:SetText(string.format("%.2f", target))
        self:UpdateStats()
    end

    self.ResultPanel.OnReveal = function()
        self.CanRoll = true
        local profit, multiplier = self.PendingProfit, self.PendingMultiplier
        self.PendingProfit = nil
        if profit and profit > 0 then
            PlayWin(multiplier)
        end
    end

    self:CreateControls()
    self:UpdateStats()
    self:SyncResultPanel()

    hook.Add("Dice.RollResult", self, self.OnRollResult)
    hook.Add("Dice.RollDenied", self, function(s)
        s.CanRoll = true
    end)
    hook.Add("UnifiedGambling.CurrencyChanged", self, function(pnl, mode)
        pnl:ApplyCurrency()
    end)
end

function PANEL:ApplyCurrency()
    if !IsValid(self.BetInput) then return end
    self.BetInput:SetPlaceholder(Dice:GetCurrency(BetCurrency()):Format(Dice.Config.MinBet or 1000))
    self:UpdateStatValues()
end

function PANEL:CreateControls()
    local betLabel = self.ControlsPanel:Add("DLabel")
    betLabel:SetText("Bet amount")
    betLabel:SetFont("Dice.Game.Subtitle")
    betLabel:SetTextColor(primaryColor)
    betLabel:Dock(TOP)
    betLabel:DockMargin(Sc(12), Sc(16), Sc(12), Sc(4))
    betLabel:SetTall(Sc(18))

    self.BetInput = self.ControlsPanel:Add("XeninUI.TextEntry")
    self.BetInput:Dock(TOP)
    self.BetInput:DockMargin(Sc(12), 0, Sc(12), Sc(12))
    self.BetInput:SetTall(Sc(40))
    self.BetInput:SetFont("Dice.Game.Button")
    self.BetInput:SetPlaceholder(Dice:GetCurrency(BetCurrency()):Format(Dice.Config.MinBet or 1000))
    self.BetInput.textentry:SetNumeric(true)
    StyleInput(self.BetInput)

    local modeLabel = self.ControlsPanel:Add("DLabel")
    modeLabel:SetText("Mode")
    modeLabel:SetFont("Dice.Game.Subtitle")
    modeLabel:SetTextColor(primaryColor)
    modeLabel:Dock(TOP)
    modeLabel:DockMargin(Sc(12), 0, Sc(12), Sc(4))
    modeLabel:SetTall(Sc(18))

    local modePanel = self.ControlsPanel:Add("Panel")
    modePanel:Dock(TOP)
    modePanel:SetTall(Sc(36))
    modePanel:DockMargin(Sc(12), 0, Sc(12), Sc(12))

    self.OverButton = modePanel:Add("XeninUI.ButtonV2")
    self.OverButton:Dock(LEFT)
    self.OverButton:SetWide(Sc(122))
    self.OverButton:SetText("Roll over")
    self.OverButton:SetFont("Dice.Game.Button")
    self.OverButton:SetRoundness(Sc(6))
    self.OverButton:SetSolidColor(XeninUI.Theme.Green)
    self.OverButton:SetHoverColor(greenHover)
    self.OverButton.PaintOver = PillPaintOver
    self.OverButton.DoClick = function()
        self.Mode = "over"
        self:UpdateModeButtons()
        self:UpdateStats()
        self:SyncResultPanel()
    end

    self.UnderButton = modePanel:Add("XeninUI.ButtonV2")
    self.UnderButton:Dock(FILL)
    self.UnderButton:DockMargin(Sc(4), 0, 0, 0)
    self.UnderButton:SetText("Roll under")
    self.UnderButton:SetFont("Dice.Game.Button")
    self.UnderButton:SetRoundness(Sc(6))
    self.UnderButton:SetSolidColor(inactiveColor)
    self.UnderButton:SetHoverColor(inactiveColor)
    self.UnderButton.IsInactivePill = true
    self.UnderButton.PaintOver = PillPaintOver
    self.UnderButton.DoClick = function()
        self.Mode = "under"
        self:UpdateModeButtons()
        self:UpdateStats()
        self:SyncResultPanel()
    end

    local targetLabel = self.ControlsPanel:Add("DLabel")
    targetLabel:SetText("Target")
    targetLabel:SetFont("Dice.Game.Subtitle")
    targetLabel:SetTextColor(primaryColor)
    targetLabel:Dock(TOP)
    targetLabel:DockMargin(Sc(12), 0, Sc(12), Sc(4))
    targetLabel:SetTall(Sc(18))

    self.TargetInput = self.ControlsPanel:Add("XeninUI.TextEntry")
    self.TargetInput:Dock(TOP)
    self.TargetInput:DockMargin(Sc(12), 0, Sc(12), Sc(12))
    self.TargetInput:SetTall(Sc(36))
    self.TargetInput:SetFont("Dice.Game.Info")
    self.TargetInput:SetText("50.00")
    self.TargetInput.textentry.OnEnter = function(pnl)
        local val = tonumber(pnl:GetValue())
        if val then
            val = math.Clamp(math.floor(val * 100 + 0.5) / 100, 2, 98)
            pnl:SetValue(string.format("%.2f", val))
            self.Target = val
            self:UpdateStats()
            self:SyncResultPanel()
        end
    end
    self.TargetInput.textentry.OnLoseFocus = self.TargetInput.textentry.OnEnter

    local function CreateStatRow(label, valueColor)
        local row = self.ControlsPanel:Add("Panel")
        row:Dock(TOP)
        row:SetTall(Sc(36))
        row:DockMargin(Sc(12), 0, Sc(12), Sc(4))
        row.labelText = label
        row.valueColor = valueColor
        row.Paint = function(pnl, w, h)
            XeninUI:DrawRoundedBox(Sc(6), 0, 0, w, h, XeninUI.Theme.Background)
            draw.SimpleText(pnl.labelText, "Dice.Game.StatLabel", Sc(12), h / 2, mutedColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(pnl.valueText or "", "Dice.Game.StatValue", w - Sc(12), h / 2, pnl.valueColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
        return row
    end

    self.MultRow = CreateStatRow("Multiplier", Color(255, 215, 0))
    self.ChanceRow = CreateStatRow("Win chance", Color(100, 200, 255))
    self.ProfitRow = CreateStatRow("Profit on win", Color(100, 255, 100))

    self.RollButton = self.ControlsPanel:Add("XeninUI.ButtonV2")
    self.RollButton:Dock(TOP)
    self.RollButton:DockMargin(Sc(12), Sc(8), Sc(12), Sc(12))
    self.RollButton:SetTall(Sc(45))
    self.RollButton:SetText("Roll dice")
    self.RollButton:SetFont("Dice.Game.Button")
    self.RollButton:SetRoundness(Sc(6))
    self.RollButton:SetSolidColor(XeninUI.Theme.Green)
    self.RollButton:SetHoverColor(greenHover)
    self.RollButton.PaintOver = function(pnl, w, h)
        if !self.CanRoll then
            draw.RoundedBox(Sc(6), 0, 0, w, h, blockedOverlay)
        end
    end
    self.RollButton.DoClick = function()
        self:DoRoll()
    end

    local historyLabel = self.ControlsPanel:Add("DLabel")
    historyLabel:SetText("Recent rolls")
    historyLabel:SetFont("Dice.Game.HistoryLabel")
    historyLabel:SetTextColor(mutedColor)
    historyLabel:Dock(TOP)
    historyLabel:DockMargin(Sc(12), 0, Sc(12), Sc(4))
    historyLabel:SetTall(Sc(14))

    self.HistoryPanel = self.ControlsPanel:Add("Panel")
    self.HistoryPanel:Dock(TOP)
    self.HistoryPanel:SetTall(Sc(24))
    self.HistoryPanel:DockMargin(Sc(12), 0, Sc(12), Sc(8))
    self.HistoryPanel.Paint = function(pnl, pw, ph)
        local results = self.ResultPanel.RecentResults
        if !results or #results == 0 then return end

        local dotW = Sc(22)
        local dotSpacing = Sc(3)
        local maxDots = math.floor(pw / (dotW + dotSpacing))
        local count = math.min(#results, maxDots)

        for i = 1, count do
            local r = results[i]
            local dx = (i - 1) * (dotW + dotSpacing)

            draw.RoundedBox(Sc(4), dx, 0, dotW, ph, r.won and DOT_WIN or DOT_PLAIN)
            draw.SimpleText(string.format("%.0f", r.result), "Dice.Game.HistoryDot",
                dx + dotW / 2, ph / 2, r.won and DOT_TEXT or DOT_TEXT_PLAIN, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    self.BetInput.textentry.OnChange = function()
        self:UpdateStatValues()
    end

    self:UpdateStatValues()
end

function PANEL:UpdateModeButtons()
    if self.Mode == "over" then
        self.OverButton:SetSolidColor(XeninUI.Theme.Green)
        self.OverButton:SetHoverColor(greenHover)
        self.OverButton.IsInactivePill = false
        self.UnderButton:SetSolidColor(inactiveColor)
        self.UnderButton:SetHoverColor(inactiveColor)
        self.UnderButton.IsInactivePill = true
    else
        self.OverButton:SetSolidColor(inactiveColor)
        self.OverButton:SetHoverColor(inactiveColor)
        self.OverButton.IsInactivePill = true
        self.UnderButton:SetSolidColor(redFill)
        self.UnderButton:SetHoverColor(redHover)
        self.UnderButton.IsInactivePill = false
    end
end

function PANEL:UpdateStats()
    self.CurrentWinChance = Dice:GetWinChance(self.Target, self.Mode)
    self.CurrentMultiplier = Dice:CalculateMultiplier(self.CurrentWinChance)
    self:UpdateStatValues()
end

function PANEL:UpdateStatValues()
    self.MultRow.valueText = string.format("%.4fx", self.CurrentMultiplier or 1.98)
    self.ChanceRow.valueText = string.format("%.2f%%", self.CurrentWinChance or 50)

    local betAmount = ((BRICKS_SERVER and BRICKS_SERVER.Func and BRICKS_SERVER.Func.ParseMoney(self.BetInput:GetText())) or tonumber(self.BetInput:GetText())) or 0
    local profit = math.floor(betAmount * (self.CurrentMultiplier or 1.98)) - betAmount
    local curr = Dice:GetCurrency(BetCurrency())
    self.ProfitRow.valueText = curr:Format(math.max(0, profit))
    self.ProfitRow.valueColor = profit > 0 and Color(100, 255, 100) or secondaryColor
end

function PANEL:SyncResultPanel()
    self.ResultPanel:SetTarget(self.Target, self.Mode)
end

function PANEL:DoRoll()
    if !self.CanRoll then return end

    local betAmount = ((BRICKS_SERVER and BRICKS_SERVER.Func and BRICKS_SERVER.Func.ParseMoney(self.BetInput:GetText())) or tonumber(self.BetInput:GetText()))
    if !betAmount or betAmount <= 0 then
        UnifiedGambling.Notify("Please enter a valid bet amount!", "error", 4)
        return
    end

    self.CanRoll = false
    self.LastBet = betAmount
    local currency = BetCurrency()
    self.LastCurrency = currency

    net.Start("Dice.Roll")
        net.WriteUInt(betAmount, 32)
        net.WriteFloat(self.Target)
        net.WriteString(self.Mode)
        net.WriteString(currency)
    net.SendToServer()

    PlayClick()

    timer.Simple(2, function()
        if IsValid(self) and !self.CanRoll and !self.ResultPanel.Rolling then
            self.CanRoll = true
        end
    end)
end

local function panelShown(pnl)
    while IsValid(pnl) do
        if !pnl:IsVisible() then return false end
        pnl = pnl:GetParent()
    end
    return true
end

function PANEL:OnRollResult(data)
    local profit = data.won and (data.wonAmount or 0) - (self.LastBet or 0) or 0

    if !panelShown(self.ResultPanel) then
        local rp = self.ResultPanel
        rp.Result = data.rollResult
        rp.Won = data.won
        rp.Rolling = false
        rp.ShowResult = true
        rp.AnimProgress = 1
        rp.MarkerAnimProgress = 1
        rp.FlashResult = data.rollResult
        rp.ResultFlashAlpha = 0
        self.PendingProfit = nil
        self.CanRoll = true
    else
        self.PendingProfit = profit
        self.PendingMultiplier = data.multiplier or 0
        self.ResultPanel:StartRoll(data.rollResult, data.won)
    end

    timer.Simple(1.0, function()
        if !IsValid(self) then return end
        self.ResultPanel:OnRollComplete(data)

        if profit > 0 then
            local curr = Dice:GetCurrency(self.LastCurrency or BetCurrency())
            UnifiedGambling.Notify("Won " .. curr:Format(data.wonAmount) .. " at x" .. string.format("%.2f", data.multiplier) .. "!",
                "success", 4, XeninUI.Theme.Green)
        end
    end)
end

function PANEL:OnRemove()
    hook.Remove("Dice.RollResult", self)
    hook.Remove("Dice.RollDenied", self)
    hook.Remove("UnifiedGambling.CurrencyChanged", self)
end

vgui.Register("Dice.Game", PANEL, "XeninUI.Panel")

