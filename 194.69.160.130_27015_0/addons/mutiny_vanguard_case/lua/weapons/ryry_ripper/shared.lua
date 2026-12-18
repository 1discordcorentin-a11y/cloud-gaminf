-- oink.industries
-- lua source: addons/mutiny_vanguard_case/lua/weapons/ryry_ripper/shared.lua
SWEP.Gun = ("ryry_ripper")
SWEP.Category				= "MUTINY Vanguard"
SWEP.Author					= ""
SWEP.Contact				= ""
SWEP.Purpose				= ""
SWEP.Instructions			= ""
SWEP.PrintName				= "Ripper"
SWEP.Slot					= 2
SWEP.SlotPos				= 101
SWEP.DrawAmmo				= true
SWEP.DrawWeaponInfoBox		= false
SWEP.BounceWeaponIcon   	= false
SWEP.DrawCrosshair			= true
SWEP.Weight					= 30
SWEP.AutoSwitchTo			= true
SWEP.AutoSwitchFrom			= true
SWEP.HoldType 				= "smg"

SWEP.ViewModelFOV			= 70
SWEP.ViewModelFlip			= false
SWEP.ViewModel				= "models/weapons/v_ryr_rip.mdl"
SWEP.WorldModel				= "models/weapons/w_smg1.mdl"
SWEP.ShowWorldModel			= false
SWEP.Base					= "bobs_gun_base"
SWEP.Spawnable				= true
SWEP.AdminSpawnable			= true
SWEP.FiresUnderwater 		= false

SWEP.Primary.Sound				= Sound("codghoripper.single")
SWEP.Primary.RPM				= 900
SWEP.Primary.ClipSize			= 35
SWEP.Primary.DefaultClip		= 70
SWEP.Primary.KickUp				= 0.17
SWEP.Primary.KickDown			= 0.17
SWEP.Primary.KickHorizontal		= 0.1
SWEP.Primary.Automatic			= true
SWEP.Primary.Ammo			= "smg1"

SWEP.SelectiveFire			= true

SWEP.Secondary.IronFOV			= 60

SWEP.data 				= {}
SWEP.data.ironsights			= 1

SWEP.Primary.Damage		  = 26
SWEP.Primary.Spread		  = .0320
SWEP.Primary.IronAccuracy = .010

SWEP.SightsPos = Vector(-2.34, -3.642, 0.579)
SWEP.SightsAng = Vector(-0.565, -0.005, 0)
SWEP.RunSightsPos = Vector(1.016, -8.799, 0.277)
SWEP.RunSightsAng = Vector(0, 70, 0)

SWEP.WElements = {
	["ryryripw"] = { type = "Model", model = "models/weapons/w_ryr_rip.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "", pos = Vector(-4.364, -0.797, 5.183), angle = Angle(-18.396, -14.643, -180), size = Vector(1.016, 1.016, 1.016), color = Color(255, 255, 255, 255), surpresslightning = false, material = "", skin = 0, bodygroup = {} }
}

