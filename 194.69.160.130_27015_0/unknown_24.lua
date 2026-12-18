-- oink.industries
-- lua source: mutiny/casino.web.chicken
local UG = UnifiedGambling

local CURRENCY = {DarkRP = "cash", Credits = "credits"}
local U32 = 4294967295
local ACTION_GAP = 0.4

local function cfg()
    return Chicken.Config or {}
end

local function whole(value, lo, hi)
    if type(value) ~= "number" or value ~= value or value ~= math.floor(value) or value < lo or value > hi then return nil end
    return value
end

local function mult2(value)
    value = tonumber(value) or 0
    if value ~= value or value == math.huge or value == -math.huge then return 0 end
    return math.floor(value * 100 + 0.5) / 100
end

local function mults(values)
    local out = {__array = true}
    for i, v in ipairs(istable(values) and values or {}) do out[i] = mult2(v) end
    return out
end

local function flags(values)
    local out = {__array = true}
    for i, v in ipairs(istable(values) and values or {}) do out[i] = v == true end
    return out
end

local function currencyId()
    local W = UG.Wallet
    if W and W.XeninCurrencyId then return W.XeninCurrencyId() end
    return Chicken:GetCurrencyIfNil()
end

local function difficulty(value)
    if not isstring(value) or #value > 16 or not Chicken:GetDifficulty(value) then return nil end
    return value
end

local function recent()
    local out = {__array = true}
    for i, r in ipairs(Chicken.LastResults or {}) do
        if i > 20 then break end
        out[i] = {won = r.won == true, mult = mult2(r.multiplier), lane = tonumber(r.lane) or 0}
    end
    return out
end

local function act(s, name, action)
    if not s:Gate("act", ACTION_GAP) then
        s:Push("refused", {action = action})
        return
    end
    net.Start(name)
    net.SendToServer()
end

return {
    config = function()
        local C = cfg()
        local list = {__array = true}
        for _, id in ipairs(Chicken:GetDifficultyOrder()) do
            local d = Chicken:GetDifficulty(id)
            if d then
                local c = d.color or {}
                list[#list + 1] = {
                    id = id, name = d.name, survive = d.survive,
                    color = string.format("%d,%d,%d", c.r or 255, c.g or 255, c.b or 255),
                    mults = mults(Chicken:BuildMultiplierTable(d)),
                }
            end
        end
        return {minBet = C.MinBet or 100, maxBet = C.MaxBet or 100000000, lanes = C.Lanes or 25, tax = C.ServerTax or 0, start = "medium", difficulties = list}
    end,

    open = function(s)
        if not s.state.recent then
            s.state.recent = true
            s:Push("recent", {list = recent()})
        end
        if not s:Gate("sync", 0.25) then return end
        net.Start("Chicken.CheckActiveGame")
        net.SendToServer()
    end,

    intents = {
        start = function(s, d)
            local bet, diff = whole(d.bet, 1, U32), difficulty(d.difficulty)
            if not bet or not diff or not s.shown or not s:Gate("start", 1) then return s:Push("refused", {action = "start"}) end
            local currency = currencyId()
            s.state.currency, s.state.first = currency, true
            s:Release("act")
            s:Gate("act", 0.5)
            net.Start("Chicken.CreateGame")
                net.WriteUInt(bet, 32)
                net.WriteString(diff)
                net.WriteString(currency)
            net.SendToServer()
        end,

        step = function(s)
            act(s, "Chicken.Step", "step")
        end,

        cashout = function(s)
            act(s, "Chicken.CashOut", "cashout")
        end,

        sync = function(s)
            if not s:Gate("sync", 0.5) then return end
            net.Start("Chicken.CheckActiveGame")
            net.SendToServer()
        end,
    },

    hooks = {
        ["Chicken.GameCreated"] = function(s, d)
            local first = s.state.first
            s.state.first = nil
            s:Push("started", {difficulty = d.difficulty, lanes = d.lanes, mults = mults(d.multipliers), currency = CURRENCY[s.state.currency] or s:Mode(), first = first == true})
            if not first then return end
            s:Release("act")
            s:Gate("act", ACTION_GAP)
            net.Start("Chicken.Step")
            net.SendToServer()
        end,
        ["Chicken.GameCreateFailed"] = function(s)
            s.state.first = nil
            s:Release("start")
            s:Push("refused", {action = "start"})
        end,
        ["Chicken.StepResult"] = function(s, d)
            s:Push("stepped", {
                died = d.died == true, lane = tonumber(d.lane) or 0, mult = mult2(d.multiplier), next = mult2(d.nextMultiplier),
                win = tonumber(d.winnings) or 0, finished = d.finished == true, obstacles = flags(d.obstacles),
            })
        end,
        ["Chicken.StepFailed"] = function(s)
            s:Push("refused", {action = "step"})
        end,
        ["Chicken.CashOutResult"] = function(s, d)
            s:Push("cashed", {lane = tonumber(d.lane) or 0, mult = mult2(d.multiplier), win = tonumber(d.winnings) or 0, obstacles = flags(d.obstacles)})
        end,
        ["Chicken.CashOutFailed"] = function(s)
            s:Push("refused", {action = "cashout"})
        end,
        ["Chicken.ActiveGameLoaded"] = function(s, d)
            s:Push("active", {
                bet = tonumber(d.bet) or 0, difficulty = d.difficulty, currency = CURRENCY[d.currency] or "cash",
                lane = tonumber(d.lane) or 0, mult = mult2(d.multiplier), mults = mults(d.multipliers),
            })
        end,
        ["Chicken.NoActiveGame"] = function(s)
            s:Push("idle", {})
        end,
    },
}

