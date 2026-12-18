-- oink.industries
-- lua source: addons/mutiny/lua/russianroulette/configuration/config.lua
local cfg = RussianRoulette:CreateConfig()

cfg:SetSpeed(18)
cfg:SetServerTax(0)
cfg:SetChatPrefixColor(XeninUI.Theme.Accent)
cfg:SetChatPrefix("MUTINY RR | ")
cfg:SetMinBet(10000)
cfg:SetMaxBet(5000000000)
cfg:SetMaxGames(3)
cfg:SetMenuTitle("Russian Roulette")
cfg:SetNPCTitle("Russian Roulette NPC")
cfg:SetNPCModel("models/Barney.mdl")
cfg:SetNPCIcon(nil)
cfg:SetNPCOutlineColor(Color(220, 20, 60))
cfg:SetCreationAnnouncementDisabled(false)
cfg:SetWinAnnouncementDisabled(false)
cfg:SetMaxLives(3)
cfg:SetCurrency("DarkRP")
cfg:SetLanguage("english")

cfg:AddChatCommand("!rr")
cfg:AddChatCommand("/rr")
cfg:AddChatCommand("!russianroulette")
cfg:AddChatCommand("/russianroulette")
