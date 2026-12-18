-- oink.industries
-- lua source: addons/mutiny/lua/entities/sprinter_base/cl_init.lua
include("shared.lua")

local IsValid = IsValid

function ENT:Initialize()
	self.logs = {}
end

function ENT:Think()
	self:SetNextClientThink(CurTime() + 10)
	return true
end

function ENT:Draw()
	self:DrawModel()

	if !sPrinter then return end

	local logoCfg = sPrinter.config["logo"][self.Base]
	if logoCfg.enabled then
		sPrinter.drawLogo(self, logoCfg.id)
	end

	local opacity = sPrinter.fadeByDistance(self)
	if opacity > 0 then
		sPrinter.drawSideScreen(self, opacity)
		sPrinter.drawTopScreen(self, opacity)
	end

	if !self.Requested then
		sPrinter.requestData(self)
	end
end

function ENT:drawingOverlay(type)
	return self:GetLocked()
end

function ENT:GetLocked()
	local rack = self:GetRack()

	if IsValid(rack) and rack:GetLocked() then return true end

	return false
end

function ENT:OnRemove()
	if IsValid(self.topScreen) then
		self.topScreen:Remove()
	end

	if IsValid(self.sideScreen) then
		self.sideScreen:Remove()
	end
end
