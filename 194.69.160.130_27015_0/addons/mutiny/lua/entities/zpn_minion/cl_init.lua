-- oink.industries
-- lua source: addons/mutiny/lua/entities/zpn_minion/cl_init.lua

include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local EntGetPos = EntMeta.GetPos
local IsValid = IsValid
local istable = istable
local LocalPlayer = LocalPlayer

local function MinionCfg(key, default)
	local g = zpn.config and zpn.config.Boss and zpn.config.Boss.Minions
	if istable(g) and g[key] ~= nil then return g[key] end
	return default
end

function ENT:Initialize()
	zclib.EntityTracker.Add(self)
	self:SetRenderAngles(self:GetAngles())

	self.DefaultPos = EntGetPos(self)

	self.LastChange = 0
	self.NewDir = Vector(0,0,0)

	zclib.Effect.ParticleEffectAttach(zpn.Theme.Minions.effects["zpn_minion"], PATTACH_POINT_FOLLOW, self, 1)
	zclib.Effect.ParticleEffectAttach(zpn.Theme.Minions.effects["zpn_minion_eye"], PATTACH_POINT_FOLLOW, self, 2)
	zclib.Effect.ParticleEffectAttach(zpn.Theme.Minions.effects["zpn_minion_eye"], PATTACH_POINT_FOLLOW, self, 3)
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw()
	self:DrawModel()

	if zclib.util.InDistance(EntGetPos(LocalPlayer()), EntGetPos(self), 1000) then

		local target = self:GetPlayerTarget()
		if IsValid(target) then
			self.NewDir = EntGetPos(self) - (EntGetPos(target) + Vector(0, 0, 55))
			local newAngle = LerpAngle(FrameTime() * 2, self:GetRenderAngles(), self.NewDir:Angle())
			self:SetRenderAngles(newAngle)
		else
			if CurTime() > self.LastChange then
				self.LastChange = CurTime() + math.Rand(1, 3)
				local rndPos = EntGetPos(self)
				local randomAngle = math.random(1000)
				local circleRadius = math.random(100, 200)
				rndPos = rndPos + Vector(math.cos(randomAngle) * circleRadius, math.sin(randomAngle) * circleRadius, 200)
				self.NewDir = EntGetPos(self) - (rndPos + Vector(0, 0, 55))
			end

			local newAngle = LerpAngle(FrameTime() * 2, self:GetRenderAngles(), self.NewDir:Angle())
			self:SetRenderAngles(Angle(0, newAngle.y, 0))
		end

		if not self:GetOrbiting() then
			local Pos = self.DefaultPos + self:GetUp() * (2 * math.abs(math.sin(CurTime()) * 5))
			self:SetRenderOrigin(Pos)
		end

		if zclib.Convar.Get("zclib_cl_drawui") == 1 then
			self:Draw_HealthBar()
		end
	end
end

function ENT:Draw_HealthBar()
	cam.Start3D2D(self:LocalToWorld(Vector(0,0,50 + (5 * math.abs(math.sin(CurTime()) * 5)))), zclib.HUD.GetLookAngles(), 0.1)

		surface.SetDrawColor(color_white)
		surface.SetMaterial(zpn.Theme.Design.icon_health_bar_bg)
		surface.DrawTexturedRect(-200, 25 ,400, 50)

		local maxhealth = self:GetMonsterMaxHealth()
		if maxhealth <= 0 then
			maxhealth = math.max(MinionCfg("Health", 2200), 1)
		end

		local hbar = 400 * math.Clamp(self:GetMonsterHealth() / maxhealth, 0, 1)
		draw.RoundedBox(5, -200, 25 ,hbar, 50, zpn.Theme.Design.color_health)

		surface.SetDrawColor(zpn.default_colors["white02"])
		surface.SetMaterial(zpn.Theme.Design.icon_health_bar_alpha)
		surface.DrawTexturedRect(-200, 25 ,400, 50)

	cam.End3D2D()
end

