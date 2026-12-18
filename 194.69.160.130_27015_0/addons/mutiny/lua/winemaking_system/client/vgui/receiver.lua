-- oink.industries
-- lua source: addons/mutiny/lua/winemaking_system/client/vgui/receiver.lua
function Winemaking:AddEntReceiver( eEntity, matIcon, iIconSize )
    if not IsValid( eEntity ) then
        return
    end

    local iMargin, iRoundness = TLib:ScaleVGUI()
    local iReceiverH = ( ScrH() * .07 )

    local tShadowColor = TLib:C( 7 )
    local tMainColor = TLib:C( 5 )

    local dReceiver = vgui.Create( "DPanel" )
    dReceiver:SetSize( iReceiverH, iReceiverH )
    dReceiver:SetPos( ( ( ScrW() - iReceiverH ) * .5 ), ( ( ScrW() - iReceiverH ) * .5 ) )
    dReceiver.fLerpScale = 0
    dReceiver.matIcon = ( matIcon or nil )
    dReceiver.tBgColor = ColorAlpha( TLib:C( 5 ), 10 )

    local iEdgeH = ( dReceiver:GetTall() * .2 )
    local iEdgeS = ( dReceiver:GetTall() * .04 )

    local iIconH = ( dReceiver:GetTall() * iIconSize )

    function dReceiver:Paint( iW, iH )
        local iEdgeX = ( ( iW - self.fLerpScale ) * .5 )
        local iEdgeY = ( ( iH - self.fLerpScale ) * .5 )

        self.fLerpScale = Lerp( RealFrameTime() * 6, self.fLerpScale, iH )

        surface.SetDrawColor( self.tBgColor )
        surface.DrawRect( ( ( iH - self.fLerpScale ) * .5 ) + iEdgeS, ( ( iH - self.fLerpScale ) * .5 ) + iEdgeS, self.fLerpScale - ( iEdgeS * 2 ), self.fLerpScale - ( iEdgeS * 2 ) )

        surface.SetDrawColor( tMainColor )
        TLib:DrawEdges( iEdgeX, iEdgeY, self.fLerpScale, self.fLerpScale, iEdgeH, iEdgeH, iEdgeS )

        if not dReceiver.matIcon then
            return
        end

        surface.SetMaterial( self.matIcon )
        surface.SetDrawColor( tShadowColor )
        surface.DrawTexturedRect( ( iW - iIconH ) * .5 + 2, ( iH - iIconH ) * .5 + 2, iIconH, iIconH )

        surface.SetDrawColor( tMainColor )
        surface.DrawTexturedRect( ( iW - iIconH ) * .5, ( iH - iIconH ) * .5, iIconH, iIconH )
    end

    dReceiver:Receiver( "WMS_EntityDND", function( dPanel, tPanels, bDoDrop, iIndex, iX, iY )
        if bDoDrop and tPanels[ 1 ] and IsValid( tPanels[ 1 ] ) then
            local iType = tPanels[ 1 ].iVariety
            if not iType then
                return
            end

            local bMaxTransfert = ( tPanels[ 1 ].bMaxTransfert or false )

            net.Start( "WinemakingSystemNW" )
                net.WriteUInt( 10, 4 )
                net.WriteUInt( iType, 4 )
                net.WriteEntity( eEntity )
                net.WriteBool( bMaxTransfert )
            net.SendToServer()

            dPanel.fLerpScale = ( dPanel.fLerpScale * .5 )
        end
    end )

    return dReceiver
end

