-- oink.industries
-- lua source: addons/mutiny_vanguard_case/lua/weapons/m9k_svi_infinit/shared.lua
SWEP.Gun = ("m9k_svi_infinit")
if (GetConVar(SWEP.Gun.."_allowed")) != nil then
	if not (GetConVar(SWEP.Gun.."_allowed"):GetBool()) then SWEP.Base = "bobs_blacklisted" SWEP.PrintName = SWEP.Gun return end
end

SWEP.WElements = {
	["m9k_svi_infinit"] = { type = "Model", model = "models/weapons/w_svi_infinit.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "", pos = Vector(0, 0.56, 0), angle = Angle(-0.136, -5.81, 180), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, material = "", skin = 0, bodygroup = {} }
}

SWEP.ShowWorldModel			= false

SWEP.Category				= "MUTINY Vanguard"
SWEP.Author				= ""
SWEP.Contact				= ""
SWEP.Purpose				= ""
SWEP.Instructions				= ""
SWEP.MuzzleAttachment			= "1"
SWEP.ShellEjectAttachment			= "2"
SWEP.PrintName				= "SVI Infinity"
SWEP.Slot				= 1
SWEP.SlotPos				= 44
SWEP.DrawAmmo				= true
SWEP.DrawWeaponInfoBox			= false
SWEP.BounceWeaponIcon   		= 	false
SWEP.DrawCrosshair			= true
SWEP.Weight				= 30
SWEP.AutoSwitchTo			= true
SWEP.AutoSwitchFrom			= true
SWEP.HoldType 				= "pistol"

SWEP.ViewModelFOV			= 90
SWEP.ViewModelFlip			= true
SWEP.ViewModel				= "models/weapons/v_svi_infinit.mdl"
SWEP.WorldModel				= "models/weapons/w_svi_infinit.mdl"
SWEP.Base				= "bobs_gun_base"
SWEP.Spawnable				= true
SWEP.AdminSpawnable			= true
SWEP.FiresUnderwater = false

SWEP.Primary.Sound			= Sound("svi_infinit")
SWEP.Primary.RPM			= 750
SWEP.Primary.ClipSize			= 18
SWEP.Primary.DefaultClip		= 45
SWEP.Primary.KickUp				= 0.3
SWEP.Primary.KickDown			= 0.3
SWEP.Primary.KickHorizontal		= 0.3
SWEP.Primary.Automatic			= false
SWEP.Primary.Ammo			= "pistol"

SWEP.Secondary.IronFOV			= 55

SWEP.data 				= {}
SWEP.data.ironsights			= 1

SWEP.Primary.NumShots	= 1
SWEP.Primary.Damage		= 21
SWEP.Primary.Spread		= .018
SWEP.Primary.IronAccuracy = .009

SWEP.IronSightsPos = Vector(3.269, 0, 1.508)
SWEP.IronSightsAng = Vector(0, 0, 0)
SWEP.SightsPos = Vector(3.269, 0, 1.508)
SWEP.SightsAng = Vector(0, 0, 0)
SWEP.RunSightsPos = Vector(-2.437, -6.748, -5.019)
SWEP.RunSightsAng = Vector(59.777, 0, 0)

if GetConVar("M9KDefaultClip") == nil then
	print("M9KDefaultClip is missing! You may have hit the lua limit!")
else
	if GetConVar("M9KDefaultClip"):GetInt() != -1 then
		SWEP.Primary.DefaultClip = SWEP.Primary.ClipSize * GetConVar("M9KDefaultClip"):GetInt()
	end
end

if GetConVar("M9KUniqueSlots") != nil then
	if not (GetConVar("M9KUniqueSlots"):GetBool()) then
		SWEP.SlotPos = 2
	end
end

