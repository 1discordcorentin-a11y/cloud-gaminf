-- oink.industries
-- lua source: addons/mutiny/lua/weapons/zpn_partypopper01.lua
AddCSLuaFile()

DEFINE_BASECLASS("zpn_partypopper")

SWEP.Base = "zpn_partypopper"
SWEP.PrintName = "Pumpkin Slayer"
SWEP.Category = "Zeros PumpkinNight"
SWEP.ViewModelFOV = 90
SWEP.ViewModel = "models/zerochain/props_pumpkinnight/zpn_partypopper_vm.mdl"
SWEP.WorldModel = "models/zerochain/props_pumpkinnight/zpn_partypopper.mdl"
SWEP.AdminSpawnable = true
SWEP.Spawnable = true

if CLIENT then
	SWEP.WepSelectIcon = surface.GetTextureID("zerochain/zpn/vgui/zpn_swep_partypopper01")
	SWEP.BounceWeaponIcon = false
end

