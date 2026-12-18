-- oink.industries
-- lua source: mutiny/map.bigmap
local config = MutinyMap.Config or {}

local mathClamp = math.Clamp
local mathRound = math.Round
local mathFloor = math.floor
local mathCeil = math.ceil
local mathMin = math.min
local mathMax = math.max
local mathAbs = math.abs
local mathSqrt = math.sqrt
local mathSin = math.sin
local mathCos = math.cos
local mathRad = math.rad
local mathDeg = math.deg
local mathAtan2 = math.atan2

local keyCv = GetConVar("mutiny_map_key")
local declutterCv = CreateClientConVar("mutiny_map_declutter", "0", true, false, "", 0, 1)
local pitchCv = CreateClientConVar("mutiny_map_pitch", "58", true, false, "", 25, 89)

local frame
local built = false
local lastToggle = 0
local BuildFrame
local M = {}

local function TypingFocused()
	if not IsValid(frame) then return false end
	local search = frame.Search
	if IsValid(search) and IsValid(search.textentry) and search.textentry:HasFocus() then
		return true
	end
	return false
end

function M.IsOpen()
	return IsValid(frame)
end

function M.Open()
	if IsValid(frame) then
		frame:MakePopup()
		frame:MoveToFront()
		return
	end

	if not built or (_lplualoader and _lplualoader.status ~= "finished") then
		surface.PlaySound("common/wpn_denyselect.wav")
		return
	end

	if not IsValid(LocalPlayer()) then return end

	BuildFrame()
end

function M.Close()
	if not IsValid(frame) then return end
	if frame.ClosingAnim then return end

	frame.AnimStart = nil
	frame.ClosingAnim = RealTime()
	frame:SetMouseInputEnabled(false)
	frame:SetKeyboardInputEnabled(false)
end

function M.Toggle()
	local now = RealTime()
	if now - lastToggle < 0.2 then return end
	lastToggle = now

	if IsValid(frame) then
		M.Close()
	else
		M.Open()
	end
end

function M.Unload()
	if IsValid(frame) then frame:Remove() end
end

hook.Add("OnScreenSizeChanged", "MutinyMap.BigMapResize", function()
	if IsValid(frame) then
		frame:SetSize(ScrW(), ScrH())
		frame:SetPos(0, 0)
	end
end)

local function Setup()
	local Capture = MutinyMap.Capture or {}

	local cvFlipH = GetConVar("mutiny_map_fliph")
	local cvFlipV = GetConVar("mutiny_map_flipv")

	local ugZ = config.UndergroundZ or -330

	local fbBackground = Color(24, 24, 27)
	local fbNavbar = Color(33, 33, 37)
	local fbPrimary = Color(41, 41, 46)
	local fbAccent = Color(158, 53, 210)
	local fbRed = Color(214, 84, 84)
	local emptyTheme = {}

	local accent = fbAccent
	local navbar = fbNavbar
	local primary = fbPrimary
	local bgCol = fbBackground

	local colText = Color(220, 220, 220)
	local colMuted = Color(150, 150, 150)
	local colDim = Color(105, 105, 105)
	local colShadow = Color(0, 0, 0, 200)
	local colOutline = Color(255, 255, 255, 10)
	local rowHover = Color(255, 255, 255, 16)
	local gradBottom = Color(0, 0, 0, 170)
	local gradClear = Color(0, 0, 0, 0)
	local arcBg = Color(255, 255, 255, 18)
	local chevOut = Color(10, 12, 16, 235)
	local washCol = Color(16, 14, 22, 70)

	local colScratch = Color(255, 255, 255, 255)
	local colScratch2 = Color(255, 255, 255, 255)
	local ringCol = Color(255, 255, 255, 255)
	local ringInner = Color(255, 255, 255, 255)
	local tipFill = Color(33, 33, 37, 235)
	local tipText = Color(235, 235, 235, 255)
	local tipMuted = Color(150, 150, 150, 255)
	local badgeCol = Color(20, 20, 24, 220)
	local areaLabelCol = Color(255, 255, 255, 70)
	local areaStripCol = Color(255, 255, 255, 255)
	local areaLift = {}

	local matGlow = Material("sprites/light_glow02_add")

	local function S(v)
		return mathRound(v * (ScrH() / 1080))
	end

	local fonts = {}

	local function RefreshFonts()
		local function make(size)
			local n = mathClamp(mathRound(size * (ScrH() / 1080)), 6, 100)
			XeninUI:CreateFont("JobCreator:" .. n, n)
			XeninUI:CreateFont("JobCreator:" .. n .. "B", n)
			return "JobCreator:" .. n, "JobCreator:" .. n .. "B"
		end

		fonts.small, fonts.smallB = make(13)
		fonts.body, fonts.bodyB = make(15)
		fonts.mid, fonts.midB = make(17)
		fonts.big, fonts.bigB = make(20)
	end

	local catLabels = {}
	local catColors = {}
	local catList = {}
	local cats = istable(config.Categories) and config.Categories or {}

	for i = 1, #cats do
		local c = cats[i]
		if istable(c) and c.key then
			catList[#catList + 1] = c
			catLabels[c.key] = c.label or c.key
			catColors[c.key] = c.color or fbAccent
		end
	end

	local mapTitle
	do
		local name = MutinyMap.MapName and MutinyMap.MapName() or "city"
		name = string.gsub(name, "^rp_", "")
		name = string.gsub(name, "_", " ")
		mapTitle = string.upper(name)
	end

	local hintShow = cookie.GetString("mutiny_map_hinted", "") == ""
	local legendCollapsed = cookie.GetString("mutiny_map_legend", "") == "1"

	local camX, camY
	local span, spanTarget = 4200, 4200
	local mode3D = false
	local layer = 1
	local yawCur, yawTarget = 0, 0
	local pitchCur, pitchTarget = 90, 90
	local velPxX, velPxY = 0, 0
	local flyActive = false
	local flyX, flyY, flySpan = 0, 0, 0
	local highlightX, highlightY, highlightUntil = 0, 0, 0
	local anchorWX, anchorWY, anchorLX, anchorLY = 0, 0, 0, 0
	local zoomAnchored = false

	local cw, ch = 1, 1
	local psx, psy = 0, 0
	local pxScale = 1
	local live3D = false
	local groundZ = 0
	local layerReady = false
	local layerMat
	local hoverIdx
	local dashDrawn = 0
	local clockStr = ""
	local stripRight = ""
	local stripLeft
	local stripLeftName
	local stripLeftCol
	local catCounts = {}
	local catCountStr = {}
	local countTmp = {}
	local catExpanded = {}
	local legendRows = {}
	local legendRowN = 0
	local legendScroll = 0
	local legendContentH = 0
	local legendViewH = 0
	local poiPool = {}
	local poiOrder = {}
	local poiN = 0
	local poiPx, poiPy = 0, 0

	hook.Add("MutinyMap.WaypointChanged", "MutinyMap.HintSeen", function()
		if not hintShow then return end
		if isfunction(MutinyMap.GetWaypoint) and MutinyMap.GetWaypoint() ~= nil then
			hintShow = false
			cookie.Set("mutiny_map_hinted", "1")
		end
	end)

	local function CatVisible(cat)
		local B = MutinyMap.Blips
		if B and isfunction(B.CatVisible) then
			return B.CatVisible(cat)
		end
		return true
	end

	local function SetCatVisible(cat, vis)
		local B = MutinyMap.Blips
		if B and isfunction(B.SetCatVisible) then
			B.SetCatVisible(cat, vis)
		end
	end

	local function MaxSpan()
		local info = MutinyMap.MapInfo()
		if istable(info) and info.mins then
			return mathMax(info.maxs.x - info.mins.x, info.maxs.y - info.mins.y) * 1.1
		end
		return 20000
	end

	local function ClampCam()
		local info = MutinyMap.MapInfo()
		if not (istable(info) and info.mins) then return end
		camX = mathClamp(camX or 0, info.mins.x, info.maxs.x)
		camY = mathClamp(camY or 0, info.mins.y, info.maxs.y)
	end

	local basisYaw, basisPitch
	local bFX, bFY, bFZ = 0, 0, -1
	local bRX, bRY, bRZ = 1, 0, 0
	local bUX, bUY, bUZ = 0, 1, 0
	local function UpdateBasis()
		if basisYaw == yawCur and basisPitch == pitchCur then return end

		basisYaw = yawCur
		basisPitch = pitchCur

		local sp, cp = mathSin(mathRad(pitchCur)), mathCos(mathRad(pitchCur))
		local sy, cy = mathSin(mathRad(90 + yawCur)), mathCos(mathRad(90 + yawCur))

		bFX, bFY, bFZ = cp * cy, cp * sy, -sp
		bRX, bRY, bRZ = sy, -cy, 0
		bUX, bUY, bUZ = sp * cy, sp * sy, cp
	end

	local function Project(wx, wy, wz)
		if live3D then
			local sx, sy = Capture.ProjectLive(wx, wy, wz or groundZ)
			if not sx then return nil end
			return sx - psx, sy - psy
		end

		return cw * 0.5 + (wx - camX) * pxScale, ch * 0.5 - (wy - camY) * pxScale
	end

	local function LiveUnproject(w, h, lx, ly)
		UpdateBasis()

		if bFZ > -0.05 then return camX, camY end

		local fh = (cvFlipH and cvFlipH:GetBool()) and -1 or 1
		local fv = (cvFlipV and cvFlipV:GetBool()) and -1 or 1
		local halfWide = span * 0.5
		local halfTall = halfWide * h / w
		local ru = ((lx / w) * 2 - 1) * halfWide
		local rv = -(((ly / h) * 2 - 1) * halfTall)
		local rx, ry, rz = bRX * fh, bRY * fh, bRZ * fh
		local ux, uy, uz = bUX * fv, bUY * fv, bUZ * fv
		local t = -(rz * ru + uz * rv) / bFZ

		return camX + rx * ru + ux * rv + bFX * t, camY + ry * ru + uy * rv + bFY * t
	end

	local function PanStep(dxPx, dyPx, w)
		local per = span / mathMax(w, 1)

		if not live3D then
			return -dxPx * per, dyPx * per
		end

		UpdateBasis()

		local fh = (cvFlipH and cvFlipH:GetBool()) and -1 or 1
		local fv = (cvFlipV and cvFlipV:GetBool()) and -1 or 1
		local upLen = mathSqrt(bUX * bUX + bUY * bUY)
		if upLen < 0.05 then upLen = 1 end

		local sinP = mathMax(mathSin(mathRad(pitchCur)), 0.2)
		local perY = per / sinP
		local ugx, ugy = bUX / upLen * fv, bUY / upLen * fv
		local rgx, rgy = bRX * fh, bRY * fh

		return -dxPx * per * rgx + dyPx * perY * ugx, -dxPx * per * rgy + dyPx * perY * ugy
	end

	local function BlipSize()
		local base
		if span > 11000 then
			base = 26
		elseif span > 7000 then
			base = 30
		elseif span > 3800 then
			base = 34
		else
			base = 38
		end

		local scale = isfunction(MutinyMap.IconScale) and MutinyMap.IconScale() or 1

		return mathMax(mathRound(base * scale * (ScrH() / 1080)), 14)
	end

	local function OtherLayer(z)
		return ((z or 0) < ugZ) ~= (layer == 2)
	end

	local ringX, ringY, ringR, ringThick = 0, 0, 0, 0

	local ringMask = function()
		XeninUI:DrawCircle(ringX, ringY, ringR - ringThick, 32, ringInner)
	end

	local ringDraw = function()
		XeninUI:DrawCircle(ringX, ringY, ringR, 32, ringCol)
	end

	local function DrawRing(x, y, radius, thick, r, g, b, a)
		if radius <= thick + 1 then return end
		ringX, ringY, ringR, ringThick = x, y, radius, thick
		ringCol.r, ringCol.g, ringCol.b, ringCol.a = r, g, b, a
		XeninUI:MaskInverse(ringMask, ringDraw)
	end

	local zx, zy = {}, {}
	local triPoly = { { x = 0, y = 0 }, { x = 0, y = 0 }, { x = 0, y = 0 } }

	local function FillPoly(n, r, g, b, a)
		local minx, miny, maxx, maxy = zx[1], zy[1], zx[1], zy[1]
		for i = 2, n do
			if zx[i] < minx then minx = zx[i] end
			if zx[i] > maxx then maxx = zx[i] end
			if zy[i] < miny then miny = zy[i] end
			if zy[i] > maxy then maxy = zy[i] end
		end

		if maxx < -20 or minx > cw + 20 or maxy < -20 or miny > ch + 20 then return end

		render.SetStencilWriteMask(1)
		render.SetStencilTestMask(1)
		render.SetStencilReferenceValue(1)
		render.ClearStencil()
		render.SetStencilEnable(true)
		render.SetStencilCompareFunction(STENCIL_NEVER)
		render.SetStencilFailOperation(STENCIL_INVERT)
		render.SetStencilZFailOperation(STENCIL_KEEP)
		render.SetStencilPassOperation(STENCIL_KEEP)

		draw.NoTexture()
		surface.SetDrawColor(255, 255, 255, 255)

		local ax, ay = zx[1], zy[1]
		for i = 2, n - 1 do
			local bx, by = zx[i], zy[i]
			local cx, cy = zx[i + 1], zy[i + 1]
			local cross = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay)
			if mathAbs(cross) > 0.5 then
				triPoly[1].x = ax
				triPoly[1].y = ay
				if cross > 0 then
					triPoly[2].x = bx
					triPoly[2].y = by
					triPoly[3].x = cx
					triPoly[3].y = cy
				else
					triPoly[2].x = cx
					triPoly[2].y = cy
					triPoly[3].x = bx
					triPoly[3].y = by
				end
				surface.DrawPoly(triPoly)
			end
		end

		render.SetStencilCompareFunction(STENCIL_EQUAL)
		render.SetStencilFailOperation(STENCIL_KEEP)

		surface.SetDrawColor(r, g, b, a)
		local dx1, dy1 = mathMax(minx, 0), mathMax(miny, 0)
		surface.DrawRect(dx1, dy1, mathMin(maxx, cw) - dx1, mathMin(maxy, ch) - dy1)

		render.SetStencilEnable(false)
	end

	local function OutlinePoly(n, r, g, b, a)
		draw.NoTexture()
		surface.SetDrawColor(r, g, b, a)

		local th = mathMax(2, S(2))

		for i = 1, n do
			local j = i % n + 1
			local x1, y1, x2, y2 = zx[i], zy[i], zx[j], zy[j]
			local outside = (x1 < -20 and x2 < -20) or (x1 > cw + 20 and x2 > cw + 20)
				or (y1 < -20 and y2 < -20) or (y1 > ch + 20 and y2 > ch + 20)
			if not outside then
				local dx, dy = x2 - x1, y2 - y1
				local len = mathSqrt(dx * dx + dy * dy)
				if len > 1 then
					surface.DrawTexturedRectRotated((x1 + x2) * 0.5, (y1 + y2) * 0.5, len, th, mathDeg(mathAtan2(y1 - y2, x2 - x1)))
				end
			end
		end
	end

	local function DashSegment(x1, y1, x2, y2, cum, off, th)
		local dx, dy = x2 - x1, y2 - y1
		local len = mathSqrt(dx * dx + dy * dy)
		if len < 1 then return cum end

		local outside = (x1 < -40 and x2 < -40) or (x1 > cw + 40 and x2 > cw + 40)
			or (y1 < -40 and y2 < -40) or (y1 > ch + 40 and y2 > ch + 40)
		if outside then return cum + len end

		local ix, iy = dx / len, dy / len
		local ang = mathDeg(mathAtan2(y1 - y2, x2 - x1))
		local dEnd = cum + len
		local period = 26
		local dashLen = 15
		local t = off + mathFloor((cum - off) / period) * period

		while t < dEnd and dashDrawn < 500 do
			local a = mathMax(t, cum)
			local b = mathMin(t + dashLen, dEnd)
			if b > a then
				dashDrawn = dashDrawn + 1
				surface.DrawTexturedRectRotated(x1 + ix * ((a + b) * 0.5 - cum), y1 + iy * ((a + b) * 0.5 - cum), b - a, th, ang)
			end
			t = t + period
		end

		return dEnd
	end

	local function PaintFlat(w, h, info)
		if not (istable(info) and info.mins) then
			surface.SetDrawColor(navbar.r, navbar.g, navbar.b, 255)
			surface.DrawRect(0, 0, w, h)
			return
		end

		local x1, y1 = Project(info.mins.x, info.maxs.y, groundZ)
		local x2, y2 = Project(info.maxs.x, info.mins.y, groundZ)

		if layerReady and layerMat and isfunction(Capture.WorldToUV) then
			local u1, v1 = Capture.WorldToUV(info.mins.x, info.maxs.y)
			local u2, v2 = Capture.WorldToUV(info.maxs.x, info.mins.y)
			surface.SetMaterial(layerMat)
			surface.SetDrawColor(255, 255, 255, 255)
			surface.DrawTexturedRectUV(x1, y1, x2 - x1, y2 - y1, u1, v1, u2, v2)
		else
			local rx1, ry1 = mathMax(x1, 0), mathMax(y1, 0)
			local rw = mathMin(x2, w) - rx1
			local rh = mathMin(y2, h) - ry1

			if rw > 0 and rh > 0 then
				surface.SetDrawColor(navbar.r, navbar.g, navbar.b, 255)
				surface.DrawRect(rx1, ry1, rw, rh)

				surface.SetDrawColor(255, 255, 255, 7)

				local step = 512
				local halfTallW = span * 0.5 * h / w
				local n = 0
				local gx = mathCeil(mathMax(camX - span * 0.5, info.mins.x) / step) * step
				local gxMax = mathMin(camX + span * 0.5, info.maxs.x)

				while gx <= gxMax and n < 160 do
					local lx = w * 0.5 + (gx - camX) * pxScale
					if lx >= rx1 and lx <= rx1 + rw then
						surface.DrawRect(lx, ry1, 1, rh)
					end
					gx = gx + step
					n = n + 1
				end

				n = 0
				local gy = mathCeil(mathMax(camY - halfTallW, info.mins.y) / step) * step
				local gyMax = mathMin(camY + halfTallW, info.maxs.y)

				while gy <= gyMax and n < 160 do
					local ly = h * 0.5 - (gy - camY) * pxScale
					if ly >= ry1 and ly <= ry1 + rh then
						surface.DrawRect(rx1, ly, rw, 1)
					end
					gy = gy + step
					n = n + 1
				end
			end
		end

		surface.SetDrawColor(accent.r, accent.g, accent.b, 40)
		surface.DrawOutlinedRect(x1, y1, x2 - x1, y2 - y1)
	end

	local function DrawProgress(w, h)
		local prog = isfunction(Capture.Progress) and Capture.Progress(layer) or 0
		local cx, cy = w * 0.5, h * 0.5 - S(12)

		XeninUI:DrawArc(cx, cy, 0, 360, S(36), arcBg, 64)
		XeninUI:DrawArc(cx, cy, 270, prog * 360, S(36), accent, 64)
		XeninUI:DrawCircle(cx, cy, S(29), 48, bgCol)
		draw.SimpleText(mathFloor(prog * 100) .. "%", fonts.midB, cx, cy, colText, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText(layer == 2 and "MAPPING THE UNDERGROUND" or "MAPPING THE CITY", fonts.smallB, cx, cy + S(54), colMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	local function DrawTurf(w, h)
		local B = MutinyMap.Blips
		if not (B and isfunction(B.Zones)) then return end

		local zones = B.Zones()
		if not istable(zones) then return end

		local showLabels = span < 15000

		for i = 1, #zones do
			local z = zones[i]
			local col = IsColor(z.color) and z.color or accent

			if istable(z.points) then
				local pts = z.points
				local total = mathMin(#pts, 32)
				local zc = z.minZ or groundZ
				local n = 0

				for j = 1, total do
					local p = pts[j]
					local lx, ly = Project(p.x, p.y, zc)
					if not lx then
						n = 0
						break
					end
					n = n + 1
					zx[n], zy[n] = lx, ly
				end

				if n >= 3 then
					FillPoly(n, col.r, col.g, col.b, 22)
					OutlinePoly(n, col.r, col.g, col.b, 130)

					if showLabels and z.ownerName then
						local sxSum, sySum = 0, 0
						for j = 1, n do
							sxSum = sxSum + zx[j]
							sySum = sySum + zy[j]
						end

						local lx, ly = sxSum / n, sySum / n
						if lx > -40 and lx < cw + 40 and ly > -40 and ly < ch + 40 then
							colScratch.r, colScratch.g, colScratch.b, colScratch.a = col.r, col.g, col.b, 235
							draw.SimpleTextOutlined(z.ownerName, fonts.smallB, lx, ly, colScratch, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, colShadow)
						end
					end
				end
			end
		end
	end

	local areaUpper = {}
	local areaZ = 0
	local areaAlpha = 0

	local function AreaLift(col)
		if not col then return 255, 255, 255 end

		local l = areaLift[col]
		if not l then
			l = {}
			local m = mathMax(col.r, col.g, col.b)
			if m > 0 and m < 150 then
				local s = 150 / m
				l[1] = mathMin(mathRound(col.r * s), 255)
				l[2] = mathMin(mathRound(col.g * s), 255)
				l[3] = mathMin(mathRound(col.b * s), 255)
			else
				l[1] = col.r
				l[2] = col.g
				l[3] = col.b
			end
			areaLift[col] = l
		end

		return l[1], l[2], l[3]
	end

	local areaCb = function(name, x1, y1, x2, y2, underground, color, label)
		if (underground == true) ~= (layer == 2) then return end

		local px1, py1 = Project(x1, y2, areaZ)
		local px2, py2 = Project(x2, y2, areaZ)
		local px3, py3 = Project(x2, y1, areaZ)
		local px4, py4 = Project(x1, y1, areaZ)
		if not (px1 and px2 and px3 and px4) then return end

		local r, g, b = AreaLift(color)

		if live3D then
			zx[1], zy[1] = px1, py1
			zx[2], zy[2] = px2, py2
			zx[3], zy[3] = px3, py3
			zx[4], zy[4] = px4, py4

			FillPoly(4, r, g, b, 14)
			OutlinePoly(4, r, g, b, 70)
		else
			local bx, by = mathMin(px1, px3), mathMin(py1, py3)
			local bw, bh = mathAbs(px3 - px1), mathAbs(py3 - py1)
			if bx > cw or by > ch or bx + bw < 0 or by + bh < 0 then return end

			surface.SetDrawColor(r, g, b, 14)
			surface.DrawRect(bx, by, bw, bh)
			surface.SetDrawColor(r, g, b, 70)
			surface.DrawOutlinedRect(bx, by, bw, bh, mathMax(1, S(1)))
		end

		if areaAlpha < 2 or label == false then return end

		local lx, ly = Project((x1 + x2) * 0.5, (y1 + y2) * 0.5, areaZ)
		if not lx then return end
		if lx < -120 or lx > cw + 120 or ly < -20 or ly > ch + 20 then return end

		local up = areaUpper[name]
		if not up then
			up = string.upper(name)
			areaUpper[name] = up
		end

		areaLabelCol.r, areaLabelCol.g, areaLabelCol.b, areaLabelCol.a = r, g, b, areaAlpha

		draw.SimpleTextOutlined(up, fonts.smallB, lx, ly, areaLabelCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, colShadow)
	end

	local function DrawAreas(w, h)
		if not isfunction(MutinyMap.AreaEach) then return end

		areaAlpha = mathRound(mathClamp((span - 1200) / 1800, 0, 1) * 150)
		areaZ = (layer == 2) and (ugZ - 100) or groundZ

		MutinyMap.AreaEach(areaCb)
	end

	local function DrawRoutePath(w, h)
		local wp = isfunction(MutinyMap.GetWaypoint) and MutinyMap.GetWaypoint() or nil
		if not wp then return end

		local route = isfunction(MutinyMap.GetRoute) and MutinyMap.GetRoute() or nil
		local off = (RealTime() * 34) % 26
		local th = mathMax(2, S(3))

		dashDrawn = 0
		draw.NoTexture()

		if route and not route.straight and istable(route.points) and #route.points >= 2 then
			local pts = route.points
			local prevX, prevY = Project(pts[1].x, pts[1].y, pts[1].z)
			local cum = 0

			for j = 2, #pts do
				local p = pts[j]
				local lx, ly = Project(p.x, p.y, p.z)
				if prevX and lx then
					surface.SetDrawColor(accent.r, accent.g, accent.b, OtherLayer(p.z) and 94 or 235)
					cum = DashSegment(prevX, prevY, lx, ly, cum, off, th)
				end
				prevX, prevY = lx, ly
			end
		else
			local lp = LocalPlayer()
			if IsValid(lp) then
				local p = lp:GetPos()
				if p.x > -30000 and p.y > -30000 then
					local x1, y1 = Project(p.x, p.y, p.z)
					local x2, y2 = Project(wp.pos.x, wp.pos.y, wp.pos.z)
					if x1 and x2 then
						surface.SetDrawColor(accent.r, accent.g, accent.b, 120)
						DashSegment(x1, y1, x2, y2, 0, off, th)
					end
				end
			end
		end
	end

	local function DrawWaypointPin(w, h)
		local wp = isfunction(MutinyMap.GetWaypoint) and MutinyMap.GetWaypoint() or nil
		if not wp then return end

		local lx, ly = Project(wp.pos.x, wp.pos.y, wp.pos.z)
		if not lx then return end
		if lx < -60 or lx > w + 60 or ly < -60 or ly > h + 60 then return end

		local t = (RealTime() % 1.6) / 1.6
		DrawRing(lx, ly, S(10) + t * S(30), mathMax(2, S(2)), accent.r, accent.g, accent.b, (1 - t) * 190)

		colScratch.r, colScratch.g, colScratch.b, colScratch.a = accent.r, accent.g, accent.b, 220
		XeninUI:DrawCircle(lx, ly, S(4), 20, colScratch)

		local sz = S(34)
		local bob = mathSin(RealTime() * 2.4) * S(2)
		local mat = MutinyNPCIcons.Get(wp.icon) or MutinyNPCIcons.Get("map_waypoint")

		if mat then
			surface.SetMaterial(mat)
			surface.SetDrawColor(0, 0, 0, 160)
			surface.DrawTexturedRect(lx - sz * 0.5 + 1, ly - sz - S(4) + bob + 1, sz, sz)
			surface.SetDrawColor(255, 255, 255, 255)
			surface.DrawTexturedRect(lx - sz * 0.5, ly - sz - S(4) + bob, sz, sz)
		end
	end

	local blipPool = {}
	local blipCount = 0
	local blipKept = {}
	local matPinFallback
	local badgeTri = { { x = 0, y = 0 }, { x = 0, y = 0 }, { x = 0, y = 0 } }

	local iterBlip = function(b)
		if blipCount >= 400 then return end
		if not CatVisible(b.cat) then return end

		local pri = mathClamp(mathRound(b.priority or ((b.kind == "static") and 5 or 9)), 1, 10)

		local lx, ly = Project(b.x, b.y, b.z)
		if not lx then return end
		if lx < -30 or lx > cw + 30 or ly < -30 or ly > ch + 30 then return end

		blipCount = blipCount + 1

		local e = blipPool[blipCount]
		if not e then
			e = {}
			blipPool[blipCount] = e
		end

		e.lx, e.ly = lx, ly
		e.wx, e.wy, e.wz = b.x, b.y, b.z
		e.icon = b.icon
		e.label = b.label
		e.cat = b.cat
		e.kind = b.kind
		e.pri = pri
		e.hidden = false
		e.other = OtherLayer(b.z)

		local c = b.color or catColors[b.cat]
		e.r = c and c.r or 220
		e.g = c and c.g or 220
		e.b = c and c.b or 220

		local lum = e.r * 0.299 + e.g * 0.587 + e.b * 0.114

		if lum > 150 then
			local m = 150 / lum
			e.dr = mathRound(e.r * m)
			e.dg = mathRound(e.g * m)
			e.db = mathRound(e.b * m)
		else
			e.dr, e.dg, e.db = e.r, e.g, e.b
		end
	end

	local function DrawBlips(canvas, w, h)
		blipCount = 0
		hoverIdx = nil

		local B = MutinyMap.Blips
		if B and isfunction(B.Iterate) then
			B.Iterate(iterBlip)
		end

		if blipCount == 0 then return end

		local sz = BlipSize()

		if declutterCv:GetBool() then
			local keptN = 0
			local spread = (sz * 0.62) * (sz * 0.62)

			for p = 10, 1, -1 do
				for i = 1, blipCount do
					local e = blipPool[i]
					if e.pri == p then
						local clear = true

						for k = 1, keptN do
							local o = blipPool[blipKept[k]]
							local dx, dy = o.lx - e.lx, o.ly - e.ly
							if dx * dx + dy * dy < spread then
								clear = false
								break
							end
						end

						if clear then
							keptN = keptN + 1
							blipKept[keptN] = i
						else
							e.hidden = true
						end
					end
				end
			end
		end

		local mx, my = canvas:CursorPos()
		local hoverOK = canvas.CursorInside and not canvas.LDown and not canvas.RDown

		if hoverOK then
			local bestD = (sz * 0.7) * (sz * 0.7)
			for i = 1, blipCount do
				local e = blipPool[i]
				if not e.hidden then
					local dx, dy = e.lx - mx, e.ly - my
					local d = dx * dx + dy * dy
					if d < bestD then
						bestD = d
						hoverIdx = i
					end
				end
			end
		end

		matPinFallback = MutinyNPCIcons.Get("map_pin_small")

		local showNames = span < 2600

		for i = 1, blipCount do
			local e = blipPool[i]

			if not e.hidden then
				local s = sz
				local a = e.other and 150 or 255

				if i == hoverIdx then
					s = mathRound(sz * 1.2)
					surface.SetMaterial(matGlow)
					surface.SetDrawColor(e.r, e.g, e.b, 130)
					surface.DrawTexturedRect(e.lx - s * 1.4, e.ly - s * 1.4, s * 2.8, s * 2.8)
				end

				local cx = mathRound(e.lx)
				local cy = mathRound(e.ly)

				local pr = mathRound(s * 0.5) + mathMax(1, S(1))
				colScratch.r, colScratch.g, colScratch.b, colScratch.a = 12, 12, 14, e.other and 110 or 210
				draw.RoundedBox(pr, cx - pr, cy - pr, pr * 2, pr * 2, colScratch)

				local dr = mathRound(s * 0.5)
				colScratch.r, colScratch.g, colScratch.b, colScratch.a = e.dr, e.dg, e.db, a
				draw.RoundedBox(dr, cx - dr, cy - dr, dr * 2, dr * 2, colScratch)

				local mat = MutinyNPCIcons.Get(e.icon) or matPinFallback

				if mat then
					local gh = mathMax(mathRound(s * 0.31), 3)
					surface.SetMaterial(mat)

					surface.SetDrawColor(0, 0, 0, mathRound(a * 0.55))
					surface.DrawTexturedRect(cx - gh + 1, cy - gh + 1, gh * 2, gh * 2)

					surface.SetDrawColor(255, 255, 255, a)
					surface.DrawTexturedRect(cx - gh, cy - gh, gh * 2, gh * 2)
				end

				if e.other then
					local bx = e.lx + s * 0.5
					local by = e.ly + s * 0.5

					XeninUI:DrawCircle(bx, by, S(5), 16, badgeCol)

					draw.NoTexture()
					surface.SetDrawColor(255, 255, 255, 220)

					if layer == 1 then
						badgeTri[1].x, badgeTri[1].y = bx - S(3), by - S(2)
						badgeTri[2].x, badgeTri[2].y = bx + S(3), by - S(2)
						badgeTri[3].x, badgeTri[3].y = bx, by + S(2)
					else
						badgeTri[1].x, badgeTri[1].y = bx, by - S(2)
						badgeTri[2].x, badgeTri[2].y = bx + S(3), by + S(2)
						badgeTri[3].x, badgeTri[3].y = bx - S(3), by + S(2)
					end

					surface.DrawPoly(badgeTri)
				end

				if showNames and not e.other and (e.kind == "party" or e.kind == "gang") and isstring(e.label) then
					colScratch2.r, colScratch2.g, colScratch2.b, colScratch2.a = e.r, e.g, e.b, 255
					draw.SimpleTextOutlined(e.label, fonts.small, e.lx, e.ly + s * 0.7 + S(3), colScratch2, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 1, colShadow)
				end
			end
		end
	end

	local conePoly = {}
	for i = 1, 11 do
		conePoly[i] = { x = 0, y = 0 }
	end

	local chevA = { { x = 0, y = 0 }, { x = 0, y = 0 }, { x = 0, y = 0 }, { x = 0, y = 0 } }
	local chevB = { { x = 0, y = 0 }, { x = 0, y = 0 }, { x = 0, y = 0 }, { x = 0, y = 0 } }

	local function ChevPts(poly, x, y, sa, r)
		poly[1].x = x + mathCos(sa) * r
		poly[1].y = y + mathSin(sa) * r
		poly[2].x = x + mathCos(sa + 2.45) * r * 0.9
		poly[2].y = y + mathSin(sa + 2.45) * r * 0.9
		poly[3].x = x - mathCos(sa) * r * 0.35
		poly[3].y = y - mathSin(sa) * r * 0.35
		poly[4].x = x + mathCos(sa - 2.45) * r * 0.9
		poly[4].y = y + mathSin(sa - 2.45) * r * 0.9
	end

	local function DrawPlayer(w, h)
		local ply = LocalPlayer()
		if not IsValid(ply) then return end

		local p = ply:GetPos()
		if p.x < -30000 or p.y < -30000 then return end

		local lx, ly = Project(p.x, p.y, p.z)
		if not lx then return end
		if lx < -60 or lx > w + 60 or ly < -60 or ly > h + 60 then return end

		local yaw = mathRad(ply:EyeAngles().y)
		local step = mathMax(span * 0.04, 32)
		local fx, fy = Project(p.x + mathCos(yaw) * step, p.y + mathSin(yaw) * step, p.z)
		local sa = 0
		if fx then
			sa = mathAtan2(fy - ly, fx - lx)
		end

		local coneR = S(52)
		conePoly[1].x = lx
		conePoly[1].y = ly
		for i = 0, 9 do
			local a = sa - 0.58 + (1.16 / 9) * i
			conePoly[i + 2].x = lx + mathCos(a) * coneR
			conePoly[i + 2].y = ly + mathSin(a) * coneR
		end

		draw.NoTexture()
		surface.SetDrawColor(accent.r, accent.g, accent.b, 26)
		surface.DrawPoly(conePoly)

		local r = S(11)
		ChevPts(chevB, lx, ly, sa, r * 1.45)
		surface.SetDrawColor(chevOut.r, chevOut.g, chevOut.b, chevOut.a)
		surface.DrawPoly(chevB)

		ChevPts(chevA, lx, ly, sa, r)
		surface.SetDrawColor(accent.r, accent.g, accent.b, 255)
		surface.DrawPoly(chevA)
	end

	local function DrawHighlight(w, h)
		if RealTime() >= highlightUntil then return end

		local lx, ly = Project(highlightX, highlightY, groundZ)
		if not lx then return end

		for i = 0, 1 do
			local t = (RealTime() * 0.9 + i * 0.5) % 1
			DrawRing(lx, ly, S(8) + t * S(46), mathMax(2, S(2)), accent.r, accent.g, accent.b, (1 - t) * 210)
		end
	end

	local tipKeyX, tipKeyY
	local tipStart = 0
	local tipBtnLast
	local tipBtnStart = 0

	local function TipCard(bx, by, bw, bh, frac)
		tipFill.r, tipFill.g, tipFill.b = navbar.r, navbar.g, navbar.b
		tipFill.a = mathRound(235 * frac)
		XeninUI:DrawRoundedBox(S(6), bx, by, bw, bh, tipFill)
		surface.SetDrawColor(255, 255, 255, mathRound(12 * frac))
		surface.DrawOutlinedRect(bx, by, bw, bh)
	end

	local function DrawBlipTooltip(canvas, w, h)
		local e = hoverIdx and blipPool[hoverIdx] or nil
		if not e then
			tipKeyX = nil
			return
		end

		if tipKeyX ~= e.wx or tipKeyY ~= e.wy then
			tipKeyX, tipKeyY = e.wx, e.wy
			tipStart = RealTime()
		end

		local frac = mathClamp((RealTime() - tipStart) / 0.08, 0, 1)

		local mx, my = canvas:CursorPos()
		local distStr = ""
		local lp = LocalPlayer()

		if IsValid(lp) then
			local p = lp:GetPos()
			local dx, dy = e.wx - p.x, e.wy - p.y
			distStr = MutinyMap.FormatDistance(mathSqrt(dx * dx + dy * dy))
		end

		local label = isstring(e.label) and e.label or "Unknown"
		local sub = (catLabels[e.cat] or "Misc") .. "  " .. distStr

		local line3
		if e.other then
			line3 = (e.wz or 0) < ugZ and "Below street level" or "Up at street level"
		end

		local dotR = S(4)
		local pad = S(13)

		surface.SetFont(fonts.bodyB)
		local w1 = surface.GetTextSize(label)
		surface.SetFont(fonts.small)
		local w2 = surface.GetTextSize(sub)
		local w3 = 0
		if line3 then
			w3 = surface.GetTextSize(line3)
		end

		local bw = mathMax(w1 + dotR * 2 + S(8), w2, w3) + pad * 2
		local bh = line3 and S(62) or S(46)
		local bx = mathClamp(mx + S(16), 0, mathMax(w - bw, 0))
		local by = mathClamp(my + S(16), 0, mathMax(h - bh, 0))

		TipCard(bx, by, bw, bh, frac)

		colScratch.r, colScratch.g, colScratch.b, colScratch.a = e.r, e.g, e.b, mathRound(255 * frac)
		XeninUI:DrawCircle(bx + pad + dotR, by + S(13), dotR, 16, colScratch)

		tipText.a = mathRound(235 * frac)
		tipMuted.a = mathRound(255 * frac)

		draw.SimpleText(label, fonts.bodyB, bx + pad + dotR * 2 + S(8), by + S(13), tipText, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(sub, fonts.small, bx + pad, by + S(31), tipMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

		if line3 then
			draw.SimpleText(line3, fonts.small, bx + pad, by + S(47), tipMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end

	local function DrawButtonTooltip(canvas, w, h)
		local btns = canvas.Buttons
		if not btns then return false end

		local hovered
		for i = 1, #btns do
			local b = btns[i]
			if IsValid(b) and b:IsHovered() then
				hovered = b
				break
			end
		end

		if not hovered then
			tipBtnLast = nil
			return false
		end

		local txt = hovered.TipText
		if not isstring(txt) or txt == "" then return false end

		if tipBtnLast ~= hovered then
			tipBtnLast = hovered
			tipBtnStart = RealTime()
		end

		local frac = mathClamp((RealTime() - tipBtnStart) / 0.08, 0, 1)

		surface.SetFont(fonts.small)
		local tw = surface.GetTextSize(txt)

		local bw = tw + S(24)
		local bh = S(30)
		local px, py = hovered:GetPos()
		local bx = px - bw - S(10)
		local by = py + (hovered:GetTall() - bh) * 0.5

		TipCard(bx, by, bw, bh, frac)

		tipText.a = mathRound(235 * frac)
		draw.SimpleText(txt, fonts.small, bx + bw * 0.5, by + bh * 0.5, tipText, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

		return true
	end

	local function DrawStrip(canvas, w, h)
		if draw.SimpleLinearGradient then
			draw.SimpleLinearGradient(psx, psy + h - S(26), w, S(26), gradClear, gradBottom, false)
		end

		if hintShow and not (isfunction(MutinyMap.GetWaypoint) and MutinyMap.GetWaypoint()) then
			draw.SimpleText("Click anywhere to set a waypoint", fonts.small, w * 0.5, h - S(26) - S(16), colMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		if stripLeft then
			draw.SimpleText(stripLeft, fonts.small, S(14), h - S(13), colMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

			if stripLeftName then
				surface.SetFont(fonts.small)
				local tw = surface.GetTextSize(stripLeft .. "   ")
				areaStripCol.r, areaStripCol.g, areaStripCol.b = AreaLift(stripLeftCol)
				draw.SimpleText(stripLeftName, fonts.small, S(14) + tw, h - S(13), areaStripCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			end
		end

		draw.SimpleText(stripRight, fonts.small, w - S(14), h - S(13), colMuted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end

	local function PaintCard(w, h)
		XeninUI:DrawRoundedBox(S(8), 0, 0, w, h, navbar)
		surface.SetDrawColor(colOutline.r, colOutline.g, colOutline.b, colOutline.a)
		surface.DrawOutlinedRect(0, 0, w, h)
	end

	local function FlyTo(x, y, sp)
		flyActive = true
		flyX = x
		flyY = y
		flySpan = sp or mathMin(spanTarget, 2400)
		zoomAnchored = false
	end

	local function GoToResult(m)
		FlyTo(m.x, m.y, mathMin(spanTarget, 2000))
		highlightX = m.x
		highlightY = m.y
		highlightUntil = RealTime() + 2.4
	end

	local function UpdateLayerTips(cv)
		if IsValid(cv.BtnLayer) then
			cv.BtnLayer.TipText = layer == 2 and "Surface" or "Underground"
		end
		if IsValid(cv.BtnTilt) then
			cv.BtnTilt.TipText = layer == 2 and "Surface only" or "Toggle the 3D view"
		end
	end

	local function ToggleMode()
		if layer == 2 then return end
		mode3D = not mode3D
		pitchTarget = mode3D and mathClamp(pitchCv:GetFloat(), 25, 89) or 90
		if not mode3D then
			yawTarget = 0
		end
	end

	local function ToggleLayer()
		layer = layer == 2 and 1 or 2

		if layer == 2 and mode3D then
			mode3D = false
			pitchTarget = 90
			yawTarget = 0
		end

		if IsValid(frame) and IsValid(frame.Canvas) then
			UpdateLayerTips(frame.Canvas)
		end
	end

	local function CenterOnPlayer()
		local lp = LocalPlayer()
		if not IsValid(lp) then return end
		local p = lp:GetPos()
		if p.x < -30000 or p.y < -30000 then return end
		FlyTo(p.x, p.y, spanTarget)
	end

	local function ZoomStep(mult)
		spanTarget = mathClamp(spanTarget * mult, 500, MaxSpan())
		zoomAnchored = false
		flyActive = false
	end

	local function SetWaypointTo(x, y, z, label, icon)
		if not isfunction(MutinyMap.SetWaypoint) then
			surface.PlaySound("common/wpn_denyselect.wav")
			return
		end

		local info = MutinyMap.MapInfo()
		if istable(info) and info.mins then
			x = mathClamp(x, info.mins.x, info.maxs.x)
			y = mathClamp(y, info.mins.y, info.maxs.y)
		end

		MutinyMap.SetWaypoint(Vector(x, y, z), label, icon)
	end

	local function TruncText(text, font, maxW)
		surface.SetFont(font)
		local tw = surface.GetTextSize(text)
		if tw <= maxW then return text end

		local n = #text
		while n > 1 do
			n = n - 1
			local cut = string.sub(text, 1, n)
			tw = surface.GetTextSize(cut .. "...")
			if tw <= maxW then return cut .. "..." end
		end

		return text
	end

	local function OverlayButton(parent, icon, tip, click, activeFn, dimFn)
		local btn = parent:Add("XeninUI.Button")
		btn:SetText("")
		btn.IconName = icon
		btn.ActiveFn = activeFn
		btn.DimFn = dimFn

		btn.Paint = function(s, bw, bh)
			local dim = s.DimFn and s.DimFn()
			local mul = dim and 0.4 or 1
			local active = not dim and s.ActiveFn and s.ActiveFn()

			if s:IsHovered() and not dim then
				colScratch.r, colScratch.g, colScratch.b, colScratch.a = primary.r, primary.g, primary.b, 240
			else
				colScratch.r, colScratch.g, colScratch.b, colScratch.a = navbar.r, navbar.g, navbar.b, mathRound(240 * mul)
			end

			XeninUI:DrawCircle(bw * 0.5, bh * 0.5, bw * 0.5, 32, colScratch)

			if active then
				DrawRing(bw * 0.5, bh * 0.5, bw * 0.5, mathMax(2, S(2)), accent.r, accent.g, accent.b, 255)
			end

			local mat = MutinyNPCIcons.Get(s.IconName)
			if mat then
				surface.SetMaterial(mat)
				surface.SetDrawColor(255, 255, 255, mathRound(255 * mul))
				local isz = mathRound(bw * 0.5)
				surface.DrawTexturedRect((bw - isz) * 0.5, (bh - isz) * 0.5, isz, isz)
			end
		end

		btn.DoClick = function(s)
			if s.DimFn and s.DimFn() then
				surface.PlaySound("common/wpn_denyselect.wav")
				return
			end
			surface.PlaySound("garrysmod/ui_click.wav")
			click()
		end

		btn.TipText = tip

		return btn
	end

	local chevTri = { { x = 0, y = 0 }, { x = 0, y = 0 }, { x = 0, y = 0 } }

	local function LegendTall()
		if legendCollapsed then
			return S(28)
		end

		legendViewH = mathMin(legendContentH, mathFloor(ScrH() * 0.62))

		return mathMax(legendViewH, S(34))
	end

	local countFn = function(b)
		countTmp[b.cat] = (countTmp[b.cat] or 0) + 1
	end

	local poiFn = function(b)
		if poiN >= 300 then return end
		if b.kind == "party" or b.kind == "gang" then return end
		if not catExpanded[b.cat] then return end
		if not isstring(b.label) then return end

		poiN = poiN + 1

		local e = poiPool[poiN]
		if not e then
			e = {}
			poiPool[poiN] = e
		end

		local dx, dy = b.x - poiPx, b.y - poiPy

		e.x, e.y, e.z = b.x, b.y, b.z
		e.label = b.label
		e.icon = b.icon
		e.cat = b.cat
		e.dist = dx * dx + dy * dy
	end

	local poiSort = function(a, b)
		return a.dist < b.dist
	end

	local function CollectPois()
		poiN = 0

		local any = false
		for i = 1, #catList do
			if catExpanded[catList[i].key] then
				any = true
				break
			end
		end

		for i = 1, #poiOrder do
			poiOrder[i] = nil
		end

		if not any then return end

		local lp = LocalPlayer()
		if IsValid(lp) then
			local p = lp:GetPos()
			poiPx, poiPy = p.x, p.y
		end

		local B = MutinyMap.Blips
		if not (B and isfunction(B.Iterate)) then return end

		B.Iterate(poiFn)

		for i = 1, poiN do
			poiOrder[i] = poiPool[i]
		end

		table.sort(poiOrder, poiSort)
	end

	local function LegendRow(index)
		local row = legendRows[index]

		if not row then
			row = {}
			legendRows[index] = row
		end

		return row
	end

	local function BuildLegendRows()
		legendRowN = 0

		local catH = S(30)
		local poiH = S(24)
		local y = S(28)

		for i = 1, #catList do
			local cat = catList[i]

			legendRowN = legendRowN + 1

			local row = LegendRow(legendRowN)
			row.cat = cat
			row.poi = nil
			row.y = y
			row.h = catH
			y = y + catH

			if catExpanded[cat.key] then
				local shown = 0

				for j = 1, #poiOrder do
					local p = poiOrder[j]

					if p.cat == cat.key then
						shown = shown + 1
						if shown > 24 then break end

						legendRowN = legendRowN + 1

						local sub = LegendRow(legendRowN)
						sub.cat = cat
						sub.poi = p
						sub.distStr = MutinyMap.FormatDistance(mathSqrt(p.dist))
						sub.y = y
						sub.h = poiH
						y = y + poiH
					end
				end

				if shown == 0 then
					legendRowN = legendRowN + 1

					local sub = LegendRow(legendRowN)
					sub.cat = cat
					sub.poi = false
					sub.y = y
					sub.h = poiH
					y = y + poiH
				end
			end
		end

		legendContentH = y + S(6)
	end

	local function LegendScrollMax()
		return mathMax(legendContentH - legendViewH, 0)
	end

	local CANVAS = {}

	function CANVAS:Init()
		self:SetMouseInputEnabled(true)
		self:SetPaintBackground(false)
		self.CursorInside = false
		self.NextCoords = 0
		self.NextClock = 0
		self.NextData = 0

		self.Buttons = {}

		local function add(icon, tip, fn, activeFn, dimFn)
			local btn = OverlayButton(self, icon, tip, fn, activeFn, dimFn)
			self.Buttons[#self.Buttons + 1] = btn
			return btn
		end

		add("map_close", "Close the map", function()
			M.Close()
		end)
		self.BtnTilt = add("map_tilt", "Toggle the 3D view", ToggleMode, function()
			return mode3D
		end, function()
			return layer == 2
		end)
		self.BtnLayer = add("map_layers", "Underground", ToggleLayer, function()
			return layer == 2
		end)
		add("map_center", "Center on you", CenterOnPlayer)
		add("map_zoomin", "Zoom in", function()
			ZoomStep(0.62)
		end)
		add("map_zoomout", "Zoom out", function()
			ZoomStep(1.6)
		end)

		UpdateLayerTips(self)

		local search = self:Add("XeninUI.TextEntry")
		search:SetPlaceholder("Search the city")
		search:SetFont(fonts.body)
		if XeninUI.Materials and XeninUI.Materials.Search then
			search:SetIcon(XeninUI.Materials.Search, true)
		end
		self.Search = search

		if IsValid(search.textentry) then
			search.textentry:SetUpdateOnType(true)
			search.textentry.OnValueChange = function(_, txt)
				XeninUI:Debounce("MutinyMap.BigMapSearch", 0.2, function()
					if IsValid(self) then
						self:RebuildResults(txt)
					end
				end)
			end
			search.textentry.OnEnter = function()
				if IsValid(self) and self.FirstMatch then
					surface.PlaySound("garrysmod/ui_click.wav")
					GoToResult(self.FirstMatch)
				end
			end
		end

		local results = self:Add("Panel")
		results:SetTall(0)
		results:SetZPos(5)
		results:DockPadding(S(6), S(6), S(6), S(6))
		results.Paint = function(s, w, h)
			if h <= 0 then return end
			PaintCard(w, h)
		end
		self.Results = results

		local legend = self:Add("Panel")
		legend:SetMouseInputEnabled(true)
		legend:SetCursor("hand")

		legend.Paint = function(s, w, h)
			PaintCard(w, h)
			draw.SimpleText("LEGEND", fonts.smallB, S(10), S(14), colDim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

			local cxr = w - S(16)
			local cy = S(14)

			draw.NoTexture()
			surface.SetDrawColor(colDim.r, colDim.g, colDim.b, 255)

			if legendCollapsed then
				chevTri[1].x, chevTri[1].y = cxr - S(4), cy - S(3)
				chevTri[2].x, chevTri[2].y = cxr + S(4), cy - S(3)
				chevTri[3].x, chevTri[3].y = cxr, cy + S(3)
			else
				chevTri[1].x, chevTri[1].y = cxr, cy - S(3)
				chevTri[2].x, chevTri[2].y = cxr + S(4), cy + S(3)
				chevTri[3].x, chevTri[3].y = cxr - S(4), cy + S(3)
			end

			surface.DrawPoly(chevTri)

			if legendCollapsed then return end

			local mx, my = s:CursorPos()
			local inside = mx >= 0 and mx < w and my >= S(28) and my < h
			local scan = my + legendScroll

			local ssx, ssy = s:LocalToScreen(0, S(28))
			render.SetScissorRect(ssx, ssy, ssx + w, ssy + h - S(28), true)

			for i = 1, legendRowN do
				local row = legendRows[i]
				local y = row.y - legendScroll

				if y + row.h > S(28) and y < h then
					local cat = row.cat
					local cc = cat.color
					local cr = cc and cc.r or 255
					local cg = cc and cc.g or 255
					local cb = cc and cc.b or 255
					local hovered = inside and scan >= row.y and scan < row.y + row.h

					if row.poi == nil then
						local vis = CatVisible(cat.key)
						local a = vis and 255 or 90

						if hovered then
							XeninUI:DrawRoundedBox(S(4), S(4), y, w - S(8), row.h, rowHover)
						end

						if vis then
							colScratch2.r, colScratch2.g, colScratch2.b, colScratch2.a = cr, cg, cb, 255
							XeninUI:DrawRoundedBox(1, S(4), y + S(6), S(3), row.h - S(12), colScratch2)
						end

						local mat = MutinyNPCIcons.Get(cat.icon)
						if mat then
							surface.SetMaterial(mat)
							surface.SetDrawColor(cr, cg, cb, a)
							surface.DrawTexturedRect(S(14), y + (row.h - S(16)) * 0.5, S(16), S(16))
						else
							colScratch2.r, colScratch2.g, colScratch2.b, colScratch2.a = cr, cg, cb, a
							XeninUI:DrawCircle(S(22), y + row.h * 0.5, S(5), 16, colScratch2)
						end

						colScratch.r, colScratch.g, colScratch.b, colScratch.a = colText.r, colText.g, colText.b, a
						draw.SimpleText(cat.label or cat.key, fonts.small, S(38), y + row.h * 0.5, colScratch, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

						local cnt = catCountStr[cat.key]
						if cnt then
							draw.SimpleText(cnt, fonts.small, w - S(30), y + row.h * 0.5, colDim, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
						end

						local ax = w - S(17)
						local ay = y + row.h * 0.5

						draw.NoTexture()
						surface.SetDrawColor(colDim.r, colDim.g, colDim.b, 255)

						if catExpanded[cat.key] then
							chevTri[1].x, chevTri[1].y = ax, ay - S(3)
							chevTri[2].x, chevTri[2].y = ax + S(4), ay + S(3)
							chevTri[3].x, chevTri[3].y = ax - S(4), ay + S(3)
						else
							chevTri[1].x, chevTri[1].y = ax - S(3), ay - S(4)
							chevTri[2].x, chevTri[2].y = ax + S(3), ay
							chevTri[3].x, chevTri[3].y = ax - S(3), ay + S(4)
						end

						surface.DrawPoly(chevTri)
					elseif row.poi == false then
						draw.SimpleText("None found", fonts.small, S(40), y + row.h * 0.5, colDim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
					else
						if hovered then
							XeninUI:DrawRoundedBox(S(4), S(4), y, w - S(8), row.h, rowHover)
						end

						colScratch2.r, colScratch2.g, colScratch2.b, colScratch2.a = cr, cg, cb, 120
						surface.SetDrawColor(colScratch2.r, colScratch2.g, colScratch2.b, colScratch2.a)
						surface.DrawRect(S(21), y, 1, row.h)

						local mat = MutinyNPCIcons.Get(row.poi.icon)
						if mat then
							surface.SetMaterial(mat)
							surface.SetDrawColor(cr, cg, cb, 235)
							surface.DrawTexturedRect(S(30), y + (row.h - S(13)) * 0.5, S(13), S(13))
						end

						local dw = 0
						if row.distStr then
							surface.SetFont(fonts.small)
							dw = surface.GetTextSize(row.distStr)
							draw.SimpleText(row.distStr, fonts.small, w - S(12), y + row.h * 0.5, colDim, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
						end

						local label = TruncText(row.poi.label, fonts.small, w - S(60) - dw)
						draw.SimpleText(label, fonts.small, S(48), y + row.h * 0.5, hovered and colText or colMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
					end
				end
			end

			render.SetScissorRect(0, 0, 0, 0, false)

			if legendContentH > legendViewH and legendViewH > 0 then
				local trackH = h - S(28) - S(6)
				local barH = mathMax(trackH * (legendViewH / legendContentH), S(18))
				local barY = S(28) + (trackH - barH) * (legendScroll / mathMax(LegendScrollMax(), 1))

				surface.SetDrawColor(255, 255, 255, 26)
				surface.DrawRect(w - S(4), barY, S(2), barH)
			end
		end

		legend.OnMousePressed = function(s, code)
			local mx, my = s:CursorPos()

			if my < S(28) then
				if code ~= MOUSE_LEFT then return end
				surface.PlaySound("garrysmod/ui_click.wav")
				legendCollapsed = not legendCollapsed
				cookie.Set("mutiny_map_legend", legendCollapsed and "1" or "0")
				self:InvalidateLayout()
				return
			end

			if legendCollapsed then return end

			local scan = my + legendScroll

			for i = 1, legendRowN do
				local row = legendRows[i]

				if scan >= row.y and scan < row.y + row.h then
					if row.poi == nil then
						if code ~= MOUSE_LEFT then return end

						surface.PlaySound("garrysmod/ui_click.wav")

						if mx > s:GetWide() - S(28) then
							catExpanded[row.cat.key] = (not catExpanded[row.cat.key]) or nil
							CollectPois()
							BuildLegendRows()
							legendScroll = mathClamp(legendScroll, 0, LegendScrollMax())
							self:InvalidateLayout()
						else
							SetCatVisible(row.cat.key, not CatVisible(row.cat.key))
						end
					elseif row.poi then
						surface.PlaySound("garrysmod/ui_click.wav")

						if code == MOUSE_RIGHT then
							SetWaypointTo(row.poi.x, row.poi.y, row.poi.z or groundZ, row.poi.label, row.poi.icon)
						else
							GoToResult(row.poi)
						end
					end

					return
				end
			end
		end

		legend.OnMouseWheeled = function(s, delta)
			if legendCollapsed then return end
			if legendContentH <= legendViewH then return end

			legendScroll = mathClamp(legendScroll - delta * S(38), 0, LegendScrollMax())

			return true
		end

		self.Legend = legend

		BuildLegendRows()

		local card = self:Add("Panel")
		card:SetVisible(false)
		card:DockPadding(S(12), S(10), S(10), S(10))
		card.Frac = 0
		card.TargetOn = false
		card.LabelDraw = "Waypoint"
		card.DistStr = ""

		card.Paint = function(s, w, h)
			PaintCard(w, h)

			local mat = MutinyNPCIcons.Get(s.IconName) or MutinyNPCIcons.Get("map_waypoint")
			if mat then
				surface.SetMaterial(mat)
				surface.SetDrawColor(accent.r, accent.g, accent.b, 255)
				surface.DrawTexturedRect(S(12), (h - S(26)) * 0.5, S(26), S(26))
			end

			draw.SimpleText(s.LabelDraw, fonts.bodyB, S(48), h * 0.34, colText, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			draw.SimpleText(s.DistStr, fonts.small, S(48), h * 0.68, colMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end

		card.Think = function(s)
			local rft = mathMin(RealFrameTime(), 0.1)
			local target = s.TargetOn and 1 or 0

			s.Frac = s.Frac + (target - s.Frac) * mathClamp(rft * 10, 0, 1)

			if target == 0 and s.Frac < 0.02 then
				s.Frac = 0
				s:SetVisible(false)
				return
			end

			if target == 1 and s.Frac > 0.99 then
				s.Frac = 1
			end

			s:SetAlpha(mathRound(255 * s.Frac))
			s:SetPos(S(12), (s.BaseY or 0) + mathRound((1 - s.Frac) * S(14)))
		end

		local clear = card:Add("XeninUI.ButtonV2")
		clear:Dock(RIGHT)
		clear:SetWide(S(58))
		clear:SetText("CLEAR")
		clear:SetFont(fonts.small)
		clear:SetRoundness(S(6))
		clear:SetSolidColor((XeninUI.Theme or emptyTheme).Red or fbRed)
		clear.DoClick = function()
			surface.PlaySound("garrysmod/ui_click.wav")
			if isfunction(MutinyMap.ClearWaypoint) then
				MutinyMap.ClearWaypoint()
			end
		end

		self.WpCard = card
	end

	function CANVAS:PerformLayout(w, h)
		local bs = S(42)
		local m = S(16)
		local gap = S(10)

		for i = 1, #self.Buttons do
			local btn = self.Buttons[i]
			if IsValid(btn) then
				btn:SetSize(bs, bs)
				btn:SetPos(w - bs - m, m + (i - 1) * (bs + gap))
			end
		end

		local inset = S(12)

		if IsValid(self.Search) then
			self.Search:SetPos(inset, inset)
			self.Search:SetSize(S(240), S(36))
		end

		if IsValid(self.Results) then
			self.Results:SetPos(inset, inset + S(36) + S(6))
			self.Results:SetWide(S(240))
		end

		if IsValid(self.Legend) then
			self.Legend:SetPos(inset, inset + S(36) + S(8))
			self.Legend:SetSize(S(258), LegendTall())
		end

		if IsValid(self.WpCard) then
			local cardH = S(60)
			self.WpCard:SetSize(S(264), cardH)
			self.WpCard.BaseY = h - S(26) - inset - cardH
		end
	end

	function CANVAS:RebuildResults(query)
		local res = self.Results
		if not IsValid(res) then return end

		res:Clear()
		self.FirstMatch = nil
		query = string.lower(string.Trim(query or ""))

		if query == "" then
			res:SetTall(0)
			return
		end

		local B = MutinyMap.Blips
		if not (B and isfunction(B.Iterate)) then
			res:SetTall(0)
			return
		end

		local px, py = 0, 0
		local lp = LocalPlayer()
		if IsValid(lp) then
			local p = lp:GetPos()
			px, py = p.x, p.y
		end

		local matches = {}

		B.Iterate(function(b)
			if #matches >= 40 then return end
			local label = b.label
			if isstring(label) then
				local pos = string.find(string.lower(label), query, 1, true)
				if pos then
					local dx, dy = b.x - px, b.y - py
					matches[#matches + 1] = {
						x = b.x,
						y = b.y,
						label = label,
						icon = b.icon,
						cat = b.cat,
						pre = pos == 1,
						dist = dx * dx + dy * dy,
					}
				end
			end
		end)

		table.sort(matches, function(a, b)
			if a.pre ~= b.pre then return a.pre end
			return a.dist < b.dist
		end)

		self.FirstMatch = matches[1]

		local rows = mathMin(#matches, 7)
		local rh = S(34)

		if rows == 0 then
			res:SetTall(0)
			return
		end

		res:SetTall(rows * (rh + S(4)) - S(4) + S(12))

		for i = 1, rows do
			local m = matches[i]
			m.catLabel = catLabels[m.cat] or "Misc"

			local row = res:Add("DButton")
			row:Dock(TOP)
			row:SetTall(rh)
			row:DockMargin(0, 0, 0, i < rows and S(4) or 0)
			row:SetText("")
			row:SetCursor("hand")

			row.Paint = function(s, w, h)
				if s:IsHovered() then
					XeninUI:DrawRoundedBox(S(6), 0, 0, w, h, rowHover)
				end

				local mat = MutinyNPCIcons.Get(m.icon) or MutinyNPCIcons.Get("map_pin_small")
				if mat then
					surface.SetMaterial(mat)
					surface.SetDrawColor(255, 255, 255, 255)
					surface.DrawTexturedRect(S(8), (h - S(16)) * 0.5, S(16), S(16))
				end

				draw.SimpleText(m.label, fonts.body, S(32), h * 0.5, colText, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				draw.SimpleText(m.catLabel, fonts.small, w - S(8), h * 0.5, colDim, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			end

			row.DoClick = function()
				surface.PlaySound("garrysmod/ui_click.wav")
				GoToResult(m)
			end
		end
	end

	function CANVAS:ToWorld(lx, ly)
		local w, h = self:GetWide(), self:GetTall()
		if w <= 0 or h <= 0 then return camX or 0, camY or 0 end

		if live3D then
			return LiveUnproject(w, h, lx, ly)
		end

		local scale = w / mathMax(span, 1)
		return (camX or 0) + (lx - w * 0.5) / scale, (camY or 0) - (ly - h * 0.5) / scale
	end

	function CANVAS:ClickAt(mx, my)
		if hoverIdx then
			local e = blipPool[hoverIdx]
			if e then
				SetWaypointTo(e.wx, e.wy, e.wz or groundZ, e.label, e.icon)
				return
			end
		end

		local wx, wy = self:ToWorld(mx, my)
		local info = MutinyMap.MapInfo()
		local z = istable(info) and info.groundZ or 0

		if layer == 2 then
			z = ugZ - 70
		end

		local label
		if isfunction(MutinyMap.AreaName) then
			label = MutinyMap.AreaName(wx, wy, z)
		end

		SetWaypointTo(wx, wy, z, label or "Waypoint", nil)
	end

	function CANVAS:OnMousePressed(code)
		local mx, my = self:CursorPos()

		if code == MOUSE_LEFT then
			flyActive = false
			self.LDown = true
			self.ldx, self.ldy = mx, my
			self.lMoved = false
			self.lastMX, self.lastMY, self.lastMT = mx, my, RealTime()
			velPxX, velPxY = 0, 0
			self:MouseCapture(true)
		elseif code == MOUSE_RIGHT then
			self.RDown = true
			self.rdx, self.rdy = mx, my
			self.rMoved = false
			self.rYaw = yawTarget
			self.rPitch = pitchTarget
			self.rT = RealTime()
			self:MouseCapture(true)
		end
	end

	function CANVAS:OnCursorMoved(mx, my)
		if self.LDown then
			local now = RealTime()
			local dx, dy = mx - self.lastMX, my - self.lastMY

			if mathAbs(mx - self.ldx) + mathAbs(my - self.ldy) > 4 then
				self.lMoved = true
			end

			if self.lMoved and (dx ~= 0 or dy ~= 0) then
				local wdx, wdy = PanStep(dx, dy, self:GetWide())
				camX = (camX or 0) + wdx
				camY = (camY or 0) + wdy
				ClampCam()

				local dt = mathMax(now - self.lastMT, 0.001)
				velPxX = velPxX * 0.5 + (dx / dt) * 0.5
				velPxY = velPxY * 0.5 + (dy / dt) * 0.5
			end

			self.lastMX, self.lastMY, self.lastMT = mx, my, now
		elseif self.RDown then
			if mathAbs(mx - self.rdx) + mathAbs(my - self.rdy) > 5 then
				self.rMoved = true
			end

			if mode3D and self.rMoved then
				yawTarget = self.rYaw + (mx - self.rdx) * 0.45
				pitchTarget = mathClamp((self.rPitch or 58) + (my - self.rdy) * 0.22, 25, 89)
			end
		end
	end

	function CANVAS:OnMouseReleased(code)
		local mx, my = self:CursorPos()

		if code == MOUSE_LEFT and self.LDown then
			self.LDown = false
			self:MouseCapture(false)

			if not self.lMoved then
				velPxX, velPxY = 0, 0
				self:ClickAt(mx, my)
			elseif RealTime() - (self.lastMT or 0) > 0.08 then
				velPxX, velPxY = 0, 0
			end
		elseif code == MOUSE_RIGHT and self.RDown then
			self.RDown = false
			self:MouseCapture(false)

			if mode3D and self.rMoved then
				pitchCv:SetFloat(mathRound(pitchTarget))
			end

			if not self.rMoved and RealTime() - (self.rT or 0) < 0.5 then
				if isfunction(MutinyMap.ClearWaypoint) then
					MutinyMap.ClearWaypoint()
					surface.PlaySound("garrysmod/ui_click.wav")
				end
			end
		end
	end

	function CANVAS:OnMouseWheeled(delta)
		if delta == 0 then return end

		flyActive = false

		local mx, my = self:CursorPos()
		local factor = 0.82 ^ delta

		spanTarget = mathClamp(spanTarget * factor, 500, MaxSpan())

		anchorWX, anchorWY = self:ToWorld(mx, my)
		anchorLX, anchorLY = mx, my
		zoomAnchored = true

		return true
	end

	function CANVAS:Think()
		local rft = mathMin(RealFrameTime(), 0.1)
		local w, h = self:GetWide(), self:GetTall()
		local now = RealTime()

		if mode3D and not TypingFocused() then
			if input.IsKeyDown(KEY_E) then
				yawTarget = yawTarget + rft * 90
			end
			if input.IsKeyDown(KEY_Q) then
				yawTarget = yawTarget - rft * 90
			end
		end

		if mathAbs(yawTarget) > 720 then
			local wrap = mathFloor(yawTarget / 360) * 360
			yawTarget = yawTarget - wrap
			yawCur = yawCur - wrap
		end

		pitchCur = pitchCur + (pitchTarget - pitchCur) * mathClamp(rft * 9, 0, 1)
		if mathAbs(pitchTarget - pitchCur) < 0.05 then
			pitchCur = pitchTarget
		end

		yawCur = yawCur + (yawTarget - yawCur) * mathClamp(rft * 10, 0, 1)
		if mathAbs(yawTarget - yawCur) < 0.02 then
			yawCur = yawTarget
		end

		if not self.LDown and (velPxX * velPxX + velPxY * velPxY) > 16 then
			local wdx, wdy = PanStep(velPxX * rft, velPxY * rft, w)
			camX = (camX or 0) + wdx
			camY = (camY or 0) + wdy

			local decay = 0.92 ^ (rft * 60)
			velPxX = velPxX * decay
			velPxY = velPxY * decay
		end

		if flyActive then
			local k = mathClamp(rft * 5, 0, 1)
			camX = (camX or 0) + (flyX - (camX or 0)) * k
			camY = (camY or 0) + (flyY - (camY or 0)) * k
			spanTarget = spanTarget + (flySpan - spanTarget) * k

			if mathAbs((camX or 0) - flyX) < 30 and mathAbs((camY or 0) - flyY) < 30 and mathAbs(spanTarget - flySpan) < 30 then
				flyActive = false
			end
		end

		if mathAbs(spanTarget - span) > 1 then
			span = span + (spanTarget - span) * mathClamp(rft * 11, 0, 1)

			if zoomAnchored and w > 0 and h > 0 then
				if live3D then
					local ax, ay = LiveUnproject(w, h, anchorLX, anchorLY)
					camX = (camX or 0) + (anchorWX - ax)
					camY = (camY or 0) + (anchorWY - ay)
				else
					local scale = w / mathMax(span, 1)
					camX = anchorWX - (anchorLX - w * 0.5) / scale
					camY = anchorWY + (anchorLY - h * 0.5) / scale
				end
			end
		else
			span = spanTarget
			zoomAnchored = false
		end

		ClampCam()

		if hoverIdx then
			self:SetCursor("hand")
		elseif self.LDown and self.lMoved then
			self:SetCursor("sizeall")
		else
			self:SetCursor("arrow")
		end

		if now >= self.NextCoords then
			self.NextCoords = now + 0.15

			local mx, my = self:CursorPos()
			self.CursorInside = mx >= 0 and my >= 0 and mx < w and my < h

			if self.CursorInside then
				local wx, wy = self:ToWorld(mx, my)
				local coords = mathRound(wx) .. ", " .. mathRound(wy)

				local area, areaCol
				if isfunction(MutinyMap.AreaName) then
					area, areaCol = MutinyMap.AreaName(wx, wy, (layer == 2) and (ugZ - 100) or groundZ)
				end

				stripLeft = coords

				if isstring(area) and area ~= "" then
					stripLeftName = area
					stripLeftCol = areaCol
				else
					stripLeftName = nil
					stripLeftCol = nil
				end
			else
				stripLeft = nil
				stripLeftName = nil
				stripLeftCol = nil
			end
		end

		if now >= self.NextClock then
			self.NextClock = now + 1

			local s
			if istable(MutinyEnvironment) and isfunction(MutinyEnvironment.GetTimeString) and isfunction(MutinyEnvironment.IsClientActive) then
				local okActive, active = pcall(MutinyEnvironment.IsClientActive)
				if okActive and active then
					local ok, res = pcall(MutinyEnvironment.GetTimeString)
					if ok and isstring(res) then
						s = res
					end
				end
			end

			clockStr = s or os.date("%H:%M")
			stripRight = mapTitle .. "   " .. clockStr
		end

		if now >= self.NextData then
			self.NextData = now + 0.25

			local B = MutinyMap.Blips
			if B and isfunction(B.Iterate) then
				for i = 1, #catList do
					countTmp[catList[i].key] = 0
				end

				B.Iterate(countFn)

				for i = 1, #catList do
					local k = catList[i].key
					if catCounts[k] ~= countTmp[k] then
						catCounts[k] = countTmp[k]
						catCountStr[k] = tostring(countTmp[k] or 0)
					end
				end
			end

			if not legendCollapsed then
				local was = legendContentH

				CollectPois()
				BuildLegendRows()

				legendScroll = mathClamp(legendScroll, 0, LegendScrollMax())

				if was ~= legendContentH then
					self:InvalidateLayout()
				end
			end

			local wp = isfunction(MutinyMap.GetWaypoint) and MutinyMap.GetWaypoint() or nil
			local card = self.WpCard

			if IsValid(card) then
				card.TargetOn = wp ~= nil

				if wp then
					if not card:IsVisible() then
						card:SetVisible(true)
					end

					if card.RawLabel ~= wp.label then
						card.RawLabel = wp.label
						card.LabelDraw = TruncText(wp.label or "Waypoint", fonts.bodyB, card:GetWide() - S(124))
					end

					card.IconName = wp.icon

					local lp = LocalPlayer()
					if IsValid(lp) then
						card.DistStr = MutinyMap.FormatDistance(MutinyMap.Dist2D(lp:GetPos(), wp.pos))
					end
				end
			end
		end
	end

	function CANVAS:Paint(w, h)
		cw, ch = w, h
		psx, psy = self:LocalToScreen(0, 0)

		local T = XeninUI.Theme or emptyTheme
		accent = T.Accent or fbAccent
		navbar = T.Navbar or fbNavbar
		primary = T.Primary or fbPrimary
		bgCol = T.Background or fbBackground

		local info = MutinyMap.MapInfo()
		groundZ = istable(info) and info.groundZ or 0

		if not camX then
			local lp = LocalPlayer()
			if IsValid(lp) then
				local p = lp:GetPos()
				camX, camY = p.x, p.y
			elseif istable(info) and info.spawn then
				camX, camY = info.spawn.x, info.spawn.y
			else
				camX, camY = 0, 0
			end
		end

		pxScale = w / mathMax(span, 1)

		surface.SetDrawColor(bgCol.r, bgCol.g, bgCol.b, 255)
		surface.DrawRect(0, 0, w, h)

		layerReady = isfunction(Capture.Ready) and Capture.Ready(layer) or false
		layerMat = isfunction(Capture.Material) and Capture.Material(layer) or nil

		local wantLive = mode3D or pitchCur < 89.95 or mathAbs(yawCur) > 0.05
		if IsValid(frame) and (frame.AnimStart or frame.ClosingAnim) then
			wantLive = false
		end

		live3D = false

		if wantLive and w > 0 and h > 0 and render.GetRenderTarget() == nil and isfunction(Capture.PaintLive) and isfunction(Capture.ProjectLive) then
			live3D = Capture.PaintLive(psx, psy, w, h, camX, camY, span * 0.5, yawCur, pitchCur) == true
		end

		if not live3D then
			PaintFlat(w, h, info)
		end

		washCol.a = live3D and 80 or ((layer == 2) and 110 or 70)
		surface.SetDrawColor(washCol.r, washCol.g, washCol.b, washCol.a)
		surface.DrawRect(0, 0, w, h)

		if not live3D and not layerReady then
			DrawProgress(w, h)
		end

		DrawAreas(w, h)

		if layer == 1 then
			DrawTurf(w, h)
		end

		DrawRoutePath(w, h)
		DrawBlips(self, w, h)
		DrawWaypointPin(w, h)
		DrawPlayer(w, h)
		DrawHighlight(w, h)
		DrawStrip(self, w, h)

		if not DrawButtonTooltip(self, w, h) then
			DrawBlipTooltip(self, w, h)
		end
	end

	vgui.Register("MutinyMap.BigMapCanvas", CANVAS, "DPanel")

	local PANEL = {}

	function PANEL:Init()
		self.Canvas = self:Add("MutinyMap.BigMapCanvas")
		self.Canvas:Dock(FILL)
		self.Search = self.Canvas.Search
	end

	function PANEL:Think()
		local now = RealTime()

		if self.AnimStart then
			local f = mathClamp((now - self.AnimStart) / 0.15, 0, 1)
			local e = 1 - (1 - f) * (1 - f)

			self:SetAlpha(mathRound(255 * e))

			if f >= 1 then
				self.AnimStart = nil
				self:SetAlpha(255)
			end
		end

		if self.ClosingAnim then
			local f = mathClamp((now - self.ClosingAnim) / 0.12, 0, 1)

			if f >= 1 then
				self:Remove()
				return
			end

			self:SetAlpha(mathRound(255 * (1 - f)))
			return
		end

		local key = keyCv:GetInt()
		if key > 0 then
			local down
			if MOUSE_FIRST and key >= MOUSE_FIRST then
				down = input.IsMouseDown(key)
			else
				down = input.IsKeyDown(key)
			end

			if down and not self.KeyWasDown and now - (self.OpenedAt or 0) > 0.35 and not TypingFocused() then
				lastToggle = now
				M.Close()
			end

			self.KeyWasDown = down
		end
	end

	function PANEL:OnRemove()
		hook.Remove("OnPauseMenuShow", "MutinyMap.BigMapEscape")
		if frame == self then
			frame = nil
		end
	end

	vgui.Register("MutinyMap.BigMap", PANEL, "EditablePanel")

	BuildFrame = function()
		RefreshFonts()
		surface.PlaySound("buttons/button9.wav")

		local lp = LocalPlayer()

		layer = 1
		if IsValid(lp) then
			local p = lp:GetPos()
			if p.x > -30000 and p.y > -30000 and p.z < ugZ then
				layer = 2
			end
		end

		if layer == 2 then
			mode3D = false
			pitchTarget = 90
			pitchCur = 90
			yawTarget = 0
			yawCur = 0
		end

		local f = vgui.Create("MutinyMap.BigMap")
		frame = f

		f:SetSize(ScrW(), ScrH())
		f:SetPos(0, 0)
		f:MakePopup()
		f:SetAlpha(0)
		f.OpenedAt = RealTime()
		f.KeyWasDown = true
		f.AnimStart = RealTime()

		if IsValid(f.Canvas) then
			UpdateLayerTips(f.Canvas)
		end

		if not camX then
			local info = MutinyMap.MapInfo()

			if IsValid(lp) then
				local p = lp:GetPos()
				camX, camY = p.x, p.y
			elseif istable(info) and info.spawn then
				camX, camY = info.spawn.x, info.spawn.y
			else
				camX, camY = 0, 0
			end

			span = mathMin(4200, MaxSpan())
			spanTarget = span
			ClampCam()
		end

		hook.Add("OnPauseMenuShow", "MutinyMap.BigMapEscape", function()
			if IsValid(frame) and not frame.ClosingAnim then
				M.Close()
				return false
			end
		end)
	end

	RefreshFonts()
	built = true
end

if XeninUI then
	Setup()
else
	hook.Add("XeninUI.Loaded", "MutinyMap.BigMap", Setup)
end

return M

