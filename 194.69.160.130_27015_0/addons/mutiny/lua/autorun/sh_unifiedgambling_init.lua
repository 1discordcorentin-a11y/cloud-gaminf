-- oink.industries
-- lua source: addons/mutiny/lua/autorun/sh_unifiedgambling_init.lua
UnifiedGambling = UnifiedGambling or {}
UnifiedGambling.Config = UnifiedGambling.Config or {}
UnifiedGambling.Database = UnifiedGambling.Database or {}
UnifiedGambling.PlayerCounts = UnifiedGambling.PlayerCounts or {}
UnifiedGambling.Presence = UnifiedGambling.Presence or {}

local ROOT = "mutiny_casino/unifiedgambling/"

local SHARED = {
    "configuration/config",
    "games/sh_credits",
    "games/sh_roulette",
    "games/sh_baccarat",
    "games/sh_fishingtime",
}

local SERVER_FILES = {
    "configuration/sv_credits",
    "configuration/sv_rewards",
    "server/sv_games",
    "server/sv_avatars",
    "database/database",
    "server/sv_credits_wallet",
    "server/sv_rakeback",
    "server/sv_tablegames",
    "server/sv_credits_price",
    "server/sv_credits_items",
    "server/sv_roulette",
    "server/sv_baccarat",
    "server/sv_fishingtime_store",
    "server/sv_fishingtime",
    "server/sv_plinko_halloween_math",
    "server/sv_plinko_halloween_store",
    "server/sv_plinko_halloween_effects",
    "server/sv_plinko_halloween",
    "server/sv_olympus_math",
    "server/sv_olympus",
    "server/sv_sweetrush_math",
    "server/sv_sweetrush",
    "server/sv_miamimayhem",
    "server/sv_duelatdawn_store",
    "server/sv_duelatdawn",
    "server/sv_duelatdawn_giveaway",
    "server/sv_lefisherman",
    "server/sv_levampire",
    "server/sv_leprechaun",
    "server/sv_bigbass",
    "server/sv_ganjasnail",
    "server/sv_lepharaoh",
    "networking/server",
}

local CLIENT_FILES = {
    "networking/client",
    "ui/theme",
    "ui/shared_games",
    "ui/credits_wallet",
    "ui/table_kit",
    "ui/icons",
    "ui/audio",
    "ui/notifications",
    "ui/leaderboard",
    "ui/loader",
}

local function Load()
    for _, path in ipairs(SHARED) do
        if SERVER then AddCSLuaFile(ROOT .. path .. ".lua") end
        include(ROOT .. path .. ".lua")
    end
    if SERVER then
        for _, path in ipairs(SERVER_FILES) do include(ROOT .. path .. ".lua") end
        for _, path in ipairs(CLIENT_FILES) do AddCSLuaFile(ROOT .. path .. ".lua") end
    else
        for _, path in ipairs(CLIENT_FILES) do include(ROOT .. path .. ".lua") end
    end

    UnifiedGambling.FinishedLoading = true
    hook.Run("UnifiedGambling.FinishedLoading")
end

if XeninUI then
    Load()
else
    hook.Add("XeninUI.Loaded", "UnifiedGambling", Load)
end

