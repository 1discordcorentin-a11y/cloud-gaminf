-- oink.industries
-- lua source: addons/mutiny/lua/autorun/!mutiny_core_load.lua
if SERVER then
    AddCSLuaFile("mutiny_security/sh_init.lua")
    AddCSLuaFile("mutiny_core/delivery/sh_init.lua")
    AddCSLuaFile("mutiny_core/sh_init.lua")
    AddCSLuaFile("mutiny_core/ui/cl_ui.lua")
    AddCSLuaFile("mutiny_core/ui/cl_menusize.lua")
    AddCSLuaFile("mutiny_core/ui/cl_dialogue.lua")
end

include("mutiny_security/sh_init.lua")
include("mutiny_core/delivery/sh_init.lua")
include("mutiny_core/sh_init.lua")
if CLIENT then include("mutiny_core/ui/cl_ui.lua") end
if CLIENT then include("mutiny_core/ui/cl_menusize.lua") end
if SERVER then AddCSLuaFile("mutiny_core/ui/cl_circles.lua") else include("mutiny_core/ui/cl_circles.lua") end
if CLIENT then include("mutiny_core/ui/cl_dialogue.lua") end
if SERVER then include("mutiny_core/ui/sv_dialogue.lua") end

