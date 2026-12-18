-- oink.industries
-- lua source: mutiny/casino.web.coinflip
local UG = UnifiedGambling

local CASH = "DarkRP"
local WIRE = 4294967295
local MAX_ID = 16777215
local GAPS = {create = 10.5, join = 0.5, delete = 0.5, history = 10.5}
local CREATE_WAIT, COUNTDOWN, HOLD, SETTLE, HISTORY = 5, 4, 4, 3, 15
local FACE = "^https://avatars%.[%w%.]*steamstatic%.com/%x+_full%.jpg$"
local floor, max = math.floor, math.max

local function num(value)
    value = tonumber(value)
    if not value or value ~= value or value == math.huge or value == -math.huge then return 0 end
    return value
end

local function whole(v, lo, hi)
    return type(v) == "number" and v == v and v == floor(v) and v >= lo and v <= hi
end

local function games()
    return Coinflip and Coinflip.Games or {}
end

local function settings()
    return Coinflip and Coinflip.Config or {}
end

local function sidOf(ent)
    if not IsValid(ent) or not ent.SteamID64 then return "" end
    return tostring(ent:SteamID64() or "")
end

local function nickOf(ent)
    if IsValid(ent) and ent.IsPlayer and ent:IsPlayer() then return tostring(ent:Nick() or ""):sub(1, 64) end
    return "Unknown"
end

local function nameOf(sid)
    local ply = player.GetBySteamID64(sid)
    if IsValid(ply) then return tostring(ply:Nick() or ""):sub(1, 64) end
    local WH = UG.WebHub
    local cache = WH and WH.Names and WH.Names.cache
    local name = istable(cache) and cache[sid]
    return isstring(name) and name:sub(1, 64) or nil
end

local function need(sids, done)
    local WH = UG.WebHub
    local names = WH and WH.Names
    if #sids > 0 and names and isfunction(names.Need) then return names.Need(sids, done, 1.5) end
    done()
end

local function faces(s, sids)
    local WH = UG.WebHub
    local avatars = WH and WH.Avatars
    if not (avatars and istable(avatars.url)) then return end
    local seen = s.state.faces or {}
    s.state.faces = seen
    local want = {}
    for _, sid in ipairs(sids) do
        if isstring(sid) and sid ~= "" and seen[sid] == nil then
            seen[sid] = false
            want[#want + 1] = sid
        end
    end
    if #want == 0 then return end
    need(want, function()
        if s.closed then return end
        local out, any = {}, false
        for _, sid in ipairs(want) do
            local url = avatars.url[sid]
            if isstring(url) and url:match(FACE) then out[sid], seen[sid], any = url, url, true end
        end
        if any then s:Push("faces", out) end
    end)
end

local function rowOf(id)
    local f = games()[id]
    if not istable(f) or f.currency ~= CASH or not IsValid(f.author) then return nil end
    local me = LocalPlayer()
    return {id = id, sid = sidOf(f.author), nick = nickOf(f.author), bet = num(f.bet), mine = IsValid(me) and f.author == me}
end

local function lobby(s)
    local ids = {}
    for id in pairs(games()) do
        if whole(id, 1, MAX_ID) and rowOf(id) then ids[#ids + 1] = id end
    end
    table.sort(ids)
    local rows, sids = {__array = true}, {}
    for i, id in ipairs(ids) do
        rows[i] = rowOf(id)
        sids[i] = rows[i].sid
    end
    s:Push("lobby", {flips = rows})
    faces(s, sids)
end

local function mine()
    local me, n = LocalPlayer(), 0
    for _, f in pairs(games()) do
        if istable(f) and f.author == me and f.currency == CASH then n = n + 1 end
    end
    return n
end

local function refuse(s, action, reason, extra)
    local d = {action = action, reason = reason}
    for k, v in pairs(extra or {}) do d[k] = v end
    s:Push("refused", d)
end

local function payoutOf(pot, currency)
    if currency == "Credits" then
        local C = UG.Credits and UG.Credits.Config
        return floor(pot * (1 - (C and C.PvPRake or 0)))
    end
    return pot - pot * (settings().ServerTax or 0)
end

local function flipBody(id, f, challenger, winner, rnd, role)
    local me, author = LocalPlayer(), f.author
    local right
    if challenger == me then
        right = winner == me
    elseif author == me then
        right = winner ~= me
    else
        right = IsValid(winner) and winner == challenger
    end
    local pot = num(f.bet) * 2
    return {
        id = id, role = role, rnd = num(rnd), right = right == true, won = IsValid(me) and winner == me,
        author = {sid = sidOf(author), nick = nickOf(author)},
        challenger = {sid = sidOf(challenger), nick = nickOf(challenger)},
        pot = pot, payout = payoutOf(pot, f.currency),
    }
end

local function pushFlip(s, t)
    local body = {}
    for k, v in pairs(t.body) do body[k] = v end
    body.elapsed = max(0, RealTime() - t.at)
    s:Push("flip", body)
end

local function pushFlips(s)
    for id, t in pairs(s.flips or {}) do
        if RealTime() - t.at > t.life then s.flips[id] = nil else pushFlip(s, t) end
    end
end

local function track(s, id, challenger, winner, rnd, role)
    local f = games()[id]
    if not istable(f) or f.currency ~= CASH then return end
    local body = flipBody(id, f, challenger, winner, rnd, role)
    s.flips = s.flips or {}
    local t = {body = body, at = RealTime(), life = COUNTDOWN + body.rnd + SETTLE + HOLD + 1}
    s.flips[id] = t
    faces(s, {body.author.sid, body.challenger.sid})
    if s.shown then pushFlip(s, t) end
end

local function claim(s, id)
    if s.closed or not s.booted or not s.shown then return end
    local f = games()[id]
    if istable(f) and f.currency == CASH then return true end
end

local function send(name, write)
    net.Start(name)
    if write then write() end
    net.SendToServer()
end

return {
    config = function(s)
        local C = settings()
        local ply = LocalPlayer()
        return {
            minBet = num(C.MinBet), maxBet = num(C.MaxBet), wire = WIRE, maxFlips = num(C.MaxCoinflips), tax = num(C.ServerTax),
            announceCreation = not C.DisableCreationAnnouncement, announceWinner = not C.DisableWinAnnouncement,
            minMinutes = 5, maxMinutes = 30, createGap = GAPS.create, createWait = CREATE_WAIT, historyGap = GAPS.history,
            countdown = COUNTDOWN, hold = HOLD, speed = num(C.StartSpeed), history = HISTORY,
            sid = sidOf(ply), nick = IsValid(ply) and tostring(ply:Nick() or ""):sub(1, 64) or "",
        }
    end,

    open = function(s)
        if not s.shown then return end
        hook.Add("Coinflip.ShowFlip", s, claim)
        lobby(s)
        pushFlips(s)
        faces(s, {sidOf(LocalPlayer())})
    end,

    close = function(s)
        hook.Remove("Coinflip.ShowFlip", s)
    end,

    intents = {
        create = function(s, d)
            local C = settings()
            local amount, minutes, ac, aw = d.amount, d.minutes, d.announceCreation, d.announceWinner
            if s:Mode() ~= "cash" then return refuse(s, "create", "currency") end
            local limit = num(C.MaxCoinflips)
            if limit ~= 0 and mine() >= limit then return refuse(s, "create", "limit", {limit = limit}) end
            if not whole(amount, 0, 1e18) or not whole(minutes, 5, 30) or type(ac) ~= "boolean" or type(aw) ~= "boolean" then return refuse(s, "create", "invalid") end
            local ply = LocalPlayer()
            if IsValid(ply) and ply.canAfford and not ply:canAfford(amount) then return refuse(s, "create", "afford", {amount = amount}) end
            if amount < num(C.MinBet) then return refuse(s, "create", "min") end
            if (num(C.MaxBet) ~= 0 and amount > num(C.MaxBet)) or amount > WIRE then return refuse(s, "create", "max") end
            local W = UG.Wallet
            if W and W.Pending and W.Pending() then return refuse(s, "create", "busy") end
            local left = (s.gates.create or 0) - RealTime()
            if left > 0 or not s:Gate("create", GAPS.create) then return refuse(s, "create", "gate", {wait = math.ceil(max(left, 0.01))}) end
            send("Coinflip.Create", function()
                net.WriteUInt(amount, 32)
                net.WriteBool(ac and not C.DisableCreationAnnouncement)
                net.WriteBool(aw and not C.DisableWinAnnouncement)
                net.WriteUInt(minutes, 5)
                net.WriteString(CASH)
            end)
        end,

        join = function(s, d)
            local id = d.id
            if not whole(id, 1, MAX_ID) then return refuse(s, "join", "invalid") end
            local f = games()[id]
            if not istable(f) or f.currency ~= CASH or not IsValid(f.author) then return refuse(s, "join", "gone", {id = id}) end
            local ply = LocalPlayer()
            if f.author == ply then return refuse(s, "join", "own", {id = id}) end
            if s:Mode() ~= "cash" then return refuse(s, "join", "currency", {id = id}) end
            if IsValid(ply) and ply.canAfford and not ply:canAfford(num(f.bet)) then return refuse(s, "join", "afford", {id = id, bet = num(f.bet)}) end
            if not s:Gate("join", GAPS.join) then return refuse(s, "join", "gate", {id = id}) end
            send("Coinflip.Join", function() net.WriteUInt(id, 24) end)
        end,

        delete = function(s, d)
            local id = d.id
            if not whole(id, 1, MAX_ID) then return refuse(s, "delete", "invalid") end
            local f = games()[id]
            if not istable(f) then return refuse(s, "delete", "gone", {id = id}) end
            if f.author ~= LocalPlayer() then return refuse(s, "delete", "notyours", {id = id}) end
            if not s:Gate("delete", GAPS.delete) then return refuse(s, "delete", "gate", {id = id}) end
            send("Coinflip.Delete", function() net.WriteUInt(id, 24) end)
            games()[id] = nil
            hook.Run("Coinflip.Removed", id)
        end,

        history = function(s)
            local left = (s.gates.history or 0) - RealTime()
            if left > 0 or not s:Gate("history", GAPS.history) then return refuse(s, "history", "gate", {wait = max(left, 0.01)}) end
            send("Coinflip.RequestHistory")
        end,

        sync = function(s)
            if s:Mode() ~= "cash" then return refuse(s, "sync", "currency") end
            lobby(s)
            pushFlips(s)
        end,
    },

    hooks = {
        ["Coinflip.Created"] = function(s, id)
            if not s.shown then return end
            local row = rowOf(id)
            if not row then return end
            s:Push("created", row)
            faces(s, {row.sid})
        end,

        ["Coinflip.Removed"] = function(s, id)
            if s.shown and whole(id, 0, MAX_ID) then s:Push("removed", {id = id}) end
        end,

        ["Coinflip.Join"] = function(s, id, winner, rnd)
            track(s, id, LocalPlayer(), winner, rnd, "challenger")
        end,

        ["Coinflip.PlayerJoined"] = function(s, id, challenger, winner, rnd)
            track(s, id, challenger, winner, rnd, "author")
        end,

        ["Coinflip.Join.Error"] = function(s, text)
            s:Push("joinError", {text = tostring(text or ""):sub(1, 200)})
        end,

        ["Coinflip.RequestHistory"] = function(s, result)
            if not istable(result) then return end
            local me = sidOf(LocalPlayer())
            local rows, sids = {__array = true}, {}
            for _, r in ipairs(result) do
                if #rows >= HISTORY then break end
                if istable(r) then
                    local cur = r.currency
                    if cur == nil or cur == "NULL" then cur = Coinflip.GetCurrencyIfNil and Coinflip:GetCurrencyIfNil() or CASH end
                    local sid = tostring(r.opponent or "")
                    rows[#rows + 1] = {sid = sid, pot = num(r.money), won = me ~= "" and tostring(r.winner or "") == me, time = num(r.time), credits = cur == "Credits"}
                    sids[#sids + 1] = sid
                end
            end
            need(sids, function()
                if s.closed then return end
                for _, row in ipairs(rows) do row.nick = nameOf(row.sid) or "Player" end
                s:Push("history", {rows = rows})
                faces(s, sids)
            end)
        end,
    },
}

