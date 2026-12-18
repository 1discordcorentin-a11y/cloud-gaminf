-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/gangs/vgui/bricks_server_gangmenu_roles_x.lua
local PANEL = {}

local function SameColor(a, b)
    return a ~= nil and b ~= nil and a.r == b.r and a.g == b.g and a.b == b.b
end

local function CurrentRoles()
    return table.Copy(((BRICKS_SERVER_GANGS or {})[LocalPlayer():GetGangID()] or {}).Roles or {})
end

local function PermissionGroups()
    local groups, order = {}, {}

    for key, val in pairs(BRICKS_SERVER.DEVCONFIG.GangPermissions) do
        local category = val[2]
        if not groups[category] then
            groups[category] = {}
            order[#order + 1] = category
        end

        groups[category][#groups[category] + 1] = { key = key, name = val[1] }
    end

    table.sort(order, function(a, b)
        return string.lower(a) < string.lower(b)
    end)

    for _, category in ipairs(order) do
        table.sort(groups[category], function(a, b)
            return string.lower(a.name) < string.lower(b.name)
        end)
    end

    return order, groups
end

function PANEL:Init()
end

function PANEL:ShowUnsaved(show)
    if not IsValid(self.unsavedBar) then return end

    self.unsavedBar:SetVisible(show)
    self:InvalidateLayout()
end

function PANEL:SettingChanged()
    if self.roleChanged then return end

    self.roleChanged = true
    self:ShowUnsaved(true)
end

function PANEL:SaveRoles()
    local rolesData = util.Compress(util.TableToJSON(self.rolesTableCopy))
    net.Start("BRS.Net.SaveGangRoles")
        net.WriteData(rolesData, string.len(rolesData))
    net.SendToServer()

    self.roleChanged = false
    self:ShowUnsaved(false)
end

function PANEL:ResetRoles()
    self.roleChanged = false
    self.rolesTableCopy = CurrentRoles()
    self:ShowUnsaved(false)

    self.RefreshPanel()
end

function PANEL:BuildUnsavedBar()
    local G = BRICKS_SERVER.GangUI
    local S, jf, C = G.S, G.Font, G.C

    local bar = vgui.Create("Panel", self)
    bar:Dock(BOTTOM)
    bar:SetTall(S(60))
    bar:DockMargin(0, S(10), 0, 0)
    bar:DockPadding(S(16), S(10), S(10), S(10))
    bar:SetVisible(false)
    bar.Paint = function(s, w, h)
        G.PaintCard(w, h)
        draw.SimpleText("Unsaved changes", jf(15), S(16), h / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    self.unsavedBar = bar

    local function SaveState()
        if G.Can("EditRoles") then return "Save changes", "confirm" end

        return "No permission", "disabled"
    end

    local saveLabel, saveKind = SaveState()
    local save = G.Button(bar, saveLabel, saveKind, function()
        if not G.Can("EditRoles") then return end

        self:SaveRoles()
    end)
    save:Dock(RIGHT)
    save:FitWidth()

    local reset = G.Button(bar, "Reset", "secondary", function()
        self:ResetRoles()
    end)
    reset:Dock(RIGHT)
    reset:DockMargin(0, 0, S(8), 0)
    reset:FitWidth()

    bar.Think = function(s)
        local label, kind = SaveState()
        if save.Kind ~= kind then save:SetKind(kind) end
        if save.Label ~= label then
            save.Label = label
            save:FitWidth()
        end
    end
end

function PANEL:BuildEditor(k, rank)
    local G = BRICKS_SERVER.GangUI
    local S, jf, C = G.S, G.Font, G.C

    rank[2] = rank[2] or Color(189, 195, 199)
    rank[3] = istable(rank[3]) and rank[3] or {}

    local card = vgui.Create("Panel", self.sheet.Content)
    card:Dock(FILL)
    card:DockPadding(S(12), S(12), S(6), S(12))
    card.Paint = function(s, w, h)
        G.PaintCard(w, h)
    end

    local scroll = G.Scroll(card)

    G.Section(scroll, "Name", nil, true)

    local name = G.Entry(nil, "Rank name", jf(16), function(text)
        if rank[1] == text then return end

        self:SettingChanged()
        rank[1] = text
    end)
    name:SetText(rank[1] or "")
    scroll:Add(name)
    name:Dock(TOP)
    name:SetTall(S(42))
    name:DockMargin(0, 0, S(6), 0)

    G.Section(scroll, "Colour")

    local mixer = vgui.Create("XeninUI.ColorMixer.Fixed")
    scroll:Add(mixer)
    mixer:Dock(TOP)
    mixer:SetTall(S(110))
    mixer:DockMargin(0, 0, S(6), 0)
    mixer:SetValue(rank[2])

    for _, input in ipairs({ mixer.rInput, mixer.gInput, mixer.bInput }) do
        if IsValid(input) then
            input.backColor = XeninUI.Theme.Background
            if input.SetBackgroundColor then input:SetBackgroundColor(XeninUI.Theme.Background) end
        end
    end

    mixer.ColChanged = function(s, col)
        if SameColor(rank[2], col) then return end

        self:SettingChanged()
        rank[2] = col
    end

    local order, groups = PermissionGroups()

    for _, category in ipairs(order) do
        G.Section(scroll, category .. " permissions")

        for _, perm in ipairs(groups[category]) do
            local row = vgui.Create("DButton")
            scroll:Add(row)
            row:Dock(TOP)
            row:SetTall(S(40))
            row:DockMargin(0, 0, S(6), S(6))
            row:SetText("")

            local toggle = vgui.Create("XeninUI.Checkbox.Slider", row)
            toggle:Dock(RIGHT)
            toggle:DockMargin(0, S(10), S(12), S(10))
            toggle:SetWide(S(50))
            if toggle.SetOffColor then toggle:SetOffColor(XeninUI.Theme.Background) end
            toggle:SetState(rank[3][perm.key] or false)
            toggle:UpdateState(true)
            row.HoverChild = toggle

            local function Apply(value)
                if (rank[3][perm.key] or false) == value then return end

                self:SettingChanged()
                rank[3][perm.key] = value
            end

            toggle.OnStateChanged = function(s, value)
                Apply(value)
            end

            row.Paint = function(s, w, h)
                G.PaintRow(s, w, h, false)
                draw.SimpleText(G.Fit(perm.name, jf(15), w - S(96)), jf(15), S(12), h / 2, C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end

            row.DoClick = function()
                local value = not (rank[3][perm.key] or false)
                toggle:SetState(value)
                toggle:UpdateState()
                Apply(value)
            end
        end
    end

    local actions = vgui.Create("Panel")
    scroll:Add(actions)
    actions:Dock(TOP)
    actions:SetTall(S(40))
    actions:DockMargin(0, S(10), S(6), 0)

    local clear = G.Button(actions, "Clear permissions", "secondary", function()
        self:SettingChanged()
        rank[3] = {}

        self.RefreshPanel()
    end)
    clear:Dock(LEFT)

    local delete = G.Button(actions, "Delete rank", "danger", function()
        if table.Count(self.rolesTableCopy) <= 1 then
            notification.AddLegacy(BRICKS_SERVER.Func.L("gangRankLowLimit"), 1, 5)
            return
        end

        G.Confirm("Delete rank", BRICKS_SERVER.Func.L("gangDeleteRankQuery"), "Delete", "danger", function()
            if not IsValid(self) then return end

            if table.Count(self.rolesTableCopy) <= 1 then
                notification.AddLegacy(BRICKS_SERVER.Func.L("gangRankLowLimit"), 1, 5)
                return
            end

            self:SettingChanged()
            table.remove(self.rolesTableCopy, k)

            self.RefreshPanel(self.rolesTableCopy[math.min(k, #self.rolesTableCopy)])
        end)
    end)
    delete:Dock(FILL)
    delete:DockMargin(S(8), 0, 0, 0)

    actions.PerformLayout = function(s, w, h)
        local half = math.floor((w - S(8)) / 2)
        if clear:GetWide() ~= half then clear:SetWide(half) end
    end

    return card
end

function PANEL:FillPanel()
    local G = BRICKS_SERVER.GangUI
    local S, C = G.S, G.C

    G.Page(self)

    self.roleChanged = false
    self.rolesTableCopy = CurrentRoles()

    local header = G.Header(self, "Ranks", function()
        local count = #(self.rolesTableCopy or {})
        return count .. (count == 1 and " rank" or " ranks") .. ", drag to reorder"
    end)

    header:AddButton("Add rank", "secondary", function()
        if table.Count(self.rolesTableCopy) >= BRICKS_SERVER.DEVCONFIG.GangRankLimit then
            notification.AddLegacy(BRICKS_SERVER.Func.L("gangRankLimit", BRICKS_SERVER.DEVCONFIG.GangRankLimit), 1, 5)
            return
        end

        self:SettingChanged()

        local rank = { BRICKS_SERVER.Func.L("gangNewRank"), Color(189, 195, 199), {} }
        table.insert(self.rolesTableCopy, rank)

        self.RefreshPanel(rank)
    end)

    self:BuildUnsavedBar()

    self.sheet = vgui.Create("bricks_server_colsheet_ranks_x", self)
    self.sheet:Dock(FILL)

    function self.RefreshPanel(focus)
        local sheet = self.sheet
        if not IsValid(sheet) then return end

        local active = sheet.ActiveButton
        if IsValid(active) then
            self.previousRank = active.rankTable
            self.previousSheet = (active.rankTable and active.rankTable[1]) or active.label
        end

        sheet:ClearSheets()

        local draggingButton, dragTarget
        local dropSections, buttons = {}, {}

        local function addDropSection(belowRank)
            local dropSection = vgui.Create("DPanel")
            sheet.List:Add(dropSection)
            dropSection:Dock(TOP)
            dropSection:DockMargin(0, 0, S(6), 0)
            dropSection:SetTall(0)
            dropSection.belowRank = belowRank
            dropSection.Paint = function(s, w, h)
                if h > S(6) then
                    G.PaintWell(0, 0, w, h - S(6), S(6))
                end
            end
            dropSection.Think = function(s)
                if s:GetTall() == 0 then return end

                if not IsValid(draggingButton) or dragTarget ~= s then
                    s:SetTall(0)
                    return
                end

                local aboveButton, belowButton = buttons[belowRank], buttons[belowRank + 1]
                local aboveHovered = IsValid(aboveButton) and aboveButton:IsHovered()
                local belowHovered = IsValid(belowButton) and belowButton:IsHovered()

                if not s:IsHovered() and not aboveHovered and not belowHovered then
                    s:SetTall(0)
                end
            end

            dropSections[belowRank] = dropSection
        end

        addDropSection(0)

        for k, rank in ipairs(self.rolesTableCopy) do
            local editor = self:BuildEditor(k, rank)

            local rankSheet = sheet:AddSheet(function()
                return rank[1] or ""
            end, editor, function()
                return rank[2] or C.Muted
            end)

            local button = rankSheet.Button
            button.rankID = k
            button.rankTable = rank
            button:Droppable("droppableRank")
            button.Think = function(s)
                if s:IsDragging() then
                    if draggingButton ~= s then
                        draggingButton = s
                    end
                elseif IsValid(draggingButton) then
                    if draggingButton == s then
                        draggingButton = nil
                    end

                    if s:IsHovered() then
                        local w, h = s:GetWide(), s:GetTall()
                        local cursorX, cursorY = input.GetCursorPos()
                        local toScreenX, toScreenY = s:LocalToScreen(0, 0)

                        if cursorX > toScreenX and cursorX < toScreenX + w then
                            local targetPanel

                            if cursorY > toScreenY and cursorY < toScreenY + (h / 2) then
                                targetPanel = dropSections[k - 1]
                            elseif cursorY > toScreenY + (h / 2) and cursorY < toScreenY + h then
                                targetPanel = dropSections[k]
                            end

                            if IsValid(targetPanel) and IsValid(draggingButton) and targetPanel:GetTall() == 0 and targetPanel.belowRank ~= draggingButton.rankID - 1 and targetPanel.belowRank ~= draggingButton.rankID then
                                dragTarget = targetPanel
                                targetPanel:SetTall(S(46))
                            end
                        end
                    end
                end
            end
            button.OnStopDragging = function(s)
                s.Dragging = false

                local target = dragTarget
                dragTarget = nil

                if not IsValid(target) or target:GetTall() == 0 then return end

                local dropPanelRank = s.rankID
                local receiverRank = target.belowRank

                if dropPanelRank == receiverRank then return end

                local newRankPos = receiverRank < dropPanelRank and receiverRank + 1 or receiverRank
                if newRankPos == dropPanelRank then return end

                local moved = table.remove(self.rolesTableCopy, dropPanelRank)
                table.insert(self.rolesTableCopy, newRankPos, moved)

                self:SettingChanged()

                self.RefreshPanel()
            end

            buttons[k] = button

            addDropSection(k)
        end

        if #self.rolesTableCopy == 0 then
            G.Empty(sheet.Content, "No ranks", "Add a rank to get started")
        end

        local want = focus or self.previousRank
        if want then
            for _, item in ipairs(sheet.Items) do
                if item.Button.rankTable == want then
                    sheet:SetActiveButton(item.Button)
                    return
                end
            end
        end

        if self.previousSheet then
            sheet:SetActiveSheet(self.previousSheet)
        end
    end

    self.RefreshPanel()
end

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_gangmenu_roles_x", PANEL, "DPanel")

