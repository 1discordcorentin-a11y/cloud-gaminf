-- oink.industries
-- lua source: mutiny/casino.web.russianroulette
local UG = UnifiedGambling

local CASH = "DarkRP"
local WIRE = 4294967295
local IDS = 16777215
local TURN, START, STEP, COUNTDOWN, HOLD, IDLE = 30, 5, 2, 4, 5, 45
local GAPS = {create = 10.5, join = 0.5, delete = 0.5, pull = 0.25, history = 10.5}
local GRACE = 1
local max, floor, ceil = math.max, math.floor, math.ceil

local function R()
    return RussianRoulette
end

local function num(value)
    value = tonumber(value)
    if not value or value ~= value or value == math.huge or value == -math.huge then return 0 end
    return value
end

local function whole(value, lo, hi)
    return type(value) == "number" and value == value and value == floor(value) and value >= lo and value <= hi
end

local function sidOf(ent)
    if not IsValid(ent) or not ent.SteamID64 then return "" end
    return tostring(ent:SteamID64() or "")
end

local function nickOf(ent)
    if not IsValid(ent) or not ent.Nick then return "" end
    return tostring(ent:Nick() or ""):sub(1, 64)
end

local function me()
    return LocalPlayer()
end

local function faces(s, sids)
    local WH = UG.WebHub
    local names, avatars = WH and WH.Names, WH and WH.Avatars
    if not (names and isfunction(names.Need) and avatars and istable(avatars.url)) then return end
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

local function nameFor(sid)
    local ply = player.GetBySteamID64(sid)
    if IsValid(ply) then return nickOf(ply) end
    local WH = UG.WebHub
    local cache = WH and WH.Names and WH.Names.cache
    local name = istable(cache) and cache[sid]
    if isstring(name) and name ~= "" then return name:sub(1, 64) end
end

local function lobby()
    local games, count = {__array = true}, 0
    for id, g in pairs(R().Games or {}) do
        if istable(g) and g.currency == CASH then
            count = count + 1
            if IsValid(g.author) then
                games[#games + 1] = {id = id, sid = sidOf(g.author), nick = nickOf(g.author), bet = num(g.bet), lives = num(g.lives), mine = g.author == me()}
            end
        end
    end
    table.sort(games, function(a, b) return a.id < b.id end)
    return {count = count, games = games}
end

local function pushLobby(s)
    if not s.shown then return end
    local body = lobby()
    s:Push("lobby", body)
    local sids = {}
    for i, g in ipairs(body.games) do sids[i] = g.sid end
    faces(s, sids)
end

local function mine()
    local n = 0
    for _, g in pairs(R().Games or {}) do
        if istable(g) and g.author == me() and g.currency == CASH then n = n + 1 end
    end
    return n
end

local function pot(d)
    local total = d.bet * 2
    return total - total * num(R().Config.ServerTax)
end

local function sideOf(d, ent, sid)
    if IsValid(ent) then
        if ent == d.author then return "a" end
        if ent == d.challenger then return "c" end
        sid = sidOf(ent)
    end
    if isstring(sid) and sid ~= "" then
        if sid == d.sidA then return "a" end
        if sid == d.sidC then return "c" end
    end
end

local function snapshot(d)
    local now = CurTime()
    local body = {
        id = d.id, me = d.me, bet = d.bet, pot = pot(d), lives = d.lives, livesA = d.livesA, livesC = d.livesC,
        a = {sid = d.sidA, nick = d.nickA}, c = {sid = d.sidC, nick = d.nickC},
        since = max(0, now - d.at), chamber = d.chamber, native = d.native == true,
    }
    if d.turn then body.turn = {side = d.turn.side, chamber = d.turn.chamber, left = max(0, TURN - (now - d.turn.at))} end
    if d.over then body.over = {kind = d.over.kind, winner = d.over.winner, loser = d.over.loser, winnings = d.over.winnings, ago = max(0, now - d.over.at)} end
    return body
end

local function live(d)
    return d ~= nil and not d.over and not d.native
end

local function stopWatch(s)
    if s.watchName then timer.Remove(s.watchName) end
    s.hiddenAt = nil
end

local function handBack(s)
    local d = s.duel
    if not live(d) then return end
    d.native = true
    stopWatch(s)
    if s.shown and not s.closed then s:Push("handoff", {id = d.id}) end
    local Rr = R()
    if not (Rr and Rr.CreateGameUI) then return end
    Rr:CreateGameUI(d.id, d.challenger, d.lives, {author = d.author, bet = d.bet, lives = d.lives, currency = d.currency, gameId = d.id})
    local f = Rr.ActiveGameUI
    if not IsValid(f) then return end
    f.authorLives, f.challengerLives = d.livesA, d.livesC
    if d.turn and f.HandleGameUpdate then
        f:HandleGameUpdate("turn", {gameId = d.id, player = d.turn.side == "a" and d.author or d.challenger, chamber = d.turn.chamber})
        f.turnStartTime = d.turn.at
    end
end

local function watch(s)
    stopWatch(s)
    local name = "casino.web.russianroulette." .. tostring(s):gsub("%W", "")
    s.watchName = name
    timer.Create(name, 0.25, 0, function()
        if not live(s.duel) then return stopWatch(s) end
        if s.closed then return handBack(s) end
        if s.shown then s.hiddenAt = nil return end
        s.hiddenAt = s.hiddenAt or RealTime()
        if RealTime() - s.hiddenAt >= GRACE then handBack(s) end
    end)
end

local function claim(s, id, challenger, lives, tbl)
    if s.closed or not s.booted or not s.shown or s.shrunk then return end
    local d = s.duel
    if d and (d.id == id or live(d)) then return end
    if not istable(tbl) or tbl.currency ~= CASH or not IsValid(challenger) then return end
    local author = IsValid(tbl.author) and tbl.author or me()
    lives = floor(num(lives))
    if lives < 1 then return end
    d = {
        id = id, author = author, challenger = challenger, bet = num(tbl.bet), lives = lives, livesA = lives, livesC = lives, currency = CASH,
        sidA = sidOf(author), nickA = nickOf(author), sidC = sidOf(challenger), nickC = nickOf(challenger), at = CurTime(), chamber = 1,
    }
    d.me = author == me() and "a" or "c"
    s.duel = d
    s:Push("duel", snapshot(d))
    faces(s, {d.sidA, d.sidC})
    watch(s)
    return true
end

local function refuse(s, action, reason, extra)
    local body = extra or {}
    body.action, body.reason = action, reason
    s:Push("refused", body)
end

local function gameId(value)
    return whole(value, 1, IDS) and value or nil
end

local function update(s, id, kind, data)
    local d = s.duel
    if not d or d.id ~= id or d.over or not istable(data) then return end
    local now = CurTime()
    d.updated = now
    local body
    if kind == "turn" then
        local side = sideOf(d, data.player)
        if not side then return end
        d.chamber = floor(num(data.chamber))
        d.turn = {side = side, chamber = d.chamber, at = now}
        body = {"turn", {id = id, side = side, chamber = d.chamber, left = TURN}}
    elseif kind == "shot" then
        local side = sideOf(d, data.player)
        if not side then return end
        local hit = data.hit == true
        if hit then
            if side == "a" then d.livesA = max(0, d.livesA - 1) else d.livesC = max(0, d.livesC - 1) end
            d.chamber = 1
        else
            d.chamber = d.chamber + 1
        end
        d.turn = nil
        body = {"shot", {id = id, side = side, hit = hit, livesA = d.livesA, livesC = d.livesC}}
        if hit and not d.native and s.shown and util.ScreenShake and IsValid(me()) then util.ScreenShake(me():GetPos(), 5, 5, 0.5, 100) end
    elseif kind == "backedout" then
        d.over = {kind = "backedout", winner = sideOf(d, data.winner), loser = sideOf(d, data.backedOutPlayer), winnings = num(data.winnings), at = now}
    elseif kind == "winner" then
        local winner = sideOf(d, data.winner, data.winnerSid64)
        d.over = {kind = "winner", winner = winner, loser = winner == "a" and "c" or winner == "c" and "a" or nil, winnings = num(data.winnings), at = now}
    else
        return
    end
    if d.over then
        d.turn = nil
        stopWatch(s)
        body = {"over", {id = id, kind = d.over.kind, winner = d.over.winner, loser = d.over.loser, winnings = d.over.winnings, livesA = d.livesA, livesC = d.livesC}}
    end
    if d.native or not s.shown then return end
    s:Push(body[1], body[2])
end

local function history(s, result)
    local rows, sids, seen = {__array = true}, {}, {}
    local mySid = sidOf(me())
    for _, r in ipairs(istable(result) and result or {}) do
        if istable(r) then
            local opponent = tostring(r.opponent or "")
            rows[#rows + 1] = {
                opponent = opponent, money = num(r.money), won = tostring(r.winner or "") == mySid, time = num(r.time),
                currency = r.currency == "Credits" and "credits" or "cash",
            }
            if opponent:match("^%d+$") and not seen[opponent] then
                seen[opponent] = true
                sids[#sids + 1] = opponent
            end
        end
    end
    local function push()
        if s.closed then return end
        local names = {}
        for _, sid in ipairs(sids) do names[sid] = nameFor(sid) or "Player" end
        s:Push("history", {rows = rows, names = names})
        faces(s, sids)
    end
    local WH = UG.WebHub
    if WH and WH.Names and isfunction(WH.Names.Need) and #sids > 0 then
        WH.Names.Need(sids, push, 1.5)
    else
        push()
    end
end

return {
    config = function(s)
        local C = R().Config
        local ply = me()
        return {
            minBet = C.MinBet, maxBet = C.MaxBet, wire = WIRE, maxGames = C.MaxGames, maxLives = C.MaxLives, tax = num(C.ServerTax),
            announceCreation = not C.DisableCreationAnnouncement, announceWinner = not C.DisableWinAnnouncement,
            timeMin = 5, timeMax = 30, turn = TURN, start = START, step = STEP, countdown = COUNTDOWN, hold = HOLD, idle = IDLE,
            createWait = GAPS.create, historyWait = GAPS.history,
            sid = sidOf(ply), nick = nickOf(ply),
        }
    end,

    open = function(s)
        if not s.shown then return end
        hook.Add("RussianRoulette.ShowGame", s, claim)
        pushLobby(s)
        local d = s.duel
        if d and d.over and CurTime() - d.over.at > HOLD + 0.5 then
            s.duel, d = nil, nil
        end
        s:Push("duel", d and not d.native and snapshot(d) or {id = 0})
        if d and not d.native then faces(s, {d.sidA, d.sidC}) end
    end,

    close = function(s)
        hook.Remove("RussianRoulette.ShowGame", s)
        if live(s.duel) then
            timer.Simple(0, function() handBack(s) end)
        else
            stopWatch(s)
        end
    end,

    shrink = function(s, on)
        if on and live(s.duel) then timer.Simple(0, function() if s.shrunk then handBack(s) end end) end
    end,

    intents = {
        create = function(s, d)
            local C = R().Config
            local amount, lives, minutes = d.amount, d.lives, d.minutes
            if not whole(amount, 1, 1e18) then return refuse(s, "create", "invalid") end
            if not whole(lives, 1, C.MaxLives) or not whole(minutes, 5, 30) or type(d.announceCreation) ~= "boolean" or type(d.announceWinner) ~= "boolean" then
                return refuse(s, "create", "invalid")
            end
            if s:Mode() ~= "cash" then return refuse(s, "create", "currency") end
            local ply = me()
            if IsValid(ply) and ply.canAfford and not ply:canAfford(amount) then return refuse(s, "create", "afford") end
            if amount < C.MinBet then return refuse(s, "create", "min") end
            if C.MaxBet ~= 0 and amount > C.MaxBet then return refuse(s, "create", "max") end
            if amount > WIRE then return refuse(s, "create", "wire") end
            if C.MaxGames ~= 0 and mine() >= C.MaxGames then return refuse(s, "create", "limit") end
            if not s:Gate("create", GAPS.create) then return refuse(s, "create", "wait", {wait = ceil((s.gates.create or 0) - RealTime())}) end
            net.Start("RussianRoulette.Create")
                net.WriteUInt(amount, 32)
                net.WriteUInt(lives, 8)
                net.WriteBool(d.announceCreation and not C.DisableCreationAnnouncement)
                net.WriteBool(d.announceWinner and not C.DisableWinAnnouncement)
                net.WriteUInt(minutes, 5)
                net.WriteString(CASH)
            net.SendToServer()
        end,

        join = function(s, d)
            local id = gameId(d.id)
            if not id then return refuse(s, "join", "invalid") end
            local g = R().Games[id]
            if not istable(g) or g.currency ~= CASH or not IsValid(g.author) then return refuse(s, "join", "gone", {id = id}) end
            if g.author == me() then return refuse(s, "join", "own", {id = id}) end
            if s:Mode() ~= "cash" then return refuse(s, "join", "currency", {id = id}) end
            if live(s.duel) then return refuse(s, "join", "busy", {id = id}) end
            local ply = me()
            if IsValid(ply) and ply.canAfford and not ply:canAfford(num(g.bet)) then return refuse(s, "join", "afford", {id = id, need = num(g.bet)}) end
            if not s:Gate("join", GAPS.join) then return refuse(s, "join", "gate", {id = id}) end
            net.Start("RussianRoulette.Join")
                net.WriteUInt(id, 24)
            net.SendToServer()
        end,

        delete = function(s, d)
            local id = gameId(d.id)
            local g = id and R().Games[id]
            if not istable(g) or g.author ~= me() then return refuse(s, "delete", "gone", {id = id}) end
            if not s:Gate("delete", GAPS.delete) then return refuse(s, "delete", "gate", {id = id}) end
            net.Start("RussianRoulette.Delete")
                net.WriteUInt(id, 24)
            net.SendToServer()
            R().Games[id] = nil
            hook.Run("RussianRoulette.Removed", id)
        end,

        pull = function(s, d)
            local duel = s.duel
            if not live(duel) or duel.id ~= gameId(d.id) or not duel.turn or duel.turn.side ~= duel.me then return refuse(s, "pull", "turn") end
            if not s:Gate("pull", GAPS.pull) then return refuse(s, "pull", "gate") end
            net.Start("RussianRoulette.PullTrigger")
                net.WriteUInt(duel.id, 24)
            net.SendToServer()
        end,

        history = function(s)
            if not s:Gate("history", GAPS.history) then return refuse(s, "history", "wait", {wait = ceil((s.gates.history or 0) - RealTime())}) end
            net.Start("RussianRoulette.RequestHistory")
            net.SendToServer()
        end,
    },

    hooks = {
        ["RussianRoulette.Created"] = function(s, id)
            pushLobby(s)
            local g = R().Games[id]
            if s.shown and istable(g) and g.author == me() and g.currency == CASH then s:Push("created", {id = id}) end
        end,

        ["RussianRoulette.Removed"] = function(s)
            pushLobby(s)
        end,

        ["RussianRoulette.Join.Error"] = function(s, text)
            if s.shown then s:Push("joinError", {text = tostring(text or ""):sub(1, 160)}) end
        end,

        ["RussianRoulette.GameUpdate"] = function(s, id, kind, data)
            update(s, id, kind, data)
        end,

        ["RussianRoulette.RequestHistory"] = function(s, result)
            history(s, result)
        end,
    },
}

