-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/submodules/marketplace/vgui/bricks_server_unboxingmenu_marketplace_additem_x.lua
local LocalPlayer = LocalPlayer

local PANEL = {}

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

function PANEL:Init()

end

function PANEL:CreatePopout()
    self.panelWide, self.panelTall = self:GetSize()
    self.popoutWide, self.popoutTall = self.panelWide*0.9, self.panelTall*0.9

    self.popoutPanel = BRICKS_SERVER.Func.CreatePopoutPanel( self, self.panelWide, self.panelTall, self.popoutWide, self.popoutTall )
    self.popoutPanel.OnRemove = function()
        self:Remove()
    end

    self.stepPanels = {}

    self.closeButton = vgui.Create( "DButton", self.popoutPanel )
    self.closeButton:Dock( BOTTOM )
    self.closeButton:SetTall( Scale(40) )
    self.closeButton:SetText( "" )
    self.closeButton:DockMargin( Scale(25), 0, Scale(25), Scale(25) )
    local changeAlpha = 0
    self.closeButton.Paint = function( self2, w, h )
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

        draw.SimpleText( BRICKS_SERVER.Func.L( "cancel" ), "BRS_X_Unboxing_18", w/2, h/2, BRICKS_SERVER.Func.GetTheme( 6 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
    end
    self.closeButton.DoClick = self.popoutPanel.ClosePopout

    self.topBar = vgui.Create( "DPanel", self.popoutPanel )
    self.topBar:Dock( TOP )
    self.topBar:DockMargin( Scale(25), Scale(25), Scale(25), Scale(25) )
    self.topBar:SetTall( Scale(32) )
    local progressPercentW = 0
    self.topBar.Paint = function( self2, w, h )
        local stepPanel = self.stepPanels[self.currentStep] or {}

        progressPercentW = Lerp( FrameTime()*20, progressPercentW, ((self.currentStep-1)/#self.stepPanels)*w )

        draw.RoundedBox( 4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 1 ) )

        local toScreenX, toScreenY = self2:LocalToScreen( 0, 0 )
        renderStartX, renderStartY, renderEndX, renderEndY = toScreenX, toScreenY, toScreenX+progressPercentW, toScreenY+h

        local text = BRICKS_SERVER.Func.L( "unboxingAuctionListing", math.floor( ((self.currentStep-1)/#self.stepPanels)*100 ) )
        draw.SimpleText( text, "BRS_X_Unboxing_16", w/2, h/2-1, BRICKS_SERVER.Func.GetTheme( 6 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )

        render.SetScissorRect( renderStartX, renderStartY, renderEndX, renderEndY, true )
            draw.RoundedBox( 4, 0, 0, w, h, BRICKS_SERVER.DEVCONFIG.BaseThemes.Green )
            draw.SimpleText( text, "BRS_X_Unboxing_16", w/2, h/2-1, BRICKS_SERVER.Func.GetTheme( 0 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
        render.SetScissorRect( 0, 0, 0, 0, false )
    end

    self.inventoryPanel = self:CreateStep( 1, BRICKS_SERVER.Func.L( "unboxingItemSelection" ) )

    local searchBar = vgui.Create( "XeninUI.TextEntry", self.inventoryPanel )
    searchBar:Dock( TOP )
    searchBar:DockMargin( Scale(10), Scale(10), Scale(10), 0 )
    searchBar:SetTall( Scale(40) )
    searchBar:SetPlaceholder( "Search..." )
    searchBar:SetFont( "BRICKS_SERVER_Font30B" )
    searchBar:SetUpdateOnType(true)
    searchBar:SetTextColor( color_white )

    local scrollPanel = vgui.Create( "bricks_server_scrollpanel_bar", self.inventoryPanel )
    scrollPanel:Dock( FILL )
    scrollPanel:DockMargin( Scale(10), Scale(10), Scale(10), Scale(10) )
    scrollPanel:SetBarBackColor( BRICKS_SERVER.Func.GetTheme( 2 ) )

    local gridWide = self.popoutWide - Scale(70) - 12
    local slotsWide = math.floor( gridWide/BRICKS_SERVER.Func.ScreenScale( 175 ) )
    local spacing = 5
    local slotSize = (gridWide-((slotsWide-1)*spacing))/slotsWide

    local grid = vgui.Create( "DIconLayout", scrollPanel )
    grid:Dock( TOP )
    grid:SetSpaceY( spacing )
    grid:SetSpaceX( spacing )

    local sortChoice = "rarity_high_to_low"
    local timerGenerationID = 0

    function self.RefreshInventory()
        timerGenerationID = timerGenerationID + 1
        local currentGenerationID = timerGenerationID

        grid:Clear()
        local sortedItems = {}
        for k, v in pairs(LocalPlayer():GetUnboxingInventory()) do
            local configItemTable, itemKey, isItem, isCase, isKey = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(k)

            if not configItemTable then continue end

            if searchBar:GetText() ~= "" and not string.find(string.lower(configItemTable.Name), string.lower(searchBar:GetText())) then
                continue
            end

            local rarityInfo, rarityKey = BRICKS_SERVER.Func.GetRarityInfo(configItemTable.Rarity or "")
            table.insert(sortedItems, {rarityKey, k, v})
        end

        if sortChoice == "rarity_high_to_low" then
            table.SortByMember(sortedItems, 1, false)
        elseif sortChoice == "rarity_low_to_high" then
            table.SortByMember(sortedItems, 1, true)
        end

        grid:SetTall((math.ceil(#sortedItems / slotsWide) * (slotSize + spacing)) - spacing)
        local delay = 0
        for k, v in ipairs(sortedItems) do
            local globalKey, itemAmount = v[2], v[3]
            local configItemTable, itemKey, isItem, isCase, isKey = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(globalKey)

            if not configItemTable then continue end

            timer.Simple(delay, function()

                if timerGenerationID ~= currentGenerationID then return end

                if not IsValid(grid) then return end
                local slotBack = grid:Add("bricks_server_unboxingmenu_itemslot_x")
                slotBack:SetSize(slotSize, slotSize * 1.2)
                slotBack:FillPanel(globalKey, (itemAmount or 1), function()
                    self.selectedItem = globalKey
                    self:SetCurrentStep(2)
                end)
                slotBack.themeNum = 2
            end)

            delay = delay + 0.02
        end
    end

    self.RefreshInventory()

    searchBar.OnValueChange = function()
        self.RefreshInventory()

    end

    self.infoPanel = self:CreateStep( 2, BRICKS_SERVER.Func.L( "unboxingItemDetails" ) )
    self.infoPanel.titleW = 0

    self.infoPanel.content = TDLib("XeninUI.ScrollPanel", self.infoPanel )
    self.infoPanel.content:Stick( FILL )

    self.infoPanel.createEntry = function( title )
        surface.SetFont( "BRS_X_Unboxing_10" )
        local textX = surface.GetTextSize( title )

        self.infoPanel.titleW = math.max( self.infoPanel.titleW, textX+Scale(20) )

        local entryPanel = vgui.Create( "DPanel", self.infoPanel.content )
        entryPanel:Dock( TOP )
        entryPanel:DockMargin( Scale(10), Scale(10), Scale(10), 0 )
        entryPanel:SetTall( Scale(40) )
        entryPanel.Paint = function( self2, w, h )
            draw.RoundedBox( 4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 2 ) )

            draw.RoundedBoxEx( 4, 0, 0, self.infoPanel.titleW, h, BRICKS_SERVER.Func.GetTheme( 0, 175 ), true, false, true, false )

            draw.SimpleText( title, "BRS_X_Unboxing_10", self.infoPanel.titleW/2, h/2, BRICKS_SERVER.Func.GetTheme( 6 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
        end

        return entryPanel
    end

    local amountSelector = self.infoPanel.createEntry( BRICKS_SERVER.Func.L( "unboxingItemAmount" ) )
    local priceSelector = self.infoPanel.createEntry( BRICKS_SERVER.Func.L( "unboxingStartingPrice" ) )
    local durationSelector = self.infoPanel.createEntry( BRICKS_SERVER.Func.L( "unboxingDuration" ) )
    local instantBuySwitch = self.infoPanel.createEntry( "Instant Buy" )
    local instantBuySelector = self.infoPanel.createEntry( "Instant Buy Price" )
    local appraisalSelector = self.infoPanel.createEntry( "Market Appraisal" )

    local innerPanelW = (self.popoutWide-50-20)-self.infoPanel.titleW

    self.itemAmount = 1
    local amountSlider = vgui.Create( "XeninUI.SliderPad", amountSelector )
    amountSlider:SetSize( innerPanelW*0.5, amountSelector:GetTall() )
    amountSlider:SetPos( self.infoPanel.titleW+(innerPanelW/2)-(amountSlider:GetWide()/2), (amountSelector:GetTall()/2)-(amountSlider:GetTall()/2) )
    amountSlider:SetMin( 1 )
    amountSlider:SetMax( 1 )
    amountSlider:SetValue( 1 )
    amountSlider.OnValueChanged = function( self2, value )
        self.itemAmount = math.floor( value )
    end

    local priceEntryBack = vgui.Create( "DPanel", priceSelector )
    priceEntryBack:Dock( FILL )
    priceEntryBack:DockMargin( self.infoPanel.titleW, 0, 0, 0 )
    local alpha = 0
    priceEntryBack.Paint = function( self2, w, h )
        if( IsValid( self2.entry ) and self2.entry:IsEditing() ) then
            alpha = math.Clamp( alpha+5, 0, 100 )
        else
            alpha = math.Clamp( alpha-5, 0, 100 )
        end

        draw.RoundedBoxEx( 4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 1, alpha ), false, true, false, true )
    end

    self.itemPrice = BRICKS_SERVER.CONFIG.UNBOXING["Auction Minimum Starting Price"]
    priceEntryBack.entry = vgui.Create( "bricks_server_numberwang", priceEntryBack )
    priceEntryBack.entry:Dock( FILL )
    priceEntryBack.entry:SetMinMax( BRICKS_SERVER.CONFIG.UNBOXING["Auction Minimum Starting Price"], BRICKS_SERVER.CONFIG.UNBOXING["Auction Maximum Starting Price"] )
    priceEntryBack.entry:SetValue( BRICKS_SERVER.CONFIG.UNBOXING["Auction Minimum Starting Price"] )
    priceEntryBack.entry:SetTextColor(color_white)

    local durationEntryBack = vgui.Create( "DPanel", durationSelector )
    durationEntryBack:Dock( FILL )
    durationEntryBack:DockMargin( self.infoPanel.titleW, 0, 0, 0 )
    local alpha = 0
    durationEntryBack.Paint = function( self2, w, h )
        if( IsValid( self2.entry ) and self2.entry:IsEditing() ) then
            alpha = math.Clamp( alpha+5, 0, 100 )
        else
            alpha = math.Clamp( alpha-5, 0, 100 )
        end

        draw.RoundedBoxEx( 4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 1, alpha ), false, true, false, true )
    end

    self.auctionDuration = BRICKS_SERVER.CONFIG.UNBOXING["Auction Minimum Duration"]
    durationEntryBack.entry = vgui.Create( "bricks_server_numberwang", durationEntryBack )
    durationEntryBack.entry:Dock( FILL )
    durationEntryBack.entry:SetMinMax( BRICKS_SERVER.CONFIG.UNBOXING["Auction Minimum Duration"], BRICKS_SERVER.CONFIG.UNBOXING["Auction Maximum Duration"] )
    durationEntryBack.entry:SetValue( BRICKS_SERVER.CONFIG.UNBOXING["Auction Minimum Duration"] )
    durationEntryBack.entry:SetTextColor(color_white)
    durationEntryBack.entry.OnValueChanged = function( self2, value )
        self.auctionDuration = tonumber( value )
    end

    self.infoPanel.refresh = function()
        amountSlider:SetMax( LocalPlayer():GetUnboxingInventory()[self.selectedItem] or 1 )
        amountSlider:SetValue( 1 )
    end

    local instantBuySwitchBack = vgui.Create( "DPanel", instantBuySwitch )
    instantBuySwitchBack:Dock( FILL )
    instantBuySwitchBack:DockMargin( self.infoPanel.titleW, 0, 0, 0 )
    local alpha = 0
    instantBuySwitchBack.Paint = function( self2, w, h )
        if( IsValid( self2.entry ) and self2.entry:IsEditing() ) then
            alpha = math.Clamp( alpha+5, 0, 100 )
        else
            alpha = math.Clamp( alpha-5, 0, 100 )
        end

        draw.RoundedBoxEx( 4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 1, alpha ), false, true, false, true )
    end

    local instantBuyEntryBack

    local instantBuyHelp = vgui.Create( "DButton", instantBuySwitchBack )
    instantBuyHelp:Dock( LEFT )
    instantBuyHelp:DockMargin( Scale(5), Scale(5), Scale(5), Scale(5) )
    instantBuyHelp:SetWide( Scale(30) )
    instantBuyHelp:SetText( "" )
    instantBuyHelp.Paint = function( self2, w, h )
        draw.RoundedBox( 4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 1 ) )

        draw.SimpleText( "?", "BRS_X_Unboxing_16", w/2, h/2-1, BRICKS_SERVER.Func.GetTheme( 6 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
    end
    instantBuyHelp:SetCooltip("Instant Buy allows you to set a price at which anyone can instantly purchase your item. This price must be higher than the starting price of the auction.", 0)

    self.instantBuy = false
    instantBuySwitchBack.check = vgui.Create( "XeninUI.Checkbox", instantBuySwitchBack )
    instantBuySwitchBack.check:Dock( LEFT )
    instantBuySwitchBack.check:DockMargin( Scale(5), Scale(5), Scale(5), Scale(5) )
    instantBuySwitchBack.check:SetState( false )
    instantBuySwitchBack.check.OnStateChanged = function( self2, state )
        self.instantBuy = state
        instantBuySelector:SetEnabled( state )

        if self.instantBuyPrice <= self.itemPrice then
            instantBuyEntryBack.entry:SetValue( self.itemPrice + 1 )
        end
    end

    self.instantBuyPrice = 0
    instantBuyEntryBack = vgui.Create( "DPanel", instantBuySelector )
    instantBuyEntryBack:Dock( FILL )
    instantBuyEntryBack:DockMargin( self.infoPanel.titleW, 0, 0, 0 )
    instantBuySelector:SetEnabled( false )
    local alpha = 0
    instantBuyEntryBack.Paint = function( self2, w, h )
        if( IsValid( self2.entry ) and self2.entry:IsEditing() ) then
            alpha = math.Clamp( alpha+5, 0, 100 )
        else
            alpha = math.Clamp( alpha-5, 0, 100 )
        end

        draw.RoundedBoxEx( 4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 1, alpha ), false, true, false, true )
    end

    instantBuyEntryBack.entry = vgui.Create( "bricks_server_numberwang", instantBuyEntryBack )
    instantBuyEntryBack.entry:Dock( FILL )

    instantBuyEntryBack.entry:SetMinMax( self.itemPrice + 1, math.huge )
    instantBuyEntryBack.entry:SetValue( self.itemPrice + 1 )
    instantBuyEntryBack.entry:SetTextColor(color_white)

    instantBuyEntryBack.entry.OnValueChanged = function( self2, value )
        if value <= self.itemPrice then
            self.instantBuyPrice = self.itemPrice + 1
            instantBuyEntryBack.entry:SetValue( self.itemPrice + 1 )
        else
            self.instantBuyPrice = tonumber( value )
        end
    end

    instantBuyEntryBack.entry.Think = function(s)
        if (s:HasFocus()) then return end

        if s:GetValue() <= self.itemPrice then
            s:SetValue( self.itemPrice + 1 )
        end
    end

    priceEntryBack.entry.OnValueChanged = function( self2, value )
        self.itemPrice = tonumber( value )
        instantBuyEntryBack.entry:SetMinMax( value + 1, math.huge )
        if self.instantBuyPrice <= value then
            instantBuyEntryBack.entry:SetValue( value + 1 )
        end
    end

    local appraisalButton = vgui.Create( "DButton", appraisalSelector )
    appraisalButton:Dock( FILL )
    appraisalButton:DockMargin( self.infoPanel.titleW, 0, 0, 0 )
    appraisalButton:SetText( "" )
    appraisalButton.changeAlpha = 0
    appraisalButton.Paint = function( self2, w, h )
        if( self.selectedItem and not self2:IsDown() and self2:IsHovered() ) then
            self2.changeAlpha = math.Clamp( self2.changeAlpha+10, 0, 255 )
        else
            self2.changeAlpha = math.Clamp( self2.changeAlpha-10, 0, 255 )
        end

        draw.RoundedBoxEx( 4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 1 ), false, true, false, true )
        surface.SetAlphaMultiplier( self2.changeAlpha/255 )
        draw.RoundedBoxEx( 4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 4 ), false, true, false, true )
        surface.SetAlphaMultiplier( 1 )

        if self.selectedItem then
            BRICKS_SERVER.Func.DrawClickCircle( self2, w, h, BRICKS_SERVER.Func.GetTheme( 4 ), 8 )
        end

        draw.SimpleText( self.selectedItem and "Appraise selected item" or "Select an item first", "BRS_X_Unboxing_14", w/2, h/2, BRICKS_SERVER.Func.GetTheme( 6 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
    end
    appraisalButton.DoClick = function()
        if not self.selectedItem then return end

        local configItemTable = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey( self.selectedItem )
        if not configItemTable then
            BRICKS_SERVER.Func.CreateTopNotification( "This item cannot be appraised.", 3, BRICKS_SERVER.DEVCONFIG.BaseThemes.Red )
            return
        end

        if IsValid( self.appraisalPopup ) then
            self.appraisalPopup:Remove()
        end

        self.appraisalPopup = TDLib( "bricks_server_unboxingmenu_appraise_popup_x", self )
        self.appraisalPopup:SetPos( 0, 0 )
        self.appraisalPopup:SetSize( self:GetWide(), self:GetTall() )
        self.appraisalPopup:FillPanel( configItemTable, false, true, self.selectedItem )
        self.appraisalPopup:CreatePopout()
    end

    local nextStepButton = vgui.Create( "DButton", self.infoPanel.content )
    nextStepButton:Dock( TOP )
    nextStepButton:DockMargin( Scale(10), Scale(10), Scale(10), Scale(10) )
    nextStepButton:SetTall( Scale(40) )
    nextStepButton:SetText( "" )
    local alpha = 0
    nextStepButton.Paint = function( self2, w, h )
        if( not self2:IsDown() and self2:IsHovered() ) then
            alpha = math.Clamp( alpha+5, 0, 150 )
        else
            alpha = math.Clamp( alpha-5, 0, 150 )
        end

        draw.RoundedBoxEx( 4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 0, 75 ), true, true, not expanded, not expanded )

        surface.SetAlphaMultiplier( alpha/255 )
        draw.RoundedBoxEx( 4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 0 ), true, true, not expanded, not expanded )
        surface.SetAlphaMultiplier( 1 )

        BRICKS_SERVER.Func.DrawClickCircle( self2, w, h, BRICKS_SERVER.Func.GetTheme( 0 ), 8 )

        draw.SimpleText( BRICKS_SERVER.Func.L( "nextStep" ), "BRS_X_Unboxing_16", w/2, h/2-1, BRICKS_SERVER.Func.GetTheme( 6 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
    end
    nextStepButton.DoClick = function()
        local isValid, errMessage = self:IsInfoValid()

        if( isValid ) then
            self:SetCurrentStep( 3 )
        else
            BRICKS_SERVER.Func.CreateTopNotification( errMessage, 3, BRICKS_SERVER.DEVCONFIG.BaseThemes.Red )
        end
    end

    self.confirmPanel = self:CreateStep( 3, BRICKS_SERVER.Func.L( "unboxingConfirmation" ) )

    local slotTall = self.popoutTall-self.closeButton:GetTall()-Scale(25)-self.topBar:GetTall()-Scale(50)-((#self.stepPanels-1)*Scale(40))-((#self.stepPanels-1)*Scale(5))-Scale(40)-Scale(50)-Scale(5)

    local confirmSlot = vgui.Create( "bricks_server_unboxingmenu_itemslot_x", self.confirmPanel )
    confirmSlot:SetSize( slotTall/1.2, slotTall )
    confirmSlot:SetPos( Scale(25), Scale(40)+Scale(25) )
    confirmSlot:SetAlwaysHovered(true)

    local confirmRightPanel = vgui.Create( "DPanel", self.confirmPanel )
    confirmRightPanel:Dock( FILL )
    confirmRightPanel:DockMargin( confirmSlot:GetWide()+Scale(50), Scale(25), Scale(25), Scale(25) )
    confirmRightPanel:DockPadding( 0, 25, 0, 0 )
    confirmRightPanel.Paint = function( self2, w, h )
        draw.RoundedBox( 4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 0, 75 ) )

        draw.SimpleText("Your Auction", "BRS_X_Unboxing_16", w/2, 0, BRICKS_SERVER.Func.GetTheme( 6 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
    end

    local rightPanelW = self.popoutWide-50-75-confirmSlot:GetWide()

    local confirmRightInfoBack = vgui.Create( "RichText", confirmRightPanel )
    confirmRightInfoBack:Dock(FILL)
    confirmRightInfoBack:SetPos( (rightPanelW/2)-(confirmRightInfoBack:GetWide()/2), ((slotTall-Scale(40))/2)-(confirmRightInfoBack:GetTall()/2) )
    confirmRightInfoBack.AddInfo = function( header, text )
        confirmRightInfoBack:InsertColorChange( 230, 228, 225, 255 )
        confirmRightInfoBack:AppendText( header .. ": " )
        confirmRightInfoBack:InsertColorChange( 151, 247, 152, 255 )
        confirmRightInfoBack:AppendText( text .. "\n" )
    end
    confirmRightInfoBack.PerformLayout = function(s)
        s:SetFontInternal("BRS_X_Unboxing_16")
    end

    confirmRightInfoBack.AddInfo( BRICKS_SERVER.Func.L( "unboxingStartingPrice" ), BRICKS_SERVER.UNBOXING.Func.FormatCurrency( self.itemPrice or 0 ) )
    confirmRightInfoBack.AddInfo( BRICKS_SERVER.Func.L( "unboxingAuctionDuration" ), BRICKS_SERVER.Func.FormatTime( self.auctionDuration or 0 ) )

    local submitButton = vgui.Create( "DButton", confirmRightPanel )
    submitButton:Dock( BOTTOM )
    submitButton:SetTall( Scale(40) )
    submitButton:SetText( "" )
    local alpha = 0
    submitButton.Paint = function( self2, w, h )
        if( not self2:IsDown() and self2:IsHovered() ) then
            alpha = math.Clamp( alpha+10, 0, 255 )
        else
            alpha = math.Clamp( alpha-10, 0, 255 )
        end

        draw.RoundedBoxEx( 4, 0, 0, w, h, BRICKS_SERVER.DEVCONFIG.BaseThemes.Green, false, false, true, true )

        surface.SetAlphaMultiplier( alpha/255 )
        draw.RoundedBoxEx( 4, 0, 0, w, h, BRICKS_SERVER.DEVCONFIG.BaseThemes.DarkGreen, false, false, true, true )
        surface.SetAlphaMultiplier( 1 )

        BRICKS_SERVER.Func.DrawClickCircle( self2, w, h, BRICKS_SERVER.DEVCONFIG.BaseThemes.DarkGreen, 8 )

        draw.SimpleText( BRICKS_SERVER.Func.L( "unboxingSubmitAuction" ), "BRS_X_Unboxing_16", w/2, h/2-1, BRICKS_SERVER.Func.GetTheme( 0 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
    end
    submitButton.DoClick = function()
        if( not self.slot ) then return end

        local isValid, errMessage = self:IsInfoValid()

        if( isValid ) then
            local slot = self.slot
            local selectedItem = self.selectedItem
            local itemAmount = self.itemAmount
            local itemPrice = self.itemPrice
            local auctionDuration = self.auctionDuration
            local instantBuy = self.instantBuy
            local instantBuyPrice = self.instantBuyPrice

            XeninUI:SimpleQuery("Submit Auction?", "Are you sure you want to list this item? It cannot be cancelled if someone bids on it.", "Yes", function()
                net.Start( "BRS.Net.SellUnboxingMarketplaceItem" )
                net.WriteUInt( slot, 8 )
                net.WriteString( selectedItem )
                net.WriteUInt( itemAmount, 16 )
                net.WriteDouble( itemPrice )
                net.WriteUInt( auctionDuration, 32 )
                if instantBuy and instantBuyPrice > 0 then
                    net.WriteDouble( instantBuyPrice )
                end
            net.SendToServer()
            end, "Cancel")

            self.popoutPanel.ClosePopout()
        else
            BRICKS_SERVER.Func.CreateTopNotification( errMessage, 3, BRICKS_SERVER.DEVCONFIG.BaseThemes.Red )
        end
    end

    self.confirmPanel.refresh = function()
        confirmSlot:FillPanel( self.selectedItem, (self.itemAmount or 1) )

        confirmRightInfoBack:SetTall( 0 )
        confirmRightInfoBack:SetText("")
        confirmRightInfoBack.AddInfo( BRICKS_SERVER.Func.L( "unboxingStartingPrice" ), BRICKS_SERVER.UNBOXING.Func.FormatCurrency( self.itemPrice or 0 ) )
        confirmRightInfoBack.AddInfo( BRICKS_SERVER.Func.L( "unboxingAuctionDuration" ), BRICKS_SERVER.Func.FormatTime( self.auctionDuration or 0 ) )
        confirmRightInfoBack.AddInfo( "Instant Buy Price", self.instantBuy and BRICKS_SERVER.UNBOXING.Func.FormatCurrency(self.instantBuyPrice) or "None" )
    end

    self:SetCurrentStep( 1 )
end

function PANEL:IsInfoValid()
    if( not self.selectedItem ) then return false, BRICKS_SERVER.Func.L( "unboxingNoItemSelected" ) end

    if( self.itemAmount > (LocalPlayer():GetUnboxingInventory()[self.selectedItem] or 1) ) then
        return false, BRICKS_SERVER.Func.L( "unboxingNotEnoughItem" )
    end

    if( self.itemPrice < BRICKS_SERVER.CONFIG.UNBOXING["Auction Minimum Starting Price"] or self.itemPrice > BRICKS_SERVER.CONFIG.UNBOXING["Auction Maximum Starting Price"] ) then
        return false, BRICKS_SERVER.Func.L( "unboxingStartingPriceTooLowHigh" )
    end

    if( self.auctionDuration < BRICKS_SERVER.CONFIG.UNBOXING["Auction Minimum Duration"] or self.auctionDuration > BRICKS_SERVER.CONFIG.UNBOXING["Auction Maximum Duration"] ) then
        return false, BRICKS_SERVER.Func.L( "unboxingDurationTooShortLong" )
    end

    return true
end

function PANEL:SetCurrentStep( num )
    if( self.currentStep ) then
        self.stepPanels[self.currentStep]:SizeTo( self.popoutWide-50, Scale(40), 0.2 )
        self.stepPanels[self.currentStep].header.DoAnim( false )
    end

    self.currentStep = num

    local stepTall = self.popoutTall-self.closeButton:GetTall()-Scale(25)-self.topBar:GetTall()-Scale(50)-((#self.stepPanels-1)*Scale(40))-((#self.stepPanels-1)*Scale(5))-Scale(5)
    self.stepPanels[num]:SizeTo( self.popoutWide-50, stepTall, 0.2 )
    self.stepPanels[num].header.DoAnim( true )

    if( self.stepPanels[num].refresh ) then
        self.stepPanels[num].refresh()
    end
end

local steps = {
    "Select an item",
    "Set the auction details",
    "Confirm the auction"
}

function PANEL:CreateStep( num, title )
    self.stepPanels[num] = vgui.Create( "DPanel", self.popoutPanel )
    self.stepPanels[num]:Dock( TOP )
    self.stepPanels[num]:DockMargin( Scale(25), 0, Scale(25), Scale(5) )
    self.stepPanels[num]:SetTall( Scale(40) )
    self.stepPanels[num].Paint = function( self2, w, h )
        draw.RoundedBox( 4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 1, 200 ) )
    end

    self.stepPanels[num].title = title

    self.stepPanels[num].header = vgui.Create( "DButton", self.stepPanels[num] )
    self.stepPanels[num].header:Dock( TOP )
    self.stepPanels[num].header:SetTall( self.stepPanels[num]:GetTall() )
    self.stepPanels[num].header:SetText( "" )
    local alpha = 0
    local arrow = Material( "bricks_server/down_16.png" )

    self.stepPanels[num].header.Paint = function( self2, w, h )
        local expanded = self.stepPanels[num]:GetTall() > Scale(40) + 1

        if( not self2:IsDown() and self2:IsHovered() ) then
            alpha = math.Clamp( alpha+5, 0, 150 )
        else
            alpha = math.Clamp( alpha-5, 0, 150 )
        end

        draw.RoundedBoxEx( 4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 0, 75 ), true, true, not expanded, not expanded )

        surface.SetAlphaMultiplier( alpha/255 )
        draw.RoundedBoxEx( 4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 0 ), true, true, not expanded, not expanded )
        surface.SetAlphaMultiplier( 1 )

        BRICKS_SERVER.Func.DrawClickCircle( self2, w, h, BRICKS_SERVER.Func.GetTheme( 0 ), 8 )

        draw.SimpleText( num .. ": " .. steps[num], "BRS_X_Unboxing_12", w/2, h/2-1, BRICKS_SERVER.Func.GetTheme( 6 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
    end
    self.stepPanels[num].header.DoAnim = function( expanding )
        local anim = self.stepPanels[num].header:NewAnimation( 0.2, 0, -1 )

        anim.Think = function( anim, pnl, fraction )
            if( expanding ) then
                self.stepPanels[num].header.textureRotation = (1-fraction)*-90
            else
                self.stepPanels[num].header.textureRotation = fraction*-90
            end
        end
    end
    self.stepPanels[num].header.DoClick = function()
        if( self.currentStep <= num ) then return end

        self:SetCurrentStep( num )
    end

    return self.stepPanels[num]
end

function PANEL:Paint( w, h )

end

vgui.Register( "bricks_server_unboxingmenu_marketplace_additem_x", PANEL, "DPanel" )

