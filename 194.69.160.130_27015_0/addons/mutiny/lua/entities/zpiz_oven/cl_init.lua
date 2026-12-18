-- oink.industries
-- lua source: addons/mutiny/lua/entities/zpiz_oven/cl_init.lua
include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function ENT:Initialize()
	self.pizza01 = nil
	self.pizza02 = nil
end

function ENT:Draw()
	self:DrawModel()

	if zpiz.f.InDistance(EntGetPos(LocalPlayer()), EntGetPos(self), 300) then
		self.pizza01 = self:GetPizzaSlot01()
		self.pizza02 = self:GetPizzaSlot02()
		cam.Start3D2D(self:LocalToWorld(Vector(24.5, -1.7, 54.1)), self:LocalToWorldAngles(Angle(180, -90, 270)), 0.1)

			if IsValid(self.pizza01) then
				self:Draw_PizzaProgress(self.pizza01, 1)
			end

			if IsValid(self.pizza02) then
				self:Draw_PizzaProgress(self.pizza02, 2)
			end

		cam.End3D2D()
	end
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw_PizzaProgress(pizza, pos)
	local pizzaData = zpiz.config.Pizzas[1]
	local pizzaState = 2
	local pizzaBakeTime = 5

	if IsValid(pizza) then
		pizzaData = zpiz.config.Pizzas[pizza:GetPizzaID()]
		pizzaState = pizza:GetCurrentState_Index()
		pizzaBakeTime = pizza:GetBakeTime()
	end

	local status = zpiz.language.Oven_PizzaBaking or "nil"

	if (pizzaState == 3) then
		status = zpiz.language.Oven_PizzaReady
	elseif (pizzaState == 4) then
		status = zpiz.language.Oven_PizzaBurned
	end

	local aBar = math.Clamp((400 / pizzaData.BakeTime) * pizzaBakeTime,0,400) or 200

	local t = ((1 / pizzaData.BakeTime) * pizzaBakeTime) or 0.5
	local barColor = zpiz.f.LerpColor(t, zpiz.default_colors["brown04"], zpiz.default_colors["brown05"])

	if (pizzaBakeTime >= pizzaData.BakeTime + zpiz.config.PizzaBurnTime) then
		barColor = zpiz.default_colors["red01"]
	end

	local YOffset = 0
	if (pos == 1) then
		YOffset = 0
	elseif (pos == 2) then
		YOffset = -177
	end

	draw.RoundedBox(0, -205, 25 + YOffset, 410, 25, zpiz.default_colors["black01"])
	draw.RoundedBox(0, -200, 27 + YOffset, aBar, 20, barColor)
	draw.DrawText(status, "zpiz_oven_font01", 0, 30 + YOffset, zpiz.default_colors["white01"], TEXT_ALIGN_CENTER)
end

function ENT:Think()
	zpiz.f.LoopedSound(self, "zpiz_sfx_ovenbake", IsValid(self.pizza01) or IsValid(self.pizza02))
end

function ENT:OnRemove()
	if self.SoundObj and self.SoundObj:IsPlaying() == true then
		self.SoundObj:Stop()
	end
end

