-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/vgui/bricks_server_unboxingmenu_home_x.lua
local LocalPlayer = LocalPlayer

local PANEL = {}
local tokens = 0
local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

function PANEL:Init()
    self:DockMargin( Scale(25), Scale(25), Scale(25), Scale(25) )

    hook.Add( "BRS.Hooks.ConfigReceived", self, function()
        self:FillPanel()
    end )
    tokens = LocalPlayer():getDarkRPVar("credits")
end

local color_title = Color(212, 212, 212)
local emptyTextCol = Color(255, 255, 255, 75)
local mat_scrap = Material("xenin/gear.png", "noclamp smooth")

function PANEL:FillPanel()

    self.panelTall = self:GetTall()

    self:Clear()

    self.PlayerData = self:Add("XeninUI.Sidebar.Player")
    local playerRows = self.PlayerData.Text.Rows
    if playerRows[1] then playerRows[1].font = BRICKS_SERVER.UNBOXING.Func.Font(20) end
    if playerRows[2] then playerRows[2].font = BRICKS_SERVER.UNBOXING.Func.Font(16) end

    local stats = self.PlayerData:Add("XeninUI.Panel")
    local statsTbl = {
        {
            Title = "Unboxed",
            Icon = "jKDjCLi",
            Value = function()
                return LocalPlayer():GetUnboxingStat("cases")
            end
        },
        {
            Title = "Purchases",
            Icon = "TiViZJY",
            Value = function()
                return LocalPlayer():GetUnboxingStat("items")
            end
        },
        {
            Title = "Trades",
            Icon = "jKDjCLi",
            Value = function()
                return LocalPlayer():GetUnboxingStat("trades")
            end
        },
        {
            Title = "Scrap",
            LocalIcon = mat_scrap,
            Value = function()
                return BRS_PLAYER_SCRAP
            end
        }
    }

    for k, v in ipairs( statsTbl ) do
        local statPanel = stats:Add("XeninUI.Panel")
        if v.LocalIcon then
            statPanel.LocalIconMat = v.LocalIcon
        else
            statPanel.Icon = v.Icon
            XeninUI:DownloadIcon(statPanel, statPanel.Icon)
        end
        statPanel.Paint = function(s, w, h)
            local iconSize = Scale(16)
            local y = Scale(16)

            if s.LocalIconMat then
                surface.SetDrawColor(255, 255, 255, 255)
                surface.SetMaterial(s.LocalIconMat)
                surface.DrawTexturedRect(Scale(5), y - iconSize / 2, iconSize, iconSize)
            else
                XeninUI:DrawIcon(Scale(5), y - iconSize / 2, iconSize, iconSize, s)
            end
            local x = Scale(5) + iconSize + Scale(4)
            if v.Title == "Tokens" then
            draw.SimpleText(v.Value(), "BRS_X_Unboxing_14", x, y, Color(255,215,0), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(v.Title, "BRS_X_Unboxing_14", x, y + Scale(8), Color(255,215,0,125))
            else
            draw.SimpleText(v.Value(), "BRS_X_Unboxing_14", x, y, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(v.Title, "BRS_X_Unboxing_14", x, y + Scale(8), BRICKS_SERVER.Func.GetTheme(6, 125))
            end
        end
    end

    stats.PerformLayout = function(s, w, h)
        local gap = Scale(5)
        local count = #statsTbl
        local tileW = (w - gap * (count - 1)) / count
        local x = 0
        for k, v in ipairs(s:GetChildren()) do
            if (not IsValid(v)) then continue end

            v:SetPos(x, 0)
            v:SetWide(tileW)
            v:SetTall(h)
            x = x + tileW + gap
        end
    end

    self.PlayerData.PerformLayout = function(s,w,h)
        baseclass.Get("XeninUI.Sidebar.Player").PerformLayout(s,w,h)

        local tw = 0
        for k,v in pairs(s.Text.Rows) do
            surface.SetFont(v.font)
            local w = surface.GetTextSize(v.text)
            tw = math.max(tw, w)
        end

        local x = math.min(s.Text:GetX() + tw + 10, w / 2)
        stats:SetPos( x, 0 )
        stats:SetSize( w - x, h )
    end

    self.Activity = self:Add("XeninUI.Panel")
    self.Activity.PerformLayout = function(s,w,h)
        s.Title:SetPos(0, 0)
        s.Title:SetSize(w, Scale(30))
        s.Title:SetContentAlignment(5)

        s.Scroll:SetPos(0, Scale(40))
        s.Scroll:SetSize(w, h-Scale(40))
    end
    self.Activity.Paint = function(s,w,h)
        local y = Scale(32)
        surface.SetDrawColor( BRICKS_SERVER.Func.GetTheme(3) )
        surface.DrawRect( 8, y, w-16, 2 )
    end

    self.Activity.Title = self.Activity:Add("DLabel")
    self.Activity.Title:SetText("Activity")
    self.Activity.Title:SetFont("BRS_X_Unboxing_17")
    self.Activity.Title:SetTextColor(color_title)
    self.Activity.Title:SizeToContents()

    self.Activity.Scroll = self.Activity:Add("XeninUI.ScrollPanel")
    self.Activity.Scroll.Items = {}
    self.Activity.Scroll.PerformLayout = function(s,w,h)
        baseclass.Get("XeninUI.ScrollPanel").PerformLayout(s,w,h)

        local children = s.Items

        local y = 0
        for k,v in ipairs(children) do
            if (not IsValid(v)) then continue end
            v:SetPos(0, y)
            v:SetSize(w, Scale(35))

            y = y + v:GetTall()
        end
    end

    local activitySlots = 0
    local function addActivityEntry(plyName, rarityName, itemName)
        if (not plyName) then
            local textY = draw.GetFontHeight("BRS_X_Unboxing_13")
            local activityEntry = self.Activity.Scroll:Add("XeninUI.Panel")
            activityEntry.Paint = function(self2, w, h)
                draw.RoundedBox(2, 4, 4, w - 4, h - 4, BRICKS_SERVER.Func.GetTheme(3))
                draw.RoundedBox(2, 4, 4, 5, h - 4, color_white)

                surface.SetFont("BRS_X_Unboxing_13")
                surface.SetTextPos(Scale(20), (h / 2) - (textY / 2))
                surface.SetTextColor(color_white)
                surface.DrawText("No recent activity.")
            end

            table.insert(self.Activity.Scroll.Items, activityEntry)

            return
        end

        activitySlots = activitySlots + 1

        surface.SetFont("BRS_X_Unboxing_13")
        local _, textY = surface.GetTextSize(BRICKS_SERVER.Func.L("unboxingPlyUnboxedA", plyName, itemName))

        local rarityInfo = BRICKS_SERVER.Func.GetRarityInfo(rarityName)

        local activityEntry = self.Activity.Scroll:Add("XeninUI.Panel")
        activityEntry.Paint = function( self2, w, h )
            draw.RoundedBox(2, 4, 4, w - 4, h - 4, BRICKS_SERVER.Func.GetTheme(3))
            draw.RoundedBox(2, 4, 4, 5, h - 4, BRICKS_SERVER.Func.GetRarityColor( rarityInfo ))

            surface.SetFont("BRS_X_Unboxing_13")
            surface.SetTextPos(Scale(20), (h / 2) - (textY / 2))
            surface.SetTextColor(color_white)
            surface.DrawText(BRICKS_SERVER.Func.L("unboxingPlyUnboxedA1", plyName))
            surface.SetTextColor(BRICKS_SERVER.Func.GetRarityColor( rarityInfo ))
            surface.DrawText("'" .. itemName .. "'")
        end

        table.insert(self.Activity.Scroll.Items, activityEntry)

        return activityEntry
    end

    local function refreshActivity()
        self.Activity.Scroll:Clear()
        activitySlots = 0
        local activity = BRS_UNBOXING_ACTIVITY or {}

        if (#activity == 0) then
            addActivityEntry()

            return
        end

        for k, v in ipairs( BRS_UNBOXING_ACTIVITY or {} ) do
            addActivityEntry( v[1], v[2], v[3], v[4] )
        end
    end

    refreshActivity()

    hook.Add( "BRS.Hooks.InsertUnboxingAlert", self, function( self, activityKey )
        local activityTable = (BRS_UNBOXING_ACTIVITY or {})[activityKey]

        if (not activityTable) then return end

        addActivityEntry( activityTable[1], activityTable[2], activityTable[3] )
        refreshActivity()
    end )

    self.BottomPanel = self:Add("XeninUI.Panel")
    self.BottomPanel.PerformLayout = function(s,w,h)
        s.TopOpeners:SetPos(w * 0.5, 0)
        s.TopOpeners:SetSize(w * 0.5, h)

        s.Featured:SetPos(0, 0)
        s.Featured:SetSize(w * 0.5, h)
    end

    self.BottomPanel.Featured = self.BottomPanel:Add("XeninUI.Panel")
    self.BottomPanel.Featured.Paint = function(s,w,h)
        local y = Scale(32)
        surface.SetDrawColor( BRICKS_SERVER.Func.GetTheme(3) )
        surface.DrawRect( 8, y, w-16, 2 )
    end

    self.BottomPanel.Featured.PerformLayout = function(s,w,h)
        s.Title:SetPos(0, 0)
        s.Title:SetSize(w, Scale(30))
        s.Title:SetContentAlignment(5)

        s.Scroll:SetPos(0, Scale(40))
        s.Scroll:SetSize(w, h-Scale(40))
    end

    self.BottomPanel.Featured.Title = self.BottomPanel.Featured:Add("DLabel")
    self.BottomPanel.Featured.Title:SetText("Featured")
    self.BottomPanel.Featured.Title:SetFont("BRS_X_Unboxing_17")
    self.BottomPanel.Featured.Title:SetTextColor(color_title)
    self.BottomPanel.Featured.Title:SizeToContents()

    self.BottomPanel.Featured.Scroll = TDLib("XeninUI.ScrollPanel", self.BottomPanel.Featured)
    self.BottomPanel.Featured.Scroll.Items = {}

    self.BottomPanel.Featured.Scroll.PerformLayout = function(s,w,h)
        local children = s.Items
        local gap = Scale(10)
        local cols = math.Clamp(math.floor((w + gap) / (Scale(180) + gap)), 2, math.max(2, #children))
        local slot = (w - gap * (cols - 1)) / cols

        for k,v in ipairs(children) do
            if (not IsValid(v)) then continue end

            local col = (k - 1) % cols
            local row = math.floor((k - 1) / cols)

            v:SetSize(slot, slot * 1.45)
            v:SetPos(col * (slot + gap), row * (slot * 1.45 + gap))
        end
    end

    local featured = BRICKS_SERVER.CONFIG.UNBOXING.Store.Featured
    local storeItemTable = BRICKS_SERVER.CONFIG.UNBOXING.Store.Items

    for i = 1, #featured do
        local itemTable = storeItemTable[featured[i]]

        if (not itemTable) then continue end

        local storeKey = featured[i]
        local slotBack = self.BottomPanel.Featured.Scroll:Add("bricks_server_unboxingmenu_itemslot_x")
        slotBack.themeNum = 1
        slotBack:FillPanel(itemTable.GlobalKey, 1, function()
            local sidebar = BRICKS_SERVER_UNBOXINGMENU.Sidebar
            sidebar:SetActiveByName("Store")

            for k, btn in ipairs(sidebar.Sidebar) do
                local page = sidebar.Panels[k]
                if btn.Name == "Store" and IsValid(page) and page.OpenStoreItem then
                    page:OpenStoreItem(storeKey)
                    break
                end
            end
        end)
        slotBack:AddTopInfo(BRICKS_SERVER.UNBOXING.Func.FormatCurrency(itemTable.Price or 0, itemTable.Currency))

        if (itemTable.Group) then
            local groupTable = {}
            for key, val in pairs(BRICKS_SERVER.CONFIG.GENERAL.Groups) do
                if (val[1] == itemTable.Group) then
                    groupTable = val
                    break
                end
            end

            slotBack:AddTopInfo(itemTable.Group, groupTable[3], BRICKS_SERVER.Func.GetTheme(1))
        end

        slotBack:InvalidateLayout(true)

        table.insert(self.BottomPanel.Featured.Scroll.Items, slotBack)
    end

    self.BottomPanel.TopOpeners = self.BottomPanel:Add("XeninUI.Panel")
    self.BottomPanel.TopOpeners.Paint = function(s,w,h)
        local y = Scale(32)
        surface.SetDrawColor( BRICKS_SERVER.Func.GetTheme(3) )
        surface.DrawRect( 8, y, w-16, 2 )

        if (#s.Scroll.Items == 0) then
            draw.SimpleText(BRICKS_SERVER.TEMP.UnboxingLeaderboard and "No case openers yet" or "Loading...", "BRS_X_Unboxing_14", w / 2, Scale(80), emptyTextCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    self.BottomPanel.TopOpeners.PerformLayout = function(s,w,h)
        s.Title:SetPos(0, 0)
        s.Title:SetSize(w, Scale(30))
        s.Title:SetContentAlignment(5)

        s.Scroll:SetPos(0, Scale(40))
        s.Scroll:SetSize(w, h-Scale(40))
    end

    self.BottomPanel.TopOpeners.Title = self.BottomPanel.TopOpeners:Add("DLabel")
    self.BottomPanel.TopOpeners.Title:SetText("Top Case Openers")
    self.BottomPanel.TopOpeners.Title:SetFont("BRS_X_Unboxing_17")
    self.BottomPanel.TopOpeners.Title:SetTextColor(color_title)
    self.BottomPanel.TopOpeners.Title:SizeToContents()

    self.BottomPanel.TopOpeners.Scroll = self.BottomPanel.TopOpeners:Add("XeninUI.ScrollPanel")
    self.BottomPanel.TopOpeners.Scroll.Items = {}
    self.BottomPanel.TopOpeners.Scroll.PerformLayout = function(s,w,h)
        local children = s.Items

        local y = 0
        for k,v in ipairs(children) do
            if (not IsValid(v)) then continue end
            v:SetPos(0, y)
            v:SetSize(w-Scale(20), k > 3 and Scale(55) or Scale(60))

            y = y + v:GetTall()
        end

    end

    local firstPlacesColors = {
        Color( 255, 215, 0 ),
        Color( 192, 192, 192 ),
        Color( 205, 127, 50 )
    }

    local normalColor = Color(148, 148, 148)

    function self.Refresh()
        self.BottomPanel.TopOpeners.Scroll:Clear()
        self.BottomPanel.TopOpeners.Scroll.Items = {}
        for k, v in ipairs( BRICKS_SERVER.TEMP.UnboxingLeaderboard or {} ) do
            local playerName = BRICKS_SERVER.Func.L( "unknown" )
            if ( v.steamID64 ) then
                steamworks.RequestPlayerInfo( v.steamID64, function( steamName )
                    playerName = steamName
                end )
            end

            local playerBack = self.BottomPanel.TopOpeners.Scroll:Add( "XeninUI.Panel" )
            local leaderMat = Material( "bricks_server/trophy.png" )
            playerBack.Paint = function( self2, w, h )
                local avatarBackSize = h - 15
                local textStartPos = h + 15

                local placeColor = firstPlacesColors[k] or BRICKS_SERVER.Func.GetTheme(3)

                draw.RoundedBox(2, 4, 4, w - 4, h - 4, BRICKS_SERVER.Func.GetTheme(3))
                draw.RoundedBox(2, 4, 4, 5, h - 4, firstPlacesColors[k] or normalColor)

                surface.SetDrawColor( ColorAlpha(placeColor, 200) )
                draw.NoTexture()
                BRICKS_SERVER.Func.DrawCircle( (h-avatarBackSize) / 2 + (avatarBackSize / 2) + 10, h / 2 + 3, avatarBackSize / 2, 45 )

                draw.SimpleText( playerName, "BRS_X_Unboxing_14", textStartPos, h / 2 + 4, BRICKS_SERVER.Func.GetTheme( 6 ), 0, TEXT_ALIGN_BOTTOM )
                draw.SimpleText( BRICKS_SERVER.Func.L( "unboxingXCases", v.cases or 0 ), "BRS_X_Unboxing_14", textStartPos, h / 2, BRICKS_SERVER.Func.GetTheme( 6, 75 ), 0, 0 )

                if ( k <= 3 ) then
                    surface.SetDrawColor( firstPlacesColors[k] )
                    surface.SetMaterial( leaderMat )

                    local iconSize = MutinyUI.M(32)
                    local y = h / 2 - iconSize / 2
                    surface.DrawTexturedRect( w-iconSize-MutinyUI.M(10), y, iconSize, iconSize )
                end
            end

            local avatarIcon = playerBack:Add( "bricks_server_circle_avatar" )
            avatarIcon:SetSteamID( v.steamID64 or "", 64 )

            playerBack.PerformLayout = function( s, w, h )
                local avatarBackSize = h - 20
                local x = h-avatarBackSize
                avatarIcon:SetPos( x / 2 + Scale(10), x / 2 + Scale(3) )
                avatarIcon:SetSize( avatarBackSize, avatarBackSize )
            end

            table.insert(self.BottomPanel.TopOpeners.Scroll.Items, playerBack)
        end
    end

    hook.Add( "BRS.Hooks.RefreshUnboxingLeaderboard", self, function()
        self.Refresh()
    end )

    BRICKS_SERVER.UNBOXING.Func.RequestLeaderboardStats()

    if ( not timer.Exists( "BRS_TIMER_UNBOXING_LEADERBOARD" ) ) then
        timer.Create( "BRS_TIMER_UNBOXING_LEADERBOARD", 60, 0, function()
            if ( IsValid( self ) ) then
                BRICKS_SERVER.UNBOXING.Func.RequestLeaderboardStats()
            else
                timer.Remove( "BRS_TIMER_UNBOXING_LEADERBOARD" )
            end
        end )
    end

    self.Refresh()
end

function PANEL:PerformLayout(w, h)
    local y = 0

    self.PlayerData:SetSize(w, Scale(50))
    self.PlayerData:SetPos(0, y)
    y = y + Scale(65)

    self.Activity:SetSize(w, Scale(150))
    self.Activity:SetPos(0, y)
    y = y + Scale(165)

    self.BottomPanel:SetSize(w, h - y)
    self.BottomPanel:SetPos(0, y)
end

vgui.Register( "bricks_server_unboxingmenu_home_x", PANEL, "XeninUI.Panel" )

