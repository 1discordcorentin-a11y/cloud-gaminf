-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/reactor/sh_load.lua
hook.Add("Initialize", "MutinyReactor.Load", function()
    if zclib == nil then
        MsgC(Color(255, 80, 80), "[MUTINY Reactor] zclib (Zero's Lua Library) not found - reactor disabled.\n")
        return
    end

    include("mutiny_core/sh_loader.lua")("mutiny_jobs/reactor/", {
        sh = { "sh_config.lua", "sh_reactor.lua" },
        cl = { "cl_gauges.lua", "cl_hud.lua", "cl_link.lua", "cl_reactor.lua", "cl_world.lua" },
        sv = { "sv_config.lua", "sv_events.lua", "sv_link.lua", "sv_meltdown.lua", "sv_radiation.lua", "sv_reactor.lua", "sv_sim.lua" },
    })
end)

