-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/gamemaker/vgui/ui_mgm_roster.lua
if not (MGM and MGM.Kit and MGM.UIState) then return end

local K = MGM.Kit
local S = K.S
local jf = K.Font
local C = K.C

local teamOrderList = { "red", "blue", "solo" }
local groupLabels = { red = "RED TEAM", blue = "BLUE TEAM", solo = "EVENT" }

local function plural(n, word)
    return n .. " " .. word .. (n == 1 and "" or "s")
end

local function teamLabel(key)
    local labels = MGM.Config and MGM.Config.TeamLabels
    return (labels and labels[key]) or key
end

local function groupPlayers(players)
    local groups = {}
    for _, entry in ipairs(players or {}) do
        local key = entry.team or "solo"
        groups[key] = groups[key] or {}
        table.insert(groups[key], entry)
    end
    for _, group in pairs(groups) do
        table.sort(group, function(a, b)
            return string.lower(a.name or "") < string.lower(b.name or "")
        end)
    end
    return groups
end

local function exportLines(title, players, teamKey, when)
    local name = (isstring(title) and title ~= "") and title or "Event"
    local lines = { "MUTINY event roster, " .. name .. ", " .. os.date("%Y-%m-%d %H:%M", tonumber(when) or os.time()) }

    local groups = groupPlayers(players)
    for _, key in ipairs(teamOrderList) do
        local group = groups[key]
        if group and #group > 0 and (not teamKey or teamKey == key) then
            lines[#lines + 1] = ""
            lines[#lines + 1] = teamLabel(key) .. " (" .. #group .. ")"
            for _, entry in ipairs(group) do
                lines[#lines + 1] = (entry.name or "?") .. ", " .. (entry.sid or "?")
            end
        end
    end

    return table.concat(lines, "\n")
end

local function copy(text, what)
    SetClipboardText(text)
    notification.AddLegacy(what .. " copied", NOTIFY_GENERIC, 3)
end

local PANEL = {}

function PANEL:Init()
    hook.Add("MGM.PanelUpdated", self, function(s)
        s:Refresh()
    end)

    self:Refresh(true)
end

function PANEL:OnSwitchedTo()
    K.SetTab("Roster")

    if self.Dirty then
        self:Refresh()
    end
end

function PANEL:Refresh(force)
    if not force and not self:IsVisible() then
        self.Dirty = true
        return
    end
    self.Dirty = nil

    local ev = K.Event()
    local key = ev and ("event:" .. tostring(ev.startedAt or 0)) or "none"

    if force or key ~= self.BuiltKey or not IsValid(self.Scroll) then
        self.BuiltKey = key
        K.Wipe(self)

        local header = K.Header(self, "Roster", function()
            local e = K.Event()
            if not e then return "Recent events are kept below" end
            local roster = MGM.PanelData and MGM.PanelData.roster or {}
            return (e.title or "Event") .. ", " .. plural(#roster, "player")
        end)

        if ev then
            header:AddButton("Copy all", "secondary", function()
                local e = K.Event()
                if not e then return end
                copy(exportLines(e.title, MGM.PanelData and MGM.PanelData.roster or {}, nil, e.startedAt), "Roster")
            end)
        end

        local card = K.Card(self)
        card:Dock(FILL)

        self.Scroll = vgui.Create("XeninUI.ScrollPanel", card)
        self.Scroll:Dock(FILL)
    end

    self:Fill()
end

function PANEL:TeamRow(scroll, key, count, first, onCopy)
    local row = vgui.Create("Panel", scroll)
    row:Dock(TOP)
    row:SetTall(S(30))
    row:DockMargin(0, first and 0 or S(10), 0, S(4))
    row:DockPadding(0, S(2), 0, S(2))

    local col = K.TeamColor(key)
    local label = groupLabels[key] or "EVENT"

    row.Paint = function(s, w, h)
        draw.SimpleText(label, jf(14), S(2), h / 2, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        local lw = K.TextW(label, jf(14))
        draw.SimpleText(tostring(count), jf(14), S(2) + lw + S(8), h / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    if onCopy then
        local btn = K.Button(row, "Copy", "secondary", onCopy)
        btn:Dock(RIGHT)
        btn:FitWidth(S(20))
    end

    return row
end

function PANEL:PlayerRow(scroll, entry)
    local row = vgui.Create("Panel", scroll)
    row:Dock(TOP)
    row:SetTall(S(32))
    row:DockMargin(0, 0, 0, S(3))

    local name = entry.name or "?"
    local sid = tostring(entry.sid or "")

    row.Paint = function(s, w, h)
        K.PaintRow(s, w, h, false, false)
        draw.SimpleText(K.Fit(name, jf(15), math.floor(w * 0.5)), jf(15), S(12), h / 2, C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        K.Num(sid, jf(13), w - S(12), h / 2, C.Faint, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    return row
end

function PANEL:Groups(scroll, players, title, when, withCopy, first)
    local groups = groupPlayers(players)
    local any = false

    for _, key in ipairs(teamOrderList) do
        local group = groups[key]
        if group and #group > 0 then
            local onCopy
            if withCopy then
                onCopy = function()
                    copy(exportLines(title, players, key, when), teamLabel(key) .. " roster")
                end
            end

            self:TeamRow(scroll, key, #group, first and not any, onCopy)
            any = true

            for _, entry in ipairs(group) do
                self:PlayerRow(scroll, entry)
            end
        end
    end

    return any
end

function PANEL:HistoryRow(scroll, index, rec)
    local st = MGM.UIState
    local players = istable(rec.players) and rec.players or {}
    local title = isstring(rec.title) and rec.title ~= "" and rec.title or "Event"
    local sub = os.date("%b %d, %H:%M", tonumber(rec.endedAt) or 0) .. ", " .. plural(#players, "player")

    local row = vgui.Create("DButton", scroll)
    row:Dock(TOP)
    row:SetTall(S(52))
    row:DockMargin(0, 0, 0, S(4))
    row:DockPadding(0, S(12), S(12), S(12))
    row:SetText("")

    local btn = K.Button(row, "Copy", "raised", function()
        copy(exportLines(title, players, nil, rec.endedAt), "Event roster")
    end)
    btn:Dock(RIGHT)
    btn:FitWidth(S(20))

    row.Paint = function(s, w, h)
        K.PaintRow(s, w, h, st.rosterOpen == index)

        local maxW = w - S(14) - btn:GetWide() - S(24)
        draw.SimpleText(K.Fit(title, jf(16), maxW), jf(16), S(14), h / 2 + S(1), C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
        draw.SimpleText(K.Fit(sub, jf(13), maxW), jf(13), S(14), h / 2 + S(2), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end

    row.DoClick = function()
        st.rosterOpen = st.rosterOpen == index and 0 or index
        surface.PlaySound("UI/buttonclick.wav")
        self:Fill()
    end
end

function PANEL:Fill()
    if not IsValid(self.Scroll) then return end

    local ev = K.Event()
    local roster = MGM.PanelData and MGM.PanelData.roster or {}
    local history = MGM.PanelData and MGM.PanelData.history or {}

    K.Refill(self.Scroll, function(scroll)
        local wroteCurrent = false

        if ev and #roster > 0 then
            K.Section(scroll, "CURRENT EVENT", plural(#roster, "player"), true)
            self:Groups(scroll, roster, ev.title, ev.startedAt, true, true)
            wroteCurrent = true
        end

        if #history > 0 then
            K.Section(scroll, "RECENT EVENTS", nil, not wroteCurrent)

            for index, rec in ipairs(history) do
                if istable(rec) then
                    self:HistoryRow(scroll, index, rec)
                    if MGM.UIState.rosterOpen == index then
                        local before = vgui.Create("Panel", scroll)
                        before:Dock(TOP)
                        before:SetTall(S(4))
                        self:Groups(scroll, istable(rec.players) and rec.players or {}, rec.title, rec.endedAt, false, true)
                        local after = vgui.Create("Panel", scroll)
                        after:Dock(TOP)
                        after:SetTall(S(8))
                    end
                end
            end
        end

        if not wroteCurrent and #history == 0 then
            K.Empty(scroll, "Nobody to list yet")
        end
    end)
end

vgui.Register("MGM.TabRoster", PANEL, "EditablePanel")

