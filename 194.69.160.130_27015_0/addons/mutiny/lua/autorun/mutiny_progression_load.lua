-- oink.industries
-- lua source: addons/mutiny/lua/autorun/mutiny_progression_load.lua
local load = include("mutiny_core/sh_loader.lua")

load("mutiny_progression/cosmetics/", {
    cl = { "cl_roll.lua", "cl_stattrak.lua", "cl_money_prefix.lua", "cl_talking_portrait.lua", "cl_npc_icons.lua", "cl_npc_overhead.lua" },
    sv = { "sv_money_prefix.lua" },
})

load("mutiny_progression/mvpplus/", {
    sh = { "sh_load.lua" },
})

load("mutiny_progression/pets/", {
    sh = { "sh_dpets.lua", "sh_growth.lua", "sh_perks.lua", "sh_christmas_perks.lua" },
    cl = { "cl_dpets.lua", "cl_perks.lua" },
    sv = { "sv_dpets.lua", "sv_growth.lua", "sv_growth_tracker.lua", "sv_growth_items.lua", "sv_perks.lua", "sv_christmas_perks.lua" },
})

load("mutiny_progression/seasonal/", {
    sh = { "sh_release.lua", "sh_christmas_accessories.lua", "sh_christmas_pets.lua", "sh_halloween_accessories.lua", "sh_halloween_release.lua" },
    cl = { "cl_christmas_accessories_fx.lua", "cl_christmas_pet_fx.lua", "cl_christmas_pets.lua", "cl_halloween_day_effects.lua", "cl_halloween_giveaway_pets.lua", "cl_halloween_pet_finish.lua", "cl_halloween_pet_fx.lua" },
    sv = { "sv_release.lua" },
})

