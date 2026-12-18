-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/gangs/vgui/bricks_server_gangmenuxenin.lua
local PANEL = {}

local dividerCol = Color(45, 45, 45)

local tabs = {
    {
        type = "tab",
        name = "Dashboard",
        desc = "Overview and chat",
        panel = "bricks_server_gangmenu_dashboard_x",
        icon = "Tpm965d"
    },
    {
        type = "divider",
        startColor = dividerCol,
        endColor = dividerCol
    },
    {
        type = "tab",
        name = "Members",
        desc = "View members",
        panel = "bricks_server_gangmenu_members_x",
        icon = "mB67w6I"
    },
    {
        type = "tab",
        name = "Storage",
        desc = "Control gang storage",
        panel = "bricks_server_gangmenu_storage_x",
        icon = "wsVQzoC"
    },
    {
        type = "tab",
        name = "Upgrades",
        desc = "Upgrade your gang",
        panel = "bricks_server_gangmenu_upgrades_x",
        icon = "x2D67Xy"
    },
    {
        type = "divider",
        startColor = dividerCol,
        endColor = dividerCol
    },
    {
        type = "tab",
        name = "Achievements",
        desc = "Goals for your gang",
        panel = "bricks_server_gangmenu_achievements_x",
        icon = "DQlhZcJ"
    },
    {
        type = "tab",
        name = "Associations",
        desc = "Friends and foes",
        panel = "bricks_server_gangmenu_associations_x",
        icon = "CeiORZt"
    },
    {
        type = "tab",
        name = "Leaderboards",
        desc = "Climb together",
        panel = "bricks_server_gangmenu_leaderboards_x",
        icon = "4yKEo5C"
    },
    {
        type = "tab",
        name = "Territories",
        desc = "Claim and defend turf",
        panel = "bricks_server_gangmenu_territories_x",
        icon = "ttck2Md"
    },
    {
        type = "tab",
        name = "Contributions",
        desc = "Deposits and turf efforts",
        panel = "bricks_server_gangmenu_contributions_x",
        icon = "4yKEo5C"
    },
    {
        type = "divider",
        startColor = dividerCol,
        endColor = dividerCol
    },
    {
        type = "tab",
        name = "Printers",
        desc = "Oversee your printers",
        panel = "bricks_server_gangmenu_printers_x",
        icon = "cdSqpzi"
    },
    {
        type = "tab",
        name = "Settings",
        desc = "Change details",
        panel = "bricks_server_gangmenu_settings_x",
        icon = "D3AzcfU"
    },
    {
        type = "tab",
        name = "Ranks",
        desc = "Setup your roles",
        panel = "bricks_server_gangmenu_roles_x",
        icon = "JQv9XZL"
    },
}

local noGangTabs = {
    {
        type = "tab",
        name = "Create",
        desc = "Create a gang",
        panel = "bricks_server_gangmenu_create_x",
        icon = "Tpm965d"
    },
    {
        type = "tab",
        name = "Join",
        desc = "Use a join code",
        panel = "bricks_server_gangmenu_joincode_x",
        icon = "mB67w6I"
    }
}

local noAlpha = Color(0, 0, 0, 0)
local inboxMat = Material("bricks_server/invite.png", "smooth")

local function InboxEntries()
    local list = BRICKS_SERVER.Func.GangGenerateInbox()
    table.SortByMember(list, "Time", false)

    local out = {}
    for _, v in ipairs(list) do
        if BRICKS_SERVER.DEVCONFIG.GangNotifications[v.Type] then
            out[#out + 1] = v
        end
    end

    return out
end

local function BuildInbox(frame, button)
    local GUI = BRICKS_SERVER.GangUI
    local S, jf, C = GUI.S, GUI.Font, GUI.C

    if IsValid(button.InboxPanel) then
        button.InboxPanel:Remove()
        return
    end

    local panel = vgui.Create("Panel", frame)
    button.InboxPanel = panel
    panel:SetSize(S(380), S(120))
    panel:DockPadding(S(12), S(12), S(12), S(12))
    panel.Paint = function(s, w, h)
        draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
    end
    panel.Think = function(s)
        if not IsValid(button) or not IsValid(frame) or not frame:IsVisible() then
            s:Remove()
            return
        end

        if input.IsMouseDown(MOUSE_LEFT) and not s:IsChildHovered() and not s:IsHovered() and not button:IsHovered() then
            if not s.ClickArmed then s:Remove() end
        else
            s.ClickArmed = false
        end
    end
    panel.ClickArmed = true

    local bx, by = button:LocalToScreen(0, 0)
    local fx, fy = frame:LocalToScreen(0, 0)
    local px, py = bx - fx + button:GetWide() + S(8), by - fy
    panel:SetPos(px, py)
    panel:MoveToFront()

    local count = 0
    GUI.Section(panel, "Inbox", function() return count == 1 and "1 message" or (count .. " messages") end, true)

    local scroll = GUI.Scroll(panel)

    function button.RefreshGangInbox()
        if not IsValid(scroll) then return end
        scroll:Clear()

        local entries = InboxEntries()
        count = #entries

        if count == 0 then
            GUI.Empty(scroll, "Nothing new", "Invites and gang notices land here", S(90))
        end

        local ply = LocalPlayer()
        local total = 0

        for _, v in ipairs(entries) do
            local cfg = BRICKS_SERVER.DEVCONFIG.GangNotifications[v.Type]
            local header = cfg.FormatHeader and cfg.FormatHeader(v.ReqInfo) or cfg.Name or "Notice"
            local desc = cfg.FormatDescription and cfg.FormatDescription(v.ReqInfo) or BRICKS_SERVER.Func.L("noDescription")
            local lines = GUI.Wrap(desc, jf(14), S(380) - S(24) - S(24) - S(6))
            local canEdit = (v.ReceiverKey or "") == ply:SteamID() or ply:GangHasPermission("EditInbox")
            local rowH = S(12) + S(20) + #lines * S(18) + S(8) + (canEdit and S(34) or 0) + S(10)
            total = total + rowH + S(6)

            local row = vgui.Create("Panel")
            scroll:Add(row)
            row:Dock(TOP)
            row:DockMargin(0, 0, S(6), S(6))
            row:SetTall(rowH)
            row:DockPadding(S(12), 0, S(12), S(10))
            row.Paint = function(s, w, h)
                draw.RoundedBox(S(6), 0, 0, w, h, C.Row)
                GUI.Kick(header, S(12), S(12))
                draw.SimpleText(GUI.Ago(os.time() - (v.Time or os.time())), jf(13), w - S(12), S(12), C.Faint, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

                for i, line in ipairs(lines) do
                    draw.SimpleText(line, jf(14), S(12), S(32) + (i - 1) * S(18), C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
                end
            end

            if canEdit then
                local bar = vgui.Create("Panel", row)
                bar:Dock(BOTTOM)
                bar:SetTall(S(30))

                if cfg.AcceptFunc then
                    local accept = GUI.Button(bar, "Accept", "confirm", function()
                        cfg.AcceptFunc(v.ReqInfo, v.Key)
                    end)
                    accept:Dock(LEFT)
                    accept:SetWide(S(96))
                    accept:DockMargin(0, 0, S(6), 0)
                end

                local remove = GUI.Button(bar, cfg.AcceptFunc and "Decline" or "Dismiss", "raised", function()
                    net.Start("BRS.Net.DeleteGangInboxEntry")
                        net.WriteString(v.ReceiverKey)
                        net.WriteUInt(v.Key, 16)
                    net.SendToServer()
                end)
                remove:Dock(LEFT)
                remove:SetWide(S(96))
            end
        end

        panel:SetTall(math.Clamp(S(12) + S(26) + math.max(total, S(90)) + S(12), S(150), math.max(S(150), math.min(S(520), frame:GetTall() - py - S(12)))))
    end

    button.RefreshGangInbox()
end

local function CreateInboxButton(frame, parent)
    local GUI = BRICKS_SERVER.GangUI
    local S = GUI.S

    local inbox = vgui.Create("DButton", parent)
    inbox:Dock(RIGHT)
    inbox:DockMargin(8, 8, 8, 8)
    inbox:SetText("")
    inbox:SetWide(34)
    inbox.Unread = #InboxEntries()
    inbox.Paint = function(s, w, h)
        local a = GUI.Hover(s, s:IsHovered(), 12)
        draw.RoundedBox(S(6), 0, 0, w, h, GUI.C.Row)
        if a > 0.01 then
            draw.RoundedBox(S(6), 0, 0, w, h, ColorAlpha(color_white, 8 * a))
        end

        local icon = math.Round(h * 0.55)
        surface.SetDrawColor(255, 255, 255, 170 + 85 * a)
        surface.SetMaterial(inboxMat)
        surface.DrawTexturedRect(w / 2 - icon / 2, h / 2 - icon / 2, icon, icon)
    end
    inbox.PaintOver = function(s, w, h)
        if (s.Unread or 0) < 1 then return end

        local dot = S(8)
        draw.RoundedBox(dot / 2 + 2, w - dot - 1, -1, dot + 4, dot + 4, XeninUI.Theme.Primary)
        draw.RoundedBox(dot / 2, w - dot + 1, 1, dot, dot, GUI.C.Red)
    end
    inbox.DoClick = function(s)
        BuildInbox(frame, s)
    end

    local hookID = "BricksServerHooks_BRS_RefreshGangInbox_Dashboard_" .. tostring(inbox)
    hook.Add("BRS.Hooks.RefreshGangInbox", hookID, function()
        if not IsValid(inbox) then
            hook.Remove("BRS.Hooks.RefreshGangInbox", hookID)
            return
        end

        inbox.Unread = #InboxEntries()
        if inbox.RefreshGangInbox and IsValid(inbox.InboxPanel) then inbox.RefreshGangInbox() end
    end)

    return inbox
end

function PANEL:Init()
    self.MtyHwWebOptOut = true
    local S = BRICKS_SERVER.GangUI.S

    self.Xenin = true
    self.GangUIVersion = BRICKS_SERVER.GangUI.Version
    self:SetSize(math.min(ScrW() - S(80), S(1320)), math.min(ScrH() - S(80), S(800)))
    self:Center()
    self:MakePopup()
    self:SetTitle("MUTINY Gangs")

    self.Sidebar = TDLib("XeninUI.SidebarV2an", self)
    self.Sidebar:Stick(LEFT)

    local gangTable = (BRICKS_SERVER_GANGS or {})[LocalPlayer():GetGangID()]

    self.Sidebar.GangView = vgui.Create("XeninUI.Sidebar.Player", self.Sidebar)
    self.Sidebar.GangView:Dock(TOP)
    self.Sidebar.GangView:SetTall(50)
    self.Sidebar.GangView:SetColors({
        startColor = XeninUI.Theme.Primary,
        endColor = XeninUI.Theme.Primary
    }, {
        startColor = noAlpha,
        endColor = noAlpha
    })

    self.Sidebar.GangView.Avatar:Remove()
    self.Sidebar.GangView.Avatar = vgui.Create("bricks_server_gangicon", self.Sidebar.GangView)

    self:SetGangRows(gangTable)

    self.InboxButton = CreateInboxButton(self, self.Sidebar.GangView)

    self.Background = TDLib("XeninUI.Panel", self)
    self.Background:Stick(FILL)
    self.Background.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(6, 0, 0, w, h, XeninUI.Theme.Background, false, false, false, true)
    end

    self.pageWide = self:GetWide() - 220
    self.pageTall = self:GetTall()

    self.Sidebar:SetBody(self.Background)
    self:Refresh(gangTable)

    hook.Add("BRS.Hooks.RefreshGang", self, function(self, valuesChanged, refreshGang)
        if IsValid(self) then
            if not valuesChanged or valuesChanged["Roles"] or valuesChanged["Members"] or valuesChanged["Icon"] or valuesChanged["Owner"] or valuesChanged["Name"] then
                self:Refresh((BRICKS_SERVER_GANGS or {})[LocalPlayer():GetGangID()])
            end
        else
            hook.Remove("BRS.Hooks.RefreshGang", self)
        end
    end)

    hook.Add("BRS.Hooks.ConfigReceived", self, function(self, valuesChanged)
        if IsValid(self) then
            if not valuesChanged or valuesChanged.GANGS then
                self:Refresh((BRICKS_SERVER_GANGS or {})[LocalPlayer():GetGangID()])
            end
        else
            hook.Remove("BRS.Hooks.ConfigReceived", self)
        end
    end)
end

function PANEL:SetGangRows(gangTable)
    local view = self.Sidebar.GangView

    if gangTable then
        view.Avatar:SetIconURL(gangTable.Icon or "bricks_server/question.png")

        local group = LocalPlayer():GangGetGroupData()
        view:SetRows({
            {
                font = "XeninUI.Sidebar.Player.Name",
                text = gangTable.Name or "Gang",
                color = color_white
            },
            {
                font = "XeninUI.Sidebar.Player.Job",
                text = group and group[1] or "Member",
                color = group and group[2] or XeninUI.Theme.Red
            }
        })
    else
        view.Avatar:SetIconURL("https://cdn.mty.gg/1AjWKkj.png")
        view:SetRows({
            {
                font = "XeninUI.Sidebar.Player.Name",
                text = "No gang",
                color = color_white
            },
        })
    end
end

function PANEL:RecreateInformation(gangTable)
    self:SetGangRows(gangTable)

    if IsValid(self.InboxButton) then
        self.InboxButton.Unread = #InboxEntries()
        if self.InboxButton.RefreshGangInbox and IsValid(self.InboxButton.InboxPanel) then self.InboxButton.RefreshGangInbox() end
    end

    for k, v in ipairs(self.Sidebar.Sidebar) do
        if IsValid(v) then v:Remove() end
    end
    self.Sidebar.Sidebar = {}

    for k, v in ipairs(self.Sidebar.Panels) do
        if IsValid(v) then v:Remove() end
    end
    self.Sidebar.Panels = {}
    self.Sidebar.Active = nil

    self.Sidebar.Scroll:Clear()

    local defaultTab
    if gangTable then
        defaultTab = self.LastTab or "Dashboard"

        for i, v in ipairs(tabs) do
            if v.type == "divider" then
                self.Sidebar:CreateDivider(v.startColor, v.endColor)

                continue
            end

            if v.type == "tab" then
                local tab = self.Sidebar:CreatePanel(v.name, v.desc, v.panel, v.icon, v)
                tab.panelWide = self.pageWide
                tab.panelTall = self.pageTall
                tab.Frame = self

                if v.name == defaultTab then
                    tab:FillPanel(false)
                    tab.IsFilled = true
                end
            end
        end
    else
        defaultTab = "Create"

        for i, v in ipairs(noGangTabs) do
            local tab = self.Sidebar:CreatePanel(v.name, v.desc, v.panel, v.icon, v)
            tab.panelWide = self.pageWide
            tab.panelTall = self.pageTall
            tab.Frame = self

            tab:FillPanel()
            tab.IsFilled = true
        end
    end

    self.Sidebar:SetActiveByName(defaultTab)

    if IsValid(self.F4Navigator) then
        self.F4Navigator:Remove()
    end
    F4Menu:AddNavigator(self)
    local sidebarChildren = self.Sidebar:GetChildren()
    self.F4Navigator = sidebarChildren[#sidebarChildren]
end

function PANEL:Refresh(gangTable)
    if self.Sidebar and self.Sidebar.Active and self.Sidebar.Sidebar[self.Sidebar.Active] then
        self.LastTab = self.Sidebar.Sidebar[self.Sidebar.Active].Name
    end

    if not gangTable then
        self.LastTab = nil
    end

    self.Background:Clear()
    self:RecreateInformation(gangTable)
end

function PANEL:PerformLayout(w, h)
    self.BaseClass.PerformLayout(self, w, h)

    local sw = 0
    for i, v in ipairs(self.Sidebar.Sidebar) do
        surface.SetFont("XeninUI.SidebarV2.Name")
        local nameTw = surface.GetTextSize(v.Name or "")
        surface.SetFont(v.DescFont)
        local descTw = surface.GetTextSize(v.Desc or "")

        local tw = math.max(nameTw, descTw) + 8
        if v.Icon then
            tw = tw + 68
        end

        sw = math.max(sw, tw)
    end

    self.Sidebar:SetWide(math.max(220, sw or 0))
    self.pageWide = w - self.Sidebar:GetWide()
    self.pageTall = h
end

vgui.Register("bricks_server_gangmenuxenin", PANEL, "XeninUI.Frame")

timer.Create("BRS.GangMenu.Stale", 1, 600, function()
    local menu = BRICKS_SERVER_GANGMENU
    if not IsValid(menu) or menu.GangUIVersion == BRICKS_SERVER.GangUI.Version then
        timer.Remove("BRS.GangMenu.Stale")
        return
    end

    if not menu:IsVisible() then
        menu:Remove()
        timer.Remove("BRS.GangMenu.Stale")
    end
end)

hook.Add("InitPostEntity", "BRS.GangMenu.WarmIcons", function()
    timer.Simple(14, function()
        if not XeninUI or not XeninUI.WarmIcons then return end
        if not BRICKS_SERVER or not BRICKS_SERVER.GANGS then return end
        if not IsValid(LocalPlayer()) then return end

        local ids = {}
        for _, v in ipairs(tabs) do
            if v.icon then
                ids[#ids + 1] = v.icon
            end
        end
        for _, v in ipairs(noGangTabs) do
            if v.icon then
                ids[#ids + 1] = v.icon
            end
        end

        XeninUI:WarmIcons(ids)

        local gangTable = (BRICKS_SERVER_GANGS or {})[LocalPlayer():GetGangID()]
        if gangTable and isstring(gangTable.Icon) then
            BRICKS_SERVER.Func.GetImage(gangTable.Icon, function() end)
        end
    end)
end)

