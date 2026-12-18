-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/vgui/bricks_server_unboxingmenu_store_x.lua
local PANEL = {}

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

BRS_COMINGSOON = BRS_COMINGSOON or {}
BRS_COMINGSOON.WorkshopID = "3749463649"
BRS_COMINGSOON.Model = "models/roblox_assets/treasured_egg_of_the_wookong_jungle.mdl"
BRS_COMINGSOON.CategoryName = "Coming Soon"
BRS_COMINGSOON.ItemName = "Jungle Pet Collection"
BRS_COMINGSOON.ItemSubtitle = "Pet Egg"

function BRS_COMINGSOON.IsReady()
    return BRS_COMINGSOON.Mounted or util.IsValidModel( BRS_COMINGSOON.Model )
end

function BRS_COMINGSOON.Mount()
    if( BRS_COMINGSOON.Mounted ) then return end

    if( util.IsValidModel( BRS_COMINGSOON.Model ) ) then
        util.PrecacheModel( BRS_COMINGSOON.Model )
        BRS_COMINGSOON.Mounted = true
    end
end

function PANEL:Init()
    self.Sections = {}
end

function PANEL:CartWide()
    return Scale(384)
end

local subtitleCol = Color(175,175,175)
local notifCol = Color(207, 72, 72)
local gradMat = Material("vgui/gradient-l")
local COLOR_SHADOW = Color(0, 0, 0, 100)
local SHADOW_DISTANCE = 2

function PANEL:FillPanel()
    self.panelTall = self:GetTall()

    self.topBar = vgui.Create("XeninUI.Panel", self)
    self.topBar.PerformLayout = function(s, w, h)
        s.cartButton:SetPos(Scale(10), Scale(10))
        s.cartButton:SetSize(Scale(40), Scale(40))
    end

    self.topBar.Paint = function(s, w, h)

    end

    self.topBar.cartButton = vgui.Create( "DButton", self.topBar )
    local cartButton = self.topBar.cartButton
    cartButton:SetText( "" )
    local Alpha = 0
    local inboxMat = Material( "bricks_server/unboxing_cart.png" )
    cartButton.Paint = function( self2, w, h )
        if ( self2:IsDown() ) then
            Alpha = 0
        else
            Alpha = math.Approach( Alpha, self2:IsHovered() and 35 or 0, FrameTime() * 300 )
        end

        draw.RoundedBox( 8, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 1 ) )
        surface.SetAlphaMultiplier( Alpha / 255 )
        draw.RoundedBox( 8, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 0 ) )
        surface.SetAlphaMultiplier( 1 )

        surface.SetDrawColor( BRICKS_SERVER.Func.GetTheme( 3 ) )
        surface.SetMaterial( inboxMat )
        local iconSize = Scale(24)
        surface.DrawTexturedRect((w / 2) - (iconSize / 2), (h / 2) - (iconSize / 2), iconSize, iconSize)
    end

    cartButton.DoClick = function(s)
        if ( IsValid( cartButton.CartPanel ) ) then
            cartButton.CartPanel:SizeTo( 0, 0, 0.1, 0, -1, function()
                cartButton.CartPanel:Remove()
            end )
            return
        end

        local cartSlotTall = Scale(50)
        local triangleSizeH = Scale(10)
        local bottomBarH = Scale(60)

        local buttonX, buttonY = s:GetSize()

        cartButton.CartPanel = vgui.Create( "DPanel", self )
        local cartPanelHeight = Scale(40) + triangleSizeH + bottomBarH + (5 * cartSlotTall)
        cartButton.CartPanel:SizeTo( self:CartWide(), cartPanelHeight, 0.2, 0, -1, function()
            cartButton.CartPanel:SetPos( buttonX, buttonY)
        end )

        cartButton.CartPanel:SetPos( buttonX, buttonY)
        local subtitleCol = subtitleCol
        local backCol = Color(
            BRICKS_SERVER.Func.GetTheme( 2 ).r,
            BRICKS_SERVER.Func.GetTheme( 2 ).g,
            BRICKS_SERVER.Func.GetTheme( 2 ).b
        )
        local backCenterCol = Color(
            backCol.r * 0.75,
            backCol.g * 0.75,
            backCol.b * 0.75
        )
        cartButton.CartPanel.Paint = function( self2, w, h )
            local x, y = self2:LocalToScreen( 0, 0 )

            draw.RoundedBox( 4, 0, triangleSizeH, w, h-triangleSizeH, backCenterCol)

            draw.RoundedBoxEx( 4, 0, triangleSizeH, w, Scale(40), backCol, true, true, false, false )

            draw.SimpleText( BRICKS_SERVER.Func.L( "unboxingCart" ), "BRS_X_Unboxing_12", w / 2, Scale(25), BRICKS_SERVER.Func.GetTheme( 6 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
            draw.SimpleText( "Review your purchase", "BRS_X_Unboxing_10", w / 2, Scale(40), subtitleCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )

            local mouseX, mouseY = gui.MousePos()
            if (mouseX < x or mouseX > x + w or mouseY < y or mouseY > y + h) and input.IsMouseDown(MOUSE_LEFT) then
                cartButton:DoClick()
            end
        end
        cartButton.CartPanel.Think = function( self2 )
            if ( not IsValid( cartButton ) ) then
                self2:Remove()
            end
        end
        cartButton.CartPanel.OnSizeChanged = function( self2 )
            self2:SetPos( buttonX, buttonY )
        end

        local fonts = {
            "BRS_X_Unboxing_20",
            "BRS_X_Unboxing_19",
            "BRS_X_Unboxing_18",
            "BRS_X_Unboxing_17",
            "BRS_X_Unboxing_12"
        }

        local function getFont( width, text )
            for k, v in ipairs( fonts ) do
                surface.SetFont( v )
                local textX = surface.GetTextSize( text )

                if ( textX <= width ) then
                    return v
                end
            end

            return fonts[#fonts]
        end

        local cartTotalW = self:CartWide()*0.75-20

        local cartBottomBar = vgui.Create( "DPanel", cartButton.CartPanel )
        cartBottomBar:Dock( BOTTOM )
        cartBottomBar:SetTall( bottomBarH )
        local totalCosts = {}
        cartBottomBar.Paint = function( self2, w, h )
            draw.RoundedBoxEx( 8, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 3 ), false, false, true, true )

            local costString = ""
            for k, v in pairs( totalCosts ) do
                if ( costString == "" ) then
                    costString = BRICKS_SERVER.UNBOXING.Func.FormatCurrency( v, k )
                else
                    costString = costString .. ", " .. BRICKS_SERVER.UNBOXING.Func.FormatCurrency( v, k )
                end
            end

            local finalString
            if (costString == "") then
                finalString = "Begin shopping to see your total here."
            else
                finalString = BRICKS_SERVER.Func.L( "unboxingCartTotal", costString )
            end
            draw.SimpleText( finalString, getFont( cartTotalW, finalString ), w / 2, h / 4, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
        end

        surface.SetFont( "BRICKS_SERVER_Font23" )
        local textX = surface.GetTextSize( BRICKS_SERVER.Func.L( "unboxingPurchase" ) )

        local cartCheckoutButton = vgui.Create( "DButton", cartBottomBar )
        cartCheckoutButton:Dock( BOTTOM )
        cartCheckoutButton:DockMargin( Scale(8), Scale(8), Scale(8), Scale(8) )
        cartCheckoutButton:SetWide( textX + Scale(30) )
        cartCheckoutButton:SetText( "" )
        local alpha = 0
        cartCheckoutButton.Paint = function( self2, w, h )

            local noItems = table.Count( BRS_UNBOXING_CART or {} ) <= 0

            draw.RoundedBox( 8, 0, 0, w, h, noItems and BRICKS_SERVER.DEVCONFIG.BaseThemes.Red or BRICKS_SERVER.DEVCONFIG.BaseThemes.Green )

            alpha = math.Approach(alpha, (not self2:IsDown() and self2:IsHovered()) and 200 or 0, FrameTime() * 600)

            surface.SetAlphaMultiplier( alpha / 255 )
            draw.RoundedBox( 8, 0, 0, w, h, BRICKS_SERVER.DEVCONFIG.BaseThemes.DarkGreen )
            surface.SetAlphaMultiplier( 1 )

            BRICKS_SERVER.Func.DrawClickCircle( self2, w, h, BRICKS_SERVER.DEVCONFIG.BaseThemes.DarkGreen, 8 )

            draw.SimpleText( BRICKS_SERVER.Func.L( "unboxingPurchase" ), "BRS_X_Unboxing_16", w / 2, h / 2 - Scale(1), BRICKS_SERVER.Func.GetTheme( 0 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
        end
        cartCheckoutButton.DoClick = function()
            if ( not BRS_UNBOXING_CART or table.Count( BRS_UNBOXING_CART ) <= 0 ) then
                BRICKS_SERVER.Func.CreateTopNotification( BRICKS_SERVER.Func.L( "unboxingCartEmpty" ), 3, BRICKS_SERVER.DEVCONFIG.BaseThemes.Red )
                return
            end

            for k, v in pairs( totalCosts ) do
                if ( not BRICKS_SERVER.UNBOXING.Func.CanAffordCurrency( LocalPlayer(), v, k ) ) then
                    BRICKS_SERVER.Func.CreateTopNotification( BRICKS_SERVER.Func.L( "unboxingCartCantAfford" ), 3, BRICKS_SERVER.DEVCONFIG.BaseThemes.Red )
                    return
                end
            end

            local checkoutPairs = {}
            for k, v in pairs( BRS_UNBOXING_CART ) do
                v = math.Clamp( math.floor( tonumber( v ) or 0 ), 0, 5000 )
                while ( v > 0 and #checkoutPairs < 255 ) do
                    local chunk = math.min( v, 255 )
                    checkoutPairs[ #checkoutPairs + 1 ] = { k, chunk }
                    v = v - chunk
                end
                if ( #checkoutPairs >= 255 ) then break end
            end

            if ( #checkoutPairs < 1 ) then return end

            net.Start( "BRS.Net.PurchaseShopUnboxingItems" )
                net.WriteUInt( #checkoutPairs, 8 )

                for _, pairData in ipairs( checkoutPairs ) do
                    net.WriteUInt( pairData[ 1 ], 16 )
                    net.WriteUInt( pairData[ 2 ], 8 )
                end
            net.SendToServer()
        end

        cartTotalW = cartTotalW-cartCheckoutButton:GetWide()

        local cartScroll = vgui.Create( "bricks_server_scrollpanel_bar", cartButton.CartPanel )
        cartScroll:Dock( FILL )
        cartScroll:DockMargin( 0, Scale(40) + triangleSizeH, 0, 0 )
        cartScroll:SetBarBackColor( BRICKS_SERVER.Func.GetTheme( 1 ) )
        cartScroll:GetVBar():SetRounded( 0 )

        local function recalcTotals()
            totalCosts = {}

            for k, v in pairs( BRS_UNBOXING_CART or {} ) do
                local shopItemTable = BRICKS_SERVER.CONFIG.UNBOXING.Store.Items[k]
                if ( not shopItemTable or not shopItemTable.GlobalKey ) then continue end

                local currency = shopItemTable.Currency or BRICKS_SERVER.UNBOXING.LUACFG.DefaultCurrency
                local salePrice = BRICKS_SERVER.UNBOXING.Func.GetSalePrice(shopItemTable.Price or 0, shopItemTable.GlobalKey)
                totalCosts[currency] = (totalCosts[currency] or 0) + (salePrice * v)
            end
        end

        function cartButton.RefreshShoppingCartPanel()
            if ( not IsValid( cartScroll ) ) then return end

            local scrollPos = cartScroll:GetVBar():GetScroll()

            cartScroll:Clear()

            totalCosts = {}

            local itemCount = 0
            local totalItems = 0

            for k, v in pairs( BRS_UNBOXING_CART or {} ) do
                if BRICKS_SERVER.CONFIG.UNBOXING.Store.Items[k] then
                    totalItems = totalItems + 1
                end
            end

            for k, v in pairs( BRS_UNBOXING_CART or {} ) do
                local shopItemTable = BRICKS_SERVER.CONFIG.UNBOXING.Store.Items[k] or {}

                if ( not shopItemTable.GlobalKey ) then continue end

                local itemTable, _, ctype = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey( shopItemTable.GlobalKey )

                local itemTypeStr = ctype:sub(1,1) .. string.lower(ctype:sub(2))

                local rarity = BRICKS_SERVER.Func.GetRarityInfo( itemTable.Rarity or "" )
                local rarityColor = BRICKS_SERVER.Func.GetRarityColor(rarity)

                if ( not itemTable ) then
                    BRS_UNBOXING_CART[k] = nil
                    continue
                end

                local currency = shopItemTable.Currency or BRICKS_SERVER.UNBOXING.LUACFG.DefaultCurrency
                local basePrice = shopItemTable.Price or 0
                local salePrice = BRICKS_SERVER.UNBOXING.Func.GetSalePrice(basePrice, shopItemTable.GlobalKey)
                totalCosts[currency] = (totalCosts[currency] or 0) + (salePrice * v)

                itemCount = itemCount + 1
                local cartEntryQuantity
                local currentItemPos = itemCount

                local cartEntry = vgui.Create( "XeninUI.Panel", cartScroll )
                cartEntry:Dock( TOP )
                cartEntry:SetTall( cartSlotTall )
                cartEntry.Paint = function(self2, w, h)
                    if (currentItemPos % 2 == 0) then
                        surface.SetDrawColor(BRICKS_SERVER.Func.GetTheme(1))
                        surface.DrawRect(0, 0, w, h)
                    end

                    draw.RoundedBox(2, Scale(4), Scale(4), Scale(5), h - Scale(4), rarityColor or color_white)

                    surface.SetMaterial(gradMat)
                    surface.SetDrawColor(ColorAlpha(rarityColor or color_white, 50))
                    surface.DrawTexturedRect(Scale(4), Scale(4), w-Scale(8), h-Scale(4))

                    draw.SimpleText(itemTable.Name or BRICKS_SERVER.Func.L("unknown"), "BRS_X_Unboxing_12", Scale(16), h / 3, Color(BRICKS_SERVER.Func.GetTheme(6).r, BRICKS_SERVER.Func.GetTheme(6).g, BRICKS_SERVER.Func.GetTheme(6).b, 150), 0, TEXT_ALIGN_CENTER)

                    draw.SimpleText(BRICKS_SERVER.UNBOXING.Func.FormatCurrency(salePrice * (BRS_UNBOXING_CART[k] or 0), currency), "BRS_X_Unboxing_12", w - Scale(100), h / 2, Color(BRICKS_SERVER.Func.GetTheme(6).r, BRICKS_SERVER.Func.GetTheme(6).g, BRICKS_SERVER.Func.GetTheme(6).b, 150), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

                    draw.SimpleText(itemTypeStr, "BRS_X_Unboxing_10", Scale(16), h / 3 + Scale(16), Color(BRICKS_SERVER.Func.GetTheme(6).r, BRICKS_SERVER.Func.GetTheme(6).g, BRICKS_SERVER.Func.GetTheme(6).b, 75), 0, TEXT_ALIGN_CENTER)
                end
                cartEntry.PerformLayout = function(s,w,h)
                    if (not IsValid(cartEntryQuantity)) then return end

                    cartEntryQuantity:SetPos(w - Scale(90), h / 2 - Scale(10))
                    cartEntryQuantity:SetSize(Scale(80), Scale(20))
                end

                local qMinus, qNumber, qPlus
                cartEntryQuantity = vgui.Create("XeninUI.Panel", cartEntry)
                cartEntryQuantity:SetSize(Scale(80), Scale(20))
                cartEntryQuantity:SetPos(cartEntry:GetWide() - Scale(90), cartEntry:GetTall() / 2 - Scale(10))
                cartEntryQuantity.PerformLayout = function(s,w,h)
                    if (not IsValid(qPlus)) then return end

                    qMinus:SetPos(0, 0)
                    qMinus:SetSize(Scale(20), Scale(20))

                    qNumber:SetPos(Scale(20), 0)
                    qNumber:SetSize(Scale(40), Scale(20))

                    qPlus:SetPos(Scale(60), 0)
                    qPlus:SetSize(Scale(20), Scale(20))
                end

                qMinus = vgui.Create("DButton", cartEntryQuantity)
                qMinus:SetText("")
                qMinus:SetDoubleClickingEnabled(false)
                qMinus.Paint = function(self2, w, h)
                    local drawX = false

                    if ((BRS_UNBOXING_CART[k] or 0) <= 1) then
                        drawX = true
                    end

                    draw.RoundedBoxEx(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(drawX and 5 or 2), true, false, true, false)

                    draw.SimpleText(drawX and "X" or "-", "BRS_X_Unboxing_16", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                end

                qNumber = vgui.Create("DTextEntry", cartEntryQuantity)
                qNumber:SetFont("BRS_X_Unboxing_16")
                qNumber:SetDrawLanguageID(false)
                qNumber:SetNumeric(true)
                qNumber:SetValue(v)
                qNumber:SetUpdateOnType(false)
                qNumber.Paint = function(self2, w, h)
                    surface.SetDrawColor(BRICKS_SERVER.Func.GetTheme(3))
                    surface.DrawRect(0, 0, w, h)

                    if not self2:HasFocus() then
                        draw.SimpleText(self2:GetValue(), "BRS_X_Unboxing_16", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                        return
                    end

                    self2:DrawTextEntryText(color_white, BRICKS_SERVER.Func.GetTheme(4), color_white)
                end

                qNumber.OnLoseFocus = function(self2)
                    local newValue = tonumber(self2:GetValue()) or 1
                    newValue = math.Clamp(math.floor(newValue), 1, 5000)

                    BRS_UNBOXING_CART[k] = newValue
                    self2:SetValue(newValue)

                    recalcTotals()
                end

                qNumber.OnEnter = function(self2)
                    self2:OnLoseFocus()
                end

                qPlus = vgui.Create("DButton", cartEntryQuantity)
                qPlus:SetText("")
                qPlus:SetDoubleClickingEnabled(false)
                qPlus.Paint = function(self2, w, h)
                    draw.RoundedBoxEx(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2), false, true, false, true)
                    draw.SimpleText("+", "BRS_X_Unboxing_16", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                end

                qMinus.DoClick = function()
                    if ((BRS_UNBOXING_CART[k] or 0) <= 1) then
                        BRS_UNBOXING_CART[k] = nil
                        cartButton.RefreshShoppingCartPanel()
                        return
                    end

                    BRS_UNBOXING_CART[k] = BRS_UNBOXING_CART[k] - 1

                    if IsValid(qNumber) then
                        qNumber:SetValue(BRS_UNBOXING_CART[k])
                    end

                    recalcTotals()
                end

                qPlus.DoClick = function()
                    BRS_UNBOXING_CART[k] = math.min(BRS_UNBOXING_CART[k] + 1, 5000)

                    if IsValid(qNumber) then
                        qNumber:SetValue(BRS_UNBOXING_CART[k])
                    end

                    recalcTotals()
                end
            end

            timer.Simple(0, function()
                if IsValid(cartScroll) then
                    cartScroll:GetVBar():SetScroll(scrollPos)
                end
            end)
        end
        cartButton.RefreshShoppingCartPanel()
    end

    cartButton.PaintOver = function(s,w,h)
        local count = table.Count(BRS_UNBOXING_CART or {})
        if (count <= 0) then return end

        surface.SetFont("BRS_X_Unboxing_12")
        local tw, th = surface.GetTextSize(count)
        local badgeH = math.max(Scale(12), th)
        local badgeW = math.max(badgeH, tw + Scale(6))
        local bx, by = w - badgeW, h - badgeH
        draw.RoundedBox(4, bx, by, badgeW, badgeH, notifCol )
        draw.SimpleText( count, "BRS_X_Unboxing_12", bx + badgeW / 2, by + badgeH / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    function self:RefreshShoppingCart()
        if ( cartButton.RefreshShoppingCartPanel ) then
            cartButton.RefreshShoppingCartPanel()
        end
    end
    self:RefreshShoppingCart()

    hook.Add( "BRS.Hooks.RefreshUnboxingCart", self, function()
        self:RefreshShoppingCart()

        if ( IsValid( cartButton ) and IsValid( cartButton.CartPanel ) ) then
            cartButton.CartPanel:SizeTo( 0, 0, 0.2, 0, -1, function()
                cartButton.CartPanel:Remove()
            end )
        end
    end )

    self:CreateSaleBanner()

    hook.Add( "BRS.Hooks.ConfigReceived", self, function()
        self:RefreshStore()
    end )

    self.scrollPanel = vgui.Create( "XeninUI.ScrollPanel", self )
    self.scrollPanel.Paint = function( self, w, h ) end
    self.scrollPanel.PerformLayout = function(s,w,h)
        local y = 0

        for _, section in ipairs(self.Sections) do
            section.Panel:SetWide(w)
            section.Panel:SetTall(section:GetSectionTall())
            section.Panel:SetPos(0, y)

            y = y + section.Panel:GetTall() + Scale(16)
        end
    end

    self.scrollPanelWide = self.panelWide-50-20

    self:RefreshStore()
end

function PANEL:AddSection(name, color, titleColor, slotWide, starred)
    local section = {
        Contents = {}
    }

    slotWide = slotWide or Scale(150)

    local SECTION_PAD = Scale(12)
    local SECTION_GAP = Scale(8)

    section.Panel = self.scrollPanel:Add("XeninUI.Panel")
    section.Panel.PerformLayout = function(s,w,h)
        if (not IsValid(section.Title)) then return end

        local th = draw.GetFontHeight("BRS_X_Unboxing_20")

        section.Title:SetPos(SECTION_PAD + (starred and th + Scale(6) or 0), Scale(8))
        section.Title:SetSize(w - SECTION_PAD * 2, th)

        local contentY = Scale(8) + th + SECTION_GAP
        section.Content:SetPos(SECTION_PAD, contentY)
        section.Content:SetSize(w - SECTION_PAD * 2, h - contentY)
    end

    section.Panel.Paint = function(s,w,h)
        draw.RoundedBoxEx(4, 0, 0, 4, h, color, true, false, true, false)

        surface.SetMaterial(gradMat)
        surface.SetDrawColor(color)
        surface.DrawTexturedRect(4, 0, w-8, h)

        draw.RoundedBoxEx(4, 4, 0, w-8, h, ColorAlpha(XeninUI.Theme.Background, 200), false, true, false, true)

        if starred then
            local star = MutinyHalloween and MutinyHalloween.StarMat and MutinyHalloween.StarMat()
            if star then
                local th = draw.GetFontHeight("BRS_X_Unboxing_20")
                surface.SetMaterial(star)
                surface.SetDrawColor(color)
                surface.DrawTexturedRect(SECTION_PAD, Scale(8), th, th)
            end
        end
    end

    section.Title = section.Panel:Add("DLabel")
    section.Title:SetText(name)
    section.Title:SetFont("BRS_X_Unboxing_20")
    section.Title:SetTextColor(titleColor or color_white)
    section.Title:SetContentAlignment(4)

    function section.AddItemToCart(itemKey)
        self:AddToCart(itemKey)
    end

    section.Content = section.Panel:Add("XeninUI.Panel")
    section.Content.PerformLayout = function(s,w,h)
        local cols = math.max(1, math.floor((w + SECTION_GAP) / (slotWide + SECTION_GAP)))
        local cardW = math.floor((w - (cols - 1) * SECTION_GAP) / cols)
        local cardTall = cardW * 1.45

        for i, panel in ipairs(s:GetChildren()) do
            local col = (i - 1) % cols
            local row = math.floor((i - 1) / cols)

            panel:SetSize(cardW, cardTall)
            panel:SetPos(col * (cardW + SECTION_GAP), row * (cardTall + SECTION_GAP))
        end
    end

    function section.AddItem(storeKey, price)
        local item = BRICKS_SERVER.CONFIG.UNBOXING.Store.Items[storeKey]

        if (not item) then return end

        local itemGlobalKey = item.GlobalKey

        if (not BRICKS_SERVER.UNBOXING.Func.IsStoreItemListed(storeKey)) then return end

        local slot = section.Content:Add("bricks_server_unboxingmenu_itemslot_x")
        slot:FillPanel(itemGlobalKey, 1, function()
            self:OpenStoreItem(storeKey)
        end)

        local salePrice, isOnSale = BRICKS_SERVER.UNBOXING.Func.GetSalePrice(price, itemGlobalKey)
        if isOnSale then
            slot:AddSaleTag(price, salePrice)
        elseif price < 101 then
            slot:AddTag((price).." Tokens")
        else
            slot:AddTag(BRICKS_SERVER.UNBOXING.Func.FormatCurrency(price or 0))
        end

        table.insert(section.Contents, slot)

        return slot
    end

    function section:GetSectionTall()
        local th = draw.GetFontHeight("BRS_X_Unboxing_20")
        local contentW = self.Panel:GetWide() - SECTION_PAD * 2
        local cols = math.max(1, math.floor((contentW + SECTION_GAP) / (slotWide + SECTION_GAP)))
        local cardW = math.floor((contentW - (cols - 1) * SECTION_GAP) / cols)
        local cardTall = cardW * 1.45
        local rows = math.ceil(math.max(1, #self.Contents) / cols)
        local gridH = rows * cardTall + (rows - 1) * SECTION_GAP

        return math.ceil(Scale(8) + th + SECTION_GAP + gridH + Scale(8))
    end

    table.insert(self.Sections, section)

    return section
end

function PANEL:AddToCart(storeKey)
    BRS_UNBOXING_CART = BRS_UNBOXING_CART or {}
    BRS_UNBOXING_CART[storeKey] = (BRS_UNBOXING_CART[storeKey] or 0) + 1
    self:RefreshShoppingCart()

    BRICKS_SERVER.Func.CreateTopNotification( BRICKS_SERVER.Func.L( "unboxingCartItemAdded" ), 3, BRICKS_SERVER.DEVCONFIG.BaseThemes.Green )
end

function PANEL:OpenStoreItem(storeKey)
    local item = BRICKS_SERVER.CONFIG.UNBOXING.Store.Items[storeKey]
    if (not item or not BRICKS_SERVER.UNBOXING.Func.IsStoreItemListed(storeKey)) then return end

    local _, itemKey, ctype = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(item.GlobalKey)
    if (ctype ~= "CASE" and ctype ~= "KEY") then
        self:AddToCart(storeKey)
        return
    end

    if (self:GetWide() <= 0 and IsValid(self:GetParent())) then
        self:GetParent():InvalidateLayout(true)
    end

    self.popoutPanel = vgui.Create((ctype == "CASE" and "bricks_server_unboxingmenu_caseview_popup_x") or "bricks_server_unboxingmenu_keyview_popup_x", self)
    self.popoutPanel:SetPos(0, 0)
    self.popoutPanel:SetSize(self:GetWide(), self:GetTall())
    self.popoutPanel:CreatePopout()
    self.popoutPanel:FillPanel(itemKey, function()
        self:AddToCart(storeKey)

        if (not IsValid(self.popoutPanel) or not IsValid(self.popoutPanel.popoutPanel)) then return end
        self.popoutPanel.popoutPanel.ClosePopout()
    end)
end

local function StoreOrder(a, b)
    if (a[2] ~= b[2]) then return a[2] < b[2] end
    if (a[3] ~= b[3]) then return a[3] < b[3] end
    return tostring(a[1]) < tostring(b[1])
end

local yellow = Color(255,255,0)
function PANEL:RefreshStore()
    self.scrollPanel:Clear()
    self.Sections = {}

    local storeConfig = BRICKS_SERVER.CONFIG.UNBOXING.Store
    local storeItemsConfig = storeConfig.Items

    local categories = {}

    local colors = {
        Color(0, 200, 0),
        Color(200, 0, 200),
        Color(0, 200, 200),
        Color(200, 100, 200),
    }

    local featuredSet = {}
    if istable(storeConfig.Featured) then
        local featured
        for _, fkey in ipairs(storeConfig.Featured) do
            local ftab = storeItemsConfig[fkey]
            if ftab then
                featuredSet[fkey] = true
                featured = featured or self:AddSection("Featured", Color(230, 130, 40), nil, math.max(MutinyUI.M(150), 120), true)
                featured.AddItem(fkey, ftab.Price)
            end
        end
    end

    local orderedCategories = {}
    for key, cat in pairs(storeConfig.Categories) do
        table.insert(orderedCategories, { key, tonumber(cat.SortOrder) or math.huge, 0 })
    end
    table.sort(orderedCategories, StoreOrder)

    local i = 1
    for _, entry in ipairs(orderedCategories) do
        local key = entry[1]
        local cat = storeConfig.Categories[key]
        if BRS_UNBOXING_HIDDEN_STORE_CATEGORIES[cat.Name] then continue end

        local section = self:AddSection(cat.Name, colors[i] or HSVToColor((i * 47) % 360, 0.7, 0.8), nil, math.max(MutinyUI.M(150), 120))

        categories[key] = section
        i = i + 1
    end

    local orderedItems = {}
    for itemStoreKey, storeTable in pairs(storeItemsConfig) do
        if (not categories[storeTable.Category]) then continue end

        table.insert(orderedItems, { itemStoreKey, tonumber(storeTable.SortOrder) or math.huge, tonumber(storeTable.Price) or 0 })
    end
    table.sort(orderedItems, StoreOrder)

    for _, entry in ipairs(orderedItems) do
        local storeTable = storeItemsConfig[entry[1]]
        categories[storeTable.Category].AddItem(entry[1], storeTable.Price)
    end

end

local SALE_GREEN = Color(44, 145, 75)
local SALE_GREEN_DARK = Color(22, 88, 44)
local SALE_SUBTITLE = Color(220, 241, 227)
local SALE_SHADOW = Color(0, 0, 0, 130)

function PANEL:CreateSaleBanner()
    if not BRS_UNBOXING_SALE_ENABLED then return end
    if IsValid(self.saleBanner) then return end

    local pct = math.Round((BRS_UNBOXING_SALE_DISCOUNT or 0.25) * 100)

    self.saleBanner = vgui.Create("XeninUI.Panel", self)
    self.saleBanner.Paint = function(s, w, h)
        draw.RoundedBox(6, 0, 0, w, h, SALE_GREEN)

        local sx, sy = s:LocalToScreen(0, 0)
        render.SetScissorRect(sx, sy, sx + w, sy + h, true)

        surface.SetMaterial(gradMat)
        surface.SetDrawColor(SALE_GREEN_DARK.r, SALE_GREEN_DARK.g, SALE_GREEN_DARK.b, 170)
        surface.DrawTexturedRectUV(0, 0, w, h, 1, 0, 0, 1)

        draw.NoTexture()
        local stripeW = Scale(26)
        local period = stripeW * 3
        local offset = (CurTime() * Scale(12)) % period
        surface.SetDrawColor(0, 0, 0, 32)
        local x = -h - period + offset
        while x < w do
            surface.DrawPoly({
                {x = x, y = h}, {x = x + h, y = 0},
                {x = x + h + stripeW, y = 0}, {x = x + stripeW, y = h},
            })
            x = x + period
        end

        render.SetScissorRect(0, 0, 0, 0, false)

        local pad = Scale(18)
        local sh = Scale(1)
        draw.SimpleText("Case Sale", "BRS_X_Unboxing_15B", pad + sh, h * 0.34 + sh, SALE_SHADOW, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("Case Sale", "BRS_X_Unboxing_15B", pad, h * 0.34, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("All cases are " .. pct .. "% off for a limited time. Vanguard Case not included.", "BRS_X_Unboxing_8", pad, h * 0.74, SALE_SUBTITLE, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local pctText = pct .. "% OFF"
        draw.SimpleText(pctText, "BRS_X_Unboxing_18B", w - pad + sh, h * 0.5 + sh, SALE_SHADOW, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        draw.SimpleText(pctText, "BRS_X_Unboxing_18B", w - pad, h * 0.5, color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
end

function PANEL:PerformLayout(w, h)
    if not IsValid(self.topBar) or not IsValid(self.scrollPanel) then return end
    self.topBar:SetPos(0, 0)
    self.topBar:SetSize(w, Scale(60))

    local contentY = Scale(60)
    if IsValid(self.saleBanner) then
        local bannerTall = Scale(64)
        self.saleBanner:SetPos(Scale(10), contentY)
        self.saleBanner:SetSize(w - Scale(20), bannerTall)
        contentY = contentY + bannerTall + Scale(10)
    end

    self.scrollPanel:SetPos(Scale(10), contentY)
    self.scrollPanel:SetSize(w-Scale(20), h - contentY - Scale(10))
end

local BRS_OldRefreshStore_X = PANEL.RefreshStore
function PANEL:RefreshStore( ... )
    BRS_OldRefreshStore_X( self, ... )
end

function PANEL:BRS_AddComingSoon()
    if( not IsValid( self.scrollPanel ) ) then return end

    BRS_COMINGSOON.Mount()

    if( BRS_COMINGSOON.IsReady() ) then
        hook.Remove( "BRS.Hooks.ComingSoonMounted", self )
    else
        hook.Add( "BRS.Hooks.ComingSoonMounted", self, function()
            if( IsValid( self ) ) then
                self:RefreshStore()
            end
        end )
    end

    local accent = (XeninUI and XeninUI.Theme and XeninUI.Theme.Purple) or Color( 150, 90, 220 )
    local ready = BRS_COMINGSOON.IsReady()

    local section = self:AddSection( BRS_COMINGSOON.CategoryName, accent, nil, math.max(MutinyUI.M(150), 120) )

    for i = #self.Sections, 1, -1 do
        if( self.Sections[i] == section ) then
            table.remove( self.Sections, i )
            break
        end
    end
    table.insert( self.Sections, 1, section )

    local slot = section.Content:Add( "DPanel" )
    slot:SetMouseInputEnabled( false )

    local mdlPanel
    if( ready ) then
        mdlPanel = vgui.Create( "DModelPanel", slot )
        mdlPanel:SetMouseInputEnabled( false )
        mdlPanel:SetModel( BRS_COMINGSOON.Model )
        mdlPanel:SetAmbientLight( Color( 235, 235, 235 ) )
        mdlPanel.brsFramed = false
        mdlPanel.LayoutEntity = function( s, ent )
            if( not IsValid( ent ) ) then return end

            if( not s.brsFramed ) then
                local mins, maxs = ent:GetRenderBounds()
                local dist = maxs:Distance( mins )

                if( dist > 0 ) then
                    local center = LerpVector( 0.5, mins, maxs )
                    s:SetLookAt( center )
                    s:SetCamPos( center + Vector( dist*0.5, dist*0.5, dist*0.2 ) )
                    s.brsFramed = true
                end
            end

            ent:SetAngles( Angle( 0, (RealTime() % 14.4)*25, 0 ) )
        end
    end

    slot.PerformLayout = function( s, w, h )
        if( IsValid( mdlPanel ) ) then
            local topY = h*0.20 + Scale( 25 )
            mdlPanel:SetPos( 0, topY )
            mdlPanel:SetSize( w, h-topY )
        end
    end

    slot.Paint = function( s, w, h )
        draw.RoundedBox( 4, 0, 0, w, h, Color( 49, 49, 49 ) )

        local textY = h*0.20
        draw.SimpleText( BRS_COMINGSOON.ItemSubtitle, "JobCreator:13", w/2, textY-2, accent, TEXT_ALIGN_CENTER, 0 )
        draw.SimpleText( BRS_COMINGSOON.ItemName, "JobCreator:16B", w/2, textY+2, BRICKS_SERVER.Func.GetTheme( 6, 220 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM )

        if( not ready ) then
            draw.SimpleText( "?", "JobCreator:18", w/2, h*0.62, BRICKS_SERVER.Func.GetTheme( 6, 60 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
        end

        surface.SetFont( "JobCreator:13" )
        local bt = "COMING SOON"
        local btw, bth = surface.GetTextSize( bt )
        local bw, bh = btw+Scale( 10 ), bth+Scale( 4 )
        draw.RoundedBox( 4, Scale( 6 ), Scale( 4 ), bw, bh, accent )
        draw.SimpleText( bt, "JobCreator:13", Scale( 6 )+bw/2, Scale( 4 )+bh/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
    end

    table.insert( section.Contents, slot )

    self.scrollPanel:InvalidateLayout( true )
end

vgui.Register( "bricks_server_unboxingmenu_store_x", PANEL, "XeninUI.Panel" )

PANEL = {}
