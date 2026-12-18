-- oink.industries
-- lua source: addons/mutiny/lua/russianroulette/currencies/darkrp.lua
local CURRENCY = {}
CURRENCY.Name = "Money"

function CURRENCY:Add(ply, amt)
    ply:addMoney(amt, "russianroulette")
end

function CURRENCY:CanAfford(ply, amt)
    return ply:canAfford(amt)
end

function CURRENCY:Format(amt)
    return DarkRP.formatMoney(amt)
end

RussianRoulette:CreateCurrency("DarkRP", CURRENCY)
