-- oink.industries
-- lua source: addons/mutiny/lua/inventory/configuration/items/mutiny_organ.lua
local ITEM = XeninInventory:CreateItem()
ITEM.MaxStack = 1
ITEM.Model = "models/props_lab/jar01a.mdl"

local function drop(self, ply, ent, row)
    if SERVER and MUTINY_ORGANS and MUTINY_ORGANS.DropSlotData then MUTINY_ORGANS.DropSlotData(ply, row) end
end

ITEM:AddAction("Drop", 2, drop)

local function info(row)
    local MO = MUTINY_ORGANS
    if not MO then return end
    if isentity(row) and IsValid(row) and row.GetOrgan then return MO.Organs[row:GetOrgan()], row:GetQuality() end
    local data = istable(row) and row.data
    if istable(data) then return MO.Organs[data.organ], data.q end
end

function ITEM:CanStack() return false end
function ITEM:GetName() return "Organ" end

function ITEM:GetDisplayName(row)
    local def, q = info(row)
    if not def then return "Organ" end
    return def.name .. " (" .. MUTINY_ORGANS.Grade(q) .. ")"
end

function ITEM:GetData(ent)
    return table.Copy(ent.MOData or {})
end

function ITEM:OnPickup(ply, ent)
    if SERVER and MUTINY_ORGANS then return MUTINY_ORGANS.PickupOrgan(ply, ent) end
end

function ITEM:CanPickUp(ent)
    return not ent.MOBusy, "That jar is busy."
end

ITEM:Register("mutiny_organ")

