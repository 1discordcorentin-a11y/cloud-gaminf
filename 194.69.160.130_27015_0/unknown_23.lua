-- oink.industries
-- lua source: mutiny/casino.web.blackjack
local HANDS = 3
local WIRE_MAX = 4294967295
local LIMITS = {deal = {0.55, 2, 3}, act = {0.12, 6, 8}}

local function allow(s, key)
    local cooldown, rate, burst = unpack(LIMITS[key])
    local now = RealTime()
    local b = s.state[key]
    if not b then
        b = {tokens = burst, at = now, last = -math.huge}
        s.state[key] = b
    end
    b.tokens = math.min(burst, b.tokens + (now - b.at) * rate)
    b.at = now
    if now - b.last < cooldown or b.tokens < 1 then return false end
    b.tokens = b.tokens - 1
    b.last = now
    return true
end

local function whole(value, lo, hi)
    if type(value) ~= "number" or value ~= value or value ~= math.floor(value) or value < lo or value > hi then return nil end
    return value
end

local function num(value)
    value = tonumber(value)
    if not value or value ~= value or value == math.huge or value == -math.huge then return 0 end
    return value
end

local function arr(list)
    list.__array = true
    return list
end

local function cards(list)
    local out = arr({})
    for i, c in ipairs(istable(list) and list or {}) do
        out[i] = {r = num(c.r), s = num(c.s)}
    end
    return out
end

local function view(data)
    if not istable(data) then return {game = false} end
    local out = {
        game = true, currency = data.currency == "credits" and "credits" or "cash", phase = num(data.phase),
        initialWager = num(data.initialWager), holeRevealed = data.holeRevealed == true, dealer = cards(data.dealer), hands = arr({}),
        active = num(data.active), mask = num(data.mask), insurance = num(data.insurance),
        insuranceBet = num(data.insuranceBet), insurancePayout = num(data.insurancePayout),
    }
    for i, h in ipairs(istable(data.hands) and data.hands or {}) do
        out.hands[i] = {box = num(h.box), cards = cards(h.cards), bet = num(h.bet), doubled = h.doubled == true, done = h.done == true, result = num(h.result), payout = num(h.payout)}
    end
    if out.phase == 3 then
        out.totalPayout = num(data.totalPayout)
        out.totalWagered = num(data.totalWagered)
        out.dealerBJ = data.dealerBJ == true
    end
    return out
end

local function sync(s)
    if not s:Gate("sync", 1) then return end
    net.Start("Blackjack.RequestState")
    net.SendToServer()
end

return {
    config = function()
        return {hands = HANDS, wireMax = WIRE_MAX}
    end,

    open = function(s)
        sync(s)
    end,

    intents = {
        deal = function(s, d)
            local list = d.bets
            if not istable(list) or #list > HANDS then return s:Push("refused", {action = "deal"}) end
            local bets, any = {}, false
            for i = 1, HANDS do
                local b = list[i]
                if b ~= nil and b ~= 0 then
                    b = whole(b, 1, WIRE_MAX)
                    if not b then return s:Push("refused", {action = "deal"}) end
                    bets[i] = b
                    any = true
                end
            end
            if not any then return s:Push("refused", {action = "deal"}) end
            if not allow(s, "deal") then return s:Push("refused", {action = "deal"}) end
            net.Start("Blackjack.Deal")
            for i = 1, HANDS do
                net.WriteBool(bets[i] ~= nil)
                if bets[i] then net.WriteUInt(bets[i], 32) end
            end
            net.SendToServer()
        end,

        act = function(s, d)
            local action = whole(d.action, 1, 6)
            if not action then return s:Push("refused", {action = "act"}) end
            if not allow(s, "act") then return s:Push("refused", {action = "act"}) end
            net.Start("Blackjack.Action")
            net.WriteUInt(action, 3)
            net.SendToServer()
        end,

        sync = function(s)
            sync(s)
        end,
    },

    hooks = {
        ["Blackjack.State"] = function(s, data)
            s:Push("state", view(data))
        end,

        ["Blackjack.Failed"] = function(s, err)
            s:Push("failed", {error = isstring(err) and err:sub(1, 200) or ""})
        end,
    },
}

