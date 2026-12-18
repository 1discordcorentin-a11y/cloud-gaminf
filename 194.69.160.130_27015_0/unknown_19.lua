-- oink.industries
-- lua source: mutiny/casino.hub
local Hub = UnifiedGambling.Hub
local Data, Parts = Hub.Data, Hub.Parts
local UI = UnifiedGambling.UI
local MUI = MutinyUI
local S, Font = MUI.M, MUI.MenuFont
local C = Parts.C
local IsValid, ipairs, pairs, math, draw, surface = IsValid, ipairs, pairs, math, draw, surface
local floor, max, min = math.floor, math.max, math.min
local LocalToScreen = FindMetaTable("Panel").LocalToScreen

local PRESENCE_DELAY = 0.2
local GAME_ASPECT = 16 / 9
local FRAME_KEY = "UnifiedGambling.Frame:GamblingHub:20261208-169"

local function sidebarWide(w)
    return math.Clamp(S(250), 180, floor(w * 0.24))
end

local function chromeTall()
    return S(40) + S(56)
end

local NAV = {
    {id = "lobby", name = "Lobby", icon = "hub_home", color = Color(158, 53, 210), panel = "UnifiedGambling.Hub.Lobby"},
    {id = "favourites", name = "Favourites", icon = "hub_star", color = Color(240, 190, 60), category = "favourites"},
    {id = "recent", name = "Recently played", icon = "hub_clock", color = Color(100, 200, 255), category = "recent"},
    false,
    {id = "slots", name = "Slots", icon = "hub_slots", color = Color(247, 80, 188), category = "slots"},
    {id = "originals", name = "Originals", icon = "hub_originals", color = Color(255, 152, 0), category = "originals"},
    {id = "tables", name = "Tables", icon = "hub_tables", color = Color(20, 184, 166), category = "tables"},
    {id = "pvp", name = "PvP", icon = "hub_pvp", color = Color(220, 20, 60), category = "pvp"},
    {id = "all", name = "All games", icon = "hub_grid", color = Color(52, 152, 219), category = "all"},
    false,
    {id = "leaderboard", name = "Leaderboards", desc = "Top players by game", icon = "hub_trophy", color = Color(255, 215, 0), panel = "UnifiedGambling.Hub.Board"},
    {id = "history", name = "History", desc = "Every round you played", icon = "hub_history", color = Color(100, 200, 255), panel = "UnifiedGambling.Hub.History"},
    {id = "rakeback", name = "Rakeback", icon = "rakeback", color = Color(255, 215, 0), panel = "UnifiedGambling.Game.Rakeback", bucket = "hub"},
    {id = "cabinet_rakeback", name = "Cabinet Rakeback", icon = "rakeback", color = Color(255, 215, 0), panel = "UnifiedGambling.Game.CabinetRakeback", bucket = "cabinet"},
    {id = "credits_divider", credits = true},
    {id = "deposit", name = "Deposit", desc = "Items to credits", icon = "deposit", color = Color(255, 215, 0), panel = "UnifiedGambling.Credits.DepositPage", credits = true},
    {id = "withdraw", name = "Withdraw", desc = "Credits to items", icon = "withdraw", color = Color(255, 215, 0), panel = "UnifiedGambling.Credits.WithdrawPage", credits = true},
    {id = "credits_history", name = "Credits History", desc = "Your credits activity", icon = "credits_history", color = Color(255, 215, 0), panel = "UnifiedGambling.Credits.HistoryPage", credits = true},
}

local playerStart, playerEnd = Color(208, 62, 106), Color(200, 60, 123)
local ringStart, ringEnd = Color(251, 211, 50), Color(69, 198, 103)
local wagerColor = Color(255, 255, 255, 200)
local descColor = Color(171, 171, 171)

local function scaledFonts()
    Font(13) Font(14) Font(15) Font(16) Font(20) Font(28)
end

local PLAYER = {}

function PLAYER:Init()
    self:SetTall(S(78))
    self.Avatar = self:Add("XeninUI.Avatar")
    self.Avatar:SetPlayer(LocalPlayer(), 128)
    self.Avatar:SetVertices(30)
    self.Avatar:SetMouseInputEnabled(false)
    self:Update()
    hook.Add("UnifiedGambling.Hub.MeChanged", self, function(pnl) pnl:Update() end)
end

function PLAYER:Update()
    local me = Data.Me
    self.Wagered = me.ready and "Wagered " .. Parts.Short(me.wagered) or "Wagered ..."
end

local cardX, cardY, cardSize, cardPad
local function cardMask() XeninUI:DrawRoundedBox(cardSize / 2, cardPad, cardPad, cardSize, cardSize, color_white) end
local function cardFill() draw.SimpleLinearGradient(cardX + cardPad, cardY + cardPad, cardSize, cardSize, ringStart, ringEnd, true) end

function PLAYER:Paint(w, h)
    local x, y = LocalToScreen(self)
    draw.SimpleLinearGradient(x, y, w, h, playerStart, playerEnd)
    cardX, cardY, cardPad, cardSize = x, y, S(12), h - S(24)
    if cardSize >= 2 then XeninUI:Mask(cardMask, cardFill) end
    local tx = h + S(4)
    local nick = IsValid(LocalPlayer()) and LocalPlayer():Nick() or ""
    XeninUI:DrawShadowText(UI.FitText(nick, Font(20), w - tx - S(10)), Font(20), tx, h / 2 - S(2), color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM, 1, 200)
    XeninUI:DrawShadowText(self.Wagered, Font(14), tx, h / 2 + S(2), wagerColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, 1, 200)
end

function PLAYER:PerformLayout(w, h)
    self.Avatar:SetPos(S(14), S(14))
    self.Avatar:SetSize(h - S(28), h - S(28))
end

function PLAYER:OnRemove()
    hook.Remove("UnifiedGambling.Hub.MeChanged", self)
end

vgui.Register("UnifiedGambling.PlayerCard", PLAYER, "DPanel")

local current, curW, curH
local function rowMask() XeninUI:DrawRoundedBox(0, 0, 0, curW, curH, color_white) end
local function rowFill()
    local x, y = LocalToScreen(current)
    draw.SimpleLinearGradient(x, y, curW, curH, current.FillA, current.FillB, true)
end

local function paintRow(btn, w, h)
    local nav = btn.Nav
    local a = btn.GradientAlpha
    if a > 0.5 then
        local fa, fb, col = btn.FillA, btn.FillB, nav.color
        fa.r, fa.g, fa.b, fa.a = col.r, col.g, col.b, a
        fb.r, fb.g, fb.b, fb.a = col.r, col.g, col.b, a * 0.78
        current, curW, curH = btn, w, h
        XeninUI:Mask(rowMask, rowFill)
    end
    local s = S(22)
    UI.DrawGameIcon(nav.icon, S(18), (h - s) / 2, s, nil, color_white)
    local x = S(18) + s + S(14)
    local st = btn.LiveSt
    if not st then
        st = {}
        btn.LiveSt = st
    end
    local compact = h < S(40)
    Parts.Live(btn.Live or 0, w - S(14), compact and h / 2 or S(16), Font(13), TEXT_ALIGN_RIGHT, st)
    if compact then
        XeninUI:DrawShadowText(nav.name, Font(18), x, h / 2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, 1, 125)
        return
    end
    XeninUI:DrawShadowText(nav.name, Font(18), x, h / 2 + S(1), color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM, 1, 125)
    XeninUI:DrawShadowText(btn.Desc or "", Font(14), x, h / 2 + S(1), a >= 128 and wagerColor or btn.DescColor or descColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, 1, 125)
end

local function paintDivider(pnl, w, h)
    surface.SetDrawColor(255, 255, 255, 10)
    surface.DrawRect(S(18), floor(h / 2), w - S(36), max(1, S(1)))
end

local GAMEBAR = {}

function GAMEBAR:Init()
    self.Back = self:Add("DButton")
    self.Back:SetText("")
    self.Back.HoverAmt = 0
    self.Back.Paint = function(btn, w, h)
        btn.HoverAmt = Parts.Ease(btn.HoverAmt, btn:IsHovered() and 1 or 0, 14)
        draw.RoundedBox(S(6), 0, 0, w, h, XeninUI.Theme.Navbar)
        if btn.HoverAmt > 0.01 then draw.RoundedBox(S(6), 0, 0, w, h, Parts.Wash(10 * btn.HoverAmt)) end
        local s = S(16)
        UI.DrawGameIcon("hub_left", S(12), (h - s) / 2, s, nil, C.text)
        draw.SimpleText("Lobby", Font(15), S(12) + s + S(8), h / 2, C.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    self.Back.DoClick = function()
        local frame = UnifiedGambling.Frame
        if IsValid(frame) then frame:ShowLobby() end
    end
    self.Recent = {}
    hook.Add("UnifiedGambling.Hub.MeChanged", self, function(pnl) pnl:Build() end)
end

function GAMEBAR:SetGame(id)
    self.GameId = id
    self:Build()
end

local function recentPaint(btn, w, h)
    btn.HoverAmt = Parts.Ease(btn.HoverAmt, btn:IsHovered() and 1 or 0, 14)
    local lift = floor(btn.HoverAmt * S(2) + 0.5)
    Parts.Square(btn.Game, 0, S(2) - lift, w, S(8))
    if btn.HoverAmt > 0.01 then draw.RoundedBox(S(8), 0, S(2) - lift, w, w, Parts.Wash(18 * btn.HoverAmt)) end
end

local function recentClick(btn)
    local frame = UnifiedGambling.Frame
    if IsValid(frame) then frame:SetActiveGame(btn.Game.id) end
end

function GAMEBAR:Build()
    for _, btn in ipairs(self.Recent) do btn:Remove() end
    self.Recent = {}
    for _, r in ipairs(Data.Recent(8)) do
        if r.game.id ~= self.GameId and #self.Recent < 6 then
            local btn = self:Add("DButton")
            btn:SetText("")
            btn.Game, btn.HoverAmt = r.game, 0
            btn.Paint = recentPaint
            btn.DoClick = recentClick
            if MutinyHUD and MutinyHUD.Tooltip then MutinyHUD.Tooltip(btn, r.game.name) end
            self.Recent[#self.Recent + 1] = btn
        end
    end
    self:InvalidateLayout()
end

function GAMEBAR:PerformLayout(w, h)
    local bh = h - S(12)
    surface.SetFont(Font(15))
    self.Back:SetSize(S(12) + S(16) + S(8) + surface.GetTextSize("Lobby") + S(14), bh)
    self.Back:SetPos(0, S(4))
    local s = bh
    local x = w - s
    for i = #self.Recent, 1, -1 do
        local btn = self.Recent[i]
        btn:SetSize(s, s + S(2))
        btn:SetPos(x, S(3))
        x = x - s - S(8)
    end
    self.RecentX = x + s
end

function GAMEBAR:Paint(w, h)
    local game = Data.Game(self.GameId)
    if not game then return end
    local bx = self.Back:GetWide() + S(16)
    local sq = h - S(12)
    Parts.Square(game, bx, S(4), sq, S(8))
    local tx = bx + sq + S(12)
    draw.SimpleText(game.name, Font(18), tx, h / 2 - S(8), C.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    local count = UnifiedGambling.PlayerCounts[game.id] or 0
    if count > 0 then
        local st = self.LiveSt
        if not st or st.id ~= game.id then
            st = {id = game.id}
            self.LiveSt = st
        end
        Parts.Live(count, tx, h / 2 + S(12), Font(13), TEXT_ALIGN_LEFT, st)
    else
        draw.SimpleText(game.short or "", Font(13), tx, h / 2 + S(12), C.muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    if #self.Recent > 0 and self.RecentX then
        draw.SimpleText("Recent", Font(13), self.RecentX - S(10), h / 2, C.faint, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
end

function GAMEBAR:OnRemove()
    hook.Remove("UnifiedGambling.Hub.MeChanged", self)
end

vgui.Register("UnifiedGambling.Hub.GameBar", GAMEBAR, "Panel")

local PANEL = {}

function PANEL:Init()
    UnifiedGambling.Frame = self
    scaledFonts()
    self.Rows, self.NavById = {}, {}
    self.title:SetFont(Font(28))

    self.Sidebar = self:Add("XeninUI.SidebarV2F4")
    self.Sidebar:Dock(LEFT)
    self.Background = self:Add("Panel")
    self.Background:Dock(FILL)
    self.Background.Paint = function(_, w, h)
        XeninUI:DrawRoundedBoxEx(S(6), 0, 0, w, h, XeninUI.Theme.Background, false, false, false, true)
    end
    self.Background.PerformLayout = function(bg, w, h) self:LayoutBody(w, h) end
    self.Sidebar:SetBody(self.Background)

    self.GameBar = self.Background:Add("UnifiedGambling.Hub.GameBar")
    self.GameBar:Dock(TOP)
    self.GameBar:SetVisible(false)

    self.PlayerCard = self.Sidebar:Add("UnifiedGambling.PlayerCard")
    self.PlayerCard:Dock(TOP)

    local frame = self
    local baseSetActive = self.Sidebar.SetActive
    function self.Sidebar:SetActive(id)
        frame.PendingGameId = nil
        local oldEntry = self.Active and self.Panels[self.Active]
        if oldEntry and IsValid(oldEntry.instance) and oldEntry.instance.OnSwitchedFrom then oldEntry.instance:OnSwitchedFrom() end
        local entry = self.Panels[id]
        local category = entry and entry.data.category
        if category then
            if IsValid(frame.BrowsePage) then entry.instance = frame.BrowsePage end
            Data.SetView(category)
        end
        local result = baseSetActive(self, id)
        if category then frame.BrowsePage = entry.instance end
        if frame.MutinyShrunk and entry and IsValid(entry.instance) and entry.instance.OnShrunk then entry.instance:OnShrunk() end
        frame:Navigated(entry)
        return result
    end

    self:CreateNav()

    local scroll = self.Sidebar.Scroll
    local scrollLayout = scroll.PerformLayout
    scroll.PerformLayout = function(pnl, ...)
        if IsValid(frame) then frame:FitNav() end
        if scrollLayout then return scrollLayout(pnl, ...) end
    end

    if vgui.GetControlTable("UnifiedGambling.CurrencyToggle") then
        self.CurrencyToggle = self.top:Add("UnifiedGambling.CurrencyToggle")
        self.CurrencyToggle:Dock(LEFT)
    end

    self.top.Paint = function(_, w, h)
        XeninUI:DrawRoundedBoxEx(S(6), 0, 0, w, h, XeninUI.Theme.Primary, true, true, false, false)
    end
    self.Sidebar.Paint = function(_, w, h)
        XeninUI:DrawRoundedBoxEx(S(6), 0, 0, w, h, XeninUI.Theme.Primary, false, false, true, false)
    end
    self.closeBtn.Paint = function(btn, w, h)
        draw.RoundedBox(S(6), 0, 0, w, h, ColorAlpha(XeninUI.Theme.Red, btn.Alpha))
        surface.SetDrawColor(btn.CloseButton)
        surface.SetMaterial(XeninUI.Materials.CloseButton)
        local inset = floor(h * 0.3)
        surface.DrawTexturedRect(inset, inset, w - inset * 2, h - inset * 2)
    end

    if F4Menu and F4Menu.AddNavigator then
        local before = #self.Sidebar:GetChildren()
        F4Menu:AddNavigator(self, false)
        local children = self.Sidebar:GetChildren()
        if #children > before then self.Navigator = children[#children] end
    end

    self:ApplyMode(Data.Mode())
    hook.Add("UnifiedGambling.CurrencyChanged", self, function(pnl, mode) pnl:ApplyMode(mode) end)
    hook.Add("UnifiedGambling.CreditsChanged", self, function(pnl)
        if pnl.AppliedPvP ~= Data.PvPOpen() then pnl:ApplyVisibility() end
    end)
    hook.Add("UnifiedGambling.CatalogUpdated", self, function(pnl) pnl:SyncCatalog() end)
    hook.Add("UnifiedGambling.Hub.ListChanged", self, function(pnl) pnl:UpdateNav() end)
    hook.Add("UnifiedGambling.PlayerCountsUpdated", self, function(pnl) pnl:UpdateNav() end)
    hook.Add("UnifiedGambling.RakebackSynced", self, function(pnl) pnl:UpdateNav() end)

    UnifiedGambling.Games.RequestCatalog()
    Data.RequestRakeback()
    Data.Rebuild()
    self:ShowLobby()
    UnifiedGambling.Audio.CreateVolumeControl(self)
    if vgui.GetControlTable("UnifiedGambling.Hub.WebToggle") then
        self.WebToggle = self.top:Add("UnifiedGambling.Hub.WebToggle")
        self.WebToggle:SetFrame(self)
    end
end

function PANEL:FitNav()
    local scroll = self.Sidebar.Scroll
    local avail = scroll:GetTall()
    if avail <= 0 then return end
    local rows = {}
    for _, btn in ipairs(self.Rows) do
        if btn.NavShown ~= false then rows[#rows + 1] = btn end
    end
    if #rows == 0 then return end
    for _, div in ipairs(self.Dividers) do
        if div:IsVisible() then avail = avail - div:GetTall() end
    end
    local space = max(0, avail)
    local base = floor(space / #rows)
    local extra = space - base * #rows
    for i, btn in ipairs(rows) do
        local t = base + (i <= extra and 1 or 0)
        if btn:GetTall() ~= t then btn:SetTall(t) end
    end
end

function PANEL:CreateNav()
    local sidebar = self.Sidebar
    self.Dividers = {}
    for _, nav in ipairs(NAV) do
        if not nav then
            sidebar:CreateDivider()
            local children = sidebar.Scroll:GetCanvas():GetChildren()
            local div = children[#children]
            div.Paint = paintDivider
            div:SetTall(S(14))
            self.Dividers[#self.Dividers + 1] = div
        elseif nav.id == "credits_divider" then
            sidebar:CreateDivider()
            local children = sidebar.Scroll:GetCanvas():GetChildren()
            local div = children[#children]
            div.Paint = paintDivider
            div:SetTall(S(14))
            div.Nav = nav
            self.CreditsDivider = div
            self.Dividers[#self.Dividers + 1] = div
        else
            local panel = nav.panel or (nav.category and "UnifiedGambling.Hub.Browse")
            local data = {category = nav.category, navId = nav.id, Height = S(52)}
            sidebar:CreatePanel(nav.name, nav.desc or "", panel, nil, data)
            local btn = sidebar.Sidebar[#sidebar.Sidebar]
            btn.Nav = nav
            btn.Desc = nav.desc
            btn.FillA, btn.FillB = Color(0, 0, 0), Color(0, 0, 0)
            btn.Paint = paintRow
            self.Rows[#self.Rows + 1] = btn
            self.NavById[nav.id] = btn
        end
    end
end

function PANEL:UpdateNav()
    local totals = Data.Totals or {}
    local counts = UnifiedGambling.PlayerCounts or {}
    local live = {}
    for _, game in ipairs(UnifiedGambling.Config.Games or {}) do
        local n = counts[game.id] or 0
        if n > 0 and Data.Visible(game) then
            if game.cat then live[game.cat] = (live[game.cat] or 0) + n end
            if game.pvp then live.pvp = (live.pvp or 0) + n end
            live.all = (live.all or 0) + n
        end
    end
    local mode = Data.Mode()
    for _, btn in ipairs(self.Rows) do
        local nav = btn.Nav
        local cat = nav.category
        if cat then
            local n = totals[cat] or 0
            if cat == "favourites" and n == 0 then
                btn.Desc = "Star a game to add it"
            elseif cat == "recent" and n == 0 then
                btn.Desc = "Nothing played yet"
            else
                btn.Desc = n .. (n == 1 and " game" or " games")
            end
            btn.Live = live[cat]
        elseif nav.id == "lobby" then
            btn.Desc = "Featured and your games"
            btn.Live = live.all
        elseif nav.bucket then
            local amount = Data.Rakeback(nav.bucket)
            if amount >= 1 then
                btn.Desc, btn.DescColor = Parts.Amount(amount, mode) .. " to claim", C.gold
            else
                btn.Desc, btn.DescColor = nav.bucket == "cabinet" and "Cabinet play rewards" or "MVP+ house-edge rewards", nil
            end
        end
    end
end

function PANEL:ApplyVisibility()
    local credits = Data.Mode() == "credits"
    self.AppliedPvP = Data.PvPOpen()
    local totals = Data.Totals or {}
    for _, btn in ipairs(self.Rows) do
        local nav = btn.Nav
        local shown = true
        if nav.credits then shown = credits end
        if nav.category == "pvp" then shown = (totals.pvp or 0) > 0 end
        btn.NavShown = shown
        if btn:IsVisible() ~= shown then btn:SetVisible(shown) end
    end
    if IsValid(self.CreditsDivider) then self.CreditsDivider:SetVisible(credits) end
    local scroll = self.Sidebar.Scroll
    self:FitNav()
    scroll:GetCanvas():InvalidateLayout(true)
    scroll:InvalidateLayout(true)
    local active = self.Sidebar.Active and self.Sidebar.Sidebar[self.Sidebar.Active]
    if IsValid(active) and active.NavShown == false then self:ShowLobby() end
    local game = self.CurrentGameId and Data.Game(self.CurrentGameId)
    if game and not Data.Visible(game) then
        if credits and IsValid(self.NavById.deposit) then self:ShowPage("deposit") else self:ShowLobby() end
    end
    self:UpdateNav()
end

function PANEL:ApplyMode(mode)
    local old = self.AppliedMode
    self.AppliedMode = mode
    Data.Rebuild()
    self:ApplyVisibility()
    if mode == "credits" and old ~= "credits" then
        local wallet = UnifiedGambling.Wallet
        local balance = wallet and wallet.Balance and tonumber(wallet.Balance()) or 0
        if balance <= 0 and IsValid(self.NavById.deposit) then self:ShowPage("deposit") end
    end
    Data.RequestRakeback()
    if old == nil or old == mode then return end
    for _, entry in pairs(self.Sidebar.Panels) do
        local instance = entry.instance
        if IsValid(instance) and instance.OnCurrencyChanged then instance:OnCurrencyChanged(mode) end
    end
end

function PANEL:SyncCatalog()
    Data.Rebuild()
    self:ApplyVisibility()
    local pending = self.PendingGameId
    if pending then self:SetActiveGame(pending) end
end

function PANEL:Navigated(entry)
    local gameId = entry and entry.data.gameId or nil
    self.CurrentGameId = gameId
    self.GameBar:SetVisible(gameId ~= nil)
    if gameId then self.GameBar:SetGame(gameId) end
    self.Background:InvalidateLayout()
    if self.NotifiedGame == (gameId or "") then return end
    timer.Create("UnifiedGambling.Hub.Presence", PRESENCE_DELAY, 1, function()
        if not IsValid(self) or UnifiedGambling.Frame ~= self then return end
        local id = self.CurrentGameId or ""
        if self.NotifiedGame == id then return end
        self.NotifiedGame = id
        UnifiedGambling.NotifyGameChange(id)
    end)
end

function PANEL:LayoutBody(w, h)
    if not self.CurrentGameId then
        self.Background:DockPadding(0, 0, 0, 0)
        return
    end
    local bar = S(56)
    local gh = max(0, h - bar)
    local gw = min(w, floor(gh * GAME_ASPECT + 0.5))
    local fit = min(gh, floor(gw / GAME_ASPECT + 0.5))
    local side = floor((w - gw) / 2)
    local spare = gh - fit
    local above = floor(spare / 2)
    self.GameBar:SetTall(bar)
    self.GameBar:DockMargin(S(12), 0, S(12), 0)
    self.Background:DockPadding(side, above, w - gw - side, spare - above)
end

function PANEL:ShowPage(id)
    local btn = self.NavById[id]
    if IsValid(btn) and btn.NavShown ~= false then
        self.Sidebar:SetActive(btn.Id)
        return true
    end
end

function PANEL:ShowLobby()
    self:ShowPage("lobby")
end

function PANEL:ShowCategory(category)
    if not self:ShowPage(category) then
        self:ShowPage("all")
        Data.SetView(category)
    end
end

function PANEL:GameEntry(id)
    local key = "game:" .. id
    local panels = self.Sidebar.Panels
    if not panels[key] then panels[key] = {panelClass = "UnifiedGambling.GameLoader", data = {gameId = id}, instance = nil} end
    return key
end

function PANEL:SetActiveGame(id)
    self.PendingGameId = nil
    if not id or id == "" then return end
    if self:ShowPage(id) then return end
    if id == "cabinetrakeback" then return self:ShowPage("cabinet_rakeback") end
    local game = Data.Game(id)
    if not game then
        if #(UnifiedGambling.Config.Games or {}) == 0 then self.PendingGameId = id end
        return
    end
    if not game.enabled then return self:ShowLobby() end
    if not Data.Visible(game) then
        if Data.Mode() == "credits" and self:ShowPage("deposit") then return end
        return self:ShowLobby()
    end
    self.Sidebar:SetActive(self:GameEntry(id))
end

function PANEL:OnKeyCodePressed(key)
    if key ~= KEY_Y and key ~= KEY_U then return end
    self:MoveToBack()
    chat.Open(key == KEY_U and 2 or 1)
    hook.Add("FinishChat", self, function(pnl)
        pnl:MoveToFront()
        pnl:MakePopup()
        hook.Remove("FinishChat", pnl)
    end)
    return true
end

function PANEL:OnRemove()
    timer.Remove("UnifiedGambling.Hub.Presence")
    if not self.Handoff then UnifiedGambling.NotifyMenuClosed() end
    if UnifiedGambling.Frame == self then UnifiedGambling.Frame = nil end
    local sidebar = self.Sidebar
    local active = sidebar.Active and sidebar.Panels[sidebar.Active]
    if active and IsValid(active.instance) and active.instance.OnSwitchedFrom then active.instance:OnSwitchedFrom() end
    local wallet = UnifiedGambling.Wallet
    if not self.Handoff and wallet and wallet.OnHubClosed then wallet.OnHubClosed() end
end

function PANEL:PerformLayout(w, h)
    self.BaseClass.PerformLayout(self, w, h)
    local top = S(40)
    self.top:SetTall(top)
    self.closeBtn:SetWide(top)
    self.title:DockMargin(S(12), 0, 0, 0)
    if IsValid(self.CurrencyToggle) then self.CurrencyToggle:DockMargin(S(16), 0, 0, 0) end
    self.Sidebar:SetWide(sidebarWide(w))
    self.PlayerCard:SetTall(S(78))
    if IsValid(self.Navigator) then self.Navigator:SetTall(S(32)) end
end

vgui.Register("UnifiedGambling.Frame", PANEL, "XeninUI.Frame")

local function activePanel(frame)
    if not IsValid(frame) or frame ~= UnifiedGambling.Frame then return end
    local sidebar = frame.Sidebar
    local entry = sidebar.Active and sidebar.Panels[sidebar.Active]
    if entry and IsValid(entry.instance) then return entry.instance end
end

local function setShrunk(frame, shrunk)
    if not IsValid(frame) or frame ~= UnifiedGambling.Frame or not IsValid(frame.Sidebar) then return end
    if shrunk == (frame.MutinyShrunk == true) then return end
    frame.MutinyShrunk = shrunk
    local panel = activePanel(frame)
    if not panel then return end
    if shrunk then
        if panel.OnShrunk then panel:OnShrunk() end
    elseif panel.OnRestored then
        panel:OnRestored()
    end
end

hook.Add("MutinyWindows.PiPEntered", "UnifiedGambling.Shrink", function(frame) setShrunk(frame, true) end)
hook.Add("MutinyWindows.PiPExited", "UnifiedGambling.Restore", function(frame) setShrunk(frame, false) end)
hook.Add("MutinyWindows.ZoomEntered", "UnifiedGambling.ShrinkZoom", function(frame) setShrunk(frame, true) end)
hook.Add("MutinyWindows.ZoomExited", "UnifiedGambling.RestoreZoom", function(frame) setShrunk(frame, false) end)

function Hub.FrameSize()
    local w, h = MUI.MenuFrame(1500, 844)
    local chrome = chromeTall()
    local gh = floor((w - sidebarWide(w)) / GAME_ASPECT + 0.5)
    if chrome + gh <= h then return w, chrome + gh end
    gh = h - chrome
    local gw = floor(gh * GAME_ASPECT + 0.5)
    for _ = 1, 3 do w = sidebarWide(w) + gw end
    return w, h
end

local function hubOpened()
    local wallet = UnifiedGambling.Wallet
    if wallet and wallet.OnHubOpened then wallet.OnHubOpened() end
end

function Hub.Open(gameId)
    local web = UnifiedGambling.WebHub
    if web and web.Open(gameId) then return end
    return Hub.OpenClassic(gameId)
end

function Hub.OpenClassic(gameId)
    local existing = UnifiedGambling.Frame
    if IsValid(existing) then
        if gameId and gameId ~= "" then
            existing:SetVisible(true)
            existing:MakePopup()
            existing:SetActiveGame(gameId)
            hubOpened()
            return
        end
        local wasVisible = existing:IsVisible()
        existing:Remove()
        if wasVisible then return end
    end
    local frame = vgui.Create("UnifiedGambling.Frame")
    frame.MutinyKey = FRAME_KEY
    local w, h = Hub.FrameSize()
    frame:SetSize(w, h)
    frame.MutinyMinSize = {math.Round(w * 0.6), math.Round(h * 0.65)}
    frame.MutinyMaxSize = {w, h}
    frame:Center()
    frame:MakePopup()
    frame:SetTitle(UnifiedGambling.Config.MenuTitle or "Gambling Hub")
    if gameId and gameId ~= "" then frame:SetActiveGame(gameId) end
    hubOpened()
    return frame
end

function Hub.Unload()
    if IsValid(UnifiedGambling.Frame) then UnifiedGambling.Frame:Remove() end
end

return Hub

