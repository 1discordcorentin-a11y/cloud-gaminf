-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/gamemaker/vgui/ui_mgm_players.lua
if not (MGM and MGM.Kit and MGM.UIState) then return end

local K = MGM.Kit
local S = K.S
local jf = K.Font
local C = K.C

local groupOrder = { red = 1, blue = 2, solo = 3 }
local groupLabels = { red = "RED TEAM", blue = "BLUE TEAM", solo = "EVENT" }
local scopeLabels = { all = "Everyone", red = "Red team", blue = "Blue team" }

local quickOps = {
    { op = "bring", label = "Bring" },
    { op = "respawn", label = "Respawn" },
    { op = "heal", label = "Heal" },
    { op = "freeze", label = "Freeze" },
    { op = "unfreeze", label = "Unfreeze" },
    { op = "strip", label = "Strip" },
    { op = "goto", label = "Go to", needsPlayer = true },
    { op = "slay", label = "Slay", kind = "danger" },
}

local function roster()
    return MGM.PanelData and MGM.PanelData.roster or {}
end

local function findEntry(sid)
    if not sid then return nil end
    for _, entry in ipairs(roster()) do
        if entry.sid == sid then return entry end
    end
    return nil
end

local selCache = {}

local function selectedEntry()
    local sid = MGM.UIState.player
    if not sid then return nil end
    local data = MGM.PanelData
    if selCache.data ~= data or selCache.sid ~= sid then
        selCache.data, selCache.sid, selCache.entry = data, sid, findEntry(sid)
    end
    return selCache.entry
end

local function teamsMode()
    local ev = K.Event()
    return ev ~= nil and ev.mode == "teams"
end

local function groupScope()
    local st = MGM.UIState
    local scope = st.scope
    if scope ~= "all" and not ((scope == "red" or scope == "blue") and teamsMode()) then
        scope = "all"
    end
    st.scope = scope
    return scope
end

local function target()
    local entry = selectedEntry()
    if entry then return "player", entry.ent end
    return groupScope(), nil
end

local function warn(text)
    notification.AddLegacy(text, NOTIFY_ERROR, 4)
end

local function trimmed(key)
    return string.Trim(tostring(MGM.UIState[key] or ""))
end

local function sendOp(op, value)
    local scope, ent = target()
    MGM.SendOp(op, scope, ent, value)
end

local function setNumber(op, key)
    local value = trimmed(key)
    if value == "" or not tonumber(value) then
        warn("Enter a number first")
        return
    end
    sendOp(op, value)
end

local function ammoValue()
    local value = trimmed("ammo")
    local n = tonumber(value)
    if not n or n < 1 then return "" end
    return value
end

local function giveAmmo()
    local value = trimmed("ammo")
    if value ~= "" and not tonumber(value) then
        warn("Enter a number first")
        return
    end
    sendOp("giveammo", ammoValue())
end

local function ammoMenuLabel()
    local n = tonumber(ammoValue())
    if n then return "Give " .. string.Comma(math.floor(n)) .. " ammo" end
    return "Give ammo"
end

local function weaponClass()
    return string.lower(trimmed("weapon"))
end

local function giveWeapon()
    local class = weaponClass()
    if class == "" then
        warn("Type a weapon class first")
        return
    end
    sendOp("give", class)
end

local function addToKit()
    local class = weaponClass()
    if class == "" then
        warn("Type a weapon class first")
        return
    end
    if selectedEntry() then return end

    local team = groupScope()
    if team == "all" then
        team = teamsMode() and "both" or "solo"
    end
    MGM.AddKit(team, class)
end

local function setModel()
    local model = string.lower(trimmed("model"))
    if model == "" then
        warn("Type a model path first")
        return
    end
    sendOp("setmodel", model)
end

local function entryAlive(entry)
    local ply = Entity(tonumber(entry.ent) or 0)
    if IsValid(ply) and ply:IsPlayer() and not ply:IsDormant() then
        return ply:Alive()
    end
    return entry.alive == true
end

local function limitText(key)
    local limits = K.Limits()
    local n = limits and tonumber(limits[key])
    if n then return "Up to " .. string.Comma(math.floor(n)) end
    return "Amount"
end

local function addPlayerRow(scroll, info, teams)
    local row = vgui.Create("Panel", scroll)
    row:Dock(TOP)
    row:SetTall(S(48))
    row:DockMargin(0, 0, 0, S(6))
    row:DockPadding(0, S(9), S(9), S(9))
    row.Needle = string.lower(info.name or "")

    local buttons = {}

    local function add(team)
        for _, b in ipairs(buttons) do
            if IsValid(b) then b:Hold(3) end
        end
        MGM.ActionOnPlayer(MGM.Actions.ADDPLAYER, info.ent, team)
    end

    if teams then
        local blue = K.Button(row, "Blue", "raised", function()
            add("blue")
        end)
        blue:Dock(RIGHT)
        blue:SetWide(S(58))
        blue.LabelColor = K.TeamColor("blue")

        local red = K.Button(row, "Red", "raised", function()
            add("red")
        end)
        red:Dock(RIGHT)
        red:SetWide(S(58))
        red:DockMargin(0, 0, S(6), 0)
        red.LabelColor = K.TeamColor("red")

        buttons[#buttons + 1] = red
        buttons[#buttons + 1] = blue
    else
        local addBtn = K.Button(row, "Add", "confirm", function()
            add("solo")
        end)
        addBtn:Dock(RIGHT)
        addBtn:SetWide(S(64))

        buttons[#buttons + 1] = addBtn
    end

    local reserved = teams and (S(58) * 2 + S(6) + S(9)) or (S(64) + S(9))

    row.Paint = function(s, w, h)
        K.PaintRow(s, w, h, false)

        local maxW = w - S(14) - reserved - S(12)
        draw.SimpleText(K.Fit(info.name or "?", jf(16), maxW), jf(16), S(14), h / 2 + S(1), C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
        draw.SimpleText(K.Fit(info.job or "", jf(13), maxW), jf(13), S(14), h / 2 + S(2), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end

    return row
end

local PANEL = {}

function PANEL:Init()
    hook.Add("MGM.PanelUpdated", self, function(s)
        s:Refresh()
    end)

    self:Refresh(true)
end

function PANEL:OnSwitchedTo()
    K.SetTab("Players")

    if self.Dirty then
        self:Refresh()
    end

    K.SyncEntry(self.WeaponEntry, MGM.UIState.weapon)
end

function PANEL:Refresh(force)
    if not force and not self:IsVisible() then
        self.Dirty = true
        return
    end
    self.Dirty = nil

    local st = MGM.UIState
    if st.player and not selectedEntry() then
        st.player = nil
    end

    local ev = K.Event()
    local key = ev and (tostring(ev.mode) .. ":" .. tostring(ev.startedAt or 0)) or "none"

    if force or key ~= self.BuiltKey then
        self.BuiltKey = key
        K.Wipe(self)
        self.Right, self.List, self.WeaponEntry, self.Adjust = nil, nil, nil, nil

        if ev then
            self:Build()
        else
            K.Empty(self, "No event running", "Start one in the Event tab")
        end
        return
    end

    self:RebuildList()
    self:UpdatePlaceholders()
end

function PANEL:PerformLayout(w, h)
    if IsValid(self.Right) then
        local want = math.max(S(360), math.floor(w * 0.42))
        if self.Right:GetWide() ~= want then self.Right:SetWide(want) end
    end
end

function PANEL:Build()
    groupScope()

    self.Right = K.Card(self)
    self.Right:Dock(RIGHT)
    self.Right:DockMargin(S(12), 0, 0, 0)

    local left = K.Card(self)
    left:Dock(FILL)

    self:BuildParticipants(left)
    self:BuildActions(self.Right)
end

function PANEL:BuildParticipants(card)
    local st = MGM.UIState

    local head = vgui.Create("Panel", card)
    head:Dock(TOP)
    head:SetTall(S(30))
    head:DockMargin(0, 0, 0, S(8))
    head:DockPadding(0, S(1), 0, S(1))
    head.Paint = function(s, w, h)
        draw.SimpleText("PARTICIPANTS", jf(14), S(2), h / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        local kw = K.TextW("PARTICIPANTS", jf(14))
        draw.SimpleText(tostring(#roster()), jf(14), S(2) + kw + S(8), h / 2, C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local add = K.Button(head, "Add players", "secondary", function()
        self:OpenAddPlayers()
    end)
    add:Dock(RIGHT)
    add:FitWidth(S(24))

    local search = K.Entry(card, "Search participants", {
        value = st.search,
        onChange = function(v)
            st.search = v
            self:RebuildList()
        end,
    })
    search:Dock(TOP)
    search:SetTall(S(36))
    search:DockMargin(0, 0, 0, S(8))

    self.List = vgui.Create("XeninUI.ScrollPanel", card)
    self.List:Dock(FILL)

    self:RebuildList()
end

function PANEL:RebuildList()
    if not IsValid(self.List) then return end

    local all = roster()
    local needle = string.lower(string.Trim(MGM.UIState.search or ""))
    local list = {}

    for _, entry in ipairs(all) do
        if needle == "" or string.find(string.lower(entry.name or ""), needle, 1, true) then
            list[#list + 1] = entry
        end
    end

    table.sort(list, function(a, b)
        local oa, ob = groupOrder[a.team] or 4, groupOrder[b.team] or 4
        if oa ~= ob then return oa < ob end
        return string.lower(a.name or "") < string.lower(b.name or "")
    end)

    local counts = {}
    for _, entry in ipairs(list) do
        counts[entry.team or ""] = (counts[entry.team or ""] or 0) + 1
    end

    K.Refill(self.List, function(scroll)
        if #list == 0 then
            if #all == 0 then
                K.Empty(scroll, "Nobody has joined yet", "Announce the event or add players")
            else
                K.Empty(scroll, "No players match")
            end
            return
        end

        local last
        for _, entry in ipairs(list) do
            if entry.team ~= last then
                K.Section(scroll, groupLabels[entry.team] or "EVENT", counts[entry.team or ""], last == nil, K.TeamColor(entry.team or "solo"))
                last = entry.team
            end
            self:AddRow(scroll, entry)
        end
    end)
end

function PANEL:AddRow(scroll, entry)
    local sid = entry.sid

    local row = vgui.Create("DButton", scroll)
    row:Dock(TOP)
    row:SetTall(S(44))
    row:DockMargin(0, 0, 0, S(4))
    row:SetText("")
    row.Paint = function(s, w, h)
        local selected = MGM.UIState.player == sid
        K.PaintRow(s, w, h, selected)

        local dot = S(8)
        draw.RoundedBox(math.floor(dot / 2), S(14), math.floor((h - dot) / 2), dot, dot, entryAlive(entry) and C.Green or C.Faint)

        local right = S(12)
        if entry.frozen then
            draw.SimpleText("Frozen", jf(13), w - S(12), h / 2, C.Gold, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            right = right + K.TextW("Frozen", jf(13)) + S(10)
        end

        local x = S(14) + dot + S(10)
        draw.SimpleText(K.Fit(entry.name or "?", jf(16), w - x - right), jf(16), x, h / 2, selected and C.Text or C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    row.DoClick = function()
        local st = MGM.UIState
        if st.player == sid then
            st.player = nil
        else
            st.player = sid
        end
    end
    row.DoRightClick = function()
        self:RowMenu(entry)
    end
end

function PANEL:RowMenu(entry)
    local ent = entry.ent

    local function op(name, value)
        return function()
            MGM.SendOp(name, "player", ent, value)
        end
    end

    local options = {
        { "Bring", op("bring") },
        { "Go to", op("goto") },
        { "Respawn", op("respawn") },
        { "Heal", op("heal") },
        entry.frozen and { "Unfreeze", op("unfreeze") } or { "Freeze", op("freeze") },
        { ammoMenuLabel(), op("giveammo", ammoValue()) },
        { "Strip weapons", op("strip") },
    }

    if teamsMode() and (entry.team == "red" or entry.team == "blue") then
        local other = entry.team == "red" and "blue" or "red"
        options[#options + 1] = { other == "blue" and "Move to Blue" or "Move to Red", function()
            MGM.ActionOnPlayer(MGM.Actions.SWITCHTEAM, ent, other)
        end, K.TeamColor(other) }
    end

    options[#options + 1] = { "Remove from event", function()
        MGM.ActionOnPlayer(MGM.Actions.REMOVEPLAYER, ent)
    end, C.Red }
    options[#options + 1] = { "Slay", op("slay"), C.Red }

    K.Menu(options)
end

function PANEL:AdjustRow(parent, label, key, buttonLabel, numeric, onPress, placeholder, last)
    local st = MGM.UIState

    local row = vgui.Create("Panel", parent)
    row:Dock(TOP)
    row:SetTall(S(40))
    row:DockMargin(0, 0, 0, last and 0 or S(8))
    row.Paint = function(s, w, h)
        draw.SimpleText(K.Fit(label, jf(15), S(66)), jf(15), S(2), h / 2, C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local btn = K.Button(row, buttonLabel, "secondary", function()
        onPress()
    end)
    btn:Dock(RIGHT)
    btn:SetWide(S(72))
    btn:DockMargin(S(8), 0, 0, 0)

    local entry = K.Entry(row, placeholder or "", {
        value = st[key],
        numeric = numeric,
        onChange = function(v)
            st[key] = v
        end,
        onEnter = function()
            onPress()
        end,
    })
    entry:Dock(FILL)
    entry:DockMargin(S(70), 0, 0, 0)

    return entry
end

function PANEL:UpdatePlaceholders()
    local adjust = self.Adjust
    if not adjust then return end
    if IsValid(adjust.hp) then adjust.hp:SetPlaceholder(limitText("hp")) end
    if IsValid(adjust.armor) then adjust.armor:SetPlaceholder(limitText("armor")) end
end

function PANEL:BuildActions(card)
    local st = MGM.UIState

    local scroll = vgui.Create("XeninUI.ScrollPanel", card)
    scroll:Dock(FILL)

    K.Section(scroll, "APPLY TO", function()
        local entry = selectedEntry()
        if entry then return entry.name or "" end
        return scopeLabels[groupScope()] or "Everyone"
    end, true)

    local items = { { id = "all", label = "Everyone", color = C.Accent } }
    if teamsMode() then
        items[#items + 1] = { id = "red", label = "Red", color = K.TeamColor("red") }
        items[#items + 1] = { id = "blue", label = "Blue", color = K.TeamColor("blue") }
    end

    local tabs = K.Tabs(scroll, items, function()
        if selectedEntry() then return "player" end
        return groupScope()
    end, function(id)
        st.scope = id
        st.player = nil
    end)

    local chip = vgui.Create("DButton", tabs)
    chip:Dock(FILL)
    chip:DockMargin(S(6), 0, 0, 0)
    chip:SetText("")
    chip:SetCursor("arrow")
    chip:SetVisible(selectedEntry() ~= nil)
    chip.Paint = function(s, w, h)
        draw.RoundedBox(S(6), 0, 0, w, h, C.Accent)
        local entry = selectedEntry()
        draw.SimpleText(K.Fit(entry and entry.name or "", jf(14), w - S(12)), jf(14), w / 2, h / 2, C.Text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    tabs.Think = function(s)
        local show = selectedEntry() ~= nil
        if chip:IsVisible() ~= show then
            chip:SetVisible(show)
            s:InvalidateLayout()
        end
    end

    local grid = vgui.Create("Panel", scroll)
    grid:Dock(TOP)
    grid:DockMargin(0, S(10), 0, 0)
    grid.Buttons = {}

    for _, q in ipairs(quickOps) do
        local btn = K.Button(grid, q.label, q.kind or "secondary", function()
            sendOp(q.op)
        end)
        if q.needsPlayer then
            btn.Think = function(s)
                local want = selectedEntry() and "secondary" or "disabled"
                if s.Kind ~= want then s:SetKind(want) end
            end
        end
        grid.Buttons[#grid.Buttons + 1] = btn
    end

    local function gridTall(cols)
        local rows = math.ceil(#grid.Buttons / cols)
        return rows * S(34) + math.max(0, rows - 1) * S(6)
    end

    grid:SetTall(gridTall(2))
    grid.PerformLayout = function(s, w, h)
        local cols = (w + S(24)) >= S(420) and 4 or 2
        local gap = S(6)
        local bw = math.floor((w - gap * (cols - 1)) / cols)
        local bh = S(34)

        for i, btn in ipairs(s.Buttons) do
            local c = (i - 1) % cols
            local r = math.floor((i - 1) / cols)
            btn:SetPos(c * (bw + gap), r * (bh + gap))
            btn:SetSize(c == cols - 1 and (w - c * (bw + gap)) or bw, bh)
        end

        local tall = gridTall(cols)
        if s:GetTall() ~= tall then s:SetTall(tall) end
    end

    K.Section(scroll, "ADJUST")
    local hpEntry = self:AdjustRow(scroll, "Health", "hp", "Set", true, function()
        setNumber("sethp", "hp")
    end, limitText("hp"))
    local armorEntry = self:AdjustRow(scroll, "Armor", "armor", "Set", true, function()
        setNumber("setarmor", "armor")
    end, limitText("armor"))
    self:AdjustRow(scroll, "Ammo", "ammo", "Give", true, giveAmmo, "Blank gives four magazines", true)
    self.Adjust = { hp = hpEntry, armor = armorEntry }

    K.Section(scroll, "WEAPON")
    self.WeaponEntry = K.Entry(scroll, "Weapon class, for example weapon_crowbar", {
        value = st.weapon,
        onChange = function(v)
            st.weapon = v
        end,
        onEnter = function()
            giveWeapon()
        end,
    })
    self.WeaponEntry:Dock(TOP)
    self.WeaponEntry:SetTall(S(40))

    local weaponRow = vgui.Create("Panel", scroll)
    weaponRow:Dock(TOP)
    weaponRow:SetTall(S(36))
    weaponRow:DockMargin(0, S(8), 0, 0)

    local give = K.Button(weaponRow, "Give", "confirm", function()
        giveWeapon()
    end)
    local kit = K.Button(weaponRow, "Add to kit", "secondary", function()
        addToKit()
    end)
    kit.Think = function(s)
        local want = selectedEntry() and "disabled" or "secondary"
        if s.Kind ~= want then s:SetKind(want) end
    end

    weaponRow.PerformLayout = function(s, w, h)
        local half = math.floor((w - S(8)) / 2)
        give:SetPos(0, 0)
        give:SetSize(half, h)
        kit:SetPos(half + S(8), 0)
        kit:SetSize(w - half - S(8), h)
    end

    K.Section(scroll, "LOOK")
    self:AdjustRow(scroll, "Scale", "scale", "Set", true, function()
        setNumber("scale", "scale")
    end, "0.1 to 10")
    self:AdjustRow(scroll, "Model", "model", "Set", false, setModel, "models/player/...", true)
end

function PANEL:OpenAddPlayers()
    if IsValid(self.AddPopup) then return end

    local st = MGM.UIState
    local popW, popH = S(460), math.min(S(560), ScrH() - S(80))
    local popup, body, Close = K.Popup("Add players", popW, popH)
    self.AddPopup = popup

    local rows = {}
    local emptyText
    local list

    local function filter()
        if not IsValid(list) then return end

        local needle = string.lower(string.Trim(st.addSearch or ""))
        local shown = 0
        for _, row in ipairs(rows) do
            local show = needle == "" or string.find(row.Needle, needle, 1, true) ~= nil
            row:SetVisible(show)
            if show then shown = shown + 1 end
        end

        if #rows == 0 then
            emptyText = "Everyone online is already in the event"
        elseif shown == 0 then
            emptyText = "No players match"
        else
            emptyText = nil
        end

        if IsValid(list.EmptyPanel) then
            list.EmptyPanel:SetVisible(emptyText ~= nil)
        end

        list:GetCanvas():InvalidateLayout(true)
        list:InvalidateLayout(true)
    end

    local search = K.Entry(body, "Search players", {
        value = st.addSearch,
        onChange = function(v)
            st.addSearch = v
            filter()
        end,
    })
    search:Dock(TOP)
    search:SetTall(S(38))
    search:DockMargin(0, 0, 0, S(8))

    list = vgui.Create("XeninUI.ScrollPanel", body)
    list:Dock(FILL)

    local function build()
        local online = {}
        for _, info in ipairs(MGM.PanelData and MGM.PanelData.online or {}) do
            online[#online + 1] = info
        end
        table.sort(online, function(a, b)
            return string.lower(a.name or "") < string.lower(b.name or "")
        end)

        local teams = teamsMode()
        rows = {}

        K.Refill(list, function(scroll)
            for _, info in ipairs(online) do
                rows[#rows + 1] = addPlayerRow(scroll, info, teams)
            end
            list.EmptyPanel = K.Empty(scroll, function()
                return emptyText or ""
            end, nil, S(120))
        end)

        filter()
    end

    hook.Add("MGM.PanelUpdated", popup, function()
        if not K.Event() then
            Close()
            return
        end
        build()
    end)

    build()

    timer.Simple(0, function()
        if IsValid(search) then
            K.Inner(search):RequestFocus()
        end
    end)
end

vgui.Register("MGM.TabPlayers", PANEL, "EditablePanel")

