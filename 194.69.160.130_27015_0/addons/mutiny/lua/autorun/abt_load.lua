-- oink.industries
-- lua source: addons/mutiny/lua/autorun/abt_load.lua

include("autorun/threebow_load.lua")

ABT = ABT || {}

ABT.Config = {}
AddCSLuaFile("abt/config.lua")
include("abt/config.lua")

AddCSLuaFile("abt/src/net.lua")
include("abt/src/net.lua")

AddCSLuaFile("abt/src/sh_util.lua")
include("abt/src/sh_util.lua")

include("abt/feedback/sh_feedback.lua")

Threebow.Autoload("abt/src/")
Threebow.Autoload("abt/src/classes/")
Threebow.Autoload("abt/src/bullet_types/")

ABT.Print("Loaded Additional Bullet Types (crystal edition)")

