-- oink.industries
-- lua source: addons/mutiny/lua/zpiz/sh/zpiz_precache.lua
AddCSLuaFile()

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

game.AddParticles("particles/zpizmak_oven_vfx.pcf")
PrecacheParticleSystem("zpizmak_oven_main")

