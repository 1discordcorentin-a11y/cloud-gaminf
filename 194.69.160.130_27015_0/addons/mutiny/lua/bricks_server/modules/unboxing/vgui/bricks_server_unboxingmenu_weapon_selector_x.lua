-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/vgui/bricks_server_unboxingmenu_weapon_selector_x.lua
local LocalPlayer = LocalPlayer

local PANEL = {}

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

function PANEL:Init()
end

function PANEL:CreatePopout(marketKey, marketConfig)
    self.marketKey = marketKey
    self.marketConfig = marketConfig

    self.panelWide, self.panelTall = self:GetWide(), self:GetTall()
    self.popoutWide, self.popoutTall = self.panelWide * 0.6, self.panelTall * 0.8

    self.popoutPanel = BRICKS_SERVER.Func.CreatePopoutPanel(self, self.panelWide, self.panelTall, self.popoutWide, self.popoutTall)
    self.popoutPanel.Paint = function(self2, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
    end
    self.popoutPanel.OnRemove = function()
        self:Remove()
    end

    self.mainPanel = TDLib("XeninUI.Panel", self.popoutPanel)
    self.mainPanel:Stick(FILL)
    self.mainPanel:DockPadding(Scale(25), Scale(25), Scale(25), Scale(25))

    local header = TDLib("DPanel", self.mainPanel)
    header:Dock(TOP)
    header:SetTall(Scale(80))
    header:DockMargin(0, 0, 0, Scale(10))
    header.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1))

        local marketName = marketConfig.Name
        if string.match(marketKey, "^BC_%d+S") then
            marketName = "StatTrak™ " .. marketName
        end

        draw.SimpleText("SELECT YOUR WEAPON TO COMPARE", "BRS_X_Unboxing_18", w/2, h/2 - Scale(15), BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("Against: " .. marketName, "BRS_X_Unboxing_16", w/2, h/2 + Scale(10), Color(255, 215, 0), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local contentArea = TDLib("DPanel", self.mainPanel)
    contentArea:Dock(FILL)
    contentArea:DockMargin(0, 0, 0, Scale(10))
    contentArea.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1))
    end

    local scrollPanel = TDLib("XeninUI.ScrollPanel", contentArea)
    scrollPanel:Dock(FILL)
    scrollPanel:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))

    local grid = TDLib("DIconLayout", scrollPanel)
    grid:Dock(TOP)
    grid:SetSpaceY(Scale(10))
    grid:SetSpaceX(Scale(10))

    local weaponClass = marketConfig.wep

    if not weaponClass then
        local noItems = scrollPanel:Add("DPanel")
        noItems:Dock(FILL)
        noItems.Paint = function(s, w, h)
            draw.SimpleText("Error: Could not identify weapon type", "BRS_X_Unboxing_18", w/2, h/2, BRICKS_SERVER.Func.GetTheme(6, 75), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        local closeButton = vgui.Create("DButton", self.mainPanel)
        closeButton:Dock(BOTTOM)
        closeButton:SetTall(Scale(40))
        closeButton:SetText("")
        closeButton:DockMargin(0, 0, 0, 0)
        local changeAlpha = 0
        closeButton.Paint = function(self2, w, h)
            if not self2:IsDown() and self2:IsHovered() then
                changeAlpha = math.Clamp(changeAlpha+10, 0, 255)
            else
                changeAlpha = math.Clamp(changeAlpha-10, 0, 255)
            end

            draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(5))
            surface.SetAlphaMultiplier(changeAlpha/255)
            draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(4))
            surface.SetAlphaMultiplier(1)

            BRICKS_SERVER.Func.DrawClickCircle(self2, w, h, BRICKS_SERVER.Func.GetTheme(4), 8)
            draw.SimpleText("Cancel", "BRS_X_Unboxing_18", w/2, h/2, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        closeButton.DoClick = self.popoutPanel.ClosePopout
        return
    end

    local inventory = LocalPlayer():GetUnboxingInventory()
    local weapons = {}

    for globalKey, amount in pairs(inventory) do
        if string.StartWith(globalKey, "BC_") and globalKey ~= marketKey then
            local config = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(globalKey)

            if config and config.wep == weaponClass then
                local rarityInfo, rarityKey = BRICKS_SERVER.Func.GetRarityInfo(config.Rarity or "")
                table.insert(weapons, {
                    key = globalKey,
                    config = config,
                    rarityOrder = rarityKey or 0
                })
            end
        end
    end

    table.SortByMember(weapons, "rarityOrder", false)

    local slotSize = Scale(150)
    for _, weapon in ipairs(weapons) do
        local slot = grid:Add("bricks_server_unboxingmenu_itemslot_x")
        slot:SetSize(slotSize, slotSize * 1.45)
        slot:FillPanel(weapon.key, 1, function()
            self.popoutPanel:ClosePopout()
            self:OpenComparison(weapon.key)
        end)

        if LocalPlayer():IsBoosterCardActive(weapon.key) then
            slot:AddIndicator("equipped", Color(0, 255, 0))
        end
    end

    if table.Count(weapons) == 0 then
        local noItems = scrollPanel:Add("DPanel")
        noItems:Dock(FILL)
        noItems.Paint = function(s, w, h)
            draw.SimpleText("You don't own any other " .. weaponClass .. " variants", "BRS_X_Unboxing_18", w/2, h/2 - 10, BRICKS_SERVER.Func.GetTheme(6, 75), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText("to compare against", "BRS_X_Unboxing_14", w/2, h/2 + 15, BRICKS_SERVER.Func.GetTheme(6, 50), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    local closeButton = vgui.Create("DButton", self.mainPanel)
    closeButton:Dock(BOTTOM)
    closeButton:SetTall(Scale(40))
    closeButton:SetText("")
    closeButton:DockMargin(0, 0, 0, 0)
    local changeAlpha = 0
    closeButton.Paint = function(self2, w, h)
        if not self2:IsDown() and self2:IsHovered() then
            changeAlpha = math.Clamp(changeAlpha+10, 0, 255)
        else
            changeAlpha = math.Clamp(changeAlpha-10, 0, 255)
        end

        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(5))
        surface.SetAlphaMultiplier(changeAlpha/255)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(4))
        surface.SetAlphaMultiplier(1)

        BRICKS_SERVER.Func.DrawClickCircle(self2, w, h, BRICKS_SERVER.Func.GetTheme(4), 8)
        draw.SimpleText("Cancel", "BRS_X_Unboxing_18", w/2, h/2, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    closeButton.DoClick = self.popoutPanel.ClosePopout
end

function PANEL:OpenComparison(compareKey)
    local parent = self:GetParent()
    local comparePanel = vgui.Create("bricks_server_unboxingmenu_weapon_compare_x", parent)
    comparePanel:SetPos(0, 0)
    comparePanel:SetSize(parent:GetWide(), parent:GetTall())
    comparePanel:CreatePopout()
    comparePanel:SetWeapons(self.marketKey, compareKey, self.marketConfig, BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(compareKey))
end

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_unboxingmenu_weapon_selector_x", PANEL, "DPanel")
