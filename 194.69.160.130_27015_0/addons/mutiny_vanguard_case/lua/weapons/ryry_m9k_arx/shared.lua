-- oink.industries
-- lua source: addons/mutiny_vanguard_case/lua/weapons/ryry_m9k_arx/shared.lua
SWEP.Gun = ("ryry_m9k_arx")
SWEP.Category				= "MUTINY Vanguard"
SWEP.Author					= ""
SWEP.Contact				= ""
SWEP.Purpose				= ""
SWEP.Instructions			= ""
SWEP.PrintName				= "ARX-160"
SWEP.Slot					= 2
SWEP.SlotPos				= 5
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
SWEP.ViewModel				= "models/weapons/v_codgarx16.mdl"
SWEP.WorldModel				= "models/weapons/w_smg1.mdl"
SWEP.ShowWorldModel			= false
SWEP.Base					= "bobs_gun_base"
SWEP.Spawnable				= true
SWEP.AdminSpawnable			= true
SWEP.FiresUnderwater 		= false

SWEP.Primary.Sound				= Sound("arx160.single")
SWEP.Primary.RPM				= 850
SWEP.Primary.ClipSize			= 30
SWEP.Primary.DefaultClip		= 60
SWEP.Primary.KickUp				= 0.42
SWEP.Primary.KickDown			= 0.42
SWEP.Primary.KickHorizontal		= 0.18
SWEP.Primary.Automatic			= true
SWEP.Primary.Ammo			= "ar2"

SWEP.SelectiveFire			= true

SWEP.Secondary.IronFOV			= 60

SWEP.data 				= {}
SWEP.data.ironsights			= 1

SWEP.Primary.Damage		= 34
SWEP.Primary.Spread		= .0410
SWEP.Primary.IronAccuracy = .008

SWEP.SightsPos = Vector(-2.073, -1.553, 0.319)
SWEP.SightsAng = Vector(-0.047, -0.072, 0)
SWEP.RunSightsPos = Vector(3.525, -9.955, -0.121)
SWEP.RunSightsAng = Vector(0.522, 70, 0)

SWEP.WElements = {
	["ryryghostsarx"] = { type = "Model", model = "models/weapons/w_codgarx16.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "", pos = Vector(-1.152, 0.565, 1.044), angle = Angle(-11.16, 0, -180), size = Vector(1.286, 1.286, 1.286), color = Color(255, 255, 255, 255), surpresslightning = false, material = "", skin = 0, bodygroup = {} }
}

