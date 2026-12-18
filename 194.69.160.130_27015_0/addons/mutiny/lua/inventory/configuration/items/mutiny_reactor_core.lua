-- oink.industries
-- lua source: addons/mutiny/lua/inventory/configuration/items/mutiny_reactor_core.lua
local ITEM = XeninInventory:CreateItemV2()
ITEM:SetMaxStack(1)
ITEM:SetModel("models/mutiny_reactor/reactor_core.mdl")

ITEM:SetDescription(function(self, tbl)
    return {
        "RBMK reactor vessel.",
        "Deploy on the ground, then load 8 fuel rods.",
    }
end)

ITEM:AddDrop(function(self, ply, ent, tbl, tr)
    if SERVER then
        local LIMIT = 2
        local n = 0
        for _, e in ipairs(ents.FindByClass("mutiny_reactor_core")) do
            if IsValid(e) and e ~= ent and zclib.Player.GetOwnerID(e) == ply:SteamID() then n = n + 1 end
        end
        if n >= LIMIT then
            SafeRemoveEntity(ent)
            local inv = ply.XeninInventory and ply:XeninInventory()
            if inv then inv:AddV2("mutiny_reactor_core", "mutiny_reactor_core", 1, {}) end
            DarkRP.notify(ply, 1, 5, "You can only have " .. LIMIT .. " reactors deployed.")
            return
        end
    end
    zclib.Player.SetOwner(ent, ply)
end)

function ITEM:GetData(ent)
    return {}
end

function ITEM:GetDisplayName(item)
    return "Nuclear Reactor (RBMK)"
end

function ITEM:GetName(item)
    return "Nuclear Reactor (RBMK)"
end

ITEM:Register("mutiny_reactor_core")

