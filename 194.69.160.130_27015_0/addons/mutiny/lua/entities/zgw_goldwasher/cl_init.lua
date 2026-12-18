-- oink.industries
-- lua source: addons/mutiny/lua/entities/zgw_goldwasher/cl_init.lua
include("shared.lua")

function ENT:Initialize()
	if not zgw then return end
	zgw.GoldWasher.Initialize(self)
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw()
	if not zgw then return end
	self:DrawModel()
	zgw.GoldWasher.Draw(self)
end

function ENT:OnRemove()
	if not zgw then return end
	zgw.GoldWasher.OnRemove(self)
end

function ENT:Think()
	if not zgw then return end
	zgw.GoldWasher.OnThink(self)
	self:SetNextClientThink(CurTime() + 0.1)
	return true
end

