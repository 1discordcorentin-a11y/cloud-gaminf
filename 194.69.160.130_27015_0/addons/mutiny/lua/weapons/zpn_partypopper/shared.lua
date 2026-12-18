-- oink.industries
-- lua source: addons/mutiny/lua/weapons/zpn_partypopper/shared.lua
SWEP.PrintName = "Party Popper"
SWEP.Author = "ZeroChain"
SWEP.Instructions = "Left click: Fire"
SWEP.Purpose = "An awesome way to celebrate."
SWEP.Contact = "https://www.gmodstore.com/users/ZeroChain"
SWEP.Category = "Zeros PumpkinNight"
SWEP.IconLetter = "V"

SWEP.AutomaticFrameAdvance = true

SWEP.AdminSpawnable = false
SWEP.Spawnable = true

SWEP.ViewModelFOV = 90
SWEP.UseHands = true
SWEP.ViewModel = "models/zerochain/props_pumpkinnight/zpn_partypopper_vm.mdl"
SWEP.WorldModel = "models/zerochain/props_pumpkinnight/zpn_partypopper.mdl"

SWEP.AutoSwitchTo = true
SWEP.AutoSwitchFrom = false
SWEP.Slot = 2
SWEP.SlotPos = 1
SWEP.HoldType = "crossbow"
SWEP.FiresUnderwater = false
SWEP.Weight = 5
SWEP.DrawCrosshair = true
SWEP.DrawAmmo = false
SWEP.Base = "weapon_base"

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

if CLIENT then
	SWEP.WepSelectIcon = surface.GetTextureID("zerochain/zpn/vgui/zpn_swep_partypopper")
	SWEP.BounceWeaponIcon = false
end

function SWEP:GetVariant()
	return MTY_PARTYPOPPER.GetVariant(self:GetClass()) or MTY_PARTYPOPPER.Variants["zpn_partypopper"]
end

function SWEP:TimerName(id)
	return "mty_partypopper_" .. id .. "_" .. self:EntIndex()
end

function SWEP:SetupDataTables()
	self:NetworkVar("Bool", 0, "Busy")

	if SERVER then
		self:SetBusy(false)
	end
end

