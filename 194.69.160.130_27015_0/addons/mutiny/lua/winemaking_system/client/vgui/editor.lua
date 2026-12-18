-- oink.industries
-- lua source: addons/mutiny/lua/winemaking_system/client/vgui/editor.lua
function Winemaking:ShowEntEditor( eEntity, eCModel )
    if not IsValid( eEntity ) or not Winemaking:IsMapEntity( eEntity ) then
        return
    end

    if IsValid( eCModel ) then
        eCModel:SetMaterial( "Models/effects/vol_light001" )
        eCModel.bHidden = true
    end

    local tEntity = { eEntity }
    local tHaloCol = Color( 225, 245, 255 )

    hook.Add( "PreDrawHalos", "Winemaking_PreDrawHalos_EntEditor", function()
        if not IsValid( eEntity ) then
            hook.Remove( "PreDrawHalos", "Winemaking_PreDrawHalos_EntEditor" )
            return
        end

	    halo.Add( tEntity, tHaloCol, 2, 2, 2 )
    end )

    local iMargin, iRoundness = TLib:ScaleVGUI()
    local sClass = eEntity:GetClass()

    local dEditor = vgui.Create( "TLFrame" )
    dEditor:SetSize( ( ScrH() * .36 ), ( ScrH() * .26 ) )
    dEditor:SetPos( ScrW(), ( ScrH() * .5 ) - ( dEditor:GetTall() * .5 ) )
    dEditor:MoveTo( ScrW() - dEditor:GetWide() - iMargin, ( ScrH() * .5 ) - ( dEditor:GetTall() * .5 ), .3, 0, .3 )
    dEditor:ShowCloseButton( true )
    dEditor:MakePopup()
    dEditor:SetBgBlur( false )
    dEditor:SetHeader( self:L( "EntEditor" ) )

    local iHeaderH = dEditor:GetHeaderHeight()

    function dEditor:OnRemove()
        hook.Remove( "PreDrawHalos", "Winemaking_PreDrawHalos_EntEditor" )

        if IsValid( eCModel ) then
            eCModel:SetMaterial( "models/wireframe" )
            eCModel.bHidden = nil
        end
    end

    local dVariety = false
    local bIsTree = ( sClass == "wms_tree" )
    local iBtnW = ( dEditor:GetWide() - ( iMargin * 2 ) )
    local iBtnH = ( ScrH() * .032 )
    local iYOffset = ( iHeaderH + iMargin )

    if bIsTree then
        dVariety = vgui.Create( "TLComboBox", dEditor )
        dVariety:SetSize( iBtnW, iBtnH )
        dVariety:SetPos( iMargin, iYOffset )
        dVariety:SetFont( "TLib.Small" )
        dVariety:SetContentAlignment( 5 )
        dVariety:SetSortItems( false )
        iYOffset = ( iYOffset + iBtnH + ( iMargin * .5 ) )

        for k, v in ipairs( Winemaking.GrapeVariety ) do
            dVariety:AddChoice( v.name, k, ( k == 1 ) )
        end

        dVariety:ChooseOptionID( ( eEntity:GetVariety() or 1 ) )
    end

    local dUpdate = vgui.Create( "TLButton", dEditor )
    dUpdate:SetSize( iBtnW, iBtnH )
    dUpdate:SetPos( iMargin, iYOffset )
    dUpdate:SetText( self:L( "Update" ) .. " (" .. self:L( "Position" ) .. ", " .. self:L( "Angle" ) .. ( bIsTree and ", " .. self:L( "Variety" ) .. ")" or ")" ) )
    iYOffset = ( iYOffset + iBtnH + ( iMargin * .5 ) )

    function dUpdate:DoClick()
        net.Start( "WinemakingSystemNW" )
            net.WriteUInt( 1, 4 )
            net.WriteEntity( eEntity )
            if bIsTree then
                local _, xData = dVariety:GetSelected()
                net.WriteUInt( tonumber( xData ), 6 )
            end
        net.SendToServer()

        dEditor.dClose:DoClickInternal()
    end

    local dDelete = vgui.Create( "TLButton", dEditor )
    dDelete:SetSize( iBtnW, iBtnH )
    dDelete:SetPos( iMargin, iYOffset )
    dDelete:SetText( self:L( "Delete" ) )
    dDelete:SetBgHoverColor( TLib:C( 4 ) )

    function dDelete:DoClick()
        net.Start( "WinemakingSystemNW" )
            net.WriteUInt( 2, 4 )
            net.WriteEntity( eEntity )
        net.SendToServer()

        dEditor.dClose:DoClickInternal()
    end

    dEditor:SizeToChildren( false, true )
    dEditor:SetTall( dEditor:GetTall() + ( iMargin * .5 ) )
end

