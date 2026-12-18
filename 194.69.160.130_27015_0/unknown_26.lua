-- oink.industries
-- lua source: mutiny/casino.web.crash
local UG = UnifiedGambling

local MAX_WIRE = 4294967295
local MAX_AUTO = 1e30
local GAPS = {bet = 1, cashout = 0.5, auto = 0.2, social = 0.2, sub = 0.25}
local floor, max = math.floor, math.max

local function num(value)
    value = tonumber(value)
    if not value or value ~= value or value == math.huge or value == -math.huge then return 0 end
    return value
end

local function whole(value, lo, hi)
    if type(value) ~= "number" or value ~= value or value ~= floor(value) or value < lo or value > hi then return nil end
    return value
end

local function finite(value, lo, hi)
    if type(value) ~= "number" or value ~= value or value < lo or value > hi then return nil end
    return value
end

local function mine()
    local ply = LocalPlayer()
    return IsValid(ply) and tostring(ply:SteamID64() or "") or ""
end

local function myBet()
    local list = Crash and Crash.Players
    local entry = istable(list) and list[mine()]
    return istable(entry) and entry or nil
end

local function players()
    local out = {__array = true}
    for sid, d in pairs(Crash.Players or {}) do
        if istable(d) then
            out[#out + 1] = {sid = tostring(sid), nick = tostring(d.nick or ""):sub(1, 64), bet = num(d.bet), out = d.cashedOut == true, x = num(d.cashoutMultiplier), cur = d.currency == "Credits" and "credits" or "cash"}
        end
    end
    table.sort(out, function(a, b) return a.sid < b.sid end)
    return out
end

local function elapsed()
    if Crash.GameState ~= "active" or num(Crash.StartTime) <= 0 then return 0 end
    return max(0, CurTime() - Crash.StartTime)
end

local function snapshot()
    local d = {state = tostring(Crash.GameState or "waiting"), round = floor(num(Crash.RoundID)), count = floor(num(Crash.CountdownTime)), elapsed = elapsed(), players = players(), pot = num(Crash.TotalPot), armed = num(Crash.AutoCashoutArmed)}
    if d.state == "crashed" then d.crash = num(Crash.CrashPoint) end
    return d
end

local function recent()
    local out = {__array = true}
    for i, e in ipairs(Crash.RecentCrashes or {}) do out[i] = {__array = true, floor(num(e.roundId)), num(e.crashPoint)} end
    return out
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

local function subscribe(s, on)
    s.state.sub = on
    net.Start(on and "Crash.Menu" or "Crash.MenuClosed")
    net.SendToServer()
end

local function currency()
    local W = UG.Wallet
    if W and W.XeninCurrencyId then return W.XeninCurrencyId() end
    return Crash:GetCurrencyIfNil()
end

return {
    config = function(s)
        local C = Crash.Config or {}
        local auto, social = GetConVar("crash_auto_cashout"), GetConVar("crash_social_cashouts")
        local ply = LocalPlayer()
        return {
            minBet = num(C.MinBet), maxBet = num(C.MaxBet), maxMult = num(C.MaxMultiplier) > 0 and num(C.MaxMultiplier) or 10000, countdown = num(C.CountdownTime), tax = num(C.ServerTax),
            recent = floor(num(Crash.RecentCrashesMax)) > 0 and floor(num(Crash.RecentCrashesMax)) or 10, wire = MAX_WIRE,
            auto = auto and num(auto:GetFloat()) or 0, social = social == nil or social:GetBool(),
            sid = mine(), nick = IsValid(ply) and tostring(ply:Nick() or ""):sub(1, 64) or "",
        }
    end,

    open = function(s)
        if #(Crash.RecentCrashes or {}) > 0 then s:Push("recent", {list = recent()}) end
        if s.shown then subscribe(s, true) end
    end,

    close = function(s)
        if s.state.sub ~= false then subscribe(s, false) end
    end,

    intents = {
        bet = function(s, d)
            local amount = whole(d.amount, 1, MAX_WIRE)
            local auto = finite(d.auto == nil and 0 or d.auto, 0, MAX_AUTO)
            if not amount or not auto then return s:Push("refused", {action = "bet"}) end
            local st = Crash.GameState
            if (st ~= "waiting" and st ~= "countdown") or myBet() or not s:Gate("bet", GAPS.bet) then return s:Push("refused", {action = "bet"}) end
            net.Start("Crash.PlaceBet")
                net.WriteUInt(amount, 32)
                net.WriteString(currency())
                net.WriteFloat(auto)
            net.SendToServer()
        end,

        cashout = function(s)
            local b = myBet()
            if Crash.GameState ~= "active" or not b or b.cashedOut or not s:Gate("cashout", GAPS.cashout) then return s:Push("refused", {action = "cashout"}) end
            net.Start("Crash.CashOut")
            net.SendToServer()
        end,

        auto = function(s, d)
            local x = finite(d.x == nil and 0 or d.x, 0, MAX_AUTO)
            if type(d.on) ~= "boolean" or not x or not s:Gate("auto", GAPS.auto) then return s:Push("refused", {action = "auto"}) end
            local value = (d.on and x >= 1.01) and x or 0
            RunConsoleCommand("crash_auto_cashout", tostring(value))
            local b = myBet()
            if b and b.cashedOut then return end
            net.Start("Crash.SetAutoCashout")
                net.WriteFloat(value)
            net.SendToServer()
        end,

        social = function(s, d)
            if type(d.on) ~= "boolean" or not s:Gate("social", GAPS.social) then return s:Push("refused", {action = "social"}) end
            RunConsoleCommand("crash_social_cashouts", d.on and "1" or "0")
        end,

        sub = function(s, d)
            if type(d.on) ~= "boolean" or (d.on and not s.shown) or not s:Gate("sub", GAPS.sub) then return s:Push("refused", {action = "sub"}) end
            if not d.on and s.state.sub == false then return end
            subscribe(s, d.on)
        end,
    },

    hooks = {
        ["Crash.StateUpdated"] = function(s)
            local d = snapshot()
            s:Push("state", d)
            faces(s, d.players)
        end,
        ["Crash.PlayersUpdated"] = function(s)
            local list = players()
            s:Push("players", {players = list, pot = num(Crash.TotalPot), elapsed = elapsed()})
            faces(s, list)
        end,
        ["Crash.CountdownUpdated"] = function(s)
            s:Push("count", {n = floor(num(Crash.CountdownTime))})
        end,
        ["Crash.PlayerCashedOut"] = function(s, sid, mult)
            s:Push("cashout", {sid = tostring(sid or ""), x = num(mult), elapsed = elapsed()})
        end,
        ["Crash.RecentCrashesUpdated"] = function(s)
            s:Push("recent", {list = recent()})
        end,
        ["Crash.AutoCashoutConfirmed"] = function(s, armed)
            s:Push("armed", {x = num(armed)})
        end,
    },
}

