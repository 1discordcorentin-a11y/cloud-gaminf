-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/mining/shared/config/mutiny_mining_config_skills.lua
MUTINY_Mining.Skills = MUTINY_Mining.Skills or {}
MUTINY_Mining.Skills["Capacity"] = {
	Name = "Capacity",
	Icon = Material( "materials/craphead_scripts/mining/gui/skills/capacity.png", "noclamp smooth" ),
	Description = "Increase your mining inventory capacity.",
	Levels = {
		[0] = 5000,
		[1] = 10000,
		[2] = 20000,
		[3] = 35000,
		[4] = 50000,
		[5] = 75000,
		[6] = 100000,
		[7] = 150000,
		[8] = 200000,
		[9] = 250000,
		[10] = 350000,
	},
}
MUTINY_Mining.Skills["Extraction"] = {
	Name = "Extraction",
	Icon = Material( "materials/craphead_scripts/mining/gui/skills/extraction.png", "noclamp smooth" ),
	Description = "Increase your mineral quantity per hit.",
	Levels = {
		[0] = { 1, 1 },
		[1] = { 1, 2 },
		[2] = { 3, 4 },
		[3] = { 5, 6 },
		[4] = { 7, 8 },
		[5] = { 9, 10 },
	},
}
MUTINY_Mining.Skills["Experience"] = {
	Name = "Experience",
	Icon = Material( "materials/craphead_scripts/mining/gui/skills/experience.png", "noclamp smooth" ),
	Description = "Increase your experience gain per hit.",
	Levels = {
		[0] = { 2, 5 },
		[1] = { 5, 7 },
		[2] = { 7, 10 },
		[3] = { 10, 15 },
		[4] = { 15, 20 },
		[5] = { 20, 30 },
	},
}
MUTINY_Mining.Skills["Speed"] = {
	Name = "Speed",
	Icon = Material( "materials/craphead_scripts/mining/gui/skills/speed.png", "noclamp smooth" ),
	Description = "Make your pickaxe swing faster.",
	Levels = {
		[0] = 5,
		[1] = 4.6,
		[2] = 4.2,
		[3] = 4,
		[4] = 3,
		[5] = 2,
	},
}
MUTINY_Mining.Skills["Payout"] = {
	Name = "Payout",
	Icon = Material( "materials/craphead_scripts/mining/gui/skills/payout.png", "noclamp smooth" ),
	Description = "Increases how much the NPC pays you for minerals.",
	Levels = {
		[0] = 0,
		[1] = 10,
		[2] = 20,
		[3] = 30,
		[4] = 40,
		[5] = 50,
	},
}

