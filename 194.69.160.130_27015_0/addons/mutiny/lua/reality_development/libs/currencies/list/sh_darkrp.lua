-- oink.industries
-- lua source: addons/mutiny/lua/reality_development/libs/currencies/list/sh_darkrp.lua
local OBJ = RDV.LIBRARY.RegisterCurrency("darkrp")

function OBJ:AddMoney(p, amount)
    p:addMoney(amount, "DarkRP Currency")
end

function OBJ:CanAfford(p, amount)
    return p:canAfford(amount)
end

function OBJ:FormatMoney(money)
    return DarkRP.formatMoney(money)
end
