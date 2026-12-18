-- oink.industries
-- lua source: addons/mutiny/lua/weapons/m9k_macj/shared.lua
SWEP.Gun = ("m9k_macj")
if (GetConVar(SWEP.Gun.."_allowed")) != nil then
    if not (GetConVar(SWEP.Gun.."_allowed"):GetBool()) then
        SWEP.Base = "bobs_blacklisted"
        SWEP.PrintName = SWEP.Gun
        return
    end
end

SWEP.Category = "M9K Customs"
SWEP.Author = ""
SWEP.Contact = ""
SWEP.Purpose = ""
SWEP.Instructions = ""
SWEP.MuzzleAttachment = "1"
SWEP.ShellEjectAttachment = "2"
SWEP.PrintName = "MAC-11"
SWEP.Slot = 2
SWEP.SlotPos = 43
SWEP.DrawAmmo = true
SWEP.DrawWeaponInfoBox = false
SWEP.BounceWeaponIcon = false
SWEP.DrawCrosshair = true
SWEP.Weight = 3
SWEP.AutoSwitchTo = true
SWEP.AutoSwitchFrom = true
SWEP.HoldType = "pistol"

SWEP.ViewModelFOV = 75
SWEP.ViewModelFlip = false
SWEP.ViewModel = "models/weapons/v_smg_jac11.mdl"
SWEP.WorldModel = "models/weapons/w_smg_jac11.mdl"
SWEP.Base = "bobs_gun_base"
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.FiresUnderwater = false
SWEP.WorldModelOffset = {
    pos = Vector(-3.98, 1.335, 1.613),
    ang = Angle(0, 0, 180)
}

SWEP.Primary.Sound = "weapons/jac11/mac10-1.wav"
SWEP.Primary.RPM = 1200
SWEP.Primary.ClipSize = 32
SWEP.Primary.DefaultClip = 96
SWEP.Primary.KickUp = 0.425
SWEP.Primary.KickDown = 0.35
SWEP.Primary.KickHorizontal = 0.5
SWEP.Primary.Automatic = true
SWEP.Primary.Ammo = "smg1"

SWEP.Secondary.IronFOV = 60
SWEP.data = {}
SWEP.data.ironsights = 1

SWEP.Primary.NumShots = 1
SWEP.Primary.Damage = 12
SWEP.Primary.Spread = 0.023
SWEP.Primary.IronAccuracy = 0.0125

SWEP.IronSightsPos = Vector(-3.681, 0, 0.6)
SWEP.IronSightsAng = Vector(0.28, 0.019, 0)
SWEP.SightsPos = Vector(-3.681, 0, 0.6)
SWEP.SightsAng = Vector(0.28, 0.019, 0)
SWEP.RunSightsPos = Vector(0, 0, 0)
SWEP.RunSightsAng = Vector(-19.18, -5.982, -11.66)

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

