-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/client/cl_unboxing_admin.lua
BRICKS_SERVER.Func.AddConfigPage( BRICKS_SERVER.Func.L( "unboxingVariables" ), "bricks_server_config_unboxing", "unboxing" )
BRICKS_SERVER.Func.AddConfigPage( BRICKS_SERVER.Func.L( "unboxingItems" ), "bricks_server_config_unboxing_items", "unboxing" )
BRICKS_SERVER.Func.AddConfigPage( BRICKS_SERVER.Func.L( "unboxingCases" ), "bricks_server_config_unboxing_cases", "unboxing" )
BRICKS_SERVER.Func.AddConfigPage( BRICKS_SERVER.Func.L( "unboxingKeys" ), "bricks_server_config_unboxing_keys", "unboxing" )
BRICKS_SERVER.Func.AddConfigPage( BRICKS_SERVER.Func.L( "unboxingStoreFull" ), "bricks_server_config_unboxing_store", "unboxing" )
BRICKS_SERVER.Func.AddConfigPage( BRICKS_SERVER.Func.L( "unboxingNotifications" ), "bricks_server_config_unboxing_notifications", "unboxing" )
BRICKS_SERVER.Func.AddConfigPage( BRICKS_SERVER.Func.L( "unboxingCfgDrops" ), "bricks_server_config_unboxing_drops", "unboxing" )

function BRICKS_SERVER.Func.ConfigRemoveUnboxingItem( type, key )
    local globalKey = type .. "_" .. key

    if( type == "ITEM" ) then
        BS_ConfigCopyTable.UNBOXING.Items[key] = nil
    elseif( type == "CASE" ) then
        BS_ConfigCopyTable.UNBOXING.Cases[key] = nil
    elseif( type == "KEY" ) then
        BS_ConfigCopyTable.UNBOXING.Keys[key] = nil
    end

    BS_ConfigCopyTable.UNBOXING.UsedIDs = BS_ConfigCopyTable.UNBOXING.UsedIDs or {}
    BS_ConfigCopyTable.UNBOXING.UsedIDs[type] = BS_ConfigCopyTable.UNBOXING.UsedIDs[type] or {}
    BS_ConfigCopyTable.UNBOXING.UsedIDs[type][key] = true

    for k, v in pairs( BS_ConfigCopyTable.UNBOXING.Cases ) do
        if( v.Items and v.Items[globalKey] ) then
            v.Items[globalKey] = nil
        end
    end

    for k, v in pairs( BS_ConfigCopyTable.UNBOXING.Store.Items ) do
        if( v.GlobalKey == globalKey ) then
            BS_ConfigCopyTable.UNBOXING.Store.Items[k] = nil
        end
    end

    for k, v in pairs( BS_ConfigCopyTable.UNBOXING.Rewards ) do
        if( v[globalKey] ) then
            v[globalKey] = nil
        end
    end

    BS_ConfigCopyTable.UNBOXING.Drops.Items[globalKey] = nil

    BRICKS_SERVER.Func.ConfigChange( "UNBOXING" )
end

function BRICKS_SERVER.Func.ConfigGenerateUnboxingID( type )
    local longestUsedKey = 0
    if( BS_ConfigCopyTable.UNBOXING.UsedIDs and BS_ConfigCopyTable.UNBOXING.UsedIDs[type] ) then
        longestUsedKey = table.maxn( BS_ConfigCopyTable.UNBOXING.UsedIDs[type] )
    end

    local longestActiveKey = 0
    for k, v in pairs( ((type == "ITEM" and BS_ConfigCopyTable.UNBOXING.Items) or (type == "KEY" and BS_ConfigCopyTable.UNBOXING.Keys)) or BS_ConfigCopyTable.UNBOXING.Cases ) do
        longestActiveKey = math.max( longestActiveKey, tonumber(string.Replace( k, type .. "_", "" )) )
    end

    return math.max( longestUsedKey, longestActiveKey )+1
end

MUTINY_UNBOXADMIN = MUTINY_UNBOXADMIN or {}
local M = MUTINY_UNBOXADMIN

function M.Patch(p)
    local U = BRICKS_SERVER.CONFIG and BRICKS_SERVER.CONFIG.UNBOXING
    if not U or not istable(p) then return end
    if p.op == "case" then
        local case = U.Cases and U.Cases[tonumber(p.id) or -1]
        if not case then return end
        case.Items = case.Items or {}
        for _, gk in ipairs(p.del or {}) do case.Items[gk] = nil end
        for gk, v in pairs(p.set or {}) do case.Items[gk] = v end
    elseif p.op == "store" then
        U.Store = U.Store or {}
        U.Store.Items = U.Store.Items or {}
        local id = tonumber(p.id)
        if not id then return end
        if p.del then
            U.Store.Items[id] = nil
            if istable(p.featured) then U.Store.Featured = p.featured end
        elseif istable(p.entry) then
            local e = U.Store.Items[id] or {}
            e.GlobalKey = p.entry.GlobalKey
            e.Price = p.entry.Price
            e.Category = p.entry.Category
            e.Currency = p.entry.Currency
            U.Store.Items[id] = e
        end
    elseif p.op == "featured" then
        U.Store = U.Store or {}
        U.Store.Featured = istable(p.list) and p.list or {}
    elseif p.op == "reward" then
        if istable(U.Rewards) and tonumber(p.day) then U.Rewards[tonumber(p.day)] = { [p.key] = p.amount } end
    elseif p.op == "alert" then
        U.NotificationRarities = U.NotificationRarities or {}
        U.NotificationRarities[p.rarity] = p.on and true or nil
    elseif p.op == "var" and isstring(p.name) then
        U[p.name] = p.value
    end
end

function BRICKS_SERVER.UNBOXING.Func.OpenMenu(tab)
    local lp = LocalPlayer()
    if not IsValid(lp) or not BRICKS_SERVER.Func.HasAdminAccess(lp) then return end
    MutinyDelivery.Require("unbox.admin", function()
        MutinyDelivery.Require("unbox.admin_pages", function()
            M.Open(tab)
        end)
    end)
end

net.Receive("MUA.Open", function()
    BRICKS_SERVER.UNBOXING.Func.OpenMenu()
end)

net.Receive("MUA.Patch", function()
    local len = net.ReadUInt(16)
    local raw = net.ReadData(len)
    local json = raw and util.Decompress(raw)
    local patch = json and util.JSONToTable(json)
    if not istable(patch) then return end
    local ok, err = pcall(M.Patch, patch)
    if not ok then ErrorNoHalt("[MUTINY Unbox] patch failed: " .. tostring(err) .. "\n") end
    if M.Fire then M.Fire("patch", patch) end
end)

concommand.Add("unboxing_admin", function()
    BRICKS_SERVER.UNBOXING.Func.OpenMenu()
end)
