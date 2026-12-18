-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/sitbox/sh_load.lua
include("mutiny_core/sh_loader.lua")("mutiny_world/sitbox/", {
    cl = { "cl_hud.lua" },
    sv = { "sv_config.lua", "sv_store.lua", "sv_spawn.lua", "sv_build.lua", "sv_contain.lua", "sv_commands.lua" },
})

if SERVER then
    print("[MUTINY SitBox] Loaded " .. MutinySitBox.LoadAll() .. " custom layout(s).")
end

