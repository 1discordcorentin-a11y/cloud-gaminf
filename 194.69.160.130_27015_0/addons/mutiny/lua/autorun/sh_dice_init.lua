-- oink.industries
-- lua source: addons/mutiny/lua/autorun/sh_dice_init.lua
Dice = Dice or {}
Dice.Config = Dice.Config or {}
Dice.Config.ChatCommands = Dice.Config.ChatCommands or {}
Dice.Currencies = Dice.Currencies or {}
Dice.Database = Dice.Database or {}
Dice.Lang = Dice.Lang or {}

function Dice:IncludeClient(path)
    if (CLIENT) then
        include("dice/" .. path .. ".lua")
    end

    if (SERVER) then
        AddCSLuaFile("dice/" .. path .. ".lua")
    end
end

function Dice:IncludeServer(path)
    if (SERVER) then
        include("dice/" .. path .. ".lua")
    end
end

function Dice:IncludeShared(path)
    self:IncludeServer(path)
    self:IncludeClient(path)
end

local function Load()
    Dice:IncludeShared("lang/main")
    Dice:IncludeShared("essentials/config_wrapper")
    Dice:IncludeShared("essentials/currency")
    Dice:IncludeShared("essentials/i18n")

    local currencies = file.Find("dice/currencies/*.lua", "LUA")
    for i, v in pairs(currencies) do
        Dice:IncludeShared("currencies/" .. v:sub(1, v:len() - 4))
    end

    Dice:IncludeShared("configuration/config")

    Dice:IncludeServer("database/database")

    Dice:IncludeClient("networking/client")
    Dice:IncludeServer("networking/server")

    Dice:IncludeServer("essentials/dice")

    Dice:IncludeClient("ui/menu")
    Dice:IncludeClient("ui/game")
    Dice:IncludeClient("ui/game_result")
    Dice:IncludeClient("ui/history")
    Dice:IncludeClient("ui/history_row")
    Dice:IncludeClient("ui/leaderboard")

    MsgC(Color(255, 152, 0), "[DICE] Loaded Dice Game\n")

    Dice.FinishedLoading = true

    hook.Run("Dice.FinishedLoading")
end

if (XeninUI) then
    Load()
else
    hook.Add("XeninUI.Loaded", "Dice", Load)
end

