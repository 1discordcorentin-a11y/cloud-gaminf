-- oink.industries
-- lua source: addons/mutiny/lua/entities/zgw_lantern/cl_init.lua
include("shared.lua")
local CurTime = CurTime

function ENT:Initialize()
	if not zgw then return end
	zgw.Lantern.Initialize(self)
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw()
	if not zgw then return end
	self:DrawModel()
	zgw.Lantern.Draw(self)
end

function ENT:OnRemove()
	self:StopSound("zgw_burn")
end

function ENT:Think()
	zclib.util.LoopedSound(self, "zgw_burn", self.IsBurning)
	self:SetNextClientThink(CurTime())

	return true
end

