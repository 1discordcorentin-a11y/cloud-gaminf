-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/goal/sh_load.lua
local ROOT = "mutiny_events/goal/"
local SH = { "sh_goal.lua" }
local CL = { "cl_hud.lua", "cl_menu.lua" }
local SV = { "sv_goal.lua" }

for _, name in ipairs(SH) do
    if SERVER then AddCSLuaFile(ROOT .. name) end
    include(ROOT .. name)
end

for _, name in ipairs(CL) do
    if SERVER then AddCSLuaFile(ROOT .. name) else include(ROOT .. name) end
end

if SERVER then
    for _, name in ipairs(SV) do include(ROOT .. name) end
    print("[Community Goal] loaded")
end

