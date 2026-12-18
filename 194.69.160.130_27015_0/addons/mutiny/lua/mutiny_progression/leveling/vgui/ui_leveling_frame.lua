-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/leveling/vgui/ui_leveling_frame.lua
local PANEL = {}

local UI = Leveling.UI
local C = UI.C
local S = UI.S
local F = UI.Font

local TABS = {
    { name = "Overview", class = "Leveling.Main", icon = UI.Ico.overview },
    { name = "Earn XP", class = "Leveling.Earn", icon = UI.Ico.xp },
    { name = "Perks", class = "Leveling.Perks", icon = UI.Ico.points },
    { name = "Signature", class = "Leveling.Signature", icon = UI.Ico.signature },
    { name = "Prestige", class = "Leveling.Prestige", icon = UI.Ico.prestige },
    { name = "Leaderboard", class = "Leveling.Leaderboards", icon = UI.Ico.board },
    { name = "Admin", class = "Leveling.Admin", icon = UI.Ico.admin, admin = true },
}

local function Stats(lply)
    local rank = Leveling.MyPosition
    local points = lply:GetPerkPoints()
    return {
        { "SKILL POINTS", string.Comma(points), points > 0 and C.Text or C.Muted, UI.Ico.points, points > 0 and C.Body or C.Faint },
        { "CASH", UI.Money(lply:getDarkRPVar("money") or 0), C.Money, UI.Ico.cash, C.Money },
        { "XP BONUS", "+" .. math.floor((lply:GetXPMultiplier() - 1) * 100 + 0.5) .. "%", C.Body, UI.Ico.xp, C.Muted },
        { "RANK", rank and ("#" .. string.Comma(rank)) or (Leveling.TopData and "Unranked" or "..."), rank and C.Body or C.Muted, UI.Ico.board, rank and UI.Medals[rank] or C.Muted },
    }
end

local function PaintHeader(pnl, w, h)
    local lply = LocalPlayer()
    draw.RoundedBox(S(8), 0, 0, w, h, UI.Theme("Navbar"))

    local pad = S(18)
    local ky = S(16)
    local vy = S(55)
    local kicker = F(14)
    local value = F(24)
    local big = F(40)

    local x = w - pad
    local is = S(20)
    for _, stat in ipairs(Stats(lply)) do
        local lw = UI.Width(stat[1], kicker)
        draw.SimpleText(stat[1], kicker, x, ky, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
        local vw = UI.Num(stat[2], value, x, vy, stat[3], TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        UI.DrawGlyph(stat[4], x - vw - S(8) - is, vy - is / 2, is, stat[5])
        x = x - math.max(lw, vw + S(8) + is) - S(36)
    end
    local railRight = x + S(36) - S(40)

    local cx = pad
    local prestige, _, prestCol = lply:GetPrestige()
    if prestige > 0 then
        local roman = UI.Roman(prestige)
        draw.SimpleText("PRESTIGE", kicker, cx, ky, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(roman, big, cx, vy, prestCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        cx = cx + math.max(UI.Width("PRESTIGE", kicker), UI.Width(roman, big)) + S(28)
    end

    local cap = Leveling.Config.LevelLimit
    local level = lply:GetLevel()
    local maxed = level >= cap
    local levelText = tostring(level)
    draw.SimpleText("LEVEL", kicker, cx, ky, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    UI.Num(levelText, big, cx, vy, C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    cx = cx + math.max(UI.Width("LEVEL", kicker), UI.NumWidth("00", big)) + S(28)

    local railW = railRight - cx
    if railW < S(120) then return end

    local xp = lply:GetXP()
    local limit = Leveling:CalculateXPLimit(level)
    local left = math.max(0, limit - xp)
    local state = Leveling.State

    UI.Num(string.Comma(xp) .. " / " .. string.Comma(limit) .. " XP", kicker, cx, ky, C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

    local note, noteCol
    if state and state.active == false then
        note, noteCol = "Away, XP paused", C.Red
    elseif maxed then
        note, noteCol = string.Comma(left) .. " to next skill point", C.Muted
    else
        note, noteCol = string.Comma(left) .. " to level " .. (level + 1), C.Muted
    end
    local lw = UI.NumWidth(string.Comma(xp) .. " / " .. string.Comma(limit) .. " XP", kicker)
    draw.SimpleText(UI.Fit(note, kicker, railW - lw - S(16)), kicker, railRight, ky, noteCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

    local bh = S(10)
    UI.Rail(pnl, "XPFill", cx, vy - bh / 2, railW, bh, xp / math.max(1, limit), maxed and C.Gold or C.Accent)
end

function PANEL:Init()
    UI.BuildFonts()
    UI.WarmGlyphs(UI.Ico)
    if UI.SourceIcon then UI.WarmGlyphs(UI.SourceIcon) end

    local w = math.min(S(1100), ScrW() - S(40))
    local h = math.min(S(740), ScrH() - S(40))
    self:SetSize(w, h)
    self:Center()
    self:MakePopup()
    self:SetTitle("MUTINY Leveling")
    self:SetAlpha(0)
    self:AlphaTo(255, 0.18, 0)

    self.MtyHwWebOptOut = true
    self.F6Down = true

    local lply = LocalPlayer()

    self.Header = self:Add("Panel")
    self.Header:Dock(TOP)
    self.Header:DockMargin(S(16), S(14), S(16), S(10))
    self.Header:SetTall(S(84))
    self.Header.Paint = PaintHeader

    self.Nav = self:Add("Panel")
    self.Nav:Dock(TOP)
    self.Nav:DockMargin(S(16), 0, S(16), S(10))
    self.Nav:SetTall(S(40))

    if F4Menu and F4Menu.AddNavigator then
        self.Sidebar = self.Nav:Add("Panel")
        self.Sidebar:Dock(RIGHT)
        self.Sidebar:SetWide(S(110))
        self.Sidebar:DockMargin(S(10), 0, 0, 0)
        self.Sidebar:DockPadding(0, math.max(0, math.floor((S(40) - 30) / 2)), 0, 0)
    end

    self.Strip = self.Nav:Add("Panel")
    self.Strip:Dock(FILL)
    self.Strip.PerformLayout = function(s, sw, sh)
        local n = self.Panels and #self.Panels or 0
        if n == 0 then return end
        local inset = S(4)
        local seg = (sw - inset * 2) / n
        for i, tab in ipairs(self.Panels) do
            local x0 = math.Round(inset + seg * (i - 1))
            local x1 = math.Round(inset + seg * i)
            tab.Button:SetPos(x0, inset)
            tab.Button:SetSize(x1 - x0, sh - inset * 2)
        end
    end
    self.Strip.Paint = function(s, sw, sh)
        draw.RoundedBox(S(8), 0, 0, sw, sh, UI.Theme("Navbar"))
        local tab = self.Panels[self.Active]
        if not tab or not IsValid(tab.Button) then return end
        local bx, _ = tab.Button:GetPos()
        local x = UI.Glide(s, "ThumbX", bx, 16)
        local tw = UI.Glide(s, "ThumbW", tab.Button:GetWide(), 16)
        draw.RoundedBox(S(6), x, S(4), tw, sh - S(8), C.Accent)
    end

    self.Body = self:Add("Panel")
    self.Body:Dock(FILL)
    self.Body:DockMargin(S(16), 0, S(16), S(16))
    self.Body.Shift = 0
    self.Body.PerformLayout = function(s, bw, bh)
        for _, tab in ipairs(self.Panels) do
            if IsValid(tab.Panel) then
                tab.Panel:SetPos(math.Round(s.Shift), 0)
                tab.Panel:SetSize(bw, bh)
            end
        end
    end
    self.Body.Think = function(s)
        if s.Shift == 0 then return end
        s.Shift = Lerp(math.min(FrameTime() * 14, 1), s.Shift, 0)
        if math.abs(s.Shift) < 0.5 then s.Shift = 0 end
        s:InvalidateLayout()
    end

    self.Panels = {}
    for _, def in ipairs(TABS) do
        if not def.admin or Leveling:IsAdmin(lply) then
            local index = #self.Panels + 1
            local tab = { Name = def.name, Class = def.class }
            local btn = self.Strip:Add("DButton")
            btn:SetText("")
            btn.Paint = function(s, bw, bh)
                local on = self.Active == index
                local A = UI.HoverAmt(s, s:IsHovered() and not on, 12)
                UI.Overlay(0, 0, bw, bh, A)
                local t = UI.Glide(s, "OnAmt", on and 1 or 0, 14)
                local col = UI.Mix(s, "TextCol", C.Second, C.Text, math.max(t, A * 0.6))
                local is = S(16)
                local gap = S(8)
                local text = UI.Fit(def.name, F(16), bw - S(12) - is - gap)
                local x0 = math.floor((bw - is - gap - UI.Width(text, F(16))) / 2)
                UI.DrawGlyph(def.icon, x0, math.floor((bh - is) / 2), is, col)
                draw.SimpleText(text, F(16), x0 + is + gap, bh / 2, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
            btn.DoClick = function()
                self:SetActive(index)
            end
            tab.Button = btn
            self.Panels[index] = tab
        end
    end

    if IsValid(self.Sidebar) then
        F4Menu:AddNavigator(self)
    end

    self:SetActive(1, true)

    Leveling:RequestTopData()
    Leveling:WatchState(true)
end

function PANEL:SetActive(index, instant)
    local tab = self.Panels[index]
    if not tab or self.Active == index then return end

    local prev = self.Active and self.Panels[self.Active]
    if prev and IsValid(prev.Panel) then prev.Panel:SetVisible(false) end

    if not IsValid(tab.Panel) then
        tab.Panel = vgui.Create(tab.Class, self.Body)
        tab.Panel.Frame = self
    end

    local dir = (self.Active and index < self.Active) and -1 or 1
    self.Active = index

    tab.Panel:SetVisible(true)
    if instant then
        tab.Panel:SetAlpha(255)
        self.Body.Shift = 0
    else
        tab.Panel:SetAlpha(0)
        tab.Panel:AlphaTo(255, 0.16, 0)
        self.Body.Shift = dir * S(14)
    end
    self.Body:InvalidateLayout(true)

    if tab.Panel.OnSwitchedTo then tab.Panel:OnSwitchedTo() end
end

function PANEL:GetPage(name)
    for i, tab in ipairs(self.Panels) do
        if tab.Name == name then return i, tab end
    end
end

function PANEL:SetTabByName(name)
    local index = self:GetPage(name)
    if index then self:SetActive(index) end
    local _, tab = self:GetPage(name)
    return tab and tab.Panel
end

function PANEL:OpenPerk(perk)
    if perk:IsLegacy() then
        self:SetTabByName("Prestige")
    elseif perk:IsSignature() then
        self:SetTabByName("Signature")
    else
        local page = self:SetTabByName("Perks")
        if IsValid(page) and page.Select then page:Select(perk:GetID()) end
    end
end

function PANEL:Think()
    if self.BaseClass.Think then
        self.BaseClass.Think(self)
    end

    if gui.IsGameUIVisible() and self:IsVisible() then
        gui.HideGameUI()
        self:Remove()
        return
    end

    if self.F6Down and not input.IsKeyDown(KEY_F6) then
        self.F6Down = false
    elseif not self.F6Down and input.IsKeyDown(KEY_F6) and self:IsVisible() then
        self:Remove()
    end
end

function PANEL:OnRemove()
    if self.BaseClass.OnRemove then
        self.BaseClass.OnRemove(self)
    end
    Leveling.LastMenuClose = CurTime()
    Leveling:WatchState(false)
    if Leveling.Frame == self then
        Leveling.Frame = nil
    end
end

vgui.Register("Leveling.Frame", PANEL, "XeninUI.Frame")

hook.Add("InitPostEntity", "Leveling.WarmIcons", function()
    timer.Simple(10, function()
        if not XeninUI or not XeninUI.WarmIcons then return end
        if not Leveling or not Leveling.GetAllPerks then return end

        local ids = { Leveling.Config.PrestigeIcon }

        local UIs = Leveling.UI
        for _, set in ipairs({ UIs and UIs.Ico or {}, UIs and UIs.SourceIcon or {} }) do
            for _, id in pairs(set) do
                ids[#ids + 1] = id
            end
        end

        for _, perk in pairs(Leveling:GetAllPerks()) do
            local icon = perk:GetIcon()
            if isstring(icon) and icon ~= "" and not string.StartsWith(icon, "material") then
                ids[#ids + 1] = icon
            end
        end

        XeninUI:WarmIcons(ids)
    end)
end)

if IsValid(Leveling.Frame) then
    Leveling.Frame:Remove()
end

