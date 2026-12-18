-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/vgui/bricks_server_unboxingmenu_search_x.lua
local PANEL = {}

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

function PANEL:Init()
    self.activeTab = "players"

    net.Start("BRS.Net.GetInventoryPrivacy")
    net.SendToServer()
end

function PANEL:FillPanel()
    self.panelWide = self.panelWide or self:GetWide()

    self.subTabBar = TDLib("DPanel", self)
    self.subTabBar:Dock(TOP)
    self.subTabBar:SetTall(Scale(50))
    self.subTabBar:DockMargin(Scale(25), Scale(25), Scale(25), 0)
    self.subTabBar.Paint = function() end

    self.playerSearchBtn = TDLib("XeninUI.ButtonV2", self.subTabBar)
    self.playerSearchBtn:Dock(LEFT)
    self.playerSearchBtn:SetText("Player Search")
    self.playerSearchBtn:SetFont("BRS_X_Unboxing_14")
    self.playerSearchBtn:DockMargin(0, 0, Scale(5), 0)
    self.playerSearchBtn:SetRoundness(6)
    self.playerSearchBtn:SetSolidColor(XeninUI.Theme.Green)
    self.playerSearchBtn.DoClick = function(s)
        self:SwitchTab("players")
    end

    self.itemSearchBtn = TDLib("XeninUI.ButtonV2", self.subTabBar)
    self.itemSearchBtn:Dock(LEFT)
    self.itemSearchBtn:SetText("Item Search")
    self.itemSearchBtn:SetFont("BRS_X_Unboxing_14")
    self.itemSearchBtn:DockMargin(Scale(5), 0, 0, 0)
    self.itemSearchBtn:SetRoundness(6)
    self.itemSearchBtn:SetSolidColor(BRICKS_SERVER.Func.GetTheme(2))
    self.itemSearchBtn.DoClick = function(s)
        self:SwitchTab("items")
    end

    self.subTabBar.PerformLayout = function(s, w, h)
        local buttonWidth = (w - 5) / 2
        self.playerSearchBtn:SetWide(buttonWidth)
        self.itemSearchBtn:SetWide(buttonWidth)
    end

    self.contentArea = TDLib("DPanel", self)
    self.contentArea:Dock(FILL)
    self.contentArea:DockMargin(0, 0, 0, 0)
    self.contentArea.Paint = function() end

    self:SwitchTab("players")
end

function PANEL:SwitchTab(tabName)
    if self.activeTab == tabName and IsValid(self.activePanel) then return end

    self.activeTab = tabName

    if IsValid(self.activePanel) then
        self.activePanel:Remove()
    end

    if tabName == "players" then
        self.playerSearchBtn:SetSolidColor(XeninUI.Theme.Green)
        self.itemSearchBtn:SetSolidColor(BRICKS_SERVER.Func.GetTheme(2))

        self.activePanel = TDLib("bricks_server_unboxingmenu_players_x", self.contentArea)
        self.activePanel:Dock(FILL)
        self.activePanel.panelWide = self.panelWide
        self.activePanel:FillPanel()
    elseif tabName == "items" then
        self.playerSearchBtn:SetSolidColor(BRICKS_SERVER.Func.GetTheme(2))
        self.itemSearchBtn:SetSolidColor(Color(41, 128, 219))

        self.activePanel = TDLib("bricks_server_unboxingmenu_itemsearch_x", self.contentArea)
        self.activePanel:Dock(FILL)
        self.activePanel.panelWide = self.panelWide
        self.activePanel.searchContainer = self
        self.activePanel:FillPanel()
    end
end

function PANEL:DisplayPlayerInventory(data)
    if IsValid(self.activePanel) and self.activePanel.DisplayPlayerInventory then
        self.activePanel:DisplayPlayerInventory(data)
    end
end

function PANEL:UpdateSearchResults(results)
    if IsValid(self.activePanel) and self.activePanel.UpdateSearchResults then
        self.activePanel:UpdateSearchResults(results)
    end
end

function PANEL:UpdateItemSearchResults(data)
    if IsValid(self.activePanel) and self.activePanel.DisplayResults then
        self.activePanel:DisplayResults(data)
    end
end

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_unboxingmenu_search_x", PANEL, "DPanel")

