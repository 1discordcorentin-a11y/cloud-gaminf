-- oink.industries
-- lua source: addons/mutiny/lua/weapons/zgo2_bong/cl_init.lua
include("shared.lua")

local CurTime = CurTime

SWEP.DrawAmmo = false
SWEP.DrawCrosshair = true

function SWEP:Initialize()
	if (not zgo2.Bong) then return end
	zgo2.Bong.Initialize(self)
end

function SWEP:DrawHUD()
	if (not zgo2.Bong) then return end
	zgo2.Bong.DrawHUD(self)
end

function SWEP:Think()
	if (not zgo2.Bong) then return end
	zgo2.Bong.Think(self)
	self:SetNextClientThink(CurTime() + 0.5)
	return true
end

function SWEP:SecondaryAttack()
	self:SetNextSecondaryFire(CurTime() + 1)
end

function SWEP:PrimaryAttack()
	self:SetNextPrimaryFire(CurTime() + 1)
end

function SWEP:Holster()
	if (not zgo2.Bong) then return end
	zgo2.Bong.Holster(self)
end

function SWEP:Deploy()
	if (not zgo2.Bong) then return end
	zgo2.Bong.Deploy(self)
end

function SWEP:OnRemove()
	if (not zgo2.Bong) then return end
	zgo2.Bong.OnRemove(self)
end

function SWEP:PreDrawViewModel(vm, weapon, ply)
	if (not zgo2.Bong) then return end
	zgo2.Bong.PreDrawViewModel(self,vm, weapon, ply)
end

function SWEP:DrawWorldModel(flags)
	if (not zgo2.Bong) then return end
	local BongTypeData = zgo2.Bong.GetTypeData(self:GetBongID())
	self:SetModel(BongTypeData.wm)
	self:DrawModel( flags )
	zgo2.Bong.UpdateTexture(self)
end

function SWEP:DrawWorldModelTranslucent(flags)
	if (not zgo2.Bong) then return end
	local BongTypeData = zgo2.Bong.GetTypeData(self:GetBongID())
	self:SetModel(BongTypeData.wm)
	self:DrawModel( flags )
	zgo2.Bong.UpdateTexture(self)
end

