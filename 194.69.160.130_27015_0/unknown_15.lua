-- oink.industries
-- lua source: mutiny/casino.hub.rakeback
local Shared = UnifiedGambling.UI.Shared

local UI = UnifiedGambling.UI

local S, Font = MutinyUI.M, MutinyUI.MenuFont

local function font(size)
    return Font(size)
end

local function textWidth(text, f, cur)
    if cur == "credits" then return UnifiedGambling.CreditsUI.AmountW(text, f) end
    surface.SetFont(f)
    return (surface.GetTextSize(text))
end

local function fitAll(items, sizes, width)
    for _, size in ipairs(sizes) do
        local fits = true
        for _, item in ipairs(items) do
            if textWidth(item[1], font(size), item[2]) > width then
                fits = false
                break
            end
        end
        if fits then return font(size) end
    end
    return font(sizes[#sizes])
end

local function fit(text, sizes, width, cur)
    return fitAll({{text, cur}}, sizes, width)
end

local function drawAmount(text, f, x, y, col, cur, yalign, coinCol)
    if cur ~= "credits" then return draw.SimpleText(text, f, x, y, col, TEXT_ALIGN_LEFT, yalign) end
    surface.SetFont(f)
    local _, th = surface.GetTextSize(text)
    UnifiedGambling.CreditsUI.DrawAmount(text, f, x, yalign == TEXT_ALIGN_BOTTOM and y - th / 2 or y + th / 2, col, TEXT_ALIGN_LEFT, coinCol)
end

local function lift(col)
    return Color(col.r + (255 - col.r) * 0.3, col.g + (255 - col.g) * 0.3, col.b + (255 - col.b) * 0.3)
end

local function currency()
    local W = UnifiedGambling.Wallet
    return W and W.Mode and W.Mode() == "credits" and "credits" or "cash"
end

local function formatAmount(value, cur)
    value = math.floor(tonumber(value) or 0)
    if cur == "credits" then return string.Comma(value) .. " CR" end
    return DarkRP.formatMoney(value)
end

local function edgeShare(bucket, mvp)
    local all = UnifiedGambling.RewardBalances
    local rates = istable(all) and istable(all.rates) and all.rates or {}
    local rate = mvp and rates.mvp or bucket == "cabinet" and rates.cabinetPlayer or nil
    if not tonumber(rate) then return nil end
    return tostring(math.Round(rate * 1000) / 10) .. "%"
end

net.Receive("UnifiedGambling.Rakeback.Sync", function()
    local balance, earned, claimed = net.ReadDouble(), net.ReadDouble(), net.ReadDouble()
    local all = net.BytesLeft() > 0 and util.JSONToTable(net.ReadString()) or nil
    if not istable(all) then all = {cash = {hub = {balance = balance, earned = earned, claimed = claimed}}, credits = {}} end
    UnifiedGambling.RewardBalances = all
    hook.Run("UnifiedGambling.RakebackSynced", all)
end)

local function refreshBalances(panel, force)
    local now = RealTime()
    if not force and (now < (panel.NextRewardSync or 0) or now < (panel.ClaimPendingUntil or 0)) then return end
    panel.NextRewardSync = now + 5
    if not force then
        local frame = UnifiedGambling.Frame
        if not IsValid(frame) or not frame:IsVisible() or not IsValid(frame.Sidebar) then return end
        local entry = frame.Sidebar.Panels and frame.Sidebar.Panels[frame.Sidebar.Active]
        if not entry or entry.instance ~= panel then return end
    end
    net.Start("UnifiedGambling.Rakeback.Sync")
    net.SendToServer()
end

local PANEL = {}
Shared.Mix(PANEL, "Paint")
local cvCasinoMute = CreateClientConVar("mutiny_casino_muted", "0", true, false, "Mute all casino game sounds", 0, 1)

function PANEL:Tween(key, value, animate)
    self.Tweens[key] = {from = animate and self:Shown(key) or value, to = value, at = RealTime()}
end

function PANEL:Shown(key)
    local t = self.Tweens[key]
    if not t then return 0 end
    local p = math.min(1, (RealTime() - t.at) / 0.6)
    return t.from + (t.to - t.from) * (1 - (1 - p) ^ 3)
end

function PANEL:ReadBalances()
    local all = UnifiedGambling.RewardBalances
    local current = istable(all) and all[self.Currency] or nil
    local values = istable(current) and current[self.Bucket] or {}
    local balance, earned, claimed = tonumber(values.balance) or 0, tonumber(values.earned) or 0, tonumber(values.claimed) or 0
    local animate = self.HasSynced and self:IsVisible()
    if self.HasSynced and claimed > self.TotalClaimed and RealTime() - (self.ClaimSentAt or -math.huge) < 30 then
        self.ClaimedAmount, self.ClaimedUntil = claimed - self.TotalClaimed, RealTime() + 1.6
        if self:IsVisible() and not cvCasinoMute:GetBool() then UnifiedGambling.Audio.PlaySound("garrysmod/content_downloaded.wav") end
    end
    self.HasSynced = istable(all)
    self.ClaimPendingUntil = 0
    self.Balance, self.TotalEarned, self.TotalClaimed = balance, earned, claimed
    self:Tween("balance", balance, animate)
    self:Tween("earned", earned, animate)
    self:Tween("claimed", claimed, animate)
    local show = self.Bucket == "cabinet" or self.IsMVPPlus or earned > 0 or claimed > 0 or balance >= 1
    if self.ShowRewards ~= show then
        self.ShowRewards = show
        self:Clear()
        self.Stats = nil
        self:BuildTopBar()
        if show then
            self:BuildHero()
            self:BuildStats()
        else
            self:BuildLocked()
        end
        self:BuildEligible()
    end
end

function PANEL:ClaimState()
    local now = RealTime()
    if now < (self.ClaimedUntil or 0) then return "claimed" end
    if now < (self.ClaimPendingUntil or 0) then return "claiming" end
    if not self.HasSynced then return "loading" end
    return (self.Balance or 0) >= 1 and "ready" or "empty"
end

local function initPanel(self, bucket)
    self.Currency = currency()
    self.Bucket = bucket
    self.Balance, self.TotalEarned, self.TotalClaimed = 0, 0, 0
    self.Tweens = {}
    self.IsMVPPlus = MVPPlus and MVPPlus.HasPermission and MVPPlus:HasPermission(LocalPlayer()) or false
    self:DockPadding(S(16), S(16), S(16), S(16))
    hook.Add("UnifiedGambling.RakebackSynced", self, function(pnl) pnl:ReadBalances() end)
    self:ReadBalances()
end

function PANEL:Init()
    initPanel(self, "hub")
end

function PANEL:BuildTopBar()
    local accent = UI.GameColor("rakeback")
    local title = self.Bucket == "cabinet" and "Cabinet Rakeback" or "Rakeback"

    local bar = self:Add("Panel")
    bar:Dock(TOP)
    bar:DockMargin(0, 0, 0, S(8))
    bar:SetTall(S(56))
    bar.Paint = function(_, w, h)
        XeninUI:DrawRoundedBox(S(6), 0, 0, w, h, XeninUI.Theme.Navbar)
        UI.DrawGameIcon("rakeback", S(16), h / 2 - S(12), S(24), nil, accent)
        draw.SimpleText(title, font(28), S(52), h / 2, UI.TextPrimary, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    self.TopBar = bar
end

local function placeButton(btn, w, h)
    local bw = math.Clamp(math.floor(w * 0.24), S(150), S(200))
    btn:SetSize(bw, S(44))
    btn:SetPos(w - S(20) - bw, math.floor((h - S(44)) / 2))
end

function PANEL:BuildHero()
    local accent = UI.GameColor("rakeback")
    local labels = {loading = "Loading...", claiming = "Claiming...", empty = "Nothing to claim", ready = "Claim"}

    local hero = self:Add("Panel")
    hero:Dock(TOP)
    hero:DockMargin(0, 0, 0, S(8))
    hero:SetTall(S(112))

    local btn = hero:Add("XeninUI.ButtonV2")
    btn:SetFont(font(16))
    btn:SetRoundness(S(6))

    local function apply(state, text)
        local ready = state == "ready"
        local solid = ready and accent or XeninUI.Theme.Navbar
        local hover = ready and lift(accent) or solid
        btn.SolidColorStatic = solid
        btn:SetHoverColor(hover)
        if btn.State then
            btn:LerpColor("_cSolidColor", btn:IsHovered() and hover or solid, 0.2)
        else
            btn._cSolidColor = solid
        end
        btn:SetTextColor(ready and XeninUI.Theme.Background or state == "claimed" and XeninUI.Theme.Green or UI.Muted)
        btn:SetText(text)
        btn:SetCursor(ready and "hand" or "arrow")
        btn.State = state
    end

    hero.Think = function()
        local state = self:ClaimState()
        local text = state == "claimed" and "+" .. formatAmount(self.ClaimedAmount, self.Currency) or labels[state]
        if btn.State ~= state or btn:GetText() ~= text then apply(state, text) end
    end
    hero.PerformLayout = function(_, w, h) placeButton(btn, w, h) end
    hero.Paint = function(_, w, h)
        XeninUI:DrawRoundedBox(S(6), 0, 0, w, h, XeninUI.Theme.Primary)
        draw.SimpleText("CLAIMABLE", font(14), S(20), S(22), UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        if not self.HasSynced then
            XeninUI:DrawRoundedBox(S(6), S(20), S(50), S(220), S(36), XeninUI.Theme.Navbar)
            return
        end
        local shown = self:Shown("balance")
        local amount = formatAmount(shown, self.Currency)
        drawAmount(amount, fit(amount, {48, 40, 32, 26}, w - btn:GetWide() - S(60), self.Currency), S(20), S(42), shown >= 1 and accent or UI.Muted, self.Currency, TEXT_ALIGN_TOP, shown < 1 and UI.Muted or nil)
    end

    btn.DoClick = function()
        local state = self:ClaimState()
        if state == "empty" and not cvCasinoMute:GetBool() then UnifiedGambling.Audio.PlaySound("buttons/button10.wav") end
        if state ~= "ready" then return end
        self.ClaimPendingUntil = RealTime() + 10
        self.ClaimSentAt = RealTime()
        net.Start("UnifiedGambling.Rakeback.Claim")
        net.WriteString(self.Bucket)
        net.WriteBool(self.Currency == "credits")
        net.SendToServer()
    end
    self.ClaimBtn = btn
end

function PANEL:BuildStats()
    local row = self:Add("Panel")
    row:Dock(TOP)
    row:DockMargin(0, 0, 0, S(8))
    row:SetTall(S(76))

    local cells = {
        {label = "LIFETIME EARNED", amount = "earned"},
        {label = "LIFETIME CLAIMED", amount = "claimed"},
        {label = "HOUSE EDGE SHARE"},
    }
    local function value(cell)
        if cell.amount then return formatAmount(self:Shown(cell.amount), self.Currency), self.Currency end
        return edgeShare(self.Bucket, self.IsMVPPlus)
    end

    local labelFont, valueFont = font(14), font(22)
    row.Paint = function(_, w)
        local avail = math.floor((w - S(8) * (#cells - 1)) / #cells) - S(40)
        local labels, values = {}, {}
        for i, cell in ipairs(cells) do
            local text, cur = value(cell)
            labels[i] = {cell.label}
            values[i] = {text or "MVP+ only", cur}
        end
        labelFont = fitAll(labels, {14, 12}, avail)
        valueFont = fitAll(values, {22, 18, 16, 14}, avail)
    end

    local stats = {}
    for _, cell in ipairs(cells) do
        local card = row:Add("Panel")
        card.Paint = function(_, w, h)
            XeninUI:DrawRoundedBox(S(6), 0, 0, w, h, XeninUI.Theme.Primary)
            draw.SimpleText(cell.label, labelFont, S(20), S(16), UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            if cell.amount and not self.HasSynced then
                XeninUI:DrawRoundedBox(S(6), S(20), h - S(36), S(120), S(20), XeninUI.Theme.Navbar)
                return
            end
            local text, cur = value(cell)
            drawAmount(text or "MVP+ only", valueFont, S(20), h - S(14), text and UI.TextPrimary or UI.Muted, cur, TEXT_ALIGN_BOTTOM)
        end
        stats[#stats + 1] = card
    end

    row.PerformLayout = function(_, w, h)
        local gap = S(8)
        local each = math.floor((w - gap * (#stats - 1)) / #stats)
        for i, card in ipairs(stats) do
            card:SetSize(i == #stats and w - (each + gap) * (#stats - 1) or each, h)
            card:SetPos((i - 1) * (each + gap), 0)
        end
    end
    self.Stats = row
end

function PANEL:BuildEligible()
    local eligible = {}
    local all = UnifiedGambling.RewardBalances
    local evidence = istable(all) and istable(all.eligible) and all.eligible or {}
    local cabinets = MutinyCabinets and MutinyCabinets.Config and MutinyCabinets.Config.Games
    for _, game in ipairs(UnifiedGambling.Config.Games) do
        if game.enabled ~= false and evidence[game.id] and (self.Bucket ~= "cabinet" or cabinets and cabinets[game.id]) then
            eligible[#eligible + 1] = game.id
        end
    end
    local list = table.concat(eligible, ",")
    if IsValid(self.Games) then
        if self.EligibleList == list then return end
        self.Games:Remove()
    end
    self.EligibleList = list
    local label = self.Bucket == "cabinet" and "CABINET GAMES" or "ELIGIBLE GAMES"

    local card = self:Add("Panel")
    card:Dock(FILL)
    card:DockPadding(S(20), S(44), S(20), S(18))
    self.Games = card

    local scroll = card:Add("XeninUI.ScrollPanel")
    scroll:Dock(FILL)
    local grid = scroll:Add("Panel")
    grid:Dock(TOP)

    self.Pills = {}
    for _, id in ipairs(eligible) do
        local color = UI.GameColor(id)
        local tile = ColorAlpha(color, 46)
        local name = UI.GameName(id)
        local pill = grid:Add("Panel")
        pill.GameId = id
        pill:SetMouseInputEnabled(false)
        pill.Paint = function(pnl, w, h)
            XeninUI:DrawRoundedBox(S(6), 0, 0, w, h, XeninUI.Theme.Navbar)
            local Parts = UnifiedGambling.Hub and UnifiedGambling.Hub.Parts
            if not (Parts and Parts.CoverIcon and Parts.CoverIcon(id, S(8), S(8), h - S(16), S(6))) then
                XeninUI:DrawRoundedBox(S(6), S(8), S(8), h - S(16), h - S(16), tile)
                UI.DrawGameIcon(id, h / 2 - S(10), h / 2 - S(10), S(20), pnl, color)
            end
            draw.SimpleText(name, fit(name, {16, 14}, w - h - S(10)), h + S(2), h / 2, UI.TextPrimary, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
        UI.DownloadGameIcon(pill, id)
        self.Pills[#self.Pills + 1] = pill
    end

    card.Paint = function(_, w, h)
        XeninUI:DrawRoundedBox(S(6), 0, 0, w, math.min(h, S(44) + grid:GetTall() + S(18)), XeninUI.Theme.Primary)
        local tw = draw.SimpleText(label, font(14), S(20), S(18), UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(tostring(#self.Pills), font(14), S(20) + tw + S(8), S(18), UI.SubMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end

    grid.PerformLayout = function(_, w)
        local gap, pillH = S(8), S(44)
        local cols = math.Clamp(math.floor((w + gap) / (S(200) + gap)), 1, 4)
        local pillW = math.floor((w - gap * (cols - 1)) / cols)
        local height = math.max(0, math.ceil(#self.Pills / cols) * (pillH + gap) - gap)
        if grid:GetTall() ~= height then grid:SetTall(height) end
        for i, pill in ipairs(self.Pills) do
            pill:SetSize(pillW, pillH)
            pill:SetPos(((i - 1) % cols) * (pillW + gap), math.floor((i - 1) / cols) * (pillH + gap))
        end
    end
end

function PANEL:BuildLocked()
    local accent = UI.GameColor("rakeback")

    local hero = self:Add("Panel")
    hero:Dock(TOP)
    hero:DockMargin(0, 0, 0, S(8))
    hero:SetTall(S(112))

    local btn = hero:Add("XeninUI.ButtonV2")
    btn:SetText("Get MVP+")
    btn:SetFont(font(16))
    btn:SetRoundness(S(6))
    btn:SetSolidColor(accent)
    btn:SetHoverColor(lift(accent))
    btn:SetTextColor(XeninUI.Theme.Background)
    btn.DoClick = function()
        LocalPlayer():ConCommand("say !store")
    end

    hero.PerformLayout = function(_, w, h) placeButton(btn, w, h) end
    hero.Paint = function(_, w, h)
        XeninUI:DrawRoundedBox(S(6), 0, 0, w, h, XeninUI.Theme.Primary)
        draw.SimpleText("MVP+ HOUSE EDGE SHARE", font(14), S(20), S(22), UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(edgeShare("hub", true) or "", font(48), S(20), S(42), accent, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end
    self.StoreBtn = btn
end

function PANEL:PerformLayout(w, h)
    if not IsValid(self.Stats) or not IsValid(self.Games) then return end
    local show = h >= S(460)
    if self.Games:IsVisible() ~= show then self.Games:SetVisible(show) end
end

function PANEL:Think()
    refreshBalances(self)
end

function PANEL:OnSwitchedTo()
    self.IsMVPPlus = MVPPlus and MVPPlus.HasPermission and MVPPlus:HasPermission(LocalPlayer()) or false
    if self.Currency ~= currency() then self:OnCurrencyChanged(currency()) else self:ReadBalances() end
    self:BuildEligible()
    refreshBalances(self, true)
end

function PANEL:OnCurrencyChanged(mode)
    self.Currency = mode == "credits" and "credits" or "cash"
    self.HasSynced = false
    self.ClaimedUntil = 0
    self:ReadBalances()
end

function PANEL:OnRemove()
    hook.Remove("UnifiedGambling.RakebackSynced", self)
end

local CABINET = {}
for name, fn in pairs(PANEL) do CABINET[name] = fn end
function CABINET:Init()
    initPanel(self, "cabinet")
end

vgui.Register("UnifiedGambling.Game.Rakeback", PANEL, "DPanel")
vgui.Register("UnifiedGambling.Game.CabinetRakeback", CABINET, "DPanel")

