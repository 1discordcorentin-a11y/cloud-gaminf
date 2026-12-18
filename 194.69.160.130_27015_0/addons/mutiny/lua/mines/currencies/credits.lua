-- oink.industries
-- lua source: addons/mutiny/lua/mines/currencies/credits.lua
local CURRENCY = {}
CURRENCY.Name = "Credits"

function CURRENCY:Add(ply, amt)
    local W = UnifiedGambling.Wallet
    if amt < 0 then return W.Take(ply, -amt, "mines") end
    return W.Give(ply, amt, "mines")
end

function CURRENCY:CanAfford(ply, amt)
    return UnifiedGambling.Wallet.CanAfford(ply, amt)
end

function CURRENCY:Format(amt)
    return UnifiedGambling.Wallet.Format(amt, "credits")
end

Mines:CreateCurrency("Credits", CURRENCY)

