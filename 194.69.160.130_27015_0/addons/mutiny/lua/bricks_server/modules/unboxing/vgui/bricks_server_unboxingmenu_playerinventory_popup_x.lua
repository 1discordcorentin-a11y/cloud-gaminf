-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/vgui/bricks_server_unboxingmenu_playerinventory_popup_x.lua
local PANEL = {}

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

function PANEL:Init()
    self.sideSize = 0
end

function PANEL:CreatePopout()
    self:SetVisible(true)
    if IsValid(self.closeButton) then
        self.closeButton:SetVisible(true)
    end
end

function PANEL:ShowLoading(playerInfo)
    self.playerInfo = playerInfo

    self.background = TDLib("DPanel", self)
    self.background:SetSize(self:GetWide(), self:GetTall())
    self.background.Paint = function(s, w, h)
        BRICKS_SERVER.Func.DrawBlur(s, 4, 2)
        draw.RoundedBox(0, 0, 0, w, h, Color(0, 0, 0, 200))
    end

    self.sidePanel = TDLib("DPanel", self)
    self.sidePanel:SetSize(self:GetWide()*0.85, self:GetTall()*0.85)
    self.sidePanel:Center()
    self.sidePanel.Paint = function(s, w, h)
        draw.RoundedBox(8, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1))
    end

    self.closeButton = TDLib("DButton", self)
    self.closeButton:SetSize(Scale(40), Scale(40))
    local x, y = self.sidePanel:GetPos()
    self.closeButton:SetPos(x + self.sidePanel:GetWide() - Scale(50), y + Scale(10))
    self.closeButton:SetText("")
    self.closeButton:SetVisible(true)
    self.closeButton.Paint = function(s, w, h)
        draw.RoundedBox(6, 0, 0, w, h, s:IsHovered() and BRICKS_SERVER.DEVCONFIG.BaseThemes.Red or BRICKS_SERVER.Func.GetTheme(2))
        draw.SimpleText("✕", "BRS_X_Unboxing_20", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.closeButton.DoClick = function()
        self:Remove()
    end

    self.loadingPanel = TDLib("DPanel", self.sidePanel)
    self.loadingPanel:Dock(FILL)
    self.loadingPanel.Paint = function(s, w, h)
        draw.SimpleText("Loading inventory...", "BRS_X_Unboxing_18", w/2, h/2, BRICKS_SERVER.Func.GetTheme(6, 75), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

function PANEL:FillPanel(inventory, playerInfo, stats, nametags, skins)
    if IsValid(self.loadingPanel) then
        self.loadingPanel:Remove()
    end

    self.inventory = inventory or {}
    self.playerInfo = playerInfo
    self.playerStats = stats or {}
    self.nametags = nametags or {}
    self.skins = skins or {}

    if self.playerInfo.name == self.playerInfo.steamid or not self.playerInfo.name then

        net.Start("BRS.Net.RequestPlayerName")
            net.WriteString(self.playerInfo.steamid)
        net.SendToServer()
    end

    self.playerHeader = TDLib("DPanel", self.sidePanel)
    self.playerHeader:Dock(TOP)
    self.playerHeader:SetTall(Scale(140))
    self.playerHeader:DockMargin(Scale(15), Scale(60), Scale(15), Scale(10))
    self.playerHeader.Paint = function(s, w, h)
        draw.RoundedBox(8, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))

        draw.SimpleText(self.playerInfo.name or "Unknown", "BRS_X_Unboxing_24", Scale(140), Scale(30), BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(self.playerInfo.steamid or "", "BRS_X_Unboxing_12", Scale(140), Scale(55), BRICKS_SERVER.Func.GetTheme(6, 75), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        if self.playerStats then
            local statStartX = Scale(140)
            local statY = Scale(85)
            local statSpacing = Scale(180)

            local casesX = statStartX
            draw.RoundedBox(6, casesX, statY, Scale(160), Scale(40), BRICKS_SERVER.Func.GetTheme(1))
            draw.SimpleText("Cases Unboxed", "BRS_X_Unboxing_12", casesX + Scale(80), statY + Scale(8), Color(200, 200, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(string.Comma(self.playerStats.cases or 0), "BRS_X_Unboxing_18", casesX + Scale(80), statY + Scale(25), Color(255, 150, 0), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            local tradesX = casesX + statSpacing
            draw.RoundedBox(6, tradesX, statY, Scale(160), Scale(40), BRICKS_SERVER.Func.GetTheme(1))
            draw.SimpleText("Trades Completed", "BRS_X_Unboxing_12", tradesX + Scale(80), statY + Scale(8), Color(200, 200, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(string.Comma(self.playerStats.trades or 0), "BRS_X_Unboxing_18", tradesX + Scale(80), statY + Scale(25), Color(0, 255, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            local itemsX = tradesX + statSpacing
            draw.RoundedBox(6, itemsX, statY, Scale(160), Scale(40), BRICKS_SERVER.Func.GetTheme(1))
            draw.SimpleText("Items Owned", "BRS_X_Unboxing_12", itemsX + Scale(80), statY + Scale(8), Color(200, 200, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            local totalItems = 0
            for k, v in pairs(self.inventory) do
                totalItems = totalItems + (v or 0)
            end
            draw.SimpleText(string.Comma(totalItems), "BRS_X_Unboxing_18", itemsX + Scale(80), statY + Scale(25), Color(100, 150, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    self.playerAvatar = vgui.Create("AvatarImage", self.playerHeader)
    self.playerAvatar:SetPos(Scale(15), Scale(15))
    self.playerAvatar:SetSize(Scale(110), Scale(110))

    if IsValid(self.playerInfo.entity) then
        self.playerAvatar:SetPlayer(self.playerInfo.entity, 128)
    else
        self.playerAvatar:SetSteamID(self.playerInfo.steamid, 128)
    end

   self.inventoryPanel = TDLib("bricks_server_unboxingmenu_inventory_viewer_x", self.sidePanel)
self.inventoryPanel:Dock(FILL)
self.inventoryPanel:DockMargin(Scale(15), Scale(10), Scale(15), Scale(15))
self.inventoryPanel.panelWide = self.sidePanel:GetWide() - 30
self.inventoryPanel.playerSteamID = self.playerInfo.steamid
self.inventoryPanel.parentPopup = self
self.inventoryPanel.nametags = self.nametags
self.inventoryPanel.skins = self.skins
self.inventoryPanel:FillPanel(self.inventory)
end

function PANEL:OpenTransferDialog(itemKey, maxAmount)
    local frame = TDLib("XeninUI.Frame")
    frame:SetSize(Scale(400), Scale(200))
    frame:Center()
    frame:MakePopup()
    frame:SetTitle("Transfer Item")

    local configItem = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(itemKey)
    local itemName = configItem and configItem.Name or "Unknown"

    local label = TDLib("DLabel", frame)
    label:Dock(TOP)
    label:SetTall(Scale(30))
    label:DockMargin(Scale(20), Scale(20), Scale(20), Scale(5))
    label:SetText("Transfer: " .. itemName .. " (Max: " .. maxAmount .. ")")
    label:SetFont("BRS_X_Unboxing_14")
    label:SetTextColor(color_white)

    local steamidEntry = TDLib("XeninUI.TextEntry", frame)
    steamidEntry:Dock(TOP)
    steamidEntry:SetTall(Scale(40))
    steamidEntry:DockMargin(Scale(20), Scale(5), Scale(20), Scale(5))
    steamidEntry:SetPlaceholder("Target SteamID64")
    steamidEntry:SetFont("BRS_X_Unboxing_14")

    local amountEntry = TDLib("XeninUI.TextEntry", frame)
    amountEntry:Dock(TOP)
    amountEntry:SetTall(Scale(40))
    amountEntry:DockMargin(Scale(20), Scale(5), Scale(20), Scale(5))
    amountEntry:SetPlaceholder("Amount (1-" .. maxAmount .. ")")
    amountEntry:SetFont("BRS_X_Unboxing_14")
    amountEntry:SetNumeric(true)
    amountEntry:SetText("1")

    local confirmBtn = TDLib("XeninUI.ButtonV2", frame)
    confirmBtn:Dock(BOTTOM)
    confirmBtn:SetTall(Scale(40))
    confirmBtn:DockMargin(Scale(20), Scale(5), Scale(20), Scale(20))
    confirmBtn:SetText("Transfer")
    confirmBtn:SetRoundness(6)
    confirmBtn:SetSolidColor(XeninUI.Theme.Green)
    confirmBtn.DoClick = function()
        local targetSteamID = steamidEntry:GetText()
        local amount = tonumber(amountEntry:GetText()) or 1

        if not targetSteamID or targetSteamID == "" then
            BRICKS_SERVER.Func.CreateTopNotification("Please enter a valid SteamID64", 3, Color(255, 0, 0))
            return
        end

        if amount < 1 or amount > maxAmount then
            BRICKS_SERVER.Func.CreateTopNotification("Invalid amount", 3, Color(255, 0, 0))
            return
        end

        net.Start("BRS.Net.TransferItem")
            net.WriteString(self.playerInfo.steamid)
            net.WriteString(targetSteamID)
            net.WriteString(itemKey)
            net.WriteUInt(amount, 16)
        net.SendToServer()

        frame:Remove()

        timer.Simple(0.5, function()
            if IsValid(self) then
                self:Remove()
            end
        end)
    end
end

function PANEL:OpenAuctionDialog(itemKey, maxAmount)
    local frame = TDLib("XeninUI.Frame")
    frame:SetSize(Scale(450), Scale(320))
    frame:Center()
    frame:MakePopup()
    frame:SetTitle("Create Auction")

    local configItem = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(itemKey)
    local itemName = configItem and configItem.Name or "Unknown"
    local rarityInfo = BRICKS_SERVER.Func.GetRarityInfo(configItem and configItem.Rarity or "Common")
    local rarityColor = BRICKS_SERVER.Func.GetRarityColor(rarityInfo) or Color(255, 255, 255)

    local label = TDLib("DLabel", frame)
    label:Dock(TOP)
    label:SetTall(Scale(30))
    label:DockMargin(Scale(20), Scale(20), Scale(20), 0)
    label:SetText("Auction: " .. itemName)
    label:SetFont("BRS_X_Unboxing_16")
    label:SetTextColor(rarityColor)

    local maxLabel = TDLib("DLabel", frame)
    maxLabel:Dock(TOP)
    maxLabel:SetTall(Scale(20))
    maxLabel:DockMargin(Scale(20), 0, Scale(20), Scale(10))
    maxLabel:SetText("Player has: " .. maxAmount .. " available")
    maxLabel:SetFont("BRS_X_Unboxing_12")
    maxLabel:SetTextColor(Color(150, 150, 150))

    local amountEntry = TDLib("XeninUI.TextEntry", frame)
    amountEntry:Dock(TOP)
    amountEntry:SetTall(Scale(40))
    amountEntry:DockMargin(Scale(20), Scale(5), Scale(20), Scale(5))
    amountEntry:SetPlaceholder("Amount (1-" .. maxAmount .. ")")
    amountEntry:SetFont("BRS_X_Unboxing_14")
    amountEntry:SetNumeric(true)
    amountEntry:SetText("1")

    local reserveEntry = TDLib("XeninUI.TextEntry", frame)
    reserveEntry:Dock(TOP)
    reserveEntry:SetTall(Scale(40))
    reserveEntry:DockMargin(Scale(20), Scale(5), Scale(20), Scale(5))
    reserveEntry:SetPlaceholder("Reserve Price (Scrap)")
    reserveEntry:SetFont("BRS_X_Unboxing_14")
    reserveEntry:SetNumeric(true)
    reserveEntry:SetText("100")

    local durationEntry = TDLib("XeninUI.TextEntry", frame)
    durationEntry:Dock(TOP)
    durationEntry:SetTall(Scale(40))
    durationEntry:DockMargin(Scale(20), Scale(5), Scale(20), Scale(5))
    durationEntry:SetPlaceholder("Duration (Minutes)")
    durationEntry:SetFont("BRS_X_Unboxing_14")
    durationEntry:SetNumeric(true)
    durationEntry:SetText("60")

    local confirmBtn = TDLib("XeninUI.ButtonV2", frame)
    confirmBtn:Dock(BOTTOM)
    confirmBtn:SetTall(Scale(45))
    confirmBtn:DockMargin(Scale(20), Scale(10), Scale(20), Scale(20))
    confirmBtn:SetText("Create Auction")
    confirmBtn:SetRoundness(6)
    confirmBtn:SetSolidColor(Color(139, 69, 255))
    confirmBtn:SetHoverColor(Color(160, 100, 255))
    confirmBtn.DoClick = function()
        local amount = tonumber(amountEntry:GetText()) or 1
        local reserve = tonumber(reserveEntry:GetText()) or 100
        local duration = tonumber(durationEntry:GetText()) or 60

        if amount < 1 or amount > maxAmount then
            BRICKS_SERVER.Func.CreateTopNotification("Invalid amount!", 3, Color(255, 0, 0))
            return
        end

        if reserve < 1 then
            BRICKS_SERVER.Func.CreateTopNotification("Reserve price must be at least 1!", 3, Color(255, 0, 0))
            return
        end

        if duration < 1 then
            BRICKS_SERVER.Func.CreateTopNotification("Duration must be at least 1 minute!", 3, Color(255, 0, 0))
            return
        end

        net.Start("BRS.ScrapAuctions.Create")
        net.WriteString(self.playerInfo.steamid)
        net.WriteString(itemKey)
        net.WriteUInt(amount, 16)
        net.WriteUInt(reserve, 32)
        net.WriteUInt(duration * 60, 32)
        net.SendToServer()

        frame:Remove()

        timer.Simple(0.5, function()
            if IsValid(self) then
                self:Remove()
            end
        end)
    end
end

function PANEL:OpenGiveawayDialog(itemKey, maxAmount)
    local frame = TDLib("XeninUI.Frame")
    frame:SetSize(Scale(430), Scale(320))
    frame:Center()
    frame:MakePopup()
    frame:SetTitle("Create Item Giveaway")

    local configItem = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(itemKey)
    local itemName = configItem and configItem.Name or "Unknown"
    local rarityInfo = BRICKS_SERVER.Func.GetRarityInfo(configItem and configItem.Rarity or "Common")
    local rarityColor = BRICKS_SERVER.Func.GetRarityColor(rarityInfo) or Color(255, 255, 255)

    local label = TDLib("DLabel", frame)
    label:Dock(TOP)
    label:SetTall(Scale(30))
    label:DockMargin(Scale(20), Scale(20), Scale(20), 0)
    label:SetText("Giveaway: " .. itemName)
    label:SetFont("BRS_X_Unboxing_16")
    label:SetTextColor(rarityColor)

    local info = TDLib("DLabel", frame)
    info:Dock(TOP)
    info:SetTall(Scale(20))
    info:DockMargin(Scale(20), 0, Scale(20), Scale(10))
    info:SetText("Taken from this player now and given to the winner.")
    info:SetFont("BRS_X_Unboxing_12")
    info:SetTextColor(Color(150, 150, 150))

    local titleEntry = TDLib("XeninUI.TextEntry", frame)
    titleEntry:Dock(TOP)
    titleEntry:SetTall(Scale(40))
    titleEntry:DockMargin(Scale(20), Scale(5), Scale(20), Scale(5))
    titleEntry:SetPlaceholder("Giveaway title")
    titleEntry:SetFont("BRS_X_Unboxing_14")
    titleEntry:SetText(itemName)

    local durationEntry = TDLib("XeninUI.TextEntry", frame)
    durationEntry:Dock(TOP)
    durationEntry:SetTall(Scale(40))
    durationEntry:DockMargin(Scale(20), Scale(5), Scale(20), Scale(5))
    durationEntry:SetPlaceholder("Duration (seconds, 30-7200)")
    durationEntry:SetFont("BRS_X_Unboxing_14")
    durationEntry:SetNumeric(true)
    durationEntry:SetText("120")

    local confirmBtn = TDLib("XeninUI.ButtonV2", frame)
    confirmBtn:Dock(BOTTOM)
    confirmBtn:SetTall(Scale(45))
    confirmBtn:DockMargin(Scale(20), Scale(10), Scale(20), Scale(20))
    confirmBtn:SetText("Start Giveaway")
    confirmBtn:SetRoundness(6)
    confirmBtn:SetSolidColor(Color(158, 53, 210))
    confirmBtn:SetHoverColor(Color(180, 80, 225))
    confirmBtn.DoClick = function()
        local title = string.Trim(titleEntry:GetText() or "")
        if title == "" then title = itemName end
        local duration = math.Clamp(math.floor(tonumber(durationEntry:GetText()) or 120), 30, 7200)

        net.Start("MutinyAdminGiveaway.CreateItem")
            net.WriteString(title)
            net.WriteUInt(duration, 16)
            net.WriteString(itemKey)
            net.WriteString(self.playerInfo.steamid)
        net.SendToServer()

        frame:Remove()
        timer.Simple(0.5, function()
            if IsValid(self) then self:Remove() end
        end)
    end
end

function PANEL:ShowPrivacyMessage()
    if IsValid(self.loadingPanel) then
        self.loadingPanel:Remove()
    end

    self.privacyNotice = TDLib("DPanel", self.sidePanel)
    self.privacyNotice:Dock(FILL)
    self.privacyNotice.Paint = function(s, w, h)
        draw.SimpleText("This inventory is private", "BRS_X_Unboxing_24", w/2, h/2 - 20, Color(255, 100, 100), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("The player has chosen to keep their inventory private.", "BRS_X_Unboxing_16", w/2, h/2 + 10, BRICKS_SERVER.Func.GetTheme(6, 75), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

function PANEL:UpdatePlayerName(name)
    if self.playerInfo then
        self.playerInfo.name = name
    end
end

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_unboxingmenu_playerinventory_popup_x", PANEL, "EditablePanel")
