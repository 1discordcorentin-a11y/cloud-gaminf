-- oink.industries
-- lua source: addons/mutiny_vanguard_case/lua/weapons/m9k_xm1014/shared.lua
SWEP.Gun = ("m9k_xm1014")
if (GetConVar(SWEP.Gun.."_allowed")) != nil then
	if not (GetConVar(SWEP.Gun.."_allowed"):GetBool()) then SWEP.Base = "bobs_blacklisted" SWEP.PrintName = SWEP.Gun return end
end
SWEP.Category				= "MUTINY Vanguard"
SWEP.Author				= ""
SWEP.Contact				= ""
SWEP.Purpose				= ""
SWEP.Instructions				= ""
SWEP.MuzzleAttachment			= "1"
SWEP.ShellEjectAttachment			= "2"
SWEP.PrintName				= "XM 1014"
SWEP.Slot				= 3
SWEP.SlotPos				= 27
SWEP.DrawAmmo				= true
SWEP.DrawWeaponInfoBox			= false
SWEP.BounceWeaponIcon   		= 	false
SWEP.DrawCrosshair			= true
SWEP.Weight				= 30
SWEP.AutoSwitchTo			= true
SWEP.AutoSwitchFrom			= true
SWEP.HoldType 				= "shotgun"

SWEP.ViewModelFOV			= 70
SWEP.ViewModelFlip			= true
SWEP.ViewModel				= "models/weapons/v_m9k_xm1014.mdl"
SWEP.WorldModel				= "models/weapons/w_m9k_xm1014.mdl"
SWEP.Base 				= "bobs_shotty_base"
SWEP.Spawnable				= true
SWEP.AdminSpawnable			= true

SWEP.Primary.Sound			= Sound("spas_12_shoty.Single")
SWEP.Primary.RPM				= 300
SWEP.Primary.ClipSize			= 8
SWEP.Primary.DefaultClip		= 30
SWEP.Primary.KickUp				= 2
SWEP.Primary.KickDown			= 0.6
SWEP.Primary.KickHorizontal		= 0.8
SWEP.Primary.Automatic			= false
SWEP.Primary.Ammo			= "buckshot"

SWEP.Secondary.IronFOV			= 60
SWEP.ShellTime			= .4

SWEP.data 				= {}
SWEP.data.ironsights			= 1

SWEP.Primary.NumShots	= 10
SWEP.Primary.Damage		= 11
SWEP.Primary.Spread		= .0326
SWEP.Primary.IronAccuracy = .0326

SWEP.IronSightsPos = Vector(2, .394, 1.659)
SWEP.IronSightsAng = Vector(0, 0, 0)
SWEP.SightsPos = Vector(2.02, 2.1, 1.74)
SWEP.SightsAng = Vector(0, 0, 0)
SWEP.RunSightsPos = Vector(-3.116, -3.935, 0.492)
SWEP.RunSightsAng = Vector(-19.894, -47.624, 10.902)

function SWEP:DrawWorldModel()
    local ply = self:GetOwner()

    if IsValid(ply) and ply:IsPlayer() then
        local bone = ply:LookupBone("ValveBiped.Bip01_R_Hand")
        if not bone then return end

        local pos, ang = ply:GetBonePosition(bone)

        ang:RotateAroundAxis(ang:Right(), 0)
        ang:RotateAroundAxis(ang:Up(), 0)
        ang:RotateAroundAxis(ang:Forward(), 180)

        pos = pos + ang:Right() * -1
        pos = pos + ang:Forward() * 6
        pos = pos + ang:Up() * 1

        self:SetRenderOrigin(pos)
        self:SetRenderAngles(ang)
        self:DrawModel()
    else
        self:DrawModel()
    end
end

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

