-- oink.industries
-- lua source: addons/mutiny/lua/keno/ui/history_row.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

XeninUI:CreateFont("Keno.HistoryRow.Info", 16)
XeninUI:CreateFont("Keno.HistoryRow.Result", 20)
XeninUI:CreateFont("Keno.HistoryRow.Date", 14)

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

    local curr = Keno:GetCurrency(self.GameData.currency)
    local betAmount = tonumber(self.GameData.bet_amount) or 0
    local wonAmount = tonumber(self.GameData.won_amount) or 0
    local won = wonAmount > 0
    local risk = self.GameData.risk or "classic"
    local spots = tonumber(self.GameData.spots) or 0
    local hits = tonumber(self.GameData.hits) or 0
    local riskLabel = (Keno.RiskLabels and Keno.RiskLabels[risk]) or risk

    draw.SimpleText(riskLabel .. " | " .. hits .. "/" .. spots .. " matched",
        "Keno.HistoryRow.Info", x, y, Color(220, 220, 220))

    local timeStr = os.date("%m/%d %H:%M", tonumber(self.GameData.time) or os.time())
    draw.SimpleText(timeStr, "Keno.HistoryRow.Date", x, y + 22, Color(150, 150, 150))

    draw.SimpleText("Bet: " .. curr:Format(betAmount),
        "Keno.HistoryRow.Info", x, y + 40, Color(180, 180, 180))

    local resultText = ""
    local resultColor = Color(150, 150, 150)

    if won then
        local multiplier = tonumber(self.GameData.multiplier) or 0
        resultText = "Won " .. curr:Format(wonAmount) .. " @ x" .. string.format("%.2f", multiplier)
        resultColor = Color(100, 255, 100)
    end

    draw.SimpleText(resultText, "Keno.HistoryRow.Result", w - 16, h / 2, resultColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

    surface.SetDrawColor(won and Color(100, 255, 100, 50) or Color(150, 150, 150, 30))
    surface.DrawRect(0, 0, 8, h)
end

vgui.Register("Keno.HistoryRow", PANEL)

