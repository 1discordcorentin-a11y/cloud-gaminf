-- oink.industries
-- lua source: addons/mutiny/lua/chicken/ui/history_row.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

XeninUI:CreateFont("Chicken.HistoryRow.Info", 16)
XeninUI:CreateFont("Chicken.HistoryRow.Result", 20)
XeninUI:CreateFont("Chicken.HistoryRow.Date", 14)

local winColor = Color(100, 255, 100)
local lossColor = Color(255, 100, 100)
local mutedColor = Color(150, 150, 150)
local secondaryColor = Color(180, 180, 180)

local PANEL = {}

function PANEL:Init()
    self.background = XeninUI.Theme.Navbar
end

function PANEL:SetGame(data)
    self.GameData = data
end

function PANEL:Paint(w, h)
    draw.RoundedBox(6, 0, 0, w, h, self.background)

    if not self.GameData then return end

    local x = 16
    local y = 16

    local curr = Chicken:GetCurrency(self.GameData.currency)
    local betAmount = tonumber(self.GameData.bet_amount) or 0
    local wonAmount = tonumber(self.GameData.won_amount) or 0
    local won = wonAmount > 0
    local lanesCrossed = tonumber(self.GameData.lanes_crossed) or 0
    local diffId = self.GameData.difficulty or "easy"
    local diff = Chicken:GetDifficulty(diffId)
    local diffName = diff and diff.name or diffId
    local diffColor = diff and diff.color or secondaryColor

    draw.SimpleText(diffName .. " | Lanes: " .. lanesCrossed .. " / " .. (Chicken.Config.Lanes or 25),
        "Chicken.HistoryRow.Info", x, y, diffColor)

    local timeStr = os.date("%m/%d %H:%M", tonumber(self.GameData.time) or os.time())
    draw.SimpleText(timeStr, "Chicken.HistoryRow.Date", x, y + 22, mutedColor)

    draw.SimpleText("Bet: " .. curr:Format(betAmount),
        "Chicken.HistoryRow.Info", x, y + 40, secondaryColor)

    local resultText
    local resultColor
    if won then
        local multiplier = tonumber(self.GameData.multiplier) or 0
        resultText = "WON " .. curr:Format(wonAmount) .. " @ " .. string.format("%.2fx", multiplier)
        resultColor = winColor
    else
        resultText = "LOST"
        resultColor = lossColor
    end

    draw.SimpleText(resultText, "Chicken.HistoryRow.Result", w - 16, h / 2, resultColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
end

vgui.Register("Chicken.HistoryRow", PANEL)

