-- oink.industries
-- lua source: mutiny/casino.hub.deposit
local UI = UnifiedGambling.UI
local S, Font = MutinyUI.M, MutinyUI.MenuFont

local GAP = 8
local MAX_AMOUNT = 999
local QUOTE_GAP = 5.5
local QUOTE_TIMEOUT = 12
local DEPOSIT_GAP = 3.5
local SEND_TIMEOUT = 12
local BUILD_BUDGET = 0.003
local AHEAD_ROWS = 2
local BEHIND_ROWS = 1
local KEEP_ROWS = 3
local WHEEL_ROWS = 0.5
local WHEEL_MIN = 60
local SCROLL_EASE = 15
local RESIZE_DELAY = 0.15
local SEARCH_DELAY = 0.25
local CLICK_GUARD = 0.35
local TAG_REFUSED = Color(66, 66, 66)
local DIM = Color(24, 24, 24, 175)
local COL_EQUIP = Color(0, 255, 0)
local COL_PICK = Color(255, 215, 0)
local HIDDEN_REASONS = { not_item = true, not_accepted = true }
local WANT_REASONS = { not_wanted = true, not_wanted_item = true, below_rarity = true, too_cheap = true }

local SORTS = {
    { id = "rarity", label = "Rarity" },
    { id = "price", label = "Price high" },
    { id = "price_low", label = "Price low" },
    { id = "name", label = "Name" },
}

local lastQuoteAt = -100
local lastDepositAt = -100
local quoteParts, quoteCount, quoteTotal = {}, 0, -1

local function CUI() return UnifiedGambling.CreditsUI end
local function wallet() return UnifiedGambling.Wallet end

local function fmt(n) return wallet().Format(n, "credits") end
local function short(n) return wallet().Short(n, "credits") end

local function state()
    return wallet().State or {}
end

local function pooled(name)
    return util.NetworkStringToID(name) ~= 0
end

local function depositsOpen()
    local st = state()
    return st.enabled ~= false and st.depositsOpen ~= false and pooled("UnifiedGambling.Credits.QuoteInventory") and pooled("UnifiedGambling.Credits.Deposit")
end

local function maxEntries()
    return math.Clamp(math.floor(CUI().Cfg("MaxItemsPerDeposit", 20)), 1, 255)
end

local function finiteInt(v)
    v = tonumber(v)
    if not v or v ~= v or v == math.huge or v == -math.huge then return nil end
    return math.floor(v)
end

local function plural(n, one, many)
    return string.Comma(n) .. " " .. (n == 1 and one or many)
end

local function stackCap()
    return math.max(1, math.min(math.floor(CUI().Cfg("PoolMaxPerBase", 12)), MAX_AMOUNT))
end

local function tileMetrics(gw)
    local gap = S(GAP)
    local cols = math.max(2, math.floor((gw - gap) / S(150)))
    local size = math.max(1, math.floor((gw - gap - (cols - 1) * gap) / cols) - 1)
    return cols, size, math.floor(size * 1.4)
end

local function itemSig(it)
    return table.concat({
        it.amount, it.max, it.name, it.rarityName, it.typeId, it.d or "", it.r or "", it.q or "", it.m or "",
        it.kills, it.crystal or "", it.whole and 1 or 0, it.equipped and 1 or 0, it.look or "", it.c and 1 or 0, it.l and 1 or 0,
    }, "|")
end

local GRID = {}

function GRID:Init()
    self.List = {}
    self.Index = {}
    self.Live = {}
    self.Tail = 0
    self.Cols, self.TileW, self.TileH, self.GapBase = 1, 1, 1, GAP
    self.Gap = S(GAP)
    self.First, self.Last, self.VFirst, self.VLast = 1, 0, 1, 0
    self.BFirst, self.BLast, self.PFirst, self.PLast = 1, 0, 1, 0
    self.LastW = 0
    self.Dir = 1
    self.LastScroll = 0
end

function GRID:Setup(scroll, opts)
    self.ScrollPanel = scroll
    self.MetricsFn = opts.metrics
    self.BuildFn = opts.build
    self.FreeFn = opts.free
    self.GapBase = opts.gap or GAP
    self.Gap = S(self.GapBase)

    scroll.OnMouseWheeled = function(_, delta)
        if IsValid(self) then self:ScrollBy(-delta * self:WheelStep()) end
        return true
    end

    local bar = scroll.VBar
    if IsValid(bar) then
        bar.OnMousePressed = function(b)
            if not IsValid(self) then return end
            local _, y = b:CursorPos()
            local page = math.max(1, (b.BarSize or 0) * 0.9)
            self:ScrollBy((IsValid(b.scrollbar) and y < b.scrollbar.y) and -page or page)
        end
    end
end

function GRID:WheelStep()
    return math.max(S(WHEEL_MIN), math.floor((self.TileH + self.Gap) * WHEEL_ROWS))
end

function GRID:Bar()
    local scroll = self.ScrollPanel
    local bar = IsValid(scroll) and scroll.VBar or nil
    if IsValid(bar) and bar.Enabled then return bar end
    return nil
end

function GRID:ScrollBy(px)
    local bar = self:Bar()
    if not bar then return end
    local from = self.ScrollTarget or bar:GetScroll()
    self.ScrollTarget = math.Clamp(from + px, 0, math.max(0, bar.CanvasSize or 0))
end

function GRID:Animate()
    local target = self.ScrollTarget
    if not target then return end
    local bar = self:Bar()
    if not bar or bar.Dragging then
        self.ScrollTarget = nil
        return
    end
    target = math.Clamp(target, 0, math.max(0, bar.CanvasSize or 0))
    local cur = bar:GetScroll()
    local pos = cur + (target - cur) * (1 - math.exp(-RealFrameTime() * SCROLL_EASE))
    if math.abs(target - pos) < 0.5 then
        pos = target
        self.ScrollTarget = nil
    else
        self.ScrollTarget = target
    end
    bar:SetScroll(pos)
end

function GRID:CellPos(i)
    local c = (i - 1) % self.Cols
    local r = math.floor((i - 1) / self.Cols)
    return c * (self.TileW + self.Gap), r * (self.TileH + self.Gap)
end

function GRID:Free(data)
    local tile = self.Live[data]
    self.Live[data] = nil
    if self.FreeFn then self.FreeFn(data, tile) end
    if IsValid(tile) then tile:Remove() end
end

function GRID:FreeAll()
    for data in pairs(self.Live) do self:Free(data) end
end

function GRID:ApplyMetrics()
    local sw = self.ScrollPanel:GetWide()
    self.LastW = sw
    self.PendingW = nil
    local cols, w, h = self.MetricsFn(sw)
    cols, w, h = math.max(1, math.floor(cols)), math.max(1, math.floor(w)), math.max(1, math.floor(h))
    local gap = S(self.GapBase)
    if cols == self.Cols and w == self.TileW and h == self.TileH and gap == self.Gap then return end
    self.Cols, self.TileW, self.TileH, self.Gap = cols, w, h, gap
    self:FreeAll()
    self:Relayout()
end

function GRID:ScrollTop()
    local scroll = self.ScrollPanel
    if not IsValid(scroll) then return end
    scroll.scrollDelta = 0
    self.ScrollTarget = nil
    self.LastScroll = 0
    local bar = scroll.VBar
    if IsValid(bar) and bar.SetScroll then bar:SetScroll(0) end
end

function GRID:SetList(list, keepScroll, tail)
    self.List = list or {}
    self.Tail = math.max(0, math.floor(tonumber(tail) or 0))
    local index = {}
    for i, data in ipairs(self.List) do index[data] = i end
    self.Index = index
    if not keepScroll then self:ScrollTop() end
    self:Relayout()
end

function GRID:Relayout()
    local rows = math.ceil((#self.List + self.Tail) / self.Cols)
    local tall = rows > 0 and (rows * (self.TileH + self.Gap) - self.Gap) or 0
    if self:GetTall() ~= tall then
        self:SetTall(tall)
        if IsValid(self.ScrollPanel) then self.ScrollPanel:InvalidateLayout() end
    end
    for data, tile in pairs(self.Live) do
        local i = self.Index[data]
        if i and IsValid(tile) then
            tile:SetPos(self:CellPos(i))
        else
            self:Free(data)
        end
    end
    self.First, self.Last = 1, 0
    self:UpdateWindow()
end

function GRID:UpdateWindow()
    local n = #self.List
    local total = n + self.Tail
    local scroll = self.ScrollPanel
    if total == 0 or not IsValid(scroll) then
        self.VFirst, self.VLast, self.BFirst, self.BLast, self.PFirst, self.PLast = 1, 0, 1, 0, 1, 0
        if self.First ~= 1 or self.Last ~= 0 then
            self.First, self.Last = 1, 0
            self:FreeAll()
        end
        return
    end
    local cols = self.Cols
    local pitch = self.TileH + self.Gap
    local _, cy = scroll:GetCanvas():GetPos()
    local top = math.max(0, -cy - self:GetY())
    local view = math.max(pitch, scroll:GetTall())
    local rows = math.ceil(total / cols)
    local vFirst = math.min(rows - 1, math.floor(top / pitch))
    local vLast = math.min(rows - 1, math.floor((top + view) / pitch))
    local ahead, behind = AHEAD_ROWS, BEHIND_ROWS
    if self.Dir < 0 then ahead, behind = BEHIND_ROWS, AHEAD_ROWS end
    self.PFirst, self.PLast = vFirst * cols + 1, math.min(total, (vLast + 1) * cols)
    self.VFirst, self.VLast = vFirst * cols + 1, math.min(n, (vLast + 1) * cols)
    self.BFirst = math.max(0, vFirst - behind) * cols + 1
    self.BLast = math.min(n, (math.min(rows - 1, vLast + ahead) + 1) * cols)
    local first = math.max(0, vFirst - KEEP_ROWS) * cols + 1
    local last = math.min(n, (math.min(rows - 1, vLast + KEEP_ROWS) + 1) * cols)
    if first == self.First and last == self.Last then return end
    self.First, self.Last = first, last
    for data in pairs(self.Live) do
        local i = self.Index[data]
        if not i or i < first or i > last then self:Free(data) end
    end
end

function GRID:BuildRange(a, b, step, deadline)
    local list, live = self.List, self.Live
    for i = a, b, step do
        local data = list[i]
        if data ~= nil and live[data] == nil then
            if SysTime() >= deadline then return false end
            live[data] = false
            local tile = self.BuildFn(self, data, self.TileW, self.TileH)
            if IsValid(tile) then
                tile:SetPos(self:CellPos(i))
                live[data] = tile
            end
        end
    end
    return true
end

function GRID:Think()
    local scroll = self.ScrollPanel
    if not IsValid(scroll) or not self.MetricsFn then return end
    local sw = scroll:GetWide()
    if sw <= 0 then return end
    if sw ~= self.LastW then
        if self.LastW <= 0 or next(self.Live) == nil then
            self:ApplyMetrics()
        elseif self.PendingW ~= sw then
            self.PendingW = sw
            self.ResizeAt = RealTime() + RESIZE_DELAY
        elseif RealTime() >= self.ResizeAt then
            self:ApplyMetrics()
        end
    end
    self:Animate()
    local bar = scroll.VBar
    local pos = IsValid(bar) and bar:GetScroll() or 0
    if pos > self.LastScroll + 0.5 then
        self.Dir = 1
    elseif pos < self.LastScroll - 0.5 then
        self.Dir = -1
    end
    self.LastScroll = pos
    self:UpdateWindow()
    if #self.List == 0 then return end
    local deadline = SysTime() + BUILD_BUDGET
    if self.Dir >= 0 then
        if self:BuildRange(self.VFirst, self.VLast, 1, deadline) and self:BuildRange(self.VLast + 1, self.BLast, 1, deadline) then
            self:BuildRange(self.VFirst - 1, self.BFirst, -1, deadline)
        end
    elseif self:BuildRange(self.VLast, self.VFirst, -1, deadline) and self:BuildRange(self.VFirst - 1, self.BFirst, -1, deadline) then
        self:BuildRange(self.VLast + 1, self.BLast, 1, deadline)
    end
end

function GRID:Paint()
    local col = XeninUI.Theme.Navbar
    local list, live = self.List, self.Live
    local r = S(4)
    for i = self.PFirst, self.PLast do
        local data = list[i]
        if data == nil or live[data] == nil then
            local x, y = self:CellPos(i)
            XeninUI:DrawRoundedBox(r, x, y, self.TileW, self.TileH, col)
        end
    end
end

vgui.Register("UnifiedGambling.Credits.VirtualGrid", GRID, "Panel")

net.Receive("UnifiedGambling.Credits.Quotes", function()
    local chunk = net.ReadUInt(8)
    local chunks = net.ReadUInt(8)
    local len = net.ReadUInt(16)

    local part = {}
    if len > 0 then
        local raw = util.Decompress(net.ReadData(len) or "")
        part = raw and util.JSONToTable(raw) or nil
        if not istable(part) then return end
    end

    if quoteTotal ~= chunks or quoteParts[chunk] then
        quoteParts, quoteCount, quoteTotal = {}, 0, chunks
    end
    quoteParts[chunk] = part
    quoteCount = quoteCount + 1
    if quoteCount < chunks then return end

    local items, version = {}, 0
    for _, p in pairs(quoteParts) do
        version = math.max(version, finiteInt(p.v) or 0)
        if istable(p.items) then
            for key, q in pairs(p.items) do
                if isstring(key) and istable(q) then
                    items[key] = q
                end
            end
        end
    end
    quoteParts, quoteCount, quoteTotal = {}, 0, -1

    hook.Run("UnifiedGambling.Credits.QuotesReceived", items, version)
end)

net.Receive("UnifiedGambling.Credits.Result", function()
    local kind = net.ReadUInt(2)
    local ok = net.ReadBool()
    local amount = finiteInt(net.ReadDouble()) or 0
    local message = net.ReadString()
    local poolId = net.ReadUInt(32)

    if kind == 2 then
        if message ~= "" then
            UnifiedGambling.Notify(message, ok and NOTIFY_GENERIC or NOTIFY_ERROR, 6)
        end
        return
    end

    if hook.Run("UnifiedGambling.Credits.ResultReceived", kind, ok, amount, message, poolId) then return end

    if not ok then
        UnifiedGambling.Notify(message ~= "" and message or "Inventory changed, try again", NOTIFY_ERROR, 5)
    elseif message ~= "" then
        UnifiedGambling.Notify(message, NOTIFY_GENERIC, 5)
    elseif kind == 0 then
        UnifiedGambling.Notify("Deposited items for " .. fmt(amount), NOTIFY_GENERIC, 5)
    else
        UnifiedGambling.Notify("Withdrew an item for " .. fmt(amount), NOTIFY_GENERIC, 5)
    end
end)

local PANEL = {}

function PANEL:Init()
    local K = CUI()
    self.Quotes = nil
    self.Items = {}
    self.ByKey = {}
    self.Visible = {}
    self.Slots = {}
    self.Picks = {}
    self.Parked = {}
    self.SortMode = SORTS[1].id
    self.TypeFilter = 0
    self.SearchText = ""
    self.ShowRefused = false
    self.Sending = false
    self.SendingUntil = 0
    self.SentUnits = 0
    self.Counts = { eligible = 0, refused = 0, types = {}, reasons = {}, owned = 0 }
    self.LastPriceVersion = state().priceVersion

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
        if UI.DrawGameIcon then UI.DrawGameIcon("deposit", S(16), h / 2 - S(12), S(24), nil, UI.Highlight) end
        draw.SimpleText("Deposit", Font(28), S(52), h / 2, UI.TextPrimary, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    self.Controls = self.TitleRow:Add("Panel")
    self.Controls:Dock(RIGHT)
    self.Controls:SetWide(S(220) + S(8) + S(120) + S(12))
    self.Controls:DockPadding(0, S(12), S(12), S(12))

    self.SortBtn = K.Pill(self.Controls, SORTS[1].label, nil, function(btn)
        local x, y = btn:LocalToScreen(0, btn:GetTall())
        local dd = XeninUI:DropdownPopup(x - S(12), y - S(8))
        for _, opt in ipairs(SORTS) do
            dd:AddChoice(opt.label, function()
                if not IsValid(self) then return end
                self.NoPickUntil = RealTime() + CLICK_GUARD
                self.SortMode = opt.id
                btn.Label = opt.label
                self:Refilter()
            end, color_white, XeninUI.Theme.Accent)
        end
    end, { idle = XeninUI.Theme.Background, caret = true })
    self.SortBtn:Dock(RIGHT)
    self.SortBtn:SetWide(S(120))

    self.Search = self.Controls:Add("XeninUI.TextEntry")
    self.Search:Dock(RIGHT)
    self.Search:SetWide(S(220))
    self.Search:DockMargin(0, 0, S(8), 0)
    self.Search:SetBackgroundColor(XeninUI.Theme.Background)
    self.Search:SetPlaceholder("Search your items")
    self.Search:SetFont(Font(14))
    self.Search.textentry:DockMargin(S(8), S(4), S(8), S(4))
    self.Search:SetUpdateOnType(true)
    self.Search.OnValueChange = function(_, text)
        if not IsValid(self) then return end
        self.PendingSearch = string.lower(string.Trim(tostring(text or "")))
        self.SearchDueAt = RealTime() + SEARCH_DELAY
    end

    self.FilterRow = self.Header:Add("Panel")
    self.FilterRow:Dock(TOP)
    self.FilterRow:SetTall(S(32))
    self.FilterRow:DockMargin(0, S(8), 0, 0)

    self.TypeTabs = {}
    for _, t in ipairs(K.Types) do
        local tab = K.Pill(self.FilterRow, t.label, function() return self.TypeFilter == t.id end, function()
            if self.TypeFilter == t.id then return end
            self.TypeFilter = t.id
            self:Refilter()
        end, { count = function() return self:TypeCount(t.id) end })
        tab.TypeId = t.id
        self.TypeTabs[#self.TypeTabs + 1] = tab
    end

    self.RefusedBtn = K.Pill(self.FilterRow, "Show refused", function() return self.ShowRefused end, function()
        self.ShowRefused = not self.ShowRefused
        self:Refilter()
    end, { count = function() return self.Quotes and self.Counts.refused or nil end })

    self.FilterRow.PerformLayout = function(pnl, w)
        local x, y = 0, 0
        local pillH = S(32)
        local refusedW = self.RefusedBtn:FitWidth(S(28))
        for _, tab in ipairs(self.TypeTabs) do
            local tw = tab:FitWidth(S(24))
            if x > 0 and x + tw > w - refusedW - S(12) then
                x = 0
                y = y + S(38)
            end
            tab:SetSize(tw, pillH)
            tab:SetPos(x, y)
            x = x + tw + S(6)
        end
        self.RefusedBtn:SetSize(refusedW, pillH)
        self.RefusedBtn:SetPos(w - refusedW, 0)
        local needed = y + pillH
        if pnl:GetTall() ~= needed then
            pnl:SetTall(needed)
            self.Header:SetTall(S(56) + S(8) + needed)
        end
    end

    self.Footer = self:Add("Panel")
    self.Footer:Dock(BOTTOM)
    self.Footer:SetTall(S(68))
    self.Footer:DockMargin(0, S(8), 0, 0)
    self.Footer.Paint = function(_, w, h)
        XeninUI:DrawRoundedBox(S(6), 0, 0, w, h, XeninUI.Theme.Primary)
        local units = self:PickedUnits()
        local entries = table.Count(self.Picks)
        local label
        if units <= 0 then
            label = "Nothing selected"
        else
            label = plural(units, "item", "items") .. " selected"
            if entries >= maxEntries() then label = label .. ", up to " .. maxEntries() .. " different items per deposit" end
        end
        draw.SimpleText(label, Font(13), S(18), h / 2 - S(12), UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        local total = fmt(self:PickedTotal())
        local tw = CUI().DrawAmount(total, Font(22), S(18), h / 2 + S(11), units > 0 and UI.Highlight or UI.SubMuted, TEXT_ALIGN_LEFT)
        self.TotalW = tw
    end

    self.TotalHelp = K.HelpButton(self.Footer, function()
        return "How deposits work", {
            "Deposits give you credits to play with. Only credits you win in the games can be withdrawn as items.",
            "The shop pays the most for guns and items players want. Items few players want pay less, and junk is not taken.",
            "The price on each item is exactly what you get. Worse rolls and items that last sold cheap pay less. You can pick up to " .. maxEntries() .. " different items per deposit.",
        }, 320
    end, S(18))

    self.DepositBtn = K.ActionButton(self.Footer, function() return self:ButtonState() end, function()
        self:OpenConfirm()
    end)
    self.DepositBtn:Dock(RIGHT)
    self.DepositBtn:SetWide(S(230))
    self.DepositBtn:DockMargin(0, S(12), S(12), S(12))

    self.ClearBtn = K.Pill(self.Footer, "Clear", nil, function()
        self:ClearPicks()
    end, { idle = XeninUI.Theme.Navbar })
    self.ClearBtn:Dock(RIGHT)
    self.ClearBtn:SetWide(S(76))
    self.ClearBtn:DockMargin(0, S(18), S(8), S(18))

    self.SelectAllBtn = K.Pill(self.Footer, "Select all", nil, function()
        self:SelectAll()
    end, { idle = XeninUI.Theme.Navbar })
    self.SelectAllBtn:Dock(RIGHT)
    self.SelectAllBtn:SetWide(S(96))
    self.SelectAllBtn:DockMargin(0, S(18), S(8), S(18))

    self.Scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
    self.Scroll:Dock(FILL)

    self.Grid = self.Scroll:Add("UnifiedGambling.Credits.VirtualGrid")
    self.Grid:Dock(TOP)
    self.Grid:Setup(self.Scroll, {
        metrics = tileMetrics,
        build = function(grid, item, w, h)
            if not IsValid(self) then return nil end
            return self:BuildTile(grid, item, w, h)
        end,
        free = function(item, tile)
            if IsValid(self) and self.Slots[item.key] == tile then self.Slots[item.key] = nil end
        end,
    })

    self.RetryBtn = K.Pill(self, "Try again", nil, function()
        self.QuoteFailed = false
        self:RequestQuotes()
    end, { idle = XeninUI.Theme.Navbar })
    self.RetryBtn:SetSize(S(110), S(32))
    self.RetryBtn:SetVisible(false)

    hook.Add("UnifiedGambling.Credits.QuotesReceived", self, function(pnl, items, version)
        pnl:OnQuotes(items, version)
    end)

    hook.Add("UnifiedGambling.Credits.ResultReceived", self, function(pnl, kind, ok, amount, message)
        if kind ~= 0 or not pnl.Sending then return end
        pnl:OnResult(ok, amount, message)
        return true
    end)

    hook.Add("BRS.Hooks.FillUnboxingInventory", self, function(pnl)
        if not pnl.Quotes then return end
        if not pnl:IsVisible() then
            pnl.RebuildAt = 0
            return
        end
        pnl:Rebuild()
        pnl:RequestQuotes()
    end)

    hook.Add("UnifiedGambling.CreditsChanged", self, function(pnl)
        local version = state().priceVersion
        local changed = version ~= pnl.LastPriceVersion
        pnl.LastPriceVersion = version
        if not pnl:IsVisible() or not depositsOpen() then return end
        if changed or not pnl.Quotes then pnl:RequestQuotes() end
    end)
end

function PANEL:TypeCount(id)
    if not self.Quotes then return nil end
    if id == 0 then return self.Counts.eligible end
    return self.Counts.types[id] or 0
end

function PANEL:RequestQuotes()
    self.QuoteDueAt = math.max(RealTime(), lastQuoteAt + QUOTE_GAP)
end

function PANEL:SendQuoteRequest()
    if not depositsOpen() then return end
    lastQuoteAt = RealTime()
    self.QuoteSentAt = RealTime()
    net.Start("UnifiedGambling.Credits.QuoteInventory")
    net.SendToServer()
end

function PANEL:OnQuotes(items, version)
    local clean = {}
    for key, q in pairs(items or {}) do
        if #key <= 128 and string.match(key, "^[%w_%-]+$") then
            local reason = isstring(q.r) and q.r ~= "" and string.sub(q.r, 1, 32) or nil
            local perUnit = finiteInt(q.d)
            if not reason and (not perUnit or perUnit <= 0) then reason = "no_price" end
            local market = finiteInt(q.m)
            if market and market <= 0 then market = nil end
            local quality = finiteInt(q.q)
            if quality then quality = math.Clamp(quality, 0, 100) end
            local most = finiteInt(q.x)
            if most then most = math.Clamp(most, 1, MAX_AMOUNT) end
            local base = isstring(q.b) and #q.b <= 64 and q.b or nil
            clean[key] = { d = not reason and perUnit or nil, r = reason, q = quality, m = market, x = most, b = base,
                           c = not reason and q.c == 1 or nil, l = not reason and q.l == 1 or nil }
        end
    end
    self.Quotes = clean
    self.QuoteVersion = version
    self.QuoteSentAt = nil
    self.QuoteFailed = false
    self:Rebuild()
end

function PANEL:OnResult(ok, amount, message)
    self.Sending = false
    local c = self.ConfirmPanel
    if ok then
        local n = self.SentUnits
        local text = "Deposited " .. plural(n, "item", "items") .. " for " .. fmt(amount)
        UnifiedGambling.Notify(text, NOTIFY_GENERIC, 5)
        if IsValid(c) then c:SetDone("Deposited " .. plural(n, "item", "items"), "+" .. fmt(amount)) end
        self:ClearPicks()
    else
        local msg = message ~= "" and message or "Your inventory changed, check it and try again"
        if IsValid(c) then
            c:SetError(msg)
        else
            UnifiedGambling.Notify(msg, NOTIFY_ERROR, 5)
        end
    end
    self:RequestQuotes()
end

function PANEL:CollectItems()
    local K = CUI()
    local inv = BRS_UNBOXING_INVENTORY or {}
    local invData = BRS_UNBOXING_INVENTORYDATA or {}
    local lookup = BRICKS_SERVER and BRICKS_SERVER.UNBOXING and BRICKS_SERVER.UNBOXING.Func and BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey
    local items, byKey = {}, {}
    local counts = { eligible = 0, refused = 0, types = {}, reasons = {}, owned = 0 }
    if not lookup then return items, byKey, counts end

    local prev = self.ByKey or {}
    local lp = LocalPlayer()
    local boosters = IsValid(lp) and istable(lp.boosters) and lp.boosters or {}
    local trak = istable(playerStatTrakData) and playerStatTrakData or {}

    for key, q in pairs(self.Quotes or {}) do
        local amount = finiteInt(inv[key]) or 0
        if amount > 0 then counts.owned = counts.owned + 1 end
        if amount > 0 and not HIDDEN_REASONS[q.r] then
            local ok, cfg = pcall(lookup, key)
            if ok and istable(cfg) then
                local inst = istable(invData[key]) and invData[key] or nil
                local name = tostring(cfg.Name or key)
                if inst and isstring(inst.Nametag) and inst.Nametag ~= "" then
                    name = "\"" .. inst.Nametag .. "\" " .. name
                end
                local unique = string.match(key, "^BC_") or string.match(key, "^SK_") or string.match(key, "^PET_")
                local skin = inst and istable(inst.Skin) and inst.Skin.material or nil
                local custom = inst and (skin or (isstring(inst.Nametag) and inst.Nametag ~= "") or istable(inst.Charm) or (isstring(inst.Crystal) and inst.Crystal ~= "")) and true or false
                local typeId = K.TypeId(cfg.Type)
                local rarityName = tostring(cfg.Rarity or "")
                local held = unique and 1 or amount
                local most = held
                if not unique and not custom then most = math.min(held, q.x or stackCap()) end
                local charm = inst and istable(inst.Charm) and tostring(inst.Charm.id or "") or ""
                local item = {
                    key = key,
                    amount = held,
                    max = math.Clamp(most, 1, MAX_AMOUNT),
                    name = name,
                    lname = string.lower(name),
                    rarity = K.RarityIndex(rarityName),
                    rarityName = rarityName,
                    typeId = typeId,
                    d = q.d,
                    b = q.b or key,
                    r = q.r,
                    c = q.c,
                    l = q.l,
                    q = (string.match(key, "^BC_") or string.match(key, "^SK_")) and q.q or nil,
                    m = q.m,
                    st = string.match(key, "^BC_%d+S") ~= nil,
                    kills = math.max(0, finiteInt(trak[key]) or 0),
                    crystal = inst and isstring(inst.Crystal) and inst.Crystal ~= "" and inst.Crystal or nil,
                    whole = (not unique) and custom,
                    equipped = (boosters[key] and true) or (inst and inst.Equipped == true) or false,
                    look = tostring(skin or "") .. ":" .. charm,
                }
                item.sig = itemSig(item)
                local old = prev[key]
                if old and old.sig == item.sig then item = old end
                items[#items + 1] = item
                byKey[key] = item
                if item.r then
                    counts.refused = counts.refused + 1
                    counts.reasons[item.r] = (counts.reasons[item.r] or 0) + 1
                else
                    counts.eligible = counts.eligible + 1
                    counts.types[typeId] = (counts.types[typeId] or 0) + 1
                end
            end
        end
    end

    return items, byKey, counts
end

function PANEL:VisibleItems()
    local list = {}
    local search = self.SearchText
    local typeFilter = self.TypeFilter
    for _, item in ipairs(self.Items) do
        if (self.ShowRefused or not item.r)
            and (typeFilter == 0 or item.typeId == typeFilter)
            and (search == "" or string.find(item.lname, search, 1, true)) then
            list[#list + 1] = item
        end
    end

    local mode = self.SortMode
    table.sort(list, function(a, b)
        if (a.r == nil) ~= (b.r == nil) then return a.r == nil end
        if mode == "price" or mode == "price_low" then
            local av, bv = (a.d or 0) * a.max, (b.d or 0) * b.max
            if av ~= bv then
                if mode == "price" then return av > bv end
                return av < bv
            end
            if a.rarity ~= b.rarity then return a.rarity > b.rarity end
        elseif mode == "rarity" then
            if a.rarity ~= b.rarity then return a.rarity > b.rarity end
            local av, bv = a.d or 0, b.d or 0
            if av ~= bv then return av > bv end
        end
        if a.lname ~= b.lname then return a.lname < b.lname end
        return a.key < b.key
    end)

    return list
end

function PANEL:Rebuild()
    self.RebuildAt = nil
    self.Items, self.ByKey, self.Counts = self:CollectItems()

    local global = CUI().GlobalReasons or {}
    local dropped, reduced = 0, 0
    for key, n in pairs(self.Picks) do
        local item = self.ByKey[key]
        if item and item.r and global[item.r] then
            self.Parked[key] = n
            self.Picks[key] = nil
        elseif not item or item.r then
            self.Picks[key] = nil
            dropped = dropped + 1
        else
            local m = item.whole and item.max or math.min(n, item.max)
            if m < n then reduced = reduced + 1 end
            self.Picks[key] = m
        end
    end
    for key, n in pairs(self.Parked) do
        local item = self.ByKey[key]
        if not item or not item.r or not global[item.r] then
            self.Parked[key] = nil
            if item and not item.r and table.Count(self.Picks) < maxEntries() then
                local m = item.whole and item.max or math.min(n, item.max)
                if m < n then reduced = reduced + 1 end
                self.Picks[key] = m
            else
                dropped = dropped + 1
            end
        end
    end
    if not self.Sending then
        if dropped > 0 then
            UnifiedGambling.Notify(plural(dropped, "picked item", "picked items") .. " can no longer be deposited, your selection was updated", NOTIFY_ERROR, 5)
        elseif reduced > 0 then
            UnifiedGambling.Notify("Fewer of a picked stack can be deposited right now, your selection was updated", NOTIFY_GENERIC, 5)
        end
    end

    self:Refilter(true)
    for key in pairs(self.Slots) do self:RefreshPickTag(key) end
end

function PANEL:Refilter(keepScroll)
    self.Visible = self:VisibleItems()
    self.Grid:SetList(self.Visible, keepScroll)
end

function PANEL:BuildTile(grid, item, w, h)
    local key = item.key
    local slot = grid:Add("bricks_server_unboxingmenu_itemslot_x")
    slot:SetSize(w, h)
    slot:FillPanel(key, item.amount, function()
        if IsValid(self) then self:Toggle(key, false) end
    end)
    if IsValid(slot.Button) then
        slot.Button.DoRightClick = function()
            if IsValid(self) then self:Toggle(key, true) end
        end
        if not item.r and not item.whole and item.max > 1 then slot.Button:SetDoubleClickingEnabled(false) end
    end
    if IsValid(slot.TopBar) then slot.TopBar:SetMouseInputEnabled(false) end

    local reasonTag = item.r and CUI().ReasonTag(item.r) or nil
    if not item.r then
        slot:AddTag(short(item.d), XeninUI.Theme.Primary, UI.Highlight)
    end

    if item.equipped then
        slot:AddIndicator("equipped", COL_EQUIP)
    end

    slot.PaintOver = function(s, sw, sh)
        if reasonTag then
            local r = S(4)
            draw.RoundedBox(r, 0, 0, sw, sh, DIM)
            local tx, ty = S(6), S(4)
            if IsValid(s.TopBar) then tx, ty = s.TopBar:GetPos() end
            local tagFont = Font(13)
            surface.SetFont(tagFont)
            local tw, th = surface.GetTextSize(reasonTag)
            local padX, padY = S(10), S(4)
            draw.RoundedBox(r, tx, ty, tw + padX, th + padY, TAG_REFUSED)
            draw.SimpleText(reasonTag, tagFont, tx + padX / 2 + tw / 2, ty + (th + padY) / 2, UI.TextSecondary, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            return
        end
        if (self.Picks[key] or 0) > 0 then
            surface.SetDrawColor(COL_PICK.r, COL_PICK.g, COL_PICK.b, 255)
            surface.DrawOutlinedRect(0, 0, sw, sh, S(2))
        end
    end

    self.Slots[key] = slot
    self:RefreshPickTag(key)
    return slot
end

function PANEL:RefreshPickTag(key)
    local slot = self.Slots[key]
    if not IsValid(slot) then return end
    local picked = (self.Picks[key] or 0) > 0

    local stack = self.ByKey[key]
    if stack and stack.amount > 1 and istable(slot.Tags) then
        local plain = string.Comma(stack.amount) .. "X"
        for _, tag in ipairs(slot.Tags) do
            if tag.UGStack or tag[1] == plain then
                tag.UGStack = true
                if picked then
                    tag[1] = function() return (self.Picks[key] or 0) .. "/" .. string.Comma(stack.amount) end
                    tag[2], tag[3] = UI.Win, color_white
                else
                    tag[1], tag[2], tag[3] = plain, nil, nil
                end
                return
            end
        end
    end

    if picked then
        if not slot.UGPickTag then
            slot.UGPickTag = function()
                local item = self.ByKey[key]
                if item and item.amount > 1 then
                    return "Picked " .. (self.Picks[key] or 0)
                end
                return "Picked"
            end
            if istable(slot.Tags) then
                table.insert(slot.Tags, 1, { slot.UGPickTag, UI.Win, color_white })
            else
                slot:AddTag(slot.UGPickTag, UI.Win, color_white)
            end
        end
    elseif slot.UGPickTag then
        slot:RemoveTag(slot.UGPickTag)
        slot.UGPickTag = nil
    end
end

function PANEL:Toggle(key, whole)
    if RealTime() < (self.NoPickUntil or 0) then return end
    local item = self.ByKey[key]
    if not item then return end

    if item.r then
        UnifiedGambling.Notify(CUI().ReasonText(item.r), NOTIFY_ERROR, 4)
        return
    end
    if self.Sending then return end

    local maxAmt = item.max
    local cur = self.Picks[key] or 0
    local new
    if cur >= maxAmt then
        new = 0
    elseif whole or item.whole then
        new = maxAmt
    else
        new = cur + 1
    end

    if cur == 0 and new > 0 and table.Count(self.Picks) >= maxEntries() then
        UnifiedGambling.Notify("Up to " .. maxEntries() .. " different items per deposit", NOTIFY_ERROR, 4)
        return
    end

    if new == maxAmt and new > cur and maxAmt < item.amount then
        UnifiedGambling.Notify("The shop can take " .. maxAmt .. " of these right now", NOTIFY_GENERIC, 5)
    elseif cur == 0 and new > 0 and item.c then
        UnifiedGambling.Notify("Paid for the crystal only, the gun counts for 0", NOTIFY_GENERIC, 5)
    elseif cur == 0 and new > 0 and item.l then
        UnifiedGambling.Notify("This item sold cheap recently, so it pays less", NOTIFY_GENERIC, 5)
    end

    self.Picks[key] = new > 0 and new or nil
    self:RefreshPickTag(key)
end

function PANEL:SelectAll()
    if self.Sending or not self.Quotes then return end
    local limit = maxEntries()
    local picked = table.Count(self.Picks)
    local before = picked
    local skipped = 0
    local list = {}
    for _, item in ipairs(self.Visible) do
        if not item.r then
            local cur = self.Picks[item.key]
            if not cur then
                list[#list + 1] = item
            elseif cur < item.max then
                self.Picks[item.key] = item.max
                self:RefreshPickTag(item.key)
            end
        end
    end
    table.sort(list, function(a, b)
        local av, bv = (a.d or 0) * a.max, (b.d or 0) * b.max
        if av ~= bv then return av > bv end
        return a.key < b.key
    end)
    for _, item in ipairs(list) do
        if picked >= limit then
            skipped = skipped + 1
        else
            self.Picks[item.key] = item.max
            picked = picked + 1
            self:RefreshPickTag(item.key)
        end
    end
    if skipped > 0 then
        local added = picked - before
        local text = "You already picked " .. limit .. " different items, that is the most per deposit"
        if before == 0 then
            text = "Picked the " .. limit .. " most valuable items, that is the most per deposit"
        elseif added > 0 then
            text = "Added the " .. plural(added, "most valuable item", "most valuable items") .. ", up to " .. limit .. " different items per deposit"
        end
        UnifiedGambling.Notify(text, NOTIFY_GENERIC, 5)
    end
end

function PANEL:ClearPicks()
    local old = self.Picks
    self.Picks = {}
    self.Parked = {}
    for key in pairs(old) do self:RefreshPickTag(key) end
end

function PANEL:PickedUnits()
    local n = 0
    for _, v in pairs(self.Picks) do n = n + v end
    return n
end

local function ladderUnit(perUnit, before, n)
    if before <= 0 and n <= 1 then return perUnit end
    local cfgs = UnifiedGambling.Credits and UnifiedGambling.Credits.Config
    local decay = cfgs and tonumber(cfgs.PoolDecay) or 0.95
    local sum = 0
    for i = 0, n - 1 do sum = sum + decay ^ (before + i) end
    local v = perUnit * sum / n
    local r = math.floor(v + 0.5)
    if math.abs(v - r) <= math.abs(v) * 1e-12 then return r end
    return math.floor(v)
end

function PANEL:LadderedPicks()
    local keys = {}
    for key in pairs(self.Picks) do keys[#keys + 1] = key end
    table.sort(keys)
    local seen, out = {}, {}
    for _, key in ipairs(keys) do
        local n = self.Picks[key]
        local item = self.ByKey[key]
        if item and item.d then
            local base = item.b or key
            local before = seen[base] or 0
            local per = ladderUnit(item.d, before, n)
            seen[base] = before + n
            out[#out + 1] = { key = key, item = item, n = n, per = per, value = per * n }
        end
    end
    return out
end

function PANEL:PickedTotal()
    local total = 0
    for _, p in ipairs(self:LadderedPicks()) do total = total + p.value end
    return total
end

function PANEL:PickSig()
    local parts = {}
    for key, n in SortedPairs(self.Picks) do
        local item = self.ByKey[key]
        parts[#parts + 1] = key .. ":" .. n .. ":" .. tostring(item and item.d or "")
    end
    return table.concat(parts, "|")
end

function PANEL:ButtonState()
    if not depositsOpen() then return "Deposits closed", false end
    if self.Sending then return "Depositing...", false, "busy" end
    local units = self:PickedUnits()
    if units <= 0 then return "Pick items to deposit", false end
    local text = "Deposit " .. plural(units, "item", "items")
    if RealTime() < lastDepositAt + DEPOSIT_GAP then return text, false end
    return text, true
end

function PANEL:OpenConfirm()
    local _, enabled = self:ButtonState()
    if not enabled then return end
    local picks = {}
    for _, p in ipairs(self:LadderedPicks()) do
        picks[#picks + 1] = { item = p.item, n = p.n, value = p.value }
    end
    if #picks == 0 then return end
    table.sort(picks, function(a, b)
        if a.value ~= b.value then return a.value > b.value end
        return a.item.key < b.item.key
    end)
    local rows = {}
    local shown = #picks > 6 and 5 or #picks
    local more = 0
    for i, p in ipairs(picks) do
        if i <= shown then
            rows[i] = {
                name = p.item.name .. (p.n > 1 and (" x" .. p.n) or ""),
                value = short(p.value),
                col = CUI().RarityColor(p.item.rarityName),
            }
        else
            more = more + p.n
        end
    end
    local units = self:PickedUnits()
    local total = self:PickedTotal()
    local sig = self:PickSig()
    local c = CUI().OpenConfirm(self, {
        title = "Deposit " .. plural(units, "item", "items"),
        rows = rows,
        more = more,
        totalLabel = "You get",
        total = fmt(total),
        note = "These items leave your inventory for good.",
        confirmText = "Deposit for " .. short(total),
        sendingText = "Depositing...",
        errorTitle = "Deposit did not go through",
        icon = "deposit",
        onConfirm = function()
            if not IsValid(self) then return end
            if (self:PickSig() ~= sig or not self:SendDeposit()) and IsValid(self.ConfirmPanel) then
                self.ConfirmPanel:SetError("Prices or your selection changed, check the new total and try again")
            end
        end,
    })
    c.OnClosed = function()
        if not IsValid(self) then return end
        self.NoPickUntil = RealTime() + CLICK_GUARD
        if self.Sending then self.Sending = false end
    end
end

function PANEL:SendDeposit()
    if not depositsOpen() or self.Sending then return false end
    local entries = {}
    local units = 0
    for key, n in pairs(self.Picks) do
        local item = self.ByKey[key]
        if not item or item.r or not item.d or n < 1 or n > MAX_AMOUNT or n > item.amount then return false end
        entries[#entries + 1] = { key = key, n = n }
        units = units + n
    end
    if #entries < 1 or #entries > maxEntries() then return false end
    table.sort(entries, function(a, b) return a.key < b.key end)
    local total = self:PickedTotal()

    net.Start("UnifiedGambling.Credits.Deposit")
    net.WriteUInt(#entries, 8)
    for _, e in ipairs(entries) do
        net.WriteString(e.key)
        net.WriteUInt(e.n, 16)
    end
    net.WriteDouble(total)
    net.SendToServer()

    lastDepositAt = RealTime()
    self.Sending = true
    self.SendingUntil = RealTime() + SEND_TIMEOUT
    self.SentUnits = units
    return true
end

function PANEL:EmptyState()
    if not depositsOpen() then
        local st = state()
        if st.frozen then return "Deposits are closed for your account", CUI().ReasonText("frozen") end
        if GetGlobalBool("UG.Credits.MVPDeposits", false) and not (MVPPlus and MVPPlus:HasPermission(LocalPlayer())) then
            return "Deposits are open to MVP+ right now", "Type !mvpplus to find out more"
        end
        return "Deposits are closed right now", "Check back soon"
    end
    if not self.Quotes then
        if self.QuoteFailed then return "Could not load your prices", "The server did not answer", false, true end
        return "Pricing your inventory", nil, true
    end
    if #self.Visible > 0 then return nil end
    local counts = self.Counts
    if #self.Items == 0 then
        if counts.owned > 0 then
            return "Nothing in your inventory can be deposited right now", "Cases, keys and storage items stay in your inventory"
        end
        return "Nothing in your inventory can be deposited right now", "Your unbox inventory is empty"
    end
    if counts.eligible == 0 and not self.ShowRefused then
        local only, n = nil, 0
        for code in pairs(counts.reasons) do
            only = code
            n = n + 1
        end
        if n == 1 and CUI().GlobalReasons[only] then
            return "Nothing in your inventory can be deposited right now", CUI().ReasonText(only)
        end
        local unwantedOnly = n > 0
        for code in pairs(counts.reasons) do
            if not WANT_REASONS[code] then unwantedOnly = false end
        end
        if unwantedOnly then
            return "Nothing in your inventory can be deposited right now", "The shop only takes guns and items players want"
        end
        return "Nothing in your inventory can be deposited right now", "Turn on Show refused to see why each item was refused"
    end
    return "No matches", "Try another filter or search"
end

function PANEL:Think()
    local now = RealTime()

    if self.Sending and now >= self.SendingUntil then
        self.Sending = false
        self:RequestQuotes()
    end

    local open = depositsOpen()
    if open ~= self.WasOpen then
        self.WasOpen = open
        self.Scroll:SetVisible(open)
        if open and self:IsVisible() then self:RequestQuotes() end
    end

    if self.QuoteDueAt and now >= self.QuoteDueAt then
        self.QuoteDueAt = nil
        if open and self:IsVisible() then self:SendQuoteRequest() end
    end

    if self.QuoteSentAt and not self.Quotes and now > self.QuoteSentAt + QUOTE_TIMEOUT then
        self.QuoteSentAt = nil
        self.QuoteFailed = true
    end

    if self.SearchDueAt and now >= self.SearchDueAt then
        self.SearchDueAt = nil
        if self.PendingSearch ~= self.SearchText then
            self.SearchText = self.PendingSearch or ""
            self:Refilter()
        end
    end

    if self.RebuildAt and now >= self.RebuildAt then
        self:Rebuild()
    end

    local x = S(18) + (self.TotalW or 0) + S(8)
    local fh = self.Footer:GetTall()
    self.TotalHelp:SetPos(math.floor(x), math.floor(fh / 2 + S(11) - self.TotalHelp:GetTall() / 2))

    local hasPicks = next(self.Picks) ~= nil
    self.ClearBtn:SetEnabled(hasPicks and not self.Sending)
    self.SelectAllBtn:SetEnabled(self.Counts.eligible > 0 and not self.Sending)

    local _, _, _, retry = self:EmptyState()
    if self.RetryBtn:IsVisible() ~= (retry == true) then self.RetryBtn:SetVisible(retry == true) end
    if retry then
        local cx, cy = self:StateCentre()
        self.RetryBtn:SetPos(math.floor(cx - self.RetryBtn:GetWide() / 2), math.floor(cy + S(52)))
    end
end

function PANEL:StateCentre()
    local top = self.Header:GetY() + self.Header:GetTall()
    local bottom = self.Footer:GetY()
    return self:GetWide() / 2, math.floor((top + bottom) / 2)
end

function PANEL:OnSwitchedTo()
    self:RequestQuotes()
end

function PANEL:OnSwitchedFrom()
    if IsValid(self.ConfirmPanel) and not self.Sending then self.ConfirmPanel:Remove() end
end

function PANEL:OnCurrencyChanged(mode)
    if mode ~= "credits" then
        self:ClearPicks()
        if IsValid(self.ConfirmPanel) and not self.Sending then self.ConfirmPanel:Remove() end
        return
    end
    if self:IsVisible() then self:RequestQuotes() end
end

function PANEL:Paint(w, h)
    XeninUI:DrawRoundedBox(S(6), 0, 0, w, h, XeninUI.Theme.Background)

    local title, sub, loading = self:EmptyState()
    if not title then return end
    local cx, cy = self:StateCentre()
    CUI().DrawState(cx, cy, title, sub, loading)
end

function PANEL:OnRemove()
    hook.Remove("UnifiedGambling.Credits.QuotesReceived", self)
    hook.Remove("UnifiedGambling.Credits.ResultReceived", self)
    hook.Remove("BRS.Hooks.FillUnboxingInventory", self)
    hook.Remove("UnifiedGambling.CreditsChanged", self)
end

vgui.Register("UnifiedGambling.Credits.DepositPage", PANEL, "XeninUI.Panel")

