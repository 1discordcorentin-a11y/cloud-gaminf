-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/sh_environment.lua
local previous = rawget(_G, "MutinyEnvironment")

if previous then
	local cleanup = SERVER and previous.Shutdown or previous.CleanupClient

	if isfunction(cleanup) then
		pcall(cleanup, "reload")
	end
end

MutinyEnvironment = {
	Version = "2.0.2-v1"
}

if SERVER then
	MutinyEnvironment.ReloadRevision = previous and previous.State and previous.State.Revision or previous and previous.ReloadRevision or 1
end
do
local Environment = MutinyEnvironment

Environment.ProtocolVersion = 2
Environment.Net = {
	Snapshot = "MutinyEnvironment.Snapshot",
	Request = "MutinyEnvironment.Request",
	Lightning = "MutinyEnvironment.Lightning",
	Ack = "MutinyEnvironment.Ack"
}

Environment.WeatherID = {
	Clear = 0,
	PartlyCloudy = 1,
	Overcast = 2,
	SeaFog = 3,
	Drizzle = 4,
	Rain = 5,
	Thunderstorm = 6
}

Environment.WeatherKeyByID = {
	[0] = "clear",
	[1] = "partly_cloudy",
	[2] = "overcast",
	[3] = "sea_fog",
	[4] = "drizzle",
	[5] = "rain",
	[6] = "thunderstorm"
}

Environment.WeatherIDByKey = {
	clear = 0,
	partly_cloudy = 1,
	partly = 1,
	overcast = 2,
	sea_fog = 3,
	fog = 3,
	drizzle = 4,
	rain = 5,
	thunderstorm = 6,
	storm = 6
}

Environment.Config = {
	Schema = 2,
	StartEnabled = false,
	AutomaticWeatherByDefault = false,
	ClientTakeoverDuration = 8,
	StatePath = "mutiny_environment/state.json",
	StateTempPath = "mutiny_environment/state.tmp.json",
	StateBackupPath = "mutiny_environment/state.backup.json",
	DefaultMinute = 480,
	AuthoredMinute = 780,
	DayLength = 5760,
	MinimumDayLength = 600,
	MaximumDayLength = 86400,
	SaveInterval = 60,
	SnapshotInterval = 90,
	RequestCooldown = 3,
	MaximumOfflineAdvance = 604800,
	WeatherHoldMin = 720,
	WeatherHoldMax = 1680,
	WeatherTransitionMin = 150,
	WeatherTransitionMax = 300,
	EntityRefreshInterval = 30,
	EntityUpdateInterval = 1,
	LightningLeadTime = 0.25,
	LightningMinimumInterval = 45,
	LightningMaximumInterval = 105,
	TestStorm = {
		TotalDuration = 600,
		BuildDuration = 400,
		PeakDuration = 120,
		ReleaseDuration = 70,
		TailDuration = 10,
		PeakIntensity = 1.18,
		PeakWindSpeed = 104,
		WindDirectionOffset = 12,
		StrikeIntensityScale = 1,
		StrikeTimes = { 282, 329, 365, 391, 405, 416, 423, 437, 445, 458, 464, 476, 484, 497, 503, 513, 519, 532, 551, 574 },
		StrikeIntensities = { 0.55, 0.64, 0.74, 0.86, 0.98, 1.08, 0.92, 1.17, 1.05, 1.28, 0.98, 1.16, 1.07, 1.34, 1.04, 1.22, 1.12, 0.88, 0.7, 0.55 }
	},
	StormCurves = {
		Inbound = {
			Cloud = { 0.02, 0.78 },
			Grading = { 0.1, 0.9 },
			Wind = { 0.16, 0.88 },
			Fog = { 0.24, 0.94 },
			Rain = { 0.4, 0.9 },
			Thunder = { 0.66, 0.92 }
		},
		Outbound = {
			Cloud = { 0.04, 1 },
			Grading = { 0.05, 0.88 },
			Wind = { 0, 0.86 },
			Fog = { 0.06, 0.92 },
			Rain = { 0, 0.48 },
			Thunder = { 0, 0.75 }
		}
	},
	WeatherDefinitions = {
		[0] = {
			Key = "clear",
			Cloud = 0.06,
			Precipitation = 0,
			FogDensity = 0.015,
			FogStart = 2200,
			FogEnd = 16000,
			Thunder = 0,
			SkyLight = 1,
			ExposureMin = 0.72,
			ExposureMax = 1.08,
			Bloom = 0.24,
			Saturation = 1,
			FogTint = { 0.88, 0.94, 1 },
			WindMin = 4,
			WindMax = 14,
			Severity = 0.02,
			Gust = 0.04,
			IntensityMin = 0.86,
			IntensityMax = 1,
			HoldMin = 900,
			HoldMax = 1800
		},
		[1] = {
			Key = "partly_cloudy",
			Cloud = 0.38,
			Precipitation = 0,
			FogDensity = 0.035,
			FogStart = 1700,
			FogEnd = 12500,
			Thunder = 0,
			SkyLight = 0.88,
			ExposureMin = 0.66,
			ExposureMax = 1,
			Bloom = 0.2,
			Saturation = 0.97,
			FogTint = { 0.82, 0.88, 0.94 },
			WindMin = 8,
			WindMax = 24,
			Severity = 0.14,
			Gust = 0.16,
			IntensityMin = 0.85,
			IntensityMax = 1.08
		},
		[2] = {
			Key = "overcast",
			Cloud = 0.82,
			Precipitation = 0,
			FogDensity = 0.09,
			FogStart = 1000,
			FogEnd = 7600,
			Thunder = 0,
			SkyLight = 0.66,
			ExposureMin = 0.54,
			ExposureMax = 0.82,
			Bloom = 0.14,
			Saturation = 0.88,
			FogTint = { 0.72, 0.77, 0.82 },
			WindMin = 10,
			WindMax = 30,
			Severity = 0.32,
			Gust = 0.3,
			IntensityMin = 0.86,
			IntensityMax = 1.06
		},
		[3] = {
			Key = "sea_fog",
			Cloud = 0.74,
			Precipitation = 0,
			FogDensity = 0.84,
			FogStart = 0,
			FogEnd = 1450,
			Thunder = 0,
			SkyLight = 0.64,
			ExposureMin = 0.58,
			ExposureMax = 0.82,
			Bloom = 0.1,
			Saturation = 0.76,
			FogTint = { 0.77, 0.82, 0.84 },
			WindMin = 1,
			WindMax = 9,
			Severity = 0.28,
			Gust = 0.06,
			IntensityMin = 0.72,
			IntensityMax = 1,
			HoldMin = 600,
			HoldMax = 1320
		},
		[4] = {
			Key = "drizzle",
			Cloud = 0.9,
			Precipitation = 0.32,
			FogDensity = 0.16,
			FogStart = 700,
			FogEnd = 5200,
			Thunder = 0,
			SkyLight = 0.58,
			ExposureMin = 0.48,
			ExposureMax = 0.74,
			Bloom = 0.12,
			Saturation = 0.8,
			FogTint = { 0.67, 0.72, 0.77 },
			WindMin = 12,
			WindMax = 34,
			Severity = 0.44,
			Gust = 0.38,
			IntensityMin = 0.76,
			IntensityMax = 1.08
		},
		[5] = {
			Key = "rain",
			Cloud = 0.97,
			Precipitation = 0.72,
			FogDensity = 0.24,
			FogStart = 450,
			FogEnd = 3900,
			Thunder = 0.08,
			SkyLight = 0.48,
			ExposureMin = 0.4,
			ExposureMax = 0.64,
			Bloom = 0.1,
			Saturation = 0.73,
			FogTint = { 0.6, 0.65, 0.71 },
			WindMin = 20,
			WindMax = 48,
			Severity = 0.72,
			Gust = 0.66,
			IntensityMin = 0.82,
			IntensityMax = 1.12
		},
		[6] = {
			Key = "thunderstorm",
			Cloud = 1,
			Precipitation = 0.98,
			FogDensity = 0.35,
			FogStart = 240,
			FogEnd = 2900,
			Thunder = 1,
			SkyLight = 0.31,
			ExposureMin = 0.28,
			ExposureMax = 0.49,
			Bloom = 0.07,
			Saturation = 0.58,
			FogTint = { 0.43, 0.48, 0.56 },
			WindMin = 44,
			WindMax = 88,
			Severity = 1,
			Gust = 1,
			IntensityMin = 0.94,
			IntensityMax = 1.1,
			HoldMin = 420,
			HoldMax = 900,
			TransitionMin = 120,
			TransitionMax = 240
		}
	},
	WeatherGraph = {
		[0] = { { 1, 0.82 }, { 3, 0.18 } },
		[1] = { { 0, 0.35 }, { 2, 0.55 }, { 3, 0.1 } },
		[2] = { { 1, 0.25 }, { 3, 0.2 }, { 4, 0.35 }, { 5, 0.2 } },
		[3] = { { 0, 0.25 }, { 1, 0.35 }, { 2, 0.4 } },
		[4] = { { 1, 0.2 }, { 2, 0.45 }, { 5, 0.35 } },
		[5] = { { 1, 0.15 }, { 2, 0.35 }, { 4, 0.3 }, { 6, 0.2 } },
		[6] = { { 2, 0.35 }, { 5, 0.65 } }
	},
	Quality = {
		[0] = { Particles = 0, TracesPerSecond = 0, Radius = 0, Splashes = 0, MistParticles = 0, SpawnAttempts = 0 },
		[1] = { Particles = 90, TracesPerSecond = 22, Radius = 800, Splashes = 10, MistParticles = 5, SpawnAttempts = 9 },
		[2] = { Particles = 250, TracesPerSecond = 48, Radius = 1160, Splashes = 24, MistParticles = 11, SpawnAttempts = 16 },
		[3] = { Particles = 420, TracesPerSecond = 80, Radius = 1500, Splashes = 40, MistParticles = 18, SpawnAttempts = 24 }
	}
}

Environment.Profiles = {
	["rp_downtown_mutiny_v1"] = {
		Map = "rp_downtown_mutiny_v1",
		HasNativePrecipitation = false,
		Targets = {
			Daylight = "mutiny_daylight",
			NightLights = "mutiny_night_lights",
			LampsOff = "mutiny_lamps_off",
			LampsOn = "mutiny_lamps_on",
			AmbientLight = "mutiny_ambient_light",
			Precipitation = "mutiny_precipitation",
			SkyPaint = "mutiny_skypaint",
			Wind = "mutiny_wind",
			Sun = "thesun",
			Shadow = "shadow_control",
			Tonemap = "night_tonemap",
			Fog = "fogcontrol",
			Clouds = {}
		},
		Bounds = {
			Min = Vector(-8192, -12288, -1272),
			Max = Vector(15360, 8392, 12656)
		},
		SkyCamera = {
			Origin = Vector(-11648, -11566, -183.995),
			Scale = 16
		},
		Solar = {
			Sunrise = 360,
			Sunset = 1200,
			MaximumElevation = 68,
			MinimumElevation = -22,
			NoonAzimuth = 58,
			AzimuthSpan = 180,
			NightThreshold = -6
		},
		Climate = {
			PrevailingWind = 225,
			WindVariation = 65,
			SeaFogStart = 210,
			SeaFogEnd = 570,
			StormMinimumElevation = 20
		},
		WeatherArea = {
			Min = Vector(-7000, -8000, 2800),
			Max = Vector(7000, 5000, 4800)
		},
		LightningSampleZ = -96,
		NativeWind = {
			Origin = Vector(-1952, -1936, -188),
			Radius = -1,
			MinimumGustDelay = 6,
			MaximumGustDelay = 18,
			GustDuration = 4,
			GustDirectionChange = 24,
			Authored = {
				MinimumWind = 4,
				MaximumWind = 14,
				MinimumGust = 22,
				MaximumGust = 38,
				MinimumGustDelay = 20,
				MaximumGustDelay = 45,
				GustDuration = 5,
				GustDirectionChange = 25
			}
		},
		CloudLayers = {},
		AuthoredMinute = 780,
		StreetLamps = {
			{ Position = Vector(-2868, -6672, 249), Yaw = 270 },
			{ Position = Vector(-2868, -5562, 249), Yaw = 270 },
			{ Position = Vector(260, -5621, 249), Yaw = 90 },
			{ Position = Vector(260, -4511, 249), Yaw = 90 },
			{ Position = Vector(213, -1092, 249), Yaw = 90 },
			{ Position = Vector(2847.8, -2175.9, 249.1), Yaw = 90 },
			{ Position = Vector(2847.8, -1551.9, 249.1), Yaw = 90 },
			{ Position = Vector(2847.8, -927.9, 249.1), Yaw = 90 },
			{ Position = Vector(2997.7, -2991.5, 249), Yaw = 120 },
			{ Position = Vector(3365.7, -3767.5, 249), Yaw = 120 }
		},
		Visual = {
			DaylightFadeStart = -6,
			DaylightFull = 12,
			NightLightsOn = -2,
			NightLightsOff = 1,
			ShadowDisableElevation = -4,
			ShadowDistance = 72,
			AuthoredShadowDistance = 64,
			CloudMinimumAlpha = 18,
			CloudMaximumAlpha = 238
		}
	}
}

local cachedMapName
local cachedProfile

function Environment.InvalidateProfileCache()
	cachedMapName = nil
	cachedProfile = nil
end

function Environment.GetRealMapName()
	if cachedMapName then
		return cachedMapName
	end

	local mapName

	if isfunction(game.GetMapRealName) then
		local succeeded, result = pcall(game.GetMapRealName)

		if succeeded then
			mapName = result
		end
	end

	if not isstring(mapName) or mapName == "" then
		mapName = game.GetMap()
	end

	mapName = string.lower(mapName or "")

	if Environment.Profiles[mapName] or isfunction(game.GetMapRealName) then
		cachedMapName = mapName
	end

	return mapName
end

function Environment.GetProfile()
	if cachedProfile then
		return cachedProfile
	end

	cachedProfile = Environment.Profiles[Environment.GetRealMapName()]
	return cachedProfile
end

function Environment.IsSupportedMap()
	return Environment.GetProfile() ~= nil
end
end
do
local Environment = MutinyEnvironment
local Math = {}

Environment.Math = Math

local pi = math.pi
local sin = math.sin
local cos = math.cos
local rad = math.rad
local floor = math.floor
local invisibleWorldTextures = {
	["**EMPTY**"] = true,
	["TOOLS/TOOLSINVISIBLE"] = true,
	["TOOLS/TOOLSNODRAW"] = true
}

function Math.Clamp(value, minimum, maximum)
	if value < minimum then
		return minimum
	end

	if value > maximum then
		return maximum
	end

	return value
end

function Math.Lerp(fraction, from, to)
	return from + (to - from) * fraction
end

function Math.SmoothStep(fraction)
	fraction = Math.Clamp(fraction, 0, 1)
	return fraction * fraction * (3 - 2 * fraction)
end

function Math.InverseLerp(value, from, to)
	if from == to then
		return 0
	end

	return Math.Clamp((value - from) / (to - from), 0, 1)
end

function Math.SmoothRange(value, from, to)
	return Math.SmoothStep(Math.InverseLerp(value, from, to))
end

function Math.Wrap(value, maximum)
	value = value % maximum

	if value < 0 then
		value = value + maximum
	end

	return value
end

function Math.WrapMinutes(minutes)
	return Math.Wrap(minutes, 1440)
end

function Math.LerpDegrees(fraction, from, to)
	local delta = Math.Wrap(to - from + 180, 360) - 180
	return Math.Wrap(from + delta * fraction, 360)
end

function Math.NextSeed(seed)
	seed = floor(tonumber(seed) or 1) % 2147483647

	if seed <= 0 then
		seed = 1
	end

	seed = seed * 48271 % 2147483647
	return seed, seed / 2147483647
end

function Math.RandomRange(seed, minimum, maximum)
	local nextSeed, fraction = Math.NextSeed(seed)
	return nextSeed, Math.Lerp(fraction, minimum, maximum)
end

function Math.IsInvisibleWorldTrace(result)
	local texture = result and result.HitTexture

	if not isstring(texture) then
		return false
	end

	return invisibleWorldTextures[string.upper(texture)] == true
end

function Math.TraceSkyLine(trace, maximumPasses)
	if not istable(trace) then
		return
	end

	local originalStart = trace.start
	local endPosition = trace.endpos

	if not isvector(originalStart) or not isvector(endPosition) then
		return util.TraceLine(trace), false
	end

	local firstInvisible
	local result
	local passes = math.max(math.min(math.floor(tonumber(maximumPasses) or 5), 8), 1)

	for _ = 1, passes do
		result = util.TraceLine(trace)

		if not result or result.StartSolid or not result.Hit or result.HitSky or not Math.IsInvisibleWorldTrace(result) then
			break
		end

		local remaining = endPosition - result.HitPos
		local distance = remaining:Length()

		if distance <= 2 then
			break
		end

		remaining:Mul(1 / distance)
		local nextStart = result.HitPos + remaining * 1.5

		if bit.band(util.PointContents(nextStart), CONTENTS_SOLID) ~= 0 then
			break
		end

		firstInvisible = firstInvisible or result
		trace.start = nextStart
	end

	trace.start = originalStart

	if result and result.StartSolid then
		return result, false
	end

	if firstInvisible and (not result or not result.Hit or Math.IsInvisibleWorldTrace(result)) then
		firstInvisible.Hit = true
		firstInvisible.HitSky = true
		firstInvisible.StartSolid = false
		return firstInvisible, true
	end

	return result, false
end

function Math.GetSolar(profile, minutes, outputDirection)
	profile = profile or Environment.GetProfile()

	if not profile then
		outputDirection = outputDirection or Vector()
		outputDirection.x = 1
		outputDirection.y = 0
		outputDirection.z = 0
		return 0, 0, outputDirection
	end

	local solar = profile.Solar
	local minute = Math.WrapMinutes(minutes)
	local elevation
	local azimuth

	if minute >= solar.Sunrise and minute <= solar.Sunset then
		local progress = (minute - solar.Sunrise) / (solar.Sunset - solar.Sunrise)
		elevation = sin(pi * progress) * solar.MaximumElevation
		azimuth = solar.NoonAzimuth - solar.AzimuthSpan * 0.5 + solar.AzimuthSpan * progress
	else
		local nightDuration = 1440 - solar.Sunset + solar.Sunrise
		local elapsed = Math.Wrap(minute - solar.Sunset, 1440)
		local progress = elapsed / nightDuration
		elevation = -sin(pi * progress) * math.abs(solar.MinimumElevation)
		azimuth = solar.NoonAzimuth + solar.AzimuthSpan * 0.5 + solar.AzimuthSpan * progress
	end

	azimuth = Math.Wrap(azimuth, 360)

	local elevationRadians = rad(elevation)
	local azimuthRadians = rad(azimuth)
	local horizontal = cos(elevationRadians)
	local direction = outputDirection or Vector()
	direction.x = horizontal * cos(azimuthRadians)
	direction.y = horizontal * sin(azimuthRadians)
	direction.z = sin(elevationRadians)

	return elevation, azimuth, direction
end


function Math.ResolveClockMinutes(clock, atTime, ignoreEnabled)
	local profile = Environment.GetProfile()

	if not clock then
		return profile and profile.AuthoredMinute or Environment.Config.AuthoredMinute
	end

	if not ignoreEnabled and clock.Enabled == false then
		return profile and profile.AuthoredMinute or Environment.Config.AuthoredMinute
	end

	local minutes = tonumber(clock.Minutes) or Environment.Config.DefaultMinute
	local now = atTime or CurTime()

	if not clock.Paused and clock.DayLength and clock.DayLength > 0 then
		minutes = minutes + (now - (clock.Anchor or now)) * 1440 / clock.DayLength
	end

	return Math.WrapMinutes(minutes)
end

function Math.ResolveWeatherProgress(weather, atTime, ignoreEnabled)
	if not weather or weather.Current == weather.Target or not weather.Duration or weather.Duration <= 0 then
		return 0
	end

	if not ignoreEnabled and Environment.State and Environment.State.Clock and Environment.State.Clock.Enabled == false then
		return Math.Clamp(weather.Progress or 0, 0, 1)
	end

	local now = atTime or CurTime()
	return Math.Clamp((weather.Progress or 0) + (now - (weather.Anchor or now)) / weather.Duration, 0, 1)
end

function Environment.GetMinutes(atTime)
	return Math.ResolveClockMinutes(Environment.State and Environment.State.Clock, atTime, false)
end

function Environment.GetTime(atTime)
	local minutes = Environment.GetMinutes(atTime)
	local hour = floor(minutes / 60)
	local minuteFloat = minutes - hour * 60
	local minute = floor(minuteFloat)
	local second = floor((minuteFloat - minute) * 60 + 0.5)

	if second >= 60 then
		second = 0
		minute = minute + 1
	end

	if minute >= 60 then
		minute = 0
		hour = (hour + 1) % 24
	end

	return hour, minute, second
end


function Environment.GetTimeString(atTime, includeSeconds)
	local hour, minute, second = Environment.GetTime(atTime)

	if includeSeconds then
		return string.format("%02d:%02d:%02d", hour, minute, second)
	end

	return string.format("%02d:%02d", hour, minute)
end

function Environment.GetSolarElevation(atTime)
	local elevation = Math.GetSolar(Environment.GetProfile(), Environment.GetMinutes(atTime))
	return elevation
end

function Environment.GetSolarDirection(atTime)
	local _, _, direction = Math.GetSolar(Environment.GetProfile(), Environment.GetMinutes(atTime))
	return direction
end

function Environment.GetDayPhase(atTime)
	local profile = Environment.GetProfile()

	if not profile then
		return "day"
	end

	local minutes = Environment.GetMinutes(atTime)
	local elevation = Math.GetSolar(profile, minutes)

	if elevation >= 0 then
		return "day"
	end

	if elevation <= profile.Solar.NightThreshold then
		return "night"
	end

	local noon = (profile.Solar.Sunrise + profile.Solar.Sunset) * 0.5
	return minutes < noon and "dawn" or "dusk"
end

function Environment.IsNight(atTime)
	local profile = Environment.GetProfile()

	if not profile then
		return false
	end

	return Environment.GetSolarElevation(atTime) < profile.Solar.NightThreshold
end

function Environment.GetWeatherBlend(atTime)
	local weather = Environment.State and Environment.State.Weather

	if not weather then
		return Environment.WeatherID.Clear, Environment.WeatherID.Clear, 0, 1, 1
	end

	local linearProgress = Math.ResolveWeatherProgress(weather, atTime)
	return weather.Current, weather.Target, Math.SmoothStep(linearProgress), weather.CurrentIntensity or 1, weather.TargetIntensity or 1
end

function Environment.GetWeather(atTime)
	local weather = Environment.State and Environment.State.Weather

	if not weather then
		return "clear", Environment.WeatherID.Clear, "clear", Environment.WeatherID.Clear, 0
	end

	local progress = Math.ResolveWeatherProgress(weather, atTime)
	local id = progress >= 0.5 and weather.Target or weather.Current
	return Environment.WeatherKeyByID[id] or "clear", id, Environment.WeatherKeyByID[weather.Target] or "clear", weather.Target, progress
end

local function fieldCurve(linearProgress, curve, fallback)
	if not curve then
		return fallback
	end

	return Math.SmoothRange(linearProgress, curve[1] or 0, curve[2] or 1)
end

local function resolveWeatherFieldProgress(weather, atTime)
	local linearProgress = Math.ResolveWeatherProgress(weather, atTime)
	local progress = Math.SmoothStep(linearProgress)
	local cloudProgress = progress
	local gradingProgress = progress
	local windProgress = progress
	local fogProgress = progress
	local rainProgress = progress
	local thunderProgress = progress
	local stormID = Environment.WeatherID.Thunderstorm
	local inbound = weather and weather.Current ~= stormID and weather.Target == stormID or false
	local outbound = weather and weather.Current == stormID and weather.Target ~= stormID or false

	if inbound or outbound then
		local curves = Environment.Config.StormCurves
		local curveSet = curves and (inbound and curves.Inbound or curves.Outbound)

		if curveSet then
			cloudProgress = fieldCurve(linearProgress, curveSet.Cloud, progress)
			gradingProgress = fieldCurve(linearProgress, curveSet.Grading, progress)
			windProgress = fieldCurve(linearProgress, curveSet.Wind, progress)
			fogProgress = fieldCurve(linearProgress, curveSet.Fog, progress)
			rainProgress = fieldCurve(linearProgress, curveSet.Rain, progress)
			thunderProgress = fieldCurve(linearProgress, curveSet.Thunder, progress)
		end
	end

	return linearProgress, progress, cloudProgress, gradingProgress, windProgress, fogProgress, rainProgress, thunderProgress, inbound, outbound
end

local function resolveWind(weather, progress, outputVector)
	local direction = Math.LerpDegrees(progress, weather.CurrentWindDirection or 0, weather.TargetWindDirection or 0)
	local speed = Math.Lerp(progress, weather.CurrentWindSpeed or 0, weather.TargetWindSpeed or 0)
	local angle = rad(direction)
	outputVector = outputVector or Vector()
	outputVector.x = cos(angle) * speed
	outputVector.y = sin(angle) * speed
	outputVector.z = 0
	return direction, speed, outputVector
end

function Environment.GetWind(atTime, outputVector)
	local weather = Environment.State and Environment.State.Weather

	if not weather then
		outputVector = outputVector or Vector()
		outputVector.x = 0
		outputVector.y = 0
		outputVector.z = 0
		return 0, 0, outputVector
	end

	local _, _, _, _, windProgress = resolveWeatherFieldProgress(weather, atTime)
	return resolveWind(weather, windProgress, outputVector)
end

function Environment.GetWeatherSample(output, atTime)
	output = output or {}

	local weather = Environment.State and Environment.State.Weather
	local currentID = weather and weather.Current or Environment.WeatherID.Clear
	local targetID = weather and weather.Target or currentID
	local currentIntensity = weather and weather.CurrentIntensity or 1
	local targetIntensity = weather and weather.TargetIntensity or currentIntensity
	local linearProgress, progress, cloudProgress, gradingProgress, windProgress, fogProgress, rainProgress, thunderProgress, inbound, outbound = resolveWeatherFieldProgress(weather, atTime)
	local definitions = Environment.Config.WeatherDefinitions
	local current = definitions[currentID] or definitions[Environment.WeatherID.Clear]
	local target = definitions[targetID] or current
	local function blend(field, fieldProgress)
		return Math.Lerp(fieldProgress, tonumber(current[field]) or 0, tonumber(target[field]) or 0)
	end
	local function intense(field, fieldProgress)
		local currentValue = (tonumber(current[field]) or 0) * currentIntensity
		local targetValue = (tonumber(target[field]) or 0) * targetIntensity
		return Math.Lerp(fieldProgress, currentValue, targetValue)
	end

	output.Cloud = Math.Clamp(intense("Cloud", cloudProgress), 0, 1)
	output.Clouds = output.Cloud
	output.Precipitation = Math.Clamp(intense("Precipitation", rainProgress), 0, 1)
	output.Rain = output.Precipitation
	output.FogDensity = Math.Clamp(intense("FogDensity", fogProgress), 0, 1)
	output.FogStart = blend("FogStart", fogProgress)
	output.FogEnd = blend("FogEnd", fogProgress)
	output.Thunder = Math.Clamp(intense("Thunder", thunderProgress), 0, 1)
	output.SkyLight = Math.Clamp(blend("SkyLight", gradingProgress), 0, 1)
	output.ExposureMin = blend("ExposureMin", gradingProgress)
	output.ExposureMax = blend("ExposureMax", gradingProgress)
	output.Bloom = blend("Bloom", gradingProgress)
	output.Saturation = blend("Saturation", gradingProgress)
	output.FogTint = output.FogTint or {}
	output.FogTint[1] = Math.Lerp(gradingProgress, current.FogTint[1], target.FogTint[1])
	output.FogTint[2] = Math.Lerp(gradingProgress, current.FogTint[2], target.FogTint[2])
	output.FogTint[3] = Math.Lerp(gradingProgress, current.FogTint[3], target.FogTint[3])
	output.WindDirection, output.WindSpeed, output.WindVector = resolveWind(weather or {}, windProgress, output.WindVector)
	local stormID = Environment.WeatherID.Thunderstorm
	local currentStorm = currentID == stormID and currentIntensity or 0
	local targetStorm = targetID == stormID and targetIntensity or 0
	local gustStrength = Math.Clamp(intense("Gust", windProgress), 0, 1)
	local gustTime = tonumber(atTime) or CurTime()
	local gustSeed = weather and tonumber(weather.Seed) or 1
	local gustWave = sin(gustTime * 0.19 + gustSeed % 997 * 0.017) * 0.68 + sin(gustTime * 0.47 + gustSeed % 499 * 0.031) * 0.32
	local gustPulse = Math.SmoothRange(gustWave, -0.18, 0.82)
	output.Storm = Math.Clamp(Math.Lerp(gradingProgress, currentStorm, targetStorm), 0, 1)
	output.StormInbound = inbound
	output.StormOutbound = outbound
	local settledStorm = currentID == stormID and targetID == stormID
	output.CloudControl = inbound and cloudProgress or outbound and 1 - cloudProgress or settledStorm and 1 or 0
	output.GradingControl = inbound and gradingProgress or outbound and 1 - gradingProgress or settledStorm and 1 or 0
	output.WindControl = inbound and windProgress or outbound and 1 - windProgress or settledStorm and 1 or 0
	output.FogControl = inbound and fogProgress or outbound and 1 - fogProgress or settledStorm and 1 or 0
	output.RainControl = inbound and rainProgress or outbound and 1 - rainProgress or settledStorm and 1 or 0
	output.ThunderControl = inbound and thunderProgress or outbound and 1 - thunderProgress or settledStorm and 1 or 0
	output.Severity = Math.Clamp(intense("Severity", gradingProgress), 0, 1)
	output.GustStrength = gustStrength
	output.GustPulse = gustPulse
	output.Gust = Math.Clamp(gustStrength * Math.Lerp(gustPulse, 0.34, 1), 0, 1)
	output.GustSpeed = output.WindSpeed * (1 + output.Gust * 0.24)
	output.Current = currentID
	output.Target = targetID
	output.WeatherProgress = linearProgress
	output.Progress = progress
	output.CloudProgress = cloudProgress
	output.GradingProgress = gradingProgress
	output.WindProgress = windProgress
	output.FogProgress = fogProgress
	output.RainProgress = rainProgress
	output.ThunderProgress = thunderProgress
	return output
end

local skyColors = {
	NightTop = { 0.003, 0.007, 0.024 },
	NightBottom = { 0.012, 0.021, 0.052 },
	TwilightTop = { 0.034, 0.072, 0.19 },
	TwilightBottom = { 0.56, 0.145, 0.038 },
	DayTop = { 0.15, 0.39, 0.83 },
	DayBottom = { 0.68, 0.84, 0.98 },
	CloudNightTop = { 0.006, 0.011, 0.024 },
	CloudNightBottom = { 0.016, 0.023, 0.039 },
	CloudDayTop = { 0.22, 0.27, 0.34 },
	CloudDayBottom = { 0.4, 0.45, 0.51 },
	StormNightTop = { 0.003, 0.007, 0.016 },
	StormNightBottom = { 0.012, 0.017, 0.027 },
	StormDayTop = { 0.14, 0.17, 0.22 },
	StormDayBottom = { 0.27, 0.3, 0.35 },
	WarmSun = { 1, 0.47, 0.19 },
	WhiteSun = { 1, 0.92, 0.78 },
	Dusk = { 1, 0.2, 0.045 },
	LightningTop = { 0.61, 0.73, 1 },
	LightningBottom = { 0.76, 0.83, 1 }
}

local function vectorValues(target, red, green, blue)
	if target then
		target.x = red
		target.y = green
		target.z = blue
		return target
	end

	return Vector(red, green, blue)
end

function Environment.GetSkySample(output, atTime, lightning)
	output = output or {}
	local profile = Environment.GetProfile()

	if not profile then
		return output
	end

	local minutes = Environment.GetMinutes(atTime)
	output.SolarDirection = output.SolarDirection or Vector()
	local elevation, azimuth, sunDirection = Math.GetSolar(profile, minutes, output.SolarDirection)
	local weather = Environment.GetWeatherSample(output.Weather, atTime)
	output.Weather = weather
	local daylight = Math.SmoothStep(Math.InverseLerp(elevation, -7, 12))
	local highDay = Math.SmoothStep(Math.InverseLerp(elevation, 0, 34))
	local astronomical = Math.SmoothStep(Math.InverseLerp(elevation, -18, -5))
	local twilight = astronomical * (1 - Math.SmoothStep(Math.InverseLerp(elevation, 1, 13)))
	local cloud = weather.Cloud
	local cloudMix = cloud ^ 1.35
	local stormMix = Math.Clamp(weather.Storm, 0, 1) ^ 0.82
	local skyLight = weather.SkyLight
	local colors = skyColors
	local clearTopRed = Math.Lerp(astronomical, colors.NightTop[1], colors.TwilightTop[1])
	local clearTopGreen = Math.Lerp(astronomical, colors.NightTop[2], colors.TwilightTop[2])
	local clearTopBlue = Math.Lerp(astronomical, colors.NightTop[3], colors.TwilightTop[3])
	clearTopRed = Math.Lerp(daylight, clearTopRed, Math.Lerp(highDay, colors.TwilightTop[1], colors.DayTop[1]))
	clearTopGreen = Math.Lerp(daylight, clearTopGreen, Math.Lerp(highDay, colors.TwilightTop[2], colors.DayTop[2]))
	clearTopBlue = Math.Lerp(daylight, clearTopBlue, Math.Lerp(highDay, colors.TwilightTop[3], colors.DayTop[3]))
	local clearBottomRed = Math.Lerp(astronomical, colors.NightBottom[1], colors.TwilightBottom[1])
	local clearBottomGreen = Math.Lerp(astronomical, colors.NightBottom[2], colors.TwilightBottom[2])
	local clearBottomBlue = Math.Lerp(astronomical, colors.NightBottom[3], colors.TwilightBottom[3])
	clearBottomRed = Math.Lerp(daylight, clearBottomRed, Math.Lerp(highDay, colors.TwilightBottom[1], colors.DayBottom[1]))
	clearBottomGreen = Math.Lerp(daylight, clearBottomGreen, Math.Lerp(highDay, colors.TwilightBottom[2], colors.DayBottom[2]))
	clearBottomBlue = Math.Lerp(daylight, clearBottomBlue, Math.Lerp(highDay, colors.TwilightBottom[3], colors.DayBottom[3]))
	local cloudNightTopRed = Math.Lerp(stormMix, colors.CloudNightTop[1], colors.StormNightTop[1])
	local cloudNightTopGreen = Math.Lerp(stormMix, colors.CloudNightTop[2], colors.StormNightTop[2])
	local cloudNightTopBlue = Math.Lerp(stormMix, colors.CloudNightTop[3], colors.StormNightTop[3])
	local cloudNightBottomRed = Math.Lerp(stormMix, colors.CloudNightBottom[1], colors.StormNightBottom[1])
	local cloudNightBottomGreen = Math.Lerp(stormMix, colors.CloudNightBottom[2], colors.StormNightBottom[2])
	local cloudNightBottomBlue = Math.Lerp(stormMix, colors.CloudNightBottom[3], colors.StormNightBottom[3])
	local cloudDayTopRed = Math.Lerp(stormMix, colors.CloudDayTop[1], colors.StormDayTop[1])
	local cloudDayTopGreen = Math.Lerp(stormMix, colors.CloudDayTop[2], colors.StormDayTop[2])
	local cloudDayTopBlue = Math.Lerp(stormMix, colors.CloudDayTop[3], colors.StormDayTop[3])
	local cloudDayBottomRed = Math.Lerp(stormMix, colors.CloudDayBottom[1], colors.StormDayBottom[1])
	local cloudDayBottomGreen = Math.Lerp(stormMix, colors.CloudDayBottom[2], colors.StormDayBottom[2])
	local cloudDayBottomBlue = Math.Lerp(stormMix, colors.CloudDayBottom[3], colors.StormDayBottom[3])
	local overcastTopRed = Math.Lerp(daylight, cloudNightTopRed, cloudDayTopRed * skyLight)
	local overcastTopGreen = Math.Lerp(daylight, cloudNightTopGreen, cloudDayTopGreen * skyLight)
	local overcastTopBlue = Math.Lerp(daylight, cloudNightTopBlue, cloudDayTopBlue * skyLight)
	local overcastBottomRed = Math.Lerp(daylight, cloudNightBottomRed, cloudDayBottomRed * skyLight)
	local overcastBottomGreen = Math.Lerp(daylight, cloudNightBottomGreen, cloudDayBottomGreen * skyLight)
	local overcastBottomBlue = Math.Lerp(daylight, cloudNightBottomBlue, cloudDayBottomBlue * skyLight)
	local flash = Math.Clamp(tonumber(lightning) or 0, 0, 2)
	local flashMix = Math.Clamp(flash * Math.Lerp(stormMix, 0.58, 0.7), 0, 0.86)
	local topRed = Math.Lerp(cloudMix, clearTopRed, overcastTopRed)
	local topGreen = Math.Lerp(cloudMix, clearTopGreen, overcastTopGreen)
	local topBlue = Math.Lerp(cloudMix, clearTopBlue, overcastTopBlue)
	local bottomRed = Math.Lerp(cloudMix, clearBottomRed, overcastBottomRed)
	local bottomGreen = Math.Lerp(cloudMix, clearBottomGreen, overcastBottomGreen)
	local bottomBlue = Math.Lerp(cloudMix, clearBottomBlue, overcastBottomBlue)
	output.TopColor = vectorValues(output.TopColor, Math.Lerp(flashMix, topRed, colors.LightningTop[1]), Math.Lerp(flashMix, topGreen, colors.LightningTop[2]), Math.Lerp(flashMix, topBlue, colors.LightningTop[3]))
	output.BottomColor = vectorValues(output.BottomColor, Math.Lerp(flashMix, bottomRed, colors.LightningBottom[1]), Math.Lerp(flashMix, bottomGreen, colors.LightningBottom[2]), Math.Lerp(flashMix, bottomBlue, colors.LightningBottom[3]))
	local sunWarmth = Math.SmoothStep(Math.InverseLerp(elevation, 0, 28))
	local sunVisibility = Math.SmoothStep(Math.InverseLerp(elevation, -1, 2)) * (1 - cloud ^ 1.8 * 0.94) * (1 - stormMix * 0.82)
	output.SunColor = vectorValues(output.SunColor, Math.Lerp(sunWarmth, colors.WarmSun[1], colors.WhiteSun[1]) * sunVisibility, Math.Lerp(sunWarmth, colors.WarmSun[2], colors.WhiteSun[2]) * sunVisibility, Math.Lerp(sunWarmth, colors.WarmSun[3], colors.WhiteSun[3]) * sunVisibility)
	output.DuskColor = vectorValues(output.DuskColor, colors.Dusk[1], colors.Dusk[2], colors.Dusk[3])
	output.SunNormal = vectorValues(output.SunNormal, sunDirection.x, sunDirection.y, sunDirection.z)
	output.Elevation = elevation
	output.Azimuth = azimuth
	output.Daylight = daylight
	output.Cloud = cloud
	output.StarVisibility = Math.SmoothStep(Math.InverseLerp(elevation, -6, -16)) * (1 - cloud) ^ 2 * (1 - stormMix)
	output.SunVisibility = sunVisibility
	output.DuskIntensity = twilight * (1 - cloud * 0.72) * (1 - stormMix * 0.72)
	output.Lightning = flash
	return output
end
end
do
local Environment = MutinyEnvironment
local Protocol = {}

Environment.Protocol = Protocol

local function quantize(value, minimum, maximum, steps)
	value = Environment.Math.Clamp(value, minimum, maximum)
	return math.floor((value - minimum) / (maximum - minimum) * steps + 0.5)
end

local function dequantize(value, minimum, maximum, steps)
	return minimum + value / steps * (maximum - minimum)
end

function Protocol.WriteSnapshot(snapshot)
	local clock = snapshot.Clock
	local weather = snapshot.Weather

	net.WriteUInt(Environment.ProtocolVersion, 8)
	net.WriteUInt(snapshot.Revision or 0, 32)
	net.WriteDouble(snapshot.ServerTime or CurTime())
	net.WriteBool(clock.Enabled ~= false)
	net.WriteBool(clock.Paused == true)
	net.WriteBool(weather.Automatic ~= false)
	net.WriteUInt(quantize(Environment.Math.WrapMinutes(clock.Minutes), 0, 1440, 65535), 16)
	net.WriteUInt(math.floor(Environment.Math.Clamp(clock.DayLength, 1, 4294967295) + 0.5), 32)
	net.WriteUInt(Environment.Math.Clamp(weather.Current, 0, 7), 3)
	net.WriteUInt(Environment.Math.Clamp(weather.Target, 0, 7), 3)
	net.WriteUInt(quantize(weather.Progress or 0, 0, 1, 65535), 16)
	net.WriteUInt(math.floor(Environment.Math.Clamp(weather.Duration or 0, 0, 65535) + 0.5), 16)
	net.WriteUInt(quantize(weather.CurrentIntensity or 1, 0, 2, 255), 8)
	net.WriteUInt(quantize(weather.TargetIntensity or 1, 0, 2, 255), 8)
	net.WriteUInt(quantize(Environment.Math.Wrap(weather.CurrentWindDirection or 0, 360), 0, 360, 511), 9)
	net.WriteUInt(quantize(Environment.Math.Wrap(weather.TargetWindDirection or 0, 360), 0, 360, 511), 9)
	net.WriteUInt(math.floor(Environment.Math.Clamp(weather.CurrentWindSpeed or 0, 0, 255) + 0.5), 8)
	net.WriteUInt(math.floor(Environment.Math.Clamp(weather.TargetWindSpeed or 0, 0, 255) + 0.5), 8)
	net.WriteUInt(math.floor(Environment.Math.Clamp(weather.Seed or 1, 1, 2147483647)), 31)
end

function Protocol.ReadSnapshot()
	local version = net.ReadUInt(8)

	if version ~= Environment.ProtocolVersion then
		return nil, version
	end

	local serverTime
	local snapshot = {
		Active = true,
		Revision = net.ReadUInt(32),
		Clock = {},
		Weather = {}
	}
	serverTime = net.ReadDouble()
	snapshot.ServerTime = serverTime
	local clock = snapshot.Clock
	local weather = snapshot.Weather

	clock.Enabled = net.ReadBool()
	clock.Paused = net.ReadBool()
	weather.Automatic = net.ReadBool()
	clock.Minutes = dequantize(net.ReadUInt(16), 0, 1440, 65535)
	clock.DayLength = net.ReadUInt(32)
	clock.Anchor = serverTime
	weather.Current = net.ReadUInt(3)
	weather.Target = net.ReadUInt(3)
	weather.Progress = dequantize(net.ReadUInt(16), 0, 1, 65535)
	weather.Duration = net.ReadUInt(16)
	weather.CurrentIntensity = dequantize(net.ReadUInt(8), 0, 2, 255)
	weather.TargetIntensity = dequantize(net.ReadUInt(8), 0, 2, 255)
	weather.CurrentWindDirection = dequantize(net.ReadUInt(9), 0, 360, 511) % 360
	weather.TargetWindDirection = dequantize(net.ReadUInt(9), 0, 360, 511) % 360
	weather.CurrentWindSpeed = net.ReadUInt(8)
	weather.TargetWindSpeed = net.ReadUInt(8)
	weather.Seed = net.ReadUInt(31)
	weather.Anchor = serverTime
	return snapshot, version
end

function Protocol.WriteRequest()
	net.WriteUInt(Environment.ProtocolVersion, 8)
end

function Protocol.ReadRequest()
	return net.ReadUInt(8) == Environment.ProtocolVersion
end

function Protocol.WriteLightning(event)
	local now = CurTime()
	local fireAt = tonumber(event.FireAt)

	if not fireAt or fireAt ~= fireAt or fireAt == math.huge or fireAt == -math.huge then
		fireAt = now + Environment.Math.Clamp(tonumber(event.Delay) or 0, 0, 65.535)
	end

	net.WriteUInt(Environment.ProtocolVersion, 8)
	net.WriteUInt(event.Sequence or 0, 16)
	net.WriteUInt(math.floor(Environment.Math.Clamp(event.Seed or 1, 1, 2147483647)), 31)
	net.WriteVector(event.Position)
	net.WriteUInt(quantize(event.Intensity or 1, 0, 2, 255), 8)
	net.WriteDouble(fireAt)
	net.WriteUInt(math.floor(Environment.Math.Clamp((fireAt - now) * 1000, 0, 65535) + 0.5), 16)
end

function Protocol.ReadLightning()
	local version = net.ReadUInt(8)

	if version ~= Environment.ProtocolVersion then
		return nil, version
	end

	local event = {
		Sequence = net.ReadUInt(16),
		Seed = net.ReadUInt(31),
		Position = net.ReadVector(),
		Intensity = dequantize(net.ReadUInt(8), 0, 2, 255),
		FireAt = net.ReadDouble(),
		Delay = net.ReadUInt(16) / 1000
	}

	return event, version
end
end

