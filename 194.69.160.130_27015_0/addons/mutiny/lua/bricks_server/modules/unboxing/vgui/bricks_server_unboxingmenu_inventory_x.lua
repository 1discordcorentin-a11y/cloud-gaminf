-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/vgui/bricks_server_unboxingmenu_inventory_x.lua
local LocalPlayer = LocalPlayer

include("bricks_server/modules/unboxing/vgui/bricks_server_unboxingmenu_storage_popup_x.lua")
include("bricks_server/modules/unboxing/vgui/bricks_server_unboxingmenu_gunrental_popup_x.lua")

local PANEL = {}

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

invSelectedItems = {}
isMultiSelectMode = false

local cv = CreateClientConVar( "brs_unboxing_sequential_inventory_loading", 1, true, false, "If enabled, the inventory will load items based on whether they're visible or not." )

function PANEL:Init()
end

function PANEL:FillPanel()
    BRS_OpenInventoryPanel = self
    local gridWide = self.panelWide
    self.spacing = MutinyUI.M(10)
    self.slotsWide = math.max(1, math.floor( gridWide / BRICKS_SERVER.Func.ScreenScale( 260 ) ))
    self.slotSize = 0.78 * (gridWide - ((self.slotsWide - 1) * self.spacing)) / self.slotsWide

    self.topBar = TDLib( "XeninUI.Panel", self )
    self.topBar:Stick( TOP )
    self.topBar:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
    self.topBar:DockPadding(MutinyUI.M(4), MutinyUI.M(4), MutinyUI.M(4), MutinyUI.M(4))
    self.topBar:SetTall( Scale(60) )

    self.sortChoice = "rarity_high_to_low"

    local backButtonCol = Color(40, 40, 40, 200)

    self.refreshButton = TDLib("DButton", self.topBar)
    self.refreshButton:Stick(LEFT)
    self.refreshButton:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
    self.refreshButton:SetWide(Scale(120))
    self.refreshButton:SetText("")
    self.refreshButton.Alpha = 0
    self.refreshButton.RefreshColor = Color(195, 195, 195)
    self.refreshButton.LastRefresh = 0
    self.refreshButton.RefreshCooldown = 5

    self.refreshButton.Paint = function(s, w, h)
        local canRefresh = CurTime() - s.LastRefresh > s.RefreshCooldown
        local cooldownRemaining = math.max(0, s.RefreshCooldown - (CurTime() - s.LastRefresh))

        draw.RoundedBox(4, 0, 0, w, h, backButtonCol)
        draw.RoundedBox(6, 0, 0, w, h, ColorAlpha(canRefresh and XeninUI.Theme.Accent or Color(100, 100, 100), s.Alpha))

        if cooldownRemaining > 0 then
            draw.SimpleText(string.format("Refresh (%.1fs)", cooldownRemaining), "BRS_X_Unboxing_14", w/2, h/2, Color(200, 200, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        else
            draw.SimpleText("Refresh", "BRS_X_Unboxing_14", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    self.refreshButton.OnCursorEntered = function(s)
        if CurTime() - s.LastRefresh > s.RefreshCooldown then
            s:Lerp("Alpha", 255)
            s:LerpColor("RefreshColor", Color(255, 255, 255))
        end
    end

    self.refreshButton.OnCursorExited = function(s)
        s:Lerp("Alpha", 0)
        s:LerpColor("RefreshColor", Color(195, 195, 195))
    end

    self.refreshButton.DoClick = function(s)
        if CurTime() - s.LastRefresh < s.RefreshCooldown then
            surface.PlaySound("buttons/button10.wav")
            return
        end

        s.LastRefresh = CurTime()

        surface.PlaySound("buttons/button3.wav")

        BRICKS_SERVER.Func.CreateTopNotification("Refreshing inventory...", 2, XeninUI.Theme.Accent)

        net.Start("BRS.Net.RetryUnboxingInventory")
        net.SendToServer()

        timer.Simple(0.5, function()
            if IsValid(self) then
                self:FillInventory()
                BRICKS_SERVER.Func.CreateTopNotification("Inventory refreshed!", 2, XeninUI.Theme.Green)
            end
        end)
    end

    self.sortBy = TDLib( "DButton", self.topBar )
    self.sortBy:Stick(RIGHT)
    self.sortBy:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
    self.sortBy:SetWide( Scale(150) )
    self.sortBy:SetText( "" )
    self.sortBy.Alpha = 0
    self.sortBy.SortButton = Color(195, 195, 195)
    self.sortBy.Paint = function( s, w, h )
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

        draw.SimpleText( buttonText, "BRS_X_Unboxing_14", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.sortBy.OnCursorEntered = function(s)
		s:Lerp("Alpha", 255)
		s:LerpColor("SortButton", Color(255, 255, 255))
	end
	self.sortBy.OnCursorExited = function(s)
		s:Lerp("Alpha", 0)
		s:LerpColor("SortButton", Color(195, 195, 195))
	end

    self.sortBy.DoClick = function(s)
        local sx, sy = s:LocalToScreen(0, s:GetTall())
        local dropdown = XeninUI:DropdownPopup(sx - 12, sy - 12 + MutinyUI.M(6))
        dropdown:AddChoice("Highest Rarity", function()
            self.sortChoice = "rarity_high_to_low"
            self:FillInventory()
        end, color_white, XeninUI.Theme.Green)
        dropdown:AddChoice("Lowest Rarity", function()
            self.sortChoice = "rarity_low_to_high"
            self:FillInventory()
        end, color_white, XeninUI.Theme.Red)
        dropdown:AddChoice("A-Z", function()
            self.sortChoice = "alphabetical_a_z"
            self:FillInventory()
        end, color_white, XeninUI.Theme.Blue)
        dropdown:AddChoice("Z-A", function()
            self.sortChoice = "alphabetical_z_a"
            self:FillInventory()
        end, color_white, XeninUI.Theme.Purple)
    end

    self.groupChoice = "items"

    self.groupChoices = {
        items = {
            Title = "All items",
            Color = XeninUI.Theme.Accent,
            GroupFunc = function(item)
                return true
            end
        },
        weapons = {
            Title = "Weapons",
            Color = XeninUI.Theme.Red,
            GroupFunc = function(item)
                return item.Type == "BoosterCard" or item.Type == "PermWeapon"
            end
        },
        knives = {
            Title = "Knives",
            Color = XeninUI.Theme.Purple,
            GroupFunc = function(item)
                return item.Type == "StatKnife"
            end
        },
        spraycans = {
            Title = "Spray Cans",
            Color = XeninUI.Theme.Orange,
            GroupFunc = function(item)
                return item.Type == "SprayCan"
            end
        },
        accessories = {
            Title = "Accessories",
            Color = XeninUI.Theme.Blue,
            GroupFunc = function(item)
                return item.Type == "Accessory"
            end
        },
        charms = {
            Title = "Charms",
            Color = Color(255, 170, 40),
            GroupFunc = function(item)
                return item.Type == "Charm"
            end
        },
        crystals = {
            Title = "Crystals",
            Color = Color(178, 102, 255),
            GroupFunc = function(item)
                return item.Type == "Crystal"
            end
        },
        pets = {
            Title = "Pets",
            Color = XeninUI.Theme.Accent,
            GroupFunc = function(item)
                return item.Type == "Pet" or item.Type == "GrowthPet"
            end
        },
        cases = {
            Title = "Cases",
            Color = XeninUI.Theme.Yellow,
            GroupFunc = function(item)
                return item.Items
            end
        },
        storage = {
            Title = "Storage Units",
            Color = XeninUI.Theme.Orange,
            GroupFunc = function(item)
                return item.Type == "Storage"
            end
        },
        equipped = {
            Title = "Equipped",
            Color = XeninUI.Theme.Green,
            GroupFunc = function(item,k)
                return LocalPlayer():UnboxingIsItemEquipped(k) or LocalPlayer():IsBoosterCardActive(k)
            end
        },
    }

    self.groupChoiceOrder = { "items", "weapons", "knives", "spraycans", "accessories", "charms", "crystals", "pets", "cases", "storage", "equipped" }

    self.groupBy = TDLib("DButton", self.topBar)
    self.groupBy:Stick(RIGHT)
    self.groupBy:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
    self.groupBy:SetWide(Scale(150))
    self.groupBy:SetText("")
    self.groupBy.Alpha = 0
    self.groupBy.GroupButton = Color(195, 195, 195)
    self.groupBy.Paint = function( s, w, h )
        draw.RoundedBox(4, 0, 0, w, h, backButtonCol)
        draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(self.groupChoice == "skins_1" and XeninUI.Theme.Purple or XeninUI.Theme.Orange, s.Alpha))

        draw.SimpleText( self.groupChoices[self.groupChoice].Title, "BRS_X_Unboxing_14", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.groupBy.OnCursorEntered = function(s)
		s:Lerp("Alpha", 255)
		s:LerpColor("GroupButton", Color(255, 255, 255))
	end
    self.groupBy.OnCursorExited = function(s)
        s:Lerp("Alpha", 0)
        s:LerpColor("GroupButton", Color(195, 195, 195))
    end

    self.groupBy.DoClick = function(s)
        local sx, sy = s:LocalToScreen(0, s:GetTall())
        local dropdown = XeninUI:DropdownPopup(sx - 12, sy - 12 + MutinyUI.M(6))
        for _, k in ipairs(self.groupChoiceOrder) do
            local v = self.groupChoices[k]
            if not v then continue end
            dropdown:AddChoice(v.Title, function()
                if not IsValid(self) then return end
                self.groupChoice = k
                self:FillInventory()
            end, color_white, v.Color)
        end
    end

    self.multiSelectButton = TDLib("DButton", self.topBar)
    self.multiSelectButton:Stick(LEFT)
    self.multiSelectButton:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
    self.multiSelectButton:SetWide(Scale(150))
    self.multiSelectButton:SetText("")

    self.multiSelectButton.Alpha = 0
    self.multiSelectButton.CurrentColor = Color(195, 195, 195)

    self.multiSelectButton.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, backButtonCol)
        draw.RoundedBox(6, 0, 0, w, h, ColorAlpha(isMultiSelectMode and XeninUI.Theme.Green or XeninUI.Theme.Red, s.Alpha))

        draw.SimpleText(isMultiSelectMode and "Exit Multi-Select" or "Multi-Select", "BRS_X_Unboxing_14", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    self.multiSelectButton.OnCursorEntered = function(s)
        s:Lerp("Alpha", 255)
        s:LerpColor("CurrentColor", Color(255, 255, 255))
    end

    self.multiSelectButton.OnCursorExited = function(s)
        s:Lerp("Alpha", 0)
        s:LerpColor("CurrentColor", Color(195, 195, 195))
    end

    self.multiSelectButton.DoClick = function()
        isMultiSelectMode = not isMultiSelectMode
        invSelectedItems = {}
        self:FillInventory()
    end

    self.searchBar = TDLib( "XeninUI.TextEntry", self.topBar )
    self.searchBar:Stick( FILL )
    self.searchBar:DockMargin( Scale(10), Scale(10), Scale(10), Scale(10) )
    self.searchBar:SetWide( ScrW()*0.2 )
    self.searchBar:SetPlaceholder( "Search..." )
    self.searchBar:SetFont( "BRICKS_SERVER_Font30B" )
    self.searchBar.textentry:DockMargin( MutinyUI.M(8), 0, MutinyUI.M(8), 0 )
    self.searchBar:SetTextColor( color_white )
    self.searchBar:SetUpdateOnType(true)
    self.searchBar.OnValueChange = function()
        self:FillInventory()
    end

    self.limitsCache = { items = 0, knives = 0, maxItems = 5, maxKnives = 1 }

    self.limitsStrip = TDLib("XeninUI.Panel", self)
    self.limitsStrip:Stick(TOP)
    self.limitsStrip:DockMargin(Scale(25), 0, Scale(25), 0)
    self.limitsStrip:SetTall(Scale(34))
    self.limitsStrip.Paint = function(s, w, h)
        local cache = self.limitsCache
        local labelFont = "BRS_X_Unboxing_11"
        local countFont = "BRS_X_Unboxing_12"
        local barW = Scale(110)
        local barH = Scale(8)
        local gap = Scale(8)
        local meterGap = Scale(30)
        local cy = h / 2

        local function meterWidth(label, used, max)
            surface.SetFont(labelFont)
            local lw = surface.GetTextSize(label)
            surface.SetFont(countFont)
            local cw = surface.GetTextSize(used .. " / " .. max)
            return lw + gap + barW + gap + cw
        end

        local function drawMeter(x, label, used, max, baseColor)
            local frac = (max > 0) and math.Clamp(used / max, 0, 1) or 0
            local fillCol = (used >= max) and XeninUI.Theme.Red or baseColor

            surface.SetFont(labelFont)
            local lw = surface.GetTextSize(label)
            draw.SimpleText(label, labelFont, x, cy, Color(150, 150, 155), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            x = x + lw + gap

            draw.RoundedBox(barH / 2, x, cy - barH / 2, barW, barH, Color(255, 255, 255, 20))
            if frac > 0 then
                draw.RoundedBox(barH / 2, x, cy - barH / 2, math.max(barH, barW * frac), barH, fillCol)
            end
            x = x + barW + gap

            draw.SimpleText(used .. " / " .. max, countFont, x, cy, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        local itemsW = meterWidth("Items", cache.items, cache.maxItems)
        local knifeW = meterWidth("Knives", cache.knives, cache.maxKnives)
        local startX = (w - (itemsW + meterGap + knifeW)) / 2

        drawMeter(startX, "Items", cache.items, cache.maxItems, XeninUI.Theme.Green)
        drawMeter(startX + itemsW + meterGap, "Knives", cache.knives, cache.maxKnives, XeninUI.Theme.Purple)
    end

    self.scrollPanel = TDLib( "bricks_server_scrollpanel_bar", self )
    self.scrollPanel:Stick( FILL )
    self.scrollPanel:DockMargin( Scale(25), Scale(25), Scale(25), Scale(25) )

    self.loadingQueueLabel = TDLib( "DLabel", self )
    self.loadingQueueLabel:Stick( TOP )
    self.loadingQueueLabel:SetFont( BRICKS_SERVER.UNBOXING.Func.Font(18) )
    self.loadingQueueLabel:SetContentAlignment(5)

    if (not cv:GetBool()) then
        self.loadingQueueLabel:SetVisible(false)
    end

    self.topBar:SetZPos(-4)
    self.loadingQueueLabel:SetZPos(-3)
    self.limitsStrip:SetZPos(-2)
    self.scrollPanel:SetZPos(-1)
    self:InvalidateLayout(true)

    self.grid = TDLib( "DIconLayout", self.scrollPanel )
    self.grid:Stick( TOP )
    self.grid:SetStretchHeight(false)
    self.grid:SetSpaceY( self.spacing )
    self.grid:SetSpaceX( self.spacing )
    self.grid.OnSizeChanged = function(_, width)
        if self.brsGridWidth ~= width then
            self.brsGridWidth = width
            self.brsRelayoutAt = SysTime() + 0.15
        end
    end

    self.loadingQueue = {}

    self.deleteSelectedButton = TDLib("DButton", self.topBar)
self.deleteSelectedButton:Stick(RIGHT)
self.deleteSelectedButton:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
self.deleteSelectedButton:SetWide(Scale(200))
self.deleteSelectedButton:SetText("")
self.deleteSelectedButton.Paint = function(s, w, h)
    draw.RoundedBox(4, 0, 0, w, h, Color(255, 0, 0, 200))
    draw.SimpleText("Delete Selected (" .. #invSelectedItems .. ")", "BRS_X_Unboxing_14", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end
self.deleteSelectedButton.DoClick = function()
    XeninUI:SimpleQuery("Delete Items", "Are you sure you want to delete these items?", "Delete", function()
        if #invSelectedItems > 0 then
            local itemsToSend = {}

            for _, globalKey in ipairs(invSelectedItems) do
                table.insert(itemsToSend, globalKey)
                table.insert(itemsToSend, 1)
            end

            net.Start("BRS.RemoveItemMass")
            net.WriteTable(itemsToSend)
            net.SendToServer()
        end

        invSelectedItems = {}
        self:FillInventory()
        isMultiSelectMode = false
    end, "Cancel")
end

self.storeSelectedButton = TDLib("DButton", self.topBar)
self.storeSelectedButton:Stick(RIGHT)
self.storeSelectedButton:DockMargin(Scale(10), Scale(10), 0, Scale(10))
self.storeSelectedButton:SetWide(Scale(200))
self.storeSelectedButton:SetText("")
self.storeSelectedButton.Paint = function(s, w, h)
    draw.RoundedBox(4, 0, 0, w, h, Color(210, 150, 40, 220))
    draw.SimpleText("Store Selected (" .. #invSelectedItems .. ")", "BRS_X_Unboxing_14", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end
self.storeSelectedButton.DoClick = function()
    if #invSelectedItems == 0 then return end
    if not (BRS_STORAGE and BRS_STORAGE.OpenMassSendPicker) then return end

    BRS_STORAGE.OpenMassSendPicker(invSelectedItems, function()
        invSelectedItems = {}
        isMultiSelectMode = false
        self:FillInventory()
    end)
end

    self:FillInventory()

    hook.Add( "BRS.Hooks.FillUnboxingInventory", self, function()
        self:FillInventory()
    end )
end

function PANEL:AddSlot(globalKey, amount, actions)
    local slotBack = self.grid:Add("bricks_server_unboxingmenu_itemslot_x")
    slotBack:SetSize(self.slotSize, self.slotSize * 1.45)
    slotBack.isInv = true
    if isMultiSelectMode then actions = {} end
    if isMultiSelectMode and string.sub(globalKey, 1, 7) == "RENTED_" then actions = nil end
    slotBack:FillPanel(globalKey, amount, actions)

    if string.sub(globalKey, 1, 7) == "RENTED_" then
        slotBack:AddTag("Rented", Color(210, 150, 40), color_white, true)
    end

    if LocalPlayer():UnboxingIsItemEquipped(globalKey) then
        slotBack:AddIndicator("equipped", Color(0, 255, 0))
    end

    local inventoryData = LocalPlayer():GetUnboxingInventoryData()
    if inventoryData.DefaultBoosterCard == globalKey then
        slotBack:AddIndicator("default", Color(60, 150, 255))
    end

    if self.favSet[globalKey] then
        slotBack:AddIndicator("favorite", Color(255, 215, 0))
    end

    return slotBack
end

function PANEL:GetEquippedCounts()
    local ply = LocalPlayer()
    if not IsValid(ply) then return 0, 0 end

    local invData = ply:GetUnboxingInventoryData()
    local inv = ply:GetUnboxingInventory()
    local items, knives = 0, 0

    for globalKey, itemData in pairs(invData) do
        if not itemData.Equipped then continue end
        local cfg = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(globalKey)

        local isKnife = string.sub(globalKey, 1, 3) == "SK_" or (cfg and cfg.Type == "StatKnife")
        if isKnife then
            knives = knives + 1
        else
            if cfg and (cfg.Type == "Accessory" or cfg.Type == "Pet" or cfg.Type == "GrowthPet" or cfg.Name == "Rocket Boots" or cfg.Name == "Spiderman Gun") then continue end
            items = items + 1
        end
    end

    for globalKey, _ in pairs(inv) do
        if (string.sub(globalKey, 1, 3) == "BC_" or string.sub(globalKey, 1, 7) == "RENTED_") and ply:IsBoosterCardActive(globalKey) then
            items = items + 1
        end
    end

    return items, knives
end

function PANEL:IsItemFavorited(globalKey)
    local favorites = cookie.GetString("favorite_items", "")
    local favTable = string.Split(favorites, ",")
    return table.HasValue(favTable, globalKey)
end

function PANEL:ToggleFavorite(globalKey)
    local favorites = cookie.GetString("favorite_items", "")
    local favTable = string.Split(favorites, ",")

    if table.HasValue(favTable, globalKey) then
        table.RemoveByValue(favTable, globalKey)
        if self.favSet then self.favSet[globalKey] = nil end
    else
        table.insert(favTable, globalKey)
        if self.favSet then self.favSet[globalKey] = true end
    end

    cookie.Set("favorite_items", table.concat(favTable, ","))
    self:FillInventory()
end

hook.Run("BRS.Hooks.RefreshUnboxMenu")

function PANEL:FillInventory()
    self:RecalculateGrid()
    self.grid:Clear()
    self.loadingQueue = {}

    self.favSet = {}
    for _, favKey in ipairs(string.Split(cookie.GetString("favorite_items", ""), ",")) do
        self.favSet[favKey] = true
    end

    if self.limitsCache then
        local items, knives = self:GetEquippedCounts()
        self.limitsCache.items = items
        self.limitsCache.knives = knives
    end

    local allItems = {}
    local favoritedItems = {}
    local searchLower = string.lower(string.Trim(self.searchBar:GetText()))
    local invData = LocalPlayer():GetUnboxingInventoryData() or {}

    for k, v in pairs(LocalPlayer():GetUnboxingInventory()) do
        local configItemTable, itemKey, isItem, isCase, isKey = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(k)

        if not configItemTable then continue end

        if not self.groupChoices[self.groupChoice].GroupFunc(configItemTable,k) then
            continue
        end

        if searchLower ~= "" then
            local nameMatch = string.find(string.lower(configItemTable.Name), searchLower, 1, true)
            local nametagMatch = false
            local crystalMatch = false
            if invData[k] and invData[k].Nametag then
                nametagMatch = string.find(string.lower(invData[k].Nametag), searchLower, 1, true)
            end
            if BRS_CRYSTALS and configItemTable.CrystalType then
                crystalMatch = BRS_CRYSTALS.MatchesGemSearch(configItemTable.CrystalType, searchLower)
            elseif BRS_CRYSTALS and invData[k] then
                local ck = BRS_CRYSTALS.FromInstance(invData[k])
                if ck then
                    local suffix = BRS_CRYSTALS.WeaponSearchSuffix(ck, searchLower)
                    crystalMatch = (suffix and string.find(string.lower(configItemTable.Name), suffix, 1, true))
                        or string.find(string.lower(BRS_CRYSTALS.GetName(ck)), searchLower, 1, true)
                end
            end
            if not nameMatch and not nametagMatch and not crystalMatch then
                continue
            end
        end

        local rarityInfo, rarityKey = BRICKS_SERVER.Func.GetRarityInfo(configItemTable.Rarity or "")

        if (configItemTable.Rarity or "") == "Antique" then
            rarityKey = 0
        end

        if self.favSet[k] then
            table.insert(favoritedItems, {rarityKey, k, v, configItemTable.Name})
        else
            table.insert(allItems, {rarityKey, k, v, configItemTable.Name})
        end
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

    if self.sortChoice == "alphabetical_a_z" then
        table.sort(favoritedItems, function(a, b)
            return string.lower(a[4]) < string.lower(b[4])
        end)
    elseif self.sortChoice == "alphabetical_z_a" then
        table.sort(favoritedItems, function(a, b)
            return string.lower(a[4]) > string.lower(b[4])
        end)
    end

    for _, item in ipairs(allItems) do
        table.insert(favoritedItems, item)
    end

    local sortedItems = favoritedItems
    self.visibleCount = #sortedItems

    local rowPitch = self.slotSize * 1.45 + self.spacing
    self.grid:SetTall( math.max(0, math.ceil(#sortedItems/self.slotsWide) * rowPitch - self.spacing) )

    self.slotCount, self.rowCount = 0, 0

    self.slotHeight = rowPitch

    local index = 0

    for k, v in ipairs( sortedItems ) do

        local gkey, itemam  = v[2], v[3]
        local panelTall = self:GetTall()
        local popoutParent = self

        local func = function(globalKey, itemAmount)

            local configItemTable, itemKey, cType = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey( globalKey )
            local devConfigItemTable = BRICKS_SERVER.DEVCONFIG.UnboxingItemTypes[configItemTable.Type] or {}

            local actions = {}

          if string.sub(globalKey, 1, 7) == "RENTED_" then
                if configItemTable and configItemTable.Type == "BoosterCard" then
                    table.insert( actions, { function()
                        return LocalPlayer():IsBoosterCardActive(globalKey) and "Unequip" or "Equip"
                    end, function()
                        net.Start( LocalPlayer():IsBoosterCardActive(globalKey) and "BRS.Net.RentUnequip" or "BRS.Net.RentEquip" )
                            net.WriteString( globalKey )
                        net.SendToServer()
                    end } )
                    if configItemTable.BoosterData then
                        table.insert( actions, { "Inspect", function()
                            self.popoutPanel = TDLib("bricks_server_unboxingmenu_boosterview_popup_x", popoutParent)
                            self.popoutPanel:SetPos(0, 0)
                            self.popoutPanel:SetSize(self.panelWide, panelTall)
                            self.popoutPanel:FillPanel(configItemTable, false, true, globalKey)
                            self.popoutPanel:CreatePopout()
                        end } )
                    end
                else
                    table.insert( actions, { function()
                        return LocalPlayer():UnboxingIsItemEquipped(globalKey) and "Unequip" or "Equip"
                    end, function()
                        net.Start( LocalPlayer():UnboxingIsItemEquipped(globalKey) and "BRS.Net.RentUnequip" or "BRS.Net.RentEquip" )
                            net.WriteString( globalKey )
                        net.SendToServer()
                    end } )
                end
                table.insert( actions, { "Rental Info", function()
                    local held = (BRS_RENTALS and BRS_RENTALS.Held or {})[globalKey]
                    if held then
                        BRICKS_SERVER.Func.CreateTopNotification("Rented from " .. (held.ownerName or "someone") .. ". " .. BRS_RENTALS.FormatTimeLeft(held.expiry) .. ".", 5, BRICKS_SERVER.DEVCONFIG.BaseThemes.Blue)
                    else
                        BRICKS_SERVER.Func.CreateTopNotification("This is a rented item. It returns to the owner when the timer ends.", 5, BRICKS_SERVER.DEVCONFIG.BaseThemes.Blue)
                    end
                end } )
          elseif (cType == "BC") then
    if configItemTable.BoosterData then
        table.insert(actions, {"Inspect", function()
            self.popoutPanel = TDLib("bricks_server_unboxingmenu_boosterview_popup_x", popoutParent)
            self.popoutPanel:SetPos(0, 0)
            self.popoutPanel:SetSize(self.panelWide, panelTall)
            self.popoutPanel:FillPanel(configItemTable, false, true, globalKey)
            self.popoutPanel:CreatePopout()
        end})
    end

    local isEquipped = LocalPlayer():IsBoosterCardActive(globalKey)

    table.insert(actions, {isEquipped and "Unequip" or "Equip", function()
        net.Start("BRS.Net.EquipBoostercard")
            net.WriteString(globalKey)
        net.SendToServer()
    end})

    if isEquipped then
        local isDefault = LocalPlayer():GetUnboxingInventoryData().DefaultBoosterCard == globalKey
        table.insert(actions, {isDefault and "Remove as Default" or "Set as Default Spawn", function()
            net.Start("BRS.Net.SetDefaultBoosterCard")
                net.WriteString(isDefault and "" or globalKey)
            net.SendToServer()
        end})
    end

    table.insert(actions, {self.favSet[globalKey] and "Unfavorite" or "Favorite", function()
        self:ToggleFavorite(globalKey)
    end})

    table.insert(actions, {"Ranking", function()
        self.popoutPanel = TDLib("bricks_server_unboxingmenu_rankings_popup_x", popoutParent)
        self.popoutPanel:SetPos(0, 0)
        self.popoutPanel:SetSize(self.panelWide, panelTall)
        self.popoutPanel:FillPanel(configItemTable, false, true, globalKey)
        self.popoutPanel:CreatePopout()
    end})

    table.insert(actions, {"Appraise", function()
        self.popoutPanel = TDLib("bricks_server_unboxingmenu_appraise_popup_x", popoutParent)
        self.popoutPanel:SetPos(0, 0)
        self.popoutPanel:SetSize(self.panelWide, panelTall)
        self.popoutPanel:FillPanel(configItemTable, false, true, globalKey)
        self.popoutPanel:CreatePopout()
    end})

    table.insert(actions, {"Trade History", function()
        self.popoutPanel = TDLib("bricks_server_unboxingmenu_itemhistory_popup_x", popoutParent)
        self.popoutPanel:SetPos(0, 0)
        self.popoutPanel:SetSize(self.panelWide, panelTall)
        self.popoutPanel:FillPanel(configItemTable, false, true, globalKey)
        self.popoutPanel:CreatePopout()
    end})

            elseif( cType == "ITEM" ) then

                if configItemTable.Type == "StatKnife" then
                    table.insert(actions, {"Inspect", function()
                        self.popoutPanel = TDLib("bricks_server_unboxingmenu_statknife_popup_x", popoutParent)
                        self.popoutPanel:SetPos(0, 0)
                        self.popoutPanel:SetSize(self.panelWide, panelTall)
                        self.popoutPanel:FillPanel(configItemTable, false, true, globalKey)
                        self.popoutPanel:CreatePopout()
                    end})
                end

                if( devConfigItemTable.EquipFunction or devConfigItemTable.UnEquipFunction ) then
                    table.insert( actions, { function()
                        return LocalPlayer():UnboxingIsItemEquipped(globalKey) and "Unequip" or "Equip"
                    end, function()
                        net.Start( LocalPlayer():UnboxingIsItemEquipped(globalKey) and "BRS.Net.UnEquipUnboxingItem" or "BRS.Net.EquipUnboxingItem" )
                            net.WriteString( globalKey )
                        net.SendToServer()
                    end } )

                end

                if ( devConfigItemTable.PurgeEquipFunction or devConfigItemTable.PurgeUnEquipFunction ) then
                    table.insert( actions, { function()
                        return LocalPlayer():UnboxingIsItemPurgeEquipped(globalKey) and "Unequip for Purge" or "Equip for Purge"
                    end, function()
                        net.Start( LocalPlayer():UnboxingIsItemPurgeEquipped(globalKey) and "BRS.Net.PurgeUnEquipUnboxingItem" or "BRS.Net.PurgeEquipUnboxingItem" )
                            net.WriteString( globalKey )
                        net.SendToServer()
                    end } )
                end
                if ( devConfigItemTable.AccEquipFunction or devConfigItemTable.AccUnEquipFunction ) then

                    table.insert( actions, { function()
                        return LocalPlayer():SH_HasAccessoryEquipped(configItemTable.ReqInfo[1]) and "Unequip Accessory" or "Equip Accessory"
                    end, function()
                        net.Start( LocalPlayer():SH_HasAccessoryEquipped(configItemTable.ReqInfo[1]) and "BRS.Net.AccUnEquipUnboxingItem" or "BRS.Net.AccEquipUnboxingItem" )
                            net.WriteString( globalKey )
                        net.SendToServer()
                    end } )

                    table.insert( actions, { "Adjust / Recolour", function()
                        self.popoutPanel = TDLib("bricks_server_unboxingmenu_accadjust_editor_popup_x", popoutParent)
                        self.popoutPanel:SetPos(0, 0)
                        self.popoutPanel:SetSize(self.panelWide, panelTall)
                        self.popoutPanel:CreatePopout()
                        self.popoutPanel:FillPanel(globalKey, configItemTable)
                    end } )

                end

                if ( devConfigItemTable.PetEquipFunction or devConfigItemTable.PetUnEquipFunction ) then
                    table.insert( actions, { function()
                        return LocalPlayer():UnboxingIsItemEquipped(globalKey) and "Unequip Pet" or "Equip Pet"
                    end, function()
                        net.Start( LocalPlayer():UnboxingIsItemEquipped(globalKey) and "BRS.Net.PetUnEquipUnboxingItem" or "BRS.Net.PetEquipUnboxingItem" )
                            net.WriteString( globalKey )
                        net.SendToServer()
                    end } )
                    table.insert( actions, { "Name / Rename Pet", function()
                        BRICKS_SERVER.Func.StringRequest( "Name / Rename Pet", "First name is free. Renaming uses one Nametag (500 scrap from the scrap shop).", "", function( text )
                            net.Start("DPets_UpdatePetName")
                                net.WriteString(text)
                                net.WriteString(globalKey)
                            net.SendToServer()
                        end, function() end, BRICKS_SERVER.Func.L( "ok" ), BRICKS_SERVER.Func.L( "cancel" ), false, 24 )
                    end } )
                end
                if globalKey == "NAMETAG" then
                    table.insert(actions, {"Use", function()
                        self.popoutPanel = TDLib("bricks_server_unboxingmenu_nametag_popup_x", popoutParent)
                        self.popoutPanel:SetPos(0, 0)
                        self.popoutPanel:SetSize(self.panelWide, panelTall)
                        self.popoutPanel:FillPanel()
                        self.popoutPanel:CreatePopout()
                    end})
                end
                if configItemTable.Type == "Crystal" then
                    table.insert(actions, {"Apply to Weapon", function()
                        self.popoutPanel = TDLib("bricks_server_unboxingmenu_crystal_popup_x", popoutParent)
                        self.popoutPanel:SetPos(0, 0)
                        self.popoutPanel:SetSize(self.panelWide, panelTall)
                        self.popoutPanel:FillPanel(globalKey, configItemTable)
                        if IsValid(self.popoutPanel) and not self.popoutPanel.invalid then
                            self.popoutPanel:CreatePopout()
                        elseif IsValid(self.popoutPanel) then
                            self.popoutPanel:Remove()
                        end
                    end})
                end
                if configItemTable.Type == "SprayCan" then
                    table.insert(actions, {"Use", function()
                        self.popoutPanel = TDLib("bricks_server_unboxingmenu_spraycan_popup_x", popoutParent)
                        self.popoutPanel:SetPos(0, 0)
                        self.popoutPanel:SetSize(self.panelWide, panelTall)
                        self.popoutPanel:FillPanel(globalKey, configItemTable)
                        self.popoutPanel:CreatePopout()
                    end})
                end
                if configItemTable.Type == "Charm" then
                    table.insert(actions, {"Use", function()
                        self.popoutPanel = TDLib("bricks_server_unboxingmenu_charm_popup_x", popoutParent)
                        self.popoutPanel:SetPos(0, 0)
                        self.popoutPanel:SetSize(self.panelWide, panelTall)
                        self.popoutPanel:FillPanel(globalKey, configItemTable)
                        self.popoutPanel:CreatePopout()
                    end})
                end

                table.insert(actions, {self.favSet[globalKey] and "Unfavorite" or "Favorite", function()
                    self:ToggleFavorite(globalKey)
                end})

                table.insert(actions, {"Appraise", function()
                    self.popoutPanel = TDLib("bricks_server_unboxingmenu_appraise_popup_x", popoutParent)
                    self.popoutPanel:SetPos(0, 0)
                    self.popoutPanel:SetSize(self.panelWide, panelTall)
                    self.popoutPanel:FillPanel(configItemTable, false, true, globalKey)
                    self.popoutPanel:CreatePopout()
                end})
            elseif( cType == "PET" ) then
                if configItemTable.Type == "GrowthPet" then
                    table.insert(actions, {"Inspect", function()
                        self.popoutPanel = TDLib("bricks_server_unboxingmenu_petinspect_popup_x", popoutParent)
                        self.popoutPanel:SetPos(0, 0)
                        self.popoutPanel:SetSize(self.panelWide, panelTall)
                        self.popoutPanel:FillPanel(configItemTable, false, true, globalKey)
                        self.popoutPanel:CreatePopout()
                    end})
                end
                if ( devConfigItemTable.PetEquipFunction or devConfigItemTable.PetUnEquipFunction ) then
                    table.insert( actions, { function()
                        return LocalPlayer():UnboxingIsItemEquipped(globalKey) and "Unequip Pet" or "Equip Pet"
                    end, function()
                        net.Start( LocalPlayer():UnboxingIsItemEquipped(globalKey) and "BRS.Net.PetUnEquipUnboxingItem" or "BRS.Net.PetEquipUnboxingItem" )
                            net.WriteString( globalKey )
                        net.SendToServer()
                    end } )
                    table.insert( actions, { "Name / Rename Pet", function()
                        BRICKS_SERVER.Func.StringRequest( "Name / Rename Pet", "First name is free. Renaming uses one Nametag (500 scrap from the scrap shop).", "", function( text )
                            net.Start("DPets_UpdatePetName")
                                net.WriteString(text)
                                net.WriteString(globalKey)
                            net.SendToServer()
                        end, function() end, BRICKS_SERVER.Func.L( "ok" ), BRICKS_SERVER.Func.L( "cancel" ), false, 24 )
                    end } )
                end
                table.insert(actions, {self.favSet[globalKey] and "Unfavorite" or "Favorite", function()
                    self:ToggleFavorite(globalKey)
                end})
                table.insert(actions, {"Appraise", function()
                    self.popoutPanel = TDLib("bricks_server_unboxingmenu_appraise_popup_x", popoutParent)
                    self.popoutPanel:SetPos(0, 0)
                    self.popoutPanel:SetSize(self.panelWide, panelTall)
                    self.popoutPanel:FillPanel(configItemTable, false, true, globalKey)
                    self.popoutPanel:CreatePopout()
                end})
            elseif( cType == "CASE" ) then
                table.insert( actions, { "Open", function()
                    local canOpen, message = LocalPlayer():UnboxingCanOpenCase( itemKey )
                    if( not canOpen ) then
                        BRICKS_SERVER.Func.CreateTopNotification( message, 3, BRICKS_SERVER.DEVCONFIG.BaseThemes.Red )
                        return
                    end

                    self.popoutPanel = TDLib( "bricks_server_unboxingmenu_caseview_popup_x", self )
                    self.popoutPanel:SetPos( 0, 0 )
                    self.popoutPanel:SetSize( self.panelWide, panelTall )
                    self.popoutPanel:CreatePopout()
                    self.popoutPanel:FillPanel( itemKey, false, true, false, true )
                end } )
                table.insert( actions, { BRICKS_SERVER.Func.L( "view" ), function()
                    self.popoutPanel = TDLib( "bricks_server_unboxingmenu_caseview_popup_x", self )
                    self.popoutPanel:SetPos( 0, 0 )
                    self.popoutPanel:SetSize( self.panelWide, panelTall )
                    self.popoutPanel:CreatePopout()
                    self.popoutPanel:FillPanel( itemKey, false, true )
                end } )
                table.insert( actions, { "Quick Open", function()
                    local caseKey = tonumber( string.Replace( globalKey, "CASE_", "" ) )
                    if( not caseKey ) then return end
                    local owned = math.Clamp( LocalPlayer():GetUnboxingInventory()[globalKey] or 0, 1, 1000 )
                    BRICKS_SERVER.Func.StringRequest( "Quick Open", "How many cases do you want to open?", owned, function( text )
                        local amount = math.floor( tonumber( text ) or 0 )
                        if amount < 1 then return end
                        net.Start( "BRS.Net.UnboxingOpenAll" )
                        net.WriteUInt( caseKey, 32 )
                        net.WriteUInt( math.min( amount, 1000 ), 16 )
                    net.SendToServer()
                    local popParent = self:GetParent()
                    popParent:GetParent():Remove()

                    end, function() end, BRICKS_SERVER.Func.L( "ok" ), BRICKS_SERVER.Func.L( "cancel" ), true )

                end } )
                if( configItemTable.Model and BRICKS_SERVER.DEVCONFIG.UnboxingCaseModels[configItemTable.Model] ) then
                    table.insert( actions, { BRICKS_SERVER.Func.L( "unboxingPlace" ), function()
                        BRICKS_SERVER.UNBOXING.Func.StartPlacingCase( itemKey )
                    end } )
                end
                table.insert(actions, {"Appraise", function()
                    self.popoutPanel = TDLib("bricks_server_unboxingmenu_appraise_popup_x", popoutParent)
                    self.popoutPanel:SetPos(0, 0)
                    self.popoutPanel:SetSize(self.panelWide, panelTall)
                    self.popoutPanel:FillPanel(configItemTable, false, true, globalKey)
                    self.popoutPanel:CreatePopout()
                end})
            elseif( cType == "KEY" ) then
                table.insert( actions, { BRICKS_SERVER.Func.L( "view" ), function()
                    local keyTable = BRICKS_SERVER.CONFIG.UNBOXING.Keys[itemKey]

                    self.popoutPanel = TDLib( "bricks_server_unboxingmenu_keyview_popup_x", self )
                    self.popoutPanel:SetPos( 0, 0 )
                    self.popoutPanel:SetSize( self.panelWide, panelTall )
                    self.popoutPanel:CreatePopout( itemKey )
                    self.popoutPanel:FillPanel( keyTable, false, true )
                end } )
                table.insert( actions, { "Use on Case", function()
                    local keyTable = BRICKS_SERVER.CONFIG.UNBOXING.Keys[itemKey]
                    if not keyTable then return end

                    self.popoutPanel = TDLib( "bricks_server_unboxingmenu_usekey_popup_x", self )
                    self.popoutPanel:SetPos( 0, 0 )
                    self.popoutPanel:SetSize( self.panelWide, panelTall )
                    self.popoutPanel:CreatePopout( itemKey )
                    self.popoutPanel:FillPanel( itemKey, keyTable )
                end } )
                table.insert(actions, {"Appraise", function()
                    self.popoutPanel = TDLib("bricks_server_unboxingmenu_appraise_popup_x", popoutParent)
                    self.popoutPanel:SetPos(0, 0)
                    self.popoutPanel:SetSize(self.panelWide, panelTall)
                    self.popoutPanel:FillPanel(configItemTable, false, true, globalKey)
                    self.popoutPanel:CreatePopout()
                end})
            elseif( cType == "SK" ) then
                table.insert(actions, {"Inspect", function()
                    self.popoutPanel = TDLib("bricks_server_unboxingmenu_statknife_popup_x", popoutParent)
                    self.popoutPanel:SetPos(0, 0)
                    self.popoutPanel:SetSize(self.panelWide, panelTall)
                    self.popoutPanel:FillPanel(configItemTable, false, true, globalKey)
                    self.popoutPanel:CreatePopout()
                end})
                if isstring(globalKey) and string.sub(globalKey, 1, 3) == "SK_" then
                    table.insert(actions, {"Ranking", function()
                        self.popoutPanel = TDLib("bricks_server_unboxingmenu_rankings_popup_x", popoutParent)
                        self.popoutPanel:SetPos(0, 0)
                        self.popoutPanel:SetSize(self.panelWide, panelTall)
                        self.popoutPanel:FillPanel(configItemTable, false, true, globalKey)
                        self.popoutPanel:CreatePopout()
                    end})
                end
                table.insert(actions, {"Appraise", function()
                    self.popoutPanel = TDLib("bricks_server_unboxingmenu_appraise_popup_x", popoutParent)
                    self.popoutPanel:SetPos(0, 0)
                    self.popoutPanel:SetSize(self.panelWide, panelTall)
                    self.popoutPanel:FillPanel(configItemTable, false, true, globalKey)
                    self.popoutPanel:CreatePopout()
                end})
                table.insert(actions, {"Trade History", function()
                    self.popoutPanel = TDLib("bricks_server_unboxingmenu_itemhistory_popup_x", popoutParent)
                    self.popoutPanel:SetPos(0, 0)
                    self.popoutPanel:SetSize(self.panelWide, panelTall)
                    self.popoutPanel:FillPanel(configItemTable, false, true, globalKey)
                    self.popoutPanel:CreatePopout()
                end})
                table.insert( actions, { function()
                    return LocalPlayer():UnboxingIsItemEquipped(globalKey) and "Unequip" or "Equip"
                end, function()
                    net.Start( LocalPlayer():UnboxingIsItemEquipped(globalKey) and "BRS.Net.UnEquipUnboxingItem" or "BRS.Net.EquipUnboxingItem" )
                        net.WriteString( globalKey )
                    net.SendToServer()
                end } )
                table.insert(actions, {self.favSet[globalKey] and "Unfavorite" or "Favorite", function()
                    self:ToggleFavorite(globalKey)
                end})
            elseif( cType == "STORAGE" ) then
                table.insert(actions, {"Open", function()
                    self.popoutPanel = TDLib("bricks_server_unboxingmenu_storage_popup_x", popoutParent)
                    self.popoutPanel:SetPos(0, 0)
                    self.popoutPanel:SetSize(self.panelWide, panelTall)
                    self.popoutPanel:FillPanel(globalKey)
                    self.popoutPanel:CreatePopout()
                end})
            end

            if BRS_STORAGE and BRS_STORAGE.IsStorable and BRS_STORAGE.IsStorable(globalKey) then
                table.insert(actions, {"Send to Storage Unit", function()
                    BRS_STORAGE.OpenSendPicker(globalKey)
                end})
            end


            self.slotCount = self.slotCount + 1
            if (self.slotCount > self.slotsWide) then
                self.slotCount = 0
                self.rowCount = self.rowCount + 1
            end

            self:AddSlot( globalKey, itemAmount or 1, not table.IsEmpty(actions) and actions )

        end
        local itemTop = math.floor(index / self.slotsWide) * rowPitch
        index = index + 1

        local viewportBottom = self.scrollPanel:GetTall() + self.scrollPanel.VBar:GetScroll()

        if (cv:GetBool() and itemTop > viewportBottom) then
            table.insert( self.loadingQueue, { func, gkey, itemam, itemTop } )
            continue
        else
            func( gkey, itemam )
        end

        self.grid:InvalidateChildren(true)
    end

end

local emptyCol = Color(150, 150, 150)

function PANEL:Paint( w, h )
    if self.visibleCount ~= 0 or not IsValid(self.scrollPanel) then return end

    local x, y = self.scrollPanel:GetPos()
    local text = (IsValid(self.searchBar) and self.searchBar:GetText() ~= "") and "No items match your search" or "No items here yet"
    draw.SimpleText(text, BRICKS_SERVER.UNBOXING.Func.Font(18), x + self.scrollPanel:GetWide() / 2, y + MutinyUI.M(60), emptyCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

function PANEL:GetNextSlotIsInvisible()

    local nextSlot = self.rowCount * self.slotHeight

    return nextSlot > (self.scrollPanel:GetTall() + self.scrollPanel.VBar:GetScroll())

end

function PANEL:LayoutWidth()
    local parent = self:GetParent()
    if( not IsValid(parent) or parent:GetWide() <= 0 ) then return self:GetWide() end

    local padLeft, _, padRight = parent:GetDockPadding()
    local marginLeft, _, marginRight = self:GetDockMargin()
    return parent:GetWide() - padLeft - padRight - marginLeft - marginRight
end

function PANEL:RecalculateGrid()
    local gridWide = self:LayoutWidth()
    if( gridWide <= 0 ) then return false end

    local spacing = self.spacing or MutinyUI.M(10)
    local slotsWide = math.max(1, math.floor( gridWide / BRICKS_SERVER.Func.ScreenScale( 260 ) ))
    local slotSize = 0.78 * (gridWide - ((slotsWide - 1) * spacing)) / slotsWide

    local scroll = self.scrollPanel
    local available = 0
    if IsValid(scroll) then
        local padLeft, _, padRight = self:GetDockPadding()
        local marginLeft, _, marginRight = scroll:GetDockMargin()
        available = gridWide - padLeft - padRight - marginLeft - marginRight - scroll.VBar:GetWide()
    end
    if available > 0 then
        slotsWide = math.max(1, math.floor((available + spacing) / (slotSize + spacing)))
        slotSize = math.floor((available - (slotsWide - 1) * spacing) / slotsWide)
    end

    if( slotSize <= 0 ) then return false end
    if( self.slotsWide == slotsWide and math.abs( (self.slotSize or 0) - slotSize ) < 0.5 ) then return false end

    self.panelWide = gridWide
    self.slotsWide = slotsWide
    self.slotSize = slotSize

    return true
end

function PANEL:OnSizeChanged( newW, newH )
    if( not self.grid ) then return end
    self.brsRelayoutAt = SysTime() + 0.15
end

function PANEL:Think()
    if( self.brsRelayoutAt and SysTime() >= self.brsRelayoutAt ) then
        self.brsRelayoutAt = nil
        if( self:RecalculateGrid() and self.FillInventory ) then
            self:FillInventory()
        end
    end

    if( #self.loadingQueue > 0 ) then
        self.loadingQueueLabel:SetVisible(true)
        self.loadingQueueLabel:SetText( #self.loadingQueue .. " items not loaded yet. Scroll to see the rest of your inventory." )

        local loadBelow = self.scrollPanel:GetTall() + self.scrollPanel.VBar:GetScroll() + self.scrollPanel:GetTall()
        local loaded = 0

        while (#self.loadingQueue > 0 and loaded < 16) do
            local entry = self.loadingQueue[1]
            if (entry[4] > loadBelow) then break end
            entry[1]( entry[2], entry[3] )
            table.remove( self.loadingQueue, 1 )
            loaded = loaded + 1
        end
    elseif (self.loadingQueueLabel) then
        self.loadingQueueLabel:SetVisible(false)
    end
    self.deleteSelectedButton:SetVisible(isMultiSelectMode)
    self.storeSelectedButton:SetVisible(isMultiSelectMode)
    self.groupBy:SetVisible(not isMultiSelectMode)
    self.sortBy:SetVisible(not isMultiSelectMode)
    self.refreshButton:SetVisible(not isMultiSelectMode)

end

vgui.Register( "bricks_server_unboxingmenu_inventory_x", PANEL, "DPanel" )

