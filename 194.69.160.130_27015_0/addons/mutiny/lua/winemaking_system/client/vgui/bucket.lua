-- oink.industries
-- lua source: addons/mutiny/lua/winemaking_system/client/vgui/bucket.lua
local dInv = false
local fLastOpen = 0

local matDrop = Material( "materials/winemaking_system/drop.png", "smooth" )
local matGrapes = Material( "materials/winemaking_system/grapes.png", "smooth" )
local matWeight = Material( "materials/winemaking_system/scale.png", "smooth" )

function Winemaking:ShowInventory( eBucket, bRebuild )
    if bRebuild then
        if IsValid( self.Inventory ) then
            self.Inventory:Remove()
        end
    else
        if IsValid( self.Inventory ) or ( CurTime() < ( fLastOpen + .5 ) ) then
            return
        end
    end

    fLastOpen = CurTime()

    local iMargin, iRoundness = TLib:ScaleVGUI()

    local tCol0 = TLib:C( 0 )
    local tCol1 = TLib:C( 1 )
    local tCol2 = TLib:C( 2 )
    local tCol5 = TLib:C( 5 )

    hook.Remove( "HUDPaint", "Winemaking_HUDPaint_ToggleKeyIndicator" )

    local bBucket = false
    local tInventory = {}

    if eBucket and IsValid( eBucket ) and ( eBucket:GetClass() == "wms_bucket" ) then
        bBucket = true
        tInventory = self:GetInventory( eBucket )
    else
        tInventory = self:GetInventory( LocalPlayer() )
    end

    local bIsEmpty = true
    for k, v in pairs( tInventory ) do
        if ( v ~= 0 ) then
            bIsEmpty = false
            break
        end
    end

    local iTotalWeight = 0

    local sCloseInfo = "[" .. string.upper( input.GetKeyName( self.Cfg.Keys[ "Inventory" ] ) ) .. "] " .. self:L( "Close" )
    local dFirstFruit = false

    local dInv = vgui.Create( "TLFrame" )
    self.Inventory = dInv

    dInv:SetSize( math.ceil( ScrH() * .32 ), math.ceil( ScrH() * .38 ) )
    dInv:ShowCloseButton( false )
    dInv:SetHeader( "", "", "TLib.Title" )
    dInv:SetBgBlur( false )
    dInv:SetPos( ScrW(), ( ScrH() * .5 ) - ( dInv:GetTall() * .5 ) )
    dInv:MoveTo( ( ScrW() - dInv:GetWide() - iMargin ), ( ScrH() * .5 ) - ( dInv:GetTall() * .5 ), ( bRebuild and 0 or .5 ), 0, .5, function()
        if IsValid( dFirstFruit ) then
            dFirstFruit:DoClick()
        end
    end )

    dInv:MakePopup()

    local sBucketEmpty = ""
    if bIsEmpty then
        sBucketEmpty = string.format( self:L( "ThisItemIsEmpty" ), string.lower( self:L( "GrapeBucket" ) ) )
    end

    function dInv:PaintOver( iW, iH )
        DisableClipping( true )
            TLib:TextShadow( self.sInfoText, "TLib.Standard", iW, 0, tCol5, 2, 4 )
        DisableClipping( false )

        if bIsEmpty then
            surface.SetDrawColor( tCol1 )
            TLib:DrawLoader( ( iW * .25 ), ( iH * .24 ), ( iW * .5 ), ( iH * .6 ), 6 )
            draw.SimpleText( sBucketEmpty, "TLib.Big", ( iW * .5 ), ( iH * .6 ), tCol2, 1, 4 )
        end
    end

	function dInv:OnKeyCodePressed( iKey )
		if ( iKey == Winemaking.Cfg.Keys[ "Inventory" ] ) then
            Winemaking:CloseInventory()
        end
	end

    function dInv:SetInfoText( sText )
        self.sInfoText = ( sText or sCloseInfo )
    end

    dInv:SetInfoText()

    local iHeaderH = dInv:GetHeaderHeight()

    local dDropEquip = vgui.Create( "DButton", dInv.dHeader )
    dDropEquip:SetSize( iHeaderH - ( iMargin * 2 ), iHeaderH - ( iMargin * 2 ) )
    dDropEquip:SetPos( dInv:GetWide() - dDropEquip:GetWide() - iMargin, iMargin )
    dDropEquip:SetText( "" )
    dDropEquip.iS = ( dDropEquip:GetTall() * .5 )
    dDropEquip.tColor = tCol2

    local fLerpScale = ( bRebuild and dDropEquip.iS or 0 )

    function dDropEquip:Paint( iW, iH )
        fLerpScale = Lerp( RealFrameTime() * 12, fLerpScale, self.iS )
        draw.RoundedBox( iRoundness, 0, 0, iW, iH, tCol0 )

        surface.SetDrawColor( self.tColor )
        surface.SetMaterial( matDrop )
        surface.DrawTexturedRectRotated( ( iW * .5 ), ( iH * .5 ), fLerpScale, fLerpScale, ( bBucket and 180 or 0 ) )
    end

    function dDropEquip:OnCursorEntered()
        self.iS = ( self:GetTall() * .7 )
        self.tColor = TLib:C( bBucket and 3 or 4 )

        dInv:SetInfoText( string.format( Winemaking:L( bBucket and "EquipItem" or "DropItem" ), string.lower( Winemaking:L( "GrapeBucket" ) ) ) )
    end

    function dDropEquip:OnCursorExited()
        self.iS = ( self:GetTall() * .5 )
        self.tColor = tCol2

        dInv:SetInfoText()
    end

    function dDropEquip:DoClick()
        net.Start( "WinemakingSystemNW" )
            if bBucket then
                net.WriteUInt( 4, 4 )
                net.WriteEntity( eBucket )
            else
                net.WriteUInt( 5, 4 )
            end
        net.SendToServer()
    end

    local dScroll = vgui.Create( "TLScroll", dInv )
    dScroll:SetSize( dInv:GetWide() - ( iMargin * 2 ), dInv:GetTall() - iHeaderH - ( iMargin * 3 ) )
    dScroll:SetPos( iMargin, iHeaderH + ( iMargin * 2 ) )

    function dInv:SelectFruit( dFruit )
        if not IsValid( dFruit ) then
            return
        end

        local iVariety = dFruit.iVariety
        if not iVariety or not Winemaking:IsValidGrape( iVariety ) then
            return
        end

        local iAmount = dFruit.iGrapes
        local iWeight = dFruit.iWeight
        local sVariety = Winemaking:GetGrapeName( iVariety )
        local tColor = Winemaking:GetGrapeColor( iVariety )

        local dModel = false

        if not IsValid( self.dInspector ) then
            local iInspectorTall = ( dInv:GetTall() * .3 )

            self.dInspector = vgui.Create( "DPanel", dInv )
            self.dInspector:SetPos( iMargin, iHeaderH + iMargin )
            self.dInspector:SetSize( dInv:GetWide() - ( iMargin * 2 ), 0 )
            self.dInspector:SizeTo( dInv:GetWide() - ( iMargin * 2 ), iInspectorTall, ( bRebuild and 0 or .25 ), 0, .5, function()
                if not IsValid( self.dInspector ) then
                    return
                end

                self.dInspector.dModel = vgui.Create( "DModelPanel", self.dInspector )
                local dModel = self.dInspector.dModel

                dModel:SetSize( self.dInspector:GetTall(), self.dInspector:GetTall() )
                dModel:SetModel( "models/sterling/wms_vineyard_grapes.mdl" )
                dModel:SetAmbientLight( Color( 20, 20, 50, 255 ) )
                dModel:Droppable( "WMS_EntityDND" )

                local tMinB, tMaxB = dModel.Entity:GetRenderBounds()
                dModel:SetCamPos( tMinB:Distance( tMaxB ) * Vector( .6, .6, .6 ) )
                dModel:SetLookAt( ( tMaxB + tMinB ) / 2 + Vector( 0, 0, 7 ) )
                dModel.Entity:SetAngles( Angle( 0, 0, 0 ) )
                dModel.Entity:SetPos( Vector( 0, 0, 6 ) )
                dModel.Entity:SetPos( dModel.Entity:GetPos() + Vector( 0, 0, 1 ) )
                dModel:SetColor( tColor )
                dModel.iVariety = iVariety
                dModel.bMaxTransfert = false

                function dModel:LayoutEntity( eEntity ) end

                function dModel:OnCursorEntered()
                    dInv:SetInfoText( "[LMB] " .. Winemaking:L( "Drag" ) )
                end

                function dModel:OnCursorExited()
                    dInv:SetInfoText()
                end

                local dCheckbox = vgui.Create( "TLCheckBox", self.dInspector )
                dCheckbox:SetSize( ( self.dInspector:GetTall() * .28 ), math.floor( self.dInspector:GetTall() * .14 ) )
                dCheckbox:SetPos( ( self.dInspector:GetWide() - dCheckbox:GetWide() ), 0 )

                function dCheckbox:OnChange( bChecked )
                    dInv:SetInfoText( Winemaking:L( bChecked and "DisableStackDrag" or "EnableStackDrag" ) )
                    dModel.bMaxTransfert = bChecked
                end

                function dCheckbox:OnCursorEntered()
                    dInv:SetInfoText( Winemaking:L( self:GetChecked() and "DisableStackDrag" or "EnableStackDrag" ) )
                end

                function dCheckbox:OnCursorExited()
                    dInv:SetInfoText()
                end

                local dDestroy = vgui.Create( "TLButton", self.dInspector )
                dDestroy:SetAlpha( 0 )
                dDestroy:AlphaTo( 255, ( bRebuild and 0 or .25 ), 0 )
                dDestroy:SetSize( ( self.dInspector:GetWide() - dModel:GetWide() - iMargin ), ( self.dInspector:GetTall() * .215 ) )
                dDestroy:SetPos( ( dModel:GetWide() + iMargin ), ( self.dInspector:GetTall() - dDestroy:GetTall() ) )
                dDestroy:SetText( Winemaking:L( "Destroy" ) )
                dDestroy:SetTitleColor( tCol5 )
                dDestroy:SetBgColor( TLib:C( 4 ) )
                dDestroy:SetBgHoverColor( TLib:SetBrightness( TLib:C( 4 ), 120 ) )

                function dDestroy:DoClick()
                    if IsValid( dInv.dDestroy ) then
                        dInv.dDestroy:Remove()
                    end

                    dInv.dDestroy = vgui.Create( "TLToast" )
                    dInv.dDestroy:SetSize( ( ScrH() * .32 ), ( ScrH() * .2 ) )
                    dInv.dDestroy:Center()
                    dInv.dDestroy:MakePopup()
                    dInv.dDestroy:SetBgBlur( false )
                    dInv.dDestroy:SetHeader( string.format( Winemaking:L( "DestroyGrapes" ), sVariety ), nil, "TLib.Big" )

                    dInv.dDestroy:AddChoice( Winemaking:L( "DestroyOne" ), function( dChoice )
                        if IsValid( dInv.dDestroy.dClose ) then
                            dInv.dDestroy.dClose:DoClickInternal()
                        end

                        net.Start( "WinemakingSystemNW" )
                            net.WriteUInt( 6, 4 )
                            net.WriteUInt( iVariety, 8 )
                            net.WriteBool( bBucket or false )
                            net.WriteBool( false )
                        net.SendToServer()
                    end )
                    dInv.dDestroy:AddChoice( Winemaking:L( "DestroyAll" ), function( dChoice )
                        if IsValid( dInv.dDestroy.dClose ) then
                            dInv.dDestroy.dClose:DoClickInternal()
                        end

                        net.Start( "WinemakingSystemNW" )
                            net.WriteUInt( 6, 4 )
                            net.WriteUInt( iVariety, 8 )
                            net.WriteBool( bBucket or false )
                            net.WriteBool( true )
                        net.SendToServer()
                    end )

                    local iX, iY = dInv:GetPos()
                    dInv.dDestroy:SetPos( ( iX - dInv.dDestroy:GetWide() - iMargin ), iY )
                end

                dDestroy.fOnCursorEntered = function()
                    dInv:SetInfoText( Winemaking:L( "DestroySelected" ) )
                end

                dDestroy.fOnCursorExited = function()
                    dInv:SetInfoText()
                end

                self.dInspector.dDestroy = dDestroy
            end )

            local iNewScrollW = dInv:GetWide() - ( iMargin * 2 )

            dScroll:SizeTo( iNewScrollW, dInv:GetTall() - iHeaderH - iInspectorTall - ( iMargin * 3 ), ( bRebuild and 0 or .25 ), 0, .5 )
            dScroll:MoveTo( iMargin, iHeaderH + iInspectorTall + ( iMargin * 2 ), ( bRebuild and 0 or .25 ), 0, .5, function()
                if IsValid( dScroll ) then
                    dScroll:AlignContents( iMargin * .5 )
                end
            end )
        end

        if IsValid( self.dInspector.dModel ) then
            self.dInspector.dModel:SetColor( tColor )
            self.dInspector.dModel.iVariety = iVariety
        end

        if IsValid( self.dInspector.dDestroy ) and IsValid( dInv.dDestroy ) then
            function self.dInspector.dDestroy:DoClick()
                if IsValid( dInv.dDestroy ) then
                    dInv.dDestroy:Remove()
                end

                dInv.dDestroy = vgui.Create( "TLToast" )
                dInv.dDestroy:SetSize( ( ScrH() * .32 ), ( ScrH() * .2 ) )
                dInv.dDestroy:Center()
                dInv.dDestroy:MakePopup()
                dInv.dDestroy:SetBgBlur( false )
                dInv.dDestroy:SetHeader( string.format( Winemaking:L( "DestroyGrapes" ), sVariety ), nil, "TLib.Standard" )

                dInv.dDestroy:AddChoice( Winemaking:L( "DestroyOne" ), function( dChoice )
                    if IsValid( dInv.dDestroy.dClose ) then
                        dInv.dDestroy.dClose:DoClickInternal()
                    end

                    net.Start( "WinemakingSystemNW" )
                        net.WriteUInt( 6, 4 )
                        net.WriteUInt( iVariety, 8 )
                        net.WriteBool( bBucket or false )
                        net.WriteBool( false )
                    net.SendToServer()
                end )
                dInv.dDestroy:AddChoice( Winemaking:L( "DestroyAll" ), function( dChoice )
                    if IsValid( dInv.dDestroy.dClose ) then
                        dInv.dDestroy.dClose:DoClickInternal()
                    end

                    net.Start( "WinemakingSystemNW" )
                        net.WriteUInt( 6, 4 )
                        net.WriteUInt( iVariety, 8 )
                        net.WriteBool( bBucket or false )
                        net.WriteBool( true )
                    net.SendToServer()
                end )

                local iX, iY = dInv:GetPos()
                dInv.dDestroy:SetPos( ( iX - dInv.dDestroy:GetWide() - iMargin ), iY )
            end
        end

        local sWeight = TLib:FormatWeight( iWeight ) .. " (" .. TLib:FormatWeight( math.Round( ( iWeight / iAmount ), 2 ) ) .. "/" .. string.lower( Winemaking:L( "Unit" ) ) .. ")"

        surface.SetFont( "TLib.Standard" )
        local _, iTextH = surface.GetTextSize( sVariety )

        function self.dInspector:Paint( iW, iH )
            local iIconH = math.ceil( iH * .16 )
            local iBarT = ( iH * .04 )

            surface.SetDrawColor( tCol1 )
            TLib:DrawEdges( 0, 0, iH, iH, iTextH, iTextH, iBarT )

            surface.SetDrawColor( tCol2 )
            surface.SetMaterial( matWeight )
            surface.DrawTexturedRect( ( iH + iMargin ), ( iTextH + iMargin ), iIconH, iIconH )

            surface.SetMaterial( matGrapes )
            surface.DrawTexturedRect( ( iH + iMargin ), ( ( iTextH * 2 )+ iMargin ), iIconH, iIconH )

            surface.SetDrawColor( tColor )
            surface.DrawRect( iH + iMargin, 0, iBarT, iTextH )

            draw.SimpleText( sVariety, "TLib.Standard", ( iH + ( iMargin * 2 ) + iBarT ), ( iTextH * .5 ), tCol5, 0, 1 )
            draw.SimpleText( sWeight, "TLib.Small", ( iH + iIconH + ( iMargin * 2 ) ), ( iTextH + iMargin + ( iIconH * .5 ) ), tCol2, 0, 1 )
            draw.SimpleText( iAmount, "TLib.Small", ( iH + iIconH + ( iMargin * 2 ) ), ( ( iTextH * 2 ) + iMargin + ( iIconH * .5 ) ), tCol2, 0, 1 )
        end
    end

    for iVariety, iAmount in pairs( tInventory ) do
        if ( iAmount <= 0 ) then
            continue
        end

        local iWeight = ( iAmount * ( self.GrapeVariety[ iVariety ].weight or 300 ) )
        iTotalWeight = ( iTotalWeight + iWeight )

        local dFruit = dScroll:Add( "TLButton" )
        dFruit:SetSize( dScroll:GetWide(), dScroll:GetTall() / 8 )
        dFruit:SetText( ( self.GrapeVariety[ iVariety ].name or "" ) )
        dFruit:SetBgColor( tCol0 )
        dFruit:SetBgHoverColor( tCol1 )
        dFruit:SetTitleColor( tCol2 )
        dFruit:SetTitleHoverColor( tCol5 )

        function dFruit:PaintOver( iW, iH )
            surface.SetDrawColor( tCol1 )
            surface.DrawLine( 0, ( iH - 1 ), iW, ( iH - 1 ) )
        end

        function dFruit:DoClick()
            dScroll:ScrollToChild( self )
            dInv:SelectFruit( self )

            if IsValid( dInv.dDestroy ) then
                dInv.dDestroy:Close()
            end
        end

        dFruit.iVariety = iVariety
        dFruit.iGrapes = iAmount
        dFruit.iWeight = iWeight

        dFirstFruit = ( dFirstFruit or dFruit )
    end

    dScroll:AlignContents( 0 )

    dInv:SetHeader( Winemaking:L( "GrapeBucket" ), TLib:FormatWeight( iTotalWeight ) .. "/" .. TLib:FormatWeight( self.Cfg.MaxBucketWeight ) )
end

function Winemaking:CloseInventory()
    if not IsValid( self.Inventory ) then
        self.Inventory = nil
        return
    end

    local dInv = self.Inventory

    dInv:MoveTo( ScrW(), ( ScrH() * .5 ) - ( dInv:GetTall() * .5 ), .3, 0, .3, function()
        if IsValid( dInv ) then
            dInv:Remove()
            self.Inventory = nil
        end
    end )

    if IsValid( dInv.dDestroy ) then
        dInv.dDestroy:Close()
    end

    if not LocalPlayer().bHasGrapeBucket then
        return
    end

    hook.Remove( "PreDrawHalos", "Winemaking_PreDrawHalos_BucketHalo" )

    local iMargin = TLib:ScaleVGUI()
    local iTextH = math.ceil( ScrH() * .31 )
    local sInvKey = string.upper( input.GetKeyName( Winemaking.Cfg.Keys[ "Inventory" ] ) )
    local sText = Winemaking:L( "GrapeBucket" )
    local fLerpW = ScrW() + ( ScrH() * .1 )

    surface.SetFont( "TLib.Standard" )
    local iTextW = surface.GetTextSize( sText )
    iTextW = iTextW + ( iMargin * 2 )

    surface.SetFont( "TLib.Big" )
    iTextW = iTextW + surface.GetTextSize( sInvKey )

    local iTextX = ( ScrW() - iTextW )
    iTextH = iTextH - ( iMargin * 2 )

    hook.Remove( "HUDPaint", "Winemaking_HUDPaint_ToggleKeyIndicator" )
    hook.Add( "HUDPaint", "Winemaking_HUDPaint_ToggleKeyIndicator", function()
        TLib:KeyTooltip( sInvKey, sText, iTextX, iTextH )
    end )
end

