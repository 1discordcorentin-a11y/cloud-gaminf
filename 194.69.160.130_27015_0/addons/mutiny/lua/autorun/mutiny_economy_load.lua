-- oink.industries
-- lua source: addons/mutiny/lua/autorun/mutiny_economy_load.lua
local load = include("mutiny_core/sh_loader.lua")

load("mutiny_economy/bank/", {
    sh = { "sh_area.lua" },
    cl = { "cl_banker.lua", "cl_vat.lua" },
    sv = { "sv_banker.lua", "sv_vat.lua" },
})

load("mutiny_economy/printers/", {
    sh = { "sh_config.lua" },
    sv = { "sv_npc.lua" },
})

load("mutiny_economy/boosts/", {
    cl = { "cl_paid.lua" },
    sv = { "sv_event_boosts.lua", "sv_paid.lua" },
})

load("mutiny_economy/", {
    cl = { "cl_options.lua" },
    sv = { "sv_db.lua", "sv_options.lua", "sv_dashboard.lua", "sv_bonusbuys.lua", "sv_carryover.lua" },
})

load("mutiny_economy/trader/", {
    sh = { "sh_config.lua", "sh_protocol.lua" },
    cl = { "cl_trader.lua" },
    sv = { "sv_config.lua", "sv_journal.lua", "sv_backend.lua", "sv_core.lua" },
})

load("mutiny_economy/market/", {
    sh = { "sh_config.lua" },
    cl = { "cl_sellmarket.lua" },
    sv = { "sv_config.lua", "sv_caseconvert.lua", "sv_sellmarket.lua", "sv_statcompare.lua" },
})

load("mutiny_economy/money/", {
    cl = { "cl_fishboost.lua" },
    sv = { "sv_economy.lua", "sv_fishboost.lua", "sv_wallet.lua" },
})

