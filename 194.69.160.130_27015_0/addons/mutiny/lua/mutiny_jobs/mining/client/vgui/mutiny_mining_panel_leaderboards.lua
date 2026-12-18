-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/mining/client/vgui/mutiny_mining_panel_leaderboards.lua
local PANEL = {}

local T = MUTINY_Mining.Theme

local LEADERBOARD_TABS = {
    {key = "MineralsMined", label = "Minerals Mined", suffix = "minerals"},
    {key = "MineralsSold", label = "Minerals Sold", suffix = "minerals"},
    {key = "MoneyEarned", label = "Money Earned", suffix = "money"},
    {key = "Level", label = "Level", suffix = "level"},
}

function PANEL:Init()
    self:DockPadding(16, 16, 16, 16)

    self.activeTab = "MineralsMined"

    local topLabel = self:Add("DPanel")
    topLabel:Dock(TOP)
    topLabel:SetTall(36)
    topLabel:DockMargin(0, 0, 0, 0)
    topLabel.Paint = function(pnl, w, h)
        draw.SimpleText("Leaderboards", "Mutiny.Mining.Header", 0, h / 2, T.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local tabBar = self:Add("DPanel")
    tabBar:Dock(TOP)
    tabBar:SetTall(36)
    tabBar:DockMargin(0, 0, 0, 8)
    tabBar.Paint = function(pnl, w, h)
        draw.RoundedBox(0, 0, h - 1, w, 1, T.CardHover)
    end

    self.tabButtons = {}
    self.contentScroll = nil

    for i, tab in ipairs(LEADERBOARD_TABS) do
        local btn = tabBar:Add("DButton")
        btn:Dock(LEFT)
        btn:SetText("")
        btn:DockMargin(0, 0, 2, 0)
        btn.tabKey = tab.key

        surface.SetFont("Mutiny.Mining.Tab")
        local tw = surface.GetTextSize(tab.label)
        btn:SetWide(tw + 24)

        btn.Paint = function(b, w, h)
            local isActive = self.activeTab == tab.key
            local textCol = (isActive or b:IsHovered()) and T.Text or T.TextMuted
            draw.SimpleText(tab.label, "Mutiny.Mining.Tab", w / 2, h / 2, textCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            if isActive then
                draw.SimpleLinearGradient(0, h - 3, w, 3, T.Accent, T.AccentLight, true)
            end
        end
        btn.DoClick = function()
            self.activeTab = tab.key
            self:RebuildList()
        end
        self.tabButtons[tab.key] = btn
    end

    self.listContainer = self:Add("DPanel")
    self.listContainer:Dock(FILL)
    self.listContainer.Paint = function() end

    self:RebuildList()
end

function PANEL:RebuildList()
    if IsValid(self.contentScroll) then
        self.contentScroll:Remove()
    end

    local scroll = self.listContainer:Add("XeninUI.ScrollPanel")
    scroll:Dock(FILL)
    self.contentScroll = scroll

    local activeKey = self.activeTab
    local data = MUTINY_Mining.Leaderboards and MUTINY_Mining.Leaderboards[activeKey]

    if not data or #data == 0 then
        local empty = scroll:Add("DPanel")
        empty:Dock(TOP)
        empty:SetTall(80)
        empty.Paint = function(pnl, w, h)
            draw.SimpleText("No leaderboard data available.", "Mutiny.Mining.Body", w / 2, h / 2, T.TextMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        return
    end

    for number, lead in ipairs(data) do
        if not lead then continue end

        local row = scroll:Add("DButton")
        row:Dock(TOP)
        row:SetTall(48)
        row:DockMargin(0, 0, 0, 4)
        row:SetText("")
        row.Paint = function(btn, w, h)
            local bg = (number % 2 == 0) and T.CardDark or T.Card
            XeninUI:DrawRoundedBox(6, 0, 0, w, h, bg)

            if number <= 3 then
                local medalColor = number == 1 and T.Gold or (number == 2 and T.Silver or T.Bronze)
                XeninUI:DrawRoundedBox(3, 0, 0, 4, h, medalColor)
            end

            if number == 1 then
                surface.SetDrawColor(T.Text)
                surface.SetMaterial(MUTINY_Mining.Materials.LeaderboardFirst)
                surface.DrawTexturedRect(14, h / 2 - 12, 24, 24)
            elseif number == 2 then
                surface.SetDrawColor(T.Text)
                surface.SetMaterial(MUTINY_Mining.Materials.LeaderboardSecond)
                surface.DrawTexturedRect(14, h / 2 - 12, 24, 24)
            elseif number == 3 then
                surface.SetDrawColor(T.Text)
                surface.SetMaterial(MUTINY_Mining.Materials.LeaderboardThird)
                surface.DrawTexturedRect(14, h / 2 - 12, 24, 24)
            else
                draw.SimpleText("#" .. number, "Mutiny.Mining.Body", 26, h / 2, T.TextMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end

            draw.SimpleText(lead.Name, "Mutiny.Mining.Body", 52, h / 2, T.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

            local valueText
            if activeKey == "MoneyEarned" then
                valueText = MUTINY_Mining.FormatMoney(lead.Amount)
            elseif activeKey == "Level" then
                valueText = "Level " .. string.Comma(lead.Amount)
            else
                valueText = string.Comma(lead.Amount) .. " minerals"
            end
            draw.SimpleText(valueText, "Mutiny.Mining.Body", w - 16, h / 2, T.Text, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end
end

function PANEL:Paint(w, h) end

vgui.Register("MutinyMining.Leaderboards", PANEL, "DPanel")

