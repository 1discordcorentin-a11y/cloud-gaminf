-- oink.industries
-- lua source: addons/mutiny/lua/entities/redsushi_slot/config_redsushi.lua
REDSUSHI = REDSUSHI or {}
REDSUSHI.CONFIG = {}

REDSUSHI.CONFIG.ClaimTime = 30

REDSUSHI.CONFIG.CreditValue = 750

REDSUSHI.CONFIG.LargePayoutThreshold = 30

REDSUSHI.CONFIG.SubJackpotValue = 10000

REDSUSHI.CONFIG.AuthorisedRanks = {
	"owner",
	"superadmin"

}

REDSUSHI.CONFIG.Payouts = {
	THREE_JACKPOTS = 425,
	THREE_SEVENS = 100,
	THREE_BARBARBAR = 80,
	THREE_BARBAR = 52,
	THREE_BAR = 30,
	THREE_CHERRY = 45,
	ANY_THREE_BAR = 36,
	ANY_TWO_CHERRIES = 12
}

REDSUSHI.CONFIG.AddMoney = function(ply, amount)

	ply:addMoney(amount, "red sushi")
end

REDSUSHI.CONFIG.TakeMoney = function(ply, amount)

	ply:addMoney(-amount, "red sushi")
end

REDSUSHI.CONFIG.CanAfford = function(ply, amount)

	return ply:canAfford(amount)
end

if SERVER then include("entities/redsushi_slot/config_redsushi_server.lua") end

