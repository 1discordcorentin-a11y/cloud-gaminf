-- oink.industries
-- lua source: addons/mutiny/lua/entities/zpn_ghost/cl_init.lua

include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local render = render

function ENT:Initialize()
	zpn.Ghost.Initialize(self)
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw()
	local blend = zpn.Ghost.RenderBlend(self)

	zpn.Ghost.ApplyLook(self)

	if blend < 1 then
		render.SetBlend(blend)
		self:DrawModel()
		render.SetBlend(1)
	else
		self:DrawModel()
	end

	zpn.Ghost.Draw(self)
end

function ENT:Think()
	zpn.Ghost.OnThink(self)

	if self:IsDormant() then
		self:SetNextClientThink(CurTime() + 0.1)

		return true
	end

	zpn.Ghost.UpdateRenderBounds(self)
	self:SetNextClientThink(CurTime())

	return true
end

function ENT:OnRemove()
	zpn.Ghost.OnRemove(self)
end


