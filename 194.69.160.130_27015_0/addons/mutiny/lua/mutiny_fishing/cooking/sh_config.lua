-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_fishing/cooking/sh_config.lua
MUTINY_FISH_COOKING = MUTINY_FISH_COOKING or {}
local MFC = MUTINY_FISH_COOKING

MFC.Config = {
    CookSeconds = 3600,
    MaxFish = 360,
    MaxValue = 1296000000,
    ValueCapEnabled = false,
    MaxCookers = 1,
    CookerPrice = 250000,
    CookerHealth = 1500,
    UseDistance = 180,
    StealSeconds = 15,
    CookerModel = "models/mutiny/fish_smoker/cabinet.mdl",
    CargoModel = "models/props_junk/wood_crate001a.mdl",
    BuyerModel = "models/Humans/Group02/male_08.mdl"
}

function MFC.MapName()
    return game.GetMapRealName and game.GetMapRealName() or game.GetMap()
end

function MFC.Finite(value)
    return isnumber(value) and value == value and value > -math.huge and value < math.huge
end

