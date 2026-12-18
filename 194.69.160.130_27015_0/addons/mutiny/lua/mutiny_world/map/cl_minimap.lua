-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/map/cl_minimap.lua
if not MutinyMap then return end
if not MutinyHUD or not MutinyHUD.Register then return end

local ID = "mutiny.minimap"
local DESIGN_W, DESIGN_H = 300, 200
local MAX_BLIPS = 40

local config = MutinyMap.Config or {}
local COL = {}
local TR = {}

local cvRotate = CreateClientConVar("mutiny_minimap_rotate", "1", true, false, "", 0, 1)
local cvZoom = CreateClientConVar("mutiny_minimap_zoom", "1", true, false, "", 0.5, 2)

MutinyHUD.Register(ID, {
	label = "Minimap",
	group = "Core HUD",
	ax = 1, ay = 0,
	x = -320, y = 20,
	w = DESIGN_W, h = DESIGN_H,
	minScale = 0.6, maxScale = 2,
	defaultHidden = true,
})

COL.accentFallback = Color(158, 53, 210)
COL.waypointCol = config.Waypoint or Color(164, 110, 255)
COL.borderCol = Color(9, 10, 13, 245)
COL.bgCol = Color(14, 16, 20, 255)
COL.plateCol = Color(13, 14, 17, 216)
COL.textCol = Color(235, 238, 240)
COL.dimCol = Color(150, 155, 162)
COL.whiteCol = Color(255, 255, 255)
COL.blackCol = Color(0, 0, 0)
COL.northBgCol = Color(10, 11, 14, 240)

local catColor = {}
for _, cat in ipairs(config.Categories or {}) do
	if cat.key and cat.color then
		catColor[cat.key] = cat.color
	end
end


local ARC = 6
local arcCos, arcSin = {}, {}
for i = 0, ARC do
	local t = (i / ARC) * (math.pi * 0.5)
	arcCos[i] = math.cos(t)
	arcSin[i] = math.sin(t)
end

local SEG = 36
local segX, segY = {}, {}
for i = 0, SEG do
	local t = (i / SEG) * (math.pi * 2)
	segX[i] = math.sin(t)
	segY[i] = -math.cos(t)
end

local function BuildRounded(poly, x, y, w, h, r)
	local n = 0
	local x2, y2 = x + w, y + h

	for i = 0, ARC do
		n = n + 1
		local v = poly[n]
		if not v then
			v = {}
			poly[n] = v
		end
		v.x = x + r - r * arcCos[i]
		v.y = y + r - r * arcSin[i]
	end

	for i = 0, ARC do
		n = n + 1
		local v = poly[n]
		if not v then
			v = {}
			poly[n] = v
		end
		v.x = x2 - r + r * arcSin[i]
		v.y = y + r - r * arcCos[i]
	end

	for i = 0, ARC do
		n = n + 1
		local v = poly[n]
		if not v then
			v = {}
			poly[n] = v
		end
		v.x = x2 - r + r * arcCos[i]
		v.y = y2 - r + r * arcSin[i]
	end

	for i = 0, ARC do
		n = n + 1
		local v = poly[n]
		if not v then
			v = {}
			poly[n] = v
		end
		v.x = x + r - r * arcSin[i]
		v.y = y2 - r + r * arcCos[i]
	end
end

local outerPoly, innerPoly = {}, {}
local outerCache, innerCache = {}, {}

local function EnsureRounded(poly, cache, x, y, w, h, r)
	if cache.x == x and cache.y == y and cache.w == w and cache.h == h and cache.r == r then return end
	cache.x, cache.y, cache.w, cache.h, cache.r = x, y, w, h, r
	BuildRounded(poly, x, y, w, h, r)
end

local quad = { {}, {}, {}, {} }
local tri = { {}, {}, {} }
local badgeTri = { {}, {}, {} }
COL.badgeBgCol = Color(20, 20, 24, 220)

local pool = {}
local colN = 0

TR.tPx, TR.tPy, TR.tCx, TR.tCy = 0, 0, 0, 0
TR.tRx, TR.tRy, TR.tUx, TR.tUy = 1, 0, 0, 1
TR.tInv, TR.tUpp = 1, 1
TR.tX1, TR.tY1, TR.tX2, TR.tY2 = 0, 0, 0, 0
TR.tCullSq = 0
TR.tUnder = false
TR.tUnderZ = -330

local alphaCur = 1
local spanCur = 0
local yawCur = 90


local function WorldToMap(wx, wy)
	local dx, dy = wx - TR.tPx, wy - TR.tPy
	return TR.tCx + (dx * TR.tRx + dy * TR.tRy) * TR.tInv, TR.tCy - (dx * TR.tUx + dy * TR.tUy) * TR.tInv
end

local function MapToWorld(sx, sy)
	local dx, dy = sx - TR.tCx, sy - TR.tCy
	return TR.tPx + (dx * TR.tRx - dy * TR.tUx) * TR.tUpp, TR.tPy + (dx * TR.tRy - dy * TR.tUy) * TR.tUpp
end

local order = {}
local orderN = 0

local function Collect(b)
	if not istable(b) then return end

	local bx, by = b.x, b.y
	if type(bx) ~= "number" then bx = tonumber(bx) end
	if type(by) ~= "number" then by = tonumber(by) end
	if not bx or not by then return end
	if bx < -30000 or by < -30000 then return end

	local dxw, dyw = bx - TR.tPx, by - TR.tPy
	if dxw * dxw + dyw * dyw > TR.tCullSq then return end

	local blips = MutinyMap.Blips
	if b.cat and blips and blips.CatVisible and not blips.CatVisible(b.cat) then return end

	colN = colN + 1

	local e = pool[colN]
	if not e then
		e = {}
		pool[colN] = e
	end

	local sx = TR.tCx + (dxw * TR.tRx + dyw * TR.tRy) * TR.tInv
	local sy = TR.tCy - (dxw * TR.tUx + dyw * TR.tUy) * TR.tInv

	e.icon = b.icon
	e.color = b.color
	e.cat = b.cat
	e.x = sx
	e.y = sy
	e.inr = sx >= TR.tX1 and sx <= TR.tX2 and sy >= TR.tY1 and sy <= TR.tY2
	e.p = tonumber(b.priority) or 0
	e.oth = ((tonumber(b.z) or 0) < TR.tUnderZ) ~= TR.tUnder
	order[colN] = e
end

local function BlipCompare(a, b)
	if a.oth ~= b.oth then return b.oth end
	if a.inr ~= b.inr then return a.inr end
	return a.p > b.p
end

local function DrawThickLine(x1, y1, x2, y2, th)
	local dx, dy = x2 - x1, y2 - y1
	local len = math.sqrt(dx * dx + dy * dy)
	if len < 0.5 then return end
	surface.DrawTexturedRectRotated((x1 + x2) * 0.5, (y1 + y2) * 0.5, len + 1, th, math.deg(math.atan2(y1 - y2, x2 - x1)))
end

local function DrawIconAt(mat, x, y, size, col, alpha)
	local off = math.max(1, math.floor(size * 0.07))
	local half = size * 0.5
	surface.SetMaterial(mat)
	surface.SetDrawColor(0, 0, 0, 120 * alpha)
	surface.DrawTexturedRect(x - half + off, y - half + off, size, size)
	surface.SetDrawColor(col.r, col.g, col.b, 255 * alpha)
	surface.DrawTexturedRect(x - half, y - half, size, size)
end

COL.discCol = Color(255, 255, 255, 255)

local function DiscColor(col, alpha)
	local lum = col.r * 0.299 + col.g * 0.587 + col.b * 0.114
	local m = (lum > 150) and (150 / lum) or 1

	COL.discCol.r = col.r * m
	COL.discCol.g = col.g * m
	COL.discCol.b = col.b * m
	COL.discCol.a = math.Clamp((col.a or 255) * (alpha or 1), 0, 255)

	return COL.discCol
end

local function DrawIconDisc(mat, x, y, size, col, alpha)
	local cx = math.floor(x + 0.5)
	local cy = math.floor(y + 0.5)
	local r = math.max(math.floor(size * 0.5), 3)
	local pr = r + math.max(1, math.floor(size * 0.09))

	draw.RoundedBox(pr, cx - pr, cy - pr, pr * 2, pr * 2, MutinyHUD.Fade(COL.blackCol, alpha, 0.8))
	draw.RoundedBox(r, cx - r, cy - r, r * 2, r * 2, DiscColor(col, alpha))

	local gh = math.max(math.floor(size * 0.31), 3)

	surface.SetMaterial(mat)

	surface.SetDrawColor(0, 0, 0, 140 * alpha)
	surface.DrawTexturedRect(cx - gh + 1, cy - gh + 1, gh * 2, gh * 2)

	surface.SetDrawColor(255, 255, 255, 255 * alpha)
	surface.DrawTexturedRect(cx - gh, cy - gh, gh * 2, gh * 2)
end

local function DrawDot(x, y, r, col, alpha)
	draw.RoundedBox(r + 1, x - r - 1, y - r - 1, r * 2 + 2, r * 2 + 2, MutinyHUD.Fade(COL.blackCol, alpha, 0.55))
	draw.RoundedBox(r, x - r, y - r, r * 2, r * 2, MutinyHUD.Fade(col, alpha))
end

local function DrawLevelBadge(bx, by, ss)
	local r = 4 * ss
	draw.RoundedBox(r, bx - r, by - r, r * 2, r * 2, COL.badgeBgCol)

	local hw = 2.5 * ss
	local hh = 2 * ss

	if TR.tUnder then
		badgeTri[1].x = bx
		badgeTri[1].y = by - hh
		badgeTri[2].x = bx + hw
		badgeTri[2].y = by + hh
		badgeTri[3].x = bx - hw
		badgeTri[3].y = by + hh
	else
		badgeTri[1].x = bx - hw
		badgeTri[1].y = by - hh
		badgeTri[2].x = bx + hw
		badgeTri[2].y = by - hh
		badgeTri[3].x = bx
		badgeTri[3].y = by + hh
	end

	draw.NoTexture()
	surface.SetDrawColor(255, 255, 255, 220)
	surface.DrawPoly(badgeTri)
end

local function DrawChevron(x, y, size, rot)
	local mat = MutinyNPCIcons.Get("map_player")

	if mat then
		surface.SetMaterial(mat)
		surface.SetDrawColor(0, 0, 0, 140)
		surface.DrawTexturedRectRotated(x + 1, y + 1, size, size, rot)
		surface.SetDrawColor(255, 255, 255, 255)
		surface.DrawTexturedRectRotated(x, y, size, size, rot)
		return
	end

	local rad = math.rad(rot)
	local c, s = math.cos(rad), math.sin(rad)
	local hs = size * 0.5
	local bx, by = hs * 0.72, hs * 0.62

	tri[1].x = x - hs * s
	tri[1].y = y - hs * c
	tri[2].x = x + bx * c + by * s
	tri[2].y = y - bx * s + by * c
	tri[3].x = x - bx * c + by * s
	tri[3].y = y + bx * s + by * c

	draw.NoTexture()
	surface.SetDrawColor(255, 255, 255, 255)
	surface.DrawPoly(tri)
end

hook.Add("HUDPaint", "MutinyMap.Minimap", function()
	if _lplualoader and _lplualoader.status ~= "finished" then return end

	local ply = LocalPlayer()
	if not IsValid(ply) then return end
	if gui.IsGameUIVisible() then return end
	if MutinyComp and MutinyComp.IsSpectating and MutinyComp.IsSpectating() then return end
	if MutinyMap.BigMapOpen and MutinyMap.BigMapOpen() then return end
	if MutinyHUD.Hidden(ID) then return end
	if chifumas and chifumas.Laws then return end

	local ox, oy, scale = MutinyHUD.Origin(ID)
	local ss = MutinyHUD.DesignScale() * scale
	local w, h = DESIGN_W * ss, DESIGN_H * ss
	if w < 8 or h < 8 then return end

	local ft = FrameTime()

	local targetA = ply:Alive() and 1 or 0.4
	alphaCur = alphaCur + (targetA - alphaCur) * math.min(ft * 6, 1)

	local spanTarget = (config.MinimapSpan or 1600) * math.Clamp(cvZoom:GetFloat(), 0.5, 2)
	if ply:InVehicle() then
		spanTarget = spanTarget * (config.VehicleZoomOut or 1.35)
	end
	if spanCur <= 0 then spanCur = spanTarget end
	spanCur = spanCur + (spanTarget - spanCur) * math.min(ft * 5, 1)

	local eyeYaw = ply:EyeAngles().y
	local targetYaw = cvRotate:GetBool() and eyeYaw or 90
	yawCur = math.NormalizeAngle(yawCur + math.AngleDifference(targetYaw, yawCur) * math.min(ft * 12, 1))

	local rad = math.rad(yawCur)
	local upX, upY = math.cos(rad), math.sin(rad)

	local pos = ply:GetPos()
	local upp = spanCur / w

	TR.tPx, TR.tPy = pos.x, pos.y
	TR.tCx = ox + w * 0.5
	TR.tCy = oy + h * 0.62
	TR.tRx, TR.tRy = upY, -upX
	TR.tUx, TR.tUy = upX, upY
	TR.tUpp = upp
	TR.tInv = 1 / upp

	local pad = 10 * ss
	TR.tX1, TR.tY1, TR.tX2, TR.tY2 = ox + pad, oy + pad, ox + w - pad, oy + h - pad
	TR.tCullSq = (spanCur * 2.5) * (spanCur * 2.5)

	TR.tUnderZ = config.UndergroundZ or -330
	TR.tUnder = pos.z < TR.tUnderZ

	local theme = XeninUI and XeninUI.Theme
	local accent = theme and theme.Accent or COL.accentFallback

	local wp = MutinyMap.GetWaypoint and MutinyMap.GetWaypoint() or nil
	if wp and not wp.pos then wp = nil end
	local route = MutinyMap.GetRoute and MutinyMap.GetRoute() or nil

	local rr = 14 * ss
	local border = math.max(2, 2 * ss)

	surface.SetAlphaMultiplier(alphaCur)

	EnsureRounded(outerPoly, outerCache, ox - border, oy - border, w + border * 2, h + border * 2, rr + border)
	EnsureRounded(innerPoly, innerCache, ox, oy, w, h, rr)

	draw.NoTexture()
	surface.SetDrawColor(COL.borderCol.r, COL.borderCol.g, COL.borderCol.b, COL.borderCol.a)
	surface.DrawPoly(outerPoly)

	render.ClearStencil()
	render.SetStencilEnable(true)
	render.SetStencilWriteMask(255)
	render.SetStencilTestMask(255)
	render.SetStencilReferenceValue(1)
	render.SetStencilCompareFunction(STENCIL_ALWAYS)
	render.SetStencilPassOperation(STENCIL_REPLACE)
	render.SetStencilFailOperation(STENCIL_KEEP)
	render.SetStencilZFailOperation(STENCIL_KEEP)

	draw.NoTexture()
	surface.SetDrawColor(COL.bgCol.r, COL.bgCol.g, COL.bgCol.b, COL.bgCol.a)
	surface.DrawPoly(innerPoly)

	render.SetStencilCompareFunction(STENCIL_EQUAL)
	render.SetStencilPassOperation(STENCIL_KEEP)

	local cap = MutinyMap.Capture
	local layer = 1
	if TR.tUnder and cap and cap.Ready and cap.Ready(2) then
		layer = 2
	end
	local capMat = cap and cap.Material and cap.Material(layer) or nil
	local capReady = cap and cap.Ready and cap.Ready(layer) or false

	if capReady and capMat and cap.WorldToUV then
		local v = quad[1]
		local wx, wy = MapToWorld(ox, oy)
		v.x, v.y = ox, oy
		v.u, v.v = cap.WorldToUV(wx, wy)

		v = quad[2]
		wx, wy = MapToWorld(ox + w, oy)
		v.x, v.y = ox + w, oy
		v.u, v.v = cap.WorldToUV(wx, wy)

		v = quad[3]
		wx, wy = MapToWorld(ox + w, oy + h)
		v.x, v.y = ox + w, oy + h
		v.u, v.v = cap.WorldToUV(wx, wy)

		v = quad[4]
		wx, wy = MapToWorld(ox, oy + h)
		v.x, v.y = ox, oy + h
		v.u, v.v = cap.WorldToUV(wx, wy)

		surface.SetMaterial(capMat)
		surface.SetDrawColor(255, 255, 255, 255)
		surface.DrawPoly(quad)
	else
		local g = math.max(12, 64 * ss)
		surface.SetDrawColor(255, 255, 255, 9)

		local gx = ox - ((TR.tPx * TR.tInv) % g)
		while gx < ox + w do
			if gx >= ox then
				surface.DrawRect(gx, oy, 1, h)
			end
			gx = gx + g
		end

		local gy = oy - ((-TR.tPy * TR.tInv) % g)
		while gy < oy + h do
			if gy >= oy then
				surface.DrawRect(ox, gy, w, 1)
			end
			gy = gy + g
		end

		local pr = 0
		if cap and cap.Progress then
			pr = math.Clamp(tonumber(cap.Progress(layer)) or 0, 0, 1)
		end

		local cx0, cy0 = ox + w * 0.5, oy + h * 0.44
		local rad0 = 24 * ss
		local th = math.max(2, 3 * ss)

		draw.NoTexture()
		surface.SetDrawColor(255, 255, 255, 18)
		for i = 1, SEG do
			DrawThickLine(cx0 + segX[i - 1] * rad0, cy0 + segY[i - 1] * rad0, cx0 + segX[i] * rad0, cy0 + segY[i] * rad0, th)
		end

		local fill = math.floor(pr * SEG + 0.5)
		surface.SetDrawColor(accent.r, accent.g, accent.b, 235)
		for i = 1, fill do
			DrawThickLine(cx0 + segX[i - 1] * rad0, cy0 + segY[i - 1] * rad0, cx0 + segX[i] * rad0, cy0 + segY[i] * rad0, th)
		end

		draw.SimpleText(math.floor(pr * 100) .. "%", MutinyHUD.Font(13, ss), cx0, cy0, MutinyHUD.Fade(COL.textCol, 1), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText("MAPPING", MutinyHUD.Font(13, ss), cx0, cy0 + rad0 + 14 * ss, MutinyHUD.Fade(COL.dimCol, 1), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	if route and istable(route.points) and #route.points >= 2 then
		local pts = route.points
		local n = #pts
		local step = math.max(1, math.ceil(n / 80))
		local th = math.max(2, 3 * ss)

		draw.NoTexture()
		surface.SetDrawColor(accent.r, accent.g, accent.b, route.straight and 130 or 220)

		local lx, ly
		local i = 1
		while i <= n do
			local p = pts[i]
			if p then
				local sx, sy = WorldToMap(p.x, p.y)
				if lx then
					local out = (sx < ox and lx < ox) or (sx > ox + w and lx > ox + w) or (sy < oy and ly < oy) or (sy > oy + h and ly > oy + h)
					if not out then
						DrawThickLine(lx, ly, sx, sy, th)
					end
				end
				lx, ly = sx, sy
			end
			if i == n then break end
			i = math.min(i + step, n)
		end
	end

	local steps = 8
	local depth = 14 * ss
	local strip = depth / steps
	for i = 1, steps do
		local f = (steps - i + 1) / steps
		surface.SetDrawColor(0, 0, 0, math.floor(34 * f * f))
		local o = (i - 1) * strip
		surface.DrawRect(ox, oy + o, w, strip + 1)
		surface.DrawRect(ox, oy + h - o - strip, w, strip + 1)
		surface.DrawRect(ox + o, oy, strip + 1, h)
		surface.DrawRect(ox + w - o - strip, oy, strip + 1, h)
	end

	surface.SetDrawColor(255, 255, 255, 10)
	surface.DrawRect(ox, oy, w, math.max(1, math.floor(ss)))

	colN = 0

	local blips = MutinyMap.Blips
	if blips and blips.Iterate then
		pcall(blips.Iterate, Collect)
	end

	for i = colN + 1, orderN do
		order[i] = nil
	end
	orderN = colN

	if colN > 0 then
		table.sort(order, BlipCompare)

		render.PushFilterMag(TEXFILTER.ANISOTROPIC)
		render.PushFilterMin(TEXFILTER.ANISOTROPIC)

		local bs = 22 * ss * (MutinyMap.IconScale and MutinyMap.IconScale() or 1)
		local bo = bs * 0.42

		for i = math.min(colN, MAX_BLIPS), 1, -1 do
			local e = order[i]
			local col = e.color or (e.cat and catColor[e.cat]) or COL.whiteCol
			local oth = e.oth

			if e.inr then
				local mat = MutinyNPCIcons.Get(e.icon)
				if mat then
					DrawIconDisc(mat, e.x, e.y, bs, col, oth and 0.55 or 1)
					if oth then
						DrawLevelBadge(e.x + bo, e.y + bo, ss)
					end
				else
					DrawDot(e.x, e.y, 4 * ss, col, oth and 0.55 or 1)
					if oth then
						DrawLevelBadge(e.x + 4 * ss, e.y + 4 * ss, ss)
					end
				end
			else
				DrawDot(math.Clamp(e.x, TR.tX1, TR.tX2), math.Clamp(e.y, TR.tY1, TR.tY2), 3.2 * ss, col, oth and 0.55 or 0.75)
			end
		end

		render.PopFilterMag()
		render.PopFilterMin()
	end

	if wp then
		local sx, sy = WorldToMap(wp.pos.x, wp.pos.y)
		local inr = sx >= TR.tX1 and sx <= TR.tX2 and sy >= TR.tY1 and sy <= TR.tY2

		if not inr then
			sx = math.Clamp(sx, TR.tX1, TR.tX2)
			sy = math.Clamp(sy, TR.tY1, TR.tY2)
		end

		local a = inr and 1 or 0.75
		local mat = MutinyNPCIcons.Get(wp.icon) or MutinyNPCIcons.Get("map_waypoint")

		render.PushFilterMag(TEXFILTER.ANISOTROPIC)
		render.PushFilterMin(TEXFILTER.ANISOTROPIC)
		if mat then
			DrawIconAt(mat, sx, sy, (inr and 24 or 19) * ss * (MutinyMap.IconScale and MutinyMap.IconScale() or 1), COL.waypointCol, a)
		else
			DrawDot(sx, sy, 4.5 * ss, COL.waypointCol, a)
		end
		render.PopFilterMag()
		render.PopFilterMin()
	end

	DrawChevron(TR.tCx, TR.tCy, 21 * ss, eyeYaw - yawCur)

	render.SetStencilEnable(false)

	local bubR = 9 * ss
	local rcx, rcy = ox + w * 0.5, oy + h * 0.5
	local vx, vy = TR.tRy, -TR.tUy
	local margin = bubR + 4 * ss
	local t = 1e9

	if vx > 0.0001 then
		t = math.min(t, (ox + w - margin - rcx) / vx)
	elseif vx < -0.0001 then
		t = math.min(t, (ox + margin - rcx) / vx)
	end
	if vy > 0.0001 then
		t = math.min(t, (oy + h - margin - rcy) / vy)
	elseif vy < -0.0001 then
		t = math.min(t, (oy + margin - rcy) / vy)
	end
	if t > 1e8 then t = 0 end

	local nx, ny = rcx + vx * t, rcy + vy * t
	draw.RoundedBox(bubR + 1, nx - bubR - 1, ny - bubR - 1, bubR * 2 + 2, bubR * 2 + 2, MutinyHUD.Fade(COL.whiteCol, 1, 0.08))
	draw.RoundedBox(bubR, nx - bubR, ny - bubR, bubR * 2, bubR * 2, MutinyHUD.Fade(COL.northBgCol, 1))
	draw.SimpleText("N", MutinyHUD.Font(12, ss), nx, ny, MutinyHUD.Fade(COL.textCol, 1), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)


	surface.SetAlphaMultiplier(1)
end)

