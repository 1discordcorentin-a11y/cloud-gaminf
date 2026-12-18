-- oink.industries
-- lua source: addons/mutiny/lua/autorun/sh_crash_init.lua
Crash = Crash or {}
Crash.Games = Crash.Games or {}
Crash.Config = Crash.Config or {}
Crash.Config.ChatCommands = Crash.Config.ChatCommands or {}
Crash.Currencies = Crash.Currencies or {}
Crash.Database = Crash.Database or {}
Crash.Lang = Crash.Lang or {}
Crash.ActiveGame = Crash.ActiveGame or nil
Crash.GameHistory = Crash.GameHistory or {}

function Crash:IncludeClient(path)
    if (CLIENT) then
        include("crash/" .. path .. ".lua")
    end

    if (SERVER) then
        AddCSLuaFile("crash/" .. path .. ".lua")
    end
end

function Crash:IncludeServer(path)
    if (SERVER) then
        include("crash/" .. path .. ".lua")
    end
end

function Crash:IncludeShared(path)
    self:IncludeServer(path)
    self:IncludeClient(path)
end

local function Load()
    Crash:IncludeShared("lang/main")
    Crash:IncludeShared("essentials/config_wrapper")
    Crash:IncludeShared("essentials/currency")
    Crash:IncludeShared("essentials/i18n")

    local currencies = file.Find("crash/currencies/*.lua", "LUA")
    for i, v in pairs(currencies) do
        Crash:IncludeShared("currencies/" .. v:sub(1, v:len() - 4))
    end

    Crash:IncludeShared("configuration/config")

    Crash:IncludeServer("database/database")

    Crash:IncludeClient("networking/client")
    Crash:IncludeServer("networking/server")

    Crash:IncludeServer("essentials/crash")

    Crash:IncludeClient("ui/menu")
    Crash:IncludeClient("ui/game")
    Crash:IncludeClient("ui/game_graph")
    Crash:IncludeClient("ui/bet_row")
    Crash:IncludeClient("ui/history")
    Crash:IncludeClient("ui/history_row")
    Crash:IncludeClient("ui/leaderboard")

    MsgC(Color(255, 165, 0), "[CRASH] Loaded Crash Game\n")

    Crash.FinishedLoading = true

    hook.Run("Crash.FinishedLoading")
end

if (XeninUI) then
    Load()
else
    hook.Add("XeninUI.Loaded", "Crash", Load)
end

