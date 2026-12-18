-- oink.industries
-- lua source: addons/mutiny/lua/zfruitslicer/sh_zfs_config_smoothies.lua

zfs = zfs or {}
zfs.config = zfs.config or {}
zfs.config.Smoothies = {}

local function AddSmoothie(data) table.insert(zfs.config.Smoothies,data) end

AddSmoothie({

	Name = "Monster Melon",

	Price = 1500,

	Icon = Material("materials/zfruitslicer/ui/fs_ui_monstermelon.png","smooth"),

	Info = "A Tasty Melon Cup with Rainbows, Sparks and a fruity melon smell.",

	fruitColor = Color(254, 84, 78),

	recipe = {
		[ZFS_FRUIT_MELON] = 3,
	}
})

AddSmoothie({
	Name = "General Banana",
	Price = 1200,
	Icon = Material("materials/zfruitslicer/ui/fs_ui_generalbanana.png","smooth"),
	Info = "A tasty Bananas Smoothie full of Rainbows.",
	fruitColor = Color(255, 223, 126),
	recipe = {
		[ZFS_FRUIT_BANANA] = 5,
	}
})

AddSmoothie({
	Name = "Chianka Cup",
	Price = 2500,
	Icon = Material("materials/zfruitslicer/ui/fs_ui_chikichanga.png","smooth"),
	Info = "A tropical yummi sweet Cup of Hawai.",
	fruitColor = Color(221, 112, 161),
	recipe = {
		[ZFS_FRUIT_BANANA] = 1,
		[ZFS_FRUIT_COCONUT] = 3,
		[ZFS_FRUIT_POMEGRANATE] = 2,
	}
})

AddSmoothie({
	Name = "Super Fruit Cup",
	Price = 5000,
	Icon = Material("materials/zfruitslicer/ui/fs_ui_superfruit.png","smooth"),
	Info = "The Ultimate Vitamin Bomb!",
	fruitColor = Color(140, 119, 219),
	recipe = {
		[ZFS_FRUIT_MELON] = 1,
		[ZFS_FRUIT_BANANA] = 3,
		[ZFS_FRUIT_COCONUT] = 1,
		[ZFS_FRUIT_POMEGRANATE] = 1,
		[ZFS_FRUIT_STRAWBERRYS] = 1,
		[ZFS_FRUIT_KIWI] = 2,
		[ZFS_FRUIT_LEMON] = 1,
		[ZFS_FRUIT_ORANGE] = 2,
		[ZFS_FRUIT_APPLE] = 2
	}
})

AddSmoothie({
	Name = "Strawberry Bomb",
	Price = 3000,
	Icon = Material("materials/zfruitslicer/ui/fs_ui_strawberrybomb.png","smooth"),
	Info = "Taste the blood of your Enemys!",
	fruitColor = Color(174, 36, 56),
	recipe = {
		[ZFS_FRUIT_STRAWBERRYS] = 5,
	}
})

AddSmoothie({
	Name = "Lava Burst Delight",
	Price = 3000,
	Icon = Material("materials/zfruitslicer/ui/fs_ui_lavaburst.png","smooth"),
	Info = "The Power of the Earth combined in a Fruity Delight!",
	fruitColor = Color(255, 119, 0),
	recipe = {
		[ZFS_FRUIT_MELON] = 1,
		[ZFS_FRUIT_BANANA] = 2,
		[ZFS_FRUIT_STRAWBERRYS] = 2,
		[ZFS_FRUIT_APPLE] = 4
	}
})

AddSmoothie({
	Name = "Rouges Vortex",
	Price = 4000,
	Icon = Material("materials/zfruitslicer/ui/fs_ui_fruitrougesvortex.png","smooth"),
	Info = "A Vortex of tasty red fruits!",
	fruitColor = Color(199, 48, 62),
	recipe = {
		[ZFS_FRUIT_MELON] = 1,
		[ZFS_FRUIT_POMEGRANATE] = 5,
		[ZFS_FRUIT_STRAWBERRYS] = 2,
		[ZFS_FRUIT_APPLE] = 3
	}
})


