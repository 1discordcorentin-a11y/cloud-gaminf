-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/map/cl_waypoint.lua
local config = MutinyMap.Config or {}

local accentFallback = Color(158, 53, 210)
local routeWidth = config.RouteWidth or 20

local matFallback = Material("sprites/laserbeam")

surface.CreateFont("MutinyMap.Waypoint3D", {
	font = "Roboto",
	size = 44,
	weight = 700,
	antialias = true,
	extended = true,
})

surface.CreateFont("MutinyMap.Waypoint3DSmall", {
	font = "Roboto",
	size = 30,
	weight = 500,
	antialias = true,
})

local waypoint
local route
local pending
local requestID = 0
local lastRequest = 0
local strayedSince
local prevGoalDist
local distStr = ""

local smoothPts = {}
local smoothCum = {}
local smoothCol = {}
local smoothCount = 0

local accentR, accentG, accentB = accentFallback.r, accentFallback.g, accentFallback.b

local ringPos = Vector()
local pinPos = Vector()
local pinBaseZ = 0
local groundAng = Angle(0, 0, 0)
local labelAng = Angle(0, 0, 90)

local textCol = Color(255, 255, 255, 255)
local distCol = Color(accentFallback.r, accentFallback.g, accentFallback.b, 255)
local outlineCol = Color(12, 14, 18, 230)

local RING_SEGMENTS = 40
local RING_RADIUS = 46
local RING_THICKNESS = 2.5
local PULSE_RADIUS = 78
local PULSE_PERIOD = 1.6
local BOB_RATE = math.pi * 2 / 2.2

local ringCos = {}
local ringSin = {}
local ringQuads = {}
local circlePoly = {}

for i = 1, RING_SEGMENTS + 1 do
	local t = ((i - 1) / RING_SEGMENTS) * math.pi * 2
	ringCos[i] = math.cos(t)
	ringSin[i] = math.sin(t)
end

for i = 1, RING_SEGMENTS do
	ringQuads[i] = {
		{ x = 0, y = 0 },
		{ x = 0, y = 0 },
		{ x = 0, y = 0 },
		{ x = 0, y = 0 },
	}
	circlePoly[i] = { x = 0, y = 0 }
end

local tailPoly = {
	{ x = -8, y = 14 },
	{ x = 8, y = 14 },
	{ x = 0, y = 34 },
}

local function DrawRing(scale)
	local outer = RING_RADIUS * scale
	local inner = (RING_RADIUS - RING_THICKNESS) * scale
	for i = 1, RING_SEGMENTS do
		local c0 = ringCos[i]
		local s0 = ringSin[i]
		local c1 = ringCos[i + 1]
		local s1 = ringSin[i + 1]
		local quad = ringQuads[i]
		quad[1].x = c0 * outer
		quad[1].y = s0 * outer
		quad[2].x = c1 * outer
		quad[2].y = s1 * outer
		quad[3].x = c1 * inner
		quad[3].y = s1 * inner
		quad[4].x = c0 * inner
		quad[4].y = s0 * inner
		surface.DrawPoly(quad)
	end
end

local function DrawDisc(radius)
	for i = 1, RING_SEGMENTS do
		local v = circlePoly[i]
		v.x = ringCos[i] * radius
		v.y = ringSin[i] * radius
	end
	surface.DrawPoly(circlePoly)
end

local groundTrace = {
	mask = MASK_SOLID_BRUSHONLY,
}

local chevronMat
local chevronFailed = false

local function RouteMat()
	if chevronMat then return chevronMat end

	if not chevronFailed and MutinyNPCIcons.Get("route_chevron") then
		local mat = Material("../data/" .. (config.DataDir or "mutiny_map/icons") .. "/route_chevron.png", "noclamp smooth mips")
		if mat and not mat:IsError() then
			chevronMat = mat
			return chevronMat
		end
		chevronFailed = true
	end

	return matFallback
end

local function AccentColor()
	local theme = XeninUI and XeninUI.Theme
	return theme and theme.Accent or accentFallback
end

local function AddSmooth(x, y, z)
	if smoothCount >= 256 then return end

	smoothCount = smoothCount + 1
	local v = smoothPts[smoothCount]
	if not v then
		v = Vector()
		smoothPts[smoothCount] = v
	end
	v.x = x
	v.y = y
	v.z = z + 4

	if smoothCount > 1 then
		local prev = smoothPts[smoothCount - 1]
		local dx = v.x - prev.x
		local dy = v.y - prev.y
		local dz = v.z - prev.z
		smoothCum[smoothCount] = smoothCum[smoothCount - 1] + math.sqrt(dx * dx + dy * dy + dz * dz)
	else
		smoothCum[1] = 0
	end
end

local function BuildSmooth()
	smoothCount = 0
	if not route or route.straight then return end

	local pts = route.points
	local n = #pts
	if n < 2 then return end

	local total = route.length > 0 and route.length or 1
	local targetLen = math.max(total / 200, 48)

	AddSmooth(pts[1].x, pts[1].y, pts[1].z)

	for i = 1, n - 1 do
		local p1 = pts[i]
		local p2 = pts[i + 1]
		local segLen = p1:Distance(p2)
		local steps = math.Clamp(math.ceil(segLen / targetLen), 1, 12)
		local dx = p2.x - p1.x
		local dy = p2.y - p1.y
		local dz = p2.z - p1.z
		for s = 1, steps do
			local t = s / steps
			AddSmooth(p1.x + dx * t, p1.y + dy * t, p1.z + dz * t)
		end
	end

	local ac = AccentColor()
	accentR, accentG, accentB = ac.r, ac.g, ac.b

	local totalCum = smoothCum[smoothCount] or 0
	for i = 1, smoothCount do
		local c = smoothCol[i]
		if not c then
			c = Color(255, 255, 255)
			smoothCol[i] = c
		end
		c.r = accentR
		c.g = accentG
		c.b = accentB
		local edge = math.min(smoothCum[i], totalCum - smoothCum[i])
		c.a = math.floor(math.Clamp(edge / 128, 0, 1) * 255)
	end
end

local function RequestRoute()
	if not waypoint then return end

	requestID = (requestID + 1) % 256
	pending = requestID
	lastRequest = CurTime()

	net.Start("MutinyMap.Route")
	net.WriteUInt(requestID, 8)
	net.WriteVector(waypoint.pos)
	net.SendToServer()
end

function MutinyMap.SetWaypoint(pos, label, icon)
	if not isvector(pos) then return end

	waypoint = {
		pos = Vector(pos.x, pos.y, pos.z),
		label = (isstring(label) and label ~= "") and label or "Waypoint",
		icon = (isstring(icon) and icon ~= "") and icon or "map_waypoint",
	}

	route = nil
	pending = nil
	smoothCount = 0
	strayedSince = nil
	prevGoalDist = nil

	local groundZ = waypoint.pos.z
	groundTrace.start = Vector(pos.x, pos.y, pos.z + 64)
	groundTrace.endpos = Vector(pos.x, pos.y, pos.z - 256)
	local tr = util.TraceLine(groundTrace)
	if tr and tr.Hit then
		groundZ = tr.HitPos.z
	end

	ringPos.x = pos.x
	ringPos.y = pos.y
	ringPos.z = groundZ + 4
	pinPos.x = pos.x
	pinPos.y = pos.y
	pinBaseZ = groundZ + 68
	pinPos.z = pinBaseZ

	local ply = LocalPlayer()
	if IsValid(ply) then
		distStr = MutinyMap.FormatDistance(MutinyMap.Dist2D(ply:GetPos(), waypoint.pos))
		ply:EmitSound("garrysmod/ui_click.wav", 60, 100, 0.4)
	else
		distStr = ""
	end

	RequestRoute()
	hook.Run("MutinyMap.WaypointChanged")
end

function MutinyMap.ClearWaypoint()
	if not waypoint then return end

	waypoint = nil
	route = nil
	pending = nil
	smoothCount = 0
	strayedSince = nil
	prevGoalDist = nil
	distStr = ""

	hook.Run("MutinyMap.WaypointChanged")
end

function MutinyMap.GetWaypoint()
	return waypoint
end

function MutinyMap.GetRoute()
	return route
end

net.Receive("MutinyMap.Route", function()
	local id = net.ReadUInt(8)
	local flag = net.ReadUInt(8)
	local count = net.ReadUInt(8)

	local points = {}
	for i = 1, count do
		points[i] = net.ReadVector()
	end

	local length = net.ReadFloat()

	if not waypoint then return end
	if pending ~= id then return end
	pending = nil

	if count < 2 then
		route = nil
		smoothCount = 0
		return
	end

	route = {
		points = points,
		length = length,
		straight = flag == 1,
	}

	BuildSmooth()
end)

timer.Create("MutinyMap.WaypointCheck", 0.5, 0, function()
	if not waypoint then return end

	local ply = LocalPlayer()
	if not IsValid(ply) then return end

	local pos = ply:GetPos()
	local goalDist = MutinyMap.Dist2D(pos, waypoint.pos)
	distStr = MutinyMap.FormatDistance(goalDist)

	if goalDist <= 110 then
		ply:EmitSound("garrysmod/save_load4.wav", 60, 100, 0.4)
		if notification then
			notification.AddLegacy("Waypoint reached", NOTIFY_GENERIC, 3)
		end
		MutinyMap.ClearWaypoint()
		return
	end

	local now = CurTime()

	if pending then
		if now - lastRequest > 3 then
			pending = nil
		end
		prevGoalDist = goalDist
		return
	end

	if not route then
		if now - lastRequest >= 2 then
			RequestRoute()
		end
		prevGoalDist = goalDist
		return
	end

	if route.straight then
		if now - lastRequest >= 20 and prevGoalDist and goalDist < prevGoalDist - 2 then
			RequestRoute()
		end
	else
		local points = route.points
		local best = math.huge
		local px = pos.x
		local py = pos.y
		for i = 1, #points - 1 do
			local a = points[i]
			local b = points[i + 1]
			local dx = b.x - a.x
			local dy = b.y - a.y
			local lenSq = dx * dx + dy * dy
			local t = 0
			if lenSq > 0 then
				t = math.Clamp(((px - a.x) * dx + (py - a.y) * dy) / lenSq, 0, 1)
			end
			local cx = a.x + dx * t - px
			local cy = a.y + dy * t - py
			local d = cx * cx + cy * cy
			if d < best then
				best = d
			end
		end

		if best > 48400 then
			strayedSince = strayedSince or now
			if now - strayedSince >= 1 then
				strayedSince = nil
				RequestRoute()
			end
		else
			strayedSince = nil
		end
	end

	prevGoalDist = goalDist
end)

hook.Add("PostDrawTranslucentRenderables", "MutinyMap.RouteLine", function(depth, skybox)
	if depth or skybox then return end
	if MutinyMap.Capturing then return end
	if render.GetRenderTarget() ~= nil then return end
	if not waypoint then return end

	local ply = LocalPlayer()
	if not IsValid(ply) then return end

	local scroll = CurTime() * 2

	if route and not route.straight and smoothCount > 1 then
		local ac = AccentColor()
		if ac.r ~= accentR or ac.g ~= accentG or ac.b ~= accentB then
			accentR, accentG, accentB = ac.r, ac.g, ac.b
			for i = 1, smoothCount do
				local c = smoothCol[i]
				c.r = accentR
				c.g = accentG
				c.b = accentB
			end
		end

		render.SetMaterial(RouteMat())
		render.StartBeam(smoothCount)
		for i = 1, smoothCount do
			render.AddBeam(smoothPts[i], routeWidth, smoothCum[i] / 64 - scroll, smoothCol[i])
		end
		render.EndBeam()
	end

	local ac = AccentColor()
	local now = RealTime()

	cam.Start3D2D(ringPos, groundAng, 1)
	draw.NoTexture()
	surface.SetDrawColor(ac.r, ac.g, ac.b, 210)
	DrawRing(1)
	surface.SetDrawColor(ac.r, ac.g, ac.b, 235)
	DrawDisc(6)
	local frac = (now % PULSE_PERIOD) / PULSE_PERIOD
	surface.SetDrawColor(ac.r, ac.g, ac.b, math.floor(120 * (1 - frac)))
	DrawRing((RING_RADIUS + (PULSE_RADIUS - RING_RADIUS) * frac) / RING_RADIUS)
	cam.End3D2D()

	labelAng.y = EyeAngles().y - 90
	pinPos.z = pinBaseZ + math.sin(now * BOB_RATE) * 6

	cam.Start3D2D(pinPos, labelAng, 0.2)
	draw.NoTexture()
	surface.SetDrawColor(ac.r, ac.g, ac.b, 255)
	surface.DrawPoly(tailPoly)
	surface.SetDrawColor(255, 255, 255, 255)
	DrawDisc(22)
	surface.SetDrawColor(ac.r, ac.g, ac.b, 255)
	DrawDisc(20)
	local icon = MutinyNPCIcons.Get(waypoint.icon) or MutinyNPCIcons.Get("map_waypoint")
	if icon then
		surface.SetMaterial(icon)
		surface.SetDrawColor(255, 255, 255, 255)
		surface.DrawTexturedRect(-13, -13, 26, 26)
	end
	distCol.r = ac.r
	distCol.g = ac.g
	distCol.b = ac.b
	draw.SimpleTextOutlined(waypoint.label, "MutinyMap.Waypoint3D", 0, 40, textCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 1, outlineCol)
	draw.SimpleTextOutlined(distStr, "MutinyMap.Waypoint3DSmall", 0, 88, distCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 1, outlineCol)
	cam.End3D2D()
end)

hook.Add("InitPostEntity", "MutinyMap.WaypointReset", function()
	waypoint = nil
	route = nil
	pending = nil
	smoothCount = 0
	strayedSince = nil
	prevGoalDist = nil
	distStr = ""
end)

