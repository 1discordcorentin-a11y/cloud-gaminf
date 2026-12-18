-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/gangs/vgui/bricks_server_gangmenu_raids_x.lua

local PANEL = {}

function PANEL:Init()
    self:DockMargin(20, 20, 20, 20)

    self.currentPage = 1
    self.raidsPerPage = 8
    self.raidHistory = {}
    self.gangNameCache = {}

    net.Receive("BRS.Net.SendGangName", function()
        local gangID = net.ReadUInt(16)
        local gangName = net.ReadString()

        if IsValid(self) then
            self.gangNameCache[gangID] = gangName
            self:RefreshRaids()
        end
    end)

    self:CreateStatsBar()

    self.contentPanel = vgui.Create("DPanel", self)
    self.contentPanel:Dock(FILL)
    self.contentPanel:DockMargin(0, 10, 0, 0)
    self.contentPanel.Paint = function() end

    self.scroll = vgui.Create("XeninUI.ScrollPanel", self.contentPanel)
    self.scroll:Dock(FILL)
    self.scroll:DockMargin(0, 0, 0, 50)

    self:CreatePagination()
end

function PANEL:CreateStatsBar()
    local statsBar = vgui.Create("DPanel", self)
    statsBar:Dock(TOP)
    statsBar:SetTall(120)
    statsBar.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(3))
        draw.RoundedBox(4, 4, 4, w-8, h-8, BRICKS_SERVER.Func.GetTheme(2))
    end

    self.statsPanels = {}

    local periods = {
        {name = "TODAY", days = 1, color = Color(52, 152, 219)},
        {name = "3 DAYS", days = 3, color = Color(155, 89, 182)},
        {name = "7 DAYS", days = 7, color = Color(46, 204, 113)},
        {name = "14 DAYS", days = 14, color = Color(230, 126, 34)},
        {name = "30 DAYS", days = 30, color = Color(231, 76, 60)},
        {name = "ALL TIME", days = "all", color = XeninUI.Theme.Accent}
    }

    local refreshBtn = vgui.Create("DButton", statsBar)
    refreshBtn:Dock(RIGHT)
    refreshBtn:DockMargin(0, 10, 10, 10)
    refreshBtn:SetWide(80)
    refreshBtn:SetText("")
    refreshBtn.Alpha = 0
    refreshBtn.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1))

        if s:IsHovered() then
            draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Accent, s.Alpha))
        end

        draw.SimpleText("Refresh", "GangX_14", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    refreshBtn.OnCursorEntered = function(s)
        s:Lerp("Alpha", 100)
    end
    refreshBtn.OnCursorExited = function(s)
        s:Lerp("Alpha", 0)
    end
    refreshBtn.DoClick = function()
        self:RequestRaidHistory()
        notification.AddLegacy("Refreshing raid history...", NOTIFY_HINT, 2)
    end

    self.refreshBtn = refreshBtn

    for i, period in ipairs(periods) do
        local statPanel = vgui.Create("DPanel", statsBar)
        statPanel:Dock(LEFT)
        statPanel:DockMargin(i == 1 and 10 or 0, 10, 10, 10)
        statPanel.period = period
        statPanel.wins = 0
        statPanel.losses = 0
        statPanel.winRate = 0
        statPanel.Paint = function(s, w, h)

            draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1))

            draw.RoundedBoxEx(4, 0, 0, w, 30, period.color, true, true, false, false)
            draw.SimpleText(period.name, "GangX_14", w/2, 15, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            local y = 45
            draw.SimpleText(s.wins .. "W", "GangX_20", w/2 - 5, y, XeninUI.Theme.Green, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            draw.SimpleText(":", "GangX_20", w/2, y, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(s.losses .. "L", "GangX_20", w/2 + 5, y, XeninUI.Theme.Red, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

            local winRateColor = s.winRate >= 50 and XeninUI.Theme.Green or XeninUI.Theme.Red
            draw.SimpleText(s.winRate .. "%", "BRICKS_SERVER_Font25", w/2, 75, winRateColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        self.statsPanels[period.days] = statPanel
    end

    timer.Simple(0, function()
        if IsValid(statsBar) then
            local panelWidth = (statsBar:GetWide() - 100 - 70) / #periods
            for _, panel in pairs(self.statsPanels) do
                if IsValid(panel) then
                    panel:SetWide(panelWidth)
                end
            end
        end
    end)
end

function PANEL:UpdateStatistics()

    for _, panel in pairs(self.statsPanels) do
        if IsValid(panel) then
            panel.wins = 0
            panel.losses = 0
            panel.winRate = 0
        end
    end

    local gangID = LocalPlayer():GetGangID()
    local currentTime = os.time()

    for _, raid in ipairs(self.raidHistory) do

        if raid.raid_type != RAID_SYSTEM.TYPE_GANG then continue end

        local isOurRaid = false
        local isAttacker = false

        if raid.attackerGang == gangID then
            isOurRaid = true
            isAttacker = true
        end

        if not isOurRaid and raid.defenderGang == gangID then
            isOurRaid = true
            isAttacker = false
        end

        if isOurRaid and raid.state != RAID_SYSTEM.STATE_ACTIVE then
            local won = (isAttacker and raid.state == RAID_SYSTEM.STATE_WON) or (not isAttacker and raid.state == RAID_SYSTEM.STATE_LOST)
            local timeDiff = currentTime - raid.start_time
            local daysDiff = timeDiff / 86400

            for days, panel in pairs(self.statsPanels) do
                if days == "all" or daysDiff <= days then
                    if won then
                        panel.wins = panel.wins + 1
                    else
                        panel.losses = panel.losses + 1
                    end
                end
            end
        end
    end

    for _, panel in pairs(self.statsPanels) do
        if IsValid(panel) then
            local total = panel.wins + panel.losses
            if total > 0 then
                panel.winRate = math.Round((panel.wins / total) * 100)
            else
                panel.winRate = 0
            end
        end
    end
end

function PANEL:CreatePagination()
    self.paginationPanel = vgui.Create("DPanel", self.contentPanel)
    self.paginationPanel:Dock(BOTTOM)
    self.paginationPanel:SetTall(40)
    self.paginationPanel.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(3))
        draw.RoundedBox(4, 4, 4, w-8, h-8, BRICKS_SERVER.Func.GetTheme(2))

        local gangRaids = self:GetGangRaidsOnly()
        local totalPages = math.ceil(#gangRaids / self.raidsPerPage)
        local pageText = string.format("Page %d of %d", self.currentPage, math.max(1, totalPages))
        draw.SimpleText(pageText, "GangX_16", w/2, h/2, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    self.prevBtn = vgui.Create("DButton", self.paginationPanel)
    self.prevBtn:Dock(LEFT)
    self.prevBtn:SetWide(100)
    self.prevBtn:DockMargin(8, 8, 0, 8)
    self.prevBtn:SetText("")
    self.prevBtn.Alpha = 0
    self.prevBtn.Paint = function(s, w, h)
        local canGo = self.currentPage > 1
        local col = canGo and XeninUI.Theme.Accent or BRICKS_SERVER.Func.GetTheme(3)

        draw.RoundedBox(4, 0, 0, w, h, col)

        if s:IsHovered() and canGo then
            draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(color_white, s.Alpha))
        end

        local textCol = canGo and color_white or Color(100, 100, 100)
        draw.SimpleText("Previous", "GangX_14", w/2, h/2, textCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.prevBtn.OnCursorEntered = function(s)
        if self.currentPage > 1 then
            s:Lerp("Alpha", 20)
        end
    end
    self.prevBtn.OnCursorExited = function(s)
        s:Lerp("Alpha", 0)
    end
    self.prevBtn.DoClick = function()
        if self.currentPage > 1 then
            self.currentPage = self.currentPage - 1
            self:RefreshRaids()
        end
    end

    self.nextBtn = vgui.Create("DButton", self.paginationPanel)
    self.nextBtn:Dock(RIGHT)
    self.nextBtn:SetWide(100)
    self.nextBtn:DockMargin(0, 8, 8, 8)
    self.nextBtn:SetText("")
    self.nextBtn.Alpha = 0
    self.nextBtn.Paint = function(s, w, h)
        local gangRaids = self:GetGangRaidsOnly()
        local totalPages = math.ceil(#gangRaids / self.raidsPerPage)
        local canGo = self.currentPage < totalPages
        local col = canGo and XeninUI.Theme.Accent or BRICKS_SERVER.Func.GetTheme(3)

        draw.RoundedBox(4, 0, 0, w, h, col)

        if s:IsHovered() and canGo then
            draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(color_white, s.Alpha))
        end

        local textCol = canGo and color_white or Color(100, 100, 100)
        draw.SimpleText("Next", "GangX_14", w/2, h/2, textCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.nextBtn.OnCursorEntered = function(s)
        local gangRaids = self:GetGangRaidsOnly()
        local totalPages = math.ceil(#gangRaids / self.raidsPerPage)
        if self.currentPage < totalPages then
            s:Lerp("Alpha", 20)
        end
    end
    self.nextBtn.OnCursorExited = function(s)
        s:Lerp("Alpha", 0)
    end
    self.nextBtn.DoClick = function()
        local gangRaids = self:GetGangRaidsOnly()
        local totalPages = math.ceil(#gangRaids / self.raidsPerPage)
        if self.currentPage < totalPages then
            self.currentPage = self.currentPage + 1
            self:RefreshRaids()
        end
    end
end

function PANEL:GetGangRaidsOnly()
    local gangRaids = {}
    for _, raid in ipairs(self.raidHistory) do
        if raid.raid_type == RAID_SYSTEM.TYPE_GANG then
            table.insert(gangRaids, raid)
        end
    end
    return gangRaids
end

function PANEL:RefreshRaids()
    self.scroll:Clear()

    local gangRaids = self:GetGangRaidsOnly()

    table.sort(gangRaids, function(a, b)
        return a.start_time > b.start_time
    end)

    local startIdx = (self.currentPage - 1) * self.raidsPerPage + 1
    local endIdx = math.min(startIdx + self.raidsPerPage - 1, #gangRaids)

    if #gangRaids == 0 then
        local emptyPanel = vgui.Create("DPanel", self.scroll)
        emptyPanel:Dock(TOP)
        emptyPanel:SetTall(200)
        emptyPanel.Paint = function(s, w, h)
            draw.SimpleText("No gang raids found", "BRICKS_SERVER_Font25", w/2, h/2, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText("Your gang hasn't participated in any gang raids yet", "GangX_16", w/2, h/2 + 30, Color(150, 150, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        return
    end

    for i = startIdx, endIdx do
        local raid = gangRaids[i]
        if not raid then continue end

        self:CreateRaidEntry(raid)
    end
end

function PANEL:CreateRaidEntry(raid)
    local entry = vgui.Create("DPanel", self.scroll)
    entry:Dock(TOP)
    entry:DockMargin(0, 0, 0, 10)
    entry:SetTall(120)
    entry.Alpha = 0
    entry:AlphaTo(255, 0.3)

    local gangID = LocalPlayer():GetGangID()
    local wasAttacker = raid.attackerGang == gangID
    local wasDefender = raid.defenderGang == gangID

    local isWon = (wasAttacker and raid.state == RAID_SYSTEM.STATE_WON) or (wasDefender and raid.state == RAID_SYSTEM.STATE_LOST)
    local isActive = raid.state == RAID_SYSTEM.STATE_ACTIVE

    entry.Paint = function(s, w, h)

        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(3))
        draw.RoundedBox(4, 4, 4, w-8, h-8, BRICKS_SERVER.Func.GetTheme(2))

        local statusColor = isActive and XeninUI.Theme.Orange or (isWon and XeninUI.Theme.Green or XeninUI.Theme.Red)
        draw.RoundedBox(4, 8, 8, 4, h-16, statusColor)

        local roleText = wasAttacker and "ATTACK" or "DEFENSE"
        local roleColor = wasAttacker and Color(231, 76, 60) or Color(52, 152, 219)
        draw.RoundedBox(4, 20, 10, 80, 25, roleColor)
        draw.SimpleText(roleText, "GangX_14", 60, 22.5, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        local title = string.format("Gang Raid - %s", isActive and "ACTIVE" or (isWon and "VICTORY" or "DEFEAT"))
        draw.SimpleText(title, "GangX_20", 20, 40, statusColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        local timeAgo = self:FormatTimeAgo(os.time() - raid.start_time)
        draw.SimpleText(timeAgo, "GangX_14", w - 20, 15, Color(150, 150, 150), TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

        local attackerDisplay = self:GetGangName(raid.attackerGang) or "Unknown Gang"
        local defenderDisplay = self:GetGangName(raid.defenderGang) or "Unknown Gang"

        draw.SimpleText("Attackers: " .. attackerDisplay, "GangX_16", 20, 65, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText("Defenders: " .. defenderDisplay, "GangX_16", 20, 85, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        local duration = self:FormatDuration(raid.end_time and (raid.end_time - raid.start_time) or (os.time() - raid.start_time))
        draw.SimpleText("Duration: " .. duration, "GangX_14", w - 20, h/2, Color(180, 180, 180), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

        local btnText = "Details"
        surface.SetFont("GangX_14")
        local btnTextW, btnTextH = surface.GetTextSize(btnText)
        local btnW, btnH = 100, 30
        local btnX, btnY = w - btnW - 20, h - btnH - 20

        local btnHovered = s.btnHovered
        local btnAlpha = s.btnAlpha or 0

        if btnHovered then
            btnAlpha = math.min(btnAlpha + FrameTime() * 500, 20)
        else
            btnAlpha = math.max(btnAlpha - FrameTime() * 500, 0)
        end
        s.btnAlpha = btnAlpha

        draw.RoundedBox(4, btnX, btnY, btnW, btnH, XeninUI.Theme.Accent)
        if btnAlpha > 0 then
            draw.RoundedBox(4, btnX, btnY, btnW, btnH, ColorAlpha(color_white, btnAlpha))
        end
        draw.SimpleText(btnText, "GangX_14", btnX + btnW/2, btnY + btnH/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    entry.OnMousePressed = function(s, key)
        if key != MOUSE_LEFT then return end

        local mx, my = s:CursorPos()
        local btnW, btnH = 100, 30
        local btnX, btnY = s:GetWide() - btnW - 20, s:GetTall() - btnH - 20

        if mx >= btnX and mx <= btnX + btnW and my >= btnY and my <= btnY + btnH then
            self:ShowRaidDetails(raid)
        end
    end

    entry.Think = function(s)
        local mx, my = s:CursorPos()
        local btnW, btnH = 100, 30
        local btnX, btnY = s:GetWide() - btnW - 20, s:GetTall() - btnH - 20

        s.btnHovered = (mx >= btnX and mx <= btnX + btnW and my >= btnY and my <= btnY + btnH)
    end
end

function PANEL:GetGangName(gangID)
    if not gangID or gangID <= 0 then return nil end

    if self.gangNameCache and self.gangNameCache[gangID] and self.gangNameCache[gangID] != "Loading..." then
        return self.gangNameCache[gangID]
    end

    if BRICKS_SERVER and BRICKS_SERVER.GANGS and BRICKS_SERVER.GANGS[gangID] then
        if self.gangNameCache then
            self.gangNameCache[gangID] = BRICKS_SERVER.GANGS[gangID].Name
        end
        return BRICKS_SERVER.GANGS[gangID].Name
    end

    if BRICKS_SERVER_GANGS and BRICKS_SERVER_GANGS[gangID] then
        if self.gangNameCache then
            self.gangNameCache[gangID] = BRICKS_SERVER_GANGS[gangID].Name
        end
        return BRICKS_SERVER_GANGS[gangID].Name
    end

    if self.gangNameCache and not self.gangNameCache[gangID] then
        self.gangNameCache[gangID] = "Loading..."
        net.Start("BRS.Net.RequestGangName")
            net.WriteUInt(gangID, 16)
        net.SendToServer()
    end

    return "Gang #" .. gangID
end

function PANEL:GetGangDisplayName(participants, gangID)
    local gangName = self:GetGangName(gangID) or "Unknown Gang"

    local memberNames = {}
    for steamID, name in pairs(participants or {}) do
        if isstring(name) then
            table.insert(memberNames, name)
        else
            local ply = player.GetBySteamID(steamID)
            if IsValid(ply) then
                table.insert(memberNames, ply:Nick())
            end
        end
    end

    if #memberNames > 0 then
        return gangName .. " (" .. table.concat(memberNames, ", ") .. ")"
    else
        return gangName
    end
end

function PANEL:FormatTimeAgo(seconds)
    if seconds < 60 then
        return "Just now"
    elseif seconds < 3600 then
        local mins = math.floor(seconds / 60)
        return mins .. " minute" .. (mins > 1 and "s" or "") .. " ago"
    elseif seconds < 86400 then
        local hours = math.floor(seconds / 3600)
        return hours .. " hour" .. (hours > 1 and "s" or "") .. " ago"
    else
        local days = math.floor(seconds / 86400)
        return days .. " day" .. (days > 1 and "s" or "") .. " ago"
    end
end

function PANEL:FormatDuration(seconds)
    if seconds < 60 then
        return seconds .. "s"
    elseif seconds < 3600 then
        return math.floor(seconds / 60) .. "m " .. (seconds % 60) .. "s"
    else
        return math.floor(seconds / 3600) .. "h " .. math.floor((seconds % 3600) / 60) .. "m"
    end
end

function PANEL:ShowRaidDetails(raid)

    local popup = vgui.Create("XeninUI.Frame")
    popup:SetSize(600, 500)
    popup:Center()
    popup:MakePopup()
    popup:SetTitle("Gang Raid Details")

    local scroll = vgui.Create("XeninUI.ScrollPanel", popup)
    scroll:Dock(FILL)
    scroll:DockMargin(10, 50, 10, 10)

    local detailPanel = vgui.Create("DPanel", scroll)
    detailPanel:Dock(TOP)
    detailPanel:SetTall(400)
    detailPanel.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(3))
        draw.RoundedBox(4, 4, 4, w-8, h-8, BRICKS_SERVER.Func.GetTheme(2))

        draw.SimpleText("RAID INFORMATION", "GangX_20", w/2, 25, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        surface.SetDrawColor(BRICKS_SERVER.Func.GetTheme(3))
        surface.DrawLine(50, 45, w-50, 45)

        local y = 65
        local function AddDetail(label, value, color)
            draw.SimpleText(label, "GangX_16", 30, y, Color(150, 150, 150))
            draw.SimpleText(value, "GangX_16", w - 30, y, color or Color(200, 200, 200), TEXT_ALIGN_RIGHT)
            y = y + 30
        end

        AddDetail("Raid Type:", "Gang Raid")
        AddDetail("Start Time:", os.date("%m/%d/%Y %H:%M", raid.start_time))
        if raid.end_time then
            AddDetail("End Time:", os.date("%m/%d/%Y %H:%M", raid.end_time))
        end
        AddDetail("Duration:", self:FormatDuration(raid.end_time and (raid.end_time - raid.start_time) or (os.time() - raid.start_time)))

        local statusText = raid.state == RAID_SYSTEM.STATE_WON and "Victory" or raid.state == RAID_SYSTEM.STATE_LOST and "Defeat" or "Active"
        local statusColor = raid.state == RAID_SYSTEM.STATE_WON and XeninUI.Theme.Green or raid.state == RAID_SYSTEM.STATE_LOST and XeninUI.Theme.Red or XeninUI.Theme.Orange
        AddDetail("Status:", statusText, statusColor)

        y = y + 20
        draw.SimpleText("PARTICIPANTS", "GangX_20", w/2, y, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        y = y + 20
        surface.SetDrawColor(BRICKS_SERVER.Func.GetTheme(3))
        surface.DrawLine(50, y, w-50, y)
        y = y + 20

        local attackerGangName = self:GetGangName(raid.attackerGang) or "Unknown Gang"
        draw.SimpleText("Attackers:", "GangX_16", 30, y, Color(150, 150, 150))
        draw.SimpleText(attackerGangName, "GangX_16", 120, y, Color(231, 76, 60))
        y = y + 25

        local attackerMembers = {}
        for steamID, name in pairs(raid.attackers or {}) do
            table.insert(attackerMembers, isstring(name) and name or "Unknown")
        end
        if #attackerMembers > 0 then
            draw.SimpleText("Members: " .. table.concat(attackerMembers, ", "), "GangX_14", 50, y, Color(180, 180, 180))
            y = y + 30
        else
            y = y + 10
        end

        local defenderGangName = self:GetGangName(raid.defenderGang) or "Unknown Gang"
        draw.SimpleText("Defenders:", "GangX_16", 30, y, Color(150, 150, 150))
        draw.SimpleText(defenderGangName, "GangX_16", 120, y, Color(52, 152, 219))
        y = y + 25

        local defenderMembers = {}
        for steamID, name in pairs(raid.defenders or {}) do
            table.insert(defenderMembers, isstring(name) and name or "Unknown")
        end
        if #defenderMembers > 0 then
            draw.SimpleText("Members: " .. table.concat(defenderMembers, ", "), "GangX_14", 50, y, Color(180, 180, 180))
        end
    end
end

function PANEL:RequestRaidHistory()

    net.Start("BRS.Net.RequestGangRaidHistory")
    net.SendToServer()
end

function PANEL:FillPanel(gangTable)

    self.gangTable = gangTable

    self:RequestRaidHistory()

    hook.Add("BRS.Hooks.GangRaidHistoryReceived", self, function(self, history)
        if IsValid(self) then
            self.raidHistory = history or {}
            self:UpdateStatistics()
            self:RefreshRaids()
            self:InvalidateLayout(true)
        else
            hook.Remove("BRS.Hooks.GangRaidHistoryReceived", self)
        end
    end)

    net.Receive("BRS.Net.SendGangRaidHistory", function()
        local raidHistory = net.ReadTable()
        if IsValid(self) then

            for _, newRaid in ipairs(raidHistory) do
                local exists = false
                for _, existingRaid in ipairs(self.raidHistory) do
                    if existingRaid.id == newRaid.id then
                        exists = true
                        break
                    end
                end
                if not exists then
                    table.insert(self.raidHistory, newRaid)
                end
            end

            self:UpdateStatistics()
            self:RefreshRaids()
        end
    end)
end

function PANEL:OnRemove()
    hook.Remove("BRS.Hooks.GangRaidHistoryReceived", self)
    net.Receivers["BRS.Net.SendGangName"] = nil
end

function PANEL:Paint(w, h)

end

function PANEL:PerformLayout(w, h)

    local statsBar = self:GetChildren()[1]
    if IsValid(statsBar) and statsBar.Paint then
        local panelWidth = (statsBar:GetWide() - 100 - 70) / 6
        for _, panel in pairs(self.statsPanels) do
            if IsValid(panel) then
                panel:SetWide(panelWidth)
            end
        end
    end
end

vgui.Register("bricks_server_gangmenu_raids_x", PANEL, "DPanel")
