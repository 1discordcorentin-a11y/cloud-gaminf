-- oink.industries
-- lua source: addons/mutiny/lua/autorun/mutiny_core_load.lua
local load = include("mutiny_core/sh_loader.lua")

load("mutiny_core/player/", {
    sh = { "sh_climb_fall.lua" },
    cl = { "cl_hitmarkers.lua", "cl_inspect.lua", "cl_search_progress.lua", "cl_organize.lua", "cl_particles.lua", "cl_dynabase.lua" },
    sv = { "sv_hitmarkers.lua" },
})

load("mutiny_core/guards/", {
    sv = { "sv_walkthrough.lua", "sv_darkrp_drop.lua", "sv_frozen_damage.lua", "sv_entity_cap.lua", "sv_remove_dolls.lua", "sv_zmlab2_collision.lua", "sv_physics_touch.lua" },
})

load("mutiny_core/", {
    cl = { "cl_optimization.lua" },
})

load("mutiny_core/perf/", {
    sh = { "sh_fastpath.lua" },
    cl = { "cl_metrics.lua", "cl_performance.lua" },
    sv = { "sv_afk_updaterate.lua", "sv_widgets.lua", "sv_propshadows.lua", "sv_sqlindexes.lua", "sv_voice.lua", "sv_metrics.lua" },
})

load("mutiny_core/profile/", {
    cl = { "cl_profile.lua" },
    sv = { "sv_rewards.lua", "sv_profile.lua" },
})

load("mutiny_core/queue/", {
    cl = { "cl_loading.lua", "cl_join_health.lua" },
    sv = { "sv_loading.lua", "sv_join_health.lua", "sv_queue.lua", "sv_loadtimer.lua", "sv_afk.lua", "sv_recovery.lua" },
})

load("mutiny_core/restartcd/", {
    cl = { "cl_state.lua" },
    sv = { "sv_restartcd.lua" },
})

load("mutiny_core/", {
    sh = { "sh_workshop.lua" },
    cl = { "cl_workshop.lua" },
    sv = { "sv_workshop.lua" },
})

