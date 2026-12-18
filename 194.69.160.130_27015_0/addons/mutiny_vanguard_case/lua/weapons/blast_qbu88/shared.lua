-- oink.industries
-- lua source: addons/mutiny_vanguard_case/lua/weapons/blast_qbu88/shared.lua
SWEP.Gun = ("blast_qbu88")
SWEP.Category				= "MUTINY Vanguard"
SWEP.Author				= ""
SWEP.Contact				= ""
SWEP.Purpose				= ""
SWEP.Instructions				= ""
SWEP.MuzzleAttachment			= "1"
SWEP.ShellEjectAttachment		= "2"
SWEP.PrintName				= "QBU-88"
SWEP.Slot					= 1
SWEP.SlotPos				= 8
SWEP.DrawAmmo				= true
SWEP.DrawWeaponInfoBox			= false
SWEP.BounceWeaponIcon   		= false
SWEP.DrawCrosshair			= false
SWEP.XHair				= false
SWEP.Weight					= 50
SWEP.AutoSwitchTo			= true
SWEP.AutoSwitchFrom			= true
SWEP.BoltAction				= false
SWEP.HoldType 				= "ar2"

SWEP.ViewModelFOV			= 70
SWEP.ViewModelFlip			= false
SWEP.ViewModel				= "models/weapons/v_snip_qbu88.mdl"
SWEP.WorldModel				= "models/weapons/w_smg1.mdl"
SWEP.ShowWorldModel 			= false
SWEP.Base 				= "bobs_scoped_base"
SWEP.Spawnable				= true
SWEP.AdminSpawnable			= true

SWEP.Primary.Sound			= Sound("qbu88.Single")
SWEP.Primary.RPM				= 425
SWEP.Primary.ClipSize			= 12
SWEP.Primary.DefaultClip		= 100
SWEP.Primary.KickUp				= 0.3
SWEP.Primary.KickDown			= 0.3
SWEP.Primary.KickHorizontal		= 0.3
SWEP.Primary.Automatic			= false
SWEP.Primary.Ammo			= "ar2"

SWEP.Secondary.ScopeZoom		= 6
SWEP.Secondary.UseACOG			= false
SWEP.Secondary.UseMilDot		= true
SWEP.Secondary.UseSVD			= false
SWEP.Secondary.UseParabolic		= false
SWEP.Secondary.UseElcan			= false
SWEP.Secondary.UseGreenDuplex	= false
SWEP.Secondary.UseAimpoint		= false
SWEP.Secondary.UseMatador		= false

SWEP.data 				= {}
SWEP.data.ironsights		= 1
SWEP.ScopeScale 			= 0.7
SWEP.ReticleScale 			= 0.6

SWEP.Primary.NumShots	= 1
SWEP.Primary.Damage		= 60
SWEP.Primary.Spread		= .0060
SWEP.Primary.IronAccuracy = .0005

SWEP.SightsPos = Vector(-1.976, -1.665, -0.04)
SWEP.SightsAng = Vector(0, 0.128, 0)
SWEP.RunSightsPos = Vector(2.21, -0.75, 0)
SWEP.RunSightsAng = Vector(-14.07, 41.507, 0)

SWEP.WElements = {
	["qbu88"] = { type = "Model", model = "models/weapons/w_snip_qbu88.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "", pos = Vector(-6.625, 0.165, 1.667), angle = Angle(-8.358, 0, 180), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, material = "", skin = 0, bodygroup = {} }
}

