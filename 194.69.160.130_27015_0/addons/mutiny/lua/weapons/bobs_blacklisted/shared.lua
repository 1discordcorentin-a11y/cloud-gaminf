-- oink.industries
-- lua source: addons/mutiny/lua/weapons/bobs_blacklisted/shared.lua

SWEP.Gun = ("bobs_blacklisted")
SWEP.Category				= ""
SWEP.Author				= ""
SWEP.Contact				= ""
SWEP.Purpose				= ""
SWEP.Instructions				= ""
SWEP.MuzzleAttachment			= "1"
SWEP.ShellEjectAttachment			= "2"
SWEP.PrintName				= "you're holding a blacklisted weapon!"
SWEP.Slot				= 2
SWEP.SlotPos				= 1
SWEP.DrawAmmo				= false
SWEP.DrawWeaponInfoBox			= false
SWEP.BounceWeaponIcon   		= 	false
SWEP.DrawCrosshair			= false
SWEP.Weight				= 0
SWEP.AutoSwitchTo			= false
SWEP.AutoSwitchFrom			= true
SWEP.HoldType 				= "normal"

SWEP.SelectiveFire		= false

SWEP.ViewModelFOV			= 70
SWEP.ViewModelFlip			= false
SWEP.ViewModel				= "models/weapons/v_hands.mdl"
SWEP.WorldModel				= "models/weapons/w_suitcase_passenger.mdl"
SWEP.Base				= "bobs_gun_base"
SWEP.Spawnable				= false
SWEP.AdminSpawnable			= false
SWEP.FiresUnderwater = false

SWEP.Primary.Sound			= ("")
SWEP.Primary.RPM			= 1
SWEP.Primary.ClipSize			= 0
SWEP.Primary.DefaultClip		= 0
SWEP.Primary.KickUp				= 0
SWEP.Primary.KickDown			= 0
SWEP.Primary.KickHorizontal		= 0
SWEP.Primary.Automatic			= false
SWEP.Primary.Ammo			= "false"

SWEP.Secondary.IronFOV			= 0

SWEP.data 				= {}
SWEP.data.ironsights			= 1

SWEP.Primary.NumShots	= 0
SWEP.Primary.Damage		= 0
SWEP.Primary.Spread		= 0
SWEP.Primary.IronAccuracy = 0

SWEP.IronSightsPos = Vector(0,0,0)
SWEP.IronSightsAng = Vector(0, 0, 0)
SWEP.SightsPos = Vector(0,0,0)
SWEP.SightsAng = Vector(0, 0, 0)
SWEP.RunSightsPos = Vector (0,0,0)
SWEP.RunSightsAng = Vector (0,0,0)

SWEP.BlackListed = true

function SWEP:PrimaryAttack()
self.Owner:PrintMessage(HUD_PRINTCENTER, "THIS WEAPON HAS BEEN BLACKLISTED")
end
function SWEP:SecondaryAttack()
self.Owner:PrintMessage(HUD_PRINTCENTER, "THIS WEAPON HAS BEEN BLACKLISTED")
end

function SWEP:Think()
end
