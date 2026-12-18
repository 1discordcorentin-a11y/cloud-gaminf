-- oink.industries
-- lua source: addons/mutiny/lua/autorun/nukedefusal_init.lua
NUKEDEFUSAL = NUKEDEFUSAL or {}

if SERVER then
    include("mutiny_events/nukedefusal/sh_config.lua")
    include("mutiny_events/nukedefusal/sh_init.lua")
    include("mutiny_events/nukedefusal/sv_nukedefusal.lua")
    include("mutiny_events/nukedefusal/sv_networking.lua")

    AddCSLuaFile("mutiny_events/nukedefusal/sh_config.lua")
    AddCSLuaFile("mutiny_events/nukedefusal/sh_init.lua")
    AddCSLuaFile("mutiny_events/nukedefusal/cl_init.lua")
    AddCSLuaFile("mutiny_events/nukedefusal/cl_ui.lua")
    AddCSLuaFile("mutiny_events/nukedefusal/cl_atmos.lua")
    AddCSLuaFile("mutiny_events/nukedefusal/cl_intro.lua")
    AddCSLuaFile("mutiny_events/nukedefusal/cl_zones.lua")
    AddCSLuaFile("mutiny_events/nukedefusal/cl_effects.lua")
    AddCSLuaFile("mutiny_events/nukedefusal/cl_networking.lua")
else
    include("mutiny_events/nukedefusal/sh_config.lua")
    include("mutiny_events/nukedefusal/sh_init.lua")
    include("mutiny_events/nukedefusal/cl_init.lua")
    include("mutiny_events/nukedefusal/cl_zones.lua")
    include("mutiny_events/nukedefusal/cl_effects.lua")
    include("mutiny_events/nukedefusal/cl_ui.lua")
    if file.Exists("mutiny_events/nukedefusal/cl_atmos.lua", "LUA") then
        include("mutiny_events/nukedefusal/cl_atmos.lua")
    end
    include("mutiny_events/nukedefusal/cl_intro.lua")
    include("mutiny_events/nukedefusal/cl_networking.lua")
end

