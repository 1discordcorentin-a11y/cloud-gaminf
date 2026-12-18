-- oink.industries
-- lua source: addons/mutiny/lua/winemaking_system/shared/util.lua
local LocalPlayer = LocalPlayer

local tContainer, tTree = {}, {}
for i = 1, 8 do
	tTree[ i ] = 0
	if ( i > 6 ) then
		continue
	end
	tContainer[ i ] = 0
end

Winemaking.InvSetup = {
	[ "player" ] = function() return ( Winemaking.GrapeVariety or {} ) end,
    [ "wms_bucket" ] = function() return ( Winemaking.GrapeVariety or {} ) end,
    [ "wms_crate" ] = function() return ( Winemaking.Item or {} ) end,
    [ "wms_container" ] = function() return tContainer end,
    [ "wms_tree" ] = function() return tTree end
}

function Winemaking:GetInventory( eEntity )
    if not IsValid( eEntity ) then
        return
    end

	if not self.InvSetup[ eEntity:GetClass() ] then
		return {}
	end

	if CLIENT then
		if not eEntity:IsPlayer() and not eEntity.bWMSInvInitialized then
			net.Start( "WinemakingSystemNW" )
				net.WriteUInt( 15, 4 )
				net.WriteEntity( eEntity )
			net.SendToServer()
			eEntity.bWMSInvInitialized = true
		end
	end

	return self.Inventories[ eEntity:EntIndex() ] or {}
end

function Winemaking:GetInventoryItem( eEntity, iItem )
    if not IsValid( eEntity ) then
        return
    end

	local tInv = self:GetInventory( eEntity )
	return ( tInv[ iItem ] or 0 )
end

function Winemaking:IsValidGrape( iVariety )
    if self.GrapeVariety[ iVariety ] then
		return true
	end
end

function Winemaking:GetGrapeName( iVariety )
    return self.GrapeVariety[ iVariety ].name
end

function Winemaking:GetGrapeWeight( iVariety )
    return self.GrapeVariety[ iVariety ].weight
end

function Winemaking:GetGrapeColor( iVariety )
    return self.GrapeVariety[ iVariety ].color
end

function Winemaking:L( xEntry )
    return ( self.Lang[ ( xEntry or -1 ) ] or '[Missing::"Lang.' .. xEntry .. '"]' )
end

local tMapEnts = {
    [ "wms_tree" ] = true,
    [ "wms_npc" ] = true,
	[ "wms_leaderboard" ] = true
}

function Winemaking:IsMapEntity( eEntity )
    if isstring( eEntity ) then
        return tMapEnts[ eEntity ]
    end

	if not IsValid( eEntity ) then
		return
	end

    return tMapEnts[ eEntity:GetClass() ]
end

function Winemaking:IsPlayerAdmin( pPlayer )
	local pPlayer = ( CLIENT and LocalPlayer() or pPlayer )
	if not IsValid( pPlayer ) or not pPlayer:IsPlayer() then
		return
	end

	if not self.Cfg.AdminRanks or table.IsEmpty( self.Cfg.AdminRanks ) then
		return pPlayer:IsAdmin()
	end

	return self.Cfg.AdminRanks[ pPlayer:GetUserGroup() ]
end

function Winemaking:IsPlayerWorker( pPlayer )
	if not self.Cfg.AllowedTeams or table.IsEmpty( self.Cfg.AllowedTeams ) then
		return true
	end

	local pPlayer = ( CLIENT and LocalPlayer() or pPlayer )
	if not IsValid( pPlayer ) or not pPlayer:IsPlayer() then
		return
	end

	return self.Cfg.AllowedTeams[ team.GetName( pPlayer:Team() ) ]
end

function Winemaking:IsValidItem( iItem )
	if iItem and self.Item[ iItem ] then
		return true
	end
end

function Winemaking:GetItemCount( pPlayer, iItem )
	local pPlayer = ( CLIENT and LocalPlayer() or pPlayer )
	if not IsValid( pPlayer ) or not pPlayer:IsPlayer() or not self:IsValidItem( iItem ) then
		return
	end

	if not pPlayer.WMS_EntCount then
		return 0
	end

	return ( pPlayer.WMS_EntCount[ iItem ] or 0 )
end

function Winemaking:GetItemLimit( iItem )
	if self:IsValidItem( iItem ) then
		return math.max( self.Item[ iItem ].limit, 0 )
	end
end

