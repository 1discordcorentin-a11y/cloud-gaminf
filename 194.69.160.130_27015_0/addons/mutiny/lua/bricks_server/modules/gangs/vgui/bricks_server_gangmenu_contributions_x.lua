-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/gangs/vgui/bricks_server_gangmenu_contributions_x.lua
local PANEL = {}

local TEAL = Color(80, 200, 180)

local TABS = {
    { id = "deposits",    label = "Deposits",      hint = "Money paid into the gang vault" },
    { id = "withdrawals", label = "Withdrawals",   hint = "Money taken from the gang vault" },
    { id = "tax",         label = "Turf tax",      hint = "Turf tax each member has paid" },
    { id = "captures",    label = "Flag captures", hint = "Territory flags each member captured" },
    { id = "leaderboard", label = "Contributors",  hint = "Top contributors over time" },
}

local PERIODS = {
    { id = "weekly",  label = "Weekly" },
    { id = "monthly", label = "Monthly" },
    { id = "alltime", label = "All time" },
}

local CAPTURE_PERIODS = {
    { id = "alltime", label = "All time", hint = "Territory flags each member captured" },
    { id = "daily",   label = "Daily",    hint = "Flags captured since midnight" },
    { id = "weekly",  label = "Weekly",   hint = "Flags captured so far this week" },
    { id = "monthly", label = "Monthly",  hint = "Flags captured so far this month" },
}

local function GUI()
    return BRICKS_SERVER.GangUI
end

local function RankColor(rank)
    local C = GUI().C

    if rank == 1 then return C.Gold end
    if rank == 2 then return C.Silver end
    if rank == 3 then return C.Bronze end

    return C.Faint
end

local function MemberSub(gangTable, steamID)
    local member = gangTable.Members and gangTable.Members[steamID]
    if not member then return "Former member" end

    return (GUI().Role(gangTable, member[2]))
end

local function Row(scroll, gangTable, steamID, opts)
    local G = GUI()
    local S, jf, C = G.S, G.Font, G.C

    local row = vgui.Create("Panel")
    scroll:Add(row)
    row:Dock(TOP)
    row:DockMargin(0, 0, S(6), S(6))
    row:SetTall(S(56))

    local rank = opts.rank
    local rankW = rank and S(40) or 0
    local nameX = S(12) + rankW + S(36) + S(12)
    local value = opts.value or ""
    local valueCol = opts.valueColor or C.Body
    local sub = opts.sub

    local avatar = G.Avatar(row, steamID, S(36), C.Row)
    avatar:SetPos(S(12) + rankW, S(10))

    row.Paint = function(s, w, h)
        G.PaintRow(s, w, h, false, false)

        if rank then
            G.Num("#" .. rank, jf(16), S(14), h / 2, RankColor(rank), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        local vw = G.Num(value, jf(16), w - S(14), h / 2, valueCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        local maxW = math.max(S(40), w - nameX - vw - S(28))
        local name = G.Fit(G.MemberName(gangTable, steamID), jf(16), maxW)

        if sub and sub ~= "" then
            draw.SimpleText(name, jf(16), nameX, h / 2 + S(1), C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
            draw.SimpleText(G.Fit(sub, jf(13), maxW), jf(13), nameX, h / 2 + S(2), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        else
            draw.SimpleText(name, jf(16), nameX, h / 2, C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    return row
end

function PANEL:Init()
    self.activeTab = "deposits"
end

function PANEL:ActiveHint()
    local hint = ""

    for _, t in ipairs(TABS) do
        if t.id == self.activeTab then
            hint = t.hint
            break
        end
    end

    if self.activeTab == "captures" then
        for _, p in ipairs(CAPTURE_PERIODS) do
            if p.id == (self.capturePeriod or "alltime") then
                hint = p.hint
                break
            end
        end
    end

    return hint
end

function PANEL:BuildLeaderboard()
    local G = GUI()
    local S = G.S

    self.leaderPeriod = self.leaderPeriod or "weekly"

    local periods = G.Tabs(self.content, PERIODS, function() return self.leaderPeriod end, function(id)
        self.leaderPeriod = id
        self:FillLeaderboardRows()
    end, S(30))
    periods:DockMargin(0, 0, S(6), S(10))

    self.leaderScroll = G.Scroll(self.content)

    self:FillLeaderboardRows()

    if BRICKS_SERVER.Func.RequestGangContributionLeaderboard then
        BRICKS_SERVER.Func.RequestGangContributionLeaderboard()
    end
end

function PANEL:FillLeaderboardRows()
    if not IsValid(self.leaderScroll) then return end
    self.leaderScroll:Clear()

    local gangTable = self.gangTable
    if not gangTable then return end

    local G = GUI()

    local cache = (BRS_GANG_CONTRIB_LEADERBOARD or {})[LocalPlayer():GetGangID()]
    if not cache then
        G.Empty(self.leaderScroll, "Loading contributors", "Fetching the latest totals")
        return
    end

    local list = cache[self.leaderPeriod] or {}
    if #list == 0 then
        G.Empty(self.leaderScroll, "No contributions yet", "Deposits and turf tax will rank here")
        return
    end

    for rank, v in ipairs(list) do
        Row(self.leaderScroll, gangTable, v.steamID, {
            rank = rank,
            value = DarkRP.formatMoney(v.total or 0),
            valueColor = TEAL,
            sub = MemberSub(gangTable, v.steamID),
        })
    end
end

function PANEL:BuildCaptures()
    local G = GUI()
    local S = G.S

    self.capturePeriod = self.capturePeriod or "alltime"

    local periods = G.Tabs(self.content, CAPTURE_PERIODS, function() return self.capturePeriod end, function(id)
        self.capturePeriod = id
        self:FillCaptureRows()
    end, S(30))
    periods:DockMargin(0, 0, S(6), S(10))

    self.captureScroll = G.Scroll(self.content)

    self:FillCaptureRows()

    if BRICKS_SERVER.Func.RequestGangContributionLeaderboard then
        BRICKS_SERVER.Func.RequestGangContributionLeaderboard()
    end
end

function PANEL:FillCaptureRows()
    if not IsValid(self.captureScroll) then return end
    self.captureScroll:Clear()

    local gangTable = self.gangTable
    if not gangTable then return end

    local G = GUI()

    local period = self.capturePeriod or "alltime"
    local list = {}

    if period == "alltime" then
        for steamID, data in pairs(gangTable.MemberContributions or {}) do
            local val = (data and data.captures) or 0
            if val > 0 then list[#list + 1] = { steamID = steamID, val = val } end
        end
        table.sort(list, function(a, b) return a.val > b.val end)
    else
        local cache = ((BRS_GANG_CONTRIB_LEADERBOARD or {})[LocalPlayer():GetGangID()] or {}).captures
        if not cache then
            G.Empty(self.captureScroll, "Loading captures", "Fetching the latest totals")
            return
        end

        for _, v in ipairs(cache[period] or {}) do
            list[#list + 1] = { steamID = v.steamID, val = v.total or 0 }
        end
    end

    if #list == 0 then
        if period == "alltime" then
            G.Empty(self.captureScroll, "No flags captured yet", "Capture a territory flag to rank here")
        else
            G.Empty(self.captureScroll, "No flags captured yet", "Nothing has been captured in this period")
        end
        return
    end

    for rank, v in ipairs(list) do
        Row(self.captureScroll, gangTable, v.steamID, {
            rank = rank,
            value = v.val .. (v.val == 1 and " capture" or " captures"),
            valueColor = G.C.Gold,
            sub = MemberSub(gangTable, v.steamID),
        })
    end
end

function PANEL:BuildContent()
    if not IsValid(self.content) then return end
    self.content:Clear()

    local gangTable = self.gangTable
    if not gangTable then return end

    if self.activeTab == "leaderboard" then
        self:BuildLeaderboard()
        return
    end

    if self.activeTab == "captures" then
        self:BuildCaptures()
        return
    end

    local G = GUI()
    local C = G.C

    local scroll = G.Scroll(self.content)
    local tab = self.activeTab

    if tab == "deposits" or tab == "withdrawals" then
        local wantType = tab == "deposits" and "deposit" or "withdraw"
        local sign = tab == "deposits" and "+" or "-"
        local col = tab == "deposits" and C.Green or C.Red

        local list = {}
        for _, v in ipairs(gangTable.Transactions or {}) do
            if v.type == wantType then list[#list + 1] = v end
        end

        if #list == 0 then
            G.Empty(scroll, "No " .. tab .. " yet", "Vault activity will appear here")
        else
            for _, v in ipairs(list) do
                Row(scroll, gangTable, v.steamID, {
                    sub = G.Ago(os.time() - (v.time or os.time())),
                    value = sign .. DarkRP.formatMoney(v.amount or 0),
                    valueColor = col,
                })
            end
        end
    else
        local list = {}
        for steamID, data in pairs(gangTable.MemberContributions or {}) do
            local val = (data and data.taxPaid) or 0
            if val > 0 then list[#list + 1] = { steamID = steamID, val = val } end
        end
        table.sort(list, function(a, b) return a.val > b.val end)

        if #list == 0 then
            G.Empty(scroll, "No turf tax paid yet", "Members pay tax while holding territory")
        else
            for rank, v in ipairs(list) do
                Row(scroll, gangTable, v.steamID, {
                    rank = rank,
                    value = DarkRP.formatMoney(v.val),
                    valueColor = C.Blue,
                    sub = MemberSub(gangTable, v.steamID),
                })
            end
        end
    end
end

function PANEL:FillPanel()
    local G = GUI()
    local S = G.S

    G.Page(self)

    local gangTable = (BRICKS_SERVER_GANGS or {})[LocalPlayer():GetGangID()]
    if not gangTable then return end
    self.gangTable = gangTable

    G.Header(self, "Contributions", function()
        return self:ActiveHint()
    end)

    local tabs = G.Tabs(self, TABS, function() return self.activeTab end, function(id)
        self.activeTab = id
        self:BuildContent()
    end)
    tabs:DockMargin(0, 0, 0, S(10))

    self.content = G.Card(self)
    self.content:Dock(FILL)
    self.content:DockPadding(S(12), S(12), S(6), S(12))

    self:BuildContent()

    hook.Add("BRS.Hooks.RefreshGang", self, function(self2, valuesChanged)
        if not IsValid(self2) then
            hook.Remove("BRS.Hooks.RefreshGang", self2)
            return
        end
        if not valuesChanged or valuesChanged.Transactions or valuesChanged.MemberContributions or valuesChanged.Members then
            self2:FillPanel()
        end
    end)

    hook.Add("BRS.Hooks.RefreshGangContributionLeaderboard", self, function(self2)
        if not IsValid(self2) then
            hook.Remove("BRS.Hooks.RefreshGangContributionLeaderboard", self2)
            return
        end
        if self2.activeTab == "leaderboard" then
            self2:FillLeaderboardRows()
        elseif self2.activeTab == "captures" then
            self2:FillCaptureRows()
        end
    end)
end

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_gangmenu_contributions_x", PANEL, "DPanel")

