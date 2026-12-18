-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/mining/sh_load.lua
local ROOT = "mutiny_jobs/mining/"

local function Files(dir)
    return file.Find(ROOT .. dir .. "*.lua", "LUA")
end

for _, dir in ipairs({ "shared/config/", "shared/" }) do
    for _, name in ipairs(Files(dir)) do
        if SERVER then AddCSLuaFile(ROOT .. dir .. name) end
        include(ROOT .. dir .. name)
    end
end

if SERVER then
    for _, dir in ipairs({ "server/config/", "server/", "server/sql/" }) do
        for _, name in ipairs(Files(dir)) do include(ROOT .. dir .. name) end
    end
end

for _, dir in ipairs({ "client/", "client/vgui/" }) do
    for _, name in ipairs(Files(dir)) do
        if SERVER then AddCSLuaFile(ROOT .. dir .. name) else include(ROOT .. dir .. name) end
    end
end

