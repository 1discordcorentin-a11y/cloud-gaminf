-- oink.industries
-- lua source: addons/mutiny/lua/keno/currencies/darkrp.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local CURRENCY = {}
CURRENCY.Name = "Money"

function CURRENCY:Add(ply, amt)
    ply:addMoney(amt, "keno")
end

function CURRENCY:CanAfford(ply, amt)
    return ply:canAfford(amt)
end

function CURRENCY:Format(amt)
    return DarkRP.formatMoney(amt)
end

Keno:CreateCurrency("DarkRP", CURRENCY)

