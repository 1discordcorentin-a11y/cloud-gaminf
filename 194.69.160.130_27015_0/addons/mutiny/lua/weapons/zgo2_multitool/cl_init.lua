-- oink.industries
-- lua source: addons/mutiny/lua/weapons/zgo2_multitool/cl_init.lua
include("shared.lua")
SWEP.Slot = 1
SWEP.SlotPos = 2
SWEP.DrawAmmo = false
SWEP.DrawCrosshair = true

function SWEP:Initialize()
	self:SetHoldType(self.HoldType)
end

function SWEP:PrimaryAttack()

end

function SWEP:SecondaryAttack()
	if (not zgo2.Multitool) then return end
	zgo2.Multitool.SecondaryAttack(self)
end

function SWEP:Holster(swep)
	if (not zgo2.Multitool) then return end
	zgo2.Multitool.Holster(self)
end

