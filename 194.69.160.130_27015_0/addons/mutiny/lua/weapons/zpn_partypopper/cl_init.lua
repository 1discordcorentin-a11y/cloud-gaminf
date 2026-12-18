-- oink.industries
-- lua source: addons/mutiny/lua/weapons/zpn_partypopper/cl_init.lua
include("shared.lua")

SWEP.DrawAmmo = false
SWEP.DrawCrosshair = true
SWEP.RenderGroup = RENDERGROUP_OPAQUE

function SWEP:Initialize()
	self:SetHoldType(self.HoldType)
end

function SWEP:PrimaryAttack()
end

function SWEP:SecondaryAttack()
end

