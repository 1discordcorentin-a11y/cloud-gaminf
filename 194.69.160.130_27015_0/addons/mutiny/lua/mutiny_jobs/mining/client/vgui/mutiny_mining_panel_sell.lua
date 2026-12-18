-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/mining/client/vgui/mutiny_mining_panel_sell.lua
function MUTINY_Mining.SellMineralMenu(mineral)
    local T = MUTINY_Mining.Theme
    local amountToSell = 0
    local amountToEarn = 0
    local payoutBonus = 0
    local payoutPercentage = 0
    local frame, content, mineralPrices, ply

    frame, content, mineralPrices, ply = MUTINY_Mining.MineralTradeMenu(mineral, "Sell", 320, function(val)
        if not val then
            amountToSell = 0
            amountToEarn = 0
            payoutBonus = 0
            return
        end
        amountToSell = math.Round(val)
        amountToEarn = math.Round(val * mineralPrices.Price)
        payoutBonus = math.Round(amountToEarn * payoutPercentage / 100)
    end)

    if not frame then return end

    local payoutLevel = ply:MUTINY_Mining_GetSkillPoints("Payout")
    local payoutSkill = MUTINY_Mining.Skills and MUTINY_Mining.Skills["Payout"]
    payoutPercentage = (payoutSkill and payoutSkill.Levels and payoutSkill.Levels[payoutLevel]) or 0

    local totalPanel = content:Add("DPanel")
    totalPanel:Dock(TOP)
    totalPanel:SetTall(40)
    totalPanel:DockMargin(0, 0, 0, 12)
    totalPanel.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(6, 0, 0, w, h, T.Card)
        draw.SimpleText("Total", "Mutiny.Mining.Small", 12, h / 2, T.TextMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local totalText = MUTINY_Mining.FormatMoney(amountToEarn)
        if payoutBonus > 0 then
            totalText = totalText .. " (+" .. MUTINY_Mining.FormatMoney(payoutBonus) .. ")"
        end
        draw.SimpleText(totalText, "Mutiny.Mining.Body", w - 12, h / 2, T.Green, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    MUTINY_Mining.MineralTradeButton(content, "Sell Minerals", "Red", "RedLight", function() return amountToSell > 0 end, function()
        if amountToSell <= 0 then return end

        net.Start("MUTINY_Mining_Net_SellMinerals")
            net.WriteString(mineral)
            net.WriteDouble(amountToSell)
        net.SendToServer()

        frame:Remove()
    end)
end

