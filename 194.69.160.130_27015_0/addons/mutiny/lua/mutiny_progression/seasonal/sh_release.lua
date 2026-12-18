-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/seasonal/sh_release.lua
MutinySeasonal = MutinySeasonal or {}
local R = MutinySeasonal

function R.HasModel(path)
    return file.Exists(path, "GAME")
end

function R.ReadID(tbl, id)
    if tbl[id] ~= nil and tbl[tostring(id)] ~= nil then return nil, false end
    return tbl[id] or tbl[tostring(id)], true
end

function R.Key(tbl, id)
    if tbl[id] ~= nil then return id end
    if tbl[tostring(id)] ~= nil then return tostring(id) end
    local key = next(tbl)
    return type(key) == "string" and tostring(id) or id
end

function R.Failer(C, label)
    return function(message)
        C.Installed = false
        C.Failures = C.Failures or {}
        if not C.Failures[message] then
            C.Failures[message] = true
            ErrorNoHalt("[" .. label .. "] " .. message .. "\n")
        end
        return false
    end
end

function R.Matcher(ignore)
    local function Matches(old, expected, allowExtra, top)
        if type(old) ~= type(expected) then return false end
        if type(expected) ~= "table" then return old == expected end
        for key, value in pairs(expected) do
            if not (top and ignore[key]) and not Matches(old[key], value, false) then return false end
        end
        if not allowExtra then
            for key in pairs(old) do
                if expected[key] == nil then return false end
            end
        end
        return true
    end
    return Matches
end

function R.InstallPetGameplay(definitions, metrics, fail, matches, waitForBase)
    if not PetGrowth or not PetGrowth.SpeciesData or not PetGrowth.Metrics or not PetGrowth.BuffTypes then return false end
    for species, definition in pairs(definitions) do
        local old = PetGrowth.SpeciesData[species]
        if old and not matches(old, definition, false) then return fail("conflicting pet gameplay " .. species) end
        for _, buff in ipairs(definition.buffs) do
            if not PetGrowth.BuffTypes[buff] then return fail("missing pet buff " .. buff) end
        end
    end
    for key, metric in pairs(metrics) do
        local old = PetGrowth.Metrics[key]
        if old and not matches(old, metric, false) then return fail("conflicting pet metric " .. key) end
        if metric.base and not PetGrowth.Metrics[metric.base] then
            if waitForBase then return false end
            return fail("missing pet base metric " .. metric.base)
        end
    end
    for species, definition in pairs(definitions) do
        if not PetGrowth.SpeciesData[species] then PetGrowth.SpeciesData[species] = table.Copy(definition) end
    end
    for key, metric in pairs(metrics) do
        if not PetGrowth.Metrics[key] then PetGrowth.Metrics[key] = table.Copy(metric) end
    end
    return true
end

function R.Arm(C, id, events)
    local function Queue()
        timer.Create(id, .25, 120, function()
            if C.Install() then timer.Remove(id) end
        end)
    end
    for _, name in ipairs(events) do hook.Add(name, id, Queue) end
    if not C.Install() then Queue() end
end

