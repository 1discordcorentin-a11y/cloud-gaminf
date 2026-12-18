-- oink.industries
-- lua source: addons/mutiny/lua/dice/ui/history_row.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

XeninUI:CreateFont("Dice.HistoryRow.Info", 16)
XeninUI:CreateFont("Dice.HistoryRow.Result", 20)
XeninUI:CreateFont("Dice.HistoryRow.Date", 14)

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

    local curr = Dice:GetCurrency(self.GameData.currency)
    local betAmount = tonumber(self.GameData.bet_amount) or 0
    local wonAmount = tonumber(self.GameData.won_amount) or 0
    local won = wonAmount > 0
    local target = tonumber(self.GameData.target) or 50
    local rollResult = tonumber(self.GameData.roll_result) or 0
    local mode = self.GameData.mode or "over"

    local modeStr = mode == "over" and "Over" or "Under"
    draw.SimpleText("Roll " .. modeStr .. " " .. string.format("%.2f", target) .. " | Rolled: " .. string.format("%.2f", rollResult),
        "Dice.HistoryRow.Info", x, y, Color(220, 220, 220))

    local timeStr = os.date("%m/%d %H:%M", tonumber(self.GameData.time) or os.time())
    draw.SimpleText(timeStr, "Dice.HistoryRow.Date", x, y + 22, Color(150, 150, 150))

    draw.SimpleText("Bet: " .. curr:Format(betAmount),
        "Dice.HistoryRow.Info", x, y + 40, Color(180, 180, 180))

    local resultText = ""
    local resultColor = Color(150, 150, 150)

    if won then
        local multiplier = tonumber(self.GameData.multiplier) or 0
        resultText = "Won " .. curr:Format(wonAmount) .. " @ x" .. string.format("%.2f", multiplier)
        resultColor = Color(100, 255, 100)
    end

    draw.SimpleText(resultText, "Dice.HistoryRow.Result", w - 16, h / 2, resultColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
end

vgui.Register("Dice.HistoryRow", PANEL)

