-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/gangs/submodules/leaderboards/vgui/bricks_server_gangmenu_leaderboards_x.lua
local PANEL = {}

local uid = 0

local function GUI()
    return BRICKS_SERVER.GangUI
end

function PANEL:Init()
    uid = uid + 1
    self.WaitTimer = "BRS_LEADERBOARD_WAIT_" .. uid
    self.Loading = true
    self.CurrentPage = 1
    self.TotalPages = 1
    self.TotalCount = 0
    self.LeaderboardData = {}
    self.MyRankData = nil
    self.ActiveTab = nil
end

function PANEL:FillPanel()
    local G = GUI()
    local S = G.S

    G.Page(self)

    local header = G.Header(self, "Leaderboards", "Gangs with members active in the last three months")
    header:AddStat("Ranked", function()
        return string.Comma(self.TotalCount or 0)
    end)

    self:CreateTabs()

    local card = G.Card(self)
    card:Dock(FILL)
    card:DockPadding(S(12), S(12), S(6), S(12))

    self.Footer = vgui.Create("Panel", card)
    self.Footer:Dock(BOTTOM)
    self.Footer:SetTall(S(36))
    self.Footer:DockMargin(0, S(10), S(6), 0)

    self:CreatePagination()

    self.List = G.Scroll(card)

    hook.Add("BRS.Hooks.RefreshFullGangLeaderboards", self, function(s, leaderboardType, page, totalPages, totalCount, results, myRankData)
        if not IsValid(s) then
            hook.Remove("BRS.Hooks.RefreshFullGangLeaderboards", s)
            return
        end
        if leaderboardType ~= s.ActiveTab then return end
        if timer.Exists(s.WaitTimer) then return end

        s.CurrentPage = page
        s.TotalPages = totalPages
        s.TotalCount = totalCount
        s.LeaderboardData = results
        s.MyRankData = (myRankData and next(myRankData)) and myRankData or nil
        s.Loading = false
        s:Populate()
    end)

    self:RequestData()
end

function PANEL:CreateTabs()
    local G = GUI()
    local S = G.S

    local tabList = {}
    for leaderboardType, devConfig in pairs(BRICKS_SERVER.DEVCONFIG.GangLeaderboards or {}) do
        tabList[#tabList + 1] = { id = leaderboardType, label = tostring(devConfig.Name or leaderboardType) }
    end
    table.sort(tabList, function(a, b) return a.label < b.label end)

    if not self.ActiveTab and #tabList > 0 then
        self.ActiveTab = tabList[1].id
    end

    if #tabList == 0 then return end

    local tabs = G.Tabs(self, tabList, function()
        return self.ActiveTab
    end, function(id)
        self.ActiveTab = id
        self.CurrentPage = 1
        self:RequestData()
    end)
    tabs:DockMargin(0, 0, 0, S(10))
end

function PANEL:CreatePagination()
    local G = GUI()
    local S, jf, C = G.S, G.Font, G.C

    self.PrevBtn = G.Button(self.Footer, "Previous", "disabled", function()
        if self.CurrentPage <= 1 then return end

        surface.PlaySound("UI/buttonclick.wav")
        self.CurrentPage = self.CurrentPage - 1
        self:RequestData()
    end)
    self.PrevBtn:Dock(LEFT)
    self.PrevBtn:SetWide(S(120))

    self.NextBtn = G.Button(self.Footer, "Next", "disabled", function()
        if self.CurrentPage >= self.TotalPages then return end

        surface.PlaySound("UI/buttonclick.wav")
        self.CurrentPage = self.CurrentPage + 1
        self:RequestData()
    end)
    self.NextBtn:Dock(RIGHT)
    self.NextBtn:SetWide(S(120))

    self.PageInfo = vgui.Create("Panel", self.Footer)
    self.PageInfo:Dock(FILL)
    self.PageInfo.Paint = function(pnl, w, h)
        draw.SimpleText("Page " .. self.CurrentPage .. " of " .. math.max(1, self.TotalPages or 1), jf(14), w / 2, h / 2, C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    self.Footer.Think = function()
        local prev = self.CurrentPage > 1 and "secondary" or "disabled"
        if IsValid(self.PrevBtn) and self.PrevBtn.Kind ~= prev then self.PrevBtn:SetKind(prev) end

        local nxt = self.CurrentPage < (self.TotalPages or 1) and "secondary" or "disabled"
        if IsValid(self.NextBtn) and self.NextBtn.Kind ~= nxt then self.NextBtn:SetKind(nxt) end
    end
end

function PANEL:RequestData()
    self.Loading = true

    if IsValid(self.List) then
        self.List:Clear()
        GUI().Empty(self.List, "Loading...")
    end

    if BRICKS_SERVER.Func.RequestFullGangLeaderboards(self.ActiveTab, self.CurrentPage) then
        timer.Remove(self.WaitTimer)
        return
    end

    timer.Create(self.WaitTimer, 0.6, 1, function()
        if IsValid(self) then self:RequestData() end
    end)
end

function PANEL:Populate()
    if not IsValid(self.List) then return end

    local G = GUI()
    local S = G.S

    self.List:Clear()
    if not self.ActiveTab then return end

    local devConfig = (BRICKS_SERVER.DEVCONFIG.GangLeaderboards or {})[self.ActiveTab]
    local myGangID = LocalPlayer():GetGangID()

    local myGangOnPage = false
    for _, entry in ipairs(self.LeaderboardData) do
        if entry.gangID == myGangID then
            myGangOnPage = true
            break
        end
    end

    if self.MyRankData and not myGangOnPage and myGangID and myGangID > 0 then
        self:CreateRow(self.MyRankData, devConfig, true, true)

        local gap = vgui.Create("Panel")
        self.List:Add(gap)
        gap:Dock(TOP)
        gap:SetTall(S(8))
    end

    if #self.LeaderboardData == 0 then
        G.Empty(self.List, "No ranked gangs yet")
        return
    end

    for _, entry in ipairs(self.LeaderboardData) do
        self:CreateRow(entry, devConfig, entry.gangID == myGangID, false)
    end
end

function PANEL:CreateRow(entry, devConfig, isMyGang, isFloating)
    local G = GUI()
    local S, jf, C = G.S, G.Font, G.C

    local rank = entry.rank or 0
    local podium = rank >= 1 and rank <= 3 and self.CurrentPage == 1
    local rankCol = C.Faint
    if podium then
        rankCol = rank == 1 and C.Gold or (rank == 2 and C.Silver or C.Bronze)
    end

    local valueCol = devConfig and devConfig.Color or C.Gold
    local valueText = (devConfig and devConfig.FormatDescription) and devConfig.FormatDescription(entry.value) or tostring(entry.value or 0)
    local rankLine = isFloating and ("Rank #" .. rank .. " of " .. string.Comma(self.TotalCount or 0)) or nil
    local iconURL = (isstring(entry.icon) and entry.icon ~= "") and entry.icon or nil

    local row = vgui.Create("Panel")
    self.List:Add(row)
    row:Dock(TOP)
    row:SetTall(S(62))
    row:DockMargin(0, 0, S(6), S(6))

    local icon = G.GangIcon(row, iconURL, S(42))
    icon:SetPos(S(56), S(10))

    row.Paint = function(s, w, h)
        G.PaintRow(s, w, h, isMyGang, false)

        G.Num("#" .. rank, jf(18), S(30), h / 2, rankCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        local right = w - S(14)
        local vw

        if rankLine then
            vw = G.Num(valueText, jf(16), right, h / 2 + S(2), valueCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
            draw.SimpleText(rankLine, jf(13), right, h / 2 + S(1), C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
            vw = math.max(vw, G.TextW(rankLine, jf(13)))
        else
            vw = G.Num(valueText, jf(16), right, h / 2, valueCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end

        local x = S(56) + S(42) + S(12)
        local maxW = math.max(S(40), right - vw - S(20) - x)
        local name = G.Fit(entry.name or "Unknown gang", jf(16), maxW)

        if isMyGang then
            draw.SimpleText(name, jf(16), x, h / 2 + S(1), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
            draw.SimpleText("Your gang", jf(13), x, h / 2 + S(2), C.Green, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        else
            draw.SimpleText(name, jf(16), x, h / 2, C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    return row
end

function PANEL:OnRemove()
    hook.Remove("BRS.Hooks.RefreshFullGangLeaderboards", self)
    timer.Remove(self.WaitTimer)
end

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_gangmenu_leaderboards_x", PANEL, "DPanel")

