-- oink.industries
-- lua source: addons/mutiny/lua/reality_development/libs/currencies/list/sh_blank.lua
local OBJ = RDV.LIBRARY.RegisterCurrency("blank")

function OBJ:AddMoney(p, amount)

end

function OBJ:CanAfford(p, amount)
    return true
end

function OBJ:FormatMoney(money)
    return string.Comma(money)
end
