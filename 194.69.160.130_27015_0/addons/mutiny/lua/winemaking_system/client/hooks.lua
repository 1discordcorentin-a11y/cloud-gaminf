-- oink.industries
-- lua source: addons/mutiny/lua/winemaking_system/client/hooks.lua
local LocalPlayer = LocalPlayer
local tHook = {}

local tButtonDown = {

    [ Winemaking.Cfg.Keys[ "Inventory" ] ] = function( pPlayer )
        if pPlayer:GetGrapeBucket() then
            Winemaking:ShowInventory()
            return
        end

        local tTrace = pPlayer:GetEyeTrace()
        if IsValid( tTrace.Entity ) and ( tTrace.Entity:GetClass() == "wms_bucket" ) then
            if ( tTrace.Entity:GetPos():DistToSqr( pPlayer:GetPos() ) < 9200 ) then
                Winemaking:ShowInventory( tTrace.Entity )

                local tBucket = { tTrace.Entity }
                local tHaloCol = Color( 225, 245, 255 )

                hook.Add( "PreDrawHalos", "Winemaking_PreDrawHalos_BucketHalo", function()
                    if not IsValid( tBucket[ 1 ] ) then
                        hook.Remove( "PreDrawHalos", "Winemaking_PreDrawHalos_BucketHalo" )
                        return
                    end

                    halo.Add( tBucket, tHaloCol, 2, 2, 2 )
                end )
            end
        end
    end,

    [ Winemaking.Cfg.Keys[ "Pickup" ] ] = function( pPlayer )
        if not IsValid( Winemaking.eFruitInRange ) then
            return
        end

        local eEntity = Winemaking.eFruitInRange:GetParent()
        if not IsValid( eEntity ) or ( eEntity:GetClass() ~= "wms_tree" ) or ( eEntity:GetPhase() ~= 1 ) then
            return
        end

        if not LocalPlayer():CanCollectGrape( eEntity:GetVariety() ) then
            return
        end

        Winemaking.iPickupProgress = CurTime()

        local tFruit = { Winemaking.eFruitInRange }
        local tHaloCol = Color( 225, 245, 255 )

        hook.Add( "PreDrawHalos", "Winemaking_PreDrawHalos_FruitHalo", function()
	        halo.Add( tFruit, tHaloCol, 2, 2, 2, true, true )
        end )
    end
}

tHook[ "PlayerButtonDown" ] = function( pPlayer, iKey )
    if ( pPlayer == LocalPlayer() ) and tButtonDown[ iKey ] then
        tButtonDown[ iKey ]( pPlayer )
    end
end

tHook[ "PlayerButtonUp" ] = function( pPlayer, iKey )
    if ( pPlayer ~= LocalPlayer() ) or ( iKey ~= Winemaking.Cfg.Keys[ "Pickup" ] ) then
        return
    end

    if Winemaking.iPickupProgress then
        Winemaking.iPickupProgress = nil
        hook.Remove( "PreDrawHalos", "Winemaking_PreDrawHalos_FruitHalo" )
    end
end

tHook[ "CanTool" ] = function( pPlayer, tTrace, sTool )
	if ( sTool == "wms_admintool" ) then
		return pPlayer:IsSuperAdmin()
	end
end

tHook[ "PostPlayerDraw" ] = function( pPlayer, iFlags )
	if iFlags == 0 then return end
	if not pPlayer:GetGrapeBucket() then
        if pPlayer.eGrapeBucket then
    		Winemaking:ClearPlayerBucket( pPlayer )
        end

    	return
	end

    local iBone = ( Winemaking.Cfg.ModelBoneAttach[ pPlayer:GetModel() ] or 4 )

    local tPos, tAng = pPlayer:GetBonePosition( iBone )
    if not tPos or not tAng then
		Winemaking:ClearPlayerBucket( pPlayer )
        return
    end

    tAng:RotateAroundAxis( tAng:Forward(), 90 )
    tAng:RotateAroundAxis( tAng:Right(), -75 )

    tPos = tPos + ( tAng:Up() * ( pPlayer:OBBCenter().z * - .17 ) ) + ( tAng:Forward() * - 11 )

	if not IsValid( pPlayer.eGrapeBucket ) then
		pPlayer.eGrapeBucket = ClientsideModel( "models/sterling/wms_bucket_container.mdl", RENDERMODE_NORMAL )
		pPlayer.eGrapeBucket:SetNoDraw( true )
        pPlayer.eGrapeBucket:SetModelScale( .9, 0 )
        pPlayer.eGrapeBucket:SetBodygroup( 1, 2 )
    end

    local eBucket = pPlayer.eGrapeBucket
    if not eBucket.bSubMatReady then
        Winemaking:SetupGrapeSubMaterial( eBucket )
        return
    end

	eBucket:SetPos( tPos )
	eBucket:SetAngles( tAng )
	eBucket:SetRenderOrigin( tPos )
	eBucket:SetRenderAngles( tAng )
	eBucket:DrawModel()
end

local addHook = hook.Add
for k, v in pairs( tHook ) do
    addHook( k, "Winemaking_" .. k, v )
end

addHook = nil
tHook = nil

