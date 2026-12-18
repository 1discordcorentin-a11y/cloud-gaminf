-- oink.industries
-- lua source: addons/mutiny/lua/weapons/weapon_armorkit.lua
AddCSLuaFile()

local IsValid = IsValid
local CurTime = CurTime
local math_min = math.min

SWEP.PrintName = "Armor Kit"
SWEP.Author = "Night_Sniper"
SWEP.Purpose = "Charge people's HEV suits with your primary attack, or yours with the secondary."

SWEP.Slot = 5
SWEP.SlotPos = 4

SWEP.Spawnable = true

SWEP.ViewModel = Model("models/weapons/c_medkit.mdl")
SWEP.WorldModel = Model("models/weapons/w_medkit.mdl")
SWEP.ViewModelFOV = 54
SWEP.UseHands = true

SWEP.Primary.ClipSize = 100
SWEP.Primary.DefaultClip = 100
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "none"

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"

SWEP.HealAmount = 20
SWEP.MaxAmmo = 100

local HealSound = Sound("ItemBattery.Touch")
local DenySound = Sound("SuitRecharge.Deny")

function SWEP:Initialize()

    self:SetHoldType("slam")

    if (CLIENT) then return end

    timer.Create("medkit_ammo" .. self:EntIndex(), 1, 0, function()
        if (self:Clip1() < self.MaxAmmo) then
            self:SetClip1(math.min(self:Clip1() + 2, self.MaxAmmo))
        end
    end)

end

function SWEP:PrimaryAttack()

    if (CLIENT) then return end

    if (self.Owner:IsPlayer()) then
        self.Owner:LagCompensation(true)
    end

    local tr = util.TraceLine({
        start = self.Owner:GetShootPos(),
        endpos = self.Owner:GetShootPos() + self.Owner:GetAimVector() * 64,
        filter = self.Owner
    })

    if (self.Owner:IsPlayer()) then
        self.Owner:LagCompensation(false)
    end

    local ent = tr.Entity
    if not IsValid(ent) then return end

    local maxArmor = ent:GetNWInt("MaxArmor", 0)
    local need = self.HealAmount
    if (ent:IsPlayer()) then
        need = math.min(maxArmor - ent:Armor(), self.HealAmount)
    end

    if (IsValid(ent) and self:Clip1() >= need and ent:IsPlayer() and ent:Armor() < maxArmor) then

        self:TakePrimaryAmmo(need)

        ent:SetArmor(math.min(maxArmor, ent:Armor() + need))
        ent:EmitSound(HealSound)

        self:SendWeaponAnim(ACT_VM_PRIMARYATTACK)

        self:SetNextPrimaryFire(CurTime() + self:SequenceDuration() + 0.5)
        self.Owner:SetAnimation(PLAYER_ATTACK1)

        timer.Create("weapon_idle" .. self:EntIndex(), self:SequenceDuration(), 1, function()
            if (IsValid(self)) then
                self:SendWeaponAnim(ACT_VM_IDLE)
            end
        end)

    else

        self.Owner:EmitSound(DenySound)
        self:SetNextPrimaryFire(CurTime() + 1)

    end

end

function SWEP:SecondaryAttack()

    if (CLIENT) then return end

    local ent = self.Owner

    local maxArmor = ent:GetNWInt("MaxArmor", 0)
    local need = self.HealAmount
    if (IsValid(ent)) then
        need = math.min(maxArmor - ent:Armor(), self.HealAmount)
    end

    if (IsValid(ent) and self:Clip1() >= need and ent:Armor() < maxArmor) then

        self:TakePrimaryAmmo(need)

        ent:SetArmor(math.min(maxArmor, ent:Armor() + need))
        ent:EmitSound(HealSound)

        self:SendWeaponAnim(ACT_VM_PRIMARYATTACK)

        self:SetNextSecondaryFire(CurTime() + self:SequenceDuration() + 0.5)
        self.Owner:SetAnimation(PLAYER_ATTACK1)

        timer.Create("weapon_idle" .. self:EntIndex(), self:SequenceDuration(), 1, function()
            if (IsValid(self)) then
                self:SendWeaponAnim(ACT_VM_IDLE)
            end
        end)

    else

        ent:EmitSound(DenySound)
        self:SetNextSecondaryFire(CurTime() + 1)

    end

end

function SWEP:OnRemove()

    timer.Stop("medkit_ammo" .. self:EntIndex())
    timer.Stop("weapon_idle" .. self:EntIndex())

end

function SWEP:Holster()

    timer.Stop("weapon_idle" .. self:EntIndex())

    return true

end

function SWEP:CustomAmmoDisplay()

    self.AmmoDisplay = self.AmmoDisplay or {}
    self.AmmoDisplay.Draw = true
    self.AmmoDisplay.PrimaryClip = self:Clip1()

    return self.AmmoDisplay

end

