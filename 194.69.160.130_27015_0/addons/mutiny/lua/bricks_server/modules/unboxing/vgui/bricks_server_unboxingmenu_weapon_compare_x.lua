-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/vgui/bricks_server_unboxingmenu_weapon_compare_x.lua
local PANEL = {}

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

function PANEL:Init()
end

function PANEL:CreatePopout()
    self.panelWide, self.panelTall = self:GetWide(), self:GetTall()
    self.popoutWide, self.popoutTall = self.panelWide * 0.85, self.panelTall * 0.95

    self.popoutPanel = BRICKS_SERVER.Func.CreatePopoutPanel(self, self.panelWide, self.panelTall, self.popoutWide, self.popoutTall)
    self.popoutPanel.Paint = function(self2, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
    end
    self.popoutPanel.OnRemove = function()
        self:Remove()
    end

    self.mainPanel = TDLib("XeninUI.Panel", self.popoutPanel)
    self.mainPanel:Stick(FILL)

    local singleWidth = self.popoutWide * 0.4
    local panelHeight = self.popoutTall - Scale(90)
    local panelCol = Color(49, 49, 49, 240)
    local backCol = Color(90, 90, 90)
    local statsTbl = {
        damage = {"DAMAGE", Color(255, 0, 0)},
        rpm = {"RPM", Color(6, 204, 46)},
        accuracy = {"ACCURACY", Color(255, 0, 208)},
        mag = {"MAG SIZE", Color(0, 255, 251)},
        recoil = {"RECOIL", Color(255, 165, 0)}
    }
    local statsOrder = {"damage", "rpm", "mag", "accuracy", "recoil"}

    self.leftContainer = vgui.Create("DPanel", self.mainPanel)
    self.leftContainer:SetPos(Scale(25), Scale(25))
    self.leftContainer:SetSize(singleWidth, panelHeight)
    self.leftContainer.Paint = function() end

    self.leftRarityBack = TDLib("bricks_server_raritybox", self.leftContainer)
    self.leftRarityBack:SetCornerRadius(4)

    self.leftPanelInfo = TDLib("XeninUI.Panel", self.leftContainer)
    self.leftPanelInfo.Paint = function(s, w, h)
        draw.RoundedBox(4, Scale(10), Scale(10), w - Scale(20), h - Scale(20), panelCol)
    end

    self.leftItemDisplay = TDLib("bricks_server_unboxing_itemdisplay_x", self.leftPanelInfo)
    self.leftItemDisplay:SetPos(Scale(-10), Scale(20))
    self.leftItemDisplay:SetSize(singleWidth, panelHeight / 2)
    self.leftItemDisplay:SetIconSizeAdjust(4)
    self.leftItemDisplay:SetAmbientLight(color_black)

    self.leftTopInfo = TDLib("DPanel", self.leftPanelInfo)
    self.leftTopInfo:SetPos(Scale(20), Scale(20))
    self.leftTopInfo:SetSize(singleWidth - Scale(40), Scale(90))
    self.leftTopInfo.Paint = function(s, w, h)
        if self.leftName then
            local nameColor = self.leftIsStat and Color(255, 215, 0) or color_white
            draw.SimpleText(self.leftName, "BRS_X_Unboxing_20", w / 2, h / 4, nameColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        if self.leftRarity and self.leftRarityInfo then
            draw.SimpleText(self.leftRarity, "BRS_X_Unboxing_18", w / 2, h / 2, BRICKS_SERVER.Func.GetRarityColor(self.leftRarityInfo), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        draw.SimpleText("YOUR WEAPON", "BRS_X_Unboxing_16", w / 2, h / 1.3, Color(100, 200, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    self.leftStats = TDLib("DPanel", self.leftPanelInfo)
    self.leftStats:SetPos(Scale(20), panelHeight - Scale(220))
    self.leftStats:SetSize(singleWidth - Scale(40), Scale(200))
    self.leftStats.DrawingStats = true
    self.leftStats.font = "BRS_X_Unboxing_14"

    self.leftStats.Paint = function(s, w, h)
        draw.RoundedBox(4, Scale(4), Scale(4), w - Scale(8), h - Scale(8), ColorAlpha(color_black, 80))

        if not s.DrawingStats then return end
        if not self.leftConfig or not self.leftConfig.BoosterData then return end

        local y = Scale(34)
        for _, key in ipairs(statsOrder) do
            local data = statsTbl[key]
            if not self.leftConfig.BoosterData.Boosts[key] then continue end

            local boosts = self.leftConfig.BoosterData.Boosts[key]
            local name, col = data[1], data[2]

            local yuzde = ((boosts - BoosterCards.RarityBoostLimits["Common"][key].min) * 100) / (BoosterCards.RarityBoostLimits["Mythical"][key].max - BoosterCards.RarityBoostLimits["Common"][key].min)
            if yuzde > 100 then yuzde = 100 end
            local boyama = (100 * 1.08) / yuzde

            local icon = key == "recoil" and "-" or "+"
            if boosts < 1 then
                icon = key == "recoil" and "+" or "-"
            end

            draw.SimpleText(name .. ": " .. icon .. math.floor((boosts - 1) / 1 * 100) .. "%", s.font, w / 2, y - Scale(12), BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.RoundedBox(4, Scale(10), y, w - Scale(20), Scale(12), backCol)
            draw.RoundedBox(4, Scale(10), y, w / boyama, Scale(12), col)

            y = y + Scale(36)
        end
    end

    self.leftStatTrakPanel = TDLib("DPanel", self.leftPanelInfo)
    self.leftStatTrakPanel:SetPos(Scale(20), panelHeight - Scale(275))
    self.leftStatTrakPanel:SetSize(singleWidth - Scale(40), Scale(45))
    self.leftStatTrakPanel.Paint = function(s, w, h)
        if self.leftIsStat and playerStatTrakData and self.leftKey and playerStatTrakData[self.leftKey] then
            local kills = playerStatTrakData[self.leftKey]
            draw.SimpleText("StatTrak™ Kills", "BRS_X_Unboxing_18", w / 2, Scale(10), Color(255, 215, 0), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(kills, "BRS_X_Unboxing_24", w / 2, Scale(30), Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    self.rightContainer = vgui.Create("DPanel", self.mainPanel)
    self.rightContainer:SetPos(self.popoutWide - singleWidth - Scale(25), Scale(25))
    self.rightContainer:SetSize(singleWidth, panelHeight)
    self.rightContainer.Paint = function() end

    self.rightRarityBack = TDLib("bricks_server_raritybox", self.rightContainer)
    self.rightRarityBack:SetCornerRadius(4)

    self.rightPanelInfo = TDLib("XeninUI.Panel", self.rightContainer)
    self.rightPanelInfo.Paint = function(s, w, h)
        draw.RoundedBox(4, Scale(10), Scale(10), w - Scale(20), h - Scale(20), panelCol)
    end

    self.rightItemDisplay = TDLib("bricks_server_unboxing_itemdisplay_x", self.rightPanelInfo)
    self.rightItemDisplay:SetPos(Scale(-10), Scale(20))
    self.rightItemDisplay:SetSize(singleWidth, panelHeight / 2)
    self.rightItemDisplay:SetIconSizeAdjust(4)
    self.rightItemDisplay:SetAmbientLight(color_black)

    self.rightTopInfo = TDLib("DPanel", self.rightPanelInfo)
    self.rightTopInfo:SetPos(Scale(20), Scale(20))
    self.rightTopInfo:SetSize(singleWidth - Scale(40), Scale(90))
    self.rightTopInfo.Paint = function(s, w, h)
        if self.rightName then
            local nameColor = self.rightIsStat and Color(255, 215, 0) or color_white
            draw.SimpleText(self.rightName, "BRS_X_Unboxing_20", w / 2, h / 4, nameColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        if self.rightRarity and self.rightRarityInfo then
            draw.SimpleText(self.rightRarity, "BRS_X_Unboxing_18", w / 2, h / 2, BRICKS_SERVER.Func.GetRarityColor(self.rightRarityInfo), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        draw.SimpleText("MARKETPLACE", "BRS_X_Unboxing_16", w / 2, h / 1.3, Color(255, 215, 0), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    self.rightStats = TDLib("DPanel", self.rightPanelInfo)
    self.rightStats:SetPos(Scale(20), panelHeight - Scale(220))
    self.rightStats:SetSize(singleWidth - Scale(40), Scale(200))
    self.rightStats.DrawingStats = true
    self.rightStats.font = "BRS_X_Unboxing_14"

    self.rightStats.Paint = function(s, w, h)
        draw.RoundedBox(4, Scale(4), Scale(4), w - Scale(8), h - Scale(8), ColorAlpha(color_black, 80))

        if not s.DrawingStats then return end
        if not self.rightConfig or not self.rightConfig.BoosterData then return end

        local y = Scale(34)
        for _, key in ipairs(statsOrder) do
            local data = statsTbl[key]
            if not self.rightConfig.BoosterData.Boosts[key] then continue end

            local boosts = self.rightConfig.BoosterData.Boosts[key]
            local name, col = data[1], data[2]

            local yuzde = ((boosts - BoosterCards.RarityBoostLimits["Common"][key].min) * 100) / (BoosterCards.RarityBoostLimits["Mythical"][key].max - BoosterCards.RarityBoostLimits["Common"][key].min)
            if yuzde > 100 then yuzde = 100 end
            local boyama = (100 * 1.08) / yuzde

            local icon = key == "recoil" and "-" or "+"
            if boosts < 1 then
                icon = key == "recoil" and "+" or "-"
            end

            draw.SimpleText(name .. ": " .. icon .. math.floor((boosts - 1) / 1 * 100) .. "%", s.font, w / 2 - Scale(30), y - Scale(12), BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.RoundedBox(4, Scale(10), y, w - Scale(70), Scale(12), backCol)
            draw.RoundedBox(4, Scale(10), y, (w - Scale(70)) / boyama, Scale(12), col)

            if self.differences and self.differences[key] then
                local diff = self.differences[key]
                local isBetter
                local diffPercent = math.abs(math.floor(diff * 100))

                if key == "recoil" then
                    isBetter = diff < 0
                else
                    isBetter = diff > 0
                end

                local diffColor = isBetter and Color(0, 255, 0) or Color(255, 0, 0)
                local diffIcon = isBetter and "▲" or "▼"

                draw.SimpleText(diffIcon .. diffPercent .. "%", "BRS_X_Unboxing_14", w - Scale(35), y + Scale(6), diffColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end

            y = y + Scale(36)
        end
    end

    self.rightStatTrakPanel = TDLib("DPanel", self.rightPanelInfo)
    self.rightStatTrakPanel:SetPos(Scale(20), panelHeight - Scale(275))
    self.rightStatTrakPanel:SetSize(singleWidth - Scale(40), Scale(45))
    self.rightStatTrakPanel.Paint = function(s, w, h)
        if self.rightIsStat and playerStatTrakData and self.rightKey and playerStatTrakData[self.rightKey] then
            local kills = playerStatTrakData[self.rightKey]
            draw.SimpleText("StatTrak™ Kills", "BRS_X_Unboxing_18", w / 2, Scale(10), Color(255, 215, 0), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(kills, "BRS_X_Unboxing_24", w / 2, Scale(30), Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    self.closeButton = vgui.Create("DButton", self.mainPanel)
    self.closeButton:SetPos(Scale(25), self.popoutTall - Scale(55))
    self.closeButton:SetSize(self.popoutWide - Scale(50), Scale(40))
    self.closeButton:SetText("")
    local changeAlpha = 0
    self.closeButton.Paint = function(self2, w, h)
        if not self2:IsDown() and self2:IsHovered() then
            changeAlpha = math.Clamp(changeAlpha + 10, 0, 255)
        else
            changeAlpha = math.Clamp(changeAlpha - 10, 0, 255)
        end

        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(5))
        surface.SetAlphaMultiplier(changeAlpha / 255)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(4))
        surface.SetAlphaMultiplier(1)

        BRICKS_SERVER.Func.DrawClickCircle(self2, w, h, BRICKS_SERVER.Func.GetTheme(4), 8)
        draw.SimpleText(BRICKS_SERVER.Func.L("close"), "BRS_X_Unboxing_18", w / 2, h / 2, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.closeButton.DoClick = self.popoutPanel.ClosePopout
end

function PANEL:SetWeapons(marketKey, compareKey, marketConfig, compareConfig)
    self.leftKey = compareKey
    self.rightKey = marketKey
    self.leftConfig = compareConfig
    self.rightConfig = marketConfig

    if compareConfig then
        local name = compareConfig.Name
        self.leftIsStat = string.match(compareKey, "^BC_%d+S")
        if self.leftIsStat then
            name = "StatTrak™ " .. name
        end

        self.leftName = name
        self.leftRarity = compareConfig.Rarity
        self.leftRarityInfo = BRICKS_SERVER.Func.GetRarityInfo(compareConfig.Rarity)

        self.leftRarityBack:SetRarityName(compareConfig.Rarity or "")
        self.leftRarityBack:SetPos(Scale(1), Scale(1))
        self.leftRarityBack:SetSize(self.leftContainer:GetWide() - Scale(2), self.leftContainer:GetTall() - Scale(2))
        self.leftPanelInfo:SetSize(self.leftContainer:GetWide(), self.leftContainer:GetTall())

        self.leftItemDisplay:SetItemData("BC", compareConfig)
    end

    if marketConfig then
        local name = marketConfig.Name
        self.rightIsStat = string.match(marketKey, "^BC_%d+S")
        if self.rightIsStat then
            name = "StatTrak™ " .. name
        end

        self.rightName = name
        self.rightRarity = marketConfig.Rarity
        self.rightRarityInfo = BRICKS_SERVER.Func.GetRarityInfo(marketConfig.Rarity)

        self.rightRarityBack:SetRarityName(marketConfig.Rarity or "")
        self.rightRarityBack:SetPos(Scale(1), Scale(1))
        self.rightRarityBack:SetSize(self.rightContainer:GetWide() - Scale(2), self.rightContainer:GetTall() - Scale(2))
        self.rightPanelInfo:SetSize(self.rightContainer:GetWide(), self.rightContainer:GetTall())

        self.rightItemDisplay:SetItemData("BC", marketConfig)

        if marketConfig and marketConfig.BoosterData and compareConfig and compareConfig.BoosterData then
            local differences = {}
            for stat, marketBoost in pairs(marketConfig.BoosterData.Boosts) do
                local yourBoost = compareConfig.BoosterData.Boosts[stat] or 1

                if stat == "recoil" then
                    differences[stat] = yourBoost - marketBoost
                else
                    differences[stat] = marketBoost - yourBoost
                end
            end
            self.differences = differences
        end
    end
end

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_unboxingmenu_weapon_compare_x", PANEL, "DPanel")
