-- oink.industries
-- lua source: addons/mutiny/lua/entities/zpn_loot_spawner/cl_init.lua

include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function ENT:Initialize()
	zclib.EntityTracker.Add(self)
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw()
	self:DrawModel()

	self.LastDraw = CurTime()
end

function ENT:Think()

	if not self.LastDraw or CurTime() > (self.LastDraw + 1) and EntGetPos(LocalPlayer()):Distance(EntGetPos(self)) > 200 then
		local lookDir = (EntGetPos(self) - EntGetPos(LocalPlayer())):Angle()
		lookDir:RotateAroundAxis(lookDir:Up(),90)

		self.LookAngle = Angle(0,lookDir.y,0)
	end

	if self.LookAngle then self:SetRenderAngles(self.LookAngle) end
end

