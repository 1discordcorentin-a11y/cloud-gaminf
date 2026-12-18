-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/gangturf/sh_init.lua
GANGTURF = GANGTURF or {}

GANGTURF_INACTIVE = 0
GANGTURF_JOINING = 1
GANGTURF_ACTIVE = 2
GANGTURF_ENDING = 3

GANGTURF.State = GANGTURF.State or {
    status = GANGTURF_INACTIVE,
    lastEventEnd = 0,
    targetTerritory = nil,
    initiatingGang = nil,
    activatorName = nil,
    scores = {},
    startTime = 0,
    endTime = 0
}

GANGTURF.TerritoryOwners = GANGTURF.TerritoryOwners or {}

function GANGTURF:GetStatusName(status)
    local names = {
        [GANGTURF_INACTIVE] = "Inactive",
        [GANGTURF_JOINING] = "Joining",
        [GANGTURF_ACTIVE] = "Active",
        [GANGTURF_ENDING] = "Ending"
    }
    return names[status] or "Unknown"
end

function GANGTURF:IsActive()
    return self.State.status == GANGTURF_ACTIVE
end

function GANGTURF:IsInactive()
    return self.State.status == GANGTURF_INACTIVE
end

function GANGTURF:GetTimeRemaining()
    if self.State.status == GANGTURF_ACTIVE then
        return math.max(0, self.State.endTime - CurTime())
    end
    return 0
end

function GANGTURF:GetCooldownRemaining()
    if self.State.status ~= GANGTURF_INACTIVE then
        return 0
    end
    return math.max(0, (self.State.lastEventEnd + self.Config.Cooldown) - CurTime())
end

function GANGTURF:CanStartTurfWar()
    return self:GetCooldownRemaining() <= 0 and self.State.status == GANGTURF_INACTIVE
end

function GANGTURF:GetTerritoryOwner(territoryID)
    return self.TerritoryOwners[territoryID]
end

function GANGTURF:FormatTime(seconds)
    local mins = math.floor(seconds / 60)
    local secs = math.floor(seconds % 60)
    return string.format("%d:%02d", mins, secs)
end

function GANGTURF:GetGangName(gangID)
    if not gangID or gangID <= 0 then return "Unknown" end
    local gangTable = BRICKS_SERVER_GANGS and BRICKS_SERVER_GANGS[gangID]
    if gangTable then
        return gangTable.Name or "Unknown"
    end
    return "Unknown"
end

function GANGTURF:GetGangIcon(gangID)
    if not gangID or gangID <= 0 then return nil end
    local gangTable = BRICKS_SERVER_GANGS and BRICKS_SERVER_GANGS[gangID]
    if gangTable then
        return gangTable.Icon
    end
    return nil
end

function GANGTURF:GetSortedScores()
    local sorted = {}
    for gangID, score in pairs(self.State.scores) do
        table.insert(sorted, {gangID = gangID, score = score, name = self:GetGangName(gangID)})
    end
    table.sort(sorted, function(a, b) return a.score > b.score end)
    return sorted
end

GANGTURF.ZoneMapping = {
    [1] = 9,
    [2] = 8,
    [3] = 1,
    [4] = 7,
    [5] = 6,
    [6] = 4,
    [7] = 5
}

GANGTURF.ReverseZoneMapping = {
    [9] = 1,
    [8] = 2,
    [1] = 3,
    [7] = 4,
    [6] = 5,
    [4] = 6,
    [5] = 7
}

function GANGTURF:GetBricksTerritory(gangturfID)
    return self.ZoneMapping[gangturfID]
end

function GANGTURF:GetGangturfFromBricks(bricksID)
    return self.ReverseZoneMapping[bricksID]
end

if CLIENT then
    GANGTURF.TerritoryPots = GANGTURF.TerritoryPots or {}

    net.Receive("GANGTURF.SyncPots", function()
        GANGTURF.TerritoryPots = net.ReadTable()
        hook.Run("GANGTURF.PotsUpdated")
    end)

    function GANGTURF:GetTerritoryPot(territoryID)
        return self.TerritoryPots[territoryID] or 0
    end

    function GANGTURF:GetAllPots()
        return self.TerritoryPots
    end
end

