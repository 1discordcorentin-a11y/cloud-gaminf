-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/leveling/vgui/ui_leveling_prestige.lua
local UI = Leveling.UI
local C = UI.C
local S = UI.S
local F = UI.Font

local function LegacyIn(tier)
    local list = {}
    for _, data in ipairs(Leveling.PerkConfig.Perks) do
        if data.Kind == "legacy" and data.Tier == tier then
            local perk = Leveling:GetPerk(data.ID)
            if perk then list[#list + 1] = perk end
        end
    end
    return list
end

local Fact = UI.Fact

local function Lines(x, y, kicker, lines, col)
    draw.SimpleText(kicker, F(14), x, y, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    y = y + S(26)
    local is = S(16)
    for _, line in ipairs(lines) do
        UI.DrawGlyph(line[2], x, y + S(12) - is / 2, is, C.Muted)
        draw.SimpleText(line[1], F(15), x + is + S(12), y + S(12), col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        y = y + S(26)
    end
    return y + S(8)
end

local PANEL = {}

function PANEL:Init()
    local lply = LocalPlayer()
    local cfg = Leveling.Config

    self.Status = UI.NewCard(self)
    self.Status:DockPadding(S(16), S(16), S(16), S(16))
    self.Status.Paint = function(s, w, h)
        draw.RoundedBox(S(8), 0, 0, w, h, UI.Theme("Navbar"))
        self:PaintStatus(w, h)
    end

    self.Button = UI.Btn(self.Status, "", "disabled", function()
        local nextP = lply:GetPrestige() + 1
        XeninUI:SimpleQuery("Prestige " .. UI.Roman(nextP), "Back to level 1 for " .. DarkRP.formatMoney(lply:GetPrestigeCashCost()) .. ". Your perks sleep until you re-level into them.", "Prestige", function()
            net.Start("Leveling:Prestige")
            net.SendToServer()
        end, "Cancel")
    end)
    self.Button:Dock(BOTTOM)
    self.Button:SetTall(S(44))
    self.Button.Icon = UI.Ico.prestige
    self.Button.State = function()
        if lply:GetPrestige() >= cfg.MaxPrestige then return "Top prestige reached", "disabled" end
        if lply:GetLevel() < cfg.LevelLimit then return "Reach level " .. cfg.LevelLimit .. " first", "disabled" end
        local cost = lply:GetPrestigeCashCost()
        if not lply:canAfford(cost) then return "Need " .. UI.Money(cost), "disabled" end
        return "Prestige for " .. UI.Money(cost), "danger"
    end

    self.Legacy = UI.NewCard(self)
    self.Legacy:DockPadding(S(12), S(12), S(12), S(12))

    local tiers = {}
    for _, tier in ipairs(Leveling.PerkConfig.LegacyTiers) do
        local perks = LegacyIn(tier.tier)
        tiers[#tiers + 1] = {
            title = tier.name,
            perks = perks,
            sub = function()
                if lply:GetPrestige() < tier.tier then return false, "Locked", C.Faint end
                for _, perk in ipairs(perks) do
                    if lply:GetPerkLevel(perk:GetID()) > 0 then
                        return true, "Swap for " .. UI.Money(cfg.LegacySwapCost), C.Muted
                    end
                end
                return true, "Free pick", C.Money
            end,
            onPick = function(perk)
                local cost = lply:GetPerkCashCost(perk, 1)
                local text = perk:GetDescription() .. ". Permanent."
                if cost > 0 then
                    text = perk:GetDescription() .. ". Swapping costs " .. DarkRP.formatMoney(cost) .. "."
                end
                XeninUI:SimpleQuery(perk:GetName(), text, "Pick", function()
                    Leveling:UpgradePerk(perk:GetID())
                end, "Cancel")
            end,
        }
    end

    self.Grid = UI.PickGrid(self.Legacy, tiers)
end

function PANEL:Think()
    local show = LocalPlayer():GetPrestige() < Leveling.Config.MaxPrestige
    if self.Button:IsVisible() ~= show then
        self.Button:SetVisible(show)
        self.Status:InvalidateLayout()
    end
end

function PANEL:PaintStatus(w, h)
    local lply = LocalPlayer()
    local cfg = Leveling.Config
    local pad = S(16)
    local inner = w - pad * 2
    local prestige, _, col = lply:GetPrestige()
    local maxP = cfg.MaxPrestige

    draw.SimpleText("PRESTIGE", F(14), pad, pad, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    local vy = pad + S(46)
    if prestige > 0 then
        local roman = UI.Roman(prestige)
        draw.SimpleText(roman, F(48), pad, vy, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("of " .. UI.Roman(maxP), F(16), pad + UI.Width(roman, F(48)) + S(10), vy + S(6), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        if lply:GetLevel() < cfg.LevelLimit then
            draw.SimpleText("XP BONUS", F(14), w - pad, pad, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
            UI.Num("+" .. math.floor(prestige * cfg.PrestigeXPBonus * 100 + 0.5) .. "%", F(24), w - pad, vy, C.Body, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    else
        draw.SimpleText("None yet", F(40), pad, vy, C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local y = pad + S(88)

    if prestige >= maxP then
        local picked = 0
        for _, tier in ipairs(Leveling.PerkConfig.LegacyTiers) do
            for _, perk in ipairs(LegacyIn(tier.tier)) do
                if lply:GetPerkLevel(perk:GetID()) > 0 then picked = picked + 1 end
            end
        end
        local is = S(18)
        UI.DrawGlyph(UI.Ico.prestige, pad, y + S(10) - is / 2, is, C.Gold)
        draw.SimpleText("Top prestige reached", F(16), pad + is + S(10), y + S(10), C.Gold, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        y = y + S(36)
        y = Fact(pad, y, inner, "Legacy picks", picked .. " / " .. #Leveling.PerkConfig.LegacyTiers, picked >= #Leveling.PerkConfig.LegacyTiers and C.Gold or C.Body, UI.Ico.legacy)
        Fact(pad, y, inner, "Total XP", string.Comma(lply.LevelingData and lply.LevelingData.TotalXP or 0), C.Body, UI.Ico.xp)
        return
    end

    local nextP = prestige + 1
    local level = lply:GetLevel()
    local cost = lply:GetPrestigeCashCost()
    local money = lply:getDarkRPVar("money") or 0

    draw.SimpleText("PRESTIGE " .. UI.Roman(nextP) .. " NEEDS", F(14), pad, y, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    y = y + S(24)
    y = Fact(pad, y, inner, "Level", math.min(level, cfg.LevelLimit) .. " / " .. cfg.LevelLimit, level >= cfg.LevelLimit and C.Money or C.Body, UI.Ico.level)
    y = Fact(pad, y, inner, "Cash", UI.Money(math.min(money, cost)) .. " / " .. UI.Money(cost), lply:canAfford(cost) and C.Money or C.Body, UI.Ico.cash)
    y = y + S(8)

    y = Lines(pad, y, "YOU LOSE", {
        { "Back to level 1", UI.Ico.reset },
        { "Perks sleep until you re-level", UI.Ico.sleep },
    }, C.Second)
    Lines(pad, y, "YOU GET", {
        { "Prestige " .. UI.Roman(nextP) .. " legacy pick", UI.Ico.legacy },
        { "+" .. math.floor(nextP * cfg.PrestigeXPBonus * 100 + 0.5) .. "% XP while climbing", UI.Ico.xp },
        { "+25 skill points each climb", UI.Ico.points },
    }, C.Body)
end

function PANEL:PerformLayout(w, h)
    local gap = S(12)
    local statusW = math.Round(math.Clamp(w * 0.31, S(310), S(380)))

    self.Status:SetPos(0, 0)
    self.Status:SetSize(statusW, h)

    self.Legacy:SetPos(statusW + gap, 0)
    self.Legacy:SetSize(w - statusW - gap, h)
end

vgui.Register("Leveling.Prestige", PANEL, "Panel")

