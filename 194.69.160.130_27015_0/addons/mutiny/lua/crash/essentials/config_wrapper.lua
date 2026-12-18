-- oink.industries
-- lua source: addons/mutiny/lua/crash/essentials/config_wrapper.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local CONFIG = {}

function CONFIG:Init()
    Crash.Config = {HouseEdge = Crash.Config and Crash.Config.HouseEdge}
    Crash.Config.ChatCommands = {}
end

function CONFIG:SetMinMultiplier(mult)
    Crash.Config.MinMultiplier = mult
end

function CONFIG:SetMaxMultiplier(mult)
    Crash.Config.MaxMultiplier = mult
end

function CONFIG:SetCountdownTime(time)
    Crash.Config.CountdownTime = time
end

function CONFIG:SetChatPrefixColor(col)
    Crash.Config.ChatPrefixColor = col
end

function CONFIG:SetChatPrefix(str)
    Crash.Config.ChatPrefix = str
end

function CONFIG:SetMinBet(num)
    Crash.Config.MinBet = num
end

function CONFIG:SetMaxBet(num)
    Crash.Config.MaxBet = num
end

function CONFIG:SetMenuTitle(str)
    Crash.Config.MenuTitle = str
end

function CONFIG:SetNPCTitle(title)
    Crash.Config.NPCTitle = title
end

function CONFIG:SetNPCModel(model)
    Crash.Config.NPCModel = model
end

function CONFIG:SetNPCIcon(icon)
    assert(type(icon) == "IMaterial" or icon == nil, "You need to use a Material!")
    Crash.Config.NPCIcon = icon
end

function CONFIG:SetNPCOutlineColor(color)
    Crash.Config.NPCOutlineColor = color
end

function CONFIG:SetAnnouncementsDisabled(bool)
    Crash.Config.DisableAnnouncements = bool
end

function CONFIG:SetCurrency(currs)
    Crash.Config.Currency = currs
end

function CONFIG:SetLanguage(lang, tbl)
    Crash.i18n:setLanguage(lang, tbl)
end

function CONFIG:AddChatCommand(cmd)
    Crash.Config.ChatCommands[cmd] = true
end

function CONFIG:SetServerTax(tax)
    Crash.Config.ServerTax = tax
end

function Crash:CreateConfig()
    local tbl = table.Copy(CONFIG)
    tbl:Init()
    return tbl
end
