-- oink.industries
-- lua source: mutiny/casino.web.baccarat
local UG = UnifiedGambling

local MAX_AMOUNT = 1000000000000000
local GAPS = {place = 0.04, undo = 0.085, clear = 0.25, rebet = 0.5, sub = 0.2}
local floor, max = math.floor, math.max

local function B()
    return UG.Baccarat
end

local function num(value)
    value = tonumber(value)
    if not value or value ~= value or value == math.huge or value == -math.huge then return 0 end
    return value
end

local function whole(value, lo, hi)
    if type(value) ~= "number" or value ~= value or value ~= floor(value) or value < lo or value > hi then return nil end
    return value
end

local function list(values)
    local out = {__array = true}
    for i, v in ipairs(istable(values) and values or {}) do out[i] = v end
    return out
end

local function subscribe(s, on)
    local Bt = B()
    if on then Bt.ViewCurrency = s:Mode() end
    Bt.ClientSubscribed = on
    s.state.sub = on
    s.state.inflight = 0
    net.Start("UG.Baccarat.Sub")
        net.WriteBool(on)
    net.SendToServer()
end

local function cards(set)
    local out = {__array = true}
    for i, c in ipairs(istable(set) and set or {}) do out[i] = {__array = true, c.r or 0, c.s or 0} end
    return out
end

local function history(State)
    local out = {__array = true}
    for i, e in ipairs(State.history or {}) do
        out[i] = {__array = true, e.result or 0, e.playerPair and 1 or 0, e.bankerPair and 1 or 0}
    end
    return out
end

local function head(State)
    local d = {
        round = State.roundId or 0,
        phase = State.phase or 1,
        left = max(0, num((State.deadline or 0) - CurTime())),
        dur = num(State.duration),
        shoe = State.shoeId or 0,
        cards = State.cardsLeft or 0,
        fresh = State.freshShoe == true,
        history = history(State),
    }
    local hand = State.hand
    if istable(hand) then
        d.hand = {p = cards(hand.player), b = cards(hand.banker), result = hand.result or 0, pp = hand.playerPair == true, bp = hand.bankerPair == true}
    end
    return d
end

local function fives(values)
    local out = {__array = true}
    for i = 1, B().BetCount do out[i] = num(istable(values) and values[i]) end
    return out
end

local function players(State)
    local out = {__array = true}
    for i, p in ipairs(State.players or {}) do
        out[i] = {sid = tostring(p.sid64 or ""), nick = tostring(p.nick or ""):sub(1, 64), total = num(p.total), mask = floor(num(p.mask))}
    end
    return out
end

local function own(State)
    return fives(State.own), num(State.ownTotal), floor(num(State.ownCount))
end

local function betting(State)
    local Bt = B()
    return State and State.phase == Bt.PHASE_BETTING
end

local function simple(name, msg, needsStake)
    return function(s)
        local Bt = B()
        local State = Bt and Bt.ClientState
        if not betting(State) or (needsStake and num(State.ownTotal) <= 0) or not s:Gate(name, GAPS[name]) then
            return s:Push("refused", {action = name})
        end
        net.Start(msg)
        net.SendToServer()
    end
end

return {
    config = function(s)
        local Bt = B()
        local C = Bt.Config
        local bets = {__array = true}
        for i = 1, Bt.BetCount do
            local b = Bt.Bets[i]
            bets[i] = {id = b.id, key = b.key, label = b.label, pay = b.pay, ret = b.ret}
        end
        local ply = LocalPlayer()
        return {
            minBet = C.MinBet, maxBet = C.MaxBet, maxPayout = C.MaxPayout, maxRound = C.MaxRoundStake, maxReturn = C.MaxRoundPayout,
            betTime = C.BetTime, payoutTime = C.PayoutTime, decks = C.Decks, historySize = C.HistorySize, chips = list(C.Chips),
            phases = {betting = Bt.PHASE_BETTING, dealing = Bt.PHASE_DEALING, payout = Bt.PHASE_PAYOUT},
            results = {player = Bt.RESULT_PLAYER, banker = Bt.RESULT_BANKER, tie = Bt.RESULT_TIE},
            bets = bets, sid = IsValid(ply) and tostring(ply:SteamID64() or "") or "", nick = IsValid(ply) and tostring(ply:Nick() or ""):sub(1, 64) or "",
        }
    end,

    open = function(s)
        if s.shown then subscribe(s, true) end
    end,

    close = function(s)
        if s.state.sub ~= false then subscribe(s, false) end
    end,

    intents = {
        place = function(s, d)
            local Bt = B()
            local State = Bt and Bt.ClientState
            local idx, amount = whole(d.idx, 1, Bt.BetCount), whole(d.amount, Bt.Config.MinBet, MAX_AMOUNT)
            if not idx or not amount then return s:Push("refused", {action = "place"}) end
            if not betting(State) then return s:Push("refused", {action = "place", closed = true}) end
            if not s:Gate("place", GAPS.place) then return s:Push("refused", {action = "place"}) end
            s.state.inflight = (s.state.inflight or 0) + 1
            net.Start("UG.Baccarat.Place")
                net.WriteUInt(idx, 4)
                net.WriteDouble(amount)
            net.SendToServer()
        end,

        undo = simple("undo", "UG.Baccarat.Undo", true),
        clear = simple("clear", "UG.Baccarat.Clear", true),
        rebet = simple("rebet", "UG.Baccarat.Rebet", false),

        sub = function(s, d)
            if type(d.on) ~= "boolean" or (d.on and not s.shown) or not s:Gate("sub", GAPS.sub) then return s:Push("refused", {action = "sub"}) end
            if not d.on and s.state.sub == false then return end
            subscribe(s, d.on)
        end,
    },

    hooks = {
        ["UG.Baccarat.Update"] = function(s, kind)
            local Bt = B()
            local State = Bt and Bt.ClientState
            if not State then return end
            if kind == "full" then
                local d = head(State)
                d.spots, d.players = fives(State.spots), players(State)
                d.own, d.total, d.count = own(State)
                d.currency = Bt.ViewCurrency
                s:Push("full", d)
            elseif kind == "round" or kind == "phase" or kind == "state" then
                local d = head(State)
                d.kind = kind
                s:Push("state", d)
            elseif kind == "stakes" then
                s:Push("stakes", {spots = fives(State.spots), players = players(State)})
            elseif kind == "own" then
                s.state.inflight = max(0, (s.state.inflight or 0) - 1)
                local o, total, count = own(State)
                s:Push("own", {round = State.roundId or 0, own = o, total = total, count = count, inflight = s.state.inflight})
            elseif kind == "settle" then
                local settle = State.settle or {}
                local rows = {__array = true}
                for i, e in ipairs(settle.players or {}) do
                    rows[i] = {sid = tostring(e.sid64 or ""), nick = tostring(e.nick or ""):sub(1, 64), staked = num(e.staked), won = num(e.won)}
                end
                s:Push("settle", {round = State.roundId or 0, result = settle.result or 0, players = rows})
            elseif kind == "fail" then
                s:Push("fail", {})
            end
        end,
    },
}

