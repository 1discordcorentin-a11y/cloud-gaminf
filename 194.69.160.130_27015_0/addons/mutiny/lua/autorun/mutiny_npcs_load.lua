-- oink.industries
-- lua source: addons/mutiny/lua/autorun/mutiny_npcs_load.lua
local load = include("mutiny_core/sh_loader.lua")

load("mutiny_npcs/henri/", {
    cl = { "cl_dialogue.lua" },
    sv = { "sv_lines.lua", "sv_dialogue.lua" },
})

load("mutiny_npcs/nadal/", {
    sh = { "sh_config.lua" },
    cl = { "cl_device_event.lua", "cl_dialogue.lua" },
    sv = { "sv_store.lua", "sv_lines.lua", "sv_dialogue.lua", "sv_device_event.lua" },
})

load("mutiny_npcs/onboarding/", {
    cl = { "cl_intro.lua" },
    sv = { "sv_newplayer.lua" },
})

load("mutiny_npcs/tutorial/", {
    sh = { "sh_config.lua" },
    cl = { "cl_tutorial.lua" },
    sv = { "sv_config.lua", "sv_boost.lua", "sv_tutorial.lua" },
})

