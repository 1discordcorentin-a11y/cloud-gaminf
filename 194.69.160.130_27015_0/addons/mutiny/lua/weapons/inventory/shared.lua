-- oink.industries
-- lua source: addons/mutiny/lua/weapons/inventory/shared.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs

local PlyGetEyeTrace = PlyMeta.GetEyeTrace
local PlyConCommand = PlyMeta.ConCommand

SWEP.PrintName = "Inventory"
SWEP.Instructions = "Primary Fire: Pickup Item\nSecondary Fire: Open Inventory"
SWEP.Base = "weapon_base"
SWEP.Author = "sleeppyy"
SWEP.Category = "Xenin"

SWEP.WorldModel = ""
SWEP.ViewModel = "models/weapons/c_arms.mdl"

SWEP.UseHands = false
SWEP.Spawnable = false

SWEP.ViewModelFOV = 50
SWEP.ViewModelFlip = false

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = 0
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "none"

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = 0
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"

function SWEP:Initialize()
  self:SetHoldType("normal")
end

function SWEP:PrimaryAttack()
  if CLIENT then return end

  if SERVER then
    self.Owner:XeninInventory():Pickup(self.Owner:GetEyeTrace().Entity)
  end
end

function SWEP:SecondaryAttack()
  if SERVER then return end

  self.Owner:ConCommand("inventory")
end

