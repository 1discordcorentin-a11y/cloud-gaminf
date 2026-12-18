-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_core/sh_init.lua
local load = include("mutiny_core/sh_loader.lua")

load("mutiny_core/", {
    sh = { "sh_chat.lua" },
    sv = { "sv_map.lua" },
    cl = { "cl_render.lua", "cl_icons.lua" },
})

load("mutiny_hud/", {
    sv = { "sv_killfeed.lua" },
    cl = { "cl_core.lua", "cl_transform.lua", "cl_style.lua", "cl_storage.lua", "cl_banners.lua", "cl_registry.lua", "cl_killfeed.lua", "cl_pickups.lua", "cl_topnotify.lua" },
})

local xenin = {
    "mutiny_hud/cl_tooltip.lua",
    "mutiny_hud/cl_editor.lua",
    "mutiny_hud/cl_commands.lua",
    "mutiny_core/windows/cl_storage.lua",
    "mutiny_core/windows/cl_chrome.lua",
    "mutiny_core/windows/cl_surface.lua",
    "mutiny_core/windows/cl_pip.lua",
    "mutiny_core/windows/cl_zoom.lua",
    "mutiny_core/windows/cl_patch.lua",
    "mutiny_core/windows/cl_commands.lua",
}

if SERVER then
    for _, path in ipairs(xenin) do AddCSLuaFile(path) end
    return
end

MutinyHUD.Load()

local function loadXenin()
    for _, path in ipairs(xenin) do include(path) end
end

if XeninUI then
    loadXenin()
else
    hook.Add("XeninUI.Loaded", "MutinyUI.Load", loadXenin)
end

