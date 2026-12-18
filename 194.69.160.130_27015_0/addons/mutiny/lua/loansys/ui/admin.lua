-- oink.industries
-- lua source: addons/mutiny/lua/loansys/ui/admin.lua
local PANEL = {}
local UI = LoanSys.UI

function PANEL:Init()
	self.List = nil

	local s = UI.S

	self.Head = UI.PageHeader(self, "Blacklist", "Players barred from borrowing and lending")
	self.Head:Dock(TOP)
	self.Head:DockMargin(s(18), s(16), s(18), s(12))
	self.Head:SetTall(s(52))

	self.AddBar = self:Add("Panel")
	self.AddBar:Dock(TOP)
	self.AddBar:DockMargin(s(18), 0, s(18), s(10))
	self.AddBar:SetTall(s(38))
	self.AddBar.Paint = function() end

	self.SidEntry = self.AddBar:Add("XeninUI.TextEntry")
	self.SidEntry:SetPlaceholder("SteamID64")

	self.ReasonEntry = self.AddBar:Add("XeninUI.TextEntry")
	self.ReasonEntry:SetPlaceholder("Reason")

	self.AddBtn = UI.Btn(self.AddBar, "Blacklist", UI.Red(), function() self:SubmitBlacklist() end)

	self.AddBar.PerformLayout = function(_, w, h)
		local btnW = math.Clamp(math.Round(w * 0.24), s(96), s(140))
		local sidW = math.Clamp(math.Round(w * 0.32), s(120), s(220))
		local reasonW = math.max(s(60), w - sidW - btnW - s(16))
		self.SidEntry:SetPos(0, 0)
		self.SidEntry:SetSize(sidW, h)
		self.ReasonEntry:SetPos(sidW + s(8), 0)
		self.ReasonEntry:SetSize(reasonW, h)
		self.AddBtn:SetPos(w - btnW, 0)
		self.AddBtn:SetSize(btnW, h)
	end

	self.Scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
	self.Scroll:Dock(FILL)
	self.Scroll:DockMargin(s(18), 0, s(18), s(16))

	self.ListCanvas = self.Scroll:Add("Panel")
	self.ListCanvas:Dock(TOP)
	self.ListCanvas:SetTall(0)
	self.ListCanvas.Paint = function() end

	hook.Add("LoanSys.BlacklistReceived", self, function(p, list)
		if not IsValid(p) then return end
		UI.EndRequest(p)
		p:Populate(list)
	end)

	hook.Add("LoanSys.AdminResult", self, function(p, ok)
		if not IsValid(p) then return end
		if IsValid(p.AddBtn) then
			p.AddBtn:SetText("BLACKLIST")
			p.AddBtn:SetEnabled(true)
		end
		if ok then
			if IsValid(p.SidEntry) then p.SidEntry:SetText("") end
			if IsValid(p.ReasonEntry) then p.ReasonEntry:SetText("") end
		end
		p:Refresh()
	end)

	self:Refresh()
end

function PANEL:SubmitBlacklist()
	local sid = string.Trim(self.SidEntry:GetText() or "")
	local reason = string.Trim(self.ReasonEntry:GetText() or "")

	if not string.match(sid, "^%d+$") or #sid < 16 or #sid > 20 then
		XeninUI:Notify("Enter a valid SteamID64", NOTIFY_ERROR, 4, UI.Red())
		return
	end
	if reason == "" then
		XeninUI:Notify("Enter a reason", NOTIFY_ERROR, 4, UI.Red())
		return
	end
	reason = string.sub(reason, 1, 128)

	self.AddBtn:SetText("SENDING")
	self.AddBtn:SetEnabled(false)

	local btn = self.AddBtn
	timer.Simple(4, function()
		if not IsValid(btn) or btn:IsEnabled() then return end
		btn:SetText("BLACKLIST")
		btn:SetEnabled(true)
	end)

	net.Start("LoanSys.AdminBlacklist")
	net.WriteString(sid)
	net.WriteString(reason)
	net.SendToServer()
end

function PANEL:Refresh()
	UI.BeginRequest(self, "LoanSys.Admin.Request", function()
		net.Start("LoanSys.RequestBlacklist")
		net.SendToServer()
	end)
end

function PANEL:Populate(list)
	local s = UI.S
	self.List = list

	self.Head.Subtitle = #list == 1
		and "1 player barred from borrowing and lending"
		or (#list .. " players barred from borrowing and lending")

	self.ListCanvas:Clear()

	local total = 0
	for _, entry in ipairs(list) do
		local row = self.ListCanvas:Add("LoanSys.AdminRow")
		row:Dock(TOP)
		row:DockMargin(0, 0, s(8), s(8))
		row:SetTall(s(56))
		row:SetEntry(entry)
		total = total + s(56) + s(8)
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

	if not self.List then
		UI.PaintPanelState(self, w, h)
		return
	end

	if #self.List == 0 then
		draw.SimpleText("Nobody is blacklisted", "LoanSys.20", w / 2, h / 2 - s(12), UI.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText("Players you blacklist will appear here", "LoanSys.14", w / 2, h / 2 + s(12), UI.Dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
end

vgui.Register("LoanSys.Admin", PANEL, "XeninUI.Panel")

