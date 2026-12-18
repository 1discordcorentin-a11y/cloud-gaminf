-- oink.industries
-- lua source: addons/mutiny/lua/dupemarketplace/ui/myshop.lua
local PANEL = {}

local UI = DupeMarket.UI

function PANEL:Init()
	self.PendingBalance = 0
	self.IsBanned = false
	self.BanReason = ""
	self.BanExpires = 0

	self:DockPadding(UI.Scale(16), UI.Scale(8), UI.Scale(16), UI.Scale(16))

	self.TopBar = UI.PageHeader(self, "My Listings", "Manage the dupes you sell")

	self.CreateBtn = UI.SolidBtn(self.TopBar, "Create listing", XeninUI.Theme.Green, function()
		if self.IsBanned then
			local days = math.max(1, math.ceil((self.BanExpires - os.time()) / 86400))
			XeninUI:Notify("You are banned from posting for " .. days .. " more day(s): " .. self.BanReason, NOTIFY_ERROR, 8, XeninUI.Theme.Red)
			return
		end
		vgui.Create("DupeMarket.CreateListing")
	end)
	self.CreateBtn:Dock(RIGHT)
	self.CreateBtn:DockMargin(0, UI.Scale(16), 0, UI.Scale(16))
	self.CreateBtn:SetWide(UI.Scale(160))

	self.BanBar = self:Add("DPanel")
	self.BanBar:Dock(TOP)
	self.BanBar:DockMargin(0, 0, 0, 0)
	self.BanBar:SetTall(0)
	self.BanBar.Paint = function(pnl, w, h)
		if h == 0 then return end
		XeninUI:DrawRoundedBox(UI.R.Card, 0, 0, w, h, UI.Colors.RedDark)
		local days = math.max(1, math.ceil((self.BanExpires - os.time()) / 86400))
		local txt = "You are banned from posting for " .. days .. " day(s): " .. self.BanReason
		draw.SimpleText(UI.FitText(txt, "DupeMarket.14", w - UI.Scale(28)), "DupeMarket.14", UI.Scale(14), h / 2, Color(255, 150, 150), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	self.EarningsBar = self:Add("DPanel")
	self.EarningsBar:Dock(TOP)
	self.EarningsBar:DockMargin(0, 0, 0, UI.Scale(10))
	self.EarningsBar:SetTall(UI.Scale(60))
	self.EarningsBar.Paint = function(pnl, w, h)
		XeninUI:DrawRoundedBox(UI.R.Card, 0, 0, w, h, XeninUI.Theme.Navbar)
		UI.DrawKickerValue(UI.Scale(16), UI.Scale(10), "Earnings to withdraw", UI.Money(self.PendingBalance), "DupeMarket.20", UI.Colors.Green)
		local cutText = "You keep " .. math.floor(DupeMarket.Config.SellerCut * 100) .. "% of every sale"
		draw.SimpleText(cutText, "DupeMarket.14", w - UI.Scale(156), h / 2, UI.Colors.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end

	self.WithdrawBtn = UI.SolidBtn(self.EarningsBar, "Withdraw", XeninUI.Theme.Green, function()
		if self.PendingBalance <= 0 then
			XeninUI:Notify("No earnings to withdraw", NOTIFY_ERROR, 3, XeninUI.Theme.Red)
			return
		end
		net.Start("DupeMarket.Withdraw")
		net.SendToServer()
	end)
	self.WithdrawBtn:Dock(RIGHT)
	self.WithdrawBtn:DockMargin(0, UI.Scale(12), UI.Scale(12), UI.Scale(12))
	self.WithdrawBtn:SetWide(UI.Scale(130))
	self.WithdrawBtn.Think = function(btn)
		local kind = self.PendingBalance > 0 and "confirm" or "disabled"
		if btn.Kind ~= kind then btn:SetKind(kind) end
	end

	self.Scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
	self.Scroll:Dock(FILL)
	self.Scroll:DockMargin(0, 0, 0, 0)

	local retry = function(_, mc)
		if mc == MOUSE_LEFT and self.LoadFailed then
			self:OnSwitchedTo()
		end
	end
	self.Scroll.OnMousePressed = retry
	local canvas = self.Scroll:GetChildren()[1]
	if IsValid(canvas) then
		canvas.OnMousePressed = retry
	end

	self.Rows = {}

	hook.Add("DupeMarket.MyListingsReceived", self, function(s, listings)
		if not IsValid(s) then return end
		s:Populate(listings)
	end)

	hook.Add("DupeMarket.BalanceReceived", self, function(s, balance)
		if not IsValid(s) then return end
		s.PendingBalance = balance
	end)

	hook.Add("DupeMarket.DeleteListingResult", self, function(s, success)
		if not IsValid(s) then return end
		if success then s:OnSwitchedTo() end
	end)

	hook.Add("DupeMarket.UploadResult", self, function(s, success)
		if not IsValid(s) then return end
		if success then s:OnSwitchedTo() end
	end)

	hook.Add("DupeMarket.EditListingResult", self, function(s, success)
		if not IsValid(s) then return end
		if success then s:OnSwitchedTo() end
	end)

	hook.Add("DupeMarket.SetListedResult", self, function(s, success)
		if not IsValid(s) then return end
		if success then s:OnSwitchedTo() end
	end)

	hook.Add("DupeMarket.ReplaceFileResult", self, function(s, success)
		if not IsValid(s) then return end
		if success then s:OnSwitchedTo() end
	end)

	hook.Add("DupeMarket.ListingStatusUpdate", self, function(s)
		if not IsValid(s) then return end
		s:OnSwitchedTo()
	end)

	hook.Add("DupeMarket.BanStatusReceived", self, function(s, banned, reason, expiresAt)
		if not IsValid(s) then return end
		s.IsBanned = banned
		s.BanReason = reason or ""
		s.BanExpires = expiresAt or 0
		if IsValid(s.BanBar) then
			s.BanBar:SetTall(banned and UI.Scale(36) or 0)
			s.BanBar:DockMargin(0, 0, 0, banned and UI.Scale(8) or 0)
		end
	end)
end

function PANEL:Populate(listings)
	UI.EndRequest(self)
	self.Rows = {}

	for _, v in pairs(self.Scroll:GetChildren()[1]:GetChildren()) do
		v:Remove()
	end

	local maxListings = DupeMarket.GetMaxListingsForPlayer and DupeMarket:GetMaxListingsForPlayer(LocalPlayer()) or DupeMarket.Config.MaxActiveListings

	local liveCount = 0
	for _, listing in ipairs(listings) do
		local status = listing.status or "approved"
		if tonumber(listing.delisted) ~= 1 and (status == "approved" or status == "pending") then
			liveCount = liveCount + 1
		end
	end
	self.TopBar.Subtitle = liveCount .. " of " .. maxListings .. " listing slots used"

	if #listings == 0 then
		self.Empty = true
		return
	end

	self.Empty = false

	for _, listing in ipairs(listings) do
		local row = self.Scroll:Add("DupeMarket.MyShopRow")
		self.Rows[#self.Rows + 1] = row
		row:Dock(TOP)
		row:DockMargin(0, 0, 0, UI.Scale(8))
		row:SetTall(UI.Scale(72))
		row:SetListing(listing)
	end
end

function PANEL:OnSwitchedTo()
	if DupeMarket.CachedMyListings and #DupeMarket.CachedMyListings > 0 then
		self:Populate(DupeMarket.CachedMyListings)
		net.Start("DupeMarket.RequestMyListings")
		net.SendToServer()
	else
		self.Empty = false
		UI.BeginRequest(self, "DupeMarket.MyShopRetry", function()
			net.Start("DupeMarket.RequestMyListings")
			net.SendToServer()
		end)
	end

	net.Start("DupeMarket.RequestBalance")
	net.SendToServer()

	net.Start("DupeMarket.RequestBanStatus")
	net.SendToServer()
end

function PANEL:Paint(w, h)
	if UI.PaintPanelState(self, w, h) then return end
	if self.Empty then
		UI.DrawStateText(w, h, "You haven't created any listings yet")
	end
end

function PANEL:OnMousePressed(mc)
	if mc == MOUSE_LEFT and self.LoadFailed then
		self:OnSwitchedTo()
	end
end

vgui.Register("DupeMarket.MyShop", PANEL, "XeninUI.Panel")

