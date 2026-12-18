-- oink.industries
-- lua source: addons/mutiny/lua/entities/bp_beaker/cl_init.lua
include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local VecDistToSqr = VecMeta.DistToSqr
local EntEyePos = EntMeta.EyePos
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local CurTime = CurTime
local FrameTime = FrameTime
local pairs = pairs

function ENT:Initialize()
	self.ang = 0

	self.liquidMat = BLUES_PHARMA:GetPooledMaterial()
	self:SetSubMaterial(1, self.liquidMat.materialName)

	BLUES_PHARMA:SetMaterialColor(self.liquidMat.index, Color(255,255,255))

	self.lerpedLiquidAmount = 0

	self.prevStirAngle = 0

	self.BPContents = {}

	self.targetColor = Color(255,255,255)
	self.lerpedColor = Color(255,255,255)
end

function ENT:DrawCircle( x, y, radius, seg, percent)
	local cir = {}

	table.insert( cir, { x = x, y = y, u = 0.5, v = 0.5 } )
	for i = 0, seg do
		local a = math.rad(180 + ( i / seg ) * (-360 * percent))
		table.insert( cir, { x = x + math.sin( a ) * radius, y = y + math.cos( a ) * radius, u = math.sin( a ) / 2 + 0.5, v = math.cos( a ) / 2 + 0.5 } )
	end

	local a = math.rad(-360 * percent)
	table.insert( cir, { x = x + math.sin( a ) * radius, y = y + math.cos( a ) * radius, u = math.sin( a ) / 2 + 0.5, v = math.cos( a ) / 2 + 0.5 } )

	surface.DrawPoly( cir )
end

function ENT:SetStirRotation(ang)
	self:ManipulateBoneAngles(2, Angle(ang,0,0))

	self:ManipulateBoneAngles(1, Angle(ang / 3,0,0))
	self:ManipulateBoneAngles(3, Angle(ang / 3,0,0))
end

function ENT:SetLiquidRotation(ang)
	self:ManipulateBoneAngles(1, Angle(ang,0,0))
	self:ManipulateBoneAngles(3, Angle(ang,0,0))
end

function ENT:SetLiquidLevel(level)
	if level <= 0.01 then
		self:ManipulateBoneScale(1, Vector(0,0,0))
		self:ManipulateBoneScale(3, Vector(0,0,0))
	else
		self:ManipulateBoneScale(1, Vector(1,1,1))
		self:ManipulateBoneScale(3, Vector(1,1,1))
		self:ManipulateBonePosition(1, Vector(0, 0, Lerp(level, -11.8, 0)))
	end
end

function ENT:UpdateColor()
	local colorTable = {}
	local count = table.Count(self.BPContents)

	if count > 1 then
		for k, v in pairs(self.BPContents) do
			for i = 1, v / 50 do
				table.insert(colorTable, BLUES_PHARMA.Chemicals[k].color)
			end
		end
		self.targetColor = BLUES_PHARMA:MixColors(colorTable)
	elseif count == 1 then

		for k, v in pairs(self.BPContents) do
			self.targetColor =  BLUES_PHARMA.Chemicals[k].color
			self.lerpedColor = self.targetColor
		end
	end
end

local levelIcon = Material("blues_pharm/ui/level.png", "smooth")
local titleIcon = Material("blues_pharm/ui/title.png", "smooth")

function ENT:DrawChemicalList(pos, ang, titleHeaderDistance)
	cam.Start3D2D(pos, ang, 0.05)
		surface.SetMaterial(titleIcon)
		surface.SetDrawColor(Color(255, 255, 255, 255))
		surface.DrawTexturedRect(-140, -270, 280, 65 + titleHeaderDistance)

		draw.RoundedBox(0, -140, -270, 20, 275 + titleHeaderDistance, Color(43, 43, 43))

		draw.SimpleText(string.upper(BLUES_PHARMA.TRANS.Beaker), "BP_Chemical_Title",  -115, -270, Color(255, 255, 255), 0, 0)
		draw.SimpleText(BLUES_PHARMA.TRANS.Contents..":", "BP_Chemical_Amount",  -115, -240, Color(255, 255, 255, 180), 0, 0)

		local y = 30

		for k, v in pairs(self.BPContents) do
			draw.SimpleText(BLUES_PHARMA.Chemicals[k].name.." ("..v.."ml)", "BP_Chemical_Amount2",  -115, -240 + y, Color(255, 255, 255, 180), 0, 0)

			y = y + 30
		end

	cam.End3D2D()
end

function ENT:DrawWaitingMessage(pos, ang, str)
	cam.Start3D2D(pos, ang, 0.05)
		surface.SetMaterial(titleIcon)
		surface.SetDrawColor(Color(255, 255, 255, 255))
		surface.DrawTexturedRect(-140, -270, 280, 65)

		draw.RoundedBox(0, -140, -270, 20, 275, Color(43, 43, 43))

		draw.SimpleText(string.upper(BLUES_PHARMA.TRANS.Beaker).." ("..BLUES_PHARMA.Medicines[self:GetRecipe()].name..")", "BP_Chemical_Title",  -115, -270, Color(255, 255, 255), 0, 0)
		draw.SimpleText(str, "BP_Chemical_Amount",  -115, -240, Color(255, 255, 255, 180), 0, 0)
	cam.End3D2D()
end

local timerIcon = Material("blues_pharm/ui/timer_face.png", "smooth")
local timerHand = Material("blues_pharm/ui/timer_hand.png", "smooth")

function ENT:DrawFreezingTimer()
	local ang = EntGetAngles(self)
	local pos = EntGetPos(self) + (ang:Forward() * 4) + (ang:Up() * 2)

	ang:RotateAroundAxis(ang:Right(), -90)
	ang:RotateAroundAxis(ang:Up(), 90)
	cam.Start3D2D(pos, ang, 0.03)
		surface.SetMaterial(titleIcon)
		surface.SetDrawColor(Color(255, 255, 255, 255))
		surface.DrawTexturedRectRotated(0, -75, 270, 200, -90)

		local p = math.Clamp((CurTime() - self:GetFreezeStartTime()) / self:GetFreezeTime(), 0, 1)
		local color = BLUES_PHARMA:LerpColor(Color(249, 66, 58), Color(135,206,250), p)
		color.a = 80
		surface.SetDrawColor(color)
		draw.NoTexture()
		self:DrawCircle(0, -80, 75, 32, p)

		surface.SetMaterial(timerIcon)
		surface.SetDrawColor(Color(255, 255, 255, 200))
		surface.DrawTexturedRectRotated(0,-80,150,150, 0)

		surface.SetMaterial(timerHand)
		surface.DrawTexturedRectRotated(0,-80,150,150, p * -360)

		draw.SimpleText(BLUES_PHARMA.Medicines[self:GetRecipe()].name, "BP_Chemical_Title",  0, -203, Color(255, 255, 255), 1, 0)

	cam.End3D2D()
end

function ENT:DrawTranslucent()
	self:DrawModel()

	if VecDistToSqr(EntGetPos(self), EntGetPos(LocalPlayer())) > BLUES_PHARMA.CONFIG.Cam3D2DRenderDist  then return end

	local titleHeaderDistance = 30 * table.Count(self.BPContents)

	local ang = EntGetAngles(self)
	local pos = EntGetPos(self) + (ang:Up() * (titleHeaderDistance / 20))
	local pos2 = EntGetPos(self) + ang:Up()

	local ang1 = self:WorldToLocalAngles((EntEyePos(LocalPlayer()) - pos):Angle())
	local ang2 = self:LocalToWorldAngles(Angle(0, ang1.y + 90, 90))

	if self:GetBeakerState() == self.States.CREATING then
		self:DrawChemicalList(pos, ang2, titleHeaderDistance)
	elseif self:GetBeakerState() == self.States.WAITING_FOR_MIX_AND_BURN then
		self:DrawWaitingMessage(pos2, ang2, BLUES_PHARMA.TRANS.RequiresCooking)
	elseif self:GetBeakerState() == self.States.WAITING_FOR_FREEZING then
		self:DrawWaitingMessage(pos2, ang2, BLUES_PHARMA.TRANS.RequiresFreezing )
	elseif self:GetBeakerState() == self.States.FREEZING then
		self:DrawFreezingTimer()
	elseif self:GetBeakerState() == self.States.READY_TO_PRESS then
		self:DrawWaitingMessage(pos2, ang2, BLUES_PHARMA.TRANS.ReadyForPressing)
	end
end

function ENT:Think()

	local liquidTarget = self:GetLiquidAmount() / 500
	if math.abs(self.lerpedLiquidAmount - liquidTarget) >= 0.001 or self.lerpedColor.r ~= self.targetColor.r or self.lerpedColor.g ~= self.targetColor.g or self.lerpedColor.b ~= self.targetColor.b then
		self.lerpedLiquidAmount = Lerp(4 * FrameTime(), self.lerpedLiquidAmount, liquidTarget)
		self.lerpedColor = BLUES_PHARMA:LerpColor(self.lerpedColor, self.targetColor, 4 * FrameTime())

		BLUES_PHARMA:SetMaterialColor(self.liquidMat.index, self.lerpedColor)
		self:SetLiquidLevel(self.lerpedLiquidAmount)
	end

	local stirTarget = self:GetStirAngle()
	if math.abs(self.ang - stirTarget) >= 0.1 then
		if self.ang > stirTarget then
			self.ang = stirTarget
		end
		self.ang = Lerp(1 * FrameTime(), self.ang, stirTarget)
		self:SetStirRotation(self.ang)
	end
end

function ENT:OnRemove()

	BLUES_PHARMA.PooledMaterials[self.liquidMat.index].material:SetTexture("$basetexture", "blues_pharm/beaker_liquid_color")
	BLUES_PHARMA.PooledMaterials[self.liquidMat.index].inUse = false
end
