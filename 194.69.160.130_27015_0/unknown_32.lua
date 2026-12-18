-- oink.industries
-- lua source: mutiny/casino.web.roulette
local UG = UnifiedGambling

local MAX_AMOUNT = 1000000000000000
local GAPS = {place = 0.04, undo = 0.085, clear = 0.25, rebet = 0.5, sub = 0.2}
local floor, max = math.floor, math.max

local function R()
    return UG.Roulette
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
    local Rt = R()
    if on then Rt.ViewCurrency = s:Mode() end
    Rt.ClientSubscribed = on
    s.state.sub = on
    s.state.inflight = 0
    net.Start("UG.Roulette.Sub")
        net.WriteBool(on)
    net.SendToServer()
end

local function head(State)
    return {
        round = State.roundId or 0,
        phase = State.phase or 1,
        left = max(0, num((State.deadline or 0) - CurTime())),
        dur = num(State.duration),
        result = State.result,
        history = list(State.history),
    }
end

local function spots(State)
    local out = {__array = true}
    local owners = State.spotOwners or {}
    for idx, total in pairs(State.spots or {}) do
        out[#out + 1] = {idx, num(total), list(owners[idx])}
    end
    table.sort(out, function(a, b) return a[1] < b[1] end)
    return out
end

local function players(State)
    local out = {__array = true}
    for i, p in ipairs(State.players or {}) do
        out[i] = {sid = tostring(p.sid64 or ""), nick = tostring(p.nick or ""):sub(1, 64), total = num(p.total)}
    end
    return out
end

local function own(State)
    local out = {__array = true}
    for i, o in ipairs(State.ownOrder or {}) do out[i] = {o.idx, num(o.amount)} end
    return out
end

local function settled(entry)
    if not istable(entry) then return nil end
    return {round = entry.roundId or 0, result = entry.result, staked = num(entry.staked), won = num(entry.won)}
end

local function betting(State)
    local Rt = R()
    return State and State.phase == Rt.PHASE_BETTING
end

local function simple(name, msg, needsStake)
    return function(s)
        local Rt = R()
        local State = Rt and Rt.ClientState
        if not betting(State) or (needsStake and num(State.ownTotal) <= 0) or not s:Gate(name, GAPS[name]) then
            return s:Push("refused", {action = name})
        end
        net.Start(msg)
        net.SendToServer()
    end
end

return {
    config = function(s)
        local Rt = R()
        local C = Rt.Config
        local bets = {__array = true}
        for i, b in ipairs(Rt.Bets) do bets[i] = {k = b.kind, p = b.pay, n = list(b.nums), l = b.label} end
        local ply = LocalPlayer()
        return {
            minBet = C.MinBet, maxBet = C.MaxBet, maxPayout = C.MaxPayout, maxChips = C.MaxSpots, maxRound = C.MaxRoundStake, maxReturn = C.MaxRoundPayout,
            betTime = C.BetTime, spinTime = C.SpinTime, historySize = C.HistorySize, chips = list(C.Chips),
            phases = {betting = Rt.PHASE_BETTING, spinning = Rt.PHASE_SPINNING, payout = Rt.PHASE_PAYOUT},
            kinds = {straight = Rt.KIND_STRAIGHT, split = Rt.KIND_SPLIT, street = Rt.KIND_STREET, corner = Rt.KIND_CORNER, line = Rt.KIND_LINE, dozen = Rt.KIND_DOZEN, column = Rt.KIND_COLUMN, even = Rt.KIND_EVEN},
            wheel = list(Rt.WheelOrder), outside = list({Rt.BetLow, Rt.BetEven, Rt.BetRed, Rt.BetBlack, Rt.BetOdd, Rt.BetHigh}), red = Rt.BetRed,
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
            local Rt = R()
            local State = Rt and Rt.ClientState
            local idx, amount = whole(d.idx, 1, Rt.BetCount), whole(d.amount, Rt.Config.MinBet, MAX_AMOUNT)
            if not idx or not amount then return s:Push("refused", {action = "place"}) end
            if not betting(State) then return s:Push("refused", {action = "place", closed = true}) end
            if not s:Gate("place", GAPS.place) then return s:Push("refused", {action = "place"}) end
            s.state.inflight = (s.state.inflight or 0) + 1
            net.Start("UG.Roulette.Place")
                net.WriteUInt(idx, 8)
                net.WriteDouble(amount)
            net.SendToServer()
        end,

        undo = simple("undo", "UG.Roulette.Undo", true),
        clear = simple("clear", "UG.Roulette.Clear", true),
        rebet = simple("rebet", "UG.Roulette.Rebet", false),

        sub = function(s, d)
            if type(d.on) ~= "boolean" or (d.on and not s.shown) or not s:Gate("sub", GAPS.sub) then return s:Push("refused", {action = "sub"}) end
            if not d.on and s.state.sub == false then return end
            subscribe(s, d.on)
        end,
    },

    hooks = {
        ["UG.Roulette.Update"] = function(s, kind)
            local Rt = R()
            local State = Rt and Rt.ClientState
            if not State then return end
            if kind == "full" then
                local d = head(State)
                d.spots, d.players, d.own, d.total, d.currency = spots(State), players(State), own(State), num(State.ownTotal), Rt.ViewCurrency
                s:Push("full", d)
            elseif kind == "round" or kind == "phase" or kind == "state" then
                local d = head(State)
                d.kind = kind
                s:Push("state", d)
            elseif kind == "stakes" then
                s:Push("stakes", {spots = spots(State), players = players(State)})
            elseif kind == "own" then
                s.state.inflight = max(0, (s.state.inflight or 0) - 1)
                s:Push("own", {round = State.roundId or 0, own = own(State), total = num(State.ownTotal), inflight = s.state.inflight})
            elseif kind == "settle" then
                local settle = State.settle or {}
                local rows = {__array = true}
                for i, e in ipairs(settle.players or {}) do
                    rows[i] = {sid = tostring(e.sid64 or ""), nick = tostring(e.nick or ""):sub(1, 64), staked = num(e.staked), won = num(e.won)}
                end
                s:Push("settle", {round = settle.roundId or 0, result = settle.result, players = rows, last = settled(State.last)})
            elseif kind == "fail" then
                s:Push("fail", {})
            end
        end,
    },
}

