-- oink.industries
-- lua source: addons/mutiny/lua/mines/essentials/config_wrapper.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local CONFIG = {}

function CONFIG:Init()
    Mines.Config = {}
    Mines.Config.ChatCommands = {}
end

function CONFIG:SetGridSize(size)
    Mines.Config.GridSize = size
end

function CONFIG:SetChatPrefixColor(col)
    Mines.Config.ChatPrefixColor = col
end

function CONFIG:SetChatPrefix(str)
    Mines.Config.ChatPrefix = str
end

function CONFIG:SetMinBet(num)
    Mines.Config.MinBet = num
end

function CONFIG:SetMaxBet(num)
    Mines.Config.MaxBet = num
end

function CONFIG:SetMenuTitle(str)
    Mines.Config.MenuTitle = str
end

function CONFIG:SetNPCTitle(title)
    Mines.Config.NPCTitle = title
end

function CONFIG:SetNPCModel(model)
    Mines.Config.NPCModel = model
end

function CONFIG:SetNPCIcon(icon)
    assert(type(icon) == "IMaterial" or icon == nil, "You need to use a Material!")
    Mines.Config.NPCIcon = icon
end

function CONFIG:SetNPCOutlineColor(color)
    Mines.Config.NPCOutlineColor = color
end

function CONFIG:SetAnnouncementsDisabled(bool)
    Mines.Config.DisableAnnouncements = bool
end

function CONFIG:SetCurrency(currs)
    Mines.Config.Currency = currs
end

function CONFIG:SetLanguage(lang, tbl)
    Mines.i18n:setLanguage(lang, tbl)
end

function CONFIG:AddChatCommand(cmd)
    Mines.Config.ChatCommands[cmd] = true
end

function CONFIG:SetServerTax(tax)
    Mines.Config.ServerTax = tax
end

function Mines:CreateConfig()
    local tbl = table.Copy(CONFIG)
    tbl:Init()
    return tbl
end

local function nCr(n, r)
    if r > n then return 0 end
    if r == 0 or r == n then return 1 end

    r = math.min(r, n - r)

    local result = 1
    for i = 0, r - 1 do
        result = result * (n - i) / (i + 1)
    end

    return result
end

function Mines:CalculateMultiplier(mineCount, tilesRevealed)
    local gridSize = Mines.Config.GridSize or 25
    local safeTiles = gridSize - mineCount

    if tilesRevealed > safeTiles then return 0 end

    local reach = nCr(safeTiles, tilesRevealed)
    local total = nCr(gridSize, tilesRevealed)

    return math.floor((198 * total + reach) / (2 * reach)) / 100
end

function Mines:FormatMultiplier(mult)
    local s = string.format("%.4f", tonumber(mult) or 0)
    if s:sub(-2) == "00" then
        return s:sub(1, -3)
    end
    return s
end
