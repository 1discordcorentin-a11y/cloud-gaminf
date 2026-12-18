-- oink.industries
-- lua source: addons/mutiny/lua/entities/pvault_npc/shared.lua
ENT.Type = "ai"
ENT.Base = "base_ai"
ENT.PrintName = "NPC"
ENT.Author = "Owain Owjo & The One Free-Man"
ENT.Category = "pVault"
ENT.Spawnable = false
ENT.AdminSpawnable = true

function ENT:SetupDataTables()
	self:NetworkVar("Int", 0, "Holding")
end

perfectVault.Core.RegisterEntity("pvault_npc", {

	general = {
		model = {d = "models/breen.mdl", t = "string"},
		negotiate = {d = true, t = "bool"}
	},

	snitch = {
		snitch = {d = false, t = "bool"},
		minChance = {d = 5, t = "num"},
		maxChance = {d = 20, t = "num"}
	},

	cut = {
		minCut = {d = 5, t = "num"},
		maxCut = {d = 15, t = "num"}
	}
},
"models/breen.mdl")
