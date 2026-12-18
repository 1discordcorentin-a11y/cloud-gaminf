-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/mining/client/vgui/mutiny_mining_panel_crafting.lua
local PANEL = {}

local T = MUTINY_Mining.Theme
local ACCENT_SELECTED = Color(T.Accent.r, T.Accent.g, T.Accent.b, 40)

local RARITY_COLORS = {
    Common = Color(156, 163, 175),
    Uncommon = Color(34, 197, 94),
    Rare = Color(59, 130, 246),
    ["Very Rare"] = Color(99, 102, 241),
    Epic = Color(59, 130, 246),
    Legendary = Color(245, 158, 11),
}

function PANEL:Init()
    self:DockPadding(16, 16, 16, 16)

    local ply = LocalPlayer()
    local selectedItem = nil
    local selectedKey = nil
    local craftTime = 0
    local isCrafting = false
    local selectAnim = 0

    local topLabel = self:Add("DPanel")
    topLabel:Dock(TOP)
    topLabel:SetTall(36)
    topLabel:DockMargin(0, 0, 0, 8)
    topLabel.Paint = function(pnl, w, h)
        draw.SimpleText("Crafting", "Mutiny.Mining.Header", 0, h / 2, T.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local body = self:Add("DPanel")
    body:Dock(FILL)
    body.Paint = function() end

    local leftList = body:Add("DPanel")
    leftList:Dock(LEFT)
    leftList:SetWide(260)
    leftList:DockMargin(0, 0, 12, 0)
    leftList.Paint = function() end

    local leftScroll = leftList:Add("XeninUI.ScrollPanel")
    leftScroll:Dock(FILL)

    local detailPanel = body:Add("DPanel")
    detailPanel:Dock(FILL)
    detailPanel.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(6, 0, 0, w, h, T.Card)

        if not selectedItem then
            XeninUI:DrawShadowText("Select an item to craft", "Mutiny.Mining.Subtitle", w / 2, h / 2, T.TextMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, 60)
            return
        end

        local anim = math.Clamp(selectAnim, 0, 1)
        local alpha = anim * 255

        XeninUI:DrawShadowText(selectedItem.Name, "Mutiny.Mining.Title", w / 2, 16, ColorAlpha(T.Text, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 1, 80)
        draw.SimpleText(selectedItem.Description, "Mutiny.Mining.Body", w / 2, 48, ColorAlpha(T.TextDim, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)

        local plyLevel = ply:MUTINY_Mining_GetLevel()
        local plyMoney = MUTINY_Mining.GetMoney(ply)
        local canCraft = true
        local failReason = ""

        local mineralHeaderY = h * 0.42
        XeninUI:DrawShadowText("Required Minerals", "Mutiny.Mining.Subtitle", w / 2, mineralHeaderY, ColorAlpha(T.Text, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, 60)

        surface.SetDrawColor(ColorAlpha(T.TextMuted, alpha * 0.3))
        surface.DrawRect(w * 0.15, mineralHeaderY + 14, w * 0.7, 1)

        local rowH = 24
        local listStartY = mineralHeaderY + 24
        local listW = math.min(w * 0.7, 340)
        local listX = (w - listW) / 2
        local idx = 0

        for mineral, amount in SortedPairs(selectedItem.MineralsCost) do
            idx = idx + 1
            local rowY = listStartY + (idx - 1) * rowH
            local hasIt = ply:MUTINY_Mining_HasMineral(mineral, amount)
            local rockData = MUTINY_Mining.Rocks[mineral]
            local mineralCol = rockData and rockData.Color or T.Text
            local displayName = (rockData and rockData.DisplayName) or mineral
            local rarityCol = rockData and RARITY_COLORS[rockData.Rarity] or T.TextMuted

            if not hasIt then
                canCraft = false
                failReason = "You are missing minerals to craft this item!"
            end

            draw.RoundedBox(2, listX, rowY + 4, 4, rowH - 8, ColorAlpha(rarityCol, alpha))

            surface.SetDrawColor(ColorAlpha(mineralCol, alpha))
            surface.SetMaterial(MUTINY_Mining.Materials.Diamond)
            surface.DrawTexturedRect(listX + 10, rowY + 2, rowH - 4, rowH - 4)

            draw.SimpleText(displayName, "Mutiny.Mining.Small", listX + 10 + rowH, rowY + rowH / 2, ColorAlpha(mineralCol, alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

            local amountCol = hasIt and T.TextMuted or T.Red
            draw.SimpleText("x " .. string.Comma(amount), "Mutiny.Mining.Small", listX + listW, rowY + rowH / 2, ColorAlpha(amountCol, alpha), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end

        local infoY = h - 90

        if selectedItem.MoneyCost and selectedItem.MoneyCost > 0 then
            local canAffordMoney = plyMoney >= selectedItem.MoneyCost
            local moneyCol = canAffordMoney and T.Green or T.Red
            if not canAffordMoney then
                canCraft = false
                failReason = "You cannot afford to craft this item!"
            end
            draw.SimpleText(MUTINY_Mining.FormatMoney(selectedItem.MoneyCost), "Mutiny.Mining.Small", 16, infoY, ColorAlpha(moneyCol, alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        if selectedItem.RequiredLevel and selectedItem.RequiredLevel > 0 then
            local meetsLevel = plyLevel >= selectedItem.RequiredLevel
            local levelCol = meetsLevel and T.Accent or T.Red
            if not meetsLevel then
                canCraft = false
                failReason = "Cannot craft because your level is too low!"
            end
            draw.SimpleText("Level " .. selectedItem.RequiredLevel, "Mutiny.Mining.Small", w / 2, infoY, ColorAlpha(levelCol, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        if selectedItem.XPCost and selectedItem.XPCost > 0 then
            local plyXP = ply:MUTINY_Mining_GetXP()
            local hasXP = plyXP >= selectedItem.XPCost
            local xpCol = hasXP and T.Accent or T.Red
            if not hasXP then
                canCraft = false
                failReason = "Cannot craft due to missing XP!"
            end
            draw.SimpleText(string.Comma(selectedItem.XPCost) .. " XP", "Mutiny.Mining.Small", w - 16, infoY, ColorAlpha(xpCol, alpha), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end

        if selectedItem.CustomCheck and not selectedItem.CustomCheck(ply) then
            canCraft = false
            failReason = selectedItem.CustomCheckFailMessage or ""
        end

        if failReason ~= "" then
            draw.SimpleText(failReason, "Mutiny.Mining.Small", w / 2, infoY - 20, ColorAlpha(T.Red, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        pnl._canCraft = canCraft
    end

    detailPanel.Think = function(pnl)
        if selectedItem and selectAnim < 1 then
            selectAnim = math.Approach(selectAnim, 1, FrameTime() * 4)
        end
    end

    local modelIcon = detailPanel:Add("DModelPanel")
    modelIcon:SetPos(0, 0)
    modelIcon:SetSize(140, 140)
    modelIcon:SetVisible(false)
    modelIcon.LayoutEntity = function(mdl, ent)
        ent:SetAngles(Angle(0, ent:GetAngles().y + FrameTime() * 30, 0))
    end

    detailPanel.PerformLayout = function(pnl, w, h)
        modelIcon:SetPos(w / 2 - 70, h * 0.18)
    end

    local craftBtn = detailPanel:Add("DButton")
    craftBtn:Dock(BOTTOM)
    craftBtn:SetTall(40)
    craftBtn:DockMargin(12, 8, 12, 12)
    craftBtn:SetText("")
    craftBtn:SetVisible(false)
    craftBtn.Paint = function(btn, w, h)
        local canCraft = detailPanel._canCraft
        local bgCol
        if isCrafting then
            bgCol = Color(T.Accent.r, T.Accent.g, T.Accent.b, 60)
        elseif canCraft and btn:IsHovered() then
            bgCol = T.AccentLight
        elseif canCraft then
            bgCol = T.Accent
        else
            bgCol = Color(55, 25, 25)
        end
        XeninUI:DrawRoundedBox(6, 0, 0, w, h, bgCol)

        if not canCraft and not isCrafting then
            surface.SetDrawColor(180, 40, 40, 40)
            surface.DrawOutlinedRect(0, 0, w, h, 1)
        end

        if isCrafting then
            local remaining = math.max(0, craftTime - CurTime())
            local frac = 1 - remaining / 10
            XeninUI:DrawRoundedBox(6, 0, 0, w * frac, h, T.Green)
            draw.SimpleText("Crafting " .. selectedItem.Name .. "...", "Mutiny.Mining.Button", w / 2, h / 2, T.Text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            if remaining <= 0 then
                isCrafting = false
                net.Start("MUTINY_Mining_Net_CraftItem")
                    net.WriteString(selectedKey)
                net.SendToServer()

                if IsValid(MUTINY_Mining.MenuFrame) then
                    MUTINY_Mining.MenuFrame:Remove()
                end
            end
        else
            local textCol = canCraft and T.Text or Color(120, 70, 70)
            draw.SimpleText("Craft " .. (selectedItem and selectedItem.Name or ""), "Mutiny.Mining.Button", w / 2, h / 2, textCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
    craftBtn.DoClick = function()
        if isCrafting then return end
        if not detailPanel._canCraft then
            surface.PlaySound("common/wpn_denyselect.wav")
            return
        end
        craftTime = CurTime() + 10
        isCrafting = true
    end

    local firstKey = nil
    local firstCraft = nil

    if not MUTINY_Mining.Crafting then return end

    local function SelectItem(key, craft)
        selectedKey = key
        selectedItem = craft
        isCrafting = false
        craftTime = 0
        selectAnim = 0

        craftBtn:SetVisible(true)
        modelIcon:SetVisible(true)
        modelIcon:SetModel(craft.Model)

        timer.Simple(0, function()
            if not IsValid(modelIcon) then return end
            local mn = modelIcon:GetEntity()
            if IsValid(mn) then
                local mins, maxs = mn:GetRenderBounds()
                modelIcon:SetCamPos(mins:Distance(maxs) * Vector(0.75, 0.75, 0.5))
                modelIcon:SetLookAt((mins + maxs) / 2)
            end
        end)
    end

    for key, craft in SortedPairsByMemberValue(MUTINY_Mining.Crafting, MUTINY_Mining.Config.SortCraftingBy, MUTINY_Mining.Config.SortCraftingDescending) do
        if not firstKey then
            firstKey = key
            firstCraft = craft
        end

        local totalMinerals = 0
        for _, amount in pairs(craft.MineralsCost) do
            totalMinerals = totalMinerals + amount
        end

        local card = leftScroll:Add("DButton")
        card:Dock(TOP)
        card:SetTall(52)
        card:DockMargin(0, 0, 0, 4)
        card:SetText("")
        card._hoverAnim = 0
        card.Think = function(btn)
            local target = (btn:IsHovered() or selectedKey == key) and 1 or 0
            btn._hoverAnim = math.Approach(btn._hoverAnim, target, FrameTime() * 6)
        end
        card.Paint = function(btn, w, h)
            local plyLevel = ply:MUTINY_Mining_GetLevel()
            local meetsLevel = plyLevel >= craft.RequiredLevel

            local bg = T.Card
            if selectedKey == key then
                bg = ACCENT_SELECTED
            elseif btn._hoverAnim > 0 then
                bg = Color(T.Card.r + 15 * btn._hoverAnim, T.Card.g + 15 * btn._hoverAnim, T.Card.b + 15 * btn._hoverAnim, T.Card.a)
            end
            XeninUI:DrawRoundedBox(6, 0, 0, w, h, bg)

            if selectedKey == key then
                XeninUI:DrawRoundedBox(2, 0, 0, 3, h, T.Accent)
            end

            local name = craft.Name
            if #name > 20 then
                name = string.Left(name, 20) .. ".."
            end
            draw.SimpleText(name, "Mutiny.Mining.Body", 12, 10, T.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

            local infoText = "Level " .. craft.RequiredLevel .. "  |  " .. string.Comma(totalMinerals) .. " minerals"
            local infoCol = meetsLevel and T.TextMuted or T.Red
            draw.SimpleText(infoText, "Mutiny.Mining.Small", 12, 30, infoCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

            local dotCol = meetsLevel and T.Green or T.Red
            XeninUI:DrawRoundedBox(3, w - 10, 6, 4, 4, dotCol)
        end
        card.DoClick = function()
            SelectItem(key, craft)
        end
    end

    if firstKey and firstCraft then
        SelectItem(firstKey, firstCraft)
    end
end

function PANEL:Paint(w, h) end

vgui.Register("MutinyMining.Crafting", PANEL, "DPanel")

