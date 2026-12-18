-- oink.industries
-- lua source: addons/mutiny/lua/inventory/configuration/items/mutiny_nuke_device.lua
local ITEM = XeninInventory:CreateItemV2()
ITEM:SetMaxStack(1)
ITEM:SetModel("models/failure/mk6/mk6.mdl")

ITEM:SetDescription(function(self, tbl)
    return {
        "A live nuclear device, courtesy of Nuclear Nadal.",
        "Drop it from your inventory to plant and arm it.",
        "Plant it where raiders can reach it.",
        "The whole server is told where it is.",
        "Defuse pays the raider, detonation pays you.",
    }
end)

ITEM:AddDrop(function(self, ply, ent, tbl, tr)
    if not (SERVER and MNadal and MNadal.Event) then
        SafeRemoveEntity(ent)
        return
    end
    local ok, reason = MNadal.Event.TryPlace(ply, ent)
    if not ok then
        SafeRemoveEntity(ent)
        local inv = ply.XeninInventory and ply:XeninInventory()
        if inv then inv:AddV2("mutiny_nuke_device", "mutiny_nuke_device", 1, {}) end
        DarkRP.notify(ply, 1, 5, reason or "You cannot plant it here.")
    end
end)

function ITEM:GetData(ent)
    return {}
end

function ITEM:GetDisplayName(item)
    return "Nuclear Device"
end

function ITEM:GetName(item)
    return "Nuclear Device"
end

ITEM:Register("mutiny_nuke_device")

