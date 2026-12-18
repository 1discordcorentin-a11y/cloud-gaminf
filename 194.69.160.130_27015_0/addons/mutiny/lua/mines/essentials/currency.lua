-- oink.industries
-- lua source: addons/mutiny/lua/mines/essentials/currency.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

Mines.Currencies = Mines.Currencies or {}

function Mines:CreateCurrency(id, tbl)
    self.Currencies[id] = tbl
end

function Mines:GetCurrency(input)
    if (input == nil) then
        if (istable(Mines.Config.Currency)) then
            input = Mines.Config.Currency[1]
        else
            input = Mines.Config.Currency
        end
    end

    return self.Currencies[input]
end

function Mines:GetCurrencies()
    if (isstring(Mines.Config.Currency)) then
        return { Mines.Config.Currency }
    end

    return Mines.Config.Currency
end

function Mines:GetCurrencyIfNil()
    if (istable(Mines.Config.Currency)) then
        return Mines.Config.Currency[1]
    end

    return Mines.Config.Currency
end
