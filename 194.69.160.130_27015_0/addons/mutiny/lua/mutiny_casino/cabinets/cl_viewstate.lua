-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/cabinets/cl_viewstate.lua
local C, S = MutinyCabinets.Config, MutinyCabinets.Spectate
local V = MutinyCabinets.ViewState or {}
if V.Shutdown then V.Shutdown() end
MutinyCabinets.ViewState = V
V.rows = setmetatable({}, {__mode = "k"})
V.identity, V.publisher, V.watching, V.bridged = nil, nil, false, nil
local bridge = MutinyCabinets.ViewBridge
local MAX_DATA, active, nonce = 16384, true, 0
local KEEPALIVE = 1.5

local function newer(value, previous)
    local distance = (value - previous) % 4294967296
    return distance > 0 and distance < 2147483648
end

local function valid(cab, owner, game)
    return IsValid(cab) and cab:GetClass() == "mutiny_cabinet" and IsValid(owner)
        and cab:GetOccupant() == owner and cab:GetGameId() == game and C.Games[game] ~= nil
end

local function currentPublisher(row)
    return active and V.publisher == row and V.identity == row.identity and RealTime() - row.identity.at <= 3
        and valid(row.cab, LocalPlayer(), row.game) and IsValid(row.html)
        and MutinyCabinets.UI and MutinyCabinets.UI.Cabinet == row.cab and MutinyCabinets.UI.Mode == "game"
        and IsValid(MutinyCabinets.UI.Game) and IsValid(MutinyCabinets.UI.Game.Panel) and MutinyCabinets.UI.Game.Panel.dhtml == row.html
end

local function bindPublisher(row)
    row.nextBind = RealTime() + 1
    row.html:AddFunction("CabinetView", "missing", function(token)
        if tonumber(token) ~= row.nonce or not currentPublisher(row) or RealTime() < (row.nextInject or 0) then return end
        row.nextInject = RealTime() + 1
        row.html:Call(bridge)
    end)
    row.html:AddFunction("CabinetView", "snapshot", function(token, raw)
        if tonumber(token) ~= row.nonce or not currentPublisher(row) or not isstring(raw) or #raw > MAX_DATA then return end
        local value = util.JSONToTable(raw)
        if not istable(value) then return end
        if tostring(value.roundId or "") ~= row.identity.roundId then value.phase, value.elapsed, value.paused = nil, nil, nil end
        value.roundId = row.identity.roundId
        if value.phase == nil or value.phase == "" or value.phase == "idle" then value.elapsed = nil end
        local json = util.TableToJSON(value)
        if not json or #json > MAX_DATA then return end
        local now, hash = RealTime(), util.CRC(json)
        if row.lastHash == hash and now - (row.lastSent or -10) < 1 then return end
        local packed = util.Compress(json)
        if not packed or #packed > MAX_DATA then return end
        row.lastHash, row.lastSent = hash, now
        net.Start("MutinyCabinets.ViewState")
        net.WriteEntity(row.cab) net.WriteString(row.game)
        net.WriteUInt(row.identity.generation, 32) net.WriteUInt(row.identity.revision, 32)
        net.WriteUInt(#packed, 16) net.WriteData(packed, #packed)
        net.SendToServer()
        V.published = (V.published or 0) + 1
    end)
end

net.Receive("MutinyCabinets.ViewIdentity", function()
    local cab, game = net.ReadEntity(), net.ReadString()
    local generation, revision, roundId, startedAt = net.ReadUInt(32), net.ReadUInt(32), net.ReadString(), net.ReadDouble()
    if not active or not valid(cab, LocalPlayer(), game) or generation == 0 or #roundId > 128 or startedAt ~= startedAt or startedAt < 0 or startedAt > 10000000000 then return end
    local previous = V.identity
    if previous and previous.cab == cab and previous.game == game and previous.generation == generation then
        if revision ~= previous.revision and not newer(revision, previous.revision) then return end
        if revision == previous.revision and roundId == previous.roundId then previous.at = RealTime() return end
    elseif previous and previous.cab == cab and previous.game == game and not newer(generation, previous.generation) then
        return
    end
    V.identity = {cab = cab, game = game, generation = generation, revision = revision, roundId = roundId, startedAt = startedAt, at = RealTime()}
    V.publisher = nil
end)

local function matchingRound(round, row)
    return round and round.generation == row.generation and round.owner == row.owner:SteamID64()
end

function S.ApplyView(entry, force)
    if not active or not entry or not entry.ready or not IsValid(entry.html) then return end
    if entry.paused then return end
    local cab = IsValid(entry.cab) and entry.cab or entry.reserved
    local row = V.rows[cab]
    if not row or not valid(cab, row.owner, row.game) or entry.gameId ~= row.game then return end
    local state = S.cabs[cab]
    local round = entry.round or state and state.latest or entry.viewIdentity
    if not matchingRound(round, row) then return end
    if not force and entry.viewSequence == row.sequence and entry.viewGeneration == row.generation then return end
    local value = {roundId = row.value.roundId, ui = row.value.ui}
    if entry.round and entry.round.revision == row.revision and entry.round.roundId == row.value.roundId and RealTime() - row.at <= 2 and math.abs(CurTime() - row.serverAt) <= 2.5 then
        value.phase, value.elapsed, value.paused, value.speed = row.value.phase, row.value.elapsed, row.value.paused, row.value.speed
    end
    local json = util.TableToJSON(value)
    if not json or #json > MAX_DATA then return end
    local inject = not entry.viewInjected and bridge or ""
    entry.viewInjected, entry.viewSequence, entry.viewGeneration = true, row.sequence, row.generation
    entry.html:Call(inject .. "window.CabinetApplyView&&window.CabinetApplyView(" .. json .. ");")
    V.applied = (V.applied or 0) + 1
end

net.Receive("MutinyCabinets.ViewState", function(length)
    if not active or length < 128 or length > (MAX_DATA + 192) * 8 then return end
    local cab, owner, game = net.ReadEntity(), net.ReadEntity(), net.ReadString()
    local generation, revision, sequence, serverAt, bytes = net.ReadUInt(32), net.ReadUInt(32), net.ReadUInt(32), net.ReadDouble(), net.ReadUInt(16)
    if not valid(cab, owner, game) or owner == LocalPlayer() or generation == 0 or bytes < 2 or bytes > MAX_DATA
        or serverAt ~= serverAt or length < bytes * 8 + 2 * (MAX_EDICT_BITS or 13) + (#game + 1) * 8 + 176 then return end
    local old = V.rows[cab]
    if old and old.owner == owner and old.game == game then
        if generation == old.generation and not newer(sequence, old.sequence) then return end
        if generation ~= old.generation and not newer(generation, old.generation) then return end
    end
    local packed = net.ReadData(bytes)
    if not packed or #packed ~= bytes then return end
    local raw = util.Decompress(packed, MAX_DATA)
    if not raw or #raw > MAX_DATA then return end
    local value = util.JSONToTable(raw)
    if not istable(value) or not isstring(value.roundId) or #value.roundId > 128 or value.ui ~= nil and not istable(value.ui) then return end
    local row = {owner = owner, game = game, generation = generation, revision = revision, sequence = sequence, serverAt = serverAt, at = RealTime(), value = value}
    V.rows[cab] = row
    V.received = (V.received or 0) + 1
    if S.EnsureView then S.EnsureView(cab, row) end
    local state = S.cabs[cab]
    if state and state.live then S.ApplyView(state.live) end
end)

timer.Create("MutinyCabinets.ViewCapture", 0.25, 0, function()
    if not active then return end
    local identity, ui = V.identity, MutinyCabinets.UI
    if not identity or RealTime() - identity.at > 3 or not ui or ui.Mode ~= "game" or ui.Cabinet ~= identity.cab
        or not valid(identity.cab, LocalPlayer(), identity.game) then V.publisher = nil return end
    local html = IsValid(ui.Game) and IsValid(ui.Game.Panel) and ui.Game.Panel.dhtml
    if not IsValid(html) or html:IsLoading() then return end
    local row = V.publisher
    if not row or row.identity ~= identity or row.html ~= html then
        nonce = nonce + 1
        row = {identity = identity, cab = identity.cab, game = identity.game, html = html, nonce = nonce}
        V.publisher = row
        bindPublisher(row)
        if V.bridged ~= html then
            V.bridged = html
            html:Call(bridge)
        end
    elseif RealTime() >= row.nextBind then bindPublisher(row) end
    local metadata = util.TableToJSON({roundId = identity.roundId, revision = identity.revision, generation = identity.generation,
        startedAt = identity.startedAt, elapsed = math.max(0, CurTime() - identity.startedAt)})
    html:Call("window.CabinetViewIdentity=" .. metadata .. ";if(window.CabinetView){if(window.CabinetViewSnapshot){try{CabinetView.snapshot(" .. row.nonce .. ",JSON.stringify(CabinetViewSnapshot()));}catch(e){}}else if(CabinetView.missing){CabinetView.missing(" .. row.nonce .. ");}}")
end)

local wanted, slots, sentCab, sentKnown = {}, {}, {}, {}
local sentCount, sentAt = 0, -math.huge
local function byScore(a, b) return a.score > b.score end

function V.WatchTick(now)
    local eye, direction, me, range = S.ViewerPosition(), EyeVector(), LocalPlayer(), C.SpectateRange
    local n = 0
    for cab, state in pairs(S.cabs) do
        local owner = IsValid(cab) and cab:GetOccupant()
        if IsValid(cab) and owner ~= me and valid(cab, owner, cab:GetGameId()) and now - (state.seenAt or -10) < 1 then
            local to = cab:GetPos() - eye
            local distance = to:Length()
            if distance <= range then
                n = n + 1
                local slot = slots[n]
                if not slot then
                    slot = {}
                    slots[n] = slot
                end
                slot.cab, slot.score = cab, (distance > 0 and direction:Dot(to) / distance or 1) * 1000 - distance
                wanted[n] = slot
            end
        end
    end
    for i = n + 1, #wanted do wanted[i] = nil end
    if n > 1 then table.sort(wanted, byScore) end
    if n > 0 or V.watching then
        local count = math.min(4, n)
        local changed = count ~= sentCount
        for index = 1, count do
            local slot = wanted[index]
            local cab = slot.cab
            local row = V.rows[cab]
            local live = row and valid(cab, row.owner, row.game)
            slot.known = live and row.sequence or 0
            if live then S.EnsureView(cab, row) end
            if sentCab[index] ~= cab or sentKnown[index] ~= slot.known then changed = true end
        end
        if changed or now - sentAt >= KEEPALIVE then
            net.Start("MutinyCabinets.ViewWatch") net.WriteUInt(count, 4)
            for index = 1, count do
                local slot = wanted[index]
                net.WriteEntity(slot.cab) net.WriteUInt(slot.known, 32)
                sentCab[index], sentKnown[index] = slot.cab, slot.known
            end
            net.SendToServer()
            for index = count + 1, 4 do sentCab[index], sentKnown[index] = nil, nil end
            sentCount, sentAt = count, now
            V.sent = (V.sent or 0) + 1
        end
    end
    V.watching = n > 0
    for cab, row in pairs(V.rows) do if not valid(cab, row.owner, row.game) then V.rows[cab] = nil end end
end

timer.Create("MutinyCabinets.ViewWatch", 0.5, 0, function()
    if active then V.WatchTick(RealTime()) end
end)

function V.Shutdown()
    if not active then return end
    active = false
    timer.Remove("MutinyCabinets.ViewCapture") timer.Remove("MutinyCabinets.ViewWatch")
    V.identity, V.publisher = nil, nil
end

