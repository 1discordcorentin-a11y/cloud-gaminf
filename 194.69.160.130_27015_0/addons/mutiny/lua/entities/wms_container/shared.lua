-- oink.industries
-- lua source: addons/mutiny/lua/entities/wms_container/shared.lua
ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.RenderGroup = RENDERGROUP_TRANSLUCENT

ENT.Spawnable = true
ENT.AdminSpawnable = true

local tSlotPos = {
    [ 1 ] = { x = -6.8, y = -2.8 },
    [ 2 ] = { x = 0, y = -2.8 },
    [ 3 ] = { x = 6.8, y = -2.8 },
    [ 4 ] = { x = -6.8, y = 2.8 },
    [ 5 ] = { x = 0, y = 2.8 },
    [ 6 ] = { x = 6.8, y = 2.8 }
}

function ENT:GetSlotPos( iSlot )
    return tSlotPos[ iSlot ] or { x = 0, y = 0 }
end

function ENT:GetSellPrice()
    local tInv = Winemaking:GetInventory( self )
    if not tInv or not istable( tInv ) or table.IsEmpty( tInv ) then
        return 0
    end

    if Winemaking.GetWineBoxPrice then
        return Winemaking:GetWineBoxPrice( tInv )
    end

    local iSellPrice = 0

	for iSlot, iVariety in pairs( tInv ) do
		if ( iVariety == 0 ) or not Winemaking.WineVariety[ iVariety ] then
            continue
        end

        iSellPrice = ( iSellPrice + ( Winemaking.WineVariety[ iVariety ].sellPrice or 0 ) )
	end

    return iSellPrice
end

