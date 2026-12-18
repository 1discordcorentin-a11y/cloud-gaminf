-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/mining/client/vgui/mutiny_mining_menu.lua
local PANEL = {}

function PANEL:Init()
	MUTINY_Mining.MenuFrame = self

	self:SetSize(ScrW() * 0.55, ScrH() * 0.65)
	self:Center()
	self:MakePopup()
	self:SetTitle("MUTINY MINING")

	self.sidebar = self:Add("XeninUI.SidebarV2F4")
	self.sidebar:Dock(LEFT)
	self.sidebar:SetBody(self)

	self.sidebar:CreatePanel("Dashboard", "Overview & prices", "MutinyMining.Dashboard", "Tpm965d")
	self.sidebar:CreatePanel("Inventory", "Your minerals", "MutinyMining.Inventory", "iCAiL7W")
	self.sidebar:CreatePanel("Skills", "Upgrade abilities", "MutinyMining.Skills", "x2D67Xy")
	self.sidebar:CreatePanel("Crafting", "Craft items", "MutinyMining.Crafting", "HVnAVBY")
	self.sidebar:CreatePanel("Leaderboards", "Top miners", "MutinyMining.Leaderboards", "rFFulJK")
	self.sidebar:CreatePanel("Transactions", "Sale history", "MutinyMining.Transactions", "rKPSnOg")
	self.sidebar:CreatePanel("Statistics", "Your stats", "MutinyMining.Stats", "DQlhZcJ")
	self.sidebar:CreatePanel("Options", "HUD settings", "MutinyMining.Options", "D3AzcfU")

	self.sidebar:SetActive(1)
end

function PANEL:PerformLayout(w, h)
	self.BaseClass.PerformLayout(self, w, h)
	self.sidebar:SetWide(200)
end

function PANEL:OnRemove()
	MUTINY_Mining.MenuFrame = nil
end

vgui.Register("MutinyMining.Frame", PANEL, "XeninUI.Frame")

function MUTINY_Mining.OpenMenu()
	if IsValid(MUTINY_Mining.MenuFrame) then
		MUTINY_Mining.MenuFrame:Remove()
	end
	MUTINY_Mining.MenuFrame = vgui.Create("MutinyMining.Frame")
end

MUTINY_Mining.DashboardMenu = MUTINY_Mining.OpenMenu
MUTINY_Mining.InventoryMenu = MUTINY_Mining.OpenMenu
MUTINY_Mining.SkillsMenu = MUTINY_Mining.OpenMenu
MUTINY_Mining.CraftingMenu = MUTINY_Mining.OpenMenu
MUTINY_Mining.LeaderboardsMenu = MUTINY_Mining.OpenMenu
MUTINY_Mining.TransactionsMenu = MUTINY_Mining.OpenMenu
MUTINY_Mining.StatsMenu = MUTINY_Mining.OpenMenu
MUTINY_Mining.OptionsMenu = MUTINY_Mining.OpenMenu

net.Receive("MUTINY_Mining_Net_ShowMiningMenu", function()
	MUTINY_Mining.OpenMenu()
end)

