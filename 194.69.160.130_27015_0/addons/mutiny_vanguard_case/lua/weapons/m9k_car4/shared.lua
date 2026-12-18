-- oink.industries
-- lua source: addons/mutiny_vanguard_case/lua/weapons/m9k_car4/shared.lua
SWEP.Gun = ("m9k_car4")
SWEP.Category				= "MUTINY Vanguard"
SWEP.Author				= ""
SWEP.Contact				= ""
SWEP.Purpose				= ""
SWEP.Instructions				= ""
SWEP.PrintName				= "CAR-4"
SWEP.Slot				= 2
SWEP.SlotPos				= 3
SWEP.DrawAmmo				= true
SWEP.DrawWeaponInfoBox		= false
SWEP.BounceWeaponIcon   	= false
SWEP.DrawCrosshair			= true
SWEP.Weight					= 30
SWEP.AutoSwitchTo			= true
SWEP.AutoSwitchFrom			= true
SWEP.HoldType 				= "ar2"

SWEP.ViewModelFOV			= 70
SWEP.ViewModelFlip			= false
SWEP.ViewModel				= "models/weapons/v_rif_car41.mdl"
SWEP.WorldModel				= "models/weapons/w_rif_car41.mdl"
SWEP.ShowWorldModel			= false
SWEP.Base				= "bobs_gun_base"
SWEP.Spawnable				= true
SWEP.AdminSpawnable			= true
SWEP.FiresUnderwater = false

SWEP.Primary.Sound			= Sound("car4_shoot")
SWEP.Primary.RPM			= 700
SWEP.Primary.ClipSize			= 30
SWEP.Primary.DefaultClip		= 60
SWEP.Primary.KickUp				= 0.4
SWEP.Primary.KickDown			= 0.3
SWEP.Primary.KickHorizontal		= 0.3
SWEP.Primary.Automatic			= true
SWEP.Primary.Ammo			= "ar2"

SWEP.SelectiveFire		= true
SWEP.CanBeSilenced		= false

SWEP.Secondary.IronFOV			= 55

SWEP.data 				= {}
SWEP.data.ironsights			= 1

SWEP.Primary.Damage		= 31
SWEP.Primary.Spread		= .016
SWEP.Primary.IronAccuracy = .008

SWEP.SightsPos = Vector(-2.983, -3.422, 0.268)
SWEP.SightsAng = Vector(0, 1.699, 0)
SWEP.RunSightsPos = Vector(1.103, -6.539, -1.377)
SWEP.RunSightsAng = Vector(0, 70, 0)

SWEP.WElements = {
	["model"] = { type = "Model", model = "models/weapons/w_rif_car41.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "", pos = Vector(2.203, 1.019, -0.131), angle = Angle(0, 0, 180), size = Vector(0.5, 0.5, 0.5), color = Color(255, 255, 255, 255), surpresslightning = false, material = "", skin = 0, bodygroup = {} }
}

