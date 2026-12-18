-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/cabinets/cl_replays.lua
local C, S = MutinyCabinets.Config, MutinyCabinets.Spectate
local pending = {}
local function newer(value, previous)
    local distance = (value - previous) % 4294967296
    return distance > 0 and distance < 2147483648
end

local function current(cab, generation, owner, revision)
    local state = S.cabs and S.cabs[cab]
    local view = MutinyCabinets.ViewState
    local mirrored = view and view.rows and view.rows[cab]
    local latest = state and state.latest
    local references = {}
    if mirrored and IsValid(mirrored.owner) and mirrored.owner:SteamID64() == owner then references[#references + 1] = mirrored end
    if latest and latest.owner == owner and latest.generation then references[#references + 1] = latest end
    if state and state.viewOwner == owner and state.viewGeneration then references[#references + 1] = {generation = state.viewGeneration} end
    for _, reference in ipairs(references) do
        if reference.generation ~= generation and not newer(generation, reference.generation) then return false end
        if reference.generation == generation and reference.revision and reference.revision ~= revision and not newer(revision, reference.revision) then return false end
    end
    local oldGeneration = state and (state.viewGeneration or latest and latest.generation)
    local oldOwner = state and (state.viewOwner or latest and latest.owner)
    if state and oldGeneration and (oldGeneration ~= generation or oldOwner ~= owner) then
        S.Stop(cab)
        state.latest, state.pending, state.hasFrame, state.win, state.revision = nil, nil, nil, nil, nil
    end
    if state then state.viewGeneration, state.viewOwner = generation, owner end
    return true
end

net.Receive("MutinyCabinets.Replay", function()
    local cab, gameId, id = net.ReadEntity(), net.ReadString(), net.ReadUInt(32)
    local index, count, length = net.ReadUInt(8), net.ReadUInt(8), net.ReadUInt(16)
    if not IsValid(cab) or cab:GetClass() ~= "mutiny_cabinet" or not C.Games[gameId]
        or count < 1 or count > 11 or index < 1 or index > count or length > 48000 then return end
    local data = net.ReadData(length)
    if not data or #data ~= length then return end
    local row = pending[cab]
    if not row or row.id ~= id then
        row = {id = id, gameId = gameId, count = count, parts = {}, received = 0, bytes = 0, at = RealTime()}
        pending[cab] = row
    end
    if row.gameId ~= gameId or row.count ~= count or row.parts[index] then return end
    row.parts[index], row.received, row.bytes = data, row.received + 1, row.bytes + #data
    if row.bytes > 524288 then pending[cab] = nil return end
    if row.received ~= count then return end
    pending[cab] = nil
    local json = util.Decompress(table.concat(row.parts), 4194304)
    local payload = json and util.JSONToTable(json)
    if not istable(payload) then return end
    local generation, owner = tonumber(payload.cabinetGeneration), payload.cabinetOwner
    if generation ~= nil then
        local occupant = cab:GetOccupant()
        if generation < 1 or generation > 4294967295 or generation ~= math.floor(generation)
            or not IsValid(occupant) or owner ~= occupant:SteamID64() or tonumber(payload.cabinetRevision) ~= id
            or not isstring(payload.cabinetRoundId) or #payload.cabinetRoundId > 128 then return end
        if not current(cab, generation, owner, id) then return end
    end
    local kind = gameId == "lesahur" and tostring(payload.mode or "") or ""
    if gameId == "lesahur" and kind ~= "" and kind ~= "bonushunt" and kind ~= "rainbow" and kind ~= "luck" and kind ~= "gold" then kind = "" end
    S.Accept(cab, {gameId = gameId, kind = kind, payload = util.Base64Encode(json, true),
        win = tonumber(payload.win or payload.totalWin or payload.winnings) or 0, at = RealTime(), revision = id,
        generation = generation, owner = owner, roundId = payload.cabinetRoundId,
        startedAt = tonumber(payload.cabinetRoundStartedAt),
        age = math.max(0, CurTime() - (tonumber(payload.cabinetIssuedAt) or CurTime()))})
end)
timer.Create("MutinyCabinets.ReplayExpiry", 5, 0, function()
    for cab, row in pairs(pending) do
        if not IsValid(cab) or RealTime() - row.at > 10 then pending[cab] = nil end
    end
end)

