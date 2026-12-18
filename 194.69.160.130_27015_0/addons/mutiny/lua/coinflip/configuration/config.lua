-- oink.industries
-- lua source: addons/mutiny/lua/coinflip/configuration/config.lua
local cfg = Coinflip:CreateConfig()

cfg:SetSpeed(18)

cfg:SetServerTax(0)

cfg:SetChatPrefixColor(XeninUI.Theme.Accent)

cfg:SetChatPrefix("[COINFLIP] ")

cfg:SetMinBet(10000)

cfg:SetMaxBet(5000000000)

cfg:SetMaxCoinflips(3)

cfg:SetMenuTitle("Coinflip")

cfg:SetNPCTitle("Coinflip NPC")

cfg:SetNPCModel("models/Barney.mdl")

cfg:SetNPCIcon(nil)

cfg:SetNPCOutlineColor(Color(205, 50, 50))

cfg:SetCreationAnnouncementDisabled(false)

cfg:SetWinAnnouncementDisabled(false)

cfg:SetSeedRegularly(false)

cfg:SetOldCurrency("DarkRP")

cfg:SetCurrency("DarkRP")

cfg:SetLanguage("english")

cfg:AddChatCommand("!flip")
cfg:AddChatCommand("/flip")
cfg:AddChatCommand("!flips")
cfg:AddChatCommand("/flips")
cfg:AddChatCommand("!createflip")
cfg:AddChatCommand("/createflip")
cfg:AddChatCommand("!createflips")
cfg:AddChatCommand("/createflips")
cfg:AddChatCommand("!coinflip")
cfg:AddChatCommand("/coinflip")
cfg:AddChatCommand("!coinflips")
cfg:AddChatCommand("/coinflips")
cfg:AddChatCommand("!cf")
cfg:AddChatCommand("/cf")
