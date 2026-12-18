-- oink.industries
-- lua source: addons/mutiny/lua/autorun/sh_chicken_init.lua
Chicken = Chicken or {}
Chicken.Config = Chicken.Config or {}
Chicken.Config.ChatCommands = Chicken.Config.ChatCommands or {}
Chicken.Currencies = Chicken.Currencies or {}
Chicken.Database = Chicken.Database or {}
Chicken.Lang = Chicken.Lang or {}

function Chicken:IncludeClient(path)
    if (CLIENT) then
        include("chicken/" .. path .. ".lua")
    end

    if (SERVER) then
        AddCSLuaFile("chicken/" .. path .. ".lua")
    end
end

function Chicken:IncludeServer(path)
    if (SERVER) then
        include("chicken/" .. path .. ".lua")
    end
end

function Chicken:IncludeShared(path)
    self:IncludeServer(path)
    self:IncludeClient(path)
end

local function Load()
    Chicken:IncludeShared("lang/main")
    Chicken:IncludeShared("essentials/i18n")
    Chicken:IncludeShared("essentials/config_wrapper")
    Chicken:IncludeShared("essentials/currency")

    local currencies = file.Find("chicken/currencies/*.lua", "LUA")
    for i, v in pairs(currencies) do
        Chicken:IncludeShared("currencies/" .. v:sub(1, v:len() - 4))
    end

    Chicken:IncludeShared("configuration/config")

    Chicken:IncludeServer("database/database")

    Chicken:IncludeClient("networking/client")
    Chicken:IncludeServer("networking/server")

    Chicken:IncludeServer("essentials/chicken")

    Chicken:IncludeClient("ui/game")
    Chicken:IncludeClient("ui/menu")
    Chicken:IncludeClient("ui/history_row")
    Chicken:IncludeClient("ui/history")
    Chicken:IncludeClient("ui/leaderboard")

    MsgC(Color(255, 200, 0), "[CHICKEN] Loaded Chicken Game\n")

    Chicken.FinishedLoading = true

    hook.Run("Chicken.FinishedLoading")
end

if (XeninUI) then
    Load()
else
    hook.Add("XeninUI.Loaded", "Chicken", Load)
end

