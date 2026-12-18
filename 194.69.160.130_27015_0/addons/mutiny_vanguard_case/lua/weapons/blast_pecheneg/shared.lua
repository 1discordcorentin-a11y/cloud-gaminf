-- oink.industries
-- lua source: addons/mutiny_vanguard_case/lua/weapons/blast_pecheneg/shared.lua
SWEP.Gun = ("blast_pecheneg")
SWEP.Category				= "MUTINY Vanguard"
SWEP.Author					= ""
SWEP.Contact				= ""
SWEP.Purpose				= ""
SWEP.Instructions			= ""
SWEP.PrintName				= "PKP Pecheneg"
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
SWEP.ViewModel				= "models/weapons/v_mach_pecheneg.mdl"
SWEP.WorldModel				= "models/weapons/w_smg1.mdl"
SWEP.ShowWorldModel			= false
SWEP.Base					= "bobs_gun_base"
SWEP.Spawnable				= true
SWEP.AdminSpawnable			= true
SWEP.FiresUnderwater 		= true

SWEP.Primary.Sound				= Sound("pecheneg.single")
SWEP.Primary.RPM				= 700
SWEP.Primary.ClipSize			= 100
SWEP.Primary.DefaultClip		= 200
SWEP.Primary.KickUp				= 0.55
SWEP.Primary.KickDown			= 0.5
SWEP.Primary.KickHorizontal		= 0.4
SWEP.Primary.Automatic			= true
SWEP.Primary.Ammo			= "ar2"

SWEP.SelectiveFire			= true

SWEP.Secondary.IronFOV			= 70

SWEP.data 				= {}
SWEP.data.ironsights	= 1

SWEP.Primary.Damage		= 33
SWEP.Primary.Spread		= .0450
SWEP.Primary.IronAccuracy = .015

SWEP.SightsPos = Vector(-2.664, -4.422, 0.688)
SWEP.SightsAng = Vector(-0.145, 0.009, 0)
SWEP.RunSightsPos = Vector(0.201, 0, 0.402)
SWEP.RunSightsAng = Vector(-7.739, 28.843, 0)

SWEP.WElements = {
	["pecheneg"] = { type = "Model", model = "models/weapons/w_mach_pecheneg.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "", pos = Vector(3.421, 0.704, 0.799), angle = Angle(-7.607, 0.338, 180), size = Vector(1.049, 1.049, 1.049), color = Color(255, 255, 255, 255), surpresslightning = false, material = "", skin = 0, bodygroup = {} }
}

