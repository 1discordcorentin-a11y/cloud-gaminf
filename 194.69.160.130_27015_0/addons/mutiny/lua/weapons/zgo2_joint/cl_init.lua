-- oink.industries
-- lua source: addons/mutiny/lua/weapons/zgo2_joint/cl_init.lua
include("shared.lua")

local CurTime = CurTime

SWEP.DrawAmmo = false
SWEP.DrawCrosshair = true

function SWEP:Initialize()
	if (not zgo2.Joint) then return end
	zgo2.Joint.Initialize(self)
end

function SWEP:DrawHUD()
	if (not zgo2.Joint) then return end
	zgo2.Joint.DrawHUD(self)
end

function SWEP:Think()
	if (not zgo2.Joint) then return end
	zgo2.Joint.Think(self)
end

function SWEP:SecondaryAttack()
	self:SetNextSecondaryFire(CurTime() + 1)
end

function SWEP:PrimaryAttack()
	self:SetNextPrimaryFire(CurTime() + 1)
end

function SWEP:Holster()
	if (not zgo2.Joint) then return end
	zgo2.Joint.Holster(self)
end

function SWEP:OnRemove()
	if (not zgo2.Joint) then return end
	zgo2.Joint.OnRemove(self)
end

