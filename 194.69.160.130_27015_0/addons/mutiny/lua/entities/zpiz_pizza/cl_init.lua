-- oink.industries
-- lua source: addons/mutiny/lua/entities/zpiz_pizza/cl_init.lua
include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local PlyMeta = FindMetaTable("Player")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local VecDistToSqr = VecMeta.DistToSqr
local EntEyeAngles = EntMeta.EyeAngles
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function ENT:Initialize()
	self.cl_NeededIngredients = {}
	self.cl_AddedIngredients = {}
end

function ENT:Build_IngredientsTable(ingTable)
	local newIngTable = {}

	for k, v in pairs(ingTable) do
		local offSize = 25
		local offset = self:GetRight() * math.random(-offSize, offSize)
		offset = offset + self:GetForward() * math.random(-offSize, offSize)
		offset = offset + self:GetUp() * math.random(-offSize / 25, offSize / 25)

		newIngTable[k] = {
			Name = v,
			Pos = offset
		}
	end

	return newIngTable
end

local size = 60

function ENT:DrawIngredientItem(icon, y)
	surface.SetDrawColor(zpiz.default_colors["black02"])
	surface.SetMaterial(zpiz.default_materials["zpiz_circle"])
	surface.DrawTexturedRect(size * -0.5, 0 + y, size * 1.5, size * 1.5)
	draw.NoTexture()
	surface.SetDrawColor(zpiz.default_colors["white01"])
	surface.SetMaterial(icon)
	surface.DrawTexturedRect(size * -0.25, size * 0.25 + y, size, size)
	draw.NoTexture()
end

function ENT:Draw_DetailInfo01()
	local Pos = EntGetPos(self) + self:GetUp() * 15
	local Ang = Angle(0, EntEyeAngles(LocalPlayer()).y - 90, 90)
	cam.Start3D2D(Pos, Ang, 0.1)

	if (table.Count(self.cl_NeededIngredients) > 0 and self:GetCurrentState_Index() == 1) then
		local y = 0

		for k, v in pairs(self.cl_NeededIngredients) do
			self:DrawIngredientItem(zpiz.f.GetIngredientByName(v).Icon, y)
			y = y - 80
		end
	end

	cam.End3D2D()
end

function ENT:DrawIngredientDetail(color,rot)

	surface.SetDrawColor( color )
	surface.SetMaterial(zpiz.default_materials["zpiz_ingredient_top"])
	surface.DrawTexturedRectRotated( 0 , 0,200,200 , rot )

	draw.NoTexture()
end

function ENT:Draw_Detail02()
	local cState = self:GetCurrentState_Index()
	if (cState > 2) then return end
	local Pos = EntGetPos(self) + self:GetUp() * 1.6
	local Ang = EntGetAngles(self)
	cam.Start3D2D(Pos, Ang, 0.1)

	if (table.Count(self.cl_AddedIngredients) > 0) then
		local rot = 0

		for k, v in pairs(self.cl_AddedIngredients) do
			if (v ~= "TomatoSauce" and v ~= "Dough") then
				self:DrawIngredientDetail(zpiz.f.GetIngredientByName(v).iColor, rot)
				rot = rot + 90
			end
		end
	end

	cam.End3D2D()
end

function ENT:Draw()
	self:DrawModel()

	if zpiz.f.InDistance(EntGetPos(LocalPlayer()), EntGetPos(self), 300) then
		self:Draw_DetailInfo01()
		self:Draw_Detail02()
		self:Draw_MainInfo()
	end
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw_MainInfo()
	local cState = self:GetCurrentState_Index()
	local Ang = EntGetAngles(self)

	local aPos = EntGetPos(self) + self:GetUp() * 2
	local pizzaData = zpiz.config.Pizzas[self:GetPizzaID()]
	cam.Start3D2D(aPos, Ang, 0.1)

		if (cState == 3) then
			surface.SetDrawColor(255, 255, 255, 255)
			surface.SetMaterial(pizzaData.PizzaTop)
			surface.DrawTexturedRect(-110, -110, 220, 220)
		elseif (cState == 4) then
			surface.SetDrawColor(116, 81, 61, 255)
			surface.SetMaterial(pizzaData.PizzaTop)
			surface.DrawTexturedRect(-113, -113, 226, 226)
		end

	cam.End3D2D()
end

function ENT:Think()
	self:SetNextClientThink(CurTime())

	return true
end

