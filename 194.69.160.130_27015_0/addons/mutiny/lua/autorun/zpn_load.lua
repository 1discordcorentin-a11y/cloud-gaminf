-- oink.industries
-- lua source: addons/mutiny/lua/autorun/zpn_load.lua
local function PreLoadFile(path)
    if CLIENT then
        include(path)
    else
        AddCSLuaFile(path)
        include(path)
    end
end

local function LoadFiles(path)
    local files, _ = file.Find(path .. "/*", "LUA")

    for _, v in pairs(files) do
        if string.sub(v, 1, 3) == "sh_" then
            if CLIENT then
                include(path .. "/" .. v)
            else
                AddCSLuaFile(path .. "/" .. v)
                include(path .. "/" .. v)
            end
        end
    end

    for _, v in pairs(files) do
        if string.sub(v, 1, 3) == "cl_" then
            if CLIENT then
                include(path .. "/" .. v)
            else
                AddCSLuaFile(path .. "/" .. v)
            end
        elseif string.sub(v, 1, 3) == "sv_" then
            include(path .. "/" .. v)
        end
    end
end

local function Initialize()
    PreLoadFile("mutiny_events/zevent/sh_zpn_config_main.lua")

    LoadFiles("zpn_languages")

    PreLoadFile("mutiny_events/zevent/sh_zpn_config_theme.lua")
    PreLoadFile("mutiny_events/zevent/sh_zpn_config_mask.lua")
    PreLoadFile("mutiny_events/zevent/sh_zpn_config_shop.lua")
    PreLoadFile("mutiny_events/zevent/sh_zpn_config_loot.lua")

    if SERVER then
        include("mutiny_events/zevent/sv_zpn_hooks.lua")
    end

    LoadFiles("mutiny_events/zevent/util")
    LoadFiles("mutiny_events/zevent/player")

    LoadFiles("mutiny_events/zevent/boss")
    LoadFiles("mutiny_events/zevent/candy")
    LoadFiles("mutiny_events/zevent/data")
    LoadFiles("mutiny_events/zevent/destructibles")
    LoadFiles("mutiny_events/zevent/ghost")
    LoadFiles("mutiny_events/zevent/minion")
    LoadFiles("mutiny_events/zevent/scoreboard")
    LoadFiles("mutiny_events/zevent/shop")
    LoadFiles("mutiny_events/zevent/swep")
    LoadFiles("mutiny_events/zevent/slapper")
    LoadFiles("mutiny_events/zevent/mask")
    LoadFiles("mutiny_events/zevent/loot")
    LoadFiles("mutiny_events/zevent/beartrap")
    LoadFiles("mutiny_events/zevent/activity")
    LoadFiles("mutiny_events/zevent/witching")
    LoadFiles("mutiny_events/zevent/leaderboard")
    LoadFiles("mutiny_events/zevent/stash")
    LoadFiles("mutiny_events/zevent/costume")
    LoadFiles("mutiny_events/zevent/harvest")
    LoadFiles("mutiny_events/zevent/revenge")

    if SERVER then
        MsgC(Color(84, 150, 197), "Zeros PumpkinNight - Loaded\n")
    else
        MsgC(Color(193, 193, 98), "Zeros PumpkinNight - Loaded\n")
    end
end

PreLoadFile("mutiny_events/zevent/util/cl_settings.lua")

timer.Simple(0, function()
    if zclib == nil then
        MsgC(Color(255, 0, 0), "[Zeros PumpkinNight] > Zeros Lua Libary not found!\n")
        return
    end

    Initialize()
end)

