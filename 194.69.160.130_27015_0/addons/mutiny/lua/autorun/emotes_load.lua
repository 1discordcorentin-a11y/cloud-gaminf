-- oink.industries
-- lua source: addons/mutiny/lua/autorun/emotes_load.lua
if SERVER then
    AddCSLuaFile()
    for _, name in ipairs({"sh_core", "sh_catalog", "sh_base", "sh_inventory", "cl_runtime", "cl_icons", "cl_wheel"}) do AddCSLuaFile("mutiny_progression/emotes/" .. name .. ".lua") end
end
include("mutiny_progression/emotes/sh_core.lua")
include("mutiny_progression/emotes/sh_catalog.lua")
include("mutiny_progression/emotes/sh_base.lua")
include("mutiny_progression/emotes/sh_inventory.lua")
if SERVER then
    include("mutiny_progression/emotes/sv_runtime.lua")
else
    include("mutiny_progression/emotes/cl_runtime.lua")
    include("mutiny_progression/emotes/cl_icons.lua")
    include("mutiny_progression/emotes/cl_wheel.lua")
end

