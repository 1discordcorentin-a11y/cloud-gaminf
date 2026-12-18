-- oink.industries
-- lua source: mutiny/casino.hub.history
local Hub = UnifiedGambling.Hub
local Data, Parts = Hub.Data, Hub.Parts
local UI = UnifiedGambling.UI
local MUI = MutinyUI
local S, Font = MUI.M, MUI.MenuFont
local C = Parts.C
local IsValid, math, draw, os = IsValid, math, draw, os
local floor = math.floor

local SESSION_GAP = 300
local SCOPES = {{id = "mine", label = "My history"}, {id = "global", label = "Global"}}

local function dayKey(t)
    return os.date("%Y%m%d", t)
end

local function dayLabel(t)
    local now = os.time()
    if dayKey(t) == dayKey(now) then return "Today" end
    if dayKey(t) == dayKey(now - 86400) then return "Yesterday" end
    return os.date("%A %d %B", t)
end

local function legacy(row, currency)
    return {id = row.id, sid64 = row.sid64, game_type = row.game, bet_amount = row.bet, won_amount = row.paid, multiplier = row.mult, won = row.won, time = row.time, currency = currency}
end

local function sessions(rows)
    local out, cur = {}, nil
    for _, e in ipairs(rows) do
        if cur and cur.endTime - e.time <= SESSION_GAP then
            cur.games[#cur.games + 1] = e
            cur.endTime = e.time
            cur.totalBet = cur.totalBet + e.bet_amount
            cur.totalWon = cur.totalWon + e.won_amount
            if e.won then cur.wins = cur.wins + 1 end
        else
            cur = {games = {e}, startTime = e.time, endTime = e.time, totalBet = e.bet_amount, totalWon = e.won_amount, wins = e.won and 1 or 0}
            out[#out + 1] = cur
        end
    end
    return out
end

local DETAIL = {}

function DETAIL:SetRow(row, currency, global)
    self.Row, self.Currency, self.Global = row, currency, global
    if not row then return end
    local profit = row.paid - row.bet
    local gain = profit > 0
    self.Lines = {
        {"Time", os.date("%d %b %Y  %H:%M:%S", row.time)},
        {"Bet", Parts.Money(row.bet, currency)},
        {"Paid", Parts.Money(row.paid, currency), gain and C.win or nil},
        {"Multiplier", row.mult > 0 and string.format("x%.2f", row.mult) or "-", row.mult <= 0 and C.faint or gain and UI.Highlight or nil},
    }
    if gain then self.Lines[#self.Lines + 1] = {"Profit", "+" .. Parts.Money(profit, currency), C.win} end
    self.Lines[#self.Lines + 1] = {"Wallet", currency == "credits" and "Credits" or "Cash"}
    if global then self.Lines[#self.Lines + 1] = {"Player", nil, nil, row.sid64} end
    self.Lines[#self.Lines + 1] = {"Round", "#" .. row.id .. (row.source == 1 and " R" or "")}
end

function DETAIL:Paint(w, h)
    local row = self.Row
    if not row then return end
    local pad = S(18)
    local lineH = S(46)
    local sq = S(44)
    draw.RoundedBox(S(8), 0, 0, w, math.min(h, pad * 2 + sq + S(22) + #self.Lines * lineH - S(6)), XeninUI.Theme.Navbar)
    local game = Data.Game(row.game)
    if game then Parts.Square(game, pad, pad, sq, S(8)) else draw.RoundedBox(S(8), pad, pad, sq, sq, C.raised) end
    draw.SimpleText(UI.FitText(UI.GameName(row.game), Font(20), w - pad * 2 - sq - S(12)), Font(20), pad + sq + S(12), pad + sq / 2 - S(9), C.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText(Parts.Ago(row.time), Font(14), pad + sq + S(12), pad + sq / 2 + S(11), C.muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    local y = pad + sq + S(22)
    for _, line in ipairs(self.Lines) do
        draw.RoundedBox(S(6), pad, y, w - pad * 2, lineH - S(6), C.well)
        draw.SimpleText(line[1], Font(14), pad + S(12), y + (lineH - S(6)) / 2, C.muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        local value = line[2] or Parts.Name(line[4])
        draw.SimpleText(UI.FitText(value, Font(16), w - pad * 2 - S(110)), Font(16), w - pad - S(12), y + (lineH - S(6)) / 2, line[3] or C.text, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        y = y + lineH
    end
end

vgui.Register("UnifiedGambling.Hub.HistoryDetail", DETAIL, "Panel")

local HISTORY = {}

function HISTORY:Init()
    self.Scope, self.Game = "mine", "all"
    self.Games = self:Add("UnifiedGambling.Hub.GameList")
    self.Games:Dock(LEFT)
    self.Body = self:Add("Panel")
    self.Body:Dock(FILL)
    self.Header = self.Body:Add("Panel")
    self.Header:Dock(TOP)
    self.Header.Paint = function(_, w, h)
        draw.RoundedBox(S(6), 0, 0, w, h, XeninUI.Theme.Navbar)
        draw.SimpleText("Game history", Font(24), S(16), h / 2 - S(11), C.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(self.Sub or "", Font(13), S(16), h / 2 + S(14), C.muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    self.Scopes = Parts.ChipRow(self.Header, SCOPES, function() return self.Scope end, function(id)
        if self.Scope == id then return end
        self.Scope = id
        self:Refresh()
    end)
    self.Content = self.Body:Add("Panel")
    self.Content:Dock(FILL)
    self.Content.Paint = function(_, w, h) self:PaintState(w, h) end
    self.Detail = self.Content:Add("UnifiedGambling.Hub.HistoryDetail")
    self.Detail:Dock(RIGHT)
    self.Detail:SetVisible(false)
    self.List = Parts.Scroll(self.Content)
    self.List:Dock(FILL)
    self.Empty = self.Content:Add("UnifiedGambling.Hub.Empty")
    self.Empty:Dock(FILL)
    self.Empty:Setup("No history yet", "Rounds you play show up here", "Browse games", function()
        local frame = UnifiedGambling.Frame
        if IsValid(frame) then frame:ShowLobby() end
    end)
    self.Empty:SetVisible(false)
    self.Games:Setup(function() return self.Game end, function(id)
        if self.Game == id then return end
        self.Game = id
        self:Refresh()
    end)
    hook.Add("UnifiedGambling.Hub.HistoryChanged", self, function(pnl, page) pnl:Received(page) end)
    hook.Add("UnifiedGambling.CurrencyChanged", self, function(pnl)
        pnl.Games:Build()
        if pnl:IsVisible() then pnl:Refresh() end
    end)
end

function HISTORY:Credits()
    return Data.Mode() == "credits"
end

function HISTORY:Refresh()
    local global, credits = self.Scope == "global", self:Credits()
    self.Wanted = {global = global, game = self.Game, credits = credits}
    self.Sub = (global and "Every player" or "Your rounds") .. (self.Game ~= "all" and " in " .. UI.GameName(self.Game) or "")
    self.Selected = nil
    self.Detail:SetVisible(false)
    local page = Data.Page(global, self.Game, credits)
    if page then self:Show(page) else self:ClearRows() end
    self.Loading = true
    Data.RequestHistory(global, self.Game, credits)
end

function HISTORY:ClearRows()
    self.Shown, self.Count = nil, 0
    self.List:Clear()
    self.Empty:SetVisible(false)
end

function HISTORY:Received(page)
    local want = self.Wanted
    if not want or page.global ~= want.global or page.game ~= want.game or page.credits ~= want.credits then return end
    self.Loading = false
    self:Show(page)
end

local function selectRow(row)
    local self = row.Page
    if IsValid(self.SelectedRow) then self.SelectedRow.Selected = false end
    row.Selected = true
    self.SelectedRow = row
    self.Detail:SetRow(row.Raw, self.Currency, self.Wanted and self.Wanted.global)
    self.Detail:SetVisible(true)
    self.Content:InvalidateLayout()
end

function HISTORY:AddDay(t, net, count)
    local head = self.List:Add("Panel")
    head:Dock(TOP)
    head:SetTall(S(34))
    head:DockMargin(0, self.Count > 0 and S(8) or 0, S(8), S(4))
    local label = dayLabel(t)
    local rounds = count .. (count == 1 and " round" or " rounds")
    local gain = not self.Wanted.global and net > 0 and "+" .. Parts.Money(net, self.Currency) or nil
    head.Paint = function(_, w, h)
        draw.SimpleText(label, Font(16), S(2), h / 2, C.sub, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        local rw = draw.SimpleText(rounds, Font(14), w - S(16), h / 2, C.faint, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        if gain then draw.SimpleText(gain, Font(15), w - S(16) - rw - S(14), h / 2, C.win, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER) end
    end
end

function HISTORY:Show(page)
    self.Shown = page
    self.List:Clear()
    self.Count = 0
    self.SelectedRow = nil
    local currency = page.credits and "credits" or "cash"
    self.Currency = currency
    local rows = page.rows
    self.Empty:SetVisible(#rows == 0)
    self.List:SetVisible(#rows > 0)
    if #rows == 0 then
        self.Empty.Title = page.global and "No rounds yet" or "No history yet"
        return
    end
    local k = S(100) / 100
    if page.game == "plinko" then
        local converted = {}
        for i, r in ipairs(rows) do converted[i] = legacy(r, currency) end
        for _, session in ipairs(sessions(converted)) do
            local row = self.List:Add("UnifiedGambling.PlinkoSessionRow")
            row:Dock(TOP)
            row:DockMargin(0, 0, S(8), S(8))
            row:SetData(session, page.global)
            self.Count = self.Count + 1
        end
    else
        local days, order = {}, {}
        for _, r in ipairs(rows) do
            local key = dayKey(r.time)
            local d = days[key]
            if not d then
                d = {time = r.time, net = 0, rows = {}}
                days[key] = d
                order[#order + 1] = d
            end
            d.net = d.net + (r.paid - r.bet)
            d.rows[#d.rows + 1] = r
        end
        for _, d in ipairs(order) do
            self:AddDay(d.time, d.net, #d.rows)
            for _, r in ipairs(d.rows) do
                local row = self.List:Add("UnifiedGambling.HistoryRow")
                row:Dock(TOP)
                row:DockMargin(0, 0, S(8), S(6))
                row:SetTall(S(58))
                row:SetScale(k)
                row:SetData(legacy(r, currency))
                row.ShowPlayer = page.global
                row.Raw, row.Page = r, self
                row:SetCursor("hand")
                row.OnMousePressed = selectRow
                self.Count = self.Count + 1
            end
        end
    end
    if page.more then
        local more = MUI.MenuButton(self.List, "Load more", "secondary", function(btn)
            if page.loading then return end
            btn.Label = "Loading..."
            Data.RequestHistory(page.global, page.game, page.credits, true)
        end)
        more:Dock(TOP)
        more:SetTall(S(40))
        more:DockMargin(0, S(6), S(8), S(6))
    end
end

function HISTORY:PaintState(w, h)
    if self.Shown then return end
    local rowH, gap, y = S(58), S(6), 0
    while y + rowH < h do
        Parts.Skeleton(0, y, w - S(8), rowH, S(6))
        y = y + rowH + gap
    end
end

function HISTORY:PerformLayout(w, h)
    local pad = S(16)
    self:DockPadding(pad, pad, pad, pad)
    self.Games:SetWide(math.Clamp(floor(w * 0.18), S(190), S(250)))
    self.Games:DockMargin(0, 0, S(16), 0)
    self.Header:SetTall(S(68))
    self.Header:DockMargin(0, 0, 0, S(12))
    local sw = self.Scopes:WidthNeeded() + S(2)
    self.Scopes:SetWide(sw)
    self.Scopes:SetPos(self.Header:GetWide() - sw - S(16), (S(68) - S(34)) / 2)
    self.Detail:SetWide(math.Clamp(floor(self.Body:GetWide() * 0.3), S(280), S(380)))
    self.Detail:DockMargin(S(12), 0, 0, 0)
end

function HISTORY:OnSwitchedTo()
    self:Refresh()
    Parts.Page(self)
end

function HISTORY:OnRemove()
    hook.Remove("UnifiedGambling.Hub.HistoryChanged", self)
    hook.Remove("UnifiedGambling.CurrencyChanged", self)
end

vgui.Register("UnifiedGambling.Hub.History", HISTORY, "Panel")

return true

