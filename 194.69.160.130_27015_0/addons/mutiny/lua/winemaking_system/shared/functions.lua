-- oink.industries
-- lua source: addons/mutiny/lua/winemaking_system/shared/functions.lua
local mPlayer = FindMetaTable( "Player" )

function mPlayer:GetGrapeBucket()
	return self.bHasGrapeBucket
end

function mPlayer:GetGrapeBucketWeight()
	if not self:GetGrapeBucket() then
		return
	end

	local tInventory = Winemaking:GetInventory( self )
	if not tInventory or not istable( tInventory ) then
		return 0
	end

	local iTotalWeight = 0
    for iItem, iAmount in pairs( tInventory ) do
        local iWeight = ( iAmount * ( Winemaking.GrapeVariety[ iItem ].weight or 300 ) )
        iTotalWeight = ( iTotalWeight + iWeight )
	end

	return iTotalWeight
end

function mPlayer:CanCollectGrape( iVariety )
	if not self:GetGrapeBucket() then
		return
	end

	if ( ( self:GetGrapeBucketWeight() + ( Winemaking.GrapeVariety[ iVariety ].weight or 300 ) ) > Winemaking.Cfg.MaxBucketWeight ) then
		return
	end

	return true
end

function Winemaking:GetAlcoholLevel( pPlayer )
	local pPlayer = ( CLIENT and LocalPlayer() or pPlayer )
	if not IsValid( pPlayer ) or not pPlayer:IsPlayer() then
		return
	end

	return ( pPlayer.iAlcoholLevel or 0 )
end

function Winemaking:GetWineBoxSlots( xSource )
	local tSlots = {}
	local tData = {}

	if istable( xSource ) then
		if istable( xSource.data ) and istable( xSource.data.Slots ) then
			tData = xSource.data.Slots
		else
			tData = xSource
		end
	end

	for i = 1, 6 do
		local iVariety = math.floor( tonumber( tData[ i ] ) or 0 )
		if not self.WineVariety[ iVariety ] then
			iVariety = 0
		end

		tSlots[ i ] = iVariety
	end

	return tSlots
end

function Winemaking:GetWineBoxPrice( xSource )
	local tSlots = self:GetWineBoxSlots( xSource )

	local iPrice = 0
	for i = 1, 6 do
		local iVariety = tSlots[ i ]
		if ( iVariety > 0 ) then
			iPrice = ( iPrice + ( self.WineVariety[ iVariety ].sellPrice or 0 ) )
		end
	end

	return math.max( math.ceil( iPrice ), 0 )
end

local function getNearbyWinemaker( pPlayer )
	if not IsValid( pPlayer ) then
		return
	end

	for _, eNPC in ipairs( ents.FindByClass( "wms_npc" ) ) do
		if IsValid( eNPC ) and ( eNPC:GetPos():DistToSqr( pPlayer:GetPos() ) <= 10000 ) then
			return eNPC
		end
	end
end

local function registerWineBoxItem()
	if not XeninInventory or not XeninInventory.CreateItemV2 then
		return
	end

	local ITEM = XeninInventory:CreateItemV2()
	ITEM:SetMaxStack( 1 )
	ITEM:SetModel( "models/sterling/wms_winebottle_container.mdl" )

	ITEM:SetDescription( function( self, tItem )
		local tSlots = Winemaking:GetWineBoxSlots( tItem )

		local iBottles = 0
		for i = 1, 6 do
			if ( tSlots[ i ] > 0 ) then
				iBottles = ( iBottles + 1 )
			end
		end

		local iValue = Winemaking:GetWineBoxPrice( tSlots )
		local sValue = ( TLib and TLib.FormatMoney ) and TLib:FormatMoney( iValue ) or tostring( iValue )

		return {
			"Bottles: " .. iBottles .. "/6",
			"Value: " .. sValue,
			"Use next to the " .. Winemaking:L( "NPCName" ) .. " to sell"
		}
	end )

	ITEM:AddUse( function( self, pPlayer, tItem )
		if CLIENT then
			return true
		end

		if not IsValid( pPlayer ) or not pPlayer:IsPlayer() then
			return
		end

		local iPrice = Winemaking:GetWineBoxPrice( tItem )
		if ( iPrice <= 0 ) then
			return
		end

		Winemaking:PayWineSale( pPlayer, iPrice )
	end, function( self, pPlayer, tItem )
		if not IsValid( pPlayer ) or not pPlayer:IsPlayer() or not pPlayer:Alive() then
			return false, Winemaking:L( "RestrictedByTeam" )
		end

		if not Winemaking:IsPlayerWorker( pPlayer ) then
			return false, Winemaking:L( "RestrictedByTeam" )
		end

		if ( Winemaking:GetWineBoxPrice( tItem ) <= 0 ) then
			return false, string.format( Winemaking:L( "ThisItemIsEmpty" ), "wine box" )
		end

		if not getNearbyWinemaker( pPlayer ) then
			return false, string.format( Winemaking:L( "SellNearWinemaker" ), Winemaking:L( "NPCName" ) )
		end

		return true
	end )

	ITEM:AddAction( "Drop", 2, function( self, pPlayer, eDropClass, tItem )
		if CLIENT then
			return
		end

		if not IsValid( pPlayer ) or not pPlayer:IsPlayer() then
			return
		end

		local tTrace = util.TraceLine( {
			start = pPlayer:EyePos(),
			endpos = ( pPlayer:EyePos() + ( pPlayer:GetAimVector() * 85 ) ),
			filter = pPlayer
		} )

		local eEntity = ents.Create( "wms_container" )
		if not IsValid( eEntity ) then
			return
		end

		eEntity:SetPos( tTrace.HitPos )
		eEntity:Spawn()

		Winemaking:SetInventory( eEntity, Winemaking:GetWineBoxSlots( tItem ) )

		if TLib then
			TLib:SetEntOwner( eEntity, pPlayer )
		end

		Winemaking:IncreaseItemLimit( pPlayer, 3, 1 )

		if not pPlayer.tWMS_SpawnedEnts then
			pPlayer.tWMS_SpawnedEnts = {}
		end

		table.insert( pPlayer.tWMS_SpawnedEnts, eEntity )
	end )

	function ITEM:GetData( eEntity )
		local tSlots = {}
		for i = 1, 6 do
			tSlots[ i ] = math.max( math.floor( tonumber( Winemaking:GetInventoryItem( eEntity, i ) ) or 0 ), 0 )
		end

		return { Slots = tSlots }
	end

	function ITEM:OnPickup( pPlayer, eEntity )
		if not IsValid( eEntity ) or not IsValid( pPlayer ) or not pPlayer:IsPlayer() then
			return
		end

		if SERVER then
			if not Winemaking:IsPlayerWorker( pPlayer ) then
				TLib:Notify( pPlayer, Winemaking:L( "RestrictedByTeam" ), 1, 4 )
				return
			end

			if not Winemaking:CanPlayerInteract( pPlayer, eEntity ) then
				Winemaking:NotifyNotOwner( pPlayer )
				return
			end
		end

		self:Pickup( pPlayer, eEntity, {
			ent = "wms_container",
			dropEnt = "wms_container",
			amount = 1,
			data = self:GetData( eEntity )
		} )

		return true
	end

	function ITEM:CanStack()
		return false
	end

	function ITEM:GetName()
		return "Wine Box"
	end

	function ITEM:GetDisplayName()
		return "Wine Box"
	end

	ITEM:Register( "wms_container" )

	return true
end

if not registerWineBoxItem() then
	hook.Add( "InitPostEntity", "Winemaking_RegisterWineBoxItem", function()
		registerWineBoxItem()
	end )
end

