-- oink.industries
-- lua source: addons/mutiny_vanguard_case/lua/weapons/avenger_xr2/shared.lua
SWEP.Gun = ("avenger_xr2")
SWEP.Category				= "MUTINY Vanguard"
SWEP.Author				= "Paulchartres"
SWEP.Contact				= ""
SWEP.Purpose				= ""
SWEP.Instructions				= "Left click to shoot. Right click to aim. Use + Right click for silencer."
SWEP.PrintName				= "Avenger XR2"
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
SWEP.ViewModelFlip			= true
SWEP.ViewModel				= "models/weapons/v_pew_axr2.mdl"
SWEP.WorldModel				= "models/weapons/w_smg1.mdl"
SWEP.ShowWorldModel			= false
SWEP.Base				= "bobs_gun_base"
SWEP.Spawnable				= true
SWEP.AdminSpawnable			= true
SWEP.FiresUnderwater = false

SWEP.Primary.Sound			= Sound("avenger_xr2_shoot")
SWEP.Primary.SilencedSound 	= Sound("avenger_xr2_silent")
SWEP.Primary.RPM			= 750
SWEP.Primary.ClipSize			= 30
SWEP.Primary.DefaultClip		= 60
SWEP.Primary.KickUp				= 0.4
SWEP.Primary.KickDown			= 0.3
SWEP.Primary.KickHorizontal		= 0.3
SWEP.Primary.Automatic			= true
SWEP.Primary.Ammo			= "ar2"

SWEP.SelectiveFire		= true
SWEP.CanBeSilenced		= true

SWEP.Secondary.IronFOV			= 55

SWEP.data 				= {}
SWEP.data.ironsights			= 1

SWEP.Primary.Damage		= 33
SWEP.Primary.Spread		= .02
SWEP.Primary.IronAccuracy = .01

SWEP.IronSightsPos = Vector(2.993, -2.05, 0.68)
SWEP.IronSightsAng = Vector(0, 0, 0)
SWEP.SightsPos = Vector (2.993, -2.05, 0.68)
SWEP.SightsAng = Vector (0, 0, 0)
SWEP.RunSightsPos = Vector(-1.19, -4.948, -0.979)
SWEP.RunSightsAng = Vector(-0.005, -56.277, 7.892)

SWEP.WElements = {
	["pew_avgrxr2_model"] = { type = "Model", model = "models/weapons/w_pew_axr2.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "", pos = Vector(0.354, 0, -0.588), angle = Angle(180, 180, 0), size = Vector(0.883, 0.883, 0.883), color = Color(255, 255, 255, 255), surpresslightning = false, material = "", skin = 0, bodygroup = {} }
}

