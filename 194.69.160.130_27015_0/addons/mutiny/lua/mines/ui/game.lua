-- oink.industries
-- lua source: addons/mutiny/lua/mines/ui/game.lua
local Sc = MutinyUI.M

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local cvCasinoMute = CreateClientConVar("mutiny_casino_muted", "0", true, false, "Mute all casino game sounds", 0, 1)

local function CreateFonts()
    XeninUI:CreateFont("Mines.Game.Subtitle", Sc(18))
    XeninUI:CreateFont("Mines.Game.Button", Sc(18))
    XeninUI:CreateFont("Mines.Game.Info", Sc(16))
    XeninUI:CreateFont("Mines.Game.Multiplier", Sc(32))
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "Mines.Game.Fonts", CreateFonts)

local INPUT_BG = Color(26, 26, 28)
local COL_PROFIT = Color(100, 255, 100)
local COL_CASHOUT = Color(255, 165, 0)
local COL_MUTED = Color(150, 150, 150)
local COL_SECONDARY = Color(180, 180, 180)
local COL_PRIMARY = Color(220, 220, 220)
local COL_BLOCKED = Color(0, 0, 0, 110)

local function SndClick()
    if cvCasinoMute:GetBool() then return end
    UnifiedGambling.Audio.PlaySound("garrysmod/ui_click.wav")
end

local function SndStep(tiles)
    if cvCasinoMute:GetBool() then return end
    local ply = LocalPlayer()
    if !IsValid(ply) then return end
    UnifiedGambling.Audio.EmitSound(ply, "garrysmod/ui_click.wav", 75, math.min(100 + tiles * 5, 150), 0.5, CHAN_STATIC)
end

local function SndBomb()
    if cvCasinoMute:GetBool() then return end
    local ply = LocalPlayer()
    if !IsValid(ply) then return end
    UnifiedGambling.Audio.EmitSound(ply, "weapons/explode4.wav", 75, 100, 0.35, CHAN_STATIC)
end

local function SndWin()
    if cvCasinoMute:GetBool() then return end
    UnifiedGambling.Audio.PlaySound("garrysmod/content_downloaded.wav")
end

local function SndBigWin()
    if cvCasinoMute:GetBool() then return end
    UnifiedGambling.Audio.PlaySound("garrysmod/content_downloaded.wav")
    timer.Simple(0.15, function()
        if !IsValid(LocalPlayer()) then return end
        UnifiedGambling.Audio.EmitSound(LocalPlayer(), "ambient/levels/labs/coinslot1.wav", 75, 110, 0.6, CHAN_STATIC)
    end)
end

local function SndPayout(mult, winnings, bet)
    if (winnings or 0) <= (tonumber(bet) or 0) then return false end
    if (mult or 0) >= 10 then
        SndBigWin()
    else
        SndWin()
    end
    return true
end

local function PanelShown(pnl)
    while IsValid(pnl) do
        if !pnl:IsVisible() then return false end
        pnl = pnl:GetParent()
    end
    return true
end

local function Plural(n, word)
    return n .. " " .. word .. (n == 1 and "" or "s")
end

local function StyleInput(entry)
    entry.Paint = function(pnl, w, h)
        draw.RoundedBox(Sc(6), 0, 0, w, h, INPUT_BG)
    end
end

local function BetCurrency()
    local W = UnifiedGambling.Wallet
    if W and W.XeninCurrencyId then return W.XeninCurrencyId() end
    return Mines:GetCurrencyIfNil()
end

local PANEL = {}

function PANEL:Init()
    self.ActiveGame = false
    self.CurrentMultiplier = 1.00
    self.TilesRevealed = 0
    self.MineCount = 3
    self.CanEditBet = true
    self.LoadingActiveGame = true
    self.NextStartAt = 0
    self.NextCashoutAt = 0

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

    self.GridContainer = self.Container:Add("Panel")
    self.GridContainer:Dock(FILL)
    self.GridContainer.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(Sc(6), 0, 0, w, h, XeninUI.Theme.Navbar)
    end

    self.GridPanel = self.GridContainer:Add("Mines.GameGrid")
    self.GridPanel:Dock(FILL)
    self.GridPanel:DockMargin(Sc(4), Sc(4), Sc(4), Sc(4))

    self:CreateControls()

    hook.Add("Mines.GameStarted", self, self.OnGameStarted)
    hook.Add("Mines.TileRevealed", self, self.OnTileRevealed)
    hook.Add("Mines.CashedOut", self, self.OnCashedOut)
    hook.Add("Mines.ActiveGameLoaded", self, self.OnActiveGameLoaded)
    hook.Add("Mines.NoActiveGame", self, self.OnNoActiveGame)
    hook.Add("UnifiedGambling.CurrencyChanged", self, function(pnl, mode)
        pnl:ApplyCurrency()
    end)
end

function PANEL:RoundCurrency()
    return Mines:GetCurrency(self.ActiveCurrency or BetCurrency()) or Mines:GetCurrency()
end

function PANEL:ApplyCurrency()
    if !IsValid(self.BetInput) then return end
    self.BetInput:SetPlaceholder(Mines:GetCurrency(BetCurrency()):Format(Mines.Config.MinBet or 1000))
end

function PANEL:OnRemove()
    hook.Remove("UnifiedGambling.CurrencyChanged", self)
end

function PANEL:CreateControls()
    local infoPanel = self.ControlsPanel:Add("Panel")
    infoPanel:Dock(TOP)
    infoPanel:SetTall(Sc(100))
    infoPanel:DockMargin(Sc(16), Sc(16), Sc(16), Sc(16))
    infoPanel.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(Sc(6), 0, 0, w, h, XeninUI.Theme.Background)

        if self.LoadingActiveGame then
            draw.SimpleText("Loading...", "Mines.Game.Subtitle", w/2, h/2, COL_MUTED, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        elseif self.ActiveGame then
            local text = "x" .. Mines:FormatMultiplier(self.CurrentMultiplier)
            draw.SimpleText(text, "Mines.Game.Multiplier", w/2, Sc(30), COL_PROFIT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            local gridSize = Mines.Config.GridSize or 25
            local safeTiles = gridSize - self.MineCount
            local tilesLeft = safeTiles - self.TilesRevealed

            draw.SimpleText("Tiles: " .. self.TilesRevealed .. "/" .. safeTiles,
                "Mines.Game.Info", w/2, Sc(55), COL_SECONDARY, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            local nextMult = Mines:CalculateMultiplier(self.MineCount, self.TilesRevealed + 1)
            draw.SimpleText("Next: x" .. Mines:FormatMultiplier(nextMult),
                "Mines.Game.Info", w/2, Sc(75), COL_MUTED, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        else
            draw.SimpleText("Start a new game", "Mines.Game.Subtitle", w/2, h/2, COL_MUTED, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    local betLabel = self.ControlsPanel:Add("DLabel")
    betLabel:SetText("Bet amount")
    betLabel:SetFont("Mines.Game.Subtitle")
    betLabel:SetTextColor(COL_PRIMARY)
    betLabel:Dock(TOP)
    betLabel:DockMargin(Sc(16), 0, Sc(16), Sc(8))
    betLabel:SetTall(Sc(24))

    self.BetInput = self.ControlsPanel:Add("XeninUI.TextEntry")
    self.BetInput:Dock(TOP)
    self.BetInput:DockMargin(Sc(16), 0, Sc(16), Sc(16))
    self.BetInput:SetTall(Sc(40))
    self.BetInput:SetFont("Mines.Game.Button")
    self.BetInput:SetPlaceholder(Mines:GetCurrency(BetCurrency()):Format(Mines.Config.MinBet or 1000))
    self.BetInput.textentry:SetNumeric(true)
    StyleInput(self.BetInput)
    self.BetInput.textentry.AllowInput = function(pnl, str)
        if !self.CanEditBet then
            return true
        end
        return false
    end

    local minesLabel = self.ControlsPanel:Add("DLabel")
    minesLabel:SetText("Number of mines")
    minesLabel:SetFont("Mines.Game.Subtitle")
    minesLabel:SetTextColor(COL_PRIMARY)
    minesLabel:Dock(TOP)
    minesLabel:DockMargin(Sc(16), 0, Sc(16), Sc(8))
    minesLabel:SetTall(Sc(24))

    self.MinesSlider = self.ControlsPanel:Add("Panel")
    self.MinesSlider:Dock(TOP)
    self.MinesSlider:SetTall(Sc(60))
    self.MinesSlider:DockMargin(Sc(16), 0, Sc(16), Sc(16))

    self.MinesSlider.Slider = self.MinesSlider:Add("XeninUI.Slider")
    self.MinesSlider.Slider:Dock(TOP)
    self.MinesSlider.Slider:SetTall(Sc(30))
    self.MinesSlider.Slider:SetMin(1)
    self.MinesSlider.Slider:SetMax(24)
    self.MinesSlider.Slider.fraction = (3 - 1) / (24 - 1)
    self.MinesSlider.Slider.CanEdit = true
    self.MinesSlider.Slider.OnValueChanged = function(pnl, frac)
        if !pnl.CanEdit then return end
        self.MineCount = math.floor(pnl:GetMin() + frac * (pnl:GetMax() - pnl:GetMin()))
        self:UpdateMultiplierPreview()
    end
    self.MinesSlider.Slider.Think = function(pnl)
        if !pnl.CanEdit then
            pnl:SetCursor("no")
        end
    end

    self.MinesSlider.Label = self.MinesSlider:Add("DLabel")
    self.MinesSlider.Label:Dock(TOP)
    self.MinesSlider.Label:SetTall(Sc(20))
    self.MinesSlider.Label:SetFont("Mines.Game.Info")
    self.MinesSlider.Label:SetTextColor(COL_SECONDARY)
    self.MinesSlider.Label:SetContentAlignment(5)
    self:UpdateMultiplierPreview()

    self.StartButton = self.ControlsPanel:Add("XeninUI.ButtonV2")
    self.StartButton:Dock(TOP)
    self.StartButton:DockMargin(Sc(16), 0, Sc(16), Sc(8))
    self.StartButton:SetTall(Sc(45))
    self.StartButton:SetText("Start game")
    self.StartButton:SetFont("Mines.Game.Button")
    self.StartButton:SetRoundness(Sc(6))
    self.StartButton:SetSolidColor(XeninUI.Theme.Green)
    self.StartButton:SetHoverColor(Color(39, 174, 96))
    self.StartButton.PaintOver = function(btn, w, h)
        if CurTime() < self.NextStartAt then
            draw.RoundedBox(Sc(6), 0, 0, w, h, COL_BLOCKED)
        end
    end
    self.StartButton.DoClick = function(btn)
        self:StartGame()
    end

    self.CashoutButton = self.ControlsPanel:Add("XeninUI.ButtonV2")
    self.CashoutButton:Dock(TOP)
    self.CashoutButton:DockMargin(Sc(16), 0, Sc(16), Sc(16))
    self.CashoutButton:SetTall(Sc(45))
    self.CashoutButton:SetText("Cash out")
    self.CashoutButton:SetFont("Mines.Game.Button")
    self.CashoutButton:SetRoundness(Sc(6))
    self.CashoutButton:SetSolidColor(Color(255, 165, 0))
    self.CashoutButton:SetHoverColor(Color(255, 140, 0))
    self.CashoutButton:SetVisible(false)
    self.CashoutButton.DoClick = function(btn)
        self:CashOut()
    end

    local function Payout(bet, mult)
        local winnings = math.floor(bet * mult)
        return winnings - math.floor(winnings * (Mines.Config.ServerTax or 0))
    end

    local function DrawPayoutRow(w, y, label, value, col)
        draw.SimpleText(label, "Mines.Game.Info", Sc(12), y, COL_MUTED, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(value, "Mines.Game.Subtitle", w - Sc(12), y, col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    self.WinPanel = self.ControlsPanel:Add("Panel")
    self.WinPanel:Dock(TOP)
    self.WinPanel:SetTall(Sc(74))
    self.WinPanel:DockMargin(Sc(16), 0, Sc(16), Sc(16))
    self.WinPanel:SetVisible(false)
    self.WinPanel.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(Sc(6), 0, 0, w, h, XeninUI.Theme.Background)

        local bet = tonumber(self.LastBet) or 0
        local curr = self:RoundCurrency()
        if pnl.Bet ~= bet or pnl.Curr ~= curr or pnl.Mines ~= self.MineCount or pnl.Tiles ~= self.TilesRevealed or pnl.Mult ~= self.CurrentMultiplier then
            pnl.Bet, pnl.Curr, pnl.Mines, pnl.Tiles, pnl.Mult = bet, curr, self.MineCount, self.TilesRevealed, self.CurrentMultiplier
            pnl.NextText = curr:Format(Payout(bet, Mines:CalculateMultiplier(self.MineCount, self.TilesRevealed + 1)))
            pnl.NowText = curr:Format(Payout(bet, self.CurrentMultiplier))
        end

        if self.TilesRevealed > 0 then
            DrawPayoutRow(w, h * 0.27, "Cash out now", pnl.NowText, COL_CASHOUT)
            DrawPayoutRow(w, h * 0.73, "Next tile pays", pnl.NextText, COL_PROFIT)
        else
            DrawPayoutRow(w, h * 0.5, "Next tile pays", pnl.NextText, COL_PROFIT)
        end
    end
end

function PANEL:OnActiveGameLoaded(data)
    self.LoadingActiveGame = false
    self.ActiveGame = true
    self.CurrentMultiplier = data.currentMultiplier
    self.TilesRevealed = data.tilesRevealed
    self.MineCount = data.mineCount
    self.LastBet = data.bet
    self.ActiveCurrency = data.currency
    self.NextCashoutAt = 0

    self.CanEditBet = false
    self.MinesSlider.Slider.CanEdit = false
    self.BetInput:SetText(tostring(data.bet))
    self.MinesSlider.Slider.fraction = (data.mineCount - 1) / (24 - 1)
    self:UpdateMultiplierPreview()

    self.StartButton:SetVisible(false)
    self.WinPanel:SetVisible(true)
    if data.tilesRevealed > 0 then
        self.CashoutButton:SetVisible(true)
    else
        self.CashoutButton:SetVisible(false)
    end

    self.GridPanel:RestoreGame(data.mineCount, data.revealedTiles, data.tilesRevealed)

    local nextMult = Mines:CalculateMultiplier(data.mineCount, data.tilesRevealed + 1)
    self.GridPanel:SetNextMultiplier(nextMult)
end

function PANEL:OnNoActiveGame()
    self.LoadingActiveGame = false
    self.ActiveGame = false
    self.ActiveCurrency = nil
    self.CanEditBet = true
    self.MinesSlider.Slider.CanEdit = true
    self.StartButton:SetVisible(true)
    self.CashoutButton:SetVisible(false)
    self.WinPanel:SetVisible(false)
end

function PANEL:UpdateMultiplierPreview()
    local gridSize = Mines.Config.GridSize or 25
    local safeTiles = gridSize - self.MineCount

    self.MinesSlider.Label:SetText(Plural(self.MineCount, "mine") .. ", " .. Plural(safeTiles, "safe tile"))
end

function PANEL:StartGame()
    if CurTime() < self.NextStartAt then return end

    local betAmount = ((BRICKS_SERVER and BRICKS_SERVER.Func and BRICKS_SERVER.Func.ParseMoney(self.BetInput:GetText())) or tonumber(self.BetInput:GetText()))
    if !betAmount or betAmount <= 0 then
        UnifiedGambling.Notify("Please enter a valid bet amount!", "error", 4)
        return
    end

    self.NextStartAt = CurTime() + 1.1
    self.LastBet = betAmount
    local currency = BetCurrency()
    self.PendingCurrency = currency

    net.Start("Mines.CreateGame")
        net.WriteUInt(betAmount, 32)
        net.WriteUInt(self.MineCount, 8)
        net.WriteString(currency)
    net.SendToServer()

    SndClick()
end

function PANEL:CashOut()
    if CurTime() < self.NextCashoutAt then return end
    self.NextCashoutAt = CurTime() + 1

    net.Start("Mines.CashOut")
    net.SendToServer()
end

function PANEL:OnGameStarted(gameId)
    self.ActiveCurrency = self.PendingCurrency or BetCurrency()
    self.ActiveGame = true
    self.CurrentMultiplier = 1.00
    self.TilesRevealed = 0
    self.NextCashoutAt = 0

    self.CanEditBet = false
    self.MinesSlider.Slider.CanEdit = false
    self.StartButton:SetVisible(false)
    self.CashoutButton:SetVisible(false)
    self.WinPanel:SetVisible(true)

    self.GridPanel:StartGame(self.MineCount)
end

function PANEL:OnTileRevealed(data)
    if data.tileIndex then
        self.GridPanel:ProcessTileReveal(data.tileIndex, data)
    end

    if data.isMine then
        self.ActiveGame = false
        self.GridPanel:RevealMines(data.mines)

        self.CanEditBet = true
        self.MinesSlider.Slider.CanEdit = true
        self.StartButton:SetVisible(true)
        self.CashoutButton:SetVisible(false)
        self.WinPanel:SetVisible(false)

        if PanelShown(self) then
            SndBomb()
        end

        UnifiedGambling.Notify("You hit a mine!", "info", 4)
    else
        self.CurrentMultiplier = data.multiplier
        self.TilesRevealed = data.tilesRevealed or self.TilesRevealed + 1

        if data.gameOver then
            self.ActiveGame = false
            self.GridPanel:GameWon(data.mines)

            self.CanEditBet = true
            self.MinesSlider.Slider.CanEdit = true
            self.StartButton:SetVisible(true)
            self.CashoutButton:SetVisible(false)
            self.WinPanel:SetVisible(false)

            if PanelShown(self) and !SndPayout(data.multiplier, data.winnings, self.LastBet) then
                SndStep(self.TilesRevealed)
            end

            local curr = self:RoundCurrency()
            UnifiedGambling.Notify("All safe tiles revealed! Won " .. curr:Format(data.winnings) .. "!", "success", 5, XeninUI.Theme.Green)
        else
            self.GridPanel:SetNextMultiplier(data.nextMultiplier)

            if PanelShown(self) then
                SndStep(self.TilesRevealed)
            end

            if self.TilesRevealed > 0 then
                self.CashoutButton:SetVisible(true)
            end
        end
    end
end

function PANEL:OnCashedOut(data)
    self.ActiveGame = false
    self.GridPanel:RevealMines(data.mines)

    self.CanEditBet = true
    self.MinesSlider.Slider.CanEdit = true
    self.StartButton:SetVisible(true)
    self.CashoutButton:SetVisible(false)
    self.WinPanel:SetVisible(false)

    if PanelShown(self) and !SndPayout(data.multiplier, data.winnings, self.LastBet) then
        SndClick()
    end

    local curr = self:RoundCurrency()
    UnifiedGambling.Notify("Cashed out at x" .. Mines:FormatMultiplier(data.multiplier) .. " for " .. curr:Format(data.winnings) .. "!",
        "success", 5, XeninUI.Theme.Green)
end

vgui.Register("Mines.Game", PANEL, "XeninUI.Panel")

