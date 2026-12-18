-- oink.industries
-- lua source: addons/mutiny/lua/autorun/mutiny_admin_load.lua
local load = include("mutiny_core/sh_loader.lua")

load("mutiny_admin/", {
    sv = { "sv_case_tools.lua", "sv_featuretest.lua", "sv_textscreens.lua", "sv_logs_batch.lua", "sv_actions.lua", "sv_punishments.lua", "sv_permaprops.lua" },
})

load("mutiny_admin/reports/", {
    sh = { "sh_config.lua" },
    cl = { "cl_reports.lua" },
    sv = { "sv_config.lua", "sv_store.lua", "sv_reports.lua" },
})

