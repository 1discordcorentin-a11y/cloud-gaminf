-- oink.industries
-- lua source: mutiny/casino.hub.parts
local Hub = UnifiedGambling.Hub or {}
UnifiedGambling.Hub = Hub
local UI = UnifiedGambling.UI
local MUI = MutinyUI
local S, Font, Fit = MUI.M, MUI.MenuFont, MUI.Fit
local math, draw, surface, string = math, draw, surface, string
local FrameTime, RealTime, IsValid = FrameTime, RealTime, IsValid
local exp, floor, max, min = math.exp, math.floor, math.max, math.min

local Parts = Hub.Parts or {}
Hub.Parts = Parts

local SIZES = {12, 13, 14, 15, 16, 18, 20, 22, 24, 28, 32, 40}
function Parts.Fonts()
    for _, n in ipairs(SIZES) do Font(n) end
end
Parts.Fonts()
hook.Add("OnScreenSizeChanged", "UnifiedGambling.Hub.Fonts", Parts.Fonts)

local C = {
    text = Color(225, 225, 225),
    sub = Color(171, 171, 171),
    muted = Color(150, 150, 150),
    faint = Color(105, 105, 105),
    win = Color(46, 204, 113),
    gold = Color(255, 205, 64),
    live = Color(46, 204, 113),
    mvp = Color(158, 53, 210),
    shade = Color(0, 0, 0, 160),
    dark = Color(21, 21, 21),
    raised = Color(49, 49, 49),
    well = Color(36, 36, 36),
}
Parts.C = C

local wash = Color(255, 255, 255, 0)
function Parts.Wash(a)
    wash.a = a
    return wash
end

local tints = setmetatable({}, {__mode = "k"})
function Parts.Tint(col, k)
    local byK = tints[col]
    if not byK then
        byK = {}
        tints[col] = byK
    end
    local t = byK[k]
    if t then return t end
    local base = XeninUI.Theme.Navbar
    t = Color(floor(base.r + (col.r - base.r) * k), floor(base.g + (col.g - base.g) * k), floor(base.b + (col.b - base.b) * k))
    byK[k] = t
    return t
end

function Parts.Ink(col)
    local l = col.r * 0.299 + col.g * 0.587 + col.b * 0.114
    return l > 172 and C.dark or color_white
end

function Parts.Scroll(parent)
    local scroll = parent:Add("XeninUI.Scrollpanel.Wyvern")
    scroll.VBar:SetWide(S(8))
    return scroll
end

function Parts.Ease(cur, target, rate)
    local v = target + (cur - target) * exp(-rate * FrameTime())
    if (v - target) * (v - target) < 0.00001 then return target end
    return v
end

function Parts.Money(n, currency)
    local wallet = UnifiedGambling.Wallet
    if wallet and wallet.Format then return wallet.Format(n, currency or (wallet.Mode and wallet.Mode()) or "cash") end
    return DarkRP.formatMoney(n)
end

function Parts.Short(n)
    n = tonumber(n) or 0
    local a, sign = math.abs(n), n < 0 and "-" or ""
    if a >= 1e9 then return sign .. string.format("$%.2fB", a / 1e9) end
    if a >= 1e6 then return sign .. string.format("$%.2fM", a / 1e6) end
    if a >= 1e4 then return sign .. string.format("$%.1fK", a / 1e3) end
    return sign .. "$" .. string.Comma(floor(a))
end

function Parts.Amount(n, currency)
    if currency == "credits" then
        local cui = UnifiedGambling.CreditsUI
        if cui and cui.Short then return cui.Short(n) .. " CR" end
        return string.Comma(floor(n)) .. " CR"
    end
    return Parts.Short(n)
end

function Parts.Gain(n, currency)
    n = tonumber(n) or 0
    if n <= 0 then return nil end
    return "+" .. Parts.Amount(n, currency)
end

function Parts.Ago(t)
    local d = os.time() - (tonumber(t) or 0)
    if d < 60 then return "Just now" end
    if d < 3600 then return floor(d / 60) .. "m ago" end
    if d < 86400 then return floor(d / 3600) .. "h ago" end
    return floor(d / 86400) .. "d ago"
end

function Parts.Mult(m)
    m = tonumber(m) or 0
    if m <= 0 then return "-" end
    return string.format("x%.2f", m)
end

local names, nameCount = {}, 0
function Parts.Name(sid64)
    if not sid64 or sid64 == "" then return "Unknown" end
    local name = names[sid64]
    if name then return name end
    local ply = player.GetBySteamID64(sid64)
    if IsValid(ply) then return ply:Nick() end
    if nameCount >= 512 then names, nameCount = {}, 0 end
    nameCount = nameCount + 1
    names[sid64] = "Loading..."
    steamworks.RequestPlayerInfo(sid64, function(n) names[sid64] = n ~= "" and n or "Unknown" end)
    return names[sid64]
end

local countText = setmetatable({}, {__index = function(t, n) local s = tostring(n) t[n] = s return s end})
Parts.CountText = countText

function Parts.Out(t)
    if t <= 0 then return 0 end
    if t >= 1 then return 1 end
    local u = 1 - t
    return 1 - u * u * u
end
local Out = Parts.Out

local LIVE_TICK = 0.32
local liveDot, liveNew, liveOld = Color(46, 204, 113), Color(171, 171, 171), Color(171, 171, 171)

function Parts.Live(count, x, y, font, align, st)
    count = tonumber(count) or 0
    local prev, e = 0, 1
    if st then
        if st.n ~= count then
            if st.n then st.p, st.at = st.n, RealTime() end
            st.n = count
        end
        if st.at then
            local t = (RealTime() - st.at) / LIVE_TICK
            if t >= 1 then st.at = nil else e, prev = Out(t), st.p end
        end
    end
    if count <= 0 and prev <= 0 then return 0 end
    surface.SetFont(font)
    local tw = surface.GetTextSize(countText[max(count, prev)])
    local dot, gap = S(8), S(6)
    local total = dot + gap + tw
    local sx = align == TEXT_ALIGN_RIGHT and x - total or x
    local tx = sx + dot + gap
    liveDot.a = 255 * (count > 0 and (prev > 0 and 1 or e) or 1 - e)
    draw.RoundedBox(dot / 2, sx, y - dot / 2, dot, dot, liveDot)
    if e < 1 then
        local d = S(9) * (count > prev and 1 or -1)
        if prev > 0 then
            liveOld.a = 255 * (1 - e)
            draw.SimpleText(countText[prev], font, tx, y - d * e, liveOld, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
        if count > 0 then
            liveNew.a = 255 * e
            draw.SimpleText(countText[count], font, tx, y + d * (1 - e), liveNew, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    else
        draw.SimpleText(countText[count], font, tx, y, C.sub, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    return total
end

function Parts.BadgeWidth(game)
    if not game then return 0 end
    local label = game.badge and "MVP+" or game.new and "New" or nil
    if not label then return 0 end
    surface.SetFont(Font(12))
    local tw = surface.GetTextSize(label)
    return tw + S(14) + (game.badge and S(12) + S(4) or 0), label
end

function Parts.Badge(game, x, y)
    local w, label = Parts.BadgeWidth(game)
    if w == 0 then return 0 end
    local font = Font(12)
    local h = S(20)
    local icon = game.badge and S(12) or 0
    local fill = game.badge and C.mvp or color_white
    local ink = game.badge and color_white or C.dark
    draw.RoundedBox(S(4), x, y, w, h, fill)
    local tx = x + S(7)
    if icon > 0 then
        UI.DrawGameIcon("hub_lock", tx, y + (h - icon) / 2, icon, nil, ink)
        tx = tx + icon + S(4)
    end
    draw.SimpleText(label, font, tx, y + h / 2, ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    return w
end

local CORNER_COS, CORNER_SIN, CORNER_X, CORNER_Y = {}, {}, {}, {}
do
    local corners = {{1, 0, -90}, {1, 1, 0}, {0, 1, 90}, {0, 0, 180}}
    for c, corner in ipairs(corners) do
        for step = 0, 4 do
            local i = (c - 1) * 5 + step + 1
            local a = math.rad(corner[3] + step * 22.5)
            CORNER_COS[i], CORNER_SIN[i], CORNER_X[i], CORNER_Y[i] = math.cos(a), math.sin(a), corner[1], corner[2]
        end
    end
end

local function newVerts()
    local verts = {}
    for i = 1, 20 do verts[i] = {x = 0, y = 0, u = 0, v = 0} end
    return verts
end

local function roundVerts(verts, x, y, w, h, r, u0, v0, du, dv)
    for i = 1, 20 do
        local px = (CORNER_X[i] == 1 and w - r or r) + CORNER_COS[i] * r
        local py = (CORNER_Y[i] == 1 and h - r or r) + CORNER_SIN[i] * r
        local p = verts[i]
        p.x, p.y, p.u, p.v = x + px, y + py, u0 + du * px / w, v0 + dv * py / h
    end
    return verts
end

local function drawVerts(mat, verts, alpha)
    surface.SetMaterial(mat)
    surface.SetDrawColor(255, 255, 255, alpha or 255)
    surface.DrawPoly(verts)
    draw.NoTexture()
end

function Parts.NewCover()
    return {verts = newVerts()}
end

function Parts.Cover(st, id, x, y, w, h, r, alpha, zoom)
    local mat, art = UI.CoverMaterial(id)
    if not mat then return false end
    x, y, w, h = floor(x + 0.5), floor(y + 0.5), floor(w + 0.5), floor(h + 0.5)
    r, zoom = max(1, floor(r + 0.5)), zoom or 1
    if st.x ~= x or st.y ~= y or st.w ~= w or st.h ~= h or st.r ~= r or st.z ~= zoom or st.art ~= art then
        st.x, st.y, st.w, st.h, st.r, st.z, st.art = x, y, w, h, r, zoom, art
        local half = 0.5 / zoom
        local du, dv = art[4] - art[2], art[5] - art[3]
        roundVerts(st.verts, x, y, w, h, r, art[2] + du * (0.5 - half), art[3] + dv * (0.5 - half), du * half * 2, dv * half * 2)
    end
    drawVerts(mat, st.verts, alpha)
    return true
end

local ICON_ZOOM = 1.3
local ICON_CROP = {
    bigbass = {0.13, 2.4},
    chicken = {0.05, 1.5},
    fishingtime = {0.2, 3},
    lesahur = {0.08, 1.4},
    levampire = {0, 1.4},
    plinko = {0, 1.15},
}
local ICON_SLOTS = 64
local iconSets = setmetatable({}, {__mode = "k"})

function Parts.CoverIcon(id, x, y, size, r)
    local mat, art = UI.CoverMaterial(id)
    if not mat then return false end
    local set = iconSets[art]
    if not set then
        local crop = ICON_CROP[id]
        local side = (art[4] - art[2]) / (crop and crop[2] or ICON_ZOOM)
        set = {u = art[2] + (art[4] - art[2] - side) / 2, v = art[3] + (crop and crop[1] or 0) * (art[5] - art[3]), side = side, polys = {}, n = 0}
        iconSets[art] = set
    end
    x, y, size = floor(x + 0.5), floor(y + 0.5), floor(size + 0.5)
    r = max(1, floor(r + 0.5))
    local key = ((size * 256 + r) * 16384 + x + 8192) * 16384 + y + 8192
    local verts = set.polys[key]
    if not verts then
        if set.n >= ICON_SLOTS then set.polys, set.n = {}, 0 end
        verts = roundVerts(newVerts(), x, y, size, size, r, set.u, set.v, set.side, set.side)
        set.polys[key] = verts
        set.n = set.n + 1
    end
    drawVerts(mat, verts)
    return true
end

local artFill, artInk = Color(0, 0, 0), Color(0, 0, 0)

function Parts.Art(game, x, y, w, h, r, nameFont, st, alpha, zoom)
    if not game then return end
    if st then
        if Parts.Cover(st, game.id, x, y, w, h, r, alpha, zoom) then return true end
    elseif UI.DrawCover(game.id, x, y, w, h, r) then
        return true
    end
    local fill, ink = game.color, Parts.Ink(game.color)
    if alpha and alpha < 255 then
        artFill.r, artFill.g, artFill.b, artFill.a = fill.r, fill.g, fill.b, alpha
        artInk.r, artInk.g, artInk.b, artInk.a = ink.r, ink.g, ink.b, alpha
        fill, ink = artFill, artInk
    end
    draw.RoundedBox(r, x, y, w, h, fill)
    local s = floor(min(w, h) * 0.42)
    UI.DrawGameIcon(game.id, x + (w - s) / 2, y + h * 0.43 - s / 2, s, nil, ink)
    if nameFont then
        draw.SimpleText(UI.FitText(game.name, nameFont, w - S(16)), nameFont, x + w / 2, y + h * 0.8, ink, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    return false
end

function Parts.Square(game, x, y, size, r)
    if not game then return end
    if Parts.CoverIcon(game.id, x, y, size, r) then return end
    draw.RoundedBox(r, x, y, size, size, game.color)
    local s = floor(size * 0.6)
    UI.DrawGameIcon(game.id, x + (size - s) / 2, y + (size - s) / 2, s, nil, Parts.Ink(game.color))
end

function Parts.Section(w, h, title, right, rightCol)
    draw.SimpleText(title, Font(20), 0, h / 2, C.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    if right then
        surface.SetFont(Font(20))
        local tw = surface.GetTextSize(title)
        draw.SimpleText(right, Font(15), tw + S(10), h / 2 + S(1), rightCol or C.faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
end

local CHIP = {}

function CHIP:Init()
    self:SetText("")
    self.HoverAmt, self.ActiveAmt, self.PressAmt = 0, 0, 0
    self:SetCursor("hand")
end

function CHIP:Setup(label, count, isActive, onClick, icon)
    self.Label, self.Count, self.IsActive, self.Icon = label, count, isActive, icon
    self.DoClick = onClick
    self:Measure()
end

function CHIP:SetCount(count)
    if self.Count == count then return end
    self.Count = count
    self:Measure()
end

function CHIP:Measure()
    local font = Font(15)
    surface.SetFont(font)
    local tw = surface.GetTextSize(self.Label)
    local cw = 0
    if self.Count then
        surface.SetFont(Font(13))
        cw = surface.GetTextSize(countText[self.Count]) + S(8)
    end
    local iw = self.Icon and S(16) + S(8) or 0
    self.TextW, self.CountW, self.IconW = tw, cw, iw
    self.WideCalc = tw + cw + iw + S(28)
    self:SetSize(self.WideCalc, S(34))
end

local press = Color(0, 0, 0, 0)
function Parts.Press(a)
    press.a = a
    return press
end

function CHIP:Paint(w, h)
    local active = self.IsActive and self.IsActive() or false
    self.HoverAmt = Parts.Ease(self.HoverAmt, self:IsHovered() and 1 or 0, 14)
    self.ActiveAmt = Parts.Ease(self.ActiveAmt, active and 1 or 0, 16)
    self.PressAmt = Parts.Ease(self.PressAmt, self:IsDown() and 1 or 0, 30)
    local r = S(6)
    draw.RoundedBox(r, 0, 0, w, h, XeninUI.Theme.Navbar)
    if self.ActiveAmt > 0.01 then
        local fill = Parts.AccentAlpha(255 * self.ActiveAmt)
        draw.RoundedBox(r, 0, 0, w, h, fill)
    end
    if not active and self.HoverAmt > 0.01 then draw.RoundedBox(r, 0, 0, w, h, Parts.Wash(9 * self.HoverAmt)) end
    if self.PressAmt > 0.01 then draw.RoundedBox(r, 0, 0, w, h, Parts.Press(50 * self.PressAmt)) end
    local col = active and color_white or C.muted
    local x = S(14)
    if self.Icon then
        local s = S(16)
        UI.DrawGameIcon(self.Icon, x, (h - s) / 2, s, nil, col)
        x = x + s + S(8)
    end
    draw.SimpleText(self.Label, Font(15), x, h / 2, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    if self.Count then
        draw.SimpleText(countText[self.Count], Font(13), x + self.TextW + S(8), h / 2 + S(1), active and color_white or C.faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
end

vgui.Register("UnifiedGambling.Hub.Chip", CHIP, "DButton")

local accentFill = Color(0, 0, 0)
function Parts.AccentAlpha(a)
    local acc = XeninUI.Theme.Accent
    accentFill.r, accentFill.g, accentFill.b, accentFill.a = acc.r, acc.g, acc.b, a
    return accentFill
end

function Parts.ChipRow(parent, items, getActive, onPick)
    local row = parent:Add("Panel")
    row.Chips = {}
    for _, it in ipairs(items) do
        local chip = row:Add("UnifiedGambling.Hub.Chip")
        local id = it.id
        chip:Setup(it.label, it.count, function() return getActive() == id end, function() onPick(id) end, it.icon)
        chip.ChipId = id
        row.Chips[#row.Chips + 1] = chip
    end
    row.PerformLayout = function(pnl, w)
        local x, y, gap, rowH = 0, 0, S(6), S(34)
        for _, chip in ipairs(pnl.Chips) do
            if chip:IsVisible() then
                if x > 0 and x + chip.WideCalc > w then
                    x = 0
                    y = y + rowH + gap
                end
                chip:SetPos(x, y)
                x = x + chip.WideCalc + gap
            end
        end
        local tall = y + rowH
        if pnl:GetTall() ~= tall then pnl:SetTall(tall) end
    end
    row.WidthNeeded = function(pnl)
        local total, gap = 0, S(6)
        for _, chip in ipairs(pnl.Chips) do
            if chip:IsVisible() then total = total + chip.WideCalc + gap end
        end
        return max(0, total - gap)
    end
    row:SetTall(S(34))
    return row
end

local TILE = {}

function TILE:Init()
    self:SetText("")
    self.HoverAmt, self.StarAmt, self.PressAmt = 0, 0, 0
    self.CoverSt, self.LiveSt = Parts.NewCover(), {}
    self:SetCursor("hand")
end

function TILE:SetGame(game, sub, subCol, right, rightCol)
    self.Game, self.Sub, self.SubCol, self.Right, self.RightCol = game, sub, subCol, right, rightCol
    self.NameW = nil
end

function TILE:StarRect(w)
    local s = S(30)
    return w - s - S(8), S(8), s
end

function TILE:OverStar()
    local x, y = self:CursorPos()
    local sx, sy, s = self:StarRect(self:GetWide())
    return x >= sx and x <= sx + s and y >= sy and y <= sy + s
end

function TILE:DoClick()
    local game = self.Game
    if not game then return end
    local data = Hub.Data
    if self:OverStar() then
        data.SetFavourite(game.id, not data.IsFavourite(game.id))
        UnifiedGambling.Audio.PlaySound("garrysmod/ui_click.wav")
        return
    end
    local frame = UnifiedGambling.Frame
    if IsValid(frame) then frame:SetActiveGame(game.id) end
end

function TILE.ArtHeight(w)
    return floor(w * 4 / 3)
end

function TILE.Height(w, sub)
    return S(6) + TILE.ArtHeight(w) + S(sub and 50 or 32)
end

function TILE:Paint(w, h)
    local game = self.Game
    if not game then return end
    local hovered = self:IsHovered()
    self.HoverAmt = Parts.Ease(self.HoverAmt, hovered and 1 or 0, 16)
    self.PressAmt = Parts.Ease(self.PressAmt, self:IsDown() and 1 or 0, 30)
    local hv, pr = self.HoverAmt, self.PressAmt
    local art = TILE.ArtHeight(w)
    local r = S(8)
    local lift = floor(hv * S(5) - pr * S(3) + 0.5)
    local y = S(6) - lift
    if hv > 0.01 then
        draw.RoundedBox(r, S(4), S(8), w - S(8), art, Parts.Press(30 * hv))
        draw.RoundedBox(r, S(2), S(6), w - S(4), art, Parts.Press(45 * hv))
    end
    Parts.Art(game, 0, y, w, art, r, Font(16), self.CoverSt, nil, 1 + 0.04 * hv - 0.015 * pr)
    if hv > 0.01 then draw.RoundedBox(r, 0, y, w, art, Parts.Wash(12 * hv)) end
    if pr > 0.01 then draw.RoundedBox(r, 0, y, w, art, Parts.Press(40 * pr)) end
    Parts.Badge(game, S(8), y + S(8))
    local data = Hub.Data
    local fav = data.IsFavourite(game.id)
    if fav or self.HoverAmt > 0.01 then
        local sx, sy, s = self:StarRect(w)
        local over = hovered and self:OverStar()
        local a = fav and 1 or self.HoverAmt
        C.shade.a = 160 * a
        draw.RoundedBox(s / 2, sx, y - S(6) + sy, s, s, C.shade)
        local i = s - S(14)
        local col = fav and C.gold or (over and color_white or C.sub)
        UI.DrawGameIcon("hub_star", sx + S(7), y - S(6) + sy + S(7), i, nil, col)
    end
    local ny = y + art + S(16)
    local countW = Parts.Live(UnifiedGambling.PlayerCounts[game.id], w - S(2), ny, Font(13), TEXT_ALIGN_RIGHT, self.LiveSt)
    if self.NameW ~= w - countW then
        self.NameW = w - countW
        self.Name = Fit(game.name, Font(15), w - countW - S(10), true)
    end
    draw.SimpleText(self.Name, Font(15), S(2), ny, C.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    if self.Sub then
        draw.SimpleText(self.Sub, Font(13), S(2), ny + S(20), self.SubCol or C.muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    if self.Right then
        draw.SimpleText(self.Right, Font(13), w - S(2), ny + S(20), self.RightCol or C.faint, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
end

Parts.Tile = TILE
vgui.Register("UnifiedGambling.Hub.Tile", TILE, "DButton")

function Parts.Columns(w, minW, gap)
    local cols = max(1, floor((w + gap) / (minW + gap)))
    return cols, floor((w - gap * (cols - 1)) / cols)
end

local GRID = {}

function GRID:Init()
    self.Tiles = {}
    self.MinW = 168
    self.Rows = 0
    self:SetMouseInputEnabled(true)
end

function GRID:SetGames(list, subFn)
    for i, game in ipairs(list) do
        local tile = self.Tiles[i]
        if not IsValid(tile) then
            tile = self:Add("UnifiedGambling.Hub.Tile")
            self.Tiles[i] = tile
        end
        local sub, col, right, rightCol
        if subFn then sub, col, right, rightCol = subFn(game) end
        tile:SetGame(game, sub, col, right, rightCol)
        tile:SetVisible(true)
    end
    for i = #list + 1, #self.Tiles do
        if IsValid(self.Tiles[i]) then self.Tiles[i]:Remove() end
        self.Tiles[i] = nil
    end
    self.HasSub = subFn ~= nil
    self.Count = #list
    self:InvalidateLayout(true)
end

function GRID:SetMaxRows(rows)
    self.MaxRows = rows
end

function GRID:PerformLayout(w)
    local gap = S(14)
    local cols, tw = Parts.Columns(w, S(self.MinW), gap)
    local th = TILE.Height(tw, self.HasSub)
    local shown = self.Count or 0
    if self.MaxRows then shown = min(shown, cols * self.MaxRows) end
    self.Shown, self.Cols = shown, cols
    for i, tile in ipairs(self.Tiles) do
        if i <= shown then
            local c, r = (i - 1) % cols, floor((i - 1) / cols)
            tile:SetPos(c * (tw + gap), r * (th + gap))
            tile:SetSize(tw, th)
            if not tile:IsVisible() then tile:SetVisible(true) end
        elseif tile:IsVisible() then
            tile:SetVisible(false)
        end
    end
    local rows = shown > 0 and math.ceil(shown / cols) or 0
    local tall = rows > 0 and rows * th + (rows - 1) * gap or 0
    if self:GetTall() ~= tall then self:SetTall(tall) end
end

vgui.Register("UnifiedGambling.Hub.Grid", GRID, "Panel")

local LIST = {}

function LIST:Init()
    self.Scroll = Parts.Scroll(self)
    self.Scroll:Dock(FILL)
    self.Rows = {}
    hook.Add("UnifiedGambling.CatalogUpdated", self, function(pnl) pnl:Build() end)
    hook.Add("UnifiedGambling.CurrencyChanged", self, function(pnl) pnl:Build() end)
end

function LIST:Setup(getActive, onPick)
    self.GetActive, self.OnPick = getActive, onPick
    self:Build()
end

local function listRowPaint(row, w, h)
    local list = row.List
    local active = list.GetActive() == row.GameId
    row.HoverAmt = Parts.Ease(row.HoverAmt, row:IsHovered() and 1 or 0, 14)
    local r = S(6)
    local game = row.Game
    local accent = game and game.color or XeninUI.Theme.Accent
    if active then
        draw.RoundedBox(r, 0, 0, w, h, accent)
    elseif row.HoverAmt > 0.01 then
        draw.RoundedBox(r, 0, 0, w, h, Parts.Wash(9 * row.HoverAmt))
    end
    local s = S(18)
    local fg = active and Parts.Ink(accent) or nil
    local cs = S(22)
    if not (game and Parts.CoverIcon(row.GameId, S(8), (h - cs) / 2, cs, S(4))) then
        UI.DrawGameIcon(game and row.GameId or "hub_grid", S(10), (h - s) / 2, s, nil, fg or (game and game.color or C.muted))
    end
    if row.FitW ~= w then
        row.FitW = w
        row.Fitted = Fit(row.Label, Font(15), w - S(44), true)
    end
    draw.SimpleText(row.Fitted, Font(15), S(38), h / 2, fg or C.sub, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

local function listRowClick(row)
    row.List.OnPick(row.GameId)
end

function LIST:AddRow(id, label, game)
    local row = self.Scroll:Add("DButton")
    row:Dock(TOP)
    row:DockMargin(0, 0, S(6), S(2))
    row:SetTall(S(36))
    row:SetText("")
    row.HoverAmt = 0
    row.GameId, row.Game, row.Label, row.List = id, game, label, self
    row.Paint = listRowPaint
    row.DoClick = listRowClick
    self.Rows[#self.Rows + 1] = row
end

function LIST:Build()
    if not self.GetActive then return end
    self.Scroll:Clear()
    self.Rows = {}
    self:AddRow("all", "All games")
    for _, game in ipairs(UnifiedGambling.Config.Games or {}) do
        if Hub.Data.Visible(game) then self:AddRow(game.id, game.name, game) end
    end
    local active = self.GetActive()
    if active ~= "all" then
        for _, row in ipairs(self.Rows) do
            if row.GameId == active then return end
        end
        self.OnPick("all")
    end
end

function LIST:Paint(w, h)
    draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
end

function LIST:PerformLayout(w, h)
    self:DockPadding(S(8), S(8), S(2), S(8))
end

function LIST:OnRemove()
    hook.Remove("UnifiedGambling.CatalogUpdated", self)
    hook.Remove("UnifiedGambling.CurrencyChanged", self)
end

vgui.Register("UnifiedGambling.Hub.GameList", LIST, "Panel")

local EMPTY = {}

function EMPTY:Setup(title, sub, action, onAction)
    self.Title, self.Sub = title, sub
    if action then
        self.Action = MUI.MenuButton(self, action, "secondary", onAction)
    end
end

function EMPTY:PerformLayout(w, h)
    if IsValid(self.Action) then
        self.Action:SetSize(S(170), S(38))
        self.Action:SetPos((w - S(170)) / 2, h / 2 + S(30))
    end
end

function EMPTY:Paint(w, h)
    draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
    draw.SimpleText(self.Title or "", Font(22), w / 2, h / 2 - S(16), C.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    if self.Sub then draw.SimpleText(self.Sub, Font(15), w / 2, h / 2 + S(10), C.muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER) end
end

vgui.Register("UnifiedGambling.Hub.Empty", EMPTY, "Panel")

function Parts.Skeleton(x, y, w, h, r)
    local pulse = 0.5 + 0.5 * math.sin(RealTime() * 3)
    draw.RoundedBox(r or S(6), x, y, w, h, Parts.Wash(6 + 6 * pulse))
end

function Parts.Page(panel)
    panel:SetAlpha(0)
    panel:AlphaTo(255, 0.16, 0)
end

return Parts

