-- oink.industries
-- lua source: addons/mutiny/lua/dice/essentials/config_wrapper.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local ROLL_OUTCOMES = 10001

local CONFIG = {}

function CONFIG:Init()
    Dice.Config = {}
    Dice.Config.ChatCommands = {}
end

function CONFIG:SetChatPrefixColor(col)
    Dice.Config.ChatPrefixColor = col
end

function CONFIG:SetChatPrefix(str)
    Dice.Config.ChatPrefix = str
end

function CONFIG:SetMinBet(num)
    Dice.Config.MinBet = num
end

function CONFIG:SetMaxBet(num)
    Dice.Config.MaxBet = num
end

function CONFIG:SetMenuTitle(str)
    Dice.Config.MenuTitle = str
end

function CONFIG:SetNPCTitle(title)
    Dice.Config.NPCTitle = title
end

function CONFIG:SetNPCModel(model)
    Dice.Config.NPCModel = model
end

function CONFIG:SetNPCIcon(icon)
    assert(type(icon) == "IMaterial" or icon == nil, "You need to use a Material!")
    Dice.Config.NPCIcon = icon
end

function CONFIG:SetNPCOutlineColor(color)
    Dice.Config.NPCOutlineColor = color
end

function CONFIG:SetAnnouncementsDisabled(bool)
    Dice.Config.DisableAnnouncements = bool
end

function CONFIG:SetCurrency(currs)
    Dice.Config.Currency = currs
end

function CONFIG:SetLanguage(lang, tbl)
    Dice.i18n:setLanguage(lang, tbl)
end

function CONFIG:AddChatCommand(cmd)
    Dice.Config.ChatCommands[cmd] = true
end

function CONFIG:SetServerTax(tax)
    Dice.Config.ServerTax = tax
end

function Dice:CreateConfig()
    local tbl = table.Copy(CONFIG)
    tbl:Init()
    return tbl
end

function Dice:GetWinOutcomes(winChance)
    return math.floor(winChance * 100 + 0.5)
end

function Dice:CalculateMultiplier(winChance)
    local outcomes = self:GetWinOutcomes(winChance)
    if outcomes <= 0 then return 0 end
    return math.floor(99000000 / outcomes + 0.5) / 10000
end

function Dice:GetWinProbability(winChance)
    local outcomes = self:GetWinOutcomes(winChance)
    if outcomes <= 0 then return 0 end
    return outcomes / ROLL_OUTCOMES
end

function Dice:GetWinChance(target, mode)
    if mode == "over" then
        return math.floor((100 - target) * 100 + 0.5) / 100
    else
        return math.floor(target * 100 + 0.5) / 100
    end
end

