-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/leveling/vgui/ui_leveling_leaderboards.lua
local UI = Leveling.UI
local C = UI.C
local S = UI.S
local F = UI.Font

local function Columns(w)
    local xp = w - S(16)
    local level = xp - S(170)
    local prestige = level - S(120)
    return S(52), S(66), S(116), prestige, level, xp
end

local function PaintEntry(pnl, w, h, pos, name, level, prestige, totalXP, sub)
    local rankR, avX, nameX, prestR, levelR, xpR = Columns(w)
    local cy = h / 2

    if pos then
        local medal = UI.Medals[pos]
        UI.Num(string.Comma(pos), F(18), rankR, cy, medal or C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    elseif sub then
        local is = S(20)
        UI.DrawGlyph(UI.Ico.board, rankR - is, cy - is / 2, is, C.Faint)
    end

    local prestCol = prestige > 0 and Leveling:GetPrestigeColor(prestige) or C.Body
    local is = S(14)
    local maxW = prestR - UI.Width("IV", F(16)) - is - S(30) - nameX
    if sub then
        draw.SimpleText(UI.Fit(name, F(16), maxW), F(16), nameX, cy - S(9), prestCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        local us = S(12)
        UI.DrawGlyph(UI.Ico.user, nameX, cy + S(10) - us / 2, us, C.Muted)
        draw.SimpleText(UI.Fit(sub, F(13), maxW - us - S(6)), F(13), nameX + us + S(6), cy + S(10), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    else
        draw.SimpleText(UI.Fit(name, F(16), maxW), F(16), nameX, cy, prestCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    if prestige > 0 then
        local roman = UI.Roman(prestige)
        draw.SimpleText(roman, F(16), prestR, cy, prestCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        UI.DrawGlyph(UI.Ico.prestige, prestR - UI.Width(roman, F(16)) - S(6) - is, cy - is / 2, is, prestCol)
    end
    UI.Num(level, F(16), levelR, cy, C.Body, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    UI.Num(string.Comma(totalXP), F(16), xpR, cy, C.Body, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
end

local function PlaceAvatar(row, h)
    local _, avX = Columns(row:GetWide())
    local av = S(36)
    row.Avatar:SetPos(avX, math.floor((h - av) / 2))
    row.Avatar:SetSize(av, av)
end

local PANEL = {}

function PANEL:Init()
    local lply = LocalPlayer()

    self.Card = UI.NewCard(self)
    self.Card:Dock(FILL)
    self.Card:DockPadding(S(12), S(12), S(6), S(12))

    self.Me = self.Card:Add("Panel")
    self.Me:Dock(TOP)
    self.Me:SetTall(S(56))
    self.Me:DockMargin(0, 0, S(6), 0)
    self.Me.Avatar = UI.Avatar(self.Me)
    self.Me.Avatar:SetPlayer(lply, 64)
    self.Me.PerformLayout = function(s, w, h) PlaceAvatar(s, h) end
    self.Me.Paint = function(s, w, h)
        draw.RoundedBox(S(6), 0, 0, w, h, C.RowSel)
        local pos = Leveling.MyPosition
        local sub
        if not Leveling.TopData then
            sub = "Loading your rank"
        elseif pos then
            sub = "You"
        else
            sub = "You, not ranked yet"
        end
        PaintEntry(s, w, h, pos, lply:Name(), lply:GetLevel(), (lply:GetPrestige()), lply.LevelingData and lply.LevelingData.TotalXP or 0, sub)
    end

    self.Head = self.Card:Add("Panel")
    self.Head:Dock(TOP)
    self.Head:SetTall(S(22))
    self.Head:DockMargin(0, S(14), S(6), S(4))
    self.Head.Paint = function(s, w, h)
        local vb = self.Scroll.VBar
        local inner = w - ((vb and vb.Enabled) and vb:GetWide() or 0)
        local _, _, _, prestR, levelR, xpR = Columns(inner)
        UI.Kicker("TOP " .. Leveling.Config.TopLimit, S(2), h / 2, UI.Ico.board)
        draw.SimpleText("PRESTIGE", F(14), prestR, h / 2, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        draw.SimpleText("LEVEL", F(14), levelR, h / 2, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        draw.SimpleText("TOTAL XP", F(14), xpR, h / 2, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    self.Scroll = UI.Scroll(self.Card)

    hook.Add("Leveling:TopData", self, function()
        if not IsValid(self) then return end
        if self:IsVisible() then
            self:Fill()
        else
            self.Dirty = true
        end
    end)

    Leveling:RequestTopData()
    self:Fill()
end

function PANEL:AddRow(data, pos)
    local row = vgui.Create("Panel")
    self.Scroll:Add(row)
    row:Dock(TOP)
    row:SetTall(S(52))
    row:DockMargin(0, 0, S(6), S(6))

    row.Avatar = UI.Avatar(row)
    if IsValid(row.Avatar.avatar) then
        row.Avatar.avatar:SetSteamID(data.SteamID64 or "0", 64)
    end
    row.PerformLayout = function(s, w, h) PlaceAvatar(s, h) end

    local name = data.LastName or "Unknown"
    local level = data.Level or 1
    local prestige = data.Prestige or 0
    local totalXP = data.TotalXP or 0
    local isMe = data.SteamID64 == LocalPlayer():SteamID64()

    row.Paint = function(s, w, h)
        draw.RoundedBox(S(6), 0, 0, w, h, isMe and C.RowSel or C.Row)
        PaintEntry(s, w, h, pos, name, level, prestige, totalXP)
    end
end

function PANEL:AddSkeleton(i)
    local row = vgui.Create("Panel")
    self.Scroll:Add(row)
    row:Dock(TOP)
    row:SetTall(S(52))
    row:DockMargin(0, 0, S(6), S(6))
    row.Paint = function(s, w, h)
        local rankR, avX, nameX, prestR, levelR, xpR = Columns(w)
        draw.RoundedBox(S(6), 0, 0, w, h, C.Row)
        draw.RoundedBox(S(18), avX, (h - S(36)) / 2, S(36), S(36), C.Floor)
        draw.RoundedBox(S(4), nameX, h / 2 - S(6), S(90) + (i % 3) * S(34), S(12), C.Floor)
        draw.RoundedBox(S(4), levelR - S(26), h / 2 - S(6), S(26), S(12), C.Floor)
        draw.RoundedBox(S(4), xpR - S(76), h / 2 - S(6), S(76), S(12), C.Floor)
    end
end

function PANEL:Fill()
    self.Scroll:Clear()

    local data = Leveling.TopData

    if not data then
        for i = 1, 7 do self:AddSkeleton(i) end
        return
    end

    if #data == 0 then
        UI.Blank(self.Scroll, "Nobody is ranked yet")
        return
    end

    for i, row in ipairs(data) do
        self:AddRow(row, i)
    end
end

function PANEL:Think()
    local vb = self.Scroll.VBar
    local inset = (vb and vb.Enabled) and vb:GetWide() or 0
    if self.MeInset ~= inset then
        self.MeInset = inset
        self.Me:DockMargin(0, 0, S(6) + inset, 0)
        self.Card:InvalidateLayout()
    end
end

function PANEL:OnSwitchedTo()
    if self.Dirty then
        self.Dirty = false
        self:Fill()
    end
end

vgui.Register("Leveling.Leaderboards", PANEL, "Panel")

