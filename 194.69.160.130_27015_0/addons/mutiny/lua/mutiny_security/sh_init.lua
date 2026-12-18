-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_security/sh_init.lua
include("mutiny_core/sh_loader.lua")("mutiny_security/", {
    sh = { "sh_build.lua" },
    sv = { "sv_limits.lua", "sv_event.lua", "sv_net.lua", "sv_world.lua", "sv_integrity.lua", "sv_console.lua" },
    cl = { "cl_build.lua" },
})

