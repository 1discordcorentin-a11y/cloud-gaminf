-- oink.industries
-- lua source: addons/mutiny/lua/winemaking_system/client/vgui/inspector.lua
local function requestFruitPickup( eFruit )
    if not IsValid( eFruit ) or not Winemaking:IsPlayerWorker() then
        return
    end

    if Winemaking.iPickupProgress and ( CurTime() > ( Winemaking.iPickupProgress + Winemaking.Cfg.HarvestTime ) ) then
        if IsValid( eFruit ) and eFruit.iID then
            local eEntity = eFruit:GetParent()
            if IsValid( eEntity ) and ( eEntity:GetClass() == "wms_tree" ) then
                net.Start( "WinemakingSystemNW" )
                    net.WriteUInt( 3, 4 )
                    net.WriteEntity( eEntity )
                    net.WriteUInt( eFruit.iID, 6 )
                net.SendToServer()

                eEntity:EmitHarvestParticle( eFruit )
                Winemaking:StopFruitInspection()
            end
        end
    end
end

function Winemaking:InspectFruit( eFruit )
    if not IsValid( eFruit ) or not self:IsPlayerWorker() then
        return
    end

    local eEntity = eFruit:GetParent()
    if not IsValid( eEntity ) or ( eEntity:GetClass() ~= "wms_tree" ) then
        return
    end

    local iVariety = eEntity:GetVariety()
    if not self:IsValidGrape( iVariety ) then
        return
    end

    hook.Remove( "HUDPaint", "Winemaking_HUDPaint_FruitTarget" )
    hook.Remove( "PreDrawHalos", "Winemaking_PreDrawHalos_FruitHalo" )

    self.bDrawInspector = true
    self.iPickupProgress = false

    local iMargin = TLib:ScaleVGUI()

    local tBgColor = TLib:C( 0 )
    local tTextColor = TLib:C( 5 )
    local tMainColor = TLib:C( 6 )

    local tPos = eFruit:GetPos()
    local sVariety = string.upper( self:GetGrapeName( iVariety ) )
    local iGrapeWeight = self:GetGrapeWeight( iVariety )

    local iW, iH = 0, 0
    local iScrH = ScrH()
    local iBarW = math.floor( iScrH * .01 )
    local iBarH = math.floor( iBarW * .3 )
    local fOffsetX = 0
    local fTextX = ( iBarW * .5 )
    local iTextOffsetY = math.floor( iScrH * .01 )

    local sHarvestText = self:L( "Harvest" )
    local bCanCollect = true

    if not LocalPlayer():CanCollectGrape( eEntity:GetVariety() ) then
        sHarvestText = self:L( "NotEnoughBucketSpace" )
        bCanCollect = false
    end

    local sPickupKey = string.upper( input.GetKeyName( Winemaking.Cfg.Keys[ "Pickup" ] ) )
    local sHarvesting = self:L( "Harvesting" ) .. "... "

    hook.Add( "HUDPaint", "Winemaking_HUDPaint_FruitTarget", function()
        if not Winemaking.bDrawInspector or not IsValid( eFruit ) or not IsValid( eEntity ) then
            Winemaking:StopFruitInspection()
            return
        end

        local iTime = CurTime()
        local iGrowth = eEntity:GetGrowth()
        if ( iGrowth < 100 ) then
            tPos = eFruit:GetPos()
        end

        local tToScreen = tPos:ToScreen()

        local iX = tToScreen.x - ( iW * .5 ) + fOffsetX
        local iY = tToScreen.y - ( iH * .5 )

        if Winemaking.iPickupProgress then
            iW = Lerp( RealFrameTime() * 12, iW, ( iScrH * .14 ) )
            iH = Lerp( RealFrameTime() * 12, iH, ( iScrH * .012 ) )
            fTextX = Lerp( RealFrameTime() * 12, fTextX, 0 )
            fOffsetX = Lerp( RealFrameTime() * 12, fOffsetX, ( iScrH * .12 ) )

            local iPercent = math.floor( ( iTime - Winemaking.iPickupProgress ) * 100 / Winemaking.Cfg.HarvestTime )
            if ( iPercent >= 100 ) then
                requestFruitPickup( eFruit )
                return
            end

            TLib:DrawProgressBar( iX, ( iY + iBarH ), iW, iH - ( iBarH * 2 ), ( 100 - iPercent ) )

            TLib:TextShadow( sHarvesting .. ( iPercent .. "%" ), "TLib.Standard", ( iX + fTextX ), ( tToScreen.y + iH ) + iTextOffsetY, tTextColor, 0, 1 )
            TLib:TextShadow( sVariety, "TLib.Big", iX + fTextX, ( tToScreen.y - iH - iBarH ) - iTextOffsetY - 20, tTextColor, 0, 1 )
            TLib:TextShadow( TLib:FormatWeight( iGrowth * iGrapeWeight / 100 ), "TLib.Standard", iX + fTextX, ( tToScreen.y - iH - iBarH ) - iTextOffsetY, tTextColor, 0, 1 )
            return
        end

        local iCubeH = ( ( .08 * iGrowth ) * .01 )

        iW = Lerp( RealFrameTime() * 12, iW, ( iScrH * iCubeH ) )
        iH = Lerp( RealFrameTime() * 12, iH, ( iScrH * iCubeH ) )
        fTextX = Lerp( RealFrameTime() * 12, fTextX, ( iW * .5 ) )
        fOffsetX = Lerp( RealFrameTime() * 12, fOffsetX, 0 )

        if ( iGrowth < 100 ) then
            TLib:TextShadow( iGrowth .. "%", "TLib.Big", ( iX + fTextX ), ( tToScreen.y + iH ) + iTextOffsetY, tTextColor, 1, 1 )
        else
            if bCanCollect then
                TLib:KeyTooltip( sPickupKey, sHarvestText, ( iX + fTextX ), tToScreen.y )
            else
                TLib:TextShadow( sHarvestText, "TLib.Big", ( iX + fTextX ), ( tToScreen.y + iH ) + iTextOffsetY, tTextColor, 1, 1 )
            end
        end

        if ( iGrowth > 25 ) then

            surface.SetDrawColor( tTextColor )
            TLib:DrawEdges( iX, iY + iBarH, iW, iH - ( iBarH * 2 ), ( iH * .2 ), ( iH * .2 ),  ( iH * .04 ) )
        end

        TLib:TextShadow( sVariety, "TLib.Big", iX + fTextX, ( tToScreen.y - iH - iBarH ) - iTextOffsetY - 20, tTextColor, 1, 1 )
        TLib:TextShadow( TLib:FormatWeight( iGrowth * iGrapeWeight / 100 ), "TLib.Standard", iX + fTextX, ( tToScreen.y - iH - iBarH ) - iTextOffsetY, tTextColor, 1, 1 )
    end )
end

function Winemaking:StopFruitInspection()
    hook.Remove( "HUDPaint", "Winemaking_HUDPaint_FruitTarget" )
    hook.Remove( "PreDrawHalos", "Winemaking_PreDrawHalos_FruitHalo" )

    self.iPickupProgress = false
    self.eFruitInRange = nil
    self.bDrawInspector = nil
end

