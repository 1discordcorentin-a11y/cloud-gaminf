-- oink.industries
-- lua source: addons/mutiny/lua/weapons/ztm_trashcollector/cl_init.lua
include("shared.lua")
SWEP.PrintName = "Trash Collector"
SWEP.Slot = 1
SWEP.SlotPos = 2
SWEP.DrawAmmo = false
SWEP.DrawCrosshair = true

function SWEP:Initialize()
	ztm.TrashCollector.Initialize(self)
end

function SWEP:Think()
	ztm.TrashCollector.Think(self)
end

function SWEP:PrimaryAttack()
	ztm.TrashCollector.PrimaryAttack(self)
end

function SWEP:SecondaryAttack()
end

function SWEP:OnRemove()
	ztm.TrashCollector.OnRemove(self)
end

function SWEP:Holster(swep)
	ztm.TrashCollector.Holster(self)
end

