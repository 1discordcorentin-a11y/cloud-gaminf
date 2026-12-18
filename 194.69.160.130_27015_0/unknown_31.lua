-- oink.industries
-- lua source: mutiny/casino.web.plinko
local UG = UnifiedGambling

local CURRENCY = {DarkRP = "cash", Credits = "credits"}
local ROWS = 16
local MASS_MIN, MASS_MAX = 2, 100
local SOCIAL_MASS_MAX = 24
local PENDING_MAX = 512
local RISKS = {"low", "medium", "high", "expert"}
local SPEEDS = {1, 0.5, 0.33, 0.2}
local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
local CH = {}
for i = 1, 64 do CH[i - 1] = B64:sub(i, i) end

local floor, max, min = math.floor, math.max, math.min
local Cache = {src = nil, paths = {}}

local function whole(value, lo, hi)
    if type(value) ~= "number" or value ~= value or value ~= floor(value) or value < lo or value > hi then return nil end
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
    return floor(value * 10000 + 0.5) / 10000
end

local function bits(path)
    local out = {__array = true}
    for i = 1, ROWS do out[i] = istable(path) and path[i] == 1 and 1 or 0 end
    return out
end

local function currencyId()
    local W = UG.Wallet
    if W and W.XeninCurrencyId then return W.XeninCurrencyId() end
    return Plinko:GetCurrencyIfNil()
end

local function riskOf(value)
    if not isstring(value) or #value > 16 then return nil end
    local M = Plinko.Multipliers and Plinko.Multipliers[ROWS]
    if not istable(M) or not istable(M[value]) then return nil end
    for _, risk in ipairs(RISKS) do
        if risk == value then return risk end
    end
end

local function social()
    local cv = GetConVar("plinko_social_balls")
    return not cv or cv:GetBool()
end

local function quarter(v)
    v = tonumber(v) or 0
    if v ~= v then v = 0 end
    return math.Clamp(floor(v * 4 + 0.5), 0, 4095)
end

local function encode(frames)
    local first = istable(frames) and frames[1]
    if not istable(first) then return nil end
    local px, py = quarter(first.x), quarter(first.y)
    local out = {CH[floor(px / 64)], CH[px % 64], CH[floor(py / 64)], CH[py % 64]}
    local tx, ty = px, py
    for i = 2, #frames do
        local f = frames[i]
        if istable(f) then
            tx, ty = quarter(f.x), quarter(f.y)
            local dx, dy = math.Clamp(tx - px, -32, 31), math.Clamp(ty - py, -32, 31)
            px, py = px + dx, py + dy
            out[#out + 1] = CH[dx + 32] .. CH[dy + 32]
        end
    end
    local guard = 0
    while (px ~= tx or py ~= ty) and guard < 64 do
        local dx, dy = math.Clamp(tx - px, -32, 31), math.Clamp(ty - py, -32, 31)
        px, py = px + dx, py + dy
        out[#out + 1] = CH[dx + 32] .. CH[dy + 32]
        guard = guard + 1
    end
    return table.concat(out)
end

local function recording(slot)
    local P = PlinkoPhysics
    local all = P and P.TrajectoriesLoaded and P.RecordedTrajectories
    if not istable(all) or not whole(slot, 0, ROWS) then return nil end
    if Cache.src ~= all then Cache.src, Cache.paths = all, {} end
    local items = all[slot] or all[tostring(slot)]
    if not istable(items) or #items == 0 then return nil end
    local idx = math.random(1, #items)
    local key = slot * 100000 + idx
    local hit = Cache.paths[key]
    if hit == nil then
        local item = items[idx]
        hit = istable(item) and encode(item.frames) or false
        Cache.paths[key] = hit
    end
    return hit or nil
end

local function loadPaths()
    local P = PlinkoPhysics
    if P and P.LoadTrajectories and not P.TrajectoriesLoaded and not P.IsDownloading then P:LoadTrajectories() end
end

local function who(ply)
    if not IsValid(ply) or not ply.Nick then return nil end
    return {sid = tostring(ply.SteamID64 and ply:SteamID64() or ""), nick = tostring(ply:Nick() or ""):sub(1, 64)}
end

local function faces(s, sid)
    local WH = UG.WebHub
    local names, avatars = WH and WH.Names, WH and WH.Avatars
    if not (names and isfunction(names.Need) and avatars and istable(avatars.url)) then return end
    local seen = s.state.faces or {}
    s.state.faces = seen
    if not isstring(sid) or sid == "" or seen[sid] ~= nil then return end
    seen[sid] = false
    names.Need({sid}, function()
        if s.closed then return end
        local url = avatars.url[sid]
        if isstring(url) and url:match("^https://avatars%.[%w%.]*steamstatic%.com/%x+_full%.jpg$") then
            seen[sid] = url
            s:Push("faces", {[sid] = url})
        elseif url == nil then
            seen[sid] = nil
        end
    end, 1.5)
end

local function viewer(s, on)
    net.Start(on and "Plinko.SessionStart" or "Plinko.SessionEnd")
    net.SendToServer()
    s.state.viewer = on
end

local function remember(s, id)
    local balls = s.state.balls or {}
    s.state.balls = balls
    if not balls[id] then
        s.state.pending = (s.state.pending or 0) + 1
        if s.state.pending > PENDING_MAX then
            balls, s.state.pending = {}, 1
            s.state.balls = balls
        end
    end
    balls[id] = true
end

return {
    config = function()
        local C = Plinko.Config or {}
        local M = Plinko.Multipliers and Plinko.Multipliers[ROWS] or {}
        local ply = LocalPlayer()
        local boost = IsValid(ply) and MVPPlus and MVPPlus.GetBetMultiplier and tonumber(MVPPlus:GetBetMultiplier(ply)) or 1
        local risks, mults, caps = {__array = true}, {}, {}
        for _, risk in ipairs(RISKS) do
            if istable(M[risk]) then
                risks[#risks + 1] = risk
                local row = {__array = true}
                for i, v in ipairs(M[risk]) do row[i] = mult4(v) end
                mults[risk] = row
                local cap = Plinko.GetMaxBet and Plinko:GetMaxBet(risk)
                if cap and C.MaxBet and cap < C.MaxBet then caps[risk] = floor(cap * max(1, boost or 1)) end
            end
        end
        return {
            minBet = C.MinBet or 1000, maxBet = C.MaxBet or 100000000, rows = ROWS, risks = risks, mults = mults, caps = caps,
            massMin = MASS_MIN, massMax = MASS_MAX, speeds = list(SPEEDS), social = social(),
        }
    end,

    open = function(s)
        loadPaths()
        if s.shown and (s.state.viewer ~= true or s:Gate("viewer", 0.25)) then viewer(s, true) end
    end,

    close = function(s)
        if s.state.viewer ~= false then viewer(s, false) end
    end,

    intents = {
        drop = function(s, d)
            local bet, risk = whole(d.bet, 1, 4294967295), riskOf(d.risk)
            if not bet or not risk or not s.shown or not s:Gate("drop", 0.2) then return s:Push("refused", {action = "drop", quiet = true}) end
            net.Start("Plinko.DropBall")
                net.WriteUInt(bet, 32)
                net.WriteUInt(ROWS, 8)
                net.WriteString(risk)
                net.WriteString(currencyId())
            net.SendToServer()
        end,

        mass = function(s, d)
            local bet, count, risk = whole(d.bet, 1, 4294967295), whole(d.count, MASS_MIN, MASS_MAX), riskOf(d.risk)
            if not bet or not count or not risk or not s.shown or not s:Gate("mass", 3) then return s:Push("refused", {action = "mass"}) end
            local currency = currencyId()
            s.state.massCurrency = currency
            net.Start("Plinko.MassDrop")
                net.WriteUInt(bet, 32)
                net.WriteUInt(count, 8)
                net.WriteUInt(ROWS, 8)
                net.WriteString(risk)
                net.WriteString(currency)
            net.SendToServer()
        end,

        landed = function(s, d)
            local id, balls = whole(d.ball, 1, 4294967295), s.state.balls
            if not id or not balls or not balls[id] then return end
            balls[id] = nil
            s.state.pending = max(0, (s.state.pending or 1) - 1)
            net.Start("Plinko.BallLanded")
                net.WriteUInt(id, 32)
            net.SendToServer()
        end,

        massLanded = function(s, d)
            local id, index = whole(d.mass, 1, 4294967295), whole(d.index, 1, MASS_MAX)
            local m = id and s.state.mass and s.state.mass[id]
            if not m or not index or index > m.count or m.acked[index] then return end
            m.acked[index] = true
            m.left = m.left - 1
            if m.left <= 0 then s.state.mass[id] = nil end
            net.Start("Plinko.MassBallLanded")
                net.WriteUInt(id, 32)
                net.WriteUInt(index, 8)
            net.SendToServer()
        end,

        others = function(s, d)
            if type(d.on) ~= "boolean" then return end
            RunConsoleCommand("plinko_social_balls", d.on and "1" or "0")
        end,

        viewer = function(s, d)
            if d.on ~= false or s.state.viewer == false then return end
            viewer(s, false)
        end,

        flush = function(s)
            if not s:Gate("flush", 0.5) then return end
            viewer(s, false)
            if s.shown then viewer(s, true) end
        end,
    },

    hooks = {
        ["Plinko.BallDropped"] = function(s, d)
            local id = whole(d.ballId, 1, 4294967295)
            if not id then return end
            remember(s, id)
            s.state.currency = d.currency
            s:Push("dropped", {
                ball = id, slot = d.slot, mult = mult4(d.multiplier), win = d.winnings or 0, bet = d.betAmount or 0, won = d.won == true,
                currency = CURRENCY[d.currency] or s:Mode(), path = bits(d.path), t = recording(d.slot),
            })
        end,
        ["Plinko.DropRejected"] = function(s)
            s:Push("refused", {action = "drop"})
        end,
        ["Plinko.WinningsReceived"] = function(s, d)
            s:Push("paid", {win = d.winnings or 0, mult = mult4(d.multiplier), won = d.won == true, currency = CURRENCY[s.state.currency] or s:Mode()})
        end,
        ["Plinko.MassDropped"] = function(s, d)
            local id = whole(d.massId, 1, 4294967295)
            local results = istable(d.results) and d.results or {}
            if not id or #results == 0 then return end
            s.state.mass = s.state.mass or {}
            s.state.mass[id] = {count = #results, left = #results, acked = {}}
            local balls = {__array = true}
            for i, r in ipairs(results) do
                balls[i] = {slot = r.slot, mult = mult4(r.multiplier), win = r.winnings or 0, won = r.won == true, path = bits(r.path), t = recording(r.slot)}
            end
            s:Push("mass", {mass = id, bet = d.betAmount or 0, balls = balls, currency = CURRENCY[s.state.massCurrency] or s:Mode()})
        end,
        ["Plinko.MassDropRejected"] = function(s)
            s:Push("refused", {action = "mass"})
        end,
        ["Plinko.SocialBallDropped"] = function(s, ply, slot)
            if not s.shown or not social() or ply == LocalPlayer() then return end
            local w = who(ply)
            if not w or not whole(slot, 0, ROWS) then return end
            s:Push("social", {who = w, gap = 0, balls = {__array = true, {slot = slot, t = recording(slot)}}})
            faces(s, w.sid)
        end,
        ["Plinko.SocialMassDropped"] = function(s, ply, slots)
            if not s.shown or not social() or ply == LocalPlayer() or not istable(slots) or #slots == 0 then return end
            local w = who(ply)
            if not w then return end
            local count = min(#slots, SOCIAL_MASS_MAX)
            local step = max(1, floor(#slots / count))
            local balls = {__array = true}
            for i = 1, #slots, step do
                if #balls >= count then break end
                local slot = whole(slots[i], 0, ROWS)
                if slot then balls[#balls + 1] = {slot = slot, t = recording(slot)} end
            end
            s:Push("social", {who = w, gap = 0.12, balls = balls})
            faces(s, w.sid)
        end,
    },
}

