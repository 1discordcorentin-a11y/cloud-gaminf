-- oink.industries
-- lua source: addons/mutiny/lua/crash/ui/game.lua
local Sc = MutinyUI.M

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local cvCasinoMute = CreateClientConVar("mutiny_casino_muted", "0", true, false, "Mute all casino game sounds", 0, 1)

local PANEL = {}

local function CreateFonts()
    XeninUI:CreateFont("Crash.Game.Title", Sc(24))
    XeninUI:CreateFont("Crash.Game.Subtitle", Sc(18))
    XeninUI:CreateFont("Crash.Game.Status", Sc(20))
    XeninUI:CreateFont("Crash.Game.Button", Sc(18))
    XeninUI:CreateFont("Crash.Game.Info", Sc(14))
    XeninUI:CreateFont("Crash.Game.RecentLabel", Sc(12))
    XeninUI:CreateFont("Crash.Game.RecentPill", Sc(14))
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "Crash.Game.Fonts", CreateFonts)

CreateClientConVar("crash_auto_cashout", "0", true, false, "Default auto cashout multiplier (0 = off)")

local INPUT_BG = Color(26, 26, 28)
local BET_HOVER = Color(39, 174, 96)
local BET_LOCKED = Color(60, 60, 64)
local BET_LOCKED_TEXT = Color(140, 140, 145)

local function StyleInput(entry)
    entry.Paint = function(pnl, w, h)
        draw.RoundedBox(Sc(6), 0, 0, w, h, INPUT_BG)
    end
end

local function SndClick()
    if cvCasinoMute:GetBool() then return end
    UnifiedGambling.Audio.PlaySound("garrysmod/ui_click.wav")
end

local function SndWin(big)
    if cvCasinoMute:GetBool() then return end
    UnifiedGambling.Audio.PlaySound("garrysmod/content_downloaded.wav")
    if !big then return end
    timer.Simple(0.15, function()
        if cvCasinoMute:GetBool() then return end
        local lp = LocalPlayer()
        if !IsValid(lp) then return end
        UnifiedGambling.Audio.EmitSound(lp, "ambient/levels/labs/coinslot1.wav", 75, 110, 0.6, CHAN_STATIC)
    end)
end

local function SndBust()
    if cvCasinoMute:GetBool() then return end
    local lp = LocalPlayer()
    if !IsValid(lp) then return end
    UnifiedGambling.Audio.EmitSound(lp, "weapons/explode4.wav", 75, 100, 0.25, CHAN_STATIC)
end

local function panelShown(pnl)
    while IsValid(pnl) do
        if !pnl:IsVisible() then return false end
        pnl = pnl:GetParent()
    end
    return true
end

local function BetCurrency()
    local W = UnifiedGambling.Wallet
    if W and W.XeninCurrencyId then return W.XeninCurrencyId() end
    return Crash:GetCurrencyIfNil()
end

function PANEL:Init()
    self:CreateRecentCrashesStrip()

    self.GraphPanel = self:Add("Crash.GameGraph")
    self.GraphPanel:Dock(TOP)
    self.GraphPanel:SetTall(Sc(350))
    self.GraphPanel:DockMargin(Sc(8), Sc(4), Sc(8), Sc(8))

    self.BottomContainer = self:Add("Panel")
    self.BottomContainer:Dock(FILL)
    self.BottomContainer:DockMargin(Sc(8), 0, Sc(8), Sc(8))

    self.ControlsWrap = self.BottomContainer:Add("Panel")
    self.ControlsWrap:Dock(LEFT)
    self.ControlsWrap:SetWide(Sc(300))
    self.ControlsWrap:DockMargin(0, 0, Sc(8), 0)
    self.ControlsWrap.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(Sc(6), 0, 0, w, h, XeninUI.Theme.Navbar)
    end

    self.ControlsPanel = self.ControlsWrap:Add("Panel")
    self.ControlsPanel:Dock(FILL)
    self.ControlsPanel.Paint = function() end

    self:CreateBettingControls()

    self.PlayersPanel = self.BottomContainer:Add("Panel")
    self.PlayersPanel:Dock(FILL)
    self.PlayersPanel.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(Sc(6), 0, 0, w, h, XeninUI.Theme.Navbar)
    end

    self:CreatePlayersPanel()

    self:UpdateState()

    hook.Add("Crash.StateUpdated", self, self.UpdateState)
    hook.Add("Crash.PlayersUpdated", self, self.UpdateState)
    hook.Add("Crash.CountdownUpdated", self, self.UpdateState)
    hook.Add("Crash.GameCrashed", self, function(self)
        local me = Crash.Players[LocalPlayer():SteamID64()]
        if me and (me.bet or 0) > 0 and !me.cashedOut and panelShown(self) then
            SndBust()
        end
    end)
    hook.Add("Crash.PlayerCashedOut", self, function(self, sid64, multiplier)
        if sid64 == LocalPlayer():SteamID64() and panelShown(self) then
            local me = Crash.Players[sid64]
            local bet = me and me.bet or 0
            local gross = math.floor(bet * multiplier)
            local tax = Crash.Config and Crash.Config.ServerTax or 0
            if bet > 0 and gross - gross * tax > bet then
                SndWin(multiplier >= 10)
            end
        end
        self:UpdateState()
    end)
    hook.Add("UnifiedGambling.CurrencyChanged", self, function(pnl, mode)
        pnl:ApplyCurrency()
    end)
end

function PANEL:ApplyCurrency()
    if !IsValid(self.BetInput) then return end
    self.BetInput:SetPlaceholder(Crash:GetCurrency(BetCurrency()):Format(10000))
end

function PANEL:OnRemove()
    hook.Remove("UnifiedGambling.CurrencyChanged", self)
end

local RECENT_LOW, RECENT_LOW_FILL = Color(231, 76, 60), Color(231, 76, 60, 55)
local RECENT_MID, RECENT_MID_FILL = Color(240, 190, 70), Color(240, 190, 70, 55)
local RECENT_HIGH, RECENT_HIGH_FILL = Color(46, 204, 113), Color(46, 204, 113, 55)
local RECENT_PILL_BG = Color(32, 32, 36)
local INFO_TEXT = Color(200, 200, 200)
local INFO_GOOD = Color(100, 255, 100)
local INFO_ARMED = Color(255, 200, 80)
local HEADER_TEXT = Color(220, 220, 220)
local HEADER_COUNT = Color(180, 180, 180)
local RECENT_LABEL = Color(150, 150, 150)
local RECENT_EMPTY = Color(110, 110, 115)

local function GetRecentCrashColor(mult)
    if mult < 2 then
        return RECENT_LOW, RECENT_LOW_FILL
    elseif mult < 10 then
        return RECENT_MID, RECENT_MID_FILL
    else
        return RECENT_HIGH, RECENT_HIGH_FILL
    end
end

function PANEL:CreateRecentCrashesStrip()
    self.RecentStrip = self:Add("Panel")
    self.RecentStrip:Dock(TOP)
    self.RecentStrip:SetTall(Sc(38))
    self.RecentStrip:DockMargin(Sc(8), Sc(8), Sc(8), 0)
    self.RecentStrip.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(Sc(6), 0, 0, w, h, XeninUI.Theme.Navbar)

        local list = Crash.RecentCrashes or {}
        local labelText = "Recent"
        surface.SetFont("Crash.Game.RecentLabel")
        local labelW = surface.GetTextSize(labelText)
        local labelX = Sc(12)
        draw.SimpleText(labelText, "Crash.Game.RecentLabel", labelX, h / 2,
            RECENT_LABEL, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        if #list == 0 then
            draw.SimpleText("No rounds yet", "Crash.Game.RecentLabel",
                labelX + labelW + Sc(10), h / 2, RECENT_EMPTY,
                TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            return
        end

        local pillW, pillH, pillGap = Sc(66), Sc(24), Sc(6)
        local startX = labelX + labelW + Sc(12)
        local y = (h - pillH) / 2
        local maxFits = math.floor((w - startX - Sc(8)) / (pillW + pillGap))
        local shown = math.min(#list, maxFits, Crash.RecentCrashesMax or 10)

        for i = 1, shown do
            local entry = list[i]
            if not entry then break end
            local x = startX + (i - 1) * (pillW + pillGap)
            local c, fill = GetRecentCrashColor(entry.crashPoint)
            local text = entry.text
            if not text then
                text = string.format(entry.crashPoint >= 1000 and "%.0fx" or "%.2fx", entry.crashPoint)
                entry.text = text
            end

            draw.RoundedBox(Sc(6), x, y, pillW, pillH, RECENT_PILL_BG)
            draw.RoundedBox(Sc(6), x, y, pillW, pillH, fill)
            draw.SimpleText(text,
                "Crash.Game.RecentPill",
                x + pillW / 2, y + pillH / 2,
                c, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
end

function PANEL:CreateBettingControls()
    local M = Sc(12)

    local betLabel = self.ControlsPanel:Add("DLabel")
    betLabel:SetText("Bet amount")
    betLabel:SetFont("Crash.Game.Info")
    betLabel:SetTextColor(Color(220, 220, 220))
    betLabel:Dock(TOP)
    betLabel:DockMargin(M, Sc(10), M, Sc(4))
    betLabel:SetTall(Sc(18))

    self.BetInput = self.ControlsPanel:Add("XeninUI.TextEntry")
    self.BetInput:Dock(TOP)
    self.BetInput:DockMargin(M, 0, M, Sc(6))
    self.BetInput:SetTall(Sc(30))
    self.BetInput:SetFont("Crash.Game.Button")
    self.BetInput:SetPlaceholder(Crash:GetCurrency(BetCurrency()):Format(10000))
    self.BetInput.textentry:SetNumeric(true)
    StyleInput(self.BetInput)

    local autoRow = self.ControlsPanel:Add("Panel")
    autoRow:Dock(TOP)
    autoRow:DockMargin(M, 0, M, Sc(6))
    autoRow:SetTall(Sc(30))
    autoRow.Paint = function() end

    self.AutoCheckbox = autoRow:Add("XeninUI.Checkbox")
    self.AutoCheckbox:Dock(LEFT)
    self.AutoCheckbox:SetWide(Sc(140))
    self.AutoCheckbox:SetStateText("Manual", "Auto")

    self.AutoInput = autoRow:Add("XeninUI.TextEntry")
    self.AutoInput:Dock(FILL)
    self.AutoInput:DockMargin(Sc(8), 0, 0, 0)
    self.AutoInput:SetFont("Crash.Game.Button")
    self.AutoInput:SetPlaceholder("2.00x")
    self.AutoInput.textentry:SetNumeric(true)
    StyleInput(self.AutoInput)

    local savedAuto = GetConVar("crash_auto_cashout"):GetFloat()
    local autoEnabled = savedAuto >= 1.01
    if autoEnabled then
        self.AutoInput.textentry:SetText(string.format("%.2f", savedAuto))
    end
    self.AutoCheckbox:SetState(autoEnabled, true)
    self.AutoInput:SetVisible(autoEnabled)

    local function ReadAutoText()
        local t = self.AutoInput.textentry and self.AutoInput.textentry:GetText() or ""
        if t == "" and self.AutoInput.GetText then
            t = self.AutoInput:GetText() or ""
        end
        return tonumber(t) or 0
    end

    local debounceId = "CrashAutoPush_" .. tostring(self)
    local function PushAutoValue()
        timer.Create(debounceId, 0.25, 1, function()
            if not IsValid(self) then return end
            if not self.AutoCheckbox:GetState() then
                RunConsoleCommand("crash_auto_cashout", "0")
                self:SendAutoCashoutUpdate(0)
                return
            end
            local val = ReadAutoText()
            if val < 1.01 then val = 0 end
            RunConsoleCommand("crash_auto_cashout", tostring(val))
            self:SendAutoCashoutUpdate(val)
        end)
    end
    self.PushAutoValue = PushAutoValue

    self.AutoCheckbox.OnStateChanged = function(pnl, state)
        self.AutoInput:SetVisible(state)
        if state and ReadAutoText() < 1.01 then
            self.AutoInput.textentry:SetText("2.00")
        end
        PushAutoValue()
    end
    self.AutoInput.textentry.OnLoseFocus = function(pnl)
        PushAutoValue()
    end
    self.AutoInput.textentry.OnValueChange = function(pnl, text)
        PushAutoValue()
    end
    self.AutoInput.textentry:SetUpdateOnType(true)
    self.ReadAutoText = ReadAutoText

    self.BetButton = self.ControlsPanel:Add("XeninUI.ButtonV2")
    self.BetButton:Dock(TOP)
    self.BetButton:DockMargin(M, Sc(2), M, Sc(2))
    self.BetButton:SetTall(Sc(34))
    self.BetButton:SetText("Place bet")
    self.BetButton:SetFont("Crash.Game.Button")
    self.BetButton:SetRoundness(Sc(6))
    self:SetBetEnabled(true)
    self.BetButton.DoClick = function(btn)
        if !btn:IsVisible() or !self.BetEnabled then return end
        self:PlaceBet()
    end

    self.CashoutButton = self.ControlsPanel:Add("XeninUI.ButtonV2")
    self.CashoutButton:Dock(TOP)
    self.CashoutButton:DockMargin(M, 0, M, Sc(4))
    self.CashoutButton:SetTall(Sc(34))
    self.CashoutButton:SetText("Cash out")
    self.CashoutButton:SetFont("Crash.Game.Button")
    self.CashoutButton:SetRoundness(Sc(6))
    self.CashoutButton:SetSolidColor(Color(255, 165, 0))
    self.CashoutButton:SetHoverColor(Color(255, 140, 0))
    self.CashoutButton:SetVisible(false)
    self.CashoutButton.DoClick = function(btn)
        if !btn:IsVisible() then return end
        self:CashOut()
    end

    local infoPanel = self.ControlsPanel:Add("Panel")
    infoPanel:Dock(TOP)
    infoPanel:SetTall(Sc(44))
    infoPanel:DockMargin(M, 0, M, Sc(4))
    infoPanel.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(Sc(6), 0, 0, w, h, XeninUI.Theme.Background)

        local myBet = 0
        local myCurrency = BetCurrency()
        local sid64 = LocalPlayer():SteamID64()
        local myData = Crash.Players[sid64]
        if myData then
            myBet = myData.bet
            myCurrency = myData.currency
        end

        local curr = Crash:GetCurrency(myCurrency)

        if pnl.BetValue ~= myBet or pnl.BetCurrency ~= myCurrency then
            pnl.BetValue, pnl.BetCurrency = myBet, myCurrency
            pnl.BetText = "Your bet: " .. curr:Format(myBet)
        end
        draw.SimpleText(pnl.BetText,
            "Crash.Game.Info", w/2, Sc(13), INFO_TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        local line, color, value
        if myBet > 0 and Crash.GameState == "active" and !myData.cashedOut then
            line, color, value = "Potential: ", INFO_GOOD, math.floor(myBet * Crash.CurrentMultiplier)
        elseif myBet > 0 and myData.cashedOut then
            line, color, value = "Won: ", INFO_GOOD, math.floor(myBet * myData.cashoutMultiplier)
        elseif myBet > 0 and Crash.AutoCashoutArmed and Crash.AutoCashoutArmed >= 1.01 then
            line, color, value = "Auto armed @ x", INFO_ARMED, Crash.AutoCashoutArmed
        end
        if line then
            if pnl.LineKind ~= line or pnl.LineValue ~= value or pnl.LineCurrency ~= myCurrency then
                pnl.LineKind, pnl.LineValue, pnl.LineCurrency = line, value, myCurrency
                pnl.LineText = line .. (color == INFO_ARMED and string.format("%.2f", value) or curr:Format(value))
            end
            draw.SimpleText(pnl.LineText,
                "Crash.Game.Info", w/2, Sc(31), color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    local socialRow = self.ControlsPanel:Add("Panel")
    socialRow:Dock(TOP)
    socialRow:SetTall(Sc(24))
    socialRow:DockMargin(M, 0, M, 0)
    socialRow.Paint = function() end

    local socialLabel = socialRow:Add("DLabel")
    socialLabel:Dock(LEFT)
    socialLabel:SetText("Show cashouts")
    socialLabel:SetFont("Crash.Game.Info")
    socialLabel:SetTextColor(Color(220, 220, 220))
    socialLabel:SizeToContents()

    local socialCb = socialRow:Add("XeninUI.Checkbox")
    socialCb:Dock(RIGHT)
    socialCb:SetWide(Sc(80))
    socialCb:SetStateText("Off", "On")
    socialCb:SetState(GetConVar("crash_social_cashouts"):GetBool(), true)
    socialCb.OnStateChanged = function(pnl, state)
        RunConsoleCommand("crash_social_cashouts", state and "1" or "0")
    end
end

function PANEL:CreatePlayersPanel()
    local header = self.PlayersPanel:Add("Panel")
    header:Dock(TOP)
    header:SetTall(Sc(40))
    header:DockMargin(0, 0, 0, 0)
    header.Paint = function(pnl, w, h)
        draw.SimpleText("Active bets", "Crash.Game.Subtitle",
            Sc(12), h/2, HEADER_TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local count = table.Count(Crash.Players)
        if pnl.PlayerCount ~= count then
            pnl.PlayerCount = count
            pnl.PlayerText = "Players: " .. count
        end
        draw.SimpleText(pnl.PlayerText,
            "Crash.Game.Info", w - Sc(12), h/2, HEADER_COUNT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    self.BetsScroll = self.PlayersPanel:Add("XeninUI.Scrollpanel.Wyvern")
    self.BetsScroll:Dock(FILL)
    self.BetsScroll:DockMargin(Sc(8), 0, Sc(8), Sc(8))

    self:UpdatePlayers()
end

function PANEL:UpdateState()
    local sid64 = LocalPlayer():SteamID64()
    local hasActiveBet = Crash.Players[sid64] and !Crash.Players[sid64].cashedOut
    local hasBet = Crash.Players[sid64] != nil

    if Crash.GameState == "waiting" then
        self.BetButton:SetVisible(true)
        self.CashoutButton:SetVisible(false)
        self.BetInput.textentry:SetDisabled(false)
        self:SetBetEnabled(true)
    elseif Crash.GameState == "countdown" then
        if hasBet then
            self.BetButton:SetVisible(false)
            self.CashoutButton:SetVisible(false)
            self.BetInput.textentry:SetDisabled(true)
        else
            self.BetButton:SetVisible(true)
            self.CashoutButton:SetVisible(false)
            self.BetInput.textentry:SetDisabled(false)
            self:SetBetEnabled(true)
        end
    elseif Crash.GameState == "active" then
        self.BetButton:SetVisible(!hasActiveBet)
        self.CashoutButton:SetVisible(hasActiveBet)
        self.BetInput.textentry:SetDisabled(true)
        self:SetBetEnabled(false)
    elseif Crash.GameState == "crashed" then
        self.BetButton:SetVisible(false)
        self.CashoutButton:SetVisible(false)
        self.BetInput.textentry:SetDisabled(true)
    end

    self:UpdatePlayers()
end

function PANEL:SetBetEnabled(enabled)
    if self.BetEnabled == enabled then return end
    self.BetEnabled = enabled
    self.BetButton:SetCursor(enabled and "hand" or "arrow")
    if enabled then
        self.BetButton:SetSolidColor(XeninUI.Theme.Green)
        self.BetButton:SetHoverColor(BET_HOVER)
        self.BetButton:SetTextColor(color_white)
    else
        self.BetButton:SetSolidColor(BET_LOCKED)
        self.BetButton:SetHoverColor(BET_LOCKED)
        self.BetButton:SetTextColor(BET_LOCKED_TEXT)
    end
end

function PANEL:UpdatePlayers()
    if !IsValid(self.BetsScroll) then return end

    self.BetsScroll:Clear()

    local sorted = {}
    for sid64, data in pairs(Crash.Players) do
        table.insert(sorted, {sid64 = sid64, data = data})
    end
    table.sort(sorted, function(a, b)
        if a.data.cashedOut != b.data.cashedOut then
            return a.data.cashedOut
        end
        return a.data.bet > b.data.bet
    end)

    for i, entry in ipairs(sorted) do
        local row = self.BetsScroll:Add("Crash.BetRow")
        row:Dock(TOP)
        row:DockMargin(0, i == 1 and Sc(4) or 0, Sc(8), Sc(4))
        row:SetTall(Sc(56))
        row:SetBet(entry.sid64, entry.data)
    end
end

function PANEL:PlaceBet()
    if self.BetSentAt and CurTime() - self.BetSentAt < 1 then return end

    local amount = ((BRICKS_SERVER and BRICKS_SERVER.Func and BRICKS_SERVER.Func.ParseMoney(self.BetInput:GetText())) or tonumber(self.BetInput:GetText()))
    amount = amount and math.floor(amount)
    if !amount or amount != amount or amount <= 0 or amount > 4294967295 then
        UnifiedGambling.Notify("Please enter a valid amount!", "error", 4)
        return
    end

    local currency = BetCurrency()
    local auto = 0
    if self.AutoCheckbox and self.AutoCheckbox:GetState() and self.ReadAutoText then
        auto = self.ReadAutoText()
        if auto < 1.01 then
            auto = 2.00
            if self.AutoInput and self.AutoInput.textentry then
                self.AutoInput.textentry:SetText(string.format("%.2f", auto))
            end
            RunConsoleCommand("crash_auto_cashout", tostring(auto))
            UnifiedGambling.Notify("Auto cashout defaulted to x" .. string.format("%.2f", auto),
                "warning", 3, XeninUI.Theme.Yellow)
        end
    end

    SndClick()
    self.BetSentAt = CurTime()

    net.Start("Crash.PlaceBet")
        net.WriteUInt(amount, 32)
        net.WriteString(currency)
        net.WriteFloat(auto)
    net.SendToServer()
end

function PANEL:SendAutoCashoutUpdate(target)
    local sid64 = LocalPlayer():SteamID64()
    if Crash.Players[sid64] and Crash.Players[sid64].cashedOut then return end
    net.Start("Crash.SetAutoCashout")
        net.WriteFloat(target or 0)
    net.SendToServer()
end

function PANEL:CashOut()
    if self.CashoutSentAt and CurTime() - self.CashoutSentAt < 0.5 then return end
    self.CashoutSentAt = CurTime()

    net.Start("Crash.CashOut")
    net.SendToServer()
end

function PANEL:OnSwitchedTo()
end

vgui.Register("Crash.Game", PANEL, "XeninUI.Panel")

