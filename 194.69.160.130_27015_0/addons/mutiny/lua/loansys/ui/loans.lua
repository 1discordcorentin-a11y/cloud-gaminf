-- oink.industries
-- lua source: addons/mutiny/lua/loansys/ui/loans.lua
local PANEL = {}
local UI = LoanSys.UI

function PANEL:Init()
	self.IsBanned = false
	self.PendingBalance = 0
	self.Mode = "incoming"
	self.IncomingList = nil
	self.OutgoingList = nil

	local s = UI.S

	self.Head = UI.PageHeader(self, "Loans", "Money you have borrowed and money you have lent out")
	self.Head:Dock(TOP)
	self.Head:DockMargin(s(18), s(16), s(18), s(12))
	self.Head:SetTall(s(52))

	self.BanBar = self:Add("Panel")
	self.BanBar:Dock(TOP)
	self.BanBar:DockMargin(s(18), 0, s(18), 0)
	self.BanBar:SetTall(0)
	self.BanBar.Paint = function(_, w, h)
		if h <= 0 then return end
		UI.LeftStripe(w, h, UI.Red())
		draw.SimpleText("You are blacklisted from borrowing", "LoanSys.14", s(16), h / 2, UI.Red(), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	self.Tabs = self:Add("Panel")
	self.Tabs:Dock(TOP)
	self.Tabs:DockMargin(s(18), 0, s(18), s(10))
	self.Tabs:SetTall(s(38))
	self.Tabs.Paint = function() end

	self.IncomingTab = UI.Tab(self.Tabs, "Borrowed (0)")
	self.OutgoingTab = UI.Tab(self.Tabs, "Lent out (0)")
	self.IncomingTab.Selected = true
	self.IncomingTab.DoClick = function() self:SetMode("incoming") end
	self.OutgoingTab.DoClick = function() self:SetMode("outgoing") end

	self.EarningsBar = self:Add("Panel")
	self.EarningsBar:Dock(TOP)
	self.EarningsBar:DockMargin(s(18), 0, s(18), 0)
	self.EarningsBar:SetTall(0)
	self.EarningsBar.Paint = function(_, w, h)
		if h <= 0 then return end
		UI.LeftStripe(w, h, UI.Green())
		draw.SimpleText("PENDING EARNINGS", "LoanSys.14", s(16), s(14), UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		draw.SimpleText(UI.Money(self.PendingBalance), "LoanSys.28", s(16), s(30), UI.Green(), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	end

	self.WithdrawBtn = UI.Btn(self.EarningsBar, "Withdraw", UI.Green(), function(btn)
		if self.PendingBalance <= 0 then
			XeninUI:Notify("No earnings to withdraw", NOTIFY_ERROR, 3, UI.Red())
			return
		end
		btn:SetText("SENDING")
		btn:SetEnabled(false)
		timer.Simple(5, function()
			if not IsValid(btn) or btn:IsEnabled() then return end
			btn:SetText("WITHDRAW")
			btn:SetEnabled(true)
		end)
		net.Start("LoanSys.Withdraw")
		net.SendToServer()
	end)
	self.EarningsBar.PerformLayout = function(_, w, h)
		local bw, bh = s(150), s(36)
		self.WithdrawBtn:SetSize(bw, bh)
		self.WithdrawBtn:SetPos(w - bw - s(16), h / 2 - bh / 2)
	end

	self.Scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
	self.Scroll:Dock(FILL)
	self.Scroll:DockMargin(s(18), s(8), s(18), s(16))

	self.ListCanvas = self.Scroll:Add("Panel")
	self.ListCanvas:Dock(TOP)
	self.ListCanvas:SetTall(0)
	self.ListCanvas.Paint = function() end

	hook.Add("LoanSys.IncomingReceived", self, function(p, list)
		if not IsValid(p) then return end
		p.IncomingList = list
		p.IncomingTab.Label = "Borrowed (" .. #list .. ")"
		p:CheckLoaded()
		if p.Mode == "incoming" then p:Render() end
	end)

	hook.Add("LoanSys.OutgoingReceived", self, function(p, list)
		if not IsValid(p) then return end
		p.OutgoingList = list
		p.OutgoingTab.Label = "Lent out (" .. #list .. ")"
		p:CheckLoaded()
		if p.Mode == "outgoing" then p:Render() end
	end)

	hook.Add("LoanSys.BalanceReceived", self, function(p, balance)
		if not IsValid(p) then return end
		p.PendingBalance = balance
	end)

	hook.Add("LoanSys.WithdrawResult", self, function(p)
		if not IsValid(p) or not IsValid(p.WithdrawBtn) then return end
		p.WithdrawBtn:SetText("WITHDRAW")
		p.WithdrawBtn:SetEnabled(true)
		net.Start("LoanSys.RequestBalance")
		net.SendToServer()
	end)

	hook.Add("LoanSys.BanStatusReceived", self, function(p, banned)
		if not IsValid(p) then return end
		p.IsBanned = banned
		if IsValid(p.BanBar) then
			p.BanBar:SetTall(banned and s(34) or 0)
			p.BanBar:DockMargin(s(18), 0, s(18), banned and s(10) or 0)
		end
	end)

	hook.Add("LoanSys.PrepayLoanResult", self, function(p) if IsValid(p) then p:Refresh() end end)
	hook.Add("LoanSys.PayNowResult", self, function(p) if IsValid(p) then p:Refresh() end end)
	hook.Add("LoanSys.LoanUpdated", self, function(p) if IsValid(p) then p:Refresh() end end)
	hook.Add("LoanSys.AcceptOfferResult", self, function(p) if IsValid(p) then p:Refresh() end end)
	hook.Add("LoanSys.ClaimSeizureResult", self, function(p) if IsValid(p) then p:Refresh() end end)
	hook.Add("LoanSys.AdminSkipPaymentResult", self, function(p) if IsValid(p) then p:Refresh() end end)

	self:Refresh()
end

function PANEL:CheckLoaded()
	if self.IncomingList and self.OutgoingList then
		UI.EndRequest(self)
	end
end

function PANEL:Refresh()
	UI.BeginRequest(self, "LoanSys.Loans.Request", function()
		net.Start("LoanSys.RequestIncoming")
		net.SendToServer()
		net.Start("LoanSys.RequestOutgoing")
		net.SendToServer()
		net.Start("LoanSys.RequestBalance")
		net.SendToServer()
		net.Start("LoanSys.RequestBanStatus")
		net.SendToServer()
	end)
end

function PANEL:SetMode(mode)
	local s = UI.S
	self.Mode = mode
	self.IncomingTab.Selected = mode == "incoming"
	self.OutgoingTab.Selected = mode == "outgoing"

	local show = mode == "outgoing"
	self.EarningsBar:SetTall(show and s(70) or 0)
	self.EarningsBar:DockMargin(s(18), 0, s(18), show and s(10) or 0)

	self:Render()
end

function PANEL:Render()
	local s = UI.S
	local list = (self.Mode == "incoming" and self.IncomingList or self.OutgoingList) or {}

	self.ListCanvas:Clear()

	local total = 0
	for _, loan in ipairs(list) do
		local cls = self.Mode == "incoming" and "LoanSys.IncomingRow" or "LoanSys.OutgoingRow"
		local row = self.ListCanvas:Add(cls)
		row:Dock(TOP)
		row:DockMargin(0, 0, s(8), s(8))
		row:SetLoan(loan)
		total = total + row:GetTall() + s(8)
	end
	self.ListCanvas:SetTall(total)
end

function PANEL:OnSwitchedTo()
	self:Refresh()
end

function PANEL:OnMousePressed()
	if self.LoadFailed then
		self:Refresh()
	end
end

function PANEL:Paint(w, h)
	local s = UI.S
	local list = self.Mode == "incoming" and self.IncomingList or self.OutgoingList

	if not list then
		UI.PaintPanelState(self, w, h)
		return
	end

	if #list == 0 then
		local title = self.Mode == "incoming" and "You have no loans" or "You have not lent anything out"
		local sub = self.Mode == "incoming"
			and "Accept an offer from the Offers tab to borrow money"
			or "Use Make Offer to lend money and earn interest"
		draw.SimpleText(title, "LoanSys.20", w / 2, h / 2 - s(12), UI.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText(sub, "LoanSys.14", w / 2, h / 2 + s(12), UI.Dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
end

function PANEL:PerformLayout(w, h)
	local s = UI.S
	local tw = (self.Tabs:GetWide() - s(8)) / 2
	self.IncomingTab:SetPos(0, 0)
	self.IncomingTab:SetSize(tw, s(38))
	self.OutgoingTab:SetPos(tw + s(8), 0)
	self.OutgoingTab:SetSize(tw, s(38))
end

vgui.Register("LoanSys.Loans", PANEL, "XeninUI.Panel")

