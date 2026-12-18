-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/submodules/trading/client/cl_unboxing_trading.lua
local PlyMeta = FindMetaTable("Player")
local PlySteamID64 = PlyMeta.SteamID64
local PlyNick = PlyMeta.Nick
local PlyTeam = PlyMeta.Team
local LocalPlayer = LocalPlayer

BRICKS_SERVER.TEMP.UnboxingTrades = BRICKS_SERVER.TEMP.UnboxingTrades or {}

net.Receive( "BRS.Net.SendUnboxingTradeReturn", function()
    local plySteamID64 = net.ReadString()
    local plyIsSender = net.ReadBool()

    local localPlayerSteamID64 = PlySteamID64(LocalPlayer())
    if( plyIsSender ) then
        if( not BRICKS_SERVER.TEMP.UnboxingTrades[localPlayerSteamID64] ) then
            BRICKS_SERVER.TEMP.UnboxingTrades[localPlayerSteamID64] = {}
        end

        BRICKS_SERVER.TEMP.UnboxingTrades[localPlayerSteamID64][plySteamID64] = {}
    else
        if( not BRICKS_SERVER.TEMP.UnboxingTrades[plySteamID64] ) then
            BRICKS_SERVER.TEMP.UnboxingTrades[plySteamID64] = {}
        end

        BRICKS_SERVER.TEMP.UnboxingTrades[plySteamID64][localPlayerSteamID64] = {}
    end

    hook.Run( "BRS.Hooks.RefreshUnboxingTrades" )
end )

net.Receive( "BRS.Net.CancelUnboxingTradeReturn", function()
    local plySteamID64 = net.ReadString()
    local plyIsSender = net.ReadBool()

    local localPlayerSteamID64 = PlySteamID64(LocalPlayer())
    if( plyIsSender ) then
        if( BRICKS_SERVER.TEMP.UnboxingTrades[localPlayerSteamID64] ) then
            BRICKS_SERVER.TEMP.UnboxingTrades[localPlayerSteamID64][plySteamID64] = nil
        end
    else
        if( BRICKS_SERVER.TEMP.UnboxingTrades[plySteamID64] ) then
            BRICKS_SERVER.TEMP.UnboxingTrades[plySteamID64][localPlayerSteamID64] = nil
        end
    end

    hook.Run( "BRS.Hooks.RefreshUnboxingTrades" )
end )

net.Receive( "BRS.Net.AcceptUnboxingTradeReturn", function()
    local partnerSteamID64 = net.ReadString()
    local partnerIsSender = net.ReadBool()

    local newTradeTable = {
        Active = true,
        ReceiverItems = {},
        SenderItems = {},
        ReceiverCurrencies = {},
        SenderCurrencies = {},
        ChatTable = {}
    }

    local senderSteamID64 = (partnerIsSender and partnerSteamID64) or PlySteamID64(LocalPlayer())
    local receiverSteamID64 = (partnerIsSender and PlySteamID64(LocalPlayer())) or partnerSteamID64

    if( BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64] and BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64][senderSteamID64] ) then
        BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64][senderSteamID64] = newTradeTable
    end

    BRICKS_SERVER.UNBOXING.Func.OpenXeninMenu()

    hook.Run( "BRS.Hooks.OpenUnboxingTradePageXenin" )

    hook.Run( "BRS.Hooks.OpenUnboxingTrade", partnerSteamID64, partnerIsSender )
end )

net.Receive( "BRS.Net.CancelUnboxingActiveTradeReturn", function()
    local partnerSteamID64 = net.ReadString()
    local partnerIsSender = net.ReadBool()

    local senderSteamID64 = (partnerIsSender and partnerSteamID64) or PlySteamID64(LocalPlayer())
    local receiverSteamID64 = (partnerIsSender and PlySteamID64(LocalPlayer())) or partnerSteamID64

    if( BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64] and BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64][senderSteamID64] ) then
        BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64][senderSteamID64] = nil
    end

    hook.Run( "BRS.Hooks.CancelUnboxingTrade" )
end )

net.Receive( "BRS.Net.UnboxingActiveTradeAddItemReturn", function()
    local partnerSteamID64 = net.ReadString()
    local partnerIsSender = net.ReadBool()
    local partnerMadeChange = net.ReadBool()
    local globalKey = net.ReadString()
    local itemAmount = net.ReadUInt( 16 )
    local skinMaterial = net.ReadString()
    local skinName = net.ReadString()
    local nametag = net.ReadString()
    local crystal = net.ReadString()

    local senderSteamID64 = (partnerIsSender and partnerSteamID64) or PlySteamID64(LocalPlayer())
    local receiverSteamID64 = (partnerIsSender and PlySteamID64(LocalPlayer())) or partnerSteamID64

    if( BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64] and BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64][senderSteamID64] ) then
        local tradeRef = BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64][senderSteamID64]
        tradeRef.SenderItemInstanceData = tradeRef.SenderItemInstanceData or {}
        tradeRef.ReceiverItemInstanceData = tradeRef.ReceiverItemInstanceData or {}

        local instanceData
        if skinMaterial ~= "" or nametag ~= "" or crystal ~= "" then
            instanceData = {}
            if skinMaterial ~= "" then
                instanceData.Skin = { material = skinMaterial, name = skinName }
            end
            if nametag ~= "" then
                instanceData.Nametag = nametag
            end
            if crystal ~= "" then
                instanceData.Crystal = crystal
            end
        end

        local oldAmount = 0
        if( (partnerIsSender and partnerMadeChange) or (not partnerIsSender and not partnerMadeChange) ) then
            oldAmount = tradeRef.SenderItems[globalKey] or 0
            tradeRef.SenderItems[globalKey] = (itemAmount > 0 and itemAmount) or nil
            if itemAmount > 0 then
                tradeRef.SenderItemInstanceData[globalKey] = instanceData
            else
                tradeRef.SenderItemInstanceData[globalKey] = nil
            end
        else
            oldAmount = tradeRef.ReceiverItems[globalKey] or 0
            tradeRef.ReceiverItems[globalKey] = (itemAmount > 0 and itemAmount) or nil
            if itemAmount > 0 then
                tradeRef.ReceiverItemInstanceData[globalKey] = instanceData
            else
                tradeRef.ReceiverItemInstanceData[globalKey] = nil
            end
        end

        hook.Run( "BRS.Hooks.UpdateUnboxingTradeItems", partnerMadeChange )

        local configItemTable = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey( globalKey )
        local message
        local ply = player.GetBySteamID64( (partnerMadeChange and partnerSteamID64) or PlySteamID64(LocalPlayer()) )

        local changeAmount = itemAmount-oldAmount
        if( changeAmount > 0 ) then
            if (oldAmount < 1) then
                message = string.format("%s offered%s%s%s.", ply:Nick(), changeAmount > 1 and " " .. changeAmount .. " " or " ", configItemTable.Name, changeAmount > 1 and "(s)" or "" )
            else
                message = string.format("%s added %s %s%s to their offer.", ply:Nick(), changeAmount, configItemTable.Name, changeAmount > 1 and "(s)" or "" )
            end
        else
            message = string.format("%s removed%s%s%s from their offer.", ply:Nick(), math.abs( oldAmount ) > 1 and " " .. math.abs( changeAmount ) .. " " or " ", configItemTable.Name, math.abs( changeAmount ) > 1 and "(s)" or "" )
        end

        local messageKey = table.insert( BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64][senderSteamID64].ChatTable, { BRICKS_SERVER.UNBOXING.ServerUnix, message, (partnerMadeChange and partnerSteamID64) or PlySteamID64(LocalPlayer()), true } )
        hook.Run( "BRS.Hooks.AddUnboxingChatMessage", messageKey )
    end
end )

net.Receive( "BRS.Net.UnboxingActiveTradeAddCurrencyReturn", function()
    local partnerSteamID64 = net.ReadString()
    local partnerIsSender = net.ReadBool()
    local partnerMadeChange = net.ReadBool()
    local currencyKey = net.ReadString()
    local currencyAmount = net.ReadDouble()

    local senderSteamID64 = (partnerIsSender and partnerSteamID64) or PlySteamID64(LocalPlayer())
    local receiverSteamID64 = (partnerIsSender and PlySteamID64(LocalPlayer())) or partnerSteamID64

    if( BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64] and BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64][senderSteamID64] ) then
        local oldAmount = 0
        if( (partnerIsSender and partnerMadeChange) or (not partnerIsSender and not partnerMadeChange) ) then
            oldAmount = BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64][senderSteamID64].SenderCurrencies[currencyKey] or 0
            BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64][senderSteamID64].SenderCurrencies[currencyKey] = (currencyAmount > 0 and currencyAmount) or nil
        else
            oldAmount = BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64][senderSteamID64].ReceiverCurrencies[currencyKey] or 0
            BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64][senderSteamID64].ReceiverCurrencies[currencyKey] = (currencyAmount > 0 and currencyAmount) or nil
        end

        hook.Run( "BRS.Hooks.UpdateUnboxingTradeCurrencies", partnerMadeChange )

        local devConfigTable = BRICKS_SERVER.DEVCONFIG.Currencies[currencyKey]
        local message
        local ply = player.GetBySteamID64( (partnerMadeChange and partnerSteamID64) or PlySteamID64(LocalPlayer()) )

        local changeAmount = currencyAmount-oldAmount
        if( changeAmount > 0 ) then
            if (oldAmount < 1) then
                message = string.format("%s offered %s.", ply:Nick(), devConfigTable.formatFunction( changeAmount ), devConfigTable.Name )
            else
                message = string.format("%s added %s to their offer.", ply:Nick(), devConfigTable.formatFunction( changeAmount ) )
            end
        else
            message = string.format("%s removed %s from their offer.", ply:Nick(), devConfigTable.formatFunction( math.abs( changeAmount ) ) )
        end

        local messageKey = table.insert( BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64][senderSteamID64].ChatTable, { BRICKS_SERVER.UNBOXING.ServerUnix, message, (partnerMadeChange and partnerSteamID64) or PlySteamID64(LocalPlayer()), true } )
        hook.Run( "BRS.Hooks.AddUnboxingChatMessage", messageKey )
    end
end )

net.Receive( "BRS.Net.UnboxingActiveTradeSendChatReturn", function()
    local partnerSteamID64 = net.ReadString()
    local partnerIsSender = net.ReadBool()
    local partnerMadeChange = net.ReadBool()
    local message = net.ReadString()

    local senderSteamID64 = (partnerIsSender and partnerSteamID64) or PlySteamID64(LocalPlayer())
    local receiverSteamID64 = (partnerIsSender and PlySteamID64(LocalPlayer())) or partnerSteamID64

    if( BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64] and BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64][senderSteamID64] ) then
        local messageKey = table.insert( BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64][senderSteamID64].ChatTable, { BRICKS_SERVER.UNBOXING.ServerUnix, message, (partnerMadeChange and partnerSteamID64) or PlySteamID64(LocalPlayer()) } )
        hook.Run( "BRS.Hooks.AddUnboxingChatMessage", messageKey )
    end
end )

net.Receive( "BRS.Net.AcceptUnboxingActiveTradeReturn", function()
    local partnerSteamID64 = net.ReadString()
    local partnerIsSender = net.ReadBool()
    local partnerMadeChange = net.ReadBool()
    local newValue = net.ReadBool()

    local senderSteamID64 = (partnerIsSender and partnerSteamID64) or PlySteamID64(LocalPlayer())
    local receiverSteamID64 = (partnerIsSender and PlySteamID64(LocalPlayer())) or partnerSteamID64

    if( BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64] and BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64][senderSteamID64] ) then
        if( (partnerIsSender and partnerMadeChange) or (not partnerIsSender and not partnerMadeChange) ) then
            BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64][senderSteamID64].SenderAccepted = newValue
        else
            BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64][senderSteamID64].ReceiverAccepted = newValue
        end

        hook.Run( "BRS.Hooks.UpdateUnboxingTradeStatus" )

        local ply = player.GetBySteamID64( (partnerMadeChange and partnerSteamID64) or PlySteamID64(LocalPlayer()) )

        local message = string.format("%s accepted the trade offer.", ply:Nick() )

        local messageKey = table.insert( BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64][senderSteamID64].ChatTable, {
            BRICKS_SERVER.UNBOXING.ServerUnix,
            message,
            true
        } )
        hook.Run( "BRS.Hooks.AddUnboxingChatMessage", messageKey )
    end
end )

net.Receive( "BRS.Net.ConfirmUnboxingActiveTradeReturn", function()
    local partnerSteamID64 = net.ReadString()
    local partnerIsSender = net.ReadBool()
    local partnerMadeChange = net.ReadBool()
    local newValue = net.ReadBool()

    local senderSteamID64 = (partnerIsSender and partnerSteamID64) or PlySteamID64(LocalPlayer())
    local receiverSteamID64 = (partnerIsSender and PlySteamID64(LocalPlayer())) or partnerSteamID64

    if( BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64] and BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64][senderSteamID64] ) then
        if( (partnerIsSender and partnerMadeChange) or (not partnerIsSender and not partnerMadeChange) ) then
            BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64][senderSteamID64].SenderConfirmed = newValue
        else
            BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64][senderSteamID64].ReceiverConfirmed = newValue
        end

        hook.Run( "BRS.Hooks.UpdateUnboxingTradeStatus" )

        local ply = player.GetBySteamID64( (partnerMadeChange and partnerSteamID64) or PlySteamID64(LocalPlayer()) )

        local message = string.format("%s confirmed the trade offer.", ply:Nick() )

        local messageKey = table.insert( BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64][senderSteamID64].ChatTable, {
            BRICKS_SERVER.UNBOXING.ServerUnix,
            message, (partnerMadeChange and partnerSteamID64) or PlySteamID64(LocalPlayer()),
            true
        } )
        hook.Run( "BRS.Hooks.AddUnboxingChatMessage", messageKey )
    end
end )

net.Receive( "BRS.Net.ClearUnboxingActiveTradeStatus", function()
    local partnerSteamID64 = net.ReadString()
    local partnerIsSender = net.ReadBool()

    local senderSteamID64 = (partnerIsSender and partnerSteamID64) or PlySteamID64(LocalPlayer())
    local receiverSteamID64 = (partnerIsSender and PlySteamID64(LocalPlayer())) or partnerSteamID64

    if( BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64] and BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64][senderSteamID64] ) then
        BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64][senderSteamID64].SenderConfirmed = false
        BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64][senderSteamID64].ReceiverConfirmed = false
        BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64][senderSteamID64].SenderAccepted = false
        BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64][senderSteamID64].ReceiverAccepted = false

        hook.Run( "BRS.Hooks.UpdateUnboxingTradeStatus" )
    end
end )

net.Receive( "BRS.Net.CompleteUnboxingActiveTrade", function()
    local partnerSteamID64 = net.ReadString()
    local partnerIsSender = net.ReadBool()

    local tradeTable = LocalPlayer():GetUnboxingTradeTable(partnerSteamID64, partnerIsSender)

    if( not tradeTable ) then return end

    local senderSteamID64 = (partnerIsSender and partnerSteamID64) or PlySteamID64(LocalPlayer())
    local receiverSteamID64 = (partnerIsSender and PlySteamID64(LocalPlayer())) or partnerSteamID64

    if( BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64] and BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64][senderSteamID64] ) then
        BRICKS_SERVER.TEMP.UnboxingTrades[receiverSteamID64][senderSteamID64] = nil
    end

    hook.Run( "BRS.Hooks.CompleteUnboxingTrade", partnerSteamID64, partnerIsSender, tradeTable.SenderItems, tradeTable.ReceiverItems, tradeTable.SenderCurrencies, tradeTable.ReceiverCurrencies )
end )
