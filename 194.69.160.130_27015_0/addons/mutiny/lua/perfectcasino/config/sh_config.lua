-- oink.industries
-- lua source: addons/mutiny/lua/perfectcasino/config/sh_config.lua

PerfectCasino.Config.PrefixColor = Color(175, 0, 0)
PerfectCasino.Config.Prefix = "[MUTINY Casino]"

PerfectCasino.Config.AccessGroups = {}
PerfectCasino.Config.AccessGroups["superadmin"] = true
hook.Add("loadCustomDarkRPItems", "PerfectCasino.Config.Casinojob", function()
PerfectCasino.Config.CasinoJob = TEAM_CASINO
end)

function PerfectCasino.Config.FormatMoney(amount)
	return DarkRP.formatMoney(tonumber(amount))
end

if SERVER then return end

PerfectCasino.Core.AddIcon("car", "Car", "https://0wain.xyz/icons/pcasino/car.png")

