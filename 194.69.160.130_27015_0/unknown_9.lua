-- oink.industries
-- lua source: mutiny/casino.hub.toggle
local UI = UnifiedGambling.UI

local S, Font = MutinyUI.M, MutinyUI.MenuFont
local SEG_W, SEG_H, GAP, HELP, FADE, WIN_GAP, WORD_GAP, RADIUS
local WIN_FONT, BUTTON_FONT

local function metrics()
    SEG_W, SEG_H, GAP, HELP, FADE = S(84), S(26), S(12), S(18), S(28)
    WIN_GAP, WORD_GAP, RADIUS = S(14), S(5), S(6)
    WIN_FONT, BUTTON_FONT = Font(13), Font(16)
end
metrics()
hook.Add("OnScreenSizeChanged", "UnifiedGambling.CurrencyToggle", metrics)
local blendColor = Color(255, 255, 255)
local creditsFill = Color(196, 140, 0)
local fadeMat = Material("vgui/gradient-l")

local function wallet()
    return UnifiedGambling.Wallet
end

local function CUI()
    return UnifiedGambling.CreditsUI
end

local function currentMode()
    local W = wallet()
    if W and W.Mode then return W.Mode() end
    return "cash"
end

local function enabled()
    local W = wallet()
    return W and W.State and W.State.enabled == true or false
end

local function pending()
    local W = wallet()
    return W and W.Pending and W.Pending() or false
end

local function balanceText(mode)
    local W = wallet()
    local n
    if mode == "credits" then
        n = W and W.Balance and W.Balance() or 0
    else
        local ply = LocalPlayer()
        n = IsValid(ply) and ply.getDarkRPVar and ply:getDarkRPVar("money") or 0
    end
    n = tonumber(n) or 0
    if W and W.Format then return W.Format(n, mode) end
    return DarkRP.formatMoney(n)
end

local function textW(text)
    surface.SetFont(WIN_FONT)
    return (surface.GetTextSize(text))
end

local hoverColor = Color(255, 255, 255, 0)

local function blend(a, b, t)
    blendColor.r = Lerp(t, a.r, b.r)
    blendColor.g = Lerp(t, a.g, b.g)
    blendColor.b = Lerp(t, a.b, b.b)
    blendColor.a = 255
    return blendColor
end

local PANEL = {}

function PANEL:Init()
    self:SetMouseInputEnabled(true)
    self.Slide = currentMode() == "credits" and 1 or 0
    self.HoverCash, self.HoverCredits = 0, 0
    self.BalanceText = ""
    self.BalanceW = 0
    self:SetWide(SEG_W * 2)

    local K = CUI()
    if K and K.HelpButton then
        self.Help = K.HelpButton(self, function()
            return "What are Credits?", {
                "Deposit Legendary or better unbox items, crystals and charms to get credits to play the casino games with. The shop pays the most for items players want and does not take junk.",
                "Winnings are part of your credit balance, not a second balance. Only your winnings can be withdrawn as items.",
                "Losing bets come out of your winnings first, so they go down while you keep playing. While a round is still in play your winnings are locked until it finishes.",
                "Credits cannot be traded or turned into cash. Your cash balance is not touched while you play in Credits.",
            }, 340
        end, HELP)
    end

    hook.Add("UnifiedGambling.CreditsChanged", self, function(pnl)
        if IsValid(pnl) then pnl:Sync() end
    end)
    hook.Add("UnifiedGambling.CurrencyChanged", self, function(pnl)
        if IsValid(pnl) then pnl:Sync() end
    end)

    self:Sync()
end

function PANEL:Sync()
    local show = enabled()
    if self:IsVisible() ~= show then
        self:SetVisible(show)
        local parent = self:GetParent()
        if IsValid(parent) then parent:InvalidateLayout() end
    end
    self:UpdateBalance()
end

function PANEL:CoinSize()
    surface.SetFont(WIN_FONT)
    local _, th = surface.GetTextSize("0")
    return math.max(S(10), math.floor(th * 0.85))
end

function PANEL:UpdateBalance()
    local mode = currentMode()
    local text = balanceText(mode)
    local W, K = wallet(), CUI()
    local win = mode == "credits" and W and W.Withdrawable and K and K.Short(W.Withdrawable()) or nil
    local inPlay = win ~= nil and W.InPlay ~= nil and W.InPlay()
    if text == self.BalanceText and self.BalanceMode == mode and win == self.WinText and inPlay == self.InPlay then return end
    self.BalanceText = text
    self.BalanceMode = mode
    self.WinText = win
    self.InPlay = inPlay
    surface.SetFont(WIN_FONT)
    self.BalanceW = surface.GetTextSize(text)
    local coin = mode == "credits" and (self:CoinSize() + S(6)) or 0
    self.CoinW = coin
    self.WinW = win and (WIN_GAP + textW("incl.") + WORD_GAP + textW(win) + WORD_GAP + textW("winnings")) or 0
    if inPlay then self.WinW = self.WinW + WORD_GAP + textW("(in play)") end
    local wide = SEG_W * 2 + GAP + coin + self.BalanceW + self.WinW + (IsValid(self.Help) and (S(10) + HELP) or 0) + FADE
    if self:GetWide() ~= wide then
        self:SetWide(wide)
        local parent = self:GetParent()
        if IsValid(parent) then parent:InvalidateLayout() end
    end
end

function PANEL:PerformLayout(w, h)
    if IsValid(self.Help) then
        self.Help:SetPos(w - FADE - HELP, math.floor(h / 2 - HELP / 2))
    end
end

function PANEL:SegmentAt(x, y)
    if y < 0 or y >= self:GetTall() then return end
    if x >= 0 and x < SEG_W then return "cash" end
    if x >= SEG_W and x < SEG_W * 2 then return "credits" end
end

function PANEL:Think()
    self:UpdateBalance()
    local mode = currentMode()
    local busy = pending()
    local hovered = self:IsHovered() and not busy and self:SegmentAt(self:CursorPos())
    if hovered == mode then hovered = nil end
    local speed = math.min(1, FrameTime() * 12)
    self.Slide = Lerp(math.min(1, FrameTime() * 14), self.Slide, mode == "credits" and 1 or 0)
    self.HoverCash = Lerp(speed, self.HoverCash, hovered == "cash" and 1 or 0)
    self.HoverCredits = Lerp(speed, self.HoverCredits, hovered == "credits" and 1 or 0)
    local cursor = hovered and "hand" or "arrow"
    if self.CursorKind ~= cursor then
        self.CursorKind = cursor
        self:SetCursor(cursor)
    end
end

function PANEL:OnMousePressed(code)
    if code ~= MOUSE_LEFT then return end
    if pending() then return end
    local target = self:SegmentAt(self:CursorPos())
    if not target or target == currentMode() then return end
    local W = wallet()
    if W and W.SetMode then W.SetMode(target) end
end

function PANEL:Paint(w, h)
    local bg = XeninUI.Theme.Primary
    surface.SetDrawColor(bg.r, bg.g, bg.b, 255)
    surface.DrawRect(0, 0, w - FADE, h)
    surface.SetMaterial(fadeMat)
    surface.DrawTexturedRect(w - FADE, 0, FADE, h)
    local y = math.floor((h - SEG_H) / 2)
    XeninUI:DrawRoundedBox(RADIUS, 0, y, SEG_W * 2, SEG_H, XeninUI.Theme.Background)

    if self.HoverCash > 0.01 then
        hoverColor.a = 18 * self.HoverCash
        XeninUI:DrawRoundedBox(RADIUS, 0, y, SEG_W, SEG_H, hoverColor)
    end
    if self.HoverCredits > 0.01 then
        hoverColor.a = 18 * self.HoverCredits
        XeninUI:DrawRoundedBox(RADIUS, SEG_W, y, SEG_W, SEG_H, hoverColor)
    end

    local slide = self.Slide
    XeninUI:DrawRoundedBox(RADIUS, math.Round(SEG_W * slide), y, SEG_W, SEG_H, blend(XeninUI.Theme.Accent, creditsFill, slide))

    local cy = y + SEG_H / 2
    draw.SimpleText("Cash", BUTTON_FONT, SEG_W / 2, cy, slide < 0.5 and color_white or UI.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    if slide >= 0.5 then
        XeninUI:DrawShadowText("Credits", BUTTON_FONT, SEG_W * 1.5, cy, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, 125)
    else
        draw.SimpleText("Credits", BUTTON_FONT, SEG_W * 1.5, cy, UI.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local x = SEG_W * 2 + GAP
    local my = h / 2
    if (self.CoinW or 0) > 0 then
        local cs = self:CoinSize()
        local K = CUI()
        if K and K.Coin then K.Coin(x, math.floor(my - cs / 2), cs) end
        x = x + self.CoinW
    end
    draw.SimpleText(self.BalanceText, WIN_FONT, x, my, UI.TextSecondary, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    if not self.WinText then return end

    local wx = x + self.BalanceW + WIN_GAP
    draw.SimpleText("incl.", WIN_FONT, wx, my, UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    wx = wx + textW("incl.") + WORD_GAP
    local has = wallet().Withdrawable() > 0 and not self.InPlay
    draw.SimpleText(self.WinText, WIN_FONT, wx, my, has and UI.Highlight or UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    wx = wx + textW(self.WinText) + WORD_GAP
    draw.SimpleText("winnings", WIN_FONT, wx, my, UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    if self.InPlay then
        draw.SimpleText("(in play)", WIN_FONT, wx + textW("winnings") + WORD_GAP, my, UI.Highlight, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
end

function PANEL:OnRemove()
    hook.Remove("UnifiedGambling.CreditsChanged", self)
    hook.Remove("UnifiedGambling.CurrencyChanged", self)
end

vgui.Register("UnifiedGambling.CurrencyToggle", PANEL, "DPanel")

