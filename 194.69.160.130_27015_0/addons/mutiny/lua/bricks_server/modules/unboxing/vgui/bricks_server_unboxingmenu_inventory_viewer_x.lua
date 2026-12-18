-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/vgui/bricks_server_unboxingmenu_inventory_viewer_x.lua
local PlyMeta = FindMetaTable("Player")
local PlyIsSuperAdmin = PlyMeta.IsSuperAdmin
local LocalPlayer = LocalPlayer

local PANEL = {}

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

function PANEL:Init()
end

function PANEL:FillPanel(inventory)
    self.inventory = inventory or {}

    local gridWide = self.panelWide
    self.slotsWide = math.floor(gridWide/BRICKS_SERVER.Func.ScreenScale(260))
    self.spacing = Scale(10)
    self.slotSize = 0.78 * (gridWide - ((self.slotsWide - 1) * self.spacing)) / self.slotsWide

    self.topBar = TDLib("XeninUI.Panel", self)
    self.topBar:Stick(TOP)
    self.topBar:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
    self.topBar:DockPadding(Scale(4), Scale(4), Scale(4), Scale(4))
    self.topBar:SetTall(Scale(60))
    self.topBar.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
    end

    self.sortChoice = "rarity_high_to_low"

    local backButtonCol = XeninUI.Theme.Navbar

    self.sortBy = TDLib("DButton", self.topBar)
    self.sortBy:Stick(RIGHT)
    self.sortBy:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
    self.sortBy:SetWide(Scale(150))
    self.sortBy:SetText("")
    self.sortBy.Alpha = 0
    self.sortBy.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, backButtonCol)

        local sortColor = XeninUI.Theme.Accent
        if self.sortChoice == "rarity_high_to_low" then
            sortColor = XeninUI.Theme.Green
        elseif self.sortChoice == "rarity_low_to_high" then
            sortColor = XeninUI.Theme.Red
        elseif self.sortChoice == "alphabetical_a_z" then
            sortColor = XeninUI.Theme.Blue
        elseif self.sortChoice == "alphabetical_z_a" then
            sortColor = XeninUI.Theme.Purple
        end

        draw.RoundedBox(6, 0, 0, w, h, ColorAlpha(sortColor, s.Alpha))

        local buttonText = "Highest Rarity"
        if self.sortChoice == "rarity_low_to_high" then
            buttonText = "Lowest Rarity"
        elseif self.sortChoice == "alphabetical_a_z" then
            buttonText = "A-Z"
        elseif self.sortChoice == "alphabetical_z_a" then
            buttonText = "Z-A"
        end

        draw.SimpleText(buttonText, "BRS_X_Unboxing_14", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.sortBy.OnCursorEntered = function(s)
        s:Lerp("Alpha", 255)
    end
    self.sortBy.OnCursorExited = function(s)
        s:Lerp("Alpha", 0)
    end
    self.sortBy.DoClick = function(s)
        local x, y = s:LocalToScreen(0, s:GetTall())
        local dropdown = XeninUI:DropdownPopup(x, y)
        dropdown:AddChoice("Highest Rarity", function()
            self.sortChoice = "rarity_high_to_low"
            self:LoadInventory()
        end, color_white, XeninUI.Theme.Green)
        dropdown:AddChoice("Lowest Rarity", function()
            self.sortChoice = "rarity_low_to_high"
            self:LoadInventory()
        end, color_white, XeninUI.Theme.Red)
        dropdown:AddChoice("A-Z", function()
            self.sortChoice = "alphabetical_a_z"
            self:LoadInventory()
        end, color_white, XeninUI.Theme.Blue)
        dropdown:AddChoice("Z-A", function()
            self.sortChoice = "alphabetical_z_a"
            self:LoadInventory()
        end, color_white, XeninUI.Theme.Purple)
    end

    self.searchBar = TDLib("XeninUI.TextEntry", self.topBar)
    self.searchBar:Stick(FILL)
    self.searchBar:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
    self.searchBar:SetPlaceholder("Search...")
    self.searchBar:SetFont("BRICKS_SERVER_Font30B")
    self.searchBar:SetTextColor(color_white)
    self.searchBar:SetUpdateOnType(true)
    self.searchBar.OnValueChange = function()
        self:LoadInventory()
    end

    self.scrollPanel = TDLib("bricks_server_scrollpanel_bar", self)
    self.scrollPanel:Stick(FILL)
    self.scrollPanel:DockMargin(Scale(25), Scale(25), Scale(25), Scale(25))

    self.grid = TDLib("DIconLayout", self.scrollPanel)
    self.grid:Stick(TOP)
    self.grid:SetSpaceY(self.spacing)
    self.grid:SetSpaceX(self.spacing)

    self.loadingQueue = {}

    self:LoadInventory()
end

function PANEL:LoadInventory()
    self.grid:Clear()
    self.loadingQueue = {}

    local allItems = {}

    for k, v in pairs(self.inventory) do
        local configItemTable = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(k)
        if not configItemTable then continue end

        if self.searchBar:GetText() ~= "" then
            if not string.find(string.lower(configItemTable.Name), string.lower(self.searchBar:GetText())) then
                continue
            end
        end

        local rarityInfo, rarityKey = BRICKS_SERVER.Func.GetRarityInfo(configItemTable.Rarity or "")
        table.insert(allItems, {rarityKey, k, v, configItemTable.Name})
    end

    if self.sortChoice == "rarity_high_to_low" then
        table.SortByMember(allItems, 1, false)
    elseif self.sortChoice == "rarity_low_to_high" then
        table.SortByMember(allItems, 1, true)
    elseif self.sortChoice == "alphabetical_a_z" then
        table.sort(allItems, function(a, b)
            return string.lower(a[4]) < string.lower(b[4])
        end)
    elseif self.sortChoice == "alphabetical_z_a" then
        table.sort(allItems, function(a, b)
            return string.lower(a[4]) > string.lower(b[4])
        end)
    end

    self.grid:SetTall((math.ceil(#allItems/self.slotsWide)*(self.slotSize+self.spacing))-self.spacing)

    self.slotCount, self.rowCount = 0, 0
    self.slotHeight = self.slotSize + self.spacing

    for k, v in pairs(allItems) do
        local gkey, itemam = v[2], v[3]

        local func = function(globalKey, itemAmount)
            self.slotCount = self.slotCount + 1
            if self.slotCount > self.slotsWide then
                self.slotCount = 0
                self.rowCount = self.rowCount + 1
            end

            self:AddSlot(globalKey, itemAmount)
        end

        local notVisible = (self.rowCount * self.slotHeight) > (self.scrollPanel:GetTall() + self.scrollPanel.VBar:GetScroll())

        if notVisible then
            table.insert(self.loadingQueue, {func, gkey, itemam})
        else
            func(gkey, itemam)
        end

        self.grid:InvalidateChildren(true)
    end
end

function PANEL:AddSlot(globalKey, amount)
    local configItemTable, _, cType = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(globalKey)

    local actions = {}
    local popoutParent = self:GetParent():GetParent()
    local panelTall = popoutParent:GetTall()

    local function buildSlotOverride()
        local override
        local sk = self.skins and self.skins[globalKey]
        local nt = self.nametags and self.nametags[globalKey]
        if sk or nt then
            override = {}
            if sk then override.Skin = sk end
            if nt then override.Nametag = nt end
        end
        return override
    end

    if cType == "BC" and configItemTable.BoosterData then
        table.insert(actions, {"Inspect", function()
            local popoutPanel = TDLib("bricks_server_unboxingmenu_boosterview_popup_x", popoutParent)
            popoutPanel:SetPos(0, 0)
            popoutPanel:SetSize(popoutParent:GetWide(), panelTall)
            local ov = buildSlotOverride()
            if ov then popoutPanel.instanceDataOverride = ov end
            popoutPanel:FillPanel(configItemTable, false, true, globalKey)
            popoutPanel:CreatePopout()
        end})

        table.insert(actions, {"Ranking", function()
            local popoutPanel = TDLib("bricks_server_unboxingmenu_rankings_popup_x", popoutParent)
            popoutPanel:SetPos(0, 0)
            popoutPanel:SetSize(popoutParent:GetWide(), panelTall)
            local ov = buildSlotOverride()
            if ov then popoutPanel.instanceDataOverride = ov end
            popoutPanel:FillPanel(configItemTable, false, true, globalKey)
            popoutPanel:CreatePopout()
        end})

        table.insert(actions, {"Trade History", function()
            local popoutPanel = TDLib("bricks_server_unboxingmenu_itemhistory_popup_x", popoutParent)
            popoutPanel:SetPos(0, 0)
            popoutPanel:SetSize(popoutParent:GetWide(), panelTall)
            popoutPanel:FillPanel(configItemTable, false, true, globalKey)
            popoutPanel:CreatePopout()
        end})
    elseif cType == "CASE" then
        table.insert(actions, {BRICKS_SERVER.Func.L("view"), function()
            local itemKey = tonumber(string.Replace(globalKey, "CASE_", ""))
            local popoutPanel = TDLib("bricks_server_unboxingmenu_caseview_popup_x", popoutParent)
            popoutPanel:SetPos(0, 0)
            popoutPanel:SetSize(popoutParent:GetWide(), panelTall)
            popoutPanel:CreatePopout()
            popoutPanel:FillPanel(itemKey, false, true)
        end})
    elseif cType == "SK" and BRICKS_SERVER.UNBOXING.StatKnives then
        table.insert(actions, {"Inspect", function()
            local popoutPanel = TDLib("bricks_server_unboxingmenu_statknife_popup_x", popoutParent)
            popoutPanel:SetPos(0, 0)
            popoutPanel:SetSize(popoutParent:GetWide(), panelTall)
            popoutPanel:FillPanel(configItemTable, false, true, globalKey)
            popoutPanel:CreatePopout()
        end})
        if isstring(globalKey) and string.sub(globalKey, 1, 3) == "SK_" then
            table.insert(actions, {"Ranking", function()
                local popoutPanel = TDLib("bricks_server_unboxingmenu_rankings_popup_x", popoutParent)
                popoutPanel:SetPos(0, 0)
                popoutPanel:SetSize(popoutParent:GetWide(), panelTall)
                popoutPanel:FillPanel(configItemTable, false, true, globalKey)
                popoutPanel:CreatePopout()
            end})
        end

        table.insert(actions, {"Trade History", function()
            local popoutPanel = TDLib("bricks_server_unboxingmenu_itemhistory_popup_x", popoutParent)
            popoutPanel:SetPos(0, 0)
            popoutPanel:SetSize(popoutParent:GetWide(), panelTall)
            popoutPanel:FillPanel(configItemTable, false, true, globalKey)
            popoutPanel:CreatePopout()
        end})
    end

    if PlyIsSuperAdmin(LocalPlayer()) and self.playerSteamID then
        table.insert(actions, {"Transfer", function()
            if IsValid(self.parentPopup) then
                self.parentPopup:OpenTransferDialog(globalKey, amount)
            end
        end})

        table.insert(actions, {"Create Auction", function()
            if IsValid(self.parentPopup) then
                self.parentPopup:OpenAuctionDialog(globalKey, amount)
            end
        end})

        table.insert(actions, {"Create Giveaway", function()
            if IsValid(self.parentPopup) then
                self.parentPopup:OpenGiveawayDialog(globalKey, amount)
            end
        end})

        local hasNametag = self.nametags and self.nametags[globalKey]
        local canHaveNametag = (cType == "BC" and configItemTable and configItemTable.Type == "BoosterCard")
            or (cType == "ITEM" and configItemTable and (configItemTable.Type == "PermWeapon" or configItemTable.Type == "SpecialPermWeapon"))

        if hasNametag and canHaveNametag then
            table.insert(actions, {"Remove Nametag", function()
                Derma_Query(
                    "Remove the nametag \"" .. self.nametags[globalKey] .. "\" from this item?",
                    "Remove Nametag",
                    "Remove", function()
                        net.Start("BRS.Net.AdminRemoveNametag")
                            net.WriteString(self.playerSteamID)
                            net.WriteString(globalKey)
                        net.SendToServer()

                        if self.nametags then self.nametags[globalKey] = nil end
                        timer.Simple(0.1, function()
                            if IsValid(self) then self:LoadInventory() end
                        end)
                    end,
                    "Cancel", function() end
                )
            end})
        end
    end

    local slotBack = self.grid:Add("bricks_server_unboxingmenu_itemslot_x")
    slotBack:SetSize(self.slotSize, self.slotSize * 1.45)

    local instanceOverride
    local skinEntry = self.skins and self.skins[globalKey]
    local nametagEntry = self.nametags and self.nametags[globalKey]
    if skinEntry or nametagEntry then
        instanceOverride = {}
        if skinEntry then instanceOverride.Skin = skinEntry end
        if nametagEntry then instanceOverride.Nametag = nametagEntry end
        slotBack:SetInstanceDataOverride(instanceOverride)
    end

    slotBack:FillPanel(globalKey, amount, not table.IsEmpty(actions) and actions)

    return slotBack
end

function PANEL:Think()
    if #self.loadingQueue > 0 then
        local nextSlot = self.rowCount * self.slotHeight
        if nextSlot <= (self.scrollPanel:GetTall() + self.scrollPanel.VBar:GetScroll()) then
            local func = self.loadingQueue[1][1]
            local gkey = self.loadingQueue[1][2]
            local itemam = self.loadingQueue[1][3]

            func(gkey, itemam)
            table.remove(self.loadingQueue, 1)
        end
    end
end

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_unboxingmenu_inventory_viewer_x", PANEL, "DPanel")
