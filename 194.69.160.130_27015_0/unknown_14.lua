-- oink.industries
-- lua source: mutiny/casino.hub.credithistory
local UI = UnifiedGambling.UI
local S, Font = MutinyUI.M, MutinyUI.MenuFont

local REQUEST_GAP = 1.3
local REQUEST_TIMEOUT = 10
local ROW_H = 58
local ROWS_PER_FRAME = 24
local COL_DEPOSIT = Color(46, 204, 113)
local COL_WITHDRAW = Color(255, 215, 0)
local COL_OTHER = Color(150, 170, 200)

local TABS = {
    { id = 0, label = "Items" },
    { id = 1, label = "Games" },
}

local KINDS = {
    { id = 0, label = "All" },
    { id = 1, label = "Deposits" },
    { id = 2, label = "Withdrawals" },
    { id = 3, label = "Other" },
}

local KIND_VERB = {
    deposit = "Deposited",
    withdraw = "Withdrew",
    ["return"] = "Returned",
    refund = "Refunded",
    recover = "Recovered",
}

local lastRequestAt = -100

local function CUI() return UnifiedGambling.CreditsUI end
local function wallet() return UnifiedGambling.Wallet end

local function historyOpen()
    return util.NetworkStringToID("UnifiedGambling.Credits.History") ~= 0
end

local function pageSize()
    local cfg = UnifiedGambling.Credits.Config
    return istable(cfg) and tonumber(cfg.PageSize) or 48
end

local function finiteNum(v)
    v = tonumber(v)
    if not v or v ~= v or v == math.huge or v == -math.huge then return nil end
    return v
end

local function finiteInt(v)
    v = finiteNum(v)
    return v and math.floor(v) or nil
end

local function relativeTime(ts)
    local diff = math.max(0, os.time() - (tonumber(ts) or os.time()))
    if diff < 60 then return "Just now" end
    if diff < 3600 then return math.floor(diff / 60) .. "m ago" end
    if diff < 86400 then return math.floor(diff / 3600) .. "h ago" end
    if diff < 604800 then return math.floor(diff / 86400) .. "d ago" end
    return os.date("%d %b %Y", ts)
end

local function itemLine(row)
    if row.kind == "admin" then return "Adjusted by staff" end
    local name = row.name
    if row.amount > 1 then name = name .. " x" .. row.amount end
    local verb = KIND_VERB[row.kind]
    if not verb then return name end
    return verb .. " " .. name
end

local function cleanItemRow(r)
    if not istable(r) then return nil end
    local time = finiteInt(r.time)
    local delta = finiteInt(r.delta)
    if not time or time <= 0 or not delta then return nil end
    local key = isstring(r.key) and r.key or ""
    local name = isstring(r.name) and r.name ~= "" and string.sub(r.name, 1, 96) or nil
    local rarity
    if key ~= "" then
        local lookup = BRICKS_SERVER and BRICKS_SERVER.UNBOXING and BRICKS_SERVER.UNBOXING.Func and BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey
        if lookup then
            local ok, cfg = pcall(lookup, key)
            if ok and istable(cfg) then
                name = name or tostring(cfg.Name or key)
                rarity = cfg.Rarity
            end
        end
    end
    return {
        time = time,
        kind = isstring(r.kind) and string.sub(r.kind, 1, 16) or "",
        name = name or "item",
        rarity = isstring(rarity) and rarity or nil,
        amount = math.max(1, finiteInt(r.amount) or 1),
        delta = delta,
        balance = finiteInt(r.balance_after),
    }
end

local function cleanGameRow(r)
    if not istable(r) then return nil end
    local time = finiteInt(r.time)
    local bet = finiteInt(r.bet)
    if not time or time <= 0 or not bet or not isstring(r.game) or #r.game > 32 or not string.match(r.game, "^[%w_]+$") then return nil end
    local flag = r.won_flag
    return {
        game_type = r.game,
        bet_amount = bet,
        won_amount = finiteInt(r.won) or 0,
        multiplier = finiteNum(r.mult) or 0,
        won = flag == true or tonumber(flag) == 1,
        time = time,
        currency = "credits",
    }
end

net.Receive("UnifiedGambling.Credits.HistoryData", function()
    local tab = net.ReadUInt(2)
    local page = net.ReadUInt(16)
    local total = net.ReadUInt(32)
    local len = net.ReadUInt(16)

    local rows = {}
    local kind
    if len > 0 then
        local raw = util.Decompress(net.ReadData(len) or "")
        local tbl = raw and util.JSONToTable(raw) or nil
        if not istable(tbl) then return end
        local list = istable(tbl.rows) and tbl.rows or tbl
        kind = finiteInt(tbl.kind)
        local clean = tab == 1 and cleanGameRow or cleanItemRow
        for _, r in ipairs(list) do
            local row = clean(r)
            if row then rows[#rows + 1] = row end
            if #rows >= 100 then break end
        end
    end

    hook.Run("UnifiedGambling.Credits.HistoryReceived", tab, page, total, rows, kind)
end)

local ROW = {}

function ROW:Init()
    self.HoverAmt = 0
    self:SetMouseInputEnabled(true)
end

function ROW:SetData(row)
    self.Data = row
    self.Line = itemLine(row)
    self.TimeStr = relativeTime(row.time)
    self.DateStr = os.date("%d %b %H:%M", row.time)
    self.FullDate = os.date("%d %b %Y", row.time)
    self.NextTimeUpdate = RealTime() + 5
    local fmt = wallet().Format
    if row.delta > 0 then
        self.DeltaStr = "+" .. fmt(row.delta, "credits")
        self.DeltaCol = UI.Profit
    elseif row.delta < 0 then
        self.DeltaStr = fmt(-row.delta, "credits")
        self.DeltaCol = UI.TextPrimary
    else
        self.DeltaStr = fmt(0, "credits")
        self.DeltaCol = UI.Muted
    end
    self.BalanceStr = row.balance and ("Balance " .. wallet().Short(row.balance, "credits")) or nil
    if row.kind == "deposit" then
        self.Icon, self.IconCol = "deposit", COL_DEPOSIT
    elseif row.kind == "withdraw" then
        self.Icon, self.IconCol = "withdraw", COL_WITHDRAW
    elseif row.kind == "admin" then
        self.Icon, self.IconCol = "credits_coin", COL_OTHER
    else
        self.Icon, self.IconCol = "credits_other", COL_OTHER
    end
    self.ChipCol = ColorAlpha(self.IconCol, 42)
    self:SetTimeText(relativeTime(row.time))
end

function ROW:SetTimeText(text)
    self.TimeStr = text
    self.SubStr = text == self.FullDate and self.FullDate or text .. "   " .. self.DateStr
end

function ROW:Think()
    local rate = FrameTime() * 8
    self.HoverAmt = self:IsHovered() and math.min(1, self.HoverAmt + rate) or math.max(0, self.HoverAmt - rate)
    if self.Data and RealTime() >= (self.NextTimeUpdate or 0) then
        self.NextTimeUpdate = RealTime() + 5
        local text = relativeTime(self.Data.time)
        if text ~= self.TimeStr then self:SetTimeText(text) end
    end
end

local hoverColor = Color(255, 255, 255, 0)

function ROW:Paint(w, h)
    if not self.Data then return end

    local r = S(6)
    XeninUI:DrawRoundedBox(r, 0, 0, w, h, XeninUI.Theme.Navbar)
    if self.HoverAmt > 0.01 then
        hoverColor.a = 8 * self.HoverAmt
        XeninUI:DrawRoundedBox(r, 0, 0, w, h, hoverColor)
    end

    local cy = h / 2
    local pad = S(12)
    local chip = math.min(S(36), h - S(20))
    local icon = S(18)
    XeninUI:DrawRoundedBox(r, pad, cy - chip / 2, chip, chip, self.ChipCol)
    if UI.DrawGameIcon then UI.DrawGameIcon(self.Icon, pad + (chip - icon) / 2, cy - icon / 2, icon, nil, self.IconCol) end

    local K = CUI()
    local gameFont, amountFont, infoFont = Font(16), Font(18), Font(14)
    local top, bottom = cy - S(9), cy + S(11)
    local rightX = w - S(16)
    local rightW = math.max(K.AmountW(self.DeltaStr, amountFont), self.BalanceStr and K.TextW(self.BalanceStr, infoFont) or 0)
    K.DrawAmount(self.DeltaStr, amountFont, rightX, top, self.DeltaCol, TEXT_ALIGN_RIGHT)
    if self.BalanceStr then
        draw.SimpleText(self.BalanceStr, infoFont, rightX, bottom, UI.SubMuted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    local textX = pad + chip + pad
    local maxW = w - textX - rightW - S(40)
    if maxW > S(20) then
        if self.FitW ~= maxW or self.FitFont ~= gameFont then
            self.FitW, self.FitFont = maxW, gameFont
            self.FitLine = K.Fit(self.Line, gameFont, maxW)
        end
        draw.SimpleText(self.FitLine, gameFont, textX, top, UI.TextPrimary, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    draw.SimpleText(self.SubStr, infoFont, textX, bottom, UI.SubMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

vgui.Register("UnifiedGambling.Credits.HistoryItemRow", ROW, "DPanel")

local PANEL = {}

function PANEL:Init()
    local K = CUI()
    self.Tab = 0
    self.Kind = 0
    self.Rows = nil
    self.Total = 0
    self.Page = nil
    self.Base = nil

    self:DockPadding(S(16), S(16), S(16), S(16))

    self.Header = self:Add("Panel")
    self.Header:Dock(TOP)
    self.Header:SetTall(S(56) + S(8) + S(32))
    self.Header:DockMargin(0, 0, 0, S(8))

    self.TitleRow = self.Header:Add("Panel")
    self.TitleRow:Dock(TOP)
    self.TitleRow:SetTall(S(56))
    self.TitleRow.Paint = function(_, w, h)
        XeninUI:DrawRoundedBox(S(6), 0, 0, w, h, XeninUI.Theme.Navbar)
        if UI.DrawGameIcon then UI.DrawGameIcon("credits_history", S(16), h / 2 - S(12), S(24), nil, UI.Highlight) end
        draw.SimpleText("Credits History", Font(28), S(52), h / 2, UI.TextPrimary, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    self.TabContainer = self.TitleRow:Add("Panel")
    self.TabContainer:Dock(RIGHT)
    self.TabContainer:SetWide(S(246))
    self.TabContainer:DockPadding(0, S(12), S(12), S(12))

    for i, t in ipairs(TABS) do
        local btn = K.Pill(self.TabContainer, t.label, function() return self.Tab == t.id end, function()
            if self.Tab == t.id then return end
            self.Tab = t.id
            self:Reset()
        end, { idle = XeninUI.Theme.Background })
        btn:Dock(LEFT)
        btn:SetWide(S(115))
        if i == 1 then btn:DockMargin(0, 0, S(5), 0) end
    end

    self.KindRow = self.Header:Add("Panel")
    self.KindRow:Dock(TOP)
    self.KindRow:SetTall(S(32))
    self.KindRow:DockMargin(0, S(8), 0, 0)
    self.KindRow.Paint = function(_, w, h)
        local W = wallet()
        local text = W.Format(W.Balance(LocalPlayer()), "credits")
        local K2 = CUI()
        local amountFont = Font(16)
        local tw = K2.AmountW(text, amountFont)
        K2.DrawAmount(text, amountFont, w - S(4), h / 2, UI.TextPrimary, TEXT_ALIGN_RIGHT)
        draw.SimpleText("Balance", Font(13), w - S(4) - tw - S(10), h / 2, UI.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    self.KindTabs = {}
    for _, k in ipairs(KINDS) do
        local btn = K.Pill(self.KindRow, k.label, function() return self.Kind == k.id end, function()
            if self.Kind == k.id then return end
            self.Kind = k.id
            self:Reset()
        end)
        self.KindTabs[#self.KindTabs + 1] = btn
    end
    self.KindRow.PerformLayout = function()
        local x, h, gap = 0, S(32), S(6)
        for _, btn in ipairs(self.KindTabs) do
            local bw = btn:FitWidth(S(28))
            btn:SetSize(bw, h)
            btn:SetPos(x, 0)
            x = x + bw + gap
        end
    end

    self.Footer = self:Add("Panel")
    self.Footer:Dock(BOTTOM)
    self.Footer:SetTall(S(52))
    self.Footer:DockMargin(0, S(8), 0, 0)
    self.Footer.Paint = function(_, w, h)
        XeninUI:DrawRoundedBox(S(6), 0, 0, w, h, XeninUI.Theme.Primary)
        if self.Rows and self.Total > 0 then
            if self.TotalShown ~= self.Total then self.TotalShown, self.TotalText = self.Total, self.Total == 1 and "1 entry" or string.Comma(self.Total) .. " entries" end
            draw.SimpleText(self.TotalText, Font(13), w - S(16), h / 2, UI.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end

    self.Pager = self.Footer:Add("Panel")
    self.Pager:Dock(LEFT)
    self.Pager:SetWide(S(236))
    self.Pager:DockMargin(S(12), S(12), 0, S(12))
    self.Pager.Paint = function(_, w, h)
        draw.SimpleText(self:PageLabel(), Font(13), w / 2, h / 2, UI.TextSecondary, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    self.PrevBtn = K.Pill(self.Pager, "Prev", nil, function()
        if not self:HasPrev() then return end
        self:RequestPage(self.Page - 1)
    end, { idle = XeninUI.Theme.Navbar })
    self.PrevBtn:Dock(LEFT)
    self.PrevBtn:SetWide(S(56))

    self.NextBtn = K.Pill(self.Pager, "Next", nil, function()
        if not self:HasNext() then return end
        self:RequestPage(self.Page + 1)
    end, { idle = XeninUI.Theme.Navbar })
    self.NextBtn:Dock(RIGHT)
    self.NextBtn:SetWide(S(56))

    self.Scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
    self.Scroll:Dock(FILL)

    self.List = self.Scroll:Add("UnifiedGambling.Credits.VirtualGrid")
    self.List:Dock(TOP)
    self.List:Setup(self.Scroll, {
        metrics = function(sw) return 1, sw - 8 - S(8), S(ROW_H) end,
        perFrame = ROWS_PER_FRAME,
        build = function(grid, row, w, h)
            if not IsValid(self) then return nil end
            local games = self.Tab == 1
            local pnl = grid:Add(games and "UnifiedGambling.HistoryRow" or "UnifiedGambling.Credits.HistoryItemRow")
            pnl:SetSize(w, h)
            if games then pnl:SetScale(S(100) / 100) end
            pnl:SetData(row)
            return pnl
        end,
    })

    self.RetryBtn = K.Pill(self, "Try again", nil, function()
        self.Failed = false
        self:RequestPage(self.Page or self:FirstPage())
    end, { idle = XeninUI.Theme.Navbar })
    self.RetryBtn:SetSize(S(110), S(32))
    self.RetryBtn:SetVisible(false)

    hook.Add("UnifiedGambling.Credits.HistoryReceived", self, function(pnl, tab, page, total, rows, kind)
        pnl:OnPage(tab, page, total, rows, kind)
    end)
end

function PANEL:Reset()
    self.Rows = nil
    self.Page = nil
    self.Base = nil
    self.Total = 0
    self.Failed = false
    self.List:SetList({})
    for _, btn in ipairs(self.KindTabs) do btn:SetVisible(self.Tab == 0) end
    self:RequestPage(0)
end

function PANEL:FirstPage()
    return self.Base or 0
end

function PANEL:PageCount()
    return math.max(1, math.ceil(self.Total / pageSize()))
end

function PANEL:HasPrev()
    return self.Page ~= nil and self.Page > self:FirstPage()
end

function PANEL:HasNext()
    return self.Page ~= nil and (self.Page - self:FirstPage() + 1) < self:PageCount()
end

function PANEL:PageLabel()
    local index = self.Page and (self.Page - self:FirstPage() + 1) or 1
    return "Page " .. index .. " of " .. self:PageCount()
end

function PANEL:RequestPage(page)
    self.WantPage = math.Clamp(math.floor(tonumber(page) or 0), 0, 65535)
    self.WantTab = self.Tab
    self.RequestDueAt = math.max(RealTime(), lastRequestAt + REQUEST_GAP)
end

function PANEL:SendRequest()
    if not historyOpen() then return end
    lastRequestAt = RealTime()
    self.SentAt = RealTime()
    net.Start("UnifiedGambling.Credits.History")
    net.WriteUInt(self.WantTab or 0, 2)
    net.WriteUInt(self.WantPage or 0, 16)
    net.WriteUInt((self.WantTab or 0) == 0 and self.Kind or 0, 3)
    net.SendToServer()
end

function PANEL:OnPage(tab, page, total, rows, kind)
    if tab ~= self.Tab or (tab == 0 and kind ~= self.Kind) then return end
    self.SentAt = nil
    self.Failed = false

    if self.Base == nil then
        if page == 0 and #rows == 0 and total > 0 then
            self.Base = 1
            self:RequestPage(1)
            return
        end
        self.Base = math.min(page, 1)
    end

    self.Total = total
    local last = self:FirstPage() + self:PageCount() - 1
    if #rows == 0 and total > 0 and page > last then
        self.Page = last
        self:RequestPage(last)
        return
    end

    self.Page = page
    self.Rows = rows
    self:Populate()
end

function PANEL:Populate()
    self.List:SetList(self.Rows or {})
end

function PANEL:EmptyState()
    if not historyOpen() then return "History is unavailable right now", nil end
    if not self.Rows then
        if self.Failed then return "Could not load your history", "The server did not answer", false, true end
        return "Loading", nil, true
    end
    if #self.Rows > 0 then return nil end
    if self.Tab == 1 then return "No credits games yet", "Rounds you play with credits show up here" end
    if self.Kind == 1 then return "No deposits yet", "Deposit items to get credits" end
    if self.Kind == 2 then return "No withdrawals yet", "Spend credits on items in Withdraw" end
    if self.Kind == 3 then return "Nothing here yet", nil end
    return "Nothing here yet", "Deposits and withdrawals show up here"
end

function PANEL:Think()
    local now = RealTime()
    if self.RequestDueAt and now >= self.RequestDueAt then
        self.RequestDueAt = nil
        if self:IsVisible() then self:SendRequest() end
    end

    if self.SentAt and not self.Rows and now > self.SentAt + REQUEST_TIMEOUT then
        self.SentAt = nil
        self.Failed = true
    end

    self.PrevBtn:SetEnabled(self:HasPrev())
    self.NextBtn:SetEnabled(self:HasNext())

    local _, _, _, retry = self:EmptyState()
    if self.RetryBtn:IsVisible() ~= (retry == true) then self.RetryBtn:SetVisible(retry == true) end
    if retry then
        local sx, sy = self.Scroll:GetPos()
        local sW, sH = self.Scroll:GetSize()
        self.RetryBtn:SetPos(math.floor(sx + sW / 2 - self.RetryBtn:GetWide() / 2), math.floor(sy + sH / 2 + S(52)))
    end
end

function PANEL:OnSwitchedTo()
    self:RequestPage(self.Page or self:FirstPage())
end

function PANEL:OnSwitchedFrom()
end

function PANEL:OnCurrencyChanged(mode)
    if mode == "credits" and self:IsVisible() then
        self:RequestPage(self.Page or self:FirstPage())
    end
end

function PANEL:Paint(w, h)
    XeninUI:DrawRoundedBox(S(6), 0, 0, w, h, XeninUI.Theme.Background)

    local title, sub, loading = self:EmptyState()
    if not title then return end
    local x, y = self.Scroll:GetPos()
    local sw, sh = self.Scroll:GetSize()
    CUI().DrawState(x + sw / 2, y + sh / 2, title, sub, loading)
end

function PANEL:OnRemove()
    hook.Remove("UnifiedGambling.Credits.HistoryReceived", self)
end

vgui.Register("UnifiedGambling.Credits.HistoryPage", PANEL, "XeninUI.Panel")

