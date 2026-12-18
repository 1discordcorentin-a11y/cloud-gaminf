-- oink.industries
-- lua source: addons/mutiny/lua/dupemarketplace/ui/purchases.lua
local PANEL = {}

local UI = DupeMarket.UI

function PANEL:Init()
	self:DockPadding(UI.Scale(16), UI.Scale(8), UI.Scale(16), UI.Scale(16))

	self.TopBar = UI.PageHeader(self, "My Purchases", "Also in your dupe tool under Marketplace Dupes")

	self.Scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
	self.Scroll:Dock(FILL)
	self.Scroll:DockMargin(0, UI.Scale(4), 0, 0)

	local function WrapRetryClick(pnl)
		if not IsValid(pnl) then return end
		local oldPress = pnl.OnMousePressed
		pnl.OnMousePressed = function(s, mc)
			if mc == MOUSE_LEFT and self.LoadFailed then
				self:RequestPurchases()
				return
			end
			if oldPress then return oldPress(s, mc) end
		end
	end

	WrapRetryClick(self.Scroll)
	WrapRetryClick(self.Scroll:GetChildren()[1])

	self.Rows = {}

	hook.Add("DupeMarket.PurchasesReceived", self, function(self2, purchases)
		if not IsValid(self2) then return end
		self2:Populate(purchases)
	end)

	hook.Add("DupeMarket.SpawnResult", self, function(self2, success)
		if not IsValid(self2) then return end
		if not success then return end
		net.Start("DupeMarket.RequestPurchases")
		net.SendToServer()
	end)
end

function PANEL:RequestPurchases()
	self.Empty = false
	UI.BeginRequest(self, "DupeMarket.PurchasesRetry", function()
		net.Start("DupeMarket.RequestPurchases")
		net.SendToServer()
	end)
end

function PANEL:Populate(purchases)
	UI.EndRequest(self)
	self.Rows = {}

	for _, v in pairs(self.Scroll:GetChildren()[1]:GetChildren()) do
		v:Remove()
	end

	local amt = #purchases
	self.TopBar.Title = amt > 0 and "My Purchases (" .. amt .. ")" or "My Purchases"

	self.Empty = amt == 0
	if self.Empty then return end

	for _, purchase in ipairs(purchases) do
		local row = self.Scroll:Add("DupeMarket.PurchasesRow")
		self.Rows[#self.Rows + 1] = row
		row:Dock(TOP)
		row:DockMargin(0, 0, 0, UI.Scale(8))
		row:SetTall(UI.Scale(72))
		row:SetPurchase(purchase)
	end
end

function PANEL:OnSwitchedTo()
	if DupeMarket.CachedPurchases and #DupeMarket.CachedPurchases > 0 then
		self:Populate(DupeMarket.CachedPurchases)
		net.Start("DupeMarket.RequestPurchases")
		net.SendToServer()
	else
		self:RequestPurchases()
	end
end

function PANEL:OnMousePressed(mc)
	if mc == MOUSE_LEFT and self.LoadFailed then
		self:RequestPurchases()
	end
end

function PANEL:Paint(w, h)
	if UI.PaintPanelState(self, w, h) then return end

	if self.Empty then
		UI.DrawStateText(w, h, "You have not bought any dupes yet")
	end
end

vgui.Register("DupeMarket.Purchases", PANEL, "XeninUI.Panel")

