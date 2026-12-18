-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/cl_environment.lua
do
local Environment = MutinyEnvironment

Environment.Client = Environment.Client or {}

local Client = Environment.Client
local Math = Environment.Math
local Protocol = Environment.Protocol
local requestTimer = "MutinyEnvironment.Client.Request"
local thinkHook = "MutinyEnvironment.Client.State"
local cleanupHook = "MutinyEnvironment.Client.Cleanup"
local postCleanupHook = "MutinyEnvironment.Client.PostCleanup"
local resumeDuration = math.max(tonumber(Environment.Config and Environment.Config.ClientTakeoverDuration) or 5, 0.1)

local previousStateCleanup = Client.StateCleanup

if isfunction(previousStateCleanup) then
	if Client.Cleanups and Client.Cleanups.state == previousStateCleanup then
		Client.Cleanups.state = nil
	end

	previousStateCleanup("reload")
end

Client.Cleanups = Client.Cleanups or {}
Client.State = Environment.State or Client.State
Client.NextRequest = 0
Client.LastLightningSequence = Client.LastLightningSequence
Client.Yielding = Client.Yielding == true
Client.ResumeAt = RealTime()
Client.ControlActive = false
Client.ReadyMask = 0
Client.ReadyDirty = false
Client.LastReadyMask = nil

function Environment.RegisterClientCleanup(identifier, callback)
	local previous = Client.Cleanups[identifier]

	if isfunction(previous) and previous ~= callback then
		pcall(previous, "replace")
	end

	Client.Cleanups[identifier] = callback
end

function Environment.CleanupClient(reason)
	local callbacks = {}

	for identifier, callback in pairs(Client.Cleanups) do
		callbacks[#callbacks + 1] = { identifier, callback }
	end

	for index = 1, #callbacks do
		local entry = callbacks[index]

		if isfunction(entry[2]) then
			pcall(entry[2], reason or "cleanup")
		end
	end
end

local controlledHooks = {
	{ "Think", "NUKEDEFUSAL.NuclearLighting" }
}

function Environment.IsNuclearAtmosphereActive()
	local hooks = hook.GetTable()

	for index = 1, #controlledHooks do
		local entry = controlledHooks[index]
		local group = hooks[entry[1]]

		if group and isfunction(group[entry[2]]) then
			return true
		end
	end

	return false
end

function Environment.IsClientActive()
	local state = Environment.State

	return Environment.IsSupportedMap() and state ~= nil and state.Active ~= false and state.Clock ~= nil and state.Clock.Enabled ~= false
end

function Environment.GetClientControlWeight()
	if Client.Yielding or not Environment.IsClientActive() then
		Client.ControlActive = false
		return 0
	end

	if not Client.ControlActive then
		Client.ControlActive = true
		Client.ResumeAt = RealTime()
	end

	return Math.SmoothStep((RealTime() - Client.ResumeAt) / resumeDuration)
end

local function sendReadiness(force)
	local netName = Environment.Net and Environment.Net.Ack

	if not isstring(netName) or netName == "" or util.NetworkStringToID(netName) == 0 or not IsValid(LocalPlayer()) then
		return false
	end

	local mask = bit.band(math.floor(tonumber(Client.ReadyMask) or 0), 7)

	if not force and not Client.ReadyDirty and Client.LastReadyMask == mask then
		return true
	end

	net.Start(netName)
	net.WriteString(tostring(Environment.Version or ""))
	net.WriteUInt(mask, 3)
	net.SendToServer()
	Client.LastReadyMask = mask
	Client.ReadyDirty = false
	return true
end

function Environment.MarkClientReady(mask)
	mask = bit.band(math.floor(tonumber(mask) or 0), 7)
	Client.ReadyMask = bit.bor(bit.band(math.floor(tonumber(Client.ReadyMask) or 0), 7), mask)
	Client.ReadyDirty = true
	sendReadiness(true)
	return Client.ReadyMask
end

function Environment.SendClientReadiness(force)
	return sendReadiness(force == true)
end

local function updateYieldState()
	local yielding = Environment.IsNuclearAtmosphereActive()

	if yielding then
		Client.Yielding = true
		return
	end

	if Client.Yielding then
		Client.Yielding = false
		Client.ResumeAt = RealTime()
	end
end

local function revisionIsCurrent(revision)
	local state = Environment.State

	if not state or state.Revision == nil then
		return true
	end

	local difference = (revision - state.Revision) % 4294967296
	return difference == 0 or difference < 2147483648
end

local function acceptSnapshot(snapshot)
	if not snapshot or not snapshot.Clock or not snapshot.Weather then
		return false
	end

	if not revisionIsCurrent(snapshot.Revision or 0) then
		return false
	end

	local previous = Environment.State
	Environment.State = snapshot
	Client.State = snapshot
	Client.NextRequest = RealTime() + 15
	hook.Run("MutinyEnvironment.Snapshot", snapshot, previous)
	sendReadiness(true)
	return true
end

function Environment.RequestSnapshot(force)
	if not Environment.IsSupportedMap() then
		return false
	end

	local now = RealTime()

	if not force and now < Client.NextRequest then
		return false
	end

	if not IsValid(LocalPlayer()) then
		Client.NextRequest = now + 1
		return false
	end

	Client.NextRequest = now + 5
	net.Start(Environment.Net.Request)
	Protocol.WriteRequest()
	net.SendToServer()
	return true
end

net.Receive(Environment.Net.Snapshot, function()
	local snapshot = Protocol.ReadSnapshot()
	acceptSnapshot(snapshot)
end)

net.Receive(Environment.Net.Lightning, function()
	local event = Protocol.ReadLightning()

	if not event then
		return
	end

	if Client.LastLightningSequence == event.Sequence then
		return
	end

	Client.LastLightningSequence = event.Sequence
	local receivedAt = CurTime()
	local fireAt = tonumber(event.FireAt)
	event.AuthoritativeFireAt = fireAt

	if not fireAt or fireAt ~= fireAt or fireAt == math.huge or fireAt == -math.huge then
		fireAt = receivedAt + Math.Clamp(tonumber(event.Delay) or 0, 0, 65.535)
	end

	event.LocalFireAt = math.max(fireAt, receivedAt)
	event.ReceivedAt = receivedAt
	Client.LastLightning = event
	hook.Run("MutinyEnvironment.Lightning", event)
end)

local function scheduleRequest(delay)
	if not Environment.IsSupportedMap() then
		return
	end

	timer.Create(requestTimer, delay or 1, 1, function()
		Environment.RequestSnapshot(true)
	end)
end

hook.Add("InitPostEntity", thinkHook, function()
	scheduleRequest(0.75)
end)

hook.Add("Think", thinkHook, function()
	if not Environment.IsSupportedMap() then
		return
	end

	updateYieldState()

	if Client.ReadyDirty then
		sendReadiness(false)
	end

	if not Environment.State and RealTime() >= Client.NextRequest then
		Environment.RequestSnapshot(false)
	end
end)

hook.Add("PostCleanupMap", postCleanupHook, function()
	scheduleRequest(1)
end)

concommand.Add("mutiny_environment_resync", function()
	Environment.RequestSnapshot(true)
end)

function Client.StateCleanup()
	timer.Remove(requestTimer)
	hook.Remove("InitPostEntity", thinkHook)
	hook.Remove("Think", thinkHook)
	hook.Remove("PostCleanupMap", postCleanupHook)
	hook.Remove("ShutDown", cleanupHook)
	concommand.Remove("mutiny_environment_resync")
end

Environment.RegisterClientCleanup("state", Client.StateCleanup)

hook.Add("ShutDown", cleanupHook, function()
	Environment.CleanupClient("shutdown")
end)

if IsValid(LocalPlayer()) then
	scheduleRequest(0.25)
end
end
do
local Environment = MutinyEnvironment

local Client = Environment.Client
local Math = Environment.Math
local thinkHook = "MutinyEnvironment.Client.Precipitation"
local renderHook = "MutinyEnvironment.Client.PrecipitationRender"
local cleanupHook = "MutinyEnvironment.Client.PrecipitationCleanup"
local qualityConVar = CreateClientConVar("mutiny_environment_quality", "3", true, false, "", 0, 3)
local precipitationConVar = CreateClientConVar("mutiny_environment_precipitation", "1", true, false, "", 0, 1)
local workshopID = "3781390905"
local assetRetryTimer = "MutinyEnvironment.Client.WeatherAssetsRetry"
local assetTimeoutTimer = "MutinyEnvironment.Client.WeatherAssetsTimeout"
local requiredAssets = {
	"materials/stormfox2/effects/raindrop.png",
	"materials/stormfox2/effects/raindrop2.png",
	"materials/stormfox2/effects/raindrop-multi2.png",
	"materials/stormfox2/effects/raindrop-multi3.png",
	"materials/stormfox2/effects/rain_splash.vmt",
	"materials/stormfox2/effects/rain_splash.vtf",
	"materials/stormfox2/effects/rain_puddle.vmt",
	"materials/stormfox2/effects/rain_puddle.vtf",
	"materials/stormfox2/effects/rain_puddle_normal.vtf",
	"materials/stormfox2/effects/clouds/clouds_big.png",
	"materials/stormfox2/effects/clouds/side_cloud1.png",
	"materials/stormfox2/effects/clouds/side_cloud2.png",
	"materials/stormfox2/effects/clouds/side_cloud3.png",
	"materials/stormfox2/effects/clouds/side_cloud4.png",
	"materials/stormfox2/effects/lightning.vmt",
	"materials/stormfox2/effects/lightning.vtf",
	"materials/stormfox2/effects/lightning_end.vmt",
	"materials/stormfox2/effects/lightning_end.vtf",
	"materials/stormfox2/effects/lightning_end2.vmt",
	"materials/stormfox2/effects/lightning_end2.vtf",
	"materials/stormfox2/effects/lightning_light.vmt",
	"sound/stormfox2/amb/rain_light.ogg",
	"sound/stormfox2/amb/rain_outside.ogg",
	"sound/stormfox2/amb/rain_roof.ogg",
	"sound/stormfox2/amb/rain_roof_metal.ogg",
	"sound/stormfox2/amb/rain_glass.ogg",
	"sound/stormfox2/amb/thunder_strike.ogg",
	"sound/stormfox2/amb/thunder_strike2.ogg"
}
local splashMaterial = "stormfox2/effects/rain_splash"
local wakeMaterial = "effects/splashwake1"
local mistMaterial = "particle/particle_smokegrenade"
local rainRenderColor = Color(205, 218, 232, 0)
local distantRenderColor = Color(188, 203, 220, 0)
local fogRenderColor = Color(154, 174, 194, 0)
local puddleRenderColor = Color(176, 194, 211, 0)
local wakeRenderColor = Color(176, 197, 216, 0)
local traceStart = Vector()
local traceEnd = Vector()
local particlePosition = Vector()
local particleVelocity = Vector()
local splashGravity = Vector(0, 0, -80)
local traceFilter = {}
local downfallMask = bit.bor(MASK_SOLID, CONTENTS_WATER, CONTENTS_SLIME)
local traceData = {
	start = traceStart,
	endpos = traceEnd,
	mask = MASK_SOLID,
	filter = traceFilter
}
local corridorMins = Vector(-44, -44, -2)
local corridorMaxs = Vector(44, 44, 2)
local corridorTraceData = {
	start = traceStart,
	endpos = traceEnd,
	mins = corridorMins,
	maxs = corridorMaxs,
	mask = downfallMask,
	filter = traceFilter
}
local renderBucketCount = 12
local maximumTraceDistance = 262144
local corridorRadii = { 44, 26, 10 }
local nearCaps = { 0, 90, 250, 420 }
local distantCaps = { 0, 36, 100, 180 }
local fogCaps = { 0, 6, 14, 24 }
local puddleCaps = { 0, 24, 40, 64 }
local spawnCaps = { 0, 6, 10, 14 }
local renderBuckets = {}

for index = 1, renderBucketCount do
	renderBuckets[index] = {}
end
local exposureOffsets = {
	{ Vector(0, 0, 0), 0.36 },
	{ Vector(280, 0, 0), 0.1 },
	{ Vector(-280, 0, 0), 0.1 },
	{ Vector(0, 280, 0), 0.1 },
	{ Vector(0, -280, 0), 0.1 },
	{ Vector(230, 230, 0), 0.06 },
	{ Vector(-230, 230, 0), 0.06 },
	{ Vector(230, -230, 0), 0.06 },
	{ Vector(-230, -230, 0), 0.06 }
}

local previousPrecipitationCleanup = Client.PrecipitationCleanup

if isfunction(previousPrecipitationCleanup) then
	if Client.Cleanups and Client.Cleanups.precipitation == previousPrecipitationCleanup then
		Client.Cleanups.precipitation = nil
	end

	previousPrecipitationCleanup("reload")
end

local assetGeneration = (tonumber(rawget(_G, "MutinyEnvironmentWeatherAssetGeneration")) or 0) + 1
rawset(_G, "MutinyEnvironmentWeatherAssetGeneration", assetGeneration)
Client.Precipitation = Client.Precipitation or {}

local State = Client.Precipitation
State.Emitter = State.Emitter
State.SkyCache = State.SkyCache or {}
State.GroundCache = State.GroundCache or {}
State.ExposedKeys = {}
State.ExposedKnown = {}
State.ExposureSamples = State.ExposureSamples or {}
State.Exposure = State.Exposure or 0
State.ExposureIndex = State.ExposureIndex or 1
State.TraceTokens = 0
State.SpawnTokens = 0
State.SplashTokens = 0
State.MistTokens = 0
State.FrameAverage = State.FrameAverage or 1 / 60
State.RandomSeed = State.RandomSeed or 1
State.DropSerial = State.DropSerial or 0
State.SourceSeed = State.SourceSeed
State.Native = false
State.NativeEntities = State.NativeEntities or {}
State.NextNativeSearch = 0
State.NextCacheCleanup = 0
State.NextFilterRefresh = 0
State.NextExposureTrace = 0
State.Particles = {}
State.NearDrops = {}
State.FarDrops = {}
State.SheetsA = {}
State.SheetsB = {}
State.FogDrops = {}
State.Wakes = {}
State.Puddles = {}
State.PuddleKeys = {}
State.AssetsReady = false
State.AssetFailed = false
State.AssetPending = false
State.AssetAttempt = 0
State.AssetRequestSerial = 0
State.Materials = nil
State.Dormant = false

local function assetFilesPresent()
	for index = 1, #requiredAssets do
		if not file.Exists(requiredAssets[index], "GAME") then
			return false
		end
	end

	return true
end

local function resolveAssetMaterials()
	if not assetFilesPresent() then
		return false
	end

	local materials = {
		Near = Material("stormfox2/effects/raindrop.png", "smooth noclamp"),
		Far = Material("stormfox2/effects/raindrop2.png", "smooth noclamp"),
		SheetA = Material("stormfox2/effects/raindrop-multi2.png", "smooth noclamp"),
		SheetB = Material("stormfox2/effects/raindrop-multi3.png", "smooth noclamp"),
		Fog = Material("particle/particle_smokegrenade1", "smooth noclamp"),
		Puddle = Material("stormfox2/effects/rain_puddle", "smooth noclamp"),
		Splash = Material(splashMaterial, "smooth noclamp"),
		Wake = Material(wakeMaterial, "smooth noclamp"),
		Mist = Material(mistMaterial, "smooth noclamp")
	}

	if materials.Near:IsError() or materials.Far:IsError() or materials.SheetA:IsError() or materials.SheetB:IsError() or materials.Puddle:IsError() or materials.Splash:IsError() then
		return false
	end

	State.Materials = materials
	State.AssetsReady = true
	State.AssetFailed = false
	State.AssetPending = false
	timer.Remove(assetRetryTimer)
	timer.Remove(assetTimeoutTimer)

	if isfunction(Environment.MarkClientReady) then
		Environment.MarkClientReady(1)
	end

	hook.Run("MutinyEnvironment.WeatherAssetsReady", workshopID)
	return true
end

local requestWeatherAssets

local function scheduleAssetRetry(attempt, delay)
	if rawget(_G, "MutinyEnvironmentWeatherAssetGeneration") ~= assetGeneration or State.AssetsReady then
		return
	end

	timer.Create(assetRetryTimer, delay, 1, function()
		if rawget(_G, "MutinyEnvironmentWeatherAssetGeneration") == assetGeneration then
			requestWeatherAssets(attempt)
		end
	end)
end

requestWeatherAssets = function(attempt)
	if rawget(_G, "MutinyEnvironmentWeatherAssetGeneration") ~= assetGeneration or State.AssetsReady or State.AssetPending then
		return
	end

	if resolveAssetMaterials() then
		return
	end

	attempt = math.max(math.floor(tonumber(attempt) or 1), 1)
	State.AssetAttempt = attempt
	State.AssetPending = true
	State.AssetFailed = false
	State.AssetRequestSerial = State.AssetRequestSerial + 1
	local serial = State.AssetRequestSerial

	if not steamworks or not isfunction(steamworks.DownloadUGC) then
		State.AssetPending = false
		State.AssetFailed = true
		if attempt < 6 then
			scheduleAssetRetry(attempt + 1, math.min(10 * attempt, 45))
		end
		return
	end

	timer.Create(assetTimeoutTimer, 75, 1, function()
		if rawget(_G, "MutinyEnvironmentWeatherAssetGeneration") ~= assetGeneration or State.AssetsReady or State.AssetRequestSerial ~= serial then
			return
		end

		State.AssetPending = false
		if attempt < 6 then
			scheduleAssetRetry(attempt + 1, math.min(10 * attempt, 45))
		else
			State.AssetFailed = true
		end
	end)

	steamworks.DownloadUGC(workshopID, function(path)
		if rawget(_G, "MutinyEnvironmentWeatherAssetGeneration") ~= assetGeneration then
			return
		end

		if path then
			pcall(game.MountGMA, path)
		end

		if resolveAssetMaterials() then
			return
		end

		if State.AssetRequestSerial ~= serial then
			return
		end

		timer.Remove(assetTimeoutTimer)
		State.AssetPending = false
		if attempt < 6 then
			scheduleAssetRetry(attempt + 1, math.min(10 * attempt, 45))
		else
			State.AssetFailed = true
		end
	end)
end

function Environment.IsWeatherAssetsReady()
	return State.AssetsReady == true and State.Materials ~= nil
end

if not resolveAssetMaterials() then
	scheduleAssetRetry(1, 0.1)
end

local function trackParticle(particle, lifetime)
	State.Particles[#State.Particles + 1] = {
		Particle = particle,
		Expires = RealTime() + lifetime + 0.1
	}
end

local function finishEmitter()
	for index = 1, #State.Particles do
		local particle = State.Particles[index].Particle

		if particle then
			pcall(particle.SetDieTime, particle, 0)
		end
	end

	State.Particles = {}
	State.NearDrops = {}
	State.FarDrops = {}
	State.SheetsA = {}
	State.SheetsB = {}
	State.FogDrops = {}
	State.Wakes = {}
	State.Puddles = {}
	State.PuddleKeys = {}

	if IsValid(State.Emitter) then
		State.Emitter:Finish()
	end

	State.Emitter = nil
end

local function randomFraction()
	State.RandomSeed, State.RandomValue = Math.NextSeed(State.RandomSeed)
	return State.RandomValue
end

local function refreshTraceFilter(localPlayer)
	table.Empty(traceFilter)
	local players = player.GetAll()

	for index = 1, #players do
		traceFilter[#traceFilter + 1] = players[index]
	end

	local npcs = ents.FindByClass("npc_*")

	for index = 1, #npcs do
		traceFilter[#traceFilter + 1] = npcs[index]
	end

	if IsValid(localPlayer) then
		for index = 0, 1 do
			local viewModel = localPlayer:GetViewModel(index)

			if IsValid(viewModel) then
				traceFilter[#traceFilter + 1] = viewModel
			end
		end
	end
end

local function cellKey(position)
	return math.floor(position.x / 72) .. ":" .. math.floor(position.y / 72) .. ":" .. math.floor(position.z / 256)
end

local function registerExposedColumn(key)
	if State.ExposedKnown[key] then
		return
	end

	State.ExposedKnown[key] = true
	State.ExposedKeys[#State.ExposedKeys + 1] = key
end

local function traceSky(position, allowTrace)
	local now = RealTime()
	local key = cellKey(position)
	local cached = State.SkyCache[key]

	if cached and cached.Expires > now then
		local samplePosition = cached.Position

		if samplePosition and math.abs(samplePosition.x - position.x) <= 72 and math.abs(samplePosition.y - position.y) <= 72 and math.abs(samplePosition.z - position.z) <= 320 then
			return cached.Sky, cached.SkyZ, cached
		end
	end

	if not allowTrace or State.TraceTokens < 1 then
		return nil
	end

	State.TraceTokens = State.TraceTokens - 1
	traceStart.x = position.x
	traceStart.y = position.y
	traceStart.z = position.z + 8
	traceEnd.x = position.x
	traceEnd.y = position.y
	traceEnd.z = position.z + maximumTraceDistance
	local result = Math.TraceSkyLine(traceData, 5)
	local exposed = result.HitSky == true and not result.StartSolid
	local skyZ = exposed and result.HitPos.z or nil
	local entry = {
		Sky = exposed,
		SkyZ = skyZ,
		Position = Vector(position.x, position.y, position.z),
		Expires = now + (exposed and 2.8 + randomFraction() * 2.2 or 0.85 + randomFraction() * 0.75)
	}
	State.SkyCache[key] = entry

	if exposed then
		registerExposedColumn(key)
	end

	return exposed, skyZ, entry
end

local function getQuality()
	local level = Math.Clamp(qualityConVar:GetInt(), 0, 3)
	return Environment.Config.Quality[level], level
end

local function updateFrameBudget(delta, quality, control)
	local frameTime = Math.Clamp(RealFrameTime(), 1 / 300, 0.1)
	State.FrameAverage = Math.Lerp(0.035, State.FrameAverage, frameTime)
	local performance = Math.Clamp((1 / 28 - State.FrameAverage) / (1 / 28 - 1 / 60), 0.3, 1)
	local traces = math.max(tonumber(quality.TracesPerSecond) or 0, 0) * math.max(performance, 0.55) * Math.Clamp(control or 0, 0, 1)

	if traces <= 0 then
		State.TraceTokens = 0
		return performance
	end

	State.TraceTokens = math.min(State.TraceTokens + delta * traces, 4)
	return performance
end

local function updateExposure(delta, eyePosition)
	local now = RealTime()

	if now >= State.NextExposureTrace and State.TraceTokens >= 1 then
		State.NextExposureTrace = now + 0.12
		local index = State.ExposureIndex
		local offset = exposureOffsets[index][1]
		particlePosition.x = eyePosition.x + offset.x
		particlePosition.y = eyePosition.y + offset.y
		particlePosition.z = eyePosition.z
		local exposed = traceSky(particlePosition, true)

		if exposed ~= nil then
			State.ExposureSamples[index] = exposed and 1 or 0
			State.ExposureIndex = index % #exposureOffsets + 1
		end
	end

	local total = 0

	for index = 1, #exposureOffsets do
		total = total + (State.ExposureSamples[index] or 0) * exposureOffsets[index][2]
	end

	local smoothing = 1 - math.exp(-delta * 4.2)
	State.Exposure = Math.Lerp(smoothing, State.Exposure, total)
end

local function findNativePrecipitation()
	local profile = Environment.GetProfile()

	if not profile or profile.HasNativePrecipitation == false then
		State.Native = false
		State.NativeEntities = {}
		return
	end

	local target = profile.Targets and profile.Targets.Precipitation
	local entities = {}

	if isstring(target) and target ~= "" then
		entities = ents.FindByName(target)
	elseif istable(target) then
		for targetIndex = 1, #target do
			local found = ents.FindByName(target[targetIndex])

			for entityIndex = 1, #found do
				entities[#entities + 1] = found[entityIndex]
			end
		end
	elseif profile.HasNativePrecipitation == true then
		entities = ents.FindByClass("func_precipitation")
	else
		State.Native = false
		State.NativeEntities = {}
		return
	end

	local cached = {}

	for index = 1, #entities do
		local entity = entities[index]

		if IsValid(entity) and entity:GetClass() == "func_precipitation" then
			local minimum, maximum = entity:WorldSpaceAABB()
			cached[#cached + 1] = {
				Entity = entity,
				Minimum = Vector(minimum.x, minimum.y, minimum.z),
				Maximum = Vector(maximum.x, maximum.y, maximum.z)
			}
		end
	end

	State.NativeEntities = cached
end

local function updateNativeCoverage(position)
	local nearestSquared = math.huge

	for index = #State.NativeEntities, 1, -1 do
		local entry = State.NativeEntities[index]
		local entity = entry.Entity

		if not IsValid(entity) then
			table.remove(State.NativeEntities, index)
		else
			local minimum = entry.Minimum
			local maximum = entry.Maximum
			local dx = math.max(minimum.x - position.x, 0, position.x - maximum.x)
			local dy = math.max(minimum.y - position.y, 0, position.y - maximum.y)
			local dz = math.max(minimum.z - position.z, 0, position.z - maximum.z)
			local distanceSquared = dx * dx + dy * dy + dz * dz

			if distanceSquared < nearestSquared then
				nearestSquared = distanceSquared
			end
		end
	end

	State.Native = nearestSquared <= 384 * 384
end

local function ensureEmitter(position, radius)
	if IsValid(State.Emitter) then
		State.Emitter:SetPos(position)
		State.Emitter:SetParticleCullRadius(math.max(radius * 1.6, 512))
		return State.Emitter
	end

	State.Emitter = ParticleEmitter(position, false)

	if IsValid(State.Emitter) then
		State.Emitter:SetParticleCullRadius(math.max(radius * 1.6, 512))
	end

	return State.Emitter
end

local function chooseCachedExposedPosition(eyePosition, radius, minimumDistance)
	local keys = State.ExposedKeys
	local count = #keys

	if count <= 0 then
		return false
	end

	local now = RealTime()
	local radiusSquared = radius * radius
	local minimumSquared = math.max(minimumDistance or 0, 0) ^ 2
	local localPlayer = LocalPlayer()
	local forward = IsValid(localPlayer) and localPlayer:EyeAngles():Forward() or nil

	for attempt = 1, math.min(count, 11) do
		local index = math.min(math.floor(randomFraction() * count) + 1, count)
		local entry = State.SkyCache[keys[index]]

		if entry and entry.Sky and entry.SkyZ and entry.Expires > now and entry.Position then
			local dx = entry.Position.x - eyePosition.x
			local dy = entry.Position.y - eyePosition.y

			local distanceSquared = dx * dx + dy * dy
			local forwardDot = forward and dx * forward.x + dy * forward.y or 0
			local forwardEnough = not forward or attempt >= 8 or forwardDot >= -math.sqrt(math.max(distanceSquared, 1)) * 0.24

			if distanceSquared <= radiusSquared and distanceSquared >= minimumSquared and math.abs(entry.Position.z - eyePosition.z) <= 512 and forwardEnough then
				return true, entry.SkyZ, entry
			end
		end
	end

	return false
end

local function chooseExposedPosition(eyePosition, radius, attempts, minimumDistance)
	minimumDistance = Math.Clamp(minimumDistance or 0, 0, math.max(radius - 8, 0))

	if #State.ExposedKeys > 0 and (State.TraceTokens < 1 or randomFraction() < 0.68) then
		local exposed, skyZ, entry = chooseCachedExposedPosition(eyePosition, radius, minimumDistance)

		if exposed then
			return exposed, skyZ, entry
		end
	end

	local localPlayer = LocalPlayer()
	local viewYaw = IsValid(localPlayer) and localPlayer:EyeAngles().y or randomFraction() * 360
	local velocity = IsValid(localPlayer) and localPlayer:GetVelocity() or nil
	local minimumSquared = minimumDistance * minimumDistance
	local radiusSquared = radius * radius

	for attempt = 1, math.max(math.floor(attempts or 1), 1) do
		local angle = randomFraction() < 0.72 and math.rad(viewYaw + (randomFraction() - 0.5) * 176) or randomFraction() * math.pi * 2
		local distance = math.sqrt(minimumSquared + randomFraction() * math.max(radiusSquared - minimumSquared, 0))

		if minimumDistance <= 0 and attempt == 1 and randomFraction() < 0.34 then
			distance = randomFraction() * math.min(radius, 240)
		end

		particlePosition.x = eyePosition.x + math.cos(angle) * distance
		particlePosition.y = eyePosition.y + math.sin(angle) * distance

		if velocity then
			particlePosition.x = particlePosition.x + velocity.x * 0.18
			particlePosition.y = particlePosition.y + velocity.y * 0.18
		end

		particlePosition.z = eyePosition.z
		local exposed, skyZ, entry = traceSky(particlePosition, true)

		if exposed == true then
			return true, skyZ, entry
		end

		if exposed == nil and State.TraceTokens < 1 then
			break
		end
	end

	return chooseCachedExposedPosition(eyePosition, radius, minimumDistance)
end

local function resolveCorridor(entry, skyZ)
	if not entry or not entry.Position or not skyZ then
		return
	end

	local now = RealTime()
	local _, windSpeed, wind = Environment.GetWind()
	local visual = isfunction(Environment.GetVisualState) and Environment.GetVisualState() or nil
	local precipitation = visual and Math.Clamp(visual.Precipitation or 0, 0, 1) or 0
	local stormPeak = Math.SmoothStep(Math.InverseLerp(precipitation, 0.72, 1))
	local corridor = entry.Corridor

	if corridor and corridor.Expires > now then
		local windX = corridor.WindX - wind.x
		local windY = corridor.WindY - wind.y

		if windX * windX + windY * windY <= 144 then
			return corridor
		end
	end

	local fallSpeed = (900 + windSpeed * 2.4) * (1 + stormPeak * 0.1)
	local horizontalScale = 2.45 + stormPeak * 1.15
	local velocity = Vector(wind.x * horizontalScale, wind.y * horizontalScale, -fallSpeed)
	local direction = velocity:GetNormalized()

	local firstRadiusIndex = Math.Clamp(math.floor(tonumber(entry.CorridorRadiusIndex) or 1), 1, #corridorRadii)

	for radiusIndex = firstRadiusIndex, #corridorRadii do
		if State.TraceTokens < 1 then
			break
		end

		local corridorRadius = corridorRadii[radiusIndex]
		State.TraceTokens = State.TraceTokens - 1
		entry.CorridorRadiusIndex = radiusIndex < #corridorRadii and radiusIndex + 1 or 1
		corridorMins.x = -corridorRadius
		corridorMins.y = -corridorRadius
		corridorMaxs.x = corridorRadius
		corridorMaxs.y = corridorRadius
		traceStart.x = entry.Position.x
		traceStart.y = entry.Position.y
		traceStart.z = math.min(skyZ - 8, entry.Position.z + 1800)
		traceEnd.x = traceStart.x + direction.x * maximumTraceDistance
		traceEnd.y = traceStart.y + direction.y * maximumTraceDistance
		traceEnd.z = traceStart.z + direction.z * maximumTraceDistance
		local result = util.TraceHull(corridorTraceData)

		if result.Hit and not result.HitSky and not result.StartSolid then
			local startPosition = Vector(traceStart.x, traceStart.y, traceStart.z)
			local hitNormal = Vector(result.HitNormal.x, result.HitNormal.y, result.HitNormal.z)
			local endPosition = Vector(result.HitPos.x, result.HitPos.y, result.HitPos.z)
			local approach = -(direction.x * hitNormal.x + direction.y * hitNormal.y + direction.z * hitNormal.z)

			if approach > 0.08 then
				local support = math.abs(hitNormal.x) * corridorRadius + math.abs(hitNormal.y) * corridorRadius + math.abs(hitNormal.z) * 2
				local advance = Math.Clamp(support / approach, 0, corridorRadius * 2 + 8)
				endPosition.x = endPosition.x + direction.x * advance
				endPosition.y = endPosition.y + direction.y * advance
				endPosition.z = endPosition.z + direction.z * advance
			end

			local pathLength = startPosition:Distance(endPosition)

			if pathLength >= 12 then
				entry.CorridorRadiusIndex = radiusIndex
				corridor = {
					Start = startPosition,
					End = endPosition,
					Direction = direction,
					Length = pathLength,
					Speed = fallSpeed,
					Normal = hitNormal,
					Material = result.MatType,
					WindX = wind.x,
					WindY = wind.y,
					SafeRadius = math.max(corridorRadius - 5, 4),
					Expires = math.min(entry.Expires, now + 4.2 + randomFraction() * 1.8)
				}
				entry.Corridor = corridor
				return corridor
			end
		end
	end

	entry.Corridor = nil
end

local function corridorSlice(corridor, eyeZ, heightAbove, heightBelow)
	local vertical = math.max(-corridor.Direction.z, 0.08)
	local startDistance = Math.Clamp((corridor.Start.z - eyeZ - heightAbove) / vertical, 0, corridor.Length)
	local endDistance = Math.Clamp((corridor.Start.z - eyeZ + heightBelow) / vertical, 0, corridor.Length)

	if endDistance - startDistance < 10 then
		return
	end

	return startDistance, endDistance
end

local function selectSpawnCorridor(eyePosition, radius, minimumDistance, attempts)
	local exposed, skyZ, entry = chooseExposedPosition(eyePosition, radius, attempts or 2, minimumDistance)

	if not exposed or not skyZ or not entry or not entry.Position then
		return
	end

	local dx = entry.Position.x - eyePosition.x
	local dy = entry.Position.y - eyePosition.y
	local distance = math.sqrt(dx * dx + dy * dy)

	if distance < (minimumDistance or 0) then
		return
	end

	local corridor = resolveCorridor(entry, skyZ)

	if not corridor then
		return
	end

	return corridor, distance
end


local function addDrop(list, corridor, distance, eyePosition, intensity, kind)
	local heightAbove = kind == "near" and 720 + intensity * 180 or kind == "far" and 1100 or kind == "sheet" and 1420 or 460
	local heightBelow = kind == "near" and 520 or kind == "far" and 780 or kind == "sheet" and 980 or 680
	local startDistance, endDistance = corridorSlice(corridor, eyePosition.z, heightAbove, heightBelow)

	if not startDistance then
		return false
	end

	local length
	local width
	local alpha
	local speed
	local visualWidth
	local visualHeight

	if kind == "near" then
		length = (5.22 + intensity * 7.56) * (0.82 + randomFraction() * 0.55)
		width = (1.22 + intensity * 1.56 * (1 + randomFraction())) * (0.88 + randomFraction() * 0.24)
		alpha = 120 + intensity * 68 + randomFraction() * 38
		speed = 780 + intensity * 250 + randomFraction() * 170
	elseif kind == "far" then
		length = (52.2 + intensity * 75.6) * (0.84 + randomFraction() * 0.34)
		width = (1.22 + intensity * 1.56 * (1 + randomFraction() * 2)) * 10 * (0.9 + randomFraction() * 0.2)
		alpha = 17 + intensity * 25 + randomFraction() * 12
		speed = 720 + intensity * 230 + randomFraction() * 180
	elseif kind == "sheet" then
		length = 205 + intensity * 45 + randomFraction() * 34
		width = 220 + intensity * 40 + randomFraction() * 36
		alpha = 8 + intensity * 14 + randomFraction() * 8
		speed = 680 + intensity * 220 + randomFraction() * 170
	else
		length = 32 + randomFraction() * 48
		width = 150 + Math.Clamp(distance * 0.1, 0, 130) + randomFraction() * 105
		alpha = 2 + Math.Clamp((intensity - 0.56) / 0.44, 0, 1) * 9 + randomFraction() * 3
		speed = 72 + intensity * 54 + randomFraction() * 45
		visualWidth = width
		visualHeight = 72 + intensity * 54 + randomFraction() * 82
	end

	local stormPeak = Math.SmoothStep(Math.InverseLerp(intensity, 0.72, 1))

	if kind == "near" then
		length = length * (1 + stormPeak * 0.35)
		alpha = math.min(alpha * (1 + stormPeak * 0.1), 230)
		speed = speed * (1 + stormPeak * 0.1)
	elseif kind == "far" then
		length = length * (1 + stormPeak * 0.18)
		alpha = math.min(alpha * (1 + stormPeak * 0.15), 70)
		speed = speed * (1 + stormPeak * 0.1)
	elseif kind == "sheet" then
		length = length * (1 + stormPeak * 0.12)
		alpha = math.min(alpha * (1 + stormPeak * 0.15), 38)
		speed = speed * (1 + stormPeak * 0.08)
	end

	local available = math.max(endDistance - startDistance, 1)
	length = math.min(length, math.max(available * 0.82, 8))
	local safeRadius = math.max(corridor.SafeRadius or 0, 0)
	local wander = kind == "fog" and safeRadius * (0.04 + randomFraction() * 0.1) or 0
	local offsetRadius = math.sqrt(randomFraction()) * math.max(safeRadius - wander, 0)
	State.DropSerial = State.DropSerial + 1
	local angle = randomFraction() * math.pi * 2 + State.DropSerial * 2.3999632297287
	local currentDistance

	if kind == "fog" then
		currentDistance = startDistance + available * (0.56 + randomFraction() * 0.4)
	else
		currentDistance = startDistance + randomFraction() * available
	end

	list[#list + 1] = {
		Start = corridor.Start,
		Direction = corridor.Direction,
		StartDistance = startDistance,
		EndDistance = endDistance,
		Distance = currentDistance,
		Length = length,
		Width = width,
		Alpha = alpha,
		Shade = 186 + randomFraction() * 42,
		Speed = speed,
		OffsetX = math.cos(angle) * offsetRadius,
		OffsetY = math.sin(angle) * offsetRadius,
		WanderX = math.cos(angle + math.pi * 0.5),
		WanderY = math.sin(angle + math.pi * 0.5),
		Wander = wander,
		Phase = randomFraction() * math.pi * 2,
		Frequency = 0.6 + randomFraction() * 1.4,
		VisualWidth = visualWidth,
		VisualHeight = visualHeight,
		Head = Vector(),
		Tail = Vector(),
		Center = Vector(),
		Born = RealTime() - randomFraction() * 0.16,
		MaximumRadius = kind == "near" and 1100 or kind == "far" and 2200 or kind == "sheet" and 2400 or 1900,
		VisibleFraction = 0
	}
	return true
end

local function spawnDrop(list, eyePosition, radius, minimumDistance, intensity, kind)
	local corridor, distance = selectSpawnCorridor(eyePosition, radius, minimumDistance, kind == "near" and 3 or 2)

	if not corridor then
		return false
	end

	return addDrop(list, corridor, distance, eyePosition, intensity, kind)
end

local function updateDropList(list, delta, eyePosition)
	for index = #list, 1, -1 do
		local drop = list[index]
		drop.Distance = drop.Distance + drop.Speed * delta
		local start = drop.Start
		local dx = start.x + drop.OffsetX - eyePosition.x
		local dy = start.y + drop.OffsetY - eyePosition.y

		if drop.Distance >= drop.EndDistance + drop.Length or dx * dx + dy * dy > drop.MaximumRadius * drop.MaximumRadius then
			table.remove(list, index)
		end
	end
end

local function prepareDrop(drop)
	local headDistance = Math.Clamp(drop.Distance, drop.StartDistance, drop.EndDistance)
	local tailDistance = Math.Clamp(drop.Distance - drop.Length, drop.StartDistance, drop.EndDistance)
	local visibleLength = headDistance - tailDistance

	if visibleLength <= 0.25 then
		drop.VisibleFraction = 0
		return false
	end

	local start = drop.Start
	local direction = drop.Direction
	local head = drop.Head
	local tail = drop.Tail
	local wander = math.sin(RealTime() * drop.Frequency + drop.Phase) * drop.Wander
	local offsetX = drop.OffsetX + drop.WanderX * wander
	local offsetY = drop.OffsetY + drop.WanderY * wander
	head.x = start.x + direction.x * headDistance + offsetX
	head.y = start.y + direction.y * headDistance + offsetY
	head.z = start.z + direction.z * headDistance
	tail.x = start.x + direction.x * tailDistance + offsetX
	tail.y = start.y + direction.y * tailDistance + offsetY
	tail.z = start.z + direction.z * tailDistance
	local center = drop.Center
	center.x = (head.x + tail.x) * 0.5
	center.y = (head.y + tail.y) * 0.5
	center.z = (head.z + tail.z) * 0.5
	drop.VisibleFraction = Math.Clamp(visibleLength / math.max(drop.Length, 0.25), 0, 1)
	return true
end

local function updateWakes(now)
	for index = #State.Wakes, 1, -1 do
		local wake = State.Wakes[index]

		if now - wake.Born >= wake.Lifetime then
			table.remove(State.Wakes, index)
		end
	end
end

local function updatePuddles(delta, eyePosition, intensity)
	local globalTarget = Math.SmoothStep(Math.Clamp((intensity - 0.16) / 0.84, 0, 1))

	for index = #State.Puddles, 1, -1 do
		local puddle = State.Puddles[index]
		local dx = puddle.Position.x - eyePosition.x
		local dy = puddle.Position.y - eyePosition.y
		local distanceSquared = dx * dx + dy * dy
		local target = distanceSquared <= 1750 * 1750 and globalTarget or 0
		local rate = target > puddle.Wetness and 0.16 or 0.32
		puddle.Wetness = Math.Lerp(1 - math.exp(-delta * rate), puddle.Wetness, target)

		if distanceSquared > 2800 * 2800 or target <= 0 and puddle.Wetness < 0.025 then
			State.PuddleKeys[puddle.Key] = nil
			table.remove(State.Puddles, index)
		end
	end
end

local function clearRenderBuckets()
	for index = 1, renderBucketCount do
		table.Empty(renderBuckets[index])
	end
end

local function renderBucketIndex(distanceSquared, maximumDistance)
	local ratio = Math.Clamp(math.sqrt(math.max(distanceSquared, 0)) / math.max(maximumDistance, 1), 0, 0.999999)
	return math.min(math.floor(ratio * renderBucketCount) + 1, renderBucketCount)
end

local function sphereInView(x, y, z, radius, maximumDistance, eyePosition, viewForward, viewRight, viewUp, horizontalTangent, verticalTangent)
	local dx = x - eyePosition.x
	local dy = y - eyePosition.y
	local dz = z - eyePosition.z
	local distanceSquared = dx * dx + dy * dy + dz * dz
	local distanceLimit = maximumDistance + radius

	if distanceSquared > distanceLimit * distanceLimit then
		return false
	end

	local depth = dx * viewForward.x + dy * viewForward.y + dz * viewForward.z

	if depth + radius <= 0 then
		return false
	end

	if depth > 0 then
		local side = math.abs(dx * viewRight.x + dy * viewRight.y + dz * viewRight.z)
		local vertical = math.abs(dx * viewUp.x + dy * viewUp.y + dz * viewUp.z)

		if side - radius > depth * horizontalTangent or vertical - radius > depth * verticalTangent then
			return false
		end
	end

	return true, distanceSquared
end

local function renderDropList(list, material, color, weight, flash, redOffset, greenOffset, blueOffset, eyePosition, viewForward, viewRight, viewUp, horizontalTangent, verticalTangent)
	if not material or material:IsError() or #list <= 0 then
		return
	end

	clearRenderBuckets()

	for index = 1, #list do
		local drop = list[index]

		if prepareDrop(drop) then
			local head = drop.Head
			local tail = drop.Tail
			local centerX = (head.x + tail.x) * 0.5
			local centerY = (head.y + tail.y) * 0.5
			local centerZ = (head.z + tail.z) * 0.5
			local lengthX = head.x - tail.x
			local lengthY = head.y - tail.y
			local lengthZ = head.z - tail.z
			local radius = math.max(math.sqrt(lengthX * lengthX + lengthY * lengthY + lengthZ * lengthZ) * 0.52, drop.Width * 0.72, 8)
			local visible, distanceSquared = sphereInView(centerX, centerY, centerZ, radius, drop.MaximumRadius, eyePosition, viewForward, viewRight, viewUp, horizontalTangent, verticalTangent)

			if visible then
				drop.RenderDistanceSquared = distanceSquared
				local bucket = renderBuckets[renderBucketIndex(distanceSquared, drop.MaximumRadius)]
				bucket[#bucket + 1] = drop
			end
		end
	end

	render.SetMaterial(material)
	local now = RealTime()

	for bucketIndex = renderBucketCount, 1, -1 do
		local bucket = renderBuckets[bucketIndex]

		for index = 1, #bucket do
			local drop = bucket[index]
			local fade = Math.Clamp((now - drop.Born) / 0.08, 0, 1) * drop.VisibleFraction * weight
			local shade = math.min(drop.Shade + flash * 66, 255)
			color.r = math.min(shade + redOffset + flash * 8, 255)
			color.g = math.min(shade + greenOffset + flash * 14, 255)
			color.b = math.min(shade + blueOffset + flash * 24, 255)
			color.a = math.floor(Math.Clamp(drop.Alpha * fade * (1 + flash * 0.32), 0, 255) + 0.5)
			render.DrawBeam(drop.Tail, drop.Head, drop.Width, 0, 1, color)
		end
	end
end

local function renderFogList(list, material, weight, flash, eyePosition, viewForward, viewRight, viewUp, horizontalTangent, verticalTangent)
	if not material or material:IsError() or #list <= 0 then
		return
	end

	clearRenderBuckets()

	for index = 1, #list do
		local drop = list[index]

		if prepareDrop(drop) then
			local center = drop.Center
			local width = drop.VisualWidth or drop.Width
			local height = drop.VisualHeight or width * 0.52
			local radius = math.max(width, height) * 0.56
			local visible, distanceSquared = sphereInView(center.x, center.y, center.z, radius, drop.MaximumRadius, eyePosition, viewForward, viewRight, viewUp, horizontalTangent, verticalTangent)

			if visible then
				drop.RenderDistanceSquared = distanceSquared
				local bucket = renderBuckets[renderBucketIndex(distanceSquared, drop.MaximumRadius)]
				bucket[#bucket + 1] = drop
			end
		end
	end

	render.SetMaterial(material)
	local now = RealTime()

	for bucketIndex = renderBucketCount, 1, -1 do
		local bucket = renderBuckets[bucketIndex]

		for index = 1, #bucket do
			local drop = bucket[index]
			local distanceFade = 1 - Math.Clamp(math.sqrt(drop.RenderDistanceSquared) / drop.MaximumRadius, 0, 1) ^ 1.7
			local fade = Math.Clamp((now - drop.Born) / 0.45, 0, 1) * drop.VisibleFraction * distanceFade * weight
			fogRenderColor.r = math.min(drop.Shade - 30 + flash * 58, 255)
			fogRenderColor.g = math.min(drop.Shade - 13 + flash * 66, 255)
			fogRenderColor.b = math.min(drop.Shade + 7 + flash * 78, 255)
			fogRenderColor.a = math.floor(Math.Clamp(drop.Alpha * fade * (1 + flash * 0.26), 0, 255) + 0.5)
			render.DrawSprite(drop.Center, drop.VisualWidth, drop.VisualHeight, fogRenderColor)
		end
	end
end

local function renderWakes(material, weight, flash, eyePosition, viewForward, viewRight, viewUp, horizontalTangent, verticalTangent)
	if not material or material:IsError() or #State.Wakes <= 0 then
		return
	end

	clearRenderBuckets()
	local now = RealTime()

	for index = 1, #State.Wakes do
		local wake = State.Wakes[index]
		local progress = Math.Clamp((now - wake.Born) / wake.Lifetime, 0, 1)
		local size = Math.Lerp(progress, wake.StartSize, wake.EndSize)
		local visible, distanceSquared = sphereInView(wake.Position.x, wake.Position.y, wake.Position.z, size, 1700, eyePosition, viewForward, viewRight, viewUp, horizontalTangent, verticalTangent)

		if visible then
			wake.RenderProgress = progress
			wake.RenderSize = size
			local bucket = renderBuckets[renderBucketIndex(distanceSquared, 1700)]
			bucket[#bucket + 1] = wake
		end
	end

	render.SetMaterial(material)

	for bucketIndex = renderBucketCount, 1, -1 do
		local bucket = renderBuckets[bucketIndex]

		for index = 1, #bucket do
			local wake = bucket[index]
			local fade = (1 - wake.RenderProgress) ^ 1.35 * weight
			wakeRenderColor.r = math.min(166 + flash * 72, 255)
			wakeRenderColor.g = math.min(188 + flash * 64, 255)
			wakeRenderColor.b = math.min(208 + flash * 47, 255)
			wakeRenderColor.a = math.floor(Math.Clamp(wake.Alpha * fade, 0, 255) + 0.5)
			render.DrawQuadEasy(wake.Position, wake.Normal, wake.RenderSize, wake.RenderSize * 0.72, wakeRenderColor, wake.Rotation)
		end
	end
end

local function renderPuddles(material, weight, flash, eyePosition, viewForward, viewRight, viewUp, horizontalTangent, verticalTangent)
	if not material or material:IsError() or #State.Puddles <= 0 then
		return
	end

	clearRenderBuckets()

	for index = 1, #State.Puddles do
		local puddle = State.Puddles[index]
		local wetness = puddle.Wetness * weight

		if wetness > 0.01 then
			local radius = math.max(puddle.Width, puddle.Height) * 0.55
			local visible, distanceSquared = sphereInView(puddle.Position.x, puddle.Position.y, puddle.Position.z, radius, 2300, eyePosition, viewForward, viewRight, viewUp, horizontalTangent, verticalTangent)

			if visible then
				puddle.RenderWetness = wetness
				local bucket = renderBuckets[renderBucketIndex(distanceSquared, 2300)]
				bucket[#bucket + 1] = puddle
			end
		end
	end

	render.SetMaterial(material)

	for bucketIndex = renderBucketCount, 1, -1 do
		local bucket = renderBuckets[bucketIndex]

		for index = 1, #bucket do
			local puddle = bucket[index]
			local wetness = puddle.RenderWetness
			puddleRenderColor.r = math.min(166 + flash * 62, 255)
			puddleRenderColor.g = math.min(184 + flash * 58, 255)
			puddleRenderColor.b = math.min(204 + flash * 51, 255)
			puddleRenderColor.a = math.floor(Math.Clamp((22 + wetness * 90) * wetness, 0, 112) + 0.5)
			render.DrawQuadEasy(puddle.Position, puddle.Normal, puddle.Width * (0.72 + wetness * 0.28), puddle.Height * (0.72 + wetness * 0.28), puddleRenderColor, puddle.Rotation)
		end
	end
end

hook.Add("PostDrawTranslucentRenderables", renderHook, function(drawingDepth, drawingSkybox)
	if drawingDepth or drawingSkybox or not State.AssetsReady or not State.Materials or not Environment.IsClientActive() or Environment.IsNuclearAtmosphereActive() or not precipitationConVar:GetBool() then
		return
	end

	local localPlayer = LocalPlayer()

	if not IsValid(localPlayer) or localPlayer:WaterLevel() >= 3 then
		return
	end

	local weight = Environment.GetClientControlWeight()

	if weight <= 0 then
		return
	end

	local flash = isfunction(Environment.GetLightningFlash) and Math.Clamp(Environment.GetLightningFlash(), 0, 1) or 0
	local materials = State.Materials
	local eyePosition = EyePos()
	local viewAngles = EyeAngles()
	local viewForward = viewAngles:Forward()
	local viewRight = viewAngles:Right()
	local viewUp = viewAngles:Up()
	local fieldOfView = tonumber(localPlayer:GetFOV()) or 90

	if fieldOfView <= 1 then
		fieldOfView = 90
	end

	local horizontalTangent = math.tan(math.rad(Math.Clamp(fieldOfView, 55, 120)) * 0.5) * 1.18
	local verticalTangent = horizontalTangent * math.max(ScrH(), 1) / math.max(ScrW(), 1) * 1.18
	renderPuddles(materials.Puddle, weight, flash, eyePosition, viewForward, viewRight, viewUp, horizontalTangent, verticalTangent)
	renderWakes(materials.Wake, weight, flash, eyePosition, viewForward, viewRight, viewUp, horizontalTangent, verticalTangent)
	renderFogList(State.FogDrops, materials.Fog, weight, flash, eyePosition, viewForward, viewRight, viewUp, horizontalTangent, verticalTangent)
	renderDropList(State.SheetsA, materials.SheetA, distantRenderColor, weight, flash, 0, 7, 16, eyePosition, viewForward, viewRight, viewUp, horizontalTangent, verticalTangent)
	renderDropList(State.SheetsB, materials.SheetB, distantRenderColor, weight, flash, 0, 7, 16, eyePosition, viewForward, viewRight, viewUp, horizontalTangent, verticalTangent)
	renderDropList(State.FarDrops, materials.Far, distantRenderColor, weight, flash, 0, 10, 22, eyePosition, viewForward, viewRight, viewUp, horizontalTangent, verticalTangent)
	renderDropList(State.NearDrops, materials.Near, rainRenderColor, weight, flash, 0, 4, 10, eyePosition, viewForward, viewRight, viewUp, horizontalTangent, verticalTangent)
end)

local function addGroundEffects(emitter, eyePosition, radius, intensity, spawnSplash, spawnMist)
	local exposed, skyZ, entry = chooseExposedPosition(eyePosition, radius * 0.82, 2)

	if not exposed or not entry then
		return false
	end

	local corridor = resolveCorridor(entry, skyZ)

	if not corridor then
		return false
	end

	local hitPosition = corridor.End
	local hitNormal = corridor.Normal
	local materialType = corridor.Material

	local added = false
	local materials = State.Materials
	local splashValid = materials and materials.Splash and not materials.Splash:IsError()
	local wakeValid = materials and materials.Wake and not materials.Wake:IsError()
	local mistValid = materials and materials.Mist and not materials.Mist:IsError()

	if spawnSplash then
		local waterSurface = materialType == MAT_SLOSH

		if waterSurface and wakeValid then
			if #State.Wakes >= 72 then
				table.remove(State.Wakes, 1)
			end

			local normal = hitNormal.z >= 0.55 and Vector(hitNormal.x, hitNormal.y, hitNormal.z) or Vector(0, 0, 1)
			State.Wakes[#State.Wakes + 1] = {
				Position = Vector(hitPosition.x + normal.x * 0.35, hitPosition.y + normal.y * 0.35, hitPosition.z + normal.z * 0.35),
				Normal = normal,
				Born = RealTime(),
				Lifetime = 0.28 + randomFraction() * 0.22,
				StartSize = 3 + intensity * 3,
				EndSize = 16 + intensity * 18 + randomFraction() * 10,
				Alpha = 48 + intensity * 60,
				Rotation = randomFraction() * 360
			}
			added = true
		elseif splashValid then
			local particle = emitter:Add(splashMaterial, hitPosition + hitNormal * 1.5)

			if particle then
				local hardSurface = materialType == MAT_METAL or materialType == MAT_CONCRETE or materialType == MAT_TILE or materialType == MAT_GLASS
				local splashScale = hardSurface and 1.18 or 0.88
				particleVelocity.x = hitNormal.x * 16
				particleVelocity.y = hitNormal.y * 16
				particleVelocity.z = 18 + intensity * 18
				particle:SetVelocity(particleVelocity)
				local lifetime = 0.18 + randomFraction() * 0.16
				particle:SetDieTime(lifetime)
				particle:SetStartAlpha((34 + intensity * 50) * splashScale)
				particle:SetEndAlpha(0)
				particle:SetStartSize((1.5 + intensity * 1.5) * splashScale)
				particle:SetEndSize((9 + intensity * 7) * splashScale)
				particle:SetRoll(randomFraction() * math.pi * 2)
				particle:SetRollDelta((randomFraction() - 0.5) * 0.8)
				particle:SetColor(174, 194, 210)
				particle:SetGravity(splashGravity)
				particle:SetCollide(false)
				particle:SetLighting(false)
				trackParticle(particle, lifetime)
				added = true
			end
		end
	end

	if spawnMist and mistValid then
		local particle = emitter:Add(mistMaterial, hitPosition + hitNormal * 2)

		if particle then
			local _, _, wind = Environment.GetWind()
			particleVelocity.x = wind.x * 0.18 + (randomFraction() - 0.5) * 7
			particleVelocity.y = wind.y * 0.18 + (randomFraction() - 0.5) * 7
			particleVelocity.z = 4 + randomFraction() * 7
			particle:SetVelocity(particleVelocity)
			local lifetime = 2.4 + randomFraction() * 2.8
			particle:SetDieTime(lifetime)
			particle:SetStartAlpha(3 + intensity * 9)
			particle:SetEndAlpha(0)
			particle:SetStartSize(28 + intensity * 24)
			particle:SetEndSize(82 + intensity * 90)
			particle:SetRoll(randomFraction() * math.pi * 2)
			particle:SetRollDelta((randomFraction() - 0.5) * 0.16)
			particle:SetColor(158, 176, 190)
			particle:SetAirResistance(18)
			particle:SetCollide(false)
			particle:SetLighting(true)
			trackParticle(particle, lifetime)
			added = true
		end
	end

	if materialType ~= MAT_SLOSH and hitNormal.z >= 0.88 and intensity > 0.18 then
		local key = math.floor(hitPosition.x / 128) .. ":" .. math.floor(hitPosition.y / 128) .. ":" .. math.floor(hitPosition.z / 48)
		local existing = State.PuddleKeys[key]
		local now = RealTime()

		if existing then
			existing.LastSeen = now
		else
			local puddleCap = puddleCaps[Math.Clamp(qualityConVar:GetInt(), 0, 3) + 1]

			if puddleCap <= 0 then
				return added
			end

			if #State.Puddles >= puddleCap then
				local evictionIndex = 1
				local evictionScore = -1

				for index = 1, #State.Puddles do
					local puddle = State.Puddles[index]
					local dx = puddle.Position.x - eyePosition.x
					local dy = puddle.Position.y - eyePosition.y
					local score = dx * dx + dy * dy + math.min(now - (puddle.LastSeen or now), 30) * 16384

					if score > evictionScore then
						evictionScore = score
						evictionIndex = index
					end
				end

				local evicted = State.Puddles[evictionIndex]
				State.PuddleKeys[evicted.Key] = nil
				table.remove(State.Puddles, evictionIndex)
			end

			local puddle = {
				Key = key,
				Position = Vector(hitPosition.x + hitNormal.x * 1.2, hitPosition.y + hitNormal.y * 1.2, hitPosition.z + hitNormal.z * 1.2),
				Normal = Vector(hitNormal.x, hitNormal.y, hitNormal.z),
				Width = 38 + randomFraction() * 96,
				Height = 28 + randomFraction() * 72,
				Rotation = randomFraction() * 360,
				Wetness = 0,
				LastSeen = now
			}
			State.PuddleKeys[key] = puddle
			State.Puddles[#State.Puddles + 1] = puddle
		end
	end

	return added
end

local function cleanCaches(now)
	local exposedKeys = {}
	local exposedKnown = {}

	for key, value in pairs(State.SkyCache) do
		if value.Expires + 2 < now then
			State.SkyCache[key] = nil
		elseif value.Sky and value.SkyZ and value.Expires > now then
			exposedKeys[#exposedKeys + 1] = key
			exposedKnown[key] = true
		end
	end

	State.ExposedKeys = exposedKeys
	State.ExposedKnown = exposedKnown

	for key, value in pairs(State.GroundCache) do
		if value.Expires + 3 < now then
			State.GroundCache[key] = nil
		end
	end

	for index = #State.Particles, 1, -1 do
		if State.Particles[index].Expires <= now then
			table.remove(State.Particles, index)
		end
	end
end

function Environment.GetOutdoorExposure()
	return State.Exposure or 0
end

function Environment.HasNativePrecipitation()
	return State.Native == true
end

local function hasPrecipitationState()
	return IsValid(State.Emitter) or #State.Particles > 0 or #State.NearDrops > 0 or #State.FarDrops > 0 or #State.SheetsA > 0 or #State.SheetsB > 0 or #State.FogDrops > 0 or #State.Wakes > 0 or #State.Puddles > 0
end

local function deactivatePrecipitation(exposure)
	finishEmitter()
	State.SkyCache = {}
	State.GroundCache = {}
	State.ExposedKeys = {}
	State.ExposedKnown = {}
	State.ExposureSamples = {}
	State.Exposure = exposure or 0
	State.ExposureIndex = 1
	State.TraceTokens = 0
	State.SpawnTokens = 0
	State.SplashTokens = 0
	State.MistTokens = 0
	State.Native = false
	State.NativeEntities = {}
	State.NextNativeSearch = 0
	State.NextFilterRefresh = 0
	State.NextExposureTrace = 0
	State.NextCacheCleanup = 0
	State.DropSerial = 0
	State.Dormant = true
end

hook.Add("Think", thinkHook, function()
	local active = Environment.IsSupportedMap() and Environment.IsClientActive()

	if not active or not precipitationConVar:GetBool() or not State.AssetsReady then
		local dormantExposure = active and 1 or 0

		if not State.Dormant or hasPrecipitationState() or State.Exposure ~= dormantExposure then
			deactivatePrecipitation(dormantExposure)
		end

		return
	end

	local controlWeight = Environment.GetClientControlWeight()

	if controlWeight <= 0 then
		if not State.Dormant or hasPrecipitationState() then
			deactivatePrecipitation(1)
		end

		return
	end

	local localPlayer = LocalPlayer()

	if not IsValid(localPlayer) then
		if not State.Dormant then
			deactivatePrecipitation(1)
		end

		return
	end

	State.Dormant = false
	local visual = isfunction(Environment.GetVisualState) and Environment.GetVisualState() or nil
	local environmentControl = visual and math.max(visual.WindControl or 0, visual.FogControl or 0, visual.RainControl or 0, visual.ThunderControl or 0) or 0
	local delta = Math.Clamp(RealFrameTime(), 0, 0.1)
	local precipitation = visual and visual.Precipitation * controlWeight or 0

	if environmentControl <= 0.0005 then
		if hasPrecipitationState() then
			finishEmitter()
		end

		State.TraceTokens = 0
		State.Exposure = 1
		return
	end

	local quality, qualityLevel = getQuality()

	if qualityLevel <= 0 or (tonumber(quality.TracesPerSecond) or 0) <= 0 then
		if hasPrecipitationState() then
			finishEmitter()
		end

		State.TraceTokens = 0
		State.Exposure = 1
		State.Native = false
		return
	end

	local weather = Environment.State and Environment.State.Weather
	local sourceSeed = weather and weather.Seed or 1

	if State.SourceSeed ~= sourceSeed then
		State.SourceSeed = sourceSeed
		State.RandomSeed = sourceSeed
	end

	local performance = updateFrameBudget(delta, quality, environmentControl)
	local eyePosition = localPlayer:EyePos()
	local now = RealTime()
	updateWakes(now)
	updateDropList(State.NearDrops, delta, eyePosition)
	updateDropList(State.FarDrops, delta, eyePosition)
	updateDropList(State.SheetsA, delta, eyePosition)
	updateDropList(State.SheetsB, delta, eyePosition)
	updateDropList(State.FogDrops, delta, eyePosition)

	if now >= State.NextFilterRefresh then
		State.NextFilterRefresh = now + 1
		refreshTraceFilter(localPlayer)
	end

	updateExposure(delta, eyePosition)

	local profile = Environment.GetProfile()
	local nativeTarget = profile and profile.Targets and profile.Targets.Precipitation
	local profileHasNative = profile and profile.HasNativePrecipitation ~= false and (profile.HasNativePrecipitation == true or nativeTarget ~= nil)

	if profileHasNative then
		if now >= State.NextNativeSearch then
			State.NextNativeSearch = now + 2
			findNativePrecipitation()
		end

		updateNativeCoverage(eyePosition)
	elseif State.Native or #State.NativeEntities > 0 then
		State.Native = false
		State.NativeEntities = {}
	end

	if now >= State.NextCacheCleanup then
		State.NextCacheCleanup = now + 8
		cleanCaches(now)
	end

	updatePuddles(delta, eyePosition, precipitation)

	if not visual or precipitation <= 0.005 or quality.Particles <= 0 then
		return
	end

	local radius = quality.Radius
	local emitter = ensureEmitter(eyePosition, radius)

	local nativeScale = State.Native and 0.16 or 1
	local densityScale = performance * nativeScale
	local nearTarget = (8 + precipitation * nearCaps[qualityLevel + 1]) * densityScale
	local distantTarget = precipitation > 0.15 and (4 + precipitation * distantCaps[qualityLevel + 1]) * densityScale or 0
	local sheetTarget = distantTarget * 0.44
	local farTarget = distantTarget - sheetTarget
	local fogTarget = Math.Clamp((precipitation - 0.62) / 0.38, 0, 1) * fogCaps[qualityLevel + 1] * densityScale
	local nearDeficit = math.max(nearTarget - #State.NearDrops, 0)
	local farDeficit = math.max(farTarget - #State.FarDrops, 0)
	local sheetDeficit = math.max(sheetTarget - #State.SheetsA - #State.SheetsB, 0)
	local fogDeficit = math.max(fogTarget - #State.FogDrops, 0)
	local totalDeficit = nearDeficit + farDeficit + sheetDeficit + fogDeficit
	local maintenance = nearTarget * 1.3 + distantTarget * 0.58 + fogTarget * 0.22
	local maximumSpawnAttempts = math.min(math.max(math.floor(tonumber(quality.SpawnAttempts) or 6), 0), spawnCaps[qualityLevel + 1])
	local spawnRate = totalDeficit * 4.8 + maintenance
	State.SpawnTokens = math.min(State.SpawnTokens + delta * spawnRate, math.max(maximumSpawnAttempts * 2.5, 1))
	local spawnAttempts = 0

	while State.SpawnTokens >= 1 and spawnAttempts < maximumSpawnAttempts and totalDeficit > 0.5 do
		State.SpawnTokens = State.SpawnTokens - 1
		spawnAttempts = spawnAttempts + 1
		local roll = randomFraction() * totalDeficit

		if roll < nearDeficit then
			if spawnDrop(State.NearDrops, eyePosition, math.min(radius, 1000), 0, precipitation, "near") then
				nearDeficit = math.max(nearDeficit - 1, 0)
			end
		elseif roll < nearDeficit + farDeficit then
			if spawnDrop(State.FarDrops, eyePosition, math.max(radius, 1400), 520, precipitation, "far") then
				farDeficit = math.max(farDeficit - 1, 0)
			end
		elseif roll < nearDeficit + farDeficit + sheetDeficit then
			local list = randomFraction() < 0.5 and State.SheetsA or State.SheetsB

			if spawnDrop(list, eyePosition, math.max(radius, 1800), 700, precipitation, "sheet") then
				sheetDeficit = math.max(sheetDeficit - 1, 0)
			end
		else
			if spawnDrop(State.FogDrops, eyePosition, math.max(radius, 900), 320, precipitation, "fog") then
				fogDeficit = math.max(fogDeficit - 1, 0)
			end
		end

		totalDeficit = nearDeficit + farDeficit + sheetDeficit + fogDeficit
	end

	local splashScale = State.Native and 0.82 or 0.55
	local splashRate = quality.Splashes * performance * precipitation * State.Exposure * splashScale
	State.SplashTokens = math.min(State.SplashTokens + delta * splashRate, 3)
	local mistRate = (tonumber(quality.MistParticles) or 0) * performance * precipitation ^ 1.25 * State.Exposure * (State.Native and 0.65 or 1)
	State.MistTokens = math.min(State.MistTokens + delta * mistRate, 2)
	local spawnSplash = State.SplashTokens >= 1
	local spawnMist = State.MistTokens >= 1

	if spawnSplash then
		State.SplashTokens = State.SplashTokens - 1
	end

	if spawnMist then
		State.MistTokens = State.MistTokens - 1
	end

	if (spawnSplash or spawnMist) and IsValid(emitter) then
		addGroundEffects(emitter, eyePosition, radius, precipitation, spawnSplash, spawnMist)
	end
end)

hook.Add("PostCleanupMap", cleanupHook, function()
	deactivatePrecipitation(0)
end)

function Client.PrecipitationCleanup()
	deactivatePrecipitation(0)
	timer.Remove(assetRetryTimer)
	timer.Remove(assetTimeoutTimer)

	if rawget(_G, "MutinyEnvironmentWeatherAssetGeneration") == assetGeneration then
		rawset(_G, "MutinyEnvironmentWeatherAssetGeneration", assetGeneration + 1)
	end

	hook.Remove("Think", thinkHook)
	hook.Remove("PostDrawTranslucentRenderables", renderHook)
	hook.Remove("PostCleanupMap", cleanupHook)
end

Environment.RegisterClientCleanup("precipitation", Client.PrecipitationCleanup)
end
if MutinyEnvironment.IsWeatherAssetsReady and MutinyEnvironment.IsWeatherAssetsReady() then
	MutinyEnvironment.MarkClientReady(1)
end

