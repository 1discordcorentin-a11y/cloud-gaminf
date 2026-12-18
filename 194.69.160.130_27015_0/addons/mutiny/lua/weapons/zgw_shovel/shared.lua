-- oink.industries
-- lua source: addons/mutiny/lua/weapons/zgw_shovel/shared.lua
SWEP.PrintName = "Shovel"
SWEP.Author = "Zero"
SWEP.Instructions = ""
SWEP.Contact = ""
SWEP.Purpose = "Used to dig up dirt."
SWEP.AdminSpawnable = false
SWEP.Spawnable = true

SWEP.AutomaticFrameAdvance = true
SWEP.ViewModelFOV = 90
SWEP.ViewModel = "models/zerochain/props_goldwash/zgw_v_shovel.mdl"
SWEP.WorldModel = "models/zerochain/props_goldwash/zgw_w_shovel.mdl"
SWEP.UseHands = true

SWEP.AutoSwitchTo = true
SWEP.AutoSwitchFrom = false
SWEP.Slot = 3
SWEP.SlotPos = 15
SWEP.HoldType = "melee2"
SWEP.FiresUnderwater = true
SWEP.Weight = 1
SWEP.DrawCrosshair = true
SWEP.AccurateCrosshair = true
SWEP.Category = "Zeros GoldWasher"
SWEP.DrawAmmo = false
SWEP.base = "weapon_base"

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = true
SWEP.Primary.Ammo = "none"
SWEP.Primary.Recoil = 1
SWEP.Primary.Delay = 0.25

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"
SWEP.Secondary.Recoil = 1
SWEP.Secondary.Delay = 1

SWEP.DisableDuplicator = true

if CLIENT then
	SWEP.WepSelectIcon = surface.GetTextureID("zerochain/zgw/vgui/zgw_vgui_shovel")
	SWEP.BounceWeaponIcon = false
end

function SWEP:SetupDataTables()

	self:NetworkVar("Int", 0, "Dirt")

	if SERVER then
		self:SetDirt(0)
	end
end

