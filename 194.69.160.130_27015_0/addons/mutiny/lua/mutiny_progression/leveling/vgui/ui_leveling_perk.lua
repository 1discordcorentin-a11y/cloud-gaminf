-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/leveling/vgui/ui_leveling_perk.lua
local UI = Leveling.UI
local C = UI.C
local S = UI.S
local F = UI.Font

local PerksIn = Leveling.PerksIn

local function RankColumns(w)
    return S(14), S(52), S(142), w - S(14)
end

local PANEL = {}

function PANEL:Init()
    self.RowsByID = {}

    self.ListCard = UI.NewCard(self)
    self.ListCard:DockPadding(S(12), S(12), S(6), S(12))
    self.List = UI.Scroll(self.ListCard)

    self.Detail = UI.NewCard(self)
    self.Detail:DockPadding(S(16), S(16), S(16), S(16))

    self.Content = self.Detail:Add("Panel")
    self.Content:Dock(FILL)

    self.Top = self.Content:Add("Panel")
    self.Top:Dock(TOP)
    self.Top:SetTall(S(72))
    self.Top.Paint = function(s, w, h) self:PaintTop(s, w, h) end

    self.Effects = self.Content:Add("Panel")
    self.Effects:Dock(TOP)
    self.Effects:SetTall(S(88))
    self.Effects:DockMargin(0, S(14), 0, 0)
    self.Effects.Paint = function(s, w, h) self:PaintEffects(s, w, h) end

    self.Bar = self.Content:Add("Panel")
    self.Bar:Dock(BOTTOM)
    self.Bar:SetTall(S(40))
    self.Bar:DockMargin(0, S(12), 0, 0)

    self.Refund = UI.Btn(self.Bar, "Refund", "secondary", function()
        local perk = self:Perk()
        if not perk then return end
        local rank = LocalPlayer():GetPerkLevel(perk:GetID())
        if rank <= 0 then return end
        XeninUI:SimpleQuery("Refund " .. perk:GetName(), "Get " .. rank .. " skill points back. The cash is gone.", "Refund", function()
            Leveling:RefundPerk(perk:GetID())
        end, "Cancel")
    end)
    self.Refund:Dock(RIGHT)
    self.Refund:SetWide(S(120))
    self.Refund:DockMargin(S(8), 0, 0, 0)
    self.Refund.Icon = UI.Ico.reset

    self.Upgrade = UI.Btn(self.Bar, "", "disabled", function()
        local perk = self:Perk()
        if perk and UI.PerkState(perk) == "ready" then
            Leveling:UpgradePerk(perk:GetID())
        end
    end)
    self.Upgrade:Dock(FILL)
    self.Upgrade.State = function()
        local perk = self:Perk()
        if not perk then return "", "disabled" end
        local state, value = UI.PerkState(perk)
        if state == "ready" then return "Upgrade for " .. UI.Money(value), "confirm", UI.Ico.points end
        if state == "cash" then return "Need " .. UI.Money(value), "disabled", UI.Ico.cash end
        if state == "level" then return "Needs level " .. value, "disabled", UI.Ico.lock end
        if state == "points" then return "No skill points", "disabled", UI.Ico.points end
        if state == "max" then return "Max rank", "disabled", UI.Ico.check end
        return "Wakes at level " .. value, "disabled", UI.Ico.sleep
    end

    self.RankHead = self.Content:Add("Panel")
    self.RankHead:Dock(TOP)
    self.RankHead:SetTall(S(22))
    self.RankHead:DockMargin(0, S(14), 0, S(4))
    self.RankHead.Paint = function(s, w, h)
        local vb = self.Ranks.VBar
        local inner = w - S(6) - ((vb and vb.Enabled) and vb:GetWide() or 0)
        local rx, lx, ex, cx = RankColumns(inner)
        draw.SimpleText("RANK", F(14), rx, h / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("LEVEL", F(14), lx, h / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("EFFECT", F(14), ex, h / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("CASH", F(14), cx, h / 2, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    self.Ranks = UI.Scroll(self.Content)
    self.Ranks.Think = function(s)
        if not s.PendingScroll or not s.VBar then return end
        local canvas = s:GetCanvas()
        if not IsValid(canvas) or s:GetTall() <= 0 then return end
        s.PendingTries = (s.PendingTries or 0) + 1
        if math.abs(canvas:GetTall() - (s.PendingTall or 0)) <= S(4) and s.VBar.Enabled then
            s.VBar:SetScroll(s.PendingScroll)
        end
        if s.PendingTries >= 12 then s.PendingScroll = nil end
    end

    self:FillList()

    local pick
    for _, category in ipairs(Leveling.PerkConfig.Categories) do
        for _, perk in ipairs(PerksIn(category)) do
            if not pick and UI.PerkState(perk) == "ready" then pick = perk end
        end
    end
    pick = pick or PerksIn(Leveling.PerkConfig.Categories[1])[1]
    if pick then self:Select(pick:GetID(), true) end
end

function PANEL:Perk()
    return self.SelectedID and Leveling:GetPerk(self.SelectedID)
end

function PANEL:FillList()
    local lply = LocalPlayer()
    self.List:Clear()
    self.RowsByID = {}

    for i, category in ipairs(Leveling.PerkConfig.Categories) do
        local perks = PerksIn(category)
        UI.Section(self.List, category, function()
            local owned, most = 0, 0
            for _, perk in ipairs(perks) do
                owned = owned + lply:GetPerkLevel(perk:GetID())
                most = most + perk:GetMaxLevel()
            end
            return string.Comma(owned) .. " / " .. string.Comma(most) .. " ranks", C.Muted
        end, i == 1, UI.CatIcon[category])

        for _, perk in ipairs(perks) do
            self.RowsByID[perk:GetID()] = self:AddRow(perk)
        end
    end
end

function PANEL:AddRow(perk)
    local lply = LocalPlayer()
    local id = perk:GetID()

    local row = vgui.Create("DButton")
    self.List:Add(row)
    row:SetText("")
    row:SetDoubleClickingEnabled(false)
    row:Dock(TOP)
    row:SetTall(S(56))
    row:DockMargin(0, 0, S(6), S(6))
    XeninUI:DownloadIcon(row, perk:GetIcon(), "PerkIcon")

    row.Paint = function(s, w, h)
        local sel = self.SelectedID == id
        local P = sel and 0 or UI.Press(s)
        local A = UI.HoverAmt(s, s:IsHovered() and not sel, 12)
        local rank = lply:GetPerkLevel(id)
        local active = lply:GetActivePerkLevel(id)
        local max = perk:GetMaxLevel()

        draw.RoundedBox(S(6), 0, P, w, h - P, sel and C.RowSel or C.Row)

        local well, icon = S(40), S(28)
        local wx, wy = S(8), P + (h - P - well) / 2
        draw.RoundedBox(S(6), wx, wy, well, well, UI.Theme("Background"))
        UI.Icon(s, "PerkIcon", wx + (well - icon) / 2, wy + (well - icon) / 2, icon, 255)

        local cy = P + h / 2
        local right = w - S(14)
        local rankCol = rank <= 0 and C.Faint or (active < rank and C.Muted or (rank >= max and C.Gold or C.Body))
        local rw = UI.Num(rank .. " / " .. max, F(15), right, cy - S(9), rankCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        local status, statusCol = UI.PerkStatus(perk)
        draw.SimpleText(status, F(13), right, cy + S(10), statusCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

        local tx = wx + well + S(12)
        local maxW = right - math.max(rw, UI.Width(status, F(13))) - S(16) - tx

        local effect, effectCol
        if active > 0 then
            effect, effectCol = perk:GetEffect(active), C.Muted
        elseif rank > 0 then
            effect, effectCol = "Asleep until you re-level", C.Faint
        else
            effect, effectCol = "Rank 1: " .. perk:GetEffect(1), C.Faint
        end

        draw.SimpleText(UI.Fit(perk:GetName(), F(16), maxW), F(16), tx, cy - S(9), sel and C.Text or C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(UI.Fit(effect, F(13), maxW), F(13), tx, cy + S(10), effectCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        UI.Overlay(0, P, w, h - P, A)
    end

    row.DoClick = function()
        if self.SelectedID ~= id then self:Select(id) end
    end

    return row
end

function PANEL:Select(id, instant)
    local perk = Leveling:GetPerk(id)
    if not perk then return end

    self.SelectedID = id
    self.Top.PerkIcon = nil
    XeninUI:DownloadIcon(self.Top, perk:GetIcon(), "PerkIcon")
    self.EffectCache = {}
    self:FillRanks(perk)

    if not instant then
        self.Content:SetAlpha(0)
        self.Content:AlphaTo(255, 0.14, 0)
    end

    local row = self.RowsByID[id]
    local list = self.List
    timer.Simple(0, function()
        if not IsValid(row) or not IsValid(list) or not list.VBar then return end
        local _, y = row:GetPos()
        local view = list:GetTall()
        local cur = list.VBar:GetScroll()
        if y < cur then
            list.VBar:SetScroll(y - S(28))
        elseif y + row:GetTall() > cur + view then
            list.VBar:SetScroll(y + row:GetTall() - view + S(6))
        end
    end)
end

function PANEL:FillRanks(perk)
    local lply = LocalPlayer()
    local id = perk:GetID()
    self.Ranks:Clear()

    local rowH = S(32)
    for r = 1, perk:GetMaxLevel() do
        local row = vgui.Create("Panel")
        self.Ranks:Add(row)
        row:Dock(TOP)
        row:SetTall(rowH)
        row:DockMargin(0, 0, S(6), S(2))

        local need = perk:GetRequiredLevel(r)
        local effect = perk:GetEffect(r)
        local cash = UI.Money(lply:GetPerkCashCost(perk, r))

        row.Paint = function(s, w, h)
            local rank = lply:GetPerkLevel(id)
            local active = lply:GetActivePerkLevel(id)
            local col, cashText = C.Faint, cash

            if r <= active then
                col = C.Muted
            elseif r <= rank then
                col, cashText = C.Faint, "Asleep"
            elseif r == rank + 1 then
                draw.RoundedBox(S(6), 0, 0, w, h, C.RowSel)
                col = lply:GetLevel() >= need and C.Text or C.Body
            elseif lply:GetLevel() >= need then
                col = C.Second
            end

            local rx, lx, ex, cx = RankColumns(w)
            UI.Num(r, F(14), rx, h / 2, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            UI.Num("Level " .. need, F(14), lx, h / 2, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            local cw = UI.Num(cashText, F(14), cx, h / 2, col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            draw.SimpleText(UI.Fit(effect, F(14), cx - cw - S(16) - ex), F(14), ex, h / 2, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    self.Ranks.PendingScroll = math.max(0, lply:GetPerkLevel(id) - 2) * (rowH + S(2))
    self.Ranks.PendingTall = perk:GetMaxLevel() * (rowH + S(2))
    self.Ranks.PendingTries = 0
end

function PANEL:PaintTop(s, w, h)
    local perk = self:Perk()
    if not perk then return end
    local lply = LocalPlayer()
    local rank = lply:GetPerkLevel(perk:GetID())
    local active = lply:GetActivePerkLevel(perk:GetID())
    local max = perk:GetMaxLevel()

    draw.RoundedBox(S(8), 0, 0, h, h, C.Stage)
    UI.Icon(s, "PerkIcon", (h - S(48)) / 2, (h - S(48)) / 2, S(48), 255)

    local rankText = rank .. " / " .. max
    local rw = math.max(UI.NumWidth(rankText, F(24)), UI.Width("RANK", F(14)))
    draw.SimpleText("RANK", F(14), w, S(8), C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
    UI.Num(rankText, F(24), w, S(46), active < rank and C.Muted or (rank >= max and C.Gold or C.Text), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

    local tx = h + S(16)
    local maxW = w - tx - rw - S(24)
    draw.SimpleText(UI.Fit(perk:GetName(), F(26), maxW), F(26), tx, S(6), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

    local cat = perk:GetCategory()
    local is = S(16)
    local cx = tx
    if UI.DrawGlyph(UI.CatIcon[cat], cx, S(46) - is / 2, is, perk:GetColor()) then
        cx = cx + is + S(6)
    end
    draw.SimpleText(cat, F(14), cx, S(46), perk:GetColor(), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    local first = perk:GetRequiredLevel(1)
    local last = perk:GetRequiredLevel(max)
    local span = ", ranks from level " .. first .. " to " .. last
    if first == last then span = ", level " .. first end
    local catW = UI.Width(cat, F(14))
    draw.SimpleText(UI.Fit(span, F(14), maxW - catW - (cx - tx)), F(14), cx + catW, S(46), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

function PANEL:EffectLines(text, w)
    local key = text .. "|" .. w
    local lines = self.EffectCache and self.EffectCache[key]
    if not lines then
        lines = UI.Wrap(text, F(18), w, 2)
        self.EffectCache = self.EffectCache or {}
        self.EffectCache[key] = lines
    end
    return lines
end

function PANEL:PaintWell(x, y, w, h, kicker, kickerCol, text, textCol, icon)
    draw.RoundedBox(S(6), x, y, w, h, UI.Theme("Background"))
    local kx = x + S(14)
    if icon then
        local is = S(14)
        UI.DrawGlyph(icon, kx, y + S(12) + math.floor((draw.GetFontHeight(F(13)) - is) / 2), is, kickerCol)
        kx = kx + is + S(7)
    end
    draw.SimpleText(UI.Fit(kicker, F(13), w - S(28) - (kx - x - S(14))), F(13), kx, y + S(12), kickerCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    for i, line in ipairs(self:EffectLines(text, w - S(28))) do
        draw.SimpleText(line, F(18), x + S(14), y + S(34) + (i - 1) * S(22), textCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end
end

function PANEL:PaintEffects(s, w, h)
    local perk = self:Perk()
    if not perk then return end
    local lply = LocalPlayer()
    local rank = lply:GetPerkLevel(perk:GetID())
    local active = lply:GetActivePerkLevel(perk:GetID())
    local max = perk:GetMaxLevel()

    local gap = S(10)
    local half = math.floor((w - gap) / 2)

    if active > 0 then
        self:PaintWell(0, 0, half, h, "NOW, RANK " .. active, C.Muted, perk:GetEffect(active), C.Body, UI.Ico.check)
    elseif rank > 0 then
        self:PaintWell(0, 0, half, h, "NOW", C.Muted, "Asleep until you re-level", C.Faint, UI.Ico.sleep)
    else
        self:PaintWell(0, 0, half, h, "NOW", C.Muted, "Not learned", C.Faint, UI.Ico.lock)
    end

    if active < rank then
        local nextR = active + 1
        self:PaintWell(half + gap, 0, w - half - gap, h, "WAKES AT LEVEL " .. perk:GetRequiredLevel(nextR), C.Muted, perk:GetEffect(nextR), C.Second, UI.Ico.sleep)
    elseif rank >= max then
        self:PaintWell(half + gap, 0, w - half - gap, h, "NEXT", C.Muted, "Max rank", C.Gold, UI.Ico.check)
    else
        local nextR = rank + 1
        local need = perk:GetRequiredLevel(nextR)
        local col = lply:GetLevel() >= need and C.Text or C.Second
        self:PaintWell(half + gap, 0, w - half - gap, h, "RANK " .. nextR .. ", LEVEL " .. need, C.Muted, perk:GetEffect(nextR), col, UI.Ico.level)
    end
end

function PANEL:Think()
    local perk = self:Perk()
    local show = perk ~= nil and LocalPlayer():GetPerkLevel(perk:GetID()) > 0
    if self.Refund:IsVisible() ~= show then
        self.Refund:SetVisible(show)
        self.Bar:InvalidateLayout()
    end
end

function PANEL:PerformLayout(w, h)
    local gap = S(12)
    local listW = math.Round(math.Clamp(w * 0.44, S(420), S(520)))

    self.ListCard:SetPos(0, 0)
    self.ListCard:SetSize(listW, h)

    self.Detail:SetPos(listW + gap, 0)
    self.Detail:SetSize(w - listW - gap, h)
end

vgui.Register("Leveling.Perks", PANEL, "Panel")

local SIG = {}

function SIG:Init()
    local lply = LocalPlayer()

    self.Card = UI.NewCard(self)
    self.Card:Dock(FILL)
    self.Card:DockPadding(S(12), S(12), S(12), S(12))

    local picks = PerksIn("Signature")
    local tiers = {}

    for _, tier in ipairs(Leveling.PerkConfig.SignatureTiers) do
        local perks = {}
        for _, perk in ipairs(picks) do
            if perk:GetTier() == tier.tier then perks[#perks + 1] = perk end
        end

        tiers[#tiers + 1] = {
            title = tier.name,
            perks = perks,
            sub = function()
                local open = lply:GetLevel() >= tier.level
                return open, "Level " .. tier.level .. ", " .. UI.Money(math.floor(tier.cost * lply:GetPerkDiscount())), open and C.Muted or C.Faint
            end,
            onPick = function(perk)
                local cost = lply:GetPerkCashCost(perk, 1)
                XeninUI:SimpleQuery(perk:GetName(), perk:GetDescription() .. ". " .. DarkRP.formatMoney(cost) .. ". Swapping later costs the full price again.", "Pick", function()
                    Leveling:UpgradePerk(perk:GetID())
                end, "Cancel")
            end,
        }
    end

    self.Grid = UI.PickGrid(self.Card, tiers)
end

vgui.Register("Leveling.Signature", SIG, "Panel")

