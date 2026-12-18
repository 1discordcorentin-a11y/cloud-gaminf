-- oink.industries
-- lua source: addons/mutiny/lua/threebow/sh_drawing.lua
Threebow.MULTIPLICATION_SYMBOL = "×"

function Threebow.ScaleW(w)
	return ScrW() * (w / 1920)
end

function Threebow.ScaleH(y)
	return ScrH() * (y / 1080)
end

function Threebow.Scale(w, h)
	return Threebow.ScaleW(w), Threebow.ScaleH(h)
end

function Threebow.Mask(maskFn, drawFn)
	render.ClearStencil()
	render.SetStencilEnable(true)

	render.SetStencilWriteMask(1)
	render.SetStencilTestMask(1)

	render.SetStencilFailOperation(STENCILOPERATION_REPLACE)
	render.SetStencilPassOperation(STENCILOPERATION_ZERO)
	render.SetStencilZFailOperation(STENCILOPERATION_ZERO)
	render.SetStencilCompareFunction(STENCILCOMPARISONFUNCTION_NEVER)
	render.SetStencilReferenceValue(1)

	maskFn()

	render.SetStencilFailOperation(STENCILOPERATION_ZERO)
	render.SetStencilPassOperation(STENCILOPERATION_REPLACE)
	render.SetStencilZFailOperation(STENCILOPERATION_ZERO)
	render.SetStencilCompareFunction(STENCILCOMPARISONFUNCTION_EQUAL)
	render.SetStencilReferenceValue(1)

	drawFn()

	render.SetStencilEnable(false)
	render.ClearStencil()
end

function Threebow.MaskPoly(maskPoly, drawFn)
	Threebow.Mask(function()
		surface.SetDrawColor(color_white)
		draw.NoTexture()
		surface.DrawPoly(maskPoly)
	end, drawFn)
end

function Threebow.DrawMaterial(mat, x, y, w, h, col)
	if(!mat || !mat.IsError || mat:IsError()) then
		surface.SetDrawColor(255, 0, 0, 255)
		surface.DrawRect(x, y, w, h)
		draw.SimpleText("MATERIAL", "Trebuchet18", x + w/2, y + h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
		draw.SimpleText("FAILED", "Trebuchet18", x + w/2, y + h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
		return
	end

	surface.SetDrawColor(col)
	surface.SetMaterial(mat)
	surface.DrawTexturedRect(x, y, w, h)
end

function Threebow.TextSize(font, str)
	surface.SetFont(font)
	return surface.GetTextSize(str)
end

function Threebow.DrawRoundedBoxEx(radius, x, y, w, h, col, tl, tr, bl, br)

	x = math.floor(x)
	y = math.floor(y)
	w = math.floor(w)
	h = math.floor(h)
	radius = math.Clamp(math.floor(radius), 0, math.min(h/2, w/2))

	surface.SetDrawColor(col)
	surface.DrawRect(x+radius, y, w-radius*2, radius)
	surface.DrawRect(x, y+radius, w, h-radius*2)
	surface.DrawRect(x+radius, y+h-radius, w-radius*2, radius)

	if(tl) then
		Threebow.DrawArc(x+radius, y+radius, radius, 270, 90, col, radius)
	else
		surface.DrawRect(x, y, radius, radius)
	end

	if(tr) then
		Threebow.DrawArc(x+w-radius, y+radius, radius, 0, 90, col, radius)
	else
		surface.DrawRect(x+w-radius, y, radius, radius)
	end

	if(bl) then
		Threebow.DrawArc(x+radius, y+h-radius, radius, 180, 90, col, radius)
	else
		surface.DrawRect(x, y+h-radius, radius, radius)
	end

	if(br) then
		Threebow.DrawArc(x+w-radius, y+h-radius, radius, 90, 90, col, radius)
	else
		surface.DrawRect(x+w-radius, y+h-radius, radius, radius)
	end
end

function Threebow.DrawRoundedBox(radius, x, y, w, h, col)
	Threebow.DrawRoundedBoxEx(radius, x, y, w, h, col, true, true, true, true)
end

function Threebow.DrawSpacedText(str, font, _x, y, col, spacing, xAlign, yAlign)
	local x = _x

	for i=1, str:len() do
		local letter = str:sub(i, i)
		draw.SimpleText(letter, font, x, y, col, xAlign, yAlign)

		local w = surface.GetTextSize(letter)
		x = x + w+spacing
	end
end

function Threebow.StyleVBar(parent, width, fn, bgFn)
	local vbar = parent:GetVBar()
	vbar:SetWide(width)

	vbar.btnUp.Paint = fn
	vbar.btnGrip.Paint = fn
	vbar.btnDown.Paint = fn
	vbar.Paint = bgFn && bgFn || function() end
end

local SHADOW_COL = Color(0, 0, 0, 100)

function Threebow.DrawShadowText(str, font, x, y, col, xAlign, yAlign)
	draw.SimpleText(str, font, x + 2, y + 2, SHADOW_COL, xAlign, yAlign)
	draw.SimpleText(str, font, x, y, col, xAlign, yAlign)
end

function Threebow.DrawShadowMaterial(mat, x, y, w, h, col)
	Threebow.DrawMaterial(mat, x + 1, y + 1, w, h, SHADOW_COL)
	Threebow.DrawMaterial(mat, x, y, w, h, col)
end

function Threebow.Wave(speed)
	return (math.cos(CurTime() * speed) + 1) / 2
end

function Threebow.ScaleColor(col, mult, alpha)
	return Color(col.r * mult, col.g * mult, col.b * mult, alpha && col.a * mult || col.a)
end

local cachedCircles = {}

local function getCircleKey(x, y, rad, seg)
	return x..":"..y..":"..rad..":"..seg
end

local function generateCirclePoly(x, y, r, seg)
	local poly = {}

	for i = 1, seg do
		local rad = math.rad(i / seg * 360)
		table.insert(poly, {
			x = x + math.cos(rad) * r,
			y = y + math.sin(rad) * r
		})
	end

	return poly
end

function Threebow.DrawCircle(x, y, rad, col, seg)
	seg = seg || 80

	surface.SetDrawColor(col)
	draw.NoTexture()

	local key = getCircleKey(x, y, rad, seg)
	local cached = cachedCircles[key]
	if(cached) then
		surface.DrawPoly(cached)
		return
	end

	local poly = generateCirclePoly(x, y, rad, seg)
	cachedCircles[key] = poly
	surface.DrawPoly(poly)
end

local cachedArcs = {}

local function getArcKey(x, y, r, offset, ang, seg)
	return x..":"..y..":"..r..":"..offset..":"..ang..":"..seg
end

local function generateArcPoly(x, y, r, offset, ang, seg)
	local poly = {
		{x = x, y = y}
	}

	for i = 0, seg do
		local rad = math.rad(offset + (i / seg) * (ang) - 90)

		table.insert(poly, {
			x = x + math.cos(rad) * r,
			y = y + math.sin(rad) * r
		})
	end

	return poly
end

function Threebow.DrawArc(x, y, rad, offset, ang, col, seg)
	seg = seg || 10

	surface.SetDrawColor(col)
	draw.NoTexture()

	local key = getArcKey(x, y, rad, offset, ang, seg)
	local cached = cachedArcs[key]
	if(cached) then
		surface.DrawPoly(cached)
		return
	end

	local poly = generateArcPoly(x, y, rad, offset, ang, seg)
	cachedArcs[key] = poly
	surface.DrawPoly(poly)
end

function Threebow.Text(str, font, col)
	return {
		str = str,
		font = font,
		col = col || color_white
	}
end

function Threebow.DrawDualText(top, bottom, x, y, xAlign, ySpace)
	if(xAlign == nil) then xAlign = TEXT_ALIGN_LEFT end
	if(ySpace == nil) then ySpace = 0 end

	local tw, th = Threebow.TextSize(top.font, top.str)
	local bw, bh = Threebow.TextSize(bottom.font, bottom.str)

	draw.SimpleText(top.str, top.font, x, y - bh/2 - ySpace, top.col, xAlign, TEXT_ALIGN_CENTER)
	draw.SimpleText(bottom.str, bottom.font, x, y + th/2 + ySpace, bottom.col, xAlign, TEXT_ALIGN_CENTER)
end

function Threebow.LerpColors(frac, ...)
	local cols = {...}
	local numCols = #cols

	if(numCols == 1) then return cols[1] end
	if(frac == 0) then return cols[1] end
	if(frac == 1) then return cols[numCols] end

	local i = 1 + frac * (numCols - 1)

	local x = i - math.floor(i)
	local startCol = cols[math.floor(i)]
	local endCol = cols[math.floor(i + 1)]

	return Color(
		Lerp(x, startCol.r, endCol.r),
		Lerp(x, startCol.g, endCol.g),
		Lerp(x, startCol.b, endCol.b),
		Lerp(x, startCol.a, endCol.a)
	)
end
