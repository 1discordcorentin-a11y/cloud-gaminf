-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/submodules/trading/vgui/bricks_server_unboxingmenu_trading_x.lua
local LocalPlayer = LocalPlayer

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

local PANEL = {}

function PANEL:Init()
    self.activeTimers = {}
    self.chatMessages = {}
    self.unreadMessages = 0
    self.chatOpen = false
end

function PANEL:OnRemove()
    self:ClearTimers()

    if IsValid(self.floatingChat) then
        self.floatingChat:Remove()
    end

    hook.Remove("BRS.Hooks.RefreshUnboxingTrades", self)
    hook.Remove("BRS.Hooks.OpenUnboxingTrade", self)
    hook.Remove("BRS.Hooks.CancelUnboxingTrade", self)
    hook.Remove("BRS.Hooks.CompleteUnboxingTrade", self)
    hook.Remove("BRS.Hooks.UpdateUnboxingTradeItems", self)
    hook.Remove("BRS.Hooks.UpdateUnboxingTradeCurrencies", self)
    hook.Remove("BRS.Hooks.UpdateUnboxingTradeStatus", self)
    hook.Remove("BRS.Hooks.AddUnboxingChatMessage", self)
end

function PANEL:ClearTimers()
    for _, timerName in ipairs(self.activeTimers) do
        timer.Remove(timerName)
    end
    self.activeTimers = {}
end

function PANEL:FillPanel()
    if IsValid(self.playersPanel) then return end
    self.panelTall = self:GetTall()

    self.playersPanel = TDLib("XeninUI.Panel", self)
    self.playersPanel:SetPos(0, 0)
    self.playersPanel:SetSize(self.panelWide, self.panelTall)
    self.playersPanel.Paint = function(self, w, h) end

    self.tradePanel = TDLib("XeninUI.Panel", self)
    self.tradePanel:SetPos(self.panelWide, 0)
    self.tradePanel:SetSize(self.panelWide - Scale(20), self.panelTall)
    self.tradePanel.Paint = function(self, w, h) end
    self.tradePanel.PerformLayout = function(s, w, h)
        if not IsValid(self.inventoryPanel) then return end

        local tall = self:GetTradeInventoryTall(h)
        if math.abs(self.inventoryPanel:GetTall() - tall) >= 1 then
            self.inventoryPanel:SetTall(tall)
        end
    end

    self:OpenPlayers()

    hook.Add("BRS.Hooks.RefreshUnboxingTrades", self, function()
        if(self.activePage == "Players") then
            self:RefreshPlayers()
        else
            if (self.partnerSteamID64) then
                local hasActiveTrade, partnerSteamID64, partnerIsSender = LocalPlayer():HasActiveUnboxingTrade()
                if(not hasActiveTrade or partnerSteamID64 != self.partnerSteamID64) then
                    self:OpenPlayers()
                elseif self.UpdateTradeTables then
                    self.UpdateTradeTables()
                end
            end
        end
    end)

    hook.Add("BRS.Hooks.OpenUnboxingTrade", self, function(self, partnerSteamID64, partnerIsSender)
        self:OpenTrade(partnerSteamID64, partnerIsSender)
        BRICKS_SERVER.UNBOXING.TradeChatMessages = {}
        self.chatMessages = {}
        self.unreadMessages = 0
    end)

    hook.Add("BRS.Hooks.CancelUnboxingTrade", self, function()
        self:OpenPlayers()
        BRICKS_SERVER.UNBOXING.TradeChatMessages = nil
        self.chatMessages = {}
        self.unreadMessages = 0
    end)

    hook.Add("BRS.Hooks.CompleteUnboxingTrade", self, function(self, partnerSteamID64, partnerIsSender, senderItems, receiverItems, senderCurrencies, receiverCurrencies)
        self:OpenPlayers()
    end)

    self.layoutW, self.layoutH = self.panelWide, self.panelTall
    self:InvalidateLayout()
end

function PANEL:PerformLayout(w, h)
    if not self.layoutW then return end
    if math.abs(w - self.layoutW) < 1 and math.abs(h - self.layoutH) < 1 then return end

    self.layoutW, self.layoutH = w, h
    self.panelWide, self.panelTall = w, h

    self.playersPanel:SetSize(w, h)
    self.tradePanel:SetSize(w - Scale(20), h)

    if self.activePage == "Trade" then
        self.playersPanel:SetPos(-w, 0)
        self.tradePanel:SetPos(0, 0)
    else
        self.playersPanel:SetPos(0, 0)
        self.tradePanel:SetPos(w, 0)
    end

    self.relayoutAt = SysTime() + 0.15
end

function PANEL:OpenPlayers()
    self:ClearTimers()

    if(self.activePage and self.activePage != "Players") then
        self.tradePanel:MoveTo(self.panelWide, 0, 0.2, 0, -1, function()
            self.tradePanel:Clear()
        end)

        self.playersPanel:MoveTo(0, 0, 0.2)
    end

    self.activePage = "Players"

    self.playersPanel:Clear()

    self.topBar = TDLib("XeninUI.Panel", self.playersPanel)
    self.topBar:Stick(TOP)
    self.topBar:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
    self.topBar:DockPadding(MutinyUI.M(4), MutinyUI.M(4), MutinyUI.M(4), MutinyUI.M(4))
    self.topBar:SetTall(Scale(60))

    self.historyBtn = TDLib("DButton", self.topBar)
    self.historyBtn:Dock(RIGHT)
    self.historyBtn:SetWide(Scale(120))
    self.historyBtn:DockMargin(Scale(0), Scale(8), Scale(10), Scale(8))
    self.historyBtn:SetText("")
    self.historyBtn.Alpha = 0
    self.historyBtn.Paint = function(s, w, h)
        s.Alpha = Lerp(1 - math.exp(-FrameTime() * 15), s.Alpha, s:IsHovered() and 255 or 0)
        draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Blue, 150))
        draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Blue, s.Alpha))
        draw.SimpleText("Trade History", "BRS_X_Unboxing_14", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.historyBtn.DoClick = function()
        self:OpenTradeHistory()
    end

    self.searchBar = TDLib("XeninUI.TextEntry", self.topBar)
    self.searchBar:Stick(FILL)
    self.searchBar:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
    self.searchBar:SetPlaceholder("Search players...")
    self.searchBar:SetFont("BRICKS_SERVER_Font30B")
    self.searchBar.textentry:DockMargin(MutinyUI.M(8), 0, MutinyUI.M(8), 0)
    self.searchBar:SetTextColor(color_white)
    self.searchBar:SetUpdateOnType(true)
    self.searchBar.OnValueChange = function()
        self:RefreshPlayers()
    end

    self.scrollPanel = TDLib("XeninUI.ScrollPanel", self.playersPanel)
    self.scrollPanel:Stick(FILL)
    self.scrollPanel:DockMargin(Scale(24), Scale(10), Scale(24), Scale(24))

    self.contentContainer = TDLib("DPanel", self.scrollPanel)
    self.contentContainer:Stick(TOP)
    self.contentContainer.Paint = function() end

    self:RefreshPlayers()

    local hasActiveTrade, partnerSteamID64, partnerIsSender = LocalPlayer():HasActiveUnboxingTrade()
    if(hasActiveTrade) then
        self:OpenTrade(partnerSteamID64, partnerIsSender)
    end
end

function PANEL:OnSwitchedTo()
    if not self.playersDirty then return end
    if self.activePage ~= "Players" then return end

    self:RefreshPlayers()
end

function PANEL:RefreshPlayers()
    if not IsValid(self.contentContainer) then return end
    self.contentContainer:Clear()

    self.scrollPanel:InvalidateLayout(true)
    self.scrollPanel:InvalidateParent(true)

    if not self:IsVisible() then
        self.playersDirty = true

        return
    end

    self.playersDirty = nil

    timer.Simple(0, function()
        if not IsValid(self) or not IsValid(self.contentContainer) then return end

        local lplySid64 = LocalPlayer():SteamID64()
        local trades = BRICKS_SERVER.TEMP.UnboxingTrades or {}

        local incomingRequests = {}
        local activeTrades = {}
        local sentRequests = {}
        local availablePlayers = {}

        for k, v in pairs(player.GetAll()) do
            if not IsValid(v) or v == LocalPlayer() then continue end

            if self.searchBar:GetText() ~= "" and not string.find(string.lower(v:Nick()), string.lower(self.searchBar:GetText()), 1, true) then
                continue
            end

            local plySid64 = v:SteamID64()
            local tradeStatus = nil
            local tradeTable = nil

            if trades[lplySid64] and trades[lplySid64][plySid64] then
                tradeTable = trades[lplySid64][plySid64]
                if tradeTable.Active then
                    table.insert(activeTrades, {player = v, status = "active", table = tradeTable})
                else
                    if tradeTable.Sender == lplySid64 then
                        table.insert(sentRequests, {player = v, status = "sent", table = tradeTable})
                    else
                        table.insert(incomingRequests, {player = v, status = "incoming", table = tradeTable})
                    end
                end
            elseif trades[plySid64] and trades[plySid64][lplySid64] then
                tradeTable = trades[plySid64][lplySid64]
                if tradeTable.Active then
                    table.insert(activeTrades, {player = v, status = "active", table = tradeTable})
                else
                    if tradeTable.Sender == plySid64 then
                        table.insert(incomingRequests, {player = v, status = "incoming", table = tradeTable})
                    else
                        table.insert(sentRequests, {player = v, status = "sent", table = tradeTable})
                    end
                end
            else
                table.insert(availablePlayers, {player = v, status = nil})
            end
        end

        local currentY = 0
        local barGap = self.scrollPanel.VBar:GetWide() + Scale(8)
        local containerWidth = self.scrollPanel:GetWide() - barGap
        if containerWidth <= 0 or containerWidth > self.panelWide then
            containerWidth = self.panelWide - Scale(48) - barGap
        end

        local function CreateSection(title, items, accentColor)
            if #items == 0 then return end

            local headerHeight = Scale(40)

            local header = self.contentContainer:Add("DPanel")
            header:SetPos(0, currentY)
            header:SetSize(containerWidth, headerHeight)
            header.Paint = function(s, w, h)
                draw.RoundedBoxEx(8, 0, 0, w, h, Color(40, 40, 40, 200), true, true, false, false)

                surface.SetDrawColor(accentColor)
                surface.DrawRect(0, h - 2, w, 2)

                draw.SimpleText(title .. " (" .. #items .. ")", "BRS_X_Unboxing_20", Scale(15), h/2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end

            currentY = currentY + headerHeight + Scale(5)

            for _, data in ipairs(items) do
                local playerRow = self.contentContainer:Add("DPanel")
                playerRow:SetPos(0, currentY)
                playerRow:SetSize(containerWidth, Scale(70))

                playerRow.Paint = function(s, w, h)
                    draw.RoundedBox(8, 0, 0, w, h, Color(35, 35, 35, 255))

                    if s:IsHovered() then
                        draw.RoundedBox(8, 0, 0, w, h, Color(255, 255, 255, 5))
                    end

                    if data.status then
                        local statusColor = Color(100, 100, 100)
                        if data.status == "incoming" then
                            statusColor = Color(255, 150, 0)
                        elseif data.status == "active" then
                            statusColor = Color(0, 255, 100)
                        elseif data.status == "sent" then
                            statusColor = Color(100, 150, 255)
                        end

                        if data.status == "incoming" then
                            local pulse = math.sin(CurTime() * 3) * 0.5 + 0.5
                            statusColor.a = 150 + pulse * 105
                        end

                        draw.RoundedBoxEx(8, 0, 0, 5, h, statusColor, true, false, true, false)
                    end
                end

                local avatar = playerRow:Add("bricks_server_circle_avatar")
                avatar:SetPos(Scale(15), Scale(10))
                avatar:SetSize(Scale(50), Scale(50))
                avatar:SetPlayer(data.player, 64)

                local nameLabel = playerRow:Add("DLabel")
                nameLabel:SetPos(Scale(75), Scale(15))
                nameLabel:SetSize(Scale(200), Scale(20))
                nameLabel:SetText(data.player:Nick())
                nameLabel:SetFont("BRS_X_Unboxing_18")
                nameLabel:SetTextColor(color_white)

                local statusLabel = playerRow:Add("DLabel")
                statusLabel:SetPos(Scale(75), Scale(35))
                statusLabel:SetSize(Scale(200), Scale(20))

                local statusText = team.GetName(data.player:Team()) or "Unknown"
                local statusColor = team.GetColor(data.player:Team()) or Color(150, 150, 150)

                if data.status == "incoming" then
                    statusText = "Incoming Request"
                    statusColor = Color(255, 150, 0)
                elseif data.status == "active" then
                    statusText = "Active Trade"
                    statusColor = Color(0, 255, 100)
                elseif data.status == "sent" then
                    statusText = "Request Sent"
                    statusColor = Color(100, 150, 255)
                end

                statusLabel:SetText(statusText)
                statusLabel:SetFont("BRS_X_Unboxing_14")
                statusLabel:SetTextColor(statusColor)

                local button = playerRow:Add("XeninUI.ButtonV2")
                button:SetSize(Scale(100), Scale(35))
                button.PerformLayout = function(self, w, h)
                    self:SetPos(playerRow:GetWide() - Scale(120), (playerRow:GetTall() - Scale(35)) / 2)
                end
                button:InvalidateLayout()
                button:SetRoundness(6)

                if data.status == "incoming" then
                    button:SetText("Accept")
                    button:SetSolidColor(XeninUI.Theme.Green)
                    button.DoClick = function()
                        net.Start("BRS.Net.AcceptUnboxingTrade")
                            net.WriteString(data.player:SteamID64())
                            net.WriteBool(data.table.Sender == lplySid64)
                        net.SendToServer()
                    end
                elseif data.status == "active" then
                    button:SetText("Open Trade")
                    button:SetSolidColor(XeninUI.Theme.Blue)
                    button.DoClick = function()
                        self:OpenTrade(data.player:SteamID64(), data.table.Sender != lplySid64)
                    end
                elseif data.status == "sent" then
                    button:SetText("Cancel")
                    button:SetSolidColor(XeninUI.Theme.Red)
                    button.DoClick = function()
                        net.Start("BRS.Net.CancelUnboxingTrade")
                            net.WriteString(data.player:SteamID64())
                            net.WriteBool(data.table.Sender == lplySid64)
                        net.SendToServer()
                    end
                else
                    button:SetText("Trade")
                    button:SetSolidColor(XeninUI.Theme.Accent)
                    button.DoClick = function()
                        net.Start("BRS.Net.SendUnboxingTrade")
                            net.WriteString(data.player:SteamID64())
                        net.SendToServer()
                    end
                end

                currentY = currentY + Scale(75)
            end

            currentY = currentY + Scale(15)
        end

        CreateSection("Incoming Requests", incomingRequests, Color(255, 150, 0))
        CreateSection("Active Trades", activeTrades, Color(0, 255, 100))
        CreateSection("Requests Sent", sentRequests, Color(100, 150, 255))
        CreateSection("Available Players", availablePlayers, Color(150, 150, 150))

        self.contentContainer:SetTall(math.max(currentY, self.scrollPanel:GetTall()))

        if #incomingRequests == 0 and #activeTrades == 0 and #sentRequests == 0 and #availablePlayers == 0 then
            local noPlayersMsg = self.contentContainer:Add("DPanel")
            noPlayersMsg:SetSize(containerWidth, Scale(100))
            noPlayersMsg:SetPos(0, Scale(50))
            noPlayersMsg.Paint = function(s, w, h)
                draw.RoundedBox(8, 0, 0, w, h, Color(35, 35, 35, 255))
                draw.SimpleText("No players found", "BRS_X_Unboxing_22", w/2, h/2, Color(150, 150, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end
    end)
end

function PANEL:OpenTrade(partnerSteamID64, partnerIsSender)
    self:ClearTimers()

    if(self.activePage and self.activePage != "Trade") then
        self.playersPanel:MoveTo(-self.panelWide, 0, 0.2, 0, -1, function()
            self.playersPanel:Clear()
        end)

        self.tradePanel:MoveTo(0, 0, 0.2)
    end

    self.activePage = "Trade"
    self.invUserTall = nil

    self.partnerSteamID64 = partnerSteamID64
    self.partnerIsSender = partnerIsSender
    self.tradeTable = nil
    self.tradeSendItems, self.tradeReceiveItems, self.tradeSendCurrencies, self.tradeReceiveCurrencies = {}, {}, {}, {}

    local localPlayerSteamID64 = LocalPlayer():SteamID64()
    local function UpdateTradeTables()
        self.tradeTable = LocalPlayer():GetUnboxingTradeTable(partnerSteamID64, partnerIsSender) or {}

        if(not self.tradeTable) then return end

        if(partnerIsSender) then
            self.tradeSendItems, self.tradeReceiveItems, self.tradeSendCurrencies, self.tradeReceiveCurrencies = self.tradeTable.ReceiverItems, self.tradeTable.SenderItems, self.tradeTable.ReceiverCurrencies, self.tradeTable.SenderCurrencies
            self.tradeSendItemInstanceData, self.tradeReceiveItemInstanceData = self.tradeTable.ReceiverItemInstanceData, self.tradeTable.SenderItemInstanceData
            self.tradeSelfAccepted, self.tradePartnerAccepted, self.tradeSelfConfirmed, self.tradePartnerConfirmed = self.tradeTable.ReceiverAccepted, self.tradeTable.SenderAccepted, self.tradeTable.ReceiverConfirmed, self.tradeTable.SenderConfirmed
        else
            self.tradeSendItems, self.tradeReceiveItems, self.tradeSendCurrencies, self.tradeReceiveCurrencies = self.tradeTable.SenderItems, self.tradeTable.ReceiverItems, self.tradeTable.SenderCurrencies, self.tradeTable.ReceiverCurrencies
            self.tradeSendItemInstanceData, self.tradeReceiveItemInstanceData = self.tradeTable.SenderItemInstanceData, self.tradeTable.ReceiverItemInstanceData
            self.tradeSelfAccepted, self.tradePartnerAccepted, self.tradeSelfConfirmed, self.tradePartnerConfirmed = self.tradeTable.SenderAccepted, self.tradeTable.ReceiverAccepted, self.tradeTable.SenderConfirmed, self.tradeTable.ReceiverConfirmed
        end
    end
    self.UpdateTradeTables = UpdateTradeTables
    UpdateTradeTables()

    self.tradePanel:Clear()

    if(not self.tradeTable) then return end

    local tradeMat = Material("bricks_server/unboxing_trade_active.png")
    local iconSize = Scale(32)

    self.topBar = TDLib("XeninUI.Panel", self.tradePanel)
    self.topBar:Stick(TOP)
    self.topBar:DockMargin(Scale(25), Scale(10), Scale(10), 0)
    self.topBar:DockPadding(MutinyUI.M(4), MutinyUI.M(4), MutinyUI.M(4), MutinyUI.M(4))
    self.topBar:SetTall(Scale(55))
    self.topBar.Paint = function(self, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))

        surface.SetDrawColor(BRICKS_SERVER.Func.GetTheme(3))
        surface.SetMaterial(tradeMat)
        surface.DrawTexturedRect((w/2)-(iconSize/2), (h/2)-(iconSize/2), iconSize, iconSize)
    end

    local closeButton = TDLib("DButton", self.topBar)
    closeButton:SetSize(Scale(40), Scale(40))
    closeButton:SetPos(Scale(10), (self.topBar:GetTall()/2)-(closeButton:GetTall()/2))
    closeButton:SetText("")
    closeButton.Alpha = 0
    closeButton.CloseButton = Color(195, 195, 195)
    closeButton.Paint = function(s, w, h)
        draw.RoundedBox(6, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Red, s.Alpha))

        surface.SetDrawColor(s.CloseButton)
        surface.SetMaterial(XeninUI.Materials.CloseButton)
        surface.DrawTexturedRect(12, 12, w - 24, h - 24)
    end
    closeButton.OnCursorEntered = function(s)
        s:Lerp("Alpha", 255)
        s:LerpColor("CloseButton", Color(255, 255, 255))
    end
    closeButton.OnCursorExited = function(s)
        s:Lerp("Alpha", 0)
        s:LerpColor("CloseButton", Color(195, 195, 195))
    end
    closeButton.DoClick = function()
        local hasActiveTrade, partnerSteamID64, partnerIsSender = LocalPlayer():HasActiveUnboxingTrade()

        local partnerPly = player.GetBySteamID64(partnerSteamID64)
        local str = string.format("Are you sure you want to end your trade with %s?", ((IsValid(partnerPly) and partnerPly:Nick()) or BRICKS_SERVER.Func.L("unknown")))

        XeninUI:SimpleQuery("Trading", str, "End trade", function()
            net.Start("BRS.Net.CancelUnboxingActiveTrade")
                net.WriteString(partnerSteamID64)
                net.WriteBool(partnerIsSender)
            net.SendToServer()
        end, "Cancel")
    end

    local chatButton = TDLib("DButton", self.topBar)
    chatButton:SetSize(Scale(100), Scale(40))
    chatButton:SetPos(self.topBar:GetWide() - Scale(110), (self.topBar:GetTall()/2)-(chatButton:GetTall()/2))
    chatButton:SetText("")
    chatButton.Alpha = 100
    chatButton.ChatColor = XeninUI.Theme.Blue
    chatButton.Paint = function(s, w, h)
        draw.RoundedBox(6, 0, 0, w, h, s.ChatColor)

        local text = "Chat"
        if self.unreadMessages > 0 then
            text = "Chat (" .. self.unreadMessages .. ")"

            local pulse = math.sin(CurTime() * 4) * 0.5 + 0.5
            draw.RoundedBox(6, 0, 0, w, h, ColorAlpha(Color(255, 150, 0), pulse * 100))
        end

        draw.SimpleText(text, "BRS_X_Unboxing_14", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    chatButton.OnCursorEntered = function(s)
        s:Lerp("Alpha", 255)
    end
    chatButton.OnCursorExited = function(s)
        s:Lerp("Alpha", 100)
    end
    chatButton.DoClick = function()
        self:ToggleChatPopup()
    end
    chatButton.PerformLayout = function(s, w, h)
        s:SetPos(self.topBar:GetWide() - Scale(110), (self.topBar:GetTall()/2)-(s:GetTall()/2))
    end

    local function CreatePlayerInfo(panelH, steamID64, text, subText, subColor, isPartner)
        local avatarBackSize = panelH
        local textStartPos = avatarBackSize+Scale(10)

        local panelW = textStartPos

        surface.SetFont("BRS_X_Unboxing_25")
        local textX, textY = surface.GetTextSize(text)

        surface.SetFont("BRS_X_Unboxing_20")
        local subTextX, subTextY = surface.GetTextSize(subText or "")

        panelW = panelW+((textX > subTextX and textX) or subTextX)

        local playerInfoPanel = TDLib("DPanel", self.topBar)
        playerInfoPanel:SetSize(panelW, panelH)
        playerInfoPanel.Paint = function(self2, w, h)
            surface.SetDrawColor(subColor)
            draw.NoTexture()
            local x = not isPartner and (w-avatarBackSize/2) or (avatarBackSize/2)
            BRICKS_SERVER.Func.DrawCircle(x, h/2, avatarBackSize/2, 45)

            if (not isPartner) then
                textStartPos = w - avatarBackSize - 10
            end

            draw.SimpleText(text, "BRS_X_Unboxing_17", textStartPos, h/2+2, BRICKS_SERVER.Func.GetTheme(6), isPartner and TEXT_ALIGN_LEFT or TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)

            if(subText) then
                draw.SimpleText(subText, "BRS_X_Unboxing_12", textStartPos, ((subText and h/2-2) and h/2), (subColor or BRICKS_SERVER.Func.GetTheme(6)), isPartner and TEXT_ALIGN_LEFT or TEXT_ALIGN_RIGHT, (not subText and TEXT_ALIGN_CENTER))
            end
        end

        local distance = 2

        local x
        if (isPartner) then
            x = (panelH-avatarBackSize)/2+distance
        else
            x = panelW - panelH+distance
        end

        local avatarIcon = TDLib("bricks_server_circle_avatar", playerInfoPanel)
        avatarIcon:SetPos(x, (panelH-avatarBackSize)/2+distance)
        avatarIcon:SetSize(avatarBackSize-(2*distance), avatarBackSize-(2*distance))
        avatarIcon:SetSteamID(steamID64, 64)

        return playerInfoPanel, panelW
    end

    local playerInfoH, middleSpacing = Scale(30), self.panelWide/5

    local localPlayerInfo, panelW = CreatePlayerInfo(playerInfoH, LocalPlayer():SteamID64(), LocalPlayer():Nick(), team.GetName(LocalPlayer():Team()), team.GetColor(LocalPlayer():Team()))
    localPlayerInfo:SetPos((self.tradePanel:GetWide()/2-Scale(50)-middleSpacing), (self.topBar:GetTall()/2)-(playerInfoH/2))

    local partnerPly = player.GetBySteamID64(partnerSteamID64)

    local partnerInfo, panelW = CreatePlayerInfo(playerInfoH, partnerSteamID64, ((IsValid(partnerPly) and partnerPly:Nick()) or "Disconnected"), (IsValid(partnerPly) and team.GetName(partnerPly:Team()) or "Disconnected"), (IsValid(partnerPly) and team.GetColor(partnerPly:Team()) or color_white), true)
    partnerInfo:SetPos((self.tradePanel:GetWide()/2)+Scale(70), (self.topBar:GetTall()/2)-(playerInfoH/2))

    self.topBar.PerformLayout = function(s, w, h)
        local tw = self.tradePanel:GetWide()
        localPlayerInfo:SetPos(tw / 2 - Scale(50) - self.panelWide / 5, h / 2 - playerInfoH / 2)
        partnerInfo:SetPos(tw / 2 + Scale(70), h / 2 - playerInfoH / 2)
    end

    local buttons = {
        [1] = {BRICKS_SERVER.Func.L("unboxingStepAccept"), function()
            if(self.tradeSelfAccepted) then return end

            if(not LocalPlayer():GetUnboxingTradeHasContents(partnerSteamID64, partnerIsSender)) then
                BRICKS_SERVER.Func.CreateTopNotification(BRICKS_SERVER.Func.L("unboxingNothingInTrade"), 3, BRICKS_SERVER.DEVCONFIG.BaseThemes.Red)
                return
            end

            net.Start("BRS.Net.AcceptUnboxingActiveTrade")
                net.WriteString(partnerSteamID64)
                net.WriteBool(partnerIsSender)
            net.SendToServer()
        end},
        [2] = {BRICKS_SERVER.Func.L("unboxingStepConfirm"), function()
            if(not self.tradeSelfAccepted or not self.tradePartnerAccepted) then return end

            if(not LocalPlayer():GetUnboxingTradeHasContents(partnerSteamID64, partnerIsSender)) then
                BRICKS_SERVER.Func.CreateTopNotification(BRICKS_SERVER.Func.L("unboxingNothingInTrade"), 3, BRICKS_SERVER.DEVCONFIG.BaseThemes.Red)
                return
            end

            local boosterCost, itemBreakdown = BRICKS_SERVER.UNBOXING.CalculateBoosterCosts(self.tradeReceiveItems or {})

            local moneySending = 0
            for currencyKey, amount in pairs(self.tradeSendCurrencies or {}) do
                if currencyKey == "DarkRP" then
                    moneySending = moneySending + amount
                end
            end

            local totalCost = boosterCost + moneySending

            if totalCost > 0 then
                local frame = vgui.Create("XeninUI.Frame")
                frame:SetSize(Scale(600), Scale(450))
                frame:Center()
                frame:SetTitle("Trade Confirmation - Payment Required")
                frame:MakePopup()

                local container = vgui.Create("DPanel", frame)
                container:Dock(FILL)
                container:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
                container.Paint = function(s, w, h)
                    draw.RoundedBox(8, 0, 0, w, h, XeninUI.Theme.Background)
                end

                local headerLabel = vgui.Create("DLabel", container)
                headerLabel:Dock(TOP)
                headerLabel:DockMargin(Scale(10), Scale(10), Scale(10), Scale(5))
                headerLabel:SetTall(Scale(30))
                headerLabel:SetText("This trade requires paying an extra tax")
                headerLabel:SetFont("BRS_X_Unboxing_20")
                headerLabel:SetTextColor(color_white)
                headerLabel:SetContentAlignment(5)

                local subLabel = vgui.Create("DLabel", container)
                subLabel:Dock(TOP)
                subLabel:DockMargin(Scale(10), 0, Scale(10), Scale(10))
                subLabel:SetTall(Scale(25))
                subLabel:SetText("You will be charged this on top of any amount you have added")
                subLabel:SetFont("BRS_X_Unboxing_16")
                subLabel:SetTextColor(Color(200, 200, 200))
                subLabel:SetContentAlignment(5)

                local totalPanel = vgui.Create("DPanel", container)
                totalPanel:Dock(TOP)
                totalPanel:DockMargin(Scale(10), Scale(5), Scale(10), Scale(10))
                totalPanel:SetTall(Scale(60))
                totalPanel.Paint = function(s, w, h)
                    draw.RoundedBox(8, 0, 0, w, h, Color(255, 50, 50, 30))
                    draw.SimpleText("TOTAL COST:", "BRS_X_Unboxing_20", 20, h/2, Color(255, 100, 100), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                    draw.SimpleText(DarkRP.formatMoney(totalCost), "BRS_X_Unboxing_25", w-20, h/2, Color(100, 255, 100), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
                end

                local breakdownLabel = vgui.Create("DLabel", container)
                breakdownLabel:Dock(TOP)
                breakdownLabel:DockMargin(Scale(10), Scale(10), Scale(10), Scale(5))
                breakdownLabel:SetTall(Scale(20))
                breakdownLabel:SetText("Cost Breakdown:")
                breakdownLabel:SetFont("BRS_X_Unboxing_18")
                breakdownLabel:SetTextColor(Color(200, 200, 200))

                local scroll = vgui.Create("XeninUI.ScrollPanel", container)
                scroll:Dock(FILL)
                scroll:DockMargin(Scale(10), Scale(5), Scale(10), Scale(10))

                if moneySending > 0 then
                    local moneyPanel = vgui.Create("DPanel", scroll)
                    moneyPanel:SetTall(Scale(40))
                    moneyPanel:Dock(TOP)
                    moneyPanel:DockMargin(0, 0, 0, Scale(5))

                    moneyPanel.Paint = function(s, w, h)
                        draw.RoundedBox(4, 0, 0, w, h, XeninUI.Theme.Navbar)
                        draw.SimpleText("Money offered in trade", "BRS_X_Unboxing_16", 10, h/2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                        draw.SimpleText(DarkRP.formatMoney(moneySending), "BRS_X_Unboxing_16", w-10, h/2, Color(100, 255, 100), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
                    end
                end

                for k, item in ipairs(itemBreakdown) do
                    local itemPanel = vgui.Create("DPanel", scroll)
                    itemPanel:SetTall(Scale(40))
                    itemPanel:Dock(TOP)
                    itemPanel:DockMargin(0, 0, 0, Scale(5))

                    itemPanel.Paint = function(s, w, h)
                        draw.RoundedBox(4, 0, 0, w, h, XeninUI.Theme.Navbar)

                        local itemText = string.format("%dx %s", item.amount, item.name)
                        draw.SimpleText(itemText, "BRS_X_Unboxing_16", 10, h/2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

                        local rarityInfo, rarityKey = BRICKS_SERVER.Func.GetRarityInfo(item.rarity)
                        local rarityColor = (rarityInfo and rarityInfo.color) or Color(200, 200, 200)
                        draw.SimpleText("["..item.rarity.."]", "BRS_X_Unboxing_16", w/2, h/2, rarityColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

                        draw.SimpleText(DarkRP.formatMoney(item.totalPrice), "BRS_X_Unboxing_16", w-10, h/2, Color(100, 255, 100), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
                    end
                end

                local buttonContainer = vgui.Create("DPanel", container)
                buttonContainer:Dock(BOTTOM)
                buttonContainer:SetTall(Scale(40))
                buttonContainer:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
                buttonContainer.Paint = function(s, w, h) end

                local confirmBtn = vgui.Create("XeninUI.ButtonV2", buttonContainer)
                confirmBtn:Dock(RIGHT)
                confirmBtn:SetWide(Scale(150))
                confirmBtn:DockMargin(Scale(5), 0, 0, 0)
                confirmBtn:SetText("Confirm Trade")
                confirmBtn:SetSolidColor(XeninUI.Theme.Green)
                confirmBtn.DoClick = function()
                    local playerMoney = LocalPlayer():getDarkRPVar("money") or 0

                    if playerMoney < totalCost then
                        BRICKS_SERVER.Func.CreateTopNotification("You don't have enough balance to continue this trade!", 3, BRICKS_SERVER.DEVCONFIG.BaseThemes.Red)
                        return
                    end

                    net.Start("BRS.Net.ConfirmUnboxingActiveTrade")
                        net.WriteString(partnerSteamID64)
                        net.WriteBool(partnerIsSender)
                        net.WriteUInt(boosterCost, 32)
                    net.SendToServer()
                    frame:Remove()
                end

                local cancelBtn = vgui.Create("XeninUI.ButtonV2", buttonContainer)
                cancelBtn:Dock(RIGHT)
                cancelBtn:SetWide(Scale(150))
                cancelBtn:SetText("Cancel")
                cancelBtn:SetSolidColor(XeninUI.Theme.Red)
                cancelBtn.DoClick = function()
                    frame:Remove()
                end
            else
                net.Start("BRS.Net.ConfirmUnboxingActiveTrade")
                    net.WriteString(partnerSteamID64)
                    net.WriteBool(partnerIsSender)
                    net.WriteUInt(0, 32)
                net.SendToServer()
            end
        end},
        [3] = {BRICKS_SERVER.Func.L("unboxingStepCompleted")}
    }

    local buttonSizes, stageWidths = {}, {}

    local progressBarW, progressBarH = self.panelWide-Scale(50), Scale(10)
    local renderStartX, renderStartY, renderEndX, renderEndY = 0, 0, 0, 0

    local newProgressPercentW = 0
    function self.SetTradingProgressNum(progressNum, numProgress)
        self.progressNum, self.numProgress = progressNum, numProgress

        local minusW, nextButtonW, currentButtonW = 0, 0, buttonSizes[progressNum][1]
        if(buttonSizes[progressNum+1]) then
            minusW = buttonSizes[progressNum+1][1]/2

            if(progressNum+1 == #buttons) then
                minusW = buttonSizes[progressNum+1][1]
            end

            nextButtonW = buttonSizes[progressNum+1][1]
        end

        local previousW = 0
        for k, v in ipairs(stageWidths) do
            if(k >= progressNum) then break end

            previousW = previousW+v
        end

        if(numProgress > 0) then
            newProgressPercentW = math.Clamp(previousW+currentButtonW+((stageWidths[progressNum]-currentButtonW)*numProgress), 0, progressBarW)
        else
            newProgressPercentW = math.Clamp(previousW+(stageWidths[progressNum]*numProgress), 0, progressBarW)
        end
    end

    self.bottomBar = TDLib("DPanel", self.tradePanel)
    self.bottomBar:Stick(BOTTOM)
    self.bottomBar:SetTall(Scale(85))
    local progressPercentW = newProgressPercentW
    self.bottomBar:DockMargin(Scale(25), 0, Scale(10), Scale(10))
    self.bottomBar.Paint = function(self2, w, h)
        progressPercentW = Lerp(1 - math.exp(-FrameTime() * 20), progressPercentW, newProgressPercentW)

        local progressBarY = h-10-(40/2)-(progressBarH/2)

        surface.SetDrawColor(BRICKS_SERVER.Func.GetTheme(2))
        surface.DrawRect(0, 0, w, h)

        surface.SetDrawColor(BRICKS_SERVER.Func.GetTheme(1))
        surface.DrawRect(25, progressBarY, progressBarW, progressBarH)

        local toScreenX, toScreenY = self2:LocalToScreen(25, 0)
        renderStartX, renderStartY, renderEndX, renderEndY = toScreenX, toScreenY, toScreenX+progressPercentW, toScreenY+h

        render.SetScissorRect(renderStartX, renderStartY, renderEndX, renderEndY, true)
            surface.SetDrawColor(BRICKS_SERVER.DEVCONFIG.BaseThemes.Green)
            surface.DrawRect(25, progressBarY, progressBarW, progressBarH)
        render.SetScissorRect(0, 0, 0, 0, false)

        local progressText
        if(self.tradeSelfAccepted) then
            if(self.tradePartnerAccepted) then
                if(self.tradeSelfConfirmed) then
                    if(self.tradePartnerConfirmed) then
                        progressText = BRICKS_SERVER.Func.L("unboxingTradeProcessing")
                    else
                        progressText = BRICKS_SERVER.Func.L("unboxingWaitingPartner")
                    end
                else
                    progressText = BRICKS_SERVER.Func.L("unboxingPressConfirm")
                end
            else
                progressText = BRICKS_SERVER.Func.L("unboxingWaitingPartnerAccept")
            end
        elseif(LocalPlayer():GetUnboxingTradeTable(partnerSteamID64, partnerIsSender) and not LocalPlayer():GetUnboxingTradeHasContents(partnerSteamID64, partnerIsSender)) then
            progressText = "Waiting for an offer."
        else
            progressText = BRICKS_SERVER.Func.L("unboxingPressAccept")
        end

        if progressText and self.tradeReceiveItems then
            local receivingBoosterCost, _ = BRICKS_SERVER.UNBOXING.CalculateBoosterCosts(self.tradeReceiveItems or {})
            if receivingBoosterCost > 0 and not self.tradeSelfConfirmed then
                local costText = DarkRP.formatMoney(receivingBoosterCost)
                progressText = progressText .. " (Tax: " .. costText .. ")"
            end
        end

        local font = "BRS_X_Unboxing_16"
        if string.len(progressText) > 50 then
            font = "BRS_X_Unboxing_14"
        end

        draw.SimpleText(progressText, font, w/2, 5, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, 0)
    end

    local bottomBar = self.bottomBar
    local buttonPanels = {}
    for k, v in ipairs(buttons) do
        surface.SetFont("BRS_X_Unboxing_18")
        local textX, textY = surface.GetTextSize(v[1])

        local buttonW, buttonH = textX+Scale(25), Scale(40)
        buttonSizes[k] = {buttonW, buttonH}

        buttonPanels[k] = TDLib(((v[2] and "DButton") or "DPanel"), bottomBar)
        buttonPanels[k]:SetSize(buttonW, buttonH)
        local alpha = 0
        buttonPanels[k].Paint = function(self2, w, h)
            draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1))

            render.SetScissorRect(renderStartX, renderStartY, renderEndX, renderEndY, true)
                draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.DEVCONFIG.BaseThemes.Green)
            render.SetScissorRect(0, 0, 0, 0, false)

            if(v[2]) then
                alpha = math.Approach(alpha, (not self2:IsDown() and self2:IsHovered()) and 200 or 0, FrameTime() * 600)

                local clickColor = BRICKS_SERVER.Func.GetTheme(0)
                local toScreenX, toScreenY = self2:LocalToScreen(0, 0)
                if(renderEndX > toScreenX+w) then
                    clickColor = BRICKS_SERVER.DEVCONFIG.BaseThemes.DarkGreen
                end

                surface.SetAlphaMultiplier(alpha/255)
                draw.RoundedBox(4, 0, 0, w, h, clickColor)
                surface.SetAlphaMultiplier(1)

                BRICKS_SERVER.Func.DrawClickCircle(self2, w, h, clickColor, 8)
            end

            render.SetScissorRect(renderEndX, renderStartY, renderStartX+progressBarW, renderEndY, true)
                draw.SimpleText(v[1], "BRS_X_Unboxing_18", w/2, h/2, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            render.SetScissorRect(0, 0, 0, 0, false)

            render.SetScissorRect(renderStartX, renderStartY, renderEndX, renderEndY, true)
                draw.SimpleText(v[1], "BRS_X_Unboxing_18", w/2, h/2, BRICKS_SERVER.Func.GetTheme(0), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            render.SetScissorRect(0, 0, 0, 0, false)
        end

        if(v[2]) then
            buttonPanels[k]:SetText("")
            buttonPanels[k].DoClick = v[2]
        end
    end

    local function layoutProgress(barW)
        progressBarW = barW

        for k, buttonPanel in ipairs(buttonPanels) do
            local buttonW = buttonSizes[k][1]

            local xPos = 25
            if(k == #buttons) then
                xPos = progressBarW-buttonW
            elseif(k != 1) then
                xPos = ((progressBarW/(#buttons-1))*(k-1))-(buttonW/2)
            end

            buttonPanel:SetPos(xPos, bottomBar:GetTall()-Scale(10)-buttonPanel:GetTall())
        end

        stageWidths = {}
        for k in ipairs(buttonSizes) do
            local minusW = 0
            if(buttonSizes[k+1]) then
                minusW = buttonSizes[k+1][1]/2

                if(k+1 == #buttons) then
                    minusW = buttonSizes[k+1][1]
                end
            end

            local previousW = 0
            for _, stageW in ipairs(stageWidths) do
                previousW = previousW+stageW
            end

            stageWidths[k] = math.Clamp(((progressBarW*(k/(#buttons-1)))-minusW)-previousW, 0, progressBarW)
        end
    end

    layoutProgress(progressBarW)

    bottomBar.PerformLayout = function(s, w, h)
        if math.abs((w - Scale(10)) - progressBarW) < 1 then return end

        layoutProgress(w - Scale(10))
        self.SetTradingProgressNum(self.progressNum or 1, self.numProgress or 0)
    end

    self.SetTradingProgressNum(1, 0)

    BRICKS_SERVER.UNBOXING.TradeChatMessages = BRICKS_SERVER.UNBOXING.TradeChatMessages or {}
    self.chatMessages = BRICKS_SERVER.UNBOXING.TradeChatMessages

    self.spacing = math.Round(BRICKS_SERVER.Func.ScreenScale(7))
    self:ComputeInventoryGridMetrics()

    local backCol = Color(55, 55, 55)
    self.inventoryPanel = TDLib("DPanel", self.tradePanel)
    self.inventoryPanel:Stick(BOTTOM)
    self.inventoryPanel:DockMargin(Scale(25), Scale(10), Scale(10), Scale(10))
    self.inventoryPanel:SetTall(self:GetTradeInventoryTall(self.tradePanel:GetTall()))
    self.inventoryPanel.Paint = function(self, w, h)
        draw.RoundedBox(8, 0, 0, w, h, backCol)
    end

    local gray = Color(125, 125, 125)
    local dragBar = TDLib("DPanel", self.tradePanel)
    dragBar:Stick(BOTTOM)
    dragBar:SetTall(Scale(10))
    dragBar:DockMargin(Scale(25), Scale(10), Scale(10), 0)
    dragBar:SetMouseInputEnabled(true)
    dragBar.Paint = function(self, w, h)
        surface.SetFont("BRS_X_Unboxing_10B")
        local textW = surface.GetTextSize("DRAG TO RESIZE")

        draw.SimpleText("DRAG TO RESIZE", "BRS_X_Unboxing_10", w/2, h/2, gray, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        surface.SetDrawColor(gray)

        surface.DrawRect(0, h/2, w/2-textW/2-10, 1)
        surface.DrawRect(w/2+textW/2+10, h/2, w/2-textW/2-10, 1)

        if (self:IsHovered()) then
            self:SetCursor("sizens")
        else
            self:SetCursor("arrow")
        end
    end
    dragBar.OnMousePressed = function(s, keyCode)
        if (keyCode == MOUSE_LEFT) then
            s:MouseCapture(true)
            s:MouseCapture()
            s.dragging = true
            s.draggingX, s.draggingY = gui.MousePos()
            s.draggingW, s.draggingH = self.inventoryPanel:GetSize()
        end
    end
    dragBar.OnMouseReleased = function(self, keyCode)
        if (keyCode == MOUSE_LEFT) then
            self:MouseCapture(false)
            self.dragging = false
        end
    end
    dragBar.Think = function(s)
        if (s.dragging) then
            local _, y = gui.MousePos()
            self.invUserTall = math.Clamp(s.draggingH - (y - s.draggingY), Scale(100), math.max(self.tradePanel:GetTall() - Scale(400), Scale(100)))
            self.tradePanel:InvalidateLayout()
        end

        if (not input.IsMouseDown(MOUSE_LEFT)) then
            s:MouseCapture(false)
            s.dragging = false
        end
    end

    self.searchBar = TDLib("XeninUI.TextEntry", self.inventoryPanel)
    self.searchBar:Stick(TOP)
    self.searchBar:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
    self.searchBar:SetFont("BRICKS_SERVER_Font30B")
    self.searchBar:SetTall(Scale(40))
    self.searchBar:SetPlaceholder("Search...")
    self.searchBar:SetTextColor(color_white)
    self.searchBar:SetUpdateOnType(true)
    self.searchBar.OnValueChange = function(self2)
        self:FillTradeInventory()
    end

    self.inventoryScroll = TDLib("XeninUI.ScrollPanel", self.inventoryPanel)
    self.inventoryScroll:Stick(FILL)
    self.inventoryScroll:DockMargin(Scale(5), 0, Scale(5), Scale(5))

    self.grid = TDLib("DIconLayout", self.inventoryScroll)
    self.grid:Stick(TOP)
    self.grid:SetSpaceY(self.spacing)
    self.grid:SetSpaceX(self.spacing)
    self.grid.OnSizeChanged = function(s, w, h)
        if s.inventoryWidth == w then return end
        s.inventoryWidth = w
        self.inventoryLayoutDirty = true
    end

    self:FillTradeInventory()

    self.centerPanel = TDLib("DPanel", self.tradePanel)
    self.centerPanel:Stick(FILL)
    self.centerPanel:DockMargin(Scale(25), Scale(10), Scale(10), 0)
    self.centerPanel.Paint = function(self, w, h) end

    self.send = {}
    self.receive = {}
    self:ComputeOfferGridMetrics(self.panelWide - Scale(55))

    self.send.panel = TDLib("DPanel", self.centerPanel)
    self.send.panel:Stick(LEFT)
    self.send.panel:SetWide(self.send.panelWide)
    self.send.panel.Paint = function(self2, w, h)
        draw.RoundedBox(8, 0, 0, w, h, backCol)
    end

    self.send.currencyPanel = TDLib("DPanel", self.send.panel)
    self.send.currencyPanel:Stick(BOTTOM)
    self.send.currencyPanel:SetTall(Scale(60))
    self.send.currencyPanel.Paint = function(self2, w, h)
        draw.RoundedBoxEx(8, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1, 150), false, false, true, true)
    end

    self:FillTradeSendCurrencies()

    self.send.scrollPanel = TDLib("XeninUI.ScrollPanel", self.send.panel)
    self.send.scrollPanel:Stick(FILL)
    self.send.scrollPanel:DockMargin(Scale(5), Scale(5), Scale(5), Scale(5))

    self.send.grid = TDLib("DIconLayout", self.send.scrollPanel)
    self.send.grid:Stick(TOP)
    self.send.grid:SetSpaceY(self.send.spacing)
    self.send.grid:SetSpaceX(self.send.spacing)

    self:FillTradeSendItems()

    self.receive.panel = TDLib("DPanel", self.centerPanel)
    self.receive.panel:Stick(RIGHT)
    self.receive.panel:SetWide(self.receive.panelWide)
    self.receive.panel.Paint = function(self, w, h)
        draw.RoundedBox(8, 0, 0, w, h, backCol)
    end

    self.receive.currencyPanel = TDLib("DPanel", self.receive.panel)
    self.receive.currencyPanel:Stick(BOTTOM)
    self.receive.currencyPanel:SetTall(Scale(60))
    self.receive.currencyPanel.Paint = function(self2, w, h)
        draw.RoundedBoxEx(8, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1, 150), false, false, true, true)
    end

    self:FillTradeReceiveCurrencies()

    self.receive.scrollPanel = TDLib("XeninUI.ScrollPanel", self.receive.panel)
    self.receive.scrollPanel:Stick(FILL)
    self.receive.scrollPanel:DockMargin(Scale(5), Scale(5), Scale(5), Scale(5))

    self.receive.grid = TDLib("DIconLayout", self.receive.scrollPanel)
    self.receive.grid:Stick(TOP)
    self.receive.grid:SetSpaceY(self.receive.spacing)
    self.receive.grid:SetSpaceX(self.receive.spacing)

    self:FillTradeReceiveItems()

    self.centerPanel.PerformLayout = function(s, w, h)
        local panelWide = (self.panelWide - Scale(75)) / 2
        if IsValid(self.send.panel) then self.send.panel:SetWide(panelWide) end
        if IsValid(self.receive.panel) then self.receive.panel:SetWide(panelWide) end
    end

    hook.Add("BRS.Hooks.UpdateUnboxingTradeItems", self, function(self, partnerMadeChange)
        if(self.activePage == "Trade") then
            UpdateTradeTables()

            if(partnerMadeChange) then
                self:FillTradeReceiveItems()
            else
                self:FillTradeSendItems()
                self:FillTradeInventory()
            end
        else
            hook.Remove("BRS.Hooks.UpdateUnboxingTradeItems", self)
        end
    end)

    hook.Add("BRS.Hooks.UpdateUnboxingTradeCurrencies", self, function(self, partnerMadeChange)
        if(self.activePage == "Trade") then
            if(partnerMadeChange) then
                self:FillTradeReceiveCurrencies()
            else
                self:FillTradeSendCurrencies()
            end

            UpdateTradeTables()
        else
            hook.Remove("BRS.Hooks.UpdateUnboxingTradeCurrencies", self)
        end
    end)

    hook.Add("BRS.Hooks.UpdateUnboxingTradeStatus", self, function()
        if(self.activePage == "Trade") then
            UpdateTradeTables()

            if(not self.tradeSelfAccepted) then
                buttonPanels[1]:SetDisabled(false)
                buttonPanels[2]:SetDisabled(true)
            else
                buttonPanels[1]:SetDisabled(true)

                if(self.tradePartnerAccepted) then
                    if(not self.tradeSelfConfirmed) then
                        buttonPanels[2]:SetDisabled(false)
                    else
                        buttonPanels[2]:SetDisabled(true)
                    end
                else
                    buttonPanels[2]:SetDisabled(true)
                end
            end

            if(self.tradeSelfConfirmed and self.tradePartnerConfirmed) then
                self.SetTradingProgressNum(3, 1)
            elseif(self.tradeSelfConfirmed or self.tradePartnerConfirmed) then
                self.SetTradingProgressNum(2, 0.5)
            elseif(self.tradeSelfAccepted and self.tradePartnerAccepted) then
                self.SetTradingProgressNum(1, 1)
            elseif(self.tradeSelfAccepted or self.tradePartnerAccepted) then
                self.SetTradingProgressNum(1, 0.5)
            else
                self.SetTradingProgressNum(1, 0)
            end
        else
            hook.Remove("BRS.Hooks.UpdateUnboxingTradeStatus", self)
        end
    end)

 hook.Add("BRS.Hooks.AddUnboxingChatMessage", self, function(self, messageKey)
    if self.activePage == "Trade" then
        local tradeTable = LocalPlayer():GetUnboxingTradeTable(self.partnerSteamID64, self.partnerIsSender)
        if tradeTable and tradeTable.ChatTable and tradeTable.ChatTable[messageKey] then
            local messageTable = tradeTable.ChatTable[messageKey]
            local ply = (not messageTable[4]) and player.GetBySteamID64(messageTable[3])

            local isDuplicate = false
            for _, existingMsg in ipairs(self.chatMessages) do
                if existingMsg.text == messageTable[2] and existingMsg.time == messageTable[1] then
                    isDuplicate = true
                    break
                end
            end

            if not isDuplicate then
                local message = {
                    text = messageTable[2],
                    time = messageTable[1],
                    player = ply
                }

                table.insert(self.chatMessages, message)

                if not self.chatOpen and ply != LocalPlayer() then
                    self.unreadMessages = self.unreadMessages + 1

                    if IsValid(self.topBar) then
                        local partner = player.GetBySteamID64(self.partnerSteamID64)
                        local partnerName = IsValid(partner) and partner:Nick() or "Someone"
                        notification.AddLegacy(partnerName .. " sent a message", NOTIFY_GENERIC, 3)
                        surface.PlaySound("friends/message.wav")
                    end
                end
            end

            if IsValid(self.floatingChat) then
                self:RefreshChatMessages()
            end
        end
    end
end)

    hook.Run("BRS.Hooks.UpdateUnboxingTradeStatus")
end

function PANEL:ToggleChatPopup()
    if IsValid(self.floatingChat) then
        self.floatingChat:Remove()
        self.floatingChat = nil
        self.chatOpen = false
        return
    end

    self:CreateFloatingChat()
end

function PANEL:CreateFloatingChat()
    self.chatOpen = true
    self.unreadMessages = 0

    self.floatingChat = vgui.Create("EditablePanel")
    self.floatingChat:SetSize(Scale(320), Scale(450))

    local px, py = self:LocalToScreen(0, 0)
    self.floatingChat:SetPos(px + self.panelWide - Scale(340), py + Scale(50))
    self.floatingChat:MakePopup()
    self.floatingChat:SetAlpha(0)
    self.floatingChat:AlphaTo(255, 0.3)

    self.floatingChat.Paint = function(s, w, h)
        draw.RoundedBox(12, 0, 0, w, h, Color(25, 25, 25, 240))
    end

    self.floatingChat.header = vgui.Create("DPanel", self.floatingChat)
    self.floatingChat.header:Dock(TOP)
    self.floatingChat.header:SetTall(Scale(35))
    self.floatingChat.header:SetCursor("sizeall")

    self.floatingChat.header.Paint = function(s, w, h)
        draw.RoundedBoxEx(12, 0, 0, w, h, Color(35, 35, 35, 250), true, true, false, false)

        local partner = player.GetBySteamID64(self.partnerSteamID64)
        if IsValid(partner) then
            draw.RoundedBox(4, 10, h/2 - 4, 8, 8, Color(0, 255, 100))
        else
            draw.RoundedBox(4, 10, h/2 - 4, 8, 8, Color(150, 150, 150))
        end

        local partnerName = IsValid(partner) and partner:Nick() or "Disconnected"
        draw.SimpleText(partnerName, "BRS_X_Unboxing_14", 25, h/2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    self.floatingChat.header.OnMousePressed = function(s, mouse)
        if mouse == MOUSE_LEFT then
            s.isDragging = true
            local mx, my = gui.MousePos()
            local px, py = self.floatingChat:GetPos()
            s.dragOffsetX = mx - px
            s.dragOffsetY = my - py
            s:MouseCapture(true)
        end
    end

    self.floatingChat.header.OnMouseReleased = function(s)
        s.isDragging = false
        s:MouseCapture(false)
    end

    self.floatingChat.header.Think = function(s)
        if s.isDragging then
            local mx, my = gui.MousePos()
            local newX = mx - s.dragOffsetX
            local newY = my - s.dragOffsetY

            newX = math.Clamp(newX, 0, ScrW() - self.floatingChat:GetWide())
            newY = math.Clamp(newY, 0, ScrH() - self.floatingChat:GetTall())

            self.floatingChat:SetPos(newX, newY)
        end
    end

    local closeBtn = vgui.Create("DButton", self.floatingChat.header)
    closeBtn:Dock(RIGHT)
    closeBtn:SetWide(Scale(30))
    closeBtn:SetText("")
    closeBtn.Paint = function(s, w, h)
        if s:IsHovered() then
            draw.RoundedBox(4, 2, 2, w-4, h-4, Color(200, 50, 50))
        end
        draw.SimpleText("X", "BRS_X_Unboxing_16", w/2, h/2, Color(200, 200, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    closeBtn.DoClick = function()
        if IsValid(self.floatingChat) then
            self.floatingChat:Remove()
            self.floatingChat = nil
            self.chatOpen = false
        end
    end

    self.floatingChat.chatScroll = vgui.Create("XeninUI.ScrollPanel", self.floatingChat)
    self.floatingChat.chatScroll:Dock(FILL)
    self.floatingChat.chatScroll:DockMargin(Scale(5), Scale(5), Scale(5), Scale(5))
    self.chatScrollPanel = self.floatingChat.chatScroll

    self.floatingChat.inputContainer = vgui.Create("DPanel", self.floatingChat)
    self.floatingChat.inputContainer:Dock(BOTTOM)
    self.floatingChat.inputContainer:SetTall(Scale(55))
    self.floatingChat.inputContainer:DockMargin(Scale(5), 0, Scale(5), Scale(8))
    self.floatingChat.inputContainer.Paint = function(s, w, h)
        draw.RoundedBox(8, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Navbar, 150))
    end

    local sendBtn = self.floatingChat.inputContainer:Add("XeninUI.ButtonV2")
    sendBtn:Dock(RIGHT)
    sendBtn:SetWide(Scale(60))
    sendBtn:DockMargin(Scale(5), Scale(8), Scale(8), Scale(10))
    sendBtn:SetText("Send")
    sendBtn:SetRoundness(6)
    sendBtn:SetSolidColor(XeninUI.Theme.Green)

    local textEntry = self.floatingChat.inputContainer:Add("XeninUI.TextEntry")
    textEntry:Dock(FILL)
    textEntry:DockMargin(Scale(10), Scale(8), Scale(5), Scale(10))
    textEntry:SetPlaceholder("Type a message...")
    textEntry:SetFont("BRS_X_Unboxing_14")
    textEntry.textentry:SetUpdateOnType(false)

    textEntry.OnMousePressed = function(s)
        s.textentry:RequestFocus()
    end

    sendBtn.DoClick = function()
        local text = textEntry:GetText():Trim()
        if text ~= "" then
            net.Start("BRS.Net.UnboxingActiveTradeSendChat")
                net.WriteString(self.partnerSteamID64)
                net.WriteBool(self.partnerIsSender)
                net.WriteString(text)
            net.SendToServer()

            textEntry:SetText("")
            textEntry.textentry:RequestFocus()
        end
    end

    textEntry.textentry.OnEnter = function()
        sendBtn:DoClick()
    end

    self:RefreshChatMessages()

    timer.Simple(0, function()
        if IsValid(textEntry) and IsValid(textEntry.textentry) then
            textEntry.textentry:RequestFocus()
        end
    end)
end

function PANEL:RefreshChatMessages()
    if not IsValid(self.chatScrollPanel) then return end

    self.chatScrollPanel:Clear()

    for _, msg in ipairs(self.chatMessages or {}) do
        local isLocalPlayer = msg.player == LocalPlayer()
        local isSystem = not IsValid(msg.player) and not isLocalPlayer

        local msgPanel = self.chatScrollPanel:Add("DPanel")
        msgPanel:Dock(TOP)
        msgPanel:DockMargin(Scale(5), Scale(5), Scale(5), 0)

        surface.SetFont("BRS_X_Unboxing_12")
        local availableWidth = 280
        local words = string.Explode(" ", msg.text)
        local lines = 1
        local currentLine = ""

        for _, word in ipairs(words) do
            local testLine = currentLine .. (currentLine == "" and "" or " ") .. word
            local tw = surface.GetTextSize(testLine)

            if tw > availableWidth and currentLine != "" then
                lines = lines + 1
                currentLine = word
            else
                currentLine = testLine
            end
        end

        local panelHeight = math.max(Scale(60), Scale(35) + (lines * Scale(15)))
        msgPanel:SetTall(panelHeight)

        msgPanel.Paint = function(s, w, h)
            local bgColor
            if isSystem then
                bgColor = ColorAlpha(Color(100, 100, 100), 30)
            elseif isLocalPlayer then
                bgColor = ColorAlpha(XeninUI.Theme.Accent, 30)
            else
                bgColor = ColorAlpha(XeninUI.Theme.Navbar, 100)
            end
            draw.RoundedBox(8, 0, 0, w, h, bgColor)
        end

        local msgContent = msgPanel:Add("DPanel")
        msgContent:Dock(FILL)
        msgContent:DockMargin(Scale(10), Scale(5), Scale(10), Scale(5))
        msgContent.Paint = function(s, w, h)
            local name
            local teamColor

            if isSystem then
                name = "System"
                teamColor = Color(255, 200, 0)
            elseif IsValid(msg.player) then
                name = msg.player:Nick()
                teamColor = team.GetColor(msg.player:Team())
            elseif isLocalPlayer then
                name = "You"
                teamColor = team.GetColor(LocalPlayer():Team())
            else
                name = "Disconnected"
                teamColor = Color(150, 150, 150)
            end

            draw.SimpleText(name, "BRS_X_Unboxing_14", 0, 5, teamColor, TEXT_ALIGN_LEFT)

            local timeStr = os.date("%H:%M", msg.time)
            draw.SimpleText(timeStr, "BRS_X_Unboxing_10", w, 5, Color(150, 150, 150), TEXT_ALIGN_RIGHT)

            local y = 25
            local words = string.Explode(" ", msg.text)
            local line = ""
            local maxWidth = w - 5

            for i, word in ipairs(words) do
                local testLine = line .. (line == "" and "" or " ") .. word
                surface.SetFont("BRS_X_Unboxing_12")
                local tw = surface.GetTextSize(testLine)

                if tw > maxWidth and line != "" then

                    draw.SimpleText(line, "BRS_X_Unboxing_12", 0, y, Color(220, 220, 220), TEXT_ALIGN_LEFT)
                    line = word
                    y = y + 15
                else
                    line = testLine
                end
            end

            if line != "" then
                draw.SimpleText(line, "BRS_X_Unboxing_12", 0, y, Color(220, 220, 220), TEXT_ALIGN_LEFT)
            end
        end
    end

    timer.Simple(0, function()
        if IsValid(self.chatScrollPanel) then
            self.chatScrollPanel.VBar:SetScroll(self.chatScrollPanel.VBar.CanvasSize)
        end
    end)
end

function PANEL:ComputeInventoryGridMetrics()
    self.spacing = self.spacing or math.Round(BRICKS_SERVER.Func.ScreenScale(7))

    local availableWidth = IsValid(self.grid) and self.grid:GetWide() or 0
    if availableWidth <= 1 then
        availableWidth = self.panelWide - Scale(65) - 15
    end

    local targetSlotWidth = math.Clamp(BRICKS_SERVER.Func.ScreenScale(150), Scale(135, nil, 135), 165)
    local cols = math.floor((availableWidth + self.spacing) / (targetSlotWidth + self.spacing))
    cols = math.Clamp(cols, 3, 14)

    self.slotsWide = cols
    self.slotSize = math.max(1, math.floor((availableWidth - self.spacing * (cols - 1)) / cols))
    self.slotTall = math.floor(self.slotSize * 1.4)
end

function PANEL:LayoutTradeInventory()
    if self.activePage ~= "Trade" or not IsValid(self.grid) then return end

    local slotsWide, slotSize = self.slotsWide, self.slotSize
    self:ComputeInventoryGridMetrics()
    if slotsWide == self.slotsWide and slotSize == self.slotSize then return end

    for _, slot in ipairs(self.grid:GetChildren()) do
        slot:SetSize(self.slotSize, self.slotTall)
    end
    self.grid:Layout()
    if IsValid(self.tradePanel) then self.tradePanel:InvalidateLayout() end
end

function PANEL:ComputeOfferGridMetrics(centerWide)
    local panelWide = (centerWide - Scale(20)) / 2
    local spacing = self.spacing or math.Round(BRICKS_SERVER.Func.ScreenScale(7))
    local availableWidth = panelWide - Scale(10) - 15
    local targetSlotWidth = math.Clamp(BRICKS_SERVER.Func.ScreenScale(150), Scale(120, nil, 120), 165)
    local slotsWide = math.Clamp(math.floor((availableWidth + spacing) / (targetSlotWidth + spacing)), 3, 6)
    local slotSize = math.floor((availableWidth - spacing * (slotsWide - 1)) / slotsWide)

    for _, side in ipairs({ self.send, self.receive }) do
        side.panelWide = panelWide
        side.spacing = spacing
        side.slotsWide = slotsWide
        side.slotSize = slotSize
        side.slotTall = math.floor(slotSize * 1.4)
    end
end

function PANEL:GetTradeInventoryTall(tradeTall)
    local maxTall = math.max(tradeTall - Scale(400), Scale(100))
    local want = self.invUserTall or math.max((self.slotTall or 0) * 2.2, tradeTall * 0.5)

    return math.Clamp(want, Scale(100), maxTall)
end

function PANEL:RelayoutPage()
    if self.activePage == "Players" then
        self:RefreshPlayers()
        return
    end

    if self.activePage ~= "Trade" then return end

    if IsValid(self.grid) and IsValid(self.inventoryScroll) then
        self:LayoutTradeInventory()
    end

    if self.send and IsValid(self.send.grid) and self.receive and IsValid(self.receive.grid) then
        local slotsWide, slotSize = self.send.slotsWide, self.send.slotSize
        self:ComputeOfferGridMetrics(self.panelWide - Scale(55))
        if slotsWide ~= self.send.slotsWide or slotSize ~= self.send.slotSize then
            self:FillTradeSendItems()
            self:FillTradeReceiveItems()
        end
    end

    if IsValid(self.tradePanel) then
        self.tradePanel:InvalidateLayout()
    end
end

local timerGenerationID = 0
function PANEL:FillTradeInventory()
    self.grid:Clear()

    self:ComputeInventoryGridMetrics()

    self:ClearTimers()

    timerGenerationID = timerGenerationID + 1
    local currentGenerationID = timerGenerationID
    self.currentInventoryGeneration = currentGenerationID

    local sortedItems = {}
    for k, v in pairs(LocalPlayer():GetUnboxingInventory()) do
        local configItemTable, itemKey, isItem, isCase, isKey = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(k)

        if(not configItemTable) then continue end

        if(self.searchBar:GetText() != "" and not string.find(string.lower(configItemTable.Name), string.lower(self.searchBar:GetText()))) then
            continue
        end

        local rarityInfo, rarityKey = BRICKS_SERVER.Func.GetRarityInfo(configItemTable.Rarity or "")

        table.insert(sortedItems, {rarityKey, k, v})
    end

    table.SortByMember(sortedItems, 1, false)

    self.grid:SetTall((math.ceil(#sortedItems/self.slotsWide)*(self.slotTall+self.spacing))-self.spacing)

    local delay = 0
    for k, v in pairs(sortedItems) do
        local globalKey = v[2]
        local itemAmount = v[3]-((self.tradeSendItems or {})[globalKey] or 0)

        if(itemAmount <= 0) then continue end

        local configItemTable, itemKey, isItem, isCase, isKey = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(globalKey)

        if(not configItemTable) then continue end

        local timerName = "BRS_TradeInventory_" .. currentGenerationID .. "_" .. k
        table.insert(self.activeTimers, timerName)

        timer.Create(timerName, delay, 1, function()
            if not IsValid(self) or not IsValid(self.grid) then
                return
            end

            if not self.currentInventoryGeneration or self.currentInventoryGeneration ~= currentGenerationID then
                return
            end

            local slotBack = self.grid:Add("bricks_server_unboxingmenu_itemslot_x")
            if not IsValid(slotBack) then return end

            slotBack:SetSize(self.slotSize, self.slotTall)
            slotBack:FillPanel(globalKey, (itemAmount or 1), function()
                local queryMenu = TDLib("XeninUI.Query")
                queryMenu:SetSize(ScrW(), ScrH())
                queryMenu:SetBackgroundHeight(Scale(200))

                queryMenu:SetTitle("Offering items")
                queryMenu:SetText(string.format("How many %s(s) would you like to offer? (You have %s)", configItemTable.Name, v[3]))

                queryMenu:SetInput(1, "Amount", true)

                queryMenu:SetAccept("Offer", function(_, _, amount)
                    amount = amount and tonumber(amount) or 1

                    local amount = math.Clamp(((self.tradeSendItems or {})[globalKey] or 0)+amount, 0, v[3])

                    if not IsValid(self) or not isstring(self.partnerSteamID64) then return end

                    net.Start("BRS.Net.UnboxingActiveTradeAddItem")
                        net.WriteString(self.partnerSteamID64)
                        net.WriteBool(self.partnerIsSender)
                        net.WriteString(globalKey)
                        net.WriteUInt(amount, 16)
                    net.SendToServer()
                end)

                queryMenu:SetDecline("Cancel", function() end)

                queryMenu:MakePopup()
            end)
            slotBack.themeNum = 1
        end)

        delay = delay + 0.02
    end
end

function PANEL:FillTradeSendItems()
    self.send.grid:Clear()

    local sendGridWidth = (self.send.slotSize * self.send.slotsWide) + (self.send.spacing * (self.send.slotsWide - 1))
    self.send.grid:SetWide(sendGridWidth)
    if IsValid(self.send.grid:GetParent()) then self.send.grid:GetParent():InvalidateLayout(true) end

    local sortedItems = {}
    for k, v in pairs(self.tradeSendItems or {}) do
        local configItemTable, itemKey, isItem, isCase, isKey = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(k)

        local rarityInfo, rarityKey = BRICKS_SERVER.Func.GetRarityInfo(configItemTable.Rarity or "")

        table.insert(sortedItems, {rarityKey, k, v})
    end

    table.SortByMember(sortedItems, 1, false)

    self.send.grid:SetTall((math.ceil(#sortedItems / self.send.slotsWide) * (self.send.slotTall + self.send.spacing)) - self.send.spacing)

    for k, v in pairs(sortedItems) do
        local globalKey, itemAmount = v[2], v[3]
        local configItemTable, itemKey, isItem, isCase, isKey = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(globalKey)

        if not configItemTable then continue end

        local actions = {}

        if configItemTable.BoosterData then
            table.insert(actions, {"View Stats", function()
                self.send.grid.popout = TDLib("bricks_server_unboxingmenu_boosterview_popup_x", self)
                self.send.grid.popout:SetPos(0, 0)
                self.send.grid.popout:SetSize(self.panelWide, self.panelTall)
                local sendOverride = self.tradeSendItemInstanceData and self.tradeSendItemInstanceData[globalKey]
                if sendOverride then self.send.grid.popout.instanceDataOverride = sendOverride end
                self.send.grid.popout:FillPanel(configItemTable, false, true, globalKey)
                self.send.grid.popout:CreatePopout()
            end})
        end

        table.insert(actions, {"Remove Item", function()
            local queryMenu = TDLib("XeninUI.Query")
            queryMenu:SetSize(ScrW(), ScrH())
            queryMenu:SetBackgroundHeight(Scale(200))

            queryMenu:SetTitle("Removing items")
            queryMenu:SetText(string.format("How many %s(s) would you like to remove? (You offered %s)", configItemTable.Name, v[3]))

            queryMenu:SetInput(1, "Amount", true)

            queryMenu:SetAccept("Remove", function(_, _, amount)
                amount = amount and tonumber(amount) or 1

                local amount = math.Clamp(((self.tradeSendItems or {})[globalKey] or 0) - amount, 0, (LocalPlayer():GetUnboxingInventory()[globalKey] or 0))

                net.Start("BRS.Net.UnboxingActiveTradeAddItem")
                net.WriteString(self.partnerSteamID64)
                net.WriteBool(self.partnerIsSender)
                net.WriteString(globalKey)
                net.WriteUInt(amount, 16)
                net.SendToServer()
            end)

            queryMenu:SetDecline("Cancel", function() end)
            queryMenu:MakePopup()
        end})

        local slotBack = self.send.grid:Add("bricks_server_unboxingmenu_itemslot_x")
        slotBack:SetSize(self.send.slotSize, self.send.slotTall)
        local sendOverride = self.tradeSendItemInstanceData and self.tradeSendItemInstanceData[globalKey]
        if sendOverride then slotBack:SetInstanceDataOverride(sendOverride) end
        slotBack:FillPanel(globalKey, (itemAmount or 1), (not table.IsEmpty(actions) and actions or nil))
        slotBack.themeNum = 1
    end
end

function PANEL:FillTradeReceiveItems()
    self.receive.grid:Clear()

    local recvGridWidth = (self.receive.slotSize * self.receive.slotsWide) + (self.receive.spacing * (self.receive.slotsWide - 1))
    self.receive.grid:SetWide(recvGridWidth)
    if IsValid(self.receive.grid:GetParent()) then self.receive.grid:GetParent():InvalidateLayout(true) end

    local sortedItems = {}
    for k, v in pairs(self.tradeReceiveItems or {}) do
        local configItemTable, itemKey, isItem, isCase, isKey = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(k)

        local rarityInfo, rarityKey = BRICKS_SERVER.Func.GetRarityInfo(configItemTable.Rarity or "")

        table.insert(sortedItems, {rarityKey, k, v})
    end

    table.SortByMember(sortedItems, 1, false)

    self.receive.grid:SetTall((math.ceil(#sortedItems/self.receive.slotsWide)*(self.receive.slotTall+self.receive.spacing))-self.receive.spacing)

    for k, v in pairs(sortedItems) do
        local globalKey, itemAmount = v[2], v[3]
        local configItemTable, itemKey, isItem, isCase, isKey = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(globalKey)

        if(not configItemTable) then continue end

        local actions = {}

        if (configItemTable.BoosterData) then
            table.insert(actions, {"View Stats", function()
                self.receive.grid.popout = TDLib("bricks_server_unboxingmenu_boosterview_popup_x", self)
                self.receive.grid.popout:SetPos(0, 0)
                self.receive.grid.popout:SetSize(self.panelWide, self.panelTall)
                local receiveOverride = self.tradeReceiveItemInstanceData and self.tradeReceiveItemInstanceData[globalKey]
                if receiveOverride then self.receive.grid.popout.instanceDataOverride = receiveOverride end
                self.receive.grid.popout:FillPanel(configItemTable, false, true, globalKey)
                self.receive.grid.popout:CreatePopout()
            end})
        end
        local slotBack = self.receive.grid:Add("bricks_server_unboxingmenu_itemslot_x")
        slotBack:SetSize(self.receive.slotSize, self.receive.slotTall)
        local receiveOverride = self.tradeReceiveItemInstanceData and self.tradeReceiveItemInstanceData[globalKey]
        if receiveOverride then slotBack:SetInstanceDataOverride(receiveOverride) end
        slotBack:FillPanel(globalKey, (itemAmount or 1), (not table.IsEmpty(actions) and actions))
        slotBack.themeNum = 1
    end
end

function PANEL:FillTradeSendCurrencies()
    self.send.currencyPanel:Clear()

    local function displayName(text)
        if text == "DarkRP Money" then return "Money" end
        return text
    end

    local function buttonWide(text)
        surface.SetFont("BRS_X_Unboxing_14")
        local textX = surface.GetTextSize(displayName(text))
        return Scale(12) + Scale(14) + Scale(6) + textX + Scale(12)
    end

    local function addButton(text, icon, doClick)
        local button = TDLib("DButton", self.send.currencyPanel)
        button:Stick(LEFT)
        button:DockMargin(Scale(10), Scale(10), 0, Scale(10))
        button:SetText("")
        button:SetWide(buttonWide(text))
        button.text = text
        local textCol = Color(21, 21, 21)
        button.Paint = function(self2, w, h)
            draw.RoundedBox(6, 0, 0, w, h, XeninUI.Theme.Green)

            local displayText = displayName(self2.text)
            local pad = Scale(12)

            if(icon) then
                local iconSize = Scale(14)
                surface.SetDrawColor(textCol)
                surface.SetMaterial(icon)
                surface.DrawTexturedRect(pad, (h/2)-(iconSize/2), iconSize, iconSize)

                draw.SimpleText(displayText, "BRS_X_Unboxing_14", pad + iconSize + Scale(6), h/2-1, textCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            else
                draw.SimpleText(displayText, "BRS_X_Unboxing_14", w/2, h/2-1, textCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end
        button.PerformLayout = function(self2, w, h)
            self2:SetWide(buttonWide(self2.text))
        end
        button.DoClick = doClick

        return button
    end

    local plusMat = Material("bricks_server/add_currency.png")

    local currencies = BRICKS_SERVER.DEVCONFIG.Currencies
    local allowedCurrencies = { darkrp_money = true, scrap = true }

    for k,v in pairs(currencies) do
        if(not allowedCurrencies[k]) then continue end

        local name = v.Title
        local id = k

        if name == "DarkRP Money" then
            name = "Money"
        end

        local button = addButton(name, plusMat, function()

            local weHave = v.getFunction(LocalPlayer())
            local weOffered = (self.tradeSendCurrencies or {})[id] or 0

            local queryMenu = TDLib("XeninUI.Query")
            queryMenu:SetSize(ScrW(), ScrH())
            queryMenu:SetBackgroundHeight(Scale(200))

            queryMenu:SetTitle("Offering currency")

            local text = "How much would you like to offer?"

            if (weOffered > 0) then
                text = text .. string.format("\nYou can also remove up to %s from your offer.", v.formatFunction(weOffered))
            end

            queryMenu:SetText(text)

            queryMenu:SetInput(weOffered > 0 and 0 or 1, "Amount", true)

            queryMenu:SetAccept("Offer", function(_, _, amount)
                amount = amount and tonumber(amount) or 1

                local amount = math.Clamp(weOffered + amount, 0, weHave)

                if (amount == 0) then return end

                net.Start("BRS.Net.UnboxingActiveTradeAddCurrency")
                    net.WriteString(self.partnerSteamID64)
                    net.WriteBool(self.partnerIsSender)
                    net.WriteString(id)
                    net.WriteDouble(tonumber(amount))
                net.SendToServer()
            end)

            if (weOffered > 0) then
                queryMenu:SetDecline("Remove", function(_, _, amount)
                    amount = amount and tonumber(amount) or 1

                    local amount = math.Clamp(weOffered - amount, 0, weOffered)

                    if (amount == weOffered) then return end

                    net.Start("BRS.Net.UnboxingActiveTradeAddCurrency")
                        net.WriteString(self.partnerSteamID64)
                        net.WriteBool(self.partnerIsSender)
                        net.WriteString(id)
                        net.WriteDouble(tonumber(amount))
                    net.SendToServer()
                end)
            else
                queryMenu:SetDecline("Cancel", function() end)
            end

            queryMenu:MakePopup()
        end)

        button.Think = function(s)
            if ((self.tradeSendCurrencies or {})[id] or 0 > 0) then
                local formattedAmount = v.formatFunction((self.tradeSendCurrencies or {})[id] or 0)
                if string.len(formattedAmount) > 12 then
                    formattedAmount = string.sub(formattedAmount, 1, 10) .. ".."
                end
                s.text = formattedAmount
            else
                s.text = name
            end
        end
    end
end

function PANEL:FillTradeReceiveCurrencies()
    self.receive.currencyPanel:Clear()

    local function addPanel(text)
        surface.SetFont("BRS_X_Unboxing_14")
        local textX, textY = surface.GetTextSize(text)

        local button = TDLib("DPanel", self.receive.currencyPanel)
        button:Stick(LEFT)
        button:DockMargin(Scale(10), Scale(10), 0, Scale(10))
        button:SetWide(math.min(textX + Scale(15) + Scale(30), Scale(110)))
        local alpha = 0
        button.Paint = function(self2, w, h)
            draw.RoundedBox(8, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(3))

            local displayText = text
            if string.len(displayText) > 12 then
                displayText = string.sub(displayText, 1, 10) .. ".."
            end

            draw.SimpleText(displayText, "BRS_X_Unboxing_14", w/2, h/2-2, BRICKS_SERVER.Func.GetTheme(6, 75), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    for k, v in pairs(self.tradeReceiveCurrencies or {}) do
        local devConfigTable = BRICKS_SERVER.DEVCONFIG.Currencies[k]

        if(not devConfigTable) then continue end

        addPanel(BRICKS_SERVER.DEVCONFIG.Currencies[k].formatFunction(v or 0))
    end
end

function PANEL:Think()
    if self.inventoryLayoutDirty then
        self.inventoryLayoutDirty = nil
        self:LayoutTradeInventory()
    end

    if self.relayoutAt and SysTime() >= self.relayoutAt then
        self.relayoutAt = nil
        self:RelayoutPage()
    end

    if not self.playersDirty then return end
    if self.activePage ~= "Players" then return end
    if not self:IsVisible() then return end

    self:RefreshPlayers()
end

function PANEL:OpenTradeHistory()
    if IsValid(self.tradeHistoryPanel) then
        self.tradeHistoryPanel:Remove()
        return
    end
    local parent = self:GetParent()
    self.tradeHistoryPanel = vgui.Create("bricks_server_unboxingmenu_tradelogs_x", parent)
    self.tradeHistoryPanel:SetSize(self.panelWide - Scale(40), self:GetTall() - Scale(40))
    self.tradeHistoryPanel:SetPos(Scale(20), Scale(20))
    self.tradeHistoryPanel:FillPanel()
end

function PANEL:Paint(w, h)

end

vgui.Register("bricks_server_unboxingmenu_trading_x", PANEL, "DPanel")

