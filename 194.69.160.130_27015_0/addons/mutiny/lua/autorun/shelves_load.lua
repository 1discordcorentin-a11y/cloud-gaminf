-- oink.industries
-- lua source: addons/mutiny/lua/autorun/shelves_load.lua
print("[EliteShelves] Loading...")

include("autorun/threebow_load.lua")

EliteShelves = {}

EliteShelves.Config = {}
AddCSLuaFile("shelves/config.lua")
include("shelves/config.lua")

AddCSLuaFile("shelves/net.lua")
include("shelves/net.lua")

Threebow.Autoload("shelves/")

print("[EliteShelves] Fully loaded! If you have any issues, feel free to contact us via support ticket on GmodStore.")
