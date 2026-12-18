-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/gamemaker/sh_load.lua
MGM = MGM or {}

if SERVER then
    AddCSLuaFile("mutiny_events/gamemaker/sh_config.lua")
    AddCSLuaFile("mutiny_events/gamemaker/cl_hud.lua")
    AddCSLuaFile("mutiny_events/gamemaker/cl_panel.lua")
    AddCSLuaFile("mutiny_events/gamemaker/vgui/ui_mgm_frame.lua")
    AddCSLuaFile("mutiny_events/gamemaker/vgui/ui_mgm_event.lua")
    AddCSLuaFile("mutiny_events/gamemaker/vgui/ui_mgm_players.lua")
    AddCSLuaFile("mutiny_events/gamemaker/vgui/ui_mgm_rules.lua")
    AddCSLuaFile("mutiny_events/gamemaker/vgui/ui_mgm_roster.lua")

    include("mutiny_events/gamemaker/sh_config.lua")
    include("mutiny_events/gamemaker/sv_spawns.lua")
    include("mutiny_events/gamemaker/sv_core.lua")

    print("[MUTINY Gamemaker] Loaded.")
end

if CLIENT then
    include("mutiny_events/gamemaker/sh_config.lua")
    include("mutiny_events/gamemaker/cl_hud.lua")

    hook.Add("XeninUI.Loaded", "MGM.LoadUI", function()
        include("mutiny_events/gamemaker/cl_panel.lua")
        include("mutiny_events/gamemaker/vgui/ui_mgm_frame.lua")
        include("mutiny_events/gamemaker/vgui/ui_mgm_event.lua")
        include("mutiny_events/gamemaker/vgui/ui_mgm_players.lua")
        include("mutiny_events/gamemaker/vgui/ui_mgm_rules.lua")
        include("mutiny_events/gamemaker/vgui/ui_mgm_roster.lua")
    end)
end

