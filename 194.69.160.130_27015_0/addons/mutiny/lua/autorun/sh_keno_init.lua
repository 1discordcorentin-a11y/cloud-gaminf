-- oink.industries
-- lua source: addons/mutiny/lua/autorun/sh_keno_init.lua
Keno = Keno or {}
Keno.Config = Keno.Config or {}
Keno.Config.ChatCommands = Keno.Config.ChatCommands or {}
Keno.Currencies = Keno.Currencies or {}
Keno.Database = Keno.Database or {}
Keno.Lang = Keno.Lang or {}

function Keno:IncludeClient(path)
    if (CLIENT) then
        include("keno/" .. path .. ".lua")
    end

    if (SERVER) then
        AddCSLuaFile("keno/" .. path .. ".lua")
    end
end

function Keno:IncludeServer(path)
    if (SERVER) then
        include("keno/" .. path .. ".lua")
    end
end

function Keno:IncludeShared(path)
    self:IncludeServer(path)
    self:IncludeClient(path)
end

local function Load()
    Keno:IncludeShared("lang/main")
    Keno:IncludeShared("essentials/config_wrapper")
    Keno:IncludeShared("essentials/currency")
    Keno:IncludeShared("essentials/i18n")

    local currencies = file.Find("keno/currencies/*.lua", "LUA")
    for i, v in pairs(currencies) do
        Keno:IncludeShared("currencies/" .. v:sub(1, v:len() - 4))
    end

    Keno:IncludeShared("configuration/config")

    Keno:IncludeServer("database/database")

    Keno:IncludeClient("networking/client")
    Keno:IncludeServer("networking/server")

    Keno:IncludeServer("essentials/keno")

    Keno:IncludeClient("ui/menu")
    Keno:IncludeClient("ui/game_grid")
    Keno:IncludeClient("ui/game")
    Keno:IncludeClient("ui/history")
    Keno:IncludeClient("ui/history_row")
    Keno:IncludeClient("ui/leaderboard")

    MsgC(Color(158, 53, 210), "[KENO] Loaded Keno Game\n")

    Keno.FinishedLoading = true

    hook.Run("Keno.FinishedLoading")
end

if (XeninUI) then
    Load()
else
    hook.Add("XeninUI.Loaded", "Keno", Load)
end

