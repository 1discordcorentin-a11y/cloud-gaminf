-- oink.industries
-- lua source: addons/mutiny/lua/autorun/mayorcoup_loader.lua
if SERVER then
    AddCSLuaFile()
    AddCSLuaFile("mutiny_events/mayorcoup/sh_config.lua")
    AddCSLuaFile("mutiny_events/mayorcoup/sh_init.lua")
    AddCSLuaFile("mutiny_events/mayorcoup/cl_coup.lua")

    include("mutiny_events/mayorcoup/sh_config.lua")
    include("mutiny_events/mayorcoup/sh_init.lua")
    include("mutiny_events/mayorcoup/sv_coup.lua")
end

if CLIENT then
    include("mutiny_events/mayorcoup/sh_config.lua")
    include("mutiny_events/mayorcoup/sh_init.lua")
    include("mutiny_events/mayorcoup/cl_coup.lua")
end

