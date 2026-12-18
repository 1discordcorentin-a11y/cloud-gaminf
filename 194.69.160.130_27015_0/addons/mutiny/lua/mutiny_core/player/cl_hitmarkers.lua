-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_core/player/cl_hitmarkers.lua
local ScrW, ScrH = ScrW, ScrH
local math_Approach = math.Approach
local string_lower = string.lower
local string_Explode = string.Explode
local surface_SetDrawColor = surface.SetDrawColor
local surface_DrawLine = surface.DrawLine
local surface_PlaySound = surface.PlaySound
local tonumber = tonumber

local hm_toggle = CreateClientConVar("hm_enabled", "1", true, true)
local hm_type = CreateClientConVar("hm_hitmarkertype", "lines", true, true)
local hm_color = CreateClientConVar("hm_hitmarkercolor", "255, 255, 0", true, true)
local hm_sound = CreateClientConVar("hm_hitsound", "1", true, true)
local DrawHitM = false
local CanPlayS = true
local alpha = 0

local function GrabColor()
	local coltable = string_Explode(",", hm_color:GetString())
	return Color(tonumber(coltable[1]) or 0, tonumber(coltable[2]) or 0, tonumber(coltable[3]) or 0)
end

local drawColor = GrabColor()
local drawType = string_lower(hm_type:GetString())

cvars.AddChangeCallback("hm_hitmarkercolor", function()
	drawColor = GrabColor()
end, "HitmarkerDrawer")

cvars.AddChangeCallback("hm_hitmarkertype", function()
	drawType = string_lower(hm_type:GetString())
end, "HitmarkerDrawer")

net.Receive("OpenMixer", function()
	local Frame = vgui.Create("DFrame")
	Frame:SetTitle("Hitmarker Color Config")
	Frame:SetSize(300, 400)
	Frame:Center()
	Frame:MakePopup()

	local colMix = vgui.Create("DColorMixer", Frame)
	colMix:Dock(TOP)
	colMix:SetPalette(true)
	colMix:SetAlphaBar(false)
	colMix:SetWangs(false)
	colMix:SetColor(GrabColor())

	local Butt = vgui.Create("DButton", Frame)
	Butt:SetText("Set Color")
	Butt:SetSize(150, 70)
	Butt:SetPos(70, 290)
	Butt.DoClick = function()
		local colors = colMix:GetColor()
		RunConsoleCommand("hm_hitmarkercolor", colors.r .. ", " .. colors.g .. ", " .. colors.b)
	end
end)

net.Receive("DrawHitMarker", function()
	DrawHitM = true
	CanPlayS = true
	alpha = 255
end)

hook.Add("HUDPaint", "HitmarkerDrawer", function()
	if not DrawHitM or not hm_toggle:GetBool() then return end

	if alpha == 0 then
		DrawHitM = false
		CanPlayS = true
		return
	end

	if CanPlayS and hm_sound:GetBool() then
		surface_PlaySound("hitmarkers/mlghit.wav")
		CanPlayS = false
	end

	local ss = ScrH() / 1080
	local x = ScrW() / 2
	local y = ScrH() / 2

	alpha = math_Approach(alpha, 0, 5)
	drawColor.a = alpha
	surface_SetDrawColor(drawColor)

	if drawType == "sidesqr_lines" then
		surface_DrawLine(x - 15 * ss, y, x, y + 15 * ss)
		surface_DrawLine(x + 15 * ss, y, x, y - 15 * ss)
		surface_DrawLine(x, y + 15 * ss, x + 15 * ss, y)
		surface_DrawLine(x, y - 15 * ss, x - 15 * ss, y)
		surface_DrawLine(x - 5 * ss, y - 5 * ss, x - 10 * ss, y - 10 * ss)
		surface_DrawLine(x + 5 * ss, y - 5 * ss, x + 10 * ss, y - 10 * ss)
		surface_DrawLine(x - 5 * ss, y + 5 * ss, x - 10 * ss, y + 10 * ss)
		surface_DrawLine(x + 5 * ss, y + 5 * ss, x + 10 * ss, y + 10 * ss)
	elseif drawType == "sqr_rot" then
		surface_DrawLine(x - 15 * ss, y, x, y + 15 * ss)
		surface_DrawLine(x + 15 * ss, y, x, y - 15 * ss)
		surface_DrawLine(x, y + 15 * ss, x + 15 * ss, y)
		surface_DrawLine(x, y - 15 * ss, x - 15 * ss, y)
	else
		surface_DrawLine(x - 6 * ss, y - 5 * ss, x - 11 * ss, y - 10 * ss)
		surface_DrawLine(x + 5 * ss, y - 5 * ss, x + 10 * ss, y - 10 * ss)
		surface_DrawLine(x - 6 * ss, y + 5 * ss, x - 11 * ss, y + 10 * ss)
		surface_DrawLine(x + 5 * ss, y + 5 * ss, x + 10 * ss, y + 10 * ss)
	end
end)

