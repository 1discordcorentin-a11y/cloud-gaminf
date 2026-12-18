-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/map/cl_capture.lua
MutinyMap.Capture = MutinyMap.Capture or {}

local Capture = MutinyMap.Capture
local config = MutinyMap.Config

local flipV = CreateClientConVar("mutiny_map_flipv", "0", true, false)
local flipH = CreateClientConVar("mutiny_map_fliph", "0", true, false)
local quality = CreateClientConVar("mutiny_map_quality", "1", true, false)

local orthoRect = { left = 0, right = 0, top = 0, bottom = 0 }

local function OrthoBox(halfWide, halfTall)
	local r = flipH:GetBool() and -halfWide or halfWide
	local b = flipV:GetBool() and -halfTall or halfTall
	orthoRect.left = -r
	orthoRect.right = r
	orthoRect.top = -b
	orthoRect.bottom = b
	return orthoRect
end

local atlasSize = config.AtlasSize
local tileSize = config.TileSize

local tileRT, tileMat
local layers
local worldW, worldH, worldMinX, worldMinY, worldMaxY, worldMinZ
local refreshLayer = 1
local nextRefresh = 0
local camZ
local liveBasis

MutinyMap.Capturing = false

local function BuildLayer(size, rtName, matName, clearR, clearG, clearB, underground)
	local rt = GetRenderTargetEx(rtName, size, size, RT_SIZE_NO_CHANGE, MATERIAL_RT_DEPTH_SEPARATE, bit.bor(4, 8), 0, IMAGE_FORMAT_RGBA8888)
	if not rt then return nil end

	local upp = math.max(worldW, worldH) / size
	local usedW = math.ceil(worldW / upp)
	local usedH = math.ceil(worldH / upp)

	local layer = {
		rt = rt,
		mat = CreateMaterial(matName, "UnlitGeneric", {
			["$basetexture"] = rt:GetName(),
			["$vertexcolor"] = "1",
			["$vertexalpha"] = "1",
		}),
		size = size,
		unitsPerPixel = upp,
		tilesX = math.ceil(usedW / tileSize),
		tilesY = math.ceil(usedH / tileSize),
		tileWorld = tileSize * upp,
		cursor = 0,
		firstPassDone = false,
		ready = false,
		clearR = clearR,
		clearG = clearG,
		clearB = clearB,
		underground = underground or false,
	}

	render.PushRenderTarget(rt)
	render.Clear(clearR, clearG, clearB, 255, true, true)
	render.PopRenderTarget()

	return layer
end

local function Setup()
	if layers then return true end

	local info = MutinyMap.MapInfo()
	if not info then return false end

	if quality:GetInt() == 0 then
		atlasSize = 2048
	end

	worldMinX = info.mins.x
	worldMinY = info.mins.y
	worldMaxY = info.maxs.y
	worldMinZ = info.mins.z
	worldW = info.maxs.x - info.mins.x
	worldH = info.maxs.y - info.mins.y

	tileRT = GetRenderTargetEx("mutiny_map_tile", tileSize, tileSize, RT_SIZE_NO_CHANGE, MATERIAL_RT_DEPTH_SEPARATE, bit.bor(4, 8), 0, IMAGE_FORMAT_RGBA8888)
	if not tileRT then return false end

	tileMat = CreateMaterial("mutiny_map_tile_mat", "UnlitGeneric", {
		["$basetexture"] = tileRT:GetName(),
		["$vertexcolor"] = "1",
		["$vertexalpha"] = "1",
	})

	local surfaceLayer = BuildLayer(atlasSize, "mutiny_map_atlas_" .. atlasSize, "mutiny_map_atlas_mat_" .. atlasSize, 14, 16, 20, false)
	if not surfaceLayer then return false end

	local ugSize = config.UndergroundAtlas or 2048
	local underLayer = BuildLayer(ugSize, "mutiny_map_atlas_ug_" .. ugSize, "mutiny_map_atlas_ug_mat_" .. ugSize, 9, 9, 12, true)
	if not underLayer then return false end

	layers = { surfaceLayer, underLayer }

	return true
end

local function CamHeight()
	if camZ then return camZ end

	local info = MutinyMap.MapInfo()
	local height = info.camHeight or 8192

	local ply = LocalPlayer()
	if IsValid(ply) then
		local start = ply:EyePos()
		local tr = util.TraceLine({
			start = start,
			endpos = start + Vector(0, 0, 30000),
			mask = MASK_SOLID_BRUSHONLY,
		})
		if tr.Hit and tr.HitSky and tr.HitPos.z - 128 < height then
			height = tr.HitPos.z - 128
		end
	end

	camZ = height

	return camZ
end

hook.Add("SetupWorldFog", "MutinyMap.NoCaptureFog", function()
	if MutinyMap.Capturing then return true end
end)

hook.Add("SetupSkyboxFog", "MutinyMap.NoCaptureFog", function()
	if MutinyMap.Capturing then return true end
end)

local tileView = {
	x = 0,
	y = 0,
	drawviewmodel = false,
	drawmonitors = false,
	drawhud = false,
	dopostprocess = false,
	bloomtone = false,
	znear = 4,
	zfar = 24576,
}

local tileAngles = Angle(90, 90, 0)
local tileOrigin = Vector(0, 0, 0)

local function RenderTile(layer, index)
	local tx = index % layer.tilesX
	local ty = math.floor(index / layer.tilesX)

	local cx = worldMinX + (tx + 0.5) * layer.tileWorld
	local cy = worldMaxY - (ty + 0.5) * layer.tileWorld
	local height = CamHeight()

	tileOrigin:SetUnpacked(cx, cy, height)
	tileView.origin = tileOrigin
	tileView.angles = tileAngles
	tileView.w = tileSize
	tileView.h = tileSize
	tileView.ortho = OrthoBox(layer.tileWorld * 0.5, layer.tileWorld * 0.5)

	if layer.underground then
		tileView.znear = height - (config.UndergroundZ or -330)
		tileView.zfar = height - worldMinZ + 256
	else
		tileView.znear = 4
		tileView.zfar = 24576
	end

	MutinyMap.Capturing = true
	render.SetLightingMode(1)
	render.SetShadowsDisabled(true)
	render.PushFlashlightMode(false)

	render.PushRenderTarget(tileRT)
	render.Clear(layer.clearR, layer.clearG, layer.clearB, 255, true, true)
	local ok, err = pcall(render.RenderView, tileView)
	render.PopRenderTarget()

	render.PopFlashlightMode()
	render.SetShadowsDisabled(false)
	render.SetLightingMode(0)
	MutinyMap.Capturing = false

	if not ok then
		error(err, 0)
	end

	render.PushRenderTarget(layer.rt)
	cam.Start2D()
	surface.SetDrawColor(255, 255, 255, 255)
	surface.SetMaterial(tileMat)
	surface.DrawTexturedRect(tx * tileSize, ty * tileSize, tileSize, tileSize)
	surface.SetDrawColor(0, 0, 0, 10)
	surface.DrawRect(tx * tileSize, ty * tileSize, tileSize, tileSize)
	cam.End2D()
	render.PopRenderTarget()
end

local function FirstPassStep(layer)
	local ok, err = pcall(RenderTile, layer, layer.cursor)
	if not ok then
		ErrorNoHalt("[MutinyMap] capture tile failed: " .. tostring(err) .. "\n")
	end

	layer.cursor = layer.cursor + 1

	if layer.cursor >= layer.tilesX * layer.tilesY then
		layer.firstPassDone = true
		layer.ready = true
		layer.cursor = 0
		nextRefresh = RealTime() + config.RefreshInterval
	end
end

hook.Add("PostRender", "MutinyMap.CapturePass", function()
	if not MutinyMap.ClientReady then return end
	if gui.IsGameUIVisible() then return end
	if not IsValid(LocalPlayer()) then return end

	local bigOpen = MutinyMap.BigMapOpen and MutinyMap.BigMapOpen()
	local surfaceDone = layers and layers[1].firstPassDone

	if bigOpen and not surfaceDone then return end
	if not Setup() then return end

	if not layers[1].firstPassDone then
		FirstPassStep(layers[1])
		return
	end

	if not layers[2].firstPassDone then
		FirstPassStep(layers[2])
		return
	end

	if RealTime() < nextRefresh then return end
	if bigOpen then return end

	nextRefresh = RealTime() + config.RefreshInterval

	local layer = layers[refreshLayer]
	local ok, err = pcall(RenderTile, layer, layer.cursor)
	if not ok then
		ErrorNoHalt("[MutinyMap] capture refresh failed: " .. tostring(err) .. "\n")
	end

	layer.cursor = (layer.cursor + 1) % (layer.tilesX * layer.tilesY)
	refreshLayer = refreshLayer == 1 and 2 or 1
end)

hook.Add("InitPostEntity", "MutinyMap.CaptureReady", function()
	timer.Simple(3, function()
		MutinyMap.ClientReady = true
	end)
end)

function Capture.Material(layer)
	if not layers then return nil end
	return layers[layer == 2 and 2 or 1].mat
end

function Capture.Ready(layer)
	if not layers then return false end
	return layers[layer == 2 and 2 or 1].ready
end

function Capture.Progress(layer)
	if not layers then return 0 end

	local lay = layers[layer == 2 and 2 or 1]
	if lay.ready then return 1 end

	return lay.cursor / math.max(lay.tilesX * lay.tilesY, 1)
end

function Capture.WorldToUV(x, y)
	if not layers then
		local u, v = MutinyMap.WorldToFrac(x, y)
		return u, v
	end

	local lay = layers[1]
	local u = (x - worldMinX) / lay.unitsPerPixel / lay.size
	local v = (worldMaxY - y) / lay.unitsPerPixel / lay.size

	return u, v
end

function Capture.UVToWorld(u, v)
	if not layers then
		return MutinyMap.FracToWorld(u, v)
	end

	local lay = layers[1]

	return worldMinX + u * lay.size * lay.unitsPerPixel, worldMaxY - v * lay.size * lay.unitsPerPixel
end

function Capture.Invalidate()
	if not layers then return end

	for i = 1, 2 do
		local lay = layers[i]
		lay.cursor = 0
		lay.firstPassDone = false
		lay.ready = false
	end

	refreshLayer = 1
end

local liveView = {
	drawviewmodel = false,
	drawmonitors = false,
	drawhud = false,
	dopostprocess = false,
	bloomtone = false,
	znear = 4,
	zfar = 24576,
}

local liveAng = Angle(0, 0, 0)
local liveOrigin = Vector(0, 0, 0)

local bOX, bOY, bOZ = 0, 0, 0
local bRX, bRY, bRZ = 1, 0, 0
local bUX, bUY, bUZ = 0, 1, 0
local bHW, bHT = 1, 1
local bVX, bVY, bVW, bVH = 0, 0, 1, 1

hook.Add("PreDrawSkyBox", "MutinyMap.NoCaptureSky", function()
	if MutinyMap.Capturing then return true end
end)

function Capture.PaintLive(x, y, w, h, camX, camY, halfWide, yaw, pitch)
	if w <= 0 or h <= 0 then return false end
	if not Setup() then return false end

	pitch = math.Clamp(pitch or 90, 20, 90)
	yaw = 90 + (yaw or 0)

	local info = MutinyMap.MapInfo()
	local groundZ = info.groundZ or 0
	local height = CamHeight()

	local sp, cp = math.sin(math.rad(pitch)), math.cos(math.rad(pitch))
	local sy, cy = math.sin(math.rad(yaw)), math.cos(math.rad(yaw))

	local fx, fy, fz = cp * cy, cp * sy, -sp
	local rx, ry, rz = sy, -cy, 0
	local ux, uy, uz = sp * cy, sp * sy, cp

	local sinP = math.max(sp, 0.2)
	local dist = (height - groundZ) / sinP
	local halfTall = halfWide * (h / w)

	liveAng.p = pitch
	liveAng.y = yaw
	liveAng.r = 0

	liveOrigin:SetUnpacked(camX - fx * dist, camY - fy * dist, groundZ - fz * dist)

	liveView.origin = liveOrigin
	liveView.angles = liveAng
	liveView.x = x
	liveView.y = y
	liveView.w = w
	liveView.h = h
	liveView.ortho = OrthoBox(halfWide, halfTall)
	liveView.znear = 4
	liveView.zfar = math.max(dist + halfTall * cp / sinP + 8192, 24576)

	MutinyMap.Capturing = true
	render.SetLightingMode(1)
	render.SetShadowsDisabled(true)
	render.PushFlashlightMode(false)
	render.SetScissorRect(x, y, x + w, y + h, true)

	local ok, err = pcall(render.RenderView, liveView)

	render.SetScissorRect(0, 0, 0, 0, false)
	render.PopFlashlightMode()
	render.SetShadowsDisabled(false)
	render.SetLightingMode(0)
	MutinyMap.Capturing = false

	if not ok then
		liveBasis = false
		ErrorNoHalt("[MutinyMap] live view failed: " .. tostring(err) .. "\n")
		return false
	end

	local fh = flipH:GetBool() and -1 or 1
	local fv = flipV:GetBool() and -1 or 1

	bOX, bOY, bOZ = liveOrigin.x, liveOrigin.y, liveOrigin.z
	bRX, bRY, bRZ = rx * fh, ry * fh, rz * fh
	bUX, bUY, bUZ = ux * fv, uy * fv, uz * fv
	bHW, bHT = halfWide, halfTall
	bVX, bVY, bVW, bVH = x, y, w, h
	liveBasis = true

	return true
end

function Capture.ProjectLive(x, y, z)
	if not liveBasis then return nil end

	local dx, dy, dz = x - bOX, y - bOY, z - bOZ
	local sx = (dx * bRX + dy * bRY + dz * bRZ) / bHW
	local sy = -(dx * bUX + dy * bUY + dz * bUZ) / bHT

	return bVX + (sx * 0.5 + 0.5) * bVW, bVY + (sy * 0.5 + 0.5) * bVH
end

