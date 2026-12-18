-- oink.industries
-- lua source: addons/mutiny/lua/abt/config.lua

ABT.Config.Types = {
	cluster = {
		enabled = true,
		rarity = "Epic",
		prefix = "Focused",
		crystal = "Focus Crystal",
		color = Color(232, 236, 245),
		name = "Cluster Rounds",
		description = "40% tighter spread, and every back to back hit on the same target deals 2% more damage, up to 10%.",
		spreadMultiplier = 0.6,
		focusWindow = 0.6,
		focusPerStack = 0.02,
		focusMaxStacks = 5
	},
	impact = {
		enabled = true,
		rarity = "Common",
		prefix = "Forceful",
		crystal = "Impact Crystal",
		color = Color(255, 150, 40),
		name = "Impact Rounds",
		description = "Targets are knocked back in the direction of the shot.",
		knockbackStrength = 1150,
		cooldown = 0.35
	},
	stun = {
		enabled = true,
		rarity = "Uncommon",
		prefix = "Dazzling",
		crystal = "Stun Crystal",
		color = Color(255, 214, 0),
		name = "Stun Rounds",
		description = "Hits jolt the target's aim off you.",
		kickAmount = 2.5,
		punchCooldown = 0.3,
		duration = 2
	},
	tracking = {
		enabled = true,
		rarity = "Uncommon",
		prefix = "Tracking",
		crystal = "Tracking Crystal",
		color = Color(0, 220, 230),
		name = "Tracking Rounds",
		description = "Marks anyone near the impact for 5 seconds. You see them through walls and deal 10% more damage to them.",
		scanRadius = 48,
		scanLength = 0.1,
		tagDuration = 5,
		markedBonus = 0.1,
		bubbleColor = Color(255, 255, 255, 50),
		hitColor = Color(52, 152, 219, 50)
	},
	ricochet = {
		enabled = true,
		rarity = "Rare",
		prefix = "Ricochet",
		crystal = "Ricochet Crystal",
		color = Color(96, 140, 196),
		name = "Ricochet Rounds",
		description = "Missed shots bounce once off surfaces at 75% damage, following the angle of impact.",
		ricochetCount = 1,
		damageDropoff = 0.75
	},
	barbed = {
		enabled = true,
		rarity = "Rare",
		prefix = "Barbed",
		crystal = "Barbed Crystal",
		color = Color(225, 35, 55),
		name = "Barbed Rounds",
		description = "Targets bleed for 5 seconds, twice as fast while they keep moving.",
		bleedTime = 5,
		tickInterval = 0.5,
		bleedDamage = {2, 3},
		movingSpeed = 100,
		movingMultiplier = 2
	},
	burrowing = {
		enabled = true,
		rarity = "Epic",
		prefix = "Burrowing",
		crystal = "Burrowing Crystal",
		color = Color(200, 120, 55),
		name = "Burrowing Rounds",
		description = "Every hit plants a charge that detonates a second later for 25% of the hit's damage.",
		delay = {0.8, 1.4},
		damage = {5, 10},
		damageFraction = 0.25,
		maxCharges = 6
	},
	explosive = {
		enabled = true,
		rarity = "Epic",
		prefix = "Explosive",
		crystal = "Explosive Crystal",
		color = Color(255, 92, 30),
		name = "Explosive Rounds",
		description = "Every shot explodes on impact for 20% of its damage, splashing anyone nearby.",
		damage = {3, 8},
		damageFraction = 0.2,
		radius = 64
	},
	cryo = {
		enabled = true,
		rarity = "Legendary",
		prefix = "Frosty",
		crystal = "Frost Crystal",
		color = Color(120, 195, 255),
		name = "Cryogenic Rounds",
		description = "Slows the target down on hit and frosts over their vision.",
		speedMultiplier = 0.65,
		duration = 3
	},
	poisoned = {
		enabled = true,
		rarity = "Legendary",
		prefix = "Venomous",
		crystal = "Venom Crystal",
		color = Color(140, 220, 30),
		name = "Poison-Tipped Rounds",
		description = "Every hit adds a stack of poison, up to 4. Each stack deals 6 damage a second for 6 seconds.",
		poisonTime = 6,
		tickInterval = 0.5,
		damagePerStack = 3,
		maxStacks = 4,
		poisonDamage = {4, 10}
	},
	piercing = {
		enabled = true,
		rarity = "Glitched",
		prefix = "Piercing",
		crystal = "Piercing Crystal",
		color = Color(160, 80, 235),
		name = "Piercing Rounds",
		description = "Shots pass straight through props and doors to hit whoever is behind them, at 80% damage.",
		penetrateDamageMultiplier = 0.8
	},
	homing = {
		enabled = true,
		rarity = "Mythical",
		prefix = "Homing",
		crystal = "Homing Crystal",
		color = Color(255, 60, 150),
		name = "Homing Rounds",
		description = "Shots that narrowly miss a nearby target can bend into them.",
		traceSize = 20,
		traceLength = 450,
		bendChance = 0.6,
		lockColor = Color(155, 89, 182, 150)
	},
	tracer = {
		enabled = false,
		rarity = "Common",
		prefix = "Tracer",
		crystal = "Tracer Crystal",
		color = Color(255, 220, 160),
		name = "Tracer Rounds",
		description = "Lights up the path every shot takes.",
		speed = 3500
	},
	incendiary = {
		enabled = false,
		rarity = "Epic",
		prefix = "Blazing",
		crystal = "Blaze Crystal",
		color = Color(255, 120, 40),
		name = "Incendiary Rounds",
		description = "Sets targets on fire for a short time.",
		duration = 2
	}
}

ABT.Config.RarityOrder = {"Common", "Uncommon", "Rare", "Epic", "Legendary", "Glitched", "Mythical"}

if SERVER then include("abt/sv_config.lua") end

ABT.Config.Materials = {
	StunMask = "https://cdn.mty.gg/cvX6Cs8.png"
}

hook.Run("ABTConfigLoaded")

