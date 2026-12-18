-- oink.industries
-- lua source: addons/mutiny/lua/mines/configuration/config.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local cfg = Mines:CreateConfig()

cfg:SetGridSize(25)

cfg:SetMinBet(1000)

cfg:SetMaxBet(100000000)

cfg:SetServerTax(0.00)

cfg:SetChatPrefixColor(Color(218, 165, 32))

cfg:SetChatPrefix("MUTINY Mines | ")

cfg:SetMenuTitle("Mines")

cfg:SetNPCTitle("Mines NPC")

cfg:SetNPCModel("models/Barney.mdl")

cfg:SetNPCIcon(nil)

cfg:SetNPCOutlineColor(Color(218, 165, 32))

cfg:SetAnnouncementsDisabled(false)

cfg:SetCurrency("DarkRP")

cfg:SetLanguage("english")

cfg:AddChatCommand("!mines")
cfg:AddChatCommand("/mines")
cfg:AddChatCommand("!mine")
cfg:AddChatCommand("/mine")
