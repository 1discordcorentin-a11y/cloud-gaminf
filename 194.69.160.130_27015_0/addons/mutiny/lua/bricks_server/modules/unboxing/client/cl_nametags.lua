-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/client/cl_nametags.lua
local LocalPlayer = LocalPlayer
local activeNametags = {}

local function AddEntry(class, data, configItem)
    local nametag = data.Nametag
    local crystal = BRS_CRYSTALS and BRS_CRYSTALS.FromInstance(data) or nil
    if not nametag and not crystal then return end

    activeNametags[class] = {
        nametag = nametag,
        crystal = crystal,
        name = configItem.Name,
        rarity = configItem.Rarity
    }
end

local function RebuildNametagCache()
    activeNametags = {}
    local invData = BRS_UNBOXING_INVENTORYDATA or {}
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    local boosters = ply.boosters or {}

    for globalKey, active in pairs(boosters) do
        if not active then continue end
        if not invData[globalKey] then continue end

        local configItem = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(globalKey)
        if configItem and configItem.wep then
            AddEntry(configItem.wep, invData[globalKey], configItem)
        end
    end

    for globalKey, data in pairs(invData) do
        if not data.Equipped or not data.Nametag then continue end
        if not string.StartWith(globalKey, "ITEM_") then continue end

        local itemID = tonumber(string.sub(globalKey, 6))
        if not itemID then continue end

        local configItem = BRICKS_SERVER.CONFIG.UNBOXING.Items[itemID]
        if configItem and (configItem.Type == "PermWeapon" or configItem.Type == "SpecialPermWeapon") then
            if configItem.ReqInfo and configItem.ReqInfo[1] then
                AddEntry(configItem.ReqInfo[1], data, configItem)
            end
        end
    end
end

function BRICKS_SERVER_GetActiveNametag(weaponClass)
    local data = activeNametags[weaponClass]
    return data and data.nametag or nil
end

function BRICKS_SERVER_GetActiveCrystal(weaponClass)
    local data = activeNametags[weaponClass]
    return data and data.crystal or nil
end

local function DesiredName(original, data, skinData)
    local desired = original
    if skinData then
        desired = desired .. " | " .. skinData.name
    end
    if data and data.crystal then
        desired = BRS_CRYSTALS.DisplayName(desired, data.crystal)
    end
    if data and data.nametag then
        desired = "\"" .. data.nametag .. "\" " .. desired
    end
    return desired
end

local function ApplyNametagsToWeapons()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    for _, wep in pairs(ply:GetWeapons()) do
        if not IsValid(wep) then continue end

        local class = wep:GetClass()
        local data = activeNametags[class]
        local skinData = BRICKS_SERVER_GetActiveBoosterSkin and BRICKS_SERVER_GetActiveBoosterSkin(class)

        if data or skinData then
            local original = wep.BRS_OriginalPrintName or wep:GetPrintName()
            local desired = DesiredName(original, data, skinData)
            if wep.BRS_NametagApplied ~= desired then
                wep.BRS_OriginalPrintName = original
                wep.PrintName = desired
                wep.BRS_NametagApplied = desired
            end
        elseif wep.BRS_NametagApplied then
            wep.PrintName = wep.BRS_OriginalPrintName or wep:GetPrintName()
            wep.BRS_NametagApplied = nil
            wep.BRS_OriginalPrintName = nil
        end
    end
end

local function OnDataChanged()
    RebuildNametagCache()
    ApplyNametagsToWeapons()
end

hook.Add("BRS.Hooks.InventoryDataUpdated", "BRS.Nametag.Refresh", OnDataChanged)
hook.Add("BRS.Hooks.FillUnboxingInventory", "BRS.Nametag.Refresh", OnDataChanged)

hook.Add("HUDWeaponPickedUp", "BRS.Nametag.WeaponPickup", function(wep)
    if not IsValid(wep) then return end

    local class = wep:GetClass()
    local data = activeNametags[class]
    local skinData = BRICKS_SERVER_GetActiveBoosterSkin and BRICKS_SERVER_GetActiveBoosterSkin(class)

    if data or skinData then
        local original = wep.BRS_OriginalPrintName or wep:GetPrintName()
        wep.BRS_OriginalPrintName = original
        local desired = DesiredName(original, data, skinData)
        wep.PrintName = desired
        wep.BRS_NametagApplied = desired
    end
end)

timer.Simple(6, OnDataChanged)

