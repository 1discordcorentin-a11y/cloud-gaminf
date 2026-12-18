-- oink.industries
-- lua source: addons/mutiny/lua/entities/pcasino_wheel_slot_machine/shared.lua
ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "Wheel Slot Machine"
ENT.Author = "Owain Owjo & The One Free-Man"
ENT.Category = "pCasino"
ENT.Spawnable = false
ENT.AdminSpawnable = false

function ENT:SetupDataTables()
	self:NetworkVar("Float", 0, "CurrentJackpot")
	self:NetworkVar("Bool", 0, "PCManaged")
	self:NetworkVar("Bool", 1, "PCEnabled")
	self:NetworkVar("Float", 1, "PCCost")
end

PerfectCasino.Core.RegisterEntity("pcasino_wheel_slot_machine", {
	general = {
		limitUse = {d = false, t = "bool"}
	},
	bet = {
		default = {d = 100000, t = "num"},
	},
	combo = {
		{c = {"gold", "gold", "gold"}, p = 4, j = false},
		{c = {"coins", "coins", "coins"}, p = 8, j = false},
		{c = {"emerald", "emerald", "emerald"}, p = 12, j = false},
		{c = {"bag", "bag", "bag"}, p = 17, j = false},
		{c = {"bar", "bar", "bar"}, p = 23, j = false},
		{c = {"coin", "coin", "coin"}, p = 31, j = false},
		{c = {"coin", "coin", "anything"}, p = 13, j = false},
		{c = {"anything", "coin", "coin"}, p = 13, j = false},
		{c = {"vault", "vault", "vault"}, p = 45, j = false},
		{c = {"chest", "anything", "anything"}, p = 0, j = true},
		{c = {"anything", "chest", "anything"}, p = 0, j = true},
		{c = {"anything", "anything", "chest"}, p = 0, j = true},
	},
	wheel = {
		{n = "$100,000", f = "money", i = 100000, p = "dolla"},
		{n = "$250,000", f = "money", i = 250000, p = "dolla"},
		{n = "$500,000", f = "money", i = 500000, p = "dolla"},
		{n = "$1,000,000", f = "money", i = 1000000, p = "dolla"},
		{n = "Jackpot!", f = "jackpot", i = 1000000, p = "diamond"},
		{n = "Nothing", f = "nothing", i = 0, p = "melon"},
		{n = "$100,000", f = "money", i = 100000, p = "dolla"},
		{n = "$250,000", f = "money", i = 250000, p = "dolla"},
		{n = "$500,000", f = "money", i = 500000, p = "dolla"},
		{n = "$3,000,000", f = "money", i = 3000000, p = "dolla"},
		{n = "Nothing", f = "nothing", i = 0, p = "melon"},
		{n = "Jackpot!", f = "jackpot", i = 1000000, p = "diamond"}
	},
	jackpot = {
		toggle = {d = true, t = "bool"},
		startValue = {d = 1000000, t = "num"},
		betAdd = {d = 0, t = "num"},
	},
},
"models/freeman/owain_slotmachine_wheel.mdl")
