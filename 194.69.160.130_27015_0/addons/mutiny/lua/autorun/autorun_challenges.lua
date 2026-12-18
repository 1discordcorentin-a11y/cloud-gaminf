-- oink.industries
-- lua source: addons/mutiny/lua/autorun/autorun_challenges.lua
Challenges = {}

local ROOT = "mutiny_progression/challenges/"
local SERVER_FILES = { "config/challenges_config.lua", "config/challenges_list.lua", "server/sv_main.lua", "server/sv_plymeta.lua", "server/sv_sql.lua", "shared/sh_main.lua" }
local CLIENT_FILES = { "client/cl_main.lua", "config/challenges_config.lua", "shared/sh_main.lua", "vgui/ui_challenges_challenge.lua", "vgui/ui_challenges_frame.lua", "vgui/ui_challenges_main.lua", "vgui/ui_challenges_notif.lua", "vgui/ui_challenges_reroll.lua", "vgui/ui_challenges_settings.lua" }

if SERVER then
    for _, name in ipairs(CLIENT_FILES) do AddCSLuaFile(ROOT .. name) end
    for _, name in ipairs(SERVER_FILES) do include(ROOT .. name) end
else
    for _, name in ipairs(CLIENT_FILES) do include(ROOT .. name) end
end

