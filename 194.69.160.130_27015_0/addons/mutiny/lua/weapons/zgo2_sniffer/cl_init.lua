-- oink.industries
-- lua source: addons/mutiny/lua/weapons/zgo2_sniffer/cl_init.lua
include("shared.lua")

local CurTime = CurTime

SWEP.PrintName = "Illegal product Sniffer"
SWEP.Slot = 1
SWEP.SlotPos = 2
SWEP.DrawAmmo = false
SWEP.DrawCrosshair = true

function SWEP:SecondaryAttack()
	self:SetNextSecondaryFire(CurTime() + zgo2.config.Sniffer.interval)
end

function SWEP:PrimaryAttack()
	self:SetNextPrimaryFire(CurTime() + zgo2.config.Sniffer.interval)
end

