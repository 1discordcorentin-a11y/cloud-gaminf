-- oink.industries
-- lua source: addons/mutiny/lua/dice/configuration/config.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local cfg = Dice:CreateConfig()

cfg:SetMinBet(1000)

cfg:SetMaxBet(100000000)

cfg:SetServerTax(0.00)

cfg:SetChatPrefixColor(Color(255, 152, 0))

cfg:SetChatPrefix("MUTINY Dice | ")

cfg:SetMenuTitle("Dice")

cfg:SetNPCTitle("Dice NPC")

cfg:SetNPCModel("models/Barney.mdl")

cfg:SetNPCIcon(nil)

cfg:SetNPCOutlineColor(Color(255, 152, 0))

cfg:SetAnnouncementsDisabled(false)

cfg:SetCurrency("DarkRP")

cfg:SetLanguage("english")

cfg:AddChatCommand("!dice")
cfg:AddChatCommand("/dice")
cfg:AddChatCommand("!roll")
cfg:AddChatCommand("/roll")

