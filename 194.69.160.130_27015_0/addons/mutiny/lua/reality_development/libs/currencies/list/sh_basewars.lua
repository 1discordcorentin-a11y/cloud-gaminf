-- oink.industries
-- lua source: addons/mutiny/lua/reality_development/libs/currencies/list/sh_basewars.lua
local OBJ = RDV.LIBRARY.RegisterCurrency("basewars")

function OBJ:AddMoney(p, amount)
    p:GiveMoney(amount)
end

function OBJ:CanAfford(p, amount)
    return p:GetMoney() >= amount
end

function OBJ:FormatMoney(money)
    return string.Comma(money)
end
