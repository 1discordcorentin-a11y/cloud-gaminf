-- oink.industries
-- lua source: mutiny/casino.hub.historyrow
local UI = UnifiedGambling.UI

local PANEL = {}

local function fitText(text, font, maxW)
    text = tostring(text or "")
    surface.SetFont(font)
    if surface.GetTextSize(text) <= maxW then return text end

    local suffix = "..."
    local lo, hi = 0, #text
    while lo < hi do
        local mid = math.ceil((lo + hi) / 2)
        if surface.GetTextSize(string.sub(text, 1, mid) .. suffix) <= maxW then
            lo = mid
        else
            hi = mid - 1
        end
    end

    return string.sub(text, 1, lo) .. suffix
end

local function relativeTime(ts)
    local now = os.time()
    local diff = math.max(0, now - (tonumber(ts) or now))
    if diff < 60 then return diff .. "s ago" end
    if diff < 3600 then return math.floor(diff / 60) .. "m ago" end
    if diff < 86400 then return math.floor(diff / 3600) .. "h ago" end
    if diff < 604800 then return math.floor(diff / 86400) .. "d ago" end
    return os.date("%b %d", ts)
end

local function fmtMoney(n, cur)
    local W = UnifiedGambling.Wallet
    if W and W.Format then return W.Format(n, cur or (W.Mode and W.Mode()) or "cash") end
    return DarkRP.formatMoney(n)
end

local function shortMoney(n, cur)
    local W = UnifiedGambling.Wallet
    if W and W.Short then return W.Short(n, cur or (W.Mode and W.Mode()) or "cash") end
    return fmtMoney(n, cur)
end

local BASE_FONTS = {game = "UnifiedGambling.History.Row.Game", amount = "UnifiedGambling.History.Row.Amount", info = "UnifiedGambling.History.Row.Info"}

local function drawColumn(f, k, x, cy, label, value, col)
    draw.SimpleText(label, f.info, x, cy - 10 * k, UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText(value, f.amount, x, cy + 9 * k, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

function PANEL:Init()
    self.K, self.F = 1, BASE_FONTS
    self.Data = nil
    self.PlayerName = "Loading..."
    self.HoverAmt = 0
    self.IconHolder = self:Add("Panel")
    self.IconHolder:SetVisible(false)
    self:SetMouseInputEnabled(true)
end

function PANEL:Think()
    local rate = FrameTime() * 8
    self.HoverAmt = self:IsHovered() and math.min(1, self.HoverAmt + rate) or math.max(0, self.HoverAmt - rate)
end

function PANEL:SetScale(k)
    if k == 1 then
        self.K, self.F = 1, BASE_FONTS
        return
    end
    local Font = MutinyUI.MenuFont
    self.K, self.F = k, {game = Font(16), amount = Font(18), info = Font(14)}
end

function PANEL:SetData(data)
    self.Data = data

    if IsValid(self.IconHolder) then
        UI.DownloadGameIcon(self.IconHolder, data.game_type)
    end

    local profit = (tonumber(data.won_amount) or 0) - (tonumber(data.bet_amount) or 0)
    local cur = data.currency
    self.Gain = profit > 0
    self.ProfitStr = self.Gain and "+" .. fmtMoney(profit, cur) or nil
    self.BetStr = fmtMoney(tonumber(data.bet_amount) or 0, cur)
    self.PaidStr = fmtMoney(tonumber(data.won_amount) or 0, cur)
    self.BetShort = shortMoney(tonumber(data.bet_amount) or 0, cur)
    self.PaidShort = shortMoney(tonumber(data.won_amount) or 0, cur)
    self.FitColW = nil
    if data.multiplier and data.multiplier > 0 then
        self.MultStr = "x" .. string.format("%.2f", data.multiplier)
    else
        self.MultStr = nil
    end

    self.TimeStr = relativeTime(data.time)
    self.NextTimeUpdate = SysTime() + 1

    if data.sid64 then
        steamworks.RequestPlayerInfo(data.sid64, function(name)
            if IsValid(self) then
                self.PlayerName = name
                self.FittedName = nil
            end
        end)
    end
end

local hoverColor, chipColor = Color(255, 255, 255, 0), Color(255, 255, 255, 42)

function PANEL:Paint(w, h)
    if not self.Data then return end

    local data = self.Data
    local gain = self.Gain
    local gameColor = UI.GameColor(data.game_type)
    local cy = h / 2
    local k, f = self.K, self.F
    local r = math.floor(6 * k + 0.5)

    XeninUI:DrawRoundedBox(r, 0, 0, w, h, XeninUI.Theme.Navbar)
    if self.HoverAmt > 0.01 or self.Selected then
        hoverColor.a = self.Selected and 14 or 8 * self.HoverAmt
        XeninUI:DrawRoundedBox(r, 0, 0, w, h, hoverColor)
    end

    local chip = math.min(36 * k, h - 20 * k)
    local Parts = UnifiedGambling.Hub and UnifiedGambling.Hub.Parts
    if not (Parts and Parts.CoverIcon and Parts.CoverIcon(data.game_type, 12 * k, cy - chip / 2, chip, r)) then
        local icon = math.floor(18 * k + 0.5)
        chipColor.r, chipColor.g, chipColor.b = gameColor.r, gameColor.g, gameColor.b
        XeninUI:DrawRoundedBox(r, 12 * k, cy - chip / 2, chip, chip, chipColor)
        UI.DrawGameIcon(data.game_type, 12 * k + (chip - icon) / 2, cy - icon / 2, icon, self.IconHolder, gameColor)
    end

    if SysTime() >= self.NextTimeUpdate then
        self.TimeStr = relativeTime(data.time)
        self.NextTimeUpdate = SysTime() + 1
    end

    local textX = 12 * k + chip + 12 * k
    draw.SimpleText(UI.GameName(data.game_type), f.game, textX, cy - 9 * k, UI.TextPrimary, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText(self.TimeStr, f.info, textX, cy + 10 * k, UI.SubMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

    if gain then
        local rightX = w - 16 * k
        draw.SimpleText(self.ProfitStr, f.amount, rightX, cy - 9 * k, UI.Profit, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        draw.SimpleText("Win", f.info, rightX, cy + 10 * k, UI.Win, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    local colW = math.Clamp((w - textX - 170 * k - 190 * k) / (self.ShowPlayer and 4 or 3), 96 * k, 170 * k)
    local colX = textX + 170 * k

    if self.FitColW ~= colW or self.FitFont ~= f.amount then
        self.FitColW, self.FitFont = colW, f.amount
        surface.SetFont(f.amount)
        local full = surface.GetTextSize(fmtMoney(999999999, self.Data.currency)) <= colW - 12 * k
        self.BetShow = full and self.BetStr or self.BetShort
        self.PaidShow = full and self.PaidStr or self.PaidShort
    end

    drawColumn(f, k, colX, cy, "Bet", self.BetShow, UI.TextPrimary)
    drawColumn(f, k, colX + colW, cy, "Paid", self.PaidShow, gain and UI.Win or UI.TextSecondary)
    drawColumn(f, k, colX + colW * 2, cy, "Multiplier", self.MultStr or "-", not self.MultStr and UI.SubMuted or gain and UI.Highlight or UI.TextSecondary)

    if self.ShowPlayer then
        if not self.FittedName or self.FittedW ~= colW then
            self.FittedW = colW
            self.FittedName = fitText(self.PlayerName, f.amount, colW + 40 * k)
        end
        drawColumn(f, k, colX + colW * 3, cy, "Player", self.FittedName, UI.TextSecondary)
    end
end
vgui.Register("UnifiedGambling.HistoryRow", PANEL, "DPanel")

