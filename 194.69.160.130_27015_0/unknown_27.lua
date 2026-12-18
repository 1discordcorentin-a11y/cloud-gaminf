-- oink.industries
-- lua source: mutiny/casino.web.dice
local UG = UnifiedGambling

local MODES = {over = true, under = true}
local COOLDOWN = 0.5

local function whole(value, lo, hi)
    if type(value) ~= "number" or value ~= value or value ~= math.floor(value) or value < lo or value > hi then return nil end
    return value
end

local function target(value)
    if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then return nil end
    return math.Clamp(math.floor(value * 100 + 0.5) / 100, 2, 98)
end

local function round(value, places)
    local k = 10 ^ places
    return math.floor((tonumber(value) or 0) * k + 0.5) / k
end

local function currencyId()
    local W = UG.Wallet
    if W and W.XeninCurrencyId then return W.XeninCurrencyId() end
    return Dice:GetCurrencyIfNil()
end

return {
    config = function()
        local C = Dice.Config
        return {minBet = C.MinBet or 1000, maxBet = C.MaxBet or 100000000, tax = C.ServerTax or 0, target = {min = 2, max = 98, start = 50}, cooldown = COOLDOWN}
    end,

    intents = {
        roll = function(s, d)
            local bet, aim, mode = whole(d.bet, 1, 4294967295), target(d.target), d.mode
            if not bet or not aim or not MODES[mode] or not s:Gate("roll", COOLDOWN) then return s:Push("refused", {action = "roll"}) end
            net.Start("Dice.Roll")
                net.WriteUInt(bet, 32)
                net.WriteFloat(aim)
                net.WriteString(mode)
                net.WriteString(currencyId())
            net.SendToServer()
        end,
    },

    hooks = {
        ["Dice.RollResult"] = function(s, d)
            s:Push("rolled", {result = round(d.rollResult, 2), won = d.won == true, mult = round(d.multiplier, 4), win = d.wonAmount or 0, target = round(d.target, 2), mode = MODES[d.mode] and d.mode or "over"})
        end,
        ["Dice.RollDenied"] = function(s)
            s:Push("refused", {action = "roll"})
        end,
    },
}

