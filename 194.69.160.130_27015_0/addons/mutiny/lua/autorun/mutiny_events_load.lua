-- oink.industries
-- lua source: addons/mutiny/lua/autorun/mutiny_events_load.lua
local load = include("mutiny_core/sh_loader.lua")

load("mutiny_events/backrooms/", {
    sh = { "sh_config.lua" },
    cl = { "cl_fx.lua", "cl_audio.lua", "cl_hud.lua" },
    sv = { "sv_config.lua", "sv_grid.lua", "sv_nav.lua", "sv_lights.lua", "sv_zone.lua", "sv_director.lua", "sv_npcs.lua", "sv_reward.lua", "sv_admin.lua" },
})

load("mutiny_events/comp/", {
    sh = { "sh_config.lua" },
    cl = { "cl_core.lua", "cl_hud.lua", "cl_menu.lua", "cl_buymenu.lua", "cl_roundend.lua", "cl_mapvote.lua" },
    sv = { "sv_config.lua", "sv_core.lua", "sv_game.lua", "sv_competitive.lua", "sv_admin.lua", "sv_networking.lua" },
})

load("mutiny_events/eventhud/", {
    cl = { "cl_money.lua", "cl_luck.lua", "cl_icons.lua", "cl_chips.lua" },
})

load("mutiny_events/", {
    cl = { "cl_random.lua", "cl_admin.lua" },
    sv = { "sv_admin.lua", "sv_campaigns.lua", "sv_random.lua" },
})

load("mutiny_events/gamemaker/", {
    sh = { "sh_load.lua" },
})

load("mutiny_events/giveaway/", {
    sh = { "sh_load.lua" },
})

load("mutiny_events/goal/", {
    sh = { "sh_load.lua" },
})

load("mutiny_events/partypopper/", {
    sh = { "sh_load.lua" },
})

load("mutiny_events/pumpkin/", {
    sh = { "sh_config.lua" },
    cl = { "cl_pumpkin.lua", "cl_moon.lua", "cl_world.lua", "cl_harvest.lua", "cl_super.lua" },
    sv = { "sv_pumpkin.lua", "sv_super.lua" },
})

load("mutiny_events/vault/", {
    cl = { "cl_vault.lua" },
    sv = { "sv_vault.lua" },
})

