-- oink.industries
-- lua source: addons/mutiny_vanguard_case/lua/weapons/ryry_m9k_ak12/shared.lua
SWEP.Gun = ("ryry_m9k_ak12")
SWEP.Category				= "MUTINY Vanguard"
SWEP.Author					= ""
SWEP.Contact				= ""
SWEP.Purpose				= ""
SWEP.Instructions			= ""
SWEP.PrintName				= "AK-12"
SWEP.Slot					= 2
SWEP.SlotPos				= 101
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
SWEP.ViewModel				= "models/weapons/v_ryryak12.mdl"
SWEP.WorldModel				= "models/weapons/w_smg1.mdl"
SWEP.ShowWorldModel			= false
SWEP.Base					= "bobs_gun_base"
SWEP.Spawnable				= true
SWEP.AdminSpawnable			= true
SWEP.FiresUnderwater 		= true

SWEP.Primary.Sound				= Sound("ryak.single")
SWEP.Primary.RPM				= 700
SWEP.Primary.ClipSize			= 32
SWEP.Primary.DefaultClip		= 64
SWEP.Primary.KickUp				= 0.4
SWEP.Primary.KickDown			= 0.4
SWEP.Primary.KickHorizontal		= 0.15
SWEP.Primary.Automatic			= true
SWEP.Primary.Ammo			= "smg1"

SWEP.SelectiveFire			= true

SWEP.Secondary.IronFOV			= 60

SWEP.data 				= {}
SWEP.data.ironsights			= 1

SWEP.Primary.Damage		  = 36
SWEP.Primary.Spread		  = .0320
SWEP.Primary.IronAccuracy = .0170

SWEP.SightsPos = Vector(-1.68, -0.489, 0.458)
SWEP.SightsAng = Vector(-0.002, 0.629, 0)
SWEP.RunSightsPos = Vector(4, -8.332, -0.315)
SWEP.RunSightsAng = Vector(0.028, 70, 0)

SWEP.WElements = {
	["ryak12w"] = { type = "Model", model = "models/weapons/w_ryryak12.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "", pos = Vector(1.435, 1.458, 2.799), angle = Angle(-15.285, 0, -180), size = Vector(1.151, 1.151, 1.151), color = Color(255, 255, 255, 255), surpresslightning = false, material = "", skin = 0, bodygroup = {} }
}

