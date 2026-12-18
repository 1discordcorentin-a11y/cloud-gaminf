-- oink.industries
-- lua source: addons/mutiny/lua/entities/bp_bunsen_burner/cl_init.lua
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

local flame = Material("blues_pharm/flame")
local timeLeft = Material("blues_pharm/ui/time.png", "smooth")
local mix = Material("blues_pharm/ui/mix.png", "smooth")

local COL_WHITE = Color(255, 255, 255, 255)
local COL_PANEL = Color(43, 43, 43, 255)
local COL_PANEL_INNER = Color(64, 64, 64, 255)
local COL_PANEL_DARK = Color(32, 32, 32, 255)
local COL_TEXT = Color(255, 255, 255, 90)
local COL_LERP_A1 = Color(255, 50, 30, 80)
local COL_LERP_A2 = Color(50, 205, 50, 80)
local COL_LERP_B1 = Color(50, 205, 50)
local COL_LERP_B2 = Color(255, 99, 71)

function ENT:Initialize()
	self.lerpedMixAmount = 0

	self:EmitSound("bp_burner")
end

function ENT:DrawFlame()
	local ang = EntGetAngles(self)
	local pos2 = EntGetPos(self) + (ang:Up() * 16.3)
	local ang1 = self:WorldToLocalAngles((EntEyePos(LocalPlayer()) - pos2):Angle())
	local ang2 = self:LocalToWorldAngles(Angle(0, ang1.y + 90, 90))

	cam.Start3D2D(pos2, ang2, 0.03)
		surface.SetMaterial(flame)
		surface.SetDrawColor(COL_WHITE)
		surface.DrawTexturedRect(-32, -128, 64, 256)
	cam.End3D2D()
end

function ENT:Draw()
	self:DrawModel()

	if VecDistToSqr(EntGetPos(self), EntGetPos(LocalPlayer())) > BLUES_PHARMA.CONFIG.Cam3D2DRenderDist then return end

	local ang = EntGetAngles(self)
	local pos = EntGetPos(self) + (ang:Up() * 27.7) + (ang:Forward() * 9.5)
	ang:RotateAroundAxis(ang:Right(), 90)
	ang:RotateAroundAxis(ang:Up(), -90)

	local playerPos = EntGetPos(LocalPlayer()) - EntGetPos(self)
	local ourPos = EntGetAngles(self):Forward()
	local dot = playerPos:Dot(ourPos:GetNormalized())

	if dot < 9.4 then

		local beaker = self:GetConnectedBeaker()

		if IsValid(beaker) then

			local recipe = BLUES_PHARMA.Medicines[beaker:GetRecipe()]

			cam.Start3D2D(pos, ang, 0.03)
				draw.RoundedBoxEx(32, -180, -280, 370, 260, COL_PANEL, true, true, false, false)

				local percent = math.Clamp((CurTime() - self:GetBurnStartTime()) / self:GetBurnCookTime(), 0, 1)
				local color = BLUES_PHARMA:LerpColor(COL_LERP_A1, COL_LERP_A2, percent)

				self.lerpedMixAmount = Lerp(2 * FrameTime(), self.lerpedMixAmount, 1 - self:GetMixAmount())

				local color2 = BLUES_PHARMA:LerpColor(COL_LERP_B1, COL_LERP_B2, 1 - self.lerpedMixAmount)

				draw.RoundedBox(0, -180, -130, 150, 880 + 128, COL_PANEL)
				draw.RoundedBox(0, -180 + 8, 8, 150 - 16, 880 - 16, COL_PANEL_INNER)
				draw.RoundedBox(0, -180 + 12, 12, 150 - 24, 880 - 24, COL_PANEL_DARK)

				surface.SetMaterial(timeLeft)
				surface.SetDrawColor(COL_TEXT)
				surface.DrawTexturedRect(-155, -110, 100, 100)

				draw.RoundedBox(0, -180 + 12, 12 + ((880 - 24) -  (880 - 24) * percent), 150 - 24, (880 - 24) * percent, color)

				draw.RoundedBox(0, 40, -130, 150, 880 + 128, COL_PANEL)
				draw.RoundedBox(0, 40 + 8, 8, 150 - 16, 880 - 16, COL_PANEL_INNER)
				draw.RoundedBox(0, 40 + 12, 12, 150 - 24, 880 - 24, COL_PANEL_DARK)

				surface.SetMaterial(mix)
				surface.SetDrawColor(COL_TEXT)
				surface.DrawTexturedRect(70, -110, 100, 100)

				draw.RoundedBox(0, 40 + 12, 12 + ((880 - 24) -  (880 - 24) * self.lerpedMixAmount), 150 - 24, (880 - 24) * self.lerpedMixAmount, color2)

				draw.SimpleText(recipe.name, "BP_Chemical_UI_Name3", 0, -235, COL_TEXT, 1, 1)
				draw.SimpleText("Press 'E' to mix", "BP_Chemical_UI_Name", 0, -175, COL_TEXT, 1, 1)
				draw.SimpleText("Don't let it burn!", "BP_Chemical_UI_Name2", 0, -140, COL_TEXT, 1, 1)
			cam.End3D2D()
		end
	end

	self:DrawFlame()
end

function ENT:OnRemove()
	self:StopSound("bp_burner")
end
