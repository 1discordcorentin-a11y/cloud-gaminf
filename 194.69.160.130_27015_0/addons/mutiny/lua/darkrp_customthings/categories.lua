-- oink.industries
-- lua source: addons/mutiny/lua/darkrp_customthings/categories.lua
DarkRP.createCategory{
	name = "Raiding Tools",
	categorises = "shipments",
	startExpanded = true,
	color = Color(0, 107, 0, 255),
	canSee = function(ply) return true end,
	sortOrder = 50,
}

DarkRP.createCategory{
	name = "Pistols",
	categorises = "shipments",
	startExpanded = true,
	color = Color(0, 107, 0, 255),
	canSee = function(ply) return true end,
	sortOrder = 100,
}

DarkRP.createCategory{
	name = "Submachine Guns",
	categorises = "shipments",
	startExpanded = true,
	color = Color(0, 107, 0, 255),
	canSee = function(ply) return true end,
	sortOrder = 100,
}

DarkRP.createCategory{
    name = "Lean Production",
    categorises = "entities",
    startExpanded = true,
    color = Color(17, 85, 153, 255),
    canSee = function(ply) return true end,
    sortOrder = 0
}

DarkRP.createCategory{
    name = "Nuclear",
    categorises = "entities",
    startExpanded = true,
    color = Color(95, 200, 95, 255),
    canSee = function(ply) return TEAM_NUCLEAR and ply:Team() == TEAM_NUCLEAR end,
    sortOrder = 1
}

DarkRP.createCategory{
    name = "Casino",
    categorises = "entities",
    startExpanded = true,
    color = Color(17, 85, 153, 255),
    canSee = function(ply) return true end,
    sortOrder = 0
}

DarkRP.createCategory{
    name = "Gun Dealer Tools",
    categorises = "entities",
    startExpanded = true,
    color = Color(255, 140, 0, 255),
    canSee = function(ply) return true end,
    sortOrder = 0
}

DarkRP.createCategory{
    name = "MDMA",
    categorises = "entities",
    startExpanded = true,
    color = Color(17, 85, 153, 255),
    canSee = function(ply) return true end,
    sortOrder = 0
}

DarkRP.createCategory {
	name = "Wizardry",
	categorises = "entities",
	startExpanded = true,
	color = Color(180, 57, 237),
	canSee = function(ply) return true end,
	sortOrder = 25
}

DarkRP.createCategory{
    name = "Weapon Factory",
    categorises = "entities",
    startExpanded = true,
    color = Color(17, 85, 153, 255),
    canSee = function(ply) return true end,
    sortOrder = 0
}

DarkRP.createCategory{
    name = "Hobo",
    categorises = "entities",
    startExpanded = true,
    color = Color(17, 85, 153, 255),
    canSee = function(ply) return true end,
    sortOrder = 0
}

DarkRP.createCategory{
    name = "Music",
    categorises = "entities",
    startExpanded = true,
    color = Color(17, 85, 153, 255),
    canSee = function(ply) return true end,
    sortOrder = 0
}

DarkRP.createCategory{
    name = "Trashman",
    categorises = "entities",
    startExpanded = true,
    color = Color(165,42,42,255),
    canSee = function(ply) return true end,
    sortOrder = 0
}

DarkRP.createCategory{
	name = "Assault Rifles",
	categorises = "shipments",
	startExpanded = true,
	color = Color(0, 107, 0, 255),
	canSee = function(ply) return true end,
	sortOrder = 100,
}

DarkRP.createCategory{
	name = "Shotguns",
	categorises = "shipments",
	startExpanded = true,
	color = Color(0, 107, 0, 255),
	canSee = function(ply) return true end,
	sortOrder = 100,
}

DarkRP.createCategory{
	name = "Specials",
	categorises = "shipments",
	startExpanded = true,
	color = Color(0, 107, 0, 255),
	canSee = function(ply) return true end,
	sortOrder = 100,
}

DarkRP.createCategory{
	name = "Sniper Rifles",
	categorises = "shipments",
	startExpanded = true,
	color = Color(0, 107, 0, 255),
	canSee = function(ply) return true end,
	sortOrder = 100,
}

DarkRP.createCategory{
	name = "Light Machine Guns",
	categorises = "shipments",
	startExpanded = true,
	color = Color(0, 107, 0, 255),
	canSee = function(ply) return true end,
	sortOrder = 100,
}

DarkRP.createCategory{
	name = "Special Rounds",
	categorises = "entities",
	startExpanded = true,
	color = Color(0, 107, 0, 255),
	canSee = function(ply) return table.HasValue({TEAM_GUN, TEAM_HEAVYGUN, TEAM_BMD}, ply:Team()) end,
	sortOrder = 1,
}

DarkRP.createCategory{
	name = "Fast Food",
	categorises = "entities",
	startExpanded = true,
	color = Color(0, 107, 0, 255),
	canSee = function(ply) return table.HasValue({TEAM_CHEF}, ply:Team()) end,
	sortOrder = 10,
}

DarkRP.createCategory{
	name = "Tickets",
	categorises = "entities",
	startExpanded = true,
	color = Color(0, 107, 0, 255),
	sortOrder = 1,
}

DarkRP.createCategory{
	name = "Gun Shelves",
	categorises = "entities",
	startExpanded = true,
	color = Color(0, 107, 0, 255),
	sortOrder = 0,
}

DarkRP.createCategory{
	name = "Printers",
	categorises = "entities",
	startExpanded = true,
	color = Color(0, 107, 0, 255),
	sortOrder = 1,
}

DarkRP.createCategory{
	name = "Meth",
	categorises = "entities",
	startExpanded = true,
	color = Color(0, 107, 0, 255),
	canSee = function(ply) return table.HasValue({TEAM_CHEF}, ply:Team()) end,
	sortOrder = 10,
}

DarkRP.createCategory{
	name = "Security System",
	categorises = "entities",
	startExpanded = true,
	color = Color(0, 107, 0, 255),
	sortOrder = 5,
}

DarkRP.createCategory{
	name = "Miscellaneous",
	categorises = "entities",
	startExpanded = true,
	color = Color(0, 107, 0, 255),
	sortOrder = 10,
}

DarkRP.createCategory{
	name = "Gun Dealer",
	categorises = "entities",
	startExpanded = true,
	color = Color(0, 107, 0, 255),
	sortOrder = 1,
}

DarkRP.createCategory{
	name = "Ammo Kit",
	categorises = "entities",
	startExpanded = true,
	color = Color(0, 107, 0, 255),
	sortOrder = 1,
}

DarkRP.createCategory{
   name = "Dealer",
   categorises = "jobs",
   startExpanded = false,
   color = Color(255, 237, 94),
   canSee = function(ply) return true end,
   sortOrder = 0,
}

DarkRP.createCategory{
   name = "Custom Jobs",
   categorises = "jobs",
   startExpanded = false,
   color = Color(255, 0, 0),
   canSee = function(ply) return true end,
   sortOrder = 255,
}

DarkRP.createCategory{
	name = "Independent",
	categorises = "jobs",
	startExpanded = false,
	color = Color(255, 0, 0),
	canSee = function(ply) return true end,
	sortOrder = 104,
 }

DarkRP.createCategory{
	name = "Security system tools",
	categorises = "weapons",
	startExpanded = true,
	color = Color(210, 60, 50, 255),
	canSee = function(ply) return true end,
	sortOrder = 100,
}

DarkRP.createCategory{
	name = "Drugs",
	categorises = "entities",
	startExpanded = true,
	color = Color(210, 60, 50, 255),
	canSee = function(ply) return true end,
	sortOrder = 0,
}

DarkRP.createCategory{
	name = "Security systems",
	categorises = "entities",
	startExpanded = true,
	color = Color(210, 60, 50, 255),
	canSee = function(ply) return true end,
	sortOrder = 100,
}

DarkRP.createCategory{
		name = "Bot Equipment",
		categorises = "entities",
		startExpanded = true,
		color = Color(111, 150, 97, 255),
		canSee = function(ply) return true end,
		sortOrder = 0
	}

