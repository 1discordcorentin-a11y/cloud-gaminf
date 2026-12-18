-- oink.industries
-- lua source: addons/mutiny/lua/entities/zyb_motor/cl_init.lua
include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function ENT:Draw()
	self:DrawModel()
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Initialize()
	self.IsRunning = false
end

function ENT:Think()
	if zyb.f.InDistance(EntGetPos(LocalPlayer()), EntGetPos(self), 300) then
		local running = self:GetRunning()

		if self.IsRunning ~= running then
			self.IsRunning = running

			if self.IsRunning then
				zyb.f.PlayClientAnimation(self, "run", 1)
			else
				zyb.f.PlayClientAnimation(self, "idle", 1)
			end
		end
	else
		self.IsRunning = false
	end
	self:SetNextClientThink(CurTime())
	return true
end

