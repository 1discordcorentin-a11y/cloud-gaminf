-- oink.industries
-- lua source: addons/mutiny/lua/entities/cf_cigarette_machine/cf_config.lua
cf = {}

cf.InstantSellMode = false

cf.maxTobaccoStorage = 3000

cf.maxPaperStorage = 300

cf.timeToProduce = 5

cf.paperProductionCost = 2

cf.tobaccoProductionCost = 20

cf.cigAutoDespawnTime = 14

cf.engineUpgradeBoost = 1.5

cf.storageUpgradeBoostTobacco = 2000
cf.storageUpgradeBoostPaper = 200

cf.sellPrice = 1750

cf.priceChangeTime = 60

cf.maxPriceDifference = 250

cf.maxCigsBox = 128

cf.maxCigsOnPlayer = 1024

cf.maxMachineHealth = 300

cf.machineRegen = 4

cf.allowSwep = true

cf.AutoRespawn = true

cf.StorageText = "STORAGE UPGRADE"
cf.StorageDescText = "Storage upgrade for AUTO-CIG"
cf.ProductionOffText = "PRODUCTION OFF"
cf.ProducingText = "PRODUCING"
cf.RefillNeededText = "REFILL NEEDED"
cf.EngineText = "ENGINE UPGRADE"
cf.EngineDescText = "Engine upgrade for AUTO-CIG"
cf.BoxText = "SHIPPING BOX"
cf.BoxDescText1 = "Box made solely for"
cf.BoxDescText2 = "exporting cigarettes."
cf.BoxDescText3 = "Packs inside: "
cf.BoxDescText4 = "Worth: "
cf.CurrencyText = "$"
cf.Notification1 = "You can't carry more than "
cf.Notification2 = " cigarettes!"
cf.Notification3 = "You picked up a box containg "
cf.Notification4 = " pack(s)!"
cf.MachineHealth = "HP"
cf.VanText = "EXPORT VAN"
cf.VanDescText1 = "Paying "
cf.VanDescText2 = " per one cigarette pack"
cf.SellText1 = "You sold "
cf.SellText2 = " cigarette pack(s) for "
cf.CommandText1 = "Export vans have been saved"
cf.CommandText2 = "Export vans have been loaded"

if CLIENT then
	surface.CreateFont( "cf_machine_main", {
		font = "Impact",
		size = 24
	})
	surface.CreateFont( "cf_machine_small", {
		font = "Impact",
		size = 16,
		outline = true
	})
end
