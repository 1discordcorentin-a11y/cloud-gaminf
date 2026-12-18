-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/giveaway/cl_giveaway.lua
MutinyGiveaway = MutinyGiveaway or {}
MutinyGiveaway.UI = MutinyGiveaway.UI or {}

local UI = MutinyGiveaway.UI

local IsValid = IsValid
local math = math
local string = string
local surface = surface
local draw = draw
local RealTime = RealTime
local FrameTime = FrameTime
local Lerp = Lerp

local C = {
    Text = Color(255, 255, 255),
    Body = Color(220, 220, 220),
    Second = Color(180, 180, 180),
    Muted = Color(150, 150, 150),
    Faint = Color(105, 105, 105),
    Candy = Color(255, 140, 45),
    Dark = Color(21, 21, 21),
    Row = Color(49, 49, 49),
    RowSel = Color(56, 56, 56),
    Stage = Color(24, 24, 24),
    Floor = Color(36, 36, 36),
    Contact = Color(0, 0, 0, 70),
}
UI.C = C

local RARITY_FALLBACK = {
    Legendary = Color(211, 44, 230),
    Glitched = Color(0, 230, 200),
    Mythical = Color(238, 0, 255),
}

local SHEET_DIR = "mutiny_giveaway"
local SHEET_RETRY = 30
local SHEET_FPS = 9
local PNG_MAGIC = "\137PNG\r\n\26\n"

local function Cfg()
    return MutinyGiveaway.Config or {}
end

local function Category(id)
    for _, cat in ipairs(Cfg().Categories or {}) do
        if cat.id == id then return cat end
    end
end

local function Prize(catId, pos)
    local cat = Category(catId)
    local tier = (Cfg().Ladder or {})[pos]
    if not (cat and cat.pet and tier and cat.pet.items and cat.pet.items[pos]) then return end
    return {
        item = "ITEM_" .. cat.pet.items[pos],
        rarity = tier.rarity,
        name = cat.pet.name,
        money = tier.money or 0,
        eggs = tier.eggs or 0,
    }
end

local MUI = MutinyUI
local S, jf, Fit, Wrap, Num, Ellipse, Hover, Press, Pill, Section = MUI.S, MUI.Font, MUI.Fit, MUI.Wrap, MUI.Num, MUI.Ellipse, MUI.Hover, MUI.Press, MUI.Pill, MUI.Section

local function Ease(t)
    t = math.Clamp(t, 0, 1)
    return 1 - (1 - t) ^ 3
end

local function RarityColor(rarity)
    if PetGrowth and PetGrowth.GetRarityColor then
        local col = PetGrowth.GetRarityColor(rarity)
        if col and col ~= color_white then return col end
    end
    return RARITY_FALLBACK[rarity] or C.Body
end

local function Trim(s)
    return (string.gsub(s, "%.?0+$", ""))
end

local function Short(n)
    n = tonumber(n) or 0
    if n >= 1e9 then return Trim(string.format("%.2f", n / 1e9)) .. "B" end
    if n >= 1e6 then return Trim(string.format("%.2f", n / 1e6)) .. "M" end
    if n >= 1e4 then return Trim(string.format("%.1f", n / 1e3)) .. "K" end
    return string.Comma(math.floor(n))
end

local function Duration(secs)
    secs = math.max(0, math.floor(tonumber(secs) or 0))
    local d = math.floor(secs / 86400)
    local h = math.floor((secs % 86400) / 3600)
    local m = math.floor((secs % 3600) / 60)
    if d > 0 then return d .. "d " .. h .. "h" end
    if h > 0 then return h .. "h " .. m .. "m" end
    return m .. "m"
end

local function Value(catId, v)
    v = tonumber(v) or 0
    if catId == "playtime" then return Duration(v) end
    if catId == "wagered" then return "$" .. Short(v) end
    return string.Comma(math.floor(v))
end

local function Countdown(secs)
    secs = math.max(0, math.floor(secs))
    local d = math.floor(secs / 86400)
    local h = math.floor((secs % 86400) / 3600)
    local m = math.floor((secs % 3600) / 60)
    local s = secs % 60
    if d > 0 then return string.format("%dd %02d:%02d:%02d", d, h, m, s) end
    return string.format("%02d:%02d:%02d", h, m, s)
end

local function PrizeLine(prize)
    local parts = {}
    if prize.money > 0 then parts[#parts + 1] = "$" .. Short(prize.money) end
    if prize.eggs > 0 then parts[#parts + 1] = prize.eggs .. " " .. ((Cfg().Egg or {}).name or "Pet Egg") .. (prize.eggs == 1 and "" or "s") end
    return table.concat(parts, " and ")
end

local function Data()
    return MutinyGiveaway.Data or {}
end

local function MyVal(id)
    local me = Data().me or {}
    return tonumber(me[id]) or 0
end

local function MyRank(id)
    local me = Data().me or {}
    return me.ranks and tonumber(me.ranks[id]) or nil
end

local function Tops(id)
    return (Data().tops or {})[id] or {}
end

local function Winners(id)
    local w = Data().winners
    return w and w[id]
end

function MutinyGiveaway.Remaining()
    local endsAt = GetGlobalFloat("MutinyGiveawayEndsAt", 0)
    if endsAt > 0 then return math.max(0, endsAt - CurTime()) end
    if MutinyGiveaway.Data then
        local base = MutinyGiveaway.RecvAt or CurTime()
        return math.max(0, (MutinyGiveaway.EndsIn0 or 0) - (CurTime() - base))
    end
    return math.max(0, (Cfg().EndTime or 0) - os.time())
end

UI.Sheets = UI.Sheets or {}

local function ValidPng(body)
    return isstring(body) and #body > 1024 and string.sub(body, 1, 8) == PNG_MAGIC and string.sub(body, -8, -5) == "IEND"
end

local function SheetFile(species)
    local name = string.match(string.format(Cfg().SheetURL or "", species), "([%w_%-]+)%.png$")
    return SHEET_DIR .. "/" .. (name or ((Cfg().Round or "gw") .. "_" .. species)) .. ".png"
end

local function SheetLoad(entry, path)
    local mat = Material("data/" .. path, "smooth mips")
    if mat and not mat:IsError() then
        entry.mat = mat
    end
end

local function Sheet(species)
    if not species then return nil end
    local entry = UI.Sheets[species]
    if not entry then
        entry = {}
        UI.Sheets[species] = entry
    end
    if entry.mat then return entry.mat end
    if entry.busy or (entry.retryAt and SysTime() < entry.retryAt) then return nil end
    local path = SheetFile(species)
    if not entry.checked then
        entry.checked = true
        if file.Exists(path, "DATA") and ValidPng(file.Read(path, "DATA")) then
            SheetLoad(entry, path)
            if entry.mat then return entry.mat end
        end
    end
    entry.busy = true
    local function fail()
        entry.busy = false
        entry.retryAt = SysTime() + SHEET_RETRY
    end
    http.Fetch(string.format(Cfg().SheetURL or "https://cdn.mty.gg/giveaway/hw26_%s.png", species), function(body, _, _, code)
        if code ~= 200 or not ValidPng(body) then return fail() end
        file.CreateDir(SHEET_DIR)
        file.Write(path, body)
        entry.busy = false
        SheetLoad(entry, path)
        if not entry.mat then entry.retryAt = SysTime() + SHEET_RETRY end
    end, fail)
    return nil
end

local function DrawCell(idx, x, y, size, alpha)
    local cfg = Cfg()
    local cols, rows = cfg.SheetCols or 8, cfg.SheetRows or 4
    local cw, ch = 1 / cols, 1 / rows
    local u0 = (idx % cols) * cw
    local v0 = math.floor(idx / cols) * ch
    local hu, hv = 0.5 / (cols * 256), 0.5 / (rows * 256)
    surface.SetDrawColor(255, 255, 255, alpha)
    surface.DrawTexturedRectUV(x, y, size, size, u0 + hu, v0 + hv, u0 + cw - hu, v0 + ch - hv)
end

local function DrawPet(species, x, y, size, alpha, animate)
    local mat = Sheet(species)
    if not mat then return false end
    alpha = alpha or 255
    surface.SetMaterial(mat)
    if not animate then
        DrawCell(0, x, y, size, alpha)
        return true
    end
    local frames = Cfg().SheetFrames or 32
    local f = (RealTime() * SHEET_FPS) % frames
    local i = math.floor(f)
    local blend = math.Clamp((f - i - 0.6) / 0.4, 0, 1)
    if blend >= 1 then
        DrawCell((i + 1) % frames, x, y, size, alpha)
        return true
    end
    DrawCell(i, x, y, size, alpha * (1 - blend * 0.5))
    if blend > 0 then
        DrawCell((i + 1) % frames, x, y, size, alpha * blend)
    end
    return true
end

local function Avatar(parent, sid, isLocal)
    local av = parent:Add("XeninUI.Avatar")
    av:SetVertices(30)
    av:SetMouseInputEnabled(false)
    if isLocal then
        av:SetPlayer(LocalPlayer(), 64)
    elseif IsValid(av.avatar) then
        av.avatar:SetSteamID(sid or "0", 64)
    end
    if IsValid(av.avatar) then av.avatar:SetMouseInputEnabled(false) end
    return av
end

local function Entrance(pnl, delay, slide)
    pnl.Born = RealTime() + (delay or 0)
    pnl:SetAlpha(0)
    local think = pnl.Think
    pnl.Think = function(s)
        local a = Ease((RealTime() - s.Born) / 0.24)
        s:SetAlpha(255 * a)
        s.Off = (1 - a) * (slide or S(10))
        if think then think(s) end
    end
end

local function RankColor(cat, rank)
    if not rank then return C.Muted end
    if cat.draw == "pool" then
        return rank <= (Cfg().PlaytimePool or 25) and C.Body or C.Muted
    end
    local tier = (Cfg().Ladder or {})[rank]
    if tier then return RarityColor(tier.rarity) end
    return C.Muted
end

local function MeStatus(cat)
    local id = cat.id
    local v = MyVal(id)
    local rank = MyRank(id)
    local tops = Tops(id)
    local w = Winners(id)
    if w then
        local sid = LocalPlayer():SteamID64()
        for pos, row in pairs(w) do
            if row.sid == sid then
                local prize = Prize(id, pos)
                if prize then
                    return "You won the " .. prize.rarity .. " " .. prize.name, RarityColor(prize.rarity)
                end
            end
        end
        return "This category has been drawn", C.Muted
    end
    if v <= 0 then return "Not on the board yet", C.Faint end
    if cat.draw == "pool" then
        local pool = Cfg().PlaytimePool or 25
        if rank and rank <= pool then return "In the draw", C.Candy end
        local edge = tops[pool]
        if edge then return Value(id, math.max(1, edge.v - v)) .. " behind the draw", C.Muted end
        return "In the draw", C.Candy
    end
    if rank and rank <= 3 then
        local tier = (Cfg().Ladder or {})[rank]
        return "In prize position", tier and RarityColor(tier.rarity) or C.Candy
    end
    local third = tops[3]
    if third then return Value(id, math.max(1, third.v - v)) .. " behind 3rd place", C.Muted end
    return "In prize position", C.Candy
end

local function BoardRow(list, cat, row, pos, delay)
    local isMe = row.sid == LocalPlayer():SteamID64()
    local pnl = vgui.Create("Panel")
    list:Add(pnl)
    pnl:Dock(TOP)
    pnl:SetTall(S(44))
    pnl:DockMargin(0, 0, S(6), S(6))
    pnl.Avatar = Avatar(pnl, row.sid, false)
    local avSize = S(28)
    pnl.Avatar:SetSize(avSize, avSize)
    pnl.Think = function(s)
        s.Avatar:SetPos(S(52) + (s.Off or 0), (s:GetTall() - avSize) / 2)
    end
    Entrance(pnl, delay)
    local name = (row.nick ~= "" and row.nick or "Unknown") .. (isMe and "  (you)" or "")
    pnl.Paint = function(s, w, h)
        local off = s.Off or 0
        local A = Hover(s, s:IsHovered(), 12)
        draw.RoundedBox(S(6), 0, 0, w, h, isMe and C.RowSel or C.Row)
        Num(tostring(pos), jf(16), S(30) + off, h / 2, RankColor(cat, pos), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        local grow = Ease((RealTime() - s.Born) / 0.7)
        local valueText = Value(cat.id, row.v * grow)
        surface.SetFont(jf(15))
        local vw = surface.GetTextSize(valueText)
        local tx = S(52) + avSize + S(10) + off
        draw.SimpleText(Fit(name, jf(15), w - tx - vw - S(28)), jf(15), tx, h / 2, isMe and C.Text or C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        Num(valueText, jf(15), w - S(14), h / 2, C.Body, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        if A > 0.01 then
            draw.RoundedBox(S(6), 0, 0, w, h, ColorAlpha(color_white, 8 * A))
        end
    end
end

local function WinnerRow(list, cat, row, pos, delay)
    local prize = Prize(cat.id, pos)
    local col = prize and RarityColor(prize.rarity) or C.Body
    local isMe = row.sid == LocalPlayer():SteamID64()
    local pnl = vgui.Create("Panel")
    list:Add(pnl)
    pnl:Dock(TOP)
    pnl:SetTall(S(54))
    pnl:DockMargin(0, 0, S(6), S(6))
    pnl.Avatar = Avatar(pnl, row.sid, false)
    local avSize = S(34)
    pnl.Avatar:SetSize(avSize, avSize)
    pnl.Think = function(s)
        s.Avatar:SetPos(S(52) + (s.Off or 0), (s:GetTall() - avSize) / 2)
    end
    Entrance(pnl, delay)
    local name = (row.nick ~= "" and row.nick or "Unknown") .. (isMe and "  (you)" or "")
    local prizeText = prize and (prize.rarity .. " " .. prize.name) or ""
    pnl.Paint = function(s, w, h)
        local off = s.Off or 0
        draw.RoundedBox(S(6), 0, 0, w, h, isMe and C.RowSel or C.Row)
        Num(tostring(pos), jf(18), S(30) + off, h / 2, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        local tx = S(52) + avSize + S(12) + off
        draw.SimpleText(Fit(name, jf(16), w * 0.45), jf(16), tx, h / 2 - S(9), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(Value(cat.id, row.v), jf(13), tx, h / 2 + S(10), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(Fit(prizeText, jf(14), w * 0.4), jf(14), w - S(14), h / 2 - S(9), col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        draw.SimpleText(row.granted and "Paid" or "Paid when they next join", jf(13), w - S(14), h / 2 + S(10), C.Faint, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
end

local function BuildBoard(frame, parent, cat)
    local head = parent:Add("Panel")
    head:Dock(TOP)
    head:SetTall(S(70))
    head.Paint = function(s, w, h)
        draw.SimpleText(cat.name, jf(24), S(2), 0, C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        if s.WrapW ~= w then
            s.WrapW = w
            s.Lines = Wrap(cat.how, jf(14), w - S(4))
        end
        for i = 1, math.min(2, #(s.Lines or {})) do
            draw.SimpleText(s.Lines[i], jf(14), S(2), S(32) + (i - 1) * S(18), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end
    end

    local me = parent:Add("Panel")
    me:Dock(TOP)
    me:SetTall(S(60))
    me:DockMargin(0, 0, 0, S(12))
    me.Born = RealTime()
    local avSize = S(36)
    me.Avatar = Avatar(me, nil, true)
    me.Avatar:SetSize(avSize, avSize)
    me.PerformLayout = function(s, w, h)
        s.Avatar:SetPos(S(64), (h - avSize) / 2)
    end
    me.Paint = function(s, w, h)
        draw.RoundedBox(S(8), 0, 0, w, h, C.Row)
        local v = MyVal(cat.id)
        local rank = MyRank(cat.id)
        local rankText = (v > 0 and rank) and ("#" .. rank) or "-"
        Num(rankText, jf(20), S(34), h / 2, v > 0 and RankColor(cat, rank) or C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        local valueText = Value(cat.id, v * Ease((RealTime() - s.Born) / 0.8))
        surface.SetFont(jf(18))
        local vw = surface.GetTextSize(valueText)
        surface.SetFont(jf(12))
        local uw = surface.GetTextSize(cat.unit)
        local tx = S(64) + avSize + S(12)
        draw.SimpleText("You", jf(16), tx, h / 2 - S(9), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        local status, col = MeStatus(cat)
        draw.SimpleText(Fit(status, jf(13), w - tx - math.max(vw, uw) - S(32)), jf(13), tx, h / 2 + S(10), col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(cat.unit, jf(12), w - S(16), h / 2 - S(10), C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        Num(valueText, jf(18), w - S(16), h / 2 + S(9), C.Body, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    local list = parent:Add("XeninUI.ScrollPanel")
    list:Dock(FILL)

    local delay = 0
    local w = Winners(cat.id)
    local first = true
    if w and #w > 0 then
        Section(list, "WINNERS", nil, first, C.Muted)
        first = false
        for pos, row in ipairs(w) do
            WinnerRow(list, cat, row, pos, delay)
            delay = delay + 0.04
        end
    end

    local rows = Tops(cat.id)
    if #rows == 0 then
        local empty = vgui.Create("Panel")
        list:Add(empty)
        empty:Dock(TOP)
        empty:SetTall(S(120))
        empty.Paint = function(s, pw, ph)
            draw.SimpleText(cat.empty or "Nothing here yet", jf(16), pw / 2, ph / 2, C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        return
    end

    if cat.draw == "pool" then
        Section(list, "DRAW POOL", "TOP " .. #rows, first, C.Muted)
    else
        Section(list, "LEADERBOARD", "TOP " .. #rows, first, C.Muted)
    end
    for pos, row in ipairs(rows) do
        BoardRow(list, cat, row, pos, delay)
        delay = delay + 0.025
    end
end

local function BuildPrizes(frame, parent, cat)
    local stage = parent:Add("Panel")
    stage:Dock(TOP)
    stage:SetTall(S(262))
    stage.Born = RealTime()
    stage.Paint = function(s, w, h)
        draw.RoundedBox(S(8), 0, 0, w, h, C.Stage)
        local floorY = math.floor(h * 0.86)
        local rx = w * 0.32
        local ry = rx * 0.2
        Ellipse(w / 2, floorY, rx, ry, 48, C.Floor)
        Ellipse(w / 2, floorY, rx * 0.42, ry * 0.42, 32, C.Contact)
        local a = Ease((RealTime() - s.Born) / 0.4)
        local size = math.min(w - S(48), h * 0.8) * (0.92 + 0.08 * a)
        local species = cat.pet and cat.pet.species
        if not DrawPet(species, w / 2 - size / 2, floorY - size * 0.95 + S(2), size, 255 * a, true) then
            draw.SimpleText("Loading", jf(14), w / 2, h * 0.45, C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        Pill(S(12), S(12), "EXCLUSIVE", C.Candy, true, nil, C.Dark)
    end

    for pos = 1, 3 do
        local prize = Prize(cat.id, pos)
        if not prize then continue end
        local row = parent:Add("DButton")
        row:SetText("")
        row:Dock(TOP)
        row:SetTall(S(56))
        row:DockMargin(0, S(8), 0, 0)
        Entrance(row, 0.08 + pos * 0.05, S(8))
        local col = RarityColor(prize.rarity)
        local title = prize.rarity .. " " .. prize.name
        local extra = PrizeLine(prize)
        local placeName = (cat.places and cat.places[pos]) or ""
        row.OnCursorEntered = function()
            frame.Place = pos
        end
        row.DoClick = function()
            frame.Place = pos
        end
        row.Paint = function(s, w, h)
            s:SetCursor("hand")
            local sel = (frame.Place or 1) == pos
            local P = Press(s)
            local off = s.Off or 0
            draw.RoundedBox(S(6), 0, P, w, h - P, sel and C.RowSel or C.Row)
            local well = S(40)
            draw.RoundedBox(S(6), S(8) + off, P + (h - P - well) / 2, well, well, XeninUI.Theme.Background)
            Num(tostring(pos), jf(18), S(8) + well / 2 + off, P + h / 2, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            local tx = S(8) + well + S(12) + off
            draw.SimpleText(Fit(title, jf(15), w - tx - S(10)), jf(15), tx, P + h / 2 - S(9), col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(Fit(extra ~= "" and extra or placeName, jf(13), w - tx - S(10)), jf(13), tx, P + h / 2 + S(10), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    local note = parent:Add("Panel")
    note:Dock(FILL)
    note.Paint = function(s, w, h)
        draw.SimpleText("Lands in your inventory automatically", jf(13), w / 2, h - S(4), C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
    end
end

local function CategoryRow(frame, list, cat, index)
    local rowH = S(56)
    local well = S(40)
    local row = vgui.Create("DButton")
    list:Add(row)
    row:SetText("")
    row:Dock(TOP)
    row:SetTall(rowH)
    row:DockMargin(0, 0, S(6), S(6))
    Entrance(row, index * 0.04, S(12))
    row.Paint = function(s, w, h)
        s:SetCursor("hand")
        local sel = frame.Cat == cat
        local P = Press(s)
        local A = Hover(s, s:IsHovered() and not sel, 12)
        local off = s.Off or 0
        draw.RoundedBox(S(6), 0, P, w, h - P, sel and C.RowSel or C.Row)
        local wx, wy = S(8) + off, P + (h - P - well) / 2
        draw.RoundedBox(S(6), wx, wy, well, well, XeninUI.Theme.Background)
        DrawPet(cat.pet and cat.pet.species, wx + S(2), wy + S(2), well - S(4), 255, sel or A > 0.5)
        local v = MyVal(cat.id)
        local rank = MyRank(cat.id)
        local right = w - S(12)
        local rankText = (v > 0 and rank) and ("#" .. rank) or "-"
        local rw = Num(rankText, jf(15), right, P + h / 2, v > 0 and RankColor(cat, rank) or C.Faint, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        local tx = wx + well + S(12)
        local maxW = right - rw - S(10) - tx
        draw.SimpleText(Fit(cat.name, jf(16), maxW), jf(16), tx, P + h / 2 - S(9), sel and C.Text or C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(Fit(cat.desc or "", jf(13), maxW), jf(13), tx, P + h / 2 + S(10), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        if not sel and A > 0.01 then
            draw.RoundedBox(S(6), 0, P, w, h - P, ColorAlpha(color_white, 8 * A))
        end
    end
    row.DoClick = function()
        frame:Select(cat)
    end
    return row
end

local FRAME = {}

function FRAME:Init()
    local cfg = Cfg()
    self:SetSize(S(1080), math.min(S(680), ScrH() - S(40)))
    self:Center()
    self:SetTitle(cfg.Title or "Giveaway")
    self:MakePopup()
    self:SetAlpha(0)
    self:AlphaTo(255, 0.18, 0)
    self.Place = 1

    local header = self:Add("Panel")
    header:Dock(TOP)
    header:DockMargin(S(16), S(14), S(16), S(10))
    header:SetTall(S(70))
    header.Paint = function(s, w, h)
        draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
        local pad = S(16)
        local rem = MutinyGiveaway.Remaining()
        local label, value, col
        if rem > 0 then
            label, value, col = "ENDS IN", Countdown(rem), C.Candy
        elseif Data().winners then
            label, value, col = "ENDED", "Winners drawn", C.Text
        else
            label, value, col = "ENDED", "Drawing winners", C.Text
        end
        draw.SimpleText(label, jf(14), w - pad, S(15), C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
        local vw = Num(value, jf(24), w - pad, S(50), col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        draw.SimpleText(cfg.Title or "Giveaway", jf(26), pad, S(13), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(Fit("Top 3 in each category win a Haunted pet you cannot get anywhere else", jf(14), w - pad * 2 - vw - S(40)), jf(14), pad, S(45), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end

    local body = self:Add("Panel")
    body:Dock(FILL)
    body:DockMargin(S(16), 0, S(16), S(16))

    local side = body:Add("Panel")
    side:Dock(LEFT)
    side:SetWide(S(262))
    side:DockMargin(0, 0, S(10), 0)
    side:DockPadding(S(12), S(12), S(6), S(12))
    side.Paint = function(s, w, h)
        draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
    end

    self.List = side:Add("XeninUI.ScrollPanel")
    self.List:Dock(FILL)

    self.Detail = body:Add("Panel")
    self.Detail:Dock(FILL)
    self.Detail:DockPadding(S(12), S(12), S(12), S(12))
    self.Detail.Paint = function(s, w, h)
        draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
    end

    local cats = cfg.Categories or {}
    Section(self.List, "CATEGORIES", tostring(#cats), true, C.Muted)
    for i, cat in ipairs(cats) do
        CategoryRow(self, self.List, cat, i)
    end

    local start = Category(UI.LastCat or "") or cats[1]
    if start then self:Select(start) end
end

function FRAME:Select(cat)
    if not cat then return end
    self.Cat = cat
    self.Place = 1
    UI.LastCat = cat.id
    self.Detail:Clear()

    local prizes = self.Detail:Add("Panel")
    prizes:Dock(RIGHT)
    prizes:SetWide(S(292))
    prizes:DockMargin(S(12), 0, 0, 0)
    BuildPrizes(self, prizes, cat)

    local board = self.Detail:Add("Panel")
    board:Dock(FILL)
    board:SetAlpha(0)
    board:AlphaTo(255, 0.2, 0)
    BuildBoard(self, board, cat)
end

function FRAME:Refresh()
    if self.Cat then self:Select(self.Cat) end
end

function FRAME:Think()
    if self.BaseClass and self.BaseClass.Think then
        self.BaseClass.Think(self)
    end
    if gui.IsGameUIVisible() and self:IsVisible() then
        gui.HideGameUI()
        self:Remove()
    end
end

function FRAME:OnRemove()
    if MutinyGiveaway.Frame == self then
        MutinyGiveaway.Frame = nil
    end
end

vgui.Register("MutinyGiveaway.HalloweenFrame", FRAME, "XeninUI.Frame")

function MutinyGiveaway.Open()
    if MutinyComp and MutinyComp.IsParticipant and MutinyComp.IsParticipant() then return end
    if IsValid(MutinyGiveaway.Frame) then
        MutinyGiveaway.Frame:Remove()
    end
    MutinyGiveaway.Frame = vgui.Create("MutinyGiveaway.HalloweenFrame")
end

net.Receive("MutinyGiveaway.Data", function()
    local len = net.ReadUInt(32)
    if len <= 0 or len > 262144 then return end
    local raw = util.Decompress(net.ReadData(len))
    if not raw then return end
    local payload = util.JSONToTable(raw)
    if not payload then return end
    MutinyGiveaway.Data = payload
    MutinyGiveaway.EndsIn0 = math.max(0, (payload.endsAt or 0) - (payload.now or 0))
    MutinyGiveaway.RecvAt = CurTime()
    if IsValid(MutinyGiveaway.Frame) then
        MutinyGiveaway.Frame:Refresh()
    else
        MutinyGiveaway.Open()
    end
end)

concommand.Add("mutiny_giveaway_menu", function()
    net.Start("MutinyGiveaway.Request")
    net.SendToServer()
end)

local CHIP = "halloweengiveaway"
if MutinyEvent and MutinyEvent.RemoveChip then
    MutinyEvent.RemoveChip("gta6giveaway")
end

local lastChipText
hook.Add("HUDPaint", "MutinyGiveaway.Chip", function()
    if MutinyComp and MutinyComp.IsParticipant and MutinyComp.IsParticipant() then return end
    if not (MutinyEvent and MutinyEvent.SetChip) then return end
    local on = GetGlobalBool("MutinyGiveawayActive", false)
    if not on then
        if lastChipText then
            lastChipText = nil
            if MutinyEvent.RemoveChip then MutinyEvent.RemoveChip(CHIP) end
        end
        return
    end
    local rem = MutinyGiveaway.Remaining()
    local left
    if rem >= 86400 then
        local d = math.floor(rem / 86400)
        left = d .. (d == 1 and " day" or " days")
    else
        local h = math.max(1, math.floor(rem / 3600))
        left = h .. (h == 1 and " hour" or " hours")
    end
    local text = "!giveaway (" .. left .. ")"
    if text == lastChipText then return end
    lastChipText = text
    MutinyEvent.SetChip(CHIP, {
        text = text,
        color = C.Candy,
        iconId = "mty_chip_gift2",
    })
end)

