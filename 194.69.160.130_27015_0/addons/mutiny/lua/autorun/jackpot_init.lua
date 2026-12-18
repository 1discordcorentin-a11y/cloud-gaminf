-- oink.industries
-- lua source: addons/mutiny/lua/autorun/jackpot_init.lua
if SERVER then
    include("mutiny_casino/jackpot/sh_config.lua")
    AddCSLuaFile("mutiny_casino/jackpot/sh_config.lua")

    include("mutiny_casino/jackpot/server/sv_jackpot.lua")

    AddCSLuaFile("mutiny_casino/jackpot/client/cl_jackpot.lua")
else
    include("mutiny_casino/jackpot/sh_config.lua")

    include("mutiny_casino/jackpot/client/cl_jackpot.lua")
end

