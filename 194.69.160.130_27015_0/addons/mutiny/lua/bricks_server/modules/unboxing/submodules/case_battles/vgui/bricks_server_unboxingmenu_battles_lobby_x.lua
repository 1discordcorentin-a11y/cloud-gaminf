-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/submodules/case_battles/vgui/bricks_server_unboxingmenu_battles_lobby_x.lua
BRICKS_SERVER.UNBOXING.CASE_BATTLES = BRICKS_SERVER.UNBOXING.CASE_BATTLES or {}
CaseBattles = BRICKS_SERVER.UNBOXING.CASE_BATTLES
local CaseBattles = CaseBattles
local IsValid = IsValid
local pairs = pairs
local ipairs = ipairs
local LocalPlayer = LocalPlayer

local PANEL = {}

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

local cardBack = Color(49, 49, 49)
local grey = Color(120, 120, 120)
local crownCol = Color(255, 220, 80, 220)

local function LerpColor(frac, from, to)
    return Color(
        Lerp(frac, from.r, to.r),
        Lerp(frac, from.g, to.g),
        Lerp(frac, from.b, to.b),
        Lerp(frac, from.a, to.a)
    )
end

local function totalCaseCount(t)
    local n = 0
    for _, q in pairs(t or {}) do n = n + q end
    return n
end

local function winsColor(wins)
    local col = CaseBattles.CONFIG.WincountColors[1].c
    for i = #CaseBattles.CONFIG.WincountColors, 1, -1 do
        if (wins or 0) >= CaseBattles.CONFIG.WincountColors[i].w then
            col = CaseBattles.CONFIG.WincountColors[i].c
            break
        end
    end
    return col
end

function PANEL:QuitBattle()
    if not self.Battle then return end
    net.Start("CaseBattles:LeaveBattle")
    net.SendToServer()
end

function PANEL:Return()
    if not IsValid(self) then return end
    local parent = self:GetParent()
    if IsValid(parent) and parent.BuildMenu then parent:BuildMenu() end
end

function PANEL:Init()
    self.Unboxed = {}
    self.BattleMode = false

    self.TopBar = vgui.Create("DPanel", self)
    self.TopBar:Dock(TOP)
    self.TopBar:DockMargin(0, 0, 0, Scale(10))
    self.TopBar:SetTall(Scale(66))
    self.TopBar.Paint = function(s, w, h) self:PaintTopBar(s, w, h) end

    self.PlayerColumns = vgui.Create("DPanel", self)
    self.PlayerColumns:Dock(FILL)
    self.PlayerColumns:DockMargin(0, 0, 0, 0)
    self.PlayerColumns.Paint = function() end
    self.PlayerColumns.PerformLayout = function(s, w, h)
        local children = s:GetChildren()
        local n = #children
        if n == 0 then return end
        local pad = 10
        local each = (w - pad * (n - 1)) / n
        for i, c in ipairs(children) do
            c:SetSize(each, h)
            c:SetPos((i - 1) * (each + pad), 0)
        end
    end

    hook.Add("CaseBattles:UpdatedBattle", self, function(_, updateType, data)
        if updateType == CASE_BATTLES_UPDATE_PARTICIPANTS then
            self:FillPanel()
        elseif updateType == CASE_BATTLES_UPDATE_CANCELED then
            self:Return()
        elseif updateType == CASE_BATTLES_UPDATE_STATUS then
            if data and data.Status == "in_progress" then
                self:PrepareForBattle()
            elseif data and data.Status == "finished" then
                self:DisplayWinner(data.Winner)
            end
        end
    end)

    hook.Add("CaseBattles:LeftBattle", self, function() self:Return() end)
end

function PANEL:PaintTopBar(s, w, h)
    XeninUI:DrawRoundedBox(6, 0, 0, w, h, XeninUI.Theme.Navbar)

    if not self.Battle then
        draw.SimpleText("No battle data", "BRS_X_Unboxing_18", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        return
    end

    draw.SimpleText("Battle #" .. self.Battle.ID, "BRS_X_Unboxing_14", Scale(14), h/2 - Scale(10), grey, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    local privText = self.Battle.Privacy == "private" and "PRIVATE" or "PUBLIC"
    draw.SimpleText(privText, "BRS_X_Unboxing_14", Scale(14), h/2 + Scale(10), self.Battle.Privacy == "private" and XeninUI.Theme.Orange or XeninUI.Theme.Accent, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    surface.SetFont("BRS_X_Unboxing_14")
    local pw = surface.GetTextSize(privText)
    local modeInfo = CaseBattles.GetModeInfo(self.Battle.Mode)
    draw.SimpleText("- " .. string.upper(modeInfo.label) .. " - " .. modeInfo.desc, "BRS_X_Unboxing_14", Scale(14) + pw + Scale(8), h/2 + Scale(10), self.Battle.Mode == "crazy" and XeninUI.Theme.Purple or grey, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

    if self.BattleMode then
        local total = self.TotalCaseCount or totalCaseCount(self.Battle.Cases)
        local done = 0
        for _, v in pairs(self.Unboxed) do done = done + v end

        local frac = total > 0 and (done / total) or 0
        local barH = 2
        local barX, barY, barW = Scale(80), h - barH, w - Scale(160)
        draw.RoundedBox(0, barX, barY, barW, barH, Color(40, 40, 40))
        if frac > 0 then draw.RoundedBox(0, barX, barY, barW * frac, barH, XeninUI.Theme.Accent) end

        local now = CurTime()
        local textCenterY = (h - barH) / 2
        local mainText, subText, subCol

        if done >= total then
            mainText = "All rounds complete"
        elseif self.PhaseStartCountdownUntil and now < self.PhaseStartCountdownUntil then
            local secs = math.ceil(self.PhaseStartCountdownUntil - now)
            mainText = "Battle starts in " .. secs .. "s"
            subText = "Get ready..."
            subCol = XeninUI.Theme.Accent
        elseif self.PhaseSpinUntil and now < self.PhaseSpinUntil then
            mainText = "Round " .. (done + 1) .. " / " .. total .. "  -  Rolling..."
        elseif self.PhaseNextRoundAt and now < self.PhaseNextRoundAt then
            local secs = math.max(1, math.ceil(self.PhaseNextRoundAt - now))
            mainText = "Round " .. done .. " / " .. total
            subText = "Next round in " .. secs .. "s"
            subCol = Color(220, 220, 100)
        else
            mainText = "Round " .. math.min(total, done + 1) .. " / " .. total
        end

        if subText then
            draw.SimpleText(mainText, "BRS_X_Unboxing_18", w/2, textCenterY - Scale(11), color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(subText, "BRS_X_Unboxing_14", w/2, textCenterY + Scale(11), subCol or grey, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        else
            draw.SimpleText(mainText, "BRS_X_Unboxing_18", w/2, textCenterY, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        return
    end

    local total = totalCaseCount(self.Battle.Cases)
    local text
    if not self.Battle.ReadyToBeginTime then
        text = "Waiting for more players..."
    else
        local secs = math.Round(self.Battle.ReadyToBeginTime - os.time())
        if secs > 0 then text = "Starting in " .. secs .. "s"
        else text = "Starting soon!" end
    end

    draw.SimpleText(text, "BRS_X_Unboxing_18", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw.SimpleText(total .. " case" .. (total == 1 and "" or "s"), "BRS_X_Unboxing_14", w - Scale(14), h/2, grey, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
end

function PANEL:BuildWaitingColumn(slotIndex)
    local battle = self.Battle
    local sid64 = battle.Participants[slotIndex]
    local isLocal = sid64 == LocalPlayer():SteamID64()
    local isOwner = sid64 == battle.Owner

    local col = vgui.Create("DPanel", self.PlayerColumns)
    col.SteamID64 = sid64
    local wins = (battle.Participants.Wins and battle.Participants.Wins[sid64]) or 0
    col.Color = sid64 and winsColor(wins) or grey

    col.Paint = function(s, w, h)
        XeninUI:DrawRoundedBox(6, 0, 0, w, h, s.Color)
        XeninUI:DrawRoundedBox(6, 2, 2, w - 4, h - 4, XeninUI.Theme.Navbar)
    end

    if not sid64 then
        local lbl = vgui.Create("DLabel", col)
        lbl:SetText("Waiting...")
        lbl:SetFont("BRS_X_Unboxing_16")
        lbl:SetTextColor(grey)

        if isLocal == false and battle.Owner == LocalPlayer():SteamID64() then
            local inviteBtn = vgui.Create("DButton", col)
            inviteBtn:SetText("")
            inviteBtn.A = 100
            inviteBtn.Paint = function(s, w, h)
                draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Accent, s.A))
                draw.SimpleText("+ Invite", "BRS_X_Unboxing_14", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
            inviteBtn.OnCursorEntered = function(s) s:Lerp("A", 220) end
            inviteBtn.OnCursorExited = function(s) s:Lerp("A", 100) end
            inviteBtn.DoClick = function()
                local options = {}
                for _, v in ipairs(player.GetAll()) do
                    if v == LocalPlayer() then continue end
                    if table.HasValue(battle.Participants, v:SteamID64()) then continue end
                    options[#options + 1] = v
                end
                local q = vgui.Create("XeninUI.Query")
                q:SetSize(ScrW(), ScrH())
                q:SetCustomWidth(400)
                q:SetBackgroundHeight(Scale(200))
                q:Center()
                q:MakePopup()
                q:SetOption(options)
                q:SetTitle("Invite a player")
                q:SetText("Select a player to invite.")
                q:SetAccept("Invite", function(_, _, _, sid)
                    net.Start("CaseBattles:InvitePlayer")
                        net.WriteString(sid)
                    net.SendToServer()
                end)
            end
            col.InviteBtn = inviteBtn
        end

        col.PerformLayout = function(s, w, h)
            lbl:SizeToContents()
            lbl:SetPos(w/2 - lbl:GetWide()/2, h/2 - lbl:GetTall()/2)
            if IsValid(col.InviteBtn) then
                col.InviteBtn:SetSize(w * 0.6, Scale(36))
                col.InviteBtn:SetPos(w * 0.2, h * 0.6)
            end
        end

        return col
    end

    local p = player.GetBySteamID64(sid64)
    local nick = (IsValid(p) and p:Nick()) or "Unknown"
    if isLocal then nick = nick .. " (You)" end

    local avatarContainer = vgui.Create("DPanel", col)
    avatarContainer.Paint = function(_, w, h)
        TDLibUtil.DrawCircle(w/2, h/2, w/2, ColorAlpha(col.Color, 90))
    end

    local avatar = TDLib("DPanel", avatarContainer)
    avatar:CircleAvatar()
    avatar:SetSteamID(sid64, 128)
    avatar:Dock(FILL)
    avatar:DockMargin(Scale(4), Scale(4), Scale(4), Scale(4))

    local nickLabel = vgui.Create("DLabel", col)
    nickLabel:SetText(nick)
    nickLabel:SetFont("BRS_X_Unboxing_18")
    nickLabel:SetTextColor(color_white)

    local winsBadge = vgui.Create("DPanel", col)
    winsBadge.Paint = function(_, w, h)
        draw.NoTexture()
        local back = { {  x = w/2, y = 0, u = 0, v = 0 }, {  x = w, y = h, u = 0, v = 0 }, {  x = 0, y = h, u = 0, v = 0 } }
        local fg = { {  x = w/2, y = 6, u = 0, v = 0 }, {  x = w - 5, y = h - 4, u = 0, v = 0 }, {  x = 5, y = h - 4, u = 0, v = 0 } }
        surface.SetDrawColor(ColorAlpha(col.Color, 60))
        surface.DrawPoly(back)
        surface.SetDrawColor(col.Color)
        surface.DrawPoly(fg)
        draw.SimpleText(wins, "BRS_X_Unboxing_18B", w/2, h/6*4, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local crownPanel
    if isOwner then
        crownPanel = vgui.Create("DPanel", col)
        crownPanel.Icon = "f1aesWb"
        XeninUI:DownloadIcon(crownPanel, crownPanel.Icon)
        crownPanel.Paint = function(s, w, h)
            XeninUI:DrawIcon(0, 0, w, h, s, crownCol)
        end
    end

    local quitBtn
    if isLocal then
        quitBtn = vgui.Create("DButton", col)
        quitBtn:SetText("")
        quitBtn.Hover = 0
        quitBtn.Icon = "K1r2ao8"
        XeninUI:DownloadIcon(quitBtn, quitBtn.Icon)
        quitBtn.Paint = function(s, w, h)
            XeninUI:DrawIcon(0, 0, w, h, s, LerpColor(s.Hover/220, Color(150,150,150), XeninUI.Theme.Red))
        end
        quitBtn.OnCursorEntered = function(s) s:Lerp("Hover", 220) end
        quitBtn.OnCursorExited = function(s) s:Lerp("Hover", 0) end
        quitBtn.DoClick = function()
            if battle.Owner == LocalPlayer():SteamID64() then
                XeninUI:SimpleQuery("Cancelling battle", "Quitting your own battle will cancel it and refund all participants. Are you sure?", "Yes", function() self:QuitBattle() end, "No")
                return
            end
            self:QuitBattle()
        end
    end

    col.PerformLayout = function(s, w, h)
        local avatarSize = math.Clamp(w * 0.55, 60, 128)
        avatarContainer:SetSize(avatarSize, avatarSize)
        avatarContainer:SetPos(w/2 - avatarSize/2, Scale(32))

        nickLabel:SizeToContents()
        nickLabel:SetPos(w/2 - nickLabel:GetWide()/2, Scale(36) + avatarSize + Scale(12))

        winsBadge:SetSize(Scale(56), Scale(56))
        winsBadge:SetPos(w/2 - Scale(28), h - Scale(80))

        if IsValid(crownPanel) then
            crownPanel:SetSize(Scale(28), Scale(28))
            crownPanel:SetPos(Scale(10), Scale(10))
        end
        if IsValid(quitBtn) then
            quitBtn:SetSize(Scale(28), Scale(28))
            quitBtn:SetPos(w - Scale(38), Scale(10))
        end
    end

    return col
end

function PANEL:FillPanel(battle)
    self.Battle = battle or CaseBattles.CurrentBattle
    if not self.Battle then return end

    self.BattleMode = false
    self.TotalCaseCount = nil
    self.Unboxed = {}

    self.PlayerColumns:Clear()
    self.PlayerColumns:SetVisible(true)

    if IsValid(self.BattleColumns) then self.BattleColumns:Remove() end
    if IsValid(self.CaseProgressBar) then self.CaseProgressBar:Remove() end

    self.PlayerPanels = {}
    for i = 1, self.Battle.MaxParticipants do
        local col = self:BuildWaitingColumn(i)
        local sid = self.Battle.Participants[i]
        if sid then self.PlayerPanels[sid] = col end
    end
end

function PANEL:BuildBattleColumn(sid64, slotIndex)
    local col = vgui.Create("DPanel", self.BattleColumns)
    col.SteamID64 = sid64
    col.Points = 0

    local wins = (self.Battle.Participants.Wins and self.Battle.Participants.Wins[sid64]) or 0
    col.Color = winsColor(wins)
    col.NextColor = nil
    col.AccentColor = col.Color

    col.Paint = function(s, w, h)
        if s.NextColor then
            s.Color = LerpColor(FrameTime() * 5, s.Color, s.NextColor)
            if s.Color == s.NextColor then s.NextColor = nil end
        end
        XeninUI:DrawRoundedBox(8, 0, 0, w, h, s.Color)
        XeninUI:DrawRoundedBox(8, 3, 3, w - 6, h - 6, XeninUI.Theme.Navbar)
    end

    local header = vgui.Create("DPanel", col)
    header:Dock(TOP)
    header:SetTall(Scale(96))
    header:DockMargin(Scale(10), Scale(10), Scale(10), 0)
    header:DockPadding(Scale(8), Scale(8), Scale(8), Scale(8))
    header.Paint = function(_, w, h)
        XeninUI:DrawRoundedBox(6, 0, 0, w, h, XeninUI.Theme.Background)
    end

    local av = TDLib("DPanel", header)
    av:CircleAvatar()
    av:SetSteamID(sid64, 128)
    av:Dock(LEFT)
    av:SetWide(Scale(80))
    av:DockMargin(0, 0, Scale(10), 0)

    local p = player.GetBySteamID64(sid64)
    local nick = IsValid(p) and p:Nick() or "Unknown"

    local nameLabel = vgui.Create("DLabel", header)
    nameLabel:Dock(TOP)
    nameLabel:SetTall(Scale(28))
    nameLabel:SetFont("BRS_X_Unboxing_20")
    nameLabel:SetTextColor(color_white)
    nameLabel:SetText(nick)
    col.NameLabel = nameLabel

    local pointsLabel = vgui.Create("DLabel", header)
    pointsLabel:Dock(TOP)
    pointsLabel:SetTall(Scale(26))
    pointsLabel:SetFont("BRS_X_Unboxing_18B")
    pointsLabel:SetTextColor(col.Color)
    pointsLabel:SetText("0 pts")
    col.PointsLabel = pointsLabel

    local winsLine = vgui.Create("DLabel", header)
    winsLine:Dock(TOP)
    winsLine:SetTall(Scale(18))
    winsLine:SetFont("BRS_X_Unboxing_14")
    winsLine:SetTextColor(Color(170, 170, 170))
    winsLine:SetText(wins .. " win" .. (wins == 1 and "" or "s"))

    local rouletteWrap = vgui.Create("DPanel", col)
    rouletteWrap:Dock(TOP)
    rouletteWrap:SetTall(Scale(112))
    rouletteWrap:DockMargin(Scale(10), Scale(12), Scale(10), 0)
    rouletteWrap.Paint = function(_, w, h)
        XeninUI:DrawRoundedBox(6, 0, 0, w, h, XeninUI.Theme.Background)
    end

    local roulette = vgui.Create("bricks_server_unboxingmenu_battles_compact_roulette_x", rouletteWrap)
    roulette:Dock(FILL)
    roulette:DockMargin(Scale(8), Scale(8), Scale(8), Scale(8))
    roulette:SetSlotSize(Scale(80))
    roulette:SetPinColor(col.Color)
    col.Roulette = roulette

    local wonHeader = vgui.Create("DPanel", col)
    wonHeader:Dock(TOP)
    wonHeader:SetTall(Scale(28))
    wonHeader:DockMargin(Scale(10), Scale(12), Scale(10), 0)
    wonHeader.Paint = function(_, w, h)
        draw.SimpleText("ITEMS WON", "BRS_X_Unboxing_14", 4, h/2, Color(170, 170, 170), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        local n = col.WonCount or 0
        draw.SimpleText(n .. " item" .. (n == 1 and "" or "s"), "BRS_X_Unboxing_14", w - 4, h/2, Color(120, 120, 120), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    local wonContainer = vgui.Create("DPanel", col)
    wonContainer:Dock(FILL)
    wonContainer:DockMargin(Scale(10), Scale(4), Scale(10), Scale(10))
    wonContainer:DockPadding(Scale(6), Scale(6), Scale(6), Scale(6))
    wonContainer.Paint = function(_, w, h)
        XeninUI:DrawRoundedBox(6, 0, 0, w, h, XeninUI.Theme.Background)
    end

    wonContainer.PerformLayout = function()
        if col.RelayoutWon then col:RelayoutWon() end
    end

    local wonScroll = vgui.Create("XeninUI.ScrollPanel", wonContainer)
    wonScroll:Dock(FILL)

    local grid = vgui.Create("DIconLayout", wonScroll)
    grid:Dock(TOP)
    grid:SetSpaceX(Scale(6))
    grid:SetSpaceY(Scale(6))

    col.WonScroll = wonScroll
    col.WonContainer = wonContainer
    col.WonGrid = grid
    col.WonCount = 0
    col.WonSlotSize = Scale(58)
    col.WonItems = {}

    function col:RelayoutWon()
        if not IsValid(self.WonGrid) then return end

        local spacing = Scale(6)
        local avail = self.WonGrid:GetWide()
        if avail <= 1 then
            avail = ((IsValid(self.WonScroll) and self.WonScroll:GetWide()) or 0) - 15
        end
        if avail <= 1 and IsValid(self.WonContainer) then
            avail = self.WonContainer:GetWide() - Scale(12) - 15
        end
        if avail <= 1 then return end

        local cols = math.max(1, math.floor((avail + spacing) / (self.WonSlotSize + spacing)))
        local size = math.floor((avail - spacing * (cols - 1)) / cols)
        local tall = math.floor(size * 1.15)

        for _, slot in ipairs(self.WonGrid:GetChildren()) do
            slot:SetSize(size, tall)
        end

        local rows = math.ceil(math.max(self.WonCount, 1) / cols)
        self.WonGrid:SetTall(rows * (tall + spacing))
        self.WonGrid:InvalidateLayout(true)
    end

    function col:AddItem(globalKey, crystal)
        if not IsValid(self.WonGrid) then return end
        local cfg = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(globalKey)
        if not cfg then return end

        self.WonItems[#self.WonItems + 1] = globalKey
        self.WonCrystals = self.WonCrystals or {}
        self.WonCrystals[#self.WonItems] = (crystal and crystal ~= "") and crystal or false

        local slot = self.WonGrid:Add("bricks_server_unboxingmenu_itemslot_x")
        slot:SetSize(self.WonSlotSize, math.floor(self.WonSlotSize * 1.15))
        if crystal and crystal ~= "" then
            slot:SetInstanceDataOverride({ Crystal = crystal })
        end
        slot:FillPanel(globalKey, 1)
        slot.globalKey = globalKey

        local points = CaseBattles:GetPointsFromItem(globalKey)
        if IsValid(slot.Button) then
            slot.Button:SetCooltip(points .. " point" .. (points == 1 and "" or "s"), 0)
        end
        self.Points = self.Points + points
        self.WonCount = self.WonCount + 1
        if IsValid(self.PointsLabel) then
            self.PointsLabel:SetText(self.Points .. " pts")
        end

        self:RelayoutWon()
    end

    return col
end

function PANEL:BuildCaseProgressStrip()
    if IsValid(self.CaseProgressBar) then self.CaseProgressBar:Remove() end

    local stripTall = Scale(76)

    local strip = vgui.Create("DPanel", self)
    strip:Dock(TOP)
    strip:SetTall(stripTall)
    strip:DockMargin(0, 0, 0, Scale(10))
    strip:DockPadding(Scale(8), Scale(8), Scale(8), Scale(8))
    strip.Paint = function(_, w, h)
        XeninUI:DrawRoundedBox(6, 0, 0, w, h, XeninUI.Theme.Navbar)
    end
    self.CaseProgressBar = strip

    local scroller = TDLib("DHorizontalScroller", strip)
    scroller:Dock(FILL)
    scroller:SetOverlap(-6)

    self.CaseProgressEntries = {}

    for caseID, qty in pairs(self.Battle.Cases) do
        local cfg = BRICKS_SERVER.CONFIG.UNBOXING.Cases[caseID]
        if not cfg then continue end

        local entry = vgui.Create("DPanel", strip)
        entry:SetSize(Scale(190), Scale(60))
        scroller:AddPanel(entry)

        entry.opened = 0
        entry.total = qty
        entry.Paint = function(s, w, h)
            local rarityInfo = BRICKS_SERVER.Func.GetRarityInfo(cfg.Rarity or "")
            local rc = BRICKS_SERVER.Func.GetRarityColor(rarityInfo)

            draw.RoundedBox(4, 0, 0, w, h, rc)
            draw.RoundedBox(4, 1, 1, w - 2, h - 2, cardBack)

            local frac = s.total > 0 and (s.opened / s.total) or 0
            if frac > 0 then
                draw.RoundedBox(2, 6, h - 5, (w - 12) * frac, 2, XeninUI.Theme.Accent)
            end
            if s.opened >= s.total and s.total > 0 then
                surface.SetDrawColor(0, 0, 0, 160)
                surface.DrawRect(1, 1, w - 2, h - 2)
            end
        end

        local disp = vgui.Create("bricks_server_unboxing_itemdisplay_x", entry)
        disp:SetPos(Scale(4), Scale(4))
        disp:SetSize(Scale(54), Scale(52))
        disp:SetItemData("CASE", cfg)
        disp:SetIconSizeAdjust(0.75)

        local nameLabel = vgui.Create("DLabel", entry)
        nameLabel:SetSize(Scale(124), Scale(22))
        nameLabel:SetPos(Scale(62), Scale(8))
        nameLabel:SetFont("BRS_X_Unboxing_16")
        nameLabel:SetTextColor(color_white)
        nameLabel:SetText(cfg.Name or "?")

        local countLabel = vgui.Create("DLabel", entry)
        countLabel:SetSize(Scale(124), Scale(18))
        countLabel:SetPos(Scale(62), Scale(30))
        countLabel:SetFont("BRS_X_Unboxing_14")
        countLabel:SetTextColor(Color(190, 190, 190))
        countLabel:SetText("0 / " .. qty .. " opened")

        entry:SetCooltip(cfg.Name .. "  -  0 / " .. qty .. " opened", 0)

        self.CaseProgressEntries[caseID] = {
            entry = entry,
            countLabel = countLabel,
            total = qty,
            name = cfg.Name or "?",
        }
    end
end

function PANEL:UpdateCaseProgress(caseID)
    local e = self.CaseProgressEntries and self.CaseProgressEntries[caseID]
    if not e then return end
    local opened = self.Unboxed[caseID] or 0
    e.entry.opened = opened
    if IsValid(e.countLabel) then
        e.countLabel:SetText(opened .. " / " .. e.total .. " opened")
    end
    if IsValid(e.entry) then
        e.entry:SetCooltip(e.name .. "  -  " .. opened .. " / " .. e.total .. " opened", 0)
    end
end

function PANEL:PrepareForBattle()
    self.BattleMode = true
    self.TotalCaseCount = totalCaseCount(self.Battle.Cases)
    for cid in pairs(self.Battle.Cases) do self.Unboxed[cid] = 0 end

    self.PhaseStartCountdownUntil = CurTime() + (CaseBattles.CONFIG.StartDelay or 3)
    self.PhaseSpinUntil = nil
    self.PhaseNextRoundAt = nil

    self:BuildCaseProgressStrip()

    CaseBattles.BattlesPlayed = (CaseBattles.BattlesPlayed or 0) + 1

    if IsValid(BRICKS_SERVER_UNBOXINGMENU) and BRICKS_SERVER_UNBOXINGMENU.Sidebar then
        BRICKS_SERVER_UNBOXINGMENU:SetSidebarLock(true)
        BRICKS_SERVER_UNBOXINGMENU.Sidebar:SizeTo(0, BRICKS_SERVER_UNBOXINGMENU.Sidebar:GetTall(), 0.25, 0, 2)
    end

    self.PlayerColumns:SetVisible(false)
    self.PlayerColumns:Dock(NODOCK)
    self.PlayerColumns:SetSize(0, 0)

    if IsValid(self.BattleColumns) then self.BattleColumns:Remove() end

    self.BattleColumns = vgui.Create("DPanel", self)
    self.BattleColumns:Dock(FILL)
    self.BattleColumns.Paint = function() end
    self.BattleColumns.PerformLayout = function(s, w, h)
        local children = s:GetChildren()
        local n = #children
        if n == 0 then return end
        local pad = 10
        local each = (w - pad * (n - 1)) / n
        for i, c in ipairs(children) do
            c:SetSize(each, h)
            c:SetPos((i - 1) * (each + pad), 0)
        end
    end

    self.BattleColumnPanels = {}
    for i, sid64 in ipairs(self.Battle.Participants) do
        if type(sid64) ~= "string" then continue end
        local panel = self:BuildBattleColumn(sid64, i)
        self.BattleColumnPanels[sid64] = panel
    end

    hook.Add("CaseBattles:UnboxedCase", self, function(_, payload)
        self:Roll(payload)
    end)
end

function PANEL:Roll(payload)
    if not self.BattleColumnPanels then return end

    local caseID = payload.CaseID
    local targetSlot = payload.TargetSlot
    local results = payload.Results
    local localSid = LocalPlayer():SteamID64()

    self.PhaseStartCountdownUntil = nil
    self.PhaseSpinUntil = CurTime() + (CaseBattles.CONFIG.RoundUnboxTime or 8)
    self.PhaseNextRoundAt = nil

    local remaining = 0
    for _ in pairs(results) do remaining = remaining + 1 end

    for sid64, data in pairs(results) do
        local panel = self.BattleColumnPanels[sid64]
        if not (IsValid(panel) and IsValid(panel.Roulette)) then continue end

        panel.Roulette:SetCaseID(caseID)
        panel.Roulette:SetReel(data.Reel, targetSlot)
        panel.Roulette:FillPanel()

        panel.Roulette:Roll(data.Winning, function(itemKey)
            if itemKey and itemKey ~= "" then panel:AddItem(itemKey, data.Crystal) end

            remaining = remaining - 1
            if remaining > 0 then return end

            local crazy = self.Battle and self.Battle.Mode == "crazy"
            local best = crazy and math.huge or -1
            for _, p in pairs(self.BattleColumnPanels) do
                if crazy then
                    if p.Points < best then best = p.Points end
                elseif p.Points > best then
                    best = p.Points
                end
            end
            for _, p in pairs(self.BattleColumnPanels) do
                local isBest
                if crazy then isBest = p.Points <= best else isBest = p.Points >= best end
                p.NextColor = isBest and XeninUI.Theme.Green or XeninUI.Theme.Red
            end

            self.Unboxed[caseID] = (self.Unboxed[caseID] or 0) + 1
            self:UpdateCaseProgress(caseID)

            self.PhaseSpinUntil = nil
            local done = 0
            for _, v in pairs(self.Unboxed) do done = done + v end
            if done < (self.TotalCaseCount or 0) then
                self.PhaseNextRoundAt = CurTime() + (CaseBattles.CONFIG.RoundPauseTime or 3)
            end
        end, sid64 ~= localSid, data.Crystal)
    end
end

function PANEL:DisplayWinner(winner)
    if IsValid(BRICKS_SERVER_UNBOXINGMENU) and BRICKS_SERVER_UNBOXINGMENU.Sidebar then
        BRICKS_SERVER_UNBOXINGMENU.Sidebar:SizeTo(BRICKS_SERVER_UNBOXINGMENU.Sidebar.LastWide, BRICKS_SERVER_UNBOXINGMENU.Sidebar:GetTall(), 0.25, 0, 2, function()
            BRICKS_SERVER_UNBOXINGMENU:SetSidebarLock(false)
        end)
    end

    local winnings = {}
    local points = {}
    local crystals = {}
    if self.BattleColumnPanels then
        for sid64, panel in pairs(self.BattleColumnPanels) do
            points[sid64] = panel.Points or 0
            winnings[sid64] = panel.WonItems or {}
            crystals[sid64] = panel.WonCrystals or {}
        end
    end

    if IsValid(self.ResultModal) then self.ResultModal:Remove() end
    self.ResultModal = vgui.Create("bricks_server_unboxingmenu_battles_result_x", self)
    self.ResultModal:Dock(FILL)
    self.ResultModal:FillPanel(self.Battle, winner, winnings, points, function()
        self:QuitBattle()
    end, crystals)
end

function PANEL:Paint() end

vgui.Register("bricks_server_unboxingmenu_battles_lobby_x", PANEL, "DPanel")

