-- oink.industries
-- lua source: addons/mutiny/lua/crash/ui/history_row.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

XeninUI:CreateFont("Crash.HistoryRow.Round", 20)
XeninUI:CreateFont("Crash.HistoryRow.Info", 16)
XeninUI:CreateFont("Crash.HistoryRow.Result", 24)

local PANEL = {}

function PANEL:Init()
    self.background = XeninUI.Theme.Navbar
end

function PANEL:SetRound(data)
    self.RoundData = data
end

function PANEL:Paint(w, h)
    draw.RoundedBox(6, 0, 0, w, h, self.background)

    if !self.RoundData then return end

    local x = 16
    local y = 16

    draw.SimpleText("Round #" .. self.RoundData.round_id,
        "Crash.HistoryRow.Round", x, y, Color(220, 220, 220))

    local crashColor = Color(175, 175, 175)
    if self.RoundData.crash_point <= 1.2 then
        crashColor = Color(255, 100, 100)
    elseif self.RoundData.crash_point >= 10 then
        crashColor = Color(100, 255, 100)
    end

    draw.SimpleText("Crashed at x" .. string.format("%.2f", self.RoundData.crash_point),
        "Crash.HistoryRow.Info", x, y + 25, crashColor)

    local result = ""
    local resultColor = Color(150, 150, 150)

    if self.RoundData.bet_amount > 0 then
        local curr = Crash:GetCurrency(self.RoundData.currency)

        if self.RoundData.cashout_multiplier > 0 then
            result = "WON " .. curr:Format(self.RoundData.won_amount) ..
                     " @ x" .. string.format("%.2f", self.RoundData.cashout_multiplier)
            resultColor = Color(100, 255, 100)
        else
            result = "Bet " .. curr:Format(self.RoundData.bet_amount)
        end
    else
        result = "DID NOT PLAY"
    end

    draw.SimpleText(result, "Crash.HistoryRow.Result", w - 16, h / 2, resultColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
end

vgui.Register("Crash.HistoryRow", PANEL)
