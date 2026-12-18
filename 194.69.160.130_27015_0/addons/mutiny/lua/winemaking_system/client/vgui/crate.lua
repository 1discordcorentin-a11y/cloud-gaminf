-- oink.industries
-- lua source: addons/mutiny/lua/winemaking_system/client/vgui/crate.lua
local dCrate = false

function Winemaking:UpdateCrate( eCrate )
    if not IsValid( dCrate ) or not IsValid( eCrate ) then
        Winemaking:CloseCrate()
        return
    end

    if not IsValid( dCrate.eCrate ) or ( dCrate.eCrate ~= eCrate ) then
        return
    end

    if table.IsEmpty( Winemaking:GetInventory( eCrate ) ) then
        Winemaking:CloseCrate()
        return
    end

    Winemaking:OpenCrate( eCrate )
end

function Winemaking:OpenCrate( eCrate )
    if IsValid( dCrate ) then
        dCrate:Remove()
    end

    if not IsValid( eCrate ) or ( eCrate:GetClass() ~= "wms_crate" ) then
        return
    end

    local tItems = self:GetInventory( eCrate )
    if table.IsEmpty( tItems ) then
        return
    end

    local iMargin, iRoundness = TLib:ScaleVGUI()

    local iItemCount = 0
    for iItem, iAmount in pairs( tItems ) do
        iItemCount = ( iItemCount + iAmount )
    end

    local tCol0 = TLib:C( 0 )
    local tCol1 = TLib:C( 1 )
    local tCol2 = TLib:C( 2 )
    local tCol5 = TLib:C( 5 )

    dCrate = vgui.Create( "TLFrame" )
    dCrate:SetSize( math.ceil( ScrH() * .7 ), math.ceil( ScrH() * .4 ) )
    dCrate:SetHeader( self:L( "Crate" ), string.format( self:L( "ContainsItems" ), iItemCount ) )
    dCrate:Center()
    dCrate:SetBgBlur( false )
    dCrate:MakePopup()
    dCrate.eCrate = eCrate

    function dCrate:OnRemove()
        hook.Remove( "PreDrawHalos", "Winemaking_PreDrawHalos_Crate" )
    end

    local iHeaderH = dCrate.dHeader:GetTall()

    function dCrate:InspectItem( iID, iAmount )
        if not iID or not Winemaking.Item[ iID ] or not IsValid( self.dInspector ) then
            return
        end

        local dInspector = self.dInspector
        local tItem = Winemaking.Item[ iID ]

        dInspector.iID = iID
        dInspector.sName = ( tItem.name or "" )
        dInspector.iAmount = ( iAmount or 1 )

        if not tItem.model then
            dInspector:Clear()
            return
        end

        if IsValid( dInspector.dModel ) then
            local _, iY = dInspector.dModel:GetPos()
            dInspector.dModel:MoveTo( dInspector:GetWide(), iY, .2, 0, .5, function()
                if IsValid( dInspector.dModel ) then
                    dInspector.dModel:Remove()

                    dInspector.dModel = vgui.Create( "WMSModelPanel", dInspector )
                    dInspector.dModel:SetSize( ( dInspector:GetTall() * .8 ), ( dInspector:GetTall() * .8 ) )
                    dInspector.dModel:SetPos( -dInspector.dModel:GetWide(), ( dInspector:GetTall() - dInspector.dModel:GetTall() ) * .9 )
                    dInspector.dModel:MoveTo( ( ( dInspector:GetWide() - dInspector.dModel:GetWide() ) * .5 ), ( dInspector:GetTall() - dInspector.dModel:GetTall() ) * .9, .2, 0, .5 )
                    dInspector.dModel:SetModel( tItem.model )
                    dInspector.dModel:AdjustModelPos()
                end
            end )

            return
        end

        dInspector.dModel = vgui.Create( "WMSModelPanel", dInspector )
        dInspector.dModel:SetSize( ( dInspector:GetTall() * .9 ), ( dInspector:GetTall() * .9 ) )
        dInspector.dModel:SetPos( -dInspector.dModel:GetWide(), ( dInspector:GetTall() - dInspector.dModel:GetTall() ) * .9 )
        dInspector.dModel:MoveTo( ( ( dInspector:GetWide() - dInspector.dModel:GetWide() ) * .5 ), ( dInspector:GetTall() - dInspector.dModel:GetTall() ) * .9, .2, 0, .5 )
        dInspector.dModel:SetModel( tItem.model )
        dInspector.dModel:AdjustModelPos()
    end

    local dItems = vgui.Create( "TLScroll", dCrate )
    dItems:SetSize( ( dCrate:GetWide() * .55 ), dCrate:GetTall() - iHeaderH - ( iMargin * 2 ) )
    dItems:SetPos( iMargin, ( iHeaderH + iMargin ) )

    local iFirstItem = false
    local iLongestW = 0
    local iBtnHeight = math.ceil( dCrate:GetTall() * .08 )

    local iMaxItems = table.Count( self.Item )
    local dSelectedItem = false

    for k, v in pairs( tItems ) do
        if not iFirstItem then
            iFirstItem = k
        end

        local dItem = dItems:Add( "TLButton" )
        dItem:SetSize( dItems:GetWide(), ( dItems:GetTall() / iMaxItems ) )
        dItem:Dock( TOP )
        dItem:DockMargin( 0, 0, 0, ( iMargin * .5 ) )
        dItem:SetText( Winemaking.Item[ k ].name or "" )
        dItem:SetContentAlignment( 4 )
        dItem:SetFont( "TLib.Standard" )
        dItem:SetTitleColor( tCol2 )
        dItem:SetBgColor( tCol0 )
        dItem:SetBgHoverColor( tCol1 )
        dItem.iID = k

        if not dSelectedItem then
            dSelectedItem = dItem
        end

        surface.SetFont( "TLib.Small" )
        local sText = ( "x" .. v )
        local iTextW, iTextH = surface.GetTextSize( sText )

        iTextW = ( iTextW + ( iMargin * 2 ) )
        iTextH = ( iTextH  )

        if ( iTextW > iLongestW ) then
            iLongestW = iTextW
        end

        local iCount = ( Winemaking:GetItemCount( nil, k ) or 0 )
        local iMax = ( Winemaking:GetItemLimit( k ) or 0 )

        local iOffset = 0

        function dItem:PaintOver( iW, iH )
            if self.Hovered then
                iOffset = iMargin
                self:SetTextInset( iLongestW + iMargin + iOffset, 0 )
                surface.SetDrawColor( tCol2 )
            else
                iOffset = 0
                self:SetTextInset( iLongestW + iMargin, 0 )
                surface.SetDrawColor( tCol1 )
            end

            local tTextCol = self:GetTextColor()

            surface.DrawRect( iOffset, ( ( iH - iTextH ) * .5 ), iLongestW, iTextH )
            draw.SimpleText( sText, "TLib.Small", iOffset + ( iLongestW * .5 ), ( iH * .5 ), tTextCol, 1, 1 )

            surface.SetDrawColor( tCol1 )
            surface.DrawLine( 0, ( iH - 1 ), iW, ( iH - 1 ) )

            draw.SimpleText( iCount .. "/" .. iMax, "TLib.Small", iW - iOffset, ( iH * .5 ), tTextCol, 2, 1 )
        end

        function dItem:DoClick()
            if ( dSelectedItem ~= self ) then
                dSelectedItem = self

                dItems:ScrollToChild( self )
                dCrate:InspectItem( k, v )
            end
        end
    end

    dItems:AlignContents( 0 )

    local dActions = vgui.Create( "TLScroll", dCrate )
    dActions:SetSize( dCrate:GetWide() - dItems:GetWide() - ( iMargin * 3 ), 0 )
    dActions:SetPos( dItems:GetWide() + ( iMargin * 2 ), dCrate:GetTall() - dActions:GetTall() - iMargin )

    function dActions:OnRemove()
        if IsValid( self.dToast ) then
            self.dToast:Remove()
        end
    end

    dCrate.dActions = dActions

    local tButtons = {
        [ 1 ] = { name = self:L( "Drop" ), func = function()
            if not dCrate.dInspector.iID then
                return
            end

            net.Start( "WinemakingSystemNW" )
                net.WriteUInt( 9, 4 )
                net.WriteEntity( eCrate )
                net.WriteUInt( dCrate.dInspector.iID, 4 )
            net.SendToServer()

            if IsValid( dCrate ) then
                dCrate:Remove()
            end
        end },
        [ 2 ] = { name = self:L( "Destroy" ), color = TLib:C( 4 ), func = function()
            if not dCrate.dInspector.iID then
                return
            end

            dActions.dToast = vgui.Create( "TLToast" )
            local dToast = dActions.dToast

            dToast:SetWide( ScrH() * .4 )
            dToast:MakePopup()
            dToast:SetBgBlur( true )
            dToast:SetHeader( string.format( self:L( "DestroyItem" ), dCrate.dInspector.sName  ), nil, "TLib.Big" )

            dToast:AddChoice( self:L( "DestroyOne" ), function( dChoice )
                if not IsValid( eCrate ) or not IsValid( dCrate ) or not dCrate.dInspector.iID then
                    return
                end

                if IsValid( dToast.dClose ) then
                    dToast.dClose:DoClickInternal()
                end

                net.Start( "WinemakingSystemNW" )
                    net.WriteUInt( 8, 4 )
                    net.WriteEntity( eCrate )
                    net.WriteUInt( dCrate.dInspector.iID, 4 )
                    net.WriteUInt( 1, 6 )
                net.SendToServer()
            end )
            dToast:AddChoice( self:L( "DestroyAll" ), function( dChoice )
                if not IsValid( eCrate ) or not IsValid( dCrate ) or not dCrate.dInspector.iID then
                    return
                end

                if IsValid( dToast.dClose ) then
                    dToast.dClose:DoClickInternal()
                end

                net.Start( "WinemakingSystemNW" )
                    net.WriteUInt( 8, 4 )
                    net.WriteEntity( eCrate )
                    net.WriteUInt( dCrate.dInspector.iID, 4 )
                    net.WriteUInt( tItems[ dCrate.dInspector.iID ], 6 )
                net.SendToServer()
            end )

            dToast:Center()
        end }
    }

    for k, v in pairs( tButtons ) do
        local dBtn = dActions:Add( "TLButton" )
        dBtn:SetSize( dActions:GetWide(), iBtnHeight )
        dBtn:SetText( v.name )
        dBtn:SetTitleColor( tCol5 )
        if v.color then
            dBtn:SetBgColor( v.color )
            dBtn:SetBgHoverColor( TLib:SetBrightness( v.color, 120 ) )
        else
            dBtn:SetBgColor( tCol1 )
        end

        function dBtn:DoClick()
            if IsValid( dActions ) and IsValid( dActions.dToast ) then
                dActions.dToast:Remove()
            end

            tButtons[ k ].func()
        end
    end

    function dCrate.dClose:DoClick()
        if IsValid( dActions ) and IsValid( dActions.dToast ) then
            dActions.dToast:Remove()
        end
    end

    dActions:SetTall( iBtnHeight * table.Count( tButtons ) + ( iMargin * .5 ) )
    dActions:AlignBottom( iMargin )
    dActions:AlignContents( ( iMargin * .5 ) )

    local dInspector = vgui.Create( "DPanel", dCrate )
    dInspector:SetSize( dCrate:GetWide() - dItems:GetWide() - ( iMargin * 3 ), dCrate:GetTall() - iHeaderH - dActions:GetTall() - ( iMargin * 3 ) )
    dInspector:SetPos( dItems:GetWide() + ( iMargin * 2 ), ( iHeaderH + iMargin ) )

    dCrate.dInspector = dInspector

    function dInspector:Paint( iW, iH )
        surface.SetDrawColor( tCol1 )
        surface.DrawLine( 0, 0, 0, ( iH - 1 ) )
        surface.DrawLine( ( iW - 1 ), 0, ( iW - 1 ), ( iH - 1 ) )

        surface.SetMaterial( TLib.Mat[ 4 ] )
        surface.SetDrawColor( tCol0 )
        surface.DrawTexturedRect( 0, 0, iW, ( iH * .25 ) )

        surface.SetMaterial( TLib.Mat[ 3 ] )
        surface.DrawTexturedRect( 0, ( iH * .75 ), iW, ( iH * .25 ) )

        if self.sName then
            draw.SimpleText( self.sName, "TLib.Standard", iMargin, iMargin, tCol2, 0, 3 )
            draw.SimpleText( "x" .. self.iAmount, "TLib.Title", iMargin, ( iMargin * 3 ), tCol5, 0, 3 )
        end
    end

    if iFirstItem then
        dCrate:InspectItem( iFirstItem, tItems[ iFirstItem ] )
    end

    local tCrate = { eCrate }
    local tHaloCol = Color( 225, 245, 255 )

    hook.Add( "PreDrawHalos", "Winemaking_PreDrawHalos_Crate", function()
        if not IsValid( eCrate ) then
            hook.Remove( "PreDrawHalos", "Winemaking_PreDrawHalos_Crate" )
            return
        end

	    halo.Add( tCrate, tHaloCol, 2, 2, 2 )
    end )
end

function Winemaking:CloseCrate()
    hook.Remove( "PreDrawHalos", "Winemaking_PreDrawHalos_Crate" )

    if not IsValid( dCrate ) or not IsValid( dCrate.dClose ) then
        return
    end

    dCrate.dClose:DoClickInternal()
end

