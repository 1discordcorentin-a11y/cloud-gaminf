-- oink.industries
-- lua source: addons/mutiny/lua/plinko/essentials/config_wrapper.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local CONFIG = {}

function CONFIG:Init()
    Plinko.Config = {}
    Plinko.Config.ChatCommands = {}
end

function CONFIG:SetChatPrefixColor(col)
    Plinko.Config.ChatPrefixColor = col
end

function CONFIG:SetChatPrefix(str)
    Plinko.Config.ChatPrefix = str
end

function CONFIG:SetMinBet(num)
    Plinko.Config.MinBet = num
end

function CONFIG:SetMaxBet(num)
    Plinko.Config.MaxBet = num
end

function CONFIG:SetMenuTitle(str)
    Plinko.Config.MenuTitle = str
end

function CONFIG:SetNPCTitle(title)
    Plinko.Config.NPCTitle = title
end

function CONFIG:SetNPCModel(model)
    Plinko.Config.NPCModel = model
end

function CONFIG:SetNPCIcon(icon)
    assert(type(icon) == "IMaterial" or icon == nil, "You need to use a Material!")
    Plinko.Config.NPCIcon = icon
end

function CONFIG:SetNPCOutlineColor(color)
    Plinko.Config.NPCOutlineColor = color
end

function CONFIG:SetAnnouncementsDisabled(bool)
    Plinko.Config.DisableAnnouncements = bool
end

function CONFIG:SetCurrency(currs)
    Plinko.Config.Currency = currs
end

function CONFIG:SetLanguage(lang, tbl)
    Plinko.i18n:setLanguage(lang, tbl)
end

function CONFIG:AddChatCommand(cmd)
    Plinko.Config.ChatCommands[cmd] = true
end

function CONFIG:SetServerTax(tax)
    Plinko.Config.ServerTax = tax
end

function Plinko:CreateConfig()
    local tbl = table.Copy(CONFIG)
    tbl:Init()
    return tbl
end
