-- oink.industries
-- lua source: mutiny/casino.web.jackpot
local UG = UnifiedGambling

local CASH = "cash"
local GAPS = {bet = 0.25, open = 1.05, history = 1.05}
local HOLD = 5
local max = math.max

local function J()
    return JACKPOT
end

local function num(value)
    value = tonumber(value)
    if not value or value ~= value or value == math.huge or value == -math.huge then return 0 end
    return value
end

local function players(state)
    local out = {__array = true}
    for sid, data in pairs(istable(state) and istable(state.players) and state.players or {}) do
        if isstring(sid) and istable(data) then
            out[#out + 1] = {sid = sid, nick = tostring(data.nick or ""):sub(1, 64), amount = num(data.amount)}
        end
    end
    table.sort(out, function(a, b) return a.sid < b.sid end)
    return out
end

local function stateBody(state)
    state = istable(state) and state or {}
    local active, spinning = state.active == true, state.spinning == true
    return {
        active = active,
        spinning = spinning,
        left = active and not spinning and max(0, num(state.endsAt) - CurTime()) or 0,
        pot = num(state.pot),
        players = players(state),
    }
end

local function spinBody(spin)
    return {winner = tostring(spin.winner or ""), amount = num(spin.amount), elapsed = max(0, CurTime() - num(spin.at))}
end

local function faces(s, list)
    local WH = UG.WebHub
    local names, avatars = WH and WH.Names, WH and WH.Avatars
    if not (names and isfunction(names.Need) and avatars and istable(avatars.url)) then return end
    local seen = s.state.faces or {}
    s.state.faces = seen
    local want = {}
    for _, p in ipairs(list) do
        if seen[p.sid] == nil then
            seen[p.sid] = false
            want[#want + 1] = p.sid
        end
    end
    if #want == 0 then return end
    names.Need(want, function()
        if s.closed then return end
        local out, any = {}, false
        for _, sid in ipairs(want) do
            local url = avatars.url[sid]
            if isstring(url) and url:match("^https://avatars%.[%w%.]*steamstatic%.com/%x+_full%.jpg$") then
                out[sid], seen[sid], any = url, url, true
            end
        end
        if any then s:Push("faces", out) end
    end, 1.5)
end

local function pushState(s, state)
    local body = stateBody(state)
    s:Push("state", body)
    faces(s, body.players)
end

local function refuse(s, reason)
    s:Push("refused", {action = "bet", reason = reason})
end

local function request(s, name, gate)
    if not s:Gate(gate, GAPS[gate]) then return false end
    net.Start(name)
    net.SendToServer()
    return true
end

return {
    config = function(s)
        local C = J().Config
        local ply = LocalPlayer()
        return {
            minBet = C.MinBet, maxPlayers = C.MaxPlayers, delay = C.StartDelay, extend = C.TimeExtension, threshold = C.TimeThreshold,
            significant = C.SignificantChange, spin = C.SpinDuration, hold = HOLD, limit = J().AmountLimit(CASH),
            sid = IsValid(ply) and tostring(ply:SteamID64() or "") or "", nick = IsValid(ply) and tostring(ply:Nick() or ""):sub(1, 64) or "",
        }
    end,

    open = function(s)
        if not s.shown then return end
        local Jp = J()
        local state = Jp.States and Jp.States[CASH]
        if istable(state) and state.pot ~= nil then
            pushState(s, state)
            local spin = state.spinning and Jp.Spins and Jp.Spins[CASH]
            if istable(spin) then s:Push("spin", spinBody(spin)) end
        end
        if s:Mode() ~= CASH then return end
        request(s, "Jackpot.OpenMenu", "open")
        request(s, "Jackpot.RequestHistory", "history")
    end,

    intents = {
        bet = function(s, d)
            local Jp = J()
            local C = Jp.Config
            local amount = d.amount
            if type(amount) ~= "number" or not Jp.ValidAmount(amount, CASH) then return refuse(s, "invalid") end
            if amount < C.MinBet then return refuse(s, "min") end
            if s:Mode() ~= CASH then return refuse(s, "currency") end
            local W = UG.Wallet
            if W and W.Pending and W.Pending() then return refuse(s, "busy") end
            local state = Jp.States and Jp.States[CASH] or {}
            if state.spinning then return refuse(s, "closed") end
            if table.Count(state.players or {}) >= C.MaxPlayers then return refuse(s, "full") end
            local ply = LocalPlayer()
            if IsValid(ply) and ply.canAfford and not ply:canAfford(amount) then return refuse(s, "afford") end
            if not s:Gate("bet", GAPS.bet) then return refuse(s, "gate") end
            net.Start("Jackpot.PlaceBetWide")
                net.WriteDouble(amount)
            net.SendToServer()
        end,

        history = function(s)
            if s:Mode() ~= CASH or not request(s, "Jackpot.RequestHistory", "history") then
                s:Push("refused", {action = "history"})
            end
        end,

        sync = function(s)
            if s:Mode() ~= CASH or not request(s, "Jackpot.OpenMenu", "open") then
                s:Push("refused", {action = "sync"})
            end
        end,
    },

    hooks = {
        ["Jackpot.StateUpdated"] = function(s, cur, state)
            if cur ~= CASH or not s.shown then return end
            pushState(s, state or J().States[CASH])
        end,

        ["Jackpot.SpinStarted"] = function(s, cur, spin)
            if cur ~= CASH or not s.shown then return end
            spin = spin or J().Spins[CASH]
            if istable(spin) then s:Push("spin", spinBody(spin)) end
        end,

        ["Jackpot.HistoryReceived"] = function(s, history)
            if s:Mode() ~= CASH or not istable(history) then return end
            local rows = {__array = true}
            for i, r in ipairs(history) do
                if r.currency ~= CASH then return end
                rows[i] = {round = num(r.round_id), pot = num(r.pot), players = num(r.players), played = r.played == true, won = r.won == true, bet = num(r.bet), amount = num(r.amount)}
            end
            s:Push("history", {rows = rows})
        end,
    },
}

