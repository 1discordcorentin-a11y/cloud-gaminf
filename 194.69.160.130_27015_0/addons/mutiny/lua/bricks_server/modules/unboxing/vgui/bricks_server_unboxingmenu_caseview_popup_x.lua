-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/vgui/bricks_server_unboxingmenu_caseview_popup_x.lua
local LocalPlayer = LocalPlayer

local PANEL = {}

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

function PANEL:Init()
    self.loadTimerName = "CaseViewLoad_" .. tostring(self)
end

local function FadeAlpha(alpha, on)
    return math.Approach(alpha, on and 255 or 0, FrameTime() * 600)
end

function PANEL:GetScaledFont(baseSize)
    local scaled = math.Round(baseSize * 0.75)
    local availableSizes = {10, 12, 14, 16, 18, 20, 24, 30}

    for i, size in ipairs(availableSizes) do
        if scaled <= size then
            return "BRS_X_Unboxing_" .. size
        end
    end

    return "BRS_X_Unboxing_30"
end

function PANEL:CreatePopout()
    self.panelWide, self.panelTall = self:GetSize()
    self.popoutWide, self.popoutTall = self.panelWide*0.9, self.panelTall*0.9

    self.popoutPanel = BRICKS_SERVER.Func.CreatePopoutPanel(self, self.panelWide, self.panelTall, self.popoutWide, self.popoutTall)
    self.popoutPanel.Paint = function(self2, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
    end
    self.popoutPanel.OnRemove = function()
        self:Remove()
    end

    local margin = math.Round(BRICKS_SERVER.Func.ScreenScale(25))
    local smallMargin = math.Round(BRICKS_SERVER.Func.ScreenScale(10))

    self.rarityBack = TDLib("bricks_server_raritybox", self.popoutPanel)
    self.rarityBack:Stick(TOP)
    self.rarityBack:DockMargin(margin, margin, margin, 0)
    self.rarityBack:SetTall(self.popoutTall*0.28)

    self.buttons = TDLib("XeninUI.Panel", self.popoutPanel)
    self.buttons:Stick(BOTTOM)
    self.buttons:DockMargin(margin, smallMargin, margin, margin)
    self.buttons:SetTall(math.Round(Scale(56)))

    self.containsPanel = TDLib("XeninUI.Panel", self.popoutPanel)
    self.containsPanel:Stick(FILL)
    self.containsPanel:DockMargin(margin, smallMargin, margin, 0)
    self.containsPanel:DockPadding(0, Scale(30), 0, 0)

    self.containsPanel.Paint = function(self2, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1))
        draw.RoundedBoxEx(4, 0, 0, w, Scale(30), BRICKS_SERVER.Func.GetTheme(3, 125), true, true, false, false)
        draw.SimpleText("This Case Can Contain", self:GetScaledFont(18), w/2, Scale(15), BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    self.itemsScroll = TDLib("bricks_server_scrollpanel_bar", self.containsPanel)
    self.itemsScroll:Stick(FILL)
    self.itemsScroll:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
    self.gridWide = self.popoutWide - margin * 2 - Scale(10) * 2 - self.itemsScroll:GetVBar():GetWide()

    self.itemsGrid = TDLib("DPanel", self.itemsScroll)
    self.itemsGrid:Stick(TOP)
    self.itemsGrid.Paint = function() end
    self.itemsGrid.PerformLayout = function(s, w, h)
        self:LayoutCaseItems(s)
    end
end

function PANEL:FillPanel(caseKey, buttonFunc, inventoryView, onlyCloseButton, instantOpen, useKeyID)
    self.itemsGrid:Clear()

    local caseTable = BRICKS_SERVER.CONFIG.UNBOXING.Cases[caseKey]
    if not caseTable then return end

    self.buttonFunc = buttonFunc
    self.inventoryView = inventoryView
    self.useKeyID = useKeyID

    self.closeButton = TDLib("DButton", self.buttons)
    self.closeButton:Dock(onlyCloseButton and FILL or LEFT)
    self.closeButton:DockMargin(0, 0, 0, 0)
    self.closeButton:SetWide(self.popoutWide*0.2)
    self.closeButton:SetText("")
    local changeAlpha = 0
    self.closeButton.Paint = function(self2, w, h)
        changeAlpha = FadeAlpha(changeAlpha, not self2:IsDown() and self2:IsHovered())

        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(5))

        surface.SetAlphaMultiplier(changeAlpha/255)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(4))
        surface.SetAlphaMultiplier(1)

        BRICKS_SERVER.Func.DrawClickCircle(self2, w, h, BRICKS_SERVER.Func.GetTheme(4), 8)

        draw.SimpleText(BRICKS_SERVER.Func.L("close"), self:GetScaledFont(20), w/2, h/2, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.closeButton.DoClick = self.popoutPanel.ClosePopout

    if table.Count(caseTable.Keys or {}) > 0 then
        self.buttons:SetTall(math.Round(Scale(96)))

        local keyInfo = TDLib("DPanel", self.buttons)
        keyInfo:Stick(RIGHT)
        keyInfo:DockPadding(0, Scale(20), 0, 0)
        keyInfo:SetWide(self.popoutWide*0.2)
        keyInfo.Paint = function(self2, w, h)
            draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1))
            draw.RoundedBoxEx(4, 0, 0, w, Scale(20), BRICKS_SERVER.Func.GetTheme(3, 125), true, true, false, false)
            draw.SimpleText("This case can be opened with:", self:GetScaledFont(10), w/2, Scale(10), BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        local scroll = TDLib("XeninUI.ScrollPanel", keyInfo)
        scroll:Stick(FILL)

        for k, _ in pairs(caseTable.Keys or {}) do
            local keyTable = BRICKS_SERVER.CONFIG.UNBOXING.Keys[k]
            if not keyTable then continue end

            local rarityInfo = BRICKS_SERVER.Func.GetRarityInfo(keyTable.Rarity or "")
            local item = TDLib("XeninUI.Panel", scroll)
            item:Stick(TOP)
            item:SetTall(Scale(24))
            item.Paint = function(s, w, h)
                draw.RoundedBox(2, 0, 0, 4, h, BRICKS_SERVER.Func.GetRarityColor(rarityInfo))
                draw.SimpleText(keyTable.Name, self:GetScaledFont(14), Scale(10), h/2, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
        end
    end

    if not onlyCloseButton then
        local buttonText = not self.inventoryView and BRICKS_SERVER.Func.L("unboxingAddToCart") or BRICKS_SERVER.Func.L("unboxingUnlock")
        local buttonFont = self:GetScaledFont(20)
        surface.SetFont(buttonFont)
        local textX, _ = surface.GetTextSize(buttonText)
        local iconSize = Scale(16)
        local totalContentW = iconSize + Scale(5) + textX

        local midButton = TDLib("DButton", self.buttons)
        midButton:Dock(FILL)
        midButton:DockMargin(Scale(10), 0, Scale(10), 0)
        midButton:SetText("")
        local alpha = 0
        local bottomButtonMat = self.inventoryView and Material("bricks_server/unboxing_unlock_16.png") or Material("bricks_server/unboxing_cart_16.png")
        midButton.Paint = function(self2, w, h)
            alpha = FadeAlpha(alpha, not self2:IsDown() and self2:IsHovered())

            draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1))

            surface.SetAlphaMultiplier(alpha/255)
            draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(3))
            surface.SetAlphaMultiplier(1)

            BRICKS_SERVER.Func.DrawClickCircle(self2, w, h, BRICKS_SERVER.Func.GetTheme(1), 4)

            surface.SetDrawColor(BRICKS_SERVER.Func.GetTheme(6))
            surface.SetMaterial(bottomButtonMat)
            surface.DrawTexturedRect((w/2)-(totalContentW/2), (h/2)-(iconSize/2), iconSize, iconSize)

            draw.SimpleText(buttonText, buttonFont, (w/2)-(totalContentW/2) + iconSize + Scale(5), h/2-1, BRICKS_SERVER.Func.GetTheme(6), 0, TEXT_ALIGN_CENTER)
        end
        midButton.DoClick = function()
            if not self.inventoryView then
                self.buttonFunc()
            else
                local canOpen, message = LocalPlayer():UnboxingCanOpenCase(caseKey)
                if not canOpen then
                    BRICKS_SERVER.Func.CreateTopNotification(message, 3, BRICKS_SERVER.DEVCONFIG.BaseThemes.Red)
                    return
                end
                self:UnlockCase(caseKey)
            end
        end
    end

    local rarityInfo = BRICKS_SERVER.Func.GetRarityInfo(caseTable.Rarity)
    self.rarityBack:SetRarityName(caseTable.Rarity or "")

    self.casePanel = TDLib("XeninUI.Panel", self.rarityBack)
    self.casePanel:Stick(FILL)
    self.casePanel:DockMargin(Scale(8), Scale(8), Scale(8), Scale(8))
    self.casePanel.col = Color(40, 40, 40, 240)
    self.casePanel.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, s.col)
    end

    self.caseModel = TDLib("bricks_server_unboxing_itemdisplay", self.casePanel)
    self.caseModel:DockMargin(self.casePanel:GetTall(), 0, 0, 0)
    self.caseModel:Stick(LEFT)
    self.caseModel:SetWide(self.casePanel:GetTall())
    self.caseModel:SetItemData("CASE", caseTable)
    self.caseModel:SetIconSizeAdjust(0.8)

    self.caseInfo = TDLib("DPanel", self.casePanel)
    self.caseInfo:Stick(FILL)
    self.caseInfo:DockMargin(0, 0, 0, 0)
    local nameCol = Color(225,225,225,255)
    local nameFont = self:GetScaledFont(30)
    local rarityFont = self:GetScaledFont(20)

    surface.SetFont(nameFont)
    local nameX, nameY = surface.GetTextSize(caseTable.Name)
    surface.SetFont(rarityFont)
    local rarityX, rarityY = surface.GetTextSize(caseTable.Rarity)
    local boxW = math.max(nameX, rarityX)
    local boxCol = Color(40, 40, 40, 200)

    local crystalCase = BRS_CRYSTALS and BRS_CRYSTALS.Cases[caseKey] or false
    local crystalNote, noteFont, noteX, noteY, gemSize, gemW = nil, nil, 0, 0, 0, 0
    if crystalCase then
        crystalNote = BRS_CRYSTALS.MinRarity .. " or better guns have a " .. math.Round(BRS_CRYSTALS.Chance * 100) .. "% chance to hold a Crystal"
        noteFont = self:GetScaledFont(14)
        surface.SetFont(noteFont)
        noteX, noteY = surface.GetTextSize(crystalNote)
        gemSize = noteY
        gemW = BRS_CRYSTALS.MarkWidth(gemSize)
        boxW = math.max(boxW, noteX + gemW + Scale(6))
    end

    local boxH = nameY + rarityY + Scale(10) + (crystalCase and (noteY + Scale(6)) or 0)
    local groupW = boxW + Scale(30)

    self.casePanel.PerformLayout = function(s, w, h)
        if not IsValid(self.caseModel) then return end

        local left = math.max(Scale(10), math.floor((w - h - groupW) / 2))
        if s.lastLeft == left and self.caseModel:GetWide() == h then return end
        s.lastLeft = left

        self.caseModel:DockMargin(left, 0, 0, 0)
        self.caseModel:SetWide(h)
    end

    self.caseInfo.Paint = function(s, w, h)
        local top = math.floor((h - boxH) / 2)
        draw.RoundedBox(4, Scale(10), top, boxW + Scale(20), boxH, boxCol)
        draw.SimpleText(caseTable.Name, nameFont, Scale(20), top + Scale(4), nameCol, 0, 0)
        draw.SimpleText(caseTable.Rarity, rarityFont, Scale(20), top + Scale(4) + nameY, BRICKS_SERVER.Func.GetRarityColor(rarityInfo), 0, 0)
        if crystalCase then
            local ly = top + Scale(4) + nameY + rarityY + Scale(4)
            BRS_CRYSTALS.DrawMark(Scale(20), ly, gemSize)
            draw.SimpleText(crystalNote, noteFont, Scale(20) + gemW + Scale(6), ly, BRS_CRYSTALS.Accent, 0, 0)
        end
    end

    self:FillCaseItems(caseKey)

    if instantOpen then
        self:UnlockCase(caseKey)
    end
end

function PANEL:GridMetrics()
    local avail = self.gridWide or 0
    local spacing = math.Round(BRICKS_SERVER.Func.ScreenScale(12))
    local base = BRICKS_SERVER.Func.ScreenScale(170)
    local cols = math.max(1, math.floor((avail + spacing) / (base + spacing)))
    local slot = math.floor((avail - (cols - 1) * spacing) / cols)

    return cols, slot, spacing
end

function PANEL:LayoutCaseItems(grid)
    local cols, slot, spacing = self:GridMetrics()
    if slot <= 0 then return end

    local slotTall = math.floor(slot * 1.2)
    local children = grid:GetChildren()
    for i, child in ipairs(children) do
        local col = (i - 1) % cols
        local row = math.floor((i - 1) / cols)
        if child:GetWide() ~= slot or child:GetTall() ~= slotTall then
            child:SetSize(slot, slotTall)
        end
        child:SetPos(col * (slot + spacing), row * (slotTall + spacing))
    end

    local rows = math.ceil(#children / cols)
    local tall = rows > 0 and (rows * slotTall + (rows - 1) * spacing) or 0
    if grid:GetTall() ~= tall then
        grid:SetTall(tall)
    end
end

function PANEL:FillCaseItems(caseKey)
    if not IsValid(self.itemsGrid) then return end
    self.itemsGrid:Clear()

    local caseTable = BRICKS_SERVER.CONFIG.UNBOXING.Cases[caseKey]
    if not caseTable then return end

    local caseItems = caseTable.Items
    if not caseItems then return end

    local items = {}
    local hiddenItem = false

    for k, v in pairs(caseItems) do
        if v[2] then
            hiddenItem = true
            continue
        end

        local configItemTable, actualKey
        if string.StartWith(k, "ITEM_") then
            actualKey = tonumber(string.Replace(k, "ITEM_", ""))
            configItemTable = BRICKS_SERVER.CONFIG.UNBOXING.Items[actualKey]
        elseif string.StartWith(k, "CASE_") then
            actualKey = tonumber(string.Replace(k, "CASE_", ""))
            configItemTable = BRICKS_SERVER.CONFIG.UNBOXING.Cases[actualKey]
        elseif string.StartWith(k, "KEY_") then
            actualKey = tonumber(string.Replace(k, "KEY_", ""))
            configItemTable = BRICKS_SERVER.CONFIG.UNBOXING.Keys[actualKey]
        end

        if configItemTable then
            items[k] = table.Copy(configItemTable)
        end
    end

    local sortedItems = {}
    for k, v in pairs(items) do
        local _, rarityKey = BRICKS_SERVER.Func.GetRarityInfo(v.Rarity or "")
        table.insert(sortedItems, {rarityKey, k})
    end

    table.SortByMember(sortedItems, 1, false)

    local _, slotSize = self:GridMetrics()

    local currentIndex = 1
    local loadDelay = 0.01
    local itemsPerBatch = 3

    local function LoadNextItem()
        if not IsValid(self) or not IsValid(self.itemsGrid) then
            if self.loadTimerName and timer.Exists(self.loadTimerName) then
                timer.Remove(self.loadTimerName)
            end
            return
        end

        for i = 1, itemsPerBatch do
            if currentIndex > #sortedItems then return end

            local entry = sortedItems[currentIndex]
            local _, itemKey = unpack(entry)

            local slotBack = self.itemsGrid:Add("bricks_server_unboxingmenu_itemslot_x")
            slotBack:SetSize(slotSize, math.floor(slotSize * 1.2))
            slotBack:FillPanel(itemKey, 1)

            currentIndex = currentIndex + 1
        end

        self.itemsGrid:InvalidateLayout()

        if currentIndex <= #sortedItems then
            timer.Create(self.loadTimerName, loadDelay, 1, LoadNextItem)
        end
    end

    LoadNextItem()
end

function PANEL:UnlockCase(caseKey)
    local caseTable = BRICKS_SERVER.CONFIG.UNBOXING.Cases[caseKey]
    if not caseTable then return end

    local caseItems = caseTable.Items
    if not caseItems then return print("NO CASE ITEMS") end

    local spacing = Scale(5)
    self.rollSlotSize = self.casePanel:GetTall() * 0.8

    self.caseModel:AlphaTo(0, 0.2, 0, function()
        self.caseModel:Remove()
    end)
    self.caseInfo:AlphaTo(0, 0.2, 0, function()
        self.caseInfo:Remove()
    end)

    self.popoutPanel:SizeTo(-1, self.rarityBack:GetTall() + Scale(55), 0.2, 0, -1, function()
        self.containsPanel:Remove()
        self.buttons:Remove()
        self.casePanel:Clear()

        local items, totalChance = {}, 0
        for k, v in pairs(caseItems) do
            local configItemTable, actualKey

            if string.StartWith(k, "ITEM_") then
                actualKey = tonumber(string.Replace(k, "ITEM_", ""))
                configItemTable = BRICKS_SERVER.CONFIG.UNBOXING.Items[actualKey]
            elseif string.StartWith(k, "CASE_") then
                actualKey = tonumber(string.Replace(k, "CASE_", ""))
                configItemTable = BRICKS_SERVER.CONFIG.UNBOXING.Cases[actualKey]
            elseif string.StartWith(k, "KEY_") then
                actualKey = tonumber(string.Replace(k, "KEY_", ""))
                configItemTable = BRICKS_SERVER.CONFIG.UNBOXING.Keys[actualKey]
            end

            if not configItemTable then continue end

            items[k] = table.Copy(configItemTable)
            items[k].Chance = v[1]
            items[k].Hidden = v[2]

            totalChance = totalChance + v[1]
        end

        local totalItems = 100

        local function GenerateRandomItem()
            local winningChance, currentChance = math.Rand(0, 100), 0
            local winningItemKey
            for k, v in pairs(items) do
                local actualChance = (v.Chance / totalChance) * 100
                if winningChance > currentChance and winningChance <= currentChance + actualChance then
                    winningItemKey = k
                    break
                end
                currentChance = currentChance + actualChance
            end
            if not winningItemKey then
                local keys = table.GetKeys(items)
                winningItemKey = keys[math.random(#keys)]
            end
            return winningItemKey
        end

        local viewW, viewH = self.casePanel:GetSize()
        local pinX = viewW / 2

        local rollBack = TDLib("DPanel", self.casePanel)
        rollBack:SetSize((totalItems * (self.rollSlotSize + spacing)) - spacing, self.rollSlotSize * 1.2)
        rollBack:SetPos(Scale(25), math.floor((viewH - rollBack:GetTall()) / 2))
        rollBack.Paint = function(self2, w, h) end

        local createdSlots = {}
        local rollStep = self.rollSlotSize + spacing
        local rollFillMargin = 8
        local function FillVisibleRollSlots()
            if not IsValid(rollBack) or not IsValid(self.casePanel) then return end
            local rollX = rollBack:GetPos()
            local viewW = self.casePanel:GetWide()
            local first = math.floor((-rollX) / rollStep) - rollFillMargin
            local last = math.ceil((viewW - rollX) / rollStep) + rollFillMargin
            if first < 1 then first = 1 end
            if last > totalItems then last = totalItems end
            for i = first, last do
                local slot = createdSlots[i]
                if IsValid(slot) and slot.rollKey and not slot.rollFilled then
                    slot:FillPanel(slot.rollKey, 1)
                    slot.rollFilled = true
                end
            end
        end

        local previousSoundX = 0
        local soundCooldown = 0
        rollBack.Think = function()
            local xPos, _ = rollBack:GetPos()
            if xPos < previousSoundX - (self.rollSlotSize + spacing) and CurTime() >= soundCooldown then
                surface.PlaySound("bricks_server/ui_unboxing_scroll.wav")
                previousSoundX = xPos
                soundCooldown = CurTime() + 0.25
            end

            FillVisibleRollSlots()
        end

        local pinBack = TDLib("DPanel", self.casePanel)
        pinBack:SetSize(math.max(2, math.Round(Scale(3))), viewH)
        pinBack:SetPos(math.floor(pinX - pinBack:GetWide() / 2), 0)
        pinBack.Paint = function(self2, w, h)
            BRICKS_SERVER.BSHADOWS.BeginShadow()
            local x, y = self2:LocalToScreen(0, 0)
            surface.SetDrawColor(BRICKS_SERVER.Func.GetRarityColor(BRICKS_SERVER.Func.GetRarityInfo(caseTable.Rarity)))
            surface.DrawRect(x, y, w, h)
            BRICKS_SERVER.BSHADOWS.EndShadow(3, 2, 2, 255, 0, 0, false)
        end

        local finalItemSlotKey = math.random(math.floor(totalItems * 0.7), math.floor(totalItems * 0.8))
        for i = 1, totalItems do
            local randomKey = GenerateRandomItem()

            local slotBack = rollBack:Add("bricks_server_unboxingmenu_itemslot_x")
            slotBack:SetSize(self.rollSlotSize, self.rollSlotSize * 1.2)
            slotBack:Dock(LEFT)
            slotBack:DockMargin(0, 0, spacing, 0)

            if i ~= finalItemSlotKey and randomKey then
                slotBack.rollKey = randomKey
            end

            createdSlots[i] = slotBack
        end

        FillVisibleRollSlots()

        function self.StartOpen(self2, globalKey, crystal)
            local keySlot = createdSlots[finalItemSlotKey]
            if not IsValid(keySlot) then return end

            if crystal then
                keySlot:SetInstanceDataOverride({ Crystal = crystal })
            end
            keySlot:FillPanel(globalKey, 1)

            local keySlotX, keySlotY = keySlot:GetPos()
            local currentX, currentY = rollBack:GetPos()
            local centerOffset = math.random(-(self.rollSlotSize-15)/2, (self.rollSlotSize-15)/2)

            rollBack:MoveTo(
                -keySlotX + pinX - (self.rollSlotSize/2) + centerOffset,
                currentY,
                BRICKS_SERVER.CONFIG.UNBOXING["Case UI Open Time"],
                0,
                0.25,
                function()
                    keySlot:SetAlwaysHovered(true)
                    self.popoutPanel:SizeTo(-1, self.popoutPanel:GetTall() + Scale(55), 0.2, 0, -1, function()
                        local itemData = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(globalKey)
                        local isBooster = itemData.BoosterData ~= nil

                        local buttons = TDLib("XeninUI.Panel", self.popoutPanel)
                        buttons:Stick(FILL)
                        buttons:DockMargin(Scale(25), Scale(10), Scale(25), Scale(25))
                        buttons:SetAlpha(0)
                        buttons:AlphaTo(255, 0.2)

                        buttons.PerformLayout = function(s, w, h)
                            if not s.close then return end

                            local list = { s.close }
                            if s.seeStats then table.insert(list, s.seeStats) end
                            if s.openAgain then table.insert(list, s.openAgain) end

                            local count = #list
                            local buttonSpacing = Scale(10)
                            local buttonWidth = (w - buttonSpacing * (count - 1)) / count

                            for i, b in ipairs(list) do
                                b:SetPos((i - 1) * (buttonWidth + buttonSpacing), 0)
                                b:SetSize(buttonWidth, h)
                            end
                        end

                        buttons.close = TDLib("DButton", buttons)
                        buttons.close:SetText("")
                        local changeAlpha = 0
                        buttons.close.Paint = function(self2, w, h)
                            changeAlpha = FadeAlpha(changeAlpha, not self2:IsDown() and self2:IsHovered())

                            draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(5))
                            surface.SetAlphaMultiplier(changeAlpha/255)
                            draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(4))
                            surface.SetAlphaMultiplier(1)
                            BRICKS_SERVER.Func.DrawClickCircle(self2, w, h, BRICKS_SERVER.Func.GetTheme(4), 8)

                            draw.SimpleText(BRICKS_SERVER.Func.L("close"), self:GetScaledFont(20), w/2, h/2, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                        end
                        buttons.close.DoClick = self.popoutPanel.ClosePopout

                        local hasAnotherCase = (LocalPlayer():GetUnboxingInventory()["CASE_" .. caseKey] or 0) > 0
                        if hasAnotherCase then
                            buttons.openAgain = TDLib("DButton", buttons)
                            buttons.openAgain:SetText("")
                            local alphaOpenAgain = 0
                            buttons.openAgain.Paint = function(self2, w, h)
                                alphaOpenAgain = FadeAlpha(alphaOpenAgain, not self2:IsDown() and self2:IsHovered())

                                draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1))
                                surface.SetAlphaMultiplier(alphaOpenAgain/255)
                                draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(3))
                                surface.SetAlphaMultiplier(1)
                                BRICKS_SERVER.Func.DrawClickCircle(self2, w, h, BRICKS_SERVER.Func.GetTheme(1), 4)
                                draw.SimpleText("Open Again", self:GetScaledFont(20), w/2, h/2, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                            end
                            buttons.openAgain.DoClick = function(self2)
                                local newParent = self:GetParent()
                                local pw, ph = self.panelWide, self.panelTall
                                self:Remove()

                                local newPopup = TDLib("bricks_server_unboxingmenu_caseview_popup_x", newParent)
                                newPopup:SetPos(0, 0)
                                newPopup:SetSize(pw, ph)
                                newPopup:CreatePopout()
                                newPopup:FillPanel(caseKey, false, true, false, true)
                                if IsValid(newParent) then newParent.popoutPanel = newPopup end
                            end
                        end

                        if isBooster then
                            buttons.seeStats = TDLib("DButton", buttons)
                            buttons.seeStats:SetText("")
                            local alphaStats = 0
                            buttons.seeStats.Paint = function(self2, w, h)
                                alphaStats = FadeAlpha(alphaStats, not self2:IsDown() and self2:IsHovered())

                                draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1))
                                surface.SetAlphaMultiplier(alphaStats/255)
                                draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(3))
                                surface.SetAlphaMultiplier(1)
                                BRICKS_SERVER.Func.DrawClickCircle(self2, w, h, BRICKS_SERVER.Func.GetTheme(1), 4)
                                draw.SimpleText("View Stats", self:GetScaledFont(20), w/2, h/2, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                            end
                            buttons.seeStats.DoClick = function(self2)
                                local newParent = self:GetParent()
                                local pw, ph = self.panelWide, self.panelTall
                                self.popoutPanel:ClosePopout()

                                local statsPopup = vgui.Create("bricks_server_unboxingmenu_boosterview_popup_x", newParent)
                                statsPopup:SetPos(0, 0)
                                statsPopup:SetSize(pw, ph)
                                if crystal and not ((BRS_UNBOXING_INVENTORYDATA or {})[globalKey] or {}).Crystal then
                                    statsPopup.instanceDataOverride = { Crystal = crystal }
                                end
                                statsPopup:FillPanel(itemData, false, true, globalKey)
                                statsPopup:CreatePopout()
                                if IsValid(newParent) then newParent.popoutPanel = statsPopup end
                            end
                        end
                    end)
                end
            )

            surface.PlaySound("bricks_server/ui_unboxing_open.wav")
        end

        rollBack:SetAlpha(0)
        rollBack:AlphaTo(255, 0.2, 0, function()
            if self.useKeyID then
                net.Start("BRS.Net.UnboxCaseWithKey")
                    net.WriteUInt(caseKey, 32)
                    net.WriteUInt(self.useKeyID, 32)
                net.SendToServer()
            else
                net.Start("BRS.Net.UnboxCase")
                    net.WriteUInt(caseKey, 32)
                net.SendToServer()
            end
        end)

        hook.Add("BRS.Hooks.UnboxingOpenCase", self, function(self, globalKey, crystal)
            self:StartOpen(globalKey, crystal)
        end)
    end)
end

function PANEL:Paint(w, h)
end

function PANEL:OnRemove()
    if self.loadTimerName and timer.Exists(self.loadTimerName) then
        timer.Remove(self.loadTimerName)
    end
end

vgui.Register("bricks_server_unboxingmenu_caseview_popup_x", PANEL, "DPanel")
