-- oink.industries
-- lua source: addons/mutiny/lua/zgo2/sh_zgo2_config_mule.lua
zgo2 = zgo2 or {}
zgo2.config = zgo2.config or {}
zgo2.config.Mules = {}

local function AddMule(data) return table.insert(zgo2.config.Mules,data) end

AddMule({

	name = "Fernando",

	cost = 3,

	spillage = 10,

	speed = 1,

	img = Material("materials/zerochain/zgo2/mules/Fernando.png", "noclamp smooth"),

})

AddMule({
	name = "Emilia",
	cost = 10,
	spillage = 10,
	speed = 5,
	img = Material("materials/zerochain/zgo2/mules/Emilia.png", "noclamp smooth")
})

AddMule({
	name = "Frank",
	cost = 20,
	spillage = 1,
	speed = 5,
	img = Material("materials/zerochain/zgo2/mules/Frank.png", "noclamp smooth")
})

AddMule({
	name = "High Tony",
	cost = 6,
	spillage = 5,
	speed = 1,
	img = Material("materials/zerochain/zgo2/mules/Tony.png", "noclamp smooth")
})

if zgo2.config.Marketplace.DisableMules then
	zgo2.config.Mules[ 6666 ] = {
		name = "Generic",
		cost = 0,
		spillage = 0,
		speed = 15,
	}
end

