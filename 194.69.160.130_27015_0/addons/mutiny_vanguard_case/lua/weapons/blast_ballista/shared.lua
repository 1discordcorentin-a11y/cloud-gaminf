-- oink.industries
-- lua source: addons/mutiny_vanguard_case/lua/weapons/blast_ballista/shared.lua
SWEP.Gun = ("blast_ballista")
SWEP.Category				= "MUTINY Vanguard"
SWEP.Author				= ""
SWEP.Contact				= ""
SWEP.Purpose				= ""
SWEP.Instructions				= ""
SWEP.MuzzleAttachment			= "1"
SWEP.ShellEjectAttachment		= "2"
SWEP.PrintName				= "FN Ballista"
SWEP.Slot					= 1
SWEP.SlotPos				= 3
SWEP.DrawAmmo				= true
SWEP.DrawWeaponInfoBox			= false
SWEP.BounceWeaponIcon   		= false
SWEP.DrawCrosshair			= false
SWEP.XHair				= false
SWEP.Weight					= 50
SWEP.AutoSwitchTo			= true
SWEP.AutoSwitchFrom			= true
SWEP.BoltAction				= true
SWEP.HoldType 				= "ar2"

SWEP.ViewModelFOV			= 70
SWEP.ViewModelFlip			= false
SWEP.ViewModel				= "models/weapons/v_ballista.mdl"
SWEP.WorldModel				= "models/weapons/w_smg1.mdl"
SWEP.ShowWorldModel 			= false
SWEP.Base 				= "bobs_scoped_base"
SWEP.Spawnable				= true
SWEP.AdminSpawnable			= true

SWEP.Primary.Sound			= Sound("ballista.Single")
SWEP.Primary.RPM				= 45
SWEP.Primary.ClipSize			= 10
SWEP.Primary.DefaultClip		= 60
SWEP.Primary.KickUp				= 1.1
SWEP.Primary.KickDown			= 1.1
SWEP.Primary.KickHorizontal		= 1
SWEP.Primary.Automatic			= false
SWEP.Primary.Ammo			= "ar2"

SWEP.Secondary.ScopeZoom		= 8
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
SWEP.Primary.Damage		= 112
SWEP.Primary.Spread		= .015
SWEP.Primary.IronAccuracy = .0001

SWEP.SightsPos = Vector(-2.493, -5.777, -0.797)
SWEP.SightsAng = Vector(0.745, 0, 0)
SWEP.RunSightsPos = Vector(0.804, 0.402, 1.004)
SWEP.RunSightsAng = Vector(-16.885, 33.769, 0)

SWEP.WElements = {
	["ballista"] = { type = "Model", model = "models/weapons/w_ballista.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "", pos = Vector(-0.226, 0.423, -1.354), angle = Angle(-5.908, -0.908, 180), size = Vector(0.949, 0.949, 0.949), color = Color(255, 255, 255, 255), surpresslightning = false, material = "", skin = 0, bodygroup = {} }
}

