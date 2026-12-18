-- oink.industries
-- lua source: addons/mutiny/lua/inventory/configuration/items/mutiny_fuel_rod.lua
local ITEM = XeninInventory:CreateItemV2()
ITEM:SetMaxStack(1)
ITEM:SetModel("models/mutiny_reactor/fuel_rod.mdl")

local function poisonPct(xe)
    local C = MReactor and MReactor.Config
    if not C then return 0 end
    local ln2 = 0.6931471805599453
    local LambdaXe = ln2 / C.XenonHalfLife
    local SigmaXe = C.XenonAbsorption
    local XeEquilFull = (C.XenonYield + C.IodineYield) / (LambdaXe + SigmaXe)
    if XeEquilFull <= 0 then return 0 end
    return math.Clamp(math.Round((xe / XeEquilFull) * 100), 0, 999)
end

ITEM:SetDescription(function(self, tbl)
    local d = tbl.data or {}
    local burn = math.Round((d.burn or 0) * 100)
    return {
        "Fuel depleted: " .. burn .. "%",
        "Xenon poison: " .. poisonPct(d.xe or 0) .. "%",
        burn >= 99 and "Spent - sell back to Nuclear Nadal" or "Drop it and touch the reactor top to load",
    }
end)

ITEM:AddDrop(function(self, ply, ent, tbl, tr)
    local d = tbl.data or {}
    ent:SetBurn(d.burn or 0)
    ent:SetIodine(d.iod or 0)
    ent:SetXenon(d.xe or 0)
    ent:SetPlutonium(d.pu or 0)
    zclib.Player.SetOwner(ent, ply)
end)

function ITEM:GetData(ent)
    return {
        burn = ent:GetBurn(),
        iod = ent:GetIodine(),
        xe = ent:GetXenon(),
        pu = ent:GetPlutonium(),
    }
end

function ITEM:GetDisplayName(item)
    return "Nuclear Fuel Rod"
end

function ITEM:GetName(item)
    return "Nuclear Fuel Rod"
end

ITEM:Register("mutiny_fuel_rod")

