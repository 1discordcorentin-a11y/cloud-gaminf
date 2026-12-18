-- oink.industries
-- lua source: addons/mutiny/lua/chicken/configuration/config.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local cfg = Chicken:CreateConfig()

cfg:SetHouseEdge(0.03)

cfg:SetMinBet(100)

cfg:SetMaxBet(100000000)

cfg:SetMaxMultiplier(1000000)

cfg:SetLanes(25)

cfg:SetServerTax(0.00)

cfg:SetChatPrefixColor(Color(255, 200, 0))

cfg:SetChatPrefix("MUTINY Chicken | ")

cfg:SetMenuTitle("Chicken")

cfg:SetNPCTitle("Chicken NPC")

cfg:SetNPCModel("models/Barney.mdl")

cfg:SetNPCIcon(nil)

cfg:SetNPCOutlineColor(Color(255, 200, 0))

cfg:SetAnnouncementsDisabled(false)

cfg:SetCurrency("DarkRP")

cfg:SetLanguage("english")

cfg:AddDifficulty("easy", "Easy", 0.96, Color(46, 204, 113))
cfg:AddDifficulty("medium", "Medium", 0.88, Color(241, 196, 15))
cfg:AddDifficulty("hard", "Hard", 0.80, Color(230, 126, 34))
cfg:AddDifficulty("daredevil", "Daredevil", 0.60, Color(231, 76, 60))

cfg:AddChatCommand("!chicken")
cfg:AddChatCommand("/chicken")

