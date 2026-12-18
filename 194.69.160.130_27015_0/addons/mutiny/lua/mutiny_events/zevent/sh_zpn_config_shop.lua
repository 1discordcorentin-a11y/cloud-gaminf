-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/zevent/sh_zpn_config_shop.lua
zpn = zpn or {}
zpn.config = zpn.config or {}
zpn.config.Shop = {}
local function AddItem(data) return table.insert(zpn.config.Shop,data) end

AddItem({

    type = "type_entity",

    class = "item_ammo_pistol",

    name = "Pistol Ammo",

    desc = "Holds some pistol ammo!",

    model = "models/Items/BoxSRounds.mdl",

    model_fov = 25,

    model_skin = 0,

    icon = nil,

    price = 15,

    amount = 1,

    color = zpn.Theme.Shop.itm_bg_color,

    ranks = {},

    permanent = false,

	ontime = false,

})

AddItem({
    type = "type_entity",
    class = "zpn_beartrap",
    name = "Brainteaser Beartrap",
    desc = "Prank the head right of your friends!",
    model = "models/zerochain/props_saw/modern_beartrap.mdl",
    model_fov = 15,
    model_skin = 1,
    price = 150,
    permanent = false,
})

AddItem({
    type = "type_health",
    name = "Health",
    desc = "+25 Health.",
    icon = zpn.Theme.Design.icon_health,
    price = 50,
    amount = 25,
    ranks = {},
})

AddItem({
    type = "type_armor",
    name = "Armor",
    desc = "+25 Armor.",
    icon = zpn.Theme.Design.icon_armor,
    price = 50,
    amount = 25,
    ranks = {},
})

AddItem({
    type = "type_weapon",
    class = "weapon_ak472",
    name = "AK 47",
    desc = "Awesome gun!",
    model = "models/weapons/w_rif_ak47.mdl",
    model_skin = 0,
    model_fov = 23,
    icon = nil,
    price = 100,
    amount = 1,
    ranks = {
        ["superadmin"] = true,
        ["VIP"] = true,
    },
})

AddItem({
    type = "type_weapon",
    class = "zpn_partypopper",
    name = "Pumpkin Popper",
    desc = "Perfect for celebrating Halloween!",
    model = "models/zerochain/props_pumpkinnight/zpn_partypopper.mdl",
    model_skin = 0,
    model_fov = 13,
    icon = nil,
    price = 50,
    amount = 1,
    ranks = {
        ["superadmin"] = true,
        ["VIP"] = true,
    },
    permanent = true,
})

AddItem({
    type = "type_weapon",
    class = "zpn_partypopper01",
    name = "Pumpkin Slayer",
    desc = "A powerfull weapon against pumpkins!",
    model = "models/zerochain/props_pumpkinnight/zpn_partypopper.mdl",
    model_skin = 1,
    model_fov = 13,
    price = 200,
    amount = 1,
    ranks = {
        ["superadmin"] = true,
        ["VIP"] = true,
    },
    permanent = true,
})

AddItem({
    type = "type_entity",
    class = "zpn_slapper_default",
    name = "Slapper - Bounce",
    desc = "Makes the victim bounce!",
    model = "models/zerochain/props_pumpkinnight/zpn_slapper.mdl",
    model_fov = 15,
    model_skin = 0,
    price = 25,
    permanent = false,
})

AddItem({
    type = "type_entity",
    class = "zpn_slapper_fire",
    name = "Slapper - Fire",
    desc = "Sets the victim on fire!",
    model = "models/zerochain/props_pumpkinnight/zpn_slapper.mdl",
    model_fov = 15,
    model_skin = 2,
    price = 100,
    permanent = false,
})

for k,v in pairs(zpn.config.Masks) do
	AddItem({
		type = "type_lua",
		name = v.name,
		desc = v.desc,
		model = v.mdl,
		model_angle = Angle(0,0,0),
		model_fov = 18,
		price = v.price,
		lua = function(ply)
			zpn.Mask.Equipt(ply,k, true)
		end,

	})
end

