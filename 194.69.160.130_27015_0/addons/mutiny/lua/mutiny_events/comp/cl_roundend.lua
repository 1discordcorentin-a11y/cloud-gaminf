-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/comp/cl_roundend.lua
MutinyComp.GameUI = MutinyComp.GameUI or {}

local RoundFacts = {
    kills = {
        "dominated the battlefield",
        "was unstoppable this round",
        "showed no mercy",
        "cleaned house",
        "put on a clinic"
    },
    ace = {
        "achieved an ACE!",
        "wiped the entire enemy team!",
        "got the ACE!"
    },
    quad = {
        "secured a QUAD KILL!",
        "took down 4 enemies!"
    },
    triple = {
        "locked in a TRIPLE KILL!",
        "eliminated 3 opponents!"
    },
    plant = {
        "planted the bomb!",
        "got the plant down!"
    },
    defuse = {
        "clutched the defuse!",
        "saved the round!"
    }
}

local function GetRandomFact(category)
    local facts = RoundFacts[category]
    if facts and #facts > 0 then
        return facts[math.random(#facts)]
    end
    return "played well!"
end

local function GetMVPReasonText(reason, kills)
    if reason == "ace" then return "ACE ROUND"
    elseif reason == "quad" then return "QUAD KILL"
    elseif reason == "triple" then return "TRIPLE KILL"
    elseif reason == "plant" then return "BOMB PLANT"
    elseif reason == "defuse" then return "BOMB DEFUSE"
    else return kills .. " KILL" .. (kills ~= 1 and "S" or "")
    end
end

local function GetRoundFact(mvpData)
    if not mvpData or not mvpData.name then return "" end
    local fact = GetRandomFact(mvpData.reason or "kills")
    return mvpData.name .. " " .. fact
end

local PANEL = {}

function PANEL:Init()
    self.AnimProgress = 0
    self.FadeProgress = 0
    self.StartTime = CurTime()
    self.Duration = 8
    self.UIType = "round"

    self:SetSize(ScrW(), ScrH())
    self:SetPos(0, 0)
    self:MakePopup()
    self:SetKeyboardInputEnabled(false)
    self:SetMouseInputEnabled(false)

    self.Colors = {
        win = Color(34, 197, 94),
        loss = Color(239, 68, 68),
        halftime = Color(245, 158, 11),
        matchWin = Color(59, 130, 246),
        matchLoss = Color(185, 28, 28),
        text = Color(255, 255, 255),
        textMuted = Color(156, 163, 175),
        bgDark = Color(20, 22, 28)
    }
end

function PANEL:SetRoundData(isWin, reason, mvpData, score, duration)
    self.UIType = "round"
    self.IsWin = isWin
    self.Reason = reason
    self.MVPData = mvpData
    self.Score = score
    self.RoundFact = GetRoundFact(mvpData)
    self.StartTime = CurTime()
    self.Duration = duration or 10

    surface.PlaySound("buttons/button14.wav")
end

function PANEL:SetHalftimeData(score, mvpData, duration, scoreboardData)
    self.UIType = "halftime"
    self.Score = score
    self.MVPData = mvpData
    self.ScoreboardData = scoreboardData or {}
    self.StartTime = CurTime()
    self.Duration = math.max(duration or 15, 3)

    surface.PlaySound("buttons/button14.wav")
end

function PANEL:SetMatchEndData(isWin, score, isSpectator, winnerName)
    self.UIType = "matchend"
    self.IsWin = isWin
    self.Score = score
    self.IsSpectator = isSpectator
    self.WinnerName = winnerName
    self.StartTime = CurTime()
    self.Duration = 10

    surface.PlaySound("buttons/button14.wav")
end

function PANEL:Think()
    local elapsed = CurTime() - self.StartTime

    self.AnimProgress = math.min(1, elapsed / 0.3)
    self.AnimProgress = 1 - math.pow(1 - self.AnimProgress, 3)

    if elapsed > self.Duration - 0.5 then
        self.FadeProgress = math.min(1, (elapsed - (self.Duration - 0.5)) / 0.5)
    end

    if elapsed > self.Duration then
        self:Remove()
    end
end

function PANEL:Paint(w, h)
    local alpha = 255 * (1 - self.FadeProgress)
    local slideOffset = (1 - self.AnimProgress) * 40

    if self.UIType == "round" then
        self:DrawRoundEnd(w, h, alpha, slideOffset)
    elseif self.UIType == "halftime" then
        self:DrawHalftime(w, h, alpha, slideOffset)
    elseif self.UIType == "matchend" then
        self:DrawMatchEnd(w, h, alpha, slideOffset)
    end
end

function PANEL:DrawRoundEnd(w, h, alpha, slideOffset)
    local centerX = w / 2
    local baseY = h * 0.15

    local panelWidth = 420
    local panelHeight = 70
    local panelX = centerX - panelWidth / 2
    local panelY = baseY - slideOffset

    MutinyComp.DrawBlur(panelX, panelY, panelWidth, panelHeight, 3)
    draw.RoundedBox(8, panelX, panelY, panelWidth, panelHeight, ColorAlpha(self.Colors.bgDark, alpha * 0.85))

    local accentColor = self.IsWin and self.Colors.win or self.Colors.loss
    draw.RoundedBoxEx(8, panelX, panelY, panelWidth, 3, ColorAlpha(accentColor, alpha), true, true, false, false)

    for i = 0, 20 do
        local gradAlpha = (1 - (i / 20)) * 0.15 * alpha
        surface.SetDrawColor(accentColor.r, accentColor.g, accentColor.b, gradAlpha)
        surface.DrawRect(panelX, panelY + 3 + i, panelWidth, 1)
    end

    local titleText = self.IsWin and "ROUND WON" or "ROUND LOST"
    local titleY = panelY + 28

    draw.SimpleText(titleText, "MutinyComp.Title", centerX + 1, titleY + 1, ColorAlpha(Color(0, 0, 0), alpha * 0.5), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw.SimpleText(titleText, "MutinyComp.Title", centerX, titleY, ColorAlpha(accentColor, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    local factY = panelY + 52
    draw.SimpleText(self.RoundFact or "", "MutinyComp.TextSmall", centerX, factY, ColorAlpha(self.Colors.textMuted, alpha * 0.9), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    if self.MVPData and self.MVPData.name and self.MVPData.name ~= "Unknown" then
        self:DrawMVPPanel(centerX, panelY + panelHeight + 8, alpha, slideOffset)
    end
end

function PANEL:DrawMVPPanel(centerX, baseY, alpha, slideOffset)
    local mvpPanelWidth = 340
    local mvpPanelHeight = 50
    local mvpPanelX = centerX - mvpPanelWidth / 2
    local mvpPanelY = baseY - slideOffset * 0.4

    MutinyComp.DrawBlur(mvpPanelX, mvpPanelY, mvpPanelWidth, mvpPanelHeight, 3)
    draw.RoundedBox(6, mvpPanelX, mvpPanelY, mvpPanelWidth, mvpPanelHeight, ColorAlpha(self.Colors.bgDark, alpha * 0.85))

    for i = 0, 15 do
        local gradAlpha = (1 - (i / 15)) * 0.1 * alpha
        surface.SetDrawColor(self.Colors.win.r, self.Colors.win.g, self.Colors.win.b, gradAlpha)
        surface.DrawRect(mvpPanelX, mvpPanelY + i, mvpPanelWidth, 1)
    end

    local avatarSize = 36
    local avatarX = mvpPanelX + 10
    local avatarY = mvpPanelY + (mvpPanelHeight - avatarSize) / 2

    draw.RoundedBox(4, avatarX - 2, avatarY - 2, avatarSize + 4, avatarSize + 4, ColorAlpha(self.Colors.win, alpha * 0.6))

    if not self.AvatarImage and self.MVPData.steamid then
        self.AvatarImage = vgui.Create("AvatarImage", self)
        self.AvatarImage:SetSize(avatarSize, avatarSize)
        self.AvatarImage:SetSteamID(self.MVPData.steamid, 64)
    end

    if IsValid(self.AvatarImage) then
        self.AvatarImage:SetPos(avatarX, avatarY - slideOffset * 0.4)
        self.AvatarImage:SetAlpha(alpha)
    end

    local textStartX = avatarX + avatarSize + 12

    local mvpBadgeW = 36
    local mvpBadgeH = 16
    local mvpBadgeX = textStartX
    local mvpBadgeY = mvpPanelY + 8 - slideOffset * 0.4

    draw.RoundedBox(3, mvpBadgeX, mvpBadgeY, mvpBadgeW, mvpBadgeH, ColorAlpha(self.Colors.win, alpha))
    draw.SimpleText("MVP", "MutinyComp.TextSmall", mvpBadgeX + mvpBadgeW / 2, mvpBadgeY + mvpBadgeH / 2, ColorAlpha(self.Colors.text, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    local nameY = mvpPanelY + 32 - slideOffset * 0.4
    draw.SimpleText(self.MVPData.name, "MutinyComp.Text", textStartX, nameY, ColorAlpha(self.Colors.text, alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

    local mvpReasonText = GetMVPReasonText(self.MVPData.reason, self.MVPData.kills or 0)
    draw.SimpleText(mvpReasonText, "MutinyComp.TextSmall", mvpBadgeX + mvpBadgeW + 8, mvpBadgeY + mvpBadgeH / 2, ColorAlpha(self.Colors.textMuted, alpha * 0.85), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

    if self.MVPData.kills and self.MVPData.kills > 0 then
        local killsText = self.MVPData.kills .. "K"
        local killsX = mvpPanelX + mvpPanelWidth - 15

        draw.RoundedBox(4, killsX - 22, nameY - 10, 30, 20, ColorAlpha(Color(40, 42, 54), alpha * 0.8))
        draw.SimpleText(killsText, "MutinyComp.Text", killsX - 7, nameY, ColorAlpha(self.Colors.text, alpha * 0.9), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

function PANEL:DrawHalftime(w, h, alpha, slideOffset)
    local ss = math.Clamp(h / 1080, 0.7, 1.5)
    local centerX = w / 2

    surface.SetDrawColor(8, 9, 12, 150 * (alpha / 255))
    surface.DrawRect(0, 0, w, h)

    local attackers = {}
    local defenders = {}
    for _, p in ipairs(self.ScoreboardData or {}) do
        if p.team == "attackers" then
            table.insert(attackers, p)
        elseif p.team == "defenders" then
            table.insert(defenders, p)
        end
    end
    table.sort(attackers, function(a, b) return (a.kills or 0) > (b.kills or 0) end)
    table.sort(defenders, function(a, b) return (a.kills or 0) > (b.kills or 0) end)

    local maxRows = math.max(#attackers, #defenders)
    local hasTable = maxRows > 0

    local colW = 280 * ss
    local colGap = 36 * ss
    local rowH = 26 * ss
    local tableHeaderH = 26 * ss

    local panelW = math.max(640 * ss, colW * 2 + colGap + 48 * ss)
    local headerH = 96 * ss
    local scoreH = 86 * ss
    local noteH = 30 * ss
    local tableH = hasTable and (tableHeaderH + 30 * ss + maxRows * rowH + 14 * ss) or 0
    local mvpH = (self.MVPData and self.MVPData.name and self.MVPData.name ~= "Unknown" and (self.MVPData.kills or 0) > 0) and 64 * ss or 0
    local panelH = headerH + scoreH + noteH + tableH + mvpH + 24 * ss

    local panelX = centerX - panelW / 2
    local panelY = h * 0.5 - panelH / 2 - slideOffset

    MutinyComp.DrawBlur(panelX, panelY, panelW, panelH, 4)
    draw.RoundedBox(10, panelX, panelY, panelW, panelH, ColorAlpha(self.Colors.bgDark, alpha * 0.94))
    draw.RoundedBoxEx(10, panelX, panelY, panelW, 4 * ss, ColorAlpha(self.Colors.halftime, alpha), true, true, false, false)

    for i = 0, 24 do
        local gradAlpha = (1 - (i / 24)) * 0.12 * alpha
        surface.SetDrawColor(self.Colors.halftime.r, self.Colors.halftime.g, self.Colors.halftime.b, gradAlpha)
        surface.DrawRect(panelX, panelY + 4 * ss + i, panelW, 1)
    end

    MutinyComp.ShadowText("HALFTIME", "MutinyComp.Title", centerX, panelY + 30 * ss, ColorAlpha(self.Colors.halftime, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    local elapsed = CurTime() - self.StartTime
    local timeLeft = math.max(0, self.Duration - elapsed)
    MutinyComp.ShadowText("Second half starts in " .. math.ceil(timeLeft) .. "s", "MutinyComp.TextSmall", centerX, panelY + 58 * ss, ColorAlpha(self.Colors.textMuted, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    local barW = 300 * ss
    local barY = panelY + 76 * ss
    draw.RoundedBox(2, centerX - barW / 2, barY, barW, 4 * ss, ColorAlpha(Color(40, 42, 54), alpha * 0.8))
    draw.RoundedBox(2, centerX - barW / 2, barY, barW * (timeLeft / self.Duration), 4 * ss, ColorAlpha(self.Colors.halftime, alpha))

    local attScore = self.Score and self.Score.attackers or 0
    local defScore = self.Score and self.Score.defenders or 0
    local attColor = MutinyComp.Colors.attackers
    local defColor = MutinyComp.Colors.defenders
    local attName = string.upper(MutinyComp.GetTeamDisplayName("attackers"))
    local defName = string.upper(MutinyComp.GetTeamDisplayName("defenders"))
    local localTeam = MutinyComp.GetLocalTeam()

    local scoreCenterY = panelY + headerH + scoreH / 2 - 6 * ss
    local scoreBoxW = 76 * ss
    local scoreBoxH = 52 * ss
    local scoreGap = 44 * ss

    local attBoxX = centerX - scoreGap / 2 - scoreBoxW
    local defBoxX = centerX + scoreGap / 2

    MutinyComp.ShadowText(attName, "MutinyComp.TextSmall", attBoxX + scoreBoxW / 2, scoreCenterY - scoreBoxH / 2 - 12 * ss, ColorAlpha(attColor, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    MutinyComp.ShadowText(defName, "MutinyComp.TextSmall", defBoxX + scoreBoxW / 2, scoreCenterY - scoreBoxH / 2 - 12 * ss, ColorAlpha(defColor, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    draw.RoundedBox(6, attBoxX, scoreCenterY - scoreBoxH / 2, scoreBoxW, scoreBoxH, ColorAlpha(attColor, alpha * 0.22))
    draw.RoundedBox(6, defBoxX, scoreCenterY - scoreBoxH / 2, scoreBoxW, scoreBoxH, ColorAlpha(defColor, alpha * 0.22))
    MutinyComp.ShadowText(attScore, "MutinyComp.HUDLarge", attBoxX + scoreBoxW / 2, scoreCenterY, ColorAlpha(attColor, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    MutinyComp.ShadowText(defScore, "MutinyComp.HUDLarge", defBoxX + scoreBoxW / 2, scoreCenterY, ColorAlpha(defColor, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    MutinyComp.ShadowText("-", "MutinyComp.Header", centerX, scoreCenterY, ColorAlpha(self.Colors.textMuted, alpha * 0.7), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    if localTeam == "attackers" or localTeam == "defenders" then
        local youX = localTeam == "attackers" and attBoxX or defBoxX
        local youCol = localTeam == "attackers" and attColor or defColor
        draw.RoundedBox(3, youX + scoreBoxW / 2 - 19 * ss, scoreCenterY + scoreBoxH / 2 + 4 * ss, 38 * ss, 16 * ss, ColorAlpha(youCol, alpha * 0.9))
        MutinyComp.ShadowText("YOU", "MutinyComp.TextTiny", youX + scoreBoxW / 2, scoreCenterY + scoreBoxH / 2 + 12 * ss, ColorAlpha(self.Colors.text, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local noteY = panelY + headerH + scoreH + noteH / 2 - 4 * ss
    local noteText = "TEAMS ARE SWITCHING SIDES"
    if localTeam == "attackers" then
        noteText = "TEAMS ARE SWITCHING SIDES - YOU WILL PLAY DEFENSE NEXT"
    elseif localTeam == "defenders" then
        noteText = "TEAMS ARE SWITCHING SIDES - YOU WILL PLAY OFFENSE NEXT"
    end
    MutinyComp.ShadowText(noteText, "MutinyComp.TextSmall", centerX, noteY, ColorAlpha(self.Colors.text, alpha * 0.9), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    if hasTable then
        local tableY = panelY + headerH + scoreH + noteH + 8 * ss
        local attColX = centerX - colGap / 2 - colW
        local defColX = centerX + colGap / 2

        self:DrawHalftimeTeamColumn("attackers", attackers, attColX, tableY, colW, rowH, tableHeaderH, attColor, alpha, ss)
        self:DrawHalftimeTeamColumn("defenders", defenders, defColX, tableY, colW, rowH, tableHeaderH, defColor, alpha, ss)
    end

    if mvpH > 0 then
        self:DrawHalftimeMVP(centerX, panelY + panelH - mvpH - 8 * ss, panelW - 48 * ss, 56 * ss, alpha, ss)
    end
end

function PANEL:DrawHalftimeTeamColumn(teamKey, rows, x, y, colW, rowH, headerH, teamColor, alpha, ss)
    draw.RoundedBox(4, x, y, colW, headerH, ColorAlpha(teamColor, alpha * 0.25))
    draw.RoundedBoxEx(4, x, y, 3 * ss, headerH, ColorAlpha(teamColor, alpha), true, false, true, false)
    MutinyComp.ShadowText(string.upper(MutinyComp.GetTeamDisplayName(teamKey)), "MutinyComp.TextSmall", x + colW / 2, y + headerH / 2, ColorAlpha(self.Colors.text, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    local kX = x + colW - 86 * ss
    local dX = x + colW - 52 * ss
    local aX = x + colW - 18 * ss

    local labelY = y + headerH + 14 * ss
    MutinyComp.ShadowText("PLAYER", "MutinyComp.TextTiny", x + 8 * ss, labelY, ColorAlpha(self.Colors.textMuted, alpha * 0.8), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    MutinyComp.ShadowText("K", "MutinyComp.TextTiny", kX, labelY, ColorAlpha(self.Colors.textMuted, alpha * 0.8), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    MutinyComp.ShadowText("D", "MutinyComp.TextTiny", dX, labelY, ColorAlpha(self.Colors.textMuted, alpha * 0.8), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    MutinyComp.ShadowText("A", "MutinyComp.TextTiny", aX, labelY, ColorAlpha(self.Colors.textMuted, alpha * 0.8), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    local mySid = LocalPlayer():SteamID64()
    local startY = y + headerH + 26 * ss

    for i, p in ipairs(rows) do
        local rowY = startY + (i - 1) * rowH

        if p.steamid == mySid then
            draw.RoundedBox(4, x, rowY, colW, rowH - 2, ColorAlpha(teamColor, alpha * 0.18))
        elseif i % 2 == 0 then
            draw.RoundedBox(4, x, rowY, colW, rowH - 2, ColorAlpha(Color(255, 255, 255), alpha * 0.03))
        end

        local nameW = colW - 110 * ss
        local name = p.name or "?"
        surface.SetFont("MutinyComp.TextSmall")
        if surface.GetTextSize(name) > nameW then
            while surface.GetTextSize(name .. "...") > nameW and #name > 1 do
                name = string.sub(name, 1, -2)
            end
            name = name .. "..."
        end

        local nameCol = p.steamid == mySid and ColorAlpha(self.Colors.text, alpha) or ColorAlpha(self.Colors.text, alpha * 0.75)
        MutinyComp.ShadowText(name, "MutinyComp.TextSmall", x + 8 * ss, rowY + (rowH - 2) / 2, nameCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        MutinyComp.ShadowText(p.kills or 0, "MutinyComp.TextSmall", kX, rowY + (rowH - 2) / 2, ColorAlpha(self.Colors.text, alpha * 0.9), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        MutinyComp.ShadowText(p.deaths or 0, "MutinyComp.TextSmall", dX, rowY + (rowH - 2) / 2, ColorAlpha(self.Colors.textMuted, alpha * 0.9), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        MutinyComp.ShadowText(p.assists or 0, "MutinyComp.TextSmall", aX, rowY + (rowH - 2) / 2, ColorAlpha(self.Colors.textMuted, alpha * 0.9), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

function PANEL:DrawHalftimeMVP(centerX, panelY, panelW, panelH, alpha, ss)
    local mvpPanelX = centerX - panelW / 2

    draw.RoundedBox(6, mvpPanelX, panelY, panelW, panelH, ColorAlpha(Color(255, 255, 255), alpha * 0.04))

    local avatarSize = 40 * ss
    local avatarX = mvpPanelX + 8 * ss
    local avatarY = panelY + (panelH - avatarSize) / 2

    draw.RoundedBox(4, avatarX - 2, avatarY - 2, avatarSize + 4, avatarSize + 4, ColorAlpha(self.Colors.halftime, alpha * 0.5))

    if not self.HalftimeAvatarImage and self.MVPData.steamid then
        self.HalftimeAvatarImage = vgui.Create("AvatarImage", self)
        self.HalftimeAvatarImage:SetSize(avatarSize, avatarSize)
        self.HalftimeAvatarImage:SetSteamID(self.MVPData.steamid, 64)
    end

    if IsValid(self.HalftimeAvatarImage) then
        self.HalftimeAvatarImage:SetPos(avatarX, avatarY)
        self.HalftimeAvatarImage:SetAlpha(alpha)
        self.HalftimeAvatarImage:SetSize(avatarSize, avatarSize)
    end

    local textStartX = avatarX + avatarSize + 12 * ss

    local mvpBadgeW = 80 * ss
    local mvpBadgeH = 18 * ss
    draw.RoundedBox(3, textStartX, panelY + 10 * ss, mvpBadgeW, mvpBadgeH, ColorAlpha(self.Colors.halftime, alpha))
    MutinyComp.ShadowText("HALF MVP", "MutinyComp.TextTiny", textStartX + mvpBadgeW / 2, panelY + 10 * ss + mvpBadgeH / 2, ColorAlpha(Color(20, 22, 28), alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    MutinyComp.ShadowText(self.MVPData.name, "MutinyComp.Text", textStartX, panelY + panelH - 16 * ss, ColorAlpha(self.Colors.text, alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

    MutinyComp.ShadowText((self.MVPData.kills or 0) .. " KILLS THIS HALF", "MutinyComp.TextSmall", mvpPanelX + panelW - 12 * ss, panelY + panelH / 2, ColorAlpha(self.Colors.halftime, alpha), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
end

function PANEL:DrawMatchEnd(w, h, alpha, slideOffset)
    local centerX = w / 2
    local baseY = h * 0.15

    local isSpectator = self.IsSpectator
    local accentColor = isSpectator and self.Colors.matchWin or (self.IsWin and self.Colors.matchWin or self.Colors.matchLoss)

    local panelWidth = 420
    local panelHeight = 70
    local panelX = centerX - panelWidth / 2
    local panelY = baseY - slideOffset

    MutinyComp.DrawBlur(panelX, panelY, panelWidth, panelHeight, 3)
    draw.RoundedBox(8, panelX, panelY, panelWidth, panelHeight, ColorAlpha(self.Colors.bgDark, alpha * 0.85))

    draw.RoundedBoxEx(8, panelX, panelY, panelWidth, 3, ColorAlpha(accentColor, alpha), true, true, false, false)

    for i = 0, 20 do
        local gradAlpha = (1 - (i / 20)) * 0.15 * alpha
        surface.SetDrawColor(accentColor.r, accentColor.g, accentColor.b, gradAlpha)
        surface.DrawRect(panelX, panelY + 3 + i, panelWidth, 1)
    end

    local titleText
    if isSpectator then
        titleText = string.upper(self.WinnerName or "MATCH OVER") .. " WIN"
    else
        titleText = self.IsWin and "VICTORY" or "DEFEAT"
    end
    local titleY = panelY + 28

    draw.SimpleText(titleText, "MutinyComp.Title", centerX + 1, titleY + 1, ColorAlpha(Color(0, 0, 0), alpha * 0.5), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw.SimpleText(titleText, "MutinyComp.Title", centerX, titleY, ColorAlpha(accentColor, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    draw.SimpleText("MATCH COMPLETE", "MutinyComp.TextSmall", centerX, panelY + 52, ColorAlpha(self.Colors.textMuted, alpha * 0.9), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    self:DrawMatchScorePanel(centerX, panelY + panelHeight + 8, alpha, slideOffset)
end

function PANEL:DrawMatchScorePanel(centerX, baseY, alpha, slideOffset)
    local accentColor = self.IsWin and self.Colors.matchWin or self.Colors.matchLoss

    local scorePanelWidth = 340
    local scorePanelHeight = 60
    local scorePanelX = centerX - scorePanelWidth / 2
    local scorePanelY = baseY - slideOffset * 0.4

    MutinyComp.DrawBlur(scorePanelX, scorePanelY, scorePanelWidth, scorePanelHeight, 3)
    draw.RoundedBox(6, scorePanelX, scorePanelY, scorePanelWidth, scorePanelHeight, ColorAlpha(self.Colors.bgDark, alpha * 0.85))

    for i = 0, 15 do
        local gradAlpha = (1 - (i / 15)) * 0.1 * alpha
        surface.SetDrawColor(accentColor.r, accentColor.g, accentColor.b, gradAlpha)
        surface.DrawRect(scorePanelX, scorePanelY + i, scorePanelWidth, 1)
    end

    local attScore = self.Score and self.Score.attackers or 0
    local defScore = self.Score and self.Score.defenders or 0

    local localTeam = MutinyComp.GetLocalTeam()
    local yourScore, theirScore, yourColor, theirColor
    if self.IsSpectator or (localTeam ~= "attackers" and localTeam ~= "defenders") then
        yourScore = attScore
        theirScore = defScore
        yourColor = MutinyComp.Colors.attackers
        theirColor = MutinyComp.Colors.defenders
    else
        yourScore = localTeam == "attackers" and attScore or defScore
        theirScore = localTeam == "attackers" and defScore or attScore
        yourColor = localTeam == "attackers" and MutinyComp.Colors.attackers or MutinyComp.Colors.defenders
        theirColor = localTeam == "attackers" and MutinyComp.Colors.defenders or MutinyComp.Colors.attackers
    end

    local scoreY = scorePanelY + scorePanelHeight / 2 - slideOffset * 0.4
    local scoreBoxW = 55
    local scoreBoxH = 40
    local scoreGap = 50

    draw.RoundedBox(6, centerX - scoreBoxW - scoreGap/2, scoreY - scoreBoxH/2, scoreBoxW, scoreBoxH, ColorAlpha(yourColor, alpha * 0.25))
    draw.SimpleText(yourScore, "MutinyComp.Title", centerX - scoreGap/2 - scoreBoxW/2, scoreY, ColorAlpha(yourColor, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    draw.SimpleText("-", "MutinyComp.Header", centerX, scoreY, ColorAlpha(self.Colors.textMuted, alpha * 0.6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    draw.RoundedBox(6, centerX + scoreGap/2, scoreY - scoreBoxH/2, scoreBoxW, scoreBoxH, ColorAlpha(theirColor, alpha * 0.25))
    draw.SimpleText(theirScore, "MutinyComp.Title", centerX + scoreGap/2 + scoreBoxW/2, scoreY, ColorAlpha(theirColor, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

vgui.Register("MutinyComp.GameStatePanel", PANEL, "DPanel")

function MutinyComp.ShowRoundEnd(isWin, reason, mvpData, score, duration)
    if IsValid(MutinyComp.GameUI.Panel) then
        MutinyComp.GameUI.Panel:Remove()
    end

    local panel = vgui.Create("MutinyComp.GameStatePanel")
    panel:SetRoundData(isWin, reason, mvpData, score, duration)
    MutinyComp.GameUI.Panel = panel
end

function MutinyComp.ShowHalftime(score, mvpData, duration, scoreboardData)
    if IsValid(MutinyComp.GameUI.Panel) then
        MutinyComp.GameUI.Panel:Remove()
    end

    local panel = vgui.Create("MutinyComp.GameStatePanel")
    panel:SetHalftimeData(score, mvpData, duration, scoreboardData)
    MutinyComp.GameUI.Panel = panel
end

function MutinyComp.ShowMatchEnd(isWin, score, isSpectator, winnerName)
    if IsValid(MutinyComp.GameUI.Panel) then
        MutinyComp.GameUI.Panel:Remove()
    end

    local panel = vgui.Create("MutinyComp.GameStatePanel")
    panel:SetMatchEndData(isWin, score, isSpectator, winnerName)
    MutinyComp.GameUI.Panel = panel
end

net.Receive("MutinyComp.RoundWin", function()
    local winningTeam = net.ReadString()
    local reason = net.ReadString()
    local score = net.ReadTable()
    local mvpData = net.ReadTable()
    local isOvertime = net.ReadBool()
    local duration = net.ReadFloat()

    local localTeam = MutinyComp.GetLocalTeam()
    local isWin = (localTeam == winningTeam)

    MutinyComp.ShowRoundEnd(isWin, reason, mvpData, score, duration)
end)

net.Receive("MutinyComp.HalfTime", function()
    local score = net.ReadTable()
    local mvpData = net.ReadTable()
    local duration = net.ReadFloat()
    local scoreboardData = net.ReadTable()
    MutinyComp.ShowHalftime(score, mvpData, duration, scoreboardData)
end)

net.Receive("MutinyComp.MatchEnd", function()
    local winningTeam = net.ReadString()
    local winScore = net.ReadInt(8)
    local loseScore = net.ReadInt(8)

    local localTeam = MutinyComp.GetLocalTeam()
    local isSpectator = localTeam ~= "attackers" and localTeam ~= "defenders"
    local isWin = (localTeam == winningTeam)

    local score
    if winningTeam == "defenders" then
        score = {attackers = loseScore, defenders = winScore}
    else
        score = {attackers = winScore, defenders = loseScore}
    end

    local winnerName = MutinyComp.GetTeamDisplayName and MutinyComp.GetTeamDisplayName(winningTeam) or winningTeam
    MutinyComp.ShowMatchEnd(isWin, score, isSpectator, winnerName)
end)

