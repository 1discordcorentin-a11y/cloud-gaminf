-- oink.industries
-- lua source: addons/mutiny/lua/keno/ui/leaderboard.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

XeninUI:CreateFont("Keno.Leaderboard.Title", 28)
XeninUI:CreateFont("Keno.Leaderboard.Rank", 32)
XeninUI:CreateFont("Keno.Leaderboard.Name", 20)
XeninUI:CreateFont("Keno.Leaderboard.Stat", 16)

local PANEL = {}

function PANEL:Init()
    self.Title = self:Add("DLabel")
    self.Title:SetText("Top Players")
    self.Title:SetFont("Keno.Leaderboard.Title")
    self.Title:SetTextColor(Color(220, 220, 220))
    self.Title:Dock(TOP)
    self.Title:DockMargin(16, 16, 16, 16)
    self.Title:SetTall(35)
    self.Title:SetContentAlignment(5)

    self.Scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
    self.Scroll:Dock(FILL)
    self.Scroll:DockMargin(16, 0, 16, 16)

    self.Loading = true
    self.Leaderboard = {}
end

function PANEL:Refresh()
    self.Loading = true

    net.Start("Keno.RequestLeaderboard")
    net.SendToServer()

    hook.Add("Keno.LeaderboardReceived", self, function(self, leaderboard)
        if !IsValid(self) then return end

        self.Leaderboard = leaderboard
        self.Loading = false
        self:Populate()
    end)
end

function PANEL:Populate()
    self.Scroll:Clear()

    for i, entry in ipairs(self.Leaderboard) do
        local row = self.Scroll:Add("Panel")
        row:Dock(TOP)
        row:DockMargin(0, 0, 8, 16)
        row:SetTall(100)
        row.Paint = function(pnl, w, h)
            local color = XeninUI.Theme.Navbar
            if i == 1 then
                color = Color(255, 215, 0, 20)
            elseif i == 2 then
                color = Color(192, 192, 192, 20)
            elseif i == 3 then
                color = Color(205, 127, 50, 20)
            end

            XeninUI:DrawRoundedBox(8, 0, 0, w, h, color)
            XeninUI:DrawRoundedBox(8, 1, 1, w - 2, h - 2, XeninUI.Theme.Navbar)

            local rankColor = Color(220, 220, 220)
            if i == 1 then rankColor = Color(255, 215, 0)
            elseif i == 2 then rankColor = Color(192, 192, 192)
            elseif i == 3 then rankColor = Color(205, 127, 50)
            end

            draw.SimpleText("#" .. i, "Keno.Leaderboard.Rank", 30, h / 2, rankColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        local avatar = row:Add("XeninUI.Avatar")
        avatar:SetPos(70, 18)
        avatar:SetSize(64, 64)
        avatar:SetVertices(90)
        avatar.avatar:SetSteamID(entry.sid64, 128)

        local nameLabel = row:Add("DLabel")
        nameLabel:SetPos(150, 20)
        nameLabel:SetFont("Keno.Leaderboard.Name")
        nameLabel:SetTextColor(Color(220, 220, 220))
        nameLabel:SetText("Loading...")

        steamworks.RequestPlayerInfo(entry.sid64, function(name)
            if IsValid(nameLabel) then
                nameLabel:SetText(name)
                nameLabel:SizeToContents()
            end
        end)

        local profit = tonumber(entry.profit) or 0
        local profitLabel = row:Add("DLabel")
        profitLabel:SetPos(150, 45)
        profitLabel:SetFont("Keno.Leaderboard.Stat")
        profitLabel:SetText("Profit: " .. Keno:GetCurrency():Format(profit))
        if profit > 0 then
            profitLabel:SetTextColor(Color(100, 255, 100))
        else
            profitLabel:SetTextColor(Color(255, 100, 100))
        end
        profitLabel:SizeToContents()

        local statsPanel = row:Add("Panel")
        statsPanel:SetPos(row:GetWide() - 400, 20)
        statsPanel:SetSize(380, 60)
        statsPanel.Paint = function(pnl, w, h)
            local gamesPlayed = tonumber(entry.games_played) or 0
            local gamesWon = tonumber(entry.games_won) or 0
            local highestMult = tonumber(entry.highest_multiplier) or 0

            draw.SimpleText("Games: " .. gamesPlayed,
                "Keno.Leaderboard.Stat", 0, 0, Color(180, 180, 180))

            local winRate = gamesPlayed > 0 and (gamesWon / gamesPlayed * 100) or 0
            draw.SimpleText("Win Rate: " .. string.format("%.1f%%", winRate),
                "Keno.Leaderboard.Stat", 0, 20, Color(180, 180, 180))

            draw.SimpleText("Best: x" .. string.format("%.2f", highestMult),
                "Keno.Leaderboard.Stat", 200, 0, Color(158, 53, 210))
        end

        row.PerformLayout = function(pnl, w, h)
            if IsValid(statsPanel) then
                statsPanel:SetPos(w - 400, 20)
            end
        end
    end
end

function PANEL:OnSwitchedTo()
    self:Refresh()
end

function PANEL:Paint(w, h)
    XeninUI:DrawRoundedBox(8, 0, 0, w, h, XeninUI.Theme.Background)

    if self.Loading then
        local x = w / 2
        local y = h / 2
        local size = 150

        XeninUI:DrawLoadingCircle(x, y, size)
    end
end

vgui.Register("Keno.Leaderboard", PANEL)

