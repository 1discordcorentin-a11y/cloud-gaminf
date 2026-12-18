-- oink.industries
-- lua source: addons/mutiny/lua/chicken/essentials/config_wrapper.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local CONFIG = {}

function CONFIG:Init()
    Chicken.Config = {}
    Chicken.Config.ChatCommands = {}
    Chicken.Config.Difficulties = {}
end

function CONFIG:SetHouseEdge(edge)
    Chicken.Config.HouseEdge = edge
end

function CONFIG:SetChatPrefixColor(col)
    Chicken.Config.ChatPrefixColor = col
end

function CONFIG:SetChatPrefix(str)
    Chicken.Config.ChatPrefix = str
end

function CONFIG:SetMinBet(num)
    Chicken.Config.MinBet = num
end

function CONFIG:SetMaxBet(num)
    Chicken.Config.MaxBet = num
end

function CONFIG:SetMaxMultiplier(num)
    Chicken.Config.MaxMultiplier = num
end

function CONFIG:SetLanes(num)
    Chicken.Config.Lanes = num
end

function CONFIG:AddDifficulty(id, name, survive, color)
    Chicken.Config.Difficulties[id] = {
        id = id,
        name = name,
        survive = survive,
        color = color
    }
end

function CONFIG:SetMenuTitle(str)
    Chicken.Config.MenuTitle = str
end

function CONFIG:SetNPCTitle(title)
    Chicken.Config.NPCTitle = title
end

function CONFIG:SetNPCModel(model)
    Chicken.Config.NPCModel = model
end

function CONFIG:SetNPCIcon(icon)
    assert(type(icon) == "IMaterial" or icon == nil, "You need to use a Material!")
    Chicken.Config.NPCIcon = icon
end

function CONFIG:SetNPCOutlineColor(color)
    Chicken.Config.NPCOutlineColor = color
end

function CONFIG:SetAnnouncementsDisabled(bool)
    Chicken.Config.DisableAnnouncements = bool
end

function CONFIG:SetCurrency(currs)
    Chicken.Config.Currency = currs
end

function CONFIG:SetLanguage(lang, tbl)
    Chicken.i18n:setLanguage(lang, tbl)
end

function CONFIG:AddChatCommand(cmd)
    Chicken.Config.ChatCommands[cmd] = true
end

function CONFIG:SetServerTax(tax)
    Chicken.Config.ServerTax = tax
end

function Chicken:CreateConfig()
    local tbl = table.Copy(CONFIG)
    tbl:Init()
    return tbl
end

function Chicken:GetDifficulty(id)
    return Chicken.Config.Difficulties[id]
end

function Chicken:GetDifficultyOrder()
    return { "easy", "medium", "hard", "daredevil" }
end

function Chicken:CalculateMultiplier(diff, lane)
    if not diff then return 0 end
    if lane <= 0 then return 1.00 end

    local houseEdge = Chicken.Config.HouseEdge or 0.03
    local survive = diff.survive
    if survive <= 0 then return 0 end

    local mult = (1 - houseEdge) / math.pow(survive, lane)
    local maxMult = Chicken.Config.MaxMultiplier or 1000000
    if mult > maxMult then mult = maxMult end

    return math.floor(mult * 100) / 100
end

function Chicken:BuildMultiplierTable(diff)
    local lanes = Chicken.Config.Lanes or 25
    local tbl = {}
    for i = 1, lanes do
        tbl[i] = self:CalculateMultiplier(diff, i)
    end
    return tbl
end

