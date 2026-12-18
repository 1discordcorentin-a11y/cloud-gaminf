-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/mining/client/vgui/mutiny_mining_panel_transactions.lua
local PANEL = {}

local T = MUTINY_Mining.Theme

function PANEL:Init()
    self:DockPadding(16, 16, 16, 16)

    local ply = LocalPlayer()

    local topLabel = self:Add("DPanel")
    topLabel:Dock(TOP)
    topLabel:SetTall(36)
    topLabel:DockMargin(0, 0, 0, 8)
    topLabel.Paint = function(pnl, w, h)
        draw.SimpleText("Transactions", "Mutiny.Mining.Header", 0, h / 2, T.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local headerRow = self:Add("DPanel")
    headerRow:Dock(TOP)
    headerRow:SetTall(32)
    headerRow:DockMargin(0, 0, 0, 4)
    headerRow.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(6, 0, 0, w, h, T.Navbar)
        draw.SimpleText("Mineral Sold", "Mutiny.Mining.Small", w * 0.08, h / 2, T.TextMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("Amount", "Mutiny.Mining.Small", w * 0.35, h / 2, T.TextMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("Earnings", "Mutiny.Mining.Small", w * 0.55, h / 2, T.TextMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("Timestamp", "Mutiny.Mining.Small", w * 0.78, h / 2, T.TextMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local scroll = self:Add("XeninUI.ScrollPanel")
    scroll:Dock(FILL)

    if not ply.MUTINY_Mining_Transactions or #ply.MUTINY_Mining_Transactions == 0 then
        local empty = scroll:Add("DPanel")
        empty:Dock(TOP)
        empty:SetTall(80)
        empty.Paint = function(pnl, w, h)
            draw.SimpleText("No transactions found.", "Mutiny.Mining.Body", w / 2, h / 2, T.TextMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        return
    end

    for index, trans in ipairs(ply.MUTINY_Mining_Transactions) do
        if not trans then continue end

        local row = scroll:Add("DButton")
        row:Dock(TOP)
        row:SetTall(44)
        row:DockMargin(0, 0, 0, 3)
        row:SetText("")
        row.Paint = function(btn, w, h)
            local bg = (index % 2 == 0) and T.CardDark or T.Card
            XeninUI:DrawRoundedBox(6, 0, 0, w, h, bg)

            local rockData = MUTINY_Mining.Rocks[trans.Mineral]
            local mineralColor = rockData and rockData.Color or T.Text
            surface.SetDrawColor(mineralColor)
            surface.SetMaterial(MUTINY_Mining.Materials.Diamond)
            surface.DrawTexturedRect(12, h / 2 - 12, 24, 24)

            draw.SimpleText(trans.Mineral, "Mutiny.Mining.Body", w * 0.08, h / 2, T.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(string.Comma(trans.Amount) .. " minerals", "Mutiny.Mining.Body", w * 0.35, h / 2, T.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(MUTINY_Mining.FormatMoney(trans.Price), "Mutiny.Mining.Body", w * 0.55, h / 2, T.Green, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(trans.TimeStamp, "Mutiny.Mining.Small", w * 0.78, h / 2, T.TextMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end
end

function PANEL:Paint(w, h) end

vgui.Register("MutinyMining.Transactions", PANEL, "DPanel")

