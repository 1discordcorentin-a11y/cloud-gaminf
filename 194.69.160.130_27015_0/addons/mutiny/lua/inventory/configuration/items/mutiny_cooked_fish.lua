-- oink.industries
-- lua source: addons/mutiny/lua/inventory/configuration/items/mutiny_cooked_fish.lua
local ITEM = XeninInventory:CreateItem()
ITEM.MaxStack = 1
ITEM.Model = "models/props_junk/wood_crate001a.mdl"
ITEM.Rarity = 1

local function drop(self, ply, ent, row)
    if SERVER and MUTINY_FISH_COOKING then MUTINY_FISH_COOKING.DropCookedSlot(ply, row.id) end
end

ITEM:AddAction("Drop", 2, drop)
ITEM:AddAction("Drop All", 3, drop)

function ITEM:CanStack() return false end
function ITEM:GetName() return "Cooked fish cargo" end
function ITEM:GetDisplayName(row)
    local data = row.data or {}
    return "Cooked fish cargo (" .. tostring(data.count or 0) .. " fish)"
end

function ITEM:GetData(ent)
    local batch = ent.MFCBatch or {}
    return {id = batch.id, count = batch.count, value = batch.value}
end

function ITEM:OnPickup(ply, ent)
    if SERVER and MUTINY_FISH_COOKING then return MUTINY_FISH_COOKING.PickupCookedBatch(ply, ent) end
end

function ITEM:CanPickUp(ent)
    return not ent.MFCBusy, "Cooked fish cargo is unavailable."
end

ITEM:Register("mutiny_cooked_fish")

