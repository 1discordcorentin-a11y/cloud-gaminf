-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/client/cl_spraycans.lua
local LocalPlayer = LocalPlayer
local activeBoosterSkins = {}

local function RebuildSkinCache()
    activeBoosterSkins = {}
    local invData = BRS_UNBOXING_INVENTORYDATA or {}
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    local boosters = ply.boosters or {}

    for globalKey, active in pairs(boosters) do
        if not active then continue end
        if not invData[globalKey] or not invData[globalKey].Skin then continue end

        local configItem = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(globalKey)
        if configItem and configItem.wep then
            activeBoosterSkins[configItem.wep] = {
                material = invData[globalKey].Skin.material,
                name = invData[globalKey].Skin.name,
                globalKey = globalKey
            }
        end
    end

    for globalKey, data in pairs(invData) do
        if not data.Equipped or not data.Skin then continue end
        if not string.StartWith(globalKey, "ITEM_") then continue end

        local itemID = tonumber(string.sub(globalKey, 6))
        if not itemID then continue end

        local configItem = BRICKS_SERVER.CONFIG.UNBOXING.Items[itemID]
        if configItem and (configItem.Type == "PermWeapon" or configItem.Type == "SpecialPermWeapon") then
            if configItem.ReqInfo and configItem.ReqInfo[1] then
                activeBoosterSkins[configItem.ReqInfo[1]] = {
                    material = data.Skin.material,
                    name = data.Skin.name,
                    globalKey = globalKey
                }
            end
        end
    end
end

function BRICKS_SERVER_GetActiveBoosterSkin(weaponClass)
    return activeBoosterSkins[weaponClass]
end

local function InvalidateHeldWeaponSkins()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    for _, wep in ipairs(ply:GetWeapons()) do
        if IsValid(wep) then
            wep.__skinSet = false
        end
    end
end

local function OnDataChanged()
    RebuildSkinCache()
    InvalidateHeldWeaponSkins()
end

hook.Add("BRS.Hooks.InventoryDataUpdated", "BRS.SprayCan.Refresh", OnDataChanged)
hook.Add("BRS.Hooks.FillUnboxingInventory", "BRS.SprayCan.Refresh", OnDataChanged)

timer.Simple(6, OnDataChanged)

