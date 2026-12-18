-- oink.industries
-- lua source: addons/mutiny/lua/entities/double_or_nothing/bdon_config.lua

BDON_CONFIG = {}

BDON_CONFIG.bet = 5000

BDON_CONFIG.minJackpot = 1500000

BDON_CONFIG.maxJackpot = 2500000

BDON_CONFIG.doubleChance = 48.5

BDON_CONFIG.AdminRanks = {
	"superadmin",
	"admin",
	"owner",
	"any other ranks you want, add them here"
}

BDON_CONFIG.Volume = 1

BDON_CONFIG.CurrenyPrefix = "$"

BDON_CONFIG.addMoney = function(ply, amount)
	ply:addMoney(amount, "double or nothing")
end

BDON_CONFIG.canAfford = function(ply, amount)
	return ply:canAfford(amount)
end

BDON_CONFIG.takeMoney = function(ply, amount)
	ply:addMoney(amount * -1, "double or nothing")
end


