-- oink.industries
-- lua source: addons/mutiny/lua/plinko/ui/history_row.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

XeninUI:CreateFont("Plinko.HistoryRow.Info", 16)
XeninUI:CreateFont("Plinko.HistoryRow.Result", 20)
XeninUI:CreateFont("Plinko.HistoryRow.Date", 14)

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

    local curr = Plinko:GetCurrency(self.GameData.currency)
    local betAmount = tonumber(self.GameData.bet_amount) or 0
    local wonAmount = tonumber(self.GameData.won_amount) or 0
    local won = wonAmount > 0

    draw.SimpleText(self.GameData.rows .. " rows - " .. self.GameData.risk .. " risk - Slot " .. self.GameData.slot,
        "Plinko.HistoryRow.Info", x, y, Color(220, 220, 220))

    local timeStr = os.date("%m/%d %H:%M", tonumber(self.GameData.time) or os.time())
    draw.SimpleText(timeStr, "Plinko.HistoryRow.Date", x, y + 22, Color(150, 150, 150))

    draw.SimpleText("Bet: " .. curr:Format(betAmount),
        "Plinko.HistoryRow.Info", x, y + 40, Color(180, 180, 180))

    local resultText = ""
    local resultColor = Color(150, 150, 150)

    if won then
        local multiplier = tonumber(self.GameData.multiplier) or 0
        resultText = "WON " .. curr:Format(wonAmount) .. " @ x" .. string.format("%.2f", multiplier)
        resultColor = Color(100, 255, 100)
    else
        resultText = "LOST @ x" .. string.format("%.2f", tonumber(self.GameData.multiplier) or 0)
        resultColor = Color(255, 100, 100)
    end

    draw.SimpleText(resultText, "Plinko.HistoryRow.Result", w - 16, h / 2, resultColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
end

vgui.Register("Plinko.HistoryRow", PANEL)
