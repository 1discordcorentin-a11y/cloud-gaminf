-- oink.industries
-- lua source: addons/mutiny/lua/inventory/configuration/items/mutiny_reactor_panel.lua
local ITEM = XeninInventory:CreateItemV2()
ITEM:SetMaxStack(1)
ITEM:SetModel("models/mutiny_reactor/control_panel.mdl")

ITEM:SetDescription(function(self, tbl)
    return {
        "Reactor control console.",
        "Place near your reactor to operate it.",
    }
end)

ITEM:AddDrop(function(self, ply, ent, tbl, tr)
    if SERVER then
        local LIMIT = 2
        local n = 0
        for _, e in ipairs(ents.FindByClass("mutiny_reactor_panel")) do
            if IsValid(e) and e ~= ent and zclib.Player.GetOwnerID(e) == ply:SteamID() then n = n + 1 end
        end
        if n >= LIMIT then
            SafeRemoveEntity(ent)
            local inv = ply.XeninInventory and ply:XeninInventory()
            if inv then inv:AddV2("mutiny_reactor_panel", "mutiny_reactor_panel", 1, {}) end
            DarkRP.notify(ply, 1, 5, "You can only have " .. LIMIT .. " control panels deployed.")
            return
        end
    end
    zclib.Player.SetOwner(ent, ply)
end)

function ITEM:GetData(ent)
    return {}
end

function ITEM:GetDisplayName(item)
    return "Reactor Control Panel"
end

function ITEM:GetName(item)
    return "Reactor Control Panel"
end

ITEM:Register("mutiny_reactor_panel")

