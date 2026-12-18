-- oink.industries
-- lua source: addons/mutiny/lua/weapons/weapon_held_fish/shared.lua
SWEP.PrintName = "Caught Fish"
SWEP.Author = ""
SWEP.Purpose = ""
SWEP.Category = "Fishing"

SWEP.Spawnable = false
SWEP.AdminOnly = false

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "none"

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"

SWEP.Weight = 5
SWEP.AutoSwitchTo = false
SWEP.AutoSwitchFrom = false

SWEP.Slot = 1
SWEP.SlotPos = 2
SWEP.DrawAmmo = false
SWEP.DrawCrosshair = false

SWEP.ViewModel = ""
SWEP.WorldModel = "models/tsbb/fishes/goldfish.mdl"
SWEP.UseHands = false
SWEP.HoldType = "melee"

SWEP.ViewModelFlip = false
SWEP.ViewModelFOV = 54

function SWEP:SetupDataTables()
	self:NetworkVar("String", 0, "HeldFishModel")
	self:NetworkVar("String", 1, "HeldFishName")
	self:NetworkVar("String", 2, "HeldFishRarity")
	self:NetworkVar("Float", 0, "HeldFishWeight")
	self:NetworkVar("Float", 1, "HeldFishScale")
end

function SWEP:Initialize()
	self:SetHoldType(self.HoldType)
end

function SWEP:Deploy()
	self:SetHoldType(self.HoldType)
	return true
end

function SWEP:Holster()
	if SERVER then
		timer.Simple(0, function()
			if IsValid(self) then
				self:Remove()
			end
		end)
	end
	return true
end

function SWEP:PrimaryAttack()
	self:SetNextPrimaryFire(CurTime() + 1)
end

function SWEP:SecondaryAttack()
	self:SetNextSecondaryFire(CurTime() + 1)
end

function SWEP:Reload()
end

