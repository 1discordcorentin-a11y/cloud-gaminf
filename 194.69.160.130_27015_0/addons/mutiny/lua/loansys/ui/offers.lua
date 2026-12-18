-- oink.industries
-- lua source: addons/mutiny/lua/loansys/ui/offers.lua
local PANEL = {}
local UI = LoanSys.UI

function PANEL:Init()
	self.Mode = "incoming"
	self.IncomingList = nil
	self.OutgoingList = nil

	local s = UI.S

	self.Head = UI.PageHeader(self, "Offers", "Loan offers waiting on a decision")
	self.Head:Dock(TOP)
	self.Head:DockMargin(s(18), s(16), s(18), s(12))
	self.Head:SetTall(s(52))

	self.Tabs = self:Add("Panel")
	self.Tabs:Dock(TOP)
	self.Tabs:DockMargin(s(18), 0, s(18), s(10))
	self.Tabs:SetTall(s(38))
	self.Tabs.Paint = function() end

	self.IncomingTab = UI.Tab(self.Tabs, "Sent to me (0)")
	self.OutgoingTab = UI.Tab(self.Tabs, "Sent by me (0)")
	self.IncomingTab.Selected = true
	self.IncomingTab.DoClick = function() self:SetMode("incoming") end
	self.OutgoingTab.DoClick = function() self:SetMode("outgoing") end

	self.Scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
	self.Scroll:Dock(FILL)
	self.Scroll:DockMargin(s(18), 0, s(18), s(16))

	self.ListCanvas = self.Scroll:Add("Panel")
	self.ListCanvas:Dock(TOP)
	self.ListCanvas:SetTall(0)
	self.ListCanvas.Paint = function() end

	hook.Add("LoanSys.OffersInReceived", self, function(p, list)
		if not IsValid(p) then return end
		p.IncomingList = list
		p.IncomingTab.Label = "Sent to me (" .. #list .. ")"
		p:CheckLoaded()
		if p.Mode == "incoming" then p:Render() end
	end)

	hook.Add("LoanSys.OffersOutReceived", self, function(p, list)
		if not IsValid(p) then return end
		p.OutgoingList = list
		p.OutgoingTab.Label = "Sent by me (" .. #list .. ")"
		p:CheckLoaded()
		if p.Mode == "outgoing" then p:Render() end
	end)

	hook.Add("LoanSys.AcceptOfferResult", self, function(p) if IsValid(p) then p:Refresh() end end)
	hook.Add("LoanSys.DeclineOfferResult", self, function(p) if IsValid(p) then p:Refresh() end end)
	hook.Add("LoanSys.CancelOfferResult", self, function(p) if IsValid(p) then p:Refresh() end end)
	hook.Add("LoanSys.CreateOfferResult", self, function(p) if IsValid(p) then p:Refresh() end end)
	hook.Add("LoanSys.OfferReceived", self, function(p) if IsValid(p) then p:Refresh() end end)

	self:Refresh()
end

function PANEL:CheckLoaded()
	if self.IncomingList and self.OutgoingList then
		UI.EndRequest(self)
	end
end

function PANEL:Refresh()
	UI.BeginRequest(self, "LoanSys.Offers.Request", function()
		net.Start("LoanSys.RequestOffersIn")
		net.SendToServer()
		net.Start("LoanSys.RequestOffersOut")
		net.SendToServer()
	end)
end

function PANEL:SetMode(mode)
	self.Mode = mode
	self.IncomingTab.Selected = mode == "incoming"
	self.OutgoingTab.Selected = mode == "outgoing"
	self:Render()
end

function PANEL:Render()
	local s = UI.S
	local list = (self.Mode == "incoming" and self.IncomingList or self.OutgoingList) or {}

	self.ListCanvas:Clear()

	local total = 0
	for _, offer in ipairs(list) do
		local cls = self.Mode == "incoming" and "LoanSys.OffersInRow" or "LoanSys.OffersOutRow"
		local row = self.ListCanvas:Add(cls)
		row:Dock(TOP)
		row:DockMargin(0, 0, s(8), s(8))
		row:SetOffer(offer)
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
		local title = self.Mode == "incoming" and "No offers for you" or "You have not sent any offers"
		local sub = self.Mode == "incoming"
			and "When someone offers you a loan it will show up here"
			or "Use Make Offer to lend money to another player"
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

vgui.Register("LoanSys.Offers", PANEL, "XeninUI.Panel")

