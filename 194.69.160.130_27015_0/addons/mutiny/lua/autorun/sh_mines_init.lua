-- oink.industries
-- lua source: addons/mutiny/lua/autorun/sh_mines_init.lua
Mines = Mines or {}
Mines.Games = Mines.Games or {}
Mines.Config = Mines.Config or {}
Mines.Config.ChatCommands = Mines.Config.ChatCommands or {}
Mines.Currencies = Mines.Currencies or {}
Mines.Database = Mines.Database or {}
Mines.Lang = Mines.Lang or {}
Mines.ActiveGames = Mines.ActiveGames or {}

function Mines:IncludeClient(path)
    if (CLIENT) then
        include("mines/" .. path .. ".lua")
    end

    if (SERVER) then
        AddCSLuaFile("mines/" .. path .. ".lua")
    end
end

function Mines:IncludeServer(path)
    if (SERVER) then
        include("mines/" .. path .. ".lua")
    end
end

function Mines:IncludeShared(path)
    self:IncludeServer(path)
    self:IncludeClient(path)
end

local function Load()
    Mines:IncludeShared("lang/main")
    Mines:IncludeShared("essentials/config_wrapper")
    Mines:IncludeShared("essentials/currency")
    Mines:IncludeShared("essentials/i18n")

    local currencies = file.Find("mines/currencies/*.lua", "LUA")
    for i, v in pairs(currencies) do
        Mines:IncludeShared("currencies/" .. v:sub(1, v:len() - 4))
    end

    Mines:IncludeShared("configuration/config")

    Mines:IncludeServer("database/database")

    Mines:IncludeClient("networking/client")
    Mines:IncludeServer("networking/server")

    Mines:IncludeServer("essentials/mines")

    Mines:IncludeClient("ui/menu")
    Mines:IncludeClient("ui/game")
    Mines:IncludeClient("ui/game_grid")
    Mines:IncludeClient("ui/history")
    Mines:IncludeClient("ui/history_row")
    Mines:IncludeClient("ui/leaderboard")

    MsgC(Color(218, 165, 32), "[MINES] Loaded Mines Game\n")

    Mines.FinishedLoading = true

    hook.Run("Mines.FinishedLoading")
end

if (XeninUI) then
    Load()
else
    hook.Add("XeninUI.Loaded", "Mines", Load)
end

