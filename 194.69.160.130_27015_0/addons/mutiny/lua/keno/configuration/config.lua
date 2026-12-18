-- oink.industries
-- lua source: addons/mutiny/lua/keno/configuration/config.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local cfg = Keno:CreateConfig()

cfg:SetMinBet(1000)

cfg:SetMaxBet(100000000)

cfg:SetServerTax(0.00)

cfg:SetCooldown(0.5)

cfg:SetMaxPicks(10)

cfg:SetGridSize(40)

cfg:SetDrawCount(10)

cfg:SetChatPrefixColor(Color(158, 53, 210))

cfg:SetChatPrefix("MUTINY Keno | ")

cfg:SetMenuTitle("Keno")

cfg:SetNPCTitle("Keno NPC")

cfg:SetNPCModel("models/Barney.mdl")

cfg:SetNPCIcon(nil)

cfg:SetNPCOutlineColor(Color(158, 53, 210))

cfg:SetAnnouncementsDisabled(false)

cfg:SetCurrency("DarkRP")

cfg:SetLanguage("english")

cfg:AddChatCommand("!keno")
cfg:AddChatCommand("/keno")
cfg:AddChatCommand("!kn")
cfg:AddChatCommand("/kn")

