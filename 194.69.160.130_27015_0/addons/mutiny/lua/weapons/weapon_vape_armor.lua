-- oink.industries
-- lua source: addons/mutiny/lua/weapons/weapon_vape_armor.lua

if CLIENT then
	include('weapon_vape/cl_init.lua')
else
	include('weapon_vape/shared.lua')
end

SWEP.PrintName = "Armour Vape"

SWEP.Instructions = "LMB: Rip Fat Clouds\n (Hold and release)\nRMB & Reload: Play Sounds\n\nThis toxic, factory made juice has amazing armour producing abilities."

SWEP.VapeID = 10

SWEP.VapeAccentColor = Vector(0,0,1)
SWEP.VapeTankColor = Vector(0,0,1)


