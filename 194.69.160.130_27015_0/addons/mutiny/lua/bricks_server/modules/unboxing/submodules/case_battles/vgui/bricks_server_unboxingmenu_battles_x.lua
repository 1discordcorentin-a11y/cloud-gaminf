-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/submodules/case_battles/vgui/bricks_server_unboxingmenu_battles_x.lua
local PlyMeta = FindMetaTable("Player")
local PlyNick = PlyMeta.Nick
local PlySteamID64 = PlyMeta.SteamID64
local LocalPlayer = LocalPlayer
local IsValid = IsValid
local pairs = pairs
local math_floor = math.floor
local math_Clamp = math.Clamp
local draw_RoundedBox = draw.RoundedBox
local draw_SimpleText = draw.SimpleText
local surface_SetDrawColor = surface.SetDrawColor
local surface_SetMaterial = surface.SetMaterial
local surface_DrawTexturedRect = surface.DrawTexturedRect

local PANEL = {}

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

function PANEL:BuildLobby()
    self:Clear()
    local lobby = TDLib( "bricks_server_unboxingmenu_battles_lobby_x", self )
    lobby:Stick(FILL)

    lobby:FillPanel()
end

function PANEL:BuildMenu()
    self:Clear()

    local text = "Create Battle"
    surface.SetFont( "BRS_X_Unboxing_16" )
    local tw, th = surface.GetTextSize( text )

    self.ButtonBar = TDLib( "XeninUI.Panel", self )
    self.ButtonBar:Dock( TOP )
    self.ButtonBar:SetTall(th * 4)
    self.ButtonBar:DockMargin( 0, 0, 0, Scale(10) )

    self.ButtonBar.Refresh = TDLib( "DButton", self.ButtonBar )
    self.ButtonBar.Refresh:Dock( LEFT )
    self.ButtonBar.Refresh:SetWide( Scale(40) )
    self.ButtonBar.Refresh:SetText( "" )
    self.ButtonBar.Refresh:DockMargin(0, 0, Scale(10), 0)
    self.ButtonBar.Refresh.Alpha = 0
    self.ButtonBar.Refresh.Color = XeninUI.Theme.Orange
    self.ButtonBar.Refresh.Icon = "wvq8qFg"
    XeninUI:DownloadIcon(self.ButtonBar.Refresh, self.ButtonBar.Refresh.Icon)
    self.ButtonBar.Refresh.Paint = function(s,w,h)
        XeninUI:DrawRoundedBox(4, 0, 0, w, h, XeninUI.Theme.Navbar)

        if (s.Alpha > 0) then
            XeninUI:DrawRoundedBox(4, 0, 0, w, h, ColorAlpha(s.Color, s.Alpha))
        end

        local size = w/2
        XeninUI:DrawIcon( w/2-(size)/2, h/2-(size)/2, size, size, s, color_white )
    end
    self.ButtonBar.Refresh.OnCursorEntered = function(pnl)
        pnl:Lerp("Alpha", 175)
    end
    self.ButtonBar.Refresh.OnCursorExited = function(pnl)
        pnl:Lerp("Alpha", 0)
    end
    self.ButtonBar.Refresh.DoClick = function()
        self:FetchAndFillBattles()
    end

    self.ButtonBar.Refresh:SetCooltip("Refresh", 0)

    self.ButtonBar.CreateBattle = TDLib( "DButton", self.ButtonBar )
    self.ButtonBar.CreateBattle:Dock( RIGHT )
    self.ButtonBar.CreateBattle:SetWide( tw + Scale(20) )
    self.ButtonBar.CreateBattle:SetText( "" )
    self.ButtonBar.CreateBattle:DockMargin( Scale(10), 0, 0, 0 )
    self.ButtonBar.CreateBattle.Alpha = 0
    self.ButtonBar.CreateBattle.Color = XeninUI.Theme.Green
    self.ButtonBar.CreateBattle.Paint = function(s,w,h)
        XeninUI:DrawRoundedBox(4, 0, 0, w, h, XeninUI.Theme.Navbar)

        if (s.Alpha > 0) then
            XeninUI:DrawRoundedBox(4, 0, 0, w, h, ColorAlpha(s.Color, s.Alpha))
        end

        draw.SimpleText("Create Battle", "BRS_X_Unboxing_16", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.ButtonBar.CreateBattle.OnCursorEntered = function(pnl)
        pnl:Lerp("Alpha", 175)
    end
    self.ButtonBar.CreateBattle.OnCursorExited = function(pnl)
        pnl:Lerp("Alpha", 0)
    end

    surface.SetFont( "BRS_X_Unboxing_14" )
    local w = surface.GetTextSize( "All battles" )

    self.ButtonBar.Filters = TDLib( "DPanel", self.ButtonBar )
    self.ButtonBar.Filters:Stick( RIGHT )
    self.ButtonBar.Filters:SetWide( w * 2 )
    self.ButtonBar.Filters:DockMargin( Scale(10), 0, 0, 0 )
    self.ButtonBar.Filters.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox( 4, 0, 0, w, h, XeninUI.Theme.Navbar, false, false, true, false )
    end

    self:CreateFilters( self.ButtonBar.Filters )

    self.ButtonBar.CreateBattle.DoClick = function()
        self.popoutPanel = vgui.Create("bricks_server_unboxingmenu_battles_createpopup_x", self:GetParent())
        self.popoutPanel:SetPos(0, 0)
        self.popoutPanel:SetSize(self:GetParent():GetWide(), self:GetParent():GetTall())
        self.popoutPanel:CreatePopout()
    end

    self.ButtonBar.PlayerContainer = TDLib( "DPanel", self.ButtonBar )
    self.ButtonBar.PlayerContainer:Dock( FILL )
    self.ButtonBar.PlayerContainer:DockPadding( 2, 2, 2, 2 )
    self.ButtonBar.PlayerContainer:SetWide( Scale(350) )
    self.ButtonBar.PlayerContainer.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox( 4, 0, 0, w, h, XeninUI.Theme.Navbar, false, false, true, false )
    end

    self.ButtonBar.PlayerContainer.PerformLayout = function(s,w,h)
        local size = h-8
        self.ButtonBar.WinsTriangle:SetSize(size, size)
        self.ButtonBar.WinsTriangle:SetPos(w-size-Scale(4), h/2-size/2)
    end

    self.ButtonBar.Player = vgui.Create( "XeninUI.Sidebar.Player", self.ButtonBar.PlayerContainer )
    self.ButtonBar.Player:Dock( FILL )
    self.ButtonBar.Player:SetColors( { startColor = XeninUI.Theme.Navbar, endColor = XeninUI.Theme.Navbar }, { startColor = XeninUI.Theme.Navbar, endColor = XeninUI.Theme.Navbar } )

    self.ButtonBar.WinsTriangle = TDLib( "DPanel", self.ButtonBar.PlayerContainer )
    local wins = CaseBattles.BattlesWon or 0
    local winsCol = CaseBattles.CONFIG.WincountColors[0]
    for i = #CaseBattles.CONFIG.WincountColors, 1, -1 do
        if wins >= CaseBattles.CONFIG.WincountColors[i].w then
            winsCol = CaseBattles.CONFIG.WincountColors[i].c
            break
        end
    end
    self.ButtonBar.WinsTriangle.Paint = function(s,w,h)
        draw.NoTexture()

        local triangleBack, triangle = {
            {  x = w/2, y = 0, u = 0, v = 0 },
            {  x = w, y = h, u = 0, v = 0 },
            {  x = 0, y = h, u = 0, v = 0 }
        }, {
            {  x = w/2, y = 8, u = 0, v = 0 },
            {  x = w-6, y = h-4, u = 0, v = 0 },
            {  x = 6, y = h-4, u = 0, v = 0 }
        }

        surface.SetDrawColor(ColorAlpha(winsCol, 50))
        surface.DrawPoly(triangleBack)

        surface.SetDrawColor(winsCol)
        surface.DrawPoly(triangle)

        draw.SimpleText(wins, "BRS_X_Unboxing_18B", w/2, h/6*4, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.ButtonBar.WinsTriangle:SetCooltip("Win battles to evolve your badge and show off against others", 0)

    local divider = TDLib( "DPanel", self )
    divider:Dock( TOP )
    divider:SetTall( Scale(2) )
    divider:DockMargin( 0, 0, 0, Scale(10) )
    divider.Paint = function(pnl, w, h)
        surface.SetDrawColor( XeninUI.Theme.Navbar )
        surface.DrawRect( 0, 0, w, h )
    end

    local tip = TDLib( "DLabel", self )
    tip:Dock( TOP )
    tip:SetTall( Scale(20) )
    tip:DockMargin( 0, 0, 0, Scale(10) )
    tip:SetText( "You can hover over a case's icon to read its name, or a player's avatar to read their nickname." )
    tip:SetFont( "BRS_X_Unboxing_16" )
    tip:SetTextColor( Color(175, 175, 175) )
    tip:SetContentAlignment( 5 )

    self.Battles = TDLib( "XeninUI.ScrollPanel", self )
    self.Battles:Stick( FILL )

    hook.Add("CaseBattles:JoinedBattle", self, function()
        self:BuildLobby()
    end)

    hook.Add("CaseBattles:RefreshBattles", self, function(pnl)

        self:FillBattles()
    end)

    self:FetchAndFillBattles()
end

function PANEL:Init()
    self:DockMargin(Scale(20), Scale(20), Scale(20), Scale(20))
end

function PANEL:BuildInitial()
    if (self.BuiltInitial) then return end
    self.BuiltInitial = true

    if (CaseBattles.CurrentBattle) then
        self:BuildLobby()

        return
    end

    self:BuildMenu()
end

function PANEL:OnSwitchedTo()
    self:BuildInitial()
end

function PANEL:CreateFilters( parent )
    self.Filters = {
        ["all"]          = { display = "All battles" },
        ["players_2"]    = { display = "2 players", players = 2 },
        ["players_3"]    = { display = "3 players", players = 3 },
        ["players_4"]    = { display = "4 players", players = 4 },
        ["players_5"]    = { display = "5 players", players = 5 },
        ["players_6"]    = { display = "6 players", players = 6 },
        ["crazy_only"]   = { display = "Crazy mode" },
        ["private_only"] = { display = "Private only" },
    }

    self.FilterOrder = { "all", "players_2", "players_3", "players_4", "players_5", "players_6", "crazy_only", "private_only" }

    self.onlyDisplay = "all"

    self.filter = TDLib( "DButton", parent )
    self.filter:Stick(FILL)
    self.filter:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))

    self.filter:SetText( "" )
    self.filter.Alpha = 0
    self.filter.SortButton = Color(195, 195, 195)
    self.filter.Paint = function( s, w, h )
        draw.RoundedBox(6, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Accent, s.Alpha))

        draw.SimpleText( self.Filters[self.onlyDisplay].display, "BRS_X_Unboxing_16", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.filter.OnCursorEntered = function(s)
        s:Lerp("Alpha", 255)
        s:LerpColor("SortButton", Color(255, 255, 255))
    end
    self.filter.OnCursorExited = function(s)
        s:Lerp("Alpha", 0)
        s:LerpColor("SortButton", Color(195, 195, 195))
    end

    self.filter.DoClick = function(s)
        local dropdown = XeninUI:DropdownPopup(parent:LocalToScreen(s:GetX() - 6), parent:GetTall() + s:GetTall() * 2)
        for _, k in ipairs(self.FilterOrder) do
            local v = self.Filters[k]
            dropdown:AddChoice(v.display, function()
                self.onlyDisplay = k
                self:FillBattles()
            end, color_white, XeninUI.Theme.Accent)
        end
    end
end

local grey = Color(150, 150, 150)

function PANEL:FillBattles( battles )
    local rows = {
        {
            font = "BRS_X_Unboxing_20",
            text = PlyNick(LocalPlayer()),
            color = color_white
        }
    }

    if ((CaseBattles.BattlesPlayed or 0) > 0) then
        table.insert(rows, {
            font = "BRS_X_Unboxing_16",
            text = CaseBattles.BattlesPlayed .. " battles played",
            color = Color(150, 150, 150)
        })
    end

    if ((CaseBattles.BattlesWon or 0) > 0) then
        table.insert(rows, {
            font = "BRS_X_Unboxing_16",
            text = CaseBattles.BattlesWon .. " battles won",
            color = Color(150, 150, 150)
        })
    end

    self.ButtonBar.Player:SetRows(rows)

    self.Battles:Clear()
    for _, battle in pairs( battles or CaseBattles.Battles ) do
        if (type(battle) == "table") then
            self:FillBattle(battle)
        end
    end
end

function PANEL:FetchAndFillBattles()
    local rows = {
        {
            font = "BRS_X_Unboxing_20",
            text = PlyNick(LocalPlayer()),
            color = color_white
        }
    }

    if ((CaseBattles.BattlesPlayed or 0) > 0) then
        table.insert(rows, {
            font = "BRS_X_Unboxing_16",
            text = CaseBattles.BattlesPlayed .. " battles played",
            color = Color(150, 150, 150)
        })
    end

    if ((CaseBattles.BattlesWon or 0) > 0) then
        table.insert(rows, {
            font = "BRS_X_Unboxing_16",
            text = CaseBattles.BattlesWon .. " battles won",
            color = Color(150, 150, 150)
        })
    end
    self.ButtonBar.Player:SetRows(rows)

    if ((self.LastFetch or 0) + 1 > os.time()) then return end
    CaseBattles:RequestBattles(function()
        if not IsValid(self) or not self.FillBattles then return end

        local sorted = {}

        for k, v in pairs( CaseBattles.Battles ) do

            if (type(v) == "table") then
                if (v.Invited) then
                    table.insert( sorted, 1, v )
                else
                    table.insert( sorted, v )
                end
            end
        end

        self:FillBattles( sorted )

        self.LastFetch = os.time()
    end)
end

function PANEL:FillBattle( battleData )
    local battle = battleData

    local filter = self.onlyDisplay

    if filter ~= "all" then
        local f = self.Filters[filter]
        if f and f.players and battle.MaxParticipants ~= f.players then
            return
        elseif filter == "crazy_only" and battle.Mode ~= "crazy" then
            return
        elseif filter == "private_only" and battle.Privacy ~= "private" then
            return
        end
    end

    local isPrivate = battle.Privacy == "private"
    local isInvited = battle.Invited
    local isCrazy = battle.Mode == "crazy"
    local hasHeader = isInvited or isPrivate or isCrazy
    local headerText = isPrivate and "PRIVATE - INVITED YOU" or isInvited and "INVITED YOU" or isCrazy and "CRAZY · FEWEST POINTS WINS" or nil
    local backCol = isPrivate and XeninUI.Theme.Orange or isInvited and XeninUI.Theme.Green or isCrazy and XeninUI.Theme.Purple or XeninUI.Theme.Accent

    local back = TDLib( "DPanel", self.Battles )
    back:Stick( TOP )
    back:SetTall( Scale(80) + (hasHeader and Scale(20) or 0) )
    back:DockMargin( 0, 0, Scale(10), Scale(10) )
    back:DockPadding( 4, 4, 4, 4 )
    back.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox( 4, 0, 0, w, h, backCol, false, false, true, false )
        XeninUI:DrawRoundedBox( 4, 2, 2, w-4, h-4, XeninUI.Theme.Navbar, false, false, true, false )
    end

    local battlePanel = TDLib( "DPanel", back )
    battlePanel:Stick( FILL )
    battlePanel:ClearPaint()

    if (hasHeader) then
        battlePanel.Header = TDLib( "DPanel", battlePanel )
        battlePanel.Header.Paint = function(pnl, w, h)
            draw.RoundedBoxEx(4, 0, 0, w, h, backCol, true, true, false, false)
            draw.SimpleText( headerText, "BRS_X_Unboxing_16", w/2, Scale(10), color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    if (isInvited) then
        battlePanel.Reject = TDLib("DButton", battlePanel)
        battlePanel.Reject:SetText( "" )
        battlePanel.Reject.Alpha = 0
        battlePanel.Reject.Color = XeninUI.Theme.Red
        battlePanel.Reject.Paint = function(s,w,h)
            if (s.Alpha > 0) then
                XeninUI:DrawRoundedBox(4, 0, 0, w, h, ColorAlpha(s.Color, s.Alpha))
            end

            surface.SetFont("BRS_X_Unboxing_16")
            local textW = surface.GetTextSize("Reject")

            local size = h/2
            surface.SetDrawColor(color_white)
            surface.SetMaterial(XeninUI.Materials.CloseButton)
            surface.DrawTexturedRect(w/2-textW/2-size, h/2-size/2, size, size)

            draw.SimpleText("Decline", "BRS_X_Unboxing_16", w/2+size, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        battlePanel.Reject.OnCursorEntered = function(pnl)
            pnl:Lerp("Alpha", 175)
        end
        battlePanel.Reject.OnCursorExited = function(pnl)
            pnl:Lerp("Alpha", 0)
        end

        battlePanel.Reject.DoClick = function()
            net.Start("CaseBattles:RejectInvitation")
                net.WriteUInt( battle.ID, 16 )
            net.SendToServer()
        end
    end

    local isFull = #battle.Participants >= battle.MaxParticipants
    local col = isFull and grey or color_white

    battlePanel.joinButton = TDLib( "DButton", battlePanel )
    battlePanel.joinButton:SetText( "" )
    battlePanel.joinButton.Alpha = 0
    battlePanel.joinButton.Color = backCol
    battlePanel.joinButton.Icon = "v535swc"
    battlePanel.joinButton:SetCursor(isFull and "no" or "hand")
    XeninUI:DownloadIcon(battlePanel.joinButton, battlePanel.joinButton.Icon)
    battlePanel.joinButton.Paint = function(s,w,h)
        XeninUI:DrawRoundedBox(4, 0, 0, w, h, XeninUI.Theme.Navbar)

        if (s.Alpha > 0) then
            XeninUI:DrawRoundedBox(4, 0, 0, w, h, ColorAlpha(s.Color, s.Alpha))
        end

        local size = math.Clamp(h-Scale(64), Scale(24), Scale(48))
        XeninUI:DrawIcon( w/2-(size)/2, h/2-((size)/2)*2, size, size, s, col )

        draw.SimpleText(isFull and "Full" or isInvited and "Accept" or "Join", "BRS_X_Unboxing_16", w/2, h/2+size/2, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    if not isFull then
        battlePanel.joinButton.OnCursorEntered = function(pnl)
            pnl:Lerp("Alpha", 175)
        end
        battlePanel.joinButton.OnCursorExited = function(pnl)
            pnl:Lerp("Alpha", 0)
        end

        battlePanel.joinButton.DoClick = function()
            local parent = self
            parent.popoutPanel = vgui.Create( "bricks_server_unboxingmenu_battles_costpopup_x", parent:GetParent() )
            parent.popoutPanel:SetPos( 0, 0 )
            parent.popoutPanel:SetSize( parent:GetParent():GetWide(), self:GetParent():GetTall() )
            parent.popoutPanel:CreatePopout(battleData.ID)
            parent.popoutPanel:FillPanel(battleData.Cases)
        end
    end

    battlePanel.avatarContainer = TDLib( "DPanel", battlePanel )
    battlePanel.avatarContainer:DockPadding( 4, 4, 4, 4 )
    battlePanel.avatarContainer.Paint = function(s,w,h)
        TDLibUtil.DrawCircle( w/2, h/2, w/2, XeninUI.Theme.Background )
    end

    local avatar = TDLib("DPanel", battlePanel.avatarContainer)
    avatar:CircleAvatar()
    avatar:SetSteamID( battle.Owner, 128 )
    avatar:Dock( FILL )

    local owner = player.GetBySteamID64( battle.Owner )
    local ownerName = owner and owner:Nick() or "Disconnected"

    local avatarClickable = TDLib( "DButton", avatar )
    avatarClickable:Dock( FILL )
    avatarClickable:SetText("")
    avatarClickable:ClearPaint()
    avatarClickable:SetOpenURL( "https://steamcommunity.com/profiles/" .. battle.Owner )
    avatarClickable:SetCooltip( ownerName, 0 )

    local avatarTall = (battlePanel:GetTall() - 16) / 2
    local avatarRowWidth = avatarTall * 3 + Scale(4) * 3

    battlePanel.participantsContainer = TDLib( "DPanel", battlePanel )
    battlePanel.participantsContainer:ClearPaint()

    for i = 1, battle.MaxParticipants do
        local participant = battle.Participants[i]
        if participant == battle.Owner then continue end

        local slotContainer = TDLib( "DPanel", battlePanel.participantsContainer )
        slotContainer:Dock( LEFT )
        slotContainer:SetWide( avatarTall )
        slotContainer:DockMargin( Scale(2), Scale(4), Scale(2), Scale(4) )
        slotContainer.color = XeninUI.Theme.Background
        slotContainer.Paint = function(pnl, w, h)
            TDLibUtil.DrawCircle( w/2, h/2, w/2, pnl.color )
        end

        local slot = TDLib("DPanel", slotContainer)
        slot:DockMargin( Scale(2), Scale(2), Scale(2), Scale(2) )
        slot:Dock(FILL)
        slot:ClearPaint()

        if participant then
            local participantPly = player.GetBySteamID64(participant)

            slotContainer.color = XeninUI.Theme.Green
            slot:CircleAvatar()
            slot:SetSteamID( participant, 64 )
            local nick = IsValid(participantPly) and participantPly:Nick() or "Disconnected"

            slot.Avatar:SetCooltip(nick, 0)

            local avatarClickable = TDLib( "DButton", slot )
            avatarClickable:Dock( FILL )
            avatarClickable:SetText("")
            avatarClickable:ClearPaint()
            avatarClickable:SetOpenURL( "https://steamcommunity.com/profiles/" .. participant )
            avatarClickable:SetCooltip( nick, 0 )
        end
    end

    battlePanel.divider = TDLib( "DPanel", battlePanel )
    battlePanel.divider:SetWide( Scale(4) )
    battlePanel.divider:ClearPaint()

    battlePanel.casesPanel = TDLib( "XeninUI.ScrollPanel", battlePanel )
    battlePanel.casesPanel:ClearPaint()

    battlePanel.PerformLayout = function(s,w,h)
        local rest = 0

        if (s.Header) then
            s.Header:SetSize(w, Scale(20))
            s.Header:SetPos(0, 0)
        end

        if (not s.Reject) then
            local jbH = h - (hasHeader and Scale(20) or 0)
            local jbW = jbH / 2 + Scale(10)
            s.joinButton:SetSize(jbW, jbH)
            s.joinButton:SetPos(w-jbW, hasHeader and Scale(22) or 0)
            rest = rest + jbW
        else

            s.joinButton:SetSize(Scale(100), h - (hasHeader and Scale(22) or 0) - Scale(20))
            s.joinButton:SetPos(w-Scale(100), hasHeader and Scale(22) or 0)

            s.Reject:SetSize(Scale(100), Scale(20))
            s.Reject:SetPos(w-Scale(100), h-Scale(20))

            rest = rest + Scale(100)
        end

        local size = h - (hasHeader and Scale(20) or 0) - Scale(16)
        s.avatarContainer:SetSize(size, size)
        s.avatarContainer:SetPos(Scale(8), h/2 - size/2 + ((hasHeader and Scale(20) or 0)/2))
        rest = rest + size + Scale(16)

        s.participantsContainer:SetSize(avatarRowWidth, size)
        s.participantsContainer:SetPos(size + Scale(16), h/2 - size/2 + ((hasHeader and Scale(20) or 0)/2))
        rest = rest + avatarRowWidth + Scale(16)

        s.divider:SetSize(Scale(4), h - (hasHeader and Scale(20) or 0))
        s.divider:SetPos(size + Scale(16) + avatarRowWidth + Scale(8), hasHeader and Scale(20) or 0)
        rest = rest + Scale(4)

        s.casesPanel:SetPos(size + Scale(16) + avatarRowWidth + Scale(8) + Scale(4), hasHeader and Scale(20) or 0)
        s.casesPanel:SetSize(w-rest, h - (hasHeader and Scale(20) or 0))

        s.joinButton:MoveToFront()
    end

    local grid = TDLib( "DIconLayout", battlePanel.casesPanel )
    grid:DockMargin( Scale(8), Scale(8), Scale(8), Scale(8) )
    grid:Dock( TOP )
    grid:SetSpaceY( Scale(4) )
    grid:SetSpaceX( Scale(4) )

    self:FillCaseGrid( grid, battle.Cases, battlePanel:GetTall() * 0.75 )
end

local cardBack = Color( 49, 49, 49, 255 )
function PANEL:FillCaseGrid(grid, caseTable, iconSize)
    grid:SetTall( iconSize * math.ceil( #caseTable / 4 ) )

    for caseKey, quantity in pairs(caseTable) do
        local configCaseTable = BRICKS_SERVER.CONFIG.UNBOXING.Cases[caseKey]

        if (not configCaseTable) then continue end

        local rarity = configCaseTable.Rarity

        local caseBack = TDLib( "DPanel", grid )
        caseBack:SetSize( iconSize, iconSize )
        caseBack:ClearPaint()

        local rarityBack = TDLib( "bricks_server_raritybox", caseBack )
        rarityBack:Dock( FILL )
        rarityBack:DockMargin( Scale(1), Scale(1), Scale(1), Scale(1) )
        rarityBack:SetRarityName( rarity or "" )
        rarityBack:SetCornerRadius( 4 )

        local case = TDLib( "DPanel", rarityBack )
        case:Dock( FILL )
        case:DockMargin( Scale(2), Scale(2), Scale(2), Scale(2) )
        case.Paint = function(pnl, w, h)
            XeninUI:DrawRoundedBox( 4, 0, 0, w, h, cardBack, false, false, true, false )

            if quantity > 1 then
                draw.SimpleText( "x" .. quantity, "BRS_X_Unboxing_12", w - 4, h - 4, color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
            end
        end

        local caseDisplay = TDLib( "bricks_server_unboxing_itemdisplay_x", case )
        caseDisplay:SetPos( 0, 0 )
        caseDisplay:SetSize( iconSize-Scale(8), iconSize-Scale(8) )
        caseDisplay:SetItemData( "CASE", configCaseTable )
        caseDisplay:SetIconSizeAdjust( 0.75 )

        local cooltip = configCaseTable.Name
        if quantity > 1 then
            cooltip = quantity .. "x " .. cooltip
        end

        local caseID = tonumber(string.sub(caseKey, 6))

        local caseClickable = TDLib( "DButton", case )
        caseClickable:Dock( FILL )
        caseClickable:SetText( "" )
        caseClickable.Paint = function() end
        caseClickable.DoClick = function()
            local parent = self
            parent.popoutPanel = vgui.Create( "bricks_server_unboxingmenu_caseview_popup_x", parent:GetParent() )
            parent.popoutPanel:SetPos( 0, 0 )
            parent.popoutPanel:SetSize( parent:GetParent():GetWide(), parent:GetTall() )
            parent.popoutPanel:CreatePopout()
            parent.popoutPanel:FillPanel( caseID, false, true, true )
        end

        caseClickable:SetCooltip( cooltip, 0 )
    end
end

function PANEL:Paint( w, h )

end

vgui.Register( "bricks_server_unboxingmenu_battles_x", PANEL, "DPanel" )
