-- oink.industries
-- lua source: addons/mutiny/lua/weapons/rocketboots/shared.lua
local IsValid = IsValid

SWEP.Author              = "Harry"
SWEP.Contact             = ""
SWEP.Purpose             = "Rocket Boots!"
SWEP.Instructions        = "discord.gg/mutiny"
SWEP.PrintName           = "Rocket Boots"

SWEP.Spawnable                  = true
SWEP.AdminSpawnable             = false

SWEP.ViewModel                  = ""
SWEP.HoldType                   = "normal"

SWEP.Primary.ClipSize           = -1
SWEP.Primary.DefaultClip        = -1
SWEP.Primary.Automatic          = false
SWEP.Primary.Ammo               = "none"

SWEP.Secondary.ClipSize         = -1
SWEP.Secondary.DefaultClip      = -1
SWEP.Secondary.Automatic        = true
SWEP.Secondary.Ammo             = "none"

function SWEP:DrawWorldModel() return false; end

function SWEP:Initialize()
    self:SetWeaponHoldType(self.HoldType)
    return true
end
function SWEP:Holster()
    if SERVER and IsValid(self.Owner) then
        self.Owner:RemoveRocketBoots()
        self.WTRBGrantedTo = nil
       end
       return true
end

function SWEP:OnRemove()
    if SERVER and IsValid(self.WTRBGrantedTo) then
        self.WTRBGrantedTo:RemoveRocketBoots()
        self.WTRBGrantedTo = nil
    end
end

function SWEP:Deploy()
    if SERVER and IsValid(self.Owner) and self.Owner:GetActiveWeapon() == self and not self.Owner:HasRocketBoots() then
        self.Owner:GiveRocketBoots(120)
        self.WTRBGrantedTo = self.Owner
    end
end

function SWEP:Equip()
    if SERVER and IsValid(self.Owner) and self.Owner:GetActiveWeapon() == self and not self.Owner:HasRocketBoots() then
        self.Owner:GiveRocketBoots(120)
        self.WTRBGrantedTo = self.Owner
    end
end
