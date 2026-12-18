-- oink.industries
-- lua source: addons/mutiny/lua/weapons/zbl_gun/cl_init.lua

include("shared.lua")
SWEP.PrintName = "Injector"
SWEP.Slot = 1
SWEP.SlotPos = 2
SWEP.DrawAmmo = false
SWEP.DrawCrosshair = true

function SWEP:Initialize()
	zbl.Injector.Initialize(self)
end

function SWEP:SecondaryAttack()
	zbl.Injector.Secondary(self)
end

function SWEP:PrimaryAttack()
	zbl.Injector.Primary(self)
end

function SWEP:Deploy()
	zbl.Injector.Deploy(self)
end

function SWEP:Holster(swep)
	zbl.Injector.Holster(self)
end

function SWEP:Reload()
end

function SWEP:DrawHUD()
	zbl.Injector.DrawHUD(self)
end

function SWEP:Think()
	zbl.Injector.Think(self)
end

