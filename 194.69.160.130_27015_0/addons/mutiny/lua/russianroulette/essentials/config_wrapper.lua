-- oink.industries
-- lua source: addons/mutiny/lua/russianroulette/essentials/config_wrapper.lua
local CONFIG = {}

function CONFIG:Init()
    RussianRoulette.Config = {}
    RussianRoulette.Config.ChatCommands = {}
end

function CONFIG:SetChatPrefixColor(col)
    RussianRoulette.Config.ChatPrefixColor = col
end

function CONFIG:SetChatPrefix(str)
    RussianRoulette.Config.ChatPrefix = str
end

function CONFIG:SetSpeed(num)
    RussianRoulette.Config.StartSpeed = num
end

function CONFIG:SetMinBet(num)
    RussianRoulette.Config.MinBet = num
end

function CONFIG:SetMaxBet(num)
    RussianRoulette.Config.MaxBet = num
end

function CONFIG:SetMaxGames(num)
    RussianRoulette.Config.MaxGames = num
end

function CONFIG:SetMaxLives(num)
    RussianRoulette.Config.MaxLives = num
end

function CONFIG:SetMenuTitle(str)
    RussianRoulette.Config.MenuTitle = str
end

function CONFIG:SetNPCTitle(title)
    RussianRoulette.Config.NPCTitle = title
end

function CONFIG:SetNPCModel(model)
    RussianRoulette.Config.NPCModel = model
end

function CONFIG:SetNPCIcon(icon)
    assert(type(icon) == "IMaterial" or icon == nil, "You need to use a Material!")

    RussianRoulette.Config.NPCIcon = icon
end

function CONFIG:SetNPCOutlineColor(color)
    RussianRoulette.Config.NPCOutlineColor = color
end

function CONFIG:SetCreationAnnouncementDisabled(bool)
    RussianRoulette.Config.DisableCreationAnnouncement = bool
end

function CONFIG:SetWinAnnouncementDisabled(bool)
    RussianRoulette.Config.DisableWinAnnouncement = bool
end

function CONFIG:SetCurrency(currs)
    RussianRoulette.Config.Currency = currs
end

function CONFIG:SetLanguage(lang, tbl)
    RussianRoulette.i18n:setLanguage(lang, tbl)
end

function CONFIG:AddChatCommand(cmd)
    RussianRoulette.Config.ChatCommands[cmd] = true
end

function CONFIG:SetServerTax(tax)
    RussianRoulette.Config.ServerTax = tax
end

function RussianRoulette:CreateConfig()
    local tbl = table.Copy(CONFIG)
    tbl:Init()

    return tbl
end
