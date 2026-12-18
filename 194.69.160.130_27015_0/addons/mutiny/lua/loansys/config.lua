-- oink.industries
-- lua source: addons/mutiny/lua/loansys/config.lua
LoanSys.Config = {
	MenuTitle = "Loan System",

	ChatCommands = {
		["!loan"] = true,
		["/loan"] = true,
		["!loans"] = true,
		["/loans"] = true,
	},

	MinPrincipal = 1000,
	MaxPrincipal = 10000000000,

	MinInterestPct = 0,
	MaxInterestPct = 100,

	MinPayments = 1,
	MaxPayments = 30,

	MinFreqHours = 1,
	MaxFreqHours = 168,

	MaxActiveLoansBorrower = 1,
	MaxActiveOffersLender = 5,

	MinCollateralItems = 1,
	MaxCollateralItems = 20,
	MinCollateralStrikes = 1,
	MaxCollateralStrikes = 10,

	MinLateFee = 1,
	MaxLateFee = 1000000000,

	OfferExpiresAfter = 86400,
	ChargeTickInterval = 60,
	OfflineGraceHours = 24,
	CleanInterval = 3600,

	AdminRanks = {
		["administrator"] = true,
		["senioradmin"] = true,
		["headadmin"] = true,
		["superadmin"] = true,
	},
}

