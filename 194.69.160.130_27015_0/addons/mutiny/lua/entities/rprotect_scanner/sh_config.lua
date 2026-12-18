-- oink.industries
-- lua source: addons/mutiny/lua/entities/rprotect_scanner/sh_config.lua

ENT.Damageable = true
ENT.StartingHealth = 100

ENT.AutoRepair = true
ENT.AutoRepairRate = 1

ENT.Breakable = true
ENT.SparkOnBreak = true

ENT.FixMode = "auto"
ENT.AutoFixDelay = 120
ENT.ManualFixCost = 500

ENT.AlertOnWorldProp = true
ENT.BeamLength = 200

ENT.TextAlertsEnabled = true
ENT.IncludeNameInAlert = true
ENT.IncludeTeamInAlert = true

ENT.SoundDuration = 10
ENT.DefaultSound = "Alarm"
ENT.Sounds = {
	["Alarm"] = {
		Path = "ambient/alarms/alarm1.wav",
		Pitch = 100,
		Volume = 1,
		Loops = true
	},
	["Turkey"] = {
		Path = "turkey_gobble.wav",
		Pitch = 100,
		Volume = 1,
		Loops = false,
		LoopDelay = 0.1
	}
}

