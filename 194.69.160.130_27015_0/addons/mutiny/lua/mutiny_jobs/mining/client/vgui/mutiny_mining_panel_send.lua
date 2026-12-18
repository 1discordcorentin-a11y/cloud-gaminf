-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/mining/client/vgui/mutiny_mining_panel_send.lua
function MUTINY_Mining.SendMineralMenu(mineral)
    local T = MUTINY_Mining.Theme
    local amountToSend = 0
    local amountValue = 0
    local selectedPlayer = nil
    local selectedPlayerText = "Select Player"
    local frame, content, mineralPrices, ply

    frame, content, mineralPrices, ply = MUTINY_Mining.MineralTradeMenu(mineral, "Send", 360, function(val)
        if not val then
            amountToSend = 0
            amountValue = 0
            return
        end
        amountToSend = math.Round(val)
        amountValue = math.Round(val * mineralPrices.Price)
    end)

    if not frame then return end

    local playerLabel = content:Add("DLabel")
    playerLabel:Dock(TOP)
    playerLabel:SetTall(18)
    playerLabel:SetText("Send To")
    playerLabel:SetFont("Mutiny.Mining.Small")
    playerLabel:SetTextColor(T.TextMuted)

    local playerSelect = content:Add("DComboBox")
    playerSelect:Dock(TOP)
    playerSelect:SetTall(36)
    playerSelect:DockMargin(0, 4, 0, 12)
    playerSelect:SetValue(selectedPlayerText)
    playerSelect:SetFont("Mutiny.Mining.Body")
    playerSelect:SetTextColor(T.Text)
    playerSelect.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(6, 0, 0, w, h, T.Card)
        draw.SimpleText(pnl:GetValue() or selectedPlayerText, "Mutiny.Mining.Body", 12, h / 2, T.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    playerSelect.OnSelect = function(pnl, index, text, data)
        selectedPlayerText = text
        pnl:SetValue(text)
    end

    for _, v in ipairs(player.GetAll()) do
        if v ~= ply then
            playerSelect:AddChoice(v:Nick())
        end
    end

    local valuePanel = content:Add("DPanel")
    valuePanel:Dock(TOP)
    valuePanel:SetTall(28)
    valuePanel:DockMargin(0, 0, 0, 12)
    valuePanel.Paint = function(pnl, w, h)
        draw.SimpleText("Value: " .. MUTINY_Mining.FormatMoney(amountValue), "Mutiny.Mining.Small", 0, h / 2, T.TextMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    MUTINY_Mining.MineralTradeButton(content, "Send Minerals", "Accent", "AccentLight", function() return amountToSend > 0 and selectedPlayerText ~= "Select Player" end, function()
        for _, v in ipairs(player.GetAll()) do
            if v:Nick() == selectedPlayerText then
                selectedPlayer = v
                break
            end
        end

        if not selectedPlayer then return end
        if amountToSend <= 0 then return end

        net.Start("MUTINY_Mining_Net_SendMinerals")
            net.WriteString(mineral)
            net.WriteDouble(amountToSend)
            net.WriteEntity(selectedPlayer)
        net.SendToServer()

        frame:Remove()
    end)
end

