-- oink.industries
-- lua source: addons/mutiny/lua/winemaking_system/client/functions.lua
local LocalPlayer = LocalPlayer
local matGrapeSubMaterial = false

function Winemaking:SetupGrapeSubMaterial( eEntity )
    if not IsValid( eEntity ) or eEntity.bSettingUpSubMat then
        return
    end

    eEntity.bSettingUpSubMat = true

    if not matGrapeSubMaterial then
        matGrapeSubMaterial = CreateMaterial( "WMS_BucketGrapesSubMat", "VertexLitGeneric", {
	        [ "$basetexture" ] = "sterling/wms_bucket_grapes",
            [ "$bumpmap" ] = "sterling/wms_bucket_grapes_norm",
	        [ "$normalmapalphaenvmapmask" ] = "1",
	        [ "$phong" ] = "1",
            [ "$phongboost" ] = ".5",
	        [ "$phongexponent" ] = "1.5",
	        [ "$phongfresnelranges" ] = "[0.5 0.5 0.5]"
        } )

        local tColor = Winemaking:GetGrapeColor( 1 )
        matGrapeSubMaterial:SetVector( "$color2", Vector( ( tColor.r / 255 ), ( tColor.g / 255 ), ( tColor.b / 255 ) ) )
    end

    timer.Simple( .1, function()
        if not IsValid( eEntity ) then
            return
        end

        eEntity:SetSubMaterial( 1, "!WMS_BucketGrapesSubMat" )
        eEntity.bSettingUpSubMat = nil
        eEntity.bSubMatReady = true
    end )
end

function Winemaking:ClearPlayerBucket( pPlayer )
	if IsValid( pPlayer.eGrapeBucket ) then
		pPlayer.eGrapeBucket:Remove()
	end

    pPlayer.eGrapeBucket = nil
end

function Winemaking:DropBucket( pPlayer )
    if not IsValid( pPlayer ) then
        return
    end

    pPlayer.bHasGrapeBucket = nil
    hook.Run( "OnPlayerDroppedGrapeBucket", pPlayer )

    self:ClearPlayerBucket( pPlayer )

    if ( pPlayer ~= LocalPlayer() ) then
        return
    end

    self:StopFruitInspection()
    self:CloseInventory()

    hook.Remove( "HUDPaint", "Winemaking_HUDPaint_ToggleKeyIndicator" )
    hook.Remove( "Think", "Winemaking_Think_FruitInspector" )
end

function Winemaking:EquipBucket( pPlayer )
    if not IsValid( pPlayer ) then
        return
    end

    pPlayer.bHasGrapeBucket = true
    hook.Run( "OnPlayerEquippedGrapeBucket", pPlayer )

    if ( pPlayer ~= LocalPlayer() ) then
        return
    end

    self:CloseInventory()
    self:StopFruitInspection()

    local fNextInspectorThink = 0

    hook.Add( "Think", "Winemaking_Think_FruitInspector", function()
        if ( CurTime() < fNextInspectorThink ) then
            return
        end

        fNextInspectorThink = ( CurTime() + .33 )

        local tTrace = LocalPlayer():GetEyeTrace()
        local eEntity = tTrace.Entity

        if not IsValid( eEntity ) or ( eEntity:GetClass() ~= "wms_tree" ) or ( tTrace.HitPos:DistToSqr( LocalPlayer():GetPos() ) > 4200 )  then
            if Winemaking.bDrawInspector then
                Winemaking:StopFruitInspection()
            end
            return
        end

        local eFruit = eEntity:GetClosestFruit( tTrace.HitPos )
        if not IsValid( eFruit ) then
            if Winemaking.bDrawInspector then
                Winemaking:StopFruitInspection()
            end
            return
        end

        if not Winemaking.eFruitInRange or ( Winemaking.eFruitInRange ~= eFruit ) then
            Winemaking.eFruitInRange = eFruit
            Winemaking:InspectFruit( eFruit )
        end
    end )

    timer.Simple( .5, function()
        if not LocalPlayer().bHasGrapeBucket or IsValid( self.Inventory ) then
            return
        end

        local iMargin = TLib:ScaleVGUI()
        local iTextH = math.ceil( ScrH() * .31 )

        local sInvKey = string.upper( input.GetKeyName( self.Cfg.Keys[ "Inventory" ] ) )
        local sText = self:L( "GrapeBucket" )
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
    end )
end

local tMovingObjects = {}
local tValidTargetTypes = {
    [ "Entity" ] = true,
    [ "Player" ] = true,
    [ "CSEnt" ] = true
}

function Winemaking:MoveToEntity( eEntity, eTarget, iSpeed, bDuplicate, bDeleteOnDupe, fCallback )
    if not IsValid( eEntity ) or not tValidTargetTypes[ type( eEntity ) ] then
        return
    end

    if not IsValid( eTarget ) or not tValidTargetTypes[ type( eTarget ) ] then
        return
    end

    if bDuplicate then
        local ePrevEnt = eEntity

        local eReplicatedEntity = ents.CreateClientProp( eEntity:GetModel() )
        eReplicatedEntity:SetPos( eEntity:GetPos() )
        eReplicatedEntity:SetAngles( eEntity:GetAngles() )
        eReplicatedEntity:SetColor( eEntity:GetColor() )
        eReplicatedEntity:SetModelScale( eEntity:GetModelScale(), 0 )
        eReplicatedEntity:Spawn()

        eEntity = eReplicatedEntity

        if bDeleteOnDupe then
            timer.Simple( 0, function()
                if IsValid( ePrevEnt ) then
                    ePrevEnt:Remove()
                end
            end )
        end
    end

    tMovingObjects[ eEntity ] = true

    eEntity.eMoveToTarget = eTarget
    eEntity.fMoveToSpeed = ( iSpeed or 2 )
    eEntity.tMoveToPos = eEntity:GetPos()
    eEntity.tMoveToAng = eEntity:GetAngles()

    hook.Remove( "Think", "Winemaking_Think_ObjectMotion" )

    hook.Add( "Think", "Winemaking_Think_ObjectMotion", function()
        if table.IsEmpty( tMovingObjects ) then
            hook.Remove( "Think", "Winemaking_Think_ObjectMotion" )
            return
        end

        for eEntity, _ in pairs( tMovingObjects ) do
            if not IsValid( eEntity ) or not IsValid( eEntity.eMoveToTarget ) or eEntity.bMoveToArrived then
                continue
            end

            if not eEntity.tMax then
                local _, tMax = eEntity.eMoveToTarget:GetModelBounds()
                eEntity.tMax = ( tMax or { z = 0 } )
            end

            local tEndPos = ( eEntity.eMoveToTarget:GetPos() + Vector( 0, 0, ( eEntity.tMax.z * .7 ) ) )

            eEntity.tMoveToPos = LerpVector( RealFrameTime() * eEntity.fMoveToSpeed, eEntity.tMoveToPos, tEndPos )
            eEntity.tMoveToAng = LerpAngle( RealFrameTime() * eEntity.fMoveToSpeed, eEntity.tMoveToAng, eEntity.eMoveToTarget:GetAngles() )

            if IsValid( eEntity:GetParent() ) then
                eEntity:SetParent( nil )
            end

            eEntity:SetPos( eEntity.tMoveToPos )
            eEntity:SetAngles( eEntity.tMoveToAng )

            if ( eEntity.tMoveToPos:DistToSqr( tEndPos ) < 100 ) then
                eEntity.bArrived = true
                tMovingObjects[ eEntity ] = nil

                if fCallback then
                    fCallback( eEntity )
                end
            end
        end
    end )
end

local tDefaultGibs = {
    "models/gibs/wood_gib01a.mdl",
    "models/gibs/wood_gib01b.mdl",
    "models/gibs/wood_gib01c.mdl",
    "models/gibs/wood_gib01d.mdl",
    "models/gibs/wood_gib01e.mdl"
}

function Winemaking:SimulateGibs( tPos, iAmount, xForcedGibs )
    if not self.Cfg.EnableClientGibs or not tPos or not isvector( tPos ) then
        return
    end

    local iAmount = math.Clamp( ( iAmount or 6 ), 1, 32 )

    local tGibs = {}
    if xForcedGibs then
        if isstring( xForcedGibs ) then
            tGibs = { xForcedGibs }
        elseif istable( xForcedGibs ) then
            tGibs = xForcedGibs
        else
            return
        end
    else
        tGibs = tDefaultGibs
        if ( iAmount <= 3 ) then
            tGibs = { "models/gibs/wood_gib01e.mdl" }
        end
    end

    local tCurGibs = {}
    for i = 1, iAmount do
        local eCSEnt = ents.CreateClientProp( sForceModel and sForceModel or table.Random( tGibs ) )
        eCSEnt:SetPos( tPos + Vector( 0, 0, ( i * 2 ) ) )
        eCSEnt:SetAngles( AngleRand() )

        local tDir = VectorRand()
        tDir.z = math.Clamp( tDir.z, -20, 0 )
        eCSEnt:SetVelocity( tDir )

        table.insert( tCurGibs, eCSEnt )
    end

    timer.Simple( self.Cfg.ClientGibsTime, function()
        if not tCurGibs or not tCurGibs[ 1 ] then
            return
        end

        for k, eCSEnt in ipairs( tCurGibs ) do
            timer.Simple( ( k * .3 ), function()
                if IsValid( eCSEnt ) then
                    local effectdata = EffectData()
                    effectdata:SetOrigin( eCSEnt:GetPos() )
                    util.Effect( "inflator_magic", effectdata )

                    eCSEnt:Remove()
                end
            end )
        end
    end )
end

local tDSP = {
    [ 1 ] = { threshold = 95, dsp = 31 },
    [ 2 ] = { threshold = 90, dsp = 30 },
    [ 3 ] = { threshold = 0, dsp = 0 }
}

local tVFX = {
    [ "bloom" ] = {
        [ 1 ] = 1,
        [ 2 ] = 1
    },
    [ "blur" ] = {
        [ 1 ] = 1,
        [ 2 ] = 1
    },
    [ "fov" ] = {
        [ 1 ] = 0,
        [ 2 ] = 0
    }
}

local tDefault = table.Copy( tVFX )

function Winemaking:SetAlcoholLevel( iLevel )
    local iLevel = math.Clamp( ( iLevel or 0 ), 0, 100 )
    LocalPlayer().iAlcoholLevel = iLevel

    local bVFX = self.Cfg.DrunkVFX
    local bSFX = self.Cfg.DrunkSFX
    local bCam = self.Cfg.DrunkCam

    if not bVFX and not bSFX and not bCam then
        return
    end

    if ( iLevel <= 0 ) then
        if bSFX and self.iActiveDSP then
            LocalPlayer():SetDSP( 0 )
            self.iActiveDSP = nil
        end

        if self.bAlcoholEffects then
            hook.Remove( "RenderScreenspaceEffects", "Winemaking_RenderScreenspaceEffects_AlcoholFX" )
            hook.Remove( "CalcView", "Winemaking_CalcView_AlcoholFX" )

            tVFX = table.Copy( tDefault )

            self.bAlcoholEffects = nil
        end

        return
    end

    if bSFX then
        for _, v in ipairs( tDSP ) do
            if ( iLevel >= v[ "threshold" ] ) then
                if not self.iActiveDSP or ( self.iActiveDSP ~= v[ "dsp" ] ) then
                    LocalPlayer():SetDSP( v[ "dsp" ] )
                    self.iActiveDSP = v[ "dsp" ]
                end
                break
            end
        end
    end

    if bVFX then
        tVFX[ "blur" ][ 2 ] = ( 1 - ( iLevel * .0097 ) )
        tVFX[ "bloom" ][ 2 ] = ( 1 - ( iLevel * .003 ) )
    end

    if bCam then
        tVFX[ "fov" ][ 1 ] = LocalPlayer():GetFOV()
        tVFX[ "fov" ][ 2 ] = ( iLevel * .08 )
    end

    if not self.bAlcoholEffects then
        if bVFX then
            hook.Add( "RenderScreenspaceEffects", "Winemaking_RenderScreenspaceEffects_AlcoholFX", function()
                tVFX[ "bloom" ][ 1 ] = Lerp( RealFrameTime() * 5, tVFX[ "bloom" ][ 1 ], tVFX[ "bloom" ][ 2 ] )
                DrawBloom( tVFX[ "bloom" ][ 1 ], 2, 9, 9, 1, 1, 1, 1, 1 )

                if Winemaking.bDisablkeWMSAlcoholCView then
                    return
                end

                tVFX[ "blur" ][ 1 ] = Lerp( RealFrameTime() * 5, tVFX[ "blur" ][ 1 ], tVFX[ "blur" ][ 2 ] )
                DrawMotionBlur( tVFX[ "blur" ][ 1 ], 1, .001 )
            end )
        end

        if bCam then
            local tVehicleLerpAng = false

            hook.Add( "CalcView", "Winemaking_CalcView_AlcoholFX", function()
                if Winemaking.bDisablkeWMSAlcoholCView then
                    return
                end

                local iFOVMul = tVFX[ "fov" ][ 2 ]

                local tAng = LocalPlayer():EyeAngles()
                if LocalPlayer():InVehicle() then
                    if not tVehicleLerpAng then
                        tVehicleLerpAng = tAng
                    end

                    tVehicleLerpAng = LerpAngle( RealFrameTime() * 6, tVehicleLerpAng, Angle( 0, LocalPlayer():GetVehicle():GetAngles().y + 90, 0 ) )
                    tAng.y = tVehicleLerpAng.y
                else
                    if tVehicleLerpAng then
                        tVehicleLerpAng = false
                    end
                end

        	    local tView = {
		            origin = LocalPlayer():EyePos(),
    		        angles = tAng + Angle( TimedSin( .06, 0, iFOVMul, 0 ), TimedSin( .05, 0, ( iFOVMul * .5 ), 0 ), 0 ),
            		fov = ( tVFX[ "fov" ][ 1 ] + TimedSin( .12, 0, iFOVMul, 0 ) ),
		            drawviewer = false
        	    }

            	return tView
            end )
        end
    end

    self.bAlcoholEffects = true
end

 Winemaking:SetAlcoholLevel( 0 )

