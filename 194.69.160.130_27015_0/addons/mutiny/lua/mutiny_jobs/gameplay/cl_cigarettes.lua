-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/gameplay/cl_cigarettes.lua
net.Receive( "cf_notification", function( )
	local nottype = net.ReadInt(16)
	local duration = net.ReadInt(16)
	local text = net.ReadString()
	notification.AddLegacy( text, nottype, duration )
    surface.PlaySound("buttons/lightswitch2.wav")
end )

local EntMeta = FindMetaTable("Entity")
local EntGetNW2Int = EntMeta.GetNW2Int
local LocalPlayer = LocalPlayer
local draw_RoundedBox = draw.RoundedBox
local draw_SimpleText = draw.SimpleText

local cigaretteModel = ClientsideModel("models/cigarette_factory/cf_cigarette_pack.mdl", RENDERGROUP_OPAQUE)
cigaretteModel:SetNoDraw(true)

local modelAngle = Angle()
local hudMatrix = Matrix()
local matrixScale = Vector(1, 1, 1)
local matrixTranslation = Vector()
local boxColor = Color(0, 0, 0, 115)
local shadowColor = Color(0, 0, 0, 255)
local textColor = Color(255, 255, 255, 255)
local fontHeight, fontName = 0, nil

local function DrawModel3D(model, x, y, w, h)
	local ang = modelAngle
	ang.y = RealTime() * 30

	local sx, sy, sw, sh = MutinyHUD.ToScreenRect(x, y, w, h)
	local tx, ty, scale = MutinyHUD.Transform()
	local transformed = tx ~= 0 or ty ~= 0 or scale ~= 1

	if transformed then
		cam.PopModelMatrix()
	end

	cam.Start3D(EyePos(), EyeAngles(), 90, sx, sy, sw, sh)
		cam.IgnoreZ(true)

		render.SuppressEngineLighting(true)
		render.SetLightingOrigin(model:GetPos())
		render.ResetModelLighting(0.5, 0.5, 0.5)
		render.SetColorModulation(1, 1, 1)
		render.SetBlend(1)

		local pos = EyePos() + EyeAngles():Forward() * 7.5
		model:SetPos(pos)
		model:SetAngles(ang)
		model:DrawModel()

		render.SuppressEngineLighting(false)
		cam.IgnoreZ(false)
	cam.End3D()

	if transformed then
		matrixScale.x, matrixScale.y = scale, scale
		matrixTranslation.x, matrixTranslation.y = tx, ty
		hudMatrix:SetScale(matrixScale)
		hudMatrix:SetTranslation(matrixTranslation)
		cam.PushModelMatrix(hudMatrix)
	end
end

hook.Add("PostDrawHUD", "cf_PostDrawHUD_CigaretteCounter", function()
	local cigarettes = EntGetNW2Int(LocalPlayer(), "cf_cigarettes", 0)

	if cigarettes <= 0 then return end
	if not MutinyHUD.Begin("cig.counter") then return end

	local scrH = ScrH()
	if scrH ~= fontHeight then
		fontHeight = scrH
		fontName = "JobCreator:" .. math.Round(20 * scrH / 1080)
	end
	local width, height = ScreenScale(35), ScreenScale(35)
	local pos_x = ScrW() - width - ScreenScale(5)
	local pos_y = ScreenScale(5)

	draw_RoundedBox(ScreenScale(10), pos_x, pos_y, width, height, boxColor)

	DrawModel3D(cigaretteModel, pos_x, pos_y, width, height)

	draw_SimpleText(cigarettes, fontName, pos_x + width / 2, pos_y + height / 2, shadowColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	draw_SimpleText(cigarettes, fontName, pos_x + width / 2, pos_y + height / 2 - ScreenScale(1), textColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	MutinyHUD.End()
end)

