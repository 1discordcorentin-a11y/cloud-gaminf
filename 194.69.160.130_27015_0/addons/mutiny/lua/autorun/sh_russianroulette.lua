-- oink.industries
-- lua source: addons/mutiny/lua/autorun/sh_russianroulette.lua
RussianRoulette = RussianRoulette or {}
RussianRoulette.Games = RussianRoulette.Games or {}
RussianRoulette.Config = RussianRoulette.Config or {}
RussianRoulette.Config.ChatCommands = RussianRoulette.Config.ChatCommands or {}
RussianRoulette.Currencies = RussianRoulette.Currencies or {}
RussianRoulette.Database = RussianRoulette.Database or {}
RussianRoulette.Lang = RussianRoulette.Lang or {}

function RussianRoulette:IncludeClient(path)
    if (CLIENT) then
        include("russianroulette/" .. path .. ".lua")
    end

    if (SERVER) then
        AddCSLuaFile("russianroulette/" .. path .. ".lua")
    end
end

function RussianRoulette:IncludeServer(path)
    if (SERVER) then
        include("russianroulette/" .. path .. ".lua")
    end
end

function RussianRoulette:IncludeShared(path)
    self:IncludeServer(path)
    self:IncludeClient(path)
end

local function Load()
    RussianRoulette:IncludeShared("lang/main")
    RussianRoulette:IncludeShared("essentials/config_wrapper")
    RussianRoulette:IncludeShared("essentials/currency")
    RussianRoulette:IncludeShared("essentials/i18n")

    local currencies = file.Find("russianroulette/currencies/*.lua", "LUA")
    for i, v in pairs(currencies) do
        RussianRoulette:IncludeShared("currencies/" .. v:sub(1, v:len() - 4))
    end

    RussianRoulette:IncludeShared("configuration/config")

    RussianRoulette:IncludeServer("database/database")

    RussianRoulette:IncludeClient("networking/client")
    RussianRoulette:IncludeServer("networking/server")

    RussianRoulette:IncludeServer("essentials/russianroulette")

    RussianRoulette:IncludeClient("ui/menu")
    RussianRoulette:IncludeClient("ui/games")
    RussianRoulette:IncludeClient("ui/games_row")
    RussianRoulette:IncludeClient("ui/games_create")
    RussianRoulette:IncludeClient("ui/game")

    RussianRoulette:IncludeClient("ui/history")
    RussianRoulette:IncludeClient("ui/history_row")

    MsgC(Color(220, 20, 60), "[RR] Loaded Russian Roulette\n")

    RussianRoulette.FinishedLoading = true

    hook.Run("RussianRoulette.FinishedLoading")
end

if (XeninUI) then
    Load()
else
    hook.Add("XeninUI.Loaded", "RussianRoulette", Load)
end
