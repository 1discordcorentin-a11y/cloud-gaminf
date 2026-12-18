-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/gangs/vgui/bricks_server_gangmenu_dashboard_x.lua
local PANEL = {}

local function GUI()
    return BRICKS_SERVER.GangUI
end

local function OnlineCount(gang)
    local online = 0
    for steamID in pairs(gang.Members or {}) do
        if IsValid(player.GetBySteamID(steamID)) then online = online + 1 end
    end

    return online
end

local function MaxMembers(gang)
    local info = BRICKS_SERVER.Func.GangGetUpgradeInfo(LocalPlayer():GetGangID(), "MaxMembers")

    return tonumber(info and info[1]) or table.Count(gang.Members or {})
end

local function StorageSlots()
    local info = BRICKS_SERVER.Func.GangGetUpgradeInfo(LocalPlayer():GetGangID(), "StorageSlots")

    return tonumber(info and info[1]) or 0
end

local function HeldTerritories(gangID)
    local names = {}
    for key, cfg in pairs(BRICKS_SERVER.CONFIG.GANGS.Territories or {}) do
        local state = (BRS_GANG_TERRITORIES or {})[key]
        if state and state.Claimed and state.GangID == gangID then
            names[#names + 1] = cfg.Name or ("Territory " .. key)
        end
    end
    table.sort(names)

    return names
end

local function StatCard(parent, label, paintBody, onClick)
    local G = GUI()
    local S = G.S

    local card = vgui.Create("DButton", parent)
    card:Dock(LEFT)
    card:SetText("")
    card:SetCursor(onClick and "hand" or "arrow")
    card.Paint = function(s, w, h)
        G.PaintCard(w, h)
        if onClick then G.HoverOverlay(s, w, h, S(8)) end
        G.Kick(label, S(14), S(14))
        paintBody(s, w, h)
    end
    card.DoClick = function()
        if onClick then
            surface.PlaySound("UI/buttonclick.wav")
            onClick()
        end
    end

    return card
end

function PANEL:Init()
end

function PANEL:GoTo(name)
    local frame = self.Frame
    if not IsValid(frame) or not frame.Sidebar then return end

    for _, btn in ipairs(frame.Sidebar.Sidebar or {}) do
        if IsValid(btn) and btn.Name == name then
            btn:DoClick()
            return
        end
    end
end

function PANEL:BuildStats(gang)
    local G = GUI()
    local S, jf, C = G.S, G.Font, G.C

    local row = vgui.Create("Panel", self)
    row:Dock(TOP)
    row:SetTall(S(104))
    row:DockMargin(0, 0, 0, S(10))

    local cards = {}

    cards[#cards + 1] = StatCard(row, "Members", function(s, w, h)
        local g = G.Gang() or gang
        local online = OnlineCount(g)
        G.Num(online .. " online", jf(24), S(14), S(30), C.Text)
        draw.SimpleText(table.Count(g.Members or {}) .. " of " .. MaxMembers(g) .. " members", jf(14), S(14), h - S(14), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
    end, function() self:GoTo("Members") end)

    cards[#cards + 1] = StatCard(row, "Level", function(s, w, h)
        local g = G.Gang() or gang
        local level = g.Level or 0
        local maxLevel = BRICKS_SERVER.CONFIG.GANGS["Max Level"] or 0
        G.Num(level, jf(24), S(14), S(30), C.Text)

        local my = h - S(14) - S(29)

        if maxLevel > 0 and level >= maxLevel then
            G.Meter(S(14), my, w - S(28), "Max level reached", nil, 1, C.Green, s)
            return
        end

        local current = math.max(0, (g.Experience or 0) - BRICKS_SERVER.Func.GetGangExpToLevel(0, level))
        local goal = math.max(1, BRICKS_SERVER.Func.GetGangExpToLevel(level, level + 1))
        local left = BRICKS_SERVER.Func.FormatGangEXP(math.floor(current)) .. " / " .. BRICKS_SERVER.Func.FormatGangEXP(math.floor(goal)) .. " XP"
        G.Meter(S(14), my, w - S(28), left, "to level " .. (level + 1), current / goal, XeninUI.Theme.Accent, s)
    end, function() self:GoTo("Upgrades") end)

    local storageOn = BRICKS_SERVER.Func.IsSubModuleEnabled("gangs", "storage")
    cards[#cards + 1] = StatCard(row, "Storage", function(s, w, h)
        if not storageOn then
            G.Num("Off", jf(24), S(14), S(30), C.Faint)
            return
        end

        local g = G.Gang() or gang
        local used, slots = table.Count(g.Storage or {}), StorageSlots()
        G.Num(used .. " / " .. slots, jf(24), S(14), S(30), C.Text)

        local free = math.max(0, slots - used)
        local frac = slots > 0 and used / slots or 0
        G.Meter(S(14), h - S(14) - S(29), w - S(28), free == 1 and "1 slot free" or (free .. " slots free"), math.floor(frac * 100 + 0.5) .. "% full", frac, XeninUI.Theme.Accent, s)
    end, storageOn and function() self:GoTo("Storage") end or nil)

    cards[#cards + 1] = StatCard(row, "Territories", function(s, w, h)
        local names = HeldTerritories(LocalPlayer():GetGangID())
        G.Num(#names == 0 and "None held" or (#names .. " held"), jf(24), S(14), S(30), #names == 0 and C.Faint or C.Text)

        if #names > 0 then
            draw.SimpleText(G.Fit(table.concat(names, ", "), jf(14), w - S(28)), jf(14), S(14), h - S(14), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
        else
            draw.SimpleText("Capture a flag to hold turf", jf(14), S(14), h - S(14), C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
        end
    end, function() self:GoTo("Territories") end)

    row.PerformLayout = function(s, w, h)
        local gap = S(10)
        local cw = math.floor((w - gap * (#cards - 1)) / #cards)

        for i, card in ipairs(cards) do
            card:SetWide(i == #cards and (w - (cw + gap) * (#cards - 1)) or cw)
            card:DockMargin(0, 0, i == #cards and 0 or gap, 0)
        end
    end
end

function PANEL:BuildMembers(body, gang)
    local G = GUI()
    local S, jf, C = G.S, G.Font, G.C
    local ply = LocalPlayer()

    local card = G.Card(body)
    card:Dock(LEFT)
    card:SetWide(S(380))
    card:DockMargin(0, 0, S(10), 0)
    card:DockPadding(S(12), S(12), S(6), S(12))

    G.Section(card, "Members", function()
        local g = G.Gang() or gang
        return OnlineCount(g) .. " of " .. table.Count(g.Members or {}) .. " online"
    end, true):DockMargin(0, 0, S(6), S(6))

    local actions = vgui.Create("Panel", card)
    actions:Dock(BOTTOM)
    actions:SetTall(S(36))
    actions:DockMargin(0, S(10), S(6), 0)

    local buttons = {}

    if ply:GangHasPermission("InvitePlayers") then
        buttons[#buttons + 1] = G.Button(actions, "Invite", "secondary", function() G.InvitePlayer() end)
    end

    if gang.Owner == ply:SteamID() then
        buttons[#buttons + 1] = G.Button(actions, "Transfer", "secondary", function() G.TransferOwnership() end)
        buttons[#buttons + 1] = G.Button(actions, "Disband", "danger", function() G.DisbandGang() end)
    else
        buttons[#buttons + 1] = G.Button(actions, "Leave gang", "danger", function() G.LeaveGang() end)
    end

    for i, btn in ipairs(buttons) do
        btn:Dock(LEFT)
    end

    actions.PerformLayout = function(s, w, h)
        local gap = S(6)
        local bw = math.floor((w - gap * (#buttons - 1)) / #buttons)

        for i, btn in ipairs(buttons) do
            btn:SetWide(i == #buttons and (w - (bw + gap) * (#buttons - 1)) or bw)
            btn:DockMargin(0, 0, i == #buttons and 0 or gap, 0)
        end
    end

    local scroll = G.Scroll(card)

    local list = {}
    for steamID, member in pairs(gang.Members or {}) do
        list[#list + 1] = {
            steamID = steamID,
            name = G.MemberName(gang, steamID),
            role = member[2] or 0,
            online = IsValid(player.GetBySteamID(steamID)),
            seen = member[3],
        }
    end

    table.sort(list, function(a, b)
        if a.online ~= b.online then return a.online end
        if a.role ~= b.role then return a.role < b.role end

        return string.lower(a.name) < string.lower(b.name)
    end)

    for _, entry in ipairs(list) do
        local roleName, roleCol = G.Role(gang, entry.role, entry.steamID)

        local row = vgui.Create("DButton")
        scroll:Add(row)
        row:Dock(TOP)
        row:DockMargin(0, 0, S(6), S(6))
        row:SetTall(S(52))
        row:SetText("")

        local avatar = G.Avatar(row, entry.steamID, S(36), C.Row)
        avatar:SetPos(S(8), S(8))

        row.Paint = function(s, w, h)
            G.PaintRow(s, w, h, false)

            local online = IsValid(player.GetBySteamID(entry.steamID))
            local status, statusCol
            if online then
                status, statusCol = "Online", C.Green
            elseif entry.seen and entry.seen > 0 then
                status, statusCol = G.Ago(os.time() - entry.seen), C.Faint
            else
                status, statusCol = "Offline", C.Faint
            end

            local sw = G.TextW(status, jf(13))
            draw.SimpleText(status, jf(13), w - S(12), h / 2, statusCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

            local x = S(56)
            local maxW = w - x - sw - S(24)
            draw.SimpleText(G.Fit(G.MemberName(gang, entry.steamID), jf(16), maxW), jf(16), x, h / 2 + S(1), C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
            draw.SimpleText(G.Fit(roleName, jf(13), maxW), jf(13), x, h / 2 + S(2), roleCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end

        row.DoClick = function()
            G.MemberActions(G.Gang() or gang, entry.steamID)
        end
    end
end

function PANEL:BuildActivity(box, gang)
    local G = GUI()
    local S, jf, C = G.S, G.Font, G.C

    local scroll = G.Scroll(box)

    local function Build()
        if not IsValid(scroll) then return end
        scroll:Clear()

        local g = G.Gang() or gang
        local list = g.Transactions or {}

        if #list == 0 then
            G.Empty(scroll, "No bank activity yet", "Deposits and withdrawals show up here", S(160))
            return
        end

        for i = 1, math.min(#list, 50) do
            local v = list[i]
            if not istable(v) then continue end

            local deposit = v.type == "deposit"

            local row = vgui.Create("Panel")
            scroll:Add(row)
            row:Dock(TOP)
            row:SetTall(S(48))
            row:DockMargin(0, 0, S(6), S(6))

            local avatar = G.Avatar(row, v.steamID, S(32), C.Row)
            avatar:SetPos(S(8), S(8))

            row.Paint = function(s, w, h)
                G.PaintRow(s, w, h, false, false)

                local amount = (deposit and "+" or "-") .. G.Money(v.amount or 0)
                local aw = G.Num(amount, jf(15), w - S(12), h / 2 + S(1), deposit and C.Green or C.Red, TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
                local when = G.Ago(os.time() - (tonumber(v.time) or os.time()))
                draw.SimpleText(when, jf(13), w - S(12), h / 2 + S(3), C.Faint, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

                local x = S(50)
                local maxW = math.max(S(40), w - x - math.max(aw, G.TextW(when, jf(13))) - S(24))
                draw.SimpleText(G.Fit(G.MemberName(g, v.steamID), jf(15), maxW), jf(15), x, h / 2 + S(1), C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
                draw.SimpleText(deposit and "Deposited" or "Withdrew", jf(13), x, h / 2 + S(3), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            end
        end
    end

    Build()

    hook.Add("BRS.Hooks.RefreshGang", self, function(self2, valuesChanged)
        if not IsValid(self2) then
            hook.Remove("BRS.Hooks.RefreshGang", self2)
            return
        end

        if valuesChanged and valuesChanged["Transactions"] then Build() end
    end)
end

function PANEL:BuildChat(body, gang)
    local G = GUI()
    local S, jf, C = G.S, G.Font, G.C
    local ply = LocalPlayer()

    local card = G.Card(body)
    card:Dock(FILL)

    self.FeedTab = self.FeedTab or "chat"

    local chatBox, activityBox

    local tabs = G.Tabs(card, {
        { id = "chat", label = "Gang chat" },
        { id = "activity", label = "Bank activity" },
    }, function() return self.FeedTab end, function(id)
        self.FeedTab = id
        if IsValid(chatBox) then chatBox:SetVisible(id == "chat") end
        if IsValid(activityBox) then activityBox:SetVisible(id == "activity") end
        card:InvalidateLayout()
    end, S(30))
    tabs:DockMargin(0, 0, 0, S(10))

    chatBox = vgui.Create("Panel", card)
    chatBox:Dock(FILL)

    activityBox = vgui.Create("Panel", card)
    activityBox:Dock(FILL)

    self:BuildActivity(activityBox, gang)

    chatBox:SetVisible(self.FeedTab == "chat")
    activityBox:SetVisible(self.FeedTab == "activity")

    if ply:GangHasPermission("SendMessages") then
        local composer = vgui.Create("Panel", chatBox)
        composer:Dock(BOTTOM)
        composer:SetTall(S(40))
        composer:DockMargin(0, S(10), 0, 0)

        local entry

        local function Send()
            if not IsValid(entry) then return end

            local text = string.Trim(entry:GetText() or "")
            if text == "" then return end

            net.Start("BRS.Net.GangSendMessage")
                net.WriteString(text)
            net.SendToServer()

            entry:SetText("")
            timer.Simple(0, function()
                if IsValid(entry) then G.Inner(entry):RequestFocus() end
            end)
        end

        local send = G.Button(composer, "Send", "confirm", Send)
        send:Dock(RIGHT)
        send:SetWide(S(96))
        send:DockMargin(S(8), 0, 0, 0)

        entry = G.Entry(composer, "Message " .. (gang.Name or "your gang") .. "...", jf(15), nil, Send)
        entry:Dock(FILL)
    end

    local well = vgui.Create("Panel", chatBox)
    well:Dock(FILL)
    well:DockPadding(S(12), S(10), S(6), S(10))
    well.Paint = function(s, w, h)
        G.PaintWell(0, 0, w, h, S(6))

        if s.Empty then
            draw.SimpleText("No messages yet", jf(16), w / 2, h / 2 - S(10), C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText("Say something to your gang", jf(14), w / 2, h / 2 + S(12), C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    local chat = vgui.Create("RichText", well)
    chat:Dock(FILL)
    chat:SetVerticalScrollbarEnabled(true)
    chat.PerformLayout = function(s)
        s:SetFontInternal(jf(15))
        s:SetFGColor(C.Body)
    end

    local function Append(col, text)
        chat:InsertColorChange(col.r, col.g, col.b, col.a or 255)
        chat:AppendText(text)
    end

    function chat:RefreshMessages()
        self:SetText("")

        local gangID = LocalPlayer():GetGangID()
        local messages = BRS_GANG_CHATS and BRS_GANG_CHATS[gangID]
        well.Empty = not messages or #messages == 0
        if well.Empty then return end

        local sorted = table.Copy(messages)
        table.SortByMember(sorted, 1, true)

        local g = G.Gang() or gang

        for _, v in ipairs(sorted) do
            local steamID = v[3]
            local member = g.Members and g.Members[steamID]
            local nameCol = C.Second
            if member then
                local _, roleCol = G.Role(g, member[2])
                nameCol = roleCol
            end

            Append(C.Faint, os.date("%H:%M", v[1] or os.time()) .. "  ")
            Append(nameCol, (member and member[1]) or G.MemberName(g, steamID) or "Former member")
            Append(C.Body, "  " .. tostring(v[2] or "") .. "\n")
        end

        timer.Simple(0, function()
            if IsValid(chat) then chat:GotoTextEnd() end
        end)
    end

    chat:RefreshMessages()

    hook.Add("BRS.Hooks.InsertGangChat", self, function(self2)
        if not IsValid(self2) or not IsValid(chat) then
            hook.Remove("BRS.Hooks.InsertGangChat", self2)
            return
        end

        chat:RefreshMessages()
    end)
end

function PANEL:FillPanel()
    local G = GUI()
    local S = G.S

    G.Page(self)

    local gang = G.Gang()
    if not gang then return end

    local ply = LocalPlayer()

    local header = G.Header(self, function()
        local g = G.Gang() or gang
        return g.Name or "Gang"
    end, function()
        local g = G.Gang() or gang
        local count = table.Count(g.Members or {})
        return "Level " .. (g.Level or 0) .. " gang with " .. count .. (count == 1 and " member" or " members")
    end)
    header:SetIcon(gang.Icon)
    header:AddStat("Gang bank", function()
        local g = G.Gang() or gang
        return G.Money(g.Money or 0)
    end, G.C.Green)

    if ply:GangHasPermission("WithdrawMoney") then
        header:AddButton("Withdraw", "secondary", function() G.WithdrawMoney() end, S(110))
    end

    if ply:GangHasPermission("DepositMoney") then
        header:AddButton("Deposit", "confirm", function() G.DepositMoney() end, S(110))
    end

    self:BuildStats(gang)

    local body = vgui.Create("Panel", self)
    body:Dock(FILL)

    self:BuildMembers(body, gang)
    self:BuildChat(body, gang)
end

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_gangmenu_dashboard_x", PANEL, "DPanel")

