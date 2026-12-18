-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/gangs/vgui/bricks_server_gangmenu_gangturf_x.lua
local PANEL = {}

local colorGreen = Color(46, 204, 113)
local colorYellow = Color(241, 196, 15)
local colorRed = Color(231, 76, 60)
local colorBlue = Color(52, 152, 219)
local colorPurple = Color(155, 89, 182)

local function GetOnlineGangMemberCount(gangID)
    local count = 0
    for _, ply in ipairs(player.GetAll()) do
        if ply:GetGangID() == gangID then
            count = count + 1
        end
    end
    return count
end

local function CanContestTerritory(territoryID)
    if not GANGTURF then return true, nil end

    local ownerID = GANGTURF:GetTerritoryOwner(territoryID)
    if not ownerID or ownerID <= 0 then return true, nil end

    local myGangID = LocalPlayer():GetGangID()
    if not myGangID or myGangID <= 0 then return false, "Join a gang first" end
    if myGangID == ownerID then return false, "You already own this" end

    local ownerCount = GetOnlineGangMemberCount(ownerID)
    local myCount = GetOnlineGangMemberCount(myGangID)
    local requiredCount = math.ceil(ownerCount * 0.5)

    if myCount < requiredCount then
        local ownerName = GANGTURF:GetCachedGangName(ownerID)
        return false, "Need " .. requiredCount .. " online to contest " .. ownerName .. " (" .. ownerCount .. " online)"
    end

    return true, nil
end

local function GetGangData(gangID)
    if not gangID or gangID <= 0 then return nil end
    return (BRICKS_SERVER_GANGS or {})[gangID]
end

local function OpenInfoPanel()
    if IsValid(GANGTURF_INFO_PANEL) then
        GANGTURF_INFO_PANEL:Remove()
    end

    local frame = vgui.Create("XeninUI.Frame")
    GANGTURF_INFO_PANEL = frame
    frame:SetSize(520, 450)
    frame:Center()
    frame:SetTitle("Territory Guide")
    frame:MakePopup()

    local scroll = vgui.Create("XeninUI.ScrollPanel", frame)
    scroll:Dock(FILL)
    scroll:DockMargin(15, 10, 15, 15)

    local sections = {
        {
            title = "Starting a Battle",
            color = colorGreen,
            lines = {
                "Click START BATTLE on any territory card",
                "A 60 second joining phase allows other gangs to join",
                "After joining ends, the battle lasts for 5 minutes",
                "To contest owned territory, need 50% of defender's online members"
            }
        },
        {
            title = "Scoring Points",
            color = colorYellow,
            lines = {
                "Gang members standing inside the zone earn points",
                "More members in the zone means faster point gain",
                "Points are awarded automatically every few seconds",
                "The gang with the most points when timer ends wins"
            }
        },
        {
            title = "Winning & Rewards",
            color = colorPurple,
            lines = {
                "The winning gang takes control of the territory",
                "Territory owners receive passive money and XP over time",
                "Rewards are distributed to all online gang members"
            }
        },
        {
            title = "Territory Tax",
            color = colorBlue,
            lines = {
                "NPCs inside gang territories charge a 10% sales tax",
                "This tax is deposited directly to your gang's bank",
                "Applies to drug sales, exports, metals, and more"
            }
        }
    }

    for _, section in ipairs(sections) do
        local sectionPanel = vgui.Create("DPanel", scroll)
        sectionPanel:Dock(TOP)
        sectionPanel:DockMargin(0, 0, 0, 10)
        sectionPanel:SetTall(32 + (#section.lines * 22))
        sectionPanel.Paint = function(s, w, h)
            draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
            draw.RoundedBox(2, 0, 0, 4, h, section.color)
        end

        local titlePanel = vgui.Create("DPanel", sectionPanel)
        titlePanel:Dock(TOP)
        titlePanel:SetTall(28)
        titlePanel:DockMargin(15, 8, 10, 0)
        titlePanel.Paint = function(s, w, h)
            draw.SimpleText(section.title, "GangX_14", 0, h/2, section.color, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        for _, line in ipairs(section.lines) do
            local linePanel = vgui.Create("DPanel", sectionPanel)
            linePanel:Dock(TOP)
            linePanel:SetTall(20)
            linePanel:DockMargin(15, 0, 10, 0)
            linePanel.Paint = function(s, w, h)
                draw.SimpleText("•  " .. line, "GangX_12", 0, h/2, Color(200, 200, 200), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
        end
    end
end

function PANEL:Init()
    self:DockMargin(30, 20, 20, 20)
end

function PANEL:FillPanel()
    self:Clear()

    local headerBack = vgui.Create("DPanel", self)
    headerBack:Dock(TOP)
    headerBack:SetTall(60)
    headerBack:DockMargin(0, 0, 0, 15)
    headerBack.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
    end

    local titleArea = vgui.Create("DPanel", headerBack)
    titleArea:Dock(LEFT)
    titleArea:SetWide(350)
    titleArea:DockMargin(20, 0, 0, 0)
    titleArea.Paint = function(s, w, h)
        draw.SimpleText("GANG TERRITORIES", "GangX_20B", 0, h/2 - 8, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local statusText, statusColor = self:GetStatusText()
        draw.SimpleText(statusText, "GangX_12", 0, h/2 + 10, statusColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local timerArea = vgui.Create("DPanel", headerBack)
    timerArea:Dock(FILL)
    timerArea.Paint = function(s, w, h)
        if not GANGTURF then return end
        local timeRemaining = GANGTURF:GetTimeRemaining()
        if timeRemaining > 0 then
            local timeText = GANGTURF:FormatTime(timeRemaining)
            draw.SimpleText(timeText, "GangX_20B", w/2, h/2, colorYellow, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    local buttonArea = vgui.Create("DPanel", headerBack)
    buttonArea:Dock(RIGHT)
    buttonArea:SetWide(160)
    buttonArea:DockMargin(0, 12, 15, 12)
    buttonArea.Paint = function() end

    local infoBtn = vgui.Create("DButton", buttonArea)
    infoBtn:Dock(LEFT)
    infoBtn:SetWide(36)
    infoBtn:DockMargin(0, 0, 8, 0)
    infoBtn:SetText("")
    infoBtn.Alpha = 0
    infoBtn.Paint = function(s, w, h)
        if s:IsHovered() then
            s.Alpha = math.Clamp(s.Alpha + 10, 0, 100)
        else
            s.Alpha = math.Clamp(s.Alpha - 10, 0, 100)
        end
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(3))
        draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(colorBlue, s.Alpha))
        draw.SimpleText("?", "GangX_16", w/2, h/2, colorBlue, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    infoBtn.DoClick = function()
        OpenInfoPanel()
    end

    local refreshBtn = vgui.Create("DButton", buttonArea)
    refreshBtn:Dock(FILL)
    refreshBtn:SetText("")
    refreshBtn.Alpha = 0
    refreshBtn.Paint = function(s, w, h)
        if s:IsHovered() then
            s.Alpha = math.Clamp(s.Alpha + 10, 0, 100)
        else
            s.Alpha = math.Clamp(s.Alpha - 10, 0, 100)
        end
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(3))
        draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(colorPurple, s.Alpha))
        draw.SimpleText("REFRESH", "GangX_12", w/2, h/2, Color(180, 180, 180), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    refreshBtn.DoClick = function()
        self:FillPanel()
    end

    if GANGTURF and GANGTURF:IsActive() then
        self:CreateScoreboardSection()
    end

    self:CreateTerritoriesSection()

    self:StartThink()
end

function PANEL:GetStatusText()
    if not GANGTURF then
        return "System not loaded", Color(100, 100, 100)
    end

    if GANGTURF:IsActive() then
        local territory = GANGTURF:GetTerritory(GANGTURF.State.targetTerritory)
        local territoryName = territory and territory.name or "Unknown"
        return "Battle in progress - " .. territoryName, colorGreen
    elseif GANGTURF:IsJoining() then
        local territory = GANGTURF:GetTerritory(GANGTURF.State.targetTerritory)
        local territoryName = territory and territory.name or "Unknown"
        return "Joining phase - " .. territoryName, colorYellow
    else
        local cooldown = GANGTURF:GetCooldownRemaining()
        if cooldown > 0 then
            return "Cooldown - " .. GANGTURF:FormatTime(cooldown), colorRed
        end
        return "Ready for battle", Color(160, 160, 160)
    end
end

function PANEL:CreateScoreboardSection()
    local scoreBack = vgui.Create("DPanel", self)
    scoreBack:Dock(TOP)
    scoreBack:SetTall(90)
    scoreBack:DockMargin(0, 0, 0, 15)
    scoreBack.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
        draw.RoundedBox(2, 0, 0, w, 3, colorYellow)
    end

    local titleLabel = vgui.Create("DPanel", scoreBack)
    titleLabel:Dock(TOP)
    titleLabel:SetTall(25)
    titleLabel:DockMargin(15, 8, 15, 0)
    titleLabel.Paint = function(s, w, h)
        draw.SimpleText("LIVE SCOREBOARD", "GangX_12", 0, h/2, colorYellow, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local scroller = vgui.Create("DHorizontalScroller", scoreBack)
    scroller:Dock(FILL)
    scroller:DockMargin(15, 0, 15, 10)
    scroller:SetOverlap(-8)

    self.scoreCards = {}
    local sortedScores = GANGTURF:GetSortedScores()

    for i, data in ipairs(sortedScores) do
        local card = self:CreateScoreCard(scroller, data, i)
        scroller:AddPanel(card)
        table.insert(self.scoreCards, {card = card, gangID = data.gangID})
    end
end

function PANEL:CreateScoreCard(parent, data, rank)
    local isMyGang = LocalPlayer():GetGangID() == data.gangID
    local gangData = GetGangData(data.gangID)
    local gangColor = gangData and gangData.Colour or colorPurple

    local card = vgui.Create("DPanel", parent)
    card:SetSize(150, 50)
    card.gangID = data.gangID
    card.score = data.score
    card.rank = rank

    card.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(3))
        draw.RoundedBox(2, 0, h - 3, w, 3, isMyGang and colorGreen or gangColor)

        local gangName = GANGTURF:GetCachedGangName(s.gangID)
        if #gangName > 14 then
            gangName = string.sub(gangName, 1, 12) .. "..."
        end

        draw.SimpleText("#" .. s.rank .. " " .. gangName, "GangX_12", 10, 12, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(string.Comma(s.score) .. " pts", "GangX_14", 10, 28, isMyGang and colorGreen or gangColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end

    return card
end

function PANEL:CreateTerritoriesSection()
    local titleLabel = vgui.Create("DPanel", self)
    titleLabel:Dock(TOP)
    titleLabel:SetTall(30)
    titleLabel:DockMargin(0, 0, 0, 10)
    titleLabel.Paint = function(s, w, h)
        draw.SimpleText("AVAILABLE TERRITORIES", "GangX_14", 0, h/2, Color(160, 160, 160), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local scroll = vgui.Create("XeninUI.ScrollPanel", self)
    scroll:Dock(FILL)

    if not GANGTURF then
        local noData = vgui.Create("DPanel", scroll)
        noData:Dock(TOP)
        noData:SetTall(100)
        noData.Paint = function(s, w, h)
            draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
            draw.SimpleText("Territory system not loaded", "GangX_16", w/2, h/2, Color(100, 100, 100), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        return
    end

    local territories = GANGTURF:GetMapTerritories()

    if table.Count(territories) == 0 then
        local noData = vgui.Create("DPanel", scroll)
        noData:Dock(TOP)
        noData:SetTall(100)
        noData.Paint = function(s, w, h)
            draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
            draw.SimpleText("No territories on this map", "GangX_16", w/2, h/2, Color(100, 100, 100), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        return
    end

    for id, territory in pairs(territories) do
        self:CreateTerritoryCard(scroll, id, territory)
    end
end

function PANEL:CreateTerritoryCard(parent, id, territory)
    local ownerID = GANGTURF:GetTerritoryOwner(id)
    local ownerName = ownerID and GANGTURF:GetCachedGangName(ownerID) or nil
    local isOwned = ownerID and ownerID > 0
    local isMyTerritory = isOwned and LocalPlayer():GetGangID() == ownerID
    local gangData = isOwned and GetGangData(ownerID) or nil
    local gangColor = gangData and gangData.Colour or colorPurple

    local card = vgui.Create("DPanel", parent)
    card:Dock(TOP)
    card:DockMargin(0, 0, 0, 8)
    card:SetTall(65)
    card.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
        if isOwned then
            draw.RoundedBox(2, 0, 0, 4, h, gangColor)
        end
    end

    if isOwned and gangData then
        local iconContainer = vgui.Create("DPanel", card)
        iconContainer:Dock(LEFT)
        iconContainer:SetWide(50)
        iconContainer:DockMargin(15, 12, 0, 12)
        iconContainer.Paint = function(s, w, h)
            draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(gangColor, 40))
        end

        local gangIcon = vgui.Create("bricks_server_gangicon", iconContainer)
        gangIcon:SetSize(28, 28)
        timer.Simple(0, function()
            if IsValid(gangIcon) and IsValid(iconContainer) then
                gangIcon:SetPos((iconContainer:GetWide() - 28) / 2, (iconContainer:GetTall() - 28) / 2)
            end
        end)
        gangIcon:SetIconURL(gangData.Icon or "bricks_server/question.png")
    end

    local actionArea = vgui.Create("DPanel", card)
    actionArea:Dock(RIGHT)
    actionArea:SetWide(130)
    actionArea:DockMargin(0, 12, 12, 12)
    actionArea.Paint = function() end

    local rewardArea = vgui.Create("DPanel", card)
    rewardArea:Dock(RIGHT)
    rewardArea:SetWide(150)
    rewardArea:DockMargin(0, 0, 10, 0)
    rewardArea.Paint = function(s, w, h)
        local intervalMins = math.floor(GANGTURF.Config.Rewards.Interval / 60)
        draw.SimpleText(DarkRP.formatMoney(GANGTURF.Config.Rewards.Money) .. " + " .. GANGTURF.Config.Rewards.XP .. " XP", "GangX_12", w, h/2 - 8, Color(180, 180, 180), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        draw.SimpleText("every " .. intervalMins .. " minutes", "GangX_12", w, h/2 + 8, Color(120, 120, 120), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    local infoArea = vgui.Create("DPanel", card)
    infoArea:Dock(FILL)
    infoArea:DockMargin(isOwned and 10 or 15, 0, 0, 0)
    infoArea.Paint = function(s, w, h)
        draw.SimpleText(territory.name, "GangX_16", 0, h/2 - 10, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local statusText, statusCol
        if isOwned then
            statusText = "Controlled by " .. ownerName
            statusCol = isMyTerritory and colorGreen or gangColor
        else
            statusText = "Unclaimed"
            statusCol = Color(140, 140, 140)
        end
        draw.SimpleText(statusText, "GangX_12", 0, h/2 + 8, statusCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local canStart = GANGTURF:CanStartTurfWar()
    local isInWar = GANGTURF:IsActive() or GANGTURF:IsJoining()
    local gangID = LocalPlayer():GetGangID()
    local hasGang = gangID and gangID > 0

    if isInWar then
        local isThisTerritory = GANGTURF.State.targetTerritory == id
        local isParticipating = GANGTURF.State.participants and GANGTURF.State.participants[gangID]

        if isThisTerritory and GANGTURF:IsJoining() and hasGang and not isParticipating then
            self:CreateActionButton(actionArea, "JOIN BATTLE", colorYellow, function()
                GANGTURF:RequestJoin()
                timer.Simple(0.5, function()
                    if IsValid(self) then self:FillPanel() end
                end)
            end)
        elseif isThisTerritory then
            local text = isParticipating and "IN BATTLE" or "BATTLE ACTIVE"
            self:CreateStatusLabel(actionArea, text, colorGreen)
        else
            self:CreateStatusLabel(actionArea, "Battle elsewhere", Color(80, 80, 80))
        end
    elseif not hasGang then
        self:CreateStatusLabel(actionArea, "Join a gang first", Color(80, 80, 80))
    else
        local cooldown = GANGTURF:GetCooldownRemaining()
        self:CreateStatusLabel(actionArea, cooldown > 0 and GANGTURF:FormatTime(cooldown) or "Scrap Store", cooldown > 0 and colorRed or colorYellow)
    end

    return card
end

function PANEL:CreateActionButton(parent, text, color, callback)
    local btn = vgui.Create("DButton", parent)
    btn:Dock(FILL)
    btn:SetText("")
    btn.Alpha = 0
    btn.Paint = function(s, w, h)
        if s:IsHovered() then
            s.Alpha = math.Clamp(s.Alpha + 10, 0, 50)
        else
            s.Alpha = math.Clamp(s.Alpha - 10, 0, 50)
        end
        draw.RoundedBox(4, 0, 0, w, h, color)
        draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(color_white, s.Alpha))
        draw.SimpleText(text, "GangX_12", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    btn.DoClick = callback
end

function PANEL:CreateDisabledButton(parent, text, tooltip)
    local btn = vgui.Create("DPanel", parent)
    btn:Dock(FILL)
    if tooltip then
        btn:SetCooltip(tooltip)
    end
    btn.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(3))
        draw.SimpleText(text, "GangX_12", w/2, h/2, Color(80, 80, 80), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

function PANEL:CreateStatusLabel(parent, text, color)
    local label = vgui.Create("DPanel", parent)
    label:Dock(FILL)
    label.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(color, 40))
        draw.SimpleText(text, "GangX_12", w/2, h/2, color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

function PANEL:StartThink()
    if self.ThinkTimer then
        timer.Remove(self.ThinkTimer)
    end

    self.ThinkTimer = "GangTurf_Think_" .. tostring(self)
    timer.Create(self.ThinkTimer, 1, 0, function()
        if not IsValid(self) then
            timer.Remove(self.ThinkTimer)
            return
        end

        if GANGTURF and GANGTURF:IsActive() and self.scoreCards then
            local sortedScores = GANGTURF:GetSortedScores()
            for i, data in ipairs(sortedScores) do
                for _, cardData in ipairs(self.scoreCards) do
                    if cardData.gangID == data.gangID then
                        cardData.card.score = data.score
                        cardData.card.rank = i
                    end
                end
            end
        end
    end)
end

function PANEL:OnRemove()
    if self.ThinkTimer then
        timer.Remove(self.ThinkTimer)
    end
end

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_gangmenu_gangturf_x", PANEL, "DPanel")

