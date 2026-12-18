-- oink.industries
-- lua source: addons/mutiny/lua/autorun/levelling_loader.lua

Leveling = Leveling or {}

function Leveling.Print(...)
    local args = {...}
    local i = 1
    if args[i] == Leveling then i = i + 1 end
    if type(args[i]) == "boolean" then
        if not args[i] then return end
        if not (Leveling.Config and Leveling.Config.Debug) then return end
        i = i + 1
    end
    local str = ""
    for j = i, #args do
        str = str .. tostring(args[j]) .. " "
    end
    MsgC(Color(200, 0, 200), "[Leveling] ", color_white, str .. "\n")
end

if SERVER then

    AddCSLuaFile("mutiny_progression/leveling/config/config.lua")
    AddCSLuaFile("mutiny_progression/leveling/config/perks.lua")
    AddCSLuaFile("mutiny_progression/leveling/config/sources.lua")
    AddCSLuaFile("mutiny_progression/leveling/shared/sh_main.lua")
    AddCSLuaFile("mutiny_progression/leveling/classes/perk.lua")
    AddCSLuaFile("mutiny_progression/leveling/client/cl_theme.lua")
    AddCSLuaFile("mutiny_progression/leveling/client/cl_main.lua")
    AddCSLuaFile("mutiny_progression/leveling/client/cl_perks.lua")
    AddCSLuaFile("mutiny_progression/leveling/client/cl_hud.lua")
    AddCSLuaFile("mutiny_progression/leveling/vgui/ui_leveling_frame.lua")
    AddCSLuaFile("mutiny_progression/leveling/vgui/ui_leveling_main.lua")
    AddCSLuaFile("mutiny_progression/leveling/vgui/ui_leveling_perk.lua")
    AddCSLuaFile("mutiny_progression/leveling/vgui/ui_leveling_prestige.lua")
    AddCSLuaFile("mutiny_progression/leveling/vgui/ui_leveling_leaderboards.lua")
    AddCSLuaFile("mutiny_progression/leveling/vgui/ui_leveling_admin.lua")

    include("mutiny_progression/leveling/config/config.lua")
    include("mutiny_progression/leveling/config/perks.lua")
    include("mutiny_progression/leveling/config/sources.lua")
    include("mutiny_progression/leveling/shared/sh_main.lua")
    include("mutiny_progression/leveling/classes/perk.lua")
    include("mutiny_progression/leveling/server/sv_sql.lua")
    include("mutiny_progression/leveling/server/sv_main.lua")
    include("mutiny_progression/leveling/server/sv_perks.lua")
    include("mutiny_progression/leveling/server/sv_sources.lua")
    include("mutiny_progression/leveling/server/sv_admin.lua")
    include("mutiny_progression/leveling/server/sv_perk_refund.lua")

    Leveling.Print("Server files loaded!")
end

if CLIENT then

    include("mutiny_progression/leveling/config/config.lua")
    include("mutiny_progression/leveling/config/perks.lua")
    include("mutiny_progression/leveling/config/sources.lua")
    include("mutiny_progression/leveling/shared/sh_main.lua")
    include("mutiny_progression/leveling/classes/perk.lua")
    include("mutiny_progression/leveling/client/cl_theme.lua")
    include("mutiny_progression/leveling/client/cl_main.lua")
    include("mutiny_progression/leveling/client/cl_perks.lua")
    include("mutiny_progression/leveling/client/cl_hud.lua")
    include("mutiny_progression/leveling/vgui/ui_leveling_frame.lua")
    include("mutiny_progression/leveling/vgui/ui_leveling_main.lua")
    include("mutiny_progression/leveling/vgui/ui_leveling_perk.lua")
    include("mutiny_progression/leveling/vgui/ui_leveling_prestige.lua")
    include("mutiny_progression/leveling/vgui/ui_leveling_leaderboards.lua")
    include("mutiny_progression/leveling/vgui/ui_leveling_admin.lua")

    timer.Simple(1, function()
        if not XeninUI then
            Leveling.Print("WARNING: XeninUI is not installed! The UI will not work properly.")
        end
    end)
end
