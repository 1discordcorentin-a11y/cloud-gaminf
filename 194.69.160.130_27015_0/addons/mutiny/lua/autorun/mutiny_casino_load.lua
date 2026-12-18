-- oink.industries
-- lua source: addons/mutiny/lua/autorun/mutiny_casino_load.lua
local load = include("mutiny_core/sh_loader.lua")

load("mutiny_casino/cabinets/", {
    sh = { "sh_config.lua" },
    cl = { "cl_spectate.lua", "cl_replays.lua", "cl_view_bridge.lua", "cl_viewstate.lua", "cl_screen.lua", "cl_cabinets.lua" },
    sv = { "sv_cabinets.lua", "sv_replays.lua", "sv_viewstate.lua", "sv_fishing_replay.lua" },
})

load("mutiny_casino/extras/", {
    cl = { "cl_casinoinfo.lua", "cl_playercasino.lua", "cl_plinko_recorder.lua" },
    sv = { "sv_roll.lua", "sv_mvp_wheel.lua", "sv_stats_report.lua", "sv_gambling_sync.lua", "sv_redsushi.lua" },
})

load("mutiny_casino/gatorhunters2/", {
    cl = { "cl_init.lua" },
    sv = { "sv_init.lua" },
})

load("mutiny_casino/slots/", {
    sv = { "sv_kernel.lua", "sv_cluster.lua", "sv_rounds.lua", "sv_pools.lua" },
})

load("mutiny_casino/lebandit/", {
    sv = { "sv_util.lua", "sv_math.lua", "sv_rounds.lua", "sv_credits.lua" },
})

load("mutiny_casino/blackjack/", {
    cl = { "cl_open.lua" },
    sv = { "sh_rules.lua", "sv_tables.lua" },
})

load("mutiny_casino/", {
    sv = { "sv_playercasino.lua" },
})

load("mutiny_casino/poker/", {
    sh = { "sh_poker.lua" },
    cl = { "cl_poker.lua" },
    sv = { "sv_poker.lua" },
})

load("mutiny_casino/webgate/", {
    cl = { "cl_gate.lua" },
    sv = { "sv_core.lua" },
})

