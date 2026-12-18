-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/gangs/vgui/bricks_server_gangmenu_turfwar_x.lua
local PANEL = {}

function PANEL:Init()
    self:DockMargin(20, 20, 20, 20)

    self.currentFilter = 7
    self.leaderboardData = {}
    self.historyData = {}
    self.gangNameCache = {}

    net.Receive("BRS.Net.SendGangName", function()
    local gangID = net.ReadUInt(16)
    local gangName = net.ReadString()

    if IsValid(self) then
        self.gangNameCache[gangID] = gangName

        if self.currentView == "leaderboard" then
            self:RefreshLeaderboard()
        elseif self.currentView == "history" then
            self:RefreshHistory()
        end
    end
end)

    self.navBar = vgui.Create("DPanel", self)
    self.navBar:Dock(TOP)
    self.navBar:SetTall(50)
    self.navBar.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(3))
        draw.RoundedBox(4, 4, 4, w-8, h-8, BRICKS_SERVER.Func.GetTheme(2))
    end

    self.leaderboardBtn = vgui.Create("DButton", self.navBar)
    self.leaderboardBtn:SetPos(10, 10)
    self.leaderboardBtn:SetSize(200, 30)
    self.leaderboardBtn:SetText("")
    self.leaderboardBtn.Paint = function(s, w, h)
        local isActive = self.currentView == "leaderboard"
        local col = isActive and XeninUI.Theme.Accent or BRICKS_SERVER.Func.GetTheme(1)

        draw.RoundedBox(4, 0, 0, w, h, col)

        if s:IsHovered() and not isActive then
            draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Accent, 50))
        end

        draw.SimpleText("POINTS LEADERBOARD", "GangX_14", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.leaderboardBtn.DoClick = function()
        self:ShowLeaderboard()
    end

    self.historyBtn = vgui.Create("DButton", self.navBar)
    self.historyBtn:SetPos(220, 10)
    self.historyBtn:SetSize(200, 30)
    self.historyBtn:SetText("")
    self.historyBtn.Paint = function(s, w, h)
        local isActive = self.currentView == "history"
        local col = isActive and XeninUI.Theme.Accent or BRICKS_SERVER.Func.GetTheme(1)

        draw.RoundedBox(4, 0, 0, w, h, col)

        if s:IsHovered() and not isActive then
            draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Accent, 50))
        end

        draw.SimpleText("RECENT WARS", "GangX_14", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.historyBtn.DoClick = function()
        self:ShowHistory()
    end

    self.navBar.Think = function(s)
        if IsValid(self.refreshBtn) then
            self.refreshBtn:SetPos(s:GetWide() - 110, 10)
        end
    end

    self.refreshBtn = vgui.Create("DButton", self.navBar)
    self.refreshBtn:SetSize(100, 30)
    self.refreshBtn:SetText("")
    self.refreshBtn.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1))

        if s:IsHovered() then
            draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Accent, 100))
        end

        draw.SimpleText("REFRESH", "GangX_14", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.refreshBtn.DoClick = function()
        self:RequestData()
        notification.AddLegacy("Refreshing turf war data...", NOTIFY_HINT, 2)
    end

    self.contentPanel = vgui.Create("DPanel", self)
    self.contentPanel:Dock(FILL)
    self.contentPanel:DockMargin(0, 10, 0, 0)
    self.contentPanel.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(3))
        draw.RoundedBox(4, 4, 4, w-8, h-8, BRICKS_SERVER.Func.GetTheme(2))
    end

    self:CreateLeaderboardPanel()
    self:CreateHistoryPanel()

    self:ShowLeaderboard()

end

function PANEL:CreateLeaderboardPanel()
    self.leaderboardPanel = vgui.Create("DPanel", self.contentPanel)
    self.leaderboardPanel:Dock(FILL)
    self.leaderboardPanel.Paint = function() end

    self.filterBar = vgui.Create("DPanel", self.leaderboardPanel)
    self.filterBar:Dock(TOP)
    self.filterBar:SetTall(80)
    self.filterBar.Paint = function(s, w, h)
        draw.SimpleText("GANG POINTS LEADERBOARD", "GangX_20", w/2, 20, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local filters = {
        {days = 3, text = "3 DAYS"},
        {days = 7, text = "7 DAYS"},
        {days = 14, text = "14 DAYS"},
        {days = 30, text = "30 DAYS"}
    }

    self.filterBar.Think = function(s)
        local btnWidth = 120
        local spacing = 10
        local totalWidth = (#filters * btnWidth) + ((#filters - 1) * spacing)
        local startX = (s:GetWide() - totalWidth) / 2

        for i, btn in ipairs(self.filterButtons or {}) do
            btn:SetPos(startX + (i-1) * (btnWidth + spacing), 40)
        end
    end

    self.filterButtons = {}
    for i, filter in ipairs(filters) do
        local btn = vgui.Create("DButton", self.filterBar)
        btn:SetSize(120, 30)
        btn:SetText("")
        btn.filter = filter
        btn.Paint = function(s, w, h)
            local isActive = self.currentFilter == filter.days
            local col = isActive and XeninUI.Theme.Accent or BRICKS_SERVER.Func.GetTheme(1)

            draw.RoundedBox(4, 0, 0, w, h, col)

            if s:IsHovered() and not isActive then
                draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Accent, 50))
            end

            draw.SimpleText(filter.text, "GangX_14", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        btn.DoClick = function()
            if self.currentFilter ~= filter.days then
                self.currentFilter = filter.days
                self:RequestLeaderboard()
            end
        end

        table.insert(self.filterButtons, btn)
    end

    self.leaderboardScroll = vgui.Create("XeninUI.ScrollPanel", self.leaderboardPanel)
    self.leaderboardScroll:Dock(FILL)
    self.leaderboardScroll:DockMargin(10, 5, 10, 10)
end

function PANEL:CreateHistoryPanel()
    self.historyPanel = vgui.Create("DPanel", self.contentPanel)
    self.historyPanel:Dock(FILL)
    self.historyPanel:SetVisible(false)
    self.historyPanel.Paint = function(s, w, h)
        draw.SimpleText("TURF WAR HISTORY - LAST 30 DAYS", "GangX_20", w/2, 30, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    self.historyScroll = vgui.Create("XeninUI.ScrollPanel", self.historyPanel)
    self.historyScroll:Dock(FILL)
    self.historyScroll:DockMargin(10, 60, 10, 10)
end

function PANEL:ShowLeaderboard()
    self.currentView = "leaderboard"
    self.leaderboardPanel:SetVisible(true)
    self.historyPanel:SetVisible(false)
    self:RefreshLeaderboard()
end

function PANEL:ShowHistory()
    self.currentView = "history"
    self.leaderboardPanel:SetVisible(false)
    self.historyPanel:SetVisible(true)
    self:RefreshHistory()
end

function PANEL:GetGangName(gangID)
    if not gangID or gangID <= 0 then return "Unknown Gang" end

    if self.gangNameCache[gangID] then
        return self.gangNameCache[gangID]
    end

    if BRICKS_SERVER_GANGS and BRICKS_SERVER_GANGS[gangID] then
        self.gangNameCache[gangID] = BRICKS_SERVER_GANGS[gangID].Name
        return BRICKS_SERVER_GANGS[gangID].Name
    end

    net.Start("BRS.Net.RequestGangName")
        net.WriteUInt(gangID, 16)
    net.SendToServer()

    return "Gang #" .. gangID
end
function PANEL:RefreshLeaderboard()
    self.leaderboardScroll:Clear()

    if #self.leaderboardData == 0 then
        local emptyPanel = vgui.Create("DPanel", self.leaderboardScroll)
        emptyPanel:Dock(TOP)
        emptyPanel:SetTall(200)
        emptyPanel.Paint = function(s, w, h)
            draw.SimpleText("No turf war data found for this period", "GangX_20", w/2, h/2, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        return
    end

    table.sort(self.leaderboardData, function(a, b)
        return (tonumber(a.total_score) or 0) > (tonumber(b.total_score) or 0)
    end)

    local myGangID = LocalPlayer():GetGangID()

    for pos, data in ipairs(self.leaderboardData) do
        local gangID = tonumber(data.gang_id)
        local isMyGang = gangID == myGangID

        local entry = vgui.Create("DPanel", self.leaderboardScroll)
        entry:Dock(TOP)
        entry:DockMargin(0, 0, 0, 5)
        entry:SetTall(80)
        entry.Paint = function(s, w, h)

            local bgCol = isMyGang and ColorAlpha(XeninUI.Theme.Accent, 30) or BRICKS_SERVER.Func.GetTheme(3)
            draw.RoundedBox(4, 0, 0, w, h, bgCol)

            local rankColor = Color(150, 150, 150)
            if pos == 1 then rankColor = Color(255, 215, 0)
            elseif pos == 2 then rankColor = Color(192, 192, 192)
            elseif pos == 3 then rankColor = Color(205, 127, 50) end

            draw.RoundedBox(4, 10, 15, 50, 50, ColorAlpha(rankColor, 30))
            draw.SimpleText("#" .. pos, "GangX_24B", 35, 40, rankColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            local gangName = self:GetGangName(gangID)
            if isMyGang then gangName = gangName .. " (YOU)" end
            draw.SimpleText(gangName, "GangX_20", 80, 25, BRICKS_SERVER.Func.GetTheme(6))

            local stats = string.format("Points: %s | Wars: %d | 1st: %d | 2nd: %d | 3rd: %d",
                string.Comma(tonumber(data.total_score) or 0),
                tonumber(data.wars_participated) or 0,
                tonumber(data.first_places) or 0,
                tonumber(data.second_places) or 0,
                tonumber(data.third_places) or 0
            )
            draw.SimpleText(stats, "GangX_14", 80, 50, Color(180, 180, 180))
        end
    end
end

function PANEL:RefreshHistory()
    self.historyScroll:Clear()

    if #self.historyData == 0 then
        local emptyPanel = vgui.Create("DPanel", self.historyScroll)
        emptyPanel:Dock(TOP)
        emptyPanel:SetTall(200)
        emptyPanel.Paint = function(s, w, h)
            draw.SimpleText("No turf wars in the last 30 days", "GangX_20", w/2, h/2, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        return
    end

    table.sort(self.historyData, function(a, b)
        return a.end_time > b.end_time
    end)

    local myGangID = LocalPlayer():GetGangID()

    for _, war in ipairs(self.historyData) do
        local entry = vgui.Create("DPanel", self.historyScroll)
        entry:Dock(TOP)
        entry:DockMargin(0, 0, 0, 10)
        entry:SetTall(120)
        entry.Paint = function(s, w, h)
            draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(3))

            draw.RoundedBoxEx(4, 0, 0, w, 30, BRICKS_SERVER.Func.GetTheme(1), true, true, false, false)

            local dateStr = os.date("%m/%d/%Y %H:%M", war.end_time)
            draw.SimpleText(dateStr, "GangX_16", 10, 15, Color(200, 200, 200), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

            local duration = war.end_time - war.start_time
            local durationStr = string.format("Duration: %d:%02d", math.floor(duration/60), duration%60)
            draw.SimpleText(durationStr, "GangX_16", w - 10, 15, Color(200, 200, 200), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

            local y = 45
            local places = {"1st", "2nd", "3rd"}
            local gangIDs = {war.winner_gang, war.second_gang, war.third_gang}
            local scores = {war.winner_score, war.second_score, war.third_score}
            local colors = {Color(255, 215, 0), Color(192, 192, 192), Color(205, 127, 50)}

            for i = 1, 3 do
                if gangIDs[i] and gangIDs[i] > 0 then
                    local gangName = self:GetGangName(gangIDs[i])
                    local isMyGang = gangIDs[i] == myGangID

                    draw.SimpleText(places[i] .. ":", "GangX_16", 20, y, colors[i])
                    draw.SimpleText(gangName, "GangX_18", 60, y, isMyGang and color_white or Color(200, 200, 200))
                    draw.SimpleText(string.Comma(scores[i]) .. " pts", "GangX_18", w - 20, y, Color(180, 180, 180), TEXT_ALIGN_RIGHT)

                    y = y + 25
                end
            end
        end
    end
end

function PANEL:RequestData()
    self:RequestLeaderboard()
    self:RequestHistory()
end

function PANEL:RequestLeaderboard()
    net.Start("BRS.Net.RequestTurfWarStats")
        net.WriteUInt(self.currentFilter, 8)
    net.SendToServer()
end

function PANEL:RequestHistory()
    net.Start("BRS.Net.RequestTurfWarHistory")
    net.SendToServer()
end

function PANEL:FillPanel(gangTable)
    self.gangTable = gangTable

    timer.Simple(0.1, function()
        if IsValid(self) then
            self:RequestData()
        end
    end)

    net.Receive("BRS.Net.SendTurfWarStats", function()
        if not IsValid(self) then return end

        local daysBack = net.ReadUInt(8)
        local leaderboard = net.ReadTable()

        if daysBack == self.currentFilter then
            self.leaderboardData = leaderboard
            if self.currentView == "leaderboard" then
                self:RefreshLeaderboard()
            end
        end
    end)

    net.Receive("BRS.Net.SendTurfWarHistory", function()
        if not IsValid(self) then return end

        self.historyData = net.ReadTable()
        if self.currentView == "history" then
            self:RefreshHistory()
        end
    end)
end

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_gangmenu_turfwar_x", PANEL, "DPanel")
