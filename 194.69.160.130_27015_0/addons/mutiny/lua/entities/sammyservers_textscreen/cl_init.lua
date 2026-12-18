-- oink.industries
-- lua source: addons/mutiny/lua/entities/sammyservers_textscreen/cl_init.lua
include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local PlyMeta = FindMetaTable("Player")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local EntGetClass = EntMeta.GetClass
local VecDistToSqr = VecMeta.DistToSqr
local PlyShouldDrawLocalPlayer = PlyMeta.ShouldDrawLocalPlayer
local PlyGetShootPos = PlyMeta.GetShootPos
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local CurTime = CurTime
local math_floor = math.floor
local surface_SetFont = surface.SetFont
local surface_SetTextPos = surface.SetTextPos
local surface_SetTextColor = surface.SetTextColor
local surface_DrawText = surface.DrawText
local cam_Start3D2D = cam.Start3D2D
local cam_End3D2D = cam.End3D2D
local render_PushFilterMin = render.PushFilterMin
local render_PopFilterMin = render.PopFilterMin
local utf8_codes = utf8.codes
local utf8_char = utf8.char

local render_convar_range = CreateClientConVar("ss_render_range", 1500, true, false, "Determines the render range for Textscreens. Default 1500")
local render_rainbow = CreateClientConVar("ss_render_rainbow", 1, true, false, "Determines if rainbow screens are rendered. If disabled (0), will render as solid white. Default enabled (1)", 0, 1)
local render_range = render_convar_range:GetInt() * render_convar_range:GetInt()
local rainbow_enabled = cvars.Number("ss_enable_rainbow", 1)
local textscreenFonts = textscreenFonts
local screenInfo = {}
local shouldDrawBoth = false

local _rainbowColors = {}
for _i = 0, 359 do _rainbowColors[_i] = HSVToColor(_i, 1, 1) end

local widthBoundsDivider = 7.9
local heightBoundsDivider = 12.4

local FONT = 1
local TEXT = 2
local POSX = 3
local POSY = 4
local COL = 5
local SIZE = 7
local CAMSIZE = 8
local RAINBOW = 9
local CHARS = 10

hook.Add("Think", "ss_should_draw_both_sides", function()
	shouldDrawBoth = PlyShouldDrawLocalPlayer(LocalPlayer())
end)

local function ValidFont(f)
	if textscreenFonts[f] ~= nil then
		return textscreenFonts[f]
	elseif table.HasValue(textscreenFonts, f) then
		return f
	else
		return false
	end
end

cvars.AddChangeCallback("ss_render_range", function(convar_name, value_old, value_new)
	render_range = tonumber(value_new) * tonumber(value_new)
end, "3D2DScreens")

cvars.AddChangeCallback("ss_render_rainbow", function(convar_name, value_old, value_new)
	render_rainbow = tonumber(value_new)
end, "3D2DScreens")

function ENT:Initialize()
	self:SetMaterial("models/effects/vol_light001")
	self:SetRenderMode(RENDERMODE_NONE)
	net.Start("textscreens_download")
	net.WriteEntity(self)
	net.SendToServer()
end

function ENT:Think()
	self:SetNextClientThink(CurTime() + 10)
	return true
end

local product
local function IsInFront(entPos, plyShootPos, direction)
	product = (entPos.x - plyShootPos.x) * direction.x +
		(entPos.y - plyShootPos.y) * direction.y +
		(entPos.z - plyShootPos.z) * direction.z
	return product < 0
end

local function Draw3D2D(pos, camangle, data)
	local lastCamSize
	local inScope = false
	local useRainbow = rainbow_enabled == 1 and render_rainbow ~= 0
	local timeBase = CurTime() * 60
	for i = 1, data.n do
		local line = data[i]
		if not line[TEXT] then continue end

		local camSize = line[CAMSIZE]
		if camSize ~= lastCamSize then
			if inScope then
				render_PopFilterMin()
				cam_End3D2D()
			end
			cam_Start3D2D(pos, camangle, camSize)
			render_PushFilterMin(TEXFILTER.ANISOTROPIC)
			lastCamSize = camSize
			inScope = true
		end

		surface_SetFont(line[FONT])
		surface_SetTextPos(line[POSX], line[POSY])
		if line[RAINBOW] ~= nil and line[RAINBOW] ~= 0 then
			local chars = line[CHARS]
			if chars == nil then
				chars = {}
				local ok = pcall(function()
					local safe = utf8.force(line[TEXT] or "")
					local n = 0
					for _, code in utf8_codes(safe) do
						n = n + 1
						chars[n] = utf8_char(code)
					end
				end)
				if not ok then
					chars = {}
					for ch in string.gmatch(line[TEXT] or "", ".") do
						chars[#chars + 1] = ch
					end
				end
				line[CHARS] = chars
			end
			for j = 1, #chars do
				if useRainbow then
					surface_SetTextColor(_rainbowColors[math_floor((timeBase + (j * 5)) % 360)])
				else
					surface_SetTextColor(255, 255, 255)
				end
				surface_DrawText(chars[j])
			end
		else
			surface_SetTextColor(line[COL])
			surface_DrawText(line[TEXT])
		end
	end

	if inScope then
		render_PopFilterMin()
		cam_End3D2D()
	end
end

local plyShootPos, ang, pos, showFront, data, entPos
function ENT:DrawTranslucent()
	if screenInfo[self] == nil then return end
	entPos = EntGetPos(self)
	plyShootPos = PlyGetShootPos(LocalPlayer())

	if VecDistToSqr(entPos, plyShootPos) < render_range then
		ang = EntGetAngles(self)
		pos = entPos + ang:Up()
		data = screenInfo[self]

		if shouldDrawBoth then
			Draw3D2D(pos, ang, data)
			ang:RotateAroundAxis(ang:Right(), 180)
			Draw3D2D(pos, ang, data)
		else
			showFront = IsInFront(pos, plyShootPos, ang:Up())
			if not showFront then
				ang:RotateAroundAxis(ang:Right(), 180)
			end
			Draw3D2D(pos, ang, data)
		end
	end
end

local function AddDrawingInfo(ent, rawData)
	local order = {}
	for k in pairs(rawData) do
		local n = tonumber(k)
		if n then order[#order + 1] = n end
	end
	table.sort(order)

	local lines = {}
	local widths = {}
	local totalHeight = 0
	local maxWidth = 0

	for _, lineNum in ipairs(order) do
		local rd = rawData[lineNum]
		if not istable(rd) then continue end

		local text = rd.text
		if not text or string.len(text) == 0 or string.len(string.Replace(text, " ", "")) == 0 then continue end

		local d = {}
		d[TEXT] = text
		d[FONT] = ValidFont(rd.font) or textscreenFonts[1]

		surface.SetFont(d[FONT])
		local w = surface.GetTextSize(d[TEXT])

		maxWidth = maxWidth > w and maxWidth or w
		totalHeight = totalHeight + rd.size

		d[COL] = Color(rd.color.r, rd.color.g, rd.color.b, 255)
		d[SIZE] = rd.size
		d[RAINBOW] = rd.rainbow or 0

		local n = #lines + 1
		lines[n] = d
		widths[n] = w
	end

	local currentHeight = 0
	for i = 1, #lines do
		local d = lines[i]
		d[POSX] = math.ceil(-widths[i] / 2)
		d[POSY] = math.ceil(-(totalHeight / 2) + currentHeight)
		d[CAMSIZE] = (0.25 * d[SIZE]) / 100
		d[POSY] = (0.25 / d[CAMSIZE] * d[POSY])
		currentHeight = currentHeight + d[SIZE]
	end

	lines.n = #lines
	screenInfo[ent] = lines

	local x = maxWidth / widthBoundsDivider
	local y = currentHeight / heightBoundsDivider + 13

	ent:SetRenderBounds(Vector(-x, -y, -1.75), Vector(x, y, 1.75))
end

net.Receive("textscreens_update", function(len)
	local ent = net.ReadEntity()

	local count = net.ReadUInt(5)
	local t = {}
	for i = 1, count do
		local line = net.ReadUInt(4)
		local text = net.ReadString()
		local color = net.ReadColor()
		local size = net.ReadUInt(7)
		local font = net.ReadUInt(5)
		local rainbow = net.ReadBool() and 1 or 0
		t[line] = {
			text = text,
			color = color,
			size = size,
			font = font,
			rainbow = rainbow
		}
	end

	if IsValid(ent) and EntGetClass(ent) == "sammyservers_textscreen" then
		ent.lines = t

		AddDrawingInfo(ent, t)
	end
end)

if IsValid(LocalPlayer()) then
	local screens = ents.FindByClass("sammyservers_textscreen")
	for k, v in ipairs(screens) do
		if screenInfo[v] == nil and v.lines ~= nil then
			AddDrawingInfo(v, v.lines)
		end
	end
end

