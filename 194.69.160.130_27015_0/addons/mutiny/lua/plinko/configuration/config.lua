-- oink.industries
-- lua source: addons/mutiny/lua/plinko/configuration/config.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local cfg = Plinko:CreateConfig()

cfg:SetMinBet(1000)

cfg:SetMaxBet(100000000)

cfg:SetServerTax(0.00)

cfg:SetChatPrefixColor(Color(147, 112, 219))

cfg:SetChatPrefix("MUTINY Plinko | ")

cfg:SetMenuTitle("Plinko")

cfg:SetNPCTitle("Plinko NPC")

cfg:SetNPCModel("models/Barney.mdl")

cfg:SetNPCIcon(nil)

cfg:SetNPCOutlineColor(Color(147, 112, 219))

cfg:SetAnnouncementsDisabled(false)

cfg:SetCurrency("DarkRP")

cfg:SetLanguage("english")

cfg:AddChatCommand("!plinko")
cfg:AddChatCommand("/plinko")
cfg:AddChatCommand("!plinkogame")
cfg:AddChatCommand("/plinkogame")

