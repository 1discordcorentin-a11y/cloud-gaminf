-- oink.industries
-- lua source: addons/mutiny/lua/darkrp_modules/mutiny_mining/sh_mutiny_mining_darkrp.lua
TEAM_MINEWORKER = DarkRP.createJob( "Mine Worker", {
	color = Color( 52, 152, 219, 255 ),
	model = "models/player/Eli.mdl",
	description = [[You are a mine worker. Your job is to mine minerals in the darkest mine you can find on the map. Minerals can be crafted or sold for money based on their value.]],
	weapons = { "mutiny_mining_pickaxe" },
	command = "mineworker",
	max = 3,
	salary = 75,
	admin = 0,
	vote = false,
	hasLicense = false,
	category = "Citizens",
} )

DarkRP.createCategory{
	name = "MUTINY Mining Equipment",
	categorises = "weapons",
	startExpanded = true,
	color = Color( 52, 152, 219, 255 ),
	canSee = function(ply) return true end,
	sortOrder = 50,
}

DarkRP.createCategory{
	name = "MUTINY Mining Equipment",
	categorises = "shipments",
	startExpanded = true,
	color = Color( 52, 152, 219, 255 ),
	canSee = function( ply ) return true end,
	sortOrder = 70,
}


