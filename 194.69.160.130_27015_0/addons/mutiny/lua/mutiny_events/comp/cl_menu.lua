-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/comp/cl_menu.lua
local PlyMeta = FindMetaTable("Player")
local PlySteamID64 = PlyMeta.SteamID64

local PANEL = {}

function PANEL:Init()
    self.CurrentTab = "overview"
    self.Tabs = {}
    self.TabPanels = {}

    self.MainContainer = self:Add("Panel")
    self.MainContainer:Dock(FILL)
    self.MainContainer:DockMargin(0, 0, 0, 0)

    self.LeftPanel = self.MainContainer:Add("Panel")
    self.LeftPanel:Dock(LEFT)
    self.LeftPanel:SetWide(220)
    self.LeftPanel.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBoxEx(0, 0, 0, w, h, Color(26, 26, 26), false, false, false, false)
    end

    self:CreateTabs()

    self.GameContent = self.MainContainer:Add("Panel")
    self.GameContent:Dock(FILL)
    self.GameContent:DockMargin(0, 0, 0, 0)

    self:SwitchTab("overview")

    net.Start("MutinyComp.GetStats")
    net.SendToServer()

    net.Start("MutinyComp.GetLeaderboard")
    net.SendToServer()

    hook.Add("MutinyComp.StatsUpdated", self, function(pnl)
        if IsValid(pnl.TabPanels.overview) then
            pnl.TabPanels.overview:Refresh()
        end
    end)

    hook.Add("MutinyComp.QueueUpdated", self, function(pnl)
        if IsValid(pnl.TabPanels.overview) then
            pnl.TabPanels.overview:Refresh()
        end
    end)

    hook.Add("MutinyComp.PartyUpdated", self, function(pnl)
        if IsValid(pnl.TabPanels.party) then
            pnl.TabPanels.party:Refresh()
        end
    end)

    hook.Add("MutinyComp.LeaderboardUpdated", self, function(pnl)
        if IsValid(pnl.TabPanels.leaderboard) then
            pnl.TabPanels.leaderboard:Refresh()
        end
    end)
end

function PANEL:CreateTabs()
    local spacer = self.LeftPanel:Add("Panel")
    spacer:Dock(TOP)
    spacer:SetTall(8)

    local compLabel = self.LeftPanel:Add("DLabel")
    compLabel:Dock(TOP)
    compLabel:DockMargin(16, 12, 16, 8)
    compLabel:SetTall(20)
    compLabel:SetText("COMPETITIVE")
    compLabel:SetFont("MutinyComp.TextSmall")
    compLabel:SetTextColor(Color(100, 100, 100))

    self:CreateTab("overview", "Overview", "9CeYPR4", Color(59, 130, 246))
    self:CreateTab("party", "Party", "gTzXWGa", Color(239, 68, 68))

    local divider1 = self.LeftPanel:Add("Panel")
    divider1:Dock(TOP)
    divider1:DockMargin(0, 12, 0, 0)
    divider1:SetTall(1)
    divider1.Paint = function(pnl, w, h)
        surface.SetDrawColor(50, 50, 50)
        surface.DrawRect(10, 0, w - 20, 1)
    end

    local statsLabel = self.LeftPanel:Add("DLabel")
    statsLabel:Dock(TOP)
    statsLabel:DockMargin(16, 12, 16, 8)
    statsLabel:SetTall(20)
    statsLabel:SetText("STATS")
    statsLabel:SetFont("MutinyComp.TextSmall")
    statsLabel:SetTextColor(Color(100, 100, 100))

    self:CreateTab("leaderboard", "Leaderboard", "rFFulJK", Color(255, 215, 0))
    self:CreateTab("history", "History", "rKPSnOg", Color(46, 204, 113))
end

function PANEL:CreateTab(id, name, icon, color)
    local tab = self.LeftPanel:Add("DButton")
    tab:Dock(TOP)
    tab:DockMargin(8, 4, 8, 0)
    tab:SetTall(45)
    tab:SetText("")
    tab.ID = id
    tab.TabName = name
    tab.TabColor = color
    tab.HoverAmount = 0

    if icon then
        XeninUI:DownloadIcon(tab, icon)
    end

    tab.Paint = function(pnl, w, h)
        local isActive = self.CurrentTab == pnl.ID
        local tabColor = pnl.TabColor
        local bgColor = isActive and ColorAlpha(tabColor, 40) or Color(40, 40, 40, pnl.HoverAmount * 255)

        XeninUI:DrawRoundedBox(6, 0, 0, w, h, bgColor)

        if isActive then
            XeninUI:DrawRoundedBoxEx(6, 0, 0, 4, h, tabColor, true, false, true, false)
        end

        local iconX = 14
        local iconSize = 24

        if pnl.Icon then
            local iconColor = isActive and tabColor or Color(180, 180, 180)
            XeninUI:DrawIcon(iconX, h/2 - iconSize/2, iconSize, iconSize, pnl, iconColor)
        end

        local textColor = isActive and tabColor or Color(200, 200, 200)
        draw.SimpleText(pnl.TabName, "MutinyComp.Tab", iconX + iconSize + 12, h/2, textColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    tab.Think = function(pnl)
        if pnl:IsHovered() or self.CurrentTab == id then
            pnl.HoverAmount = math.min(1, pnl.HoverAmount + FrameTime() * 8)
        else
            pnl.HoverAmount = math.max(0, pnl.HoverAmount - FrameTime() * 8)
        end
    end

    tab.OnCursorEntered = function()
        surface.PlaySound("UI/buttonrollover.wav")
    end

    tab.DoClick = function()
        surface.PlaySound("UI/buttonclick.wav")
        self:SwitchTab(id)
    end

    self.Tabs[id] = tab
end

function PANEL:SwitchTab(id)
    if self.CurrentTab == id and IsValid(self.TabPanels[id]) then return end

    self.CurrentTab = id

    for tabId, panel in pairs(self.TabPanels) do
        if IsValid(panel) then
            panel:SetVisible(false)
        end
    end

    if not IsValid(self.TabPanels[id]) then
        local panelClasses = {
            overview = "MutinyComp.Tab.Overview",
            party = "MutinyComp.Tab.Party",
            leaderboard = "MutinyComp.Tab.Leaderboard",
            history = "MutinyComp.Tab.History"
        }

        local panelClass = panelClasses[id]
        if panelClass then
            local panel = self.GameContent:Add(panelClass)
            panel:Dock(FILL)
            self.TabPanels[id] = panel
        end
    end

    if IsValid(self.TabPanels[id]) then
        self.TabPanels[id]:SetVisible(true)
        if self.TabPanels[id].Refresh then
            self.TabPanels[id]:Refresh()
        end
    end
end

function PANEL:OnRemove()
    hook.Remove("MutinyComp.StatsUpdated", self)
    hook.Remove("MutinyComp.QueueUpdated", self)
    hook.Remove("MutinyComp.PartyUpdated", self)
    hook.Remove("MutinyComp.LeaderboardUpdated", self)
end

vgui.Register("MutinyComp.Menu", PANEL, "XeninUI.Frame")

local OVERVIEW = {}

function OVERVIEW:Init()
    self.Scroll = self:Add("XeninUI.ScrollPanel")
    self.Scroll:Dock(FILL)
    self.Scroll:DockMargin(15, 15, 15, 15)

    self:BuildContent()
end

function OVERVIEW:BuildContent()
    self.Scroll:Clear()

    local statsCard = self.Scroll:Add("Panel")
    statsCard:SetTall(200)
    statsCard:Dock(TOP)
    statsCard:DockMargin(0, 0, 0, 15)
    statsCard.Paint = function(pnl, w, h)
        draw.RoundedBox(8, 0, 0, w, h, MutinyComp.Colors.backgroundLight)
    end

    local statsHeader = statsCard:Add("Panel")
    statsHeader:Dock(TOP)
    statsHeader:SetTall(40)
    statsHeader.Paint = function(pnl, w, h)
        draw.RoundedBoxEx(8, 0, 0, w, h, MutinyComp.Colors.navbar, true, true, false, false)
        draw.SimpleText("YOUR STATS", "MutinyComp.Text", w/2, h/2, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local rankPanel = statsCard:Add("Panel")
    rankPanel:Dock(TOP)
    rankPanel:SetTall(40)
    rankPanel:DockMargin(15, 10, 15, 0)
    rankPanel.Paint = function(pnl, w, h)
        local stats = MutinyComp.Stats or {}
        local placementWins = stats.placementWins or 0
        local isPlacement = stats.isPlacement or MutinyComp.IsPlacement(placementWins)
        local rankName = stats.rank or "Unranked"
        local _, rankColor = MutinyComp.GetRankFromElo(stats.elo or 1500, placementWins)

        draw.RoundedBox(6, 0, 0, w, h, ColorAlpha(rankColor, 30))

        if isPlacement then
            local prog = stats.placementProgress or placementWins
            local req = stats.placementRequired or MutinyComp.Config.Rating.PlacementWinsRequired
            draw.SimpleText("PLACEMENT: " .. prog .. "/" .. req .. " WINS", "MutinyComp.Header", w/2, h/2, rankColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        else
            draw.SimpleText(rankName:upper(), "MutinyComp.Header", w/2, h/2, rankColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    local statsRow = statsCard:Add("Panel")
    statsRow:Dock(TOP)
    statsRow:SetTall(60)
    statsRow:DockMargin(15, 10, 15, 0)

    local statBoxGap = 10
    local function CreateStatBox(parent, label, getValue, bgColor)
        local box = parent:Add("Panel")
        box:Dock(LEFT)
        box:DockMargin(0, 0, statBoxGap, 0)
        box.Paint = function(pnl, w, h)
            draw.RoundedBox(6, 0, 0, w, h, bgColor)
            draw.SimpleText(label, "MutinyComp.TextSmall", w/2, 15, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(tostring(getValue()), "MutinyComp.Header", w/2, 40, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        return box
    end

    local function getRatingDisplay()
        local stats = MutinyComp.Stats or {}
        if stats.displayRating then return stats.displayRating end
        if stats.isPlacement or MutinyComp.IsPlacement(stats.placementWins or 0) then
            return "????"
        end
        return tostring(math.floor(stats.elo or stats.rating or 1500))
    end

    self.EloBox = CreateStatBox(statsRow, "RATING", getRatingDisplay, MutinyComp.Colors.primary)
    self.WinsBox = CreateStatBox(statsRow, "WINS", function() return (MutinyComp.Stats or {}).wins or 0 end, MutinyComp.Colors.success)
    self.LossesBox = CreateStatBox(statsRow, "LOSSES", function() return (MutinyComp.Stats or {}).losses or 0 end, MutinyComp.Colors.error)
    self.LossesBox:DockMargin(0, 0, 0, 0)

    statsRow.PerformLayout = function(pnl, w, h)
        local boxCount = 3
        local totalGap = statBoxGap * (boxCount - 1)
        local boxWidth = math.floor((w - totalGap) / boxCount)
        if IsValid(self.EloBox) then self.EloBox:SetWide(boxWidth) end
        if IsValid(self.WinsBox) then self.WinsBox:SetWide(boxWidth) end
        if IsValid(self.LossesBox) then self.LossesBox:SetWide(w - (boxWidth * 2) - totalGap) end
    end

    local winRatePanel = statsCard:Add("Panel")
    winRatePanel:Dock(TOP)
    winRatePanel:SetTall(20)
    winRatePanel:DockMargin(15, 10, 15, 10)
    winRatePanel.Paint = function(pnl, w, h)
        local stats = MutinyComp.Stats or {}
        local totalGames = (stats.wins or 0) + (stats.losses or 0)
        draw.RoundedBox(4, 0, 0, w, h, MutinyComp.Colors.background)
        if totalGames > 0 then
            local winRate = (stats.wins or 0) / totalGames
            draw.RoundedBox(4, 0, 0, w * winRate, h, MutinyComp.Colors.success)
            local pct = math.floor(winRate * 100)
            draw.SimpleText(pct .. "% Win Rate", "MutinyComp.TextSmall", w/2, h/2, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        else
            draw.SimpleText("No matches played", "MutinyComp.TextSmall", w/2, h/2, MutinyComp.Colors.textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    local queueCard = self.Scroll:Add("Panel")
    queueCard:SetTall(155)
    queueCard:Dock(TOP)
    queueCard:DockMargin(0, 0, 0, 15)
    queueCard.Paint = function(pnl, w, h)
        draw.RoundedBox(8, 0, 0, w, h, MutinyComp.Colors.backgroundLight)
    end
    queueCard.Think = function(pnl)
        local queueInfo = MutinyComp.QueueInfo or {}
        local targetHeight = queueInfo.matchActive and 195 or 155
        if pnl:GetTall() ~= targetHeight then
            pnl:SetTall(targetHeight)
        end
    end

    local queueHeader = queueCard:Add("Panel")
    queueHeader:Dock(TOP)
    queueHeader:SetTall(40)
    queueHeader.Paint = function(pnl, w, h)
        draw.RoundedBoxEx(8, 0, 0, w, h, MutinyComp.Colors.navbar, true, true, false, false)
        draw.SimpleText("QUEUE STATUS", "MutinyComp.Text", w/2, h/2, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local gameFormatPanel = queueCard:Add("Panel")
    gameFormatPanel:Dock(TOP)
    gameFormatPanel:SetTall(35)
    gameFormatPanel:DockMargin(15, 10, 15, 0)
    gameFormatPanel.Paint = function(pnl, w, h)
        local queueInfo = MutinyComp.QueueInfo or {}
        local gameFormat = queueInfo.gameFormat or "Waiting for players"
        local canStart = queueInfo.canStart or false

        local bgColor = canStart and ColorAlpha(MutinyComp.Colors.success, 40) or ColorAlpha(MutinyComp.Colors.warning, 30)
        local textColor = canStart and MutinyComp.Colors.success or MutinyComp.Colors.warning

        draw.RoundedBox(6, 0, 0, w, h, bgColor)
        draw.SimpleText(gameFormat:upper(), "MutinyComp.Header", w/2, h/2, textColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local queueProgress = queueCard:Add("Panel")
    queueProgress:Dock(TOP)
    queueProgress:SetTall(30)
    queueProgress:DockMargin(15, 8, 15, 0)
    queueProgress.Paint = function(pnl, w, h)
        local queueInfo = MutinyComp.QueueInfo or {}
        local queueSize = queueInfo.queueSize or 0
        local maxPlayers = MutinyComp.Config.MaxPlayers or 10

        local progress = math.min(1, queueSize / maxPlayers)
        draw.RoundedBox(6, 0, 0, w, h, MutinyComp.Colors.background)
        if progress > 0 then
            local barColor = queueInfo.canStart and MutinyComp.Colors.success or MutinyComp.Colors.primary
            draw.RoundedBox(6, 0, 0, w * progress, h, barColor)
        end
        draw.SimpleText(queueSize .. " / " .. maxPlayers .. " Players in Queue", "MutinyComp.Text", w/2, h/2, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local matchActivePanel = queueCard:Add("Panel")
    matchActivePanel:Dock(TOP)
    matchActivePanel:SetTall(30)
    matchActivePanel:DockMargin(15, 8, 15, 0)
    matchActivePanel.Paint = function(pnl, w, h)
        local queueInfo = MutinyComp.QueueInfo or {}
        if queueInfo.matchActive then
            draw.RoundedBox(6, 0, 0, w, h, ColorAlpha(MutinyComp.Colors.warning, 40))
            local pulse = math.sin(CurTime() * 2) * 0.15 + 0.85
            draw.SimpleText("A game is currently in progress - You will be entered into the next match", "MutinyComp.TextSmall", w/2, h/2, ColorAlpha(MutinyComp.Colors.warning, 255 * pulse), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
    matchActivePanel.Think = function(pnl)
        local queueInfo = MutinyComp.QueueInfo or {}
        local shouldShow = queueInfo.matchActive or false
        if pnl:IsVisible() ~= shouldShow then
            pnl:SetVisible(shouldShow)
            pnl:SetTall(shouldShow and 30 or 0)
            pnl:DockMargin(15, shouldShow and 8 or 0, 15, 0)
        end
    end

    local statusPanel = queueCard:Add("Panel")
    statusPanel:Dock(TOP)
    statusPanel:SetTall(25)
    statusPanel:DockMargin(15, 8, 15, 10)
    statusPanel.Paint = function(pnl, w, h)
        if MutinyComp.MatchFoundTime and CurTime() - MutinyComp.MatchFoundTime < 5 then
            local pulse = math.sin(CurTime() * 6) * 0.3 + 0.7
            draw.SimpleText("MATCH FOUND! Starting...", "MutinyComp.TextSmall", w/2, h/2, ColorAlpha(MutinyComp.Colors.success, 255 * pulse), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            return
        end

        if MutinyComp.QueueStartTime and MutinyComp.QueueTimeLeft and MutinyComp.QueueTimeLeft > 0 then
            local elapsed = CurTime() - MutinyComp.QueueStartTime
            local remaining = math.max(0, MutinyComp.QueueTimeLeft - elapsed)
            if remaining > 0 then
                local pulse = math.sin(CurTime() * 4) * 0.2 + 0.8
                draw.SimpleText("Starting in " .. math.ceil(remaining) .. "s...", "MutinyComp.TextSmall", w/2, h/2, ColorAlpha(MutinyComp.Colors.success, 255 * pulse), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                return
            end
        end

        local queueInfo = MutinyComp.QueueInfo or {}
        local statusMessage = queueInfo.statusMessage or "Join the queue to find a match"
        local isOdd = queueInfo.isOdd or false

        local textColor = isOdd and MutinyComp.Colors.warning or MutinyComp.Colors.textMuted
        draw.SimpleText(statusMessage, "MutinyComp.TextSmall", w/2, h/2, textColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local queueBtn = self.Scroll:Add("XeninUI.ButtonV2")
    queueBtn:SetTall(55)
    queueBtn:Dock(TOP)
    queueBtn:DockMargin(0, 0, 0, 15)
    queueBtn:SetRoundness(8)
    queueBtn.Font = "MutinyComp.Header"

    local function UpdateQueueButton()
        if not MutinyComp.IsCompetitiveMode() then
            queueBtn:SetText("COMPETITIVE MODE DISABLED")
            queueBtn:SetSolidColor(Color(60, 60, 60))
            queueBtn:SetHoverColor(Color(80, 80, 80))
        elseif MutinyComp.InQueue then
            queueBtn:SetText("LEAVE QUEUE")
            queueBtn:SetSolidColor(MutinyComp.Colors.error)
            queueBtn:SetHoverColor(Color(200, 50, 50))
        else
            queueBtn:SetText("FIND MATCH")
            queueBtn:SetSolidColor(MutinyComp.Colors.success)
            queueBtn:SetHoverColor(Color(50, 200, 50))
        end
    end

    UpdateQueueButton()
    self.UpdateQueueButton = UpdateQueueButton

    queueBtn.DoClick = function()
        if not MutinyComp.IsCompetitiveMode() then
            surface.PlaySound("buttons/button10.wav")
            return
        end

        if MutinyComp.InQueue then
            net.Start("MutinyComp.LeaveQueue")
            net.SendToServer()
        else
            local asParty = MutinyComp.Party and MutinyComp.Party.id
            net.Start("MutinyComp.JoinQueue")
            net.WriteBool(asParty and true or false)
            net.SendToServer()
        end

        timer.Simple(0.1, UpdateQueueButton)
    end

    local queuePlayersCard = self.Scroll:Add("Panel")
    queuePlayersCard:Dock(TOP)
    queuePlayersCard:DockMargin(0, 0, 0, 15)
    queuePlayersCard.Paint = function(pnl, w, h)
        draw.RoundedBox(8, 0, 0, w, h, MutinyComp.Colors.backgroundLight)
    end

    local queuePlayersHeader = queuePlayersCard:Add("Panel")
    queuePlayersHeader:Dock(TOP)
    queuePlayersHeader:SetTall(40)
    queuePlayersHeader.Paint = function(pnl, w, h)
        draw.RoundedBoxEx(8, 0, 0, w, h, MutinyComp.Colors.navbar, true, true, false, false)
        local queueInfo = MutinyComp.QueueInfo or {}
        local count = queueInfo.queueSize or 0
        draw.SimpleText("PLAYERS IN QUEUE (" .. count .. ")", "MutinyComp.Text", w/2, h/2, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    self.QueuePlayersScroll = queuePlayersCard:Add("XeninUI.ScrollPanel")
    self.QueuePlayersScroll:Dock(FILL)
    self.QueuePlayersScroll:DockMargin(10, 10, 10, 10)

    self.QueuePlayersCard = queuePlayersCard

    local function UpdateQueuePlayersList()
        if not IsValid(self.QueuePlayersScroll) then return end
        self.QueuePlayersScroll:Clear()

        local queueInfo = MutinyComp.QueueInfo or {}
        local inQueue = queueInfo.inQueue or {}

        local cardHeight = 50
        if #inQueue > 0 then
            cardHeight = 50 + math.min(#inQueue, 5) * 50
        end
        if IsValid(self.QueuePlayersCard) then
            self.QueuePlayersCard:SetTall(cardHeight)
        end

        if #inQueue == 0 then
            local noPlayers = self.QueuePlayersScroll:Add("Panel")
            noPlayers:SetTall(40)
            noPlayers:Dock(TOP)
            noPlayers.Paint = function(pnl, w, h)
                draw.SimpleText("No players in queue", "MutinyComp.TextSmall", w/2, h/2, MutinyComp.Colors.textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
            return
        end

        for _, plyData in ipairs(inQueue) do
            local playerPanel = self.QueuePlayersScroll:Add("Panel")
            playerPanel:SetTall(44)
            playerPanel:Dock(TOP)
            playerPanel:DockMargin(0, 0, 0, 6)

            local isLocal = plyData.steamid == PlySteamID64(LocalPlayer())
            local bgColor = isLocal and ColorAlpha(MutinyComp.Colors.primary, 40) or MutinyComp.Colors.background

            playerPanel.Paint = function(pnl, w, h)
                draw.RoundedBox(6, 0, 0, w, h, bgColor)

                local nameColor = isLocal and MutinyComp.Colors.accent or MutinyComp.Colors.text
                draw.SimpleText(plyData.name or "Unknown", "MutinyComp.Text", 12, h/2, nameColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

                local ratingText, ratingColor
                if plyData.isPlacement then
                    ratingText = "RATING: ????"
                    ratingColor = MutinyComp.Colors.textMuted
                else
                    local rating = math.floor(plyData.rating or plyData.elo or 1500)
                    ratingText = "RATING: " .. rating
                    local _, rankColor = MutinyComp.GetRankFromElo(rating, plyData.placementWins or MutinyComp.Config.Rating.PlacementWinsRequired)
                    ratingColor = rankColor
                end
                draw.SimpleText(ratingText, "MutinyComp.TextSmall", w - 12, h/2, ratingColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            end
        end
    end

    self.UpdateQueuePlayersList = UpdateQueuePlayersList
    UpdateQueuePlayersList()
end

function OVERVIEW:Refresh()
    if self.UpdateQueueButton then
        self.UpdateQueueButton()
    end
    if self.UpdateQueuePlayersList then
        self.UpdateQueuePlayersList()
    end
end

vgui.Register("MutinyComp.Tab.Overview", OVERVIEW, "XeninUI.Panel")

local PARTY = {}

function PARTY:Init()
    self:BuildContent()
end

function PARTY:BuildContent()
    self:Clear()

    local controlsPanel = self:Add("Panel")
    controlsPanel:Dock(TOP)
    controlsPanel:SetTall(50)
    controlsPanel:DockMargin(15, 15, 15, 15)

    local btnGap = 10
    local createBtn = controlsPanel:Add("XeninUI.ButtonV2")
    createBtn:Dock(LEFT)
    createBtn:SetWide(130)
    createBtn:SetText("CREATE")
    createBtn:SetRoundness(6)
    createBtn:SetSolidColor(MutinyComp.Colors.success)
    createBtn.Font = "MutinyComp.Text"
    createBtn.DoClick = function()
        net.Start("MutinyComp.CreateParty")
        net.SendToServer()
    end

    local leaveBtn = controlsPanel:Add("XeninUI.ButtonV2")
    leaveBtn:Dock(LEFT)
    leaveBtn:DockMargin(btnGap, 0, 0, 0)
    leaveBtn:SetWide(130)
    leaveBtn:SetText("LEAVE")
    leaveBtn:SetRoundness(6)
    leaveBtn:SetSolidColor(MutinyComp.Colors.warning)
    leaveBtn.Font = "MutinyComp.Text"
    leaveBtn.DoClick = function()
        net.Start("MutinyComp.LeaveParty")
        net.SendToServer()
    end

    local disbandBtn = controlsPanel:Add("XeninUI.ButtonV2")
    disbandBtn:Dock(LEFT)
    disbandBtn:DockMargin(btnGap, 0, 0, 0)
    disbandBtn:SetWide(130)
    disbandBtn:SetText("DISBAND")
    disbandBtn:SetRoundness(6)
    disbandBtn:SetSolidColor(MutinyComp.Colors.error)
    disbandBtn.Font = "MutinyComp.Text"
    disbandBtn.DoClick = function()
        net.Start("MutinyComp.DisbandParty")
        net.SendToServer()
    end

    local columns = self:Add("Panel")
    columns:Dock(FILL)
    columns:DockMargin(15, 0, 15, 15)

    local leftCol = columns:Add("Panel")
    leftCol:Dock(LEFT)
    leftCol:SetWide(320)
    leftCol.Paint = function(pnl, w, h)
        draw.RoundedBox(8, 0, 0, w, h, MutinyComp.Colors.backgroundLight)
    end

    local leftHeader = leftCol:Add("Panel")
    leftHeader:Dock(TOP)
    leftHeader:SetTall(40)
    leftHeader.Paint = function(pnl, w, h)
        draw.RoundedBoxEx(8, 0, 0, w, h, MutinyComp.Colors.navbar, true, true, false, false)
        draw.SimpleText("PARTY MEMBERS", "MutinyComp.Text", w/2, h/2, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    self.MemberScroll = leftCol:Add("XeninUI.ScrollPanel")
    self.MemberScroll:Dock(FILL)
    self.MemberScroll:DockMargin(10, 10, 10, 10)

    local spacer = columns:Add("Panel")
    spacer:Dock(LEFT)
    spacer:SetWide(15)

    local rightCol = columns:Add("Panel")
    rightCol:Dock(FILL)
    rightCol.Paint = function(pnl, w, h)
        draw.RoundedBox(8, 0, 0, w, h, MutinyComp.Colors.backgroundLight)
    end

    local rightHeader = rightCol:Add("Panel")
    rightHeader:Dock(TOP)
    rightHeader:SetTall(40)
    rightHeader.Paint = function(pnl, w, h)
        draw.RoundedBoxEx(8, 0, 0, w, h, MutinyComp.Colors.navbar, true, true, false, false)
        draw.SimpleText("INVITE PLAYERS", "MutinyComp.Text", w/2, h/2, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    self.SearchEntry = rightCol:Add("XeninUI.TextEntry")
    self.SearchEntry:Dock(TOP)
    self.SearchEntry:DockMargin(10, 10, 10, 10)
    self.SearchEntry:SetTall(35)
    self.SearchEntry:SetPlaceholder("Search players...")
    self.SearchEntry.OnValueChange = function()
        timer.Simple(0, function()
            if IsValid(self) then
                self:UpdatePlayerList()
            end
        end)
    end

    self.PlayerScroll = rightCol:Add("XeninUI.ScrollPanel")
    self.PlayerScroll:Dock(FILL)
    self.PlayerScroll:DockMargin(10, 0, 10, 10)

    self:Refresh()
end

function PARTY:Refresh()
    self:UpdateMemberList()
    self:UpdatePlayerList()
end

function PARTY:UpdateMemberList()
    if not IsValid(self.MemberScroll) then return end
    self.MemberScroll:Clear()

    local party = MutinyComp.Party
    if party and party.members then
        for _, member in ipairs(party.members) do
            local memberPanel = self.MemberScroll:Add("Panel")
            memberPanel:SetTall(44)
            memberPanel:Dock(TOP)
            memberPanel:DockMargin(0, 0, 0, 6)

            local bgColor = member.isLeader and ColorAlpha(MutinyComp.Colors.warning, 40) or MutinyComp.Colors.background

            memberPanel.Paint = function(pnl, w, h)
                draw.RoundedBox(6, 0, 0, w, h, bgColor)
                local nameColor = member.isLeader and MutinyComp.Colors.warning or MutinyComp.Colors.text
                draw.SimpleText(member.name, "MutinyComp.Text", 12, h/2, nameColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

                local rightText, rightColor
                if member.isLeader then
                    rightText = "LEADER"
                    rightColor = MutinyComp.Colors.warning
                elseif member.isPlacement or MutinyComp.IsPlacement(member.placementWins or 0) then
                    rightText = "RATING: ????"
                    rightColor = MutinyComp.Colors.textMuted
                else
                    rightText = "RATING: " .. math.floor(member.rating or member.elo or 1500)
                    rightColor = MutinyComp.Colors.textMuted
                end
                draw.SimpleText(rightText, "MutinyComp.TextSmall", w - 12, h/2, rightColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            end
        end
    else
        local noParty = self.MemberScroll:Add("Panel")
        noParty:SetTall(80)
        noParty:Dock(TOP)
        noParty:DockMargin(0, 20, 0, 0)
        noParty.Paint = function(pnl, w, h)
            draw.SimpleText("No party", "MutinyComp.Text", w/2, h/2 - 12, MutinyComp.Colors.textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText("Click CREATE to start", "MutinyComp.TextSmall", w/2, h/2 + 12, MutinyComp.Colors.textDark, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
end

function PARTY:UpdatePlayerList()
    if not IsValid(self.PlayerScroll) then return end
    self.PlayerScroll:Clear()

    local party = MutinyComp.Party
    local isLeader = party and party.leader == PlySteamID64(LocalPlayer())
    local searchText = IsValid(self.SearchEntry) and self.SearchEntry:GetText():lower() or ""

    local partyMembers = {}
    if party and party.members then
        for _, member in ipairs(party.members) do
            partyMembers[member.steamid] = true
        end
    end

    if not party or not isLeader then
        local msg = self.PlayerScroll:Add("Panel")
        msg:SetTall(80)
        msg:Dock(TOP)
        msg:DockMargin(0, 20, 0, 0)
        msg.Paint = function(pnl, w, h)
            local text = not party and "Create a party first" or "Only leader can invite"
            draw.SimpleText(text, "MutinyComp.Text", w/2, h/2, MutinyComp.Colors.textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        return
    end

    for _, ply in ipairs(player.GetAll()) do
        if ply == LocalPlayer() then continue end
        if partyMembers[ply:SteamID64()] then continue end

        local name = ply:Nick()
        if searchText ~= "" and not string.find(name:lower(), searchText, 1, true) then continue end

        local btn = self.PlayerScroll:Add("XeninUI.ButtonV2")
        btn:SetTall(42)
        btn:Dock(TOP)
        btn:DockMargin(0, 0, 0, 6)
        btn:SetText("")
        btn:SetRoundness(6)
        btn:SetSolidColor(MutinyComp.Colors.primary)
        btn:SetHoverColor(MutinyComp.Colors.accent)

        btn.Paint = function(pnl, w, h)
            draw.RoundedBox(6, 0, 0, w, h, pnl:IsHovered() and MutinyComp.Colors.accent or MutinyComp.Colors.primary)
            draw.SimpleText(name, "MutinyComp.Text", 12, h/2, MutinyComp.Colors.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText("Click to invite", "MutinyComp.TextSmall", w - 12, h/2, MutinyComp.Colors.textMuted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end

        btn.DoClick = function()
            net.Start("MutinyComp.InviteToParty")
            net.WriteEntity(ply)
            net.SendToServer()
            surface.PlaySound("buttons/button9.wav")
        end
    end
end

vgui.Register("MutinyComp.Tab.Party", PARTY, "XeninUI.Panel")

local LEADERBOARD = {}

function LEADERBOARD:Init()
    self:BuildContent()
end

function LEADERBOARD:BuildContent()
    self:Clear()

    local header = self:Add("Panel")
    header:SetTall(45)
    header:Dock(TOP)
    header:DockMargin(15, 15, 15, 10)

    header.Paint = function(pnl, w, h)
        draw.RoundedBox(8, 0, 0, w, h, MutinyComp.Colors.navbar)
        draw.SimpleText("#", "MutinyComp.Text", 35, h/2, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("Player", "MutinyComp.Text", 90, h/2, MutinyComp.Colors.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("Rank", "MutinyComp.Text", w * 0.48, h/2, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("ELO", "MutinyComp.Text", w * 0.68, h/2, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("W/L", "MutinyComp.Text", w * 0.88, h/2, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    self.Scroll = self:Add("XeninUI.ScrollPanel")
    self.Scroll:Dock(FILL)
    self.Scroll:DockMargin(15, 0, 15, 15)

    self:Refresh()
end

function LEADERBOARD:Refresh()
    if not IsValid(self.Scroll) then return end
    self.Scroll:Clear()

    local leaderboard = MutinyComp.Leaderboard

    if not leaderboard or #leaderboard == 0 then
        local noData = self.Scroll:Add("Panel")
        noData:SetTall(80)
        noData:Dock(TOP)
        noData:DockMargin(0, 30, 0, 0)
        noData.Paint = function(pnl, w, h)
            draw.RoundedBox(8, 0, 0, w, h, MutinyComp.Colors.backgroundLight)
            draw.SimpleText("No ranked players yet", "MutinyComp.Text", w/2, h/2 - 10, MutinyComp.Colors.textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText("Win 10 placement matches to rank", "MutinyComp.TextSmall", w/2, h/2 + 14, MutinyComp.Colors.textDark, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        return
    end

    for pos, entry in ipairs(leaderboard) do
        local entryPanel = self.Scroll:Add("Panel")
        entryPanel:SetTall(44)
        entryPanel:Dock(TOP)
        entryPanel:DockMargin(0, 0, 0, 6)

        local isLocal = entry.steamid == PlySteamID64(LocalPlayer())
        local bgColor = MutinyComp.Colors.backgroundLight

        if pos == 1 then
            bgColor = Color(255, 215, 0, 30)
        elseif pos == 2 then
            bgColor = Color(192, 192, 192, 30)
        elseif pos == 3 then
            bgColor = Color(205, 127, 50, 30)
        elseif isLocal then
            bgColor = ColorAlpha(MutinyComp.Colors.primary, 40)
        end

        local placementWins = entry.placementWins or MutinyComp.Config.Rating.PlacementWinsRequired
        local _, rankColor = MutinyComp.GetRankFromElo(entry.rating or entry.elo or 1500, placementWins)

        entryPanel.Paint = function(pnl, w, h)
            draw.RoundedBox(6, 0, 0, w, h, bgColor)
            draw.SimpleText(tostring(pos), "MutinyComp.Text", 35, h/2, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            local nameColor = isLocal and MutinyComp.Colors.accent or MutinyComp.Colors.text
            draw.SimpleText(entry.name or "Unknown", "MutinyComp.Text", 90, h/2, nameColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

            draw.SimpleText(entry.rank or "Unranked", "MutinyComp.Text", w * 0.48, h/2, rankColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(tostring(math.floor(entry.rating or entry.elo or 1500)), "MutinyComp.Text", w * 0.68, h/2, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText((entry.wins or 0) .. "/" .. (entry.losses or 0), "MutinyComp.Text", w * 0.88, h/2, MutinyComp.Colors.textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
end

vgui.Register("MutinyComp.Tab.Leaderboard", LEADERBOARD, "XeninUI.Panel")

local HISTORY = {}

function HISTORY:Init()
    self:BuildContent()

    net.Start("MutinyComp.GetMatchHistory")
    net.SendToServer()

    hook.Add("MutinyComp.MatchHistoryUpdated", self, function(pnl)
        if IsValid(pnl) then
            pnl:Refresh()
        end
    end)
end

function HISTORY:BuildContent()
    self:Clear()

    local header = self:Add("Panel")
    header:SetTall(45)
    header:Dock(TOP)
    header:DockMargin(15, 15, 15, 10)

    header.Paint = function(pnl, w, h)
        draw.RoundedBox(8, 0, 0, w, h, MutinyComp.Colors.navbar)
        draw.SimpleText("Date", "MutinyComp.Text", 70, h/2, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("Result", "MutinyComp.Text", w * 0.28, h/2, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("Score", "MutinyComp.Text", w * 0.48, h/2, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("ELO", "MutinyComp.Text", w * 0.68, h/2, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("Arena", "MutinyComp.Text", w * 0.88, h/2, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    self.Scroll = self:Add("XeninUI.ScrollPanel")
    self.Scroll:Dock(FILL)
    self.Scroll:DockMargin(15, 0, 15, 15)

    self:Refresh()
end

function HISTORY:Refresh()
    if not IsValid(self.Scroll) then return end
    self.Scroll:Clear()

    local history = MutinyComp.MatchHistory

    if not history or #history == 0 then
        local noData = self.Scroll:Add("Panel")
        noData:SetTall(80)
        noData:Dock(TOP)
        noData:DockMargin(0, 30, 0, 0)
        noData.Paint = function(pnl, w, h)
            draw.RoundedBox(8, 0, 0, w, h, MutinyComp.Colors.backgroundLight)
            draw.SimpleText("No match history", "MutinyComp.Text", w/2, h/2 - 10, MutinyComp.Colors.textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText("Play matches to see history here", "MutinyComp.TextSmall", w/2, h/2 + 14, MutinyComp.Colors.textDark, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        return
    end

    for _, match in ipairs(history) do
        local entryPanel = self.Scroll:Add("Panel")
        entryPanel:SetTall(44)
        entryPanel:Dock(TOP)
        entryPanel:DockMargin(0, 0, 0, 6)

        local isWin = match.result == "win"
        local bgColor = isWin and ColorAlpha(MutinyComp.Colors.success, 20) or ColorAlpha(MutinyComp.Colors.error, 20)

        entryPanel.Paint = function(pnl, w, h)
            draw.RoundedBox(6, 0, 0, w, h, bgColor)

            local dateText = match.date or "Unknown"
            draw.SimpleText(dateText, "MutinyComp.TextSmall", 70, h/2, MutinyComp.Colors.textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            local resultColor = isWin and MutinyComp.Colors.success or MutinyComp.Colors.error
            local resultText = isWin and "WIN" or "LOSS"
            draw.SimpleText(resultText, "MutinyComp.Text", w * 0.28, h/2, resultColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            local scoreText = (match.teamScore or 0) .. " - " .. (match.enemyScore or 0)
            draw.SimpleText(scoreText, "MutinyComp.Text", w * 0.48, h/2, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            local eloText, eloColor
            if match.isPlacement then
                eloText = "????"
                eloColor = MutinyComp.Colors.textMuted
            else
                local eloChange = match.eloChange or 0
                eloColor = eloChange >= 0 and MutinyComp.Colors.success or MutinyComp.Colors.error
                eloText = (eloChange >= 0 and "+" or "") .. tostring(eloChange)
            end
            draw.SimpleText(eloText, "MutinyComp.Text", w * 0.68, h/2, eloColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            draw.SimpleText(match.arena or "Unknown", "MutinyComp.TextSmall", w * 0.88, h/2, MutinyComp.Colors.textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
end

function HISTORY:OnRemove()
    hook.Remove("MutinyComp.MatchHistoryUpdated", self)
end

vgui.Register("MutinyComp.Tab.History", HISTORY, "XeninUI.Panel")

function MutinyComp.OpenMainMenu()
    if IsValid(MutinyComp.UI.MainMenu) then
        MutinyComp.UI.MainMenu:Remove()
    end

    net.Start("MutinyComp.GetQueueInfo")
    net.SendToServer()

    net.Start("MutinyComp.GetStats")
    net.SendToServer()

    local frame = vgui.Create("MutinyComp.Menu")
    frame:SetSize(950, 650)
    frame:Center()
    frame:SetTitle("MUTINY COMP")
    frame:MakePopup()

    MutinyComp.UI.MainMenu = frame
end

