-- oink.industries
-- lua source: addons/mutiny/lua/mines/ui/leaderboard.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

XeninUI:CreateFont("Mines.Leaderboard.Title", 28)
XeninUI:CreateFont("Mines.Leaderboard.Rank", 32)
XeninUI:CreateFont("Mines.Leaderboard.Name", 20)
XeninUI:CreateFont("Mines.Leaderboard.Stat", 16)

local COL_PRIMARY = Color(220, 220, 220)
local COL_SECONDARY = Color(180, 180, 180)
local COL_PROFIT = Color(100, 255, 100)
local COL_GOLD = Color(255, 215, 0)
local COL_SILVER = Color(192, 192, 192)
local COL_BRONZE = Color(205, 127, 50)

local PANEL = {}

function PANEL:Init()
    self.Title = self:Add("DLabel")
    self.Title:SetText("Top Players")
    self.Title:SetFont("Mines.Leaderboard.Title")
    self.Title:SetTextColor(COL_PRIMARY)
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

    net.Start("Mines.RequestLeaderboard")
    net.SendToServer()

    hook.Add("Mines.LeaderboardReceived", self, function(self, leaderboard)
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
            XeninUI:DrawRoundedBox(6, 0, 0, w, h, XeninUI.Theme.Navbar)

            local rankColor = COL_PRIMARY
            if i == 1 then rankColor = COL_GOLD
            elseif i == 2 then rankColor = COL_SILVER
            elseif i == 3 then rankColor = COL_BRONZE
            end

            draw.SimpleText("#" .. i, "Mines.Leaderboard.Rank", 30, h/2, rankColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        local avatar = row:Add("XeninUI.Avatar")
        avatar:SetPos(70, 18)
        avatar:SetSize(64, 64)
        avatar:SetVertices(90)
        avatar.avatar:SetSteamID(entry.sid64, 128)

        local nameLabel = row:Add("DLabel")
        nameLabel:SetPos(150, 20)
        nameLabel:SetFont("Mines.Leaderboard.Name")
        nameLabel:SetTextColor(COL_PRIMARY)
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
        profitLabel:SetFont("Mines.Leaderboard.Stat")
        profitLabel:SetText("Profit: " .. (profit > 0 and Mines:GetCurrency():Format(profit) or "-"))
        profitLabel:SetTextColor(profit > 0 and COL_PROFIT or COL_SECONDARY)
        profitLabel:SizeToContents()

        local statsPanel = row:Add("Panel")
        statsPanel:SetPos(row:GetWide() - 400, 20)
        statsPanel:SetSize(380, 60)
        statsPanel.Paint = function(pnl, w, h)
            local gamesPlayed = tonumber(entry.games_played) or 0
            local gamesWon = tonumber(entry.games_won) or 0
            local highestMult = tonumber(entry.highest_multiplier) or 0
            local mostTiles = tonumber(entry.most_tiles_revealed) or 0

            draw.SimpleText("Games: " .. gamesPlayed,
                "Mines.Leaderboard.Stat", 0, 0, COL_SECONDARY)

            local winRate = gamesPlayed > 0 and (gamesWon / gamesPlayed * 100) or 0
            draw.SimpleText("Win Rate: " .. string.format("%.1f%%", winRate),
                "Mines.Leaderboard.Stat", 0, 20, COL_SECONDARY)

            draw.SimpleText("Best: x" .. Mines:FormatMultiplier(highestMult),
                "Mines.Leaderboard.Stat", 200, 0, Color(255, 165, 0))

            draw.SimpleText("Most Tiles: " .. mostTiles,
                "Mines.Leaderboard.Stat", 200, 20, Color(100, 200, 255))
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
    XeninUI:DrawRoundedBox(6, 0, 0, w, h, XeninUI.Theme.Background)

    if self.Loading then
        local x = w / 2
        local y = h / 2
        local size = 150

        XeninUI:DrawLoadingCircle(x, y, size)
    end
end

vgui.Register("Mines.Leaderboard", PANEL)
