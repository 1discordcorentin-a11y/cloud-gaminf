-- oink.industries
-- lua source: addons/mutiny/lua/dice/essentials/currency.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

Dice.Currencies = Dice.Currencies or {}

function Dice:CreateCurrency(id, tbl)
    self.Currencies[id] = tbl
end

function Dice:GetCurrency(input)
    if (input == nil) then
        if (istable(Dice.Config.Currency)) then
            input = Dice.Config.Currency[1]
        else
            input = Dice.Config.Currency
        end
    end

    return self.Currencies[input]
end

function Dice:GetCurrencies()
    if (isstring(Dice.Config.Currency)) then
        return { Dice.Config.Currency }
    end

    return Dice.Config.Currency
end

function Dice:GetCurrencyIfNil()
    if (istable(Dice.Config.Currency)) then
        return Dice.Config.Currency[1]
    end

    return Dice.Config.Currency
end

