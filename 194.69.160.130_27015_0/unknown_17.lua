-- oink.industries
-- lua source: mutiny/casino.hub.board
local Hub = UnifiedGambling.Hub
local Data, Parts = Hub.Data, Hub.Parts
local UI = UnifiedGambling.UI
local MUI = MutinyUI
local S = MUI.M
local C = Parts.C
local IsValid, RealTime, math, draw = IsValid, RealTime, math, draw
local floor = math.floor

local WIN_RATE_MIN = 25
local SORTS = {
    {id = "wagered", label = "Most wagered", unit = "Wagered"},
    {id = "games_played", label = "Most games", unit = "Games"},
    {id = "win_rate", label = "Win rate", unit = "Win rate"},
}
local SORT_BY = {}
for _, s in ipairs(SORTS) do SORT_BY[s.id] = s end

local function percent(n)
    return string.format("%.1f%%", n)
end

local BOARD = {}

function BOARD:Init()
    self.Sort, self.Game = "wagered", "all"
    self.Games = self:Add("UnifiedGambling.Hub.GameList")
    self.Games:Dock(LEFT)
    self.Body = self:Add("Panel")
    self.Body:Dock(FILL)
    self.Header = self.Body:Add("Panel")
    self.Header:Dock(TOP)
    self.Header.Paint = function(_, w, h)
        UI.Leaderboard.PaintHeader(w, h, "Leaderboards", self.Hint or "", self.Rows or self.Placeholder)
    end
    self.Sorts = Parts.ChipRow(self.Body, SORTS, function() return self.Sort end, function(id)
        if self.Sort == id then return end
        self.Sort = id
        self:Refresh()
    end)
    self.Sorts:Dock(TOP)
    self.Content = self.Body:Add("Panel")
    self.Content:Dock(FILL)
    self.Content.Paint = function(_, w, h) self:PaintState(w, h) end
    self.Games:Setup(function() return self.Game end, function(id)
        if self.Game == id then return end
        self.Game = id
        self:Refresh()
    end)
    self.Placeholder = {k = MUI.M(100) / 100, outside = ""}
    hook.Add("UnifiedGambling.Hub.BoardChanged", self, function(pnl, board) pnl:Received(board) end)
    hook.Add("UnifiedGambling.CurrencyChanged", self, function(pnl)
        pnl.Games:Build()
        if pnl:IsVisible() then pnl:Refresh() end
    end)
end

function BOARD:Credits()
    return Data.Mode() == "credits"
end

function BOARD:Refresh()
    local credits = self:Credits()
    self.Wanted = {sort = self.Sort, game = self.Game, credits = credits}
    self.Hint = self.Sort == "win_rate" and ("Min " .. WIN_RATE_MIN .. " games to qualify") or (self.Game == "all" and "Top players across every game" or "Top players in " .. UI.GameName(self.Game))
    local now = RealTime()
    local cached = Data.Board(self.Sort, self.Game, credits)
    if cached and now - cached.at < 25 then
        self:Show(cached)
        return
    end
    if cached then self:Show(cached) else self:Clear() end
    self.Loading = true
    Data.RequestBoard(self.Sort, self.Game, credits)
end

function BOARD:Clear()
    self.Rows, self.Shown = nil, nil
    self.Content:Clear()
end

function BOARD:Received(board)
    local want = self.Wanted
    if not want or board.sort ~= want.sort or board.game ~= want.game or board.credits ~= want.credits then return end
    self.Loading = false
    self:Show(board)
end

function BOARD:BuildRows(board)
    local k = MUI.M(100) / 100
    local currency = board.credits and "credits" or "cash"
    local rows = {k = k}
    local sort = board.sort
    if sort == "games_played" then
        rows.format = string.Comma
    elseif sort == "win_rate" then
        rows.format = percent
    else
        rows.format = function(n) return Parts.Money(n, currency) end
    end
    for i, entry in ipairs(board.rows) do
        local num, col
        if sort == "games_played" then
            num, col = entry.value, UI.TextPrimary
        elseif sort == "win_rate" then
            if entry.games >= WIN_RATE_MIN then num, col = entry.value * 100, UI.Win end
        else
            num, col = entry.value, UI.Highlight
        end
        local plays = entry.plays ~= "" and Data.Game(entry.plays)
        local stats = {}
        if sort ~= "games_played" then stats[#stats + 1] = {"Games", string.Comma(entry.games)} end
        if sort ~= "win_rate" and entry.games >= WIN_RATE_MIN then stats[#stats + 1] = {"Win rate", percent(entry.won / entry.games * 100)} end
        rows[i] = {sid = entry.sid64, num = num, text = num and rows.format(num) or "Unranked", col = col or UI.SubMuted, sub = plays and ("Plays " .. plays.name) or nil, stats = stats[1] and stats or nil}
    end
    if board.rank > 0 then
        local num = sort == "win_rate" and board.mine * 100 or board.mine
        rows.you = {rank = board.rank, text = rows.format(num)}
    end
    rows.outside = #board.rows > 0 and "Not in the top " .. #board.rows or "Not on the board"
    return rows
end

function BOARD:Show(board)
    if self.Shown == board then return end
    self.Shown = board
    self.Content:Clear()
    local rows = self:BuildRows(board)
    self.Rows = rows
    UI.Leaderboard.Fonts(rows.k)
    local unit = SORT_BY[board.sort].unit
    if #rows == 0 then
        local empty = self.Content:Add("UnifiedGambling.Hub.Empty")
        empty:Dock(FILL)
        empty:Setup("No players ranked yet", board.game == "all" and "Play a game to get on the board" or "Nobody has played " .. UI.GameName(board.game) .. " yet")
        return
    end
    local scroll = Parts.Scroll(self.Content)
    scroll:Dock(FILL)
    UI.Leaderboard.Build(scroll, rows, unit)
    Parts.Page(self.Content)
end

function BOARD:PaintState(w, h)
    if self.Rows then return end
    local rowH, gap = S(58), S(6)
    local y = S(268)
    Parts.Skeleton(0, 0, w, S(258), S(8))
    while y + rowH < h do
        Parts.Skeleton(0, y, w - S(8), rowH, S(6))
        y = y + rowH + gap
    end
end

function BOARD:PerformLayout(w, h)
    local pad = S(16)
    self:DockPadding(pad, pad, pad, pad)
    self.Games:SetWide(math.Clamp(floor(w * 0.18), S(190), S(250)))
    self.Games:DockMargin(0, 0, S(16), 0)
    self.Header:SetTall(S(68))
    self.Header:DockMargin(0, 0, 0, S(10))
    self.Sorts:DockMargin(0, 0, 0, S(10))
end

function BOARD:OnSwitchedTo()
    self:Refresh()
    Parts.Page(self)
end

function BOARD:OnRemove()
    hook.Remove("UnifiedGambling.Hub.BoardChanged", self)
    hook.Remove("UnifiedGambling.CurrencyChanged", self)
end

vgui.Register("UnifiedGambling.Hub.Board", BOARD, "Panel")

return true

