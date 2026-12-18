-- oink.industries
-- lua source: addons/mutiny/lua/ch_adv_mayor/shared/config/ch_mayor_config.lua
CH_Mayor = CH_Mayor or {}
CH_Mayor.Config = CH_Mayor.Config or {}
CH_Mayor.Catalog = CH_Mayor.Catalog or {}
CH_Mayor.Upgrades = CH_Mayor.Upgrades or {}

CH_Mayor.Config.MayorTeam = "Mayor"

CH_Mayor.Config.GovernmentTeams = {
	["Police Officer"] = true,
	["Police Chief"] = true,
	["Big Boss"] = true,
	["Mayors Bodyguard"] = true,
	["SWAT"] = true,
	["SWAT Sniper"] = true,
	["SWAT Medic"] = true,
	["SWAT Leader"] = true,
	["SWAT Jedi"] = true,
	["Spy"] = true,
	["TSF Commander"] = true,
	["TSF Breacher"] = true,
	["TSF Operative"] = true,
	["Jedi"] = true,
	["Mayor's Wife"] = true,

}

CH_Mayor.Config.PoliceTeams = {
["Police Officer"] = true,
["Police Chief"] = true,
["Big Boss"] = true,
["Mayors Bodyguard"] = true,
["SWAT"] = true,
["SWAT Sniper"] = true,
["SWAT Medic"] = true,
["SWAT Leader"] = true,
["SWAT Jedi"] = true,
["Spy"] = true,
["TSF Commander"] = true,
["TSF Breacher"] = true,
["TSF Operative"] = true,
["Jedi"] = true,
	["Mayor's Wife"] = true,
}

CH_Mayor.Config.CriminalTeams = {
	["Master Thief"] = true,
	["Advanced Hitman"] = true,
	["Hitman"] = true,
	["Thief"] = true,
	["Ninja"] = true,
	["Osama Bin Laden"] = true,
	["Taliban Member"] = true,
	["Kidnapper"] = true,
	["Freerunner"] = true,
	["Mercenary"] = true,
	["Master Freerunner"] = true,
	["Thief Juggernaut"] = true,
	["Bloodz Leader"] = true,
	["Bloodz Member"] = true,
	["Cripz Leader"] = true,
	["Cripz Member"] = true,
	["Mafia Member"] = true,
	["Mafia Leader"] = true,
	["Sith"] = true,
}

CH_Mayor.Config.NotificationTime = 10
CH_Mayor.Config.DistanceTo3D2D = 500000

CH_Mayor.Config.UseMayorMenuKey = true
CH_Mayor.Config.MayorMenuKey = KEY_F7

CH_Mayor.Config.UseMayorChatCommand = true
CH_Mayor.Config.MayorMenuChatCommand = "!mayor"

CH_Mayor.Config.PermanentlySaveVaultMoney = true

CH_Mayor.Config.VaultGenerateMoney = false
CH_Mayor.Config.GenerateMoneyInterval = 90
CH_Mayor.Config.GenerateMoneyMin = 25000
CH_Mayor.Config.GenerateMoneyMax = 50000

CH_Mayor.Config.VaultDefaultMax = 100000000

CH_Mayor.Config.VaultBodygroupLevels = {
	[1] = 1,
	[2] = 500000,
	[3] = 2500000,
	[4] = 5000000,
	[5] = 10000000,
	[6] = 15000000,
	[7] = 20000000,
}

CH_Mayor.Config.EnableDeposit = true
CH_Mayor.Config.DepositMaximumPerMayor = 50000000

CH_Mayor.Config.EnableWithdraw = false
CH_Mayor.Config.WithdrawMaximumPerMayor = 5000

CH_Mayor.Config.MustBeCloseToVault = true

CH_Mayor.Config.MayorRequiredToRob = false
CH_Mayor.Config.PoliceRequired = 0
CH_Mayor.Config.PlayersRequired = 0
CH_Mayor.Config.RobberyAliveTime = 1
CH_Mayor.Config.RobberyDistance = 75000
CH_Mayor.Config.RobberyCooldownTime = 0

CH_Mayor.Config.EmitSoundOnRob = true
CH_Mayor.Config.TheSound = "ambient/alarms/alarm_citizen_loop1.wav"
CH_Mayor.Config.SoundVolume = 100
CH_Mayor.Config.SoundDuration = 30

CH_Mayor.Config.KillReward = 500000

CH_Mayor.Config.XPSuccessfulRobbery = 1000
CH_Mayor.Config.XPStoppingRobber = 500

CH_Mayor.Config.PromotableTeams = {
	["Police Officer"] = {
		"Police Chief",
	},
}

CH_Mayor.Config.MaximumWantedTime = 300

CH_Mayor.Config.TeamsTaxes = {
["Taliban Member"] = 25,
["Drug Dealer"] = 22,
["Cripz Member"] = 30,
["Pro Weed Grower"] = 17,
["Thief"] = 26,
["Citizen"] = 26,
["Mafia Member"] = 11,
["Staff on Duty"] = 26,
["Security Guard"] = 10,
["TSF Commander"] = 12,
["Crypto Miner"] = 27,
["Master Freerunner"] = 29,
["SWAT Medic"] = 13,
["Hotel Owner"] = 14,
["Medic"] = 18,
["Spy"] = 15,
["TSF Breacher"] = 17,
["Hobo King"] = 13,
["Mayor"] = 10,
["Master Thief"] = 30,
["Freerunner"] = 12,
["City Worker"] = 29,
["Mafia Leader"] = 29,
["Trashman"] = 28,
["Cripz Leader"] = 28,
["Big Boss"] = 21,
["Illegal Firework Maker"] = 19,
["Chilli Heatwave Doritos"] = 23,
["Sewer Dweller"] = 25,
["Scammer"] = 27,
["Ninja"] = 18,
["Police Officer"] = 29,
["Cool Ranch Doritos"] = 20,
["Mayors Bodyguard"] = 27,
["Jedi"] = 10,
["Event Job Blue"] = 10,
["Event Job Red"] = 16,
["Gold Digger"] = 17,
["Mercenary"] = 10,
["Purge Guy"] = 28,
["TSF Operative"] = 26,
["Bank Security"] = 29,
["Jesus"] = 25,
["Fight Club Manager"] = 13,
["Miner"] = 21,
["SWAT Leader"] = 16,
["Cigarette Crafter"] = 22,
["Osama Bin Laden"] = 27,
["Advanced Hitman"] = 30,
["Heavy Gun Dealer"] = 11,
["Street Performer"] = 11,
["Thief Juggernaut"] = 21,
["Black Market Dealer"] = 19,
["Kidnapper"] = 11,
["Hacker"] = 30,
["Casino Owner"] = 20,
["Oil Refiner"] = 10,
["Pharmacist"] = 21,
["Bloodz Member"] = 18,
["SWAT"] = 27,
["Meth Cook"] = 26,
["Lean Producer"] = 13,
["Pizza Chef"] = 12,
["Sith"] = 18,
["Fruit Slicer"] = 16,
["Police Chief"] = 16,
["Hitman"] = 29,
["Moonshine Distiller"] = 25,
["SWAT Sniper"] = 21,
["Pro Meth Cook"] = 23,
["Cinema Owner"] = 12,
["Weed Grower"] = 19,
["Gun Dealer"] = 19,
["Bloodz Leader"] = 22,
["Hobo"] = 15,
["Banker"] = 22,
["Mayor's Wife"] = 23,
}

CH_Mayor.Config.MaximumTeamTax = 80

CH_Mayor.Config.ResetTeamTaxOnDemoted = true

CH_Mayor.Config.TaxMoneyGoesToCityVault = true
CH_Mayor.Config.TaxMoneyCityVaultNotify = false

CH_Mayor.Config.ResetLawsOnDemote = true

CH_Mayor.Config.NotifyAllOnNewLaw = false

CH_Mayor.Config.RemoveCatalogEntsOnDemote = true

CH_Mayor.Config.TrashcanEntities = {
	["prop_physics"] = { 10, 50 },
	["drug"] = { 10, 50 },
	["drug_lab"] = { 10, 50 },
	["food"] = { 10, 50 },
	["gunlab"] = { 10, 50 },
	["letter"] = { 10, 50 },
	["microwave"] = { 10, 50 },
	["money_printer"] = { 10, 50 },
	["spawned_ammo"] = { 10, 50 },
	["spawned_food"] = { 10, 50 },
	["spawned_money"] = { 10, 50 },
	["spawned_shipment"] = { 10, 50 },
	["spawned_weapon"] = { 10, 50 },
}

CH_Mayor.Config.TrashcanModel = "models/props_junk/TrashDumpster01a.mdl"
CH_Mayor.Config.EnableTrashReward = false

CH_Mayor.Config.EnableTrashXPReward = false
CH_Mayor.Config.TrashXPReward = 10

CH_Mayor.Config.DemoteMayorOnDeath = false

CH_Mayor.Config.NewAnnouncementScreenFlashTime = 10

CH_Mayor.Config.ZerosVendingMachineTax = true
CH_Mayor.Config.ZerosVendingMachineTaxPercetange = 2
CH_Mayor.Config.ZerosVendingMachineTaxNotify = true

CH_Mayor.Config.RealisticFastFoodTax = true
CH_Mayor.Config.RealisticFastFoodTaxPercetange = 2
CH_Mayor.Config.RealisticFastFoodTaxNotify = true
