-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/zevent/sh_zpn_config_mask.lua

zpn = zpn or {}
zpn.config = zpn.config or {}
zpn.config.Masks = {}
local function AddItem(data) return table.insert(zpn.config.Masks,data) end

AddItem({
    name = "Mask of Gael",

    desc = "Increases the amount of candy collected by 300%",

	mdl = "models/zerochain/props_pumpkinnight/zpn_mask01.mdl",

	candy_mul = 3,

	ghost_protect = 1,

	price = 300,
})

AddItem({
    name = "Mask of Shay",
    desc = "The wearer cant hurt monsters but neither will they.",
	mdl = "models/zerochain/props_pumpkinnight/zpn_mask02.mdl",
	candy_mul = 1.25,
	monster_friend = true,
	price = 300,
})

AddItem({
    name = "Mask of Ulik",
    desc = "Reflects 50% of the damage back to the monster.",
	mdl = "models/zerochain/props_pumpkinnight/zpn_mask03.mdl",
	candy_mul = 1.25,
	ghost_protect = 1,
	reflect_mul = 0.5,
	price = 300,
})

AddItem({
    name = "Mask of Ceallach",
    desc = "Increases damage inflicted to monsters by 200%",
	mdl = "models/zerochain/props_pumpkinnight/zpn_mask04.mdl",
	candy_mul = 1.25,
	ghost_protect = 1,
	attack_mul = 2,
	price = 300,
})

