-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/zevent/sh_zpn_config_loot.lua
zpn = zpn or {}
zpn.config = zpn.config or {}
zpn.config.Loot = {}
local odds = SERVER and include("mutiny_events/zevent/sv_zpn_config_loot.lua") or {}
local function AddLoot(data) return table.insert(zpn.config.Loot,data) end

AddLoot({
	type = "type_health",
	dropchance = odds[1],
	notify = "You got 25 health!",
	amount = 25,
})

AddLoot({
    type = "type_armor",
    dropchance = odds[2],
    notify = "You got 25 armor!",
    amount = 25,
})

AddLoot({
	type = "type_lua",
	dropchance = odds[3],
	lua = function(ply)
		local money = math.random(1, 10) * 1000
		zclib.Notify(ply, "You found " .. zclib.Money.Display(money, true) .. "!", 0)
		zclib.Money.Give(ply, money)
	end,
})

if SERVER then
	local function roundChance(what, precision) return math.floor(what * math.pow(10, precision) + 0.5) / math.pow(10, precision) end

	local totalChance = 0
	for k, v in pairs(zpn.config.Loot) do totalChance = totalChance + v.dropchance end

	for k, v in pairs(zpn.config.Loot) do
		local chance = roundChance((100 / totalChance) * v.dropchance, 2)
		v.dropchance = chance
	end
end

