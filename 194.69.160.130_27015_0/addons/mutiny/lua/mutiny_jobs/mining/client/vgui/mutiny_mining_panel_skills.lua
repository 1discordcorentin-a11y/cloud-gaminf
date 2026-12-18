-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/mining/client/vgui/mutiny_mining_panel_skills.lua
local PANEL = {}

local T = MUTINY_Mining.Theme

local SKILL_ORDER = {"Capacity", "Extraction", "Experience", "Speed", "Payout"}

local SKILL_COLORS = {
    Capacity = {Color(41, 128, 185), Color(52, 152, 219)},
    Extraction = {Color(230, 126, 34), Color(243, 156, 18)},
    Experience = {Color(142, 68, 173), Color(155, 89, 182)},
    Speed = {Color(22, 160, 133), Color(26, 188, 156)},
    Payout = {Color(241, 196, 15), Color(245, 215, 66)},
}

local function GetMaxLevel(skillLevels)
    local max = 0
    for k, _ in pairs(skillLevels) do
        if k > max then
            max = k
        end
    end
    return max
end

local function BuildTooltip(skill, skillLevels, curVal, maxLevel)
    if skill == "Capacity" then
        local cur = "Your current level allows you to carry " .. string.Comma(skillLevels[curVal]) .. " minerals"
        if curVal == maxLevel then return cur end
        return cur .. "\nUpgrading to the next level will allow you to carry " .. string.Comma(skillLevels[curVal + 1]) .. " minerals"
    elseif skill == "Extraction" then
        local c = skillLevels[curVal]
        local cur = "At your current level you mine between " .. string.Comma(c[1]) .. " - " .. string.Comma(c[2]) .. " minerals per hit."
        if curVal == maxLevel then return cur end
        local n = skillLevels[curVal + 1]
        return cur .. "\nAt the next level you will mine between " .. string.Comma(n[1]) .. " - " .. string.Comma(n[2]) .. " minerals per hit."
    elseif skill == "Experience" then
        local c = skillLevels[curVal]
        local cur = "At your current level you receive between " .. string.Comma(c[1]) .. " - " .. string.Comma(c[2]) .. " experience per hit."
        if curVal == maxLevel then return cur end
        local n = skillLevels[curVal + 1]
        return cur .. "\nAt the next level you will receive between " .. string.Comma(n[1]) .. " - " .. string.Comma(n[2]) .. " experience per hit."
    elseif skill == "Speed" then
        local cur = "At your current level you have a " .. string.Comma(skillLevels[curVal]) .. " seconds delay for the pickaxe."
        if curVal == maxLevel then return cur end
        return cur .. "\nUpgrading to the next level will decrease your delay to " .. string.Comma(skillLevels[curVal + 1]) .. " seconds."
    elseif skill == "Payout" then
        local cur = "You currently receive " .. string.Comma(skillLevels[curVal]) .. "% extra when selling minerals."
        if curVal == maxLevel then return cur end
        return cur .. "\nUpgrading to the next level will increase your bonus to " .. string.Comma(skillLevels[curVal + 1]) .. "% extra when selling minerals."
    end
    return ""
end

function PANEL:Init()
    self:DockPadding(16, 16, 16, 16)

    local ply = LocalPlayer()

    local headerBar = self:Add("DPanel")
    headerBar:Dock(TOP)
    headerBar:SetTall(44)
    headerBar:DockMargin(0, 0, 0, 8)
    headerBar.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(6, 0, 0, w, h, XeninUI.Theme.Navbar)
        XeninUI:DrawShadowText("Manage Skills", "Mutiny.Mining.Header", 16, h / 2, T.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, 1, 80)

        local points = ply:MUTINY_Mining_GetSkillPointsTotal() or 0
        local pointsText = points .. " Points"
        surface.SetFont("Mutiny.Mining.Subtitle")
        local ptW = surface.GetTextSize(pointsText)

        local badgeW = ptW + 24
        local badgeX = w - badgeW - 12
        if MUTINY_Mining.Config.EnableSkillResetButton then
            badgeX = badgeX - 152
        end

        XeninUI:DrawRoundedBox(4, badgeX, 8, badgeW, h - 16, XeninUI.Theme.Background)
        XeninUI:DrawShadowText(pointsText, "Mutiny.Mining.Subtitle", badgeX + badgeW / 2, h / 2, T.Text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, 80)
    end

    if MUTINY_Mining.Config.EnableSkillResetButton then
        local resetBtn = headerBar:Add("XeninUI.Button")
        resetBtn:Dock(RIGHT)
        resetBtn:SetWide(140)
        resetBtn:DockMargin(8, 6, 6, 6)
        resetBtn:SetText("Reset Skills")
        resetBtn:SetFont("Mutiny.Mining.Button")
        resetBtn:SetBackgroundColorOff(XeninUI.Theme.Red)
        resetBtn:SetBackgroundColorOn(XeninUI.Theme.Red)
        resetBtn:SetTextColorOff(T.Text)
        resetBtn:SetTextColorOn(T.Text)
        resetBtn:SetRoundness(4)
        resetBtn.DoClick = function()
            net.Start("MUTINY_Mining_Net_ResetSkills")
            net.SendToServer()
            if IsValid(MUTINY_Mining.MenuFrame) then
                MUTINY_Mining.MenuFrame:Remove()
            end
        end
        resetBtn:PostInit()
    end

    local scroll = self:Add("XeninUI.ScrollPanel")
    scroll:Dock(FILL)

    if not ply.MUTINY_Mining_Skills then return end

    for _, skill in ipairs(SKILL_ORDER) do
        local value = ply.MUTINY_Mining_Skills[skill]
        if value == nil then continue end

        local skillData = MUTINY_Mining.Skills and MUTINY_Mining.Skills[skill]
        if not skillData then continue end

        local skillDesc = skillData.Description or ""
        local skillLevels = skillData.Levels or {}
        local skillMaxLevel = GetMaxLevel(skillLevels)
        local skillIcon = skillData.Icon
        local barColors = SKILL_COLORS[skill] or {XeninUI.Theme.Primary, XeninUI.Theme.Accent}

        local card = scroll:Add("DPanel")
        card:Dock(TOP)
        card:SetTall(100)
        card:DockMargin(0, 0, 0, 6)
        card.skillValue = value
        card.hoverAlpha = 0

        card.Think = function(pnl)
            if pnl:IsHovered() then
                pnl.hoverAlpha = math.Approach(pnl.hoverAlpha, 15, FrameTime() * 150)
            else
                pnl.hoverAlpha = math.Approach(pnl.hoverAlpha, 0, FrameTime() * 150)
            end
        end

        card.Paint = function(pnl, w, h)
            XeninUI:DrawRoundedBox(6, 0, 0, w, h, XeninUI.Theme.Navbar)
            if pnl.hoverAlpha > 0 then
                XeninUI:DrawRoundedBox(6, 0, 0, w, h, Color(255, 255, 255, pnl.hoverAlpha))
            end

            local curVal = pnl.skillValue

            if skillIcon then
                surface.SetDrawColor(T.TextDim)
                surface.SetMaterial(skillIcon)
                surface.DrawTexturedRect(12, 12, 48, 48)
            end

            draw.SimpleText(skill, "Mutiny.Mining.Header", 72, 16, T.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

            surface.SetFont("Mutiny.Mining.Header")
            local nameW = surface.GetTextSize(skill)
            draw.SimpleText(skillDesc, "Mutiny.Mining.Small", 72 + nameW + 10, 22, T.TextMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

            local levelText = "Current level: " .. curVal .. " / " .. skillMaxLevel
            draw.SimpleText(levelText, "Mutiny.Mining.Small", 72, 44, T.TextDim, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

            if MUTINY_Mining.Config.ShouldCostToUpgradeSkills and curVal ~= skillMaxLevel then
                local price = MUTINY_Mining.Config.CostToUpgradeSkillPerLevel * (curVal + 1)
                draw.SimpleText("Price to upgrade: " .. MUTINY_Mining.FormatMoney(price), "Mutiny.Mining.Small", w - 12, 44, T.Gold, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
            end

            local barX, barY, barW, barH = 72, 62, w - 84, 26
            XeninUI:DrawRoundedBox(barH / 2, barX, barY, barW, barH, XeninUI.Theme.Background)

            if skillMaxLevel > 0 and curVal > 0 then
                local ratio = math.Clamp(curVal / skillMaxLevel, 0, 1)
                local fillW = ratio * barW
                local isMaxed = curVal == skillMaxLevel
                local barCol = isMaxed and XeninUI.Theme.Green or barColors[1]
                local barColEnd = isMaxed and XeninUI.Theme.Green or barColors[2]
                if fillW > 0 then
                    XeninUI:Mask(function()
                        XeninUI:DrawRoundedBox(barH / 2, barX, barY, barW, barH, color_white)
                    end, function()
                        draw.SimpleLinearGradient(barX, barY, fillW, barH, barCol, barColEnd, true)
                    end)
                end
            end

            if curVal == skillMaxLevel then
                XeninUI:DrawShadowText("Max", "Mutiny.Mining.Body", barX + barW / 2, barY + barH / 2, T.Text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, 100)
            elseif curVal == 0 then
                draw.SimpleText("0%", "Mutiny.Mining.Body", barX + barW / 2, barY + barH / 2, T.TextDim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            else
                local pct = math.Round(curVal / skillMaxLevel * 100)
                XeninUI:DrawShadowText(pct .. "%", "Mutiny.Mining.Body", barX + barW / 2, barY + barH / 2, T.Text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, 100)
            end
        end

        local infoBtn = card:Add("DButton")
        infoBtn:SetSize(28, 28)
        infoBtn:SetText("")
        infoBtn.Paint = function(btn, w, h)
            local col = btn:IsHovered() and XeninUI.Theme.Accent or T.Text
            surface.SetDrawColor(col)
            surface.SetMaterial(MUTINY_Mining.Materials.SkillsInfo)
            surface.DrawTexturedRect(0, 0, w, h)
        end
        infoBtn.Think = function(btn)
            btn:SetToolTip(BuildTooltip(skill, skillLevels, card.skillValue, skillMaxLevel))
        end
        infoBtn.DoClick = function() end

        local upgradeBtn = card:Add("DButton")
        upgradeBtn:SetSize(28, 28)
        upgradeBtn:SetText("")
        upgradeBtn.Paint = function(btn, w, h)
            local col = btn:IsHovered() and XeninUI.Theme.Green or T.Text
            surface.SetDrawColor(col)
            surface.SetMaterial(MUTINY_Mining.Materials.SkillsPlus)
            surface.DrawTexturedRect(0, 0, w, h)
        end
        upgradeBtn.DoClick = function(btn)
            if not ply:MUTINY_Mining_CanAffordSkill() then
                surface.PlaySound("common/wpn_denyselect.wav")
                return
            end

            if MUTINY_Mining.Config.ShouldCostToUpgradeSkills then
                local price = MUTINY_Mining.Config.CostToUpgradeSkillPerLevel * (tonumber(card.skillValue + 1))
                if not MUTINY_Mining.CanAfford(ply, price) then
                    surface.PlaySound("common/wpn_denyselect.wav")
                    return
                end
            end

            net.Start("MUTINY_Mining_Net_AddSkill")
            net.WriteString(skill)
            net.SendToServer()

            card.skillValue = card.skillValue + 1
            surface.PlaySound("UI/buttonclick.wav")

            if card.skillValue == skillMaxLevel or not ply:MUTINY_Mining_CanAffordSkill() then
                btn:SetVisible(false)
            end

            if card.skillValue ~= 0 and MUTINY_Mining.Config.AbilityToDecreaseSkills and IsValid(card.downgradeBtn) then
                card.downgradeBtn:SetVisible(true)
            end
        end

        if value == skillMaxLevel then
            upgradeBtn:SetVisible(false)
        end

        local downgradeBtn = nil
        if MUTINY_Mining.Config.AbilityToDecreaseSkills then
            downgradeBtn = card:Add("DButton")
            downgradeBtn:SetSize(28, 28)
            downgradeBtn:SetText("")
            downgradeBtn.Paint = function(btn, w, h)
                local col = btn:IsHovered() and XeninUI.Theme.Red or T.Text
                surface.SetDrawColor(col)
                surface.SetMaterial(MUTINY_Mining.Materials.SkillsMinus)
                surface.DrawTexturedRect(0, 0, w, h)
            end
            downgradeBtn.DoClick = function(btn)
                net.Start("MUTINY_Mining_Net_TakeSkill")
                net.WriteString(skill)
                net.SendToServer()

                card.skillValue = card.skillValue - 1
                surface.PlaySound("UI/buttonclick.wav")

                if card.skillValue == 0 then
                    btn:SetVisible(false)
                end

                if card.skillValue < skillMaxLevel then
                    upgradeBtn:SetVisible(true)
                end
            end

            card.downgradeBtn = downgradeBtn

            if value == 0 then
                downgradeBtn:SetVisible(false)
            end
        end

        card.infoBtn = infoBtn
        card.upgradeBtn = upgradeBtn

        card.PerformLayout = function(pnl, w, h)
            local btnY = 8
            local rightEdge = w - 12

            upgradeBtn:SetPos(rightEdge - 28, btnY)
            infoBtn:SetPos(rightEdge - 64, btnY)

            if downgradeBtn and IsValid(downgradeBtn) then
                downgradeBtn:SetPos(rightEdge - 100, btnY)
            end
        end
    end
end

function PANEL:Paint(w, h) end

vgui.Register("MutinyMining.Skills", PANEL, "DPanel")

