-- oink.industries
-- lua source: addons/mutiny/lua/zbot/sh_zbf_main_config.lua
zbf = zbf or {}
zbf.config = zbf.config or {}
zbf.language = zbf.language or {}

zclib.config.Currency = "$"

zclib.config.CurrencyInvert = true

zclib.config.AdminRanks = {
	[ "superadmin" ] = true
}

zbf.config.SelectedLanguage = "en"

if GM and GM.Config and GM.Config.PocketBlacklist then
	GM.Config.PocketBlacklist[ "zbf_bot" ] = true
	GM.Config.PocketBlacklist[ "zbf_rack" ] = true
	GM.Config.PocketBlacklist[ "zbf_controller" ] = true
	GM.Config.PocketBlacklist[ "zbf_usb" ] = true
	GM.Config.PocketBlacklist[ "zbf_atm" ] = true
end

zbf.config.Damageable = {
	["zbf_rack"] = -1,
	["zbf_controller"] = -1,
	["zbf_usb"] = 100,
}

zbf.config.Waterdamage = false

zbf.config.Disable2d3dMask = true

zbf.config.RenderTargetSize = 256

zbf.config.WearSystem = {
	enabled = true,

	uses = 600,

	dmg = 1,

	repair_cost = 1000,

	repair_health = 15,
}

zbf.config.LevelSystem = {

	enabled = true,

	max_level = 10,

	max_performance = 1,

	time_max_level = 10800,
}

zbf.config.Controller = {

	wallet_size = {
		["default"]  = 100000000,
		["vip"]  = 100000000,
["vip+"]  = 100000000,
["reserve-staff"] = 100000000,
["t-moderator"]  = 100000000,
["moderator"]  = 100000000,
["senior-moderator"]  = 100000000,
["mvp"]  = 100000000,
["mvp+"]  = 100000000,
["administrator"]  = 100000000,
["senioradmin"]  = 100000000,
["headadmin"]  = 100000000,
["serverdirector"]  = 100000000,
		["superadmin"]  = 100000000,
	},

	BotLimit = {
		["default"] = 1,
		["vip"] = 3,
		["vip+"] = 5,
["mvp"] = 5,
["mvp+"] = 5,
["reserve-staff"] = 5,
["t-moderator"] = 5,
["moderator"] = 5,
["senior-moderator"] = 5,
["administrator"] = 5,
["headadmin"] = 5,
["serverdirector"] = 5,
["senioradmin"] = 5,
		["superadmin"] = 5,
	},

	ip_size = 1200,

	ip_refresh = 1600,

	ip_resetcache_onrefresh = false,

	ip_ping_fadeout = 600,

	ip_hints = {
		enabled = true,

		lifetime = 300,

		fake = 5,
	},

	ip_loot = {

		chance = 35,

		max_money = 250000,
		min_money = 25000,
	},

	job_offer_interval = 60,

	job_offer_limit = 8,

	sell_refund = 0.7,

	disable_shop = false,

	disable_repair = false,
}

zbf.config.BotNet = {

	RevealAttacker = true
}

zbf.config.Neuro = {

	AttackSuccess = {
		["default"] = 100,
		["user"] = 100,
		["vip"] = 250,
		["vip+"] = 350,
		["mvp"] = 450,
		["mvp+"] = 450,
		["admin"] = 500,
		["superadmin"] = 1000,
	},

	CrashOnAttackFail = true,

	Boost_duration = 300,

	Vitality_amount = 20,

	Shield_duration = 10,

	Cripple_duration = 15,

	Overheat_duration = 5,

	Aneurysm_duration = 20,

	Growth_duration = 50,
	Growth_health = 250,
}

zbf.config.Crypto = {

	interval = 14400,

	http_delay = 0.01,

	MoneyPerCycle = 9500,

	ChatCommand = "!vault",

	Limit = 5000000
}

zbf.config.Vault = {

	AutoSave = 300,

	LifeTime = 5356800,

	WithdrawCooldown = 3600,
}

zbf.config.ATM = {

	PurchaseLimit = 10000000
}

zbf.config.USB = {

	SpawnLimit = {
		["default"] = 0,
		["user"] = 0,
		["vip"] = 0,
		["vip+"] = 0,
		["mvp"] = 0,
		["mvp+"] = 0,
		["admin"] = 0,
		["superadmin"] = 0,
	},
}

function zbf.IsCyberDefender(ply)
	if ply:getDarkRPVar("CyberDefender") then return true end
	local t = ply:Team()
	return (TEAM_TSF_O and t == TEAM_TSF_O) or (TEAM_TSF_B and t == TEAM_TSF_B) or (TEAM_TSF_C and t == TEAM_TSF_C)
end

function zbf.IsScammer(ply)
	if not IsValid(ply) then return false end
	if ply:getDarkRPVar("Scammer") then return true end
	return (TEAM_ZBF_SCAMMER and ply:Team() == TEAM_ZBF_SCAMMER) or false
end

function zbf.IsCryptoMiner(ply)
	if not IsValid(ply) then return false end
	if ply:getDarkRPVar("CryptoMiner") then return true end
	return (TEAM_ZBF_MINER and ply:Team() == TEAM_ZBF_MINER) or false
end

