-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/vgui/bricks_server_unboxingmenu_players_x.lua
local PANEL = {}

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

PANEL.NextSearchTime = 0
PANEL.SearchCooldown = 1

function PANEL:Init()
end

function PANEL:FillPanel()
    self.panelWide = self.panelWide or self:GetWide()

    self.searchBar = TDLib("XeninUI.TextEntry", self)
    self.searchBar:Dock(TOP)
    self.searchBar:SetTall(Scale(50))
    self.searchBar:DockMargin(Scale(25), Scale(10), Scale(25), Scale(10))
    self.searchBar:SetPlaceholder("Search by SteamID or Name... (Press Enter)")
    self.searchBar:SetFont("BRICKS_SERVER_Font30B")
    self.searchBar:SetTextColor(color_white)
    self.searchBar:SetUpdateOnType(true)
    self.searchBar.OnValueChange = function()
        if self.viewMode == "online" then
            self:UpdatePlayerList()
        end
    end

    self.searchBar.textentry.OnEnter = function()
        if self.viewMode == "database" then
            self:UpdatePlayerList()
        end
    end

    self.tabPanel = TDLib("DPanel", self)
    self.tabPanel:Dock(TOP)
    self.tabPanel:SetTall(Scale(50))
    self.tabPanel:DockMargin(Scale(25), Scale(10), Scale(25), Scale(10))
    self.tabPanel.Paint = function() end

    self.onlineButton = TDLib("XeninUI.ButtonV2", self.tabPanel)
    self.onlineButton:Dock(LEFT)
    self.onlineButton:SetText("Online Players")
    self.onlineButton:SetFont("BRS_X_Unboxing_14")
    self.onlineButton:DockMargin(0, 0, Scale(5), 0)
    self.onlineButton:SetRoundness(6)
    self.onlineButton:SetSolidColor(self.viewMode == "online" and XeninUI.Theme.Green or BRICKS_SERVER.Func.GetTheme(2))
    self.onlineButton.DoClick = function(s)
        self.viewMode = "online"
        s:SetSolidColor(XeninUI.Theme.Green)
        self.databaseButton:SetSolidColor(BRICKS_SERVER.Func.GetTheme(2))
        self:UpdatePlayerList()
    end

    self.databaseButton = TDLib("XeninUI.ButtonV2", self.tabPanel)
    self.databaseButton:Dock(LEFT)
    self.databaseButton:SetText("Database Search")
    self.databaseButton:SetFont("BRS_X_Unboxing_14")
    self.databaseButton:DockMargin(Scale(5), 0, 0, 0)
    self.databaseButton:SetRoundness(6)
    self.databaseButton:SetSolidColor(self.viewMode == "database" and XeninUI.Theme.Blue or BRICKS_SERVER.Func.GetTheme(2))
    self.databaseButton.DoClick = function(s)
        self.viewMode = "database"
        s:SetSolidColor(XeninUI.Theme.Blue)
        self.onlineButton:SetSolidColor(BRICKS_SERVER.Func.GetTheme(2))
        self:UpdatePlayerList()
    end

    self.tabPanel.PerformLayout = function(s, w, h)
        local buttonWidth = (w - 5) / 2
        self.onlineButton:SetWide(buttonWidth)
        self.databaseButton:SetWide(buttonWidth)
    end

    self.playerScroll = TDLib("bricks_server_scrollpanel_bar", self)
    self.playerScroll:Dock(FILL)
    self.playerScroll:DockMargin(Scale(25), Scale(10), Scale(25), Scale(25))

    self.viewMode = "online"
    self:UpdatePlayerList()
end

function PANEL:UpdatePlayerList()
    self.playerScroll:Clear()

    if self.viewMode == "online" then
        for _, ply in ipairs(player.GetAll()) do
            if self.searchBar:GetText() ~= "" then
                local searchText = string.lower(self.searchBar:GetText())
                local name = string.lower(ply:Nick())
                local steamid = ply:SteamID64()

                if not string.find(name, searchText, 1, true) and not string.find(steamid, searchText, 1, true) then
                    continue
                end
            end

            self:AddPlayerCard(ply:SteamID64(), ply:Nick(), ply)
        end

        if #self.playerScroll:GetChildren()[1]:GetChildren() == 0 then
            local label = TDLib("DLabel", self.playerScroll)
            label:Dock(TOP)
            label:SetTall(Scale(50))
            label:SetText("No players found")
            label:SetFont("BRS_X_Unboxing_14")
            label:SetTextColor(BRICKS_SERVER.Func.GetTheme(6, 75))
            label:SetContentAlignment(5)
        end
    else

        local searchText = string.gsub(self.searchBar:GetText(), "[^%d]", "")

        if string.len(searchText) >= 3 then
            if CurTime() < self.NextSearchTime then
                local label = TDLib("DLabel", self.playerScroll)
                label:Dock(TOP)
                label:SetTall(Scale(50))
                label:SetText("Please wait before searching again...")
                label:SetFont("BRS_X_Unboxing_14")
                label:SetTextColor(Color(255, 100, 100))
                label:SetContentAlignment(5)
                return
            end

            self.NextSearchTime = CurTime() + self.SearchCooldown

            local loadingPanel = TDLib("DPanel", self.playerScroll)
            loadingPanel:Dock(TOP)
            loadingPanel:SetTall(Scale(140))
            loadingPanel.Paint = function(s, w, h)
                local size = 40
                XeninUI:DrawLoadingCircle(w/2, h/2 - Scale(15), size)
                draw.SimpleText("Searching database...", "BRS_X_Unboxing_14", w/2, h/2 + Scale(38),
                    BRICKS_SERVER.Func.GetTheme(6, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end

            net.Start("BRS.Net.SearchPlayerDatabase")
                net.WriteString(searchText)
            net.SendToServer()
        else
            local infoPanel = TDLib("DPanel", self.playerScroll)
            infoPanel:Dock(TOP)
            infoPanel:SetTall(Scale(80))
            infoPanel.Paint = function(s, w, h)
                draw.RoundedBox(8, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1))
                draw.SimpleText("Enter at least 3 digits of a SteamID", "BRS_X_Unboxing_16", w/2, h/2 - Scale(10),
                    BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                draw.SimpleText("Press Enter to search the database", "BRS_X_Unboxing_14", w/2, h/2 + Scale(10),
                    BRICKS_SERVER.Func.GetTheme(6, 75), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end
    end
end

function PANEL:AddPlayerCard(steamid, name, plyEntity)
    local card = TDLib("DPanel", self.playerScroll)
    card:Dock(TOP)
    card:SetTall(Scale(80))
    card:DockMargin(0, 0, Scale(15), Scale(10))

    local avatar = vgui.Create("AvatarImage", card)
    avatar:SetPos(Scale(15), Scale(15))
    avatar:SetSize(Scale(50), Scale(50))

    if IsValid(plyEntity) then
        avatar:SetPlayer(plyEntity, 64)
    else
        avatar:SetSteamID(steamid, 64)
    end

    card.Paint = function(s, w, h)
        local hovered = s:IsHovered()
        draw.RoundedBox(8, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(hovered and 3 or 2))

        draw.SimpleText(name, "BRS_X_Unboxing_16", Scale(80), Scale(25), BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(steamid, "BRS_X_Unboxing_12", Scale(80), Scale(45), BRICKS_SERVER.Func.GetTheme(6, 75), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

    end

    local viewBtn = TDLib("XeninUI.ButtonV2", card)
    viewBtn:SetPos(card:GetWide() - Scale(160), Scale(25))
    viewBtn:SetSize(Scale(140), Scale(30))
    viewBtn:SetText("View Inventory")
    viewBtn:SetFont("BRS_X_Unboxing_14")
    viewBtn:SetRoundness(20)
    viewBtn:SetSolidColor(XeninUI.Theme.Accent)
    viewBtn.DoClick = function()
        self:OpenPlayerInventory(steamid, name, plyEntity)
    end

    card.PerformLayout = function(s, w, h)
        viewBtn:SetPos(w - Scale(160), Scale(25))
    end
end

function PANEL:OpenPlayerInventory(steamid, name, plyEntity)
    local popoutParent = IsValid(BRICKS_SERVER_UNBOXINGMENU) and BRICKS_SERVER_UNBOXINGMENU or self:GetParent():GetParent()

    if IsValid(self.popoutPanel) then
        self.popoutPanel:Remove()
    end

    self.popoutPanel = TDLib("bricks_server_unboxingmenu_playerinventory_popup_x", popoutParent)
    self.popoutPanel:SetPos(0, 0)
    self.popoutPanel:SetSize(popoutParent:GetWide(), popoutParent:GetTall())
    self.popoutPanel:CreatePopout()
    self.popoutPanel:ShowLoading({
        steamid = steamid,
        name = name,
        entity = plyEntity
    })

    net.Start("BRS.Net.RequestPlayerInventoryView")
        net.WriteString(steamid)
    net.SendToServer()

    self.selectedPlayer = {
        steamid = steamid,
        name = name,
        entity = plyEntity
    }
end

function PANEL:DisplayPlayerInventory(data)
    if not self.selectedPlayer then return end

    if data.private then

        if IsValid(self.popoutPanel) then
            self.popoutPanel:ShowPrivacyMessage()
        end
        return
    end

    if IsValid(self.popoutPanel) then
        self.popoutPanel:FillPanel(data.inventory, self.selectedPlayer, data.stats, data.nametags, data.skins)
    end
end

function PANEL:UpdateSearchResults(results)
    self.playerScroll:Clear()

    if #results == 0 then
        local noResultPanel = TDLib("DPanel", self.playerScroll)
        noResultPanel:Dock(TOP)
        noResultPanel:SetTall(Scale(80))
        noResultPanel.Paint = function(s, w, h)
            draw.RoundedBox(8, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1))
            surface.SetMaterial(Material("icon16/zoom.png"))
            surface.SetDrawColor(100, 100, 100, 100)
            surface.DrawTexturedRect(w/2 - Scale(16), h/2 - Scale(25), Scale(32), Scale(32))
            draw.SimpleText("No results found", "BRS_X_Unboxing_16", w/2, h/2 + Scale(15),
                BRICKS_SERVER.Func.GetTheme(6, 75), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    else
        for _, playerData in ipairs(results) do
            self:AddPlayerCard(playerData.steamid, playerData.name or playerData.steamid, nil)
        end
    end
end

function PANEL:Paint(w, h)
end

net.Receive("BRS.Net.SendInventoryPrivacy", function()
    local isPrivate = net.ReadBool()

    for _, panel in ipairs(vgui.GetAll()) do
        if panel.ClassName == "bricks_server_unboxingmenu_players_x" then
            panel.isPrivate = isPrivate
            if IsValid(panel.privacySwitch) then
                panel.privacySwitch.isSyncing = true
                panel.privacySwitch:SetState(isPrivate, true)
                timer.Simple(0, function()
                    if IsValid(panel.privacySwitch) then
                        panel.privacySwitch.isSyncing = false
                    end
                end)
            end
        end
    end
end)

vgui.Register("bricks_server_unboxingmenu_players_x", PANEL, "DPanel")
