-- oink.industries
-- lua source: addons/mutiny/lua/russianroulette/essentials/currency.lua
RussianRoulette.Currencies = RussianRoulette.Currencies or {}

function RussianRoulette:CreateCurrency(id, tbl)
    self.Currencies[id] = tbl
end

function RussianRoulette:GetCurrency(input)
    if (input == nil) then
        if (istable(RussianRoulette.Config.Currency)) then
            input = RussianRoulette.Config.Currency[1]
        else
            input = RussianRoulette.Config.Currency
        end
    end

    return self.Currencies[input]
end

function RussianRoulette:GetCurrencies()
    if (isstring(RussianRoulette.Config.Currency)) then
        return { RussianRoulette.Config.Currency }
    end

    return RussianRoulette.Config.Currency
end

function RussianRoulette:GetCurrencyIfNil()
    if (istable(RussianRoulette.Config.Currency)) then
        return RussianRoulette.Config.Currency[1]
    end

    return RussianRoulette.Config.Currency
end
