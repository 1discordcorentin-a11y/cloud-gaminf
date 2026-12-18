-- oink.industries
-- lua source: addons/mutiny/lua/winemaking_system/sh_config.lua
Winemaking.Cfg.LoseBucketOnDeath = false
Winemaking.Cfg.LoseBucketOnTeamChange = true
Winemaking.Cfg.LoseBarrelOnTransfer = false

Winemaking.Cfg.EnableClientGibs = true
Winemaking.Cfg.ClientGibsTime = 30

Winemaking.Cfg.NPCModel = "models/mossman.mdl"
Winemaking.Cfg.EnableNPCShop = true
Winemaking.Cfg.AllowItemResale = true
Winemaking.Cfg.ItemResalePercentage = 0.5

Winemaking.Cfg.AddedXP = 0
Winemaking.Cfg.AbsoluteXP = false

Winemaking.Cfg.Keys = {
    [ "Pickup" ] = KEY_E,
    [ "Inventory" ] = KEY_B,
}

Winemaking.Cfg.AdminRanks = {
    [ "superadmin" ] = true,
    [ "serverdirector" ] = true,
    [ "senioradmin" ] = true,
    [ "headadmin" ] = true,
    [ "administrator" ] = true
}

Winemaking.Cfg.DonatorRewards = {}

Winemaking.Cfg.AllowedTeams = {
    [ "Wine Maker" ] = true
}

Winemaking.Cfg.MaxBucketWeight = 10000
Winemaking.Cfg.MaxPressWeight = 10000
Winemaking.Cfg.MaxBarrelWeight = 30000
Winemaking.Cfg.MaxTankWeight = 50000
Winemaking.Cfg.BottleWeight = 750

Winemaking.Cfg.PressProcessSpeed = 150
Winemaking.Cfg.TankProcessSpeed = 128
Winemaking.Cfg.TankPurgeSpeed = 16

Winemaking.Cfg.HarvestTime = 1.5
Winemaking.Cfg.BottlePouringTime = 5
Winemaking.Cfg.FermentationTime = 30

Winemaking.Cfg.HealthPress = 500
Winemaking.Cfg.HealthTank = 800
Winemaking.Cfg.HealthBarrel = 500
Winemaking.Cfg.HealthBucket = 150
Winemaking.Cfg.HealthBottle = 25
Winemaking.Cfg.HealthCrate = 1000
Winemaking.Cfg.HealthContainer = 250

Winemaking.Cfg.DrinkableWine = true
Winemaking.Cfg.WineDrinkSteps = 4
Winemaking.Cfg.AlcoholDecreaseTime = 5
Winemaking.Cfg.DestroyEmptyBottle = true
Winemaking.Cfg.HungerPerBottle = 5
Winemaking.Cfg.ThirstPerBottle = 20

Winemaking.Cfg.DrunkVFX = true
Winemaking.Cfg.DrunkSFX = true
Winemaking.Cfg.DrunkCam = true

Winemaking.Cfg.ModelBoneAttach = {
    [ "models/player/combine_soldier.mdl" ] = 12,
    [ "models/player/combine_super_soldier.mdl" ] = 12,
    [ "models/player/combine_soldier_prisonguard.mdl" ] = 12,
}

