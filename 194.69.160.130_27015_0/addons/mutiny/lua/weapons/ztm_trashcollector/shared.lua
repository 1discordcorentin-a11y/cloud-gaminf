-- oink.industries
-- lua source: addons/mutiny/lua/weapons/ztm_trashcollector/shared.lua
include("ztrashman/sh_ztm_config.lua")
SWEP.PrintName = "Trash Collector"
SWEP.Author = "ZeroChain"
SWEP.Instructions = "LMB - Blow Leafs | RMB - Collect Trash | MMB - Drop Trashbag"
SWEP.Contact = "https://www.gmodstore.com/users/ZeroChain"
SWEP.Purpose = "Used to collect trash."
SWEP.AdminSpawnable = true
SWEP.Spawnable = true
SWEP.ViewModelFOV = 100

SWEP.ViewModel = "models/zerochain/props_trashman/ztm_trashcollector_vm.mdl"
SWEP.WorldModel =  "models/zerochain/props_trashman/ztm_trashcollector.mdl"

SWEP.AutoSwitchTo = false
SWEP.AutoSwitchFrom = false
SWEP.Slot = 3
SWEP.SlotPos = 2
SWEP.HoldType = "smg"
SWEP.FiresUnderwater = false
SWEP.Weight = 5
SWEP.DrawCrosshair = true
SWEP.Category = "Zeros Trashman"
SWEP.DrawAmmo = false
SWEP.base = "weapon_base"

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "none"
SWEP.Primary.Recoil = 1
SWEP.Primary.Delay = 0.5

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = true
SWEP.Secondary.Ammo = "none"
SWEP.Secondary.Recoil = 1
SWEP.Secondary.Delay = 0.5

SWEP.UseHands = true

function SWEP:SetupDataTables()

	self:NetworkVar("Int", 0, "Trash")
	self:NetworkVar("Bool", 0, "IsBusy")
	self:NetworkVar("Bool", 1, "IsCollectingTrash")

	self:NetworkVar("Int", 1, "PlayerLevel")
	self:NetworkVar("Float", 2, "PlayerXP")

	self:NetworkVar("Float", 3, "Last_Primary")
	self:NetworkVar("Float", 4, "Last_Secondary")

	if SERVER then
		self:SetTrash(0)
		self:SetIsBusy(false)
		self:SetIsCollectingTrash(false)
		self:SetPlayerLevel(1)
		self:SetPlayerXP(0)

		self:SetLast_Primary(0)
		self:SetLast_Secondary(0)
	end
end

