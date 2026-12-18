-- oink.industries
-- lua source: addons/mutiny/lua/plinko/essentials/currency.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

Plinko.Currencies = Plinko.Currencies or {}

function Plinko:CreateCurrency(id, tbl)
    self.Currencies[id] = tbl
end

function Plinko:GetCurrency(input)
    if (input == nil) then
        if (istable(Plinko.Config.Currency)) then
            input = Plinko.Config.Currency[1]
        else
            input = Plinko.Config.Currency
        end
    end

    return self.Currencies[input]
end

function Plinko:GetCurrencies()
    if (isstring(Plinko.Config.Currency)) then
        return { Plinko.Config.Currency }
    end

    return Plinko.Config.Currency
end

function Plinko:GetCurrencyIfNil()
    if (istable(Plinko.Config.Currency)) then
        return Plinko.Config.Currency[1]
    end

    return Plinko.Config.Currency
end
