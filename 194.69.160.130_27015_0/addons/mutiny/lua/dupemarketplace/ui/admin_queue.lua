-- oink.industries
-- lua source: addons/mutiny/lua/dupemarketplace/ui/admin_queue.lua
local PANEL = {}
local UI = DupeMarket.UI

function PANEL:Init()
	self.View = "queue"

	self.TopBar = UI.TopBar(self, "Approval Queue")
	self.TopBar:DockMargin(UI.Scale(16), UI.Scale(14), UI.Scale(16), UI.Scale(10))

	self.ViewBtn = UI.SolidBtn(self.TopBar, "Banned Sellers", XeninUI.Theme.Primary, function()
		self:SetView(self.View == "queue" and "bans" or "queue")
	end)
	self.ViewBtn:Dock(RIGHT)
	self.ViewBtn:DockMargin(0, UI.Scale(16), 0, UI.Scale(16))
	self.ViewBtn:SetWide(UI.Scale(180))

	self.Scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
	self.Scroll:Dock(FILL)
	self.Scroll:DockMargin(UI.Scale(16), 0, UI.Scale(16), UI.Scale(16))
	self.Scroll.OnMousePressed = function(_, mc)
		if mc == MOUSE_LEFT and self.LoadFailed then
			self:Refresh()
		end
	end

	self.Rows = {}

	hook.Add("DupeMarket.QueueReceived", self, function(s, listings)
		if not IsValid(s) or s.View ~= "queue" then return end
		s:Populate(listings)
	end)

	hook.Add("DupeMarket.BanListReceived", self, function(s, bans)
		if not IsValid(s) or s.View ~= "bans" then return end
		s:PopulateBans(bans)
	end)

	hook.Add("DupeMarket.UnbanResult", self, function(s, success)
		if not IsValid(s) then return end
		if success and s.View == "bans" then s:RequestBans() end
	end)

	hook.Add("DupeMarket.AdminResult", self, function(s, success, listingId)
		if not IsValid(s) or s.View ~= "queue" then return end

		for i, row in ipairs(s.Rows) do
			if IsValid(row) and tonumber(row.Listing.id) == listingId then
				if success then
					row:Remove()
					table.remove(s.Rows, i)
				elseif row.SetPending then
					row:SetPending(false)
				end
				break
			end
		end

		if not success then return end

		local count = #s.Rows
		s.TopBar.Title = "Approval Queue (" .. count .. ")"
		if count == 0 then s.Empty = true end
	end)
end

function PANEL:SetView(view)
	self.View = view
	self.ViewBtn:SetText(view == "queue" and "Banned Sellers" or "Approval Queue")
	self.Scroll:Clear()
	self.Rows = {}
	self:Refresh()
end

function PANEL:Populate(listings)
	UI.EndRequest(self)
	self.Rows = {}
	self.Scroll:Clear()

	self.TopBar.Title = "Approval Queue (" .. #listings .. ")"

	if #listings == 0 then
		self.Empty = true
		return
	end

	self.Empty = false

	for _, listing in ipairs(listings) do
		local row = self.Scroll:Add("DupeMarket.QueueRow")
		self.Rows[#self.Rows + 1] = row
		row:Dock(TOP)
		row:DockMargin(0, 0, UI.Scale(8), UI.Scale(8))
		row:SetTall(UI.Scale(90))
		row:SetListing(listing)
	end
end

function PANEL:PopulateBans(bans)
	UI.EndRequest(self)
	self.Rows = {}
	self.Scroll:Clear()

	self.TopBar.Title = "Banned Sellers (" .. #bans .. ")"

	if #bans == 0 then
		self.Empty = true
		return
	end

	self.Empty = false

	for _, ban in ipairs(bans) do
		local row = self.Scroll:Add("DupeMarket.BanRow")
		self.Rows[#self.Rows + 1] = row
		row:Dock(TOP)
		row:DockMargin(0, 0, UI.Scale(8), UI.Scale(8))
		row:SetTall(UI.Scale(90))
		row:SetBan(ban)
	end
end

function PANEL:RequestQueue()
	self.Empty = false
	UI.BeginRequest(self, "DupeMarket.QueueRetry", function()
		net.Start("DupeMarket.RequestQueue")
		net.SendToServer()
	end)
end

function PANEL:RequestBans()
	self.Empty = false
	UI.BeginRequest(self, "DupeMarket.QueueRetry", function()
		net.Start("DupeMarket.RequestBanList")
		net.SendToServer()
	end)
end

function PANEL:Refresh()
	if self.View == "bans" then
		self:RequestBans()
	else
		self:RequestQueue()
	end
end

function PANEL:OnSwitchedTo()
	self:Refresh()
end

function PANEL:OnMousePressed(mc)
	if mc == MOUSE_LEFT and self.LoadFailed then
		self:Refresh()
	end
end

function PANEL:Paint(w, h)
	if UI.PaintPanelState(self, w, h) then return end
	if self.Empty then
		UI.DrawStateText(w, h, self.View == "bans" and "Nobody is banned from posting" or "No dupes pending review")
	end
end

vgui.Register("DupeMarket.AdminQueue", PANEL, "XeninUI.Panel")

