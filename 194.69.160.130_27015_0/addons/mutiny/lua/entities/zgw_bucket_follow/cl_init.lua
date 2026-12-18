-- oink.industries
-- lua source: addons/mutiny/lua/entities/zgw_bucket_follow/cl_init.lua
include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local PlyMeta = FindMetaTable("Player")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local EntGetVelocity = EntMeta.GetVelocity
local VecLength = VecMeta.Length
local EntEyeAngles = EntMeta.EyeAngles
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function ENT:Initialize()
	self.HasEffect = false
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw()
	self:DrawModel()
	if zclib.Convar.Get("zclib_cl_drawui") == 1 and zclib.util.InDistance(EntGetPos(LocalPlayer()), EntGetPos(self), 500) then
		self:DrawInfo()
	end
end

function ENT:DrawInfo()
	if not zgw then return end
	local ang = Angle(0, EntEyeAngles(LocalPlayer()).y - 90, 90)
	local pos = self:LocalToWorld(Vector(0, 0, 30))

	if self:GetFollow() then
		pos = self:LocalToWorld(Vector(-9, 0, 9))
		ang = self:LocalToWorldAngles(Angle(0, -90, 90))
		local vel = self:GetVelocity()
		vel = vel:Length()

		cam.Start3D2D(self:LocalToWorld(Vector(-20, 0, 60)), self:LocalToWorldAngles(Angle(0, -90, 90)), 0.1)
			if vel > 50 then
				surface.SetDrawColor(zgw.default_colors["black01"])
				surface.SetMaterial(zgw.default_materials["bucket_follow"])
				surface.DrawTexturedRect(-150, -150, 300, 300)
			else
				surface.SetDrawColor(zgw.default_colors["black01"])
				surface.SetMaterial(zgw.default_materials["bucket_idle"])
				surface.DrawTexturedRect(-150, -150, 300, 300)
			end
		cam.End3D2D()
	end

	cam.Start3D2D(pos, ang, 0.1)
		draw.RoundedBox(10, -70, -45, 140, 90, zgw.default_colors["black03"])
		draw.SimpleText(self:GetGoldRatio() .. "%", zclib.GetFont("zclib_font_big"), 0, -20, zgw.default_colors["gold"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText(self:GetDirt() .. zgw.config.UoM, zclib.GetFont("zclib_font_big"), 0, 15, zgw.default_colors["dirt"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	cam.End3D2D()
end

function ENT:Think()
	local lp = LocalPlayer()
	if not IsValid(lp) then return end

	if VecDistToSqr(EntGetPos(lp), EntGetPos(self)) < 90000 then
		if self:GetFollow() then
			if self.HasEffect == false then
				self.HasEffect = true
				zclib.Effect.ParticleEffectAttach("zgw_fire",PATTACH_POINT_FOLLOW, self, 1)
			end
		else
			if self.HasEffect == true then
				self.HasEffect = false
				self:StopParticles()
			end
		end
	else
		if self.HasEffect == true then
			self.HasEffect = false
			self:StopParticles()
		end
	end
end

function ENT:OnRemove()
	self:StopSound("zgw_chicken")
end

