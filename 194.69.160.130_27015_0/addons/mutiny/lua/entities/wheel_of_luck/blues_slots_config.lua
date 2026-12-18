-- oink.industries
-- lua source: addons/mutiny/lua/entities/wheel_of_luck/blues_slots_config.lua

WOL_CONFIG = {}

WOL_CONFIG.pricePerSpin = 25000

WOL_CONFIG.currencyIcon = "$"

WOL_CONFIG.winning = {}

WOL_CONFIG.winning.threeBonus = 220000

WOL_CONFIG.winning.twoBonus = 90000

WOL_CONFIG.winning.oneBonus = 44000

WOL_CONFIG.winning.threeRaspberry = 440000

WOL_CONFIG.winning.threeCoins = 90000

WOL_CONFIG.winning.twoCoins = 44000

WOL_CONFIG.winning.threeDiamonds = 220000

WOL_CONFIG.winning.twoDiamonds = 66000

WOL_CONFIG.winning.oneDiamonds = 22000

WOL_CONFIG.winning.threeBar2 = 155000

WOL_CONFIG.winning.threeBar = 90000

WOL_CONFIG.winning.threeSeven = 310000

WOL_AddBonusItem(900)
WOL_AddBonusItem(1800)
WOL_AddBonusItem(3500)
WOL_AddBonusItem(9000)
WOL_AddBonusItem(22000)
WOL_AddBonusItem(44000)
WOL_AddBonusItem(66000)
WOL_AddBonusItem(90000)
WOL_AddBonusItem(135000)
WOL_AddBonusItem(180000)
WOL_AddBonusItem(265000)
WOL_AddBonusItem(355000)
WOL_AddBonusItem(530000)
WOL_AddBonusItem(665000)
WOL_AddBonusItem(890000)
WOL_AddBonusItem(1330000)
WOL_AddBonusItem(1550000)
WOL_AddBonusItem(1775000)
WOL_AddBonusItem(2665000)

if SERVER then include("entities/wheel_of_luck/blues_slots_server.lua") end

