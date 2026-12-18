-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/gamemaker/sh_config.lua
MGM = MGM or {}
MGM.Config = MGM.Config or {}

local C = MGM.Config

C.MaxTitle = 48
C.RosterCap = 100
C.JoinCooldown = 20
C.ConfirmWindow = 10
C.ActionInterval = 0.25
C.AnnounceInterval = 120
C.StaleEnd = 600
C.RestoreRetry = 5
C.RestoreMaxTries = 24
C.ChipId = "mgm_event"
C.MaxSpawnsPerSet = 24
C.MaxLoadoutPerTeam = 8
C.MaxHealth = 999000
C.MaxArmor = 999000
C.MaxAmmo = 9999

MGM.Actions = MGM.Actions or {}
for k, v in pairs({
    CREATE = 1,
    END = 2,
    SETJOINS = 3,
    ANNOUNCE = 4,
    BALANCE = 5,
    ADDPLAYER = 6,
    REMOVEPLAYER = 7,
    SWITCHTEAM = 8,
    OP = 9,
    SPAWNADD = 10,
    SPAWNDELETE = 11,
    SPAWNGOTO = 12,
    REQUESTSTATE = 13,
    SETTING = 14,
    LOADOUTADD = 15,
    LOADOUTDELETE = 16,
}) do
    MGM.Actions[k] = v
end

MGM.OpEnum = { "bring", "tptome", "goto", "freeze", "unfreeze", "heal", "strip", "slay", "give", "sethp", "setarmor", "giveammo", "respawn", "scale", "setmodel" }
MGM.OpIndex = {}
for i, v in ipairs(MGM.OpEnum) do MGM.OpIndex[v] = i end

MGM.OpTakesArg = { give = true, sethp = true, setarmor = true, giveammo = true, scale = true, setmodel = true }

MGM.ScopeEnum = { "player", "red", "blue", "solo", "all" }
MGM.ScopeIndex = {}
for i, v in ipairs(MGM.ScopeEnum) do MGM.ScopeIndex[v] = i end

MGM.SpawnSetEnum = { "red", "blue", "ffa", "redrespawn", "bluerespawn", "ffarespawn" }
MGM.SpawnSetIndex = {}
for i, v in ipairs(MGM.SpawnSetEnum) do MGM.SpawnSetIndex[v] = i end

MGM.RespawnSets = { red = "redrespawn", blue = "bluerespawn", ffa = "ffarespawn" }

function MGM.EmptySpawns()
    local out = {}
    for _, set in ipairs(MGM.SpawnSetEnum) do out[set] = {} end
    return out
end

MGM.TeamEnum = { "red", "blue", "solo" }
MGM.TeamEnumIndex = { red = 1, blue = 2, solo = 3 }

C.TeamColors = {
    red = Color(239, 68, 68),
    blue = Color(59, 130, 246),
    solo = Color(158, 53, 210),
}

C.TeamLabels = {
    red = "Red Team",
    blue = "Blue Team",
    solo = "Event",
}

C.SpawnSetLabels = {
    red = "Red team spawns",
    blue = "Blue team spawns",
    ffa = "Event spawns",
}

C.SettingDefs = {
    { key = "friendlyfire", type = "bool", label = "Friendly fire", desc = "Teammates can damage each other", default = false, teamsOnly = true },
    { key = "falldamage", type = "bool", label = "Fall damage", desc = "Participants get hurt by falling", default = true },
    { key = "building", type = "bool", label = "Props and tools", desc = "Participants can spawn props and use the toolgun", default = false },
    { key = "spawnhp", type = "number", label = "Spawn health", desc = "Health participants spawn with", default = 125, min = 1, max = 65535 },
    { key = "spawnarmor", type = "number", label = "Spawn armor", desc = "Armor participants spawn with", default = 0, min = 0, max = 65535 },
    { key = "spawnammo", type = "number", label = "Spawn ammo", desc = "Reserve ammo for each spawn kit weapon, 0 gives four magazines", default = 0, min = 0, max = 9999 },
}

C.SettingIndex = {}
for i, def in ipairs(C.SettingDefs) do
    C.SettingIndex[def.key] = i
end

function MGM.SettingDef(key)
    local i = C.SettingIndex[key]
    return i and C.SettingDefs[i]
end

function MGM.DefaultSettings()
    local out = {}
    for _, def in ipairs(C.SettingDefs) do
        out[def.key] = def.default
    end
    return out
end

function MGM.ClampSetting(def, value)
    if def.type == "bool" then
        return value == true
    end
    local n = tonumber(value)
    if not n then return def.default end
    return math.Clamp(math.floor(n), def.min, def.max)
end

function MGM.SettingVisible(def, mode)
    if def.teamsOnly and mode ~= "teams" then return false end
    return true
end

function MGM.SpawnSetsForMode(mode)
    if mode == "teams" then return { "red", "blue" } end
    return { "ffa" }
end

function MGM.SpawnTabSets(mode)
    if mode == "teams" then return { "red", "blue", "redrespawn", "bluerespawn" } end
    return { "ffa", "ffarespawn" }
end

function MGM.MissingSpawnSets(mode, spawns)
    local missing = {}
    for _, set in ipairs(MGM.SpawnSetsForMode(mode)) do
        local points = istable(spawns) and spawns[set] or nil
        if not istable(points) or #points == 0 then
            table.insert(missing, set)
        end
    end
    return missing
end

function MGM.MissingSpawnText(missing)
    local labels = {}
    for _, set in ipairs(missing) do
        table.insert(labels, C.SpawnSetLabels[set] or set)
    end
    return table.concat(labels, " and ")
end

function MGM.TeamID(key)
    if key == "red" then return TEAM_EVENT_RED end
    if key == "blue" then return TEAM_EVENT_BLUE end
    if key == "solo" then return TEAM_EVENT end
end

function MGM.TeamKey(t)
    if not t then return end
    if TEAM_EVENT_RED and t == TEAM_EVENT_RED then return "red" end
    if TEAM_EVENT_BLUE and t == TEAM_EVENT_BLUE then return "blue" end
    if TEAM_EVENT and t == TEAM_EVENT then return "solo" end
end

function MGM.IsEventTeam(t)
    return MGM.TeamKey(t) ~= nil
end

function MGM.IsParticipant(ply)
    return IsValid(ply) and ply:IsPlayer() and MGM.IsEventTeam(ply:Team())
end

function MGM.GetTargetTeams(word)
    if word == "red" then
        if TEAM_EVENT_RED then return { [TEAM_EVENT_RED] = true } end
        return
    end
    if word == "blue" then
        if TEAM_EVENT_BLUE then return { [TEAM_EVENT_BLUE] = true } end
        return
    end
    if word == "event" then
        local t = {}
        if TEAM_EVENT then t[TEAM_EVENT] = true end
        if TEAM_EVENT_RED then t[TEAM_EVENT_RED] = true end
        if TEAM_EVENT_BLUE then t[TEAM_EVENT_BLUE] = true end
        if next(t) then return t end
    end
end

function MGM.IsGamemaker(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return false end
    if ply:IsSuperAdmin() then return true end
    if ply:GetUserGroup() == "gamemaker" then return true end
    local gas = GAS and GAS.SecondaryUsergroups
    if gas and gas.CachedUsergroups then
        local groups = gas.CachedUsergroups[ply:AccountID()]
        if groups and groups["gamemaker"] then return true end
    end
    return false
end

