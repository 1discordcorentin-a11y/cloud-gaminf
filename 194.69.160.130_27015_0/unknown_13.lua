-- oink.industries
-- lua source: mutiny/casino.hub.withdraw
local UI = UnifiedGambling.UI
local S, Font = MutinyUI.M, MutinyUI.MenuFont

local GAP = 8
local MAX_AMOUNT = 999
local PAGE_GAP = 0.6
local PAGE_TIMEOUT = 10
local PAGE_RETRY = 2.5
local PREFETCH_SCREENS = 1.5
local WITHDRAW_GAP = 2.5
local SEND_TIMEOUT = 12
local SEARCH_DELAY = 0.4
local CLICK_GUARD = 0.35
local TAG_GREY = Color(66, 66, 66)
local DIM = Color(24, 24, 24, 175)
local DIM_SOFT = Color(24, 24, 24, 90)
local COL_PICK = Color(255, 215, 0)
local COL_SHORT = Color(255, 130, 110)

local SORTS = {
    { id = 3, label = "Rarity" },
    { id = 2, label = "Price high" },
    { id = 1, label = "Price low" },
    { id = 0, label = "Newest" },
    { id = 4, label = "Name" },
}

local lastPageAt = -100
local lastWithdrawAt = -100

local function CUI() return UnifiedGambling.CreditsUI end
local function wallet() return UnifiedGambling.Wallet end

local depositorHover

local function depositorName(row)
    local ply = player.GetBySteamID64(row.by)
    if IsValid(ply) then return ply:Nick() end
    return row.byName
end

hook.Add("PostRenderVGUI", "UnifiedGambling.Credits.DepositorHover", function()
    local hover = depositorHover
    depositorHover = nil
    if not hover then return end
    draw.SimpleTextOutlined(hover.text, "JobCreator:13B", hover.x, hover.y, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM, 1, Color(0, 0, 0, 220))
end)

local function fmt(n) return wallet().Format(n, "credits") end
local function short(n) return wallet().Short(n, "credits") end

local function state()
    return wallet().State or {}
end

local function pooled(name)
    return util.NetworkStringToID(name) ~= 0
end

local function withdrawalsOpen()
    local st = state()
    return st.enabled ~= false and st.withdrawalsOpen ~= false and pooled("UnifiedGambling.Credits.PoolPage") and pooled("UnifiedGambling.Credits.Withdraw")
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

local function balance()
    local fn = wallet().Balance
    return fn and finiteNum(fn(LocalPlayer())) or 0
end

local function tileMetrics(gw)
    local gap = S(GAP)
    local cols = math.max(2, math.floor((gw - gap) / S(150)))
    local size = math.max(1, math.floor((gw - gap - (cols - 1) * gap) / cols) - 1)
    return cols, size, math.floor(size * 1.4)
end

local function inspectTarget(key)
    local fn = BRICKS_SERVER and BRICKS_SERVER.UNBOXING and BRICKS_SERVER.UNBOXING.Func and BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey
    if not fn or not isstring(key) then return nil end
    local ok, cfg, _, cType = pcall(fn, key)
    if not ok or not istable(cfg) then return nil end
    local class
    if cType == "BC" and cfg.BoosterData then
        class = "bricks_server_unboxingmenu_boosterview_popup_x"
    elseif cType == "SK" or (cType == "ITEM" and cfg.Type == "StatKnife") then
        class = "bricks_server_unboxingmenu_statknife_popup_x"
    elseif cType == "PET" and cfg.Type == "GrowthPet" then
        class = "bricks_server_unboxingmenu_petinspect_popup_x"
    end
    if not class or not vgui.GetControlTable(class) then return nil end
    return class, cfg
end

local function cleanInst(inst)
    local out = {}
    if not istable(inst) then return out end
    if istable(inst.Skin) and isstring(inst.Skin.material) then
        out.Skin = { material = inst.Skin.material, name = isstring(inst.Skin.name) and inst.Skin.name or nil }
    end
    if istable(inst.Charm) and inst.Charm.id ~= nil then
        out.Charm = inst.Charm
    end
    if isstring(inst.Crystal) and inst.Crystal ~= "" then
        out.Crystal = inst.Crystal
    end
    if isstring(inst.Nametag) and inst.Nametag ~= "" then
        out.Nametag = string.sub(inst.Nametag, 1, 64)
    end
    return out
end

local function rowSig(row)
    local inst = row.inst
    return table.concat({
        row.id, row.key, row.amount, row.price or "", row.name, row.rarityName, row.typeId, row.st and 1 or 0, row.kills,
        row.q or "", row.m or "", inst.Skin and inst.Skin.material or "", inst.Charm and tostring(inst.Charm.id) or "",
        inst.Crystal or "", inst.Nametag or "", row.growth or "", row.by or "", row.byName or "",
    }, "|")
end

local function cleanRow(r)
    if not istable(r) then return nil end
    local id = finiteInt(r.id)
    local key = r.key
    local amount = finiteInt(r.amount)
    if not id or id <= 0 or id > 4294967295 then return nil end
    if not isstring(key) or key == "" or #key > 128 then return nil end
    if not amount or amount < 1 then return nil end

    local price = finiteInt(r.price)
    if price and price <= 0 then price = nil end

    local lookup = BRICKS_SERVER and BRICKS_SERVER.UNBOXING and BRICKS_SERVER.UNBOXING.Func and BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey
    local cfg
    if lookup then
        local ok, res = pcall(lookup, key)
        if ok and istable(res) then cfg = res end
    end

    local name = isstring(r.name) and r.name ~= "" and string.sub(r.name, 1, 96) or nil
    if not name then name = cfg and tostring(cfg.Name or key) or key end

    local rarity = isstring(r.rarity) and r.rarity ~= "" and string.sub(r.rarity, 1, 32) or (cfg and tostring(cfg.Rarity or "")) or ""
    local itemType = isstring(r.type) and r.type or (cfg and cfg.Type) or ""
    local isStat = string.match(key, "^BC_") or string.match(key, "^SK_")
    local q = isStat and finiteInt(r.q) or nil
    if q then q = math.Clamp(q, 0, 100) end
    local market = finiteInt(r.m)
    if market and market <= 0 then market = nil end
    local growth = string.match(key, "^PET_") and finiteNum(r.growth) or nil
    if growth then growth = math.Clamp(growth, 0, 1) end
    local inst = cleanInst(r.inst)
    local by = isstring(r.by) and #r.by == 17 and string.match(r.by, "^7656119%d+$") and r.by or nil
    local byName = by and isstring(r.byName) and r.byName ~= "" and string.sub(r.byName, 1, 64) or nil

    local K = CUI()
    local row = {
        id = id,
        key = key,
        amount = amount,
        price = price,
        name = name,
        lname = string.lower(name),
        rarityName = rarity,
        typeId = K.TypeId(itemType),
        st = r.st == true or r.st == 1,
        kills = math.max(0, finiteInt(r.kills) or 0),
        q = q,
        m = market,
        growth = growth,
        inst = inst,
        crystal = inst.Crystal,
        by = by,
        byName = byName,
    }
    row.sig = rowSig(row)
    return row
end

net.Receive("UnifiedGambling.Credits.PoolPageData", function()
    local page = net.ReadUInt(16)
    local total = net.ReadUInt(32)
    local len = net.ReadUInt(16)

    local rows = {}
    local winnings, query
    if len > 0 then
        local raw = util.Decompress(net.ReadData(len) or "")
        local tbl = raw and util.JSONToTable(raw) or nil
        if not istable(tbl) then return end
        if istable(tbl.rows) then
            for _, r in ipairs(tbl.rows) do
                local row = cleanRow(r)
                if row then rows[#rows + 1] = row end
                if #rows >= pageSize() then break end
            end
        end
        query = isstring(tbl.query) and tbl.query or nil
        winnings = finiteInt(tbl.winnings)
        if winnings and winnings < 0 then winnings = 0 end
    end

    hook.Run("UnifiedGambling.Credits.PoolPageReceived", page, total, rows, winnings, query)
end)

local PANEL = {}

function PANEL:Init()
    local K = CUI()
    self.Sort = SORTS[1].id
    self.TypeFilter = 0
    self.SearchText = ""
    self.Rows = nil
    self.RowsById = {}
    self.RowPage = {}
    self.Pages = {}
    self.Loaded = 0
    self.Total = 0
    self.Query = self:QueryKey()
    self.Fresh = true
    self.Slots = {}
    self.Sel = nil
    self.Sending = false
    self.SendingUntil = 0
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
        if UI.DrawGameIcon then UI.DrawGameIcon("withdraw", S(16), h / 2 - S(12), S(24), nil, UI.Highlight) end
        local tw = draw.SimpleText("Withdraw", Font(28), S(52), h / 2, UI.TextPrimary, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        if self:CurrentWinnings() then
            self:PaintWinBox(S(52) + tw + S(16), h)
        else
            self.WinHelpX = nil
        end
    end

    self.WinHelp = K.HelpButton(self.TitleRow, function()
        if CUI().WinningsHelp then return CUI().WinningsHelp() end
        return "Winnings", {
            "You can withdraw items with credits you have won in the games. Credits from deposits are for playing.",
        }, 300
    end, S(18))
    self.WinHelp:SetVisible(false)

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
                if self.Sort == opt.id then return end
                self.Sort = opt.id
                btn.Label = opt.label
                self:ResetQuery()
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
    self.Search:SetPlaceholder("Search the pool")
    self.Search:SetFont(Font(14))
    self.Search.textentry:DockMargin(S(8), S(4), S(8), S(4))
    self.Search:SetUpdateOnType(true)
    self.Search.OnValueChange = function(_, text)
        if not IsValid(self) then return end
        self.PendingSearch = string.sub(string.Trim(tostring(text or "")), 1, 32)
        self.SearchDueAt = RealTime() + SEARCH_DELAY
    end

    self.TypeRow = self.Header:Add("Panel")
    self.TypeRow:Dock(TOP)
    self.TypeRow:SetTall(S(32))
    self.TypeRow:DockMargin(0, S(8), 0, 0)
    self.TypeRow.Paint = function(_, w, h)
        if not self.Rows or self.Total <= 0 then return end
        if self.TotalShown ~= self.Total then self.TotalShown, self.TotalText = self.Total, self.Total == 1 and "1 item" or string.Comma(self.Total) .. " items" end
        draw.SimpleText(self.TotalText, Font(13), w - S(4), S(16), UI.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    self.TypeTabs = {}
    for _, t in ipairs(K.Types) do
        local tab = K.Pill(self.TypeRow, t.label, function() return self.TypeFilter == t.id end, function()
            if self.TypeFilter == t.id then return end
            self.TypeFilter = t.id
            self:ResetQuery()
        end)
        self.TypeTabs[#self.TypeTabs + 1] = tab
    end

    self.TypeRow.PerformLayout = function(pnl, w)
        local x, y = 0, 0
        local pillH = S(32)
        for _, tab in ipairs(self.TypeTabs) do
            local tw = tab:FitWidth(S(28))
            if x > 0 and x + tw > w - S(110) then
                x = 0
                y = y + S(38)
            end
            tab:SetSize(tw, pillH)
            tab:SetPos(x, y)
            x = x + tw + S(6)
        end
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

        local x = S(18)
        local maxW = w - x - S(230) - S(36)
        if maxW < S(60) then return end

        local metaFont, totalFont = Font(13), Font(22)
        local top, bottom = h / 2 - S(12), h / 2 + S(11)
        local row = self:SelectedRow()
        if not row then
            draw.SimpleText("Your balance", metaFont, x, top, UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            CUI().DrawAmount(fmt(balance()), totalFont, x, bottom, UI.TextSecondary, TEXT_ALIGN_LEFT)
            return
        end

        if self.PaintRow ~= row or self.PaintAmount ~= self.Sel.amount then
            self.PaintRow, self.PaintAmount = row, self.Sel.amount
            self.PaintName = row.name .. ((self.Sel.amount > 1) and (" x" .. self.Sel.amount) or "")
            self.PaintRoll = row.q and ("Roll " .. row.q) or nil
        end
        local name, roll = self.PaintName, self.PaintRoll
        local smallFont, gap = Font(13), S(10)
        local nameW = maxW
        if roll then nameW = maxW - CUI().TextW(roll, smallFont) - gap end
        local fitted = CUI().Fit(name, metaFont, nameW)
        draw.SimpleText(fitted, metaFont, x, top, CUI().RarityColor(row.rarityName), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        if roll then
            local tw = CUI().TextW(fitted, metaFont)
            draw.SimpleText(roll, smallFont, x + tw + gap, top, CUI().QualityColor(row.q), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
        local cost = row.price * self.Sel.amount
        local winShort = self:WinShortfall(cost)
        local balShort = cost - balance()
        local inPlay = self:InPlay()
        local ok = winShort <= 0 and balShort <= 0 and not inPlay
        local aw = CUI().DrawAmount(fmt(cost), totalFont, x, bottom, ok and UI.Highlight or COL_SHORT, TEXT_ALIGN_LEFT)
        local hint
        if inPlay then
            hint = "a credits game is still in play"
        elseif winShort > 0 then
            if self.HintValue ~= -winShort then self.HintValue, self.HintText = -winShort, "win " .. short(winShort) .. " more" end
            hint = self.HintText
        elseif balShort > 0 then
            if self.HintValue ~= balShort then self.HintValue, self.HintText = balShort, "need " .. short(balShort) .. " more" end
            hint = self.HintText
        end
        if hint then
            draw.SimpleText(hint, metaFont, x + aw + gap, h / 2 + S(12), UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    self.WithdrawBtn = K.ActionButton(self.Footer, function() return self:ButtonState() end, function()
        self:OpenConfirm()
    end)
    self.WithdrawBtn:Dock(RIGHT)
    self.WithdrawBtn:SetWide(S(230))
    self.WithdrawBtn:DockMargin(0, S(12), S(12), S(12))

    self.Scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
    self.Scroll:Dock(FILL)

    self.Grid = self.Scroll:Add("UnifiedGambling.Credits.VirtualGrid")
    self.Grid:Dock(TOP)
    self.Grid:Setup(self.Scroll, {
        metrics = tileMetrics,
        build = function(grid, row, w, h)
            if not IsValid(self) then return nil end
            return self:BuildTile(grid, row, w, h)
        end,
        free = function(row, tile)
            if IsValid(self) and self.Slots[row.id] == tile then self.Slots[row.id] = nil end
        end,
    })

    self.RetryBtn = K.Pill(self, "Try again", nil, function()
        self.PageFailed = false
        self.FreshSince = nil
        self.Fresh = true
    end, { idle = XeninUI.Theme.Navbar })
    self.RetryBtn:SetSize(S(110), S(32))
    self.RetryBtn:SetVisible(false)

    self:BindPageReplies()

    hook.Add("UnifiedGambling.Credits.ResultReceived", self, function(pnl, kind, ok, amount, message)
        if kind ~= 1 or not pnl.Sending then return end
        pnl:OnResult(ok, amount, message)
        return true
    end)

    hook.Add("UnifiedGambling.CreditsChanged", self, function(pnl, bal)
        local version = state().priceVersion
        local changed = version ~= pnl.LastPriceVersion or bal ~= pnl.LastBalance
        pnl.LastPriceVersion = version
        pnl.LastBalance = bal
        if changed and pnl:IsVisible() and withdrawalsOpen() then pnl:Refresh() end
    end)
end

function PANEL:BindPageReplies()
    hook.Add("UnifiedGambling.Credits.PoolPageReceived", self, function(pnl, page, total, rows, winnings, query)
        pnl:OnPage(page, total, rows, winnings, query)
    end)
end

function PANEL:QueryKey()
    return self.Sort .. "|" .. self.TypeFilter .. "|" .. self.SearchText
end

function PANEL:PageCount()
    return math.max(1, math.ceil(self.Total / pageSize()))
end

function PANEL:ResetQuery()
    self:ClearSelection()
    self.Query = self:QueryKey()
    self.Fresh = true
    self.FreshSince = nil
    self.PageFailed = false
end

function PANEL:Refresh()
    if self.Fresh or not self.Rows then
        self.Fresh = true
        return
    end
    for _, pg in pairs(self.Pages) do pg.stale = true end
end

function PANEL:ViewRange()
    local g = self.Grid
    local cols = math.max(1, g.Cols or 1)
    local pitch = math.max(1, (g.TileH or 1) + (g.Gap or S(GAP)))
    local _, cy = self.Scroll:GetCanvas():GetPos()
    local top = math.max(0, -cy - g:GetY())
    local view = math.max(pitch, self.Scroll:GetTall())
    return math.floor(top / pitch) * cols + 1, (math.floor((top + view) / pitch) + 1) * cols, top, view, pitch, cols
end

function PANEL:NextFetch()
    if self.Fresh or not self.Rows then return 1 end
    if #self.Rows == 0 then
        local pg = self.Pages[1]
        if not pg or pg.stale then return 1 end
        return nil
    end
    if (self.Grid.LastW or 0) <= 0 or self.Scroll:GetTall() <= 0 then return nil end
    local first, last, top, view, pitch, cols = self:ViewRange()
    local n = #self.Rows
    first, last = math.min(first, n), math.min(last, n)
    for i = first, last do
        local p = self.RowPage[i]
        local pg = p and self.Pages[p]
        if pg and pg.stale then return p end
    end
    if self.Loaded < self:PageCount() and top + view * (1 + PREFETCH_SCREENS) >= math.ceil(n / cols) * pitch then
        return self.Loaded + 1
    end
    for _, p in ipairs({ (self.RowPage[last] or 0) + 1, (self.RowPage[first] or 0) - 1 }) do
        local pg = self.Pages[p]
        if pg and pg.stale then return p end
    end
    return nil
end

function PANEL:SendPageRequest(page)
    local now = RealTime()
    lastPageAt = now
    self.InFlight = { query = self.Query, at = now }
    if self.Fresh and not self.FreshSince then self.FreshSince = now end
    net.Start("UnifiedGambling.Credits.PoolPage")
    net.WriteUInt(math.Clamp(page, 1, 65535), 16)
    net.WriteUInt(self.Sort, 3)
    net.WriteUInt(self.TypeFilter, 4)
    net.WriteString(self.SearchText)
    net.SendToServer()
end

function PANEL:PumpPages(now, open)
    if self.InFlight and now > self.InFlight.at + PAGE_RETRY then self.InFlight = nil end
    if self.Fresh and self.FreshSince and not self.PageFailed and now > self.FreshSince + PAGE_TIMEOUT then
        self.PageFailed = true
        self.Rows = nil
        self.RowsById = {}
        self.RowPage = {}
        self.Pages = {}
        self.Loaded = 0
        self.Grid:SetList({}, false, 0)
    end
    if self.InFlight or self.PageFailed or not open or now < lastPageAt + PAGE_GAP then return end
    local page = self:NextFetch()
    if page then self:SendPageRequest(page) end
end

function PANEL:OnPage(page, total, rows, winnings, query)
    local flight = self.InFlight
    if not flight or query ~= flight.query then return end
    self.InFlight = nil
    if query ~= self.Query then return end
    if winnings then self.Winnings = winnings end
    self.PageFailed = false

    local fresh = self.Fresh
    if fresh then
        self.Pages = {}
        self.Fresh = false
        self.FreshSince = nil
    end

    local resized = total ~= self.Total
    self.Total = total
    local count = self:PageCount()
    for p, pg in pairs(self.Pages) do
        if p > count then
            self.Pages[p] = nil
        elseif resized and p ~= page then
            pg.stale = true
        end
    end
    if total > 0 then
        self.Pages[page] = { rows = rows }
    else
        self.Pages = { [1] = { rows = {} } }
    end

    self:Assemble(not fresh)
end

function PANEL:Assemble(keepScroll)
    local old = self.RowsById
    local list, byId, rowPage = {}, {}, {}
    local loaded = 0
    for p = 1, self:PageCount() do
        local pg = self.Pages[p]
        if not pg then break end
        loaded = p
        for i, row in ipairs(pg.rows) do
            local prev = old[row.id]
            if prev and prev ~= row and prev.sig == row.sig then
                row = prev
                pg.rows[i] = prev
            end
            if not byId[row.id] then
                byId[row.id] = row
                list[#list + 1] = row
                rowPage[#list] = p
            end
        end
    end
    self.Loaded = loaded
    self.Rows = list
    self.RowsById = byId
    self.RowPage = rowPage

    if self.Sel then
        local row = byId[self.Sel.id]
        if not row or not row.price then
            self.Sel = nil
        else
            self.Sel.price = row.price
            self.Sel.amount = math.min(self.Sel.amount, row.amount, MAX_AMOUNT)
        end
    end

    local tail = 0
    if loaded < self:PageCount() then tail = math.Clamp(self.Total - #list, 0, pageSize()) end
    self.Grid:SetList(list, keepScroll, tail)
    for id in pairs(self.Slots) do self:RefreshPickTag(id) end
end

function PANEL:OnResult(ok, amount, message)
    self.Sending = false
    local c = self.ConfirmPanel
    if ok then
        local name = self.SentName or "item"
        UnifiedGambling.Notify("Withdrew " .. name .. " for " .. fmt(amount), NOTIFY_GENERIC, 5)
        if IsValid(c) then c:SetDone("Withdrew " .. name, fmt(amount), UI.Highlight) end
        self:ClearSelection()
    else
        local msg = message ~= "" and message or "Someone else took it or the price changed, try again"
        if IsValid(c) then
            c:SetError(msg)
        else
            UnifiedGambling.Notify(msg, NOTIFY_ERROR, 5)
        end
    end
    self:Refresh()
end

function PANEL:SelectedRow()
    if not self.Sel then return nil end
    local row = self.RowsById[self.Sel.id]
    if not row or not row.price then return nil end
    return row
end

function PANEL:ClearSelection()
    local old = self.Sel
    self.Sel = nil
    if old then self:RefreshPickTag(old.id) end
end

function PANEL:CurrentWinnings()
    local W = wallet()
    if W.Winnings and W.StateReceived then return W.Winnings() end
    return self.Winnings
end

function PANEL:WinShortfall(cost)
    local win = self:CurrentWinnings()
    if not win or not cost then return 0 end
    return math.max(0, cost - win)
end

function PANEL:InPlay()
    local W = wallet()
    return W.InPlay ~= nil and W.InPlay()
end

function PANEL:PaintWinBox(x, h)
    local K = CUI()
    local META, AMT = Font(13), Font(16)
    local s6, s8, s12, s16 = S(6), S(8), S(12), S(16)
    local bal = balance()
    local withdrawable = math.max(0, math.min(self:CurrentWinnings() or 0, bal))
    local inPlay = self:InPlay()
    local balText, winText = short(bal), short(withdrawable)
    local lw = K.TextW("Balance", META)
    local bw = K.AmountW(balText, AMT)
    local iw = K.TextW("incl.", META) + s8
    local ww = K.AmountW(winText, AMT)
    local wl = K.TextW("winnings", META) + (inPlay and (s6 + K.TextW("(in play)", META)) or 0)
    local full = lw + s8 + bw + s16 + iw
    local boxW = s12 + full + ww + s6 + wl + s8 + self.WinHelp:GetWide() + s8
    local limit = IsValid(self.Controls) and (self.Controls:GetX() - s8 - x) or boxW
    if boxW > limit then
        boxW = boxW - full
        full = 0
    end
    local cy = math.floor(h / 2)
    local boxH = S(30)
    XeninUI:DrawRoundedBox(s6, x, cy - boxH / 2, boxW, boxH, XeninUI.Theme.Background)

    local cx = x + s12
    if full > 0 then
        draw.SimpleText("Balance", META, cx, cy, UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        K.DrawAmount(balText, AMT, cx + lw + s8, cy, UI.TextPrimary, TEXT_ALIGN_LEFT)
        cx = cx + lw + s8 + bw + s16
        draw.SimpleText("incl.", META, cx, cy, UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        cx = cx + iw
    end
    K.DrawAmount(winText, AMT, cx, cy, (withdrawable > 0 and not inPlay) and UI.Highlight or UI.Muted, TEXT_ALIGN_LEFT)
    cx = cx + ww + s6
    draw.SimpleText("winnings", META, cx, cy, UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    if inPlay then
        draw.SimpleText("(in play)", META, cx + K.TextW("winnings", META) + s6, cy, UI.Highlight, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    self.WinHelpX = cx + wl + s8
end

function PANEL:Select(id, whole)
    if RealTime() < (self.NoPickUntil or 0) then return end
    local row = self.RowsById[id]
    if not row or self.Sending then return end
    if not row.price then
        UnifiedGambling.Notify("This item cannot be withdrawn right now", NOTIFY_ERROR, 4)
        return
    end

    local maxAmt = math.min(row.amount, MAX_AMOUNT)
    local old = self.Sel
    local cur = (old and old.id == id) and old.amount or 0
    local new
    if cur >= maxAmt then
        new = 0
    elseif whole then
        new = maxAmt
    else
        new = cur + 1
    end

    if new <= 0 then
        self.Sel = nil
    else
        self.Sel = { id = id, amount = new, price = row.price }
    end

    if old and old.id ~= id then self:RefreshPickTag(old.id) end
    self:RefreshPickTag(id)
end

function PANEL:OpenTileMenu(id)
    local row = self.RowsById[id]
    if not row then return end
    if IsValid(self.TileMenu) then self.TileMenu:Remove() end
    local x, y = gui.MousePos()
    local menu = XeninUI:DropdownPopup(x, y)
    self.TileMenu = menu
    local onFocus = menu.OnFocusChanged
    menu.OnFocusChanged = function(m, gained)
        if not gained and not m.Chosen and IsValid(self) then
            self.DismissTile, self.DismissUntil = id, RealTime() + CLICK_GUARD
        end
        if onFocus then return onFocus(m, gained) end
    end
    menu:AddChoice("Inspect", function()
        menu.Chosen = true
        if not IsValid(self) then return end
        self.NoPickUntil = RealTime() + CLICK_GUARD
        self:Inspect(id)
    end, color_white, XeninUI.Theme.Blue)
    if row.price then
        menu:AddChoice("Withdraw", function()
            menu.Chosen = true
            if not IsValid(self) then return end
            if not (self.Sel and self.Sel.id == id) then self:Select(id, true) end
            self.NoPickUntil = RealTime() + CLICK_GUARD
            if self.Sel and self.Sel.id == id then self:OpenConfirm() end
        end, color_white, XeninUI.Theme.Green)
    end
end

local function inspectHost()
    local menu = BRICKS_SERVER_UNBOXINGMENU
    if IsValid(menu) and menu.Xenin and (menu.pageWide or 0) > 0 and IsValid(menu.Background) and menu.Background:GetTall() > 0 then
        return math.floor(menu.pageWide), math.floor(menu.Background:GetTall())
    end

    local fw = math.min(ScrW(), math.max(math.floor(math.min(ScrW(), math.ceil(ScrH() * 16 / 9)) * 0.75), 1120))
    local fh = math.min(ScrH(), math.max(math.floor(ScrH() * 0.8), 720))

    return fw - math.floor(BRICKS_SERVER.Func.XScale(220)), fh - 40
end

function PANEL:Inspect(id)
    local row = self.RowsById[id]
    if not row then return end
    local class, cfg = inspectTarget(row.key)
    if not class then return end
    if IsValid(self.InspectPanel) then self.InspectPanel:Remove() end

    local key, growth = row.key, row.growth
    if row.st and istable(playerStatTrakData) then playerStatTrakData[key] = row.kills end
    local seeded = growth ~= nil and istable(playerPetGrowthData) and playerPetGrowthData[key] == nil
    if seeded then playerPetGrowthData[key] = growth end

    local sw, sh = ScrW(), ScrH()
    local hw, hh = inspectHost()
    hw, hh = math.min(hw, sw), math.min(hh, sh)

    local layer = vgui.Create("EditablePanel")
    layer:SetSize(sw, sh)
    layer:SetAlpha(0)
    layer:AlphaTo(255, 0.2)
    layer:MakePopup()
    layer.Paint = function(s, w, h)
        surface.SetDrawColor(0, 0, 0, 150)
        surface.DrawRect(0, 0, w, h)
        BRICKS_SERVER.Func.DrawBlur(s, 2, 2)
    end
    layer.Think = function(s)
        if not IsValid(self) then s:Remove() end
    end

    local pnl = vgui.Create(class, layer)
    pnl:SetSize(hw, hh)
    pnl:SetPos(math.floor((sw - hw) / 2), math.floor((sh - hh) / 2))
    pnl.instanceDataOverride = row.inst
    pnl:FillPanel(cfg, false, true, key)
    pnl:CreatePopout()
    if IsValid(pnl.itemDisplay) and pnl.itemDisplay.SetInstanceCharm then
        pnl.itemDisplay:SetInstanceCharm(row.inst.Charm)
    end

    local pop = pnl.popoutPanel
    for _, child in ipairs(pnl:GetChildren()) do
        if child ~= pop and child.DoClick then
            child.Paint = function() end
        end
    end

    if IsValid(pop) and pop.ClosePopout then
        local opened, close = RealTime(), pop.ClosePopout
        pop.ClosePopout = function()
            if RealTime() < opened + CLICK_GUARD then return end
            close()
            if IsValid(layer) and not layer.Closing then
                layer.Closing = true
                layer:AlphaTo(0, 0.2, 0, function()
                    if IsValid(layer) then layer:Remove() end
                end)
            end
        end
        if IsValid(pnl.closeButton) then pnl.closeButton.DoClick = pop.ClosePopout end
        layer.OnMousePressed = function()
            pop.ClosePopout()
        end
    end

    pnl.OnRemove = function()
        if seeded and istable(playerPetGrowthData) and playerPetGrowthData[key] == growth then playerPetGrowthData[key] = nil end
        if IsValid(self) then self.NoPickUntil = RealTime() + CLICK_GUARD end
        if IsValid(layer) and not layer.Closing then layer:Remove() end
    end
    self.InspectPanel = layer
end

function PANEL:BuildTile(grid, row, w, h)
    if row.st and istable(playerStatTrakData) then
        playerStatTrakData[row.key] = row.kills
    end

    local slot = grid:Add("bricks_server_unboxingmenu_itemslot_x")
    slot:SetSize(w, h)
    if slot.SetInstanceDataOverride then slot:SetInstanceDataOverride(row.inst or {}) end
    slot:FillPanel(row.key, row.amount, function()
        if not IsValid(self) then return end
        if self.DismissTile == row.id and RealTime() < (self.DismissUntil or 0) then return end
        self:Select(row.id, false)
    end)
    if IsValid(slot.Button) then
        local inspectable = row.amount == 1 and inspectTarget(row.key) ~= nil
        slot.Button.DoRightClick = function()
            if not IsValid(self) then return end
            if inspectable then self:OpenTileMenu(row.id) else self:Select(row.id, true) end
        end
        if row.price and row.amount > 1 then slot.Button:SetDoubleClickingEnabled(false) end
    end
    if IsValid(slot.TopBar) then slot.TopBar:SetMouseInputEnabled(false) end
    if row.inst and row.inst.Charm and IsValid(slot.ItemDisplay) and slot.ItemDisplay.SetInstanceCharm then
        slot.ItemDisplay:SetInstanceCharm(row.inst.Charm)
    end

    local priceCol = Color(UI.Highlight.r, UI.Highlight.g, UI.Highlight.b)
    if row.price then
        slot:AddTag(short(row.price), XeninUI.Theme.Primary, priceCol)
    end

    local avatar
    if row.by then
        avatar = slot:Add("XeninUI.Avatar")
        avatar:SetMouseInputEnabled(false)
        avatar:SetVertices(30)
        if IsValid(avatar.avatar) then
            avatar.avatar:SetMouseInputEnabled(false)
            local ply = player.GetBySteamID64(row.by)
            if IsValid(ply) then avatar:SetPlayer(ply, 64) else avatar.avatar:SetSteamID(row.by, 64) end
        end
        local layout = slot.PerformLayout
        slot.PerformLayout = function(s, sw, sh)
            layout(s, sw, sh)
            local size = s.tagMinHeight or S(18)
            local tx, ty = S(6), S(4)
            if IsValid(s.TopBar) then tx, ty = s.TopBar:GetPos() end
            avatar:SetSize(size, size)
            avatar:SetPos(sw - tx - size, ty)
        end
        slot:InvalidateLayout()
    end

    local function hoverDepositor(s)
        if not IsValid(avatar) then return end
        local hovered = vgui.GetHoveredPanel()
        if not IsValid(hovered) or (hovered ~= s and not hovered:HasParent(s)) then return end
        local size = avatar:GetWide()
        local ax, ay = avatar:LocalToScreen(0, 0)
        local mx, my = gui.MousePos()
        if mx < ax or mx > ax + size or my < ay or my > ay + size then return end
        local name = depositorName(row)
        if name then depositorHover = { text = name, x = ax + size / 2, y = ay - 2 } end
    end

    slot.PaintOver = function(s, sw, sh)
        hoverDepositor(s)
        local r = S(4)
        if not row.price then
            draw.RoundedBox(r, 0, 0, sw, sh, DIM)
            local tag = "Locked"
            local tx, ty = S(6), S(4)
            if IsValid(s.TopBar) then tx, ty = s.TopBar:GetPos() end
            local tagFont = Font(13)
            surface.SetFont(tagFont)
            local tw, th = surface.GetTextSize(tag)
            local padX, padY = S(10), S(4)
            draw.RoundedBox(r, tx, ty, tw + padX, th + padY, TAG_GREY)
            draw.SimpleText(tag, tagFont, tx + padX / 2 + tw / 2, ty + (th + padY) / 2, UI.TextSecondary, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            return
        end
        local over = self:WinShortfall(row.price) > 0
        local afford = balance() >= row.price
        local want = over and UI.Muted or (afford and UI.Highlight or COL_SHORT)
        priceCol.r, priceCol.g, priceCol.b = want.r, want.g, want.b
        if self.Sel and self.Sel.id == row.id then
            surface.SetDrawColor(COL_PICK.r, COL_PICK.g, COL_PICK.b, 255)
            surface.DrawOutlinedRect(0, 0, sw, sh, S(2))
        elseif over or not afford then
            draw.RoundedBox(r, 0, 0, sw, sh, DIM_SOFT)
        end
    end

    self.Slots[row.id] = slot
    self:RefreshPickTag(row.id)
    return slot
end

function PANEL:RefreshPickTag(id)
    local slot = self.Slots[id]
    if not IsValid(slot) then return end
    local picked = self.Sel ~= nil and self.Sel.id == id

    local stack = self.RowsById[id]
    if stack and stack.amount > 1 and istable(slot.Tags) then
        local plain = string.Comma(stack.amount) .. "X"
        for _, tag in ipairs(slot.Tags) do
            if tag.UGStack or tag[1] == plain then
                tag.UGStack = true
                if picked then
                    tag[1] = function() return ((self.Sel and self.Sel.id == id) and self.Sel.amount or 0) .. "/" .. string.Comma(stack.amount) end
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
                local row = self.RowsById[id]
                if row and row.amount > 1 and self.Sel then
                    return "Picked " .. self.Sel.amount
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

function PANEL:ButtonState()
    if not withdrawalsOpen() then return "Withdrawals closed", false end
    if self.Sending then return "Withdrawing...", false, "busy" end

    local row = self:SelectedRow()
    if not row then return "Pick an item", false end

    local cost = row.price * self.Sel.amount
    if self:InPlay() then return "Finish your game first", false end
    local winShort = self:WinShortfall(cost)
    if winShort > 0 then return "Win " .. short(winShort) .. " more", false end
    if balance() < cost then return "Not enough credits", false end
    local text = "Withdraw for " .. short(cost)
    if RealTime() < lastWithdrawAt + WITHDRAW_GAP then return text, false end
    return text, true
end

function PANEL:OpenConfirm()
    local _, enabled = self:ButtonState()
    if not enabled then return end
    local row = self:SelectedRow()
    if not row then return end
    local amount = self.Sel.amount
    local cost = row.price * amount
    local name = row.name .. (amount > 1 and (" x" .. amount) or "")
    local rows = {
        { name = name, value = short(cost), col = CUI().RarityColor(row.rarityName) },
        { name = "Balance after", value = short(balance() - cost), col = UI.Muted },
    }
    local win = self:CurrentWinnings()
    if win then
        rows[#rows + 1] = { name = "Winnings after", value = short(math.max(0, win - cost)), col = UI.Muted }
    end
    local selId, selPrice, selAmount = row.id, row.price, amount
    local c = CUI().OpenConfirm(self, {
        title = "Withdraw " .. (amount > 1 and (amount .. " items") or "this item"),
        rows = rows,
        totalLabel = "You pay",
        total = fmt(cost),
        note = "The item goes straight to your unbox inventory.",
        confirmText = "Withdraw for " .. short(cost),
        sendingText = "Withdrawing...",
        errorTitle = "Withdraw did not go through",
        icon = "withdraw",
        onConfirm = function()
            if not IsValid(self) then return end
            local sel = self:SelectedRow()
            if not sel or sel.id ~= selId or sel.price ~= selPrice or self.Sel.amount ~= selAmount or not self:SendWithdraw() then
                if IsValid(self.ConfirmPanel) then self.ConfirmPanel:SetError("This item changed, check it and try again") end
            end
        end,
    })
    c.OnClosed = function()
        if not IsValid(self) then return end
        self.NoPickUntil = RealTime() + CLICK_GUARD
        if self.Sending then self.Sending = false end
    end
end

function PANEL:SendWithdraw()
    if not withdrawalsOpen() or self.Sending then return false end
    local row = self:SelectedRow()
    if not row then return false end
    local amount = self.Sel.amount
    if amount < 1 or amount > MAX_AMOUNT or amount > row.amount then return false end

    net.Start("UnifiedGambling.Credits.Withdraw")
    net.WriteUInt(row.id, 32)
    net.WriteUInt(amount, 16)
    net.WriteDouble(row.price)
    net.SendToServer()

    lastWithdrawAt = RealTime()
    self.Sending = true
    self.SendingUntil = RealTime() + SEND_TIMEOUT
    self.SentName = row.name .. (amount > 1 and (" x" .. amount) or "")
    return true
end

function PANEL:EmptyState()
    if not withdrawalsOpen() then
        return "Withdrawals are closed right now", "Your credits are safe, check back soon"
    end
    if not self.Rows then
        if self.PageFailed then return "Could not load the pool", "The server did not answer", false, true end
        return "Loading the pool", nil, true
    end
    if #self.Rows > 0 then return nil end
    if self.Fresh then return "Loading the pool", nil, true end
    if self.TypeFilter ~= 0 or self.SearchText ~= "" then
        return "No matches", "Try another filter or search"
    end
    return "The pool is empty right now", "Items show up here as soon as players deposit them"
end

function PANEL:Think()
    local now = RealTime()

    if self.Sending and now >= self.SendingUntil then
        self.Sending = false
        self:Refresh()
    end

    local open = withdrawalsOpen()
    if open ~= self.WasOpen then
        self.WasOpen = open
        self.Scroll:SetVisible(open)
        if open then self:Refresh() else self:ClearSelection() end
    end

    if self.SearchDueAt and now >= self.SearchDueAt then
        self.SearchDueAt = nil
        if self.PendingSearch ~= self.SearchText then
            self.SearchText = self.PendingSearch or ""
            self:ResetQuery()
        end
    end

    self:PumpPages(now, open)

    local showHelp = self:CurrentWinnings() ~= nil and self.WinHelpX ~= nil
    if self.WinHelp:IsVisible() ~= showHelp then self.WinHelp:SetVisible(showHelp) end
    if showHelp then self.WinHelp:SetPos(math.floor(self.WinHelpX), math.floor(self.TitleRow:GetTall() / 2 - self.WinHelp:GetTall() / 2)) end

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
    self:Refresh()
end

function PANEL:OnSwitchedFrom()
    if IsValid(self.ConfirmPanel) and not self.Sending then self.ConfirmPanel:Remove() end
    if IsValid(self.InspectPanel) then self.InspectPanel:Remove() end
    if IsValid(self.TileMenu) then self.TileMenu:Remove() end
end

function PANEL:OnCurrencyChanged(mode)
    if mode ~= "credits" then
        self:ClearSelection()
        if IsValid(self.ConfirmPanel) and not self.Sending then self.ConfirmPanel:Remove() end
        if IsValid(self.InspectPanel) then self.InspectPanel:Remove() end
        if IsValid(self.TileMenu) then self.TileMenu:Remove() end
        return
    end
    if self:IsVisible() then self:Refresh() end
end

function PANEL:Paint(w, h)
    XeninUI:DrawRoundedBox(S(6), 0, 0, w, h, XeninUI.Theme.Background)

    local title, sub, loading = self:EmptyState()
    if not title then return end
    local cx, cy = self:StateCentre()
    CUI().DrawState(cx, cy, title, sub, loading)
end

function PANEL:OnRemove()
    if IsValid(self.InspectPanel) then self.InspectPanel:Remove() end
    if IsValid(self.TileMenu) then self.TileMenu:Remove() end
    hook.Remove("UnifiedGambling.Credits.PoolPageReceived", self)
    hook.Remove("UnifiedGambling.Credits.ResultReceived", self)
    hook.Remove("UnifiedGambling.CreditsChanged", self)
end

vgui.Register("UnifiedGambling.Credits.WithdrawPage", PANEL, "XeninUI.Panel")

