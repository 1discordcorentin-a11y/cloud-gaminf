-- oink.industries
-- lua source: addons/mutiny/lua/zrush/sh_zrush_config_fuel.lua
zrush = zrush or {}
zrush.FuelTypes = {}
local function AddFuel(data) return table.insert(zrush.FuelTypes, data) end

local vip_ranks = {
	["vip"] = true,
        ["vip+"] = true,
 ["mvp"] = true,
 ["mvp+"] = true,
 ["reserve-staff"] = true,
        ["t-moderator"] = true,
        ["moderator"] = true,
        ["administrator"] = true,
["senior-moderator"] = true,
["senioradmin"] = true,
	["superadmin"] = true,
}

AddFuel({
	name = "Regular Petrol",
	color = Color(211,190,255),
	vcmodfuel = 0,
	refineoutput = 0.35,
	price = 700,
	ranks = {},

})

AddFuel({
	name = "Premium Petrol",
	color = Color(255,236,110),
	vcmodfuel = 0,
	refineoutput = 0.3,
	price = 1000,
	ranks = {},
	jobs = {}
})

AddFuel({
	name = "Premium Ultra Petrol",
	color = Color(211,255,149),
	vcmodfuel = 0,
	refineoutput = 0.25,
	price = 1250,
	ranks = vip_ranks,
	jobs = {}
})

AddFuel({
	name = "Regular Diesel",
	color = Color(255,227,190),
	vcmodfuel = 1,
	refineoutput = 0.3,
	price = 850,
	ranks = {},
	jobs = {}
})

AddFuel({
	name = "Premium Diesel",
	color = Color(248,154,53),
	vcmodfuel = 1,
	refineoutput = 0.25,
	price = 1000,
	ranks = {},
	jobs = {}
})

AddFuel({
	name = "Premium Ultra Diesel",
	color = Color(255,68,31),
	vcmodfuel = 1,
	refineoutput = 0.2,
	price = 1250,
	ranks = vip_ranks,
	jobs = {}
})


