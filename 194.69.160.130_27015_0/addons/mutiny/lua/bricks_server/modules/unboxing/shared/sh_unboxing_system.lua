-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/shared/sh_unboxing_system.lua
CreateConVar("brs_unboxing_ignore_legacy_boostercards", 0, {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "If set to 1, legacy boostercards will be ignored when parsing inventories and items.")

BRS_UNBOXING_SALE_ENABLED = true
BRS_UNBOXING_SALE_DISCOUNT = 0.25

BRS_UNBOXING_HIDDEN_CASES = {
    [19945] = true,
}

BRS_UNBOXING_HIDDEN_STORE_CATEGORIES = {
    ["Special Items"] = true,
}

function BRICKS_SERVER.UNBOXING.Func.IsStoreItemListed(storeKey)
    local storeConfig = BRICKS_SERVER.CONFIG.UNBOXING.Store
    local shopItemConfig = storeConfig and storeConfig.Items and storeConfig.Items[storeKey]
    if not shopItemConfig or not isstring(shopItemConfig.GlobalKey) then return false end

    local configItemTable, itemKey = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(shopItemConfig.GlobalKey)
    if not configItemTable or BRS_UNBOXING_HIDDEN_CASES[tonumber(itemKey)] then return false end

    for _, featuredKey in ipairs(storeConfig.Featured or {}) do
        if featuredKey == storeKey then return true end
    end

    local category = (storeConfig.Categories or {})[shopItemConfig.Category]
    return category ~= nil and not BRS_UNBOXING_HIDDEN_STORE_CATEGORIES[category.Name]
end

function BRICKS_SERVER.UNBOXING.Func.GetSalePrice(price, globalKey)
    if globalKey == "CASE_69880" then return price, false end
    if not BRS_UNBOXING_SALE_ENABLED then return price, false end
    if not globalKey or not string.StartWith(globalKey, "CASE_") then return price, false end

    local itemTable = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(globalKey)
    if not itemTable then return price, false end
    if globalKey == "CASE_800000" then return price, false end

    return math.floor(price * (1 - BRS_UNBOXING_SALE_DISCOUNT)), true
end

local playerMeta = FindMetaTable("Player")
function playerMeta:GetUnboxingInventory()
    if ( SERVER ) then
        return self.BRS_UNBOXING_INVENTORY or {}
    elseif ( CLIENT ) then
        if ( self == LocalPlayer() ) then
            return BRS_UNBOXING_INVENTORY or {}
        else
            return self.BRS_UNBOXING_INVENTORY or {}
        end
    end
end

function playerMeta:GetUnboxingInventoryData()
    if ( SERVER ) then
        return self.BRS_UNBOXING_INVENTORYDATA or {}
    elseif ( CLIENT ) then
        if ( self == LocalPlayer() ) then
            return BRS_UNBOXING_INVENTORYDATA or {}
        else
            return self.BRS_UNBOXING_INVENTORYDATA or {}
        end
    end
end

function playerMeta:GetUnboxingStats()
    if ( SERVER ) then
        return self.BRS_UNBOXING_STATS or {}
    elseif ( CLIENT ) then
        if ( self == LocalPlayer() ) then
            return BRS_UNBOXING_STATS or {}
        else
            return self.BRS_UNBOXING_STATS or {}
        end
    end
end

function playerMeta:UnboxingCanOpenCase( caseKey )
    local configItemTable = BRICKS_SERVER.CONFIG.UNBOXING.Cases[caseKey]

    if ( not configItemTable ) then return false, BRICKS_SERVER.Func.L( "unboxingCaseNotExists" ) end

    return true
end

function playerMeta:UnboxingIsItemEquipped( globalKey )
    local plyInventoryData = self:GetUnboxingInventoryData()

    if ( plyInventoryData[globalKey] and plyInventoryData[globalKey].Equipped == true ) then
        return true
    end

    return false
end

function playerMeta:UnboxingIsItemPurgeEquipped( globalKey )
    if ( self.Unboxing_PurgeEquippedKey == globalKey ) then
        return true
    end

    return false
end

function playerMeta:GetUnboxingStat( stat )
    return self:GetUnboxingStats()[stat] or 0
end

if (SERVER) then
    util.AddNetworkString("BRS_Unboxing_PurgeEquip")
    util.AddNetworkString("BRS_Unboxing_PurgeUnEquip")
else
    net.Receive("BRS_Unboxing_PurgeEquip", function()
        local equipped = net.ReadString()

        local configItemTable = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(equipped)
        LocalPlayer().Unboxing_PurgeEquippedKey = equipped == "" and nil or equipped
        LocalPlayer().Unboxing_PurgeEquipped = configItemTable.wep == "" and nil or configItemTable.wep

        hook.Run("BRS.Hooks.FillUnboxingInventory")
    end)

    net.Receive("BRS_Unboxing_PurgeUnEquip", function()
        LocalPlayer().Unboxing_PurgeEquippedKey = nil
        LocalPlayer().Unboxing_PurgeEquipped = nil
        hook.Run("BRS.Hooks.FillUnboxingInventory")
    end)
end

if (CLIENT) then
    net.Receive("BRS_BoosterCard" , function()
        local lply = LocalPlayer()
        lply.boosters = net.ReadTable()

        local plyPurge = lply.Unboxing_PurgeEquipped
        if (plyPurge) then
            local plyPurgeNum
            if plyPurge:sub(1, 5) == "ITEM_" then
                plyPurgeNum = plyPurge:sub(6)
            else
                plyPurgeNum = plyPurge
            end
            for k,v in pairs(lply.boosters) do
                if (k == plyPurge or k == plyPurgeNum or k == tonumber(plyPurgeNum)) then
                    if not v then
                        lply.Unboxing_PurgeEquipped = nil
                    end
                end
            end
        end

        hook.Run("BRS.Hooks.FillUnboxingInventory")
    end)
end

function playerMeta:IsBoosterCardActive(item)
    if (not item) then return false end

    if (SERVER) then
        if (self.boosters == nil) then
            self:SyncBoosterCardData()
            return
        end
    else
        if (self.boosters == nil) then
            net.Start("BRS_BoosterCard")
            net.SendToServer()
            return
        end
    end

    if (self.boosters[item]) then
        return self.boosters[item]
    end

    return false
end

local typeToTable = {
    ["ITEM"] = "Items",
    ["BC"] = "Items",
    ["SK"] = "Items",
    ["PET"] = "Items",
    ["CASE"] = "Cases",
    ["KEY"] = "Keys",
}

local stripUntil = function(str, char)
    if type(str) ~= "string" then return str end
    local index = string.find(str, char, 1, true)
    if index then
        return string.sub(str, 1, index - 1)
    end
    return str
end

function BRICKS_SERVER.UNBOXING.Func.GetPrefixFromGlobalKey( globalKey )
    return stripUntil( globalKey, "_" )
end

function BRICKS_SERVER.UNBOXING.Func.GetItemIDFromGlobalKey( globalKey )
    local prefix = BRICKS_SERVER.UNBOXING.Func.GetPrefixFromGlobalKey( globalKey )
    local id = globalKey:match( "%d+" )

    if ( prefix == "BC" ) then
        local boosterData = BoosterCards:DecodeItem( globalKey )
        id = boosterData.BaseID
    end

    return id
end

local CACHE_MAX = 50000
local cache, cacheSize = {}, 0

local function remember(globalKey, configItemTable, itemKey, ctype)
    if cacheSize >= CACHE_MAX then
        cache, cacheSize = {}, 0
    end
    cache[globalKey] = { configItemTable = configItemTable, itemKey = itemKey, ctype = ctype }
    cacheSize = cacheSize + 1
end

local function forget()
    cache, cacheSize = {}, 0
end
hook.Add("BRS.Hooks.ConfigUpdated", "BRS.Unboxing.ItemCache", forget)
hook.Add("BRS.Hooks.ConfigReceived", "BRS.Unboxing.ItemCache", forget)

function BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(globalKey)
    local hit = cache[globalKey]
    if hit then
        return hit.configItemTable, hit.itemKey, hit.ctype
    end

    if globalKey == "NAMETAG" then
        local result = {Name = "Nametag", Rarity = "Uncommon", Type = "Nametag", Model = "models/props_lab/clipboard.mdl"}
        remember(globalKey, result, 0, "ITEM")
        return result, 0, "ITEM"
    end

    if BRS_CRYSTALS and BRS_CRYSTALS.IsCrystalKey(globalKey) then
        local crystalType = BRS_CRYSTALS.TypeFromGlobalKey(globalKey)
        local result = crystalType and BRS_CRYSTALS.GetItemConfig(crystalType)
        if not result then return nil end
        remember(globalKey, result, 0, "ITEM")
        return result, 0, "ITEM"
    end

    if string.sub(globalKey, 1, 8) == "STORAGE_" then
        local nm = "Storage Unit"
        if CLIENT and BRS_STORAGE and BRS_STORAGE.Names and BRS_STORAGE.Names[globalKey] and BRS_STORAGE.Names[globalKey] ~= "" then
            nm = BRS_STORAGE.Names[globalKey]
        end
        local result = {Name = nm, Rarity = "Uncommon", Type = "Storage", Model = "models/props_junk/wood_crate001a.mdl"}
        return result, 0, "STORAGE"
    end

    if string.sub(globalKey, 1, 7) == "RENTED_" then
        if BRICKS_SERVER.CONFIG.UNBOXING == nil then return nil end
        local items = BRICKS_SERVER.CONFIG.UNBOXING.Items

        local rest = string.sub(globalKey, 8)
        if string.sub(rest, 1, 3) == "BC_" and BoosterCards then
            local boosterData = BoosterCards:DecodeItem(rest)
            if boosterData and boosterData.BaseID then
                local base = items and (items[boosterData.BaseID] or items[tostring(boosterData.BaseID)])
                if base then
                    local cfg = table.Copy(base)
                    cfg.BoosterData = boosterData
                    return cfg, boosterData.BaseID, "ITEM"
                end
            end
            return nil
        end

        if string.sub(rest, 1, 3) == "SK_" and BRICKS_SERVER.UNBOXING.StatKnives then
            local decoded = BRICKS_SERVER.UNBOXING.StatKnives:DecodeID(rest)
            if not decoded then return nil end

            local base = items and (items[decoded.globalKey] or items[tostring(decoded.globalKey)])
            if not base then return nil end

            local cfg = table.Copy(base)
            cfg.StatKnifeData = decoded
            return cfg, decoded.globalKey, "ITEM"
        end

        local numID = tonumber(globalKey:match("%d+"))
        local base = numID and items and (items[numID] or items[tostring(numID)])
        if not base then return nil end
        return base, numID, "ITEM"
    end

    if BRICKS_SERVER.CONFIG.UNBOXING == nil then
        return nil
    end

    local ctype = stripUntil(globalKey, "_")
    local configItemTable, itemKey

    if ctype == "BC" then
        local boosterData = BoosterCards:DecodeItem(globalKey)
        if boosterData then
            itemKey = boosterData.BaseID
            local base = BRICKS_SERVER.CONFIG.UNBOXING.Items[itemKey]
            if base then
                configItemTable = table.Copy(base)
                configItemTable.BoosterData = boosterData
            end
        end
    elseif ctype == "SK" and BRICKS_SERVER.UNBOXING.StatKnives then
        local decoded = BRICKS_SERVER.UNBOXING.StatKnives:DecodeID(globalKey)
        if decoded then
            itemKey = decoded.globalKey
            local base = BRICKS_SERVER.CONFIG.UNBOXING.Items[itemKey]
            if base then
                configItemTable = table.Copy(base)
                configItemTable.StatKnifeData = decoded
            end
        end
    else
        itemKey = tonumber(globalKey:match("%d+"))
    end

    local typeTbl = BRICKS_SERVER.CONFIG.UNBOXING[typeToTable[ctype]]
    configItemTable = configItemTable or (typeTbl and (typeTbl[itemKey] or typeTbl[tostring(itemKey)])) or nil

    if not configItemTable then return end

    if ctype == "ITEM" and configItemTable.Type == "BoosterCard" then
        local ignore = GetConVar("brs_unboxing_ignore_legacy_boostercards"):GetBool()

        if ignore then return end
    end

    if ctype == "BC" or ctype == "SK" or ctype == "PET" or globalKey == ctype .. "_" .. tostring(itemKey) then
        remember(globalKey, configItemTable, itemKey, ctype)
    end

    return configItemTable, itemKey, ctype
end

function BRICKS_SERVER.UNBOXING.Func.GetCaseRarities( caseKey )
    local caseTable = BRICKS_SERVER.CONFIG.UNBOXING.Cases[tonumber(caseKey) or caseKey]
    if not caseTable or not caseTable.Items then return {} end
    local rarities = {}
    for itemGlobalKey, _ in pairs(caseTable.Items) do
        local cfg = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(itemGlobalKey)
        if cfg and cfg.Rarity then
            rarities[cfg.Rarity] = true
        end
    end
    return rarities
end

function BRICKS_SERVER.UNBOXING.Func.UnpackItemsTable( itemsTable )
    local unpackTable = {}

    for k, v in pairs( itemsTable ) do
        table.insert( unpackTable, k )
        table.insert( unpackTable, v )
    end

    return unpack( unpackTable )
end

function BRICKS_SERVER.UNBOXING.Func.CanAffordCurrency( ply, amount, currency )
    if ( currency and BRICKS_SERVER.DEVCONFIG.Currencies[currency] ) then
        return BRICKS_SERVER.DEVCONFIG.Currencies[currency].getFunction( ply ) >= amount
    else
        return BRICKS_SERVER.DEVCONFIG.Currencies[BRICKS_SERVER.UNBOXING.LUACFG.DefaultCurrency].getFunction( ply ) >= amount
    end
end

function BRICKS_SERVER.UNBOXING.Func.FormatCurrency( amount, currency )
    if ( currency and BRICKS_SERVER.DEVCONFIG.Currencies[currency] ) then
        return BRICKS_SERVER.DEVCONFIG.Currencies[currency].formatFunction( amount )
    else
        return BRICKS_SERVER.DEVCONFIG.Currencies[BRICKS_SERVER.UNBOXING.LUACFG.DefaultCurrency].formatFunction( amount )
    end
end

