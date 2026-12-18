-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/vgui/bricks_server_unboxingmenu_exchange_x.lua
BRICKS_SERVER.UNBOXING.Exchange = BRICKS_SERVER.UNBOXING.Exchange or {}
local E = BRICKS_SERVER.UNBOXING.Exchange

local PANEL = {}
local PanelMeta = FindMetaTable("Panel")

local BUY, SELL = 0, 1
local OPEN, PLACE, CANCEL, COLLECT, CLOSE = 0, 1, 2, 3, 4

local text1, text2, text3 = Color(220, 220, 220), Color(150, 150, 150), Color(105, 105, 105)
local accent = Color(158, 53, 210)
local hoverTint = Color(255, 255, 255, 9)
local scrapIcon = Material("xenin/gear.png", "noclamp smooth")
local scrapConfig = {Name = "Scrap", Model = "models/props_c17/oildrum001.mdl"}
local stateNames = {funding = "Saving", active = "Open", cancelling = "Cancelling", filled = "Filled", cancelled = "Cancelled", failed = "Not placed"}
local openStates = {funding = true, active = true, cancelling = true}
local steps = {{1e12, "T"}, {1e9, "B"}, {1e6, "M"}, {1e3, "K"}}

local latest, active = nil, nil
local catalogue, catalogueRev, catalogueSerial = {}, 0, 0
local describe = {}

local unitW, unitH, unitValue = 0, 0, 1
local function U()
    local w, h = ScrW(), ScrH()
    if w ~= unitW or h ~= unitH then
        unitW, unitH = w, h
        local fw = math.min(w, math.max(math.floor(w * 0.75), 1120))
        local fh = math.min(h, math.max(math.floor(h * 0.8), 720))
        unitValue = math.min(fw / 1440, fh / 864)
    end
    return unitValue
end

local function S(n)
    return math.max(1, math.Round(n * U()))
end

local function jf(n)
    return "JobCreator:" .. math.Clamp(math.Round(n * math.max(U(), 0.85)), 6, 100)
end

local widths, widthCount = {}, 0
local function textWide(text, font)
    local key = font .. "\1" .. text
    local w = widths[key]
    if w then return w end
    if widthCount > 4000 then widths, widthCount = {}, 0 end
    surface.SetFont(font)
    w = surface.GetTextSize(text)
    widths[key] = w
    widthCount = widthCount + 1
    return w
end

local talls = {}
local function fontTall(font)
    local t = talls[font]
    if t then return t end
    surface.SetFont(font)
    local _, h = surface.GetTextSize("Ag")
    talls[font] = h
    return h
end

local fits, fitCount = {}, 0
local function fit(text, font, width)
    text = tostring(text or "")
    width = math.floor(width)
    if textWide(text, font) <= width then return text end
    local key = font .. "\1" .. width .. "\1" .. text
    local out = fits[key]
    if out then return out end
    local chars = {}
    if not pcall(function() for _, code in utf8.codes(text) do chars[#chars + 1] = utf8.char(code) end end) then
        chars = {}
        for i = 1, #text do chars[i] = string.sub(text, i, i) end
    end
    local lo, hi = 0, #chars
    while lo < hi do
        local mid = math.ceil((lo + hi) / 2)
        if textWide(table.concat(chars, "", 1, mid) .. "...", font) <= width then lo = mid else hi = mid - 1 end
    end
    out = table.concat(chars, "", 1, lo) .. "..."
    if fitCount > 2000 then fits, fitCount = {}, 0 end
    fits[key] = out
    fitCount = fitCount + 1
    return out
end

local function trim(value)
    if string.find(value, ".", 1, true) then
        value = string.gsub(value, "0+$", "")
        value = string.gsub(value, "%.$", "")
    end
    return value
end

local function compact(n)
    for _, step in ipairs(steps) do
        if n >= step[1] then
            local v = n / step[1]
            return "$" .. trim(string.format(v >= 100 and "%.0f" or v >= 10 and "%.1f" or "%.2f", v)) .. step[2]
        end
    end
    return E.Money(n)
end

local function money(n, font, width)
    local full = E.Money(n)
    if not width or textWide(full, font) <= width then return full end
    return compact(n)
end

local function ago(seconds)
    seconds = math.max(0, seconds or 0)
    if seconds < 60 then return "Just now" end
    if seconds < 3600 then return math.floor(seconds / 60) .. "m ago" end
    if seconds < 86400 then return math.floor(seconds / 3600) .. "h ago" end
    return math.floor(seconds / 86400) .. "d ago"
end

local function whole(text, maximum)
    local n = BRICKS_SERVER.Func.ParseMoney(text)
    if n and n == math.floor(n) and n >= 1 and n <= maximum then return n end
end

local function tidyOnBlur(field)
    local te = field.textentry
    local base = te.OnLoseFocus
    te.OnLoseFocus = function(s)
        if base then base(s) end
        local n = whole(s:GetText(), 1e18)
        if not n then return end
        local text = E.Comma(n)
        if s:GetText() ~= text then field:SetText(text) end
    end
end

local function rarityInfo(rarity)
    return rarity and BRICKS_SERVER.Func.GetRarityInfo(rarity) or nil
end

local function nameColor(d)
    if d and d.info then return BRICKS_SERVER.Func.GetRarityColor(d.info) or text1 end
    return text1
end

local function describeKey(key)
    local d = describe[key]
    if d ~= nil then return d or nil end
    d = isstring(key) and E.Describe and E.Describe(key) or nil
    if d then
        d.lower = string.lower(d.name)
        d.info = rarityInfo(d.rarity)
    end
    describe[key] = d or false
    return d
end

local function request(action, write)
    net.Start("BRS.Unboxing.Exchange.Request")
    net.WriteUInt(action, 3)
    if write then write() end
    net.SendToServer()
end

local function nonce()
    return string.format("%08x%08x", math.random(0, 2147483647), (tonumber(util.CRC(tostring(SysTime()) .. ":" .. tostring(math.random()))) or 0) % 2147483647)
end

net.Receive("BRS.Unboxing.Exchange.State", function()
    local length = net.ReadUInt(16)
    local raw = util.Decompress(net.ReadData(length) or "", 1048576)
    local state = raw and util.JSONToTable(raw)
    if not istable(state) then return end
    if istable(state.catalogue) then
        catalogue, catalogueRev, describe = state.catalogue, tonumber(state.rev) or 0, {}
        catalogueSerial = catalogueSerial + 1
    end
    latest = state
    if IsValid(active) then active:Receive(state) end
end)

local function pill(parent, label, click)
    local b = vgui.Create("DButton", parent)
    b:SetText("")
    b.Label = label
    b.Font = jf(15)
    b.DoClick = function(s)
        if s:IsEnabled() and click then click(s) end
    end
    b.Paint = function(s, w, h)
        local on = s.Active
        draw.RoundedBox(6, 0, 0, w, h, on and (s.Fill or accent) or (s.Idle or XeninUI.Theme.Navbar))
        if not on and s:IsEnabled() and s:IsHovered() then draw.RoundedBox(6, 0, 0, w, h, hoverTint) end
        local color = on and color_white or not s:IsEnabled() and text3 or (s.Count or s:IsHovered()) and text1 or text2
        if s.Count then
            local lw, gap = textWide(s.Label, s.Font), S(6)
            local x = math.floor((w - lw - gap - textWide(s.Count, s.Font)) / 2)
            draw.SimpleText(s.Label, s.Font, x, h / 2, color, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(s.Count, s.Font, x + lw + gap, h / 2, on and color_white or XeninUI.Theme.Green, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        else
            draw.SimpleText(s.Label, s.Font, w / 2, h / 2, color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
    return b
end

local function action(parent, color, font)
    local b = vgui.Create("XeninUI.ButtonV2", parent)
    b:SetRoundness(6)
    b:SetSolidColor(color)
    b:SetTextColor(color_white)
    b:SetFont(font or jf(16))
    local entered = b.OnCursorEntered
    b.OnCursorEntered = function(s)
        if s:IsEnabled() then entered(s) end
    end
    return b
end

local function arm(b, label, color, enabled)
    b:SetText(label)
    enabled = enabled == true
    if b.ArmedColor == color and b.ArmedEnabled == enabled then return end
    b.ArmedColor, b.ArmedEnabled = color, enabled
    b:SetEnabled(enabled)
    b:SetSolidColor(enabled and color or XeninUI.Theme.Primary)
    b:SetTextColor(enabled and color_white or text3)
    if not enabled and b.OnCursorExited then b:OnCursorExited() end
    b.ButtonAlpha = 255
end

local function entry(parent, placeholder)
    local e = vgui.Create("XeninUI.TextEntry", parent)
    e:SetBackgroundColor(XeninUI.Theme.Background)
    e:SetTextColor(text1)
    e:SetPlaceholderColor(text3)
    e:SetPlaceholder(placeholder or "")
    e:SetFont(jf(17))
    e:SetUpdateOnType(true)
    e.textentry:DockMargin(S(10), 0, S(10), 0)
    return e
end

local function scrapDisplay(display)
    if not IsValid(display) then return end
    display:Clear()
    display.lazyArgs = nil
    display.Paint = function(_, w, h)
        local size = math.floor(math.min(w, h) * 0.46)
        surface.SetDrawColor(text1)
        surface.SetMaterial(scrapIcon)
        surface.DrawTexturedRect(math.floor((w - size) / 2), math.floor((h - size) / 2), size, size)
    end
end

local function fillSlot(slot, key, click, amount)
    local d = describeKey(key)
    slot:SetInstanceDataOverride({})
    if d and d.kind == "scrap" then
        slot:FillPanel({"scrap", scrapConfig}, amount or 1, click)
        scrapDisplay(slot.ItemDisplay)
    else
        slot:FillPanel(key, amount or 1, click)
    end
    slot.ExchangeKey = key
end

local function fillWell(well, key)
    if well.Key == key then return end
    well.Key = key
    well:Clear()
    local d = describeKey(key)
    well.Scrap = d and d.kind == "scrap" or false
    if well.Scrap or not key then return end
    local cfg, _, cType = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(key)
    if not cfg then return end
    local display = vgui.Create("bricks_server_unboxing_itemdisplay_x", well)
    display:Dock(FILL)
    display:DockMargin(well.Inset or 0, well.Inset or 0, well.Inset or 0, well.Inset or 0)
    display:SetMouseInputEnabled(false)
    display:SetLazy(true)
    display:SetItemData(cType or "ITEM", cfg)
end

local function iconWell(parent, key, inset)
    local well = vgui.Create("Panel", parent)
    well:SetMouseInputEnabled(false)
    well.Inset = inset
    well.Paint = function(s, w, h)
        draw.RoundedBox(6, 0, 0, w, h, XeninUI.Theme.Background)
        if s.Scrap then
            local size = math.floor(math.min(w, h) * 0.56)
            surface.SetDrawColor(text1)
            surface.SetMaterial(scrapIcon)
            surface.DrawTexturedRect(math.floor((w - size) / 2), math.floor((h - size) / 2), size, size)
        end
    end
    if key then fillWell(well, key) end
    return well
end

function PANEL:Init()
    self.View = "markets"
    self.Query = ""
    self.Page = 1
    self.PerPage = 0
    self.Side = BUY
    self.List = {}
    self.Cells = {}
    self.Cancelling = {}
    self.CatalogueSerial = -1
    self.LadderLayout = {}
end

function PANEL:SetVisible(visible)
    PanelMeta.SetVisible(self, visible)
    if not self.Filled then return end
    if visible then self:Watch() else self:Unwatch() end
end

function PANEL:Watch()
    if self.Watching then return end
    self.Watching = true
    self.ThinkAt = nil
    active = self
    self:SendOpen()
end

function PANEL:Unwatch()
    if not self.Watching then return end
    self.Watching = false
    if IsValid(active) and active ~= self then return end
    active = nil
    request(CLOSE)
end

function PANEL:SendOpen()
    if not self.Watching then return end
    local market = self.Market or ""
    request(OPEN, function()
        net.WriteString(market)
        net.WriteUInt(catalogueRev, 32)
    end)
end

function PANEL:OnRemove()
    self:Unwatch()
end

function PANEL:FillPanel()
    if self.Filled then return end
    self.Filled = true
    self.FontLabel = jf(12)
    self.FontSmall = jf(13)
    self.FontBody = jf(15)
    self.FontValue = jf(16)
    self.FontTitle = jf(20)
    self.FontBig = jf(26)

    self:DockPadding(S(12), S(12), S(12), S(12))

    self.Top = vgui.Create("Panel", self)
    self.Top:Dock(TOP)
    self.Top:SetTall(S(40))
    self.Top:DockMargin(0, 0, 0, S(12))
    self.Top.PerformLayout = function(_, w, h) self:LayoutTop(w, h) end
    self.Top.Paint = function(_, w, h) self:PaintTop(w, h) end

    self.Tabs = {}
    for _, row in ipairs({{"markets", "Markets"}, {"orders", "My orders"}, {"collect", "Collect"}}) do
        local view = row[1]
        local tab = pill(self.Top, row[2], function() self:SetView(view) end)
        tab.View = view
        self.Tabs[#self.Tabs + 1] = tab
    end

    self.Search = entry(self.Top, "Search")
    self.Search:SetBackgroundColor(XeninUI.Theme.Navbar)
    self.Search:SetFont(jf(16))
    self.Search.OnValueChange = function(_, value) self:SetQuery(value) end

    self.CategoryButton = pill(self.Top, "All items", function(s)
        local x, y = s:LocalToScreen(0, s:GetTall() + S(4))
        local dropdown = XeninUI:DropdownPopup(x, y)
        dropdown:AddChoice("All items", function() if IsValid(self) then self:SetCategory(nil) end end, color_white, accent)
        for _, category in ipairs(E.Categories or {}) do
            dropdown:AddChoice(category, function() if IsValid(self) then self:SetCategory(category) end end, color_white, accent)
        end
    end)

    self.Body = vgui.Create("Panel", self)
    self.Body:Dock(FILL)

    self.Loading = vgui.Create("Panel", self.Body)
    self.Loading:Dock(FILL)
    self.Loading.Paint = function(_, w, h)
        draw.RoundedBox(6, 0, 0, w, h, XeninUI.Theme.Navbar)
        draw.SimpleText(self.LoadingText or E.Messages and E.Messages.loading or "", self.FontValue, w / 2, h / 2, text2, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    self:BuildMarkets()
    self:BuildOrders()
    self:BuildCollect()
    self:SetView(self.View)
    self:Watch()
    if latest then self:Receive(latest, true) self:Apply() else self:ShowLoading(true) end
end

function PANEL:PerformLayout(w, h)
    if IsValid(self.Ticket) then
        self.Ticket:SetWide(math.min(math.floor((w - S(24)) * 0.38), S(470)))
    end
end

function PANEL:LayoutTop(w, h)
    local x = 0
    for _, tab in ipairs(self.Tabs) do
        local tw = textWide(tab.Label, tab.Font) + (tab.Count and S(6) + textWide(tab.Count, tab.Font) or 0) + S(36)
        tab:SetPos(x, 0)
        tab:SetSize(tw, h)
        x = x + tw + S(6)
    end
    self.TopRight = x + S(6)
    local categoryW = S(150)
    self.CategoryButton:SetPos(w - categoryW, 0)
    self.CategoryButton:SetSize(categoryW, h)
    local searchX = x + S(6)
    self.Search:SetPos(searchX, 0)
    self.Search:SetSize(math.max(S(80), w - categoryW - S(8) - searchX), h)
end

function PANEL:PaintTop(w, h)
    if self.View == "markets" then return end
    local text, color = self:CurrentMessage()
    if not text then
        local s = self.State
        if s and s.pending and s.pending.state == "review" then text, color = E.Messages.review, XeninUI.Theme.Red end
    end
    if text then
        local width = w - (self.TopRight or 0) - S(4)
        local font = textWide(text, self.FontBody) <= width and self.FontBody or self.FontSmall
        draw.SimpleText(fit(text, font, width), font, w - S(4), h / 2, color, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
end

function PANEL:CurrentMessage()
    local m = self.Message
    if m and RealTime() - m.at < 6 then
        return m.text, m.ok and XeninUI.Theme.Green or XeninUI.Theme.Red
    end
end

function PANEL:SetView(view)
    self.View = view
    for _, tab in ipairs(self.Tabs) do tab.Active = tab.View == view end
    local markets = view == "markets"
    self.Search:SetVisible(markets)
    self.CategoryButton:SetVisible(markets)
    self:ShowLoading(self.LoadingShown)
end

function PANEL:ShowLoading(show)
    self.LoadingShown = show == true
    self.Loading:SetVisible(self.LoadingShown)
    self.Markets:SetVisible(not self.LoadingShown and self.View == "markets")
    self.Orders:SetVisible(not self.LoadingShown and self.View == "orders")
    self.Collect:SetVisible(not self.LoadingShown and self.View == "collect")
end

function PANEL:SetQuery(value)
    local query = string.Trim(string.lower(tostring(value or "")))
    if query == self.Query then return end
    self.Query = query
    self:Refilter(true)
end

function PANEL:SetCategory(category)
    self.Category = category
    self.CategoryButton.Label = category or "All items"
    self:Refilter(true)
end

function PANEL:Refilter(reset)
    local markets = self.State and self.State.markets or {}
    local query, category = self.Query, self.Category
    local live, rest = {}, {}
    for _, key in ipairs(catalogue) do
        local d = describeKey(key)
        if d and (not category or d.category == category) and (query == "" or string.find(d.lower, query, 1, true)) then
            local m = markets[key]
            if m and (m.ask or m.bid) then live[#live + 1] = key else rest[#rest + 1] = key end
        end
    end
    for _, key in ipairs(rest) do live[#live + 1] = key end
    self.List = live
    if reset then self.Page = 1 end
    self:FillGrid()
end

function PANEL:BuildMarkets()
    self.Markets = vgui.Create("Panel", self.Body)
    self.Markets:Dock(FILL)

    self.Ticket = vgui.Create("Panel", self.Markets)
    self.Ticket:Dock(RIGHT)
    self.Ticket:DockMargin(S(12), 0, 0, 0)
    self.Ticket.Paint = function(_, w, h) self:PaintTicket(w, h) end
    self.Ticket.PerformLayout = function(_, w, h) self:LayoutTicket(w, h) end

    self.Browser = vgui.Create("Panel", self.Markets)
    self.Browser:Dock(FILL)
    self.Browser.Paint = function(_, w, h) self:PaintBrowser(w, h) end
    self.Browser.PerformLayout = function(_, w, h) self:LayoutBrowser(w, h) end
    self.Browser.OnMouseWheeled = function(_, delta)
        self:Flip(delta > 0 and -1 or 1)
        return true
    end

    self.Prev = pill(self.Browser, "Prev", function() self:Flip(-1) end)
    self.Prev.Idle = XeninUI.Theme.Primary
    self.Next = pill(self.Browser, "Next", function() self:Flip(1) end)
    self.Next.Idle = XeninUI.Theme.Primary

    self.Card = iconWell(self.Ticket, nil, S(8))

    self.Ladder = vgui.Create("Panel", self.Ticket)
    self.Ladder.Paint = function(_, w, h) self:PaintLadder(w, h) end
    self.Ladder.OnMousePressed = function(s, code)
        if code ~= MOUSE_LEFT then return end
        self:PickLevel(s:LocalCursorPos())
    end
    self.Ladder:SetCursor("hand")

    self.BuyTab = pill(self.Ticket, "Buy", function() self:SetSide(BUY) end)
    self.SellTab = pill(self.Ticket, "Sell", function() self:SetSide(SELL) end)
    self.BuyTab.Idle, self.SellTab.Idle = XeninUI.Theme.Background, XeninUI.Theme.Background
    self.BuyTab.Fill, self.SellTab.Fill = XeninUI.Theme.Green, XeninUI.Theme.Red
    self.BuyTab.Font, self.SellTab.Font = jf(16), jf(16)

    self.Qty = entry(self.Ticket)
    self.Qty:SetNumeric(true)
    self.Qty:SetText("1")
    self.Qty.OnValueChange = function() self:UpdateQuote() end
    tidyOnBlur(self.Qty)

    self.Max = vgui.Create("DButton", self.Qty)
    self.Max:Dock(RIGHT)
    self.Max:SetText("")
    self.Max.Paint = function(s, w, h)
        draw.SimpleText("Max", self.FontSmall, w / 2, h / 2, s:IsHovered() and text1 or text2, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.Max.DoClick = function() self:FillMax() end

    self.Price = entry(self.Ticket)
    self.Price:SetNumeric(true)
    self.Price.textentry:DockMargin(S(26), 0, S(10), 0)
    self.Price.Paint = function(s, w, h)
        draw.RoundedBox(6, 0, 0, w, h, XeninUI.Theme.Background)
        draw.SimpleText("$", self.FontValue, S(12), h / 2, text3, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    self.Price.OnValueChange = function(_, value)
        if value ~= self.AutoPriceText then self.PriceAuto = false end
        self:UpdateQuote()
    end
    tidyOnBlur(self.Price)

    self.Confirm = action(self.Ticket, XeninUI.Theme.Green, jf(17))
    self.Confirm.DoClick = function(s)
        if s:IsEnabled() then self:Place() end
    end
    self:SetSide(BUY)
end

function PANEL:LayoutBrowser(w, h)
    local pad, gap = S(14), S(10)
    local pagerH = S(32)
    local innerW = w - pad * 2
    local cols = math.max(2, math.floor((innerW + gap) / (S(134) + gap)))
    local cellW = math.floor((innerW - gap * (cols - 1)) / cols)
    local footH = S(48)
    local availH = h - pad * 2 - pagerH - gap
    local rows = math.max(1, math.floor((availH + gap) / (cellW + footH + gap)))
    local cellH = math.min(math.floor((availH - gap * (rows - 1)) / rows), math.floor(cellW * 1.3) + footH)
    local slotH = cellH - footH
    self.GridPad, self.GridGap, self.CellW, self.CellH, self.SlotH, self.Cols = pad, gap, cellW, cellH, slotH, cols
    local per = cols * rows
    local rowsW = cols * cellW + (cols - 1) * gap
    self.GridX = pad + math.floor((innerW - rowsW) / 2)
    local pagerY = h - pad - pagerH
    self.PagerY, self.PagerH = pagerY, pagerH
    local navW = S(72)
    self.Prev:SetPos(pad, pagerY)
    self.Prev:SetSize(navW, pagerH)
    self.Next:SetPos(w - pad - navW, pagerY)
    self.Next:SetSize(navW, pagerH)
    if per ~= self.PerPage then
        self.PerPage = per
        self:FillGrid()
    else
        self:PlaceCells()
    end
end

function PANEL:CreateCell()
    local cell = vgui.Create("Panel", self.Browser)
    cell.Paint = function(s, w, h) self:PaintCell(s, w, h) end
    cell.OnMousePressed = function(s, code)
        if code == MOUSE_LEFT and s.Key then self:Select(s.Key) end
    end
    cell.OnMouseWheeled = function(_, delta)
        self:Flip(delta > 0 and -1 or 1)
        return true
    end
    cell.Slot = vgui.Create("bricks_server_unboxingmenu_itemslot_x", cell)
    cell.Slot.LazyDisplay = true
    return cell
end

function PANEL:PlaceCells()
    if not self.CellW then return end
    for i, cell in ipairs(self.Cells) do
        if IsValid(cell) then
            local col, row = (i - 1) % self.Cols, math.floor((i - 1) / self.Cols)
            cell:SetPos(self.GridX + col * (self.CellW + self.GridGap), self.GridPad + row * (self.CellH + self.GridGap))
            cell:SetSize(self.CellW, self.CellH)
            cell.Slot:SetPos(0, 0)
            cell.Slot:SetSize(self.CellW, self.SlotH)
        end
    end
end

function PANEL:FillGrid()
    if not self.Filled or self.PerPage < 1 then return end
    local per = self.PerPage
    local pages = math.max(1, math.ceil(#self.List / per))
    self.Page = math.Clamp(self.Page, 1, pages)
    self.Pages = pages
    local first = (self.Page - 1) * per
    for i = 1, math.max(per, #self.Cells) do
        local key = i <= per and self.List[first + i] or nil
        local cell = self.Cells[i]
        if i > per then
            if IsValid(cell) then cell:Remove() end
            self.Cells[i] = nil
        elseif key then
            if not IsValid(cell) then
                cell = self:CreateCell()
                self.Cells[i] = cell
            end
            cell:SetVisible(true)
            if cell.Key ~= key then
                cell.Key = key
                cell.Slot:SetSize(self.CellW, self.SlotH)
                fillSlot(cell.Slot, key, function() self:Select(key) end)
            end
            cell.Selected = key == self.Market
        elseif IsValid(cell) then
            cell:SetVisible(false)
        end
    end
    self:PlaceCells()
    self:UpdateCells()
    local paged = pages > 1
    self.Prev:SetVisible(paged)
    self.Next:SetVisible(paged)
    self.Prev:SetEnabled(self.Page > 1)
    self.Next:SetEnabled(self.Page < pages)
    self.PageText = paged and (self.Page .. " / " .. pages) or nil
end

function PANEL:Flip(delta)
    local pages = self.Pages or 1
    local page = math.Clamp(self.Page + delta, 1, pages)
    if page == self.Page then return end
    self.Page = page
    self:FillGrid()
end

function PANEL:UpdateCells()
    local markets = self.State and self.State.markets or {}
    local valueW = (self.CellW or 100) - S(16) - textWide("For sale", self.FontSmall) - S(8)
    for _, cell in ipairs(self.Cells) do
        if IsValid(cell) and cell.Key then
            local m = markets[cell.Key]
            cell.AskText = m and m.ask and money(m.ask, self.FontSmall, valueW) or nil
            cell.BidText = m and m.bid and money(m.bid, self.FontSmall, valueW) or nil
        end
    end
end

function PANEL:PaintBrowser(w, h)
    draw.RoundedBox(6, 0, 0, w, h, XeninUI.Theme.Navbar)
    if #self.List == 0 and #catalogue > 0 then
        draw.SimpleText("No items found", self.FontValue, w / 2, (h - (self.PagerH or 0)) / 2, text2, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    if self.PageText then
        draw.SimpleText(self.PageText, self.FontSmall, w / 2, self.PagerY + self.PagerH / 2, text2, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

function PANEL:PaintCell(cell, w, h)
    draw.RoundedBox(4, 0, 0, w, h, XeninUI.Theme.Primary)
    if cell.Selected then draw.RoundedBox(4, 0, 0, w, h, hoverTint) end
    local y, pad = self.SlotH, S(8)
    local footH = h - y
    if cell.AskText or cell.BidText then
        local rowH = footH / 2 - S(2)
        local y1, y2 = y + S(2) + rowH / 2, y + S(2) + rowH * 1.5
        local label = cell.Selected and text1 or text2
        draw.SimpleText("For sale", self.FontSmall, pad, y1, label, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(cell.AskText or "None", self.FontSmall, w - pad, y1, cell.AskText and XeninUI.Theme.Red or text3, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        draw.SimpleText("Wanted", self.FontSmall, pad, y2, label, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(cell.BidText or "None", self.FontSmall, w - pad, y2, cell.BidText and XeninUI.Theme.Green or text3, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    else
        draw.SimpleText("No orders", self.FontSmall, w / 2, y + footH / 2, text3, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

function PANEL:Select(key)
    if not describeKey(key) then return end
    if key ~= self.Market then
        self.Market = key
        self.PriceAuto = true
        self.Qty:SetText("1")
        fillWell(self.Card, key)
        for _, cell in ipairs(self.Cells) do
            if IsValid(cell) then cell.Selected = cell.Key ~= nil and cell.Key == key end
        end
        self:SendOpen()
    end
    self:UpdateTicket()
end

function PANEL:SetSide(side)
    self.Side = side
    self.BuyTab.Active = side == BUY
    self.SellTab.Active = side == SELL
    self.PriceAuto = true
    self:UpdateTicket()
end

function PANEL:Watched()
    local s = self.State
    return s and self.Market and s.market == self.Market and s or nil
end

function PANEL:SuggestedPrice()
    local s = self.State
    local m = s and s.markets and self.Market and s.markets[self.Market]
    local depth = self:Watched() and s.depth
    local ask = depth and depth.asks and depth.asks[1] and depth.asks[1].price or m and m.ask
    local bid = depth and depth.bids and depth.bids[1] and depth.bids[1].price or m and m.bid
    if self.Side == BUY then return ask or bid or m and m.last end
    return bid or ask or m and m.last
end

function PANEL:UpdateTicket()
    if not self.Filled then return end
    local s, key = self.State, self.Market
    local d = key and describeKey(key)
    local m = s and s.markets and key and s.markets[key]
    local watched = self:Watched()
    local depth = watched and watched.depth or {}
    local colW = self.TL and self.TL.colW - S(8) or 120
    self.HeadName = fit(d and d.name or "", self.FontTitle, self.TL and self.TL.hw or 200)
    self.HeadAsk = m and m.ask and money(m.ask, self.FontTitle, colW) or nil
    self.HeadBid = m and m.bid and money(m.bid, self.FontTitle, colW) or nil
    self.HeadAskUnits = m and m.asks and (E.Comma(m.asks) .. " for sale") or nil
    self.HeadBidUnits = m and m.bids and (E.Comma(m.bids) .. " wanted") or nil
    local now = s and s.time and (s.time + (RealTime() - (self.ReceivedAt or RealTime()))) or os.time()
    self.HeadLast = m and m.last and (E.Money(m.last) .. "  " .. ago(now - (m.lastTime or now))) or nil
    local levelW = self.Ladder and math.floor((self.Ladder:GetWide() - S(10)) / 2) - S(20) or 100
    self.Asks, self.Bids = {}, {}
    for _, level in ipairs(depth.asks or {}) do
        self.Asks[#self.Asks + 1] = {price = level.price, quantity = level.quantity, priceText = money(level.price, self.FontBody, levelW * 0.62), qtyText = E.Comma(level.quantity)}
    end
    for _, level in ipairs(depth.bids or {}) do
        self.Bids[#self.Bids + 1] = {price = level.price, quantity = level.quantity, priceText = money(level.price, self.FontBody, levelW * 0.62), qtyText = E.Comma(level.quantity)}
    end
    if self.PriceAuto then
        local suggested = self:SuggestedPrice()
        local textValue = suggested and E.Comma(suggested) or ""
        self.AutoPriceText = textValue
        if self.Price:GetText() ~= textValue then self.Price:SetText(textValue) end
    end
    self:UpdateQuote()
end

function PANEL:Reason(q, d)
    local s = self.State
    local M = E.Messages
    if not s or not s.ready then return M.loading, true end
    if not d then return M.asset end
    if s.pending then return s.pending.state == "review" and M.review or M.pending end
    if s.enabled == false then return M.paused end
    local limits = s.limits or {}
    if (s.open or 0) >= (limits.orders or 20) then return M.orders end
    local qtyText, priceText = self.Qty:GetText(), self.Price:GetText()
    if qtyText == "" then return nil, true end
    if priceText == "" then return M.price end
    if not q.quantity then return M.quantity end
    if not q.price then return M.price end
    if q.total > (limits.value or 1e12) then return M.value end
    if not self:Watched() then return nil, true end
    if self.Side == SELL then
        if s.blocked then return M[s.blocked] or M.custom end
        if (s.holding or 0) < q.quantity then return d.kind == "scrap" and M.scrap or M.items end
    elseif (s.cash or 0) < q.total then
        return M.cash
    end
    for _, order in ipairs(s.orders or {}) do
        if order.asset == self.Market and (order.state == "funding" or order.state == "active") and order.side ~= self.Side then
            if self.Side == BUY and order.price <= q.price then return M.selfsell end
            if self.Side == SELL and order.price >= q.price then return M.selfbuy end
        end
    end
end

function PANEL:UpdateQuote()
    if not self.Filled then return end
    local s, key = self.State, self.Market
    local d = key and describeKey(key)
    local limits = s and s.limits or {}
    local q = {}
    q.quantity = whole(self.Qty:GetText(), d and d.limit or limits.quantity or 1e6)
    q.price = whole(self.Price:GetText(), limits.price or 1e12)
    q.total = q.quantity and q.price and q.quantity * q.price or nil
    local watched = self:Watched()
    if watched and q.total then
        local levels = self.Side == BUY and watched.depth and watched.depth.asks or watched.depth and watched.depth.bids or {}
        local left, filled, value = q.quantity, 0, 0
        for _, level in ipairs(levels) do
            if left <= 0 then break end
            if self.Side == BUY and level.price > q.price or self.Side == SELL and level.price < q.price then break end
            local take = math.min(left, level.quantity)
            filled, value, left = filled + take, value + take * level.price, left - take
        end
        q.filled, q.value = filled, value
    end
    local reason, silent = self:Reason(q, d)
    q.reason, q.valid = reason, reason == nil and not silent and q.total ~= nil
    self.Quote = q
    local summaryW = self.TL and self.TL.valueW or 200
    self.SumFills = q.filled and (q.filled > 0 and (E.Comma(q.filled) .. " for " .. money(q.value, self.FontBody, summaryW * 0.6)) or "None") or nil
    local rest = q.filled and q.quantity - q.filled
    if rest and rest > 0 then
        local head = E.Comma(rest) .. " at "
        self.SumOpen = head .. money(q.price, self.FontBody, summaryW - textWide(head, self.FontBody))
    else
        self.SumOpen = rest and "None" or nil
    end
    if self.Side == BUY then
        self.SumHaveLabel, self.SumHave = "Cash", s and s.cash and money(s.cash, self.FontBody, summaryW) or nil
    else
        self.SumHaveLabel, self.SumHave = "You hold", watched and E.Comma(watched.holding or 0) or nil
    end
    self:ArmConfirm()
end

function PANEL:ArmConfirm()
    local q = self.Quote or {}
    local buy = self.Side == BUY
    local color = buy and XeninUI.Theme.Green or XeninUI.Theme.Red
    local s = self.State
    local verb = buy and "Buy" or "Sell"
    if self.Busy or s and s.pending and s.pending.direction == "deposit" and s.pending.state ~= "review" then
        arm(self.Confirm, "Saving", color, false)
        return
    end
    local label = verb
    if q.quantity and q.total then
        local width = (self.Confirm:GetWide() > 0 and self.Confirm:GetWide() or 300) - S(24)
        label = verb .. " " .. E.Comma(q.quantity) .. " for " .. E.Money(q.total)
        if textWide(label, self.Confirm:GetFont()) > width then label = verb .. " " .. E.Comma(q.quantity) .. " for " .. compact(q.total) end
    end
    arm(self.Confirm, label, color, q.valid)
end

function PANEL:FillMax()
    local s, d = self:Watched(), self.Market and describeKey(self.Market)
    if not s or not d then return end
    local amount
    if self.Side == SELL then
        amount = math.min(s.holding or 0, d.limit or 1e6)
    else
        local price = whole(self.Price:GetText(), 1e12)
        if not price then return end
        amount = math.min(math.floor((s.cash or 0) / price), d.limit or 1e6, math.floor(((s.limits or {}).value or 1e12) / price))
    end
    if amount >= 1 then
        self.Qty:SetText(E.Comma(amount))
        self:UpdateQuote()
    end
end

function PANEL:PickLevel(x, y)
    local L = self.LadderLayout
    if not L.rows or y < L.top then return end
    local index = math.floor((y - L.top) / L.rowH) + 1
    if index < 1 or index > L.rows then return end
    local left = x < L.colW
    local level = (left and self.Asks or self.Bids)[index]
    if not level then return end
    self:SetSide(left and BUY or SELL)
    self.PriceAuto = false
    self.Price:SetText(E.Comma(level.price))
    self:UpdateQuote()
end

function PANEL:LayoutTicket(w, h)
    local pad = S(14)
    local L = {pad = pad}
    L.nameY = pad
    L.quoteY = L.nameY + fontTall(self.FontTitle) + S(8)
    L.valueY = L.quoteY + fontTall(self.FontLabel) + S(2)
    L.unitsY = L.valueY + fontTall(self.FontTitle)
    local cardH = math.max(S(132), L.unitsY + fontTall(self.FontSmall) * 2 + S(6) - pad)
    local cardW = cardH
    self.Card:SetPos(pad, pad)
    self.Card:SetSize(cardW, cardH)
    L.hx = pad + cardW + S(16)
    L.hw = w - L.hx - pad
    L.colW = math.floor(L.hw / 2)
    L.lastY = pad + cardH
    L.valueW = w - pad * 2 - S(120)
    local half = math.floor((w - pad * 2 - S(10)) / 2)
    local y = h - pad - S(46)
    self.Confirm:SetPos(pad, y)
    self.Confirm:SetSize(w - pad * 2, S(46))
    L.statusY = y - S(16)
    L.rowH = S(24)
    L.sumY = L.statusY - S(18) - L.rowH * 3
    y = L.sumY - S(10) - S(40)
    self.Qty:SetPos(pad, y)
    self.Qty:SetSize(half, S(40))
    self.Max:SetWide(S(46))
    self.Price:SetPos(pad + half + S(10), y)
    self.Price:SetSize(w - pad * 2 - half - S(10), S(40))
    L.fieldY = y - S(20)
    L.priceX = pad + half + S(10)
    y = L.fieldY - S(10) - S(38)
    self.BuyTab:SetPos(pad, y)
    self.BuyTab:SetSize(half, S(38))
    self.SellTab:SetPos(pad + half + S(10), y)
    self.SellTab:SetSize(w - pad * 2 - half - S(10), S(38))
    local ladderTop = pad + cardH + S(18)
    self.Ladder:SetPos(pad, ladderTop)
    self.Ladder:SetSize(w - pad * 2, math.max(S(60), y - S(18) - ladderTop))
    self.TL = L
    self:UpdateTicket()
end

function PANEL:PaintTicket(w, h)
    draw.RoundedBox(6, 0, 0, w, h, XeninUI.Theme.Navbar)
    local L = self.TL
    if not L or not self.Market then return end
    local d = describeKey(self.Market)
    draw.SimpleText(self.HeadName, self.FontTitle, L.hx, L.nameY, nameColor(d), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    local x2 = L.hx + L.colW
    draw.SimpleText("LOWEST SELL", self.FontLabel, L.hx, L.quoteY, text2, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    draw.SimpleText("HIGHEST BUY", self.FontLabel, x2, L.quoteY, text2, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    draw.SimpleText(self.HeadAsk or "None", self.FontTitle, L.hx, L.valueY, self.HeadAsk and XeninUI.Theme.Red or text3, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    draw.SimpleText(self.HeadBid or "None", self.FontTitle, x2, L.valueY, self.HeadBid and XeninUI.Theme.Green or text3, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    if self.HeadAskUnits then draw.SimpleText(self.HeadAskUnits, self.FontSmall, L.hx, L.unitsY, text2, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP) end
    if self.HeadBidUnits then draw.SimpleText(self.HeadBidUnits, self.FontSmall, x2, L.unitsY, text2, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP) end
    if self.HeadLast then
        draw.SimpleText("Last trade", self.FontSmall, L.hx, L.lastY, text2, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
        draw.SimpleText(self.HeadLast, self.FontSmall, L.hx + textWide("Last trade", self.FontSmall) + S(8), L.lastY, text1, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
    end
    draw.SimpleText("QUANTITY", self.FontLabel, L.pad, L.fieldY, text2, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    draw.SimpleText("PRICE EACH", self.FontLabel, L.priceX, L.fieldY, text2, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    self:SummaryRow(1, "Fills now", self.SumFills, w)
    self:SummaryRow(2, "Left open", self.SumOpen, w)
    self:SummaryRow(3, self.SumHaveLabel or "", self.SumHave, w)
    local text, color = self:CurrentMessage()
    if not text then
        local q = self.Quote
        text, color = q and q.reason, text2
    end
    if text then
        local width = w - L.pad * 2
        local font = textWide(text, self.FontBody) <= width and self.FontBody or self.FontSmall
        draw.SimpleText(fit(text, font, width), font, w / 2, L.statusY, color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

function PANEL:SummaryRow(i, label, value, w)
    local L = self.TL
    local y = L.sumY + (i - 0.5) * L.rowH
    draw.SimpleText(label, self.FontBody, L.pad, y, text2, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    if value then draw.SimpleText(value, self.FontBody, w - L.pad, y, value == "None" and text3 or text1, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER) end
end

function PANEL:PaintLadder(w, h)
    local gap = S(10)
    local colW = math.floor((w - gap) / 2)
    local top = S(22)
    local wellH = h - top
    local rowH = math.max(S(22), math.floor(wellH / 8))
    local rows = math.Clamp(math.floor(wellH / rowH), 1, 8)
    local LL = self.LadderLayout
    LL.top, LL.rowH, LL.rows, LL.colW = top, rowH, rows, colW + gap / 2
    local hovered = self.Ladder:IsHovered()
    local mx, my = 0, 0
    if hovered then mx, my = self.Ladder:LocalCursorPos() end
    for side = 1, 2 do
        local x = side == 1 and 0 or colW + gap
        local cw = side == 1 and colW or w - colW - gap
        local levels = side == 1 and self.Asks or self.Bids
        draw.SimpleText(side == 1 and "SELL ORDERS" or "BUY ORDERS", self.FontLabel, x + S(10), 0, text2, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText("QTY", self.FontLabel, x + cw - S(10), 0, text2, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
        draw.RoundedBox(6, x, top, cw, wellH, XeninUI.Theme.Background)
        if not levels or #levels == 0 then
            draw.SimpleText(self:Watched() and "None" or "", self.FontBody, x + cw / 2, top + wellH / 2, text3, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        else
            local color = side == 1 and XeninUI.Theme.Red or XeninUI.Theme.Green
            for i = 1, math.min(rows, #levels) do
                local level = levels[i]
                local y = top + (i - 1) * rowH
                if hovered and mx >= x and mx < x + cw and my >= y and my < y + rowH then
                    draw.RoundedBox(6, x, y, cw, rowH, hoverTint)
                end
                draw.SimpleText(level.priceText, self.FontBody, x + S(10), y + rowH / 2, color, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                draw.SimpleText(level.qtyText, self.FontBody, x + cw - S(10), y + rowH / 2, text1, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            end
        end
    end
end

function PANEL:Place()
    local q, key = self.Quote, self.Market
    if not q or not q.valid or self.Busy or not key then return end
    local side, quantity, price = self.Side, q.quantity, q.price
    local id = nonce()
    self.Busy = RealTime() + 4
    self.BusyKind = "place"
    request(PLACE, function()
        net.WriteString(id)
        net.WriteString(key)
        net.WriteUInt(side, 1)
        net.WriteDouble(quantity)
        net.WriteDouble(price)
    end)
    self:ArmConfirm()
end

function PANEL:BuildOrders()
    self.Orders = vgui.Create("Panel", self.Body)
    self.Orders:Dock(FILL)
    self.Orders:DockPadding(S(14), S(14) + S(24), S(14), S(14))
    self.Orders.Paint = function(_, w, h) self:PaintOrdersHead(w, h) end
    self.OrderScroll = vgui.Create("XeninUI.ScrollPanel", self.Orders)
    self.OrderScroll:Dock(FILL)
    self.OrderRows = {}
end

function PANEL:OrderColumns(w)
    local c = {}
    c.icon = S(8)
    c.iconSize = S(42)
    c.name = c.icon + c.iconSize + S(14)
    c.actionW = S(104)
    c.action = w - S(10) - c.actionW
    c.status = c.action - S(118)
    c.filled = c.status - S(118)
    c.price = c.filled - S(150)
    c.side = c.price - S(78)
    c.nameW = c.side - c.name - S(14)
    return c
end

function PANEL:PaintOrdersHead(w, h)
    draw.RoundedBox(6, 0, 0, w, h, XeninUI.Theme.Navbar)
    local canvas = self.OrderScroll:GetCanvas()
    local cw = self.HasOrders and IsValid(canvas) and canvas:GetWide() > 0 and canvas:GetWide() or w - S(28)
    if self.HeadWidth ~= cw then self.HeadWidth, self.HeadColumns = cw, self:OrderColumns(cw) end
    local c = self.HeadColumns
    local x0, y = S(14), S(14) + S(4)
    draw.SimpleText("ITEM", self.FontLabel, x0 + c.name, y, text2, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    draw.SimpleText("SIDE", self.FontLabel, x0 + c.side, y, text2, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    draw.SimpleText("PRICE EACH", self.FontLabel, x0 + c.price, y, text2, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    draw.SimpleText("FILLED", self.FontLabel, x0 + c.filled, y, text2, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    draw.SimpleText("STATUS", self.FontLabel, x0 + c.status, y, text2, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    if not self.HasOrders then
        local top, rowH = S(14) + S(24), S(58)
        draw.RoundedBox(6, x0, top, cw, rowH, XeninUI.Theme.Background)
        draw.SimpleText("No orders yet", self.FontValue, x0 + cw / 2, top + rowH / 2, text2, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

function PANEL:SectionRow(parent, label, right)
    local row = vgui.Create("Panel", parent)
    row:Dock(TOP)
    row:SetTall(S(28))
    row:DockMargin(0, 0, 0, S(2))
    row.Paint = function(_, w, h)
        draw.SimpleText(label, self.FontLabel, S(2), h / 2, text2, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        if right then draw.SimpleText(right, self.FontLabel, w - S(2), h / 2, text2, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER) end
    end
    return row
end

function PANEL:OrderRow(parent, order, now)
    local d = describeKey(order.asset)
    local open = openStates[order.state] == true
    local row = vgui.Create("Panel", parent)
    row:Dock(TOP)
    row:SetTall(S(58))
    row:DockMargin(0, 0, 0, S(6))
    row.Order = order
    local buy = order.side == BUY
    row.NameText = d and d.name or E.Name and E.Name(order.asset) or order.asset
    row.Desc = d
    row.SideText = buy and "Buy" or "Sell"
    row.SideColor = buy and XeninUI.Theme.Green or XeninUI.Theme.Red
    row.PriceText = E.Money(order.price)
    row.FilledText = E.Comma(order.filled or 0) .. " / " .. E.Comma(order.quantity or 0)
    row.SubText = (order.filled or 0) > 0 and order.value and order.value > 0 and ("Avg " .. E.Money(math.floor(order.value / order.filled + 0.5)) .. "  " .. ago(now - (order.updated or now))) or ago(now - (order.created or now))
    row.StateText = stateNames[order.state] or order.state
    row.StateColor = order.state == "active" and text1 or text2
    row.Open = open
    row.Well = iconWell(row, order.asset)
    if order.state == "active" or order.state == "funding" then
        row.Cancel = action(row, XeninUI.Theme.Red, self.FontBody)
        row.Cancel.DoClick = function(s)
            if s:IsEnabled() then self:CancelOrder(order.id) end
        end
    end
    row.PerformLayout = function(s, w, h)
        local c = self:OrderColumns(w)
        s.Columns = c
        local size = h - S(16)
        s.Well:SetPos(c.icon, S(8))
        s.Well:SetSize(size, size)
        if IsValid(s.Cancel) then
            s.Cancel:SetPos(c.action, math.floor((h - S(32)) / 2))
            s.Cancel:SetSize(c.actionW, S(32))
        end
        s.NameFit = fit(s.NameText, self.FontValue, c.nameW)
    end
    row.Paint = function(s, w, h)
        local c = s.Columns
        if not c then return end
        draw.RoundedBox(6, 0, 0, w, h, XeninUI.Theme.Primary)
        if s.Open and (s:IsHovered() or s:IsChildHovered()) then draw.RoundedBox(6, 0, 0, w, h, hoverTint) end
        local mid = h / 2
        draw.SimpleText(s.NameFit or "", self.FontValue, c.name, mid + S(1), s.Open and nameColor(s.Desc) or text2, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
        draw.SimpleText(s.SubText, self.FontSmall, c.name, mid + S(3), text3, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(s.SideText, self.FontBody, c.side, mid, s.SideColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(s.PriceText, self.FontBody, c.price, mid, text1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(s.FilledText, self.FontBody, c.filled, mid, text1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(s.StateText, self.FontBody, c.status, mid, s.StateColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    return row
end

function PANEL:RebuildOrders(force)
    local s = self.State
    local orders = s and s.orders or {}
    local parts = {}
    for _, o in ipairs(orders) do parts[#parts + 1] = o.id .. ":" .. o.state .. ":" .. (o.filled or 0) .. ":" .. (o.remaining or 0) .. ":" .. (o.updated or 0) end
    local signature = table.concat(parts, "|") .. "#" .. tostring(s and s.open)
    if signature ~= self.OrdersSignature or force then
        self.OrdersSignature = signature
        self.OrderScroll:Clear()
        local canvas = self.OrderScroll
        local now = s and s.time or os.time()
        local openList, closedList = {}, {}
        for _, o in ipairs(orders) do
            if openStates[o.state] then openList[#openList + 1] = o else closedList[#closedList + 1] = o end
        end
        self.HasOrders = #orders > 0
        if #openList > 0 then
            self:SectionRow(canvas, "OPEN", E.Comma(s and s.open or #openList) .. " / " .. ((s and s.limits and s.limits.orders) or 20))
            for _, o in ipairs(openList) do self:OrderRow(canvas, o, now) end
        end
        if #closedList > 0 then
            local section = self:SectionRow(canvas, "HISTORY")
            if #openList > 0 then section:DockMargin(0, S(8), 0, S(2)) end
            for _, o in ipairs(closedList) do self:OrderRow(canvas, o, now) end
        end
        self.OrderScroll:SetVisible(self.HasOrders)
    end
    self:ArmCancels()
end

function PANEL:ArmCancels()
    for _, row in ipairs(self.OrderScroll:GetCanvas():GetChildren()) do
        if IsValid(row.Cancel) then
            local o = row.Order
            local busy = self.Cancelling[o.id]
            arm(row.Cancel, busy and "Cancelling" or "Cancel", XeninUI.Theme.Red, not busy and not self.Busy)
        end
    end
end

function PANEL:CancelOrder(id)
    if self.Busy or self.Cancelling[id] then return end
    self.Cancelling[id] = true
    self.Busy = RealTime() + 4
    self.BusyKind = "cancel"
    request(CANCEL, function() net.WriteUInt(id, 32) end)
    self:ArmCancels()
    self:ArmConfirm()
end

function PANEL:BuildCollect()
    self.Collect = vgui.Create("Panel", self.Body)
    self.Collect:Dock(FILL)
    self.Collect.Paint = function(_, w, h) self:PaintCollect(w, h) end
    self.Collect.PerformLayout = function(_, w, h) self:LayoutCollect(w, h) end
    self.CollectAll = action(self.Collect, XeninUI.Theme.Green, jf(17))
    self.CollectAll.DoClick = function(s)
        if s:IsEnabled() then self:CollectEverything() end
    end
    self.CollectScroll = vgui.Create("XeninUI.ScrollPanel", self.Collect)
    self.CollectGrid = vgui.Create("Panel", self.CollectScroll)
    self.CollectGrid:Dock(TOP)
    self.CollectGrid.PerformLayout = function(_, w) self:LayoutCollectGrid(w) end
    self.CollectCards = {}
end

function PANEL:LayoutCollect(w, h)
    local pad = S(14)
    self.CollectHeadH = S(78)
    self.CollectAll:SetSize(S(170), S(44))
    self.CollectAll:SetPos(w - pad - S(170), pad + math.floor((self.CollectHeadH - S(44)) / 2))
    local top = pad + self.CollectHeadH + S(14) + S(26)
    self.CollectScroll:SetPos(pad, top)
    self.CollectScroll:SetSize(w - pad * 2, math.max(S(40), h - top - pad))
end

function PANEL:LayoutCollectGrid(w)
    local gap = S(10)
    local cols = math.max(2, math.floor((w + gap) / (S(156) + gap)))
    local cellW = math.floor((w - gap * (cols - 1)) / cols)
    local cellH = math.floor(cellW * 1.45)
    for i, card in ipairs(self.CollectCards) do
        local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
        card:SetPos(col * (cellW + gap), row * (cellH + gap))
        if card:GetWide() ~= cellW or card:GetTall() ~= cellH then
            card:SetSize(cellW, cellH)
        end
    end
    local rows = math.ceil(#self.CollectCards / cols)
    self.CollectGrid:SetTall(math.max(1, rows * (cellH + gap) - gap))
end

function PANEL:PaintCollect(w, h)
    draw.RoundedBox(6, 0, 0, w, h, XeninUI.Theme.Navbar)
    local pad = S(14)
    if not self.HasCollect then
        local rowH = S(58)
        draw.RoundedBox(6, pad, pad, w - pad * 2, rowH, XeninUI.Theme.Background)
        draw.SimpleText("Nothing to collect", self.FontValue, w / 2, pad + rowH / 2, text2, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        return
    end
    local headH = self.CollectHeadH or S(78)
    draw.RoundedBox(6, pad, pad, w - pad * 2, headH, XeninUI.Theme.Background)
    local x = pad + S(18)
    local labelY, valueY = pad + headH / 2 - S(2), pad + headH / 2 + S(2)
    draw.SimpleText("CASH", self.FontLabel, x, labelY, text2, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
    draw.SimpleText(self.CollectCash or "$0", self.FontBig, x, valueY - S(2), self.CollectCashValue and XeninUI.Theme.Green or text3, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    local x2 = x + math.max(S(220), textWide(self.CollectCash or "$0", self.FontBig) + S(56))
    draw.SimpleText("SCRAP", self.FontLabel, x2, labelY, text2, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
    draw.SimpleText(self.CollectScrap or "0", self.FontBig, x2, valueY - S(2), self.CollectScrapValue and text1 or text3, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    if #self.CollectCards == 0 then return end
    local itemsY = pad + headH + S(14)
    draw.SimpleText("ITEMS", self.FontLabel, pad + S(2), itemsY + S(13), text2, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText(self.CollectCount or "", self.FontLabel, w - pad - S(2), itemsY + S(13), text2, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
end

function PANEL:RebuildCollect()
    local s = self.State
    local collect = s and s.collect or {}
    local keys = {}
    for key, amount in pairs(collect) do
        if key ~= "cash" and key ~= "scrap" and (tonumber(amount) or 0) > 0 then keys[#keys + 1] = key end
    end
    table.sort(keys, function(a, b)
        local da, db = describeKey(a), describeKey(b)
        local na, nb = da and da.name or a, db and db.name or b
        if na ~= nb then return na < nb end
        return a < b
    end)
    local parts = {}
    for _, key in ipairs(keys) do parts[#parts + 1] = key .. "=" .. tostring(collect[key]) end
    local signature = table.concat(parts, "|")
    local cash, scrap = tonumber(collect.cash) or 0, tonumber(collect.scrap) or 0
    self.CollectCashValue = cash > 0
    self.CollectScrapValue = scrap > 0
    self.CollectCash = E.Money(cash)
    self.CollectScrap = E.Comma(scrap)
    self.HasCollect = cash > 0 or scrap > 0 or #keys > 0
    self.CollectAll:SetVisible(self.HasCollect)
    self.CollectScroll:SetVisible(self.HasCollect)
    if signature ~= self.CollectSignature then
        self.CollectSignature = signature
        for _, card in ipairs(self.CollectCards) do if IsValid(card) then card:Remove() end end
        self.CollectCards = {}
        for _, key in ipairs(keys) do
            local card = vgui.Create("bricks_server_unboxingmenu_itemslot_x", self.CollectGrid)
            card.LazyDisplay = true
            card:SetSize(S(134), math.floor(S(134) * 1.45))
            fillSlot(card, key, nil, math.floor(tonumber(collect[key]) or 1))
            self.CollectCards[#self.CollectCards + 1] = card
        end
        self.CollectCount = E.Comma(#self.CollectCards)
        self.CollectGrid:InvalidateLayout(true)
    end
    self:ArmCollect()
end

function PANEL:ArmCollect()
    local s = self.State
    local collecting = self.BusyKind == "collect" and self.Busy or s and s.pending and s.pending.direction == "withdraw"
    arm(self.CollectAll, collecting and "Collecting" or "Collect all", XeninUI.Theme.Green, self.HasCollect and not self.Busy and not collecting and not (s and s.pending))
end

function PANEL:CollectEverything()
    if self.Busy then return end
    self.Busy = RealTime() + 6
    self.BusyKind = "collect"
    request(COLLECT, function() net.WriteString("") end)
    self:ArmCollect()
    self:ArmConfirm()
    self:ArmCancels()
end

function PANEL:Receive(state, quiet)
    self.State = state
    self.ReceivedAt = RealTime()
    if not quiet and istable(state.message) and isstring(state.message.text) then
        self.Message = {text = state.message.text, ok = state.message.ok == true, at = RealTime()}
        self.Busy = nil
        self.Cancelling = {}
    end
    self.Dirty = true
end

function PANEL:Think()
    local now = RealTime()
    if self.Watching and self.ThinkAt and now - self.ThinkAt > 1 then
        active = self
        self:SendOpen()
    end
    self.ThinkAt = now
    if self.Busy and now > self.Busy then
        self.Busy = nil
        self.Cancelling = {}
        self.Dirty = true
    end
    if self.Dirty then
        self.Dirty = false
        self:Apply()
    end
end

function PANEL:Apply()
    local s = self.State
    if not s or not self.Filled then return end
    local ready = s.ready == true and #catalogue > 0
    self.LoadingText = istable(s.message) and s.message.code == "inventory" and E.Messages.inventory or E.Messages.loading
    if ready == self.LoadingShown then self:ShowLoading(not ready) end
    if not ready then return end
    if self.CatalogueSerial ~= catalogueSerial then
        self.CatalogueSerial = catalogueSerial
        for _, cell in ipairs(self.Cells) do if IsValid(cell) then cell.Key = nil end end
        self:Refilter(false)
    end
    if not self.Market or not describeKey(self.Market) then
        local first = self.List[1] or catalogue[1]
        if first then
            self.Market = nil
            self:Select(first)
        end
    end
    local pending = 0
    for key, amount in pairs(s.collect or {}) do
        if (tonumber(amount) or 0) > 0 then pending = pending + 1 end
    end
    for _, tab in ipairs(self.Tabs) do
        if tab.View == "collect" then tab.Count = pending > 0 and E.Comma(pending) or nil end
    end
    self.Top:InvalidateLayout()
    self:UpdateCells()
    self:UpdateTicket()
    self:RebuildOrders()
    self:RebuildCollect()
end

function PANEL:Paint()
end

vgui.Register("bricks_server_unboxingmenu_exchange_x", PANEL, "XeninUI.Panel")

