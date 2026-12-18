-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/cocaine/sh_config.lua
MCocaine = MCocaine or {}
MCocaine.Config = MCocaine.Config or {}

local C = MCocaine.Config

C.NPCDisplayName = "Tyrone Johnson"
C.NPCDisplayDescription = "Sell me your cocaine packs."

C.StoveHealth = 250
C.ShowStoveHealth = true
C.StoveSmokeEffect = true
C.MinTemperatureForSmoke = 10
C.SmokeEffectAlpha = 5
C.InstallPlatesDefault = false

C.ExtractorHealth = 200
C.ExtractionTime = 30

C.CookingPanHealth = 50
C.DryingRackHealth = 150
C.DryingTime = 20
C.CocaineBoxHealth = 75
C.BakingSodaHealth = 50
C.CocaineHealth = 25
C.GasHealth = 100
C.LeafHealth = 50
C.BatteryHealth = 50
C.WaterHealth = 50
C.BucketHealth = 50
C.CookingPlateHealth = 50

C.HealableCocaineEntityList = {
	["cocaine_extractor"] = true,
	["cocaine_stove"] = true,
	["cocaine_drying_rack"] = true,
}

