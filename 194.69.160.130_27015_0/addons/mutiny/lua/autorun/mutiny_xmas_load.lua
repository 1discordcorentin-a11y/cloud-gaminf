-- oink.industries
-- lua source: addons/mutiny/lua/autorun/mutiny_xmas_load.lua
MutinyXmas = MutinyXmas or {}

local ROOT = "mutiny_xmas/"

local FIRST = {
    sh = { "sh_config.lua", "sh_core.lua" },
    sv = { "sv_store.lua", "sv_ledger.lua", "sv_grant.lua", "sv_events.lua" },
    cl = { "cl_hud.lua" },
}

local LAST = {
    sv = { "sv_admin.lua" },
    cl = { "cl_menu.lua" },
}

local function Ordered(prefix)
    local found = file.Find(ROOT .. prefix .. "_*.lua", "LUA") or {}
    local have, out, seen = {}, {}, {}

    for _, name in ipairs(found) do have[name] = true end

    for _, name in ipairs(FIRST[prefix] or {}) do
        if have[name] then
            out[#out + 1] = name
            seen[name] = true
        end
    end

    local late = {}
    for _, name in ipairs(LAST[prefix] or {}) do late[name] = true end

    table.sort(found)
    for _, name in ipairs(found) do
        if not seen[name] and not late[name] then
            out[#out + 1] = name
            seen[name] = true
        end
    end

    for _, name in ipairs(LAST[prefix] or {}) do
        if have[name] and not seen[name] then out[#out + 1] = name end
    end

    return out
end

for _, name in ipairs(Ordered("sh")) do
    if SERVER then AddCSLuaFile(ROOT .. name) end
    include(ROOT .. name)
end

if SERVER then
    for _, name in ipairs(Ordered("cl")) do
        AddCSLuaFile(ROOT .. name)
    end

    for _, name in ipairs(Ordered("sv")) do
        include(ROOT .. name)
    end
else
    for _, name in ipairs(Ordered("cl")) do
        include(ROOT .. name)
    end
end

