-- oink.industries
-- lua source: addons/mutiny/lua/weapons/zgo2_joint/shared.lua
SWEP.PrintName = "Joint"
SWEP.Author = "ZeroChain"
SWEP.Instructions = "Hold LMB: Smoke Weed | Reload: Delete Joint | MMB: Drop / Share"
SWEP.Contact = "https://www.gmodstore.com/users/76561198013322242"
SWEP.Purpose = "Used to smoke weed."
SWEP.IconLetter	= "V"

SWEP.AutomaticFrameAdvance = true

SWEP.AdminSpawnable = false
SWEP.Spawnable = false

SWEP.ViewModelFOV = 90
SWEP.UseHands = true
SWEP.ViewModel = "models/zerochain/props_growop2/zgo2_joint_vm.mdl"
SWEP.WorldModel = "models/zerochain/props_growop2/zgo2_joint_wm.mdl"

SWEP.AutoSwitchTo = true
SWEP.AutoSwitchFrom = false
SWEP.Slot = 3
SWEP.SlotPos = 1
SWEP.HoldType = "slam"
SWEP.FiresUnderwater = false
SWEP.Weight = 5
SWEP.DrawCrosshair = true
SWEP.Category = "Zeros GrowOP"
SWEP.DrawAmmo = false
SWEP.base = "weapon_base"

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "none"
SWEP.Primary.Recoil = 1
SWEP.Primary.Delay = 1

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"
SWEP.Secondary.Recoil = 1
SWEP.Secondary.Delay = 1

function SWEP:SetupDataTables()
    self:NetworkVar("Int", 1, "WeedID")
    self:NetworkVar("Int", 2, "WeedTHC")
    self:NetworkVar("Int", 3, "WeedAmount")
    self:NetworkVar("Bool", 0, "IsBusy")
    self:NetworkVar("Bool", 2, "IsBurning")
    self:NetworkVar("Bool", 3, "IsSmoking")

    if (SERVER) then
        self:SetWeedID(-1)
        self:SetWeedTHC(-1)
        self:SetWeedAmount(0)

        self:SetIsBurning(false)
        self:SetIsBusy(false)
        self:SetIsSmoking(false)
    end
end

