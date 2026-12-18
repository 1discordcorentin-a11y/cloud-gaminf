-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/vgui/bricks_server_unboxingmenu_itemsearch_x.lua
local PANEL = {}

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

PANEL.NextSearchTime = 0
PANEL.SearchCooldown = 3

local nameCache = {}
local gradMat = Material("vgui/gradient-l")
local grayFallback = Color(150, 150, 150)

local function IsSteamID(str)
    return str and #str >= 17 and string.match(str, "^%d+$") ~= nil
end

local function ResolveNameAsync(steamid, callback)
    if nameCache[steamid] then
        callback(nameCache[steamid])
        return
    end

    local ply = player.GetBySteamID64(steamid)
    if IsValid(ply) then
        nameCache[steamid] = ply:Nick()
        callback(ply:Nick())
        return
    end

    steamworks.RequestPlayerInfo(steamid, function(name)
        if name and name ~= "" then
            nameCache[steamid] = name
            callback(name)
        end
    end)
end

function PANEL:Init()
    self.selectedType = nil
    self.selectedRarity = nil
    self.searchText = ""
    self.onlineOnly = false
end

function PANEL:FillPanel()
    self.panelWide = self.panelWide or self:GetWide()

    self.filterBar = TDLib("DPanel", self)
    self.filterBar:Dock(TOP)
    self.filterBar:SetTall(Scale(50))
    self.filterBar:DockMargin(Scale(25), Scale(15), Scale(25), 0)
    self.filterBar.Paint = function(s, w, h)
        draw.RoundedBox(8, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
    end

    self.typeBtn = TDLib("DButton", self.filterBar)
    self.typeBtn:Dock(LEFT)
    self.typeBtn:SetWide(Scale(130))
    self.typeBtn:DockMargin(Scale(8), Scale(8), Scale(4), Scale(8))
    self.typeBtn:SetText("")
    self.typeBtn.label = "All Types"
    self.typeBtn.hoverAlpha = 0
    self.typeBtn.Paint = function(s, w, h)
        draw.RoundedBox(6, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1))
        draw.RoundedBox(6, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Accent, s.hoverAlpha))
        draw.SimpleText(s.label, "BRS_X_Unboxing_12", w / 2, h / 2, Color(200, 200, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.typeBtn.OnCursorEntered = function(s) s:Lerp("hoverAlpha", 40) end
    self.typeBtn.OnCursorExited = function(s) s:Lerp("hoverAlpha", 0) end
    self.typeBtn.DoClick = function(s)
        local x, y = s:LocalToScreen(0, s:GetTall())
        local dropdown = XeninUI:DropdownPopup(x, y)

        dropdown:AddChoice("All Types", function()
            self.selectedType = nil
            s.label = "All Types"
        end, Color(200, 200, 200), Color(75, 75, 75))

        dropdown:AddChoice("Weapons", function()
            self.selectedType = "Weapons"
            s.label = "Weapons"
        end, Color(200, 200, 200), Color(75, 75, 75))

        dropdown:AddChoice("Gems", function()
            self.selectedType = "Crystals"
            s.label = "Gems"
        end, Color(200, 200, 200), Color(75, 75, 75))

        dropdown:AddChoice("Knives", function()
            self.selectedType = "Knives"
            s.label = "Knives"
        end, Color(200, 200, 200), Color(75, 75, 75))

        dropdown:AddChoice("Cases", function()
            self.selectedType = "Cases"
            s.label = "Cases"
        end, Color(200, 200, 200), Color(75, 75, 75))

        dropdown:AddChoice("Keys", function()
            self.selectedType = "Keys"
            s.label = "Keys"
        end, Color(200, 200, 200), Color(75, 75, 75))

        dropdown:AddChoice("Spray Cans", function()
            self.selectedType = "SprayCans"
            s.label = "Spray Cans"
        end, Color(200, 200, 200), Color(75, 75, 75))

        dropdown:AddChoice("Pets", function()
            self.selectedType = "Pets"
            s.label = "Pets"
        end, Color(200, 200, 200), Color(75, 75, 75))

        dropdown:AddChoice("Accessories", function()
            self.selectedType = "Accessories"
            s.label = "Accessories"
        end, Color(200, 200, 200), Color(75, 75, 75))

        dropdown:AddChoice("Growth Pets", function()
            self.selectedType = "GrowthPets"
            s.label = "Growth Pets"
        end, Color(200, 200, 200), Color(75, 75, 75))
    end

    self.rarityBtn = TDLib("DButton", self.filterBar)
    self.rarityBtn:Dock(LEFT)
    self.rarityBtn:SetWide(Scale(140))
    self.rarityBtn:DockMargin(Scale(4), Scale(8), Scale(4), Scale(8))
    self.rarityBtn:SetText("")
    self.rarityBtn.label = "All Rarities"
    self.rarityBtn.labelColor = Color(200, 200, 200)
    self.rarityBtn.hoverAlpha = 0
    self.rarityBtn.Paint = function(s, w, h)
        draw.RoundedBox(6, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1))
        draw.RoundedBox(6, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Accent, s.hoverAlpha))
        draw.SimpleText(s.label, "BRS_X_Unboxing_12", w / 2, h / 2, s.labelColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.rarityBtn.OnCursorEntered = function(s) s:Lerp("hoverAlpha", 40) end
    self.rarityBtn.OnCursorExited = function(s) s:Lerp("hoverAlpha", 0) end
    self.rarityBtn.DoClick = function(s)
        local x, y = s:LocalToScreen(0, s:GetTall())
        local dropdown = XeninUI:DropdownPopup(x, y)

        dropdown:AddChoice("All Rarities", function()
            self.selectedRarity = nil
            s.label = "All Rarities"
            s.labelColor = Color(200, 200, 200)
        end, Color(200, 200, 200), Color(75, 75, 75))

        local rarities = (BS_ConfigCopyTable or BRICKS_SERVER.CONFIG).GENERAL.Rarities or {}
        for i = 1, #rarities do
            local rarityData = rarities[i]
            if not rarityData then continue end
            local rarityName = rarityData[1]
            local rarityColor = BRICKS_SERVER.Func.GetRarityColor(rarityData)

            dropdown:AddChoice(rarityName, function()
                self.selectedRarity = rarityName
                s.label = rarityName
                s.labelColor = rarityColor or Color(200, 200, 200)
            end, rarityColor, Color(75, 75, 75))
        end
    end

    self.onlineBtn = TDLib("DButton", self.filterBar)
    self.onlineBtn:Dock(LEFT)
    self.onlineBtn:SetWide(Scale(120))
    self.onlineBtn:DockMargin(Scale(4), Scale(8), Scale(4), Scale(8))
    self.onlineBtn:SetText("")
    self.onlineBtn.label = "All Players"
    self.onlineBtn.labelColor = Color(200, 200, 200)
    self.onlineBtn.hoverAlpha = 0
    self.onlineBtn.Paint = function(s, w, h)
        draw.RoundedBox(6, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1))
        draw.RoundedBox(6, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Accent, s.hoverAlpha))
        draw.SimpleText(s.label, "BRS_X_Unboxing_12", w / 2, h / 2, s.labelColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.onlineBtn.OnCursorEntered = function(s) s:Lerp("hoverAlpha", 40) end
    self.onlineBtn.OnCursorExited = function(s) s:Lerp("hoverAlpha", 0) end
    self.onlineBtn.DoClick = function(s)
        self.onlineOnly = not self.onlineOnly
        s.label = self.onlineOnly and "Online Only" or "All Players"
        s.labelColor = self.onlineOnly and XeninUI.Theme.Accent or Color(200, 200, 200)
    end

    self.searchBar = TDLib("XeninUI.TextEntry", self.filterBar)
    self.searchBar:Dock(FILL)
    self.searchBar:DockMargin(Scale(4), Scale(8), Scale(4), Scale(8))
    self.searchBar:SetPlaceholder("Search items, gems or weapon prefixes...")
    self.searchBar:SetFont("BRS_X_Unboxing_12")
    self.searchBar:SetTextColor(color_white)
    self.searchBar:SetUpdateOnType(true)
    self.searchBar.OnValueChange = function(s, text)
        self.searchText = text
    end
    self.searchBar.textentry.OnEnter = function()
        self:SendSearchRequest()
    end

    self.searchBtn = TDLib("XeninUI.ButtonV2", self.filterBar)
    self.searchBtn:Dock(RIGHT)
    self.searchBtn:SetWide(Scale(90))
    self.searchBtn:DockMargin(Scale(4), Scale(8), Scale(8), Scale(8))
    self.searchBtn:SetText("Search")
    self.searchBtn:SetFont("BRS_X_Unboxing_14")
    self.searchBtn:SetRoundness(6)
    self.searchBtn:SetSolidColor(XeninUI.Theme.Green)
    self.searchBtn.DoClick = function()
        self:SendSearchRequest()
    end

    self.statusBar = TDLib("DPanel", self)
    self.statusBar:Dock(TOP)
    self.statusBar:SetTall(Scale(30))
    self.statusBar:DockMargin(Scale(25), Scale(10), Scale(25), 0)
    self.statusBar.statusText = "Use the filters above and click Search"
    self.statusBar.statusColor = BRICKS_SERVER.Func.GetTheme(6, 75)
    self.statusBar.Paint = function(s, w, h)
        draw.SimpleText(s.statusText, "BRS_X_Unboxing_12", 0, h / 2, s.statusColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    self.resultScroll = TDLib("bricks_server_scrollpanel_bar", self)
    self.resultScroll:Dock(FILL)
    self.resultScroll:DockMargin(Scale(25), Scale(10), Scale(25), Scale(25))
end

function PANEL:SendSearchRequest()
    if CurTime() < self.NextSearchTime then
        local remaining = math.ceil(self.NextSearchTime - CurTime())
        self.statusBar.statusText = "Please wait " .. remaining .. "s before searching again..."
        self.statusBar.statusColor = Color(255, 100, 100)
        return
    end

    self.NextSearchTime = CurTime() + self.SearchCooldown
    self:ShowLoading()

    net.Start("BRS.Net.SearchItems")
        net.WriteString(self.searchText or "")
        net.WriteString(self.selectedType or "")
        net.WriteString(self.selectedRarity or "")
        net.WriteBool(self.onlineOnly or false)
    net.SendToServer()
end

function PANEL:ShowLoading()
    self.resultScroll:Clear()

    local searchingText = self.onlineOnly and "Searching online players..." or "Searching all inventories..."
    self.statusBar.statusText = searchingText
    self.statusBar.statusColor = BRICKS_SERVER.Func.GetTheme(6, 150)

    local loadingPanel = TDLib("DPanel", self.resultScroll)
    loadingPanel:Dock(TOP)
    loadingPanel:SetTall(Scale(120))
    loadingPanel.Paint = function(s, w, h)
        XeninUI:DrawLoadingCircle(w / 2, h / 2 - 10, 40)
        draw.SimpleText(searchingText, "BRS_X_Unboxing_14", w / 2, h / 2 + Scale(40),
            BRICKS_SERVER.Func.GetTheme(6, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

function PANEL:DisplayResults(data)
    self.resultScroll:Clear()

    if not data or #data == 0 then
        self.statusBar.statusText = "No items found"
        self.statusBar.statusColor = BRICKS_SERVER.Func.GetTheme(6, 75)

        local noResultPanel = TDLib("DPanel", self.resultScroll)
        noResultPanel:Dock(TOP)
        noResultPanel:SetTall(Scale(120))
        noResultPanel.Paint = function(s, w, h)
            draw.RoundedBox(8, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1))
            draw.SimpleText("No items found matching your filters", "BRS_X_Unboxing_16", w / 2, h / 2 - Scale(10),
                BRICKS_SERVER.Func.GetTheme(6, 75), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText("Try broadening your search criteria", "BRS_X_Unboxing_12", w / 2, h / 2 + Scale(15),
                BRICKS_SERVER.Func.GetTheme(6, 50), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        return
    end

    local resultCount = #data
    local capped = resultCount >= 500
    self.statusBar.statusText = resultCount .. " result" .. (resultCount ~= 1 and "s" or "") .. " found" .. (capped and " (limit reached - refine your search)" or "")
    self.statusBar.statusColor = capped and Color(255, 180, 50) or XeninUI.Theme.Green

    for _, result in ipairs(data) do
        self:AddResultCard(result)
    end
end

function PANEL:AddResultCard(result)
    local configItemTable, _, cType = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(result.globalKey)
    if not configItemTable then return end

    local rarityInfo = BRICKS_SERVER.Func.GetRarityInfo(configItemTable.Rarity or "")
    local rarityColor = BRICKS_SERVER.Func.GetRarityColor(rarityInfo)
    local itemName = configItemTable.Name or "Unknown"
    if result.crystal and BRS_CRYSTALS then
        itemName = BRS_CRYSTALS.DisplayName(itemName, result.crystal)
    end
    local rarityName = configItemTable.Rarity or "Unknown"
    local inStorage = result.inStorage
    local isPrivate = result.isPrivate or inStorage

    local typeLabel = ""
    if string.StartWith(result.globalKey, "CASE_") then
        typeLabel = "Case"
    elseif string.StartWith(result.globalKey, "KEY_") then
        typeLabel = "Key"
    elseif configItemTable.Type then
        local weaponTypes = { Weapon = true, BoosterCard = true, PermWeapon = true, SpecialPermWeapon = true }
        if weaponTypes[configItemTable.Type] then
            typeLabel = "Weapon"
        else
            local devType = BRICKS_SERVER.DEVCONFIG.UnboxingItemTypes[configItemTable.Type]
            typeLabel = (devType and devType.Name) or configItemTable.Type
        end
    end

    local card = TDLib("DPanel", self.resultScroll)
    card:Dock(TOP)
    card:SetTall(Scale(66))
    card:DockMargin(0, 0, Scale(15), Scale(3))
    card.hoverAlpha = 0
    card.ownerDisplay = result.isPrivate and "Private Owner" or (inStorage and ("In Storage Unit \"" .. (result.storageName or "Storage Unit") .. "\"")) or (result.ownerName or result.ownerSteamID)

    if not isPrivate and IsSteamID(card.ownerDisplay) then
        ResolveNameAsync(result.ownerSteamID, function(name)
            if IsValid(card) then
                card.ownerDisplay = name
            end
        end)
    end

    card.Paint = function(s, w, h)
        local _, cardY = s:LocalToScreen(0, 0)
        local _, viewY = self.resultScroll:LocalToScreen(0, 0)
        local viewH = self.resultScroll:GetTall()
        if cardY + h < viewY - h or cardY > viewY + viewH + h then return end

        draw.RoundedBox(6, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
        draw.RoundedBox(6, 0, 0, w, h, ColorAlpha(BRICKS_SERVER.Func.GetTheme(3), s.hoverAlpha * 0.15))

        draw.RoundedBoxEx(6, 0, 0, 4, h, rarityColor or grayFallback, true, false, true, false)

        surface.SetMaterial(gradMat)
        surface.SetDrawColor(ColorAlpha(rarityColor or grayFallback, 15 + s.hoverAlpha * 0.08))
        surface.DrawTexturedRect(4, 0, w * 0.3, h)
    end

    card.OnCursorEntered = function(s) s:Lerp("hoverAlpha", 255) end
    card.OnCursorExited = function(s) s:Lerp("hoverAlpha", 0) end

    local ownerColor = result.isPrivate and Color(255, 80, 80) or (inStorage and Color(255, 170, 50)) or color_white
    local steamid = not isPrivate and result.ownerSteamID or nil

    local amountText = (result.amount and result.amount > 1) and ("x" .. result.amount) or nil

    local subParts = {}
    if rarityName ~= "" then table.insert(subParts, { rarityName, rarityColor or Color(150, 150, 150) }) end
    if typeLabel ~= "" then table.insert(subParts, { typeLabel, BRICKS_SERVER.Func.GetTheme(6, 60) }) end
    if amountText then table.insert(subParts, { amountText, Color(180, 180, 180) }) end

    local subTextX = Scale(15)
    local dotColor = BRICKS_SERVER.Func.GetTheme(6, 40)
    local subLayout = {}
    surface.SetFont("BRS_X_Unboxing_12")
    local cx = subTextX
    for i, part in ipairs(subParts) do
        if i > 1 then
            subLayout[#subLayout + 1] = { dot = true, x = cx + Scale(4) }
            cx = cx + Scale(12)
        end
        subLayout[#subLayout + 1] = { text = part[1], color = part[2], x = cx }
        cx = cx + surface.GetTextSize(part[1])
    end

    card.textPaint = function(s, w, h)
        draw.SimpleText(itemName, "BRS_X_Unboxing_16", subTextX, h * 0.32, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local sy = h * 0.68
        for i = 1, #subLayout do
            local e = subLayout[i]
            if e.dot then
                draw.SimpleText("·", "BRS_X_Unboxing_12", e.x, sy, dotColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            else
                draw.SimpleText(e.text, "BRS_X_Unboxing_12", e.x, sy, e.color, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
        end
    end

    local viewBtn
    if not isPrivate then
        viewBtn = TDLib("XeninUI.ButtonV2", card)
        viewBtn:Dock(RIGHT)
        viewBtn:SetWide(Scale(70))
        viewBtn:DockMargin(0, Scale(16), Scale(10), Scale(16))
        viewBtn:SetText("View")
        viewBtn:SetFont("BRS_X_Unboxing_12")
        viewBtn:SetRoundness(6)
        viewBtn:SetSolidColor(XeninUI.Theme.Accent)
        viewBtn.DoClick = function()
            self:OpenPlayerInventory(result.ownerSteamID, card.ownerDisplay)
        end
    end

    if not isPrivate and LocalPlayer():IsSuperAdmin() and result.ownerSteamID and result.ownerSteamID ~= "" then
        local gvBtn = TDLib("XeninUI.ButtonV2", card)
        gvBtn:Dock(RIGHT)
        gvBtn:SetWide(Scale(90))
        gvBtn:DockMargin(0, Scale(16), Scale(6), Scale(16))
        gvBtn:SetText("Giveaway")
        gvBtn:SetFont("BRS_X_Unboxing_12")
        gvBtn:SetRoundness(6)
        gvBtn:SetSolidColor(Color(158, 53, 210))
        gvBtn.DoClick = function()
            self:OpenItemGiveawayPrompt(result.globalKey, result.ownerSteamID, itemName)
        end
    end

    local ownerPanel = TDLib("DPanel", card)
    ownerPanel:Dock(RIGHT)
    ownerPanel:SetWide(Scale(200))
    ownerPanel:DockMargin(0, 0, Scale(5), 0)
    ownerPanel.Paint = function() end

    if not isPrivate and steamid and steamid ~= "" then
        local avatar = vgui.Create("AvatarImage", ownerPanel)
        avatar:SetSize(Scale(34), Scale(34))
        avatar:SetPos(0, Scale(16))
        local plyEnt = player.GetBySteamID64(steamid)
        if IsValid(plyEnt) then
            avatar:SetPlayer(plyEnt, 32)
        else
            avatar:SetSteamID(steamid, 32)
        end

        ownerPanel.avatarSize = Scale(34)
    end

    local avatarOffset = (not isPrivate and steamid) and Scale(42) or 0

    ownerPanel.Paint = function(s, w, h)
        local ox = avatarOffset
        draw.SimpleText(card.ownerDisplay, "BRS_X_Unboxing_14", ox, h * 0.35, ownerColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        if not isPrivate and steamid and not IsSteamID(card.ownerDisplay) then
            draw.SimpleText(steamid, "BRS_X_Unboxing_10", ox, h * 0.65, BRICKS_SERVER.Func.GetTheme(6, 35), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    local itemArea = TDLib("DPanel", card)
    itemArea:Dock(FILL)
    itemArea:DockMargin(0, 0, 0, 0)
    itemArea.Paint = function(s, w, h)
        card.textPaint(s, w, h)
    end
end

function PANEL:OpenItemGiveawayPrompt(globalKey, ownerSID, itemName)
    if IsValid(self.gvPrompt) then self.gvPrompt:Remove() end

    local frame = vgui.Create("DFrame")
    self.gvPrompt = frame
    frame:SetSize(Scale(360), Scale(196))
    frame:Center()
    frame:SetTitle("")
    frame:ShowCloseButton(true)
    frame:MakePopup()
    frame.Paint = function(s, w, h)
        draw.RoundedBox(8, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(0))
        draw.RoundedBoxEx(8, 0, 0, w, Scale(34), Color(158, 53, 210), true, true, false, false)
        draw.SimpleText("Create Item Giveaway", "BRS_X_Unboxing_16", Scale(12), Scale(17), color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("Prize: " .. itemName, "BRS_X_Unboxing_12", Scale(12), Scale(48), XeninUI.Theme.Green, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("Title", "BRS_X_Unboxing_10", Scale(12), Scale(66), BRICKS_SERVER.Func.GetTheme(6, 120), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("Duration (drawn after)", "BRS_X_Unboxing_10", Scale(12), Scale(120), BRICKS_SERVER.Func.GetTheme(6, 120), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local titleEntry = vgui.Create("DTextEntry", frame)
    titleEntry:SetPos(Scale(12), Scale(78))
    titleEntry:SetSize(Scale(336), Scale(28))
    titleEntry:SetFont("BRS_X_Unboxing_12")
    titleEntry:SetText(itemName)
    titleEntry:SetUpdateOnType(true)
    titleEntry.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
        s:DrawTextEntryText(color_white, XeninUI.Theme.Accent, color_white)
    end

    local presets = { { "30s", 30 }, { "1m", 60 }, { "2m", 120 }, { "5m", 300 }, { "10m", 600 } }
    local bx = Scale(12)
    for _, p in ipairs(presets) do
        local b = vgui.Create("XeninUI.ButtonV2", frame)
        b:SetPos(bx, Scale(140))
        b:SetSize(Scale(62), Scale(36))
        b:SetText(p[1])
        b:SetFont("BRS_X_Unboxing_12")
        b:SetRoundness(6)
        b:SetSolidColor(BRICKS_SERVER.Func.GetTheme(2))
        b.DoClick = function()
            local title = string.Trim(titleEntry:GetValue() or "")
            if title == "" then title = itemName end
            net.Start("MutinyAdminGiveaway.CreateItem")
                net.WriteString(title)
                net.WriteUInt(p[2], 16)
                net.WriteString(globalKey)
                net.WriteString(ownerSID)
            net.SendToServer()
            surface.PlaySound("garrysmod/ui_click.wav")
            if IsValid(frame) then frame:Remove() end
        end
        bx = bx + Scale(66)
    end
end

function PANEL:OpenPlayerInventory(steamid, name)
    local popoutParent = IsValid(BRICKS_SERVER_UNBOXINGMENU) and BRICKS_SERVER_UNBOXINGMENU or self:GetParent():GetParent():GetParent()

    if IsValid(self.popoutPanel) then
        self.popoutPanel:Remove()
    end

    self.popoutPanel = TDLib("bricks_server_unboxingmenu_playerinventory_popup_x", popoutParent)
    self.popoutPanel:SetPos(0, 0)
    self.popoutPanel:SetSize(popoutParent:GetWide(), popoutParent:GetTall())
    self.popoutPanel:CreatePopout()

    local plyEntity = player.GetBySteamID64(steamid)

    self.popoutPanel:ShowLoading({
        steamid = steamid,
        name = name,
        entity = IsValid(plyEntity) and plyEntity or nil
    })

    self.selectedPlayer = {
        steamid = steamid,
        name = name,
        entity = IsValid(plyEntity) and plyEntity or nil
    }

    net.Start("BRS.Net.RequestPlayerInventoryView")
        net.WriteString(steamid)
    net.SendToServer()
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

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_unboxingmenu_itemsearch_x", PANEL, "DPanel")

