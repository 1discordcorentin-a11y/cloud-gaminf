-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/organs/sh_load.lua
include("mutiny_core/sh_loader.lua")("mutiny_jobs/organs/", {
    sh = { "sh_config.lua" },
    cl = { "cl_world.lua", "cl_surgery.lua", "cl_broker.lua" },
    sv = { "sv_config.lua", "sv_table.lua", "sv_surgery.lua", "sv_market.lua" },
})

hook.Add("loadCustomDarkRPItems", "MutinyOrgans.TableShop", function()
    if not DarkRP or not DarkRP.createEntity or not TEAM_KIDNAP then return end
    DarkRP.createCategory({
        name = "Kidnapper",
        categorises = "entities",
        startExpanded = true,
        color = Color(0, 146, 0),
        canSee = function(ply) return ply:Team() == TEAM_KIDNAP end,
        sortOrder = 20
    })
    DarkRP.createEntity("Operating Table", {
        ent = "mutiny_operating_table",
        model = MUTINY_ORGANS.Config.TableModel,
        price = MUTINY_ORGANS.Config.TablePrice,
        max = 1,
        cmd = "buyoperatingtable",
        category = "Kidnapper",
        allowed = { TEAM_KIDNAP },
        customCheck = function(ply) return ply:Team() == TEAM_KIDNAP end,
        CustomCheckFailMsg = "Only the Kidnapper can buy an operating table.",
    })
end)

