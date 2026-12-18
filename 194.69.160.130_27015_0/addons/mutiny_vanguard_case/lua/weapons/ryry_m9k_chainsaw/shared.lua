-- oink.industries
-- lua source: addons/mutiny_vanguard_case/lua/weapons/ryry_m9k_chainsaw/shared.lua
SWEP.Gun = ("ryry_m9k_chainsaw")
SWEP.Category				= "MUTINY Vanguard"
SWEP.Author					= ""
SWEP.Contact				= ""
SWEP.Purpose				= ""
SWEP.Instructions			= ""
SWEP.PrintName				= "Chain SAW"
SWEP.Slot					= 3
SWEP.SlotPos				= 1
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
SWEP.ViewModel				= "models/weapons/v_ryry_chainsaw.mdl"
SWEP.WorldModel				= "models/weapons/w_smg1.mdl"
SWEP.ShowWorldModel			= false
SWEP.Base					= "bobs_gun_base"
SWEP.Spawnable				= true
SWEP.AdminSpawnable			= true
SWEP.FiresUnderwater 		= true

SWEP.Primary.Sound				= Sound("ryrychains.single")
SWEP.Primary.RPM				= 857
SWEP.Primary.ClipSize			= 80
SWEP.Primary.DefaultClip		= 160
SWEP.Primary.KickUp				= 0.48
SWEP.Primary.KickDown			= 0.48
SWEP.Primary.KickHorizontal		= 0.26
SWEP.Primary.Automatic			= true
SWEP.Primary.Ammo			= "ar2"

SWEP.SelectiveFire			= true

SWEP.Secondary.IronFOV			= 60

SWEP.data 				= {}
SWEP.data.ironsights	= 1

SWEP.Primary.Damage		= 30
SWEP.Primary.Spread		= .0450
SWEP.Primary.IronAccuracy = .015

SWEP.SightsPos = Vector(-4.191, 0, -1.612)
SWEP.SightsAng = Vector(7.019, -1.834, 0.351)
SWEP.RunSightsPos = Vector(6.304, -0.921, -2.593)
SWEP.RunSightsAng = Vector(0, 35.504, 0)

SWEP.WElements = {
	["ryrychiansaw"] = { type = "Model", model = "models/weapons/w_kac_chainsawr.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "", pos = Vector(4.553, -0.634, 2.743), angle = Angle(-13.249, 0, 171.511), size = Vector(1.166, 1.166, 1.166), color = Color(255, 255, 255, 255), surpresslightning = false, material = "", skin = 0, bodygroup = {} }
}

