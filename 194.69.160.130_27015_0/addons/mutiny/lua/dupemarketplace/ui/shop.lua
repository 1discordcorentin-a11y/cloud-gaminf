-- oink.industries
-- lua source: addons/mutiny/lua/dupemarketplace/ui/shop.lua
local PANEL = {}
local UI = DupeMarket.UI

local HROW = {}

function HROW:Init()
	self.Offset = 0
	self.TargetOffset = 0
	self.MaxOffset = 0
	self.HoverAlpha = 0
	self.Dragging = false
	self.DragStartX = 0
	self.DragStartOffset = 0
	self.DragMoved = 0

	self.Canvas = self:Add("DPanel")
	self.Canvas.Paint = function() end
	self.Canvas:SetMouseInputEnabled(true)

	local function makeArrowPaint(side)
		return function(pnl, w, h)
			if self.MaxOffset <= 1 then return end
			local visible = (side == "L" and self.TargetOffset > 1) or (side == "R" and self.TargetOffset < self.MaxOffset - 1)
			if not visible then return end
			local baseA = 180 + math.floor(self.HoverAlpha * 60)
			XeninUI:DrawRoundedBox(UI.R.Card, 0, 0, w, h, ColorAlpha(UI.Colors.Well, baseA))
			local hoverAmt = UI.UpdateHover(pnl)
			if hoverAmt > 0.01 then
				XeninUI:DrawRoundedBox(UI.R.Card, 0, 0, w, h, ColorAlpha(color_white, UI.HoverAlpha * hoverAmt))
			end
			local cw, ch = UI.Scale(12), UI.Scale(20)
			UI.DrawChevron((w - cw) / 2, (h - ch) / 2, cw, ch, side == "L" and "left" or "right", color_white)
		end
	end

	self.LeftBtn = self:Add("DButton")
	self.LeftBtn:SetText("")
	self.LeftBtn:SetMouseInputEnabled(false)
	self.LeftBtn.Paint = makeArrowPaint("L")
	self.LeftBtn.DoClick = function() self:Page(-1) end

	self.RightBtn = self:Add("DButton")
	self.RightBtn:SetText("")
	self.RightBtn:SetMouseInputEnabled(false)
	self.RightBtn.Paint = makeArrowPaint("R")
	self.RightBtn.DoClick = function() self:Page(1) end
end

function HROW:OnCursorEntered()
	self:Lerp("HoverAlpha", 1)
end

function HROW:OnCursorExited()
	self:Lerp("HoverAlpha", 0)
end

function HROW:AddCard(card)
	card:SetParent(self.Canvas)
	self.Cards = self.Cards or {}
	table.insert(self.Cards, card)
	self:InvalidateLayout()
end

function HROW:Page(dir)
	local step = self:GetWide() * 0.85
	self.TargetOffset = math.Clamp(self.TargetOffset + dir * step, 0, self.MaxOffset)
end

function HROW:OnMouseWheeled(delta)
	if self.MaxOffset > 1 and (input.IsKeyDown(KEY_LSHIFT) or input.IsKeyDown(KEY_RSHIFT)) then
		self.TargetOffset = math.Clamp(self.TargetOffset - delta * UI.Scale(120), 0, self.MaxOffset)
		return
	end
	if self.ParentScroll and IsValid(self.ParentScroll) then
		self.ParentScroll:OnMouseWheeled(delta)
	end
end

function HROW:StartDrag(card)
	self.PressedCard = card
	if self.MaxOffset <= 1 then return end
	self.Dragging = true
	self.DragStartX = gui.MouseX()
	self.DragStartOffset = self.TargetOffset
	self.DragMoved = 0
	self:MouseCapture(true)
end

function HROW:OnMousePressed(mc)
	if mc ~= MOUSE_LEFT then return end
	self:StartDrag(nil)
end

function HROW:OnMouseReleased(mc)
	if mc ~= MOUSE_LEFT then return end
	local moved = self.DragMoved or 0
	local card = self.PressedCard
	self.PressedCard = nil
	if not self.Dragging then return end
	self.Dragging = false
	self:MouseCapture(false)
	if moved < 5 and IsValid(card) then
		card:DoOpen()
	end
end

function HROW:PerformLayout(w, h)
	local cardW = self.CardW or UI.Scale(190)
	local cardH = self.CardH or math.floor(cardW * DupeMarket.CardAspect)
	local gap = UI.Scale(12)
	local x = 0
	if self.Cards then
		for _, card in ipairs(self.Cards) do
			card:SetSize(cardW, cardH)
			card:SetPos(x, (h - cardH) / 2)
			x = x + cardW + gap
		end
		x = x - gap
	end
	self.ContentWidth = math.max(0, x)
	self.MaxOffset = math.max(0, self.ContentWidth - w)
	self.Canvas:SetSize(self.ContentWidth, h)

	local btnW, btnH = UI.Scale(44), math.min(h - UI.Scale(8), UI.Scale(96))
	self.LeftBtn:SetSize(btnW, btnH)
	self.LeftBtn:SetPos(UI.Scale(4), (h - btnH) / 2)
	self.RightBtn:SetSize(btnW, btnH)
	self.RightBtn:SetPos(w - btnW - UI.Scale(4), (h - btnH) / 2)
	self.LeftBtn:MoveToFront()
	self.RightBtn:MoveToFront()
end

function HROW:Think()
	if self.Dragging then
		local mx = gui.MouseX()
		local dx = mx - self.DragStartX
		self.DragMoved = math.max(self.DragMoved or 0, math.abs(dx))
		self.TargetOffset = math.Clamp(self.DragStartOffset - dx, 0, self.MaxOffset)
	end
	if math.abs(self.Offset - self.TargetOffset) > 0.5 then
		self.Offset = Lerp(FrameTime() * 12, self.Offset, self.TargetOffset)
		self.Canvas:SetPos(-self.Offset, 0)
	end
	local showL = self.MaxOffset > 1 and self.TargetOffset > 1
	local showR = self.MaxOffset > 1 and self.TargetOffset < self.MaxOffset - 1
	if IsValid(self.LeftBtn) and self.LeftBtn:IsMouseInputEnabled() ~= showL then
		self.LeftBtn:SetMouseInputEnabled(showL)
	end
	if IsValid(self.RightBtn) and self.RightBtn:IsMouseInputEnabled() ~= showR then
		self.RightBtn:SetMouseInputEnabled(showR)
	end
end

function HROW:Paint(w, h)
	local sx, sy = self:LocalToScreen(0, 0)
	render.SetScissorRect(sx, sy, sx + w, sy + h, true)
	self.ScissorActive = true
end

function HROW:PaintOver(w, h)
	if self.ScissorActive then
		render.SetScissorRect(0, 0, 0, 0, false)
		self.ScissorActive = nil
	end
end

vgui.Register("DupeMarket.HRow", HROW, "DPanel")

function PANEL:Init()
	self.SearchText = ""
	self.Categories = {}

	self:DockPadding(UI.Scale(16), UI.Scale(8), UI.Scale(16), UI.Scale(16))

	self.TopBar = UI.PageHeader(self, "Shop", "Buy or rent dupes built by other players")

	self.SearchBox = self.TopBar:Add("DTextEntry")
	self.SearchBox:Dock(RIGHT)
	self.SearchBox:DockMargin(0, UI.Scale(16), 0, UI.Scale(16))
	self.SearchBox:SetWide(UI.Scale(280))
	self.SearchBox:SetFont("DupeMarket.16")
	self.SearchBox:SetTextColor(UI.Colors.TextPrimary)
	self.SearchBox:SetCursorColor(UI.Colors.TextPrimary)
	self.SearchBox:SetTextInset(UI.Scale(14), 0)
	self.SearchBox.Paint = function(pnl, w, h)
		XeninUI:DrawRoundedBox(UI.R.Small, 0, 0, w, h, UI.Colors.Well)
		pnl:DrawTextEntryText(pnl:GetTextColor(), pnl:GetHighlightColor(), pnl:GetCursorColor())
		UI.DrawPlaceholder(pnl, w, h, "Search dupes or sellers", "DupeMarket.16", UI.Scale(14))
	end
	self.SearchBox.OnEnter = function(pnl)
		local query = pnl:GetValue()
		pnl:SetText("")
		self.SearchText = ""
		self:JumpToBrowse({search = query})
	end

	self.Scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
	self.Scroll:Dock(FILL)
	self.Scroll:DockMargin(0, 0, 0, 0)

	self.Content = self.Scroll:Add("DPanel")
	self.Content:Dock(TOP)
	self.Content:SetTall(2000)
	self.Content.Paint = function() end
	self.Content.OnMousePressed = function(_, mc)
		if mc == MOUSE_LEFT and self.LoadFailed then
			self:RequestHome()
		end
	end

	hook.Add("DupeMarket.ShopHomeReceived", self, function(self2, popular, trending, recent)
		if not IsValid(self2) then return end
		self2.Loading = false
		self2.LoadFailed = false
		timer.Remove("DupeMarket.ShopHomeRetry")
		self2:BuildCategories(popular, trending, recent)
	end)
end

local function homeSignature(popular, trending, recent)
	local parts = {}
	for _, set in ipairs({popular, trending, recent}) do
		for _, listing in ipairs(set) do
			parts[#parts + 1] = tostring(listing.id) .. ":" .. tostring(listing.price) .. ":" .. tostring(listing.rent_hourly_rate)
				.. ":" .. tostring(listing.avg_rating) .. ":" .. tostring(listing.review_count) .. ":" .. tostring(listing.name)
		end
		parts[#parts + 1] = "|"
	end
	return table.concat(parts, ",")
end

function PANEL:RequestHome()
	local cached = DupeMarket.CachedShopHome
	if cached and self.SearchText == "" then
		self.Loading = false
		self:BuildCategories(cached.p, cached.t, cached.r)
	else
		self.Loading = true
	end
	self.LoadFailed = false

	timer.Create("DupeMarket.ShopHomeRetry", 8, 2, function()
		if not IsValid(self) or not self.Loading then
			timer.Remove("DupeMarket.ShopHomeRetry")
			return
		end
		if timer.RepsLeft("DupeMarket.ShopHomeRetry") > 0 then
			net.Start("DupeMarket.RequestShopHome")
			net.WriteString(self.SearchText)
			net.SendToServer()
		else
			self.Loading = false
			self.LoadFailed = true
		end
	end)

	net.Start("DupeMarket.RequestShopHome")
	net.WriteString(self.SearchText)
	net.SendToServer()
end

function PANEL:OnMousePressed(mc)
	if mc == MOUSE_LEFT and self.LoadFailed then
		self:RequestHome()
	end
end

function PANEL:JumpToBrowse(opts)
	if not IsValid(DupeMarket.Frame) or not IsValid(DupeMarket.Frame.sidebar) then return end
	local sidebar = DupeMarket.Frame.sidebar
	for i, v in ipairs(sidebar.Sidebar) do
		if v.PanelClass == "DupeMarket.BrowseAll" then
			if IsValid(DupeMarket.BrowseAllPanel) then
				DupeMarket.BrowseAllPanel:ApplyFilters(opts or {})
			end
			sidebar:SetActive(i)
			return
		end
	end
end

function PANEL:BuildCategories(popular, trending, recent)
	local sig = homeSignature(popular, trending, recent)
	if self.ContentSig == sig then return end
	self.ContentSig = sig

	self.Content:Clear()

	local basePad = UI.Scale(16)
	local totalH = basePad
	local categories = {
		{title = "All Time Popular", data = popular, filter = "popular"},
		{title = "Trending", data = trending, filter = "trending"},
		{title = "Recently Listed", data = recent, filter = "recent"},
	}

	for _, cat in ipairs(categories) do
		if #cat.data > 0 then
			local row = self:CreateCategoryRow(cat.title, cat.data, cat.filter)
			row:SetParent(self.Content)
			row:Dock(TOP)
			row:DockMargin(0, 0, 0, 0)
			totalH = totalH + row:GetTall()
		end
	end

	if totalH <= basePad then
		self.NoResults = true
	else
		self.NoResults = false
	end

	self.Content:SetTall(totalH + UI.Scale(32))
end

function PANEL:CreateCategoryRow(title, listings, filter)
	local row = vgui.Create("DPanel")
	local cardW = UI.Scale(190)
	local cardH = math.floor(cardW * DupeMarket.CardAspect)
	local headerH = UI.Scale(30)
	row:SetTall(UI.Scale(32) + headerH + cardH)
	row.Paint = function() end

	local header = UI.SectionLabel(row, title)
	header:SetTall(headerH)
	header:DockMargin(0, UI.Scale(12), 0, 0)

	local seeAll = UI.SmallBtn(header, "See all", UI.Accent(), function()
		local sortMap = {popular = "sales", trending = "trending", recent = "newest"}
		self:JumpToBrowse({sort = sortMap[filter] or "newest", search = self.SearchText})
	end)
	seeAll:Dock(RIGHT)
	seeAll:DockMargin(0, UI.Scale(2), 0, UI.Scale(2))
	seeAll:SetWide(UI.Scale(80))

	local hrow = row:Add("DupeMarket.HRow")
	hrow:Dock(FILL)
	hrow:DockMargin(0, UI.Scale(4), 0, UI.Scale(16))
	hrow.CardW = cardW
	hrow.CardH = cardH
	hrow.ParentScroll = self.Scroll

	for _, listing in ipairs(listings) do
		local card = vgui.Create("DupeMarket.ShopCard")
		card:SetListing(listing)
		hrow:AddCard(card)
	end

	return row
end

function PANEL:OnSwitchedTo()
	self:RequestHome()
end

function PANEL:Paint(w, h)
	if UI.PaintPanelState(self, w, h) then return end
	if self.NoResults then
		UI.DrawStateText(w, h, "No listings found")
	end
end

vgui.Register("DupeMarket.Shop", PANEL, "XeninUI.Panel")

