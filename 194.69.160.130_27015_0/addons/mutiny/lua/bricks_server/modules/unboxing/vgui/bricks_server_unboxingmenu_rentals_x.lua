-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/vgui/bricks_server_unboxingmenu_rentals_x.lua
local PlyMeta = FindMetaTable("Player")
local PlySteamID64 = PlyMeta.SteamID64
local LocalPlayer = LocalPlayer
local IsValid = IsValid

local PANEL = {}

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

local function Currency(n) return BRICKS_SERVER.UNBOXING.Func.FormatCurrency(math.floor(n or 0)) end

local loadingIcon = Material("materials/bricks_server/loading.png")
local addIcon = Material("bricks_server/unboxing_add.png")

local personHover
local hoverOutline = Color(0, 0, 0, 220)

hook.Add("PostRenderVGUI", "BRS.Rentals.PersonHover", function()
    local hover = personHover
    personHover = nil
    if not hover then return end
    draw.SimpleTextOutlined(hover.text, "JobCreator:13B", hover.x, hover.y, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM, 1, hoverOutline)
end)

local function SlotAvatar(slot, sid, name)
    if not isstring(sid) or not string.match(sid, "^7656119%d%d%d%d%d%d%d%d%d%d$") then return end

    local avatar = slot:Add("XeninUI.Avatar")
    avatar:SetMouseInputEnabled(false)
    avatar:SetVertices(30)
    if IsValid(avatar.avatar) then
        avatar.avatar:SetMouseInputEnabled(false)
        local ply = player.GetBySteamID64(sid)
        if IsValid(ply) then avatar:SetPlayer(ply, 64) else avatar.avatar:SetSteamID(sid, 64) end
    end

    local layout = slot.PerformLayout
    slot.PerformLayout = function(s, sw, sh)
        layout(s, sw, sh)
        local size = s.tagMinHeight or 18
        local tx, ty = Scale(6), Scale(4)
        if IsValid(s.TopBar) then
            tx, ty = s.TopBar:GetPos()
            s.TopBar:SetWide(math.max(0, sw - tx * 2 - size - Scale(4)))
        end
        avatar:SetSize(size, size)
        avatar:SetPos(sw - tx - size, ty)
    end
    slot:InvalidateLayout()

    local paintOver = slot.PaintOver
    slot.PaintOver = function(s, sw, sh)
        if paintOver then paintOver(s, sw, sh) end

        local hovered = vgui.GetHoveredPanel()
        if not IsValid(hovered) or (hovered ~= s and not hovered:HasParent(s)) then return end

        local size = avatar:GetWide()
        local ax, ay = avatar:LocalToScreen(0, 0)
        local mx, my = gui.MousePos()
        if mx < ax or mx > ax + size or my < ay or my > ay + size then return end

        local ply = player.GetBySteamID64(sid)
        local label = IsValid(ply) and ply:Nick() or name
        if isstring(label) and label ~= "" then
            personHover = { text = label, x = ax + size / 2, y = ay - 2 }
        end
    end

    return true
end

local function FitText(text, font, maxW)
    text = tostring(text or "")
    surface.SetFont(font)
    if surface.GetTextSize(text) <= maxW then return text end
    while #text > 1 and surface.GetTextSize(text .. "..") > maxW do
        text = string.sub(text, 1, #text - 1)
    end
    return text .. ".."
end

local function RarityKey(cfg)
    if not cfg or not cfg.Rarity then return 0 end
    local _, key = BRICKS_SERVER.Func.GetRarityInfo(cfg.Rarity)
    return key or 0
end

local sortingOptions = {
    cheapest = { name = "Cheapest per hour", sort = function(a, b) return (a[2].pricePerHour or 0) < (b[2].pricePerHour or 0) end },
    priciest = { name = "Most per hour",     sort = function(a, b) return (a[2].pricePerHour or 0) > (b[2].pricePerHour or 0) end },
    name_az  = { name = "Name A to Z",       sort = function(a, b) return (a.name or "") < (b.name or "") end },
    rarity   = { name = "Rarest first",      sort = function(a, b) return (a.rarityKey or 0) > (b.rarityKey or 0) end },
}

function PANEL:Init()
    self.animTime = 0.2
end

function PANEL:FillPanel()
    if self.Filled then return end
    self.Filled = true

    local builtW, builtH = self.panelWide, self:GetTall()

    local topBarH = Scale(60)

    self.panelTall = self:GetTall() - topBarH
    self.panelWide = self.panelWide - 20

    self.topBar = vgui.Create("XeninUI.Panel", self)
    self.topBar:Dock(TOP)
    self.topBar:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
    self.topBar:DockPadding(4, 4, 4, 4)
    self.topBar:SetTall(topBarH)

    self.sortChoice = "cheapest"

    local backButtonCol = Color(40, 40, 40, 200)

    self.sortBy = TDLib("DButton", self.topBar)
    self.sortBy:Stick(LEFT)
    self.sortBy:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
    self.sortBy:SetWide(Scale(170))
    self.sortBy:SetText("")
    self.sortBy.Alpha = 0
    self.sortBy.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, backButtonCol)
        draw.RoundedBox(6, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Accent, s.Alpha))
        draw.SimpleText(sortingOptions[self.sortChoice].name, "BRS_X_Unboxing_14", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.sortBy.OnCursorEntered = function(s) s:Lerp("Alpha", 255) end
    self.sortBy.OnCursorExited = function(s) s:Lerp("Alpha", 0) end
    self.sortBy.DoClick = function(s)
        local dropdown = XeninUI:DropdownPopup(self.topBar:LocalToScreen(s:GetX() - Scale(6)), self.topBar:GetTall() + s:GetTall() * 2)
        for k, v in pairs(sortingOptions) do
            dropdown:AddChoice(v.name, function()
                self.sortChoice = k
                self:RefreshActive()
            end, color_white, XeninUI.Theme.Accent)
        end
    end

    self.withdrawBtn = TDLib("DButton", self.topBar)
    self.withdrawBtn:Stick(LEFT)
    self.withdrawBtn:DockMargin(0, Scale(10), Scale(10), Scale(10))
    self.withdrawBtn:SetWide(Scale(200))
    self.withdrawBtn:SetText("")
    self.withdrawBtn.Alpha = 0
    self.withdrawBtn.Paint = function(s, w, h)
        local amt = BRS_RENTALS.Earnings or 0
        draw.RoundedBox(4, 0, 0, w, h, backButtonCol)
        draw.RoundedBox(6, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Green, s.Alpha))
        draw.SimpleText("Withdraw " .. Currency(amt), "BRS_X_Unboxing_14", w / 2, h / 2, amt > 0 and color_white or BRICKS_SERVER.Func.GetTheme(6, 110), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.withdrawBtn.OnCursorEntered = function(s) s:Lerp("Alpha", 120) end
    self.withdrawBtn.OnCursorExited = function(s) s:Lerp("Alpha", 0) end
    self.withdrawBtn.DoClick = function()
        if (BRS_RENTALS.Earnings or 0) < 1 then
            BRICKS_SERVER.Func.CreateTopNotification("No rental earnings to withdraw.", 3, BRICKS_SERVER.DEVCONFIG.BaseThemes.Red)
            return
        end
        net.Start("BRS.Net.RentWithdraw")
        net.SendToServer()
        surface.PlaySound("garrysmod/ui_click.wav")
    end

    self.searchBar = vgui.Create("XeninUI.TextEntry", self.topBar)
    self.searchBar:Dock(FILL)
    self.searchBar:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
    self.searchBar:SetFont("BRICKS_SERVER_Font30B")
    self.searchBar:SetPlaceholder("Search...")
    self.searchBar:SetTextColor(color_white)
    self.searchBar.OnValueChange = function(s)
        self.searchText = string.lower(s:GetText() or "")
        self:RefreshActive()
    end

    self.pages = {}
    self.pageButtonBack = vgui.Create("XeninUI.Panel", self.topBar)
    self.pageButtonBack:Dock(RIGHT)
    self.pageButtonBack:DockMargin(0, Scale(10), Scale(25), Scale(10))
    self.pageButtonBack:SetWide(0)
    self.pageButtonBack.Paint = function(s, w, h) end

    self.content = TDLib("XeninUI.Panel", self)
    self.content:Stick(FILL)
    self.content:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))

    self.available = vgui.Create("XeninUI.Panel", self.content)
    self.available:SetSize(self.panelWide, self.panelTall - self.topBar:GetTall())
    self.available.Paint = function(s, w, h) end
    self:CreatePage("Available", "Available", self.available, function() self:OpenAvailable() end)

    self.mine = vgui.Create("XeninUI.Panel", self.content)
    self.mine:SetSize(self.panelWide, self.panelTall - self.topBar:GetTall())
    self.mine.Paint = function(s, w, h) end
    self:CreatePage("My Listings", "Mine", self.mine, function() self:OpenMine() end)

    self.renting = vgui.Create("XeninUI.Panel", self.content)
    self.renting:SetSize(self.panelWide, self.panelTall - self.topBar:GetTall())
    self.renting.Paint = function(s, w, h) end
    self:CreatePage("Renting", "Renting", self.renting, function() self:OpenRenting() end)

    self.history = vgui.Create("XeninUI.Panel", self.content)
    self.history:SetSize(self.panelWide, self.panelTall - self.topBar:GetTall())
    self.history.Paint = function(s, w, h) end
    self:CreatePage("History", "History", self.history, function() self:OpenHistory() end)

    self.BrowsePending = true
    BRS_RENTALS.RequestBrowse()
    self:CreateLoadingPopout()

    timer.Simple(6, function()
        if not IsValid(self) or not self.BrowsePending then return end
        self.BrowsePending = nil
        self:CloseLoadingPopout()
        if self.activePage == "Available" then self:RefreshAvailable() end
    end)

    self:OpenPage(1, true)

    hook.Add("BRS.Hooks.RentalsBrowseUpdated", self, function()
        self.BrowsePending = nil
        if self.activePage == "Available" then self:RefreshAvailable() end
        self:CloseLoadingPopout()
    end)
    hook.Add("BRS.Hooks.RentalsUpdated", self, function()
        if self.activePage == "Mine" then self:RefreshMine() end
        if self.activePage == "Renting" then self:RefreshRenting() end
        if self.activePage == "History" then BRS_RENTALS.RequestHistory() end
    end)
    hook.Add("BRS.Hooks.RentalsHistoryUpdated", self, function()
        if self.activePage == "History" then self:RefreshHistory() end
    end)

    self.layoutW, self.layoutH = builtW, builtH
    self:InvalidateLayout()
end

function PANEL:CreateLoadingPopout()
    if IsValid(self._loadDim) then self._loadDim:Remove() end
    if IsValid(self._loadPop) then self._loadPop:Remove() end

    local host = self.content
    if not IsValid(host) then return end

    local popoutClose = vgui.Create("XeninUI.Panel", host)
    popoutClose:SetSize(self.panelWide, self.panelTall)
    popoutClose:SetAlpha(0)
    popoutClose:AlphaTo(255, 0.2)
    popoutClose.Paint = function(self2, w, h)
        surface.SetDrawColor(0, 0, 0, 150)
        surface.DrawRect(0, 0, w, h)
        BRICKS_SERVER.Func.DrawBlur(self2, 2, 2)
    end
    self._loadDim = popoutClose

    local popoutWide, popoutTall = self.panelWide * 0.65, Scale(200)

    local popout = vgui.Create("XeninUI.Panel", host)
    popout:SetSize(0, 0)
    popout:SizeTo(popoutWide, popoutTall, 0.2)
    popout.Paint = function(self2, w, h)
        draw.RoundedBox(5, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
    end
    popout.OnSizeChanged = function(self2)
        self2:SetPos((self.panelWide / 2) - (self2:GetWide() / 2), (self.panelTall / 2) - (self2:GetTall() / 2))
    end
    popout.ClosePopout = function()
        timer.Remove("BRS_Rentals_LoadTimeout_" .. tostring(self))

        if IsValid(popout) then
            popout:SizeTo(0, 0, 0.2, 0, -1, function()
                if IsValid(popout) then popout:Remove() end
            end)
        end

        if IsValid(popoutClose) then
            popoutClose:AlphaTo(0, 0.2, 0, function()
                if IsValid(popoutClose) then popoutClose:Remove() end
            end)
        end
    end
    self._loadPop = popout

    local actionButton = vgui.Create("DButton", popout)
    actionButton:Dock(BOTTOM)
    actionButton:SetTall(Scale(30))
    actionButton:SetText("")
    actionButton:DockMargin(Scale(25), 0, Scale(25), Scale(25))
    local changeAlpha = 0
    actionButton.Paint = function(self2, w, h)
        if (not self2:IsDown() and self2:IsHovered()) then
            changeAlpha = math.Clamp(changeAlpha + 10, 0, 75)
        else
            changeAlpha = math.Clamp(changeAlpha - 10, 0, 75)
        end

        draw.RoundedBox(5, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(5))

        surface.SetAlphaMultiplier(changeAlpha / 255)
        draw.RoundedBox(5, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(4))
        surface.SetAlphaMultiplier(1)

        BRICKS_SERVER.Func.DrawClickCircle(self2, w, h, BRICKS_SERVER.Func.GetTheme(4))

        draw.SimpleText(BRICKS_SERVER.Func.L("cancel"), "BRS_X_Unboxing_14", w / 2, h / 2, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    actionButton.DoClick = popout.ClosePopout

    local loadingPanel = vgui.Create("XeninUI.Panel", popout)
    loadingPanel:Dock(FILL)
    loadingPanel:DockMargin(Scale(25), Scale(25), Scale(25), Scale(25))
    loadingPanel.Paint = function(self2, w, h)
        surface.SetDrawColor(255, 255, 255, 255)
        surface.SetMaterial(loadingIcon)
        local size = Scale(32)
        surface.DrawTexturedRectRotated(w / 2, h / 2, size, size, -(CurTime() % 360 * 250))

        draw.SimpleText("Loading rentals...", "BRS_X_Unboxing_14", w / 2, h / 2 + (size / 2) + Scale(5), BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, 0)
    end

    timer.Create("BRS_Rentals_LoadTimeout_" .. tostring(self), 6, 1, function()
        if IsValid(self) then self:CloseLoadingPopout() end
    end)
end

function PANEL:CloseLoadingPopout()
    timer.Remove("BRS_Rentals_LoadTimeout_" .. tostring(self))

    if IsValid(self._loadPop) and self._loadPop.ClosePopout then
        self._loadPop.ClosePopout()
    else
        if IsValid(self._loadPop) then self._loadPop:Remove() end
        if IsValid(self._loadDim) then self._loadDim:Remove() end
    end
    self._loadPop = nil
    self._loadDim = nil
end

function PANEL:RefreshActive()
    if self.activePage == "Available" then self:RefreshAvailable()
    elseif self.activePage == "Mine" then self:RefreshMine()
    elseif self.activePage == "Renting" then self:RefreshRenting()
    elseif self.activePage == "History" then self:RefreshHistory() end
end

function PANEL:CreatePage(name, key, panel, onClick)
    panel:SetPos(self.panelWide, 0)

    local pageNum = table.insert(self.pages, { key, panel, onClick })

    surface.SetFont("BRS_X_Unboxing_14")
    local textX = surface.GetTextSize(name)

    local pageButton = vgui.Create("DButton", self.pageButtonBack)
    pageButton:Dock(LEFT)
    pageButton:SetWide(textX + Scale(25))
    pageButton:SetText("")
    local alpha = 0
    pageButton.Paint = function(self2, w, h)
        local buttonColor, buttonDownColor = Color(109, 77, 213), Color(158, 53, 210)
        if self.activePage == key then
            buttonColor, buttonDownColor = Color(158, 53, 210), Color(158, 53, 210)
        end

        local roundLeft, roundRight = pageNum == 1, pageNum == #self.pages

        draw.RoundedBoxEx(4, 0, 0, w, h, buttonColor, roundLeft, roundRight, roundLeft, roundRight)

        if not self2:IsDown() and self2:IsHovered() then
            alpha = math.Clamp(alpha + 10, 0, 255)
        else
            alpha = math.Clamp(alpha - 10, 0, 255)
        end

        surface.SetAlphaMultiplier(alpha / 255)
        draw.RoundedBoxEx(4, 0, 0, w, h, buttonDownColor, roundLeft, roundRight, roundLeft, roundRight)
        surface.SetAlphaMultiplier(1)

        BRICKS_SERVER.Func.DrawClickCircle(self2, w, h, buttonDownColor, 8)

        draw.SimpleText(name, "BRS_X_Unboxing_14", w / 2, h / 2, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    pageButton.DoClick = function()
        self:OpenPage(pageNum)
    end

    self.pageButtonBack:SetWide(self.pageButtonBack:GetWide() + pageButton:GetWide())
end

function PANEL:OpenPage(num, noAnim)
    local pageKey, pagePanel, pageOnClick = self.pages[num][1], self.pages[num][2], self.pages[num][3]

    if self.activePage == pageKey then return end

    if IsValid(self.activePanel) then
        local newX = self.panelWide

        local nextPanelX = pagePanel:GetPos()
        if nextPanelX >= self.panelWide then
            newX = -self.panelWide
        end

        self.activePanel:MoveTo(newX, 0, self.animTime)
    end

    self.activePanel = pagePanel
    self.activePage = pageKey

    pagePanel:MoveTo(0, 0, noAnim and 0 or self.animTime)

    pageOnClick()
end

function PANEL:ResolveSlotWide(panel)
    if not panel or not IsValid(panel.scrollPanel) then return end

    local sp = panel.scrollPanel
    local spacing = panel.spacing or 10

    if sp:GetWide() <= 64 then
        panel:InvalidateLayout(true)
        sp:InvalidateLayout(true)
    end

    local barW = (IsValid(sp.VBar) and sp.VBar:GetWide()) or 0
    local avail = sp:GetWide() - math.max(barW, Scale(12))

    if avail < Scale(200) then return end

    local slotsWide = math.Clamp(math.floor(avail / Scale(230)), 4, 7)
    panel.slotsWide = slotsWide
    panel.slotWide = math.floor((avail - (slotsWide - 1) * spacing) / slotsWide)
end

function PANEL:BuildGrid(panel, refreshFn)
    panel:Clear()

    panel.bottomBar = vgui.Create("XeninUI.Panel", panel)
    panel.bottomBar:Dock(BOTTOM)
    panel.bottomBar:DockMargin(Scale(25), 0, Scale(25), Scale(25))
    panel.bottomBar:SetTall(Scale(40))
    panel.bottomBar.results = 0
    panel.bottomBar.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
        draw.SimpleText(s.label or ((s.results or 0) .. " items"), "BRS_X_Unboxing_17", Scale(10), h / 2, BRICKS_SERVER.Func.GetTheme(6, 75), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    panel.spacing = 10
    panel.slotsWide = 4
    local gridWide = self.panelWide - 50 - 10 - panel.spacing
    panel.slotWide = (gridWide - ((panel.slotsWide - 1) * panel.spacing)) / panel.slotsWide

    panel.scrollPanel = vgui.Create("bricks_server_scrollpanel_bar", panel)
    panel.scrollPanel:Dock(FILL)
    panel.scrollPanel:DockMargin(Scale(25), Scale(25), Scale(25), Scale(10))
    panel.scrollPanel.Paint = function(s, w, h) end

    panel.grid = vgui.Create("Panel", panel.scrollPanel)
    panel.grid:Dock(TOP)
    panel.grid:SetTall(0)
    panel.grid.Think = function() self:FillVisible(panel) end

    panel:InvalidateLayout(true)
    panel.scrollPanel:InvalidateLayout(true)

    refreshFn()
end

function PANEL:SetGridItems(panel, items, make)
    local grid = panel.grid
    grid:Clear()
    self:ResolveSlotWide(panel)

    grid.items, grid.make, grid.built = items, make, {}
    grid.cols = panel.slotsWide
    grid.slotW = math.floor(panel.slotWide)
    grid.slotH = math.floor(panel.slotWide * 1.2)
    grid.pitch = grid.slotH + panel.spacing
    grid.doneTop, grid.doneTall = nil, nil

    grid:SetTall(math.max(0, math.ceil(#items / grid.cols) * grid.pitch - panel.spacing))
    panel.scrollPanel:InvalidateLayout(true)

    self:FillVisible(panel)
end

function PANEL:FillVisible(panel)
    local grid = panel.grid
    if not IsValid(grid) or not grid.items then return end

    local sp = panel.scrollPanel
    local top, tall = sp.VBar:GetScroll(), sp:GetTall()
    if grid.doneTop == top and grid.doneTall == tall then return end

    local first = math.max(0, math.floor(top / grid.pitch) - 1)
    local last = math.floor((top + tall) / grid.pitch) + 1
    local budget = grid.cols * 2

    for i = first * grid.cols + 1, math.min(#grid.items, (last + 1) * grid.cols) do
        if not grid.built[i] then
            grid.built[i] = true
            local slot = grid.make(grid, grid.slotW, grid.slotH, grid.items[i])
            if IsValid(slot) then
                slot:SetPos(((i - 1) % grid.cols) * (grid.slotW + panel.spacing), math.floor((i - 1) / grid.cols) * grid.pitch)
            end
            budget = budget - 1
            if budget <= 0 then return end
        end
    end

    grid.doneTop, grid.doneTall = top, tall
end

function PANEL:GatherAndSort(source, keyIsRented)
    local out = {}
    for key, entry in pairs(source or {}) do
        local lookupKey = keyIsRented and (entry.itemKey or key) or entry.itemKey
        local cfg = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(lookupKey)
        if not cfg then continue end

        local name = cfg.Name or "Item"
        if self.searchText and self.searchText ~= "" and not string.find(string.lower(name), self.searchText, 1, true) then continue end

        local wrap = { key, entry, name = name, rarityKey = RarityKey(cfg), cfg = cfg }
        out[#out + 1] = wrap
    end

    table.sort(out, sortingOptions[self.sortChoice].sort)
    return out
end

function PANEL:ShowEmpty(panel, msg)
    surface.SetFont("BRS_X_Unboxing_20")
    local textX, textY = surface.GetTextSize(msg)
    textX, textY = textX + Scale(30), textY + Scale(20)

    panel.scrollPanel.Paint = function(s, w, h)
        draw.RoundedBox(5, (w / 2) - (textX / 2), (h / 2) - (textY / 2), textX, textY, BRICKS_SERVER.Func.GetTheme(3))
        draw.SimpleText(msg, "BRS_X_Unboxing_18", w / 2, h / 2, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

function PANEL:CreateRentalSlot(parent, width, height, key, entry, cfg, mode)
    local slot = parent:Add("bricks_server_unboxingmenu_itemslot_x")
    slot:SetSize(width, height)
    if entry.instanceData then slot:SetInstanceDataOverride(entry.instanceData) end

    slot:FillPanel(entry.itemKey or key, 1, function()
        if mode == "available" then
            if entry.ownerSID == PlySteamID64(LocalPlayer()) then
                BRICKS_SERVER.Func.CreateTopNotification("You can't rent your own gun.", 3, BRICKS_SERVER.DEVCONFIG.BaseThemes.Red)
                return
            end
            self:OpenRentPopout(key, entry, cfg)
        elseif mode == "mine" then
            if entry.status == "rented" then
                if entry.autoRelist then
                    XeninUI:SimpleQuery("Stop auto relist", "Your " .. ((cfg and cfg.Name) or "gun") .. " is out on rent and set to auto relist. Stop it re-listing so it returns to you when the rental ends?", "Stop auto relist", function()
                        net.Start("BRS.Net.RentSetAutoRelist")
                            net.WriteString(key)
                            net.WriteBool(false)
                        net.SendToServer()
                    end, "Keep auto relist")
                else
                    BRICKS_SERVER.Func.CreateTopNotification("This gun returns to you when the rental ends. Claim it back from here.", 3, BRICKS_SERVER.DEVCONFIG.BaseThemes.Blue)
                end
            elseif entry.status == "claimable" then
                net.Start("BRS.Net.RentClaim")
                    net.WriteString(key)
                net.SendToServer()
            else
                XeninUI:SimpleQuery("Cancel listing", "Take the " .. (cfg.Name or "gun") .. " back off the rental market?", "Cancel listing", function()
                    net.Start("BRS.Net.RentCancel")
                        net.WriteString(key)
                    net.SendToServer()
                end, "Keep listed")
            end
        else
            BRICKS_SERVER.Func.CreateTopNotification("Equip it from your inventory.", 3, BRICKS_SERVER.DEVCONFIG.BaseThemes.Blue)
        end
    end)

    if mode == "available" then
        slot:AddTopInfo(Currency(entry.pricePerHour) .. " / hr", XeninUI.Theme.Green, color_white)
        slot:AddTopInfo(BRS_RENTALS.FormatHours(entry.minHours) .. " to " .. BRS_RENTALS.FormatHours(entry.maxHours))
        if not SlotAvatar(slot, entry.ownerSID, entry.ownerName) then
            slot:AddTopInfo("by " .. (entry.ownerName or "?"), BRICKS_SERVER.Func.GetTheme(1), BRICKS_SERVER.Func.GetTheme(6, 160))
        end
    elseif mode == "mine" then
        if entry.status == "rented" then
            if SlotAvatar(slot, entry.renterSID, entry.renterName) then
                slot:AddTopInfo("Rented", Color(200, 115, 0), color_white)
            else
                slot:AddTopInfo("Rented by " .. ((entry.renterName ~= "" and entry.renterName) or "someone"), Color(200, 115, 0), color_white)
            end
            slot:AddTopInfo(function() return BRS_RENTALS.FormatTimeLeft(entry.expiry) end, BRICKS_SERVER.Func.GetTheme(1), BRICKS_SERVER.Func.GetTheme(6, 180))
            slot:AddTopInfo("Earned " .. Currency(entry.price), XeninUI.Theme.Green, color_white)
            slot:AddTopInfo(entry.autoRelist and (entry.relistsLeft and ("Auto relist, " .. entry.relistsLeft .. " left") or "Auto relist on") or "Returns to you at end", entry.autoRelist and XeninUI.Theme.Accent or XeninUI.Theme.Green, color_white)
        elseif entry.status == "claimable" then
            slot:AddTopInfo("Back from rent", XeninUI.Theme.Green, color_white)
            slot:AddTopInfo("Click to claim it back", BRICKS_SERVER.Func.GetTheme(1), BRICKS_SERVER.Func.GetTheme(6, 160))
        else
            slot:AddTopInfo(Currency(entry.pricePerHour) .. " / hr", XeninUI.Theme.Green, color_white)
            slot:AddTopInfo(entry.autoRelist and (entry.relistsLeft and ("Listed, " .. entry.relistsLeft .. (entry.relistsLeft == 1 and " relist left" or " relists left")) or "Listed, auto relist") or "Listed", XeninUI.Theme.Accent, color_white)
            slot:AddTopInfo("Click to cancel", BRICKS_SERVER.Func.GetTheme(1), BRICKS_SERVER.Func.GetTheme(6, 160))
        end
    else
        slot:AddTopInfo("Renting", Color(200, 115, 0), color_white)
        slot:AddTopInfo(function() return BRS_RENTALS.FormatTimeLeft(entry.expiry) end, BRICKS_SERVER.Func.GetTheme(1), BRICKS_SERVER.Func.GetTheme(6, 180))
        if not SlotAvatar(slot, entry.ownerSID, entry.ownerName) then
            slot:AddTopInfo("from " .. (entry.ownerName or "?"), BRICKS_SERVER.Func.GetTheme(1), BRICKS_SERVER.Func.GetTheme(6, 160))
        end
    end

    return slot
end

function PANEL:OpenAvailable()
    self:BuildGrid(self.available, function()
        if not self.BrowsePending then self:RefreshAvailable() end
    end)
end

function PANEL:RefreshAvailable()
    if not IsValid(self.available) or not IsValid(self.available.grid) then return end

    local list = self:GatherAndSort(BRS_RENTALS.Browse, false)
    self.available.bottomBar.results = #list
    self.available.bottomBar.label = #list .. " items for rent"

    self:SetGridItems(self.available, list, function(grid, w, h, v)
        return self:CreateRentalSlot(grid, w, h, v[1], v[2], v.cfg, "available")
    end)

    if #list > 0 then
        self.available.scrollPanel.Paint = function(s, w, h) end
    else
        self:ShowEmpty(self.available, "Rentals are closed.")
    end
end

function PANEL:OpenMine()
    self:BuildGrid(self.mine, function() self:RefreshMine() end)
end

function PANEL:RefreshMine()
    if not IsValid(self.mine) or not IsValid(self.mine.grid) then return end

    local list = self:GatherAndSort(BRS_RENTALS.MyListings, false)
    self.mine.bottomBar.results = #list
    self.mine.bottomBar.label = #list .. " of your listings"

    self.mine.scrollPanel.Paint = function(s, w, h) end
    self:SetGridItems(self.mine, list, function(grid, w, h, v)
        if v.add then return self:CreateAddSlot(grid, w, h) end
        return self:CreateRentalSlot(grid, w, h, v[1], v[2], v.cfg, "mine")
    end)
end

function PANEL:CreateAddSlot(parent, width, height)
    local slot = parent:Add("XeninUI.Panel")
    slot:SetSize(width, height)
    local alpha = 0
    slot.Paint = function(self2, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))

        if IsValid(self2.button) then
            if not self2.button:IsDown() and self2.button:IsHovered() then
                alpha = math.Clamp(alpha + 10, 0, 75)
            else
                alpha = math.Clamp(alpha - 10, 0, 75)
            end

            draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(3, alpha))
            BRICKS_SERVER.Func.DrawClickCircle(self2.button, w, h, BRICKS_SERVER.Func.GetTheme(3), 8)
        end

        local iconSize = Scale(128)
        surface.SetDrawColor(BRICKS_SERVER.Func.GetTheme(3, 255 - ((alpha / 75) * 100)))
        surface.SetMaterial(addIcon)
        surface.DrawTexturedRect((w / 2) - (iconSize / 2), (h / 2) - (iconSize / 2), iconSize, iconSize)

        draw.SimpleText(string.upper("List a gun"), "BRS_X_Unboxing_20", w / 2, (h / 2) + (iconSize / 2) + Scale(10), BRICKS_SERVER.Func.GetTheme(3), TEXT_ALIGN_CENTER, 0)
    end
    slot.button = vgui.Create("DButton", slot)
    slot.button:Dock(FILL)
    slot.button:SetText("")
    slot.button.Paint = function() end
    slot.button.DoClick = function()
        if IsValid(self._listWizard) then self._listWizard:Remove() end
        local wizard = TDLib("bricks_server_unboxingmenu_gunrental_additem_x", self)
        wizard:SetPos(0, 0)
        wizard:SetSize(self.panelWide, self:GetTall())
        wizard:CreatePopout()
        self._listWizard = wizard
    end

    return slot
end


function PANEL:OpenRenting()
    self:BuildGrid(self.renting, function() self:RefreshRenting() end)
end

function PANEL:RefreshRenting()
    if not IsValid(self.renting) or not IsValid(self.renting.grid) then return end

    local list = self:GatherAndSort(BRS_RENTALS.Held, true)
    self.renting.bottomBar.results = #list
    self.renting.bottomBar.label = #list .. " items you are renting"

    self:SetGridItems(self.renting, list, function(grid, w, h, v)
        return self:CreateRentalSlot(grid, w, h, v[1], v[2], v.cfg, "renting")
    end)

    if #list > 0 then
        self.renting.scrollPanel.Paint = function(s, w, h) end
    else
        self:ShowEmpty(self.renting, "You are not renting anything right now.")
    end
end

function PANEL:OpenHistory()
    self:BuildHistory()
    BRS_RENTALS.RequestHistory()
end

function PANEL:BuildHistory()
    local panel = self.history
    if not IsValid(panel) then return end

    panel:Clear()

    panel.bottomBar = vgui.Create("XeninUI.Panel", panel)
    panel.bottomBar:Dock(BOTTOM)
    panel.bottomBar:DockMargin(Scale(25), 0, Scale(25), Scale(25))
    panel.bottomBar:SetTall(Scale(40))
    panel.bottomBar.results = 0
    panel.bottomBar.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
        draw.SimpleText(s.label or ((s.results or 0) .. " rentals"), "BRS_X_Unboxing_17", Scale(10), h / 2, BRICKS_SERVER.Func.GetTheme(6, 75), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    panel.scrollPanel = vgui.Create("bricks_server_scrollpanel_bar", panel)
    panel.scrollPanel:Dock(FILL)
    panel.scrollPanel:DockMargin(Scale(25), Scale(25), Scale(25), Scale(10))
    panel.scrollPanel.Paint = function(s, w, h) end

    panel:InvalidateLayout(true)
    panel.scrollPanel:InvalidateLayout(true)

    self:RefreshHistory()
end

function PANEL:CreateHistoryLabel(parent, text)
    local label = vgui.Create("DPanel", parent)
    label:Dock(TOP)
    label:DockMargin(0, Scale(4), Scale(6), Scale(6))
    label:SetTall(Scale(24))
    label.Paint = function(s, w, h)
        draw.SimpleText(text, "BRS_X_Unboxing_14", Scale(3), h / 2, BRICKS_SERVER.Func.GetTheme(6, 130), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    return label
end

function PANEL:CreateHistoryTotalRow(parent, cfg, total)
    local rarityCol = BRICKS_SERVER.Func.GetRarityColor(BRICKS_SERVER.Func.GetRarityInfo(cfg.Rarity or ""))
    local name = cfg.Name or "Item"
    local rentals = math.floor(tonumber(total.rentals) or 0)
    local rightText = Currency(total.earned or 0) .. " from " .. rentals .. (rentals == 1 and " rental" or " rentals")

    local row = vgui.Create("DPanel", parent)
    row:Dock(TOP)
    row:DockMargin(0, 0, Scale(6), Scale(6))
    row:SetTall(Scale(38))
    row.Paint = function(s, w, h)
        draw.RoundedBox(5, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
        surface.SetDrawColor(rarityCol.r, rarityCol.g, rarityCol.b, 255)
        surface.DrawRect(0, 0, Scale(3), h)

        surface.SetFont("BRS_X_Unboxing_14")
        local rightW = surface.GetTextSize(rightText)

        draw.SimpleText(rightText, "BRS_X_Unboxing_14", w - Scale(12), h / 2, XeninUI.Theme.Green, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        draw.SimpleText(FitText(name, "BRS_X_Unboxing_14", w - rightW - Scale(36)), "BRS_X_Unboxing_14", Scale(12), h / 2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    return row
end

function PANEL:CreateHistoryRow(parent, entry, cfg)
    local rarityCol = BRICKS_SERVER.Func.GetRarityColor(BRICKS_SERVER.Func.GetRarityInfo(cfg.Rarity or ""))
    local name = cfg.Name or "Item"
    local renterName = (entry.renterName ~= "" and entry.renterName) or "Unknown"
    local whenText = BRS_RENTALS.FormatWhen(entry.ts)
    local topRight = BRS_RENTALS.FormatHours(entry.hours) .. ", " .. Currency(entry.paid) .. " paid"
    local earnedText = "You earned " .. Currency(entry.earned)

    local row = vgui.Create("DPanel", parent)
    row:Dock(TOP)
    row:DockMargin(0, 0, Scale(6), Scale(7))
    row:SetTall(Scale(64))

    local avSize = Scale(26)

    local avatar = vgui.Create("bricks_server_circle_avatar", row)
    avatar:SetSize(avSize, avSize)
    avatar:SetSteamID((entry.renterSID ~= "" and entry.renterSID) or "0", 64)
    row.PerformLayout = function(s)
        avatar:SetPos(Scale(12), Scale(42) - (avSize / 2))
    end

    row.Paint = function(s, w, h)
        draw.RoundedBox(5, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(3))
        surface.SetDrawColor(rarityCol.r, rarityCol.g, rarityCol.b, 255)
        surface.DrawRect(0, 0, Scale(3), h)

        surface.SetFont("BRS_X_Unboxing_12")
        local topRightW = surface.GetTextSize(topRight)

        draw.SimpleText(topRight, "BRS_X_Unboxing_12", w - Scale(12), Scale(16), BRICKS_SERVER.Func.GetTheme(6, 140), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        draw.SimpleText(FitText(name, "BRS_X_Unboxing_14", w - topRightW - Scale(36)), "BRS_X_Unboxing_14", Scale(12), Scale(16), rarityCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        surface.SetFont("BRS_X_Unboxing_14")
        local earnedW = surface.GetTextSize(earnedText)

        draw.SimpleText(earnedText, "BRS_X_Unboxing_14", w - Scale(12), Scale(42), XeninUI.Theme.Green, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

        local whenW = 0
        if whenText ~= "" then
            surface.SetFont("BRS_X_Unboxing_12")
            whenW = surface.GetTextSize(whenText) + Scale(14)
            draw.SimpleText(whenText, "BRS_X_Unboxing_12", w - Scale(12) - earnedW - Scale(14), Scale(42), BRICKS_SERVER.Func.GetTheme(6, 110), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end

        local nx = Scale(12) + avSize + Scale(8)
        draw.SimpleText(FitText(renterName, "BRS_X_Unboxing_14", w - nx - earnedW - whenW - Scale(30)), "BRS_X_Unboxing_14", nx, Scale(42), color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    return row
end

function PANEL:RefreshHistory()
    local panel = self.history
    if not IsValid(panel) or not IsValid(panel.scrollPanel) then return end

    panel.scrollPanel:Clear()

    local search = self.searchText or ""

    local totals = {}
    for itemKey, total in pairs(BRS_RENTALS.HistoryTotals or {}) do
        local cfg = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(itemKey)
        if not cfg then continue end

        local name = cfg.Name or "Item"
        if search ~= "" and not string.find(string.lower(name), search, 1, true) then continue end

        totals[#totals + 1] = { cfg = cfg, total = total }
    end
    table.sort(totals, function(a, b) return (a.total.earned or 0) > (b.total.earned or 0) end)

    local rows = {}
    for _, entry in ipairs(BRS_RENTALS.History or {}) do
        local cfg = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(entry.itemKey)
        if not cfg then continue end

        if search ~= "" then
            local nameMatch = string.find(string.lower(cfg.Name or "Item"), search, 1, true)
            local renterMatch = string.find(string.lower(entry.renterName or ""), search, 1, true)
            if not nameMatch and not renterMatch then continue end
        end

        rows[#rows + 1] = { entry = entry, cfg = cfg }
    end

    local totalRentals = math.floor(BRS_RENTALS.HistoryRentals or 0)
    panel.bottomBar.results = totalRentals
    panel.bottomBar.label = totalRentals .. (totalRentals == 1 and " rental" or " rentals") .. ", " .. Currency(BRS_RENTALS.HistoryEarned or 0) .. " earned in total"

    if #totals == 0 and #rows == 0 then
        panel.scrollPanel.Paint = function(s, w, h)
            if not BRS_RENTALS.HistoryLoaded then
                XeninUI:DrawLoadingCircle(w / 2, Scale(60), 20, color_white)
                return
            end

            local msg = search ~= "" and "Nothing in your rent history matches that." or "Nobody has rented anything from you yet."
            surface.SetFont("BRS_X_Unboxing_18")
            local textX, textY = surface.GetTextSize(msg)
            textX, textY = textX + Scale(30), textY + Scale(20)

            draw.RoundedBox(5, (w / 2) - (textX / 2), (h / 2) - (textY / 2), textX, textY, BRICKS_SERVER.Func.GetTheme(3))
            draw.SimpleText(msg, "BRS_X_Unboxing_18", w / 2, h / 2, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        return
    end

    panel.scrollPanel.Paint = function(s, w, h) end

    if #totals > 0 then
        self:CreateHistoryLabel(panel.scrollPanel, "Earned per item")
        for _, v in ipairs(totals) do
            self:CreateHistoryTotalRow(panel.scrollPanel, v.cfg, v.total)
        end
    end

    if #rows > 0 then
        self:CreateHistoryLabel(panel.scrollPanel, "Every rental, newest first")
        for _, v in ipairs(rows) do
            self:CreateHistoryRow(panel.scrollPanel, v.entry, v.cfg)
        end
    end
end

function PANEL:OpenRentPopout(listingKey, entry, cfg)
    if IsValid(self.rentPopout) then self.rentPopout:Remove() end

    local popout = BRICKS_SERVER.Func.CreatePopoutPanel(self, self.panelWide, self:GetTall(), self.panelWide * 0.5, self:GetTall() * 0.86)
    popout.Paint = function(s, w, h)
        draw.RoundedBox(6, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
    end
    self.rentPopout = popout

    local main = TDLib("XeninUI.Panel", popout)
    main:Stick(FILL)
    main:DockPadding(Scale(18), Scale(18), Scale(18), Scale(18))

    local header = TDLib("DPanel", main)
    header:Stick(TOP)
    header:SetTall(Scale(50))
    header:DockMargin(0, 0, 0, Scale(10))
    header.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1))
        draw.SimpleText("Rent the " .. (cfg.Name or "item"), "BRS_X_Unboxing_20", Scale(12), h / 2 - Scale(8), color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(Currency(entry.pricePerHour) .. " per hour, by " .. (entry.ownerName or "?"), "BRS_X_Unboxing_13", Scale(12), h / 2 + Scale(11), BRICKS_SERVER.Func.GetTheme(6, 170), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local cardHolder = TDLib("DPanel", main)
    cardHolder:Stick(TOP)
    cardHolder:SetTall(Scale(150))
    cardHolder:DockMargin(0, 0, 0, Scale(10))
    cardHolder.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1))
    end

    local card = vgui.Create("bricks_server_unboxingmenu_itemslot_x", cardHolder)
    card:SetSize(Scale(120), Scale(140))
    card:SetPos(Scale(6), Scale(5))
    if entry.instanceData then card:SetInstanceDataOverride(entry.instanceData) end
    card:FillPanel(entry.itemKey, 1, function() end)
    card:SetMouseInputEnabled(false)

    local minH = math.max(BRS_RENTALS.MinHours, math.floor(tonumber(entry.minHours) or 1))
    local maxH = math.min(BRS_RENTALS.MaxHours, math.floor(tonumber(entry.maxHours) or 1))
    if maxH < minH then maxH = minH end

    cardHolder.PaintOver = function(s, w, h)
        local x = Scale(140)
        draw.SimpleText(cfg.Rarity or "", "BRS_X_Unboxing_14", x, Scale(28), BRICKS_SERVER.Func.GetRarityColor(BRICKS_SERVER.Func.GetRarityInfo(cfg.Rarity or "")), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("Rentable for " .. BRS_RENTALS.FormatHours(minH) .. " to " .. BRS_RENTALS.FormatHours(maxH) .. ".", "BRS_X_Unboxing_11", x, Scale(56), BRICKS_SERVER.Func.GetTheme(6, 160), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("It stays yours until the timer runs out,", "BRS_X_Unboxing_11", x, Scale(84), BRICKS_SERVER.Func.GetTheme(6, 140), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("then returns to the owner automatically.", "BRS_X_Unboxing_11", x, Scale(102), BRICKS_SERVER.Func.GetTheme(6, 140), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local hoursLabel = TDLib("DPanel", main)
    hoursLabel:Stick(TOP)
    hoursLabel:SetTall(Scale(22))
    hoursLabel.Paint = function(s, w, h)
        draw.SimpleText("How many hours?", "BRS_X_Unboxing_14", 0, h / 2, BRICKS_SERVER.Func.GetTheme(6, 200), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local hoursEntry = vgui.Create("XeninUI.TextEntry", main)
    hoursEntry:Dock(TOP)
    hoursEntry:SetTall(Scale(40))
    hoursEntry:DockMargin(0, Scale(4), 0, Scale(10))
    hoursEntry:SetFont("BRS_X_Unboxing_16")
    hoursEntry:SetTextColor(color_white)
    hoursEntry:SetNumeric(true)
    hoursEntry:SetPlaceholder(tostring(minH))
    hoursEntry.Paint = function(pnl, w, h)
        draw.RoundedBox(6, 0, 0, w, h, Color(26, 26, 28))
    end
    if IsValid(hoursEntry.textentry) then hoursEntry.textentry:SetText(tostring(minH)) end

    local function hoursVal()
        return math.Clamp(math.floor(tonumber(hoursEntry:GetText()) or minH), minH, maxH)
    end

    if cfg and cfg.BoosterData then
        local stats = TDLib("DButton", main)
        stats:Stick(TOP)
        stats:SetTall(Scale(30))
        stats:DockMargin(0, 0, 0, Scale(8))
        stats:SetText("")
        stats.Paint = function(s, w, h)
            draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(3))
            draw.SimpleText("View gun stats", "BRS_X_Unboxing_14", w / 2, h / 2, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        stats.DoClick = function()
            local view = TDLib("bricks_server_unboxingmenu_boosterview_popup_x", self)
            view:SetPos(0, 0)
            view:SetSize(self.panelWide, self:GetTall())
            if entry.instanceData then view.instanceDataOverride = entry.instanceData end
            view:FillPanel(cfg, false, true, entry.itemKey)
            view:CreatePopout()
        end
    end

    local totalLabel = TDLib("DPanel", main)
    totalLabel:Stick(TOP)
    totalLabel:SetTall(Scale(34))
    totalLabel.Paint = function(s, w, h)
        local hrs = hoursVal()
        draw.SimpleText("Total: " .. Currency((entry.pricePerHour or 0) * hrs) .. " for " .. BRS_RENTALS.FormatHours(hrs), "BRS_X_Unboxing_18", 0, h / 2, XeninUI.Theme.Green, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local confirm = TDLib("DButton", main)
    confirm:Stick(BOTTOM)
    confirm:SetTall(Scale(42))
    confirm:SetText("")
    local ca = 0
    confirm.Paint = function(s, w, h)
        if not s:IsDown() and s:IsHovered() then ca = math.Clamp(ca + 12, 0, 255) else ca = math.Clamp(ca - 12, 0, 255) end
        draw.RoundedBox(4, 0, 0, w, h, XeninUI.Theme.Green)
        surface.SetAlphaMultiplier(ca / 255)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(4))
        surface.SetAlphaMultiplier(1)
        BRICKS_SERVER.Func.DrawClickCircle(s, w, h, BRICKS_SERVER.Func.GetTheme(4), 4)
        draw.SimpleText("Rent now", "BRS_X_Unboxing_18", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    confirm.DoClick = function()
        local hrs = hoursVal()
        net.Start("BRS.Net.RentItem")
            net.WriteString(listingKey)
            net.WriteUInt(hrs, 16)
        net.SendToServer()
        surface.PlaySound("garrysmod/ui_click.wav")
        if IsValid(popout) and popout.ClosePopout then popout.ClosePopout() end
    end

    local cancel = TDLib("DButton", main)
    cancel:Stick(BOTTOM)
    cancel:SetTall(Scale(34))
    cancel:DockMargin(0, 0, 0, Scale(8))
    cancel:SetText("")
    cancel.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(3))
        draw.SimpleText(BRICKS_SERVER.Func.L("cancel"), "BRS_X_Unboxing_14", w / 2, h / 2, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    cancel.DoClick = function()
        if IsValid(popout) and popout.ClosePopout then popout.ClosePopout() end
    end
end

function PANEL:PerformLayout(w, h)
    if not self.layoutW then return end
    if math.abs(w - self.layoutW) < 1 and math.abs(h - self.layoutH) < 1 then return end

    local widthChanged = math.abs(w - self.layoutW) >= 1
    self.layoutW, self.layoutH = w, h

    self.panelWide = w - 20
    self.panelTall = h - Scale(60)

    local pageTall = self.panelTall - self.topBar:GetTall()
    for _, page in ipairs(self.pages) do
        local pnl = page[2]
        if IsValid(pnl) then
            pnl:SetSize(self.panelWide, pageTall)
            pnl:SetPos(pnl == self.activePanel and 0 or self.panelWide, 0)
        end
    end

    if widthChanged then
        self.relayoutAt = SysTime() + 0.15
    end
end

function PANEL:Think()
    if not self.relayoutAt or SysTime() < self.relayoutAt then return end
    self.relayoutAt = nil

    local panel = (self.activePage == "Available" and self.available) or (self.activePage == "Mine" and self.mine) or (self.activePage == "Renting" and self.renting)
    if not panel or not IsValid(panel.scrollPanel) then return end

    local slotsWide, slotWide = panel.slotsWide, panel.slotWide
    self:ResolveSlotWide(panel)
    if slotsWide ~= panel.slotsWide or slotWide ~= panel.slotWide then
        self:RefreshActive()
    end
end

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_unboxingmenu_rentals_x", PANEL, "DPanel")

