-- oink.industries
-- lua source: addons/mutiny/lua/entities/zpiz_plate/cl_init.lua
include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local PlyMeta = FindMetaTable("Player")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local EntEyeAngles = EntMeta.EyeAngles
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function ENT:Initialize()
	CreateMaterial("zpiz_pizzaMat", "VertexLitGeneric", {
		["$basetexture"] = "color/white",
		["$model"] = 1,
		["$translucent"] = 1,
		["$vertexalpha"] = 1,
		["$vertexcolor"] = 1
	})

	self:SetMaterial("!zpiz_pizzaMat")
end

function ENT:Draw()
	self:DrawModel()

	if zpiz.f.InDistance(EntGetPos(LocalPlayer()), EntGetPos(self), 500) then
		self:Draw_MainInfo()
	end
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw_MainInfo()

	local time = self:GetPizzaWaitTime()

	if (time > 0) then

		local pizzaID = self:GetPizzaID()
		local pizzaData = zpiz.config.Pizzas[pizzaID]

		local maxTime = (pizzaData.BakeTime or 0) + zpiz.config.Customer_ExtraWaitTime

		local Pos = EntGetPos(self) + self:GetForward() * -15 + Vector(0, 0, 25)
		Pos = Pos + self:GetUp() * math.abs(math.sin(CurTime() * 2) * 5)
		local Ang = Angle(0, EntEyeAngles(LocalPlayer()).y - 90, 90)

		time = math.Round(time - CurTime())
		local progress = (1 / maxTime) * time
		local c = zpiz.f.LerpColor(progress, Color(255, 0, 0, 255), Color(0, 255, 0, 255))

		cam.Start3D2D(Pos , Ang, 0.1)

			surface.SetDrawColor( 0, 0, 0, 100 )
			surface.SetMaterial( zpiz.default_materials["zpiz_button"] )
			surface.DrawTexturedRect( -50, -410, 100, 80 )

			draw.DrawText(time, "zpiz_plate_font02",0, -415,  c, TEXT_ALIGN_CENTER  )

			surface.SetDrawColor( c )
			surface.SetMaterial( zpiz.default_materials["zpiz_arrow"] )
			surface.DrawTexturedRect( -70, -100, 140, 140 )

			local charlength = string.len(pizzaData.Name)
			draw.RoundedBox(5, -(22 * charlength)  / 2, -170, 22 * charlength, 50, zpiz.default_colors["black02"])

			draw.DrawText(pizzaData.Name, "zpiz_pizza_font01",0, -170,  zpiz.default_colors["white01"], TEXT_ALIGN_CENTER  )

			surface.SetDrawColor( 255, 255, 255, 255 )
			surface.SetMaterial( zpiz.default_materials["zpiz_clock_base"] )
			surface.DrawTexturedRect( -90, -360, 180, 180 )

			surface.SetDrawColor( 255, 255, 255, 255 )
			surface.SetMaterial( zpiz.default_materials["zpiz_clock_pointer"] )
			surface.DrawTexturedRectRotated( 0, -270, 180, 180 ,  Lerp(progress, 0 ,360) )

		cam.End3D2D()
	end
end

