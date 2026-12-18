-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/submodules/marketplace/vgui/bricks_server_unboxingmenu_marketplace_x.lua
local PlyMeta = FindMetaTable("Player")
local PlySteamID64 = PlyMeta.SteamID64
local PlySteamID = PlyMeta.SteamID
local LocalPlayer = LocalPlayer

local PANEL = {}

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

function PANEL:Init()
    self.animTime = 0.2
end

local sortingOptions = {
    chronological_newest = {
        name = "Newest",
        sort = function( a, b )
            return (a[2].StartTime or 0) > (b[2].StartTime or 0)
        end
    },
    chronological_oldest = {
        name = "Oldest",
        sort = function( a, b )
            return (a[2].StartTime or 0) < (b[2].StartTime or 0)
        end
    },
    bid_highest = {
        name = "Highest Bid",
        sort = function( a, b )
            return (a[2].CurrentBid or 0) > (b[2].CurrentBid or 0)
        end
    },
    bid_lowest = {
        name = "Lowest Bid",
        sort = function( a, b )
            return (a[2].CurrentBid or 0) < (b[2].CurrentBid or 0)
        end
    },
    ending_soon = {
        name = "Ending Soon",
        sort = function( a, b )
            return ((a[2].StartTime or 0)+(a[2].Duration or 0)) < ((b[2].StartTime or 0)+(b[2].Duration or 0))
        end
    },
    amount_highest = {
        name = "Most Items",
        sort = function( a, b )
            return (a[2].ItemAmount or 0) > (b[2].ItemAmount or 0)
        end
    },
    rarity_highest = {
        name = "Rarest",
        sort = function( a, b )

            local cfgA = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey( a[2].ItemGlobalKey )
            local cfgB = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey( b[2].ItemGlobalKey )
            if not cfgA or not cfgB then return false end
            local rarityA, rarityB = cfgA.Rarity, cfgB.Rarity
            local _, rarityKeyA = BRICKS_SERVER.Func.GetRarityInfo( rarityA )
            local _, rarityKeyB = BRICKS_SERVER.Func.GetRarityInfo( rarityB )

            return rarityKeyA > rarityKeyB
        end
    }
}

function PANEL:FillPanel()
    local builtW, builtH = self.panelWide, self:GetTall()

    local topBarH = Scale(60)

    self.panelTall = self:GetTall() - topBarH
    self.panelWide = self.panelWide - 20

    self.topBar = vgui.Create( "XeninUI.Panel", self )
    self.topBar:Dock( TOP )
    self.topBar:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
    self.topBar:DockPadding(MutinyUI.M(4), MutinyUI.M(4), MutinyUI.M(4), MutinyUI.M(4))
    self.topBar:SetTall( topBarH )

    self.sortChoice = "chronological_newest"

    local backButtonCol = Color(40, 40, 40, 200)

    self.sortBy = TDLib( "DButton", self.topBar )
    self.sortBy:Stick(LEFT)
    self.sortBy:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
    self.sortBy:SetWide( Scale(150) )
    self.sortBy:SetText( "" )
    self.sortBy.Alpha = 0
    self.sortBy.SortButton = Color(195, 195, 195)
    self.sortBy.Paint = function( s, w, h )
        draw.RoundedBox(4, 0, 0, w, h, backButtonCol)
        draw.RoundedBox(6, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Accent, s.Alpha))

        draw.SimpleText( sortingOptions[self.sortChoice].name, "BRS_X_Unboxing_14", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.sortBy.OnCursorEntered = function(s)
		s:Lerp("Alpha", 255)
		s:LerpColor("SortButton", Color(255, 255, 255))
	end
	self.sortBy.OnCursorExited = function(s)
		s:Lerp("Alpha", 0)
		s:LerpColor("SortButton", Color(195, 195, 195))
	end

    self.sortBy.DoClick = function(s)
        local dropdown = XeninUI:DropdownPopup(self.topBar:LocalToScreen(s:GetX() - Scale(6)), self.topBar:GetTall() + s:GetTall() * 2)
        for k, v in pairs(sortingOptions) do
            dropdown:AddChoice(v.name, function()
                self.sortChoice = k
                self:OpenAuctions()
            end, color_white, XeninUI.Theme.Accent)
        end
    end

    self.searchBar = vgui.Create( "XeninUI.TextEntry", self.topBar )
    self.searchBar:Dock( FILL )
    self.searchBar:DockMargin( Scale(10), Scale(10), Scale(10), Scale(10) )
    self.searchBar:SetFont( "BRICKS_SERVER_Font30B" )
    self.searchBar.textentry:DockMargin( MutinyUI.M(8), 0, MutinyUI.M(8), 0 )
    self.searchBar:SetPlaceholder( "Search..." )
    self.searchBar:SetTextColor( color_white )

    self.pages = {}
    self.pageButtonBack = vgui.Create( "XeninUI.Panel", self.topBar )
    self.pageButtonBack:Dock( RIGHT )
    self.pageButtonBack:DockMargin( 0, Scale(10), Scale(25), Scale(10) )
    self.pageButtonBack:SetWide( 0 )
    self.pageButtonBack.Paint = function( self, w, h ) end

    self.content = TDLib( "XeninUI.Panel", self )
    self.content:Stick( FILL )
    self.content:DockMargin( Scale(10), Scale(10), Scale(10), Scale(10) )

    self.auctions = vgui.Create( "XeninUI.Panel", self.content )
    self.auctions:SetSize( self.panelWide, self.panelTall-self.topBar:GetTall() )
    self.auctions.Paint = function( self, w, h ) end
    self:CreatePage( BRICKS_SERVER.Func.L( "unboxingAuctions" ), "Auctions", self.auctions, function() self:OpenAuctions() end )

    self.myAuctions = vgui.Create( "XeninUI.Panel", self.content )
    self.myAuctions:SetSize( self.panelWide, self.panelTall-self.topBar:GetTall() )
    self.myAuctions.Paint = function( self, w, h ) end
    self:CreatePage( BRICKS_SERVER.Func.L( "unboxingMyAuctions" ), "MyAuctions", self.myAuctions, function() self:OpenMyAuctions() end )

    self.myBids = vgui.Create( "XeninUI.Panel", self.content )
    self.myBids:SetSize( self.panelWide, self.panelTall-self.topBar:GetTall() )
    self.myBids.Paint = function( self, w, h ) end
    self:CreatePage( BRICKS_SERVER.Func.L( "unboxingMyBids" ), "MyBids", self.myBids, function() self:OpenMyBids() end )

    self:OpenPage( 1, true )

    hook.Add( "BRS.Hooks.UnboxingMenuOpened", self, function( self, keysTable, totalCount, page )
        if( self.activePage == "Auctions" ) then
            self:OpenAuctions()
        elseif( self.activePage == "MyAuctions" ) then
            self:OpenMyAuctions()
        elseif( self.activePage == "MyBids" ) then
            self:OpenMyBids()
        end
    end )

    hook.Add( "BRS.Hooks.FillUnboxingMarketslots", self, function()
        if( self.activePage == "MyAuctions" ) then
            self:RefreshMyAuctions()
        end
    end )

    hook.Add( "BRS.Hooks.FillUnboxingMarket", self, function( self, keysTable, totalCount, page )
        if( self.activePage == "Auctions" ) then
            self:RefreshAuctions( keysTable, totalCount, page )
        end
    end )

    hook.Add( "BRS.Hooks.UpdateUnboxingMarketData", self, function()
        if( self.activePage == "Auctions" ) then
            self:RefreshAuctions( self.auctions.keysTable, self.auctions.totalCount, self.auctions.page )
        elseif( self.activePage == "MyAuctions" ) then
            self:RefreshMyAuctions()
        elseif( self.activePage == "MyBids" ) then
            self:RefreshMyBids()
        end
    end )

    self.layoutW, self.layoutH = builtW, builtH
    self:InvalidateLayout()
end

function PANEL:PerformLayout( w, h )
    if( not self.layoutW ) then return end
    if( math.abs( w-self.layoutW ) < 1 and math.abs( h-self.layoutH ) < 1 ) then return end

    local widthChanged = math.abs( w-self.layoutW ) >= 1
    self.layoutW, self.layoutH = w, h

    self.panelWide = w-20
    self.panelTall = h-Scale(60)

    local pageTall = self.panelTall-self.topBar:GetTall()
    for _, page in ipairs( self.pages ) do
        local pnl = page[2]
        if( IsValid( pnl ) ) then
            pnl:SetSize( self.panelWide, pageTall )
            pnl:SetPos( (pnl == self.activePanel and 0) or self.panelWide, 0 )
        end
    end

    if( widthChanged ) then
        self.relayoutAt = SysTime()+0.15
    end
end

function PANEL:Think()
    if( not self.relayoutAt or SysTime() < self.relayoutAt ) then return end
    self.relayoutAt = nil

    local panel = (self.activePage == "Auctions" and self.auctions) or (self.activePage == "MyAuctions" and self.myAuctions) or (self.activePage == "MyBids" and self.myBids)
    if( not panel or not IsValid( panel.scrollPanel ) ) then return end

    local slotsWide, slotWide = panel.slotsWide, panel.slotWide
    self:ResolveSlotWide( panel )
    if( slotsWide == panel.slotsWide and slotWide == panel.slotWide ) then return end

    if( self.activePage == "Auctions" ) then
        if( self.auctions.keysTable and not IsValid( self.auctions.popout ) ) then
            self:RefreshAuctions( self.auctions.keysTable, self.auctions.totalCount, self.auctions.page )
        end
    elseif( self.activePage == "MyAuctions" ) then
        self:RefreshMyAuctions()
    else
        self:RefreshMyBids()
    end
end

function PANEL:CreatePage( name, key, panel, onClick )
    panel:SetPos( self.panelWide, 0 )

    local pageNum = table.insert( self.pages, { key, panel, onClick } )

    surface.SetFont( "BRS_X_Unboxing_14" )
    local textX, textY = surface.GetTextSize( name )

    local pageButton = vgui.Create( "DButton", self.pageButtonBack )
    pageButton:Dock( LEFT )
    pageButton:SetWide( textX+Scale(25) )
    pageButton:SetText( "" )
    local alpha = 0
    pageButton.Paint = function( self2, w, h )
        local buttonColor, buttonDownColor = Color(109, 77, 213), Color(158, 53, 210)
        if( self.activePage == key ) then
            buttonColor, buttonDownColor = Color(158, 53, 210), Color(158, 53, 210)
        end

        local roundLeft, roundRight = pageNum == 1, pageNum == #self.pages

        draw.RoundedBoxEx( 4, 0, 0, w, h, buttonColor, roundLeft, roundRight, roundLeft, roundRight )

        if( not self2:IsDown() and self2:IsHovered() ) then
            alpha = math.Clamp( alpha+10, 0, 255 )
        else
            alpha = math.Clamp( alpha-10, 0, 255 )
        end

        surface.SetAlphaMultiplier( alpha/255 )
        draw.RoundedBoxEx( 4, 0, 0, w, h, buttonDownColor, roundLeft, roundRight, roundLeft, roundRight )
        surface.SetAlphaMultiplier( 1 )

        BRICKS_SERVER.Func.DrawClickCircle( self2, w, h, buttonDownColor, 8 )

        draw.SimpleText( name, "BRS_X_Unboxing_14", w/2, h/2, BRICKS_SERVER.Func.GetTheme( 6 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
    end
    pageButton.DoClick = function()
        self:OpenPage( pageNum )
    end

    self.pageButtonBack:SetWide( self.pageButtonBack:GetWide()+pageButton:GetWide() )
end

function PANEL:OpenPage( num, noAnim )
    local pageKey, pagePanel, pageOnClick = self.pages[num][1], self.pages[num][2], self.pages[num][3]

    if( self.activePage == pageKey ) then return end

    if( IsValid( self.auctions.popout ) ) then
        self.auctions.popout:Remove()
    end

    if( IsValid( self.activePanel ) ) then
        local newX = self.panelWide

        local nextPanelX = pagePanel:GetPos()
        if( nextPanelX >= self.panelWide ) then
            newX = -self.panelWide
        end

        self.activePanel:MoveTo( newX, 0, self.animTime )
    end

    self.activePanel = pagePanel
    self.activePage = pageKey

    pagePanel:MoveTo( 0, 0, noAnim and 0 or self.animTime )

    pageOnClick()
end

function PANEL:CreateAuctionSlot( parent, width, height, marketKey, marketItemTable )
    local slot = parent:Add( "bricks_server_unboxingmenu_itemslot_x" )
    slot:SetSize( width, height )
    slot.LazyDisplay = true
    local configkey = BRICKS_SERVER.CONFIG.UNBOXING.Items[tonumber( string.Replace( marketItemTable.ItemGlobalKey, "ITEM_", "" ) )]
    if marketItemTable.InstanceData then
        slot:SetInstanceDataOverride(marketItemTable.InstanceData)
    end
    slot:FillPanel( marketItemTable.ItemGlobalKey, (marketItemTable.ItemAmount or 1), function( x, y, w, h )
        if( IsValid( slot.popoutPanel ) ) then
            slot.popoutPanel:Remove()
            return
        end

          local actions = {}
        if( BRICKS_SERVER.UNBOXING.ServerUnix < marketItemTable.StartTime+marketItemTable.Duration and marketItemTable.OwnerSteamID64 != PlySteamID64(LocalPlayer()) ) then
            local minBid = math.floor( marketItemTable.CurrentBid*BRICKS_SERVER.CONFIG.UNBOXING["Auctions Minimum Bid Increase"] )
            table.insert( actions, { "Place Bid", function()
                BRICKS_SERVER.Func.StringRequest( BRICKS_SERVER.Func.L( "unboxingAuction" ), BRICKS_SERVER.Func.L( "unboxingAuctionBidQuery" ), minBid, function( text )
                    local amount = BRICKS_SERVER.Func.ParseMoney( text )
                    if not amount then return end

                    if( amount < minBid ) then
                        BRICKS_SERVER.Func.Message( BRICKS_SERVER.Func.L( "unboxingAuctionCantBidLess", BRICKS_SERVER.UNBOXING.Func.FormatCurrency( minBid ) ), BRICKS_SERVER.Func.L( "unboxing" ), BRICKS_SERVER.Func.L( "confirm" ) )
                        return
                    end

                    net.Start( "BRS.Net.BidUnboxingAuction" )
                        net.WriteUInt( marketKey, 32 )
                        net.WriteDouble( amount )
                    net.SendToServer()
                end, function() end, BRICKS_SERVER.Func.L( "ok" ), BRICKS_SERVER.Func.L( "cancel" ), true )
            end } )
        end
            if( BRICKS_SERVER.UNBOXING.ServerUnix >= marketItemTable.StartTime+marketItemTable.Duration ) then
            table.insert( actions, { BRICKS_SERVER.Func.L( "unboxingCollectAuction" ), function()
                net.Start( "BRS.Net.CollectUnboxingAuction" )
                    net.WriteUInt( marketKey, 32 )
                net.SendToServer()
            end } )
        elseif( marketItemTable.OwnerSteamID64 == PlySteamID64(LocalPlayer()) ) then
            table.insert( actions, { BRICKS_SERVER.Func.L( "unboxingCancelAuction" ), function()
                net.Start( "BRS.Net.CancelUnboxingAuction" )
                    net.WriteUInt( marketKey, 32 )
                net.SendToServer()
            end } )
        end

        local ownedInventory = LocalPlayer():GetUnboxingInventory() or {}
        if (ownedInventory[marketItemTable.ItemGlobalKey] or 0) > 0 then
            local appraisalItemTable = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey( marketItemTable.ItemGlobalKey )
            if appraisalItemTable then
                table.insert( actions, { "Appraise", function()
                    if IsValid( self.appraisalPopup ) then
                        self.appraisalPopup:Remove()
                    end

                    self.appraisalPopup = TDLib( "bricks_server_unboxingmenu_appraise_popup_x", self )
                    self.appraisalPopup:SetPos( 0, 0 )
                    self.appraisalPopup:SetSize( self.panelWide, self:GetTall() )
                    self.appraisalPopup:FillPanel( appraisalItemTable, false, true, marketItemTable.ItemGlobalKey )
                    self.appraisalPopup:CreatePopout()
                end } )
            end
        end

        slot.popoutPanel = vgui.Create( "bricks_server_unboxingmenu_auction_popup_x", self )
        slot.popoutPanel:SetPos(0,0)
        slot.popoutPanel:SetSize(self.panelWide, self:GetTall())
        slot.popoutPanel:CreatePopout()
        slot.popoutPanel:FillPanel( marketItemTable.ItemGlobalKey, (marketItemTable.ItemAmount or 1), actions, marketItemTable, marketKey )
      end )
    slot:AddTopInfo( BRICKS_SERVER.UNBOXING.Func.FormatCurrency( marketItemTable.CurrentBid or 0 ) )
    if( marketItemTable.InstantBuyPrice and marketItemTable.InstantBuyPrice > 0 ) then
        slot:AddTopInfo( "Instant: " .. BRICKS_SERVER.UNBOXING.Func.FormatCurrency( marketItemTable.InstantBuyPrice ), XeninUI.Theme.Accent, color_white )
    end
      slot:AddTopInfo( function()
        if( marketItemTable.Duration > 0 ) then
            local timeLeft = math.max( 0, (marketItemTable.StartTime+marketItemTable.Duration)-BRICKS_SERVER.UNBOXING.ServerUnix )
            return timeLeft > 0 and BRICKS_SERVER.Func.FormatTime( timeLeft ) or BRICKS_SERVER.Func.L( "unboxingAuctionEnded" )
        else

            if( marketItemTable.InstantBuySold ) then
                return "INSTANT SOLD"
            else
                return BRICKS_SERVER.Func.L( "unboxingAuctionCancelled" )
            end
        end
    end, marketItemTable.InstantBuySold and Color(0, 255, 0) or Color( 200, 115, 0 ), color_white )

if string.StartsWith(marketItemTable.ItemGlobalKey, "BC_") and BRICKS_SERVER.UNBOXING.ServerUnix < marketItemTable.StartTime+marketItemTable.Duration then
    local configItemTable = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(marketItemTable.ItemGlobalKey)
    if configItemTable and configItemTable.Rarity then
        local price = BRICKS_SERVER.UNBOXING.BoosterPrices[configItemTable.Rarity] or 0
        if price > 0 then
            local boosterTax = price * (marketItemTable.ItemAmount or 1)
            slot:AddTopInfo( "Tax: " .. DarkRP.formatMoney(boosterTax), Color(255, 100, 100), color_white )
        end
    end
end
end

function PANEL:ResolveSlotWide( panel )
    if( not panel or not IsValid( panel.scrollPanel ) ) then return end

    local sp = panel.scrollPanel
    local spacing = panel.spacing or 10

    local barW = ( IsValid( sp.VBar ) and sp.VBar:GetWide() ) or 0
    local avail = sp:GetWide() - math.max( barW, Scale(12) )

    if( avail < Scale(200) ) then return end

    local slotsWide = math.Clamp( math.floor( avail / Scale(230) ), 4, 7 )
    panel.slotsWide = slotsWide
    panel.slotWide = math.floor( ( avail - ( slotsWide - 1 ) * spacing ) / slotsWide )
end

function PANEL:CloseLoadingPopout()
    timer.Remove( "BRS_UNBOXING_MARKETDATA_TIMEOUT_" .. tostring( self ) )

    if( IsValid( self.auctions.popout ) and self.auctions.popout.ClosePopout ) then
        self.auctions.popout.ClosePopout()
        return
    end

    if( IsValid( self.auctions.popout ) ) then
        self.auctions.popout:Remove()
    end

    if( IsValid( self.auctions.popoutClose ) ) then
        self.auctions.popoutClose:Remove()
    end
end

function PANEL:CreateLoadingPopout()
    if( IsValid( self.auctions.popout ) ) then
        self.auctions.popout:Remove()
    end

    if( IsValid( self.auctions.popoutClose ) ) then
        self.auctions.popoutClose:Remove()
    end

    local popoutClose = vgui.Create( "XeninUI.Panel", self.auctions )
    self.auctions.popoutClose = popoutClose
    popoutClose:SetSize( self.panelWide, self.panelTall-self.topBar:GetTall() )
    popoutClose:SetAlpha( 0 )
    popoutClose:AlphaTo( 255, 0.2 )
    popoutClose.Paint = function( self2, w, h )
        surface.SetDrawColor( 0, 0, 0, 150 )
        surface.DrawRect( 0, 0, w, h )
    end

    timer.Create( "BRS_UNBOXING_MARKETDATA_TIMEOUT_" .. tostring( self ), 15, 1, function()
        if( not IsValid( self ) ) then return end
        if( not IsValid( self.auctions.popout ) ) then return end
        self:CloseLoadingPopout()
        BRICKS_SERVER.Func.Message( BRICKS_SERVER.Func.L( "unboxingMarketReqTimeout" ), BRICKS_SERVER.Func.L( "unboxing" ), BRICKS_SERVER.Func.L( "confirm" ) )
    end )

    surface.SetFont( "BRS_X_Unboxing_14" )
    local loadingX, loadingY = surface.GetTextSize( BRICKS_SERVER.Func.L( "loading" ) )

    local popoutWide, popoutTall = self.panelWide*0.65, Scale(200)

    self.auctions.popout = vgui.Create( "XeninUI.Panel", self.auctions )
    self.auctions.popout:SetSize( 0, 0 )
    self.auctions.popout:SizeTo( popoutWide, popoutTall, 0.2 )
    self.auctions.popout.Paint = function( self2, w, h )
        draw.RoundedBox( 5, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 2 ) )
    end
    self.auctions.popout.OnSizeChanged = function( self2 )
        self2:SetPos( (self.panelWide/2)-(self2:GetWide()/2), ((self.panelTall-self.topBar:GetTall())/2)-(self2:GetTall()/2) )
    end
    self.auctions.popout.ClosePopout = function()
        timer.Remove( "BRS_UNBOXING_MARKETDATA_TIMEOUT_" .. tostring( self ) )

        if( IsValid( self.auctions.popout ) ) then
            self.auctions.popout:SizeTo( 0, 0, 0.2, 0, -1, function()
                if( IsValid( self.auctions.popout ) ) then
                    self.auctions.popout:Remove()
                end
            end )
        end

        popoutClose:AlphaTo( 0, 0.2, 0, function()
            if( IsValid( popoutClose ) ) then
                popoutClose:Remove()
            end
        end )
    end

    local actionButton = vgui.Create( "DButton", self.auctions.popout )
    actionButton:Dock( BOTTOM )
    actionButton:SetTall( Scale(30) )
    actionButton:SetText( "" )
    actionButton:DockMargin( Scale(25), 0, Scale(25), Scale(25) )
    local changeAlpha = 0
    actionButton.Paint = function( self2, w, h )
        if( not self2:IsDown() and self2:IsHovered() ) then
            changeAlpha = math.Clamp( changeAlpha+10, 0, 75 )
        else
            changeAlpha = math.Clamp( changeAlpha-10, 0, 75 )
        end

        draw.RoundedBox( 5, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 5 ) )

        surface.SetAlphaMultiplier( changeAlpha/255 )
        draw.RoundedBox( 5, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 4 ) )
        surface.SetAlphaMultiplier( 1 )

        BRICKS_SERVER.Func.DrawClickCircle( self2, w, h, BRICKS_SERVER.Func.GetTheme( 4 ) )

        draw.SimpleText( BRICKS_SERVER.Func.L( "cancel" ), "BRS_X_Unboxing_14", w/2, h/2, BRICKS_SERVER.Func.GetTheme( 6 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
    end
    actionButton.DoClick = self.auctions.popout.ClosePopout

    local loadingPanel = vgui.Create( "XeninUI.Panel", self.auctions.popout )
    loadingPanel:Dock( FILL )
    loadingPanel:DockMargin( Scale(25), Scale(25), Scale(25), Scale(25) )
    local loadingIcon = Material( "materials/bricks_server/loading.png" )
    loadingPanel.Paint = function( self2, w, h )
        surface.SetDrawColor( 255, 255, 255, 255 )
        surface.SetMaterial( loadingIcon )
        local size = Scale(32)
        surface.DrawTexturedRectRotated( w/2, h/2, size, size, -(CurTime() % 360 * 250) )

        draw.SimpleText( "Loading auctions...", "BRS_X_Unboxing_14", w/2, h/2+(size/2)+Scale(5), BRICKS_SERVER.Func.GetTheme( 6 ), TEXT_ALIGN_CENTER, 0 )
    end
end

function PANEL:OpenAuctions()
    self.auctions:Clear()

    local function requestMarketData( searchString, filter, page )
        self:CreateLoadingPopout()

        local hasRequested, errorMsg, waitTime = BRICKS_SERVER.UNBOXING.Func.RequestMarketData( searchString, filter, page )

        if( not hasRequested ) then
            timer.Create( "BRS_UNBOXING_MARKETDATA_WAIT_" .. tostring( self ), (waitTime or 3)+0.1, 1, function()
                if( not IsValid( self ) ) then return end

                local hasRequested2, errorMsg2 = BRICKS_SERVER.UNBOXING.Func.RequestMarketData( searchString, filter, page )
                if( not hasRequested2 ) then
                    self:CloseLoadingPopout()
                    BRICKS_SERVER.Func.Message( errorMsg2 or errorMsg, BRICKS_SERVER.Func.L( "unboxing" ), BRICKS_SERVER.Func.L( "confirm" ) )
                end
            end )
        end
    end

    self.searchBar.OnValueChange = function()
        requestMarketData( self.searchBar:GetText(), "rarity", 1 )
    end

    self.auctions.bottomBar = vgui.Create( "XeninUI.Panel", self.auctions )
    self.auctions.bottomBar:Dock( BOTTOM )
    self.auctions.bottomBar:DockMargin( Scale(25), 0, Scale(25), Scale(25) )
    self.auctions.bottomBar:SetTall( Scale(40) )
    self.auctions.bottomBar.Paint = function( self2, w, h )
        draw.RoundedBox( 4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 2 ) )

        draw.SimpleText( BRICKS_SERVER.Func.L( "unboxingAuctionResults", (self2.results or 0), (self2.totalCount or 0) ), "BRS_X_Unboxing_17", Scale(10), h/2, BRICKS_SERVER.Func.GetTheme( 6, 75 ), 0, TEXT_ALIGN_CENTER )
    end
    self.auctions.bottomBar.RefreshNav = function( results, totalCount, activePage )
        self.auctions.bottomBar:Clear()

        self.auctions.bottomBar.results = results
        self.auctions.bottomBar.totalCount = totalCount

        local totalPages = math.ceil( (tonumber(totalCount) or 0)/BRICKS_SERVER.CONFIG.UNBOXING["Auctions Per Page"] )
        for i = 1, totalPages do
            local pageNum = (totalPages-i)+1

            local pageButton = vgui.Create( "DButton", self.auctions.bottomBar )
            pageButton:Dock( RIGHT )
            pageButton:DockMargin( Scale(5), 0, 0, 0 )
            pageButton:SetWide( Scale(30) )
            pageButton:SetText( "" )
            local alpha = 0
            pageButton.Paint = function( self2, w, h )
                local buttonColor, buttonDownColor = BRICKS_SERVER.Func.GetTheme( 3, 100 ), BRICKS_SERVER.Func.GetTheme( 3 )
                if( activePage == pageNum ) then
                    buttonColor, buttonDownColor = BRICKS_SERVER.Func.GetTheme( 5 ), BRICKS_SERVER.Func.GetTheme( 4 )
                end

                draw.RoundedBoxEx( 4, 0, 0, w, h, buttonColor, false, pageNum == totalPages, false, pageNum == totalPages )

                if( not self2:IsDown() and self2:IsHovered() ) then
                    alpha = math.Clamp( alpha+10, 0, 255 )
                else
                    alpha = math.Clamp( alpha-10, 0, 255 )
                end

                surface.SetAlphaMultiplier( alpha/255 )
                draw.RoundedBoxEx( 4, 0, 0, w, h, buttonDownColor, false, pageNum == totalPages, false, pageNum == totalPages )
                surface.SetAlphaMultiplier( 1 )

                BRICKS_SERVER.Func.DrawClickCircle( self2, w, h, buttonDownColor, 8 )

                draw.SimpleText( pageNum, "BRS_X_Unboxing_21", w/2, h/2-1, BRICKS_SERVER.Func.GetTheme( 6 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
            end
            pageButton.DoClick = function()
                if( activePage == pageNum ) then return end

                requestMarketData( self.searchBar:GetText(), "rarity", pageNum )
            end
        end
    end

    self.auctions.spacing = 10
    local gridWide = self.panelWide-50-10-self.auctions.spacing
    self.auctions.slotsWide = 4
    self.auctions.slotWide = (gridWide-((self.auctions.slotsWide-1)*self.auctions.spacing))/self.auctions.slotsWide
    self.auctions.slotTall = 75

    self.auctions.scrollPanel = vgui.Create( "bricks_server_scrollpanel_bar", self.auctions )
    self.auctions.scrollPanel:Dock( FILL )
    self.auctions.scrollPanel:DockMargin( Scale(25), Scale(25), Scale(25), Scale(10) )
    self.auctions.scrollPanel.Paint = function( self, w, h ) end

    self.auctions.grid = vgui.Create( "DIconLayout", self.auctions.scrollPanel )
    self.auctions.grid:Dock( TOP )
    self.auctions.grid:SetSpaceY( self.auctions.spacing )
    self.auctions.grid:SetSpaceX( self.auctions.spacing )

    requestMarketData( self.searchBar:GetText(), "rarity", 1 )
end

function PANEL:RefreshAuctions( keysTable, totalCount, page )
    if not keysTable then
        keysTable = {}
    end

    self:CloseLoadingPopout()

    self.auctions.grid:Clear()
    self:ResolveSlotWide( self.auctions )

    self.auctions.bottomBar.RefreshNav( #keysTable, totalCount, page )
    self.auctions.keysTable = keysTable
    self.auctions.totalCount = totalCount
    self.auctions.page = page

    if( #keysTable > 0 ) then

        local sortedKeysTable = {}

        for k, v in ipairs( keysTable ) do
            local marketItemTable = BRICKS_SERVER.TEMP.UnboxingMarketplace[v]

            if( not marketItemTable ) then continue end
            if( marketItemTable.StartTime == nil or marketItemTable.CurrentBid == nil ) then continue end

            if ( self.hideSkins ) then
                local skinCfg = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey( marketItemTable.ItemGlobalKey )
                if ( skinCfg and skinCfg.Type == "EasySkin" ) then continue end
            end

            table.insert( sortedKeysTable, { v, marketItemTable } )
        end

        table.sort( sortedKeysTable, sortingOptions[self.sortChoice].sort )

        for k, v in ipairs( sortedKeysTable ) do
            self:CreateAuctionSlot( self.auctions.grid, self.auctions.slotWide, self.auctions.slotWide*1.2, v[1], v[2] )
        end

        self.auctions.scrollPanel.Paint = function( self, w, h ) end
    else
        surface.SetFont( "BRS_X_Unboxing_20" )
        local textX, textY = surface.GetTextSize( BRICKS_SERVER.Func.L( "unboxingMarketNoAuctions" ) )
        textX, textY = textX+Scale(30), textY+Scale(20)

        self.auctions.scrollPanel.Paint = function( self, w, h )
            draw.RoundedBox( 5, (w/2)-(textX/2), (h/2)-(textY/2), textX, textY, BRICKS_SERVER.Func.GetTheme( 3 ) )

            draw.SimpleText( BRICKS_SERVER.Func.L( "unboxingMarketNoAuctions" ), "BRS_X_Unboxing_18", w/2, h/2, BRICKS_SERVER.Func.GetTheme( 6 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
        end
    end
end

function PANEL:OpenMyAuctions()
    self.myAuctions:Clear()

    self.searchBar.OnValueChange = function()

    end

    self.myAuctions.spacing = 10
    local gridWide = self.panelWide-50-10-self.myAuctions.spacing
    self.myAuctions.slotsWide = 4
    self.myAuctions.slotWide = (gridWide-((self.myAuctions.slotsWide-1)*self.myAuctions.spacing))/self.myAuctions.slotsWide

    self.myAuctions.scrollPanel = vgui.Create( "bricks_server_scrollpanel_bar", self.myAuctions )
    self.myAuctions.scrollPanel:Dock( FILL )
    self.myAuctions.scrollPanel:DockMargin( Scale(25), Scale(25), Scale(25), Scale(25) )
    self.myAuctions.scrollPanel.Paint = function( self, w, h ) end

    self.myAuctions.grid = vgui.Create( "DIconLayout", self.myAuctions.scrollPanel )
    self.myAuctions.grid:Dock( TOP )
    self.myAuctions.grid:SetSpaceY( self.myAuctions.spacing )
    self.myAuctions.grid:SetSpaceX( self.myAuctions.spacing )

    BRICKS_SERVER.UNBOXING.Func.RequestSlotMarketData()

    self:RefreshMyAuctions()
end

function PANEL:RefreshMyAuctions()
    self.myAuctions.grid:Clear()
    self:ResolveSlotWide( self.myAuctions )

    for k, v in pairs( BRICKS_SERVER.CONFIG.UNBOXING.Marketplace.Slots ) do
        local marketSlotTable = LocalPlayer():GetUnboxingMarketplaceSlots()[k]
        if( marketSlotTable and marketSlotTable[1] ) then
            local marketItemTable = BRICKS_SERVER.TEMP.UnboxingMarketplace[marketSlotTable[1]]

            if( not marketItemTable ) then continue end

            self:CreateAuctionSlot( self.myAuctions.grid, self.myAuctions.slotWide, self.myAuctions.slotWide*1.2, marketSlotTable[1], marketItemTable )
        else
            local iconMat = Material( "bricks_server/unboxing_lock.png" )
            if( marketSlotTable ) then
                iconMat = Material( "bricks_server/unboxing_add.png" )
            end

            local unlockMat = Material( "bricks_server/unboxing_unlock.png" )

            local slot = self.myAuctions.grid:Add( "XeninUI.Panel" )
            slot:SetSize( self.myAuctions.slotWide, self.myAuctions.slotWide*1.2 )
            local alpha = 0
            slot.Paint = function( self2, w, h )
                draw.RoundedBox( 4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 2 ) )

                if( IsValid( self2.button ) ) then
                    if( not self2.button:IsDown() and self2.button:IsHovered() ) then
                        alpha = math.Clamp( alpha+10, 0, 75 )
                    else
                        alpha = math.Clamp( alpha-10, 0, 75 )
                    end

                    draw.RoundedBox( 4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 3, alpha ) )

                    BRICKS_SERVER.Func.DrawClickCircle( self2.button, w, h, BRICKS_SERVER.Func.GetTheme( 3 ), 8 )
                end

                local iconSize = Scale(128)

                if( iconMat ) then
                    surface.SetDrawColor( BRICKS_SERVER.Func.GetTheme( 3, (marketSlotTable and 255) or 255-((alpha/75)*255) ) )
                    surface.SetMaterial( iconMat )
                    surface.DrawTexturedRect( (w/2)-(iconSize/2), (h/2)-(iconSize/2), iconSize, iconSize )
                end

                if( not marketSlotTable ) then
                    surface.SetDrawColor( BRICKS_SERVER.Func.GetTheme( 3, (alpha/75)*255 ) )
                    surface.SetMaterial( unlockMat )
                    surface.DrawTexturedRect( (w/2)-(iconSize/2), (h/2)-(iconSize/2), iconSize, iconSize )
                end

                draw.SimpleText( string.upper( BRICKS_SERVER.Func.L( (marketSlotTable and "unboxingAddItem") or "unboxingUnlock" ) ), "BRS_X_Unboxing_20", w/2, (h/2)+(iconSize/2)+Scale(10), textColor or BRICKS_SERVER.Func.GetTheme( 3 ), TEXT_ALIGN_CENTER, 0 )
            end
            slot.addTopInfo = function( text, color, textColor )
                surface.SetFont( "BRS_X_Unboxing_14" )
                local topX, topY = surface.GetTextSize( text )

                local boxW, boxH = topX+Scale(15), topY+Scale(5)

                slot.topBar:SetTall( math.max( slot.topBar:GetTall(), boxH ) )

                local infoEntry = vgui.Create( "XeninUI.Panel", slot.topBar )
                infoEntry:Dock( RIGHT )
                infoEntry:DockMargin( Scale(5), 0, 0, 0 )
                infoEntry:SetWide( boxW )
                infoEntry.Paint = function( self2, w, h )
                    draw.RoundedBox( 4, 0, 0, w, h, color or BRICKS_SERVER.Func.GetTheme( 1 ) )
                    draw.SimpleText( text, "BRS_X_Unboxing_14", w/2, (h/2)-1, textColor or BRICKS_SERVER.Func.GetTheme( 6, 75 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
                end
            end

            slot.topBar = vgui.Create( "XeninUI.Panel", slot )
            slot.topBar:SetPos( Scale(5), Scale(5) )
            slot.topBar:SetWide( slot:GetWide()-Scale(10) )
            slot.topBar.Paint = function( self2, w, h ) end

            slot.addTopInfo( BRICKS_SERVER.Func.L( "unboxingAuctionSlot", k ) )

            if( not marketSlotTable ) then
                if( v.Price ) then
                    slot.addTopInfo( BRICKS_SERVER.UNBOXING.Func.FormatCurrency( v.Price ) )
                end

                if( v.Group ) then
                    local groupTable = {}
                    for key, val in pairs( BRICKS_SERVER.CONFIG.GENERAL.Groups ) do
                        if( val[1] == v.Group ) then
                            groupTable = val
                            break
                        end
                    end

                    slot.addTopInfo( v.Group, groupTable[3], BRICKS_SERVER.Func.GetTheme( 6 ) )
                end
            end

            slot.button = vgui.Create( "DButton", slot )
            slot.button:Dock( FILL )
            slot.button:SetText( "" )
            slot.button.Paint = function( self2, w, h ) end
            slot.button.DoClick = function( self2 )
                if( not marketSlotTable ) then
                    local text, confirm = BRICKS_SERVER.Func.L( "unboxingUnlockSlot" ), BRICKS_SERVER.Func.L( "unboxingUnlock" )
                    if( v.Price ) then
                        text, confirm = BRICKS_SERVER.Func.L( "unboxingPurchaseSlot", BRICKS_SERVER.UNBOXING.Func.FormatCurrency( v.Price ) ), BRICKS_SERVER.Func.L( "unboxingPurchase" )
                    end

                    BRICKS_SERVER.Func.CreatePopoutQuery( text, self, self.panelWide, self.panelTall, confirm, BRICKS_SERVER.Func.L( "cancel" ), function()
                        if( v.Price and not BRICKS_SERVER.UNBOXING.Func.CanAffordCurrency( LocalPlayer(), v.Price ) ) then
                            BRICKS_SERVER.Func.CreateTopNotification( BRICKS_SERVER.Func.L( "unboxingCantAfford" ), 3, BRICKS_SERVER.DEVCONFIG.BaseThemes.Red )
                            return
                        end

                        if( v.Group and not BRICKS_SERVER.Func.IsInGroup( LocalPlayer(), v.Group ) ) then
                            BRICKS_SERVER.Func.CreateTopNotification( BRICKS_SERVER.Func.L( "unboxingNotGroup" ), 3, BRICKS_SERVER.DEVCONFIG.BaseThemes.Red )
                            return
                        end

                        net.Start( "BRS.Net.UnlockUnboxingMarketplaceSlot" )
                            net.WriteUInt( k, 8 )
                        net.SendToServer()
                    end )
                else
                    self2.popoutPanel = vgui.Create( "bricks_server_unboxingmenu_marketplace_additem_x", self )
                    self2.popoutPanel:SetPos( 0, 0 )
                    self2.popoutPanel:SetSize( self.panelWide, self.panelTall + Scale(60) )
                    self2.popoutPanel.slot = k
                    self2.popoutPanel:CreatePopout()
                end
            end
        end
    end
end

function PANEL:OpenMyBids()
    self.myBids:Clear()

    self.searchBar.OnValueChange = function()

    end

    self.myBids.spacing = 10
    local gridWide = self.panelWide-50-10-self.myBids.spacing
    self.myBids.slotsWide = 4
    self.myBids.slotWide = (gridWide-((self.myBids.slotsWide-1)*self.myBids.spacing))/self.myBids.slotsWide

    self.myBids.scrollPanel = vgui.Create( "bricks_server_scrollpanel_bar", self.myBids )
    self.myBids.scrollPanel:Dock( FILL )
    self.myBids.scrollPanel:DockMargin( Scale(25), Scale(25), Scale(25), Scale(25) )
    self.myBids.scrollPanel.Paint = function( self, w, h ) end

    self.myBids.grid = vgui.Create( "DIconLayout", self.myBids.scrollPanel )
    self.myBids.grid:Dock( TOP )
    self.myBids.grid:SetSpaceY( self.myBids.spacing )
    self.myBids.grid:SetSpaceX( self.myBids.spacing )

    BRICKS_SERVER.UNBOXING.Func.RequestBidMarketData()

    self:RefreshMyBids()
end

function PANEL:RefreshMyBids()
    self.myBids.grid:Clear()
    self:ResolveSlotWide( self.myBids )

    local myBidsCount = 0
    for k, v in pairs( BRICKS_SERVER.TEMP.UnboxingMarketplace ) do
        if( not v.Bidders or not v.Bidders[PlySteamID(LocalPlayer())] or v.Bidders[PlySteamID(LocalPlayer())][2] ) then continue end

        myBidsCount = myBidsCount+1

        self:CreateAuctionSlot( self.myBids.grid, self.myBids.slotWide, self.myBids.slotWide*1.2, k, v )
    end

    if( myBidsCount <= 0 ) then
        surface.SetFont( "BRS_X_Unboxing_20" )
        local textX, textY = surface.GetTextSize( BRICKS_SERVER.Func.L( "unboxingMarketNoAuctions" ) )
        textX, textY = textX+Scale(30), textY+Scale(20)

        self.myBids.scrollPanel.Paint = function( self, w, h )
            draw.RoundedBox( 5, (w/2)-(textX/2), (h/2)-(textY/2), textX, textY, BRICKS_SERVER.Func.GetTheme( 3 ) )

            draw.SimpleText( BRICKS_SERVER.Func.L( "unboxingMarketNoAuctions" ), "BRS_X_Unboxing_18", w/2, h/2, BRICKS_SERVER.Func.GetTheme( 6 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
        end
    else
        self.myBids.scrollPanel.Paint = function( self, w, h ) end
    end
end

function PANEL:Paint( w, h )

end

vgui.Register( "bricks_server_unboxingmenu_marketplace_x", PANEL, "DPanel" )

