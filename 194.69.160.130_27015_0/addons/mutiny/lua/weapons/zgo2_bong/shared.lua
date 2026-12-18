-- oink.industries
-- lua source: addons/mutiny/lua/weapons/zgo2_bong/shared.lua
SWEP.PrintName = "Bong"
SWEP.Author = "ZeroChain"
SWEP.Instructions = "Hold LMB: Smoke Weed | RMB: Add Weed | MMB: Drop / Share | Reload: Empty Bong"
SWEP.Purpose = "Used to smoke weed."
SWEP.IconLetter	= "V"

SWEP.AutomaticFrameAdvance = true

SWEP.AdminSpawnable = false
SWEP.Spawnable = false

SWEP.ViewModelFOV = 90
SWEP.UseHands = true
SWEP.ViewModel = "models/zerochain/props_growop2/zgo2_bong02_vm.mdl"
SWEP.WorldModel = "models/zerochain/props_growop2/zgo2_bong02_wm.mdl"

SWEP.AutoSwitchTo = true
SWEP.AutoSwitchFrom = false
SWEP.Slot = 3
SWEP.SlotPos = 1
SWEP.HoldType = "slam"
SWEP.FiresUnderwater = false
SWEP.Weight = 5
SWEP.DrawCrosshair = true
SWEP.Category = "Zeros GrowOP 2"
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

	self:NetworkVar("Int", 3, "BongID")

    self:NetworkVar("Int", 1, "WeedID")
	self:NetworkVar("Int", 2, "WeedAmount")
	self:NetworkVar("Int", 4, "WeedTHC")

    self:NetworkVar("Bool", 0, "IsBusy")
    self:NetworkVar("Bool", 2, "IsBurning")
    self:NetworkVar("Bool", 3, "IsSmoking")

    if (SERVER) then
		self:SetBongID(1)
        self:SetWeedID(0)
		self:SetWeedAmount(0)
		self:SetWeedTHC(0)

        self:SetIsBusy(false)
        self:SetIsBurning(false)
        self:SetIsSmoking(false)
    end
end

function SWEP:GetWeaponWorldModel()
	local BongTypeData = zgo2.Bong.GetTypeData(Bong:GetBongID())
	return BongTypeData.wm
end

function SWEP:GetWeaponViewModel()
	local BongTypeData = zgo2.Bong.GetTypeData(Bong:GetBongID())
	return BongTypeData.vm
end

