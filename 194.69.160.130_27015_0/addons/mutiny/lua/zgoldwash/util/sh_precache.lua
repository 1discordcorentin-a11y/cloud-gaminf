-- oink.industries
-- lua source: addons/mutiny/lua/zgoldwash/util/sh_precache.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

game.AddParticles("particles/zgw_goldwasher.pcf")
PrecacheParticleSystem("zgw_watersource")
PrecacheParticleSystem("zgw_waterflow01")
PrecacheParticleSystem("zgw_waterflow02")
PrecacheParticleSystem("zgw_waterflow04")
PrecacheParticleSystem("zgw_waterflow03")
PrecacheParticleSystem("zgw_waterflow03_dirty")
PrecacheParticleSystem("zgw_waterflow03_long")
PrecacheParticleSystem("zgw_waterflow03_dirty_long")
PrecacheParticleSystem("zgw_dirt_explo")
PrecacheParticleSystem("zgw_gold")
PrecacheParticleSystem("zgw_dirt_disolve")
PrecacheParticleSystem("zgw_dirt_rush")
PrecacheParticleSystem("zgw_dirt_fill")
PrecacheParticleSystem("zgw_dirt_wash")
PrecacheParticleSystem("zgw_water_wash")
game.AddParticles("particles/zgw_lantern.pcf")
PrecacheParticleSystem("zgw_fire")
game.AddParticles("particles/zgw_selling.pcf")
PrecacheParticleSystem("zgw_sell")

