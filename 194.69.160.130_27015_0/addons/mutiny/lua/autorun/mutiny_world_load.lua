-- oink.industries
-- lua source: addons/mutiny/lua/autorun/mutiny_world_load.lua
local load = include("mutiny_core/sh_loader.lua")

load("mutiny_world/gangs/", {
    cl = { "cl_gangchat.lua" },
    sv = { "sv_territory_dedup.lua", "sv_gangchat.lua" },
})

load("mutiny_world/map/", {
    sh = { "sh_config.lua", "sh_areas.lua", "sh_pois.lua" },
    cl = { "cl_icons.lua", "cl_areas.lua", "cl_capture.lua", "cl_blips.lua", "cl_waypoint.lua", "cl_minimap.lua", "cl_bigmap.lua" },
    sv = { "sv_content.lua", "sv_blips.lua", "sv_routing.lua", "sv_describe.lua" },
})

load("mutiny_world/mayorvoting/", {
    sh = { "sh_config.lua" },
    cl = { "cl_voting.lua" },
    sv = { "sv_data.lua", "sv_voting.lua" },
})

load("mutiny_world/sitbox/", {
    sh = { "sh_load.lua" },
})

load("mutiny_world/streetlights/", {
    sh = { "sh_config.lua" },
    cl = { "cl_streetlights.lua" },
    sv = { "sv_streetlights.lua" },
})

load("mutiny_world/", {
    sh = { "sh_environment.lua" },
    cl = { "cl_environment.lua", "cl_sky.lua" },
    sv = { "sv_doors.lua", "sv_environment.lua" },
})

