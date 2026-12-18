-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/gamemaker/vgui/ui_mgm_event.lua
if not (MGM and MGM.Kit and MGM.UIState) then return end

local K = MGM.Kit
local S = K.S
local jf = K.Font
local C = K.C

local kitLabels = { red = "RED TEAM", blue = "BLUE TEAM", solo = "EVENT" }

local modes = {
    { key = "teams", name = "Teams", desc = "Red against Blue, balanced as players join" },
    { key = "ffa", name = "Free for all", desc = "Everyone for themselves" },
}

local setInfo = {
    red = { label = "RED SPAWNS", team = "red" },
    blue = { label = "BLUE SPAWNS", team = "blue" },
    ffa = { label = "EVENT SPAWNS", team = "solo" },
    redrespawn = { label = "RED RESPAWNS" },
    bluerespawn = { label = "BLUE RESPAWNS" },
    ffarespawn = { label = "EVENT RESPAWNS" },
}

local function maxTitle()
    return (MGM.Config and MGM.Config.MaxTitle) or 48
end

local function kitLimit()
    local limits = K.Limits()
    return (limits and tonumber(limits.kit)) or 8
end

local function pointLimit()
    local limits = K.Limits()
    return (limits and tonumber(limits.points)) or 24
end

local function spawnsData()
    return MGM.PanelData and MGM.PanelData.spawns or {}
end

local function setPoints(set)
    local points = spawnsData()[set]
    return istable(points) and points or {}
end

local function baseSpawnCount(mode)
    local n = 0
    for _, set in ipairs(MGM.SpawnSetsForMode(mode)) do
        n = n + #setPoints(set)
    end
    return n
end

local function totalSpawnCount()
    local n = 0
    for _, set in ipairs(MGM.SpawnSetEnum) do
        n = n + #setPoints(set)
    end
    return n
end

local function weaponName(class)
    local stored = weapons.GetStored(class)
    local name = stored and isstring(stored.PrintName) and stored.PrintName or ""
    if name == "" or string.sub(name, 1, 1) == "#" then return class end
    return name
end

local function eventKey(ev)
    if not ev then return "none" end
    return tostring(ev.mode) .. ":" .. tostring(ev.startedAt or 0)
end

local function comma(n)
    return string.Comma(math.floor(tonumber(n) or 0))
end

local KIT = {}

function KIT:Init()
    self.Mode = K.Mode()

    self.Scroll = self:Add("XeninUI.ScrollPanel")
    self.Scroll:Dock(FILL)

    self.EntryRow = self:Add("Panel")
    self.EntryRow:Dock(BOTTOM)
    self.EntryRow:SetTall(S(40))

    self.TeamRow = self:Add("Panel")
    self.TeamRow:Dock(BOTTOM)
    self.TeamRow:SetTall(S(32))
    self.TeamRow:DockMargin(0, S(10), 0, S(8))
    self.TeamRow.Paint = function(s, w, h)
        draw.SimpleText("ADD TO", jf(14), S(2), h / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local teamTabs = K.Tabs(self.TeamRow, {
        { id = "both", label = "Both", wide = S(58) },
        { id = "red", label = "Red", color = K.TeamColor("red"), wide = S(58) },
        { id = "blue", label = "Blue", color = K.TeamColor("blue"), wide = S(58) },
    }, function()
        local team = MGM.UIState.kitTeam
        if team ~= "red" and team ~= "blue" then team = "both" end
        return team
    end, function(id)
        MGM.UIState.kitTeam = id
    end)
    teamTabs:Dock(RIGHT)
    teamTabs:SetWide(teamTabs.ContentWide)

    local add = K.Button(self.EntryRow, "Add", "confirm", function()
        self:AddWeapon()
    end)
    add:Dock(RIGHT)
    add:SetWide(S(72))
    add:DockMargin(S(8), 0, 0, 0)

    self.Entry = K.Entry(self.EntryRow, "Weapon class, for example weapon_crowbar", {
        value = MGM.UIState.weapon,
        onChange = function(v)
            MGM.UIState.weapon = v
        end,
        onEnter = function()
            self:AddWeapon()
        end,
    })
    self.Entry:Dock(FILL)

    self.TeamRow:SetVisible(self.Mode == "teams")
end

function KIT:AddWeapon()
    local class = string.lower(string.Trim(MGM.UIState.weapon or ""))
    if class == "" then
        notification.AddLegacy("Type a weapon class first", NOTIFY_ERROR, 4)
        return
    end

    local team = "solo"
    if self.Mode == "teams" then
        team = MGM.UIState.kitTeam
        if team ~= "red" and team ~= "blue" then team = "both" end
    end

    MGM.AddKit(team, class)
end

function KIT:SyncEntry()
    K.SyncEntry(self.Entry, MGM.UIState.weapon)
end

function KIT:SetMode(mode, force)
    mode = mode == "ffa" and "ffa" or "teams"
    if mode == self.Mode and self.Built and not force then return end
    self.Mode = mode
    if self.TeamRow:IsVisible() ~= (mode == "teams") then
        self.TeamRow:SetVisible(mode == "teams")
        self:InvalidateLayout()
    end
    self:Rebuild()
end

function KIT:Rebuild()
    self.Built = true

    local loadouts = MGM.PanelData and MGM.PanelData.loadouts or {}
    local sets = self.Mode == "teams" and { "red", "blue" } or { "solo" }
    local limit = kitLimit()

    K.Refill(self.Scroll, function(scroll)
        K.Section(scroll, "SPAWN KIT", "Given on every spawn", true)

        for _, key in ipairs(sets) do
            local list = istable(loadouts[key]) and loadouts[key] or {}
            K.Section(scroll, kitLabels[key] or "EVENT", #list .. " of " .. limit, false, K.TeamColor(key))

            if #list == 0 then
                local empty = vgui.Create("Panel", scroll)
                empty:Dock(TOP)
                empty:SetTall(S(30))
                empty.Paint = function(s, w, h)
                    draw.SimpleText("Spawns unarmed", jf(14), S(12), h / 2, C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                end
            end

            for index, class in ipairs(list) do
                self:AddRow(scroll, key, index, class)
            end
        end
    end)
end

function KIT:AddRow(scroll, teamKey, index, class)
    local name = weaponName(class)
    local showClass = name ~= class

    local row = vgui.Create("Panel", scroll)
    row:Dock(TOP)
    row:SetTall(S(40))
    row:DockMargin(0, 0, 0, S(4))
    row:DockPadding(0, S(6), S(6), S(6))

    local remove = K.Button(row, "Remove", "danger", function(b)
        b:Hold(2)
        MGM.SendAction(MGM.Actions.LOADOUTDELETE, function()
            net.WriteUInt(MGM.TeamEnumIndex[teamKey] or 0, 2)
            net.WriteUInt(index, 4)
            net.WriteString(class)
        end)
    end)
    remove:Dock(RIGHT)
    remove:FitWidth(S(24))

    row.Paint = function(s, w, h)
        K.PaintRow(s, w, h, false)

        local x = S(12)
        local maxW = w - x - remove:GetWide() - S(18)
        local nameText = K.Fit(name, jf(15), maxW)
        draw.SimpleText(nameText, jf(15), x, h / 2, C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        if showClass then
            local nw = K.TextW(nameText, jf(15))
            local room = maxW - nw - S(8)
            if room > S(30) then
                draw.SimpleText(K.Fit(class, jf(13), room), jf(13), x + nw + S(8), h / 2, C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
        end
    end
end

vgui.Register("MGM.KitList", KIT, "EditablePanel")

local function vitalLines(rules, settingKey)
    local out = {}
    if istable(rules) then
        if tonumber(rules.all) then out[#out + 1] = { "Everyone", rules.all, C.Body } end
        if tonumber(rules.red) then out[#out + 1] = { "Red", rules.red, K.TeamColor("red") } end
        if tonumber(rules.blue) then out[#out + 1] = { "Blue", rules.blue, K.TeamColor("blue") } end
        if tonumber(rules.solo) then out[#out + 1] = { "Event", rules.solo, K.TeamColor("solo") } end
    end
    if #out == 0 then
        out[1] = { "Default", MGM.GetSetting(settingKey) or 0, C.Muted }
    end
    return out
end

local function infoLine(parent, label, value, col)
    local line = vgui.Create("Panel", parent)
    line:Dock(TOP)
    line:SetTall(math.max(S(28), K.LineH(jf(15)) + S(6)))
    line:DockMargin(0, 0, 0, S(4))
    line.Paint = function(s, w, h)
        draw.RoundedBox(S(6), 0, 0, w, h, C.Row)
        local vw = K.TextW(value, jf(15))
        draw.SimpleText(K.Fit(label, jf(15), w - vw - S(36)), jf(15), S(12), h / 2, col or C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(value, jf(15), w - S(12), h / 2, C.Text, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
    return line
end

local PANEL = {}

function PANEL:Init()
    hook.Add("MGM.PanelUpdated", self, function(s)
        s:Refresh()
    end)
    hook.Add("MGM.ModeChanged", self, function(s)
        s:OnModeChanged()
    end)

    self:Refresh(true)
end

function PANEL:OnSwitchedTo()
    K.SetTab("Event")

    if self.Dirty then
        self:Refresh()
    end

    if IsValid(self.Kit) then self.Kit:SyncEntry() end
    K.SyncEntry(self.TitleEntry, MGM.UIState.title)
end

function PANEL:Refresh(force)
    if not force and not self:IsVisible() then
        self.Dirty = true
        return
    end
    self.Dirty = nil

    local ev = K.Event()
    local key = eventKey(ev)

    if force or key ~= self.BuiltKey then
        self.BuiltKey = key
        K.Wipe(self)
        self.Kit, self.Info, self.TitleEntry = nil, nil, nil

        if ev then
            self:BuildLive(ev)
        else
            self:BuildSetup()
        end
        return
    end

    self:UpdateLists()
end

function PANEL:UpdateLists()
    self:CountTeams()

    if IsValid(self.Kit) then
        local ev = K.Event()
        self.Kit:SetMode(ev and ev.mode or K.Mode(), true)
    end

    if IsValid(self.Info) then
        self:FillInfo()
    end
end

function PANEL:OnModeChanged()
    if K.Event() then return end
    if IsValid(self.Kit) then
        self.Kit:SetMode(K.Mode())
    end
end

function PANEL:CountTeams()
    local counts = { all = 0, red = 0, blue = 0, solo = 0 }
    for _, entry in ipairs(MGM.PanelData and MGM.PanelData.roster or {}) do
        counts.all = counts.all + 1
        if counts[entry.team] then
            counts[entry.team] = counts[entry.team] + 1
        end
    end
    self.Counts = counts
end

function PANEL:SplitCards(leftWide)
    local body = self:Add("Panel")
    body:Dock(FILL)

    local left = K.Card(body)
    left:Dock(LEFT)
    left:DockMargin(0, 0, S(12), 0)

    local right = K.Card(body)
    right:Dock(FILL)

    body.PerformLayout = function(s, w, h)
        local want = leftWide(w)
        if left:GetWide() ~= want then left:SetWide(want) end
    end

    return left, right
end

function PANEL:BuildSetup()
    local st = MGM.UIState

    local header = K.Header(self, "Set up an event", "Name it, pick a mode, place spawns, then start")
    header:AddStat("SPAWNS", function()
        return baseSpawnCount(K.Mode())
    end)

    local left, right = self:SplitCards(function(w)
        return math.max(S(380), math.floor(w * 0.46))
    end)

    local limit = maxTitle()

    K.Section(left, "TITLE", function()
        return #(st.title or "") .. " of " .. limit
    end, true)

    self.TitleEntry = K.Entry(left, "Event title, for example Dodgeball", {
        value = st.title,
        maxLen = limit,
        onChange = function(v)
            st.title = string.sub(v, 1, limit)
        end,
    })
    self.TitleEntry:Dock(TOP)
    self.TitleEntry:SetTall(S(42))

    K.Section(left, "MODE")

    for i, m in ipairs(modes) do
        local row = vgui.Create("DButton", left)
        row:Dock(TOP)
        row:SetTall(S(64))
        row:DockMargin(0, 0, 0, i < #modes and S(8) or 0)
        row:SetText("")
        row.Paint = function(s, w, h)
            local selected = K.Mode() == m.key
            K.PaintRow(s, w, h, selected)

            local tagW = selected and K.TagW("Selected") or 0
            local nameW = w - S(28) - (selected and (tagW + S(8)) or 0)
            draw.SimpleText(K.Fit(m.name, jf(18), nameW), jf(18), S(14), S(12), selected and C.Text or C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            draw.SimpleText(K.Fit(m.desc, jf(14), w - S(28)), jf(14), S(14), S(38), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

            if selected then
                K.Tag(w - S(14) - tagW, S(12), "Selected", C.Accent, true)
            end
        end
        row.DoClick = function()
            if K.Mode() == m.key then return end
            surface.PlaySound("UI/buttonclick.wav")
            K.SetMode(m.key)
        end
    end

    local start = K.Button(left, "Start event", "confirm", function(s)
        if (s.NextClick or 0) > CurTime() then return end
        s.NextClick = CurTime() + 1

        MGM.SendAction(MGM.Actions.CREATE, function()
            net.WriteString(string.sub(string.Trim(st.title or ""), 1, limit))
            net.WriteBool(K.Mode() == "teams")
        end)
    end)
    start:Dock(BOTTOM)
    start:SetTall(S(44))

    local missing = vgui.Create("Panel", left)
    missing:Dock(BOTTOM)
    missing:DockMargin(0, S(10), 0, S(8))
    missing:SetVisible(false)
    missing.Lines = {}
    missing.Paint = function(s, w, h)
        local lh = K.LineH(jf(14))
        for i, line in ipairs(s.Lines) do
            draw.SimpleText(line, jf(14), S(2), (i - 1) * lh, C.Red, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end
    end

    start.Think = function(s)
        local mode = K.Mode()
        local w = s:GetWide()
        if s.DataRef == MGM.PanelData and s.ModeRef == mode and s.MissW == w then return end
        s.DataRef, s.ModeRef, s.MissW = MGM.PanelData, mode, w

        local miss = MGM.MissingSpawnSets(mode, MGM.PanelData and MGM.PanelData.spawns)
        local text = ""
        if #miss > 0 then
            local labels = {}
            for _, set in ipairs(miss) do
                labels[#labels + 1] = (MGM.Config.SpawnSetLabels and MGM.Config.SpawnSetLabels[set]) or set
            end
            text = "Missing: " .. table.concat(labels, ", ")
        end

        missing.Lines = text ~= "" and K.Wrap(text, jf(14), math.max(S(40), w - S(4))) or {}
        missing:SetTall(math.max(1, #missing.Lines) * K.LineH(jf(14)))
        missing:SetVisible(#missing.Lines > 0)

        local want = #miss > 0 and "disabled" or "confirm"
        if s.Kind ~= want then
            s:SetKind(want)
            s:SetLabel(want == "disabled" and "Add spawns first" or "Start event")
        end
    end

    self.Kit = vgui.Create("MGM.KitList", right)
    self.Kit:Dock(FILL)
    self.Kit:SetMode(K.Mode())
end

function PANEL:BuildLive(ev)
    self:CountTeams()
    local teams = ev.mode == "teams"

    local header = K.Header(self, function()
        local e = K.Event()
        return e and e.title or ""
    end, function()
        local e = K.Event()
        if not e then return "" end
        return (e.mode == "teams" and "Teams" or "Free for all") .. ", started " .. os.date("%H:%M", tonumber(e.startedAt) or os.time())
    end)

    header:AddButton("End event", "danger", function()
        local e = K.Event()
        local title = e and e.title or "the event"
        K.Confirm("End event", "End " .. title .. "? Everyone goes back to their job.", "End event", "danger", function()
            MGM.SendAction(MGM.Actions.END)
        end)
    end)

    header:AddButton("Announce", "secondary", function()
        MGM.SendAction(MGM.Actions.ANNOUNCE)
    end)

    local joinsWide = math.max(K.TextW("Lock joins", jf(16)), K.TextW("Open joins", jf(16))) + S(28)
    header:AddButton(function()
        local e = K.Event()
        return (e and e.joinsOpen) and "Lock joins" or "Open joins"
    end, "secondary", function()
        local e = K.Event()
        local open = not (e and e.joinsOpen)
        MGM.SendAction(MGM.Actions.SETJOINS, function()
            net.WriteBool(open)
        end)
    end, joinsWide)

    if teams then
        header:AddButton("Balance", "secondary", function()
            MGM.SendAction(MGM.Actions.BALANCE)
        end)
        header:AddStat("BLUE", function()
            return self.Counts and self.Counts.blue or 0
        end, K.TeamColor("blue"))
        header:AddStat("RED", function()
            return self.Counts and self.Counts.red or 0
        end, K.TeamColor("red"))
    else
        header:AddStat("PLAYERS", function()
            return self.Counts and self.Counts.all or 0
        end)
    end

    local body = self:Add("Panel")
    body:Dock(FILL)

    local info = K.Card(body)
    info:Dock(RIGHT)
    info:DockMargin(S(12), 0, 0, 0)

    local kit = K.Card(body)
    kit:Dock(FILL)

    body.PerformLayout = function(s, w, h)
        local want = math.max(S(260), math.floor(w * 0.34))
        if info:GetWide() ~= want then info:SetWide(want) end
    end

    self.Kit = vgui.Create("MGM.KitList", kit)
    self.Kit:Dock(FILL)
    self.Kit:SetMode(ev.mode)

    self.Info = vgui.Create("XeninUI.ScrollPanel", info)
    self.Info:Dock(FILL)
    self:FillInfo()
end

function PANEL:FillInfo()
    local vitals = MGM.PanelData and MGM.PanelData.vitals
    local hasVitals = istable(vitals)

    K.Refill(self.Info, function(scroll)
        if hasVitals then
            K.Section(scroll, "HEALTH", nil, true)
            for _, line in ipairs(vitalLines(vitals.hp, "spawnhp")) do
                infoLine(scroll, line[1], comma(line[2]), line[3])
            end

            K.Section(scroll, "ARMOR")
            for _, line in ipairs(vitalLines(vitals.armor, "spawnarmor")) do
                infoLine(scroll, line[1], comma(line[2]), line[3])
            end
        end

        K.Section(scroll, "AMMO", nil, not hasVitals)
        local ammo = tonumber(MGM.GetSetting("spawnammo")) or 0
        infoLine(scroll, "Spawn kit", ammo > 0 and (comma(ammo) .. " per weapon") or "Four magazines")
    end)
end

vgui.Register("MGM.TabEvent", PANEL, "EditablePanel")

local SPAWNS = {}

function SPAWNS:Init()
    hook.Add("MGM.PanelUpdated", self, function(s)
        s:Refresh()
    end)
    hook.Add("MGM.ModeChanged", self, function(s)
        s:Refresh()
    end)

    local header = K.Header(self, "Spawn points", "Saved for this map")

    local clearAll = header:AddButton("Clear all", "danger", function()
        K.Confirm("Clear all spawns", "Remove every spawn point on this map?", "Clear all", "danger", function()
            MGM.ClearSpawns(nil)
        end)
    end)
    clearAll.Think = function(s)
        local want = totalSpawnCount() > 0 and "danger" or "disabled"
        if s.Kind ~= want then s:SetKind(want) end
    end

    local markersWide = math.max(K.TextW("Markers on", jf(16)), K.TextW("Markers off", jf(16))) + S(28)
    local markers = header:AddButton(function()
        return MGM.MarkersOn and "Markers on" or "Markers off"
    end, "secondary", function(b)
        MGM.MarkersOn = not MGM.MarkersOn
        b:SetKind(MGM.MarkersOn and "accent" or "secondary")
    end, markersWide)
    markers:SetKind(MGM.MarkersOn and "accent" or "secondary")

    self.ModeBar = K.Tabs(self, {
        { id = "teams", label = "Teams" },
        { id = "ffa", label = "Free for all" },
    }, function()
        return K.Mode()
    end, function(id)
        K.SetMode(id)
    end)
    self.ModeBar:DockMargin(0, 0, 0, S(12))

    self.Scroll = self:Add("XeninUI.ScrollPanel")
    self.Scroll:Dock(FILL)

    self:Refresh(true)
end

function SPAWNS:OnSwitchedTo()
    K.SetTab("Spawns")

    if self.Dirty then
        self:Refresh()
    end
end

function SPAWNS:Refresh(force)
    if not force and not self:IsVisible() then
        self.Dirty = true
        return
    end
    self.Dirty = nil

    local ev = K.Event()
    local mode = ev and ev.mode or K.Mode()

    if self.ModeBar:IsVisible() ~= (ev == nil) then
        self.ModeBar:SetVisible(ev == nil)
        self:InvalidateLayout()
    end

    K.Refill(self.Scroll, function(scroll)
        local grid = vgui.Create("Panel", scroll)
        grid:Dock(TOP)
        grid.Cards = {}

        for _, set in ipairs(MGM.SpawnTabSets(mode)) do
            grid.Cards[#grid.Cards + 1] = self:BuildSetCard(grid, set)
        end

        grid.PerformLayout = function(s, w, h)
            local gap = S(12)
            local cols = w >= S(640) and 2 or 1
            local cw = math.floor((w - gap * (cols - 1)) / cols)
            local y = 0

            for i = 1, #s.Cards, cols do
                local rowH = 0
                for c = 0, cols - 1 do
                    local card = s.Cards[i + c]
                    if card then rowH = math.max(rowH, card.NeededTall()) end
                end
                for c = 0, cols - 1 do
                    local card = s.Cards[i + c]
                    if card then
                        card:SetPos(c * (cw + gap), y)
                        card:SetSize(c == cols - 1 and (w - c * (cw + gap)) or cw, rowH)
                    end
                end
                y = y + rowH + gap
            end

            local total = math.max(0, y - gap)
            if s:GetTall() ~= total then s:SetTall(total) end
        end
    end)
end

function SPAWNS:BuildSetCard(parent, set)
    local info = setInfo[set] or { label = string.upper(set) }
    local base = info.team ~= nil
    local points = setPoints(set)
    local count = #points
    local enum = MGM.SpawnSetIndex[set] or 0
    local pad = S(12)

    local card = K.Card(parent, pad)

    local emptyTall = math.max(S(56), K.LineH(jf(15)) + K.LineH(jf(13)) + S(14))

    card.NeededTall = function()
        local h = pad * 2 + S(22) + S(4) + S(30) + S(10)
        if count > 0 then
            h = h + count * (S(36) + S(4))
        else
            h = h + emptyTall
        end
        return h
    end

    K.Section(card, info.label, count .. " of " .. pointLimit(), true, base and K.TeamColor(info.team) or C.Muted)

    local bar = vgui.Create("Panel", card)
    bar:Dock(TOP)
    bar:SetTall(S(30))
    bar:DockMargin(0, 0, 0, S(10))

    local addHere = K.Button(bar, "Add here", "secondary", function()
        MGM.SendAction(MGM.Actions.SPAWNADD, function()
            net.WriteUInt(enum, 3)
        end)
    end)
    addHere:Dock(LEFT)
    addHere:FitWidth(S(28))

    local clear = K.Button(bar, "Clear", count > 0 and "danger" or "disabled", function()
        local text = count == 1 and "Remove the only point in this set?" or ("Remove all " .. count .. " points in this set?")
        K.Confirm("Clear spawns", text, "Clear", "danger", function()
            MGM.ClearSpawns(set)
        end)
    end)
    clear:Dock(RIGHT)
    clear:FitWidth(S(28))

    if count == 0 then
        local title = base and "No points yet" or "Optional"
        local sub = base and "Stand where players should appear and press Add here" or "Players who die respawn at the spawns above"
        local empty = vgui.Create("Panel", card)
        empty:Dock(TOP)
        empty:SetTall(emptyTall)
        empty.Paint = function(s, w, h)
            draw.RoundedBox(S(6), 0, 0, w, h, XeninUI.Theme.Background)
            draw.SimpleText(K.Fit(title, jf(15), w - S(16)), jf(15), w / 2, h / 2, C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
            draw.SimpleText(K.Fit(sub, jf(13), w - S(16)), jf(13), w / 2, h / 2 + S(2), C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
        end
        return card
    end

    local removers = {}

    for i, pos in ipairs(points) do
        local posText = isvector(pos) and string.format("%d, %d, %d", math.Round(pos.x), math.Round(pos.y), math.Round(pos.z)) or ""
        local label = "Point " .. i

        local row = vgui.Create("Panel", card)
        row:Dock(TOP)
        row:SetTall(S(36))
        row:DockMargin(0, 0, 0, S(4))
        row:DockPadding(0, S(4), S(4), S(4))

        local remove = K.Button(row, "Remove", "danger", function()
            for _, b in ipairs(removers) do
                if IsValid(b) then b:Hold(2) end
            end
            MGM.SendAction(MGM.Actions.SPAWNDELETE, function()
                net.WriteUInt(enum, 3)
                net.WriteUInt(i, 8)
            end)
        end)
        remove:Dock(RIGHT)
        remove:FitWidth(S(24))
        removers[#removers + 1] = remove

        local go = K.Button(row, "Go to", "raised", function()
            MGM.SendAction(MGM.Actions.SPAWNGOTO, function()
                net.WriteUInt(enum, 3)
                net.WriteUInt(i, 8)
            end)
        end)
        go:Dock(RIGHT)
        go:DockMargin(0, 0, S(6), 0)
        go:FitWidth(S(24))

        row.Paint = function(s, w, h)
            K.PaintRow(s, w, h, false)

            local x = S(12)
            local right = remove:GetWide() + go:GetWide() + S(6) + S(4) + S(12)
            draw.SimpleText(label, jf(15), x, h / 2, C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

            local lw = K.TextW(label, jf(15))
            local room = w - x - lw - S(10) - right
            if room > S(30) and posText ~= "" then
                draw.SimpleText(K.Fit(posText, jf(13), room), jf(13), x + lw + S(10), h / 2, C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
        end
    end

    return card
end

vgui.Register("MGM.TabSpawns", SPAWNS, "EditablePanel")

