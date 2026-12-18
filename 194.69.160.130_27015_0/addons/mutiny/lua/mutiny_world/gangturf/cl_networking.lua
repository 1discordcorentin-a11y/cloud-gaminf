-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/gangturf/cl_networking.lua
GANGTURF.GangCache = GANGTURF.GangCache or {}

local function ProcessGangInfo(gangInfo)
    local scores = {}
    for gangID, data in pairs(gangInfo) do
        gangID = tonumber(gangID) or gangID
        scores[gangID] = data.score or 0
        GANGTURF.GangCache[gangID] = {
            name = data.name or "Unknown",
            icon = data.icon
        }
    end
    return scores
end

net.Receive("GANGTURF.EventStart", function()
    local territoryID = net.ReadUInt(8)
    local territoryName = net.ReadString()
    local endTime = net.ReadFloat()
    local gangInfo = net.ReadTable()

    GANGTURF.State.status = GANGTURF_ACTIVE
    GANGTURF.State.targetTerritory = territoryID
    GANGTURF.State.endTime = endTime
    GANGTURF.State.scores = ProcessGangInfo(gangInfo)

    GANGTURF:OnEventStart(territoryID, territoryName, endTime)
end)

net.Receive("GANGTURF.SyncScores", function()
    local gangCount = net.ReadUInt(8)
    local scores = {}
    for i = 1, gangCount do
        local gangID = net.ReadUInt(16)
        local score = net.ReadUInt(16)
        local gangName = net.ReadString()
        local gangIcon = net.ReadString()
        scores[gangID] = score
        GANGTURF.GangCache[gangID] = GANGTURF.GangCache[gangID] or {}
        GANGTURF.GangCache[gangID].name = gangName
        if gangIcon and gangIcon ~= "" then
            GANGTURF.GangCache[gangID].icon = gangIcon
        end
    end
    GANGTURF.State.scores = scores
    GANGTURF:OnScoresUpdated(scores)
end)

net.Receive("GANGTURF.SyncState", function()
    local status = net.ReadUInt(4)
    local targetTerritory = net.ReadUInt(8)
    local endTime = net.ReadFloat()
    local lastEventEnd = net.ReadFloat()
    local gangInfo = net.ReadTable()
    local territoryOwners = net.ReadTable()

    GANGTURF.State.status = status
    GANGTURF.State.targetTerritory = targetTerritory > 0 and targetTerritory or nil
    GANGTURF.State.endTime = endTime
    GANGTURF.State.lastEventEnd = lastEventEnd
    GANGTURF.State.scores = ProcessGangInfo(gangInfo)
    GANGTURF.TerritoryOwners = territoryOwners

    GANGTURF:OnStateSync()
end)

net.Receive("GANGTURF.TerritoryUpdate", function()
    local territoryID = net.ReadUInt(8)
    local ownerGangID = net.ReadUInt(16)
    local ownerGangName = net.ReadString()

    GANGTURF.TerritoryOwners[territoryID] = ownerGangID > 0 and ownerGangID or nil

    if ownerGangID > 0 then
        GANGTURF.GangCache[ownerGangID] = GANGTURF.GangCache[ownerGangID] or {}
        GANGTURF.GangCache[ownerGangID].name = ownerGangName
    end

    GANGTURF:OnTerritoryUpdated(territoryID, ownerGangID, ownerGangName)
end)

net.Receive("GANGTURF.EventEnd", function()
    local territoryID = net.ReadUInt(8)
    local territoryName = net.ReadString()
    local winnerGangID = net.ReadUInt(16)
    local winnerGangName = net.ReadString()
    local finalScores = net.ReadTable()

    if winnerGangID > 0 then
        GANGTURF.GangCache[winnerGangID] = GANGTURF.GangCache[winnerGangID] or {}
        GANGTURF.GangCache[winnerGangID].name = winnerGangName
    end

    GANGTURF:OnEventEnd(territoryID, territoryName, winnerGangID, winnerGangName, finalScores)
end)

net.Receive("GANGTURF.EventCancelled", function()
    local reason = net.ReadString()
    GANGTURF:OnEventCancelled(reason)
end)

function GANGTURF:RequestStartTurfWar(territoryID)
    net.Start("GANGTURF.InitiateTurfWar")
    net.WriteUInt(territoryID, 8)
    net.SendToServer()
end

function GANGTURF:GetCachedGangName(gangID)
    if self.GangCache[gangID] and self.GangCache[gangID].name then
        return self.GangCache[gangID].name
    end
    return self:GetGangName(gangID)
end

function GANGTURF:GetCachedGangIcon(gangID)
    if self.GangCache[gangID] then
        return self.GangCache[gangID].icon
    end
    return self:GetGangIcon(gangID)
end

