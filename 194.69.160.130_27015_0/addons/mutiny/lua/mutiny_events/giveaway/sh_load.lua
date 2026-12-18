-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/giveaway/sh_load.lua
MutinyGiveaway = MutinyGiveaway or {}

local ROOT = "mutiny_events/giveaway/"
local SH = { "sh_config.lua" }
local CL = { "cl_giveaway.lua" }
local SV = { "sv_giveaway.lua" }

for _, name in ipairs(SH) do
    if SERVER then AddCSLuaFile(ROOT .. name) end
    include(ROOT .. name)
end

for _, name in ipairs(CL) do
    if SERVER then AddCSLuaFile(ROOT .. name) else include(ROOT .. name) end
end

if SERVER then
    for _, name in ipairs(SV) do include(ROOT .. name) end
    print("[MUTINY Giveaway] Loaded.")
end

