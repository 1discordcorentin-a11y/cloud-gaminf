-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/leveling/vgui/ui_leveling_admin.lua
local UI = Leveling.UI
local C = UI.C
local S = UI.S
local F = UI.Font

local function Entry(parent, placeholder)
    local entry = vgui.Create("DTextEntry", parent)
    entry:SetFont(F(16))
    entry:SetNumeric(true)
    entry:SetDrawLanguageID(false)
    entry:SetPaintBackground(false)
    entry.Paint = function(s, w, h)
        draw.RoundedBox(S(6), 0, 0, w, h, UI.Theme("Background"))
        if s:GetText() == "" and placeholder then
            draw.SimpleText(placeholder, F(16), S(10), h / 2, C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
        s:DrawTextEntryText(C.Body, C.Accent, C.Body)
    end
    return entry
end

local function Popup(title, w, h)
    local frame = vgui.Create("XeninUI.Frame")
    frame:SetSize(w, h)
    frame:Center()
    frame:MakePopup()
    frame:SetTitle(title)
    frame.MtyHwWebOptOut = true

    local body = frame:Add("Panel")
    body:Dock(FILL)
    body:DockPadding(S(16), S(14), S(16), S(16))
    return frame, body
end

local function PromptNumber(title, prompt, confirmLabel, onValue)
    local frame, body = Popup(title, S(420), S(206))

    local label = body:Add("Panel")
    label:Dock(TOP)
    label:SetTall(S(20))
    label.Paint = function(s, w, h)
        draw.SimpleText(UI.Fit(prompt, F(14), w), F(14), 0, h / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local entry = Entry(body)
    entry:Dock(TOP)
    entry:DockMargin(0, S(8), 0, 0)
    entry:SetTall(S(38))

    local function submit()
        local num = tonumber(string.Trim(entry:GetText() or ""))
        frame:Remove()
        if num then onValue(num) end
    end
    entry.OnEnter = submit

    local btns = body:Add("Panel")
    btns:Dock(BOTTOM)
    btns:SetTall(S(36))

    local confirm = UI.Btn(btns, confirmLabel, "confirm", submit)
    confirm:Dock(RIGHT)
    confirm:SetWide(S(110))

    local cancel = UI.Btn(btns, "Cancel", "secondary", function() frame:Remove() end)
    cancel:Dock(RIGHT)
    cancel:SetWide(S(110))
    cancel:DockMargin(0, 0, S(8), 0)

    timer.Simple(0, function()
        if IsValid(entry) then entry:RequestFocus() end
    end)
end

local function BuildActions()
    return {
        {
            text = "Level",
            kind = "well",
            run = function(sid, label)
                PromptNumber("Set level", "Enter the level to set " .. label .. " to.", "Set", function(num)
                    num = math.Clamp(math.floor(num), 1, 255)
                    net.Start("Leveling:Admin:SetLevel")
                        net.WriteString(sid)
                        net.WriteUInt(num, 8)
                    net.SendToServer()
                end)
            end,
        },
        {
            text = "Add XP",
            kind = "well",
            run = function(sid, label)
                PromptNumber("Add XP", "Enter the XP to add to " .. label .. ".", "Add", function(num)
                    num = math.Clamp(math.floor(num), 0, 4294967295)
                    net.Start("Leveling:Admin:AddXP")
                        net.WriteString(sid)
                        net.WriteUInt(num, 32)
                    net.SendToServer()
                end)
            end,
        },
        {
            text = "Points",
            kind = "well",
            run = function(sid, label)
                PromptNumber("Set skill points", "Enter the skill points to set " .. label .. " to.", "Set", function(num)
                    num = math.Clamp(math.floor(num), 0, 65535)
                    net.Start("Leveling:Admin:SetPerkPoints")
                        net.WriteString(sid)
                        net.WriteUInt(num, 16)
                    net.SendToServer()
                end)
            end,
        },
        {
            text = "Unlocks",
            kind = "destructive",
            run = function(sid, label)
                XeninUI:SimpleQuery("Reset unlocks", "Reset the unlocks of " .. label .. "?", "Reset", function()
                    net.Start("Leveling:Admin:ResetUnlocks")
                        net.WriteString(sid)
                    net.SendToServer()
                end, "Cancel")
            end,
        },
        {
            text = "Equips",
            kind = "destructive",
            run = function(sid, label)
                XeninUI:SimpleQuery("Reset equips", "Reset the equips of " .. label .. "?", "Reset", function()
                    net.Start("Leveling:Admin:ResetEquips")
                        net.WriteString(sid)
                    net.SendToServer()
                end, "Cancel")
            end,
        },
        {
            text = "Wipe",
            kind = "destructive",
            run = function(sid, label)
                XeninUI:SimpleQuery("Full reset", "Fully reset " .. label .. "? This wipes their level, XP and points.", "Reset", function()
                    net.Start("Leveling:Admin:Reset")
                        net.WriteString(sid)
                    net.SendToServer()
                end, "Cancel")
            end,
        },
    }
end

local PANEL = {}

function PANEL:Init()
    self.Actions = BuildActions()
    self.Query = ""

    self.Top = self:Add("Panel")
    self.Top:Dock(TOP)
    self.Top:SetTall(S(40))
    self.Top:DockMargin(0, 0, 0, S(10))

    self.Search = vgui.Create("XeninUI.TextEntry", self.Top)
    self.Search:Dock(LEFT)
    self.Search:SetWide(S(320))
    self.Search:SetBackgroundColor(UI.Theme("Navbar"))
    self.Search:SetRounded(S(8))
    self.Search:SetPlaceholder("Search players online")
    self.Search:SetFont(F(15))
    self.Search.textentry:DockMargin(S(38), S(4), S(12), S(4))
    self.Search.PaintOver = function(s, w, h)
        local is = S(16)
        UI.DrawGlyph(UI.Ico.search, S(14), (h - is) / 2, is, C.Muted)
    end
    self.Search:SetUpdateOnType(true)
    self.Search.OnValueChange = function(s, text)
        self.Query = string.lower(string.Trim(text or ""))
        self:Fill()
    end

    self.Offline = UI.Btn(self.Top, "Offline player", "secondary", function()
        self:OpenOfflineFrame()
    end)
    self.Offline:Dock(RIGHT)
    self.Offline:SetWide(S(160))
    self.Offline.Paint = function(s, w, h)
        local def = UI.Kinds.secondary
        local A = UI.HoverAmt(s, s:IsHovered(), 12)
        local P = UI.Press(s)
        draw.RoundedBox(S(8), 0, P, w, h - P, UI.Mix(s, "FillCol", UI.Theme("Navbar"), def[2], A))
        local is = S(16)
        local gap = S(8)
        local x0 = math.floor((w - is - gap - UI.Width(s.Label, F(15))) / 2)
        local cy = P + (h - P) / 2
        UI.DrawGlyph(UI.Ico.user, x0, cy - is / 2, is, C.Muted)
        draw.SimpleText(s.Label, F(15), x0 + is + gap, cy, C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    self.Card = UI.NewCard(self)
    self.Card:Dock(FILL)
    self.Card:DockPadding(S(12), S(12), S(6), S(12))
    self.List = UI.Scroll(self.Card)

    self.Players = { LocalPlayer() }
    for _, ply in ipairs(player.GetAll()) do
        if ply ~= LocalPlayer() and not ply:IsBot() then
            self.Players[#self.Players + 1] = ply
        end
    end

    self:Fill()
end

function PANEL:Fill()
    local list = self.List
    list:Clear()

    local shown = {}
    for _, ply in ipairs(self.Players) do
        if IsValid(ply) and (self.Query == "" or string.find(string.lower(ply:Nick()), self.Query, 1, true)) then
            shown[#shown + 1] = ply
        end
    end

    UI.Section(list, "Online", #shown .. (#shown == 1 and " player" or " players"), true, UI.Ico.group)

    for _, ply in ipairs(shown) do
        self:AddPlayerRow(ply)
    end

    if #shown == 0 then
        UI.Blank(list, "Nobody online matches that name")
    end
end

function PANEL:AddPlayerRow(ply)
    local sid = ply:SteamID64()
    local cachedName = ply:Nick()
    local isMe = ply == LocalPlayer()

    local row = vgui.Create("Panel")
    self.List:Add(row)
    row:Dock(TOP)
    row:SetTall(S(56))
    row:DockMargin(0, 0, S(6), S(6))

    row.Avatar = UI.Avatar(row)
    if IsValid(row.Avatar.avatar) then
        row.Avatar.avatar:SetSteamID(sid, 64)
    end

    row.Btns = {}
    for _, act in ipairs(self.Actions) do
        local a = act
        local btn = UI.Btn(row, a.text, a.kind, function()
            a.run(sid, cachedName)
        end)
        btn.Font = F(14)
        row.Btns[#row.Btns + 1] = btn
    end

    row.PerformLayout = function(s, w, h)
        local av = S(36)
        s.Avatar:SetPos(S(10), math.floor((h - av) / 2))
        s.Avatar:SetSize(av, av)

        local bw, bh = S(74), S(32)
        local gap = S(6)
        local x = w - S(12)
        for i = #s.Btns, 1, -1 do
            x = x - bw
            s.Btns[i]:SetSize(bw, bh)
            s.Btns[i]:SetPos(x, math.floor((h - bh) / 2))
            x = x - gap
            if i == 4 then x = x - S(8) end
        end
    end

    row.Paint = function(s, w, h)
        draw.RoundedBox(S(6), 0, 0, w, h, isMe and C.RowSel or C.Row)

        local tx = S(10) + S(36) + S(14)
        local maxW = w - tx - (S(74) + S(6)) * 6 - S(36)

        local name, sub, subCol = cachedName, "Offline", C.Faint
        if IsValid(ply) then
            name = ply:Nick()
            local points = ply:GetPerkPoints()
            sub = ply:GetLevel() .. ", " .. string.Comma(ply:GetXP()) .. " XP, " .. string.Comma(points) .. (points == 1 and " point" or " points")
            local prestige = ply:GetNW2Int("Leveling:Prestige", 0)
            if prestige > 0 then
                sub = "Prestige " .. UI.Roman(prestige) .. ", level " .. sub
            else
                sub = "Level " .. sub
            end
            subCol = C.Muted
        end

        draw.SimpleText(UI.Fit(name, F(16), maxW), F(16), tx, h / 2 - S(9), C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(UI.Fit(sub, F(13), maxW), F(13), tx, h / 2 + S(10), subCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
end

function PANEL:OpenOfflineFrame()
    local frame, body = Popup("Offline player", S(520), S(248))

    local entry = Entry(body, "SteamID64")
    entry:Dock(TOP)
    entry:SetTall(S(38))

    local grid = body:Add("Panel")
    grid:Dock(FILL)
    grid:DockMargin(0, S(12), 0, 0)

    for _, act in ipairs(self.Actions) do
        local a = act
        UI.Btn(grid, a.text, a.kind, function()
            local sid = string.Trim(entry:GetText() or "")
            if #sid ~= 17 or not string.match(sid, "^%d+$") then
                LocalPlayer():LevelingAlert("Enter a valid SteamID64 first.")
                return
            end
            a.run(sid, sid)
        end)
    end

    grid.PerformLayout = function(s, w, h)
        local gap = S(8)
        local cols, rows = 3, 2
        local bw = math.floor((w - gap * (cols - 1)) / cols)
        local bh = math.floor((h - gap * (rows - 1)) / rows)
        for i, btn in ipairs(s:GetChildren()) do
            local col = (i - 1) % cols
            local r = math.floor((i - 1) / cols)
            btn:SetPos(col * (bw + gap), r * (bh + gap))
            btn:SetSize(bw, bh)
        end
    end

    timer.Simple(0, function()
        if IsValid(entry) then entry:RequestFocus() end
    end)
end

vgui.Register("Leveling.Admin", PANEL, "Panel")

