-- oink.industries
-- lua source: addons/mutiny/lua/entities/pvault_door/shared.lua
ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "Vault"
ENT.Author = "Owain Owjo & The One Free-Man"
ENT.Category = "pVault"
ENT.Spawnable = false
ENT.AdminSpawnable = true

function ENT:SetupDataTables()
	self:NetworkVar("Int", 0, "Moneybags")
	self:NetworkVar("Bool", 0, "Robable")
	self:NetworkVar("Bool", 1, "Locked")
	self:NetworkVar("Bool", 2, "Alarm")
	self:NetworkVar("Int", 1, "CooldownEnd")
	self:NetworkVar("Int", 2, "OpenTimeLeft")
end

perfectVault.Core.RegisterEntity("pvault_door", {

	general = {
		bagCount = {d = 11, t = "num"},
		bagStart = {d = 6, t = "num"},
		newBagTimer = {d = 120, t = "num"},
		minBags = {d = 1, t = "num"},
		openTime = {d = 60, t = "num"},
		cooldown = {d = 0, t = "num"},
		plyNeeded = {d = 0, t = "num"},
		neededCops = {d = 0, t = "num"},
		lockpick = {d = false, t = "bool"}
	},

	alarm = {
		failTrigger = {d = true, t = "bool"},
			lasts = {d = 60, t = "num", r = "failTrigger"},
			alert = {d = true, t = "bool", r = "failTrigger"},
		triggerOnCrack = {d = true, t = "bool"}
	},

	bag = {
		minOutput = {d = 50000, t = "num"},
		maxOutput = {d = 100000, t = "num"},
	},

	other = {
		failCooldown = {d = false, t = "bool"},
		wanted = {d = true, t = "bool"},
			wantedReason = {d = "Robbing the bank", t = "string", r = "wanted"},
		smartWant = {d = false, t = "bool"}
	}
},
"models/freeman/vault/vault_door.mdl")
