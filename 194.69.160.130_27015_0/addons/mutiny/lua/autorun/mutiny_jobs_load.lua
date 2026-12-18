-- oink.industries
-- lua source: addons/mutiny/lua/autorun/mutiny_jobs_load.lua
local load = include("mutiny_core/sh_loader.lua")

load("mutiny_jobs/bail/", {
    sh = { "sh_config.lua", "sh_bail.lua" },
    cl = { "cl_bail.lua" },
    sv = { "sv_bail.lua" },
})

load("mutiny_jobs/cocaine/", {
    sh = { "sh_config.lua", "sh_darkrp.lua" },
    cl = { "cl_buyer_menu.lua" },
    sv = { "sv_config.lua", "sv_lines.lua", "sv_buyer.lua" },
})

load("mutiny_jobs/gameplay/", {
    sh = { "sh_doorcharge.lua", "sh_cinema.lua", "sh_scrap_currency.lua" },
    cl = { "cl_cigarettes.lua", "cl_kidnapping.lua", "cl_restore_position.lua" },
    sv = { "sv_cinema.lua", "sv_cigarettes.lua", "sv_jobs.lua", "sv_chess.lua", "sv_ammo.lua", "sv_kidnapping.lua", "sv_restore_position.lua", "sv_drugs.lua", "sv_dupe_lights.lua", "sv_propcount.lua" },
})

load("mutiny_jobs/hotel/", {
    cl = { "cl_hotel.lua" },
    sv = { "sv_hotel.lua" },
})

load("mutiny_jobs/mining/", {
    sh = { "sh_load.lua" },
})

load("mutiny_jobs/organs/", {
    sh = { "sh_load.lua" },
})

load("mutiny_jobs/pharma/", {
    sh = { "sh_pharma.lua" },
    cl = { "cl_pharma.lua" },
    sv = { "sv_pharma.lua" },
})

load("mutiny_jobs/police/", {
    cl = { "cl_gov_glow.lua", "cl_officerdown.lua" },
    sv = { "sv_gov_glow.lua", "sv_officerdown.lua", "sv_unarrest_zones.lua" },
})

load("mutiny_jobs/raids/", {
    sh = { "sh_raids.lua" },
    cl = { "cl_history.lua" },
    sv = { "sv_major.lua", "sv_storage.lua", "sv_raids.lua" },
})

load("mutiny_jobs/reactor/", {
    sh = { "sh_load.lua" },
})

