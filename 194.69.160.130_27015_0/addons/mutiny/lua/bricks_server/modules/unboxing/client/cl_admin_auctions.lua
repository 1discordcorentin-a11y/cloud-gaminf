-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/client/cl_admin_auctions.lua
local LocalPlayer = LocalPlayer

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

BRS_SCRAP_AUCTIONS = BRS_SCRAP_AUCTIONS or {}

net.Receive("BRS.ScrapAuctions.Outbid", function()
    local itemGlobalKey = net.ReadString()
    local newBidAmount = net.ReadUInt(32)
    local refundAmount = net.ReadUInt(32)

    local configItem = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(itemGlobalKey)
    if not configItem then return end

    local rarityInfo = BRICKS_SERVER.Func.GetRarityInfo(configItem.Rarity or "")
    local rarityColor = BRICKS_SERVER.Func.GetRarityColor(rarityInfo) or Color(255, 255, 255)

    surface.PlaySound("ambient/alarms/warningbell1.wav")

    if IsValid(BRS_SCRAP_OUTBID_NOTIFICATION) then
        BRS_SCRAP_OUTBID_NOTIFICATION:Remove()
    end

    local popoutWide, popoutTall = Scale(384), 100

    BRS_SCRAP_OUTBID_NOTIFICATION = vgui.Create("DPanel", vgui.GetWorldPanel())
    BRS_SCRAP_OUTBID_NOTIFICATION:SetSize(0, popoutTall)
    BRS_SCRAP_OUTBID_NOTIFICATION:SizeTo(popoutWide, popoutTall, 0.2)
    BRS_SCRAP_OUTBID_NOTIFICATION:SetDrawOnTop(true)
    BRS_SCRAP_OUTBID_NOTIFICATION.Paint = function() end
    BRS_SCRAP_OUTBID_NOTIFICATION.OnSizeChanged = function(self2)
        self2:SetPos((ScrW() / 2) - (self2:GetWide() / 2), 100)
    end

    local rarityBack = vgui.Create("bricks_server_raritybox", BRS_SCRAP_OUTBID_NOTIFICATION)
    rarityBack:SetRarityName(rarityInfo[1])
    rarityBack:SetCornerRadius(4)
    rarityBack:Dock(FILL)
    rarityBack:DockMargin(2, 2, 2, 2)

    local itemInfo = vgui.Create("DPanel", rarityBack)
    itemInfo:Dock(FILL)
    itemInfo:DockMargin(4, 4, 4, 4)
    itemInfo:DockPadding(10, 0, 0, 0)
    itemInfo.Paint = function(self2, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))

        draw.SimpleText("NEW BID: " .. string.Comma(newBidAmount) .. " SCRAP", "BRS_X_Unboxing_12", w / 2, h - 4, BRICKS_SERVER.Func.GetTheme(6, 75), TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
        draw.SimpleText("YOU WERE OUTBID!", "BRS_X_Unboxing_12", w / 2, h - 10 - 8, Color(255, 100, 100), TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)

        local iconBackSize = popoutTall - 20 - 8
        draw.SimpleText(configItem.Name, "BRS_X_Unboxing_14B", 10 + iconBackSize + 20, (h - 8) / 2 + 2, BRICKS_SERVER.Func.GetTheme(6), 0, TEXT_ALIGN_BOTTOM)
        draw.SimpleText(configItem.Rarity or "", "BRS_X_Unboxing_12", 10 + iconBackSize + 20, (h - 8) / 2 - 2, rarityColor, 0, 0)

        draw.SimpleText("+" .. string.Comma(refundAmount), "BRS_X_Unboxing_15", w - ((h - 8) / 2), (h - 8) / 2 - 8, Color(100, 255, 100), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("REFUNDED", "BRS_X_Unboxing_10", w - ((h - 8) / 2), (h - 8) / 2 + 8, BRICKS_SERVER.Func.GetTheme(6, 75), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local _, _, isItem, isCase, isKey = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(itemGlobalKey)
    local itemBack = vgui.Create("DPanel", itemInfo)
    itemBack:Dock(LEFT)
    itemBack:DockMargin(0, 10, 0, 18)
    itemBack:SetWide(popoutTall - 8 - 10)
    itemBack.Paint = function(self2, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(0, 150))
    end

    local itemModel = vgui.Create("bricks_server_unboxing_itemdisplay", itemBack)
    itemModel:Dock(FILL)
    itemModel:SetItemData((isItem and "ITEM") or (isCase and "CASE") or (isKey and "KEY") or "CASE", configItem)
    itemModel:SetIconSizeAdjust(0.8)

    timer.Simple(5, function()
        if IsValid(BRS_SCRAP_OUTBID_NOTIFICATION) then
            BRS_SCRAP_OUTBID_NOTIFICATION:SizeTo(0, popoutTall, 0.2, 0, -1, function()
                if IsValid(BRS_SCRAP_OUTBID_NOTIFICATION) then
                    BRS_SCRAP_OUTBID_NOTIFICATION:Remove()
                end
            end)
        end
    end)
end)

net.Receive("BRS.ScrapAuctions.Sync", function()
    BRS_SCRAP_AUCTIONS = net.ReadTable()
    if IsValid(BRS_SCRAP_AUCTIONS_PANEL) then
        if BRS_SCRAP_AUCTIONS_PANEL.activePage == "Auctions" then
            BRS_SCRAP_AUCTIONS_PANEL:RefreshAuctions()
        elseif BRS_SCRAP_AUCTIONS_PANEL.activePage == "MyBids" then
            BRS_SCRAP_AUCTIONS_PANEL:RefreshMyBids()
        end
    end
end)

net.Receive("BRS.ScrapAuctions.BidUpdate", function()
    local auctionKey = net.ReadUInt(32)
    local currentBid = net.ReadUInt(32)
    local currentBidder = net.ReadString()
    local duration = net.ReadUInt(32)
    local bidSteamId = net.ReadString()
    local bidAmount = net.ReadUInt(32)
    local bidTime = net.ReadUInt(32)

    for _, auction in pairs(BRS_SCRAP_AUCTIONS) do
        if auction.auctionKey == auctionKey then
            auction.currentBid = currentBid
            auction.currentBidder = currentBidder
            auction.duration = duration
            auction.bidHistory = auction.bidHistory or {}
            table.insert(auction.bidHistory, {
                steamId = bidSteamId,
                amount = bidAmount,
                time = bidTime
            })
            break
        end
    end

    if IsValid(BRS_SCRAP_AUCTIONS_PANEL) then
        if BRS_SCRAP_AUCTIONS_PANEL.activePage == "Auctions" then
            BRS_SCRAP_AUCTIONS_PANEL:RefreshAuctions()
        elseif BRS_SCRAP_AUCTIONS_PANEL.activePage == "MyBids" then
            BRS_SCRAP_AUCTIONS_PANEL:RefreshMyBids()
        end
    end
end)

hook.Add("InitPostEntity", "BRS.ScrapAuctions.InitialRequest", function()
    timer.Simple(3, function()
        net.Start("BRS.ScrapAuctions.Request")
        net.SendToServer()
    end)
end)

local PANEL = {}

function PANEL:Init()
    BRS_SCRAP_AUCTIONS_PANEL = self
    self.animTime = 0.2
end

function PANEL:FillPanel()
    local builtW, builtH = self.panelWide, self:GetTall()

    net.Start("BRS.ScrapAuctions.Request")
    net.SendToServer()

    local topBarH = Scale(60)

    self.panelTall = self:GetTall() - topBarH
    self.panelWide = self.panelWide - 20

    self.topBar = vgui.Create("XeninUI.Panel", self)
    self.topBar:Dock(TOP)
    self.topBar:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
    self.topBar:DockPadding(4, 4, 4, 4)
    self.topBar:SetTall(topBarH)

    local backButtonCol = Color(40, 40, 40, 200)

    self.infoBtn = TDLib("DButton", self.topBar)
    self.infoBtn:Stick(LEFT)
    self.infoBtn:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
    self.infoBtn:SetWide(Scale(100))
    self.infoBtn:SetText("")
    self.infoBtn.Alpha = 0
    self.infoBtn.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, backButtonCol)
        draw.RoundedBox(6, 0, 0, w, h, ColorAlpha(Color(100, 150, 255), s.Alpha))
        draw.SimpleText("Info", "BRS_X_Unboxing_14", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.infoBtn.OnCursorEntered = function(s)
        s:Lerp("Alpha", 255)
    end
    self.infoBtn.OnCursorExited = function(s)
        s:Lerp("Alpha", 0)
    end
    self.infoBtn.DoClick = function(s)
        if IsValid(self.infoPopup) then
            self.infoPopup:Remove()
            return
        end

        local popupW, popupH = Scale(420), Scale(190)
        local btnX, btnY = s:LocalToScreen(0, 0)
        local selfX, selfY = self:LocalToScreen(0, 0)
        local localBtnX = btnX - selfX
        local localBtnY = btnY - selfY

        self.infoPopup = vgui.Create("DPanel", self)
        self.infoPopup:SetSize(popupW, popupH)
        self.infoPopup:SetPos(localBtnX, localBtnY + s:GetTall() + Scale(10))

        local arrowX = Scale(50)
        self.infoPopup.Paint = function(pnl, w, h)
            local bgCol = BRICKS_SERVER.Func.GetTheme(2)

            draw.NoTexture()
            surface.SetDrawColor(bgCol)
            surface.DrawPoly({
                { x = arrowX - Scale(10), y = 0, u = 0, v = 0 },
                { x = arrowX, y = -Scale(10), u = 0, v = 0 },
                { x = arrowX + Scale(10), y = 0, u = 0, v = 0 }
            })

            draw.RoundedBox(8, 0, 0, w, h, bgCol)
        end

        local infoItems = {
            {color = Color(255, 100, 100), text = "Items here come from permanently banned players."},
            {color = Color(255, 185, 0), text = "Only scrap is accepted. Get it from the Arms Dealer or !store."},
            {color = Color(100, 255, 100), text = "Outbid? Your scrap is instantly refunded."}
        }

        local content = vgui.Create("DPanel", self.infoPopup)
        content:Dock(FILL)
        content:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
        content.Paint = function() end

        for i, info in ipairs(infoItems) do
            local row = vgui.Create("DPanel", content)
            row:Dock(TOP)
            row:SetTall(Scale(50))
            row:DockMargin(0, 0, 0, Scale(6))
            row.Paint = function(pnl, w, h)
                draw.RoundedBox(6, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(3))
                draw.RoundedBox(3, 0, 0, 4, h, info.color)
            end

            local label = vgui.Create("DLabel", row)
            label:Dock(FILL)
            label:DockMargin(Scale(12), Scale(6), Scale(8), Scale(6))
            label:SetText(info.text)
            label:SetFont("BRS_X_Unboxing_14")
            label:SetTextColor(BRICKS_SERVER.Func.GetTheme(6))
            label:SetWrap(true)
        end
    end

    self.balanceDisplay = TDLib("DPanel", self.topBar)
    self.balanceDisplay:Stick(LEFT)
    self.balanceDisplay:DockMargin(0, Scale(10), Scale(10), Scale(10))
    self.balanceDisplay:SetWide(Scale(200))
    self.balanceDisplay.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, backButtonCol)
        draw.SimpleText("Balance: " .. string.Comma(BRS_PLAYER_SCRAP or 0) .. " scrap", "BRS_X_Unboxing_14", w/2, h/2, Color(255, 185, 0), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    self.pages = {}
    self.pageButtonBack = vgui.Create("XeninUI.Panel", self.topBar)
    self.pageButtonBack:Dock(RIGHT)
    self.pageButtonBack:DockMargin(0, Scale(10), Scale(25), Scale(10))
    self.pageButtonBack:SetWide(0)
    self.pageButtonBack.Paint = function() end

    self.content = TDLib("XeninUI.Panel", self)
    self.content:Stick(FILL)
    self.content:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))

    self.auctionsPanel = vgui.Create("XeninUI.Panel", self.content)
    self.auctionsPanel:SetSize(self.panelWide, self.panelTall - self.topBar:GetTall())
    self.auctionsPanel.Paint = function() end
    self:CreatePage("Auctions", "Auctions", self.auctionsPanel, function() self:OpenAuctions() end)

    self.myBidsPanel = vgui.Create("XeninUI.Panel", self.content)
    self.myBidsPanel:SetSize(self.panelWide, self.panelTall - self.topBar:GetTall())
    self.myBidsPanel.Paint = function() end
    self:CreatePage("My Bids", "MyBids", self.myBidsPanel, function() self:OpenMyBids() end)

    self:OpenPage(1, true)

    self.layoutW, self.layoutH = builtW, builtH
    self:InvalidateLayout()
end

function PANEL:PerformLayout(w, h)
    if not self.layoutW then return end
    if math.abs(w - self.layoutW) < 1 and math.abs(h - self.layoutH) < 1 then return end

    local widthChanged = math.abs(w - self.layoutW) >= 1
    self.layoutW, self.layoutH = w, h

    self.panelWide = w - 20
    self.panelTall = h - Scale(60)

    local pageTall = self.panelTall - self.topBar:GetTall()
    for _, page in ipairs(self.pages) do
        local pnl = page[2]
        if IsValid(pnl) then
            pnl:SetSize(self.panelWide, pageTall)
            pnl:SetPos(pnl == self.activePanel and 0 or self.panelWide, 0)
        end
    end

    if widthChanged then
        self.relayoutAt = SysTime() + 0.15
    end
end

function PANEL:CreatePage(name, key, panel, onClick)
    panel:SetPos(self.panelWide, 0)

    local pageNum = table.insert(self.pages, {key, panel, onClick})

    surface.SetFont("BRS_X_Unboxing_14")
    local textX, textY = surface.GetTextSize(name)

    local pageButton = vgui.Create("DButton", self.pageButtonBack)
    pageButton:Dock(LEFT)
    pageButton:SetWide(textX + Scale(25))
    pageButton:SetText("")
    local alpha = 0
    pageButton.Paint = function(self2, w, h)
        local buttonColor, buttonDownColor = Color(109, 77, 213), Color(158, 53, 210)
        if self.activePage == key then
            buttonColor, buttonDownColor = Color(158, 53, 210), Color(158, 53, 210)
        end

        local roundLeft, roundRight = pageNum == 1, pageNum == #self.pages

        draw.RoundedBoxEx(4, 0, 0, w, h, buttonColor, roundLeft, roundRight, roundLeft, roundRight)

        if not self2:IsDown() and self2:IsHovered() then
            alpha = math.Clamp(alpha + 10, 0, 255)
        else
            alpha = math.Clamp(alpha - 10, 0, 255)
        end

        surface.SetAlphaMultiplier(alpha / 255)
        draw.RoundedBoxEx(4, 0, 0, w, h, buttonDownColor, roundLeft, roundRight, roundLeft, roundRight)
        surface.SetAlphaMultiplier(1)

        BRICKS_SERVER.Func.DrawClickCircle(self2, w, h, buttonDownColor, 8)

        draw.SimpleText(name, "BRS_X_Unboxing_14", w/2, h/2, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    pageButton.DoClick = function()
        self:OpenPage(pageNum)
    end

    self.pageButtonBack:SetWide(self.pageButtonBack:GetWide() + pageButton:GetWide())
end

function PANEL:OpenPage(num, noAnim)
    local pageKey, pagePanel, pageOnClick = self.pages[num][1], self.pages[num][2], self.pages[num][3]

    if self.activePage == pageKey then return end

    if IsValid(self.activePanel) then
        local newX = self.panelWide
        local nextPanelX = pagePanel:GetPos()
        if nextPanelX >= self.panelWide then
            newX = -self.panelWide
        end
        self.activePanel:MoveTo(newX, 0, self.animTime)
    end

    self.activePanel = pagePanel
    self.activePage = pageKey

    pagePanel:MoveTo(0, 0, noAnim and 0 or self.animTime)

    pageOnClick()
end

function PANEL:OpenAuctions()
    self.auctionsPanel:Clear()

    self.auctionsPanel.spacing = 10
    local gridWide = self.panelWide - 50 - 10 - self.auctionsPanel.spacing
    self.auctionsPanel.slotsWide = 4
    self.auctionsPanel.slotWide = (gridWide - ((self.auctionsPanel.slotsWide - 1) * self.auctionsPanel.spacing)) / self.auctionsPanel.slotsWide

    self.auctionsPanel.scrollPanel = vgui.Create("bricks_server_scrollpanel_bar", self.auctionsPanel)
    self.auctionsPanel.scrollPanel:Dock(FILL)
    self.auctionsPanel.scrollPanel:DockMargin(Scale(25), Scale(25), Scale(25), Scale(25))
    self.auctionsPanel.scrollPanel.Paint = function() end

    self.auctionsPanel.grid = vgui.Create("DIconLayout", self.auctionsPanel.scrollPanel)
    self.auctionsPanel.grid:Dock(TOP)
    self.auctionsPanel.grid:SetSpaceY(self.auctionsPanel.spacing)
    self.auctionsPanel.grid:SetSpaceX(self.auctionsPanel.spacing)

    self:RefreshAuctions()
end

function PANEL:RefreshAuctions()
    if not IsValid(self.auctionsPanel) or not IsValid(self.auctionsPanel.grid) then return end
    self.auctionsPanel.grid:Clear()

    local sortedAuctions = {}

    for k, auction in pairs(BRS_SCRAP_AUCTIONS) do
        local configItem = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(auction.itemGlobalKey)
        if not configItem then continue end

        local timeLeft = (auction.startTime + auction.duration) - os.time()
        if auction.ended or timeLeft <= 0 then continue end

        table.insert(sortedAuctions, auction)
    end

    table.sort(sortedAuctions, function(a, b)
        return (a.startTime + a.duration) < (b.startTime + b.duration)
    end)

    if #sortedAuctions > 0 then
        for _, auction in ipairs(sortedAuctions) do
            self:CreateAuctionSlot(self.auctionsPanel.grid, self.auctionsPanel.slotWide, self.auctionsPanel.slotWide * 1.2, auction)
        end
        self.auctionsPanel.scrollPanel.Paint = function() end
    else
        surface.SetFont("BRS_X_Unboxing_20")
        local textX, textY = surface.GetTextSize("No active auctions")
        textX, textY = textX + Scale(30), textY + Scale(20)

        self.auctionsPanel.scrollPanel.Paint = function(s, w, h)
            draw.RoundedBox(5, (w/2) - (textX/2), (h/2) - (textY/2), textX, textY, BRICKS_SERVER.Func.GetTheme(3))
            draw.SimpleText("No active auctions", "BRS_X_Unboxing_18", w/2, h/2, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
end

function PANEL:OpenMyBids()
    self.myBidsPanel:Clear()

    self.myBidsPanel.spacing = 10
    local gridWide = self.panelWide - 50 - 10 - self.myBidsPanel.spacing
    self.myBidsPanel.slotsWide = 4
    self.myBidsPanel.slotWide = (gridWide - ((self.myBidsPanel.slotsWide - 1) * self.myBidsPanel.spacing)) / self.myBidsPanel.slotsWide

    self.myBidsPanel.scrollPanel = vgui.Create("bricks_server_scrollpanel_bar", self.myBidsPanel)
    self.myBidsPanel.scrollPanel:Dock(FILL)
    self.myBidsPanel.scrollPanel:DockMargin(Scale(25), Scale(25), Scale(25), Scale(25))
    self.myBidsPanel.scrollPanel.Paint = function() end

    self.myBidsPanel.grid = vgui.Create("DIconLayout", self.myBidsPanel.scrollPanel)
    self.myBidsPanel.grid:Dock(TOP)
    self.myBidsPanel.grid:SetSpaceY(self.myBidsPanel.spacing)
    self.myBidsPanel.grid:SetSpaceX(self.myBidsPanel.spacing)

    self:RefreshMyBids()
end

function PANEL:RefreshMyBids()
    if not IsValid(self.myBidsPanel) or not IsValid(self.myBidsPanel.grid) then return end
    self.myBidsPanel.grid:Clear()

    local myBidsCount = 0
    local mySteamID = LocalPlayer():SteamID64()

    for k, auction in pairs(BRS_SCRAP_AUCTIONS) do
        if auction.currentBidder ~= mySteamID then continue end

        myBidsCount = myBidsCount + 1
        self:CreateAuctionSlot(self.myBidsPanel.grid, self.myBidsPanel.slotWide, self.myBidsPanel.slotWide * 1.2, auction)
    end

    if myBidsCount <= 0 then
        surface.SetFont("BRS_X_Unboxing_20")
        local textX, textY = surface.GetTextSize("No active bids")
        textX, textY = textX + Scale(30), textY + Scale(20)

        self.myBidsPanel.scrollPanel.Paint = function(s, w, h)
            draw.RoundedBox(5, (w/2) - (textX/2), (h/2) - (textY/2), textX, textY, BRICKS_SERVER.Func.GetTheme(3))
            draw.SimpleText("No active bids", "BRS_X_Unboxing_18", w/2, h/2, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    else
        self.myBidsPanel.scrollPanel.Paint = function() end
    end
end

function PANEL:CreateAuctionSlot(parent, width, height, auction)
    local configItem = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(auction.itemGlobalKey)
    if not configItem then return end

    local isSuperAdmin = LocalPlayer():IsSuperAdmin()
    local mySteamID = LocalPlayer():SteamID64()
    local isMyBid = auction.currentBidder == mySteamID

    local slot = parent:Add("bricks_server_unboxingmenu_itemslot_x")
    slot:SetSize(width, height)
    if auction.instanceData then slot:SetInstanceDataOverride(auction.instanceData) end

    local timeLeft = (auction.startTime + auction.duration) - os.time()
    local isEnded = auction.ended or timeLeft <= 0

    local bidders = {}
    if auction.currentBidder then
        bidders[auction.currentBidder] = {auction.currentBid}
    end

    local marketItemTable = {
        ItemGlobalKey = auction.itemGlobalKey,
        ItemAmount = auction.itemAmount or 1,
        CurrentBid = auction.currentBid,
        StartTime = auction.startTime,
        Duration = auction.duration,
        OwnerSteamID64 = "0",
        IsServerAuction = true,
        Bidders = bidders,
        InstanceData = auction.instanceData
    }

    local actions = {}

    if not isEnded and auction.targetSteamId ~= mySteamID then
        local minBid = auction.currentBidder and math.floor(auction.currentBid * 1.05) or auction.currentBid
        table.insert(actions, {"Place Bid", function()
            BRICKS_SERVER.Func.StringRequest("Scrap Auction", "Enter your bid amount (minimum: " .. string.Comma(minBid) .. " scrap)", minBid, function(text)
                local amount = tonumber(text)
                if not amount then return end

                if amount < minBid then
                    BRICKS_SERVER.Func.Message("Bid must be at least " .. string.Comma(minBid) .. " scrap!", "Auction", "OK")
                    return
                end

                if amount > (BRS_PLAYER_SCRAP or 0) then
                    BRICKS_SERVER.Func.Message("Insufficient scrap!", "Auction", "OK")
                    return
                end

                net.Start("BRS.ScrapAuctions.Bid")
                net.WriteUInt(auction.auctionKey, 32)
                net.WriteUInt(amount, 32)
                net.SendToServer()
            end, function() end, "Bid", "Cancel", true)
        end})
    end

    if isEnded then
        if isMyBid and not auction.collected then
            table.insert(actions, {"Collect Item", function()
                net.Start("BRS.ScrapAuctions.Collect")
                net.WriteUInt(auction.auctionKey, 32)
                net.SendToServer()
            end})
        end
    end

    if isSuperAdmin and not isEnded then
        table.insert(actions, {"Cancel Auction", function()
            BRICKS_SERVER.Func.CreatePopoutQuery("Cancel this auction? All bids will be refunded.", self, self.panelWide, self.panelTall, "Cancel", "Keep", function()
                net.Start("BRS.ScrapAuctions.Cancel")
                net.WriteUInt(auction.auctionKey, 32)
                net.SendToServer()
            end)
        end})
    end

    slot:FillPanel(auction.itemGlobalKey, auction.itemAmount or 1, function()
        if IsValid(slot.popoutPanel) then
            slot.popoutPanel:Remove()
            return
        end

        slot.popoutPanel = vgui.Create("bricks_server_unboxingmenu_auction_popup_x", self)
        slot.popoutPanel:SetPos(0, 0)
        slot.popoutPanel:SetSize(self.panelWide, self:GetTall())
        slot.popoutPanel:CreatePopout()
        slot.popoutPanel:FillPanel(auction.itemGlobalKey, auction.itemAmount or 1, actions, marketItemTable, auction.auctionKey)

        if IsValid(slot.popoutPanel.sellerPanel) and IsValid(slot.popoutPanel.sellerPanel.info) then
            slot.popoutPanel.sellerPanel.info.name = "MUTINY"
            slot.popoutPanel.sellerPanel.info.nameColor = Color(255, 165, 0)
        end
        if IsValid(slot.popoutPanel.sellerPanel) and IsValid(slot.popoutPanel.sellerPanel.avatar) then
            slot.popoutPanel.sellerPanel.avatar:SetVisible(false)

            local logoSize = slot.popoutPanel.sellerPanel.avatar:GetTall()
            local logoX, logoY = slot.popoutPanel.sellerPanel.avatar:GetPos()

            local mutinyLogo = vgui.Create("DImage", slot.popoutPanel.sellerPanel)
            mutinyLogo:SetPos(logoX, logoY)
            mutinyLogo:SetSize(logoSize, logoSize)
            mutinyLogo:SetMaterial(Material("icons/mutiny.png"))
        end

        if IsValid(slot.popoutPanel.bidsPanel) and IsValid(slot.popoutPanel.bidsPanel.scroll) then
            slot.popoutPanel.bidsPanel.scroll:Clear()

            local bidHistory = auction.bidHistory or {}
            local sortedBids = {}
            for _, bid in ipairs(bidHistory) do
                table.insert(sortedBids, bid)
            end
            table.sort(sortedBids, function(a, b) return a.amount > b.amount end)

            local topBidderColor = Color(255, 215, 0)
            local topBidderBack = Color(255, 215, 0, 5)
            local bidderColor = Color(148, 148, 148)
            local panelCol = Color(49, 49, 49, 240)

            for i, bid in ipairs(sortedBids) do
                local sid64 = bid.steamId
                local bidAmount = bid.amount
                local isTopBid = i == 1

                local bidderName = "Loading..."
                steamworks.RequestPlayerInfo(sid64, function(steamName)
                    bidderName = steamName
                end)

                local bidderPanel = TDLib("XeninUI.Panel", slot.popoutPanel.bidsPanel.scroll)
                bidderPanel:Dock(TOP)
                bidderPanel:SetTall(40)
                bidderPanel:DockMargin(0, 0, 0, 4)
                bidderPanel.Paint = function(s, w, h)
                    draw.RoundedBox(4, 0, 0, w - 4, h, panelCol)
                    draw.RoundedBox(2, 4, 0, 4, h, isTopBid and topBidderColor or color_white)

                    if isTopBid then
                        surface.SetDrawColor(topBidderBack)
                        surface.DrawRect(4, 0, w - 8, h)
                    end

                    draw.SimpleText(bidderName, "BRS_X_Unboxing_20", 55, h / 2, isTopBid and topBidderColor or bidderColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                    draw.SimpleText(string.Comma(bidAmount) .. " scrap", "BRS_X_Unboxing_20", w - 10, h / 2, isTopBid and topBidderColor or color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
                end

                local bidderAvatar = TDLib("bricks_server_circle_avatar", bidderPanel)
                bidderAvatar:SetPos(15, 6)
                bidderAvatar:SetSize(30, 30)
                bidderAvatar:SetSteamID(sid64, 64)
            end

            slot.popoutPanel.bidsPanel.bidsAmount = #sortedBids
        end
    end)

    slot:AddTopInfo(string.Comma(auction.currentBid) .. " scrap", Color(255, 185, 0), color_white)

    if isMyBid then
        slot:AddTopInfo("Leading", Color(46, 204, 113), color_white)
    end

    slot:AddTopInfo(function()
        local currentTimeLeft = math.max(0, (auction.startTime + auction.duration) - os.time())
        if auction.ended or currentTimeLeft <= 0 then
            if isMyBid and not auction.collected then
                return "COLLECT"
            end
            return "ENDED"
        end
        return BRICKS_SERVER.Func.FormatTime(currentTimeLeft)
    end, function()
        local currentTimeLeft = math.max(0, (auction.startTime + auction.duration) - os.time())
        if auction.ended or currentTimeLeft <= 0 then
            if isMyBid and not auction.collected then
                return Color(46, 204, 113)
            end
            return Color(100, 100, 100)
        end
        if currentTimeLeft <= 60 then
            return Color(255, 80, 80)
        end
        return Color(200, 115, 0)
    end, color_white)
end

function PANEL:Paint(w, h)
end

function PANEL:Think()
    if self.relayoutAt and SysTime() >= self.relayoutAt then
        self.relayoutAt = nil

        for _, page in ipairs(self.pages or {}) do
            if page[1] == self.activePage then
                page[3]()
                break
            end
        end
    end

    if (self.nextRefresh or 0) > CurTime() then return end
    self.nextRefresh = CurTime() + 1

    for _, auction in pairs(BRS_SCRAP_AUCTIONS) do
        if not auction.ended then
            local timeLeft = (auction.startTime + auction.duration) - os.time()
            if timeLeft <= 0 then
                net.Start("BRS.ScrapAuctions.Request")
                net.SendToServer()
                break
            end
        end
    end
end

vgui.Register("bricks_server_unboxingmenu_auctions", PANEL, "DPanel")

