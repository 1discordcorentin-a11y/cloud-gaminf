-- oink.industries
-- lua source: addons/mutiny/lua/dupemarketplace/ui/browse_all.lua
local PANEL = {}
local UI = DupeMarket.UI

local SORT_OPTIONS = {
	{key = "newest", label = "Newest"},
	{key = "oldest", label = "Oldest"},
	{key = "priceasc", label = "Price: Low to High"},
	{key = "pricedesc", label = "Price: High to Low"},
	{key = "sales", label = "Most Sold"},
	{key = "rating", label = "Highest Rated"},
	{key = "trending", label = "Trending"},
}

local function sortLabel(key)
	for _, v in ipairs(SORT_OPTIONS) do
		if v.key == key then return v.label end
	end
	return "Newest"
end

local function makeTextBox(parent, placeholder, numeric)
	local box = parent:Add("DTextEntry")
	box:SetFont("DupeMarket.14")
	box:SetTextColor(UI.Colors.TextPrimary)
	box:SetCursorColor(UI.Colors.TextPrimary)
	box:SetPlaceholderText(placeholder or "")
	if numeric then box:SetNumeric(true) end
	box.Paint = function(pnl, w, h)
		XeninUI:DrawRoundedBox(UI.R.Card, 0, 0, w, h, XeninUI.Theme.Navbar)
		pnl:DrawTextEntryText(pnl:GetTextColor(), pnl:GetHighlightColor(), pnl:GetCursorColor())
		UI.DrawPlaceholder(pnl, w, h, pnl:GetPlaceholderText() or "", "DupeMarket.14", UI.Scale(8))
	end
	return box
end

local function makeDropdownBtn(parent, getLabel, openFn)
	local btn = parent:Add("DButton")
	btn:SetText("")
	btn.Paint = function(pnl, w, h)
		local hover = UI.UpdateHover(pnl)
		XeninUI:DrawRoundedBox(UI.R.Card, 0, 0, w, h, XeninUI.Theme.Navbar)
		if hover > 0.01 then
			XeninUI:DrawRoundedBox(UI.R.Card, 0, 0, w, h, ColorAlpha(color_white, UI.HoverAlpha * hover))
		end
		local cw = UI.Scale(8)
		local ch = UI.Scale(5)
		draw.SimpleText(UI.FitText(getLabel() or "", "DupeMarket.14", w - UI.Scale(28) - cw), "DupeMarket.14", UI.Scale(12), h / 2, UI.Colors.TextPrimary, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		UI.DrawChevron(w - UI.Scale(12) - cw, math.floor(h / 2 - ch / 2), cw, ch, "down", UI.Colors.Muted)
	end
	btn.DoClick = openFn
	return btn
end

local function makeChip(parent, label, onClick)
	local btn = parent:Add("DButton")
	btn:SetText("")
	btn.Active = false
	btn.Paint = function(pnl, w, h)
		local hover = UI.UpdateHover(pnl)
		local r = UI.Radius(UI.R.Pill, h)
		XeninUI:DrawRoundedBox(r, 0, 0, w, h, pnl.Active and UI.Colors.RowHover or XeninUI.Theme.Navbar)
		if hover > 0.01 then
			XeninUI:DrawRoundedBox(r, 0, 0, w, h, ColorAlpha(color_white, UI.HoverAlpha * hover))
		end
		draw.SimpleText(label, "DupeMarket.14", w / 2, h / 2, pnl.Active and UI.Colors.Green or UI.Colors.TextPrimary, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	btn.DoClick = onClick
	return btn
end

local function makePagerBtn(parent, label, dir, isEnabled, onClick)
	local btn = parent:Add("DButton")
	btn:SetText("")
	btn.Paint = function(pnl, w, h)
		local enabled = isEnabled()
		local hover = UI.UpdateHover(pnl)
		XeninUI:DrawRoundedBox(UI.R.Card, 0, 0, w, h, enabled and XeninUI.Theme.Navbar or ColorAlpha(XeninUI.Theme.Navbar, 100))
		if enabled and hover > 0.01 then
			XeninUI:DrawRoundedBox(UI.R.Card, 0, 0, w, h, ColorAlpha(color_white, UI.HoverAlpha * hover))
		end
		local col = enabled and UI.Colors.TextPrimary or UI.Colors.SubMuted
		surface.SetFont("DupeMarket.16")
		local tw = surface.GetTextSize(label)
		local cw = UI.Scale(6)
		local ch = UI.Scale(10)
		local gap = UI.Scale(8)
		local x = math.floor((w - tw - cw - gap) / 2)
		if dir == "left" then
			UI.DrawChevron(x, math.floor(h / 2 - ch / 2), cw, ch, "left", col)
			draw.SimpleText(label, "DupeMarket.16", x + cw + gap, h / 2, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		else
			draw.SimpleText(label, "DupeMarket.16", x, h / 2, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			UI.DrawChevron(x + tw + gap, math.floor(h / 2 - ch / 2), cw, ch, "right", col)
		end
	end
	btn.DoClick = onClick
	return btn
end

function PANEL:Init()
	DupeMarket.BrowseAllPanel = self

	self.Filters = {
		search = "",
		sort = "newest",
		seller_steamid = "",
		seller_name = "",
		min_price = 0,
		max_price = 0,
		rentable_only = false,
	}
	self.Page = 1
	self.PerPage = 60
	self.Total = 0
	self.Listings = {}
	self.Loading = false
	self.LoadFailed = false

	self:DockPadding(UI.Scale(16), UI.Scale(8), UI.Scale(16), UI.Scale(16))

	self.TopBar = UI.PageHeader(self, "Browse All", "Filter every dupe on the market")

	self:BuildFilterBar()

	self.Footer = self:Add("DPanel")
	self.Footer:Dock(BOTTOM)
	self.Footer:SetTall(UI.Scale(48))
	self.Footer:DockPadding(0, UI.Scale(8), 0, UI.Scale(8))
	self.Footer.Paint = function() end
	self:BuildFooter()

	self.Scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
	self.Scroll:Dock(FILL)

	self.Grid = self.Scroll:Add("DPanel")
	self.Grid:Dock(TOP)
	self.Grid:SetTall(0)
	self.Grid.Paint = function() end

	local retryClick = function(_, mc)
		if mc == MOUSE_LEFT and self.LoadFailed then
			self:Refresh(false)
		end
	end
	self.Scroll.OnMousePressed = retryClick
	self.Grid.OnMousePressed = retryClick

	hook.Add("DupeMarket.BrowseReceived", self, function(s, listings, total, page, perPage)
		if not IsValid(s) then return end
		UI.EndRequest(s)
		s.Listings = listings
		s.Total = total
		s.Page = page
		s.PerPage = perPage
		s:RebuildGrid()
		s:UpdateFooter()
		s:UpdateTotalLabel()
	end)

	hook.Add("DupeMarket.SellersReceived", self, function(s)
		if not IsValid(s) then return end
		local dd = UI.ActiveDropdown
		if IsValid(dd) and dd.SellerList then
			dd:SetItems(s:BuildSellerItems(), "No sellers found")
		end
	end)

	hook.Add("DupeMarket.DeleteListingResult", self, function(s, success)
		if not IsValid(s) or not success then return end
		if s.HasLoaded then s:Refresh(false) end
	end)

	if not DupeMarket.CachedSellers then
		net.Start("DupeMarket.RequestSellers")
		net.SendToServer()
	end
end

function PANEL:BuildFilterBar()
	local gap = UI.Scale(8)

	self.FilterBar = self:Add("DPanel")
	self.FilterBar:Dock(TOP)
	self.FilterBar:SetTall(UI.Scale(54))
	self.FilterBar:DockPadding(0, UI.Scale(8), 0, UI.Scale(8))
	self.FilterBar.Paint = function() end

	self.SearchBox = makeTextBox(self.FilterBar, "Search dupes or sellers")
	self.SearchBox:Dock(LEFT)
	self.SearchBox:DockMargin(0, 0, gap, 0)
	self.SearchBox.OnEnter = function(pnl)
		self.Filters.search = pnl:GetValue()
		self:Refresh()
	end

	self.SortBtn = makeDropdownBtn(self.FilterBar, function()
		return "Sort: " .. sortLabel(self.Filters.sort)
	end, function(btn)
		local items = {}
		for _, v in ipairs(SORT_OPTIONS) do
			local key = v.key
			items[#items + 1] = {text = v.label, onSelect = function()
				if not IsValid(self) then return end
				self.Filters.sort = key
				self:Refresh()
			end}
		end
		UI.Dropdown(btn, {items = items})
	end)
	self.SortBtn:Dock(LEFT)
	self.SortBtn:DockMargin(0, 0, gap, 0)

	self.SellerBtn = makeDropdownBtn(self.FilterBar, function()
		if self.Filters.seller_steamid ~= "" and self.Filters.seller_name ~= "" then
			return "Seller: " .. self.Filters.seller_name
		end
		return "All Sellers"
	end, function(btn)
		self:OpenSellerMenu(btn)
	end)
	self.SellerBtn:Dock(LEFT)
	self.SellerBtn:DockMargin(0, 0, gap, 0)

	self.MinPriceBox = makeTextBox(self.FilterBar, "Min $", true)
	self.MinPriceBox:Dock(LEFT)
	self.MinPriceBox:DockMargin(0, 0, UI.Scale(6), 0)
	self.MinPriceBox.OnLoseFocus = function(pnl)
		local newVal = tonumber(pnl:GetValue()) or 0
		if newVal ~= self.Filters.min_price then
			self.Filters.min_price = newVal
			self:Refresh()
		end
	end
	self.MinPriceBox.OnEnter = function(pnl)
		self.Filters.min_price = tonumber(pnl:GetValue()) or 0
		self:Refresh()
	end

	self.MaxPriceBox = makeTextBox(self.FilterBar, "Max $", true)
	self.MaxPriceBox:Dock(LEFT)
	self.MaxPriceBox:DockMargin(0, 0, gap, 0)
	self.MaxPriceBox.OnLoseFocus = function(pnl)
		local newVal = tonumber(pnl:GetValue()) or 0
		if newVal ~= self.Filters.max_price then
			self.Filters.max_price = newVal
			self:Refresh()
		end
	end
	self.MaxPriceBox.OnEnter = function(pnl)
		self.Filters.max_price = tonumber(pnl:GetValue()) or 0
		self:Refresh()
	end

	self.RentChip = makeChip(self.FilterBar, "Rentable", function()
		self.Filters.rentable_only = not self.Filters.rentable_only
		self.RentChip.Active = self.Filters.rentable_only
		self:Refresh()
	end)
	self.RentChip:Dock(LEFT)
	self.RentChip:DockMargin(0, 0, gap, 0)

	self.ResetBtn = makeChip(self.FilterBar, "Reset", function()
		self:ResetFilters()
	end)
	self.ResetBtn:Dock(RIGHT)

	self.FilterBar.PerformLayout = function(_, w)
		local inner = w
		local resetW = UI.Scale(70)
		local chipW = UI.Scale(96)
		local priceW = math.Clamp(math.floor(w * 0.07), UI.Scale(56), UI.Scale(90))
		local margins = gap * 5 + UI.Scale(6)
		local flex = inner - resetW - chipW - priceW * 2 - margins
		self.SearchBox:SetWide(math.Clamp(math.floor(flex * 0.36), UI.Scale(120), UI.Scale(240)))
		self.SortBtn:SetWide(math.Clamp(math.floor(flex * 0.30), UI.Scale(110), UI.Scale(210)))
		self.SellerBtn:SetWide(math.Clamp(math.floor(flex * 0.34), UI.Scale(120), UI.Scale(230)))
		self.MinPriceBox:SetWide(priceW)
		self.MaxPriceBox:SetWide(priceW)
		self.RentChip:SetWide(chipW)
		self.ResetBtn:SetWide(resetW)
	end
end

function PANEL:BuildSellerItems()
	local items = {}
	items[#items + 1] = {text = "All Sellers", onSelect = function()
		if not IsValid(self) then return end
		self.Filters.seller_steamid = ""
		self.Filters.seller_name = ""
		self:Refresh()
	end}
	for _, s in ipairs(DupeMarket.CachedSellers or {}) do
		local label = string.format("%s  (%d)", s.seller_name or "Unknown", tonumber(s.listing_count) or 0)
		items[#items + 1] = {text = label, onSelect = function()
			if not IsValid(self) then return end
			self.Filters.seller_steamid = s.seller_steamid
			self.Filters.seller_name = s.seller_name or ""
			self:Refresh()
		end}
	end
	return items
end

function PANEL:OpenSellerMenu(anchor)
	local loaded = DupeMarket.CachedSellers and #DupeMarket.CachedSellers > 0
	if not loaded then
		net.Start("DupeMarket.RequestSellers")
		net.SendToServer()
	end
	local dd = UI.Dropdown(anchor, {
		items = loaded and self:BuildSellerItems() or {},
		search = true,
		searchText = "Search sellers",
		emptyText = loaded and "No sellers found" or "Loading sellers",
	})
	dd.SellerList = true
end

function PANEL:BuildFooter()
	self.Footer:Clear()

	self.PrevBtn = makePagerBtn(self.Footer, "Previous", "left", function()
		return self.Page > 1 and not self.Loading
	end, function()
		if self.Loading then return end
		if self.Page <= 1 then return end
		self.Page = self.Page - 1
		self:Refresh(false)
	end)
	self.PrevBtn:Dock(LEFT)
	self.PrevBtn:SetWide(UI.Scale(110))

	self.NextBtn = makePagerBtn(self.Footer, "Next", "right", function()
		local maxPage = math.max(1, math.ceil(self.Total / math.max(self.PerPage, 1)))
		return self.Page < maxPage and not self.Loading
	end, function()
		if self.Loading then return end
		local maxPage = math.max(1, math.ceil(self.Total / math.max(self.PerPage, 1)))
		if self.Page >= maxPage then return end
		self.Page = self.Page + 1
		self:Refresh(false)
	end)
	self.NextBtn:Dock(RIGHT)
	self.NextBtn:SetWide(UI.Scale(110))

	self.PageLbl = self.Footer:Add("DPanel")
	self.PageLbl:Dock(FILL)
	self.PageLbl:SetPaintBackground(false)
	self.PageLbl.Parts = {}
	self.PageLbl.Paint = function(s, w, h)
		if #s.Parts == 0 then return end
		local tw = UI.MetaWide(s.Parts)
		UI.Meta(math.floor((w - tw) / 2), h / 2, s.Parts, "DupeMarket.14", UI.Colors.TextSecondary)
	end
end

function PANEL:UpdateFooter()
	if not IsValid(self.PageLbl) then return end
	local maxPage = math.max(1, math.ceil(self.Total / math.max(self.PerPage, 1)))
	local from = self.Total == 0 and 0 or math.min((self.Page - 1) * self.PerPage + 1, self.Total)
	local to = math.min(self.Page * self.PerPage, self.Total)
	self.PageLbl.Parts = {
		string.format("Showing %d-%d of %d", from, to, self.Total),
		string.format("Page %d of %d", math.min(self.Page, maxPage), maxPage),
	}
end

function PANEL:UpdateTotalLabel()
	if not IsValid(self.TopBar) then return end
	self.TopBar.Subtitle = self.Total == 1 and "1 listing matches your filters" or self.Total .. " listings match your filters"
end

function PANEL:ResetFilters()
	self.Filters = {
		search = "",
		sort = "newest",
		seller_steamid = "",
		seller_name = "",
		min_price = 0,
		max_price = 0,
		rentable_only = false,
	}
	if IsValid(self.SearchBox) then self.SearchBox:SetValue("") end
	if IsValid(self.MinPriceBox) then self.MinPriceBox:SetValue("") end
	if IsValid(self.MaxPriceBox) then self.MaxPriceBox:SetValue("") end
	if IsValid(self.RentChip) then self.RentChip.Active = false end
	self:Refresh()
end

function PANEL:ApplyFilters(opts)
	opts = opts or {}
	if opts.search ~= nil then
		self.Filters.search = opts.search
		if IsValid(self.SearchBox) then self.SearchBox:SetValue(opts.search) end
	end
	if opts.sort ~= nil then self.Filters.sort = opts.sort end
	if opts.seller_steamid ~= nil then
		self.Filters.seller_steamid = opts.seller_steamid
		self.Filters.seller_name = opts.seller_name or ""
	end
	if opts.rentable_only ~= nil then
		self.Filters.rentable_only = opts.rentable_only
		if IsValid(self.RentChip) then self.RentChip.Active = opts.rentable_only end
	end
	self.HasLoaded = true
	self:Refresh()
end

function PANEL:Refresh(resetPage)
	if resetPage ~= false then
		self.Page = 1
		if IsValid(self.Scroll) and self.Scroll.GetVBar then
			local bar = self.Scroll:GetVBar()
			if IsValid(bar) then bar:SetScroll(0) end
		end
	end

	UI.BeginRequest(self, "DupeMarket.BrowseRetry", function()
		net.Start("DupeMarket.RequestBrowse")
		net.WriteString(self.Filters.search or "")
		net.WriteString(self.Filters.sort or "newest")
		net.WriteString(self.Filters.seller_steamid or "")
		net.WriteUInt(math.max(self.Filters.min_price or 0, 0), 32)
		net.WriteUInt(math.max(self.Filters.max_price or 0, 0), 32)
		net.WriteBool(self.Filters.rentable_only and true or false)
		net.WriteUInt(math.max(self.Page, 1), 16)
		net.WriteUInt(self.PerPage, 8)
		net.SendToServer()
	end)
end

function PANEL:RebuildGrid()
	self.Grid:Clear()

	local listings = self.Listings or {}
	if #listings == 0 then
		self.Grid:SetTall(0)
		return
	end

	local gap = UI.Scale(12)
	local availW = math.max(self.Scroll:GetWide(), UI.Scale(600)) - gap
	local minCardW = UI.Scale(200)
	local cols = math.max(2, math.floor((availW + gap) / (minCardW + gap)))
	local cardW = math.floor((availW - gap * (cols - 1)) / cols)
	local cardH = math.floor(cardW * DupeMarket.CardAspect)
	local rows = math.ceil(#listings / cols)
	local gridH = math.max(0, rows * (cardH + gap) - gap)

	self.Grid:DockMargin(0, UI.Scale(12), 0, 0)
	self.Grid:SetTall(gridH + UI.Scale(12))

	for i, listing in ipairs(listings) do
		local col = (i - 1) % cols
		local rowIdx = math.floor((i - 1) / cols)
		local card = self.Grid:Add("DupeMarket.ShopCard")
		card:SetSize(cardW, cardH)
		card:SetPos(col * (cardW + gap), rowIdx * (cardH + gap))
		card:SetListing(listing)
	end
end

function PANEL:PerformLayout(w)
	if IsValid(self.Grid) and self.Listings and #self.Listings > 0 and self.LastGridWidth ~= w then
		self.LastGridWidth = w
		self:RebuildGrid()
	end
end

function PANEL:OnSwitchedTo()
	if not self.HasLoaded then
		self.HasLoaded = true
		self:Refresh()
	end
end

function PANEL:OnMousePressed(mc)
	if mc == MOUSE_LEFT and self.LoadFailed then
		self:Refresh(false)
	end
end

function PANEL:OnRemove()
	if DupeMarket.BrowseAllPanel == self then
		DupeMarket.BrowseAllPanel = nil
	end
end

function PANEL:Paint(w, h)
	if UI.PaintPanelState(self, w, h) then return end
	if self.HasLoaded and #self.Listings == 0 then
		UI.DrawStateText(w, h, "No listings match your filters")
	end
end

vgui.Register("DupeMarket.BrowseAll", PANEL, "XeninUI.Panel")

