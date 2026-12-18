-- oink.industries
-- lua source: addons/mutiny/lua/zfruitslicer/sh_zfs_config_main.lua
zfs = zfs or {}
zfs.config = zfs.config or {}

zfs.config.selectedLanguage = "en"

zfs.config.Jobs = {
	[TEAM_ZFRUITSLICER] = true,
}

zfs.config.Theme = 1

zfs.config.FruitcupCreatorBuy = true

zfs.config.DisableSell = false

zfs.config.StartStorage = {}
zfs.config.StartStorage[ZFS_FRUIT_MELON] = 100000
zfs.config.StartStorage[ZFS_FRUIT_BANANA] = 100000
zfs.config.StartStorage[ZFS_FRUIT_STRAWBERRYS] = 100000
zfs.config.StartStorage[ZFS_FRUIT_COCONUT] = 100000
zfs.config.StartStorage[ZFS_FRUIT_KIWI] = 100000
zfs.config.StartStorage[ZFS_FRUIT_LEMON] = 100000
zfs.config.StartStorage[ZFS_FRUIT_POMEGRANATE] = 100000
zfs.config.StartStorage[ZFS_FRUIT_ORANGE] = 100000

zfs.config.Price = {

	Custom = true,

	Minimum = 250,

	Maximum = 10000000,

	FruitMultiplicator = 0.5
}

zfs.config.Health = {

	HealthCap = true,

	MaxHealthCap = 250,
}

zfs.config.Knife = {
	Damage = 0
}

zfs.config.FruitBox = {
	Amount = 10
}

