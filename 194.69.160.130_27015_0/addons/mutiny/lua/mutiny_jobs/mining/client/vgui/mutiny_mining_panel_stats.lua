-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/mining/client/vgui/mutiny_mining_panel_stats.lua
local PANEL = {}

local T = MUTINY_Mining.Theme

local STAT_DEFS = {
    {key = "MineralsMined", label = "Total minerals mined", suffix = "minerals", barColor = Color(41, 128, 185)},
    {key = "MineralsSold", label = "Total minerals sold", suffix = "minerals", barColor = Color(255, 215, 0)},
    {key = "MoneyEarned", label = "Total money earned", suffix = "money", barColor = Color(52, 152, 219)},
}

function PANEL:Init()
    self:DockPadding(16, 16, 16, 16)
    self._needsLayout = true
    self._cards = {}

    local ply = LocalPlayer()

    self._header = self:Add("DPanel")
    self._header:Dock(TOP)
    self._header:SetTall(80)
    self._header:DockMargin(0, 0, 0, 12)
    self._header.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(8, 0, 0, w, h, T.Card)

        local nick = ply:Nick() or ""
        XeninUI:DrawShadowText("Your Statistics", "Mutiny.Mining.Title", 20, 16, T.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, 1, 80)
        XeninUI:DrawShadowText(nick, "Mutiny.Mining.Body", 20, 50, T.TextMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, 1, 60)
    end
end

function PANEL:PerformLayout(w, h)
    if self._needsLayout then
        self._needsLayout = false
        self:BuildContent(w, h)
    end
end

function PANEL:BuildContent(w, h)
    for _, card in ipairs(self._cards) do
        if IsValid(card) then card:Remove() end
    end
    self._cards = {}

    local ply = LocalPlayer()
    local contentW = w - 32
    local headerH = 80 + 12
    local gap = 12
    local cols = 3
    local cardW = (contentW - gap * (cols - 1)) / cols
    local cardH = 90
    local startY = 16 + headerH

    if not ply.MUTINY_Mining_Stats then
        local empty = self:Add("DPanel")
        empty:SetPos(16, startY)
        empty:SetSize(contentW, 60)
        empty.Paint = function(pnl, pw, ph)
            XeninUI:DrawRoundedBox(8, 0, 0, pw, ph, T.Card)
            draw.SimpleText("No statistics available.", "Mutiny.Mining.Body", pw / 2, ph / 2, T.TextMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        table.insert(self._cards, empty)
        return
    end

    for i, stat in ipairs(STAT_DEFS) do
        local col = (i - 1) % cols
        local x = 16 + col * (cardW + gap)
        local y = startY

        local card = self:Add("DPanel")
        card:SetPos(x, y)
        card:SetSize(cardW, cardH)
        card.Paint = function(pnl, pw, ph)
            XeninUI:DrawRoundedBox(6, 0, 0, pw, ph, T.Card)
            XeninUI:DrawRoundedBox(2, 0, 8, 4, ph - 16, stat.barColor)

            draw.SimpleText(stat.label, "Mutiny.Mining.Body", 20, 16, T.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

            local stats = ply.MUTINY_Mining_Stats
            if not stats then return end

            local val = stats[stat.key] or 0
            local valueText
            if stat.suffix == "money" then
                valueText = MUTINY_Mining.FormatMoney(val)
            else
                valueText = string.Comma(val) .. " " .. stat.suffix
            end
            draw.SimpleText(valueText, "Mutiny.Mining.Value", 20, 44, stat.barColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end
        table.insert(self._cards, card)
    end
end

function PANEL:Paint(w, h) end

vgui.Register("MutinyMining.Stats", PANEL, "DPanel")

