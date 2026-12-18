-- oink.industries
-- lua source: addons/mutiny/lua/entities/pcasino_blackjack_table/shared.lua
ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "Blackjack Table"
ENT.Author = "Owain Owjo & The One Free-Man"
ENT.Category = "pCasino"
ENT.RenderGroup = RENDERGROUP_BOTH
ENT.Spawnable = false
ENT.AdminSpawnable = false

function ENT:SetupDataTables()
	self:NetworkVar("Int", 0, "StartRoundIn")
	self:NetworkVar("Bool", 0, "PCManaged")
	self:NetworkVar("Bool", 1, "PCEnabled")
	self:NetworkVar("Float", 0, "PCWinPayout")
	self:NetworkVar("Float", 1, "PCBlackjackPayout")
end

function ENT:GetPadByName(padName)
	if not self.padCache then
		self:GetCurrentPad(Vector(0, 0, 0))
	end

	for i, _ in ipairs(self.padCache) do
		for k, v in pairs(_) do
			if k == padName then
				return k, v
			end
		end
	end
end

PerfectCasino.Core.RegisterEntity("pcasino_blackjack_table", {

	bet = {
		default = {d = 500, t = "num"},
		max = {d = 1000, t = "num"},
		min = {d = 100, t = "num"},
		iteration = {d = 100, t = "num"}
	},
	turn = {
		timeout = {d = 30, t = "num"}
	},
	payout = {
		win = {d = 2, t = "num"},
		blackjack = {d = 3, t = "num"}
	},
	general = {
		betPeriod = {d = 30, t = "num"}
	}
},
"models/freeman/owain_blackjack_table.mdl")
