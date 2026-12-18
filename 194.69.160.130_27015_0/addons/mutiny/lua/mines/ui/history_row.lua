-- oink.industries
-- lua source: addons/mutiny/lua/mines/ui/history_row.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

XeninUI:CreateFont("Mines.HistoryRow.Info", 16)
XeninUI:CreateFont("Mines.HistoryRow.Result", 20)
XeninUI:CreateFont("Mines.HistoryRow.Date", 14)

local COL_PRIMARY = Color(220, 220, 220)
local COL_SECONDARY = Color(180, 180, 180)
local COL_MUTED = Color(150, 150, 150)
local COL_PROFIT = Color(100, 255, 100)

local PANEL = {}

function PANEL:Init()
    self.background = XeninUI.Theme.Navbar
end

function PANEL:SetGame(data)
    self.GameData = data
end

function PANEL:Paint(w, h)
    draw.RoundedBox(6, 0, 0, w, h, self.background)

    if !self.GameData then return end

    local x = 16
    local y = 16

    local curr = Mines:GetCurrency(self.GameData.currency)
    local betAmount = tonumber(self.GameData.bet_amount) or 0
    local wonAmount = tonumber(self.GameData.won_amount) or 0
    local won = wonAmount > 0

    local mineCount = tonumber(self.GameData.mine_count) or 0
    local tiles = tonumber(self.GameData.tiles_revealed) or 0
    draw.SimpleText(mineCount .. (mineCount == 1 and " mine - " or " mines - ") .. tiles .. (tiles == 1 and " tile" or " tiles"),
        "Mines.HistoryRow.Info", x, y, COL_PRIMARY)

    local timeStr = os.date("%m/%d %H:%M", tonumber(self.GameData.time) or os.time())
    draw.SimpleText(timeStr, "Mines.HistoryRow.Date", x, y + 22, COL_MUTED)

    draw.SimpleText("Bet: " .. curr:Format(betAmount),
        "Mines.HistoryRow.Info", x, y + 40, COL_SECONDARY)

    local resultText = ""
    local resultColor = COL_MUTED

    if won then
        local multiplier = tonumber(self.GameData.multiplier) or 0
        resultText = "Won " .. curr:Format(wonAmount) .. " @ x" .. Mines:FormatMultiplier(multiplier)
        resultColor = COL_PROFIT
    end

    draw.SimpleText(resultText, "Mines.HistoryRow.Result", w - 16, h / 2, resultColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
end

vgui.Register("Mines.HistoryRow", PANEL)
