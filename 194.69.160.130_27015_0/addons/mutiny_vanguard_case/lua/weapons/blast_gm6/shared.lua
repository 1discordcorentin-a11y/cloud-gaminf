-- oink.industries
-- lua source: addons/mutiny_vanguard_case/lua/weapons/blast_gm6/shared.lua
SWEP.Gun = ("blast_gm6")
SWEP.Category				= "MUTINY Vanguard"
SWEP.Author				= ""
SWEP.Contact				= ""
SWEP.Purpose				= ""
SWEP.Instructions				= ""
SWEP.MuzzleAttachment			= "1"
SWEP.ShellEjectAttachment		= "2"
SWEP.PrintName				= "Gepard GM6 Lynx"
SWEP.Slot					= 1
SWEP.SlotPos				= 19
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
SWEP.UseHands 				= true

SWEP.ViewModelFOV			= 60
SWEP.ViewModelFlip			= false
SWEP.ViewModel				= "models/weapons/c_snip_gm6.mdl"
SWEP.WorldModel				= "models/weapons/w_snip_g3sg1.mdl"
SWEP.ShowWorldModel 		= false
SWEP.Base 					= "bobs_scoped_base"
SWEP.Spawnable				= true
SWEP.AdminSpawnable			= true

SWEP.Primary.Sound				= Sound("gm6.Single")
SWEP.Primary.RPM				= 40
SWEP.Primary.ClipSize			= 5
SWEP.Primary.DefaultClip		= 35
SWEP.Primary.KickUp				= 1.8
SWEP.Primary.KickDown			= 1.8
SWEP.Primary.KickHorizontal		= 1.8
SWEP.Primary.Automatic			= false
SWEP.Primary.Ammo			= "SniperPenetratedRound"

SWEP.Secondary.ScopeZoom		= 12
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
SWEP.Primary.Damage		= 128
SWEP.Primary.Spread		= .01
SWEP.Primary.IronAccuracy = .0001

SWEP.SightsPos = Vector(-2.784, -2.675, 0.689)
SWEP.SightsAng = Vector(0, 0, 0)
SWEP.RunSightsPos = Vector(2.813, -2.412, -3.86)
SWEP.RunSightsAng = Vector(-16.885, 54.874, -33.065)

SWEP.WElements = {
	["gm6"] = { type = "Model", model = "models/weapons/w_snip_gm6.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "", pos = Vector(3.555, 0.754, -3.61), angle = Angle(180, 90, -9.905), size = Vector(0.899, 0.899, 0.899), color = Color(255, 255, 255, 255), surpresslightning = false, material = "", skin = 0, bodygroup = {} }
}

