-- oink.industries
-- lua source: mutiny/casino.hub.lobby
local Hub = UnifiedGambling.Hub
local Data, Parts = Hub.Data, Hub.Parts
local UI = UnifiedGambling.UI
local MUI = MutinyUI
local S, Font = MUI.M, MUI.MenuFont
local C = Parts.C
local IsValid, RealTime, math, draw, surface = IsValid, RealTime, math, draw, surface
local floor, min, max = math.floor, math.min, math.max

local ROTATE = 9
local SWAP = 0.42
local REVEAL, REVEAL_STEP = 0.3, 0.05
local Out = Parts.Out

local function openGame(id)
    local frame = UnifiedGambling.Frame
    if IsValid(frame) then frame:SetActiveGame(id) end
end

local function showCategory(id)
    local frame = UnifiedGambling.Frame
    if IsValid(frame) then frame:ShowCategory(id) end
end

local WINS = {}

function WINS:Init()
    self.Rows = {}
    self:SetMouseInputEnabled(false)
    hook.Add("UnifiedGambling.Hub.FeedChanged", self, function(pnl) pnl:Build() end)
end

function WINS:SetGame(id)
    if self.GameId == id then return end
    self.GameId = id
    self.SwapAt = RealTime()
    self:Build()
end

function WINS:Think()
    local at = self.SwapAt
    if not at then return end
    local now = RealTime()
    local done = true
    for i, row in ipairs(self.Rows) do
        local e = Out((now - at - (i - 1) * 0.04) / 0.3)
        if e < 1 then done = false end
        row:SetAlpha(255 * e)
    end
    if done then self.SwapAt = nil end
end

function WINS:Build()
    local list = self.GameId and Data.Top[self.GameId] or {}
    for i = 1, 5 do
        local win = list[i]
        local row = self.Rows[i]
        if win and not IsValid(row) then
            row = self:Add("Panel")
            row.Avatar = row:Add("XeninUI.Avatar")
            row.Avatar:SetVertices(90)
            row.Avatar:SetMouseInputEnabled(false)
            row.Paint = function(pnl, w, h)
                local data = pnl.Win
                if not data then return end
                local nx = pnl.Avatar:GetWide() + S(12)
                local profit = pnl.Profit or ""
                surface.SetFont(Font(16))
                local pw = surface.GetTextSize(profit)
                draw.SimpleText(UI.FitText(Parts.Name(data.sid64), Font(15), w - nx - pw - S(12)), Font(15), nx, h / 2 - S(9), C.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                draw.SimpleText(pnl.Mult, Font(13), nx, h / 2 + S(10), C.gold, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                draw.SimpleText(profit, Font(16), w, h / 2, C.win, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            end
            row.PerformLayout = function(pnl, w, h)
                local av = floor(h * 0.74)
                pnl.Avatar:SetSize(av, av)
                pnl.Avatar:SetPos(0, (h - av) / 2)
            end
            self.Rows[i] = row
        end
        if IsValid(row) then
            row:SetVisible(win ~= nil)
            if win and row.Win ~= win then
                row.Win = win
                row.Profit = Parts.Gain(win.paid - win.bet, "cash")
                row.Mult = Parts.Mult(win.mult)
                if row.Avatar.avatar then row.Avatar.avatar:SetSteamID(win.sid64, 64) end
            end
        end
    end
    self.Count = math.min(#list, 5)
    self:InvalidateLayout()
end

function WINS:PerformLayout(w, h)
    local pad = S(18)
    local rowH = math.min(S(54), floor((h - S(60)) / 5))
    for i, row in ipairs(self.Rows) do
        row:SetPos(pad, S(52) + (i - 1) * rowH)
        row:SetSize(w - pad * 2, rowH)
    end
end

function WINS:Paint(w, h)
    draw.RoundedBox(S(8), 0, 0, w, h, C.well)
    draw.SimpleText("Biggest wins today", Font(18), S(18), S(28), C.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    if (self.Count or 0) == 0 then
        draw.SimpleText("No big wins yet today", Font(15), S(18), S(64), C.muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
end

function WINS:OnRemove()
    hook.Remove("UnifiedGambling.Hub.FeedChanged", self)
end

vgui.Register("UnifiedGambling.Hub.Wins", WINS, "Panel")

local heroName, heroDesc = Color(225, 225, 225), Color(171, 171, 171)
local chipFill, chipText, dotCol = Color(36, 36, 36), Color(225, 225, 225), Color(0, 0, 0)
local NO_CHIPS = {}
local HERO = {}

local function dotsPaint(bar, w, h)
    local hero = bar.Hero
    local n = hero.List and #hero.List or 0
    if n < 2 then return end
    local amts, gap, dh = bar.Amts, S(6), S(6)
    local over = 0
    if bar:IsHovered() then
        local mx = bar:CursorPos()
        local x = 0
        for i = 1, n do
            local bw = S(8) + S(18) * (amts[i] or 0)
            if mx >= x - gap / 2 and mx < x + bw + gap / 2 then over = i end
            x = x + bw + gap
        end
    end
    bar.Over = over
    local x, y = 0, floor((h - dh) / 2)
    local col = hero.Shown and hero.Shown.color or C.text
    local progress = min(1, (hero.Elapsed or 0) / ROTATE)
    for i = 1, n do
        local a = Parts.Ease(amts[i] or 0, (i == hero.Index or i == over) and 1 or 0, 12)
        amts[i] = a
        local bw = floor(S(8) + S(18) * a + 0.5)
        draw.RoundedBox(S(3), x, y, bw, dh, Parts.Wash(70))
        if a > 0.01 then
            local active = i == hero.Index
            dotCol.r, dotCol.g, dotCol.b, dotCol.a = col.r, col.g, col.b, 255 * a * (active and 0.4 or 1)
            draw.RoundedBox(S(3), x, y, bw, dh, dotCol)
            if active then
                local fw = floor(bw * progress + 0.5)
                if fw >= dh then
                    dotCol.a = 255 * a
                    draw.RoundedBox(S(3), x, y, fw, dh, dotCol)
                end
            end
        end
        x = x + bw + gap
    end
end

local function dotsPressed(bar, code)
    if code == MOUSE_LEFT and (bar.Over or 0) > 0 then bar.Hero:Go(bar.Over) end
end

function HERO:Init()
    self.Index, self.Elapsed, self.Dir = 1, 0, 1
    self.SwapAt, self.LastThink = RealTime(), RealTime()
    self.CoverNew, self.CoverOld = Parts.NewCover(), Parts.NewCover()
    self.Play = MUI.MenuButton(self, "Play", "confirm", function()
        local game = self.Shown
        if game then openGame(game.id) end
    end)
    self.Star = self:Add("DButton")
    self.Star:SetText("")
    self.Star.HoverAmt, self.Star.PressAmt = 0, 0
    self.Star.Paint = function(btn, w, h)
        btn.HoverAmt = Parts.Ease(btn.HoverAmt, btn:IsHovered() and 1 or 0, 14)
        btn.PressAmt = Parts.Ease(btn.PressAmt, btn:IsDown() and 1 or 0, 30)
        local game = self.Shown
        local fav = game and Data.IsFavourite(game.id)
        draw.RoundedBox(S(6), 0, 0, w, h, C.well)
        if btn.HoverAmt > 0.01 then draw.RoundedBox(S(6), 0, 0, w, h, Parts.Wash(14 * btn.HoverAmt)) end
        if btn.PressAmt > 0.01 then draw.RoundedBox(S(6), 0, 0, w, h, Parts.Press(50 * btn.PressAmt)) end
        local s = floor(h * 0.5)
        UI.DrawGameIcon("hub_star", (w - s) / 2, (h - s) / 2, s, nil, fav and C.gold or C.text)
    end
    self.Star.DoClick = function()
        local game = self.Shown
        if game then Data.SetFavourite(game.id, not Data.IsFavourite(game.id)) end
    end
    self.Wins = self:Add("UnifiedGambling.Hub.Wins")
    self.DotBar = self:Add("Panel")
    self.DotBar.Hero, self.DotBar.Amts, self.DotBar.Over = self, {}, 0
    self.DotBar:SetCursor("hand")
    self.DotBar.Paint = dotsPaint
    self.DotBar.OnMousePressed = dotsPressed
    hook.Add("UnifiedGambling.PlayerCountsUpdated", self, function(pnl) pnl.ChipKey = nil end)
    self:Refresh()
end

function HERO:Refresh()
    local list = Data.Featured()
    self.List = list
    if self.Index > #list then self.Index = 1 end
    local game = list[self.Index]
    if game ~= self.Shown then
        self.Prev, self.Shown = self.Shown, game
        self.SwapAt = RealTime()
        self.ChipKey = nil
    end
    self.Wins:SetGame(game and game.id)
    self.DotBar:SetVisible(#list > 1)
    self:InvalidateLayout()
end

function HERO:Go(index)
    if not self.List or #self.List == 0 then return end
    local n = #self.List
    local target = (index - 1) % n + 1
    if target == self.Index then return end
    self.Dir = index > self.Index and 1 or -1
    self.Index = target
    self.Elapsed = 0
    self:Refresh()
end

function HERO:Think()
    local now = RealTime()
    local dt = min(0.1, now - self.LastThink)
    self.LastThink = now
    if not (self:IsHovered() or self:IsChildHovered()) then self.Elapsed = self.Elapsed + dt end
    if self.List and #self.List > 1 and self.Elapsed >= ROTATE then self:Go(self.Index + 1) end
    local game = self.Shown
    if not game then return end
    local key = game.id .. ":" .. (UnifiedGambling.PlayerCounts[game.id] or 0)
    if self.ChipKey == key then return end
    self.ChipKey = key
    local chips = UI.LoadingChips(game.id)
    if game.cash ~= false and game.credits ~= false then chips[#chips + 1] = "Cash and credits" end
    self.Chips = chips
end

function HERO:CoverRect(w, h)
    local pad = S(20)
    local ch = h - pad * 2
    return pad, pad, floor(ch * 0.75), ch
end

function HERO:WinsRect(w, h)
    if w < S(880) then return end
    local pad = S(20)
    local ww = min(S(600), floor(w * 0.34))
    return w - pad - ww, pad, ww, h - pad * 2
end

function HERO:PerformLayout(w, h)
    local cx, cy, cw, ch = self:CoverRect(w, h)
    local tx = cx + cw + S(28)
    local bh = S(46)
    local group = S(208) + (self.DotBar:IsVisible() and S(30) or 0)
    local gy = cy + max(0, floor((ch - group) / 2))
    local by = gy + S(162)
    self.Play:SetSize(S(168), bh)
    self.Play:SetPos(tx, by)
    self.Star:SetSize(bh, bh)
    self.Star:SetPos(tx + S(178), by)
    self.DotBar:SetPos(tx, by + bh + S(16))
    self.DotBar:SetSize(S(300), S(14))
    local wx, wy, ww, wh = self:WinsRect(w, h)
    self.Wins:SetVisible(wx ~= nil)
    if wx then
        self.Wins:SetPos(wx, wy)
        self.Wins:SetSize(ww, wh)
    end
    self.TextX, self.TextY, self.TextW = tx, gy, (wx or w - S(20)) - tx - S(24)
end

function HERO:Paint(w, h)
    local game = self.Shown
    local r = S(8)
    draw.RoundedBox(r, 0, 0, w, h, XeninUI.Theme.Navbar)
    if not game then return end
    local cx, cy, cw, ch = self:CoverRect(w, h)
    local t = (RealTime() - self.SwapAt) / SWAP
    local e = Out(t)
    local shift = S(16) * self.Dir
    local prev = self.Prev
    if prev and e < 1 then
        Parts.Art(prev, cx - shift * e, cy, cw, ch, S(8), Font(20), self.CoverOld, 255 * (1 - e * e * e), 1 + 0.03 * e)
        Parts.Art(game, cx + shift * (1 - e), cy, cw, ch, S(8), Font(20), self.CoverNew, 255 * e, 1 + 0.03 * (1 - e))
    else
        if prev then self.Prev = nil end
        Parts.Art(game, cx, cy, cw, ch, S(8), Font(20), self.CoverNew)
    end
    local tx, gy, textW = self.TextX or cx + cw + S(28), self.TextY or cy, self.TextW or w
    local a1, a2, a3 = Out(t * 1.25), Out(t * 1.25 - 0.12), Out(t * 1.25 - 0.24)
    heroName.a, heroDesc.a, chipFill.a, chipText.a = 255 * a1, 255 * a2, 255 * a3, 255 * a3
    local nameFont = Font(40)
    local badgeW = Parts.BadgeWidth(game.badge and game or nil)
    local name = UI.FitText(game.name, nameFont, badgeW > 0 and textW - badgeW - S(14) or textW)
    local nx = tx + floor((1 - a1) * shift)
    draw.SimpleText(name, nameFont, nx, gy + S(30), heroName, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    if badgeW > 0 then
        surface.SetFont(nameFont)
        Parts.Badge(game, nx + surface.GetTextSize(name) + S(14), gy + S(30) - S(10))
    end
    local y = gy + S(74)
    local desc = game.desc ~= "" and game.desc or game.short
    draw.SimpleText(UI.FitText(desc, Font(18), textW), Font(18), tx + floor((1 - a2) * shift), y, heroDesc, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    local slide = floor((1 - a3) * shift)
    local px, py, ph = tx + slide, y + S(30), S(30)
    local font = Font(14)
    surface.SetFont(font)
    for _, text in ipairs(self.Chips or NO_CHIPS) do
        local pw = surface.GetTextSize(text) + S(24)
        if px + pw > tx + textW then break end
        draw.RoundedBox(S(6), px, py, pw, ph, chipFill)
        draw.SimpleText(text, font, px + S(12), py + ph / 2, chipText, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        surface.SetFont(font)
        px = px + pw + S(8)
    end
end

function HERO:OnMousePressed(code)
    if code ~= MOUSE_LEFT or not self.Shown then return end
    local x, y = self:CursorPos()
    local cx, cy, cw, ch = self:CoverRect(self:GetWide(), self:GetTall())
    if x >= cx and x <= cx + cw and y >= cy and y <= cy + ch then openGame(self.Shown.id) end
end

function HERO:OnRemove()
    hook.Remove("UnifiedGambling.PlayerCountsUpdated", self)
end

vgui.Register("UnifiedGambling.Hub.Hero", HERO, "Panel")
local SHELF = {}

function SHELF:Init()
    self.Header = self:Add("Panel")
    self.Header:Dock(TOP)
    self.Header:SetTall(S(40))
    self.Header.Paint = function(_, w, h)
        Parts.Section(w, h, self.Title or "", self.CountText)
    end
    self.Grid = self:Add("UnifiedGambling.Hub.Grid")
    self.Grid:Dock(TOP)
    self.Grid:DockMargin(0, S(4), 0, 0)
    self.Grid:SetMaxRows(1)
end

function SHELF:Setup(title, category)
    self.Title, self.Category = title, category
    if category then
        self.All = MUI.MenuButton(self.Header, "See all", "secondary", function() showCategory(category) end)
        self.All:Dock(RIGHT)
        self.All:DockMargin(0, S(3), 0, S(3))
        self.All:SetWide(S(92))
    end
end

function SHELF:SetGames(list, subFn, total)
    self.CountText = total and Parts.CountText[total] or nil
    self.Grid:SetGames(list, subFn)
    self:InvalidateLayout(true)
end

function SHELF:PerformLayout(w, h)
    local tall = self.Header:GetTall() + S(4) + self.Grid:GetTall()
    if self:GetTall() ~= tall then self:SetTall(tall) end
end

vgui.Register("UnifiedGambling.Hub.Shelf", SHELF, "Panel")

local FEED = {}

function FEED:Init()
    self.Cards = {}
    self.Known = setmetatable({}, {__mode = "k"})
    self:SetTall(S(40) + S(4) + S(64))
    hook.Add("UnifiedGambling.Hub.FeedChanged", self, function(pnl) pnl:Build() end)
    self:Build()
end

local flashCol = Color(46, 204, 113, 0)
local FLASH = 1.6

local function feedCardPaint(card, w, h)
    card.HoverAmt = Parts.Ease(card.HoverAmt, card:IsHovered() and 1 or 0, 14)
    card.PressAmt = Parts.Ease(card.PressAmt, card:IsDown() and 1 or 0, 30)
    draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
    if card.FlashAt then
        local t = (RealTime() - card.FlashAt) / FLASH
        if t >= 1 then
            card.FlashAt = nil
        else
            local f = t < 0.12 and Out(t / 0.12) or 1 - Out((t - 0.12) / 0.88)
            flashCol.a = 34 * f
            draw.RoundedBox(S(8), 0, 0, w, h, flashCol)
        end
    end
    if card.HoverAmt > 0.01 then draw.RoundedBox(S(8), 0, 0, w, h, Parts.Wash(9 * card.HoverAmt)) end
    if card.PressAmt > 0.01 then draw.RoundedBox(S(8), 0, 0, w, h, Parts.Press(45 * card.PressAmt)) end
    local win, game = card.Win, card.Game
    local sq = h - S(16)
    if game then Parts.Square(game, S(8), S(8), sq, S(6)) end
    local tx = S(8) + sq + S(10)
    local profit = card.Profit or ""
    surface.SetFont(Font(16))
    local pw = surface.GetTextSize(profit)
    surface.SetFont(Font(13))
    local mw = surface.GetTextSize(card.Mult)
    draw.SimpleText(UI.FitText(Parts.Name(win.sid64), Font(15), w - tx - pw - S(20)), Font(15), tx, h / 2 - S(9), C.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText(UI.FitText(card.Sub, Font(13), w - tx - mw - S(20)), Font(13), tx, h / 2 + S(10), C.muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText(profit, Font(16), w - S(12), h / 2 - S(9), C.win, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    draw.SimpleText(card.Mult, Font(13), w - S(12), h / 2 + S(10), C.gold, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
end

local function feedCardClick(card)
    if card.Game then openGame(card.Game.id) end
end

function FEED:Build()
    local feed = Data.Feed
    local known, now = self.Known, RealTime()
    local primed = next(known) ~= nil
    for i, win in ipairs(feed) do
        local card = self.Cards[i]
        if not IsValid(card) then
            card = self:Add("DButton")
            card:SetText("")
            card.HoverAmt, card.PressAmt = 0, 0
            card.Paint = feedCardPaint
            card.DoClick = feedCardClick
            self.Cards[i] = card
        end
        if card.Win ~= win then
            card.Win, card.Game = win, Data.Game(win.game)
            card.Profit = Parts.Gain(win.paid - win.bet, "cash")
            card.Mult = Parts.Mult(win.mult)
            card.Sub = (card.Game and card.Game.name or win.game) .. "  " .. Parts.Ago(win.time)
            card.FlashAt = primed and not known[win] and now or nil
        end
        known[win] = true
    end
    for i = #feed + 1, #self.Cards do
        if IsValid(self.Cards[i]) then self.Cards[i]:Remove() end
        self.Cards[i] = nil
    end
    self:SetVisible(#feed > 0)
    self:InvalidateLayout()
end

function FEED:PerformLayout(w, h)
    local gap = S(14)
    local cols, cw = Parts.Columns(w, S(270), gap)
    local top = S(44)
    for i, card in ipairs(self.Cards) do
        local shown = i <= cols
        card:SetVisible(shown)
        if shown then
            card:SetPos((i - 1) * (cw + gap), top)
            card:SetSize(cw, S(64))
        end
    end
end

function FEED:Paint(w, h)
    Parts.Section(w, S(40), "Live wins")
end

function FEED:OnRemove()
    hook.Remove("UnifiedGambling.Hub.FeedChanged", self)
end

vgui.Register("UnifiedGambling.Hub.Feed", FEED, "Panel")

local LOBBY = {}

function LOBBY:Init()
    self.Scroll = Parts.Scroll(self)
    self.Scroll:Dock(FILL)
    self.Hero = self.Scroll:Add("UnifiedGambling.Hub.Hero")
    self.Hero:Dock(TOP)
    self.Recent = self.Scroll:Add("UnifiedGambling.Hub.Shelf")
    self.Recent:Dock(TOP)
    self.Recent:Setup("Continue playing", "recent")
    self.Feed = self.Scroll:Add("UnifiedGambling.Hub.Feed")
    self.Feed:Dock(TOP)
    self.Shelves = {}
    for _, id in ipairs(Data.Categories) do
        local shelf = self.Scroll:Add("UnifiedGambling.Hub.Shelf")
        shelf:Dock(TOP)
        shelf:Setup(Data.CategoryNames[id], id)
        self.Shelves[id] = shelf
    end
    local function rebuild(pnl) pnl:Rebuild() end
    hook.Add("UnifiedGambling.Hub.ListChanged", self, rebuild)
    hook.Add("UnifiedGambling.Hub.MeChanged", self, rebuild)
    hook.Add("UnifiedGambling.CatalogUpdated", self, function(pnl) pnl.Hero:Refresh() pnl:Rebuild() end)
    hook.Add("UnifiedGambling.CurrencyChanged", self, function(pnl) pnl.Hero:Refresh() end)
    self.Sections = {self.Hero, self.Recent, self.Feed}
    for _, id in ipairs(Data.Categories) do self.Sections[#self.Sections + 1] = self.Shelves[id] end
    self:Rebuild()
    self:Reveal()
end

function LOBBY:Reveal()
    self.RevealAt = RealTime()
    for _, section in ipairs(self.Sections) do section:SetAlpha(0) end
end

function LOBBY:Think()
    local at = self.RevealAt
    if not at then return end
    local now, step, done = RealTime(), 0, true
    for _, section in ipairs(self.Sections) do
        if section:IsVisible() then
            local e = Out((now - at - step * REVEAL_STEP) / REVEAL)
            section:SetAlpha(255 * e)
            if e < 1 then done = false end
            step = step + 1
        else
            section:SetAlpha(255)
        end
    end
    if done then self.RevealAt = nil end
end

local function recentSub(map)
    return function(game)
        local r = map[game.id]
        if not r then return nil end
        local gain = Parts.Gain(r.net, "cash")
        if gain then return gain, C.win, Parts.Ago(r.time), C.faint end
        return Parts.Ago(r.time), C.muted
    end
end

function LOBBY:Rebuild()
    local recent = Data.Recent(12)
    local map, games = {}, {}
    for i, r in ipairs(recent) do
        map[r.game.id] = r
        games[i] = r.game
    end
    self.Recent:SetGames(games, recentSub(map), #games)
    self.Recent:SetVisible(#games > 0)
    for _, id in ipairs(Data.Categories) do
        local list = Data.Query(id, Data.View.sort)
        local shelf = self.Shelves[id]
        shelf:SetGames(list, nil, #list)
        shelf:SetVisible(#list > 0)
    end
    self.Scroll:InvalidateLayout()
end

function LOBBY:PerformLayout(w, h)
    local pad = S(16)
    self:DockPadding(pad, pad, S(6), pad)
    local heroH = math.Clamp(floor(h * 0.42), S(250), S(330))
    if self.Hero:GetTall() ~= heroH then self.Hero:SetTall(heroH) end
    self.Hero:DockMargin(0, 0, S(10), S(18))
    self.Recent:DockMargin(0, 0, S(10), S(18))
    self.Feed:DockMargin(0, 0, S(10), S(18))
    for _, shelf in pairs(self.Shelves) do shelf:DockMargin(0, 0, S(10), S(18)) end
end

function LOBBY:OnSwitchedTo()
    self.Hero:Refresh()
    self:Rebuild()
    self:Reveal()
    Parts.Page(self)
end

function LOBBY:OnRemove()
    hook.Remove("UnifiedGambling.Hub.ListChanged", self)
    hook.Remove("UnifiedGambling.Hub.MeChanged", self)
    hook.Remove("UnifiedGambling.CatalogUpdated", self)
    hook.Remove("UnifiedGambling.CurrencyChanged", self)
end

vgui.Register("UnifiedGambling.Hub.Lobby", LOBBY, "Panel")

local SORTS = {{id = "popular", label = "Popular"}, {id = "az", label = "A to Z"}, {id = "new", label = "New"}}
local BROWSE_CATS = {"all", "favourites", "recent", "slots", "originals", "tables", "pvp"}

local BROWSE = {}

function BROWSE:Init()
    self.Bar = self:Add("Panel")
    self.Bar:Dock(TOP)
    local items = {}
    for i, id in ipairs(BROWSE_CATS) do items[i] = {id = id, label = Data.CategoryNames[id], count = 0} end
    self.Cats = Parts.ChipRow(self.Bar, items, function() return Data.View.category end, showCategory)
    self.Sorts = Parts.ChipRow(self.Bar, SORTS, function() return Data.View.sort end, function(id) Data.SetView(nil, id) end)
    self.Bar.PerformLayout = function(bar, w)
        local sortW = self.Sorts:WidthNeeded()
        local catW = self.Cats:WidthNeeded()
        local gap = S(16)
        local oneLine = catW + gap + sortW <= w
        self.Cats:SetPos(0, 0)
        self.Cats:SetWide(oneLine and catW + S(2) or w)
        self.Cats:InvalidateLayout(true)
        self.Sorts:SetWide(sortW + S(2))
        self.Sorts:InvalidateLayout(true)
        if oneLine then
            self.Sorts:SetPos(w - sortW - S(2), 0)
        else
            self.Sorts:SetPos(0, self.Cats:GetTall() + S(8))
        end
        local tall = oneLine and max(self.Cats:GetTall(), self.Sorts:GetTall()) or self.Cats:GetTall() + S(8) + self.Sorts:GetTall()
        if bar:GetTall() ~= tall then bar:SetTall(tall) end
    end
    self.Scroll = Parts.Scroll(self)
    self.Scroll:Dock(FILL)
    self.Grid = self.Scroll:Add("UnifiedGambling.Hub.Grid")
    self.Grid:Dock(TOP)
    self.Empty = self:Add("UnifiedGambling.Hub.Empty")
    self.Empty:Dock(FILL)
    self.Empty:Setup("", nil, "Browse games", function() showCategory("all") end)
    self.Empty:SetVisible(false)
    hook.Add("UnifiedGambling.Hub.ListChanged", self, function(pnl, list, totals) pnl:Apply(list, totals) end)
    self:Apply(Data.Rebuild(), Data.Totals)
end

local EMPTY = {
    favourites = {"No favourites yet", "Star a game to keep it here"},
    recent = {"Nothing played yet", "Your recent games show up here"},
}

function BROWSE:Apply(list, totals)
    for _, chip in ipairs(self.Cats.Chips) do
        local n = totals[chip.ChipId] or 0
        chip:SetCount(n)
        local shown = chip.ChipId == "all" or chip.ChipId == Data.View.category or n > 0
        if chip:IsVisible() ~= shown then chip:SetVisible(shown) end
    end
    self.Bar:InvalidateLayout()
    local recent
    if Data.View.category == "recent" then
        recent = {}
        for _, r in ipairs(Data.Recent()) do recent[r.game.id] = r end
    end
    self.Grid:SetGames(list, recent and recentSub(recent) or nil)
    local empty = #list == 0
    local text = EMPTY[Data.View.category] or {"No games here", "Try another category"}
    self.Empty.Title, self.Empty.Sub = text[1], text[2]
    self.Empty:SetVisible(empty)
    self.Scroll:SetVisible(not empty)
    self.Scroll:InvalidateLayout()
end

function BROWSE:PerformLayout(w, h)
    local pad = S(16)
    self:DockPadding(pad, pad, S(6), pad)
    self.Bar:DockMargin(0, 0, S(10), S(14))
    self.Empty:DockMargin(0, 0, S(10), 0)
end

function BROWSE:OnSwitchedTo()
    Parts.Page(self)
end

function BROWSE:OnRemove()
    hook.Remove("UnifiedGambling.Hub.ListChanged", self)
end

vgui.Register("UnifiedGambling.Hub.Browse", BROWSE, "Panel")

return true

