-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/mining/client/mutiny_mining_util.lua
function MUTINY_Mining.MineralTradeMenu(mineral, verb, height, onAmount)
    local T = MUTINY_Mining.Theme
    local mineralInfo = MUTINY_Mining.Rocks[mineral]
    local mineralPrices = MUTINY_Mining.MineralPrices[mineral]

    if not mineralInfo or not mineralPrices then return end

    local ply = LocalPlayer()
    local inv = ply.MUTINY_Mining_Inventory
    local playerOwns = (inv and inv[mineral]) or 0

    local frame = vgui.Create("XeninUI.Frame")
    frame:SetSize(400, height)
    frame:Center()
    frame:MakePopup()
    frame:SetTitle(verb .. " " .. (mineralInfo.DisplayName or mineralInfo.Name))

    local content = frame:Add("DPanel")
    content:Dock(FILL)
    content:DockPadding(16, 8, 16, 16)
    content.Paint = function() end

    local infoPanel = content:Add("DPanel")
    infoPanel:Dock(TOP)
    infoPanel:SetTall(70)
    infoPanel:DockMargin(0, 0, 0, 12)
    infoPanel.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(6, 0, 0, w, h, T.Card)

        surface.SetDrawColor(mineralInfo.Color or T.Text)
        surface.SetMaterial(MUTINY_Mining.Materials.Diamond)
        surface.DrawTexturedRect(12, 12, 40, 40)

        draw.SimpleText(mineralInfo.DisplayName or mineralInfo.Name, "Mutiny.Mining.Body", 64, 14, T.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(MUTINY_Mining.FormatMoney(mineralPrices.Price) .. " / mineral", "Mutiny.Mining.Small", 64, 36, T.TextMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        draw.SimpleText(playerOwns .. " in stock", "Mutiny.Mining.Small", w - 12, 14, T.Accent, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
    end

    local quantityLabel = content:Add("DLabel")
    quantityLabel:Dock(TOP)
    quantityLabel:SetTall(18)
    quantityLabel:SetText("Quantity")
    quantityLabel:SetFont("Mutiny.Mining.Small")
    quantityLabel:SetTextColor(T.TextMuted)

    local entryRow = content:Add("DPanel")
    entryRow:Dock(TOP)
    entryRow:SetTall(36)
    entryRow:DockMargin(0, 4, 0, 12)
    entryRow.Paint = function() end

    local entryBg = entryRow:Add("DPanel")
    entryBg:Dock(FILL)
    entryBg:DockMargin(0, 0, 8, 0)
    entryBg.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(6, 0, 0, w, h, T.Card)
    end

    local textEntry = entryBg:Add("DTextEntry")
    textEntry:Dock(FILL)
    textEntry:DockMargin(10, 4, 10, 4)
    textEntry:SetFont("Mutiny.Mining.Body")
    textEntry:SetTextColor(T.Text)
    textEntry:SetPlaceholderText("0")
    textEntry:SetNumeric(true)
    textEntry:SetDrawBackground(false)
    textEntry:RequestFocus()
    textEntry.OnChange = function(entry)
        local val = tonumber(entry:GetValue())
        if not val then
            onAmount(nil)
            return
        end
        if val > playerOwns then
            entry:SetText(tostring(playerOwns))
            val = playerOwns
        end
        onAmount(val)
    end

    local autoFillBtn = entryRow:Add("DButton")
    autoFillBtn:Dock(RIGHT)
    autoFillBtn:SetWide(50)
    autoFillBtn:SetText("")
    autoFillBtn.Paint = function(btn, w, h)
        local col = btn:IsHovered() and T.AccentLight or T.Accent
        XeninUI:DrawRoundedBox(6, 0, 0, w, h, col)
        draw.SimpleText("MAX", "Mutiny.Mining.Small", w / 2, h / 2, T.Text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    autoFillBtn.DoClick = function()
        textEntry:SetText(tostring(playerOwns))
        textEntry.OnChange(textEntry)
    end

    return frame, content, mineralPrices, ply
end

function MUTINY_Mining.MineralTradeButton(content, label, colour, hoverColour, enabled, onClick)
    local T = MUTINY_Mining.Theme
    local btn = content:Add("DButton")
    btn:Dock(TOP)
    btn:SetTall(36)
    btn:SetText("")
    btn.Paint = function(s, w, h)
        local on = enabled()
        local bgCol
        if on and s:IsHovered() then
            bgCol = T[hoverColour]
        elseif on then
            bgCol = T[colour]
        else
            bgCol = T.Disabled
        end
        XeninUI:DrawRoundedBox(6, 0, 0, w, h, bgCol)
        local textCol = on and T.Text or T.TextMuted
        draw.SimpleText(label, "Mutiny.Mining.Button", w / 2, h / 2, textCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    btn.DoClick = onClick
    return btn
end

