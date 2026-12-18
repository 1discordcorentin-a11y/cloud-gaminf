-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_core/ui/cl_circles.lua
MutinyUI = MutinyUI or {}

local UI = MutinyUI

local math_ceil, math_floor, math_min, math_max, math_sqrt, math_abs, math_Round = math.ceil, math.floor, math.min, math.max, math.sqrt, math.abs, math.Round
local math_sin, math_cos, math_rad = math.sin, math.cos, math.rad
local surface, render, cam = surface, render, cam
local pcall, pairs = pcall, pairs

local PAD = 2
local SUB = 6
local MAX_R = 512
local FLAGS = bit.bor(4, 8, 256)

local bucketOf = {}
do
	local b = 1
	local list = {}
	while b < MAX_R do
		list[#list + 1] = b
		b = b < 64 and b + 1 or math_ceil(b * 1.04)
	end
	list[#list + 1] = MAX_R
	local j = 1
	for r = 1, MAX_R do
		while list[j] < r do j = j + 1 end
		bucketOf[r] = list[j]
	end
end

local discs = {}
local rings = {}
local queue = {}
local queued = {}

local function bucket(r)
	local i = math_ceil(r)
	if i < 1 then i = 1 end
	if i > MAX_R then return MAX_R end
	return bucketOf[i]
end

local function coverage(i, j, c, R2, Ri2, inv)
	local n = 0
	local x0, y0 = i - c, j - c
	for sy = 0, SUB - 1 do
		local yy = y0 + (sy + 0.5) * inv
		local yy2 = yy * yy
		for sx = 0, SUB - 1 do
			local xx = x0 + (sx + 0.5) * inv
			local d2 = xx * xx + yy2
			if d2 <= R2 and d2 >= Ri2 then n = n + 1 end
		end
	end
	return n
end

local function paint(D, R, Ri)
	local c = D * 0.5
	local R2, Ri2 = R * R, Ri * Ri
	local inv = 1 / SUB
	local full = SUB * SUB
	for j = 0, D - 1 do
		local y0, y1 = j - c, j + 1 - c
		local ny = (y0 <= 0 and y1 >= 0) and 0 or math_min(math_abs(y0), math_abs(y1))
		local fy = math_max(math_abs(y0), math_abs(y1))
		if ny < R then
			local outMax = math_sqrt(R2 - ny * ny)
			local outMin = fy < R and math_sqrt(R2 - fy * fy) or 0
			local pL = math_max(0, math_floor(c - outMax))
			local pR = math_min(D - 1, math_ceil(c + outMax) - 1)
			local fL = math_ceil(c - outMin)
			local fR = math_floor(c + outMin) - 1
			local hL, hR, eL, eR = 1, 0, 1, 0
			if Ri > 0 and ny < Ri then
				local inMax = math_sqrt(Ri2 - ny * ny)
				local inMin = fy < Ri and math_sqrt(Ri2 - fy * fy) or 0
				hL, hR = math_floor(c - inMax), math_ceil(c + inMax) - 1
				eL, eR = math_ceil(c - inMin), math_floor(c + inMin) - 1
			end
			local run = -1
			local i = pL
			while i <= pR do
				if i >= eL and i <= eR then
					if run >= 0 then
						surface.SetDrawColor(255, 255, 255, 255)
						surface.DrawRect(run, j, i - run, 1)
						run = -1
					end
					i = eR + 1
				else
					if i >= fL and i <= fR and not (i >= hL and i <= hR) then
						if run < 0 then run = i end
					else
						if run >= 0 then
							surface.SetDrawColor(255, 255, 255, 255)
							surface.DrawRect(run, j, i - run, 1)
							run = -1
						end
						local n = coverage(i, j, c, R2, Ri2, inv)
						if n > 0 then
							surface.SetDrawColor(255, 255, 255, math_Round(255 * n / full))
							surface.DrawRect(i, j, 1, 1)
						end
					end
					i = i + 1
				end
			end
			if run >= 0 then
				surface.SetDrawColor(255, 255, 255, 255)
				surface.DrawRect(run, j, pR + 1 - run, 1)
			end
		end
	end
end

local baked = {}

local function bake(R, q)
	local D = 2 * (R + PAD)
	local name = q and ("mty_aaring_" .. R .. "_" .. q) or ("mty_aadisc_" .. R)
	local tex = GetRenderTargetEx(name, D, D, RT_SIZE_NO_CHANGE, MATERIAL_RT_DEPTH_NONE, FLAGS, 0, IMAGE_FORMAT_BGRA8888)
	render.PushRenderTarget(tex)
	render.OverrideAlphaWriteEnable(true, true)
	render.Clear(255, 255, 255, 0)
	cam.Start2D()
	render.OverrideBlend(true, BLEND_SRC_ALPHA, BLEND_ONE_MINUS_SRC_ALPHA, BLENDFUNC_ADD, BLEND_ONE, BLEND_ONE_MINUS_SRC_ALPHA, BLENDFUNC_ADD)
	local ok = pcall(paint, D, R, q and math_max(0, R - q / 4) or 0)
	render.OverrideBlend(false)
	cam.End2D()
	render.OverrideAlphaWriteEnable(false)
	render.PopRenderTarget()
	if not ok then return false end
	local set = q and rings[R] or nil
	local entry = q and set and set[q] or (not q and discs[R]) or nil
	if entry then return entry end
	return {
		mat = CreateMaterial(name .. "_m", "UnlitGeneric", {
			["$basetexture"] = name,
			["$translucent"] = "1",
			["$vertexcolor"] = "1",
			["$vertexalpha"] = "1",
		}),
		half = D * 0.5,
		r = R,
	}
end

hook.Add("PreRender", "MutinyUI.Circles", function()
	if queue[1] == nil then return end
	for n = 1, #queue do
		local job = queue[n]
		queue[n] = nil
		local R, q = job[1], job[2]
		local entry = bake(R, q)
		if q then
			rings[R] = rings[R] or {}
			rings[R][q] = entry
		else
			discs[R] = entry
		end
		if entry then baked[#baked + 1] = job end
	end
end)

hook.Add("OnScreenSizeChanged", "MutinyUI.Circles", function()
	for n = 1, #baked do
		queue[#queue + 1] = baked[n]
		baked[n] = nil
	end
end)

local function request(R, q)
	local key = q and (R * 8192 + q) or R
	if queued[key] then return end
	queued[key] = true
	queue[#queue + 1] = {R, q}
end
local quad = {
	{x = 0, y = 0, u = 0, v = 0},
	{x = 0, y = 0, u = 1, v = 0},
	{x = 0, y = 0, u = 1, v = 1},
	{x = 0, y = 0, u = 0, v = 1},
}

local function blit(entry, x, y, r, color)
	local half = entry.half * r / entry.r
	local x0, y0, x1, y1 = x - half, y - half, x + half, y + half
	quad[1].x, quad[1].y = x0, y0
	quad[2].x, quad[2].y = x1, y0
	quad[3].x, quad[3].y = x1, y1
	quad[4].x, quad[4].y = x0, y1
	surface.SetMaterial(entry.mat)
	surface.SetDrawColor(color.r, color.g, color.b, color.a or 255)
	surface.DrawPoly(quad)
end

local function segments(r)
	return math_min(180, math_max(24, math_ceil(r * 1.25)))
end

function UI.DrawCircle(x, y, r, color)
	if r <= 0 then return end
	local R = bucket(r)
	local entry = discs[R]
	if entry then return blit(entry, x, y, r, color) end
	if entry == nil then request(R) end
	UI.Ellipse(x, y, r, r, segments(r), color)
end

function UI.DrawRing(x, y, r, thickness, color)
	if r <= 0 or thickness <= 0 then return end
	if thickness >= r then return UI.DrawCircle(x, y, r, color) end
	local R = bucket(r)
	local q = math_max(1, math_Round(thickness * R / r * 4))
	if q >= R * 4 then return UI.DrawCircle(x, y, r, color) end
	local set = rings[R]
	local entry = set and set[q]
	if entry then return blit(entry, x, y, r, color) end
	if entry == nil then request(R, q) end
end

local wedges = {}

local function wedge(x, y, r, ang, sweep)
	local n = math_max(2, math_ceil(math_abs(sweep) / 4))
	local verts = wedges[n]
	if not verts then
		verts = {}
		for i = 1, n + 2 do verts[i] = {x = 0, y = 0} end
		wedges[n] = verts
	end
	verts[1].x, verts[1].y = x, y
	for i = 0, n do
		local a = math_rad(ang + sweep * i / n)
		local v = verts[i + 2]
		v.x = x + math_sin(a) * r
		v.y = y - math_cos(a) * r
	end
	draw.NoTexture()
	surface.SetDrawColor(255, 255, 255, 255)
	surface.DrawPoly(verts)
end

local arcX, arcY, arcR, arcT, arcA, arcS, arcC

local function arcMask()
	wedge(arcX, arcY, arcR + 2, arcA, arcS)
end

local function arcDraw()
	if arcT >= arcR then
		UI.DrawCircle(arcX, arcY, arcR, arcC)
	else
		UI.DrawRing(arcX, arcY, arcR, arcT, arcC)
	end
end

function UI.DrawArc(x, y, r, thickness, ang, sweep, color)
	if r <= 0 or sweep <= 0 then return end
	if sweep >= 360 then
		if thickness >= r then return UI.DrawCircle(x, y, r, color) end
		return UI.DrawRing(x, y, r, thickness, color)
	end
	arcX, arcY, arcR, arcT, arcA, arcS, arcC = x, y, r, thickness, ang, sweep, color
	XeninUI:Mask(arcMask, arcDraw)
end

local maskX, maskY, maskR

local function circleShape()
	UI.Ellipse(maskX, maskY, maskR, maskR, segments(maskR), color_white)
end

function UI.CircleMask(x, y, r, drawFn, edgeColor)
	if r <= 0 then return end
	maskX, maskY, maskR = x, y, r
	XeninUI:Mask(circleShape, drawFn)
	if edgeColor then UI.DrawRing(x, y, r + 1, 1.5, edgeColor) end
end

