-- oink.industries
-- lua source: addons/mutiny/lua/loansys/ui/menu.lua
local PANEL = {}
local UI = LoanSys.UI

function PANEL:Init()
	LoanSys.Frame = self

	self.sidebar = self:Add("XeninUI.SidebarV2")
	self.sidebar:Dock(LEFT)
	self.sidebar:SetBody(self)
	self.sidebar:CreatePanel("Make Offer", "Lend to a player", "LoanSys.MakeOffer", "gAQedr3")
	self.sidebar:CreatePanel("Loans", "Borrowed and lent", "LoanSys.Loans", "0DZWUuH")
	self.sidebar:CreatePanel("Offers", "Waiting on a reply", "LoanSys.Offers", "rKPSnOg")
	self.sidebar:CreatePanel("Credit", "Your score and history", "LoanSys.Credit", "4KksBuK")

	local rank = LocalPlayer().sam_getrank and LocalPlayer():sam_getrank() or ""
	if LoanSys.Config.AdminRanks[rank] or LocalPlayer():IsSuperAdmin() then
		self.sidebar:CreatePanel("Admin", "Manage blacklist", "LoanSys.Admin", "cMEJtkh")
	end

	self.sidebar:SetActive(1)
end

function PANEL:PerformLayout(w, h)
	self.BaseClass.PerformLayout(self, w, h)

	local sw = 0
	for i, v in ipairs(self.sidebar.Sidebar) do
		surface.SetFont("XeninUI.SidebarV2.Name")
		local nameTw = surface.GetTextSize(v.Name or "")
		surface.SetFont("XeninUI.SidebarV2.Desc")
		local descTw = surface.GetTextSize(v.Desc or "")

		local tw = math.max(nameTw, descTw) + UI.S(8)
		if v.Icon then
			tw = tw + UI.S(68)
		end

		sw = math.max(sw, tw)
	end

	self.sidebar:SetWide(math.max(UI.S(160), sw))
end

function PANEL:OnRemove()
	LoanSys.Frame = nil
end

vgui.Register("LoanSys.Frame", PANEL, "XeninUI.Frame")

hook.Add("InitPostEntity", "LoanSys.WarmAssets", function()
	timer.Simple(12, function()
		if XeninUI and XeninUI.WarmIcons then
			XeninUI:WarmIcons({"gAQedr3", "0DZWUuH", "rKPSnOg", "4KksBuK", "cMEJtkh"})
		end
	end)
end)

