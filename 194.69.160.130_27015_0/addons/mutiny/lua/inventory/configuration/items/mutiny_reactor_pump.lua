-- oink.industries
-- lua source: addons/mutiny/lua/inventory/configuration/items/mutiny_reactor_pump.lua
local ITEM = XeninInventory:CreateItemV2()
ITEM:SetMaxStack(1)
ITEM:SetModel("models/mutiny_reactor/reactor_pump.mdl")

ITEM:SetDescription(function(self, tbl)
    return {
        "Reactor coolant pump.",
        "Deploy near your reactor and connect it to a loop.",
    }
end)

ITEM:AddDrop(function(self, ply, ent, tbl, tr)
    if SERVER then
        local LIMIT = 4
        local n = 0
        for _, e in ipairs(ents.FindByClass("mutiny_reactor_pump")) do
            if IsValid(e) and e ~= ent and zclib.Player.GetOwnerID(e) == ply:SteamID() then n = n + 1 end
        end
        if n >= LIMIT then
            SafeRemoveEntity(ent)
            local inv = ply.XeninInventory and ply:XeninInventory()
            if inv then inv:AddV2("mutiny_reactor_pump", "mutiny_reactor_pump", 1, {}) end
            DarkRP.notify(ply, 1, 5, "You can only have " .. LIMIT .. " coolant pumps deployed.")
            return
        end
    end
    zclib.Player.SetOwner(ent, ply)
end)

function ITEM:GetData(ent)
    return {}
end

function ITEM:GetDisplayName(item)
    return "Reactor Coolant Pump"
end

function ITEM:GetName(item)
    return "Reactor Coolant Pump"
end

ITEM:Register("mutiny_reactor_pump")

