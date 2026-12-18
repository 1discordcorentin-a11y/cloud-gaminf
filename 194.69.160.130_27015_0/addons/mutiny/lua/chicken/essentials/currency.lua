-- oink.industries
-- lua source: addons/mutiny/lua/chicken/essentials/currency.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

Chicken.Currencies = Chicken.Currencies or {}

function Chicken:CreateCurrency(id, tbl)
    self.Currencies[id] = tbl
end

function Chicken:GetCurrency(input)
    if (input == nil) then
        if (istable(Chicken.Config.Currency)) then
            input = Chicken.Config.Currency[1]
        else
            input = Chicken.Config.Currency
        end
    end

    return self.Currencies[input]
end

function Chicken:GetCurrencies()
    if (isstring(Chicken.Config.Currency)) then
        return { Chicken.Config.Currency }
    end

    return Chicken.Config.Currency
end

function Chicken:GetCurrencyIfNil()
    if (istable(Chicken.Config.Currency)) then
        return Chicken.Config.Currency[1]
    end

    return Chicken.Config.Currency
end

