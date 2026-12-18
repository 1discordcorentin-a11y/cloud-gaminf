-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/vgui/bricks_server_unboxingmenu_gunrental_popup_x.lua
local LocalPlayer = LocalPlayer
local IsValid = IsValid

local PANEL = {}

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

local function StyleWang(entry)
    entry:SetTextColor(color_white)
    entry:SetCursorColor(color_white)
    entry:SetPaintBackground(false)
    entry.Paint = function(s, w, h)
        draw.RoundedBox(6, 0, 0, w, h, Color(26, 26, 28))
        s:DrawTextEntryText(color_white, XeninUI.Theme.Accent, color_white)
    end
end

function PANEL:Init()
    self.globalKey = nil
end

function PANEL:FillPanel(globalKey)
    self.globalKey = globalKey
end

function PANEL:CreatePopout()
    self.panelWide, self.panelTall = self:GetWide(), self:GetTall()
    self.popoutWide, self.popoutTall = self.panelWide * 0.46, self.panelTall * 0.9

    self.popoutPanel = BRICKS_SERVER.Func.CreatePopoutPanel(self, self.panelWide, self.panelTall, self.popoutWide, self.popoutTall)
    self.popoutPanel.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
    end
    self.popoutPanel.OnRemove = function()
        self:Remove()
    end

    local cfg = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(self.globalKey)
    local gunName = (cfg and cfg.Name) or "item"

    self.mainPanel = TDLib("XeninUI.Panel", self.popoutPanel)
    self.mainPanel:Stick(FILL)
    self.mainPanel:DockPadding(Scale(18), Scale(18), Scale(18), Scale(18))

    self.header = TDLib("DPanel", self.mainPanel)
    self.header:Stick(TOP)
    self.header:SetTall(Scale(50))
    self.header:DockMargin(0, 0, 0, Scale(10))
    self.header.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1))
        draw.SimpleText("Rent out this gun", "BRS_X_Unboxing_22", Scale(12), h / 2 - Scale(8), color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("Set an hourly price and how long players can rent it for.", "BRS_X_Unboxing_13", Scale(12), h / 2 + Scale(11), BRICKS_SERVER.Func.GetTheme(6, 160), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    self.cardHolder = TDLib("DPanel", self.mainPanel)
    self.cardHolder:Stick(TOP)
    self.cardHolder:SetTall(Scale(146))
    self.cardHolder:DockMargin(0, 0, 0, Scale(10))
    self.cardHolder.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1))
    end

    self.card = vgui.Create("bricks_server_unboxingmenu_itemslot_x", self.cardHolder)
    self.card:SetSize(Scale(118), Scale(136))
    self.card:SetPos(Scale(6), Scale(5))
    local instData = (BRS_UNBOXING_INVENTORYDATA or {})[self.globalKey]
    if instData then self.card:SetInstanceDataOverride(instData) end
    self.card:FillPanel(self.globalKey, 1, function() end)
    self.card:SetMouseInputEnabled(false)

    self.cardHolder.PaintOver = function(s, w, h)
        local x = Scale(136)
        draw.SimpleText(gunName, "BRS_X_Unboxing_18", x, Scale(28), color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(cfg and cfg.Rarity or "", "BRS_X_Unboxing_14", x, Scale(52), BRICKS_SERVER.Func.GetRarityColor(BRICKS_SERVER.Func.GetRarityInfo(cfg and cfg.Rarity or "")), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("While listed it stays out of your inventory", "BRS_X_Unboxing_11", x, Scale(82), BRICKS_SERVER.Func.GetTheme(6, 140), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("and cannot be traded, sold or scrapped.", "BRS_X_Unboxing_11", x, Scale(100), BRICKS_SERVER.Func.GetTheme(6, 140), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    self.priceLabel = TDLib("DPanel", self.mainPanel)
    self.priceLabel:Stick(TOP)
    self.priceLabel:SetTall(Scale(22))
    self.priceLabel.Paint = function(s, w, h)
        draw.SimpleText("Price per hour", "BRS_X_Unboxing_14", 0, h / 2, BRICKS_SERVER.Func.GetTheme(6, 200), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    self.priceEntry = vgui.Create("bricks_server_numberwang", self.mainPanel)
    self.priceEntry:Dock(TOP)
    self.priceEntry:SetTall(Scale(40))
    self.priceEntry:DockMargin(0, Scale(4), 0, Scale(12))
    self.priceEntry:SetMinMax(1, 1000000000000)
    self.priceEntry:SetValue(100000)
    StyleWang(self.priceEntry)

    local gap = Scale(8)
    local halfW = (self.popoutWide - Scale(36) - gap) / 2

    self.lenRow = TDLib("DPanel", self.mainPanel)
    self.lenRow:Stick(TOP)
    self.lenRow:SetTall(Scale(66))
    self.lenRow:DockMargin(0, 0, 0, Scale(12))
    self.lenRow.Paint = function(s, w, h)
        draw.SimpleText("Minimum hours", "BRS_X_Unboxing_14", 0, Scale(8), BRICKS_SERVER.Func.GetTheme(6, 200), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("Maximum hours", "BRS_X_Unboxing_14", halfW + gap, Scale(8), BRICKS_SERVER.Func.GetTheme(6, 200), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    self.minEntry = vgui.Create("bricks_server_numberwang", self.lenRow)
    self.minEntry:SetPos(0, Scale(24))
    self.minEntry:SetSize(halfW, Scale(40))
    self.minEntry:SetMinMax(BRS_RENTALS.MinHours, BRS_RENTALS.MaxHours)
    self.minEntry:SetValue(BRS_RENTALS.DefaultMinHours)
    StyleWang(self.minEntry)

    self.maxEntry = vgui.Create("bricks_server_numberwang", self.lenRow)
    self.maxEntry:SetPos(halfW + gap, Scale(24))
    self.maxEntry:SetSize(halfW, Scale(40))
    self.maxEntry:SetMinMax(BRS_RENTALS.MinHours, BRS_RENTALS.MaxHours)
    self.maxEntry:SetValue(BRS_RENTALS.DefaultMaxHours)
    StyleWang(self.maxEntry)

    self.autoRelist = false
    self.relistRow = TDLib("DButton", self.mainPanel)
    self.relistRow:Stick(TOP)
    self.relistRow:SetTall(Scale(30))
    self.relistRow:DockMargin(0, 0, 0, Scale(12))
    self.relistRow:SetText("")
    self.relistRow.Paint = function(s, w, h)
        local box = Scale(20)
        local by = (h - box) / 2
        draw.RoundedBox(4, 0, by, box, box, Color(26, 26, 28))
        if self.autoRelist then
            draw.RoundedBox(3, Scale(4), by + Scale(4), box - Scale(8), box - Scale(8), XeninUI.Theme.Green)
        end
        draw.SimpleText("Relist automatically when the rental ends", "BRS_X_Unboxing_14", box + Scale(10), h / 2, BRICKS_SERVER.Func.GetTheme(6, s:IsHovered() and 255 or 200), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    self.relistRow.DoClick = function()
        self.autoRelist = not self.autoRelist
        surface.PlaySound("garrysmod/ui_click.wav")
    end

    self.confirmButton = TDLib("DButton", self.mainPanel)
    self.confirmButton:Stick(BOTTOM)
    self.confirmButton:SetTall(Scale(42))
    self.confirmButton:SetText("")
    local confAlpha = 0
    self.confirmButton.Paint = function(s, w, h)
        if (not s:IsDown() and s:IsHovered()) then confAlpha = math.Clamp(confAlpha + 12, 0, 255) else confAlpha = math.Clamp(confAlpha - 12, 0, 255) end
        draw.RoundedBox(4, 0, 0, w, h, XeninUI.Theme.Green)
        surface.SetAlphaMultiplier(confAlpha / 255)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(4))
        surface.SetAlphaMultiplier(1)
        BRICKS_SERVER.Func.DrawClickCircle(s, w, h, BRICKS_SERVER.Func.GetTheme(4), 4)
        draw.SimpleText("List for rent", "BRS_X_Unboxing_18", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.confirmButton.DoClick = function()
        local price = math.floor(tonumber(self.priceEntry:GetValue()) or 0)
        if price < 1 then
            BRICKS_SERVER.Func.CreateTopNotification("Enter a valid hourly price.", 3, BRICKS_SERVER.DEVCONFIG.BaseThemes.Red)
            return
        end

        local minHours = math.Clamp(math.floor(tonumber(self.minEntry:GetValue()) or 1), BRS_RENTALS.MinHours, BRS_RENTALS.MaxHours)
        local maxHours = math.Clamp(math.floor(tonumber(self.maxEntry:GetValue()) or 1), BRS_RENTALS.MinHours, BRS_RENTALS.MaxHours)
        if maxHours < minHours then maxHours = minHours end

        net.Start("BRS.Net.RentList")
            net.WriteString(self.globalKey or "")
            net.WriteString(tostring(price))
            net.WriteUInt(minHours, 16)
            net.WriteUInt(maxHours, 16)
            net.WriteBool(self.autoRelist == true)
        net.SendToServer()

        surface.PlaySound("garrysmod/ui_click.wav")
        if IsValid(self.popoutPanel) and self.popoutPanel.ClosePopout then self.popoutPanel.ClosePopout() end
    end

    self.cancelButton = TDLib("DButton", self.mainPanel)
    self.cancelButton:Stick(BOTTOM)
    self.cancelButton:SetTall(Scale(34))
    self.cancelButton:DockMargin(0, 0, 0, Scale(8))
    self.cancelButton:SetText("")
    self.cancelButton.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(3))
        draw.SimpleText(BRICKS_SERVER.Func.L("cancel"), "BRS_X_Unboxing_14", w / 2, h / 2, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.cancelButton.DoClick = function()
        if IsValid(self.popoutPanel) and self.popoutPanel.ClosePopout then self.popoutPanel.ClosePopout() end
    end
end

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_unboxingmenu_gunrental_popup_x", PANEL, "DPanel")

local WIZARD = {}

local wizardSteps = {
    "Select a gun",
    "Set the rental details",
    "Confirm the listing"
}

function WIZARD:Init()
end

function WIZARD:CreatePopout()
    self.panelWide, self.panelTall = self:GetSize()
    self.popoutWide, self.popoutTall = self.panelWide * 0.9, self.panelTall * 0.9

    self.popoutPanel = BRICKS_SERVER.Func.CreatePopoutPanel(self, self.panelWide, self.panelTall, self.popoutWide, self.popoutTall)
    self.popoutPanel.OnRemove = function()
        self:Remove()
    end

    self.stepPanels = {}

    self.closeButton = vgui.Create("DButton", self.popoutPanel)
    self.closeButton:Dock(BOTTOM)
    self.closeButton:SetTall(Scale(40))
    self.closeButton:SetText("")
    self.closeButton:DockMargin(Scale(25), 0, Scale(25), Scale(25))
    local changeAlpha = 0
    self.closeButton.Paint = function(self2, w, h)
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

        draw.SimpleText(BRICKS_SERVER.Func.L("cancel"), "BRS_X_Unboxing_18", w / 2, h / 2, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.closeButton.DoClick = self.popoutPanel.ClosePopout

    self.topBar = vgui.Create("DPanel", self.popoutPanel)
    self.topBar:Dock(TOP)
    self.topBar:DockMargin(Scale(25), Scale(25), Scale(25), Scale(25))
    self.topBar:SetTall(Scale(32))
    local progressPercentW = 0
    self.topBar.Paint = function(self2, w, h)
        progressPercentW = Lerp(FrameTime() * 20, progressPercentW, (((self.currentStep or 1) - 1) / #self.stepPanels) * w)

        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1))

        local toScreenX, toScreenY = self2:LocalToScreen(0, 0)

        local text = "Listing a gun for rent (" .. math.floor((((self.currentStep or 1) - 1) / #self.stepPanels) * 100) .. "%)"
        draw.SimpleText(text, "BRS_X_Unboxing_16", w / 2, h / 2 - 1, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        render.SetScissorRect(toScreenX, toScreenY, toScreenX + progressPercentW, toScreenY + h, true)
            draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.DEVCONFIG.BaseThemes.Green)
            draw.SimpleText(text, "BRS_X_Unboxing_16", w / 2, h / 2 - 1, BRICKS_SERVER.Func.GetTheme(0), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        render.SetScissorRect(0, 0, 0, 0, false)
    end

    self.inventoryPanel = self:CreateStep(1, wizardSteps[1])

    local searchBar = vgui.Create("XeninUI.TextEntry", self.inventoryPanel)
    searchBar:Dock(TOP)
    searchBar:DockMargin(Scale(10), Scale(10), Scale(10), 0)
    searchBar:SetTall(Scale(40))
    searchBar:SetPlaceholder("Search...")
    searchBar:SetFont("BRICKS_SERVER_Font30B")
    searchBar:SetUpdateOnType(true)
    searchBar:SetTextColor(color_white)

    local scrollPanel = vgui.Create("bricks_server_scrollpanel_bar", self.inventoryPanel)
    scrollPanel:Dock(FILL)
    scrollPanel:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
    scrollPanel:SetBarBackColor(BRICKS_SERVER.Func.GetTheme(2))

    local gridWide = self.popoutWide - Scale(70) - 12
    local slotsWide = math.floor(gridWide / BRICKS_SERVER.Func.ScreenScale(175))
    local spacing = 5
    local slotSize = (gridWide - ((slotsWide - 1) * spacing)) / slotsWide

    local grid = vgui.Create("DIconLayout", scrollPanel)
    grid:Dock(TOP)
    grid:SetSpaceY(spacing)
    grid:SetSpaceX(spacing)

    local timerGenerationID = 0

    function self.RefreshInventory()
        timerGenerationID = timerGenerationID + 1
        local currentGenerationID = timerGenerationID

        grid:Clear()
        local sortedItems = {}
        for k, v in pairs(LocalPlayer():GetUnboxingInventory()) do
            if (tonumber(v) or 0) < 1 then continue end
            if not (BRS_RENTALS and BRS_RENTALS.IsRentableGun and BRS_RENTALS.IsRentableGun(k)) then continue end

            local configItemTable = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(k)
            if not configItemTable then continue end

            if searchBar:GetText() ~= "" and not string.find(string.lower(configItemTable.Name), string.lower(searchBar:GetText()), 1, true) then
                continue
            end

            local rarityInfo, rarityKey = BRICKS_SERVER.Func.GetRarityInfo(configItemTable.Rarity or "")
            table.insert(sortedItems, { rarityKey, k, v })
        end

        table.SortByMember(sortedItems, 1, false)

        grid:SetTall((math.ceil(#sortedItems / slotsWide) * (slotSize * 1.2 + spacing)) - spacing)
        local delay = 0
        for k, v in ipairs(sortedItems) do
            local globalKey, itemAmount = v[2], v[3]

            timer.Simple(delay, function()
                if timerGenerationID ~= currentGenerationID then return end
                if not IsValid(grid) then return end

                local slotBack = grid:Add("bricks_server_unboxingmenu_itemslot_x")
                slotBack:SetSize(slotSize, slotSize * 1.2)
                slotBack:FillPanel(globalKey, (itemAmount or 1), function()
                    self.selectedItem = globalKey
                    self:SetCurrentStep(2)
                end)
                slotBack.themeNum = 2
            end)

            delay = delay + 0.02
        end
    end

    self.RefreshInventory()

    searchBar.OnValueChange = function()
        self.RefreshInventory()
    end

    self.infoPanel = self:CreateStep(2, wizardSteps[2])
    self.infoPanel.titleW = 0

    self.infoPanel.content = TDLib("XeninUI.ScrollPanel", self.infoPanel)
    self.infoPanel.content:Stick(FILL)

    self.infoPanel.createEntry = function(title)
        surface.SetFont("BRS_X_Unboxing_10")
        local textX = surface.GetTextSize(title)

        self.infoPanel.titleW = math.max(self.infoPanel.titleW, textX + Scale(20))

        local entryPanel = vgui.Create("DPanel", self.infoPanel.content)
        entryPanel:Dock(TOP)
        entryPanel:DockMargin(Scale(10), Scale(10), Scale(10), 0)
        entryPanel:SetTall(Scale(40))
        entryPanel.Paint = function(self2, w, h)
            draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))

            draw.RoundedBoxEx(4, 0, 0, self.infoPanel.titleW, h, BRICKS_SERVER.Func.GetTheme(0, 175), true, false, true, false)

            draw.SimpleText(title, "BRS_X_Unboxing_10", self.infoPanel.titleW / 2, h / 2, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        return entryPanel
    end

    local priceSelector = self.infoPanel.createEntry("Price per hour")
    local minSelector = self.infoPanel.createEntry("Minimum hours")
    local maxSelector = self.infoPanel.createEntry("Maximum hours")
    local relistSwitch = self.infoPanel.createEntry("Auto relist")

    local function makeEntryBack(parent)
        local back = vgui.Create("DPanel", parent)
        back:Dock(FILL)
        back:DockMargin(self.infoPanel.titleW, 0, 0, 0)
        local alpha = 0
        back.Paint = function(self2, w, h)
            local editing = IsValid(self2.entry) and IsValid(self2.entry.textentry) and self2.entry.textentry:HasFocus()
            if editing then
                alpha = math.Clamp(alpha + 5, 0, 100)
            else
                alpha = math.Clamp(alpha - 5, 0, 100)
            end

            draw.RoundedBoxEx(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1, alpha), false, true, false, true)
        end
        return back
    end

    local function makeXeninEntry(back, default)
        local e = vgui.Create("XeninUI.TextEntry", back)
        e:Dock(FILL)
        e:DockMargin(Scale(6), Scale(4), Scale(6), Scale(4))
        e:SetFont("BRS_X_Unboxing_16")
        e:SetTextColor(color_white)
        e:SetNumeric(true)
        e:SetPlaceholder(tostring(default))
        e.Paint = function(pnl, w, h)
            draw.RoundedBox(6, 0, 0, w, h, Color(26, 26, 28))
        end
        if IsValid(e.textentry) then e.textentry:SetText(tostring(default)) end
        back.entry = e
        return e
    end

    local function readNum(entry, default)
        if not IsValid(entry) then return default end
        local raw = entry:GetText() or ""
        local n = (BRICKS_SERVER.Func.ParseMoney and BRICKS_SERVER.Func.ParseMoney(raw)) or tonumber(raw)
        n = math.floor(tonumber(n) or default)
        return n
    end

    local priceEntryBack = makeEntryBack(priceSelector)
    self.priceEntry = makeXeninEntry(priceEntryBack, 100000)

    local minEntryBack = makeEntryBack(minSelector)
    self.minEntry = makeXeninEntry(minEntryBack, BRS_RENTALS.DefaultMinHours)

    local maxEntryBack = makeEntryBack(maxSelector)
    self.maxEntry = makeXeninEntry(maxEntryBack, BRS_RENTALS.DefaultMaxHours)

    function self.ReadValues()
        self.pricePerHour = math.Clamp(readNum(self.priceEntry, 100000), 1, 1000000000000)
        self.minHours = math.Clamp(readNum(self.minEntry, BRS_RENTALS.DefaultMinHours), BRS_RENTALS.MinHours, BRS_RENTALS.MaxHours)
        self.maxHours = math.Clamp(readNum(self.maxEntry, BRS_RENTALS.DefaultMaxHours), BRS_RENTALS.MinHours, BRS_RENTALS.MaxHours)
        if self.maxHours < self.minHours then self.maxHours = self.minHours end
    end
    self.ReadValues()

    local relistBack = makeEntryBack(relistSwitch)

    local relistHelp = vgui.Create("DButton", relistBack)
    relistHelp:Dock(LEFT)
    relistHelp:DockMargin(Scale(5), Scale(5), Scale(5), Scale(5))
    relistHelp:SetWide(Scale(30))
    relistHelp:SetText("")
    relistHelp.Paint = function(self2, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1))

        draw.SimpleText("?", "BRS_X_Unboxing_16", w / 2, h / 2 - 1, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    relistHelp:SetCooltip("When the rental ends the gun goes straight back on the market at the same price instead of returning to your inventory. Cancel the listing any time to take it back.", 0)

    self.autoRelist = false
    relistBack.check = vgui.Create("XeninUI.Checkbox", relistBack)
    relistBack.check:Dock(LEFT)
    relistBack.check:DockMargin(Scale(5), Scale(5), Scale(5), Scale(5))
    relistBack.check:SetState(false)
    relistBack.check.OnStateChanged = function(self2, state)
        self.autoRelist = state
    end

    local nextStepButton = vgui.Create("DButton", self.infoPanel.content)
    nextStepButton:Dock(TOP)
    nextStepButton:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
    nextStepButton:SetTall(Scale(40))
    nextStepButton:SetText("")
    local nextAlpha = 0
    nextStepButton.Paint = function(self2, w, h)
        if (not self2:IsDown() and self2:IsHovered()) then
            nextAlpha = math.Clamp(nextAlpha + 5, 0, 150)
        else
            nextAlpha = math.Clamp(nextAlpha - 5, 0, 150)
        end

        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(0, 75))

        surface.SetAlphaMultiplier(nextAlpha / 255)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(0))
        surface.SetAlphaMultiplier(1)

        BRICKS_SERVER.Func.DrawClickCircle(self2, w, h, BRICKS_SERVER.Func.GetTheme(0), 8)

        draw.SimpleText(BRICKS_SERVER.Func.L("nextStep"), "BRS_X_Unboxing_16", w / 2, h / 2 - 1, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    nextStepButton.DoClick = function()
        local isValid, errMessage = self:IsInfoValid()

        if (isValid) then
            self:SetCurrentStep(3)
        else
            BRICKS_SERVER.Func.CreateTopNotification(errMessage, 3, BRICKS_SERVER.DEVCONFIG.BaseThemes.Red)
        end
    end

    self.confirmPanel = self:CreateStep(3, wizardSteps[3])

    local slotTall = self.popoutTall - self.closeButton:GetTall() - Scale(25) - self.topBar:GetTall() - Scale(50) - ((#self.stepPanels - 1) * Scale(40)) - ((#self.stepPanels - 1) * Scale(5)) - Scale(40) - Scale(50) - Scale(5)

    local confirmSlot = vgui.Create("bricks_server_unboxingmenu_itemslot_x", self.confirmPanel)
    confirmSlot:SetSize(slotTall / 1.2, slotTall)
    confirmSlot:SetPos(Scale(25), Scale(40) + Scale(25))
    confirmSlot:SetAlwaysHovered(true)

    local confirmRightPanel = vgui.Create("DPanel", self.confirmPanel)
    confirmRightPanel:Dock(FILL)
    confirmRightPanel:DockMargin(confirmSlot:GetWide() + Scale(50), Scale(25), Scale(25), Scale(25))
    confirmRightPanel:DockPadding(0, 25, 0, 0)
    confirmRightPanel.Paint = function(self2, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(0, 75))

        draw.SimpleText("Your Listing", "BRS_X_Unboxing_16", w / 2, 0, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
    end

    local confirmRightInfoBack = vgui.Create("RichText", confirmRightPanel)
    confirmRightInfoBack:Dock(FILL)
    confirmRightInfoBack.AddInfo = function(header, text)
        confirmRightInfoBack:InsertColorChange(230, 228, 225, 255)
        confirmRightInfoBack:AppendText(header .. ": ")
        confirmRightInfoBack:InsertColorChange(151, 247, 152, 255)
        confirmRightInfoBack:AppendText(text .. "\n")
    end
    confirmRightInfoBack.PerformLayout = function(s)
        s:SetFontInternal("BRS_X_Unboxing_16")
    end

    local submitButton = vgui.Create("DButton", confirmRightPanel)
    submitButton:Dock(BOTTOM)
    submitButton:SetTall(Scale(40))
    submitButton:SetText("")
    local submitAlpha = 0
    submitButton.Paint = function(self2, w, h)
        if (not self2:IsDown() and self2:IsHovered()) then
            submitAlpha = math.Clamp(submitAlpha + 10, 0, 255)
        else
            submitAlpha = math.Clamp(submitAlpha - 10, 0, 255)
        end

        draw.RoundedBoxEx(4, 0, 0, w, h, BRICKS_SERVER.DEVCONFIG.BaseThemes.Green, false, false, true, true)

        surface.SetAlphaMultiplier(submitAlpha / 255)
        draw.RoundedBoxEx(4, 0, 0, w, h, BRICKS_SERVER.DEVCONFIG.BaseThemes.DarkGreen, false, false, true, true)
        surface.SetAlphaMultiplier(1)

        BRICKS_SERVER.Func.DrawClickCircle(self2, w, h, BRICKS_SERVER.DEVCONFIG.BaseThemes.DarkGreen, 8)

        draw.SimpleText("List for rent", "BRS_X_Unboxing_16", w / 2, h / 2 - 1, BRICKS_SERVER.Func.GetTheme(0), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    submitButton.DoClick = function()
        local isValid, errMessage = self:IsInfoValid()

        if (isValid) then
            net.Start("BRS.Net.RentList")
                net.WriteString(self.selectedItem or "")
                net.WriteString(tostring(self.pricePerHour))
                net.WriteUInt(math.Clamp(self.minHours, BRS_RENTALS.MinHours, BRS_RENTALS.MaxHours), 16)
                net.WriteUInt(math.Clamp(math.max(self.maxHours, self.minHours), BRS_RENTALS.MinHours, BRS_RENTALS.MaxHours), 16)
                net.WriteBool(self.autoRelist == true)
            net.SendToServer()

            surface.PlaySound("garrysmod/ui_click.wav")
            self.popoutPanel.ClosePopout()
        else
            BRICKS_SERVER.Func.CreateTopNotification(errMessage, 3, BRICKS_SERVER.DEVCONFIG.BaseThemes.Red)
        end
    end

    self.confirmPanel.refresh = function()
        if self.ReadValues then self.ReadValues() end
        confirmSlot:FillPanel(self.selectedItem, 1)

        confirmRightInfoBack:SetText("")
        confirmRightInfoBack.AddInfo("Price per hour", BRICKS_SERVER.UNBOXING.Func.FormatCurrency(self.pricePerHour or 0))
        confirmRightInfoBack.AddInfo("Rental length", BRS_RENTALS.FormatHours(self.minHours) .. " to " .. BRS_RENTALS.FormatHours(self.maxHours))
        confirmRightInfoBack.AddInfo("Auto relist", self.autoRelist and "Yes" or "No")
    end

    self:SetCurrentStep(1)
end

function WIZARD:IsInfoValid()
    if (self.ReadValues) then self.ReadValues() end

    if (not self.selectedItem) then return false, "Pick a gun first." end

    if ((LocalPlayer():GetUnboxingInventory()[self.selectedItem] or 0) < 1) then
        return false, "You no longer own that gun."
    end

    if (self.pricePerHour < 1) then
        return false, "Enter a valid hourly price."
    end

    if (self.minHours > self.maxHours) then
        return false, "Minimum hours cannot be more than maximum hours."
    end

    return true
end

function WIZARD:SetCurrentStep(num)
    if (self.currentStep) then
        self.stepPanels[self.currentStep]:SizeTo(self.popoutWide - 50, Scale(40), 0.2)
    end

    self.currentStep = num

    local stepTall = self.popoutTall - self.closeButton:GetTall() - Scale(25) - self.topBar:GetTall() - Scale(50) - ((#self.stepPanels - 1) * Scale(40)) - ((#self.stepPanels - 1) * Scale(5)) - Scale(5)
    self.stepPanels[num]:SizeTo(self.popoutWide - 50, stepTall, 0.2)

    if (self.stepPanels[num].refresh) then
        self.stepPanels[num].refresh()
    end
end

function WIZARD:CreateStep(num, title)
    self.stepPanels[num] = vgui.Create("DPanel", self.popoutPanel)
    self.stepPanels[num]:Dock(TOP)
    self.stepPanels[num]:DockMargin(Scale(25), 0, Scale(25), Scale(5))
    self.stepPanels[num]:SetTall(Scale(40))
    self.stepPanels[num].Paint = function(self2, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1, 200))
    end

    self.stepPanels[num].header = vgui.Create("DButton", self.stepPanels[num])
    self.stepPanels[num].header:Dock(TOP)
    self.stepPanels[num].header:SetTall(self.stepPanels[num]:GetTall())
    self.stepPanels[num].header:SetText("")
    local alpha = 0
    self.stepPanels[num].header.Paint = function(self2, w, h)
        local expanded = self.stepPanels[num]:GetTall() > Scale(40) + 1

        if (not self2:IsDown() and self2:IsHovered()) then
            alpha = math.Clamp(alpha + 5, 0, 150)
        else
            alpha = math.Clamp(alpha - 5, 0, 150)
        end

        draw.RoundedBoxEx(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(0, 75), true, true, not expanded, not expanded)

        surface.SetAlphaMultiplier(alpha / 255)
        draw.RoundedBoxEx(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(0), true, true, not expanded, not expanded)
        surface.SetAlphaMultiplier(1)

        BRICKS_SERVER.Func.DrawClickCircle(self2, w, h, BRICKS_SERVER.Func.GetTheme(0), 8)

        draw.SimpleText(num .. ": " .. title, "BRS_X_Unboxing_12", w / 2, h / 2 - 1, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.stepPanels[num].header.DoClick = function()
        if (self.currentStep <= num) then return end

        self:SetCurrentStep(num)
    end

    return self.stepPanels[num]
end

function WIZARD:Paint(w, h)
end

vgui.Register("bricks_server_unboxingmenu_gunrental_additem_x", WIZARD, "DPanel")

