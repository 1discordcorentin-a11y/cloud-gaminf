-- oink.industries
-- lua source: addons/mutiny/lua/dupemarketplace/ui/menu.lua
local PANEL = {}

function PANEL:Init()
	DupeMarket.Frame = self

	self.sidebar = self:Add("XeninUI.SidebarV2")
	self.sidebar:Dock(LEFT)
	self.sidebar:SetBody(self)
	self.sidebar:CreatePanel("Shop", "Browse dupes", "DupeMarket.Shop", "gAQedr3")
	self.sidebar:CreatePanel("Browse All", "Filter every dupe", "DupeMarket.BrowseAll", "dhGTf20")
	self.sidebar:CreatePanel("My Purchases", "Your owned dupes", "DupeMarket.Purchases", "iCAiL7W")
	self.sidebar:CreatePanel("My Shop", "Manage listings", "DupeMarket.MyShop", "8033k1l")

	local lp = LocalPlayer()
	local rank = (IsValid(lp) and lp.sam_getrank and lp:sam_getrank()) or "user"
	if DupeMarket.Config.ApprovalRanks[rank] then
		self.sidebar:CreatePanel("Admin Queue", "Review dupes", "DupeMarket.AdminQueue", "jbzuhgx")
	end

	self.sidebar:SetActive(1)

	self.Sidebar = self.sidebar
	if F4Menu and F4Menu.AddNavigator then
		F4Menu:AddNavigator(self)
	end
end

function PANEL:PerformLayout(w, h)
	self.BaseClass.PerformLayout(self, w, h)

	local sw = 0
	for i, v in ipairs(self.sidebar.Sidebar) do
		surface.SetFont("XeninUI.SidebarV2.Name")
		local nameTw = surface.GetTextSize(v.Name or "")
		surface.SetFont("XeninUI.SidebarV2.Desc")
		local descTw = surface.GetTextSize(v.Desc or "")

		local tw = math.max(nameTw, descTw) + 8
		if v.Icon then
			tw = tw + 68
		end

		sw = math.max(sw, tw)
	end

	self.sidebar:SetWide(math.max(140, sw))
end

function PANEL:OnRemove()
	DupeMarket.Frame = nil
end

vgui.Register("DupeMarket.Frame", PANEL, "XeninUI.Frame")

if IsValid(DupeMarket.Frame) then
	if DupeMarket.Frame:IsVisible() then
		DupeMarket.Frame.DMReady = false
	else
		DupeMarket.Frame:Remove()
		DupeMarket.Frame = nil
	end
end

hook.Add("InitPostEntity", "DupeMarket.WarmAssets", function()
	timer.Simple(12, function()
		if XeninUI and XeninUI.WarmIcons then
			XeninUI:WarmIcons({"gAQedr3", "dhGTf20", "iCAiL7W", "8033k1l", "jbzuhgx"})
		end

		if DupeMarket.CachedShopHome then return end

		net.Start("DupeMarket.RequestShopHome")
		net.WriteString("")
		net.SendToServer()
	end)
end)

