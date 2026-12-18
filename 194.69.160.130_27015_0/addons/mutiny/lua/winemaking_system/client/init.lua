-- oink.industries
-- lua source: addons/mutiny/lua/winemaking_system/client/init.lua
local LocalPlayer = LocalPlayer

local function onInventoryUpdate( iEntIndex )
    if Winemaking.Inventories[ iEntIndex ] and table.IsEmpty( Winemaking.Inventories[ iEntIndex ] ) then
        Winemaking.Inventories[ iEntIndex ] = nil
    end

    local eEntity = Entity( iEntIndex )
    if not IsValid( eEntity ) then
        return
    end

    if ( eEntity == LocalPlayer() ) then
        if IsValid( Winemaking.Inventory ) then
    	    Winemaking:ShowInventory( false, true )
        end
        return
	end

    eEntity.bWMSInvInitialized = true

    local sClass = eEntity:GetClass()
    if ( sClass == "wms_bucket" ) then
        Winemaking:ShowInventory( eEntity, true )
        return
    end

    if ( sClass == "wms_container" ) then
        eEntity:BuildCSBottles()
        return
    end

    if ( sClass == "wms_crate" ) then
        Winemaking:UpdateCrate( eEntity )
    end
end

local tPacket = {

    [ 0 ] = function()
        local eEntity = net.ReadEntity()
        Winemaking:ShowEntEditor( eEntity )
    end,

    [ 1 ] = function()
    	local pPlayer = net.ReadEntity()
	    local bEquip = net.ReadBool()

        if not IsValid( pPlayer ) then
	        return
    	end

        if ( pPlayer == LocalPlayer() ) then
            timer.Simple( 0, function()
                if IsValid( Winemaking.Inventory ) then
                    Winemaking.Inventory:Remove()
                end
            end )
        end

        if bEquip then
            Winemaking:EquipBucket( pPlayer )
            return
        end

        Winemaking:DropBucket( pPlayer )
    end,

    [ 2 ] = function()
    	local sContents = net.ReadString()
        LocalPlayer().tWMSInventory = util.JSONToTable( sContents )

        if IsValid( Winemaking.Inventory ) then
            Winemaking:ShowInventory( false, true )
        end
    end,

    [ 3 ] = function()
        local iSellPrice = net.ReadUInt( 24 )
        local iDonatorReward = net.ReadUInt( 24 )
        local iResalePrice = net.ReadUInt( 24 )

        local eNPC = net.ReadEntity()

        Winemaking:NPCToast( eNPC, iSellPrice, iDonatorReward, iResalePrice )
    end,

    [ 4 ] = function()
        local eCrate = net.ReadEntity()
        Winemaking:OpenCrate( eCrate )
    end,

    [ 5 ] = function()
        local eBarrel = net.ReadEntity()
        local dToast = vgui.Create( "TLToast" )
        dToast:SetWide( ( ScrH() * .46 ) )
        dToast:MakePopup()
        dToast:SetBgBlur( false )
        dToast:SetHeader( Winemaking:L( "SealBarrel" ), nil, "TLib.Standard" )

        dToast:AddChoice( Winemaking:L( "Yes" ), function( dChoice )
            if IsValid( dToast.dClose ) then
                dToast.dClose:DoClickInternal()
            end

            net.Start( "WinemakingSystemNW" )
                net.WriteUInt( 11, 4 )
                net.WriteEntity( eBarrel )
            net.SendToServer()
        end )
        dToast:AddChoice( Winemaking:L( "No" ), function( dChoice )
            if IsValid( dToast.dClose ) then
                dToast.dClose:DoClickInternal()
            end
        end )

        dToast:Center()
    end,

    [ 6 ] = function()
        local eTank = net.ReadEntity()
        if not IsValid( eTank ) or ( eTank:GetClass() ~= "wms_tank" ) then
            return
        end

        if IsValid( eTank.eAttachedBottle ) or IsValid( eTank.eAttachedBarrel ) then
            return
        end

        local bOpen = eTank:GetOpenValve()
        local sChoice = Winemaking:L( "CloseValve" )

        local dToast = vgui.Create( "TLToast" )
        dToast:SetWide( ( ScrH() * .4 ) )
        dToast:MakePopup()
        dToast:SetBgBlur( false )

        if bOpen then
            dToast:SetHeader( Winemaking:L( "CloseValve" ) .. "?", nil, "TLib.Standard" )
        else
            local iWeight = eTank:GetWeight()
            local sLeft = TLib:FormatWeight( iWeight - math.floor( iWeight / Winemaking.Cfg.BottleWeight ) )

            dToast:SetHeader( Winemaking:L( "PurgeTank" ) .. "?", string.format( Winemaking:L( "UpToGramsLost" ), sLeft ), "TLib.Title" )
            sChoice = Winemaking:L( "OpenValve" )
        end

        dToast:AddChoice( sChoice, function( dChoice )
            if IsValid( dToast.dClose ) then
                dToast.dClose:DoClickInternal()
            end

            net.Start( "WinemakingSystemNW" )
                net.WriteUInt( 12, 4 )
                net.WriteEntity( eTank )
            net.SendToServer()
        end )

        dToast:AddChoice( Winemaking:L( "Cancel" ), function( dChoice )
            if IsValid( dToast.dClose ) then
                dToast.dClose:DoClickInternal()
            end
        end )

        dToast:Center()
    end,

    [ 7 ] = function()
        local iEntIndex = net.ReadUInt( 14 )
        local iMaxEntries = net.ReadUInt( 6 )

        if ( iMaxEntries == 0 ) then
            return
        end

        if not Winemaking.Inventories[ iEntIndex ] then
            Winemaking.Inventories[ iEntIndex ] = {}
        end

        for i = 1, iMaxEntries do
            local iAmount = net.ReadUInt( 14 )
            Winemaking.Inventories[ iEntIndex ][ i ] = ( ( iAmount > 0 ) and iAmount or nil )
        end

        onInventoryUpdate( iEntIndex )
    end,

    [ 8 ] = function()
        local iEntIndex = net.ReadUInt( 14 )
        local iItem = net.ReadUInt( 6 )
        local iAmount = net.ReadUInt( 14 )

        if not Winemaking.Inventories[ iEntIndex ] then
            Winemaking.Inventories[ iEntIndex ] = {}
        end

        Winemaking.Inventories[ iEntIndex ][ iItem ] = ( ( iAmount > 0 ) and iAmount or nil )
        onInventoryUpdate( iEntIndex )
    end,

    [ 9 ] = function()
        local iEntIndex = net.ReadUInt( 14 )

        Winemaking.Inventories[ iEntIndex ] = nil
        onInventoryUpdate( iEntIndex )
    end,

    [ 10 ] = function()
        local iEntIndex = net.ReadUInt( 14 )
        local iMaxEntries = net.ReadUInt( 6 )

        if not Winemaking.Inventories[ iEntIndex ] then
            Winemaking.Inventories[ iEntIndex ] = {}
        end

        for i = 1, iMaxEntries do
            local iAmount = net.ReadUInt( 14 )
            Winemaking.Inventories[ iEntIndex ][ i ] = ( ( iAmount > 0 ) and iAmount or nil )
        end

        onInventoryUpdate( iEntIndex )
    end,

    [ 11 ] = function()
        local iLevel = net.ReadUInt( 7 )
        Winemaking:SetAlcoholLevel( iLevel )
    end,

    [ 12 ] = function()
        local iItem = net.ReadUInt( 3 )
        local iNewAmount = net.ReadUInt( 6 )

        LocalPlayer().WMS_EntCount = LocalPlayer().WMS_EntCount or {}
        LocalPlayer().WMS_EntCount[ iItem ] = iNewAmount
    end,

    [ 13 ] = function()
        local iEntries = net.ReadUInt( 4 )

        Winemaking.Leaderboard = {}
        for i = 1, iEntries do
            local sSteamID = net.ReadString()
            local sName = net.ReadString()
            local sAvatarHash = net.ReadString()
            local fScore = net.ReadFloat()

            Winemaking.Leaderboard[ i ] = {
                [ "steamid" ] = sSteamID,
                [ "name" ] = sName,
                [ "avatarhash" ] = sAvatarHash,
                [ "score" ] = fScore
            }
        end

        table.SortByMember( Winemaking.Leaderboard, "score" )
    end,
    [ 14 ] = function()
        local sSteamID = net.ReadString()
        local fScore = net.ReadFloat()

        if not Winemaking.Leaderboard then
            return
        end

        for k, v in ipairs( Winemaking.Leaderboard ) do
            if ( v.steamid == sSteamID ) then
                v.score = fScore
            end
        end

        table.SortByMember( Winemaking.Leaderboard, "score" )
    end
}

net.Receive( "WinemakingSystemNW", function()
    local i = net.ReadUInt( 4 )
    if tPacket[ i ] then
        tPacket[ i ]()
    end
end )

