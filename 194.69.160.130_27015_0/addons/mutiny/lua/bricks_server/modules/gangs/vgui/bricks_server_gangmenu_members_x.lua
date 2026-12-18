-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/gangs/vgui/bricks_server_gangmenu_members_x.lua
local PANEL = {}

local lastSelected
local posCache, posAt, posGang = {}, 0, nil

local function GUI()
    return BRICKS_SERVER.GangUI
end

local function IsOpen(gang)
    return tonumber(gang and gang.JoinOpen) == 1
end

local function Online(steamID)
    local ply = player.GetBySteamID(steamID)

    return IsValid(ply) and ply or nil
end

local function Positions(gang)
    local now = RealTime()
    if posGang == gang and now - posAt < 0.25 then return posCache end

    posAt, posGang = now, gang

    local out = {}
    local byNick
    local lp = LocalPlayer()

    for _, ply in ipairs(player.GetHumans()) do
        local sid = ply:SteamID()
        if not (gang.Members and gang.Members[sid]) then continue end

        if ply == lp or not ply:IsDormant() then
            out[sid] = ply:GetPos()
        else
            if not byNick then
                byNick = {}

                if MutinyMap and MutinyMap.Blips and MutinyMap.Blips.Iterate then
                    MutinyMap.Blips.Iterate(function(e)
                        if (e.kind == "gang" or e.kind == "party") and isstring(e.label) then
                            byNick[e.label] = Vector(e.x, e.y, e.z)
                        end
                    end)
                end
            end

            out[sid] = byNick[ply:Nick()]
        end
    end

    posCache = out

    return out
end

local function Area(pos)
    if not pos or not MutinyMap or not MutinyMap.AreaName then return nil end

    local name = MutinyMap.AreaName(pos)

    return isstring(name) and name ~= "" and name or nil
end

local function JobName(ply)
    local job = ply.getDarkRPVar and ply:getDarkRPVar("job")
    if isstring(job) and job ~= "" then return job end

    return team.GetName(ply:Team())
end

local function Contributed(gangID, steamID)
    local cache = (BRS_GANG_CONTRIB_LEADERBOARD or {})[gangID]
    if not cache then return nil, "Loading" end

    local list = cache.alltime or {}
    for _, row in ipairs(list) do
        if row.steamID == steamID then return tonumber(row.total) or 0 end
    end

    if #list >= 25 then return nil, "Outside top 25" end

    return 0
end

function PANEL:Init()
end

function PANEL:OnlineCount(gang)
    local online = 0
    for steamID in pairs(gang.Members or {}) do
        if Online(steamID) then online = online + 1 end
    end

    return online
end

function PANEL:BuildJoinCode(gang)
    local G = GUI()
    local S, jf, C = G.S, G.Font, G.C

    local card = vgui.Create("Panel", self)
    card:Dock(TOP)
    card:SetTall(S(76))
    card:DockMargin(0, 0, 0, S(10))
    card:DockPadding(S(16), S(20), S(16), S(20))
    card.Paint = function(s, w, h)
        G.PaintCard(w, h)

        local g = G.Gang() or gang
        local code = tostring(g.JoinCode or "")
        local left = S(16)

        local reserve = S(16)
        for _, child in ipairs(s:GetChildren()) do
            if child:IsVisible() and child:GetDock() == RIGHT then
                reserve = math.max(reserve, w - child:GetX() + S(20))
            end
        end

        G.Kick("Join code", left, S(12))

        local codeW = G.Num(code ~= "" and code or "Generating...", jf(24), left, S(31), code ~= "" and C.Text or C.Faint)

        local x = left + codeW + S(18)
        local maxW = w - reserve - x
        if maxW > S(40) then
            local line = IsOpen(g) and "Anyone with this code joins instantly" or "This code sends a request your leaders accept"
            draw.SimpleText(G.Fit(line, jf(14), maxW), jf(14), x, S(31) + S(14), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    local copy = G.Button(card, "Copy", "secondary", function()
        local code = tostring((G.Gang() or gang).JoinCode or "")
        if code == "" then return end

        SetClipboardText(code)
        notification.AddLegacy("Join code copied", NOTIFY_GENERIC, 3)
    end)
    copy:Dock(RIGHT)
    copy:DockMargin(S(8), 0, 0, 0)
    copy:SetWide(S(96))

    if G.Can("EditSettings") then
        local reset = G.Button(card, "New code", "secondary", function()
            G.Confirm("New join code", "Make a new join code? The old one stops working straight away.", "Make new code", "confirm", function()
                net.Start("BRS.Net.GangResetJoinCode")
                net.SendToServer()
            end)
        end)
        reset:Dock(RIGHT)
        reset:DockMargin(S(8), 0, 0, 0)
        reset:FitWidth()

        local mode = G.Button(card, function()
            return IsOpen(G.Gang() or gang) and "Ask first" or "Make it open"
        end, "secondary", function()
            net.Start("BRS.Net.GangSetJoinOpen")
                net.WriteBool(not IsOpen(G.Gang() or gang))
            net.SendToServer()
        end)
        mode:Dock(RIGHT)
        mode:DockMargin(S(8), 0, 0, 0)
        mode:SetWide(math.max(G.TextW("Ask first", jf(16)), G.TextW("Make it open", jf(16))) + S(36))
    end

    if tostring(gang.JoinCode or "") == "" then
        net.Start("BRS.Net.GangRequestJoinCode")
        net.SendToServer()
    end
end

function PANEL:Select(steamID)
    self.Selected = steamID
    lastSelected = steamID

    if IsValid(self.AvatarHolder) then
        self.AvatarHolder:Clear()

        local G = GUI()
        local avatar = G.Avatar(self.AvatarHolder, steamID, G.S(56), G.CardCol())
        avatar:SetPos(0, 0)
    end

    self:BuildActions()
end

function PANEL:BuildList()
    local G = GUI()
    local S, jf, C = G.S, G.Font, G.C

    local list = self.List
    if not IsValid(list) then return end
    list:Clear()

    local gang = G.Gang()
    if not gang then return end

    local filter = string.lower(string.Trim(IsValid(self.Search) and self.Search:GetText() or ""))
    local online, offline = {}, {}

    for steamID, member in pairs(gang.Members or {}) do
        local name = G.MemberName(gang, steamID)
        if filter ~= "" and not string.find(string.lower(name), filter, 1, true) and not string.find(string.lower(tostring(member[1] or "")), filter, 1, true) then continue end

        local entry = { steamID = steamID, name = name, role = tonumber(member[2]) or 0, seen = tonumber(member[3]) }
        if Online(steamID) then
            online[#online + 1] = entry
        else
            offline[#offline + 1] = entry
        end
    end

    local low = self.SortLow
    local function Sort(a, b)
        if a.role ~= b.role then
            if low then return a.role > b.role end
            return a.role < b.role
        end

        return string.lower(a.name) < string.lower(b.name)
    end
    table.sort(online, Sort)
    table.sort(offline, Sort)

    local first = true
    local function Section(title, items)
        if #items == 0 then return end

        G.Section(list, title, tostring(#items), first):DockMargin(0, first and 0 or S(10), S(6), S(4))
        first = false

        for _, entry in ipairs(items) do
            self:AddRow(gang, entry)
        end
    end

    Section("Online", online)
    Section("Offline", offline)

    if first then
        G.Empty(list, filter ~= "" and "No members match" or "No members yet", nil, S(140))
    end
end

function PANEL:AddRow(gang, entry)
    local G = GUI()
    local S, jf, C = G.S, G.Font, G.C
    local steamID = entry.steamID

    local roleName, roleCol = G.Role(gang, entry.role, steamID)

    local row = vgui.Create("DButton")
    self.List:Add(row)
    row:Dock(TOP)
    row:SetTall(S(56))
    row:DockMargin(0, 0, S(6), S(6))
    row:SetText("")

    local avatar = G.Avatar(row, steamID, S(38), C.Row)
    avatar:SetPos(S(9), S(9))

    row.Paint = function(s, w, h)
        local sel = self.Selected == steamID
        G.PaintRow(s, w, h, sel)

        local ply = Online(steamID)
        local status, statusCol

        if ply then
            local g = G.Gang() or gang
            status = Area(Positions(g)[steamID]) or "Online"
            statusCol = C.Green
        elseif entry.seen and entry.seen > 0 then
            status, statusCol = G.Ago(os.time() - entry.seen), C.Faint
        else
            status, statusCol = "Offline", C.Faint
        end

        status = G.Fit(status, jf(13), math.floor(w * 0.4))
        local sw = G.TextW(status, jf(13))
        draw.SimpleText(status, jf(13), w - S(12), h / 2, statusCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

        local x = S(58)
        local maxW = math.max(S(40), w - x - sw - S(24))

        draw.SimpleText(G.Fit(ply and ply:Nick() or entry.name, jf(16), maxW), jf(16), x, h / 2 + S(1), sel and C.Text or C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
        draw.SimpleText(G.Fit(roleName, jf(13), maxW), jf(13), x, h / 2 + S(3), roleCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end

    row.DoClick = function()
        if self.Selected == steamID then return end

        surface.PlaySound("UI/buttonclick.wav")
        self:Select(steamID)
    end

    row.DoRightClick = function()
        G.MemberActions(G.Gang() or gang, steamID)
    end
end

function PANEL:BuildActions()
    local G = GUI()
    local S = G.S

    local bar = self.Actions
    if not IsValid(bar) then return end
    bar:Clear()

    local gang = G.Gang()
    local steamID = self.Selected
    if not gang or not steamID or not (gang.Members and gang.Members[steamID]) then return end

    local isSelf = steamID == LocalPlayer():SteamID()

    local profile = G.Button(bar, "Steam profile", "secondary", function()
        gui.OpenURL("https://steamcommunity.com/profiles/" .. util.SteamIDTo64(steamID))
    end)
    profile:Dock(RIGHT)
    profile:FitWidth()

    if not isSelf then
        local waypoint = G.Button(bar, "Set waypoint", "confirm", function()
            local pos = Positions(G.Gang() or gang)[steamID]
            if not pos or not MutinyMap or not MutinyMap.SetWaypoint then return end

            MutinyMap.SetWaypoint(pos, G.MemberName(gang, steamID))
        end)
        waypoint:Dock(LEFT)
        waypoint:SetWide(S(170))
        waypoint:DockMargin(0, 0, S(8), 0)
        waypoint.Think = function(s)
            local ok = Online(steamID) and Positions(G.Gang() or gang)[steamID] and MutinyMap and MutinyMap.SetWaypoint
            local kind = ok and "confirm" or "disabled"
            local label = ok and "Set waypoint" or (Online(steamID) and "Location unknown" or "Offline")

            if s.Kind ~= kind then s:SetKind(kind) end
            if s.Label ~= label then s.Label = label end
        end
    end

    if G.CanManage(gang, steamID, "ChangePlayerRoles") then
        local rank = G.Button(bar, "Change rank", "secondary", function()
            G.ChangeRankMenu(G.Gang() or gang, steamID)
        end)
        rank:Dock(LEFT)
        rank:FitWidth()
        rank:DockMargin(0, 0, S(8), 0)
    end

    if G.CanManage(gang, steamID, "KickPlayers") then
        local kick = G.Button(bar, "Kick", "danger", function()
            G.KickMember(G.Gang() or gang, steamID)
        end)
        kick:Dock(LEFT)
        kick:SetWide(S(100))
    end
end

function PANEL:BuildDetail(parent)
    local G = GUI()
    local S, jf, C = G.S, G.Font, G.C

    local detail = vgui.Create("Panel", parent)
    detail:Dock(BOTTOM)
    detail:SetTall(S(176))

    local actions = vgui.Create("Panel", detail)
    actions:Dock(BOTTOM)
    actions:SetTall(S(40))
    self.Actions = actions

    local holder = vgui.Create("Panel", detail)
    holder:SetPos(0, 0)
    holder:SetSize(S(56), S(56))
    holder:SetMouseInputEnabled(false)
    self.AvatarHolder = holder

    detail.Paint = function(s, w, h)
        local gang = G.Gang()
        local steamID = self.Selected
        if not gang or not steamID then return end

        local member = gang.Members and gang.Members[steamID]
        if not member then
            draw.SimpleText("Pick a member", jf(16), w / 2, S(60), C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            return
        end

        local ply = Online(steamID)
        local x = S(56) + S(14)
        local roleName, roleCol = G.Role(gang, member[2], steamID)

        draw.SimpleText(G.Fit(ply and ply:Nick() or G.MemberName(gang, steamID), jf(20), w - x), jf(20), x, S(14), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(G.Fit(roleName, jf(14), w - x), jf(14), x, S(40), roleCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local status, statusCol
        if ply then
            local area = Area(Positions(gang)[steamID])
            local job = JobName(ply)
            status = "Online" .. (area and (" in " .. area) or "") .. ((job and job ~= "") and (", " .. job) or "")
            statusCol = C.Green
        elseif tonumber(member[3]) and tonumber(member[3]) > 0 then
            status, statusCol = "Last seen " .. G.Ago(os.time() - tonumber(member[3])), C.Muted
        else
            status, statusCol = "Offline", C.Muted
        end

        draw.SimpleText(G.Fit(status, jf(14), w - S(4)), jf(14), 0, S(74), statusCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local contrib = (gang.MemberContributions or {})[steamID] or {}
        local given, note = Contributed(LocalPlayer():GetGangID(), steamID)

        local stats = {
            { "Contributed", given and G.Money(given) or note, given and C.Green or C.Faint },
            { "Turf tax paid", G.Money(tonumber(contrib.taxPaid) or 0), C.Body },
            { "Flags captured", tostring(tonumber(contrib.captures) or 0), C.Body },
        }

        local colW = math.floor(w / #stats)
        for i, stat in ipairs(stats) do
            local sx = (i - 1) * colW
            G.Kick(stat[1], sx, S(94))
            G.Num(G.Fit(stat[2], jf(18), colW - S(12)), jf(18), sx, S(112), stat[3])
        end
    end

    return detail
end

function PANEL:FillPanel()
    local G = GUI()
    local S, jf = G.S, G.Font
    local page = self

    G.Page(self)
    self.List = nil
    self.Actions = nil
    self.AvatarHolder = nil

    local gang = G.Gang()
    if not gang then return end

    self.SortLow = self.SortLow or false

    local header = G.Header(self, "Members", function()
        local g = G.Gang() or gang
        local total = table.Count(g.Members or {})

        return total .. (total == 1 and " member, " or " members, ") .. page:OnlineCount(g) .. " online"
    end)

    header:AddButton(function()
        return page.SortLow and "Lowest rank first" or "Highest rank first"
    end, "secondary", function()
        page.SortLow = not page.SortLow
        page:BuildList()
    end, math.max(G.TextW("Highest rank first", jf(16)), G.TextW("Lowest rank first", jf(16))) + S(36))

    local search = G.Entry(header, "Search members...", jf(15), function()
        if IsValid(page) then page:BuildList() end
    end)
    search:Dock(RIGHT)
    search:DockMargin(S(8), 0, 0, 0)
    search:SetWide(S(220))
    self.Search = search

    if G.Can("InvitePlayers") then
        self:BuildJoinCode(gang)
    end

    local body = vgui.Create("Panel", self)
    body:Dock(FILL)

    local left = G.Card(body)
    left:Dock(LEFT)
    left:DockMargin(0, 0, S(10), 0)
    left:DockPadding(S(12), S(12), S(6), S(12))

    self.List = G.Scroll(left)

    local right = G.Card(body)
    right:Dock(FILL)

    body.PerformLayout = function(s, w, h)
        left:SetWide(math.Clamp(math.floor(w * 0.36), S(300), S(400)))
    end

    self:BuildDetail(right)

    local map = G.MapView(right, {
        id = "members",
        span = 5000,
        focus = function()
            local g = G.Gang()
            if not g or not page.Selected or not Online(page.Selected) then return nil end

            return Positions(g)[page.Selected]
        end,
        markers = function()
            local g = G.Gang()
            if not g then return {} end

            local out = {}
            local me = LocalPlayer():SteamID()

            for steamID, pos in pairs(Positions(g)) do
                if steamID ~= me and pos then
                    local ply = Online(steamID)
                    out[#out + 1] = {
                        key = steamID,
                        pos = pos,
                        color = G.C.Green,
                        label = ply and ply:Nick() or G.MemberName(g, steamID),
                        selected = steamID == page.Selected,
                    }
                end
            end

            return out
        end,
        onPick = function(steamID)
            if steamID == page.Selected then return end

            surface.PlaySound("UI/buttonclick.wav")
            page:Select(steamID)
        end,
    })
    map:Dock(FILL)
    map:DockMargin(0, 0, 0, S(12))

    local want = lastSelected
    if not (want and gang.Members and gang.Members[want]) then
        want = LocalPlayer():SteamID()
    end

    self:BuildList()
    self:Select(want)

    if BRICKS_SERVER.Func.RequestGangContributionLeaderboard then
        BRICKS_SERVER.Func.RequestGangContributionLeaderboard()
    end
end

function PANEL:Think()
    if not IsValid(self.List) then return end
    if (self.NextCheck or 0) > RealTime() then return end
    self.NextCheck = RealTime() + 2

    local gang = GUI().Gang()
    if not gang then return end

    local online = {}
    for steamID in pairs(gang.Members or {}) do
        if Online(steamID) then online[#online + 1] = steamID end
    end
    table.sort(online)

    local sig = table.concat(online, ",")
    if self.OnlineSig and self.OnlineSig ~= sig then
        self:BuildList()
    end
    self.OnlineSig = sig
end

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_gangmenu_members_x", PANEL, "DPanel")

