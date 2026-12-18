-- oink.industries
-- lua source: addons/mutiny/lua/zfruitslicer/util/sh_precache.lua

AddCSLuaFile()

util.PrecacheModel("models/zerochain/fruitslicerjob/fs_shop_glass.mdl")
util.PrecacheModel("models/zerochain/fruitslicerjob/fs_fruitpile.mdl")
util.PrecacheModel("models/zerochain/fruitslicerjob/fs_wheel.mdl")

game.AddParticles( "particles/zfruitslicer_sell_vfx.pcf")
PrecacheParticleSystem( "zfs_sell_effect" )
PrecacheParticleSystem( "zfs_shop_trail" )

game.AddParticles( "particles/zfruitslicer_frezze_vfx.pcf")
PrecacheParticleSystem( "zfs_frozen_effect" )

game.AddParticles( "particles/zfruitslicer_benefits_effects.pcf")
PrecacheParticleSystem( "zfs_money_effect" )
PrecacheParticleSystem( "zfs_energetic" )
PrecacheParticleSystem( "zfs_health_effect" )
PrecacheParticleSystem( "zfs_ghost_effect" )

game.AddParticles( "particles/zfruitslicer_sweetener_vfx.pcf")
PrecacheParticleSystem( "zfs_sweetener_coffee" )
PrecacheParticleSystem( "zfs_sweetener_milk" )
PrecacheParticleSystem( "zfs_sweetener_chocolate" )

game.AddParticles( "particles/zfruitslicer_melon_vfx.pcf")
PrecacheParticleSystem( "zfs_melon" )

game.AddParticles( "particles/zfruitslicer_banana_vfx.pcf")
PrecacheParticleSystem( "zfs_banana" )

game.AddParticles( "particles/zfruitslicer_coconut_vfx.pcf")
PrecacheParticleSystem( "zfs_coconut" )

game.AddParticles( "particles/zfruitslicer_kiwi_vfx.pcf")
PrecacheParticleSystem( "zfs_kiwi" )

game.AddParticles( "particles/zfruitslicer_strawberry_vfx.pcf")
PrecacheParticleSystem( "zfs_strawberry" )

game.AddParticles( "particles/zfruitslicer_orange_vfx.pcf")
PrecacheParticleSystem( "zfs_orange" )


