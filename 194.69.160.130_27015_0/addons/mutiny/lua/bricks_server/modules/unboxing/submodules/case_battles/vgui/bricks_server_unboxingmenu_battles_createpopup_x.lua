-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/submodules/case_battles/vgui/bricks_server_unboxingmenu_battles_createpopup_x.lua
BRICKS_SERVER.UNBOXING.CASE_BATTLES = BRICKS_SERVER.UNBOXING.CASE_BATTLES or {}
CaseBattles = BRICKS_SERVER.UNBOXING.CASE_BATTLES
local CaseBattles = CaseBattles
local IsValid = IsValid
local pairs = pairs
local ipairs = ipairs
local math_floor = math.floor
local math_max = math.max
local math_min = math.min

local PANEL = {}

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

local grey = Color(150, 150, 150)
local darkGrey = Color(40, 40, 40, 200)
local cardBack = Color(49, 49, 49, 255)

function PANEL:Init()
    self.SelectedCases = {}
    self.PrivateBattle = false
    self.BattleSize = 2
    self.BattleMode = CaseBattles.CONFIG.DefaultMode
    self.PreInvitations = {}
    self.SortMode = "rarity_high"
end

function PANEL:TotalSelectedCases()
    local total = 0
    for _, q in pairs(self.SelectedCases) do total = total + q end
    return total
end

function PANEL:HasSelection()
    return self:TotalSelectedCases() > 0
end

function PANEL:TotalMoneyCost()
    local total = 0
    for cid, q in pairs(self.SelectedCases) do
        local _, mon = CaseBattles.CalculateCaseCost(cid, q, LocalPlayer())
        total = total + mon
    end
    return total
end

function PANEL:CanCreate()
    if not self:HasSelection() then return false, "Add at least one case." end
    if not LocalPlayer():canAfford(self:TotalMoneyCost()) then return false, "You can't afford this." end
    return true
end

function PANEL:CreatePopout()
    self.panelWide, self.panelTall = self:GetSize()
    self.popoutWide, self.popoutTall = math_min(self.panelWide * 0.85, 1200), math_min(self.panelTall * 0.92, 900)

    self.popoutPanel = BRICKS_SERVER.Func.CreatePopoutPanel(self, self.panelWide, self.panelTall, self.popoutWide, self.popoutTall)
    self.popoutPanel.Paint = function(_, w, h)
        draw.RoundedBox(8, 0, 0, w, h, XeninUI.Theme.Background)
    end
    self.popoutPanel.OnRemove = function() self:Remove() end

    self.topBar = vgui.Create("DPanel", self.popoutPanel)
    self.topBar:Dock(TOP)
    self.topBar:SetTall(Scale(48))
    self.topBar:DockMargin(Scale(12), Scale(12), Scale(12), 0)
    self.topBar.Paint = function(_, w, h)
        XeninUI:DrawRoundedBox(4, 0, 0, w, h, XeninUI.Theme.Navbar)

        local total = self:TotalSelectedCases()
        local limit = CaseBattles.CONFIG.CaseLimit

        draw.SimpleText("Create a battle", "BRS_X_Unboxing_20", Scale(16), h/2 - Scale(10), color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(total .. " / " .. limit .. " cases", "BRS_X_Unboxing_14", Scale(16), h/2 + Scale(12), grey, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local cost = self:TotalMoneyCost()
        local col = LocalPlayer():canAfford(cost) and color_white or XeninUI.Theme.Red
        draw.SimpleText(BRICKS_SERVER.UNBOXING.Func.FormatCurrency(cost), "BRS_X_Unboxing_20", w - Scale(16), h/2 - Scale(10), col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        draw.SimpleText("Total cost", "BRS_X_Unboxing_14", w - Scale(16), h/2 + Scale(12), grey, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    self.buttonBar = vgui.Create("DPanel", self.popoutPanel)
    self.buttonBar:Dock(BOTTOM)
    self.buttonBar:SetTall(Scale(44))
    self.buttonBar:DockMargin(Scale(12), 0, Scale(12), Scale(12))
    self.buttonBar.Paint = function() end

    self.cancelButton = vgui.Create("DButton", self.buttonBar)
    self.cancelButton:Dock(LEFT)
    self.cancelButton:SetWide(Scale(160))
    self.cancelButton:DockMargin(0, 0, Scale(8), 0)
    self.cancelButton:SetText("")
    self.cancelButton.A = 0
    self.cancelButton.Paint = function(s, w, h)
        if not s:IsDown() and s:IsHovered() then s.A = math_min(s.A + 18, 200) else s.A = math_max(s.A - 18, 0) end
        draw.RoundedBox(4, 0, 0, w, h, XeninUI.Theme.Navbar)
        draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Red, s.A))
        draw.SimpleText("Cancel", "BRS_X_Unboxing_18", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.cancelButton.DoClick = self.popoutPanel.ClosePopout

    self.confirmButton = vgui.Create("DButton", self.buttonBar)
    self.confirmButton:Dock(FILL)
    self.confirmButton:SetText("")
    self.confirmButton.A = 0
    self.confirmButton.Paint = function(s, w, h)
        local ok, reason = self:CanCreate()
        local col = ok and XeninUI.Theme.Green or grey

        if ok then
            if not s:IsDown() and s:IsHovered() then s.A = math_min(s.A + 18, 200) else s.A = math_max(s.A - 18, 0) end
        else
            s.A = 0
        end

        draw.RoundedBox(4, 0, 0, w, h, XeninUI.Theme.Navbar)
        draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(col, math_max(120, s.A)))
        draw.SimpleText(ok and "Create battle" or (reason or "Cannot create"), "BRS_X_Unboxing_18", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.confirmButton.DoClick = function()
        local ok, reason = self:CanCreate()
        if not ok then
            MutinyChat.AddText("Case Battles", CaseBattles.CONFIG.PrefixColor, CaseBattles.CONFIG.Prefix, color_white, reason or "")
            return
        end

        net.Start("CaseBattles:CreateBattle")
            net.WriteTable(self.SelectedCases)
            net.WriteUInt(self.BattleSize, 3)
            net.WriteTable(self.PreInvitations)
            net.WriteString(self.PrivateBattle and "private" or "public")
            net.WriteString(self.BattleMode)
        net.SendToServer()
        self.popoutPanel:ClosePopout()
    end

    self.body = vgui.Create("DPanel", self.popoutPanel)
    self.body:Dock(FILL)
    self.body:DockMargin(Scale(12), Scale(12), Scale(12), Scale(12))
    self.body:DockPadding(0, 0, 0, 0)
    self.body.Paint = function() end

    self.left = vgui.Create("DPanel", self.body)
    self.left:Dock(LEFT)
    self.left:SetWide(self.popoutWide * 0.6)
    self.left:DockMargin(0, 0, Scale(8), 0)
    self.left.Paint = function(_, w, h)
        XeninUI:DrawRoundedBox(4, 0, 0, w, h, XeninUI.Theme.Navbar)
    end

    self.right = vgui.Create("DPanel", self.body)
    self.right:Dock(FILL)
    self.right.Paint = function(_, w, h)
        XeninUI:DrawRoundedBox(4, 0, 0, w, h, XeninUI.Theme.Navbar)
    end

    self:BuildCaseList()
    self:BuildOptions()
end

local sortLabels = {
    rarity_high = "Rarity: High → Low",
    rarity_low  = "Rarity: Low → High",
    price_high  = "Price: High → Low",
    price_low   = "Price: Low → High",
    name_az     = "Name: A → Z",
}

function PANEL:BuildCaseList()
    local searchBar = vgui.Create("XeninUI.TextEntry", self.left)
    searchBar:Dock(TOP)
    searchBar:DockMargin(Scale(10), Scale(10), Scale(10), 0)
    searchBar:SetTall(Scale(36))
    searchBar:SetPlaceholder("Search store cases...")
    searchBar:SetFont("BRICKS_SERVER_Font30B")
    searchBar:SetUpdateOnType(true)
    searchBar:SetTextColor(color_white)
    self.searchBar = searchBar

    local sortRow = vgui.Create("DPanel", self.left)
    sortRow:Dock(TOP)
    sortRow:SetTall(Scale(36))
    sortRow:DockMargin(Scale(10), Scale(8), Scale(10), 0)
    sortRow.Paint = function() end

    self.sortBtn = vgui.Create("DButton", sortRow)
    self.sortBtn:Dock(FILL)
    self.sortBtn:SetText("")
    self.sortBtn.Paint = function(s, w, h)
        XeninUI:DrawRoundedBox(4, 0, 0, w, h, XeninUI.Theme.Background)
        draw.SimpleText("Sort  ·  " .. (sortLabels[self.SortMode] or "Default"), "BRS_X_Unboxing_14", Scale(12), h/2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("▼", "BRS_X_Unboxing_14", w - Scale(12), h/2, grey, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
    self.sortBtn.DoClick = function(s)
        local dropdown = XeninUI:DropdownPopup(s:LocalToScreen(0, s:GetTall()))
        for mode, label in pairs(sortLabels) do
            dropdown:AddChoice(label, function()
                self.SortMode = mode
                self:RefreshCases()
            end, color_white, XeninUI.Theme.Accent)
        end
    end

    self.scrollPanel = vgui.Create("XeninUI.ScrollPanel", self.left)
    self.scrollPanel:Dock(FILL)
    self.scrollPanel:DockMargin(Scale(10), Scale(8), Scale(10), Scale(10))

    searchBar.OnValueChange = function() self:RefreshCases() end

    if table.IsEmpty(CaseBattles.EligibleCases) then
        net.Start("CaseBattles:EligibleCases")
        net.SendToServer()
        hook.Add("CaseBattles:EligibleCasesUpdated", self, function() self:RefreshCases() end)
    end

    self:RefreshCases()
end

local function caseDisplayInfo(cid)
    local cfg = CaseBattles.GetCase(cid)
    if not cfg then return nil end
    local rarityInfo, rarityKey = BRICKS_SERVER.Func.GetRarityInfo(cfg.Rarity or "")
    return cfg, rarityInfo, rarityKey
end

function PANEL:RefreshCases()
    if not IsValid(self.scrollPanel) then return end
    self.scrollPanel:Clear()

    local eligible = CaseBattles.GetEligibleCases() or {}
    local search = string.lower(self.searchBar and self.searchBar:GetText() or "")

    local items = {}
    for cid in pairs(eligible) do
        local cfg, rarityInfo, rarityKey = caseDisplayInfo(cid)
        if not cfg then continue end
        if search ~= "" and not string.find(string.lower(cfg.Name or ""), search, 1, true) then continue end
        items[#items + 1] = {
            id = cid,
            cfg = cfg,
            rarityKey = rarityKey,
            rarityInfo = rarityInfo,
            price = CaseBattles.GetCasePrice(cid),
        }
    end

    local mode = self.SortMode
    table.sort(items, function(a, b)
        local invA = (LocalPlayer():GetUnboxingInventory()["CASE_" .. a.id] or 0) > 0
        local invB = (LocalPlayer():GetUnboxingInventory()["CASE_" .. b.id] or 0) > 0
        if invA ~= invB then return invA end

        if mode == "rarity_low" then return a.rarityKey < b.rarityKey
        elseif mode == "price_high" then return a.price > b.price
        elseif mode == "price_low"  then return a.price < b.price
        elseif mode == "name_az"    then return (a.cfg.Name or "") < (b.cfg.Name or "")
        else return a.rarityKey > b.rarityKey end
    end)

    for _, e in ipairs(items) do
        self:BuildCaseRow(e)
    end
end

function PANEL:BuildCaseRow(entry)
    local cid = entry.id
    local cfg = entry.cfg
    local rarityColor = BRICKS_SERVER.Func.GetRarityColor(entry.rarityInfo)
    local globalKey = "CASE_" .. cid

    local row = vgui.Create("DPanel", self.scrollPanel)
    row:Dock(TOP)
    row:DockMargin(0, 0, 0, Scale(6))
    row:SetTall(Scale(72))
    row.Paint = function(_, w, h)
        local selected = (self.SelectedCases[cid] or 0) > 0
        draw.RoundedBox(4, 0, 0, w, h, selected and ColorAlpha(rarityColor, 60) or XeninUI.Theme.Background)
        draw.RoundedBoxEx(4, 0, 0, 4, h, rarityColor, true, false, true, false)
    end

    local model = vgui.Create("bricks_server_unboxing_itemdisplay_x", row)
    model:Dock(LEFT)
    model:DockMargin(Scale(8), Scale(4), Scale(4), Scale(4))
    model:SetWide(Scale(64))
    model:SetItemData("CASE", cfg)
    model:SetIconSizeAdjust(0.75)

    local owned = LocalPlayer():GetUnboxingInventory()[globalKey] or 0

    local info = vgui.Create("XeninUI.TextRows.an", row)
    info:Dock(FILL)
    info:DockMargin(Scale(4), Scale(6), Scale(4), Scale(6))
    info:SetRows({
        { font = "BRS_X_Unboxing_16", text = cfg.Name or "?", color = color_white },
        { font = "BRS_X_Unboxing_14", text = entry.rarityInfo[1] or "", color = rarityColor },
        { font = "BRS_X_Unboxing_14", text = (owned > 0 and (owned .. " owned  ·  ") or "") .. BRICKS_SERVER.UNBOXING.Func.FormatCurrency(entry.price) .. " each", color = grey },
    })

    local controls = vgui.Create("DPanel", row)
    controls:Dock(RIGHT)
    controls:DockMargin(0, Scale(8), Scale(8), Scale(8))
    controls:SetWide(Scale(140))
    controls.Paint = function(_, w, h)
        draw.RoundedBox(4, 0, 0, w, h, XeninUI.Theme.Background)
    end

    local quantityEntry

    local minus = vgui.Create("DButton", controls)
    minus:Dock(LEFT)
    minus:SetWide(Scale(36))
    minus:SetText("")
    minus.Paint = function(_, w, h)
        draw.RoundedBoxEx(4, 0, 0, w, h, XeninUI.Theme.Red, true, false, true, false)
        draw.SimpleText("−", "BRS_X_Unboxing_20", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    minus.DoClick = function()
        local cur = self.SelectedCases[cid] or 0
        if cur <= 0 then return end
        self.SelectedCases[cid] = cur - 1
        if self.SelectedCases[cid] <= 0 then self.SelectedCases[cid] = nil end
        if IsValid(quantityEntry) then quantityEntry:SetValue(self.SelectedCases[cid] or 0) end
        self:RefreshSelectedGrid()
    end

    local plus = vgui.Create("DButton", controls)
    plus:Dock(RIGHT)
    plus:SetWide(Scale(36))
    plus:SetText("")
    plus.Paint = function(_, w, h)
        draw.RoundedBoxEx(4, 0, 0, w, h, XeninUI.Theme.Green, false, true, false, true)
        draw.SimpleText("+", "BRS_X_Unboxing_20", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    plus.DoClick = function()
        if self:TotalSelectedCases() >= CaseBattles.CONFIG.CaseLimit then return end
        self.SelectedCases[cid] = (self.SelectedCases[cid] or 0) + 1
        if IsValid(quantityEntry) then quantityEntry:SetValue(self.SelectedCases[cid] or 0) end
        self:RefreshSelectedGrid()
    end

    quantityEntry = vgui.Create("DTextEntry", controls)
    quantityEntry:Dock(FILL)
    quantityEntry:SetFont("BRS_X_Unboxing_18")
    quantityEntry:SetNumeric(true)
    quantityEntry:SetDrawLanguageID(false)
    quantityEntry:SetUpdateOnType(false)
    quantityEntry:SetPaintBackground(false)
    quantityEntry:SetValue(self.SelectedCases[cid] or 0)
    quantityEntry.Paint = function(s, w, h)
        if not s:HasFocus() then
            draw.SimpleText("× " .. (self.SelectedCases[cid] or 0), "BRS_X_Unboxing_18", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            return
        end
        s:DrawTextEntryText(color_white, XeninUI.Theme.Accent, color_white)
    end
    quantityEntry.OnEnter = function(s) s:KillFocus() end
    quantityEntry.OnLoseFocus = function(s)
        local typed = math_floor(tonumber(s:GetValue()) or 0)
        local others = self:TotalSelectedCases() - (self.SelectedCases[cid] or 0)
        local maxThis = math_max(0, CaseBattles.CONFIG.CaseLimit - others)
        typed = math_max(0, math_min(typed, maxThis))
        if typed <= 0 then
            self.SelectedCases[cid] = nil
        else
            self.SelectedCases[cid] = typed
        end
        s:SetValue(self.SelectedCases[cid] or 0)
        self:RefreshSelectedGrid()
    end
end

function PANEL:BuildOptions()
    local function header(parent, title)
        local p = vgui.Create("DPanel", parent)
        p:Dock(TOP)
        p:SetTall(Scale(28))
        p:DockMargin(Scale(12), Scale(12), Scale(12), Scale(4))
        p.Paint = function(_, w, h)
            draw.SimpleText(title, "BRS_X_Unboxing_16", 0, h/2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    header(self.right, "Player limit")

    local sizeRow = vgui.Create("DPanel", self.right)
    sizeRow:Dock(TOP)
    sizeRow:SetTall(Scale(40))
    sizeRow:DockMargin(Scale(12), 0, Scale(12), 0)
    sizeRow.Paint = function() end
    sizeRow.PerformLayout = function(s, w)
        local children = s:GetChildren()
        local n = #children
        if n == 0 then return end
        local each = (w - (n - 1) * Scale(6)) / n
        for i, c in ipairs(children) do c:SetPos((i - 1) * (each + Scale(6)), 0) c:SetSize(each, Scale(40)) end
    end

    for i = 2, CaseBattles.CONFIG.MaxAllowedParticipants do
        local btn = vgui.Create("DButton", sizeRow)
        btn:SetText("")
        btn.Paint = function(_, w, h)
            local sel = self.BattleSize == i
            draw.RoundedBox(4, 0, 0, w, h, sel and XeninUI.Theme.Accent or XeninUI.Theme.Background)
            draw.SimpleText(i, "BRS_X_Unboxing_20", w/2, h/2 - Scale(7), color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText("players", "BRS_X_Unboxing_12", w/2, h/2 + Scale(10), sel and color_white or grey, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        btn.DoClick = function() self.BattleSize = i self:RefreshInvitations() end
    end

    header(self.right, "Mode")

    local modeRow = vgui.Create("DPanel", self.right)
    modeRow:Dock(TOP)
    modeRow:SetTall(Scale(44))
    modeRow:DockMargin(Scale(12), 0, Scale(12), 0)
    modeRow.Paint = function() end
    modeRow.PerformLayout = function(s, w)
        local children = s:GetChildren()
        local n = #children
        if n == 0 then return end
        local each = (w - (n - 1) * Scale(6)) / n
        for i, c in ipairs(children) do c:SetPos((i - 1) * (each + Scale(6)), 0) c:SetSize(each, Scale(44)) end
    end

    for _, m in ipairs(CaseBattles.CONFIG.Modes) do
        local btn = vgui.Create("DButton", modeRow)
        btn:SetText("")
        btn.Paint = function(_, w, h)
            local sel = self.BattleMode == m.id
            local accent = m.id == "crazy" and XeninUI.Theme.Purple or XeninUI.Theme.Accent
            draw.RoundedBox(4, 0, 0, w, h, sel and accent or XeninUI.Theme.Background)
            draw.SimpleText(m.label, "BRS_X_Unboxing_16", w/2, h/2 - Scale(8), color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(m.desc, "BRS_X_Unboxing_12", w/2, h/2 + Scale(9), sel and color_white or grey, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        btn.DoClick = function() self.BattleMode = m.id end
    end

    header(self.right, "Privacy")

    local privacyRow = vgui.Create("DPanel", self.right)
    privacyRow:Dock(TOP)
    privacyRow:SetTall(Scale(40))
    privacyRow:DockMargin(Scale(12), 0, Scale(12), 0)
    privacyRow.Paint = function() end
    privacyRow.PerformLayout = function(s, w)
        local children = s:GetChildren()
        local n = #children
        if n == 0 then return end
        local each = (w - (n - 1) * Scale(6)) / n
        for i, c in ipairs(children) do c:SetPos((i - 1) * (each + Scale(6)), 0) c:SetSize(each, Scale(40)) end
    end

    for i = 1, 2 do
        local isPrivateBtn = (i == 2)
        local btn = vgui.Create("DButton", privacyRow)
        btn:SetText("")
        btn.Paint = function(_, w, h)
            local sel = self.PrivateBattle == isPrivateBtn
            local col = sel and (isPrivateBtn and XeninUI.Theme.Orange or XeninUI.Theme.Accent) or XeninUI.Theme.Background
            draw.RoundedBox(4, 0, 0, w, h, col)
            draw.SimpleText(isPrivateBtn and "Private" or "Public", "BRS_X_Unboxing_16", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        btn.DoClick = function() self.PrivateBattle = isPrivateBtn self:RefreshInvitations() end
    end

    header(self.right, "Invitations")

    self.invitationsContainer = vgui.Create("DPanel", self.right)
    self.invitationsContainer:Dock(TOP)
    self.invitationsContainer:SetTall(Scale(80))
    self.invitationsContainer:DockMargin(Scale(12), 0, Scale(12), 0)
    self.invitationsContainer.Paint = function() end
    self.invitationsContainer.PerformLayout = function(s, w, h)
        local children = s:GetChildren()
        local n = #children
        if n == 0 then return end
        local each = (w - (n - 1) * Scale(6)) / n
        for i, c in ipairs(children) do c:SetPos((i - 1) * (each + Scale(6)), 0) c:SetSize(each, h) end
    end

    header(self.right, "Selected cases")

    self.selectedGridContainer = vgui.Create("DScrollPanel", self.right)
    self.selectedGridContainer:Dock(FILL)
    self.selectedGridContainer:DockMargin(Scale(12), 0, Scale(12), Scale(12))

    self.selectedGrid = vgui.Create("DIconLayout", self.selectedGridContainer)
    self.selectedGrid:Dock(TOP)
    self.selectedGrid:SetSpaceY(6)
    self.selectedGrid:SetSpaceX(6)

    self:RefreshInvitations()
    self:RefreshSelectedGrid()
end

function PANEL:RefreshInvitations()
    if not IsValid(self.invitationsContainer) then return end
    self.invitationsContainer:Clear()

    local slots = self.BattleSize - 1
    for i = 1, CaseBattles.CONFIG.MaxAllowedParticipants - 1 do
        if i > slots then
            local lock = vgui.Create("DPanel", self.invitationsContainer)
            lock.Paint = function(_, w, h)
                draw.RoundedBox(4, 0, 0, w, h, darkGrey)
                draw.SimpleText("Locked", "BRS_X_Unboxing_14", w/2, h/2, grey, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
            continue
        end

        local invSid = self.PreInvitations[i]
        if not invSid then
            local btn = vgui.Create("DButton", self.invitationsContainer)
            btn:SetText("")
            btn.A = 80
            btn.Paint = function(s, w, h)
                draw.RoundedBox(4, 0, 0, w, h, darkGrey)
                draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Accent, s.A))
                draw.SimpleText("+ Invite", "BRS_X_Unboxing_14", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
            btn.OnCursorEntered = function(s) s:Lerp("A", 200) end
            btn.OnCursorExited = function(s) s:Lerp("A", 80) end
            btn.DoClick = function()
                local options = {}
                for _, v in ipairs(player.GetAll()) do
                    if v == LocalPlayer() then continue end
                    if table.HasValue(self.PreInvitations, v:SteamID64()) then continue end
                    options[#options + 1] = v
                end
                local q = vgui.Create("XeninUI.Query")
                q:SetSize(ScrW(), ScrH())
                q:SetCustomWidth(400)
                q:SetBackgroundHeight(Scale(200))
                q:Center()
                q:MakePopup()
                q:SetOption(options)
                q:SetTitle("Invite a player")
                q:SetText("Pick a player to invite.")
                q:SetAccept("Invite", function(_, _, _, sid64)
                    self.PreInvitations[#self.PreInvitations + 1] = sid64
                    self:RefreshInvitations()
                end)
            end
            continue
        end

        local p = player.GetBySteamID64(invSid)
        if not IsValid(p) then
            table.remove(self.PreInvitations, i)
            self:RefreshInvitations()
            return
        end

        local slot = vgui.Create("DPanel", self.invitationsContainer)
        slot.Paint = function(_, w, h)
            draw.RoundedBox(4, 0, 0, w, h, darkGrey)
        end

        local av = vgui.Create("AvatarImage", slot)
        av:SetPlayer(p, 64)
        local rm = vgui.Create("DButton", slot)
        rm:SetText("")
        rm.Paint = function(_, w, h)
            draw.RoundedBox(4, 0, 0, w, h, XeninUI.Theme.Red)
            draw.SimpleText("X", "BRS_X_Unboxing_14", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        rm.DoClick = function()
            table.remove(self.PreInvitations, i)
            self:RefreshInvitations()
        end

        local nameLabel = vgui.Create("DLabel", slot)
        nameLabel:SetText(p:Nick())
        nameLabel:SetFont("BRS_X_Unboxing_14")
        nameLabel:SetTextColor(color_white)

        slot.PerformLayout = function(_, w, h)
            av:SetPos(Scale(6), Scale(6))
            av:SetSize(h - Scale(12), h - Scale(12))
            rm:SetPos(w - h + Scale(6), Scale(6))
            rm:SetSize(h - Scale(12), h - Scale(12))
            nameLabel:SizeToContents()
            nameLabel:SetPos(h, h/2 - nameLabel:GetTall()/2)
        end
    end
end

function PANEL:RefreshSelectedGrid()
    if not IsValid(self.selectedGrid) then return end
    self.selectedGrid:Clear()

    local entries = {}
    for cid, q in pairs(self.SelectedCases) do
        local cfg = CaseBattles.GetCase(cid)
        if cfg then entries[#entries + 1] = { cid = cid, q = q, cfg = cfg } end
    end
    table.sort(entries, function(a, b) return (a.cfg.Name or "") < (b.cfg.Name or "") end)

    if #entries == 0 then
        self.selectedGrid:SetTall(0)
        return
    end

    local rowH = Scale(48)
    for _, e in ipairs(entries) do
        local cfg = e.cfg
        local row = vgui.Create("DPanel", self.selectedGrid)
        local rowW = self.selectedGridContainer:GetWide()
        if rowW <= 0 then rowW = self.popoutWide * 0.35 end
        row:SetSize(rowW - Scale(4), rowH)
        row.Paint = function(_, w, h)
            local rarityInfo = BRICKS_SERVER.Func.GetRarityInfo(cfg.Rarity or "")
            local rc = BRICKS_SERVER.Func.GetRarityColor(rarityInfo)
            draw.RoundedBox(4, 0, 0, w, h, XeninUI.Theme.Background)
            draw.RoundedBoxEx(4, 0, 0, 4, h, rc, true, false, true, false)
        end

        local disp = vgui.Create("bricks_server_unboxing_itemdisplay_x", row)
        disp:Dock(LEFT)
        disp:DockMargin(Scale(8), Scale(4), Scale(6), Scale(4))
        disp:SetWide(Scale(44))
        disp:SetItemData("CASE", cfg)
        disp:SetIconSizeAdjust(0.75)

        local nameLabel = vgui.Create("DLabel", row)
        nameLabel:Dock(FILL)
        nameLabel:DockMargin(0, 0, Scale(6), 0)
        nameLabel:SetFont("BRS_X_Unboxing_14")
        nameLabel:SetTextColor(color_white)
        nameLabel:SetText(cfg.Name or "?")

        local countLabel = vgui.Create("DLabel", row)
        countLabel:Dock(RIGHT)
        countLabel:DockMargin(0, 0, Scale(10), 0)
        countLabel:SetWide(Scale(40))
        countLabel:SetFont("BRS_X_Unboxing_16B")
        countLabel:SetTextColor(color_white)
        countLabel:SetText("×" .. e.q)
        countLabel:SetContentAlignment(6)

        row:SetCooltip(cfg.Name, 0)
    end

    self.selectedGrid:SetTall(#entries * (rowH + Scale(6)))
    self.selectedGrid:InvalidateLayout(true)
end

function PANEL:Paint() end

vgui.Register("bricks_server_unboxingmenu_battles_createpopup_x", PANEL, "DPanel")

