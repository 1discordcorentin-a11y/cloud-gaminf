-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/leveling/vgui/ui_leveling_main.lua
local UI = Leveling.UI
local C = UI.C
local S = UI.S
local F = UI.Font

local BUILD_ORDER = { "Legacy", "Signature", "Survival", "Combat", "Money", "Progress" }
local SIGNATURE = Color(241, 196, 15)

UI.SourceIcon = {
    playtime = "ss4fyoH",
    printer = "dLX9g3d",
    crypto = "mty_exchange",
    mining = "mty_crystal",
    craft = "iCAiL7W",
    oil = "EvDMhEK",
    gold = "yV9C1pF",
    wine = "LEmUVwt",
    trash = "U6xe5kp",
    pizza = "XmmWqp7",
    smoothie = "JuWeedK",
    fireworks = "Eq2onEw",
    cigarettes = "9L5I7NA",
    govwork = "nTWguFf",
    cityworker = "xm1zauI",
    weed = "A7Fg1iP",
    meth = "l67UyOw",
    cocaine = "mty_gem",
    moonshine = "LEmUVwt",
    lean = "awCXg4o",
    pills = "ubErDXM",
    money_clean = "wvq8qFg",
    pickpocket = "vgkAC0F",
    hitman = "mSlsZzx",
    kill = "v535swc",
    arrest = "cIR85CL",
    arena = "JQv9XZL",
    comp_win = "f1aesWb",
    comp_loss = "mty_flag",
    bank_vault = "aEW0oOx",
    bank_vault_crew = "mB67w6I",
    mayor_vault = "NpaINQY",
    coup_attack = "gTzXWGa",
    coup_defend = "mty_evt_shield",
    nuke_defuse = "mty_evt_lightning",
    care_package = "wsVQzoC",
    backrooms = "x2D67Xy",
    challenge = "JbzUHgx",
    fish = "v63x0EQ",
    cotd = "mty_evt_fish",
}

local REASON_ICONS = {
    { "challenge", "challenge" },
    { "catch of the day", "cotd" },
    { "fish", "fish" },
    { "harvest", "weed" },
    { "weed", "weed" },
    { "meth", "meth" },
    { "cocaine", "cocaine" },
    { "moonshine", "moonshine" },
    { "cups of lean", "lean" },
    { "pill", "pills" },
    { "smoothie", "smoothie" },
    { "pizza", "pizza" },
    { "kill", "kill" },
    { "arrest", "arrest" },
    { "the hit", "hitman" },
    { "playing", "playtime" },
    { "government", "govwork" },
    { "city work", "cityworker" },
}

local LABEL_ICONS
local function SourceIconFor(label)
    if not LABEL_ICONS then
        LABEL_ICONS = {}
        for _, src in ipairs(Leveling.Sources.List) do
            LABEL_ICONS[string.lower(src.label)] = UI.SourceIcon[src.id]
        end
    end
    local key = string.lower(label or "")
    if LABEL_ICONS[key] then return LABEL_ICONS[key] end
    for _, pair in ipairs(REASON_ICONS) do
        if string.find(key, pair[1], 1, true) then return UI.SourceIcon[pair[2]] end
    end
    return UI.Ico.xp
end

local PerksIn = Leveling.PerksIn

local function CleanReason(reason)
    reason = string.gsub(reason or "", "^for ", "")
    reason = string.gsub(reason, "!$", "")
    reason = string.gsub(reason, "the Catch of the Day", "Catch of the Day")
    return string.upper(string.sub(reason, 1, 1)) .. string.sub(reason, 2)
end

local function ShortAge(seconds)
    if seconds < 60 then return "now" end
    if seconds < 3600 then return math.floor(seconds / 60) .. "m" end
    return math.floor(seconds / 3600) .. "h"
end

local function Plural(n, one, many)
    return string.Comma(n) .. " " .. (n == 1 and one or many)
end

local function TierName(perk)
    if perk:IsLegacy() then return "Prestige " .. UI.Roman(perk:GetTier()) end
    local tier = Leveling.PerkConfig.SignatureTiers[perk:GetTier()]
    return tier and tier.name or ""
end

local PANEL = {}

function PANEL:Init()
    local lply = LocalPlayer()

    self.Build = UI.NewCard(self)
    self.Build:DockPadding(S(12), S(12), S(6), S(12))
    self.BuildList = UI.Scroll(self.Build)

    self.Side = UI.NewCard(self)
    self.Side:DockPadding(S(12), S(12), S(12), S(12))

    self.Action = UI.Btn(self.Side, "", "secondary", function()
        if IsValid(self.Frame) then self.Frame:SetTabByName(self.ActionTarget or "Perks") end
    end)
    self.Action:Dock(BOTTOM)
    self.Action:SetTall(S(40))
    self.Action:DockMargin(0, S(12), 0, 0)
    self.Action.State = function()
        local points = lply:GetPerkPoints()
        if points > 0 then
            self.ActionTarget = "Perks"
            return "Spend " .. Plural(points, "skill point", "skill points"), "accent", UI.Ico.points
        end
        if lply:CanPrestige() then
            self.ActionTarget = "Prestige"
            return "Go to prestige", "secondary", UI.Ico.prestige
        end
        self.ActionTarget = "Perks"
        return "Open perks", "secondary", UI.Ico.points
    end

    self.Unlocks = self.Side:Add("Panel")
    self.Unlocks:Dock(FILL)

    UI.Section(self.Unlocks, "Next unlocks", "", true, UI.Ico.level)

    self.UnlockRows = {}
    for i = 1, 6 do
        self.UnlockRows[i] = self:AddUnlockRow(i)
    end

    self.Progress = self.Side:Add("Panel")
    self.Progress:Dock(FILL)
    self.Progress:SetVisible(false)
    self.Progress.Paint = function(s, w, h) self:PaintProgress(w, h) end

    self:FillBuild()

    hook.Add("Leveling:RefreshPerks", self, function()
        if IsValid(self) then self:FillBuild() end
    end)

    Leveling:RequestTopData()
end

function PANEL:GetUnlocks()
    local level = LocalPlayer():GetLevel()
    if self.CachedLevel ~= level or (self.NextRefresh or 0) < CurTime() then
        self.CachedLevel = level
        self.NextRefresh = CurTime() + 1
        self.List = Leveling:NextUnlocks(level, 6)
    end
    return self.List or {}
end

function PANEL:AddUnlockRow(i)
    local row = self.Unlocks:Add("Panel")
    row:Dock(TOP)
    row:SetTall(S(56))
    row:DockMargin(0, 0, 0, S(6))

    row.Paint = function(s, w, h)
        local item = self:GetUnlocks()[i]
        if not item then return end

        local level = LocalPlayer():GetLevel()
        draw.RoundedBox(S(6), 0, 0, w, h, C.Row)

        local well = S(40)
        local wx, wy = S(8), (h - well) / 2
        draw.RoundedBox(S(6), wx, wy, well, well, UI.Theme("Background"))
        UI.Num(item.level, F(18), wx + well / 2, h / 2, C.Body, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        local tx = wx + well + S(12)
        local maxW = w - tx - S(12)
        local cy = h / 2

        local first = item.names[1] or ""
        local pick = string.EndsWith(first, " pick")
        local x = tx
        if pick then
            for _, tier in ipairs(Leveling.PerkConfig.SignatureTiers) do
                if tier.name .. " pick" == first then
                    for _, data in ipairs(Leveling.PerkConfig.Perks) do
                        if data.Kind == "signature" and data.Tier == tier.tier and LocalPlayer():GetPerkLevel(data.ID) > 0 then
                            first = data.Name .. " wakes"
                        end
                    end
                end
            end
            local text = UI.Fit(first, F(16), maxW)
            draw.SimpleText(text, F(16), x, cy - S(9), SIGNATURE, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            x = x + UI.Width(text, F(16))
        end

        local rest = {}
        for n = pick and 2 or 1, #item.names do rest[#rest + 1] = item.names[n] end
        if #rest > 0 then
            local text = table.concat(rest, ", ")
            if pick then text = ", " .. text end
            draw.SimpleText(UI.Fit(text, F(16), maxW - (x - tx)), F(16), x, cy - S(9), C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        local away = item.level - level
        local sub = away <= 1 and "Next level" or ("In " .. away .. " levels")
        draw.SimpleText(UI.Fit(sub, F(13), maxW), F(13), tx, cy + S(10), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    return row
end

local Fact = UI.Fact

function PANEL:PaintProgress(w, h)
    local lply = LocalPlayer()
    local maxed, ranked, sig, sigAll, leg, legAll = 0, 0, 0, 0, 0, 0
    for _, data in ipairs(Leveling.PerkConfig.Perks) do
        local perk = Leveling:GetPerk(data.ID)
        if perk then
            local owned = lply:GetPerkLevel(perk:GetID()) > 0
            if perk:IsLegacy() then
                if owned then leg = leg + 1 end
            elseif perk:IsSignature() then
                if owned then sig = sig + 1 end
            else
                ranked = ranked + 1
                if lply:GetPerkLevel(perk:GetID()) >= perk:GetMaxLevel() then maxed = maxed + 1 end
            end
        end
    end
    sigAll = #Leveling.PerkConfig.SignatureTiers
    legAll = #Leveling.PerkConfig.LegacyTiers
    local prestige = lply:GetPrestige()

    UI.Kicker("YOUR PROGRESS", S(2), S(11), UI.Ico.level)
    local y = S(26)
    y = Fact(0, y, w, "Perks at max rank", maxed .. " / " .. ranked, maxed >= ranked and C.Gold or C.Body, UI.Ico.points)
    y = Fact(0, y, w, "Signature picks", sig .. " / " .. sigAll, sig >= sigAll and C.Gold or C.Body, UI.Ico.signature)
    y = Fact(0, y, w, "Legacy picks", leg .. " / " .. legAll, leg >= legAll and C.Gold or C.Body, UI.Ico.legacy)
    y = Fact(0, y, w, "Prestige", prestige > 0 and (UI.Roman(prestige) .. " / " .. UI.Roman(Leveling.Config.MaxPrestige)) or "None yet", prestige >= Leveling.Config.MaxPrestige and C.Gold or C.Body, UI.Ico.prestige)
    Fact(0, y, w, "Total XP", string.Comma(lply.LevelingData and lply.LevelingData.TotalXP or 0), C.Body, UI.Ico.xp)
end

function PANEL:Think()
    local empty = #self:GetUnlocks() == 0
    if self.UnlockEmpty ~= empty then
        self.UnlockEmpty = empty
        self.Unlocks:SetVisible(not empty)
        self.Progress:SetVisible(empty)
        self.Side:InvalidateLayout()
    end
    for i, row in ipairs(self.UnlockRows) do
        local show = not empty and self:GetUnlocks()[i] ~= nil
        if row:IsVisible() ~= show then
            row:SetVisible(show)
            self.Unlocks:InvalidateLayout()
        end
    end
end

function PANEL:AddBuildRow(perk)
    local lply = LocalPlayer()
    local id = perk:GetID()

    local row = vgui.Create("DButton")
    self.BuildList:Add(row)
    row:SetText("")
    row:Dock(TOP)
    row:SetTall(S(56))
    row:DockMargin(0, 0, S(6), S(6))
    XeninUI:DownloadIcon(row, perk:GetIcon(), "PerkIcon")

    row.Paint = function(s, w, h)
        local A = UI.HoverAmt(s, s:IsHovered(), 12)
        local P = UI.Press(s)
        local rank = lply:GetPerkLevel(id)
        local active = lply:GetActivePerkLevel(id)
        local asleep = active < rank

        draw.RoundedBox(S(6), 0, P, w, h - P, C.Row)

        local well, icon = S(40), S(28)
        local wx, wy = S(8), P + (h - P - well) / 2
        draw.RoundedBox(S(6), wx, wy, well, well, UI.Theme("Background"))
        UI.Icon(s, "PerkIcon", wx + (well - icon) / 2, wy + (well - icon) / 2, icon, asleep and active <= 0 and 90 or 255)

        local cy = P + h / 2
        local right = w - S(14)
        local rightW

        if perk:IsPick() then
            local tier = TierName(perk)
            if asleep then
                draw.SimpleText(tier, F(15), right, cy - S(9), C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
                draw.SimpleText("Asleep", F(13), right, cy + S(10), C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            else
                draw.SimpleText(tier, F(15), right, cy, C.Second, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            end
            rightW = math.max(UI.Width(tier, F(15)), UI.Width("Asleep", F(13)))
        else
            local max = perk:GetMaxLevel()
            local rankCol = asleep and C.Muted or (rank >= max and C.Gold or C.Body)
            local rankText = rank .. " / " .. max
            local status, statusCol = UI.PerkStatus(perk)
            local a = UI.Num(rankText, F(15), right, cy - S(9), rankCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            draw.SimpleText(status, F(13), right, cy + S(10), statusCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            rightW = math.max(a, UI.Width(status, F(13)))
        end

        local tx = wx + well + S(12)
        local maxW = right - rightW - S(16) - tx
        local effect, effectCol
        if perk:IsPick() then
            effect, effectCol = perk:GetDescription(), active > 0 and C.Muted or C.Faint
        elseif active > 0 then
            effect, effectCol = perk:GetEffect(active), C.Muted
        elseif rank > 0 then
            effect, effectCol = "Asleep until you re-level", C.Faint
        else
            effect, effectCol = "Rank 1: " .. perk:GetEffect(1), C.Faint
        end
        local nameCol = C.Body
        if perk:IsPick() then nameCol = asleep and ColorAlpha(perk:GetColor(), 150) or perk:GetColor() end
        draw.SimpleText(UI.Fit(perk:GetName(), F(16), maxW), F(16), tx, cy - S(9), nameCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(UI.Fit(effect, F(13), maxW), F(13), tx, cy + S(10), effectCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        UI.Overlay(0, P, w, h - P, A)
    end

    row.DoClick = function()
        if IsValid(self.Frame) then self.Frame:OpenPerk(perk) end
    end
end

function PANEL:FillBuild()
    local list = self.BuildList
    local offset = list.VBar and list.VBar:GetScroll() or 0
    list:Clear()

    local lply = LocalPlayer()
    local first = true
    local any = false

    for _, category in ipairs(BUILD_ORDER) do
        local owned = {}
        local ranks = 0
        for _, perk in ipairs(PerksIn(category)) do
            local rank = lply:GetPerkLevel(perk:GetID())
            if rank > 0 then
                owned[#owned + 1] = perk
                ranks = ranks + rank
            end
        end

        if #owned > 0 then
            local right
            if category == "Legacy" or category == "Signature" then
                right = Plural(#owned, "pick", "picks")
            else
                right = Plural(ranks, "rank", "ranks")
            end
            UI.Section(list, category, right, first, UI.CatIcon[category])
            first = false
            any = true
            for _, perk in ipairs(owned) do
                self:AddBuildRow(perk)
            end
        end
    end

    if not any then
        UI.Section(list, "Your build", "", true, UI.Ico.points)
        UI.Blank(list, "No perks yet")

        local ready = {}
        for _, category in ipairs(Leveling.PerkConfig.Categories) do
            for _, perk in ipairs(PerksIn(category)) do
                local state = UI.PerkState(perk)
                if state == "ready" or state == "cash" or state == "points" then ready[#ready + 1] = perk end
            end
        end

        if #ready > 0 then
            UI.Section(list, "Available now", Plural(#ready, "perk", "perks"), false, UI.Ico.level)
            for _, perk in ipairs(ready) do
                self:AddBuildRow(perk)
            end
        end
    end

    if list.VBar then
        timer.Simple(0, function()
            if IsValid(list) and list.VBar then list.VBar:SetScroll(offset) end
        end)
    end
end

function PANEL:PerformLayout(w, h)
    local gap = S(12)
    local sideW = math.Round(math.Clamp(w * 0.38, S(340), S(440)))

    self.Build:SetPos(0, 0)
    self.Build:SetSize(w - sideW - gap, h)

    self.Side:SetPos(w - sideW, 0)
    self.Side:SetSize(sideW, h)
end

vgui.Register("Leveling.Main", PANEL, "Panel")

local EARN = {}

local function SourceSection(list, label, first)
    local pnl = vgui.Create("Panel")
    list:Add(pnl)
    pnl:Dock(TOP)
    pnl:SetTall(S(22))
    pnl:DockMargin(0, first and 0 or S(10), S(6), S(4))
    pnl.Paint = function(s, w, h)
        draw.SimpleText(string.upper(label), F(14), S(2), h / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("THIS HOUR", F(14), w - S(14), h / 2, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        draw.SimpleText("XP", F(14), w - S(150), h / 2, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
end

local function SourceRow(list, src)
    local row = vgui.Create("Panel")
    list:Add(row)
    row:Dock(TOP)
    row:SetTall(S(36))
    row:DockMargin(0, 0, S(6), S(4))

    local reward = src.xp or ("+" .. string.Comma(src.rate))
    local icon = src.id and UI.SourceIcon[src.id] or SourceIconFor(src.label)

    row.Paint = function(s, w, h)
        draw.RoundedBox(S(6), 0, 0, w, h, C.Row)

        local is = S(18)
        UI.DrawGlyph(icon, S(12), (h - is) / 2, is, C.Second)

        local tx = S(12) + is + S(12)
        local labelW = math.Round(w * 0.36)
        draw.SimpleText(UI.Fit(src.label, F(15), labelW - S(8)), F(15), tx, h / 2, C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        if src.hint then
            draw.SimpleText(UI.Fit(src.hint, F(13), w - S(150) - S(90) - labelW - tx), F(13), tx + labelW, h / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        UI.Num(reward, F(15), w - S(150), h / 2, C.Body, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

        if not src.hourly then return end

        local state = Leveling.State
        local used = state and state.used and state.used[src.id] or 0
        local right = w - S(14)

        if used >= src.hourly then
            local left = (state.reset and state.reset[src.id] or 0) - (CurTime() - (state.stamp or 0))
            draw.SimpleText("Capped " .. math.max(1, math.ceil(left / 60)) .. "m", F(14), right, h / 2, C.Gold, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        else
            UI.Num(string.Comma(used) .. " / " .. string.Comma(src.hourly), F(14), right, h / 2, used > 0 and C.Body or C.Faint, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end
end

local function PerkIcon(id)
    local perk = Leveling:GetPerk(id)
    return perk and perk:GetIcon()
end

local function Bonuses()
    local lply = LocalPlayer()
    local rows = {}
    local boost = lply:GetActivePerkLevel("xp_boost")
    if boost > 0 then
        rows[#rows + 1] = { "XP Boost rank " .. boost, "+" .. (boost * 3) .. "%", false, PerkIcon("xp_boost") }
    end
    if lply:GetActivePerkLevel("quick_study") > 0 then
        rows[#rows + 1] = { "Quick Study", "+25%", false, PerkIcon("quick_study") }
    end
    local prestige, _, prestCol = lply:GetPrestige()
    if prestige > 0 then
        if lply:GetLevel() < Leveling.Config.LevelLimit then
            rows[#rows + 1] = { "Prestige " .. UI.Roman(prestige), "+" .. math.floor(prestige * Leveling.Config.PrestigeXPBonus * 100 + 0.5) .. "%", false, UI.Ico.prestige, prestCol }
        else
            rows[#rows + 1] = { "Prestige " .. UI.Roman(prestige), "Off at level " .. Leveling.Config.LevelLimit, true, UI.Ico.prestige, C.Faint }
        end
    end
    return rows
end

function EARN:Init()
    UI.WarmGlyphs({ PerkIcon("xp_boost"), PerkIcon("quick_study") })

    self.Sources = UI.NewCard(self)
    self.Sources:DockPadding(S(12), S(12), S(6), S(12))
    self.SourceList = UI.Scroll(self.Sources)

    local src = Leveling.Sources
    for i, group in ipairs(src.Groups) do
        SourceSection(self.SourceList, group.name, i == 1)
        for _, item in ipairs(src.List) do
            if item.group == group.id then SourceRow(self.SourceList, item) end
        end
        for _, item in ipairs(src.Direct) do
            if item.group == group.id then SourceRow(self.SourceList, item) end
        end
    end

    self.Side = UI.NewCard(self)
    self.Side:DockPadding(S(12), S(12), S(12), S(12))

    self.Bonus = self.Side:Add("Panel")
    self.Bonus:Dock(TOP)
    self.Bonus.Paint = function(s, w, h)
        local lply = LocalPlayer()
        UI.Kicker("XP BONUS", S(2), S(11), UI.Ico.xp)
        local total = "+" .. math.floor((lply:GetXPMultiplier() - 1) * 100 + 0.5) .. "%"
        UI.Num(total, F(14), w - S(2), S(11), C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

        local rows = Bonuses()
        local y = S(26)
        if #rows == 0 then
            draw.RoundedBox(S(6), 0, y, w, S(44), UI.Theme("Background"))
            draw.SimpleText("No XP bonus yet", F(14), S(14), y + S(22), C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            return
        end
        local is = S(20)
        for _, row in ipairs(rows) do
            draw.RoundedBox(S(6), 0, y, w, S(36), C.Row)
            UI.DrawGlyph(row[4], S(12), y + S(18) - is / 2, is, row[5])
            draw.SimpleText(UI.Fit(row[1], F(15), w * 0.55), F(15), S(12) + is + S(12), y + S(18), C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            if row[3] then
                draw.SimpleText(row[2], F(13), w - S(14), y + S(18), C.Faint, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            else
                UI.Num(row[2], F(15), w - S(14), y + S(18), C.Body, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            end
            y = y + S(40)
        end
    end
    self.Bonus.Think = function(s)
        local n = #Bonuses()
        local tall = S(26) + (n == 0 and S(48) or n * S(40))
        if s:GetTall() ~= tall then s:SetTall(tall) end
    end
    self.Bonus:SetTall(S(26) + S(48))

    self.Recent = self.Side:Add("Panel")
    self.Recent:Dock(FILL)
    self.Recent:DockMargin(0, S(10), 0, 0)
    self.Recent.Paint = function(s, w, h)
        local state = Leveling.State
        UI.Kicker("RECENT XP", S(2), S(11), UI.Ico.history)
        if state and state.active == false then
            draw.SimpleText("Away, XP paused", F(14), w - S(2), S(11), C.Red, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end

        local log = state and state.log or {}
        local since = CurTime() - (state and state.stamp or CurTime())
        local y = S(26)

        if #log == 0 then
            draw.RoundedBox(S(6), 0, y, w, S(44), UI.Theme("Background"))
            draw.SimpleText("No XP yet this session", F(14), S(14), y + S(22), C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            return
        end

        local amountW = S(58)
        local is = S(18)
        local ax = S(12) + is + S(12)
        for _, entry in ipairs(log) do
            if y + S(36) > h then break end
            draw.RoundedBox(S(6), 0, y, w, S(36), C.Row)
            local reason = CleanReason(entry[2])
            UI.DrawGlyph(SourceIconFor(reason), S(12), y + S(18) - is / 2, is, C.Second)
            UI.Num("+" .. string.Comma(entry[1]), F(15), ax, y + S(18), C.Money, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            local age = ShortAge((entry[3] or 0) + since)
            local ageW = UI.Width(age, F(13))
            draw.SimpleText(age, F(13), w - S(14), y + S(18), C.Faint, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            draw.SimpleText(UI.Fit(reason, F(14), w - S(14) - ax - amountW - ageW - S(12)), F(14), ax + amountW, y + S(18), C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            y = y + S(40)
        end
    end
end

function EARN:PerformLayout(w, h)
    local gap = S(12)
    local sideW = math.Round(math.Clamp(w * 0.36, S(330), S(420)))

    self.Sources:SetPos(0, 0)
    self.Sources:SetSize(w - sideW - gap, h)

    self.Side:SetPos(w - sideW, 0)
    self.Side:SetSize(sideW, h)
end

vgui.Register("Leveling.Earn", EARN, "Panel")

