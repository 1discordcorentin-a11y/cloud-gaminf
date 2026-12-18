-- oink.industries
-- lua source: mutiny/casino.hub.plinkorow
local UI = UnifiedGambling.UI
local S, Font = MutinyUI.M, MutinyUI.MenuFont

local PANEL = {}

local function fmtMoney(n, cur)
    local W = UnifiedGambling.Wallet
    if W and W.Format then return W.Format(n, cur or (W.Mode and W.Mode()) or "cash") end
    return DarkRP.formatMoney(n)
end

local function sessionCurrency(data)
    if not data then return end
    if data.currency then return data.currency end
    local first = data.games and data.games[1]
    return first and first.currency or nil
end

function PANEL:Init()
    self.Data = nil
    self.Expanded = false
    self.ShowGlobal = false
    self.PlayerName = "Loading..."
    self.TargetHeight = S(60)
    self.CurrentHeight = S(60)
    self:SetTall(S(60))

    self.Header = self:Add("DButton")
    self.Header:Dock(TOP)
    self.Header:SetTall(S(60))
    self.Header:SetText("")
    self.Header.DoClick = function()
        self:ToggleExpand()
    end
    self.Header.Paint = function(pnl, w, h)
        self:PaintHeader(w, h)
    end

    self.GamesContainer = self:Add("Panel")
    self.GamesContainer:Dock(TOP)
    self.GamesContainer:SetTall(0)
    self.GamesContainer.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBoxEx(S(6), 0, 0, w, h, XeninUI.Theme.Background, false, false, true, true)
    end
end

function PANEL:SetData(data, showGlobal)
    self.Data = data
    self.ShowGlobal = showGlobal
    local profit = data.totalWon - data.totalBet
    local cur = sessionCurrency(data)
    self.GainStr = profit > 0 and "+" .. fmtMoney(profit, cur) or nil
    self.BetStr = "Bet: " .. fmtMoney(data.totalBet, cur)
    self.WonStr = "Won: " .. fmtMoney(data.totalWon, cur)

    if showGlobal and data.games and data.games[1] and data.games[1].sid64 then
        steamworks.RequestPlayerInfo(data.games[1].sid64, function(name)
            if IsValid(self) then
                self.PlayerName = name
            end
        end)
    end
end

function PANEL:ToggleExpand()
    self.Expanded = not self.Expanded

    if self.Expanded then
        self:PopulateGames()
        local gameCount = self.Data and #self.Data.games or 0
        self.TargetHeight = S(60) + math.min(gameCount, 10) * S(35) + S(16)
    else
        self.TargetHeight = S(60)
    end
end

function PANEL:PopulateGames()
    self.GamesContainer:Clear()

    if not self.Data or not self.Data.games then return end

    local displayCount = math.min(#self.Data.games, 10)

    for i = 1, displayCount do
        local game = self.Data.games[i]
        local row = self.GamesContainer:Add("Panel")
        row:Dock(TOP)
        row:SetTall(S(35))
        row:DockMargin(S(8), i == 1 and S(8) or 0, S(8), 0)

        local profit = game.won_amount - game.bet_amount
        local cur = game.currency or sessionCurrency(self.Data)
        local betStr, wonStr = "Bet: " .. fmtMoney(game.bet_amount, cur), "Won: " .. fmtMoney(game.won_amount, cur)
        local multStr = game.multiplier and game.multiplier > 0 and "x" .. string.format("%.2f", game.multiplier) or nil
        local gainStr = profit > 0 and "+" .. fmtMoney(profit, cur) or nil
        local multCol = gainStr and UI.Highlight or UI.TextSecondary
        local timeStr = os.date("%H:%M:%S", game.time)
        row.Paint = function(pnl, w, h)
            XeninUI:DrawRoundedBox(S(4), 0, 0, w, h, XeninUI.Theme.Navbar)
            draw.SimpleText(betStr, Font(12), S(16), h / 2 - S(6), UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(wonStr, Font(12), S(16), h / 2 + S(6), UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            if multStr then draw.SimpleText(multStr, Font(14), S(150), h / 2, multCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER) end
            if gainStr then draw.SimpleText(gainStr, Font(14), w - S(84), h / 2, UI.Profit, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER) end
            draw.SimpleText(timeStr, Font(12), w - S(10), h / 2, UI.SubMuted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end

    if #self.Data.games > 10 then
        local moreRow = self.GamesContainer:Add("Panel")
        moreRow:Dock(TOP)
        moreRow:SetTall(S(25))
        moreRow:DockMargin(S(8), S(4), S(8), S(4))
        local moreStr = "... and " .. (#self.Data.games - 10) .. " more games"
        moreRow.Paint = function(pnl, w, h)
            draw.SimpleText(moreStr, Font(12), w / 2, h / 2, UI.SubMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
end

function PANEL:Think()
    local base = S(60)
    if math.abs(self.CurrentHeight - self.TargetHeight) > 1 then
        self.CurrentHeight = Lerp(FrameTime() * 12, self.CurrentHeight, self.TargetHeight)
        self:SetTall(self.CurrentHeight)
        self.GamesContainer:SetTall(math.max(0, self.CurrentHeight - base))
    elseif self.CurrentHeight ~= self.TargetHeight then
        self.CurrentHeight = self.TargetHeight
        self:SetTall(self.CurrentHeight)
        self.GamesContainer:SetTall(math.max(0, self.CurrentHeight - base))
    end
end

function PANEL:PaintHeader(w, h)
    if not self.Data then return end

    local plinkoColor = UI.GameColor("plinko")
    local r = S(6)

    if self.Expanded then
        XeninUI:DrawRoundedBoxEx(r, 0, 0, w, h, XeninUI.Theme.Navbar, true, true, false, false)
    else
        XeninUI:DrawRoundedBox(r, 0, 0, w, h, XeninUI.Theme.Navbar)
    end

    surface.SetFont(Font(12))
    local pillTw = surface.GetTextSize("Plinko")
    local pillW = pillTw + S(16)
    if self.PillColor ~= plinkoColor then self.PillColor, self.PillFill = plinkoColor, ColorAlpha(plinkoColor, 40) end
    XeninUI:DrawRoundedBox(S(4), S(14), S(10), pillW, S(22), self.PillFill)
    draw.SimpleText("Plinko", Font(12), S(14) + pillW / 2, S(21), plinkoColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    local gameCount = #self.Data.games
    draw.SimpleText(gameCount .. " game" .. (gameCount > 1 and "s" or ""), Font(14), S(14), S(44), UI.TextSecondary, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

    if self.ShowGlobal then
        draw.SimpleText(self.PlayerName, Font(12), S(14) + pillW + S(12), S(21), UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    draw.SimpleText(self.BetStr, Font(12), S(220), S(14), UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText(self.WonStr, Font(12), S(220), S(30), UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText("Wins: " .. self.Data.wins .. "/" .. gameCount, Font(12), S(220), S(46), UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

    if self.GainStr then
        XeninUI:DrawShadowText(self.GainStr, Font(16), w - S(40), S(20), UI.Profit, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER, 1, 100)
    end

    draw.SimpleText(os.date("%m/%d %H:%M", self.Data.startTime), Font(12), w - S(40), self.GainStr and S(42) or h / 2, UI.SubMuted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

    draw.SimpleText(self.Expanded and "-" or "+", Font(16), w - S(18), h / 2, UI.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

function PANEL:Paint(w, h)
end

vgui.Register("UnifiedGambling.PlinkoSessionRow", PANEL, "DPanel")

