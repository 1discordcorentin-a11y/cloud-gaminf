-- oink.industries
-- lua source: mutiny/casino.web.keno
local UG = UnifiedGambling

local CURRENCY = {DarkRP = "cash", Credits = "credits"}

local function cfg()
    return Keno.Config or {}
end

local function whole(value, lo, hi)
    if type(value) ~= "number" or value ~= value or value ~= math.floor(value) or value < lo or value > hi then return nil end
    return value
end

local function list(values)
    local out = {__array = true}
    for i, v in ipairs(istable(values) and values or {}) do out[i] = v end
    return out
end

local function mult4(value)
    value = tonumber(value) or 0
    if value ~= value or value == math.huge or value == -math.huge then return 0 end
    return math.floor(value * 10000 + 0.5) / 10000
end

local function currencyId()
    local W = UG.Wallet
    if W and W.XeninCurrencyId then return W.XeninCurrencyId() end
    return Keno:GetCurrencyIfNil()
end

local function picksOf(values)
    local C = cfg()
    local size, most = C.GridSize or 40, C.MaxPicks or 10
    if not istable(values) then return nil end
    local count = 0
    for _ in pairs(values) do count = count + 1 end
    if count < 1 or count > most or count ~= #values then return nil end
    local seen, out = {}, {}
    for i = 1, count do
        local n = whole(values[i], 1, size)
        if not n or seen[n] then return nil end
        seen[n], out[i] = true, n
    end
    table.sort(out)
    return out
end

local function finish(s, id)
    s.state.finished = id
    net.Start("Keno.FinishDraw")
        net.WriteUInt(id, 32)
    net.SendToServer()
end

return {
    config = function()
        local C = cfg()
        local most = C.MaxPicks or 10
        local paytable = {}
        for _, risk in ipairs(Keno.Risks) do
            local rows = {__array = true}
            for spots = 1, most do rows[spots] = list(Keno.Paytable[risk] and Keno.Paytable[risk][spots]) end
            paytable[risk] = rows
        end
        return {
            minBet = C.MinBet or 1000, maxBet = C.MaxBet or 100000000, maxPicks = most, grid = C.GridSize or 40, draw = C.DrawCount or 10,
            cooldown = C.Cooldown or 0.5, tax = C.ServerTax or 0, risks = list(Keno.Risks), labels = Keno.RiskLabels, paytable = paytable,
        }
    end,

    open = function(s)
        if s.state.opened then return end
        s.state.opened = true
        local last, settled = Keno.LastResults and Keno.LastResults[1], Keno.LastDrawSettlement
        if last and whole(last.roundId, 1, 4294967295) and not (settled and settled.id == last.roundId) then finish(s, last.roundId) end
    end,

    intents = {
        play = function(s, d)
            local bet, picks = whole(d.bet, 1, 4294967295), picksOf(d.picks)
            local risk = isstring(d.risk) and #d.risk <= 16 and Keno:IsValidRisk(d.risk) and d.risk or nil
            if not bet or not picks or not risk or not s.shown or not s:Gate("play", cfg().Cooldown or 0.5) then return s:Push("refused", {action = "play"}) end
            local currency = currencyId()
            s.state.currency = currency
            net.Start("Keno.Play")
                net.WriteUInt(bet, 32)
                net.WriteString(risk)
                net.WriteUInt(#picks, 4)
                for _, p in ipairs(picks) do net.WriteUInt(p, 6) end
                net.WriteString(currency)
            net.SendToServer()
        end,

        finish = function(s, d)
            local id = whole(d.round, 1, 4294967295)
            if not id or id ~= s.state.round or s.state.finished == id then return end
            finish(s, id)
        end,
    },

    hooks = {
        ["Keno.PlayResult"] = function(s, d)
            s.state.round, s.state.finished = d.roundId, nil
            s:Push("result", {
                risk = d.risk, picks = list(d.picks), drawn = list(d.drawn), hits = d.hits, won = d.won == true, mult = mult4(d.multiplier),
                win = d.wonAmount or 0, round = d.roundId, currency = CURRENCY[s.state.currency] or s:Mode(),
            })
        end,
        ["Keno.PlayFailed"] = function(s)
            s:Push("refused", {action = "play"})
        end,
        ["Keno.DrawSettled"] = function(s, id, balance)
            if s.state.round == id then s.state.round = nil end
            s:Push("settled", {round = id, balance = tonumber(balance) or 0})
        end,
    },
}

