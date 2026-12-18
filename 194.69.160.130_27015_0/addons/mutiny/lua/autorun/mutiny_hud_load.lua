-- oink.industries
-- lua source: addons/mutiny/lua/autorun/mutiny_hud_load.lua
local load = include("mutiny_core/sh_loader.lua")

load("mutiny_hud/f4/", {
    cl = { "cl_weaponslots.lua", "cl_leaderboards.lua" },
})

load("mutiny_hud/radio/", {
    sh = { "sh_config.lua" },
    cl = { "cl_radio.lua" },
    sv = { "sv_radio.lua" },
})

load("mutiny_hud/tracers/", {
    sh = { "sh_particles.lua" },
    cl = { "cl_effect.lua", "cl_tracers.lua" },
    sv = { "sv_tracers.lua" },
})

