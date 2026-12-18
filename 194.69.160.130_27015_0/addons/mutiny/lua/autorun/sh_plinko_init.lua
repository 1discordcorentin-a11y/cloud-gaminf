-- oink.industries
-- lua source: addons/mutiny/lua/autorun/sh_plinko_init.lua
Plinko = Plinko or {}
Plinko.Config = Plinko.Config or {}
Plinko.Config.ChatCommands = Plinko.Config.ChatCommands or {}
Plinko.Currencies = Plinko.Currencies or {}
Plinko.Database = Plinko.Database or {}
Plinko.Lang = Plinko.Lang or {}
Plinko.Multipliers = Plinko.Multipliers or {}

function Plinko:IncludeClient(path)
    if CLIENT then
        include("plinko/" .. path .. ".lua")
    end

    if SERVER then
        AddCSLuaFile("plinko/" .. path .. ".lua")
    end
end

function Plinko:IncludeServer(path)
    if SERVER then
        include("plinko/" .. path .. ".lua")
    end
end

function Plinko:IncludeShared(path)
    self:IncludeServer(path)
    self:IncludeClient(path)
end

local function Load()
    Plinko:IncludeShared("lang/main")
    Plinko:IncludeShared("essentials/config_wrapper")
    Plinko:IncludeShared("essentials/currency")
    Plinko:IncludeShared("essentials/multipliers")
    Plinko:IncludeShared("essentials/i18n")

    local currencies = file.Find("plinko/currencies/*.lua", "LUA")
    for _, v in ipairs(currencies) do
        Plinko:IncludeShared("currencies/" .. string.sub(v, 1, -5))
    end

    Plinko:IncludeShared("configuration/config")

    Plinko:IncludeServer("database/database")

    Plinko:IncludeClient("networking/client")
    Plinko:IncludeServer("networking/server")

    Plinko:IncludeServer("essentials/plinko")

    Plinko:IncludeClient("ui/menu")
    Plinko:IncludeClient("ui/game_board")
    Plinko:IncludeClient("ui/game")
    Plinko:IncludeClient("ui/history")
    Plinko:IncludeClient("ui/history_row")
    Plinko:IncludeClient("ui/leaderboard")

    MsgC(Color(147, 112, 219), "[PLINKO] Loaded Plinko Game\n")

    Plinko.FinishedLoading = true

    hook.Run("Plinko.FinishedLoading")
end

if XeninUI then
    Load()
else
    hook.Add("XeninUI.Loaded", "Plinko", Load)
end

