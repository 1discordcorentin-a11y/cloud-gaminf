-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/cl_sky.lua
local Environment = MutinyEnvironment
do
local Environment = MutinyEnvironment

local Client = Environment.Client
local Math = Environment.Math
local skyHook = "MutinyEnvironment.Client.Sky"
local skyboxHook = "MutinyEnvironment.Client.Skybox"
local cleanupHook = "MutinyEnvironment.Client.SkyCleanup"
local cloudAssetHook = "MutinyEnvironment.Client.CloudAssets"
local cloudTextureHook = "MutinyEnvironment.Client.CloudTextures"
local cloudSnapshotHook = "MutinyEnvironment.Client.CloudSnapshot"
local zero = Vector(0, 0, 0)
local boxMins = Vector(64, 64, 64)
local boxMaxs = Vector(-64, -64, -64)
local boxAngle = Angle(0, 0, 0)
local boxColor = Color(255, 255, 255, 255)
local moonColor = Color(198, 210, 232, 255)
local moonHaloColor = Color(154, 181, 226, 255)
local sample = {}
local appliedTop = Vector()
local appliedBottom = Vector()
local appliedSun = Vector()
local appliedDusk = Vector()
local appliedNormal = Vector()
local cloudMaterial
local previousCloudMaterial
local cloudMaterialSignature
local cloudDome
local sideCloudMaterials = {}
local sideCloudAspects = {}
local previousSideCloudMaterials = {}
local cloudLayerMaterials = {}
local cloudRenderTargets = {}
local cloudLayerAlphas = {}
local cloudMatrix = Matrix()
local cloudOffset = Vector()
local cloudVertex = Vector()
local cloudNormal = Vector(0, 0, -1)
local cloudTextureSize = 512
local cloudMaterialFlags = 2123826
rawset(_G, "MutinyEnvironmentCloudMaterialGeneration", nil)
local cloudAssetBlendAt
local cloudAssetBlendDuration = 12
local nextCloudTextureUpdate = 0
local nextCloudDomeUpdate = 0
local cloudDomeAmount = -1
local cloudDomeYaw
local cloudLayersReady = false
local cloudLayerDefinitions = {
	{ U = 132 / 512, V = 66 / 512, Drift = 4, Start = 0.06, Finish = 0.72, Opacity = 0.18 },
	{ U = 264 / 512, V = 132 / 512, Drift = 3, Start = 0.28, Finish = 0.84, Opacity = 0.32 },
	{ U = 396 / 512, V = 198 / 512, Drift = 2, Start = 0.5, Finish = 0.94, Opacity = 0.46 },
	{ U = 528 / 512, V = 264 / 512, Drift = 1, Start = 0.72, Finish = 1, Opacity = 0.62 }
}
local horizonDefinitions = {
	{ Yaw = 0, Size = 120, Material = 2, Onset = 0.02 },
	{ Yaw = -24, Size = 144, Material = 3, Onset = 0.08 },
	{ Yaw = 24, Size = 168, Material = 4, Onset = 0.15 },
	{ Yaw = -48, Size = 144, Material = 1, Onset = 0.23 },
	{ Yaw = 48, Size = 120, Material = 2, Onset = 0.32 },
	{ Yaw = -72, Size = 168, Material = 3, Onset = 0.42 },
	{ Yaw = 72, Size = 144, Material = 4, Onset = 0.53 },
	{ Yaw = -96, Size = 120, Material = 1, Onset = 0.64 },
	{ Yaw = 96, Size = 168, Material = 2, Onset = 0.75 },
	{ Yaw = 180, Size = 144, Material = 3, Onset = 0.86 }
}
local sideCloudAspectDefaults = { 1024 / 557, 1024 / 572, 1024 / 558, 1024 / 436 }
local cloudDomeSectors = 24
local cloudDomeRings = { 0, 0.14, 0.28, 0.42, 0.56, 0.7, 0.84, 1, 1.2, 1.4 }
local horizonPosition = Vector()
local horizonNormal = Vector()
local horizonColor = Color(255, 255, 255, 0)
local moonMaterial = CreateMaterial("mutiny_environment_runtime_moon_depth_v1", "UnlitGeneric", {
	["$basetexture"] = "sprites/glow04",
	["$translucent"] = "1",
	["$vertexalpha"] = "1",
	["$vertexcolor"] = "1"
})
local moonHaloMaterial = CreateMaterial("mutiny_environment_runtime_moon_halo_depth_v1", "UnlitGeneric", {
	["$basetexture"] = "sprites/light_glow02",
	["$additive"] = "1",
	["$translucent"] = "1",
	["$vertexalpha"] = "1",
	["$vertexcolor"] = "1"
})
local function destroyCloudDomes()
	if cloudDome and isfunction(cloudDome.Destroy) then
		pcall(cloudDome.Destroy, cloudDome)
	end

	cloudDome = nil
end

local function cloudFrontAlpha(x, y, amount, yaw)
	local coverage = Math.SmoothStep(Math.InverseLerp(amount, 0.02, 0.92))
	local radians = math.rad(yaw)
	local directionX = math.cos(radians)
	local directionY = math.sin(radians)
	local phase = radians * 0.73
	local irregularity = math.sin(x * 4.7 + y * 2.1 + phase) * 0.12 + math.sin(x * 2.3 - y * 5.1 - phase * 1.7) * 0.08
	local edge = x * directionX + y * directionY + irregularity
	local front = Math.Lerp(coverage, -1.08, 1.28)
	return 1 - Math.SmoothStep(Math.InverseLerp(edge, front - 0.25, front + 0.25))
end

local function addCloudDomeVertex(radial, yaw, amount, frontYaw)
	local cosine = math.cos(yaw)
	local sine = math.sin(yaw)
	local x = cosine * radial
	local y = sine * radial
	local z = radial <= 1 and 2 - 4 * math.pow(radial, 1.18) or -2 - (radial - 1) * 10
	local skirt = radial <= 1 and 1 or 1 - Math.SmoothStep(Math.InverseLerp(radial, 1, 1.4))
	local alpha = Math.Clamp(cloudFrontAlpha(x, y, amount, frontYaw) * skirt, 0, 1)
	cloudVertex.x = x * 20
	cloudVertex.y = y * 20
	cloudVertex.z = z
	mesh.Position(cloudVertex)
	mesh.Normal(cloudNormal)
	mesh.TexCoord(0, 0.5 + x * 0.5, 0.5 + y * 0.5)
	mesh.Color(255, 255, 255, math.floor(alpha * 255 + 0.5))
	mesh.AdvanceVertex()
end

local function rebuildCloudDome(amount, frontYaw)
	if not cloudDome then
		cloudDome = Mesh()
	end

	local ringIntervals = #cloudDomeRings - 1
	local triangleCount = cloudDomeSectors * (1 + (ringIntervals - 1) * 2)
	mesh.Begin(cloudDome, MATERIAL_TRIANGLES, triangleCount)

	for sector = 0, cloudDomeSectors - 1 do
		local yaw = sector / cloudDomeSectors * math.pi * 2
		local nextYaw = (sector + 1) / cloudDomeSectors * math.pi * 2
		local firstRadius = cloudDomeRings[2]
		addCloudDomeVertex(firstRadius, yaw, amount, frontYaw)
		addCloudDomeVertex(0, yaw, amount, frontYaw)
		addCloudDomeVertex(firstRadius, nextYaw, amount, frontYaw)

		for ring = 2, ringIntervals do
			local innerRadius = cloudDomeRings[ring]
			local outerRadius = cloudDomeRings[ring + 1]
			addCloudDomeVertex(innerRadius, yaw, amount, frontYaw)
			addCloudDomeVertex(outerRadius, nextYaw, amount, frontYaw)
			addCloudDomeVertex(outerRadius, yaw, amount, frontYaw)
			addCloudDomeVertex(innerRadius, yaw, amount, frontYaw)
			addCloudDomeVertex(innerRadius, nextYaw, amount, frontYaw)
			addCloudDomeVertex(outerRadius, nextYaw, amount, frontYaw)
		end
	end

	mesh.End()
	cloudDomeAmount = amount
	cloudDomeYaw = frontYaw
end

local function buildCloudDomes()
	destroyCloudDomes()
	cloudDomeAmount = -1
	cloudDomeYaw = nil
	rebuildCloudDome(0, 225)
end

local function buildCloudLayerResources()
	table.Empty(cloudLayerMaterials)
	table.Empty(cloudRenderTargets)
	table.Empty(cloudLayerAlphas)
	cloudLayersReady = false

	for index = 1, #cloudLayerDefinitions do
		local target = GetRenderTargetEx(
			"MutinyEnvironment_CloudLayer_" .. index,
			cloudTextureSize,
			cloudTextureSize,
			RT_SIZE_NO_CHANGE or 0,
			MATERIAL_RT_DEPTH_NONE,
			2,
			CREATERENDERTARGETFLAGS_UNFILTERABLE_OK or 0,
			IMAGE_FORMAT_RGBA8888
		)
		local material = CreateMaterial("mutiny_environment_cloud_layer_v4_" .. index, "UnlitGeneric", {
			["$basetexture"] = target and target:GetName() or "",
			["$translucent"] = "1",
			["$vertexalpha"] = "1",
			["$vertexcolor"] = "1",
			["$nofog"] = "1",
			["$nocull"] = "1",
			["$nolod"] = "1",
			["$nomip"] = "1",
			["$additive"] = "0"
		})

		if target and material and not material:IsError() then
			material:SetTexture("$basetexture", target)
			material:SetInt("$flags", cloudMaterialFlags)
			material:SetFloat("$translucent", 1)
			material:SetFloat("$vertexalpha", 1)
			material:SetFloat("$vertexcolor", 1)
			material:SetFloat("$nofog", 1)
			material:SetFloat("$nocull", 1)
			material:SetFloat("$nolod", 1)
			material:SetFloat("$nomip", 1)
			material:SetFloat("$additive", 0)

			if isfunction(material.Recompute) then
				pcall(material.Recompute, material)
			end

			material:SetTexture("$basetexture", target)

			cloudRenderTargets[index] = target
			cloudLayerMaterials[index] = material
		end
	end

	return #cloudLayerMaterials == #cloudLayerDefinitions
end

local function usableMaterial(path, flags)
	local material = Material(path, flags or "nocull noclamp smooth")

	if not material or material:IsError() then
		return nil
	end

	material:SetInt("$flags", cloudMaterialFlags)
	material:SetFloat("$nocull", 1)
	material:SetFloat("$additive", 0)

	if isfunction(material.Recompute) then
		pcall(material.Recompute, material)
	end

	return material
end

local function resolveCloudMaterial()
	local material
	local materialPath

	if file.Exists("materials/stormfox2/effects/clouds/clouds_big.png", "GAME") then
		materialPath = "stormfox2/effects/clouds/clouds_big.png"
		material = usableMaterial(materialPath)
	end

	if not material then
		for _, path in ipairs({ "models/props/de_port/clouds2", "models/props/de_port/clouds", "particle/particle_smokegrenade" }) do
			material = usableMaterial(path)

			if material then
				materialPath = path
				break
			end
		end
	end

	if not material then
		return false
	end

	local resolvedSides = {}
	local resolvedAspects = {}
	local signatures = { materialPath or "" }

	for index = 1, 4 do
		local path = "stormfox2/effects/clouds/side_cloud" .. index .. ".png"
		local sideMaterial

		if file.Exists("materials/" .. path, "GAME") then
			sideMaterial = usableMaterial(path, "nocull noclamp smooth")
		end

		resolvedSides[index] = sideMaterial or material
		resolvedAspects[index] = sideCloudAspectDefaults[index]
		signatures[#signatures + 1] = sideMaterial and path or materialPath or ""
	end

	local signature = table.concat(signatures, "|")

	if signature == cloudMaterialSignature then
		return true
	end

	if cloudMaterial then
		previousCloudMaterial = cloudMaterial
		previousSideCloudMaterials = sideCloudMaterials
		cloudAssetBlendAt = RealTime()
	else
		previousCloudMaterial = nil
		previousSideCloudMaterials = {}
		cloudAssetBlendAt = nil
	end

	cloudMaterial = material
	sideCloudMaterials = resolvedSides
	sideCloudAspects = resolvedAspects
	cloudMaterialSignature = signature
	nextCloudTextureUpdate = 0
	cloudLayersReady = false

	return true
end

local function cloudAssetBlend(now)
	if not previousCloudMaterial then
		return 1
	end

	local fraction = Math.SmoothStep(Math.Clamp(((now or RealTime()) - (cloudAssetBlendAt or 0)) / cloudAssetBlendDuration, 0, 1))

	if fraction >= 0.9999 then
		previousCloudMaterial = nil
		previousSideCloudMaterials = {}
		cloudAssetBlendAt = nil
		return 1
	end

	return fraction
end

local function ensureCloudMotion(now)
	local motion = Client.CloudMotion

	if not istable(motion) then
		motion = {}
		Client.CloudMotion = motion
	end

	motion.Layers = istable(motion.Layers) and motion.Layers or {}
	motion.At = tonumber(motion.At) or now or RealTime()

	for index = 1, #cloudLayerDefinitions do
		local layer = motion.Layers[index]

		if not istable(layer) then
			layer = { U = 0, V = 0 }
			motion.Layers[index] = layer
		end

		layer.U = tonumber(layer.U) or 0
		layer.V = tonumber(layer.V) or 0
	end

	return motion
end


local function updateCloudMotion(now)
	local motion = ensureCloudMotion(now)
	local delta = Math.Clamp(now - motion.At, 0, 0.25)
	motion.At = now

	if delta <= 0 then
		return
	end

	local windDirection, windSpeed = Environment.GetWind()
	local radians = math.rad(windDirection)
	local distance = math.max(tonumber(windSpeed) or 0, 0.1) * delta * 0.08 / cloudTextureSize
	local offsetU = math.cos(radians) * distance
	local offsetV = math.sin(radians) * distance

	for index = 1, #cloudLayerDefinitions do
		local definition = cloudLayerDefinitions[index]
		local layer = motion.Layers[index]
		local drift = definition.Drift or 1
		layer.U = (layer.U + offsetU * drift) % 1
		layer.V = (layer.V + offsetV * drift) % 1
	end
end

local function resolveCloudFrontYaw()
	local frontYaw = tonumber(Client.CloudFrontYaw)

	if not frontYaw then
		local windDirection = Environment.GetWind()
		frontYaw = Math.Wrap(windDirection, 360)
		Client.CloudFrontYaw = frontYaw
	end

	return frontYaw
end

local function updateCloudDome(now)
	if not cloudDome or now < nextCloudDomeUpdate then
		return
	end

	nextCloudDomeUpdate = now + 0.125
	local amount = Math.Clamp(Client.CloudEnvelope or 0, 0, 1)
	local frontYaw = resolveCloudFrontYaw()

	if math.abs(amount - cloudDomeAmount) <= 0.0015 and cloudDomeYaw == frontYaw then
		return
	end

	rebuildCloudDome(amount, frontYaw)
end

local function drawCloudSource(material, definition, motion, alpha)
	if not material or material:IsError() or alpha <= 0.001 then
		return
	end

	surface.SetMaterial(material)
	surface.SetDrawColor(255, 255, 255, math.floor(Math.Clamp(alpha, 0, 1) * 255 + 0.5))
	local x = ((definition.U + motion.U) % 1) * cloudTextureSize
	local y = ((definition.V + motion.V) % 1) * cloudTextureSize
	surface.DrawTexturedRect(x, y, cloudTextureSize, cloudTextureSize)
	surface.DrawTexturedRect(x - cloudTextureSize, y, cloudTextureSize, cloudTextureSize)
	surface.DrawTexturedRect(x, y - cloudTextureSize, cloudTextureSize, cloudTextureSize)
	surface.DrawTexturedRect(x - cloudTextureSize, y - cloudTextureSize, cloudTextureSize, cloudTextureSize)
end

local function updateCloudLayerTextures(now)
	if now < nextCloudTextureUpdate or not cloudMaterial then
		return
	end

	local motion = ensureCloudMotion(now)
	local blend = cloudAssetBlend(now)
	local amount = Math.Clamp(Client.CloudEnvelope or 0, 0, 1)
	local updated = 0
	nextCloudTextureUpdate = now + 0.125

	for index = 1, #cloudLayerDefinitions do
		local target = cloudRenderTargets[index]

		if target then
			local definition = cloudLayerDefinitions[index]
			local layerAlpha = Math.SmoothStep(Math.InverseLerp(amount, definition.Start, definition.Finish)) * definition.Opacity
			cloudLayerAlphas[index] = layerAlpha
			render.PushFilterMag(TEXFILTER.ANISOTROPIC)
			render.PushFilterMin(TEXFILTER.ANISOTROPIC)
			render.PushRenderTarget(target)
			render.Clear(0, 0, 0, 0, true, true)
			cam.Start2D()
			render.SetBlend(1)
			render.OverrideBlend(false)
			render.OverrideAlphaWriteEnable(true, true)
			local layerMotion = motion.Layers[index]

			if previousCloudMaterial and blend < 1 then
				drawCloudSource(previousCloudMaterial, definition, layerMotion, layerAlpha * (1 - blend))
			end

			drawCloudSource(cloudMaterial, definition, layerMotion, layerAlpha * blend)
			render.OverrideBlend(false)
			render.OverrideAlphaWriteEnable(false)
			cam.End2D()
			render.PopRenderTarget()
			cloudLayerMaterials[index]:SetTexture("$basetexture", target)
			render.PopFilterMin()
			render.PopFilterMag()
			updated = updated + 1
		end
	end

	cloudLayersReady = updated == #cloudLayerDefinitions
	render.SetBlend(1)
	surface.SetDrawColor(255, 255, 255, 255)
end

buildCloudDomes()
buildCloudLayerResources()
resolveCloudMaterial()
local previousSkyCleanup = Client.SkyCleanup

if isfunction(previousSkyCleanup) then
	if Client.Cleanups and Client.Cleanups.sky == previousSkyCleanup then
		Client.Cleanups.sky = nil
	end

	previousSkyCleanup("reload")
end

hook.Add("MutinyEnvironment.WeatherAssetsReady", cloudAssetHook, resolveCloudMaterial)
hook.Add("PreRender", cloudTextureHook, function()
	local amount = Math.Clamp(Client.CloudEnvelope or 0, 0, 1)

	if not Environment.IsClientActive() or not cloudMaterial or amount <= 0.001 then
		return
	end

	if amount < cloudLayerDefinitions[1].Start and (cloudLayerAlphas[1] or 0) <= 0.001 then
		return
	end

	updateCloudLayerTextures(RealTime())
end)
hook.Add("MutinyEnvironment.Snapshot", cloudSnapshotHook, function(snapshot, previous)
	local weather = snapshot and snapshot.Weather
	local prior = previous and previous.Weather
	local stormID = Environment.WeatherID.Thunderstorm

	if not weather or not prior or weather.Current == stormID or weather.Target ~= stormID then
		return
	end

	local now = tonumber(snapshot.ServerTime) or CurTime()
	local progress = Math.ResolveWeatherProgress(weather, now, true)
	local priorProgress = Math.ResolveWeatherProgress(prior, now, true)

	if progress < 0.05 and (prior.Current == stormID or prior.Target == stormID and priorProgress > 0.5) then
		Client.CloudEnvelope = 0
		Client.CloudEnvelopeAt = RealTime()
		Client.CloudFrontYaw = nil
		table.Empty(cloudLayerAlphas)
		cloudLayersReady = false
		nextCloudTextureUpdate = 0
		nextCloudDomeUpdate = 0
		cloudDomeAmount = -1
		cloudDomeYaw = nil
	end
end)

Client.Visual = Client.Visual or {
	TopColor = Vector(),
	BottomColor = Vector(),
	SunColor = Vector(),
	DuskColor = Vector(),
	SunNormal = Vector(1, 0, 0),
	MoonNormal = Vector(-1, 0, 0),
	FogColor = Vector(),
	Elevation = 0,
	Azimuth = 0,
	Cloud = 0,
	Precipitation = 0,
	FogDensity = 0,
	FogStart = 16000,
	FogEnd = 32000,
	SkyLight = 1,
	ExposureMin = 0.7,
	ExposureMax = 1,
	Bloom = 0.2,
	Saturation = 1,
	StarVisibility = 0,
	SunVisibility = 1,
	MoonVisibility = 0,
	DuskIntensity = 0,
	Lightning = 0,
	CloudControl = 0,
	GradingControl = 0,
	WindControl = 0,
	FogControl = 0,
	RainControl = 0,
	ThunderControl = 0
}

Client.SkyPaint = nil
Client.SkyOriginal = nil
Client.SkyResume = nil
Client.SkyYielding = false
Client.EnvSun = nil
Client.EnvSunNoDraw = nil
Client.CloudEntities = Client.CloudEntities or {}
Client.CloudEnvelope = 0
Client.CloudEnvelopeAt = RealTime()
Client.CloudFrontYaw = nil
Client.NextSkyEntitySearch = 0
Client.NextSkyUpdate = 0

local fallbackSky = CreateMaterial("mutiny_environment_runtime_sky", "g_sky", {
	["$topcolor"] = "[0.15 0.39 0.83]",
	["$bottomcolor"] = "[0.68 0.84 0.98]",
	["$fadebias"] = "1",
	["$hdrscale"] = "0.8",
	["$sunnormal"] = "[1 0 0]",
	["$suncolor"] = "[1 0.92 0.78]",
	["$sunsize"] = "1.5",
	["$duskcolor"] = "[1 0.2 0.045]",
	["$duskscale"] = "0.7",
	["$duskintensity"] = "0",
	["$startexture"] = "skybox/starfield",
	["$starfade"] = "0",
	["$starscale"] = "0.5",
	["$starpos"] = "0",
	["$starlayers"] = "2"
})

local function setVector(output, x, y, z)
	output.x = x
	output.y = y
	output.z = z
	return output
end

local function blendVector(output, from, to, fraction)
	output.x = Math.Lerp(fraction, from.x, to.x)
	output.y = Math.Lerp(fraction, from.y, to.y)
	output.z = Math.Lerp(fraction, from.z, to.z)
	return output
end

local function copyVector(input)
	return Vector(input.x, input.y, input.z)
end

local function captureSky(sky)
	return {
		TopColor = copyVector(sky:GetTopColor()),
		BottomColor = copyVector(sky:GetBottomColor()),
		FadeBias = sky:GetFadeBias(),
		HDRScale = sky:GetHDRScale(),
		SunSize = sky:GetSunSize(),
		SunNormal = copyVector(sky:GetSunNormal()),
		SunColor = copyVector(sky:GetSunColor()),
		DuskScale = sky:GetDuskScale(),
		DuskIntensity = sky:GetDuskIntensity(),
		DuskColor = copyVector(sky:GetDuskColor()),
		DrawStars = sky:GetDrawStars(),
		StarTexture = sky:GetStarTexture(),
		StarLayers = sky:GetStarLayers(),
		StarScale = sky:GetStarScale(),
		StarFade = sky:GetStarFade(),
		StarSpeed = sky:GetStarSpeed()
	}
end

local function restoreSky()
	local sky = Client.SkyPaint
	local original = Client.SkyOriginal

	if IsValid(sky) and original then
		sky:SetTopColor(original.TopColor)
		sky:SetBottomColor(original.BottomColor)
		sky:SetFadeBias(original.FadeBias)
		sky:SetHDRScale(original.HDRScale)
		sky:SetSunSize(original.SunSize)
		sky:SetSunNormal(original.SunNormal)
		sky:SetSunColor(original.SunColor)
		sky:SetDuskScale(original.DuskScale)
		sky:SetDuskIntensity(original.DuskIntensity)
		sky:SetDuskColor(original.DuskColor)
		sky:SetDrawStars(original.DrawStars)
		sky:SetStarTexture(original.StarTexture)
		sky:SetStarLayers(original.StarLayers)
		sky:SetStarScale(original.StarScale)
		sky:SetStarFade(original.StarFade)
		sky:SetStarSpeed(original.StarSpeed)
	end

	if IsValid(Client.EnvSun) and Client.EnvSunNoDraw ~= nil then
		Client.EnvSun:SetNoDraw(Client.EnvSunNoDraw)
	end

	Client.SkyOriginal = nil
	Client.SkyResume = nil
	Client.SkyYielding = false
	Client.EnvSunNoDraw = nil
end

local function restoreClouds()
	for index = 1, #Client.CloudEntities do
		local entry = Client.CloudEntities[index]

		if IsValid(entry.Entity) and entry.Synthetic then
			entry.Entity:Remove()
		elseif IsValid(entry.Entity) then
			entry.Entity:SetRenderMode(entry.RenderMode)
			entry.Entity:SetMaterial(entry.Material or "")
			entry.Entity:SetColor(entry.Color)
			entry.Entity:SetRenderOrigin()
			entry.Entity:SetRenderAngles()
		end
	end

	Client.CloudEntities = {}
end

local function findNamedEntity(name, className)
	if isstring(name) and name ~= "" then
		local entities = ents.FindByName(name)

		for index = 1, #entities do
			if IsValid(entities[index]) and (not className or entities[index]:GetClass() == className) then
				return entities[index]
			end
		end
	end

	if className then
		local entities = ents.FindByClass(className)
		return entities[1]
	end
end

local function acquireSkyEntities()
	local profile = Environment.GetProfile()

	if not profile then
		return
	end

	if not IsValid(Client.SkyPaint) then
		restoreSky()
		Client.SkyPaint = findNamedEntity(profile.Targets.SkyPaint, "env_skypaint")
	end

	if IsValid(Client.SkyPaint) and not Client.SkyOriginal then
		Client.SkyOriginal = captureSky(Client.SkyPaint)
	end

	if not IsValid(Client.EnvSun) then
		Client.EnvSun = findNamedEntity(profile.Targets.Sun, "env_sun")
	end

	if IsValid(Client.EnvSun) and Client.EnvSunNoDraw == nil then
		Client.EnvSunNoDraw = Client.EnvSun:GetNoDraw()
	end

	local definitions = {}
	local definitionTargets = {}
	local configuredLayers = profile.CloudLayers or {}

	for index = 1, #configuredLayers do
		local layer = configuredLayers[index]

		if isstring(layer.Target) and layer.Target ~= "" and not definitionTargets[layer.Target] then
			definitions[#definitions + 1] = layer
			definitionTargets[layer.Target] = true
		end
	end

	local cloudTargets = profile.Targets.Clouds

	if isstring(cloudTargets) then
		cloudTargets = { cloudTargets }
	end

	for index = 1, #(cloudTargets or {}) do
		local target = cloudTargets[index]

		if isstring(target) and target ~= "" and not definitionTargets[target] then
			definitions[#definitions + 1] = { Target = target, Density = 1, Brightness = 1 }
			definitionTargets[target] = true
		end
	end

	local known = {}

	for index = 1, #Client.CloudEntities do
		local entry = Client.CloudEntities[index]

		if IsValid(entry.Entity) then
			known[entry.Entity] = entry

		end
	end

	for definitionIndex = 1, #definitions do
		local definition = definitions[definitionIndex]
		local clouds = ents.FindByName(definition.Target)

		for entityIndex = 1, #clouds do
			local entity = clouds[entityIndex]
			local entry = known[entity]

			if IsValid(entity) and not entry then
				entity:SetRenderOrigin()
				entity:SetRenderAngles()
				local color = entity:GetColor()
				entry = {
					Entity = entity,
					RenderMode = entity:GetRenderMode(),
					Material = entity:GetMaterial(),
					Color = Color(color.r, color.g, color.b, color.a),
					Applied = Color(color.r, color.g, color.b, color.a),
					Target = definition.Target
				}
				Client.CloudEntities[#Client.CloudEntities + 1] = entry
				known[entity] = entry
			end

			if entry then
				entry.Density = tonumber(definition.Density) or 1
				entry.Brightness = tonumber(definition.Brightness) or 1
				entry.MaterialOverride = definition.Material
				entry.FadeLayer = entry.Color.a <= 0 and (tonumber(definition.AuthoredAlpha) or entry.Color.a) <= 0
				entry.Legacy = definition.Legacy == true
			end
		end
	end
end

local function calculateVisual()
	local profile = Environment.GetProfile()

	if not profile then
		return
	end

	local flash = isfunction(Environment.GetLightningFlash) and Environment.GetLightningFlash() or 0
	Environment.GetSkySample(sample, nil, flash)
	local weather = sample.Weather
	local visual = Client.Visual
	local cloud = sample.Cloud
	local daylight = Math.SmoothStep(Math.InverseLerp(sample.Elevation, profile.Visual.DaylightFadeStart, profile.Visual.DaylightFull))
	setVector(visual.TopColor, sample.TopColor.x, sample.TopColor.y, sample.TopColor.z)
	setVector(visual.BottomColor, sample.BottomColor.x, sample.BottomColor.y, sample.BottomColor.z)
	setVector(visual.SunColor, sample.SunColor.x, sample.SunColor.y, sample.SunColor.z)
	setVector(visual.DuskColor, sample.DuskColor.x, sample.DuskColor.y, sample.DuskColor.z)
	setVector(visual.SunNormal, sample.SunNormal.x, sample.SunNormal.y, sample.SunNormal.z)
	setVector(visual.MoonNormal, -sample.SunNormal.x, -sample.SunNormal.y, -sample.SunNormal.z)
	local fogTint = weather.FogTint
	local twilight = 1 - Math.InverseLerp(math.abs(sample.Elevation), 0, 12)
	local fogRed = (Math.Lerp(daylight, 24, 164) + twilight * 24 * (1 - cloud)) / 255 * fogTint[1]
	local fogGreen = (Math.Lerp(daylight, 33, 192) + twilight * 8 * (1 - cloud)) / 255 * fogTint[2]
	local fogBlue = (Math.Lerp(daylight, 54, 214) - twilight * 12 * (1 - cloud)) / 255 * fogTint[3]
	local fogFlash = Math.Clamp(sample.Lightning * 0.45, 0, 0.65)
	setVector(visual.FogColor, Math.Lerp(fogFlash, Math.Clamp(fogRed, 0, 1), 0.63), Math.Lerp(fogFlash, Math.Clamp(fogGreen, 0, 1), 0.76), Math.Lerp(fogFlash, Math.Clamp(fogBlue, 0, 1), 1))
	visual.Elevation = sample.Elevation
	visual.Azimuth = sample.Azimuth
	visual.Cloud = cloud
	visual.Precipitation = weather.Precipitation
	visual.FogDensity = Math.Clamp(weather.FogDensity + (1 - daylight) * 0.025, 0, 1)
	visual.FogStart = weather.FogStart * Math.Lerp(daylight, 0.72, 1)
	visual.FogEnd = weather.FogEnd * Math.Lerp(daylight, 0.82, 1)
	visual.SkyLight = weather.SkyLight
	visual.ExposureMin = weather.ExposureMin
	visual.ExposureMax = weather.ExposureMax
	visual.Bloom = weather.Bloom
	visual.Saturation = weather.Saturation
	visual.StarVisibility = sample.StarVisibility
	visual.SunVisibility = sample.SunVisibility
	visual.MoonVisibility = visual.StarVisibility * (1 - cloud * 0.94) * (1 - Math.Clamp(flash, 0, 1))
	visual.DuskIntensity = sample.DuskIntensity
	visual.Lightning = sample.Lightning
	visual.Storm = weather.Storm or 0
	visual.Severity = weather.Severity or 0
	visual.CloudControl = weather.CloudControl or 0
	visual.GradingControl = weather.GradingControl or 0
	visual.WindControl = weather.WindControl or 0
	visual.FogControl = weather.FogControl or 0
	visual.RainControl = weather.RainControl or 0
	visual.ThunderControl = weather.ThunderControl or 0
end

local function applyFallbackMaterial()
	local visual = Client.Visual
	fallbackSky:SetVector("$topcolor", visual.TopColor)
	fallbackSky:SetVector("$bottomcolor", visual.BottomColor)
	fallbackSky:SetFloat("$fadebias", 1)
	fallbackSky:SetFloat("$hdrscale", 0.8)
	fallbackSky:SetVector("$sunnormal", visual.SunNormal)
	fallbackSky:SetVector("$suncolor", visual.SunColor)
	fallbackSky:SetFloat("$sunsize", 1.5)
	fallbackSky:SetVector("$duskcolor", visual.DuskColor)
	fallbackSky:SetFloat("$duskscale", 0.72)
	fallbackSky:SetFloat("$duskintensity", visual.DuskIntensity)
	fallbackSky:SetFloat("$starfade", visual.StarVisibility * 1.5)
	fallbackSky:SetFloat("$starscale", 0.52)
	fallbackSky:SetFloat("$starpos", Environment.GetMinutes() / 1440)
	fallbackSky:SetInt("$starlayers", visual.StarVisibility > 0.01 and 2 or 0)
end

local function applySkyPaint(weight)
	local sky = Client.SkyPaint
	local original = Client.SkyOriginal

	if not IsValid(sky) or not original then
		return
	end

	local visual = Client.Visual
	local base = Client.SkyResume or original
	blendVector(appliedTop, base.TopColor, visual.TopColor, weight)
	blendVector(appliedBottom, base.BottomColor, visual.BottomColor, weight)
	blendVector(appliedSun, base.SunColor, visual.SunColor, weight)
	blendVector(appliedDusk, base.DuskColor, visual.DuskColor, weight)
	blendVector(appliedNormal, base.SunNormal, visual.SunNormal, weight)
	sky:SetTopColor(appliedTop)
	sky:SetBottomColor(appliedBottom)
	sky:SetFadeBias(Math.Lerp(weight, base.FadeBias, 1))
	sky:SetHDRScale(Math.Lerp(weight, base.HDRScale, 0.8))
	sky:SetSunSize(Math.Lerp(weight, base.SunSize, 1.5))
	sky:SetSunNormal(appliedNormal)
	sky:SetSunColor(appliedSun)
	sky:SetDuskScale(Math.Lerp(weight, base.DuskScale, 0.72))
	sky:SetDuskIntensity(Math.Lerp(weight, base.DuskIntensity, visual.DuskIntensity))
	sky:SetDuskColor(appliedDusk)
	local authoredStars = weight < 0.5
	sky:SetDrawStars(authoredStars and base.DrawStars or visual.StarVisibility > 0.01)
	sky:SetStarTexture(authoredStars and base.StarTexture or "skybox/starfield")
	sky:SetStarLayers(authoredStars and base.StarLayers or visual.StarVisibility > 0.01 and 2 or 1)
	sky:SetStarScale(Math.Lerp(weight, base.StarScale, 0.52))
	sky:SetStarFade(Math.Lerp(weight, base.StarFade, visual.StarVisibility * 1.5))
	sky:SetStarSpeed(Math.Lerp(weight, base.StarSpeed, 0.006))

	if IsValid(Client.EnvSun) then
		Client.EnvSun:SetNoDraw(weight >= 0.5 or Client.EnvSunNoDraw == true)
	end
end

local function applyClouds(weight, now)
	local profile = Environment.GetProfile()

	if not profile then
		return
	end

	local visual = profile.Visual
	local effectWeight = weight * Math.Clamp(Client.CloudEnvelope or 0, 0, 1)
	local daylight = Math.SmoothStep(Math.InverseLerp(Client.Visual.Elevation, visual.DaylightFadeStart, visual.DaylightFull))
	local cloudLight = Math.Lerp(daylight, 82, 255) / 255 * Math.Lerp(Client.Visual.Cloud, 1, 0.72)
	cloudLight = Math.Lerp(Math.Clamp(Client.Visual.Lightning * 0.7, 0, 0.9), cloudLight, 1)

	for index = #Client.CloudEntities, 1, -1 do
		local entry = Client.CloudEntities[index]

		if not IsValid(entry.Entity) then
			table.remove(Client.CloudEntities, index)
		elseif effectWeight <= 0 then
			if entry.Active then
				entry.Entity:SetRenderMode(entry.RenderMode)
				entry.Entity:SetMaterial(entry.Material or "")
				entry.Entity:SetColor(entry.Color)
				entry.Entity:SetRenderOrigin()
				entry.Entity:SetRenderAngles()
				entry.Active = false
			end
		else
			local applied = entry.Applied
			local base = entry.ResumeColor or entry.Color
			local brightness = Math.Clamp((entry.Brightness or 1) * cloudLight * 255, 0, 255)

			if entry.Legacy then
				local fade = Math.SmoothStep(Math.Clamp(effectWeight / 0.72, 0, 1))
				local shade = fade * 0.34
				applied.r = Math.Lerp(shade, base.r, brightness)
				applied.g = Math.Lerp(shade, base.g, brightness)
				applied.b = Math.Lerp(shade, base.b, brightness)
				applied.a = math.floor(base.a * (1 - fade) + 0.5)
			elseif entry.FadeLayer then
				applied.r = Math.Lerp(effectWeight, base.r, brightness)
				applied.g = Math.Lerp(effectWeight, base.g, brightness)
				applied.b = Math.Lerp(effectWeight, base.b, brightness)
				local layerAlpha = Math.Clamp(visual.CloudMaximumAlpha * (entry.Density or 1), 0, visual.CloudMaximumAlpha)
				applied.a = Math.Lerp(effectWeight, base.a, layerAlpha)
			else
				applied.r = Math.Lerp(effectWeight, base.r, brightness)
				applied.g = Math.Lerp(effectWeight, base.g, brightness)
				applied.b = Math.Lerp(effectWeight, base.b, brightness)
				applied.a = base.a
			end

			entry.Entity:SetRenderMode(RENDERMODE_TRANSCOLOR)
			entry.Entity:SetMaterial(entry.MaterialOverride or entry.Material or "")
			entry.Entity:SetColor(applied)
			entry.Active = true

			if weight >= 0.999 then
				entry.ResumeColor = nil
			end
		end
	end
end

local function beginYield()
	if Client.SkyYielding then
		return
	end

	Client.SkyYielding = true

	if IsValid(Client.SkyPaint) then
		Client.SkyResume = captureSky(Client.SkyPaint)
	end

	for index = 1, #Client.CloudEntities do
		local entry = Client.CloudEntities[index]

		if IsValid(entry.Entity) then
			local color = entry.Entity:GetColor()
			entry.ResumeColor = Color(color.r, color.g, color.b, color.a)
		end
	end
end

function Environment.GetVisualState()
	return Client.Visual
end

local function updateCloudEnvelope(now)
	local target = Math.Clamp(Client.Visual.CloudControl or 0, 0, 1)
	local current = Math.Clamp(tonumber(Client.CloudEnvelope) or 0, 0, 1)
	local delta = Math.Clamp(now - (Client.CloudEnvelopeAt or now), 0, 0.25)
	local rate = target > current and 0.22 or 0.36
	current = Math.Lerp(1 - math.exp(-delta * rate), current, target)

	if math.abs(target - current) <= 0.00035 then
		current = target
	end

	Client.CloudEnvelope = current
	Client.CloudEnvelopeAt = now
end

hook.Add("Think", skyHook, function()
	local now = RealTime()
	local weight = Environment.GetClientControlWeight()

	if not Environment.IsClientActive() then
		if Client.SkyOriginal then
			restoreSky()
		end

		if #Client.CloudEntities > 0 then
			restoreClouds()
		end

		Client.CloudEnvelope = 0
		Client.CloudEnvelopeAt = now
		Client.CloudFrontYaw = nil
		ensureCloudMotion(now).At = now
		nextCloudDomeUpdate = 0
		cloudDomeAmount = -1
		cloudDomeYaw = nil

		if cloudLayersReady or next(cloudLayerAlphas) ~= nil then
			table.Empty(cloudLayerAlphas)
			cloudLayersReady = false
			nextCloudTextureUpdate = 0
		end

		return
	end

	if weight <= 0 then
		beginYield()
		return
	end

	Client.SkyYielding = false

	if now < Client.NextSkyUpdate then
		return
	end

	Client.NextSkyUpdate = now + 0.05
	calculateVisual()
	updateCloudEnvelope(now)
	updateCloudMotion(now)
	updateCloudDome(now)

	if now >= Client.NextSkyEntitySearch then
		Client.NextSkyEntitySearch = now + 1
		acquireSkyEntities()
	end

	applyFallbackMaterial()
	applySkyPaint(weight * Math.Clamp(Client.Visual.GradingControl or 0, 0, 1))
	applyClouds(weight, now)

	if weight >= 0.999 then
		Client.SkyResume = nil
	end
end)

local function cloudColor(visual)
	local bottom = visual.BottomColor or Vector(0.5, 0.55, 0.62)
	return Math.Clamp(bottom.x, 0, 1), Math.Clamp(bottom.y, 0, 1), Math.Clamp(bottom.z, 0, 1)
end

local function drawCloudHorizon(visual, weight)
	local amount = Math.Clamp(Client.CloudEnvelope or 0, 0, 1)

	if amount <= 0.001 or #sideCloudMaterials <= 0 then
		return
	end

	local red, green, blue = cloudColor(visual)
	local assetBlend = cloudAssetBlend(RealTime())
	local frontYaw = resolveCloudFrontYaw()
	horizonColor.r = math.floor(red * 255 + 0.5)
	horizonColor.g = math.floor(green * 255 + 0.5)
	horizonColor.b = math.floor(blue * 255 + 0.5)
	for index = 1, #horizonDefinitions do
		local definition = horizonDefinitions[index]
		local fraction = Math.SmoothStep(Math.Clamp((amount - definition.Onset) / math.max(1 - definition.Onset, 0.01), 0, 1))

		if fraction > 0.001 then
			local growth = 0.18 + fraction * 0.82
			local cloudSize = definition.Size * growth
			local yaw = math.rad(frontYaw + definition.Yaw)
			local pitch = math.rad(definition.Size * 0.11)
			local horizontal = math.cos(pitch)
			horizonNormal.x = horizontal * math.cos(yaw)
			horizonNormal.y = horizontal * math.sin(yaw)
			horizonNormal.z = -math.sin(pitch)
			horizonPosition.x = horizonNormal.x * -200
			horizonPosition.y = horizonNormal.y * -200
			horizonPosition.z = horizonNormal.z * -200 - 20 - (1 - fraction) * definition.Size * 0.38
			local alpha = Math.Clamp(175 * fraction * weight, 0, 175)
			local aspect = sideCloudAspects[definition.Material] or 2
			local previousMaterial = previousSideCloudMaterials[definition.Material] or previousCloudMaterial

			if previousMaterial and assetBlend < 1 then
				horizonColor.a = math.floor(alpha * (1 - assetBlend) + 0.5)
				render.SetMaterial(previousMaterial)
				render.DrawQuadEasy(horizonPosition, horizonNormal, cloudSize * aspect, cloudSize, horizonColor, 180)
			end

			horizonColor.a = math.floor(alpha * assetBlend + 0.5)
			render.SetMaterial(sideCloudMaterials[definition.Material] or cloudMaterial)
			render.DrawQuadEasy(horizonPosition, horizonNormal, cloudSize * aspect, cloudSize, horizonColor, 180)
		end
	end
end

local function drawCloudDomes(visual, weight)
	if not cloudDome or not cloudLayersReady or #cloudLayerMaterials <= 0 then
		return
	end

	local amount = Math.Clamp(Client.CloudEnvelope or 0, 0, 1)

	if amount <= 0.001 then
		return
	end

	local red, green, blue = cloudColor(visual)
	for index = 1, #cloudLayerDefinitions do
		local layerAlpha = cloudLayerAlphas[index] or 0

		if layerAlpha > 0.001 then
			local shade = 1 + amount * (#cloudLayerDefinitions - index) * 0.1
			render.SetColorModulation(Math.Clamp(red * shade, 0, 1), Math.Clamp(green * shade, 0, 1), Math.Clamp(blue * shade, 0, 1))
			render.SetMaterial(cloudLayerMaterials[index])
			cloudMatrix:Identity()
			cloudOffset.x = 0
			cloudOffset.y = 0
			cloudOffset.z = 2 - (index - 1) * 0.4
			cloudMatrix:Translate(cloudOffset)
			cam.PushModelMatrix(cloudMatrix)
			render.SetBlend(Math.Clamp(weight, 0, 1))
			cloudDome:Draw()
			cam.PopModelMatrix()
		end
	end

	render.SetBlend(1)
	render.SetColorModulation(1, 1, 1)
end

hook.Add("PostDraw2DSkyBox", skyboxHook, function()
	local weight = Environment.GetClientControlWeight()

	if not Environment.IsClientActive() or weight <= 0 then
		return
	end

	cam.Start3D(zero, EyeAngles(), nil, nil, nil, nil, nil, 1, 32000)
	render.OverrideDepthEnable(true, false)
	render.SuppressEngineLighting(true)
	render.SetLightingMode(0)
	local visual = Client.Visual
	local gradingWeight = weight * Math.Clamp(visual.GradingControl or 0, 0, 1)

	if not IsValid(Client.SkyPaint) then
		local profile = Environment.GetProfile()

		if profile and profile.UseProceduralSky == true then
			boxColor.a = math.floor(255 * gradingWeight + 0.5)
			render.SetMaterial(fallbackSky)
			render.DrawBox(zero, boxAngle, boxMins, boxMaxs, boxColor)
		end
	end

	drawCloudHorizon(visual, weight)
	drawCloudDomes(visual, weight)
	local moonVisibility = visual.MoonVisibility * weight * math.max(Math.Clamp(visual.CloudControl or 0, 0, 1), Math.Clamp(visual.GradingControl or 0, 0, 1))

	if moonVisibility > 0.002 then
		local position = visual.MoonNormal * 50
		moonHaloColor.a = 34 * moonVisibility
		moonColor.a = 225 * moonVisibility
		render.SetMaterial(moonHaloMaterial)
		render.DrawSprite(position, 1.55, 1.55, moonHaloColor)
		render.SetMaterial(moonMaterial)
		render.DrawSprite(position, 0.5, 0.5, moonColor)
	end

	render.SuppressEngineLighting(false)
	render.SetLightingMode(0)
	render.OverrideDepthEnable(false, false)
	cam.End3D()
	render.SetColorMaterial()
end)

hook.Add("PostCleanupMap", cleanupHook, function()
	restoreSky()
	restoreClouds()
	Client.SkyPaint = nil
	Client.EnvSun = nil
	Client.CloudEnvelope = 0
	Client.CloudEnvelopeAt = RealTime()
	Client.CloudFrontYaw = nil
	Client.NextSkyEntitySearch = 0
	ensureCloudMotion(RealTime()).At = RealTime()
	nextCloudTextureUpdate = 0
	nextCloudDomeUpdate = 0
	cloudDomeAmount = -1
	cloudDomeYaw = nil
	cloudLayersReady = false
	table.Empty(cloudLayerAlphas)
end)

function Client.SkyCleanup(reason)
	restoreSky()
	restoreClouds()
	hook.Remove("Think", skyHook)
	hook.Remove("PreRender", cloudTextureHook)
	hook.Remove("PostDraw2DSkyBox", skyboxHook)
	hook.Remove("PostCleanupMap", cleanupHook)
	hook.Remove("MutinyEnvironment.WeatherAssetsReady", cloudAssetHook)
	hook.Remove("MutinyEnvironment.Snapshot", cloudSnapshotHook)

	destroyCloudDomes()
	cloudMaterial = nil
	previousCloudMaterial = nil
	sideCloudMaterials = {}
	sideCloudAspects = {}
	previousSideCloudMaterials = {}
	cloudLayerMaterials = {}
	cloudRenderTargets = {}
	cloudLayerAlphas = {}
	cloudLayersReady = false
	nextCloudDomeUpdate = 0
	cloudDomeAmount = -1
	cloudDomeYaw = nil

	if reason ~= "reload" and reason ~= "replace" then
		Client.CloudMotion = nil
		Client.CloudFrontYaw = nil
	end
end

Environment.RegisterClientCleanup("sky", Client.SkyCleanup)
end
do
local Environment = MutinyEnvironment

local Client = Environment.Client
local Math = Environment.Math
local worldFogHook = "MutinyEnvironment.Client.WorldFog"
local skyFogHook = "MutinyEnvironment.Client.SkyFog"
local thinkHook = "MutinyEnvironment.Client.Atmosphere"
local renderHook = "MutinyEnvironment.Client.Tonemap"
local colorHook = "MutinyEnvironment.Client.Color"
local lightningHook = "MutinyEnvironment.Client.Lightning"
local lightningRenderHook = "MutinyEnvironment.Client.LightningRender"
local snapshotHook = "MutinyEnvironment.Client.AtmosphereSnapshot"
local cleanupHook = "MutinyEnvironment.Client.AtmosphereCleanup"
local shadowDirection = Vector()
local radiositySample = {}
local lightningUp = Vector(0, 0, 1)
local lightningHaloColor = Color(126, 174, 255, 0)
local lightningCoreColor = Color(244, 249, 255, 0)
local lightningTextureColor = Color(255, 255, 255, 0)
local lightningFlashColor = Color(190, 218, 255, 0)
local colorModify = {
	["$pp_colour_addr"] = 0,
	["$pp_colour_addg"] = 0,
	["$pp_colour_addb"] = 0,
	["$pp_colour_brightness"] = 0,
	["$pp_colour_contrast"] = 1,
	["$pp_colour_colour"] = 1,
	["$pp_colour_mulr"] = 0,
	["$pp_colour_mulg"] = 0,
	["$pp_colour_mulb"] = 0
}
local lightningHaloMaterial = CreateMaterial("mutiny_environment_lightning_halo_v1_visible", "UnlitGeneric", {
	["$basetexture"] = "sprites/physbeam_white",
	["$additive"] = "1",
	["$translucent"] = "1",
	["$vertexalpha"] = "1",
	["$vertexcolor"] = "1",
	["$nocull"] = "1",
	["$nofog"] = "1"
})
local lightningCoreMaterial = CreateMaterial("mutiny_environment_lightning_core_v1_visible", "UnlitGeneric", {
	["$basetexture"] = "sprites/physbeam_white",
	["$additive"] = "1",
	["$translucent"] = "1",
	["$vertexalpha"] = "1",
	["$vertexcolor"] = "1",
	["$nocull"] = "1",
	["$nofog"] = "1"
})
local stormfoxLightningMaterial
local stormfoxLightningEnds = {}
local stormfoxLightningLight
local nextLightningMaterialCheck = 0

local function usableLightningMaterial(value)
	return value and not value:IsError()
end

local function loadStormFoxLightningMaterials()
	if usableLightningMaterial(stormfoxLightningMaterial) then
		return true
	end

	local now = RealTime()

	if now < nextLightningMaterialCheck then
		return false
	end

	nextLightningMaterialCheck = now + 2

	if not file.Exists("materials/stormfox2/effects/lightning.vmt", "GAME") then
		return false
	end

	stormfoxLightningMaterial = Material("stormfox2/effects/lightning", "smooth")
	stormfoxLightningEnds[1] = Material("stormfox2/effects/lightning_end", "smooth")
	stormfoxLightningEnds[2] = Material("stormfox2/effects/lightning_end2", "smooth")
	stormfoxLightningLight = Material("stormfox2/effects/lightning_light", "smooth")
	return usableLightningMaterial(stormfoxLightningMaterial)
end

local previousAtmosphereCleanup = Client.AtmosphereCleanup

if isfunction(previousAtmosphereCleanup) then
	if Client.Cleanups and Client.Cleanups.atmosphere == previousAtmosphereCleanup then
		Client.Cleanups.atmosphere = nil
	end

	previousAtmosphereCleanup("reload")
end

Client.NativeFog = nil
Client.NativeTonemap = nil
Client.NativeShadow = nil
Client.NextAtmosphereEntitySearch = 0
Client.NextShadowUpdate = 0
Client.ShadowApplied = false
Client.ToneApplied = false
Client.LightningEvents = {}
Client.AtmosphereDormant = false
Client.Radiosity = Client.Radiosity or {}

local Radiosity = Client.Radiosity
Radiosity.Initialized = Radiosity.Initialized == true
Radiosity.Active = Radiosity.Active
Radiosity.PendingActive = Radiosity.PendingActive
Radiosity.PendingAt = Radiosity.PendingAt
Radiosity.RestoreValue = Radiosity.RestoreValue
Radiosity.RestoreFrame = Radiosity.RestoreFrame
Radiosity.NextCheck = 0

local function findNamedEntity(name, className)
	if isstring(name) and name ~= "" then
		local entities = ents.FindByName(name)

		for index = 1, #entities do
			local entity = entities[index]

			if IsValid(entity) and entity:GetClass() == className then
				return entity
			end
		end
	end

	local entities = ents.FindByClass(className)
	return entities[1]
end

local function acquireEntities()
	local profile = Environment.GetProfile()

	if not profile then
		return
	end

	if not IsValid(Client.NativeFog) then
		Client.NativeFog = findNamedEntity(profile.Targets.Fog, "env_fog_controller")
	end

	if not IsValid(Client.NativeTonemap) then
		Client.NativeTonemap = findNamedEntity(profile.Targets.Tonemap, "env_tonemap_controller")
	end

	if not IsValid(Client.NativeShadow) then
		Client.NativeShadow = findNamedEntity(profile.Targets.Shadow, "shadow_control")
	end
end

local function lightningPulse(value, startAt, rise, fall, strength)
	if value < startAt or value > startAt + rise + fall then
		return 0
	end

	if value < startAt + rise then
		return Math.SmoothStep((value - startAt) / rise) * strength
	end

	return (1 - Math.SmoothStep((value - startAt - rise) / fall)) * strength
end

local function lightningEnvelope(elapsed, duration)
	duration = Math.Clamp(duration or 0.94, 0.8, 1.05)

	if elapsed < 0 or elapsed > duration then
		return 0
	end

	local life = elapsed / duration
	local pulse = math.max(
		lightningPulse(life, 0, 0.012, 0.105, 1),
		lightningPulse(life, 0.17, 0.018, 0.2, 0.34)
	)
	return math.max(pulse, 0.025 * math.pow(1 - life, 1.5))
end

local function boltRandom(randomState, minimum, maximum)
	randomState.Seed, randomState.Value = Math.NextSeed(randomState.Seed)
	return Math.Lerp(randomState.Value, minimum, maximum)
end

local function resolveSharedLightningColumn(position)
	local profile = Environment.GetProfile()
	local bounds = profile and profile.Bounds

	if not bounds or not isvector(bounds.Min) or not isvector(bounds.Max) or not isvector(position) then
		return
	end

	local impact = Vector(position.x, position.y, position.z)
	local sample = impact + lightningUp * 12

	if bit.band(util.PointContents(sample), CONTENTS_SOLID) ~= 0 then
		return
	end

	local upperZ = math.min(bounds.Max.z + 512, 16000)
	local lowerZ = math.max(bounds.Min.z - 256, -16000)
	local skyTrace = Math.TraceSkyLine({
		start = sample,
		endpos = Vector(impact.x, impact.y, upperZ),
		mask = MASK_SOLID_BRUSHONLY
	}, 5)

	if skyTrace.StartSolid or not skyTrace.Hit or not skyTrace.HitSky or skyTrace.HitNormal.z >= -0.01 then
		return
	end

	local strikeStart = skyTrace.HitPos + skyTrace.HitNormal * 4
	local groundTrace = util.TraceLine({
		start = strikeStart,
		endpos = Vector(strikeStart.x, strikeStart.y, lowerZ),
		mask = MASK_SOLID_BRUSHONLY
	})

	if groundTrace.StartSolid or not groundTrace.Hit or groundTrace.HitSky or strikeStart:DistToSqr(groundTrace.HitPos) < 4096 or groundTrace.HitPos:DistToSqr(impact) > 9216 then
		return
	end

	return strikeStart, groundTrace.HitPos + groundTrace.HitNormal * 2, groundTrace.HitNormal
end

local function makeSharedLightningBolt(position, seed, sequence, intensity)
	local strikeStart, impact, impactNormal = resolveSharedLightningColumn(position)

	if not strikeStart then
		return
	end

	local axis = impact - strikeStart
	local distance = axis:Length()

	if distance < 64 then
		return
	end

	axis:Mul(1 / distance)
	local basisA = axis:Cross(lightningUp)

	if basisA:LengthSqr() < 0.001 then
		basisA = Vector(1, 0, 0)
	else
		basisA:Normalize()
	end

	local basisB = axis:Cross(basisA)
	basisB:Normalize()
	local randomState = {
		Seed = ((tonumber(seed) or 1) + (tonumber(sequence) or 0) * 104729 + 7919) % 2147483647
	}
	local segmentCount = Math.Clamp(math.floor(distance / 520 + 15.5), 17, 24)
	local points = { Vector(strikeStart.x, strikeStart.y, strikeStart.z) }
	local driftA = 0
	local driftB = 0
	local maximumDrift = Math.Clamp(distance * 0.027, 24, 150)

	for index = 1, segmentCount - 1 do
		local fraction = index / segmentCount
		local taper = math.sin(fraction * math.pi) ^ 0.72
		local amplitude = maximumDrift * (0.32 + taper * 0.68)
		driftA = driftA * 0.46 + boltRandom(randomState, -amplitude, amplitude)
		driftB = driftB * 0.46 + boltRandom(randomState, -amplitude * 0.72, amplitude * 0.72)
		local point = LerpVector(fraction, strikeStart, impact)
		point:Add(basisA * driftA * taper)
		point:Add(basisB * driftB * taper)
		points[#points + 1] = point
	end

	points[#points + 1] = Vector(impact.x, impact.y, impact.z)
	local fuzzy = {}

	for index = 2, #points - 3 do
		local direction = points[index + 1] - points[index - 1]

		if direction:LengthSqr() > 0.001 then
			direction:Normalize()
		else
			direction:Set(axis)
		end

		local randomDirection = Angle(boltRandom(randomState, -120, 120) + 90, boltRandom(randomState, 0, 360), boltRandom(randomState, -120, 120)):Forward()
		randomDirection:Add(direction * 2)

		if randomDirection:LengthSqr() > 0.001 then
			randomDirection:Normalize()
		end

		fuzzy[index] = {
			Direction = randomDirection,
			Scale = boltRandom(randomState, 1.05, 1.42),
			Material = index % 2 + 1
		}
	end

	return {
		Points = points,
		Fuzzy = fuzzy,
		TextureStep = boltRandom(randomState, 0.4, 0.8),
		RevealPoint = Vector(),
		Start = strikeStart,
		Impact = impact,
		ImpactNormal = Vector(impactNormal.x, impactNormal.y, impactNormal.z),
		Distance = distance,
		Duration = boltRandom(randomState, 0.68, 0.88)
	}
end

local function drawSharedPath(path, width, color, reveal)
	local points = path.Points
	local segmentCount = #points - 1

	if segmentCount < 1 or reveal <= 0 then
		return
	end

	local progress = Math.Clamp(reveal, 0, 1) * segmentCount
	local fullSegments = math.floor(progress)
	local partial = progress - fullSegments
	local hasPartial = fullSegments < segmentCount and partial > 0.001
	local vertexCount = fullSegments + 1 + (hasPartial and 1 or 0)

	if vertexCount < 2 then
		return
	end

	render.StartBeam(vertexCount)

	for index = 1, fullSegments + 1 do
		render.AddBeam(points[index], width, path.TextureStep * (index - 1) % 1, color)
	end

	if hasPartial then
		local from = points[fullSegments + 1]
		local to = points[fullSegments + 2]
		local point = path.RevealPoint
		point.x = Math.Lerp(partial, from.x, to.x)
		point.y = Math.Lerp(partial, from.y, to.y)
		point.z = Math.Lerp(partial, from.z, to.z)
		render.AddBeam(point, width, path.TextureStep * progress % 1, color)
	end

	render.EndBeam()
end

local function triggerSharedLightningImpact(event)
	if event.ImpactPlayed or not event.Bolt then
		return
	end

	event.ImpactPlayed = true
	local effect = EffectData()
	effect:SetOrigin(event.Bolt.Impact + event.Bolt.ImpactNormal * 4)
	effect:SetMagnitude(Math.Clamp(3.5 + event.Intensity * 2.5, 4, 8))
	effect:SetNormal(event.Bolt.ImpactNormal)
	effect:SetRadius(8)
	util.Effect("Sparks", effect, true, true)
end

local function drawSharedLightningBolt(event, elapsed, weight)
	local bolt = event.Bolt
	local duration = event.Duration or 0.78

	if not bolt or elapsed < 0 or elapsed > duration then
		return
	end

	local reveal = Math.Clamp(elapsed / 0.035, 0, 1)
	local strength = Math.Clamp(lightningEnvelope(elapsed, duration) * event.Intensity * weight, 0, 1.35)

	if strength <= 0.002 then
		return
	end

	local hasStormFox = loadStormFoxLightningMaterials()

	if hasStormFox then
		lightningTextureColor.a = math.floor(Math.Clamp(strength, 0, 1) * 255 + 0.5)
		render.SetMaterial(stormfoxLightningMaterial)
		drawSharedPath(bolt, 400, lightningTextureColor, reveal)
	end

	lightningHaloColor.a = math.floor(Math.Clamp(strength * 0.42, 0, 0.72) * 255 + 0.5)
	lightningCoreColor.a = math.floor(Math.Clamp(strength * 1.35, 0, 1) * 255 + 0.5)
	render.SetMaterial(lightningHaloMaterial)
	drawSharedPath(bolt, Math.Clamp(38 + bolt.Distance * 0.008, 42, 76), lightningHaloColor, reveal)
	render.SetMaterial(lightningCoreMaterial)
	drawSharedPath(bolt, Math.Clamp(7 + event.Intensity * 2.2 + bolt.Distance / 1500, 8, 15), lightningCoreColor, reveal)

	if hasStormFox and elapsed < 0.34 then
		local visibleIndex = math.min(math.floor(reveal * (#bolt.Points - 1)) + 1, #bolt.Points - 3)
		local branchFade = 1 - Math.SmoothStep(Math.InverseLerp(elapsed, 0.06, 0.34))

		for index = 2, visibleIndex do
			local fuzzy = bolt.Fuzzy[index]
			local fuzzyStrength = Math.Clamp(reveal * 1.35 - index * 0.025, 0, 1) * branchFade

			if fuzzy and fuzzyStrength > 0.01 then
				local material = stormfoxLightningEnds[fuzzy.Material]

				if usableLightningMaterial(material) then
					local width = material:Width() * fuzzyStrength * fuzzy.Scale
					local height = material:Height() * fuzzyStrength * fuzzy.Scale
					lightningTextureColor.a = math.floor(Math.Clamp(strength * fuzzyStrength, 0, 1) * 255 + 0.5)
					render.SetMaterial(material)
					render.DrawBeam(bolt.Points[index], bolt.Points[index] + fuzzy.Direction * height, width, 1 - fuzzyStrength, 1, lightningTextureColor)
				end
			end
		end
	end

	if elapsed >= 0.03 then
		triggerSharedLightningImpact(event)
	end

	if hasStormFox and elapsed >= 0.03 and usableLightningMaterial(stormfoxLightningLight) then
		local columnStrength = (1 - Math.SmoothStep(Math.InverseLerp(elapsed, 0.04, 0.24))) * Math.Clamp(event.Intensity * weight, 0, 1.3)

		if columnStrength > 0.002 then
			lightningFlashColor.a = math.floor(Math.Clamp(columnStrength, 0, 1) * 255 + 0.5)
			render.SetMaterial(stormfoxLightningLight)
			render.DrawBeam(bolt.Start, bolt.Impact, 24400, 0.3, 0.7, lightningFlashColor)
			render.DrawSprite(bolt.Impact, 220 + 180 * columnStrength, 220 + 180 * columnStrength, lightningFlashColor)
		end
	end
end

function Environment.GetLightningFlash(atTime)
	local now = atTime or CurTime()
	local maximum = 0

	for index = 1, #Client.LightningEvents do
		local event = Client.LightningEvents[index]
		local value = lightningEnvelope(now - event.FireAt, event.Duration) * event.Intensity

		if value > maximum then
			maximum = value
		end
	end

	local exposure = isfunction(Environment.GetOutdoorExposure) and Environment.GetOutdoorExposure() or 1
	exposure = Math.Clamp(tonumber(exposure) or 1, 0, 1)
	return Math.Clamp(maximum, 0, 1.5) * Math.Lerp(exposure, 0.18, 1)
end

local function addLightning(event)
	if not Environment.IsClientActive() or Environment.IsNuclearAtmosphereActive() or not event or not isvector(event.Position) then
		return
	end

	local now = CurTime()
	local fireAt = tonumber(event.LocalFireAt)

	if not fireAt then
		fireAt = math.max(tonumber(event.FireAt) or now + Math.Clamp(tonumber(event.Delay) or 0, 0, 65.535), now)
	end
	local sequence = math.floor(tonumber(event.Sequence) or 0)
	local seed = math.floor(tonumber(event.Seed) or 1)
	local intensity = Math.Clamp(event.Intensity or 1, 0.1, 2)
	local bolt = makeSharedLightningBolt(event.Position, seed, sequence, intensity)
	local duration = bolt and bolt.Duration or 0.82 + math.abs(seed + sequence * 31) % 24 / 100
	local resolvedPosition = bolt and bolt.Impact or event.Position
	event.ResolvedPosition = Vector(resolvedPosition.x, resolvedPosition.y, resolvedPosition.z)

	if bolt then
		event.ResolvedStart = Vector(bolt.Start.x, bolt.Start.y, bolt.Start.z)
	end

	Client.LightningEvents[#Client.LightningEvents + 1] = {
		Sequence = sequence,
		Seed = seed,
		Position = Vector(resolvedPosition.x, resolvedPosition.y, resolvedPosition.z),
		Intensity = intensity,
		FireAt = fireAt,
		LightId = 40721 + (sequence * 131 + seed % 127) % 4093,
		Bolt = bolt,
		Duration = duration
	}

	while #Client.LightningEvents > 3 do
		table.remove(Client.LightningEvents, 1)
	end
end

hook.Add("PostDrawOpaqueRenderables", lightningRenderHook, function(drawingDepth, drawingSkybox)
	if drawingDepth or drawingSkybox then
		return
	end

	if not Environment.IsClientActive() or Environment.IsNuclearAtmosphereActive() then
		return
	end

	local now = CurTime()

	for index = #Client.LightningEvents, 1, -1 do
		local event = Client.LightningEvents[index]

		if now - event.FireAt > (event.Duration or 0.94) + 0.12 then
			table.remove(Client.LightningEvents, index)
		end
	end

	local weight = Environment.GetClientControlWeight()

	if weight <= 0 then
		return
	end

	for index = 1, #Client.LightningEvents do
		local event = Client.LightningEvents[index]
		drawSharedLightningBolt(event, now - event.FireAt, weight)
	end
end)

local function renderLightning(now)
	for index = #Client.LightningEvents, 1, -1 do
		local event = Client.LightningEvents[index]

		if now - event.FireAt > (event.Duration or 0.94) + 0.12 then
			table.remove(Client.LightningEvents, index)
		end
	end

	local weight = Environment.GetClientControlWeight()

	if weight <= 0 then
		return
	end

	local outdoorExposure = isfunction(Environment.GetOutdoorExposure) and Environment.GetOutdoorExposure() or 1
	outdoorExposure = Math.Clamp(tonumber(outdoorExposure) or 1, 0, 1)
	local shelterScale = Math.Lerp(Math.Clamp(outdoorExposure, 0, 1), 0.12, 1)

	for index = 1, #Client.LightningEvents do
		local event = Client.LightningEvents[index]
		local elapsed = now - event.FireAt
		local flash = lightningEnvelope(elapsed, event.Duration) * event.Intensity * weight

		if flash > 0.005 then
			local light = DynamicLight(event.LightId)

			if light then
				light.pos = event.Bolt and event.Bolt.Impact or event.Position
				light.r = 176
				light.g = 206
				light.b = 255
				light.brightness = 6.8 * flash * shelterScale
				light.decay = 18000
				light.size = (7200 + 2600 * event.Intensity) * Math.Lerp(shelterScale, 0.58, 1)
				light.dietime = CurTime() + 0.08
				light.nomodel = false
				light.noworld = false
				event.LightRendered = true
			end
		end
	end
end

local function configureFog(distanceScale, outdoorExposure)
	local visual = Environment.GetVisualState()

	if not visual then
		return false
	end

	local weight = Environment.GetClientControlWeight()

	if weight <= 0 then
		return false
	end

	local fogControl = Math.Clamp(visual.FogControl or 0, 0, 1)

	if fogControl <= 0.0005 then
		return false
	end

	distanceScale = distanceScale or 1
	local fogStart = math.max(visual.FogStart * distanceScale, 0)
	local fogEnd = math.max(visual.FogEnd * distanceScale, fogStart + 1)
	local density = Math.Clamp(visual.FogDensity * weight * fogControl, 0, 1)
	local exposure = Math.Clamp(outdoorExposure == nil and 1 or outdoorExposure, 0, 1)
	local interior = 1 - exposure

	if interior > 0 then
		local interiorStart = math.min(math.max(fogStart + 500 * distanceScale, 800 * distanceScale), fogEnd * 0.75)
		local interiorEnd = math.max(fogEnd * 1.35, interiorStart + 1200 * distanceScale)
		fogStart = Math.Lerp(interior, fogStart, interiorStart)
		fogEnd = Math.Lerp(interior, fogEnd, interiorEnd)
		density = density * Math.Lerp(interior, 1, 0.32)
	end

	local color = visual.FogColor
	render.FogMode(MATERIAL_FOG_LINEAR)
	render.FogStart(fogStart)
	render.FogEnd(fogEnd)
	render.FogMaxDensity(density)
	render.FogColor(math.floor(color.x * 255 + 0.5), math.floor(color.y * 255 + 0.5), math.floor(color.z * 255 + 0.5))
	return true
end

hook.Add("SetupWorldFog", worldFogHook, function()
	if not Environment.IsClientActive() or Environment.IsNuclearAtmosphereActive() then
		return
	end

	local player = LocalPlayer()

	if IsValid(player) then
		local contents = util.PointContents(player:EyePos())

		if bit.band(contents, bit.bor(CONTENTS_WATER, CONTENTS_SLIME)) ~= 0 then
			return
		end
	end

	local exposure = isfunction(Environment.GetOutdoorExposure) and Environment.GetOutdoorExposure() or 1

	if configureFog(1, exposure) then
		return true
	end
end)

hook.Add("SetupSkyboxFog", skyFogHook, function(scale)
	if not Environment.IsClientActive() or Environment.IsNuclearAtmosphereActive() then
		return
	end

	local profile = Environment.GetProfile()
	local skyScale = tonumber(scale)

	if not skyScale or skyScale <= 0 then
		skyScale = profile and profile.SkyCamera and profile.SkyCamera.Scale or 16
	end

	if configureFog(skyScale, 1) then
		return true
	end
end)

local function getEffectiveDaylightActive()
	local profile = Environment.GetProfile()

	if not profile or not Environment.IsClientActive() then
		return nil
	end

	local elevation = Math.GetSolar(profile, Environment.GetMinutes())
	Environment.GetWeatherSample(radiositySample)
	local daylight = Math.SmoothStep(Math.InverseLerp(elevation, profile.Visual.DaylightFadeStart, profile.Visual.DaylightFull))
	local effectiveDaylight = Math.Clamp(daylight * radiositySample.SkyLight * (1 - radiositySample.Cloud * 0.52), 0, 1)
	return effectiveDaylight > 0.01
end

local function restoreRadiosity()
	if Radiosity.RestoreValue == nil then
		return
	end

	RunConsoleCommand("r_radiosity", Radiosity.RestoreValue)
	Radiosity.RestoreValue = nil
	Radiosity.RestoreFrame = nil
end

local function scheduleRadiosityRefresh(force)
	local active = getEffectiveDaylightActive()

	if active == nil then
		return
	end

	if not Radiosity.Initialized then
		Radiosity.Initialized = true
		Radiosity.Active = active
		return
	end

	if not force and Radiosity.Active == active then
		return
	end

	Radiosity.Active = active
	Radiosity.PendingActive = active
	Radiosity.PendingAt = RealTime() + 2.8
end

local function updateRadiosity(now)
	if Radiosity.RestoreValue ~= nil and FrameNumber() >= (Radiosity.RestoreFrame or 0) then
		restoreRadiosity()
	end

	if now >= Radiosity.NextCheck then
		Radiosity.NextCheck = now + 0.25
		scheduleRadiosityRefresh(false)
	end

	if not Radiosity.PendingAt or now < Radiosity.PendingAt then
		return
	end

	local active = getEffectiveDaylightActive()

	if active == nil or active ~= Radiosity.PendingActive or Environment.IsNuclearAtmosphereActive() then
		Radiosity.PendingAt = now + 2.8
		return
	end

	local convar = GetConVar("r_radiosity")

	if not convar then
		Radiosity.PendingAt = nil
		Radiosity.PendingActive = nil
		return
	end

	local original = convar:GetString()
	local alternate = tonumber(original) == 0 and "1" or "0"
	RunConsoleCommand("r_radiosity", alternate)
	Radiosity.RestoreValue = original
	Radiosity.RestoreFrame = FrameNumber() + 1
	Radiosity.PendingAt = nil
	Radiosity.PendingActive = nil
end

local function restoreShadows()
	if not Client.ShadowApplied then
		return
	end

	local profile = Environment.GetProfile()

	if profile then
		local _, _, authoredDirection = Math.GetSolar(profile, profile.AuthoredMinute)
		shadowDirection.x = -authoredDirection.x
		shadowDirection.y = -authoredDirection.y
		shadowDirection.z = -authoredDirection.z
		render.SetShadowDirection(shadowDirection)
		render.SetShadowColor(89, 89, 89)
		render.SetShadowDistance(profile.Visual.AuthoredShadowDistance or profile.Visual.ShadowDistance)
	end

	Client.ShadowApplied = false
end

local function updateShadows()
	local profile = Environment.GetProfile()
	local visual = Environment.GetVisualState()

	if not profile or not visual or profile.UseDynamicStormShadows ~= true or (visual.GradingControl or 0) <= 0.0005 then
		restoreShadows()
		return
	end

	local weight = Environment.GetClientControlWeight()

	if weight <= 0 then
		return
	end

	local visibility = Math.SmoothStep(Math.InverseLerp(visual.Elevation, profile.Visual.ShadowDisableElevation, 8))
	local lowSun = 1 - Math.SmoothStep(Math.InverseLerp(visual.Elevation, 2, 24))
	local gray = Math.Lerp(visual.Cloud ^ 1.2, Math.Lerp(lowSun, 82, 116), 151)
	shadowDirection.x = -visual.SunNormal.x
	shadowDirection.y = -visual.SunNormal.y
	shadowDirection.z = -visual.SunNormal.z
	render.SetShadowDirection(shadowDirection)
	render.SetShadowColor(gray, gray, gray)
	render.SetShadowDistance(profile.Visual.ShadowDistance * visibility * weight)
	Client.ShadowApplied = true
end

local function resetToneMapping()
	if Client.ToneApplied then
		render.SetGoalToneMappingScale(1)
		Client.ToneApplied = false
	end
end

hook.Add("PreRender", renderHook, function()
	if not Environment.IsClientActive() or Environment.IsNuclearAtmosphereActive() or IsValid(Client.NativeTonemap) then
		resetToneMapping()
		return
	end

	if not isfunction(render.GetHDREnabled) or not render.GetHDREnabled() then
		resetToneMapping()
		return
	end

	local visual = Environment.GetVisualState()

	if not visual or (visual.GradingControl or 0) <= 0.0005 then
		resetToneMapping()
		return
	end

	local daylight = Math.SmoothStep(Math.InverseLerp(visual.Elevation, -6, 10))
	local weight = Environment.GetClientControlWeight()
	local scale = Math.Lerp(daylight, 1.08, 0.96)
	scale = scale + (1 - visual.SkyLight) * 0.025 + Environment.GetLightningFlash() * 0.18
	scale = Math.Lerp(weight, 1, scale)
	render.SetGoalToneMappingScale(Math.Clamp(scale, 0.9, 1.3))
	Client.ToneApplied = true
end)

hook.Add("RenderScreenspaceEffects", colorHook, function()
	if not Environment.IsClientActive() or Environment.IsNuclearAtmosphereActive() then
		return
	end

	local weight = Environment.GetClientControlWeight()
	local visual = Environment.GetVisualState()

	if weight <= 0 or not visual or (visual.GradingControl or 0) <= 0.0005 then
		return
	end

	local saturation = Math.Clamp(1 + ((visual.Saturation or 1) - 1) * 0.58, 0.76, 1.03)
	local severity = Math.Clamp(visual.Severity or 0, 0, 1)
	local flash = Math.Clamp(Environment.GetLightningFlash() or 0, 0, 1)
	colorModify["$pp_colour_brightness"] = (-severity * 0.006 + flash * 0.018) * weight
	colorModify["$pp_colour_contrast"] = Math.Lerp(weight, 1, 1 + severity * 0.025)
	colorModify["$pp_colour_colour"] = Math.Lerp(weight, 1, saturation)
	DrawColorModify(colorModify)
end)

hook.Add("MutinyEnvironment.Lightning", lightningHook, addLightning)
hook.Add("MutinyEnvironment.Snapshot", snapshotHook, function()
	if Environment.IsClientActive() then
		scheduleRadiosityRefresh(false)
	end
end)

local function clearLightning()
	for index = 1, #Client.LightningEvents do
		local event = Client.LightningEvents[index]

		if event.LightRendered and event.LightId then
			local light = DynamicLight(event.LightId)

			if light then
				light.brightness = 0
				light.size = 0
				light.dietime = CurTime()
			end
		end
	end

	Client.LightningEvents = {}
end

local function deactivateAtmosphere()
	restoreShadows()
	resetToneMapping()
	restoreRadiosity()
	clearLightning()
	Radiosity.PendingActive = nil
	Radiosity.PendingAt = nil
	Radiosity.NextCheck = 0
	Client.AtmosphereDormant = true
end

hook.Add("Think", thinkHook, function()
	local now = RealTime()

	if not Environment.IsClientActive() or Environment.IsNuclearAtmosphereActive() or (Environment.GetClientControlWeight() <= 0 and #Client.LightningEvents <= 0) then
		if not Client.AtmosphereDormant or #Client.LightningEvents > 0 or Client.ShadowApplied or Client.ToneApplied or Radiosity.RestoreValue ~= nil then
			deactivateAtmosphere()
		end

		return
	end

	Client.AtmosphereDormant = false

	if now >= Client.NextAtmosphereEntitySearch then
		Client.NextAtmosphereEntitySearch = now + 1
		acquireEntities()
	end

	updateRadiosity(now)

	if CurTime() >= Client.NextShadowUpdate then
		Client.NextShadowUpdate = CurTime() + 0.05
		updateShadows()
	end

	renderLightning(CurTime())
end)

hook.Add("PostCleanupMap", cleanupHook, function()
	deactivateAtmosphere()
	Client.NativeFog = nil
	Client.NativeTonemap = nil
	Client.NativeShadow = nil
	Client.NextAtmosphereEntitySearch = 0
	Radiosity.Initialized = false
	Radiosity.Active = nil
	Radiosity.PendingActive = nil
	Radiosity.PendingAt = nil
	Radiosity.NextCheck = 0
end)

function Client.AtmosphereCleanup()
	deactivateAtmosphere()
	hook.Remove("SetupWorldFog", worldFogHook)
	hook.Remove("SetupSkyboxFog", skyFogHook)
	hook.Remove("PreRender", renderHook)
	hook.Remove("RenderScreenspaceEffects", colorHook)
	hook.Remove("MutinyEnvironment.Lightning", lightningHook)
	hook.Remove("PostDrawOpaqueRenderables", lightningRenderHook)
	hook.Remove("PostDrawTranslucentRenderables", lightningRenderHook)
	hook.Remove("MutinyEnvironment.Snapshot", snapshotHook)
	hook.Remove("Think", thinkHook)
	hook.Remove("PostCleanupMap", cleanupHook)
end

Environment.RegisterClientCleanup("atmosphere", Client.AtmosphereCleanup)
end
do
local Environment = MutinyEnvironment

local Client = Environment.Client
local Math = Environment.Math
local thinkHook = "MutinyEnvironment.Client.Audio"
local lightningHook = "MutinyEnvironment.Client.Thunder"
local cleanupHook = "MutinyEnvironment.Client.AudioCleanup"
local assetHook = "MutinyEnvironment.Client.AudioAssets"
local audioConVar = CreateClientConVar("mutiny_environment_audio", "1", true, false, "", 0, 1)
local speedOfSound = 18004
local thunderCandidates = {
	"stormfox2/amb/thunder_strike.ogg",
	"stormfox2/amb/thunder_strike2.ogg",
	"ambient/atmosphere/thunder1.wav",
	"ambient/atmosphere/thunder2.wav",
	"ambient/atmosphere/thunder3.wav",
	"ambient/atmosphere/thunder4.wav"
}
local thunderDurations = {
	["stormfox2/amb/thunder_strike.ogg"] = 9.5565,
	["stormfox2/amb/thunder_strike2.ogg"] = 21.4485
}
local thunderAnchorModel = "models/props_junk/PopCan01a.mdl"

local function verifiedSound(path)
	return isstring(path) and path ~= "" and file.Exists("sound/" .. path, "GAME")
end

local function verifiedCandidates(candidates)
	local output = {}

	for index = 1, #candidates do
		if verifiedSound(candidates[index]) then
			output[#output + 1] = candidates[index]
		end
	end

	return output
end

local thunderSounds = {}
local thunderFallbackSounds = {}
local closeThunderSound
local farThunderSound

local previousAudioCleanup = Client.AudioCleanup

if isfunction(previousAudioCleanup) then
	if Client.Cleanups and Client.Cleanups.audio == previousAudioCleanup then
		Client.Cleanups.audio = nil
	end

	previousAudioCleanup("reload")
end

local audioGeneration = (tonumber(rawget(_G, "MutinyEnvironmentAudioGeneration")) or 0) + 1
rawset(_G, "MutinyEnvironmentAudioGeneration", audioGeneration)
Client.Audio = Client.Audio or {}

local State = Client.Audio
State.Loops = {
	Rain = { Pitch = 100 },
	RainOutside = { Pitch = 100 },
	RainRoof = { Pitch = 100 },
	RainMetal = { Pitch = 100 },
	RainGlass = { Pitch = 100 },
	Wind = { Pitch = 96 },
	Gust = { Pitch = 96 }
}
State.Thunder = {}
State.ActiveThunder = {}
State.NextUpdate = 0
State.Dormant = false
State.WeatherSample = State.WeatherSample or {}
State.NextAcousticTrace = 0
State.RoofMaterial = nil
State.RoofDistance = 2048
State.DirectExposure = State.DirectExposure or 0
State.NearestOutsideDistance = 4096
State.NearestWindowDistance = 4096
State.AcousticSamples = {}
State.AcousticIndex = 1
State.AcousticOrigin = State.AcousticOrigin or Vector()
State.HasAcousticOrigin = false
local acousticStart = Vector()
local acousticEnd = Vector()
local acousticTrace = {
	start = acousticStart,
	endpos = acousticEnd,
	mask = MASK_SOLID
}
local acousticProbeStart = Vector()
local acousticProbeEnd = Vector()
local acousticSkyStart = Vector()
local acousticSkyEnd = Vector()
local acousticDirection = Vector()
local acousticProbeTrace = {
	start = acousticProbeStart,
	endpos = acousticProbeEnd,
	mask = MASK_SHOT
}
local acousticSkyTrace = {
	start = acousticSkyStart,
	endpos = acousticSkyEnd,
	mask = MASK_SOLID_BRUSHONLY
}
local acousticProbeDistances = { 72, 140, 240, 380, 560 }
local acousticDirectionCount = 12
local acousticDirectionStep = 360 / acousticDirectionCount
local acousticProbeRange = 600

local function stopLoop(entry)
	entry.LoadSerial = (entry.LoadSerial or 0) + 1
	entry.Loading = false

	if IsValid(entry.Channel) then
		entry.Channel:Stop()
	end

	if entry.Patch then
		entry.Patch:Stop()
	end

	entry.Channel = nil
	entry.Patch = nil
	entry.Playing = false
	entry.Volume = 0
	entry.TargetVolume = 0
	entry.SmoothedVolume = 0
	entry.LastStreamUpdate = nil
	entry.SilentAt = 0
end

local function refreshSoundAssets()
	local paths = {
		Rain = verifiedCandidates({ "stormfox2/amb/rain_light.ogg", "ambient/weather/rumble_rain_nowind.wav", "ambient/weather/rain.wav" }),
		RainOutside = verifiedCandidates({ "stormfox2/amb/rain_outside.ogg", "ambient/weather/rain.wav", "ambient/weather/rumble_rain_nowind.wav" }),
		RainRoof = verifiedCandidates({ "stormfox2/amb/rain_roof.ogg", "ambient/weather/rumble_rain_nowind.wav" }),
		RainMetal = verifiedCandidates({ "stormfox2/amb/rain_roof_metal.ogg", "ambient/weather/rumble_rain_nowind.wav" }),
		RainGlass = verifiedCandidates({ "stormfox2/amb/rain_glass.ogg", "ambient/weather/rain.wav" }),
		Wind = verifiedCandidates({ "ambient/wind/wasteland_wind.wav", "ambient/wind/wind_rooftop1.wav" }),
		Gust = verifiedCandidates({ "ambient/wind/wind_med1.wav", "ambient/wind/wind_med2.wav", "ambient/wind/windgust.wav" })
	}

	for key, candidates in pairs(paths) do
		local entry = State.Loops[key]
		local path = candidates[1]

		if entry then
			entry.Paths = candidates

			if entry.Path ~= path or entry.PathIndex ~= 1 then
				stopLoop(entry)
				entry.Path = path
				entry.PathIndex = 1
			end
		end
	end

	table.Empty(thunderSounds)
	table.Empty(thunderFallbackSounds)
	closeThunderSound = nil
	farThunderSound = nil

	for index = 1, 2 do
		if verifiedSound(thunderCandidates[index]) then
			thunderSounds[#thunderSounds + 1] = thunderCandidates[index]

			if index == 1 then
				closeThunderSound = thunderCandidates[index]
			else
				farThunderSound = thunderCandidates[index]
			end
		end
	end

	for index = 3, #thunderCandidates do
		if verifiedSound(thunderCandidates[index]) then
			thunderFallbackSounds[#thunderFallbackSounds + 1] = thunderCandidates[index]
		end
	end

	if #thunderSounds <= 0 then
		for index = 1, #thunderFallbackSounds do
			thunderSounds[#thunderSounds + 1] = thunderFallbackSounds[index]
		end
	end

	closeThunderSound = closeThunderSound or thunderSounds[1]
	farThunderSound = farThunderSound or thunderSounds[#thunderSounds]
end

refreshSoundAssets()
hook.Add("MutinyEnvironment.WeatherAssetsReady", assetHook, refreshSoundAssets)

local function isStreamPath(path)
	return isstring(path) and string.sub(string.lower(path), -4) == ".ogg"
end

local function smoothStreamVolume(entry, target)
	local now = RealTime()
	local elapsed = Math.Clamp(now - (entry.LastStreamUpdate or now - 0.2), 0, 0.5)
	local current = Math.Clamp(tonumber(entry.SmoothedVolume) or 0, 0, 1)
	local response = target > current and 4.2 or 2.6
	local fraction = 1 - math.exp(-elapsed * response)
	current = Math.Lerp(fraction, current, target)

	if math.abs(target - current) <= 0.0005 then
		current = target
	end

	entry.LastStreamUpdate = now
	entry.SmoothedVolume = current
	return current
end

local function setStreamLoop(entry, volume, pitch)
	entry.TargetVolume = volume
	entry.TargetPitch = pitch

	if IsValid(entry.Channel) then
		if isfunction(entry.Channel.GetState) and entry.Channel:GetState() == 0 then
			entry.Channel:Play()
		end

		local smoothedVolume = smoothStreamVolume(entry, volume)
		entry.Channel:SetPlaybackRate(Math.Clamp(pitch / 100, 0.5, 1.5))
		entry.Channel:SetVolume(system.HasFocus() and smoothedVolume or 0)
		entry.Playing = true
		entry.Volume = smoothedVolume
		return
	end

	entry.Channel = nil
	entry.Playing = false

	if volume <= 0.001 or entry.Loading or RealTime() < (entry.NextStreamAttempt or 0) or not sound or not isfunction(sound.PlayFile) then
		return
	end

	entry.Loading = true
	entry.LoadSerial = (entry.LoadSerial or 0) + 1
	local serial = entry.LoadSerial
	local path = entry.Path
	sound.PlayFile("sound/" .. path, "noblock noplay", function(channel)
		if rawget(_G, "MutinyEnvironmentAudioGeneration") ~= audioGeneration or entry.LoadSerial ~= serial or entry.Path ~= path then
			if IsValid(channel) then
				channel:Stop()
			end

			return
		end

		entry.Loading = false

		if not IsValid(channel) then
			local nextIndex = (entry.PathIndex or 1) + 1
			local nextPath = entry.Paths and entry.Paths[nextIndex]

			if nextPath then
				entry.PathIndex = nextIndex
				entry.Path = nextPath
				entry.NextStreamAttempt = RealTime() + 0.1
			else
				entry.NextStreamAttempt = RealTime() + 4
			end

			return
		end

		entry.Channel = channel
		entry.PathIndex = entry.PathIndex or 1
		entry.SmoothedVolume = 0
		entry.LastStreamUpdate = RealTime()
		channel:SetVolume(0)
		channel:EnableLooping(true)
		channel:SetPlaybackRate(Math.Clamp((entry.TargetPitch or pitch) / 100, 0.5, 1.5))
		channel:Play()
		entry.Playing = true
		entry.Volume = 0
	end)
end

local function setLoop(entry, entity, volume, pitch)
	if not entry.Path then
		stopLoop(entry)
		return
	end

	volume = Math.Clamp(volume, 0, 1)
	pitch = Math.Clamp(pitch or entry.Pitch, 50, 150)
	local stream = isStreamPath(entry.Path)

	if stream then
		if volume <= 0.001 then
			if not entry.Playing and not entry.Loading and not IsValid(entry.Channel) then
				entry.TargetVolume = 0
				entry.SmoothedVolume = 0
				return
			end

			if (entry.SilentAt or 0) == 0 then
				entry.SilentAt = RealTime()
			end

			setStreamLoop(entry, 0, pitch)

			if entry.Playing and RealTime() - entry.SilentAt > 2 and (entry.SmoothedVolume or 0) <= 0.002 then
				stopLoop(entry)
			end

			return
		end

		entry.SilentAt = 0
		setStreamLoop(entry, volume, pitch)
		return
	end

	if volume <= 0.001 then
		if entry.Loading then
			stopLoop(entry)
			return
		end

		if entry.Playing and (entry.SilentAt or 0) == 0 then
			entry.SilentAt = RealTime()

			if IsValid(entry.Channel) then
				entry.Channel:SetVolume(0)
			elseif entry.Patch then
				entry.Patch:ChangeVolume(0, 0.6)
			end
		elseif entry.Playing and RealTime() - entry.SilentAt > 2 then
			stopLoop(entry)
		end

		return
	end

	entry.SilentAt = 0

	if entry.Patch and entry.Playing and isfunction(entry.Patch.IsPlaying) and not entry.Patch:IsPlaying() then
		entry.Patch:Stop()
		entry.Playing = false
	end

	if not entry.Patch then
		entry.Patch = CreateSound(entity, entry.Path)

		if entry.Patch and isfunction(entry.Patch.SetSoundLevel) then
			entry.Patch:SetSoundLevel(0)
		end
	end

	if not entry.Patch then
		return
	end

	if not entry.Playing then
		entry.Patch:PlayEx(0, pitch)
		entry.Playing = true
	end

	entry.Patch:ChangeVolume(volume, 0.45)
	entry.Patch:ChangePitch(pitch, 0.65)
	entry.Volume = volume
end

local function stopAllLoops()
	for _, entry in pairs(State.Loops) do
		stopLoop(entry)
	end
end

local function stopThunderEntry(entry)
	entry.Cancelled = true
	entry.LoadSerial = (entry.LoadSerial or 0) + 1
	entry.Loading = false

	if IsValid(entry.Channel) then
		entry.Channel:Stop()
	end

	if entry.Patch then
		entry.Patch:Stop()
	end

	if entry.OwnsAnchor and IsValid(entry.Anchor) then
		entry.Anchor:Remove()
	end

	entry.Channel = nil
	entry.Patch = nil
	entry.Anchor = nil
end

local function stopAllThunder()
	for index = 1, #State.ActiveThunder do
		stopThunderEntry(State.ActiveThunder[index])
	end

	State.ActiveThunder = {}
	State.Thunder = {}
end

local function updateActiveThunder(now)
	for index = #State.ActiveThunder, 1, -1 do
		local entry = State.ActiveThunder[index]
		local stopped = false

		if not entry.Loading and now > (entry.StartedAt or now) + 0.25 then
			if entry.Patch and isfunction(entry.Patch.IsPlaying) then
				stopped = not entry.Patch:IsPlaying()
			elseif IsValid(entry.Channel) and isfunction(entry.Channel.GetState) then
				stopped = entry.Channel:GetState() == (rawget(_G, "GMOD_CHANNEL_STOPPED") or 0)
			else
				stopped = true
			end
		end

		if stopped or now >= entry.Expires then
			stopThunderEntry(entry)
			table.remove(State.ActiveThunder, index)
		end
	end
end

local function thunderKey(event)
	local seed = math.floor(math.abs(tonumber(event and event.Seed) or 1))
	local sequence = math.floor(math.abs(tonumber(event and event.Sequence) or 0))
	return (seed + sequence * 104729) % 2147483647
end

local function queueResolvedThunder(event)
	if not Environment.IsClientActive() or Environment.IsNuclearAtmosphereActive() or not audioConVar:GetBool() or #thunderSounds == 0 or not event or not isvector(event.Position) then
		return
	end

	local player = LocalPlayer()
	local listener = IsValid(player) and player:EyePos() or vector_origin
	local position = isvector(event.ResolvedPosition) and event.ResolvedPosition or event.Position
	local distance = listener:Distance(position)
	local now = CurTime()
	local fireAt = tonumber(event.LocalFireAt)

	if not fireAt then
		fireAt = math.max(tonumber(event.FireAt) or now + Math.Clamp(tonumber(event.Delay) or 0, 0, 65.535), now)
	end
	local intensity = Math.Clamp(event.Intensity or 1, 0.1, 2)
	local sequence = math.floor(tonumber(event.Sequence) or 0)
	local seed = math.floor(tonumber(event.Seed) or 1)
	local playAt = fireAt + distance / speedOfSound
	State.Thunder[#State.Thunder + 1] = {
		Position = Vector(position.x, position.y, position.z),
		Intensity = intensity,
		Seed = seed,
		Sequence = sequence,
		PlayAt = playAt
	}

	if intensity >= 1.15 and thunderKey(event) % 4 < 2 then
		State.Thunder[#State.Thunder + 1] = {
			Position = Vector(position.x, position.y, position.z),
			Intensity = intensity,
			Seed = seed,
			Sequence = sequence,
			Layer = "roll",
			PlayAt = playAt + 0.18 + thunderKey(event) % 13 / 100
		}
	end

	while #State.Thunder > 8 do
		table.remove(State.Thunder, 1)
	end
end

local function queueThunder(event)
	if not event or not isvector(event.Position) then
		return
	end

	timer.Simple(0, function()
		if rawget(_G, "MutinyEnvironmentAudioGeneration") ~= audioGeneration then
			return
		end

		queueResolvedThunder(event)
	end)
end

local function createThunderAnchor(position)
	local player = LocalPlayer()

	if not IsValid(player) then
		return nil, false
	end

	local anchor
	local ownsAnchor = false

	if util.IsValidModel(thunderAnchorModel) then
		anchor = ClientsideModel(thunderAnchorModel, RENDERGROUP_OTHER)

		if IsValid(anchor) then
			anchor:SetPos(position)
			anchor:SetNoDraw(true)
			anchor:DrawShadow(false)
			ownsAnchor = true
		end
	end

	if not IsValid(anchor) then
		anchor = player
	end

	return anchor, ownsAnchor
end

local function thunderDuration(soundPath, pitch, channel)
	local duration = thunderDurations[soundPath] or 0

	if duration <= 0 and IsValid(channel) and isfunction(channel.GetLength) then
		duration = tonumber(channel:GetLength()) or 0
	end

	if duration <= 0 and isfunction(SoundDuration) then
		duration = tonumber(SoundDuration(soundPath)) or 0
	end

	return Math.Clamp(duration > 0 and duration * 100 / pitch + 0.75 or 22.5, 2, 26)
end

local function playThunderPatch(entry, soundPath, pitch, volume)
	if entry.Cancelled or not verifiedSound(soundPath) then
		return false
	end

	local anchor, ownsAnchor = createThunderAnchor(entry.Position)

	if not IsValid(anchor) then
		return false
	end

	local patch = CreateSound(anchor, soundPath)

	if not patch then
		if ownsAnchor and IsValid(anchor) then
			anchor:Remove()
		end

		return false
	end

	if isfunction(patch.SetSoundLevel) then
		patch:SetSoundLevel(122)
	end

	patch:PlayEx(volume, pitch)
	local now = CurTime()
	entry.Loading = false
	entry.Patch = patch
	entry.Anchor = anchor
	entry.OwnsAnchor = ownsAnchor
	entry.StartedAt = now
	entry.Expires = now + thunderDuration(soundPath, pitch)
	return true
end

local function playThunderStream(entry, soundPath, pitch, volume)
	if not sound or not isfunction(sound.PlayFile) then
		return false
	end

	entry.Loading = true
	entry.LoadSerial = (entry.LoadSerial or 0) + 1
	local serial = entry.LoadSerial
	local ok = pcall(sound.PlayFile, "sound/" .. soundPath, "3d mono noplay noblock", function(channel)
		if rawget(_G, "MutinyEnvironmentAudioGeneration") ~= audioGeneration or entry.Cancelled or entry.LoadSerial ~= serial then
			if IsValid(channel) then
				channel:Stop()
			end

			return
		end

		entry.Loading = false

		if not IsValid(channel) then
			if not playThunderPatch(entry, entry.FallbackPath, pitch, volume) then
				entry.Expires = CurTime()
			end

			return
		end

		entry.Channel = channel
		channel:SetPos(entry.Position)
		channel:Set3DFadeDistance(768, 50000)
		channel:SetPlaybackRate(Math.Clamp(pitch / 100, 0.5, 1.5))
		channel:SetVolume(Math.Clamp(volume, 0, 1))
		channel:Play()
		local now = CurTime()
		entry.StartedAt = now
		entry.Expires = now + thunderDuration(soundPath, pitch, channel)
	end)

	if not ok then
		entry.Loading = false
		return false
	end

	return true
end

local function playThunder(event, soundPath, pitch, volume)
	local now = CurTime()

	while #State.ActiveThunder >= 6 do
		stopThunderEntry(State.ActiveThunder[1])
		table.remove(State.ActiveThunder, 1)
	end

	local key = thunderKey(event)
	local entry = {
		Position = Vector(event.Position.x, event.Position.y, event.Position.z),
		StartedAt = now,
		Expires = now + 6,
		FallbackPath = #thunderFallbackSounds > 0 and thunderFallbackSounds[key % #thunderFallbackSounds + 1] or nil
	}
	State.ActiveThunder[#State.ActiveThunder + 1] = entry
	local playing

	if isStreamPath(soundPath) then
		playing = playThunderStream(entry, soundPath, pitch, volume)

		if not playing then
			playing = playThunderPatch(entry, entry.FallbackPath, pitch, volume)
		end
	else
		playing = playThunderPatch(entry, soundPath, pitch, volume)
	end

	if not playing then
		stopThunderEntry(entry)
		table.remove(State.ActiveThunder, #State.ActiveThunder)
	end

	return playing
end

local function selectThunderSound(event, distance)
	if event.Layer == "roll" and farThunderSound then
		return farThunderSound
	end

	local key = thunderKey(event)

	if closeThunderSound and farThunderSound then
		if distance <= 2000 then
			return closeThunderSound
		end

		if distance <= 15000 then
			return key % 2 == 0 and closeThunderSound or farThunderSound
		end

		return farThunderSound
	end

	if #thunderSounds > 0 then
		return thunderSounds[key % #thunderSounds + 1]
	end
end

local function playDueThunder(now)
	for index = #State.Thunder, 1, -1 do
		local event = State.Thunder[index]

		if now >= event.PlayAt then
			if Environment.IsClientActive() and not Environment.IsNuclearAtmosphereActive() and audioConVar:GetBool() and #thunderSounds > 0 then
				local player = LocalPlayer()
				local listener = IsValid(player) and player:EyePos() or vector_origin
				local distance = listener:Distance(event.Position)
				local exposure = Math.Clamp(State.DirectExposure or 0, 0, 1)
				local nearOutside = 1 - Math.SmoothRange(State.NearestOutsideDistance or 4096, 120, 520)
				local acousticOpenness = math.max(exposure, nearOutside * 0.48)
				local soundPath = selectThunderSound(event, distance)
				local key = thunderKey(event)
				local pitch = event.Layer == "roll" and 88 + key % 9 or distance <= 2000 and 98 + key % 9 or 92 + key % 10
				local volume

				if event.Layer == "roll" then
					volume = Math.Clamp(event.Intensity * (0.12 + acousticOpenness * 0.1), 0.1, 0.28)
				else
					volume = Math.Clamp((0.3 + event.Intensity * 0.43) * (0.58 + acousticOpenness * 0.42), 0.18, 0.88)
				end

				volume = volume * Environment.GetClientControlWeight()

				if soundPath then
					playThunder(event, soundPath, pitch, volume)
				end
			end

			table.remove(State.Thunder, index)
		end
	end
end

local function traceSurfaceText(result)
	local output = string.lower(isstring(result and result.HitTexture) and result.HitTexture or "")
	local entity = result and result.Entity

	if result and isnumber(result.SurfaceProps) and util and isfunction(util.GetSurfacePropName) then
		local surfaceName = util.GetSurfacePropName(result.SurfaceProps)

		if isstring(surfaceName) then
			output = output .. " " .. string.lower(surfaceName)
		end
	end

	if IsValid(entity) then
		local material = entity:GetMaterial()
		local model = entity:GetModel()

		if isstring(material) then
			output = output .. " " .. string.lower(material)
		end

		if isstring(model) then
			output = output .. " " .. string.lower(model)
		end
	end

	return output
end

local function classifyTraceMaterial(result)
	if not result then
		return
	end

	if result.MatType == MAT_GLASS then
		return MAT_GLASS
	end

	if result.MatType == MAT_METAL or MAT_GRATE and result.MatType == MAT_GRATE then
		return MAT_METAL
	end

	if result.MatType == MAT_WOOD then
		return MAT_WOOD
	end

	local text = traceSurfaceText(result)

	if string.find(text, "glass", 1, true) or string.find(text, "window", 1, true) then
		return MAT_GLASS
	end

	if string.find(text, "metal", 1, true) or string.find(text, "steel", 1, true) then
		return MAT_METAL
	end

	if string.find(text, "wood", 1, true) or string.find(text, "timber", 1, true) then
		return MAT_WOOD
	end
end

local function sampleAcousticDirection(position, yaw, sampleIndex, player, skyHeight, now)
	local radians = math.rad(yaw)
	acousticDirection.x = math.cos(radians)
	acousticDirection.y = math.sin(radians)
	acousticDirection.z = 0
	acousticProbeStart.x = position.x
	acousticProbeStart.y = position.y
	acousticProbeStart.z = position.z
	acousticProbeEnd.x = position.x + acousticDirection.x * acousticProbeRange
	acousticProbeEnd.y = position.y + acousticDirection.y * acousticProbeRange
	acousticProbeEnd.z = position.z
	acousticProbeTrace.filter = player
	local horizontal = util.TraceLine(acousticProbeTrace)
	local visibleDistance = acousticProbeRange
	local outsideDistance = 4096
	local windowDistance = 4096

	if horizontal and horizontal.Hit then
		local hitDistance = position:Distance(horizontal.HitPos)

		if classifyTraceMaterial(horizontal) == MAT_GLASS then
			windowDistance = hitDistance
		end

		if horizontal.HitSky and not horizontal.StartSolid then
			outsideDistance = hitDistance
		else
			visibleDistance = math.max(hitDistance - 2, 0)
		end
	end

	if outsideDistance > acousticProbeRange then
		for index = 1, #acousticProbeDistances do
			local distance = acousticProbeDistances[index]

			if distance > visibleDistance then
				break
			end

			acousticSkyStart.x = position.x + acousticDirection.x * distance
			acousticSkyStart.y = position.y + acousticDirection.y * distance
			acousticSkyStart.z = position.z + 4
			acousticSkyEnd.x = acousticSkyStart.x
			acousticSkyEnd.y = acousticSkyStart.y
			acousticSkyEnd.z = skyHeight
			acousticSkyTrace.filter = player
			local skyResult = Math.TraceSkyLine(acousticSkyTrace, 5)

			if skyResult and skyResult.HitSky and not skyResult.StartSolid then
				outsideDistance = distance
				break
			end
		end
	end

	State.AcousticSamples[sampleIndex] = {
		OutsideDistance = outsideDistance,
		WindowDistance = windowDistance,
		Expires = now + 3.2
	}
end

local function resolveAcousticDistances(now)
	local outsideDistance = 4096
	local windowDistance = 4096

	for index = 1, acousticDirectionCount + 1 do
		local sample = State.AcousticSamples[index]

		if sample and sample.Expires <= now then
			State.AcousticSamples[index] = nil
		elseif sample then
			outsideDistance = math.min(outsideDistance, sample.OutsideDistance or 4096)
			windowDistance = math.min(windowDistance, sample.WindowDistance or 4096)
		end
	end

	State.NearestOutsideDistance = outsideDistance
	State.NearestWindowDistance = windowDistance
end

local function updateAcousticSample(player)
	local now = RealTime()

	if now < State.NextAcousticTrace then
		return
	end

	State.NextAcousticTrace = now + 0.18
	local position = player:EyePos()
	local origin = State.AcousticOrigin
	local dx = position.x - origin.x
	local dy = position.y - origin.y
	local dz = position.z - origin.z

	if not State.HasAcousticOrigin or dx * dx + dy * dy + dz * dz > 16384 then
		table.Empty(State.AcousticSamples)
		State.AcousticIndex = 1
		State.HasAcousticOrigin = true
		origin.x = position.x
		origin.y = position.y
		origin.z = position.z
	end

	acousticStart.x = position.x
	acousticStart.y = position.y
	acousticStart.z = position.z + 4
	acousticEnd.x = position.x
	acousticEnd.y = position.y
	local profile = Environment.GetProfile()
	local skyHeight = profile and profile.Bounds and profile.Bounds.Max.z + 2048 or position.z + 32768
	acousticEnd.z = skyHeight
	acousticTrace.filter = player
	local result = Math.TraceSkyLine(acousticTrace, 5)
	local directTarget = result and result.Hit and result.HitSky and not result.StartSolid and 1 or 0
	State.DirectExposure = Math.Lerp(0.62, State.DirectExposure or 0, directTarget)

	if result and result.Hit and not result.HitSky and not result.StartSolid then
		State.RoofMaterial = classifyTraceMaterial(result)
		State.RoofDistance = position:Distance(result.HitPos)
	else
		State.RoofMaterial = nil
		State.RoofDistance = 4096
	end

	local viewAngles = player:EyeAngles()
	sampleAcousticDirection(position, viewAngles.y, acousticDirectionCount + 1, player, skyHeight, now)
	local directionIndex = State.AcousticIndex
	sampleAcousticDirection(position, (directionIndex - 1) * acousticDirectionStep, directionIndex, player, skyHeight, now)
	State.AcousticIndex = directionIndex % acousticDirectionCount + 1
	resolveAcousticDistances(now)
end

local function distanceFade(distance, minimum, maximum)
	return Math.Clamp(1 - ((tonumber(distance) or maximum) - minimum) / (maximum - minimum), 0, 1)
end

local function updateLoops(player)
	local controlWeight = Environment.GetClientControlWeight()

	if not Environment.IsClientActive() or controlWeight <= 0 or not audioConVar:GetBool() then
		stopAllLoops()
		return
	end

	local visual = Environment.GetVisualState()

	if not visual then
		return
	end

	updateAcousticSample(player)
	local exposure = Math.Clamp(State.DirectExposure or 0, 0, 1)
	Environment.GetWeatherSample(State.WeatherSample)
	local windSpeed = math.max(State.WeatherSample.WindSpeed or 0, 0)
	local gust = Math.Clamp(State.WeatherSample.Gust or 0, 0, 1)
	local gustPulse = Math.Clamp(State.WeatherSample.GustPulse or 0, 0, 1)
	local waterScale = player:WaterLevel() >= 3 and 0 or 1
	local precipitation = Math.Clamp(visual.Precipitation or 0, 0, 1)
	local windControl = Math.Clamp(State.WeatherSample.WindControl or 0, 0, 1)
	local windStrength = Math.Clamp(windSpeed / 92, 0, 1) * windControl
	local rainPower = Math.Clamp(precipitation * (0.5 + Math.Clamp(windSpeed, 0, 45) / 30), 0, 1.35)
	local weather = Environment.State and Environment.State.Weather
	local rainTexture = 0.965 + math.sin(RealTime() * 0.71 + ((weather and weather.Seed) or 1) % 29) * 0.035
	local sheltered = Math.Clamp(1 - exposure, 0, 1)
	local nearOutside = distanceFade(State.NearestOutsideDistance, 100, 200) * sheltered
	local nearWindow = distanceFade(State.NearestWindowDistance, 100, 200) * sheltered
	local roofProximity = State.RoofMaterial and distanceFade(State.RoofDistance, 10, 400) * sheltered or 0
	local rainScale = waterScale * controlWeight * rainTexture
	local rainVolume = rainPower * exposure * rainScale
	local outsideRainVolume = rainPower * nearOutside * rainScale
	local woodVolume = State.RoofMaterial == MAT_WOOD and rainPower * roofProximity * 0.3 * rainScale or 0
	local metalVolume = State.RoofMaterial == MAT_METAL and rainPower * roofProximity * rainScale or 0
	local roofGlassVolume = State.RoofMaterial == MAT_GLASS and rainPower * roofProximity * 0.5 * rainScale or 0
	local windowVolume = rainPower * nearWindow * 0.3 * rainScale
	local glassVolume = math.max(roofGlassVolume, windowVolume)
	local ambientExposure = math.max(exposure, nearOutside * 0.68, nearWindow * 0.2)
	local windVolume = windStrength * (0.03 + ambientExposure * 0.2) * waterScale * controlWeight * (0.88 + gustPulse * 0.12)
	local gustVolume = windStrength * gust * (0.025 + ambientExposure * 0.2) * waterScale * controlWeight
	setLoop(State.Loops.Rain, player, rainVolume, 97 + precipitation * 4)
	setLoop(State.Loops.RainOutside, player, outsideRainVolume, 98 + precipitation * 3)
	setLoop(State.Loops.RainRoof, player, woodVolume, 98 + precipitation * 3)
	setLoop(State.Loops.RainMetal, player, metalVolume, 98 + precipitation * 4)
	setLoop(State.Loops.RainGlass, player, glassVolume, 99 + precipitation * 2)
	setLoop(State.Loops.Wind, player, windVolume, 90 + windStrength * 11 + gustPulse * 2)
	setLoop(State.Loops.Gust, player, gustVolume, 88 + windStrength * 9 + gustPulse * 5)
end

hook.Add("MutinyEnvironment.Lightning", lightningHook, queueThunder)

local function deactivateAudio()
	stopAllLoops()
	stopAllThunder()
	State.NextUpdate = 0
	State.NextAcousticTrace = 0
	State.DirectExposure = 0
	State.RoofMaterial = nil
	State.RoofDistance = 4096
	State.NearestOutsideDistance = 4096
	State.NearestWindowDistance = 4096
	table.Empty(State.AcousticSamples)
	State.AcousticIndex = 1
	State.HasAcousticOrigin = false
	State.Dormant = true
end

hook.Add("Think", thinkHook, function()
	local player = LocalPlayer()
	local active = IsValid(player) and Environment.IsClientActive() and not Environment.IsNuclearAtmosphereActive() and audioConVar:GetBool() and Environment.GetClientControlWeight() > 0

	if not active then
		if not State.Dormant or #State.Thunder > 0 or #State.ActiveThunder > 0 then
			deactivateAudio()
		end

		return
	end

	State.Dormant = false
	local now = CurTime()
	updateActiveThunder(now)
	playDueThunder(now)

	if RealTime() < State.NextUpdate then
		return
	end

	State.NextUpdate = RealTime() + 0.2
	updateLoops(player)
end)

hook.Add("PostCleanupMap", cleanupHook, function()
	deactivateAudio()
end)

function Client.AudioCleanup()
	deactivateAudio()

	if rawget(_G, "MutinyEnvironmentAudioGeneration") == audioGeneration then
		rawset(_G, "MutinyEnvironmentAudioGeneration", audioGeneration + 1)
	end

	hook.Remove("MutinyEnvironment.Lightning", lightningHook)
	hook.Remove("MutinyEnvironment.WeatherAssetsReady", assetHook)
	hook.Remove("Think", thinkHook)
	hook.Remove("PostCleanupMap", cleanupHook)
end

Environment.RegisterClientCleanup("audio", Client.AudioCleanup)
end
Environment.MarkClientReady(2)

