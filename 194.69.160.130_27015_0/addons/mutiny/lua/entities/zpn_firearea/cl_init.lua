-- oink.industries
-- lua source: addons/mutiny/lua/entities/zpn_firearea/cl_init.lua

include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local Vector = Vector
local Color = Color
local render_SetMaterial = render.SetMaterial
local render_DrawQuadEasy = render.DrawQuadEasy

local MAT_RING = Material("effects/select_ring")
local COL_HAZARD = Color(255, 70, 0, 140)
local UP = Vector(0,0,1)
local RING_OFFSET = Vector(0,0,4)
local DRAW_RANGE_SQR = 3000 * 3000

function ENT:Initialize()
	zclib.Effect.ParticleEffectAttach(zpn.Theme.FireArea.effect, PATTACH_POINT_FOLLOW, self, 0)

	local r = self:GetAreaRadius()
	if r <= 0 then r = 150 end

	self:SetRenderBounds(Vector(-r, -r, -32), Vector(r, r, 64))
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw()
	if not self:GetBossHazard() then return end

	local ply = LocalPlayer()
	if not IsValid(ply) then return end

	local pos = EntGetPos(self)
	if VecDistToSqr(EntGetPos(ply), pos) > DRAW_RANGE_SQR then return end

	local r = self:GetAreaRadius()
	if r <= 0 then return end

	render_SetMaterial(MAT_RING)
	render_DrawQuadEasy(pos + RING_OFFSET, UP, r * 2, r * 2, COL_HAZARD, 0)
end

function ENT:OnRemove()
	if self.StopAndDestroyParticles then self:StopAndDestroyParticles() else self:StopParticles() end
end

