-- oink.industries
-- lua source: addons/mutiny/lua/keno/essentials/currency.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

Keno.Currencies = Keno.Currencies or {}

function Keno:CreateCurrency(id, tbl)
    self.Currencies[id] = tbl
end

function Keno:GetCurrency(input)
    if (input == nil) then
        if (istable(Keno.Config.Currency)) then
            input = Keno.Config.Currency[1]
        else
            input = Keno.Config.Currency
        end
    end

    return self.Currencies[input]
end

function Keno:GetCurrencies()
    if (isstring(Keno.Config.Currency)) then
        return { Keno.Config.Currency }
    end

    return Keno.Config.Currency
end

function Keno:GetCurrencyIfNil()
    if (istable(Keno.Config.Currency)) then
        return Keno.Config.Currency[1]
    end

    return Keno.Config.Currency
end

